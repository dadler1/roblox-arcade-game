--!nonstrict
-- Pure rules for the aura battle Timing Clash (R-0043, docs/cards/aura-timing-clash-spec.md section 1 and 2): a best-of-3
-- where both players stop a sweeping meter as close to the centre as they can. Free of players, remotes and the clock so
-- Lune can test it; shared so the client draws the same meter the server scores. The caller supplies the ids, the server
-- time and the latency compensation.
--
-- The meter is a triangle wave: x in [-1, 1], centre 0, starting at x = -1 and moving right at the sweep start `S`, with
-- `H` seconds per end-to-end pass (Config.AuraClash.HalfPeriods). A stop's score `off` is points off centre, 0 to 100,
-- lower is better; a missing or late stop is 100.
--
-- Fairness, in the rules rather than in the art:
--  * The phase comes only from the server's start time `S`. A stop is judged at `serverNow - comp`, where `comp` is half
--    the server-measured ping clamped to Config.AuraClash.MaxCompensationSeconds. A client sends only the round number,
--    never a time, a position or a score, and nothing here reads one.
--  * Stops are hidden. `stop` returns only whether it was accepted; the score is read at `resolve`, when both are revealed.
--  * Cosmetics add nothing: no function here takes an emote, a rarity or an item, and the perk (Config.AuraClash.Perk)
--    is never read by a scoring function. `perfectShown` is for the Perfect flourish only.
--  * An early stop is rejected and not spent; a late stop scores 100; a second stop is ignored, the first stands; a stop
--    for another round is rejected. A round with an exact tie (the same off, or both missing) is a wash: no point, replayed
--    at the same speed, up to Config.AuraClash.MaxRounds rounds including washes; then the leader wins, level is a draw.

local Config = require(script.Parent.Config)

local ClashRules = {}

export type RoundResult = {
	round: number, -- 1-based index of this round, washes included
	speedIndex: number, -- 1-based index into HalfPeriods (a wash replays the same one)
	halfPeriod: number,
	winner: any?, -- player id, nil for a wash
	loser: any?,
	reason: string, -- "closer" | "wash" | "forfeit"
	offs: { [any]: number }, -- points off per player (MissedOff for a missing stop)
	xs: { [any]: number? }, -- where each stop landed, nil for a missing stop
	missed: { [any]: boolean },
	perfect: { [any]: boolean }, -- a stop within PerfectWindow (a flourish only)
	wins: { [any]: number },
	matchOver: boolean,
	matchWinner: any?,
	drawn: boolean,
}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function config()
	return Config.AuraClash
end

-- Seconds per end-to-end pass for a 1-based speed index (the last entry covers every later round).
function ClashRules.halfPeriod(speedIndex: number): number
	local list = config().HalfPeriods
	local index = math.clamp(math.floor(finite(speedIndex) and speedIndex or 1), 1, #list)
	return list[index]
end

-- The meter at `elapsed` seconds after the sweep start: a linear ping-pong from -1 (moving right), constant speed.
-- Before the start it rests at -1.
function ClashRules.position(elapsed: number, halfPeriod: number): number
	if not finite(elapsed) or not finite(halfPeriod) or halfPeriod <= 0 or elapsed <= 0 then
		return -1
	end
	local u = (elapsed % (2 * halfPeriod)) / halfPeriod -- 0 to 2
	if u <= 1 then
		return -1 + 2 * u
	end
	return 3 - 2 * u
end

-- Points off centre for a position: round(|x| * 100), an integer 0 to 100 (half a point rounds up).
function ClashRules.off(x: number): number
	if not finite(x) then
		return config().MissedOff
	end
	return math.clamp(math.floor(math.abs(x) * 100 + 0.5), 0, 100)
end

-- Points off for a stop `elapsed` seconds after the sweep start.
function ClashRules.offAt(elapsed: number, halfPeriod: number): number
	return ClashRules.off(ClashRules.position(elapsed, halfPeriod))
end

-- Seconds after the sweep start of the n-th centre crossing (1-based): the first is at H/2, then one every H.
function ClashRules.crossingAt(halfPeriod: number, n: number): number
	return halfPeriod / 2 + (math.max(1, math.floor(n)) - 1) * halfPeriod
end

-- Latency compensation: half the server-measured ping, clamped to 0 .. MaxCompensationSeconds. A ping that is not a
-- finite number counts as none.
function ClashRules.compensation(ping: any): number
	if not finite(ping) then
		return 0
	end
	return math.clamp(ping / 2, 0, config().MaxCompensationSeconds)
end

-- Whether an off is a Perfect (the flourish baseline: PerfectWindow points or fewer). Never a point or a tiebreak.
function ClashRules.isPerfect(off: number): boolean
	return finite(off) and off <= config().PerfectWindow
end

-- The raw limit, in points off, under which a stop is shown as Perfect. With no widening it is PerfectWindow + 0.5, the same
-- stops as `isPerfect`. The widening is clamped to 0 .. PerkCap, and must be 0 while the perk is not live.
function ClashRules.perfectShownLimit(widen: number?): number
	local perk = config().Perk
	local w = 0
	if finite(widen) and perk.PerksLive then
		w = math.clamp(widen :: number, 0, perk.PerkCap)
	end
	return (config().PerfectWindow + 0.5) * (1 + w)
end

-- Whether a stop at meter position x is shown as Perfect (the sign, the pet reaction, the roar). Presentation only: a round is
-- decided by `off`, never by this.
function ClashRules.perfectShown(x: number, widen: number?): boolean
	if not finite(x) then
		return false
	end
	return math.abs(x) * 100 < ClashRules.perfectShownLimit(widen)
end

-- Whether another stunt double may be launched (the cannon cap, Config.Mog.MaxClones).
function ClashRules.canSpawnClone(activeClones: number): boolean
	return activeClones < Config.Mog.MaxClones
end

local Match = {}
Match.__index = Match

function ClashRules.new(playerA: any, playerB: any)
	assert(playerA ~= nil and playerB ~= nil and playerA ~= playerB, "a clash needs two different players")
	return setmetatable({
		players = { playerA, playerB },
		wins = { [playerA] = 0, [playerB] = 0 },
		phase = "idle", -- "idle" (between rounds) | "sweep" | "over"
		roundsPlayed = 0, -- washes included
		decided = 0, -- rounds with a winner: picks the speed
		round = 0, -- the open round (1-based), 0 before the first
		speedIndex = 1,
		halfPeriod = ClashRules.halfPeriod(1),
		sweepStart = 0,
		stops = {} :: { [any]: { time: number, off: number, x: number, at: number } },
		history = {} :: { RoundResult },
		matchWinner = nil,
		drawn = false,
	}, Match)
end

function Match:_has(id: any): boolean
	return id ~= nil and self.wins[id] ~= nil
end

function Match:_other(id: any): any
	return if id == self.players[1] then self.players[2] else self.players[1]
end

-- Opens the next round with the sweep starting at server time `sweepStart`. The round number is washes included; the speed
-- follows the rounds already decided, so a wash replays the same speed. Returns the round number, or nil once the match
-- is over or a round is already open.
function Match:openRound(sweepStart: number): number?
	if self.phase ~= "idle" or not finite(sweepStart) then
		return nil
	end
	self.phase = "sweep"
	self.round = self.roundsPlayed + 1
	self.speedIndex = math.min(self.decided + 1, #config().HalfPeriods)
	self.halfPeriod = ClashRules.halfPeriod(self.speedIndex)
	self.sweepStart = sweepStart
	self.stops = {}
	return self.round
end

-- The server time the stop window closes.
function Match:windowClosesAt(): number
	return self.sweepStart + config().StopWindowSeconds
end

-- The server time the open round closes: the window close, or EarlyCloseSeconds after the second accepted stop if that is sooner.
function Match:closesAt(): number
	local closes = self:windowClosesAt()
	local a, b = self.stops[self.players[1]], self.stops[self.players[2]]
	if a and b then
		closes = math.min(closes, math.max(a.at, b.at) + config().EarlyCloseSeconds)
	end
	return closes
end

function Match:hasStopped(id: any): boolean
	return self.stops[id] ~= nil
end

function Match:bothStopped(): boolean
	return self.stops[self.players[1]] ~= nil and self.stops[self.players[2]] ~= nil
end

-- A stop from player `id` for round `round` (the only number the client sends), received at server time `serverNow`, with
-- latency compensation `comp` (see ClashRules.compensation). Returns true, "ok" when it is locked in, or false and a reason:
--   "NotPlayer" (not in this match), "NoRound" (no round open, or a different round, or a round that is not a whole number),
--   "BadTime" (the time or compensation is not a finite number), "Already" (the first stop stands), "TooEarly" (before the
--   sweep, not spent), "TooLate" (after the window; the round scores 100 for this player).
function Match:stop(id: any, round: any, serverNow: any, comp: any): (boolean, string)
	if not self:_has(id) then
		return false, "NotPlayer"
	end
	if self.phase ~= "sweep" or type(round) ~= "number" or round ~= self.round then
		return false, "NoRound"
	end
	if not finite(serverNow) or not finite(comp) then
		return false, "BadTime"
	end
	if self.stops[id] then
		return false, "Already"
	end
	local compensation = math.clamp(comp, 0, config().MaxCompensationSeconds)
	local stopTime = serverNow - compensation
	if stopTime < self.sweepStart then
		return false, "TooEarly"
	end
	if stopTime > self:windowClosesAt() then
		return false, "TooLate"
	end
	local x = ClashRules.position(stopTime - self.sweepStart, self.halfPeriod)
	self.stops[id] = { time = stopTime, off = ClashRules.off(x), x = x, at = serverNow }
	return true, "ok"
end

-- Ends the open round: the lower off wins; an exact tie (or both missing) is a wash. Closes the match when a player has
-- RoundsToWin, or at MaxRounds (the leader wins, level is a draw). Returns nil if no round is open.
function Match:resolve(): RoundResult?
	if self.phase ~= "sweep" then
		return nil
	end
	local missedOff = config().MissedOff
	local offs, xs, missed, perfect = {}, {}, {}, {}
	for _, id in self.players do
		local stop = self.stops[id]
		offs[id] = if stop then stop.off else missedOff
		xs[id] = if stop then stop.x else nil
		missed[id] = stop == nil
		perfect[id] = stop ~= nil and ClashRules.isPerfect(stop.off)
	end
	local a, b = self.players[1], self.players[2]
	local winner, loser, reason = nil, nil, "wash"
	if offs[a] < offs[b] then
		winner, loser, reason = a, b, "closer"
	elseif offs[b] < offs[a] then
		winner, loser, reason = b, a, "closer"
	end
	self.roundsPlayed += 1
	if winner ~= nil then
		self.wins[winner] += 1
		self.decided += 1
	end
	self.phase = "idle"
	local matchOver = false
	if winner ~= nil and self.wins[winner] >= config().RoundsToWin then
		matchOver = true
		self.matchWinner = winner
	elseif self.roundsPlayed >= config().MaxRounds then
		matchOver = true
		if self.wins[a] > self.wins[b] then
			self.matchWinner = a
		elseif self.wins[b] > self.wins[a] then
			self.matchWinner = b
		else
			self.drawn = true
		end
	end
	if matchOver then
		self.phase = "over"
	end
	local result: RoundResult = {
		round = self.round,
		speedIndex = self.speedIndex,
		halfPeriod = self.halfPeriod,
		winner = winner,
		loser = loser,
		reason = reason,
		offs = offs,
		xs = xs,
		missed = missed,
		perfect = perfect,
		wins = { [a] = self.wins[a], [b] = self.wins[b] },
		matchOver = matchOver,
		matchWinner = self.matchWinner,
		drawn = self.drawn,
	}
	table.insert(self.history, result)
	return result
end

-- A player left: the other wins the match at once. No round is scored. Returns the final result, or nil if the match was already
-- over or `id` is not in it.
function Match:forfeit(id: any): RoundResult?
	if not self:_has(id) or self.phase == "over" then
		return nil
	end
	local winner = self:_other(id)
	local a, b = self.players[1], self.players[2]
	self.phase = "over"
	self.matchWinner = winner
	local missedOff = config().MissedOff
	local result: RoundResult = {
		round = self.round,
		speedIndex = self.speedIndex,
		halfPeriod = self.halfPeriod,
		winner = winner,
		loser = id,
		reason = "forfeit",
		offs = { [a] = missedOff, [b] = missedOff },
		xs = {},
		missed = { [a] = true, [b] = true },
		perfect = { [a] = false, [b] = false },
		wins = { [a] = self.wins[a], [b] = self.wins[b] },
		matchOver = true,
		matchWinner = winner,
		drawn = false,
	}
	table.insert(self.history, result)
	return result
end

return ClashRules
