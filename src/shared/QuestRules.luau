--!nonstrict
-- The quest board's rules (card X2, docs/cards/x2-quest-board.md). Pure, so Lune
-- can test it and fuzz the ceilings; QuestService wires it to matches, mogs,
-- tickets and the client.
--
-- A player's quest state (profile.quests):
--   unlocked  goals appear after the first finished match
--   slots     one goal per Config.Quests.Slots entry: { id, progress, doneDay, games }
--   swapDay   the UTC day the free swap was used
--   weekly    { days, lastDay, doneWeek }: distinct days with a daily goal finished
--   paid      { day, earned }: quest tickets paid today (the daily ceiling)
--
-- Rules in short: a finished slot gets a new goal after the next UTC midnight and
-- an unfinished one waits; each slot can finish once a day, so the daily ceiling
-- holds by construction (paid is a second safeguard); the weekly goal pays once
-- per UTC week (Monday start) after 3 distinct goal days, and days beyond that
-- carry over; nothing ever expires or resets.

local Config = require(game.ReplicatedStorage.Shared.Config)

local QuestRules = {}

local DAY_SECONDS = 86400
local START_GAME = "*start" -- a head start that counts as one distinct game

-- Days and weeks ---------------------------------------------------------------

-- The UTC day number of a Unix time.
function QuestRules.dayOf(now: number): number
	return math.floor(now / DAY_SECONDS)
end

-- The UTC week (starting Monday) a day number falls in. Day 0 was a Thursday.
function QuestRules.weekOf(day: number): number
	return math.floor((day + 3) / 7)
end

-- The pool ------------------------------------------------------------------------

local poolById: { [string]: any } = {}
for _, goal in Config.Quests.Pool do
	poolById[goal.id] = goal
end

function QuestRules.goal(id: string): any?
	return poolById[id]
end

local function slotPool(index: number): string
	return Config.Quests.Slots[index].pool
end

local function inList(list: { string }, value: string?): boolean
	return value ~= nil and table.find(list, value) ~= nil
end

-- The goals this player could be dealt for a slot: its pool, not the current
-- goal, and no mog goal with Duels off.
local function candidates(index: number, currentId: string?, duelsOff: boolean?): { any }
	local out = {}
	for _, goal in Config.Quests.Pool do
		if goal.pool == slotPool(index) and goal.id ~= currentId and not (goal.needsDuels and duelsOff) then
			table.insert(out, goal)
		end
	end
	return out
end

-- A starter goal may begin with progress (a head start). For "different games"
-- the head start is the game of the first match, so playing it again adds nothing.
local function newSlot(id: string, firstGame: string?): any
	local goal = poolById[id]
	local slot = { id = id, progress = 0, doneDay = 0, games = {} }
	local head = Config.Quests.StarterHeadStart[id]
	if head and goal then
		slot.progress = head
		if goal.kind == "distinctGames" then
			slot.games[firstGame or START_GAME] = true
		end
	end
	return slot
end

-- State -----------------------------------------------------------------------------

function QuestRules.new()
	return {
		unlocked = false,
		slots = {},
		swapDay = 0,
		weekly = { days = 0, lastDay = 0, doneWeek = 0 },
		paid = { day = 0, earned = 0 },
	}
end

local function whole(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return fallback
	end
	return math.floor(value)
end

local function countGames(games: any): number
	local n = 0
	for _ in games do
		n += 1
	end
	return n
end

-- A clean copy of saved state: unknown goals, wrong types and junk numbers are
-- dropped. A missing slot is dealt again at the next refresh.
function QuestRules.sanitize(saved: any)
	local q = QuestRules.new()
	if type(saved) ~= "table" then
		return q
	end
	q.unlocked = saved.unlocked == true
	q.swapDay = whole(saved.swapDay, 0)
	if type(saved.weekly) == "table" then
		q.weekly = {
			days = whole(saved.weekly.days, 0),
			lastDay = whole(saved.weekly.lastDay, 0),
			doneWeek = whole(saved.weekly.doneWeek, 0),
		}
	end
	if type(saved.paid) == "table" then
		q.paid = { day = whole(saved.paid.day, 0), earned = math.min(whole(saved.paid.earned, 0), Config.Quests.DailyCeiling) }
	end
	if q.unlocked then
		local savedSlots = if type(saved.slots) == "table" then saved.slots else {}
		for index = 1, #Config.Quests.Slots do
			local s = savedSlots[index]
			local goal = if type(s) == "table" and type(s.id) == "string" then poolById[s.id] else nil
			if goal and goal.pool == slotPool(index) then
				local games = {}
				if type(s.games) == "table" then
					local kept = 0
					for name in s.games do
						if type(name) == "string" and kept < Config.Quests.GoalSeenGames then
							games[name] = true
							kept += 1
						end
					end
				end
				q.slots[index] = { id = s.id, progress = whole(s.progress, 0), doneDay = whole(s.doneDay, 0), games = games }
			else
				-- Never leave a hole: a sparse array can't be saved. A damaged or retired goal
				-- becomes the first goal of its pool, with no progress.
				local first = candidates(index, nil, false)[1]
				if first then
					q.slots[index] = newSlot(first.id, nil)
					q.slots[index].progress = 0
					q.slots[index].games = {}
				end
			end
		end
	end
	return q
end

local function isDone(slot: any): boolean
	local goal = poolById[slot.id]
	return goal ~= nil and slot.progress >= goal.target
end

-- Dealing -----------------------------------------------------------------------------

-- Deals a new goal into a slot. `ctx.pick(n)` returns a number from 1 to n.
local function deal(q: any, index: number, ctx: any): any?
	local list = candidates(index, if q.slots[index] then q.slots[index].id else nil, ctx.duelsOff)
	if #list == 0 then
		return nil
	end
	local pick = if ctx.pick then ctx.pick(#list) else 1
	local goal = list[math.clamp(pick, 1, #list)]
	local slot = newSlot(goal.id, nil)
	slot.progress = 0 -- only the starter set has a head start
	slot.games = {}
	q.slots[index] = slot
	return slot
end

-- Brings the state to `day`: opens a new paid-today window, deals a new goal
-- into every finished slot from an earlier day (and any missing slot), and pays
-- the weekly goal if it was earned but held back by the week limit. Returns what
-- changed: { kind = "newGoal", slot, id } and payments.
function QuestRules.refresh(q: any, day: number, ctx: any): ({ any }, { any })
	local changes, payments = {}, {}
	if not q.unlocked then
		return changes, payments
	end
	-- A day far in the future (a dev day shift, a bad clock) is pulled back to today so nothing freezes.
	-- One day ahead is left alone: two servers can disagree by a hop around UTC midnight, and pulling
	-- it back there would let a player hop servers and finish a slot twice.
	local week = QuestRules.weekOf(day)
	if q.paid.day < day or q.paid.day > day + 1 then
		q.paid = { day = day, earned = 0 }
	end
	if q.weekly.lastDay > day + 1 then
		q.weekly.lastDay = day
	end
	if q.weekly.doneWeek > week + 1 then
		q.weekly.doneWeek = week
	end
	for index = 1, #Config.Quests.Slots do
		local slot = q.slots[index]
		if slot and slot.doneDay > day + 1 then
			slot.doneDay = day
		end
		local goal = if slot then poolById[slot.id] else nil
		-- A finished slot from an earlier day, a missing slot, and (with Duels off) an unfinished mog goal
		-- all get a new goal, whatever path the state came by (a damaged save, a retired goal).
		local wrongForDuels = ctx.duelsOff and goal ~= nil and goal.needsDuels == true and not isDone(slot)
		if slot == nil or (isDone(slot) and slot.doneDay < day) or wrongForDuels then
			local fresh = deal(q, index, ctx)
			if fresh then
				table.insert(changes, { kind = "newGoal", slot = index, id = fresh.id, swapped = wrongForDuels or nil })
			end
		end
	end
	local weekly = Config.Quests.Weekly
	if q.weekly.days >= weekly.target and q.weekly.doneWeek < week then
		q.weekly.doneWeek = week
		q.weekly.days = 0
		table.insert(changes, { kind = "weeklyDone" })
		table.insert(payments, { kind = "weekly", reward = math.min(weekly.reward, Config.Quests.WeeklyCeiling) })
	end
	return changes, payments
end

-- The first set, dealt when the first match finishes. The score goal follows the
-- game of that match when it has one; a player with Duels off gets a goal that
-- needs no mog. That first match itself does not count toward any goal.
function QuestRules.unlock(q: any, day: number, ctx: any): { any }
	if q.unlocked then
		return {}
	end
	q.unlocked = true
	q.paid = { day = day, earned = 0 }
	local starter = Config.Quests.Starter
	local scoreId = starter[2]
	for _, goal in Config.Quests.Pool do
		if goal.pool == "score" and goal.game == ctx.firstGame then
			scoreId = goal.id
		end
	end
	local togetherId = if ctx.duelsOff then Config.Quests.StarterNoDuels else starter[3]
	local ids = { starter[1], scoreId, togetherId }
	for index = 1, #Config.Quests.Slots do
		q.slots[index] = newSlot(ids[index], ctx.firstGame)
	end
	return { { kind = "unlocked" } }
end

-- Progress ------------------------------------------------------------------------------

local function counted(outcome: string?): boolean
	return inList(Config.Quests.CountOutcomes, outcome)
end

-- Whether an event can move any goal: a mog always can; a match needs a counted
-- outcome and, when its length is known, at least MinMatchSeconds (so two accounts
-- can't clear goals with instant matches). The unlock uses the same test.
function QuestRules.counts(ev: any): boolean
	if ev.kind ~= "match" then
		return true
	end
	if not counted(ev.outcome) then
		return false
	end
	return type(ev.seconds) ~= "number" or ev.seconds >= Config.Quests.MinMatchSeconds
end

-- How an event moves one goal. Returns true when progress changed.
local function advance(slot: any, goal: any, ev: any): boolean
	local before = slot.progress
	local kind = goal.kind
	if ev.kind == "mog" then
		if kind == "mog" or (kind == "withPlayer" and (ev.humans or 1) >= 2) then
			slot.progress += 1
		end
	elseif ev.kind == "match" then
		if kind == "distinctGames" then
			if ev.game and not slot.games[ev.game] and countGames(slot.games) < Config.Quests.GoalSeenGames then
				slot.games[ev.game] = true
				slot.progress = countGames(slot.games)
			end
		elseif kind == "arcadePlays" then
			if inList(Config.Quests.Arcade, ev.game) then
				slot.progress += 1
			end
		elseif kind == "scoreTotal" then
			if ev.game == goal.game and type(ev.score) == "number" and ev.score > 0 then
				slot.progress += math.floor(ev.score)
			end
		elseif kind == "withPlayer" then
			if (ev.humans or 1) >= 2 then
				slot.progress += 1
			end
		elseif kind == "boardGame" then
			if inList(Config.Quests.BoardGames, ev.game) then
				slot.progress += 1
			end
		elseif kind == "levelTogether" then
			if ev.game == "BrickBuddies" and (ev.humans or 1) >= 2 and (ev.levels or 0) >= 1 then
				slot.progress += 1
			end
		end
	end
	return slot.progress ~= before
end

-- Records a finished match or mog.
--   { kind = "match", game, outcome, score?, humans, levels?, seconds? }
--   { kind = "mog", humans }
-- Does nothing before the unlock or for an outcome that doesn't count. Returns
-- the changes (progress, done, newGoal, ...) and the payments to make:
--   { kind = "daily" | "weekly", reward, slot?, id? }
function QuestRules.record(q: any, ev: any, day: number, ctx: any): ({ any }, { any })
	local changes, payments = QuestRules.refresh(q, day, ctx)
	if not q.unlocked then
		return changes, payments
	end
	if not QuestRules.counts(ev) then
		return changes, payments
	end
	for index = 1, #Config.Quests.Slots do
		local slot = q.slots[index]
		if slot and not isDone(slot) then
			local goal = poolById[slot.id]
			if goal and advance(slot, goal, ev) then
				table.insert(changes, { kind = "progress", slot = index, id = slot.id, progress = math.min(slot.progress, goal.target), target = goal.target })
				if isDone(slot) then
					slot.doneDay = day
					local room = math.max(0, Config.Quests.DailyCeiling - q.paid.earned)
					local reward = math.min(Config.Quests.Slots[index].reward, room)
					q.paid.earned += reward
					table.insert(changes, { kind = "done", slot = index, id = slot.id })
					table.insert(payments, { kind = "daily", reward = reward, slot = index, id = slot.id })
					if q.weekly.lastDay ~= day then
						q.weekly.lastDay = day
						q.weekly.days += 1
					end
				end
			end
		end
	end
	local weekly = Config.Quests.Weekly
	if q.weekly.days >= weekly.target and q.weekly.doneWeek < QuestRules.weekOf(day) then
		q.weekly.doneWeek = QuestRules.weekOf(day)
		q.weekly.days = 0
		table.insert(changes, { kind = "weeklyDone" })
		table.insert(payments, { kind = "weekly", reward = math.min(weekly.reward, Config.Quests.WeeklyCeiling) })
	end
	return changes, payments
end

-- Swapping ----------------------------------------------------------------------------------

-- The free swap: replaces one unfinished daily goal with another it could be
-- dealt; the slot keeps its reward. One per UTC day, never paid.
-- Returns ok and, when refused, "locked", "used", "done" or "none".
function QuestRules.swap(q: any, index: number, day: number, ctx: any): (boolean, string?)
	if not q.unlocked or not q.slots[index] then
		return false, "locked"
	end
	if q.swapDay == day then
		return false, "used"
	end
	if isDone(q.slots[index]) then
		return false, "done"
	end
	if not deal(q, index, ctx) then
		return false, "none"
	end
	q.swapDay = day
	return true, nil
end

-- A player turned Duels off: any unfinished mog goal becomes another goal, and
-- the day's swap stays unused. Returns the changes.
function QuestRules.duelsOff(q: any, ctx: any): { any }
	local changes = {}
	if not q.unlocked then
		return changes
	end
	local c = { duelsOff = true, pick = ctx.pick }
	for index, slot in q.slots do
		local goal = poolById[slot.id]
		if goal and goal.needsDuels and not isDone(slot) then
			local fresh = deal(q, index, c)
			if fresh then
				table.insert(changes, { kind = "newGoal", slot = index, id = fresh.id, swapped = true })
			end
		end
	end
	return changes
end

-- What the client shows --------------------------------------------------------------------------

-- The player's goals as the panel and board draw them.
function QuestRules.view(q: any, day: number)
	local slots = {}
	local allDone = q.unlocked
	for index, def in Config.Quests.Slots do
		local slot = q.slots[index]
		local goal = if slot then poolById[slot.id] else nil
		if goal then
			local done = isDone(slot)
			table.insert(slots, {
				index = index,
				id = goal.id,
				text = goal.text,
				tag = goal.tag,
				icon = goal.icon,
				progress = math.min(slot.progress, goal.target),
				target = goal.target,
				reward = def.reward,
				done = done,
				doneToday = done and slot.doneDay == day,
			})
			if not (done and slot.doneDay == day) then
				allDone = false
			end
		else
			allDone = false
		end
	end
	local weekly = Config.Quests.Weekly
	local week = QuestRules.weekOf(day)
	return {
		unlocked = q.unlocked,
		slots = slots,
		weekly = {
			days = math.min(q.weekly.days, weekly.target),
			target = weekly.target,
			reward = weekly.reward,
			paidThisWeek = q.weekly.doneWeek == week,
		},
		swapUsed = q.swapDay == day,
		allDone = allDone and #slots == #Config.Quests.Slots,
	}
end

return QuestRules
