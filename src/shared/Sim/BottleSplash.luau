--!nonstrict
-- Bottle Splash Team rules, shared by client and server (R-0073). A round is decided by its seed and the taps of the two players. The seed
-- gives every bottle (which belt, whose, when it enters); a tap { id, t } at round time t splashes a bottle that is on its belt at t.
-- Blue bottles are player 1's, orange are player 2's, and a gold bottle (owner 0) needs both players within GoldWindow seconds: a double,
-- worth 2 splashes. A wave is WaveSplashes splashes. A miss and a bottle that floats past cost nothing.
-- The server runs this with its own judgement of each tap (a wider window, for lag); the client uses it to draw the same state.
-- Practice (one player): the pal half of a gold bottle starts lit, so one tap makes the double, and no bottle is orange.
--
-- Times are seconds since the round started. Nothing here touches the engine except Random, so Lune tests it.

local Config = require(script.Parent.Parent.Config)
local SeedMix = require(script.Parent.SeedMix)

local C = Config.BottleSplash

local Sim = {}

export type Bottle = { id: number, lane: number, owner: number, spawn: number }

local function round3(v: number): number
	return math.floor(v * 1000 + 0.5) / 1000
end

-- Every bottle of a round, in spawn order, from its seed. `lane` is 1 (moves right) or 2 (moves left). `owner` is 1, 2 or 0 (gold).
-- `solo` turns every orange bottle blue (one player has no pal to tap them).
function Sim.schedule(seed: number, solo: boolean?): { Bottle }
	local list: { Bottle } = {}
	for lane = 1, 2 do
		local rng = SeedMix.random(seed * 2 + lane)
		local t = C.FirstAt + (lane - 1) * C.LaneGap / 2
		while t < C.RoundSeconds do
			local r = rng:NextNumber()
			local owner = if r < C.GoldChance then 0 elseif rng:NextNumber() < 0.5 then 1 else 2
			if solo and owner == 2 then
				owner = 1
			end
			table.insert(list, { id = 0, lane = lane, owner = owner, spawn = round3(t) })
			t += C.LaneGap * rng:NextNumber(C.JitterLow, C.JitterHigh)
		end
	end
	table.sort(list, function(a, b)
		if a.spawn ~= b.spawn then
			return a.spawn < b.spawn
		end
		return a.lane < b.lane
	end)
	for i, b in list do
		b.id = i
	end
	return list
end

-- How far along its belt a bottle is at time t: 0 at the start, 1 at the end (outside 0..1 it is not on the belt).
function Sim.fraction(b: Bottle, t: number): number
	return (t - b.spawn) / C.BeltSeconds
end

-- Whether a bottle can be tapped at t: on its belt, a little in from both ends.
function Sim.onBelt(b: Bottle, t: number): boolean
	local f = Sim.fraction(b, t)
	return f >= C.EdgeSlack and f <= 1 - C.EdgeSlack
end

-- A fresh round. `slack` widens the gold window (the server passes Config LagSlack; a client passes 0 or nothing).
function Sim.new(seed: number, solo: boolean?, slack: number?)
	return {
		seed = seed,
		solo = solo == true,
		window = C.GoldWindow + (slack or 0),
		schedule = Sim.schedule(seed, solo),
		hit = {} :: { [number]: boolean }, -- bottle id -> splashed
		gold = {} :: { [number]: { p: number, t: number } }, -- gold bottle id -> its first tap (the lit half)
		splashes = 0,
		doubles = 0,
		waves = 0,
		fill = 0, -- splashes toward the next wave
		taps = { 0, 0 }, -- taps that changed something, by player
		done = false,
	}
end

-- A tap by `player` (1 or 2) on bottle `id` at round time t. Returns an event: { kind, id, player, t, splashes, doubles, waves, fill,
-- wave } where kind is "splash", "gold1" (the first half of a double is lit), "double", "theirs" (the other player's colour: nothing
-- happens) or "none" (not a bottle, already splashed, off the belt, or a repeat of the lit half). `wave` is true when this tap finished
-- a wave. Only "splash", "gold1" and "double" change the round.
function Sim.tap(s: any, player: number, id: number, t: number)
	local e = { kind = "none", id = id, player = player, t = t, wave = false }
	local b = if type(id) == "number" then s.schedule[id] else nil
	if s.done or not b or s.hit[id] or (player ~= 1 and player ~= 2) or not Sim.onBelt(b, t) then
		return Sim.stamp(s, e)
	end
	local add = 0
	if b.owner == 0 then
		local first = s.gold[id]
		if s.solo or (first and math.abs(t - first.t) <= s.window and first.p ~= player) then
			e.kind, add = "double", 2 -- practice: the pal half is lit already
		elseif first and first.p == player and t - first.t <= s.window then
			return Sim.stamp(s, e) -- the same player again inside the window: nothing new
		else
			s.gold[id] = { p = player, t = t } -- a first tap, or one after the window closed: the lit half starts again
			e.kind = "gold1"
		end
	elseif b.owner == player then
		e.kind, add = "splash", 1
	else
		e.kind = "theirs"
	end
	if e.kind == "splash" or e.kind == "double" then
		s.hit[id] = true
		s.gold[id] = nil
		s.splashes += add
		if e.kind == "double" then
			s.doubles += 1
		end
		s.fill += add
		while s.fill >= C.WaveSplashes and s.waves < C.Waves do
			s.fill -= C.WaveSplashes
			s.waves += 1
			e.wave = true
		end
		if s.waves >= C.Waves then
			s.fill = 0
			s.done = true
		end
	end
	if e.kind == "splash" or e.kind == "double" or e.kind == "gold1" then
		s.taps[player] += 1
	end
	return Sim.stamp(s, e)
end

-- The totals after a tap, copied into its event.
function Sim.stamp(s: any, e: any)
	e.splashes, e.doubles, e.waves, e.fill = s.splashes, s.doubles, s.waves, s.fill
	return e
end

-- Whether a tap event changed the round (the idle gate counts these).
function Sim.changed(e: any): boolean
	return e.kind == "splash" or e.kind == "double" or e.kind == "gold1"
end

-- The result of a round so far.
function Sim.result(s: any)
	return { waves = s.waves, splashes = s.splashes, doubles = s.doubles, done = s.done }
end

return Sim
