--!nonstrict
-- Mastery (R-0048 P3): one uncapped level track per game, filled by XP from counted finishes. Pure, so Lune can test it, and
-- shared so the client draws the same levels the server computes. It pays prestige only (badges, titles, trail milestones):
-- nothing here touches tickets, either aura ledger or a purchase, and there is no way to buy XP. See Config.Mastery.
--
-- The state is one table the profile saves (`mastery`): { xp = { [track] = whole XP }, day = UTC day, today = XP earned that day }.
-- The aura title ladder is the "Aura" track of the same list, read through MasteryAura (a thin adapter) and never stored here.

local Config = require(script.Parent.Config)
local QuestRules = require(script.Parent.QuestRules)

local MasteryRules = {}

export type State = { xp: { [string]: number }, day: number, today: number }
export type Grant = {
	track: string,
	gained: number, -- XP added to the track (0 only when nothing counted)
	base: number, -- what the finish was worth before the repeat factor and the daily ceiling
	halved: boolean, -- the same-opponent factor applied
	ceiling: boolean, -- some of it was past the daily XP ceiling and paid at the lower rate
	xp: number, -- the track's XP now
	levelBefore: number,
	level: number,
	levelUp: boolean,
	toNext: number, -- XP still needed for the next level
	fraction: number, -- 0 to 1 through the current level
	total: number, -- total levels across every game now
	newBadges: { number }, -- badge levels reached by this finish
	newTitles: { string }, -- title ids reached by this finish
	newTrails: { number }, -- trail milestones (total levels) reached by this finish
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local isTrack: { [string]: boolean } = {}
for _, id in Config.Mastery.Tracks do
	isTrack[id] = true
end
MasteryRules.IsTrack = isTrack

function MasteryRules.new(): State
	return { xp = {}, day = 0, today = 0 }
end

-- A state that is safe to use: known tracks only, whole XP inside [0, MaxXp], a whole day and today's XP. Damaged is empty.
function MasteryRules.sanitize(state: any): State
	local out = MasteryRules.new()
	if type(state) ~= "table" then
		return out
	end
	if type(state.xp) == "table" then
		local kept = 0
		-- The games this build knows come first, so a crowd of odd keys can never push a real track out of the kept set.
		local order = {}
		for id in state.xp do
			table.insert(order, id)
		end
		table.sort(order, function(a, b)
			local ka, kb = type(a) == "string" and isTrack[a] == true, type(b) == "string" and isTrack[b] == true
			if ka ~= kb then
				return ka
			end
			return tostring(a) < tostring(b)
		end)
		for _, id in order do
			local value = state.xp[id]
			-- A track this build does not know (a newer build's game) is kept as saved, so an older server never deletes its XP; it
			-- shows nowhere and earns nothing here. Odd keys and too many are dropped.
			if
				type(id) == "string"
				and id:match("^[%w_]+$")
				and #id <= Config.Mastery.MaxTrackIdLength
				and isFinite(value)
				and value > 0
				and kept < Config.Mastery.MaxSavedTracks
			then
				out.xp[id] = math.min(math.floor(value), Config.Mastery.MaxXp)
				kept += 1
			end
		end
	end
	out.day = if isFinite(state.day) and state.day >= 0 then math.floor(state.day) else 0
	out.today = if isFinite(state.today) and state.today > 0 then math.floor(state.today) else 0
	return out
end

-- Levels --------------------------------------------------------------------------------------------------------------------

-- XP to climb into level n (n from 1): LevelBase + LevelStep * (n - 1), at most LevelMaxCost.
function MasteryRules.levelCost(n: number): number
	local M = Config.Mastery
	return math.min(M.LevelBase + M.LevelStep * (n - 1), M.LevelMaxCost)
end

-- XP in all that level n needs (level 0 needs none). 450 at level 3, 3,250 at 10, 27,250 at 50.
function MasteryRules.cumulative(n: number): number
	local M = Config.Mastery
	if n <= 0 then
		return 0
	end
	-- Levels whose cost is still climbing, then a flat cost per level.
	local climbing = math.min(n, math.floor((M.LevelMaxCost - M.LevelBase) / M.LevelStep) + 1)
	local sum = climbing * M.LevelBase + M.LevelStep * (climbing * (climbing - 1) / 2)
	return sum + (n - climbing) * M.LevelMaxCost
end

-- The level an amount of XP has reached (no top level), how far into it, what it costs and the fraction through it.
function MasteryRules.progress(xp: number): { level: number, into: number, cost: number, toNext: number, fraction: number }
	xp = if isFinite(xp) and xp > 0 then math.floor(xp) else 0
	local M = Config.Mastery
	local level = 0
	-- Past the climbing part every level costs LevelMaxCost, so jump there.
	local climbing = math.floor((M.LevelMaxCost - M.LevelBase) / M.LevelStep) + 1
	local climbXp = MasteryRules.cumulative(climbing)
	if xp >= climbXp then
		level = climbing + (xp - climbXp) // M.LevelMaxCost
	else
		while xp >= MasteryRules.cumulative(level + 1) do
			level += 1
		end
	end
	local floorXp = MasteryRules.cumulative(level)
	local cost = MasteryRules.levelCost(level + 1)
	local into = xp - floorXp
	return { level = level, into = into, cost = cost, toNext = cost - into, fraction = into / cost }
end

function MasteryRules.level(xp: number): number
	return MasteryRules.progress(xp).level
end

-- The sum of every game's level: what the trail milestones read.
function MasteryRules.totalLevels(state: State): number
	local sum = 0
	for id in isTrack do
		sum += MasteryRules.level(state.xp[id] or 0)
	end
	return sum
end

-- XP from a finish ------------------------------------------------------------------------------------------------------------

-- The same-opponent factor: the 6th match against one opponent in 24 hours and later pay half (never 0).
function MasteryRules.repeatFactor(matchesWithOpponent: number?): number
	local M = Config.Mastery
	if type(matchesWithOpponent) == "number" and matchesWithOpponent > M.RepeatAfter then
		return M.RepeatFactor
	end
	return 1
end

-- What a finish is worth before the repeat factor and the daily ceiling: whole XP, 0 for a finish that does not count (the quest
-- board's rule: a counted outcome and at least MinMatchSeconds). info = { outcome, seconds, bonus (win, podium or a personal best) }.
function MasteryRules.baseXp(info: any): number
	if type(info) ~= "table" or not QuestRules.counts({ kind = "match", outcome = info.outcome, seconds = info.seconds }) then
		return 0
	end
	local seconds = if isFinite(info.seconds) then math.clamp(info.seconds, 0, Config.Mastery.MaxCountedSeconds) else 0
	local xp = math.floor(seconds * Config.Mastery.XpPerMinute / 60)
	if info.bonus == true then
		xp += Config.Mastery.BonusXp
	end
	return math.max(xp, 0)
end

-- Splits `xp` into the full-rate part inside today's ceiling and the rest at DailyXpFactor (rounded down, at least 1 while the
-- rest is not empty, so play never earns 0 XP). Returns what is gained and whether the lower rate applied.
local function throughCeiling(todayXp: number, xp: number): (number, boolean)
	local M = Config.Mastery
	local fullPart = math.clamp(M.DailyXpFull - todayXp, 0, xp)
	local rest = xp - fullPart
	if rest <= 0 then
		return fullPart, false
	end
	return fullPart + math.max(1, math.floor(rest * M.DailyXpFactor)), true
end

local function titleId(track: string, level: number): string
	return track .. ":" .. level
end

-- Adds one finish to a track and returns what it did. `today` is the UTC day number; a new day starts the ceiling over.
-- `state` is changed in place. A finish that does not count, or a track that does not exist, changes nothing.
function MasteryRules.grant(state: State, today: number, track: string, info: any, matchesWithOpponent: number?): Grant?
	if not isTrack[track] then
		return nil
	end
	local base = MasteryRules.baseXp(info)
	local before = state.xp[track] or 0
	local levelBefore = MasteryRules.level(before)
	local totalBefore = MasteryRules.totalLevels(state)
	if state.day ~= today then
		state.day, state.today = today, 0
	end
	local halved = false
	local wanted = base
	if wanted > 0 and MasteryRules.repeatFactor(matchesWithOpponent) < 1 then
		halved = true
		wanted = math.max(1, math.floor(wanted * MasteryRules.repeatFactor(matchesWithOpponent)))
	end
	local gained, ceiling = 0, false
	if wanted > 0 then
		gained, ceiling = throughCeiling(state.today, wanted)
	end
	local after = math.min(before + gained, Config.Mastery.MaxXp)
	gained = after - before
	state.xp[track] = if after > 0 then after else nil
	state.today += gained

	local shown = MasteryRules.progress(after)
	local total = MasteryRules.totalLevels(state)
	local result: Grant = {
		track = track,
		gained = gained,
		base = base,
		halved = halved,
		ceiling = ceiling,
		xp = after,
		levelBefore = levelBefore,
		level = shown.level,
		levelUp = shown.level > levelBefore,
		toNext = shown.toNext,
		fraction = shown.fraction,
		total = total,
		newBadges = {},
		newTitles = {},
		newTrails = {},
	}
	for _, at in Config.Mastery.Badges do
		if levelBefore < at and shown.level >= at then
			table.insert(result.newBadges, at)
		end
	end
	for _, title in Config.Mastery.Titles do
		if levelBefore < title.level and shown.level >= title.level then
			table.insert(result.newTitles, titleId(track, title.level))
		end
	end
	for _, at in Config.Mastery.Trails do
		if totalBefore < at and total >= at then
			table.insert(result.newTrails, at)
		end
	end
	return result
end

-- The prestige list ---------------------------------------------------------------------------------------------------------

-- The badge levels a game has reached.
function MasteryRules.badges(level: number): { number }
	local out = {}
	for _, at in Config.Mastery.Badges do
		if level >= at then
			table.insert(out, at)
		end
	end
	return out
end

-- The title a game id and title level make: "Snake Ace", "Bagel Tennis Master". Fixed developer text.
function MasteryRules.titleName(track: string, level: number): string?
	for _, title in Config.Mastery.Titles do
		if title.level == level then
			return ((Config.GameNames :: any)[track] or track) .. " " .. title.word
		end
	end
	return nil
end

-- The trail milestones (total levels) reached.
function MasteryRules.trails(total: number): { number }
	local out = {}
	for _, at in Config.Mastery.Trails do
		if total >= at then
			table.insert(out, at)
		end
	end
	return out
end

-- Every title the player has earned, as { id, name, track, level }: the game titles from the state and, when an Aura track is
-- given (MasteryAura.track), the aura rungs reached (ids "Aura:<rung>"). One list, one source.
function MasteryRules.titles(state: State, auraTrack: any?): { { id: string, name: string, track: string, level: number } }
	local out = {}
	for _, track in Config.Mastery.Tracks do
		local level = MasteryRules.level(state.xp[track] or 0)
		for _, title in Config.Mastery.Titles do
			if level >= title.level then
				table.insert(
					out,
					{ id = titleId(track, title.level), name = MasteryRules.titleName(track, title.level) :: string, track = track, level = title.level }
				)
			end
		end
	end
	if auraTrack then
		for _, rung in auraTrack.rungs do
			if rung.reached then
				table.insert(out, { id = titleId("Aura", rung.index), name = rung.name, track = "Aura", level = rung.index })
			end
		end
	end
	return out
end

-- The name of the title a saved id stands for, or nil when it is not one the player has earned (so a stale or forged id shows
-- nothing). The shown title is a Mastery choice only: it never goes on the aura plate.
function MasteryRules.shownTitle(state: State, titleShown: any, auraTrack: any?): string?
	if type(titleShown) ~= "string" or titleShown == "" then
		return nil
	end
	for _, title in MasteryRules.titles(state, auraTrack) do
		if title.id == titleShown then
			return title.name
		end
	end
	return nil
end

-- Whether a title id may be set: "" clears it; otherwise it must be earned.
function MasteryRules.canShow(state: State, id: any, auraTrack: any?): boolean
	if id == "" then
		return true
	end
	return MasteryRules.shownTitle(state, id, auraTrack) ~= nil
end

-- What the client draws, from the state: one row per game (level, fraction, badges, titles), the total, the trails, today's XP
-- against the ceiling, and the Aura track when one is given. Plain data, no Instances.
function MasteryRules.view(state: State, today: number, titleShown: any?, auraTrack: any?): any
	local rows = {}
	for _, track in Config.Mastery.Tracks do
		local xp = state.xp[track] or 0
		local shown = MasteryRules.progress(xp)
		table.insert(rows, {
			track = track,
			xp = xp,
			level = shown.level,
			into = shown.into,
			cost = shown.cost,
			toNext = shown.toNext,
			fraction = shown.fraction,
			badges = MasteryRules.badges(shown.level),
		})
	end
	local total = MasteryRules.totalLevels(state)
	local todayXp = if state.day == today then state.today else 0
	return {
		rows = rows,
		total = total,
		trails = MasteryRules.trails(total),
		titles = MasteryRules.titles(state, auraTrack),
		titleShown = if MasteryRules.shownTitle(state, titleShown, auraTrack) then titleShown else "",
		todayXp = todayXp,
		ceiling = Config.Mastery.DailyXpFull,
		aura = auraTrack,
	}
end

return MasteryRules
