--!nonstrict
-- Tower Stack Together rules, shared by client and server (R-0073). Two players build one tower. A block swings across the top; the
-- player whose turn it is drops it at a tick of the round (30 a second), and it lands where it hangs. Turns go player 1, player 2,
-- player 1 and so on (practice: every turn is player 1's). A drop near the middle of the tower is perfect (the wobble gauge falls 3
-- steps and the block grows back a little); a rough drop raises the gauge by 1 to 3 steps and the overhang is chopped off; a drop that
-- lands beside the tower, or a gauge at 12 steps, topples it. The gauge moves only on a drop and there is no timer.
-- The round is decided by the seed (the swing phase of each block) and the drops { tick }: the same seed and the same drops give the
-- same tower on every machine. The server judges every drop itself; the client uses this module to draw the same tower.
--
-- Positions are in units across the field (the middle is 0). Ticks count from the start of the round. Nothing here touches the
-- engine except Random, so Lune tests it.

local Config = require(script.Parent.Parent.Config)
local SeedMix = require(script.Parent.SeedMix)

local C = Config.TowerStack

local Sim = {}

local function round2(v: number): number
	return math.floor(v * 100 + 0.5) / 100
end

-- The swing phase of block number `n` (1 is the first block), 0 to 2 pi, from the seed.
function Sim.phase(seed: number, n: number): number
	return SeedMix.random(seed * 128 + n):NextNumber() * math.pi * 2
end

-- How fast block number `n` swings, in radians a second: it rises with the floors to a cap and stays there.
function Sim.omega(n: number): number
	return math.min(C.OmegaMax, C.Omega0 + (n - 1) * C.OmegaStep)
end

-- A fresh round. `solo` is practice: every turn is player 1's.
function Sim.new(seed: number, solo: boolean?)
	return {
		seed = seed,
		solo = solo == true,
		tower = {} :: { { x: number, w: number, perfect: boolean } }, -- the landed floors, bottom first
		top = { x = 0, w = C.BlockW }, -- the top of the tower: the table before the first floor
		floors = 0,
		gauge = 0,
		perfects = 0,
		startTick = C.FirstTicks, -- the tick at which the block now swinging entered
		lastTick = -1,
		drops = { 0, 0 }, -- drops that changed the round, by player
		toppled = false,
		done = false,
	}
end

-- Whose turn it is: 1 or 2.
function Sim.turn(s: any): number
	if s.solo then
		return 1
	end
	return s.floors % 2 + 1
end

-- The centre of the block now swinging at `tick`, or nil while it has not entered. It eases up to full speed over RampSeconds.
function Sim.blockX(s: any, tick: number): number?
	local age = (tick - s.startTick) / C.TickRate
	if age < 0 then
		return nil
	end
	local ramp = C.RampSeconds
	local omega = Sim.omega(s.floors + 1)
	local travelled = if age < ramp then omega * age * age / (2 * ramp) else omega * (age - ramp / 2)
	return round2(C.Amp * math.sin(Sim.phase(s.seed, s.floors + 1) + travelled))
end

-- How far the gauge rises for a drop `offset` units from the middle of the top block: 0 up to GoodFrac of a block, then one step for each
-- StepFrac more, at most MaxUp.
function Sim.gaugeUp(offset: number): number
	local frac = offset / C.BlockW
	if frac <= C.GoodFrac then
		return 0
	end
	return math.min(C.MaxUp, math.ceil((frac - C.GoodFrac) / C.StepFrac - 1e-9))
end

-- The wobble: the gauge as a share of full, 0 to 1 (the screen draws it in Gauge steps).
function Sim.wobble(s: any): number
	return s.gauge / C.Gauge
end

-- The stamp after a drop: the totals copied into its event.
local function stamp(s: any, e: any)
	e.floors, e.gauge, e.perfects, e.turn, e.startTick, e.toppled, e.done = s.floors, s.gauge, s.perfects, Sim.turn(s), s.startTick, s.toppled, s.done
	return e
end

-- A drop by `player` (1 or 2) at `tick`. Returns an event { kind, player, tick, x, offset, w, ... } where kind is "land" (a floor
-- joins), "perfect" (a floor joins, the gauge falls and the block grows back), "topple" (the round ends: `miss` is true when the block
-- landed beside the tower; otherwise the floor joined and the gauge is full) or "none" (not this player's turn, the block has not
-- entered yet, or a tick that is not later than the last drop: nothing changes).
function Sim.drop(s: any, player: number, tick: number)
	local e = { kind = "none", player = player, tick = tick, miss = false }
	if s.done or (player ~= 1 and player ~= 2) or player ~= Sim.turn(s) or tick < s.startTick or tick <= s.lastTick then
		return stamp(s, e)
	end
	local x = Sim.blockX(s, tick)
	if not x then
		return stamp(s, e)
	end
	s.lastTick = tick
	s.drops[player] += 1
	local offset = round2(math.abs(x - s.top.x))
	local w = s.top.w -- the swinging block is as wide as the top of the tower
	e.x, e.offset = x, offset
	local overlap = (s.top.w + w) / 2 - offset
	if overlap <= 0 then
		e.kind, e.miss, e.w = "topple", true, w
		s.toppled, s.done = true, true
		return stamp(s, e)
	end
	local perfect = offset <= C.PerfectUnits
	local nx, nw
	if perfect then
		nx, nw = s.top.x, math.min(C.BlockW, w + C.GrowBack)
		e.kind = "perfect"
		s.perfects += 1
		s.gauge = math.max(0, s.gauge - C.PerfectDown)
	else
		-- the overhang is chopped off; the tower settles to within Drift of the middle
		nw = math.max(C.MinW, math.floor(overlap + 0.5))
		local left, right = math.max(x - w / 2, s.top.x - s.top.w / 2), math.min(x + w / 2, s.top.x + s.top.w / 2)
		nx = math.clamp(round2((left + right) / 2), -C.Drift, C.Drift)
		e.kind = "land"
		s.gauge += Sim.gaugeUp(offset)
	end
	e.w, e.nx = nw, nx
	e.overhang = if perfect then 0 else round2(w - math.min(w, overlap)) -- the width chopped off
	e.side = if x < s.top.x then -1 else 1 -- the side the chopped piece falls to
	table.insert(s.tower, { x = nx, w = nw, perfect = perfect })
	s.top = { x = nx, w = nw }
	s.floors += 1
	s.startTick = tick + C.NextTicks
	if s.gauge >= C.Gauge then
		e.kind, e.miss = "topple", false
		s.toppled, s.done = true, true
	elseif s.floors >= C.MaxFloors then
		s.done = true
	end
	return stamp(s, e)
end

-- Whether a drop event changed the round (the idle gate counts these).
function Sim.changed(e: any): boolean
	return e.kind ~= "none"
end

-- The result of a round so far.
function Sim.result(s: any)
	return { floors = s.floors, perfects = s.perfects, toppled = s.toppled, done = s.done }
end

return Sim
