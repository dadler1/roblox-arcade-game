--!nonstrict
-- The quest board's server side (card X2, docs/cards/x2-quest-board.md).
-- QuestRules decides; this wires it to the game: StationService and MogService
-- report finished matches and mogs, a goal that finishes is paid at once through
-- DataService.addTickets (SKU Quest_Daily or Quest_Weekly), and the client gets
-- the player's own goals through QuestState. Progress comes only from server
-- events: the one thing a client can send is "show my goals" and "swap this
-- goal", both validated and throttled. Nothing here is random for the player
-- except which goal a slot draws next.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local QuestRules = require(Shared.QuestRules)
local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local DayClock = require(script.Parent.DayClock)
local GiftService = require(script.Parent.GiftService)

local QuestService = {}

local lastCall: { [Player]: { [string]: number } } = {}

local function today(): number
	return DayClock.today()
end

local function allow(player: Player, what: string, gap: number): boolean
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = os.clock()
	if calls[what] and now - calls[what] < gap then
		return false
	end
	calls[what] = now
	return true
end

-- The player's profile and quest state, tidied if a saved copy was odd.
local function stateOf(player: Player): (any?, any?)
	local p = DataService.get(player)
	if not p then
		return nil, nil
	end
	if type(p.quests) ~= "table" or type(p.quests.slots) ~= "table" then
		p.quests = QuestRules.sanitize(p.quests)
	end
	return p, p.quests
end

local function rulesContext(p: any): any
	return {
		duelsOff = p.duelsOff == true or Config.AuraBattles.Live ~= true, -- R-0066: no battle goal while battles are hidden (the Duels-off path)
		pick = function(n: number): number
			return math.random(1, n)
		end,
	}
end

-- Sends the player's goals and what just changed. `swap` is the outcome of a swap request.
local function send(player: Player, q: any, changes: { any }?, payments: { any }?, swap: any?)
	if not player.Parent then
		return
	end
	local list = {}
	local changeList: { any } = changes or {}
	for _, change in changeList do
		table.insert(list, {
			kind = change.kind,
			slot = change.slot,
			id = change.id,
			progress = change.progress,
			target = change.target,
			swapped = change.swapped,
		})
	end
	local paid = {}
	local paymentList: { any } = payments or {}
	for _, payment in paymentList do
		table.insert(paid, { kind = payment.kind, reward = payment.reward, slot = payment.slot, id = payment.id })
	end
	Net.event("QuestState"):FireClient(player, { view = QuestRules.view(q, today()), changes = list, payments = paid, swap = swap })
end

-- Pays what the rules say, one ticket change per payment, and logs it.
local function pay(player: Player, payments: { any })
	for _, payment in payments do
		if payment.reward > 0 then
			-- One payment failing must not skip the rest.
			local ok, err = pcall(function()
				local weekly = payment.kind == "weekly"
				DataService.addTickets(player, payment.reward, AnalyticsEvents.quest(if weekly then "Weekly" else "Daily"))
				local goal = if payment.id then QuestRules.goal(payment.id) else nil
				Analytics.custom(
					player,
					"QuestDone",
					payment.reward,
					if weekly then "weekly" else "daily",
					if goal then goal.kind else "weekly",
					Analytics.bucket(player)
				)
			end)
			if not ok then
				warn("[QuestService] payment failed:", err)
			end
		end
	end
end

local function apply(player: Player, q: any, changes: { any }, payments: { any }, swap: any?)
	pay(player, payments)
	if #changes > 0 or #payments > 0 or swap then
		send(player, q, changes, payments, swap)
	end
end

-- A finished match: { game, outcome, score, humans, levels, seconds }. The first
-- finished match unlocks the board and does not count itself.
function QuestService.onMatch(player: Player, info: any)
	local p, q = stateOf(player)
	if not p then
		return
	end
	local ev = {
		kind = "match",
		game = info.game,
		outcome = info.outcome,
		score = info.score,
		humans = info.humans,
		levels = info.levels,
		seconds = info.seconds,
	}
	if not QuestRules.counts(ev) then
		return -- a forfeit, a leave or an instant match neither counts nor unlocks the board
	end
	-- The goals first, then the daily gift (B1b), which counts the same finished matches by the same
	-- rule. A failure in the goals must never cost the gift, so they run in a pcall.
	local ok, err = pcall(function()
		local c = rulesContext(p)
		local day = today()
		if not q.unlocked then
			apply(player, q, QuestRules.unlock(q, day, { firstGame = info.game, duelsOff = c.duelsOff, pick = c.pick }), {})
			return
		end
		local changes, payments = QuestRules.record(q, ev, day, c)
		apply(player, q, changes, payments)
	end)
	if not ok then
		warn("[QuestService] match failed:", err)
	end
	GiftService.onCountedMatch(player, ev)
end

-- A finished mog (casual or tournament, any opponent, not a forfeit or a leaver).
function QuestService.onMog(player: Player, humans: number)
	local p, q = stateOf(player)
	if not p or not q.unlocked then
		return
	end
	local changes, payments = QuestRules.record(q, { kind = "mog", humans = humans }, today(), rulesContext(p))
	apply(player, q, changes, payments)
end

-- The player turned Duels off: a mog goal swaps itself, without using the day's swap.
function QuestService.onDuelsOff(player: Player)
	local p, q = stateOf(player)
	if not p or not q.unlocked then
		return
	end
	local changes = QuestRules.duelsOff(q, rulesContext(p))
	if #changes > 0 then
		send(player, q, changes, {})
	end
end

local function onRequest(player: Player)
	if not allow(player, "request", Config.Quests.RequestGapSeconds) then
		return
	end
	-- A request that arrives while the profile is still loading waits for it, so the board is never left blank.
	local p, q = stateOf(player)
	if not p then
		DataService.waitFor(player)
		p, q = stateOf(player)
		if not p then
			return
		end
	end
	local changes, payments = QuestRules.refresh(q, today(), rulesContext(p))
	pay(player, payments)
	send(player, q, changes, payments)
end

local function onSwap(player: Player, index: any)
	if type(index) ~= "number" or index ~= index or index % 1 ~= 0 or index < 1 or index > #Config.Quests.Slots then
		return
	end
	if not allow(player, "swap", Config.Quests.SwapGapSeconds) then
		return
	end
	local p, q = stateOf(player)
	if not p then
		return
	end
	local c = rulesContext(p)
	local day = today()
	local changes, payments = QuestRules.refresh(q, day, c)
	pay(player, payments)
	local ok, why = QuestRules.swap(q, index, day, c)
	if ok then
		table.insert(changes, { kind = "newGoal", slot = index, id = q.slots[index].id, swapped = true })
	end
	send(player, q, changes, payments, { ok = ok, reason = why, slot = index })
end

-- Studio playtest shortcuts (DevCommands "quest"): "state" (default), "unlock",
-- "reset", "day" (shift the UTC day, default +1), "match" (game, outcome) and "mog".
function QuestService.dev(action: string, player: Player?, a: any?, b: any?): string
	if not player then
		return "no player"
	end
	local p, q = stateOf(player)
	if not p then
		return "no profile"
	end
	local c = rulesContext(p)
	if action == "reset" then
		p.quests = QuestRules.new()
		send(player, p.quests, {}, {})
		return "quests reset"
	elseif action == "unlock" then
		apply(player, q, QuestRules.unlock(q, today(), { firstGame = a or "Snake", duelsOff = c.duelsOff, pick = c.pick }), {})
	elseif action == "day" then
		DayClock.shift(tonumber(a) or 1)
		local changes, payments = QuestRules.refresh(q, today(), c)
		apply(player, q, changes, payments)
		GiftService.sync(player) -- the gift runs on the same day
	elseif action == "refresh" then
		local changes, payments = QuestRules.refresh(q, today(), c)
		apply(player, q, changes, payments)
	elseif action == "match" then
		QuestService.onMatch(player, { game = a or "Snake", outcome = b or "done", score = 10, humans = 1, levels = 1, seconds = 60 })
	elseif action == "mog" then
		QuestService.onMog(player, 1)
	end
	local view = QuestRules.view(q, today())
	local parts = {}
	for _, slot in view.slots do
		table.insert(parts, ("%s %d/%d%s"):format(slot.id, slot.progress, slot.target, if slot.done then " done" else ""))
	end
	return ("unlocked=%s day+%d [%s] weekly %d/%d%s swapUsed=%s"):format(
		tostring(view.unlocked),
		DayClock.offset(),
		table.concat(parts, ", "),
		view.weekly.days,
		view.weekly.target,
		if view.weekly.paidThisWeek then " paid" else "",
		tostring(view.swapUsed)
	)
end

function QuestService.start()
	Net.event("QuestRequest").OnServerEvent:Connect(onRequest)
	Net.event("QuestSwap").OnServerEvent:Connect(onSwap)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return QuestService
