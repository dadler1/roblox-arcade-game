--!nonstrict
-- Mole Mallet rules, shared by client and server (R-0073). A round is fully decided by its seed plus the player's taps: the seed gives
-- the schedule (which hole, which kind, when, for how long), and a tap { t, hole } at round time t boops whatever is up in that hole.
-- The client predicts with this module and the server replays the reported taps with it, so both count the same score.
--
-- Times are seconds since the round started. Nothing here touches the engine except Random, so Lune tests it.

local Config = require(script.Parent.Parent.Config)

local C = Config.MoleMallet

local Sim = {}

export type Riser = { t: number, hole: number, kind: string, up: number }
export type Result = { score: number, moles: number, golds: number, cats: number, taps: number, bestCombo: number }

local function round3(v: number): number
	return math.floor(v * 1000 + 0.5) / 1000
end

-- Everything that will rise in a round, from its seed: a list in time order. Kind is "mole", "gold" or "cat". A hole is empty for
-- RestSeconds between two risers, so at most one riser is up in a hole at any time.
function Sim.schedule(seed: number): { Riser }
	local rng = Random.new(seed)
	local list: { Riser } = {}
	local busyUntil: { [number]: number } = {}
	local t = C.FirstAt
	while t < C.RoundSeconds - 0.4 do
		local p = t / C.RoundSeconds
		local gap = C.StartGap + (C.EndGap - C.StartGap) * p
		local up = C.StartUp + (C.EndUp - C.StartUp) * p
		local free = {}
		for hole = 1, C.Holes do
			if (busyUntil[hole] or -1) + C.RestSeconds <= t then
				table.insert(free, hole)
			end
		end
		if #free > 0 then
			local hole = free[rng:NextInteger(1, #free)]
			local r = rng:NextNumber()
			local kind = if r < C.CatChance then "cat" elseif r < C.CatChance + C.GoldenChance then "gold" else "mole"
			local riser = { t = round3(t), hole = hole, kind = kind, up = round3(up) }
			table.insert(list, riser)
			busyUntil[hole] = riser.t + riser.up
		end
		t += gap * rng:NextNumber(C.JitterLow, C.JitterHigh)
	end
	return list
end

-- A fresh round: the schedule, which risers are done, and the counts.
function Sim.new(seed: number)
	return {
		seed = seed,
		schedule = Sim.schedule(seed),
		hit = {} :: { [number]: boolean }, -- riser index -> already tapped
		score = 0, -- boops: a mole is MolePoints, a gold mole GoldenPoints
		moles = 0,
		golds = 0,
		cats = 0,
		taps = 0,
		combo = 0,
		bestCombo = 0,
	}
end

-- The riser that is up in `hole` at time t (even one already tapped), or nil.
function Sim.riserAt(schedule: { Riser }, hole: number, t: number): (number?, Riser?)
	for i, r in schedule do
		if r.t > t then
			break
		end
		if r.hole == hole and t <= r.t + r.up then
			return i, r
		end
	end
	return nil, nil
end

-- One tap. Returns an event: { kind = "boop" | "gold" | "cat" | "miss", index, hole, points, combo, comboUp }.
-- A mole or a cat counts once; a second tap on it is a miss (a miss costs nothing). A cat ends the combo and takes no points.
function Sim.tap(s: any, t: number, hole: number)
	s.taps += 1
	local index, riser = Sim.riserAt(s.schedule, hole, t)
	if not riser or s.hit[index] then
		return { kind = "miss", hole = hole, combo = s.combo }
	end
	s.hit[index] = true
	if riser.kind == "cat" then
		s.cats += 1
		s.combo = 0
		return { kind = "cat", index = index, hole = hole, points = 0, combo = 0 }
	end
	local gold = riser.kind == "gold"
	local points = if gold then C.GoldenPoints else C.MolePoints
	s.score += points
	if gold then
		s.golds += 1
	else
		s.moles += 1
	end
	s.combo += 1
	s.bestCombo = math.max(s.bestCombo, s.combo)
	return {
		kind = if gold then "gold" else "boop",
		index = index,
		hole = hole,
		points = points,
		combo = s.combo,
		comboUp = s.combo % C.ComboEvery == 0,
	}
end

-- Replays a list of taps ({ t, hole }, in time order) up to round time `upTo` and returns the result.
function Sim.replay(taps: { { number } }, upTo: number, seed: number): Result
	local s = Sim.new(seed)
	local limit = math.min(upTo, C.RoundSeconds)
	for _, tap in taps do
		if tap[1] > limit then
			break
		end
		Sim.tap(s, tap[1], tap[2])
	end
	return Sim.result(s)
end

function Sim.result(s: any): Result
	return { score = s.score, moles = s.moles, golds = s.golds, cats = s.cats, taps = s.taps, bestCombo = s.bestCombo }
end

-- The most boops a round can give (every mole and gold mole tapped): no list of taps can score more.
function Sim.maxScore(seed: number): number
	local total = 0
	for _, r in Sim.schedule(seed) do
		if r.kind == "gold" then
			total += C.GoldenPoints
		elseif r.kind == "mole" then
			total += C.MolePoints
		end
	end
	return total
end

return Sim
