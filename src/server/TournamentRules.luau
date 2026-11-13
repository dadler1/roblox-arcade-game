--!nonstrict
-- Pure rules for the mog tournament (docs/arcade-plan.md section 3c): the state
-- machine Idle -> Sign-up -> Bracket -> Results, the 4-player single-elimination
-- bracket, NPC regulars filling empty seats, matches between two regulars
-- settled by a seeded simulation, walkovers, the Flex awards and the lines the
-- big screen shows. Free of players, remotes and the clock so Lune can test it:
-- the caller (TournamentService) passes the time and acts on the events `tick`
-- returns.
--
--  * Timing Clash (R-0043 P3, behind Config.AuraClash.Enabled): regulars fill seats at the levels of Config.AuraClash.TournamentFill
--    (an Ace never fills a seat), and a match between two regulars is a seeded clash between their levels.
--  * Nobody is forced in: sign-up is a join (and a leave) per player; the
--    tournament runs only if at least Config.Tournament.MinEntrants joined.
--  * The bracket has exactly Config.Tournament.Size seats. Real players are
--    spread across the two semi-finals first; regulars fill what is left.
--  * A played match ends with `report`; a draw is settled by a seeded coin, and
--    a match that runs too long is settled the same way (event "matchAbort").
--  * A player who leaves mid-bracket gives their next match away as a walkover.
--  * Flex is paid only to players who finish their matches: one who walks out of a
--    played match, or lets it run out the clock, earns nothing (`quit`).
--  * Rewards are fixed Flex points by placing (Config.Tournament.Flex): never
--    tickets, never random. Nothing here is staked.
--  * Nothing on the screen names a loser negatively; a finished match reads
--    "<winner> advances".

local Config = require(game.ReplicatedStorage.Shared.Config)
local SeedMix = require(game.ReplicatedStorage.Shared.Sim.SeedMix)
local ClashRules = require(game.ReplicatedStorage.Shared.ClashRules)
local MogRules = require(script.Parent.MogRules)
local MogFlow = require(script.Parent.MogFlow)
local RegularRules = require(script.Parent.RegularRules)

local TournamentRules = {}
local T = {}
T.__index = T

-- An entrant is { id, name, npc?, regular? (an NPC's Regulars entry), out?, place? }.
-- Real players use their UserId; regulars use their negative id.
export type Entrant = {
	id: number,
	name: string,
	npc: boolean?,
	regular: any?,
	out: boolean?,
	quit: boolean?, -- walked out of a played match, or let it time out: no Flex
	place: string?,
}

local SEMI_ORDER = { 1, 3, 2, 4 } -- seat order: players are spread over both semi-finals first
local MATCH_NAMES = { "Semi 1", "Semi 2", "Final" }

-- "m:ss" for a count of seconds.
function TournamentRules.clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(s // 60, s % 60)
end

-- Settles a match between two regulars with the Timing Clash: each one's stops come from RegularRules.stopPlan at its level (and
-- bias) from a seeded rng, through the same ClashRules a played match uses, with no latency compensation. Returns the winner's id.
local function simulateClash(defA: any, defB: any, seed: number): number
	local clash = ClashRules.new(defA.id, defB.id)
	local guard = 0
	while clash.phase ~= "over" and guard < Config.AuraClash.MaxRounds + 2 do
		guard += 1
		local sweepStart = guard * 10
		local round = clash:openRound(sweepStart)
		for _, def in { defA, defB } do
			local rng = RegularRules.clashRng(seed, round, def.id)
			local plan = RegularRules.stopPlan(RegularRules.levelOf(def), clash.halfPeriod, rng, def.bias)
			if not plan.miss then
				clash:stop(def.id, round, sweepStart + plan.at, 0)
			end
		end
		clash:resolve()
	end
	if clash.matchWinner ~= nil then
		return clash.matchWinner
	end
	-- A draw (five rounds, level): a seeded coin.
	return if SeedMix.random(seed * 11 + 5):NextInteger(1, 2) == 1 then defA.id else defB.id
end

-- Settles a match between two regulars without playing it. With the Timing Clash on it is a seeded clash between their levels;
-- otherwise their habits play a full mog against each other with a seeded flourish. Returns the winner's id.
function TournamentRules.simulate(defA: any, defB: any, seed: number): number
	if Config.AuraClash.Enabled == true then
		return simulateClash(defA, defB, seed)
	end
	local rules = MogRules.new(defA.id, defB.id)
	local rng = SeedMix.random(seed * 7 + 3)
	local now = 0
	local guard = 0
	while rules.phase ~= "over" and guard < 12 do
		guard += 1
		now += 10
		rules:openRead(now)
		for _, pair in { { defA, defB }, { defB, defA } } do
			local me, them = pair[1], pair[2]
			local history = {}
			for _, r in rules.history do
				local mine, theirs = r.picks[me.id], r.picks[them.id]
				table.insert(history, {
					mine = mine and mine.move,
					theirs = theirs and theirs.move,
					won = if r.winner == nil then nil else r.winner == me.id,
				})
			end
			local move, signature = RegularRules.choose(me, history, rng)
			rules:commit(me.id, move, signature == true, now + 0.1)
		end
		rules:resolve(now + 0.2, function(info)
			return MogFlow.flourishWinner(seed, info.read, info.players)
		end)
	end
	if rules.matchWinner ~= nil then
		return rules.matchWinner
	end
	-- A draw (only possible if the reads keep washing out): a seeded coin.
	return if SeedMix.random(seed * 11 + 5):NextInteger(1, 2) == 1 then defA.id else defB.id
end

-- The Flex a placing earns ("champion" | "finalist" | "semi"); 0 for anything else.
function TournamentRules.flexFor(place: string?): number
	return Config.Tournament.Flex[place or ""] or 0
end

function TournamentRules.new(seed: number)
	return setmetatable({
		seed = seed,
		rng = SeedMix.random(seed),
		pool = {} :: { Entrant }, -- regulars free to take a seat
		phase = "idle", -- "idle" | "signup" | "bracket" | "results"
		nextAt = nil :: number?, -- when the next sign-up opens (idle)
		closesAt = 0,
		baseClosesAt = 0,
		entrants = {} :: { Entrant },
		byId = {} :: { [number]: Entrant },
		matches = {} :: { any },
		nextMatchAt = 0,
		champion = nil :: Entrant?,
		resultsEndAt = 0,
		events = {} :: { any },
		count = 0, -- tournaments run so far, mixed into the seeds
	}, T)
end

function T:_emit(kind: string, data: any?)
	table.insert(self.events, { kind = kind, data = data })
end

-- The regulars free to take a seat (the caller refreshes this while sign-up is open).
function T:setPool(pool: { Entrant })
	self.pool = pool
end

-- Schedules the next sign-up: `delay` seconds from now, or a random gap from the config.
function T:schedule(now: number, delay: number?)
	local cfg = Config.Tournament
	self.nextAt = now + (delay or self.rng:NextInteger(cfg.IntervalMin, cfg.IntervalMax))
end

function T:_realCount(): number
	local n = 0
	for _, e in self.entrants do
		if not e.npc then
			n += 1
		end
	end
	return n
end

function T:_openSignup(now: number)
	self.phase = "signup"
	self.count += 1
	self.entrants = {}
	self.byId = {}
	self.matches = {}
	self.champion = nil
	self.nextAt = nil
	self.baseClosesAt = now + Config.Tournament.SignupSeconds
	self.closesAt = self.baseClosesAt
	self:_emit("signupOpen")
end

-- Opens sign-up now instead of waiting (Studio testing; a manual start). False
-- unless the tournament is idle.
function T:forceOpen(now: number): boolean
	if self.phase ~= "idle" then
		return false
	end
	self:_openSignup(now)
	return true
end

-- Closes sign-up on the next tick (Studio testing).
function T:forceClose(now: number)
	if self.phase == "signup" then
		self.closesAt = now
	end
end

-- A player joins. Returns true, or false and a reason: "Closed" | "Already" | "Full".
function T:join(entrant: Entrant, now: number): (boolean, string?)
	if self.phase ~= "signup" or now >= self.closesAt then
		return false, "Closed"
	end
	if self.byId[entrant.id] then
		return false, "Already"
	end
	if #self.entrants >= Config.Tournament.Size then
		return false, "Full"
	end
	local e: Entrant = { id = entrant.id, name = entrant.name }
	table.insert(self.entrants, e)
	self.byId[e.id] = e
	self:_emit("joined", e)
	return true
end

-- A player backs out. In sign-up they just leave; in the bracket their seat
-- stays and their next match is given away. Returns true if they were in.
function T:leave(id: number): boolean
	local e = self.byId[id]
	if not e or e.npc then
		return false
	end
	if self.phase == "signup" then
		table.remove(self.entrants, table.find(self.entrants, e))
		self.byId[id] = nil
		if self:_realCount() < Config.Tournament.Size then
			self.closesAt = self.baseClosesAt -- no longer full
		end
		self:_emit("left", e)
		return true
	elseif self.phase == "bracket" and not e.out and e.place == nil then
		e.out = true
		self:_emit("left", e)
		return true
	end
	return false
end

-- Is this id a player still in the sign-up or the bracket?
function T:isEntrant(id: number): boolean
	local e = self.byId[id]
	if not e or e.npc then
		return false
	end
	return (self.phase == "signup") or (self.phase == "bracket" and not e.out and e.place == nil)
end

-- Seeded shuffle (Fisher-Yates) of a copy.
function T:_shuffled(list: { any }): { any }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = self.rng:NextInteger(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

local LEVEL_RANK = { Rookie = 1, Regular = 2, Sharp = 3, Ace = 4 }

-- The regulars that fill the empty seats with the Timing Clash on: one for each level of Config.AuraClash.TournamentFill for this
-- many humans, in that order. A level with nobody free is filled by the nearest level that is (never an Ace, which `free` already
-- leaves out). Pure and seeded by the caller's shuffle; returns nil when there are not enough regulars.
function TournamentRules.fillSeats(free: { any }, humans: number, need: number, shuffle: ({ any }) -> { any }): { any }?
	if #free < need then
		return nil
	end
	local levels = Config.AuraClash.TournamentFill[humans] or {}
	local left = shuffle(free)
	local out = {}
	for seat = 1, need do
		local want = LEVEL_RANK[levels[seat] or "Regular"] or LEVEL_RANK.Regular
		local best, bestAt, bestDistance = nil, nil, math.huge
		for i, r in left do
			local distance = math.abs((LEVEL_RANK[RegularRules.levelOf(r.regular)] or LEVEL_RANK.Regular) - want)
			if distance < bestDistance then
				best, bestAt, bestDistance = r, i, distance
			end
		end
		table.insert(out, best)
		table.remove(left, bestAt)
	end
	return out
end

function T:_closeSignup(now: number)
	local cfg = Config.Tournament
	local clash = Config.AuraClash.Enabled == true
	local real = self:_realCount()
	local need = cfg.Size - #self.entrants
	local free = {}
	for _, r in self.pool do
		if not self.byId[r.id] and not (clash and RegularRules.levelOf(r.regular) == "Ace") then
			table.insert(free, r)
		end
	end
	if real < cfg.MinEntrants or #free < need then
		self.phase = "idle"
		self:schedule(now)
		self:_emit("signupCancelled", { reason = if real < cfg.MinEntrants then "NoEntrants" else "NoRegulars" })
		return
	end
	local npcs = if clash
		then TournamentRules.fillSeats(free, real, need, function(list)
			return self:_shuffled(list)
		end)
		else self:_shuffled(free)
	local fillOrder = {}
	for i = 1, need do
		local r = npcs[i]
		local e: Entrant = { id = r.id, name = r.name, npc = true, regular = r.regular }
		table.insert(self.entrants, e)
		self.byId[e.id] = e
		fillOrder[e.id] = i
	end
	-- Players first (spread over the two semi-finals), then the regulars.
	local players, regulars = {}, {}
	for _, e in self:_shuffled(self.entrants) do
		table.insert(if e.npc then regulars else players, e)
	end
	if clash then
		-- The regulars keep the order of the fill table, so a lone player meets the first Regular and the other semi is Regular
		-- against Sharp.
		table.sort(regulars, function(x, y)
			return fillOrder[x.id] < fillOrder[y.id]
		end)
	end
	local seats = {}
	for _, e in players do
		table.insert(seats, e)
	end
	for _, e in regulars do
		table.insert(seats, e)
	end
	local slot = {}
	for i, seat in SEMI_ORDER do
		slot[seat] = seats[i]
	end
	self.matches = {
		{ name = MATCH_NAMES[1], a = slot[1], b = slot[2], state = "waiting" },
		{ name = MATCH_NAMES[2], a = slot[3], b = slot[4], state = "waiting" },
		{ name = MATCH_NAMES[3], a = nil, b = nil, state = "waiting" },
	}
	self.phase = "bracket"
	self.nextMatchAt = now + cfg.BracketIntroSeconds
	self:_emit("bracketStart")
end

-- A seeded coin for a match nobody won (a draw, a timeout, two walkovers).
function T:_coin(index: number): Entrant
	local m = self.matches[index]
	return if SeedMix.random(self.seed * 17 + self.count * 101 + index):NextInteger(1, 2) == 1 then m.a else m.b
end

function T:_finish(index: number, winner: Entrant, how: string, now: number)
	local cfg = Config.Tournament
	local m = self.matches[index]
	m.state = "done"
	m.winner = winner
	m.how = how
	local loser = if m.a == winner then m.b else m.a
	if index <= 2 then
		loser.place = "semi"
		local final = self.matches[3]
		if index == 1 then
			final.a = winner
		else
			final.b = winner
		end
	else
		winner.place = "champion"
		loser.place = "finalist"
		self.champion = winner
		self.phase = "results"
		self.resultsEndAt = now + cfg.ResultsSeconds
	end
	self.nextMatchAt = now + (if how == "sim" then cfg.SimSeconds else cfg.BreakSeconds)
	self:_emit("matchDone", { index = index, winner = winner, loser = loser, how = how })
	if index == 3 then
		self:_emit("results", { champion = winner })
	end
end

-- A played match ended. `winnerId` is nil for a draw (a seeded coin decides).
-- `quitId` is the player who walked out of it, if one did: they earn no Flex.
-- Ignored unless that match is live. Returns true if it was applied.
function T:report(index: number, winnerId: number?, now: number, quitId: number?): boolean
	local m = self.matches[index]
	if self.phase ~= "bracket" or not m or m.state ~= "live" then
		return false
	end
	local winner = nil
	if winnerId ~= nil then
		winner = if m.a.id == winnerId then m.a elseif m.b.id == winnerId then m.b else nil
	end
	for _, e in { m.a, m.b } do
		if quitId ~= nil and e.id == quitId and not e.npc then
			e.quit = true
		end
	end
	local how = "played"
	if not winner then
		winner = self:_coin(index)
		how = "coin"
	end
	self:_finish(index, winner, how, now)
	return true
end

-- The next match to call, if both its sides are known.
function T:_nextMatch(): number?
	for i, m in self.matches do
		if m.state == "live" then
			return nil
		end
		if m.state == "waiting" then
			return if m.a and m.b then i else nil
		end
	end
	return nil
end

function T:_runBracket(now: number)
	local cfg = Config.Tournament
	for i, m in self.matches do
		if m.state == "live" and now - m.liveSince > cfg.MatchTimeoutSeconds then
			self:_emit("matchAbort", { index = i })
			-- Nobody finished it: neither player is paid for this run.
			for _, e in { m.a, m.b } do
				if not e.npc then
					e.quit = true
				end
			end
			self:_finish(i, self:_coin(i), "timeout", now)
			return
		end
	end
	if now < self.nextMatchAt then
		return
	end
	local index = self:_nextMatch()
	if not index then
		return
	end
	local m = self.matches[index]
	if m.a.out and m.b.out then
		self:_finish(index, self:_coin(index), "walkover", now)
	elseif m.a.out then
		self:_finish(index, m.b, "walkover", now)
	elseif m.b.out then
		self:_finish(index, m.a, "walkover", now)
	elseif m.a.npc and m.b.npc then
		local winnerId = TournamentRules.simulate(m.a.regular, m.b.regular, self.seed * 31 + self.count * 7 + index)
		self:_finish(index, if m.a.id == winnerId then m.a else m.b, "sim", now)
	else
		m.state = "live"
		m.liveSince = now
		self:_emit("playMatch", { index = index })
	end
end

-- Advances the state machine. Returns the events since the last call, oldest
-- first: signupOpen, joined, left, signupCancelled, bracketStart, playMatch,
-- matchAbort, matchDone, results, idle.
function T:tick(now: number): { any }
	local cfg = Config.Tournament
	if self.phase == "idle" then
		if self.nextAt and now >= self.nextAt then
			self:_openSignup(now)
		end
	elseif self.phase == "signup" then
		if self:_realCount() >= cfg.Size and self.closesAt > now + cfg.FullStartSeconds then
			self.closesAt = now + cfg.FullStartSeconds
		end
		if now >= self.closesAt then
			self:_closeSignup(now)
		end
	elseif self.phase == "bracket" then
		self:_runBracket(now)
	elseif self.phase == "results" then
		if now >= self.resultsEndAt then
			self.phase = "idle"
			self:schedule(now)
			self:_emit("idle")
		end
	end
	local out = self.events
	self.events = {}
	return out
end

-- Who got what, once the tournament is in Results: { { entrant, place, flex } },
-- champion first. Players who left the bracket or walked out of a match, and regulars, earn nothing.
function T:placings(): { any }
	local out = {}
	for _, e in self.entrants do
		if e.place and not e.npc and not e.out and not e.quit then
			table.insert(out, { entrant = e, place = e.place, flex = TournamentRules.flexFor(e.place) })
		end
	end
	local rank = { champion = 1, finalist = 2, semi = 3 }
	table.sort(out, function(x, y)
		return rank[x.place] < rank[y.place]
	end)
	return out
end

-- Views --------------------------------------------------------------------

local function nameOf(e: Entrant?): string?
	return e and e.name
end

-- A snapshot for the screen and the HUD.
function T:view(now: number)
	local matches = {}
	for i, m in self.matches do
		matches[i] = { name = m.name, a = nameOf(m.a), b = nameOf(m.b), state = m.state, winner = nameOf(m.winner), how = m.how }
	end
	local names = {}
	for _, e in self.entrants do
		table.insert(names, e.name)
	end
	return {
		phase = self.phase,
		signupLeft = if self.phase == "signup" then math.max(0, self.closesAt - now) else nil,
		nextIn = if self.phase == "idle" and self.nextAt then math.max(0, self.nextAt - now) else nil,
		count = self:_realCount(),
		spots = Config.Tournament.Size,
		entrants = names,
		matches = matches,
		champion = nameOf(self.champion),
	}
end

-- What a player is told about their own place in it.
function T:statusFor(id: number): string?
	local e = self.byId[id]
	if not e or e.npc then
		return nil
	end
	if self.phase == "signup" then
		return "You're in. Regulars fill empty seats."
	end
	if e.out then
		return nil
	end
	if e.quit then
		return "You left your match. Watch the rest from the stands."
	end
	if self.phase == "results" then
		if e.place == "champion" then
			return "You're the champion!"
		elseif e.place == "finalist" then
			return "Finalist. Nice run!"
		elseif e.place == "semi" then
			return "Semi-finalist. Nice run!"
		end
		return nil
	end
	if self.phase == "bracket" then
		if e.place == "semi" then
			return "Nice run! Watch the rest from the stands."
		end
		for _, m in self.matches do
			if m.state == "live" and (m.a == e or m.b == e) then
				return "You're on the stage!"
			end
		end
		for _, m in self.matches do
			if m.state == "waiting" and (m.a == e or m.b == e) then
				if m.a and m.b then
					return "Your match is next."
				end
				return "You're through! The final is next."
			end
		end
		if e.place == "finalist" then
			return "Finalist. Nice run!"
		end
	end
	return nil
end

-- The lines for the big screen (Venue.mogScreenGui labels), from a view. Plain
-- statements only: a finished match reads "<winner> advances".
function TournamentRules.screenLines(view: any): { title: string, timerHeader: string, timer: string, bracket: { string } }
	local lines = {
		title = "AURA ARENA",
		timerHeader = "NEXT BATTLE",
		timer = "--:--",
		bracket = { "Semi 1: TBD", "Semi 2: TBD", "Final: TBD" },
	}
	if view.phase == "idle" then
		if view.nextIn then
			lines.timer = TournamentRules.clock(view.nextIn)
		end
	elseif view.phase == "signup" then
		lines.title = "AURA TOURNAMENT"
		lines.timerHeader = "SIGN-UP"
		lines.timer = TournamentRules.clock(view.signupLeft or 0)
		lines.bracket = {
			("%d of %d players in"):format(view.count, view.spots),
			"Regulars fill the rest",
			"Sign up at the podium",
		}
	else
		lines.timerHeader = if view.phase == "results" then "FINISHED" else "NOW PLAYING"
		lines.timer = "GG"
		if view.phase == "bracket" then
			lines.timer = "..."
			for _, m in view.matches do
				if m.state == "live" then
					lines.timer = string.upper(m.name)
				end
			end
		end
		for i, m in view.matches do
			local text
			if m.state == "done" then
				text = ("%s: %s advances"):format(m.name, m.winner)
			elseif m.a and m.b then
				text = ("%s: %s vs %s"):format(m.name, m.a, m.b)
			else
				text = m.name .. ": TBD"
			end
			lines.bracket[i] = text
		end
		if view.champion then
			lines.title = "CHAMPION: " .. view.champion
			lines.timer = "GG"
		end
	end
	return lines
end

return TournamentRules
