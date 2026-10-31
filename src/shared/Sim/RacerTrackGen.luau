--!nonstrict
-- Builds a Mountain Racers track from a seed, so every race is a new run
-- down the mountain. Everyone in a race, and the server, call generate(seed)
-- with the same seed and get the same track, in the format Sim/Racer takes.
--
-- A track is rows of obstacles ("segments") along the road, each at least
-- MinRowGap apart, so every row can be passed on its own before the next
-- arrives. Only after EasyDistance do the harder kinds (narrow passes, three
-- log gaps, slaloms, ramp-over-log, boosts between rocks) appear. The road is
-- as long as a clean run takes TargetSeconds at the Sim's speed curve.
--
-- Obstacle formats are in Sim/RacerTrack. Gameplay is straight, so there are
-- no lateral offsets to join; the corridor is the road's halfWidth.

local Config = require(script.Parent.Parent.Config)
local DefaultTrack = require(script.Parent.RacerTrack)
local SeedMix = require(script.Parent.SeedMix)

local C = Config.MountainRacers
local G = C.Gen
local HALF = 12 -- road half width, as in the hand-made track
local DT = 1 / C.TickRate

local Gen = {}

-- How long a run with no crashes takes to cover `length`, following the Sim's
-- speed curve (boosts and bumps ignored).
function Gen.cleanSeconds(length: number): number
	local d, speed, ticks = 0, C.BaseSpeed, 0
	while d < length do
		local base = C.BaseSpeed + (C.MaxSpeed - C.BaseSpeed) * math.clamp(d / C.RampDistance, 0, 1)
		speed += math.clamp(base - speed, -C.SpeedEase * DT, C.SpeedEase * DT)
		d += speed * DT
		ticks += 1
	end
	return ticks / C.TickRate
end

-- The road length (to the nearest 10) whose clean run takes `seconds`.
function Gen.lengthFor(seconds: number): number
	local lo, hi = 500, 20000
	for _ = 1, 30 do
		local mid = (lo + hi) / 2
		if Gen.cleanSeconds(mid) < seconds then
			lo = mid
		else
			hi = mid
		end
	end
	return math.floor(hi / 10 + 0.5) * 10
end

local function rngFor(seed: number, index: number): Random
	return SeedMix.random(seed * 1000 + index)
end

local function round1(v: number): number
	return math.floor(v * 10 + 0.5) / 10
end

-- A free lane at least `gap` wide fits a car with room to spare.
local function pickGap(rng: Random, lo: number, hi: number): number
	return round1(rng:NextNumber(lo, hi))
end

-- Segment kinds ---------------------------------------------------------------
-- Each adds obstacles at distances from `d` and returns how far the row reaches.

local KINDS = {}

function KINDS.rock_single(out, d, rng)
	table.insert(out, { "rock", d, round1(rng:NextNumber(-8, 8)), round1(rng:NextNumber(1.6, 2.4)) })
	return 0
end

-- Two rocks with a lane between them wide enough to drive through.
function KINDS.rock_pair(out, d, rng)
	local r1, r2 = round1(rng:NextNumber(1.6, 2.2)), round1(rng:NextNumber(1.6, 2.2))
	local x1 = round1(rng:NextNumber(-9, -3))
	local x2 = round1(x1 + r1 + r2 + pickGap(rng, 4.5, 7))
	x2 = math.min(x2, HALF - r2)
	table.insert(out, { "rock", d, x1, r1 })
	table.insert(out, { "rock", d, x2, r2 })
	return 0
end

-- A log across the road with one gap.
function KINDS.log_gap(out, d, rng)
	local gap = pickGap(rng, 6, 9)
	local center = round1(rng:NextNumber(-HALF + gap / 2 + 0.5, HALF - gap / 2 - 0.5))
	table.insert(out, { "log", d, -HALF, round1(center - gap / 2) })
	table.insert(out, { "log", d, round1(center + gap / 2), HALF })
	return 0
end

-- Three logs, two gaps (hard).
function KINDS.log_two_gaps(out, d, rng)
	local g1, g2 = pickGap(rng, 4.5, 6), pickGap(rng, 4.5, 6)
	local logW = round1(rng:NextNumber(3, 5))
	local total = g1 + g2 + logW
	local left = round1(rng:NextNumber(-HALF + 1.5, HALF - total - 1.5 - 3))
	table.insert(out, { "log", d, -HALF, left })
	table.insert(out, { "log", d, round1(left + g1), round1(left + g1 + logW) })
	table.insert(out, { "log", d, round1(left + g1 + logW + g2), HALF })
	return 0
end

function KINDS.bump_row(out, d, rng)
	local full = rng:NextNumber() < 0.5
	if full then
		table.insert(out, { "bump", d, -HALF, HALF })
	else
		local x0 = round1(rng:NextNumber(-HALF, 0))
		table.insert(out, { "bump", d, x0, round1(x0 + rng:NextNumber(6, 12)) })
	end
	return 0
end

-- A boost strip at one edge: free speed, no risk.
function KINDS.boost_edge(out, d, rng)
	local left = rng:NextNumber() < 0.5
	table.insert(out, { "boost", d, if left then -10 else 5, if left then -5 else 10, 30 })
	return 0
end

-- Two big rocks leaving a narrow lane.
function KINDS.narrow_pass(out, d, rng)
	local gap = pickGap(rng, 5.5, 7.5)
	local r = 4
	local shift = round1(rng:NextNumber(-1.5, 1.5))
	local edge = gap / 2 + r
	table.insert(out, { "rock", d, round1(-edge + shift), r })
	table.insert(out, { "rock", d, round1(edge + shift), r })
	return 0
end

-- Rocks 40 apart, left and right in turn.
function KINDS.slalom(out, d, rng)
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	for k = 0, 2 do
		table.insert(out, { "rock", d + k * 40, round1(side * (5 + rng:NextNumber(0, 2))), round1(rng:NextNumber(1.8, 2.4)) })
		side = -side
	end
	return 80
end

-- A ramp over a log that spans the road: miss the ramp and you crash.
function KINDS.ramp_log(out, d, rng)
	local x0 = round1(rng:NextNumber(-8, -4))
	table.insert(out, { "ramp", d, x0, round1(x0 + 12) })
	table.insert(out, { "log", d + 25, -HALF, HALF })
	return 25
end

-- A boost strip between two rocks (a tight lane, a speed reward).
function KINDS.boost_between(out, d, rng)
	local c = round1(rng:NextNumber(-3, 3))
	table.insert(out, { "boost", d, round1(c - 1.5), round1(c + 1.5), 30 })
	table.insert(out, { "rock", d + 20, round1(c - 3.7), 1.6 })
	table.insert(out, { "rock", d + 20, round1(c + 3.7), 1.6 })
	return 20
end

local function pickKind(rng: Random, weights: { [string]: number }): string
	local names = {}
	for name in weights do
		table.insert(names, name)
	end
	table.sort(names) -- pairs order isn't stable, so fix it
	local total = 0
	for _, name in names do
		total += weights[name]
	end
	local roll = rng:NextNumber() * total
	for _, name in names do
		roll -= weights[name]
		if roll <= 0 then
			return name
		end
	end
	return names[#names]
end

-- Building -------------------------------------------------------------------

function Gen.generate(seed: number): any
	local length = Gen.lengthFor(G.TargetSeconds)
	local obstacles = {}
	local d = G.StartGap
	local index = 0
	while d + 80 < length - G.FinishStraight do -- the longest row reaches 80 on
		index += 1
		local rng = rngFor(seed, index)
		local weights = if d < G.EasyDistance then G.Weights.easy else G.Weights.hard
		local reach = KINDS[pickKind(rng, weights)](obstacles, d, rng)
		d += reach + G.MinRowGap + round1(rng:NextNumber(0, G.RowGapExtra))
	end
	-- The finish straight: two boost strips and a last rock, as in the hand-made track.
	table.insert(obstacles, { "boost", length - 200, -10, -5, 40 })
	table.insert(obstacles, { "boost", length - 200, 5, 10, 40 })
	table.insert(obstacles, { "rock", length - 120, 0, 2 })
	local track = { length = length, halfWidth = HALF, obstacles = obstacles }
	if not Gen.passable(track) then
		return DefaultTrack
	end
	return track
end

-- Checks ---------------------------------------------------------------------

-- Every obstacle sits inside the road.
function Gen.inCorridor(track: any): boolean
	for _, o in track.obstacles do
		if o[1] == "rock" then
			if math.abs(o[3]) > track.halfWidth then
				return false
			end
		elseif o[3] < -track.halfWidth - 1e-6 or o[4] > track.halfWidth + 1e-6 then
			return false
		end
	end
	return true
end

-- Obstacles within this distance of each other must be passed together.
local CLUSTER = 8

-- True if every row of obstacles leaves a lane the car can drive through: the
-- road's free width (after taking out each obstacle and the car's half width
-- on either side) is at least PassMargin. Logs a ramp is jumping over don't
-- count. Rows are MinRowGap apart or more, so the car can reach each one.
function Gen.passable(track: any): boolean
	local hw = C.CarHalfWidth
	local obstacles = track.obstacles
	local reach = track.halfWidth - hw -- the car's centre ranges over -reach..reach
	local i = 1
	while i <= #obstacles do
		-- Gather a cluster of obstacles close together along the road
		local cluster = {}
		local j = i
		while j <= #obstacles and obstacles[j][2] - obstacles[i][2] <= CLUSTER do
			table.insert(cluster, obstacles[j])
			j += 1
		end
		local blocked = {}
		for _, o in cluster do
			if o[1] == "rock" then
				table.insert(blocked, { o[3] - o[4] - hw, o[3] + o[4] + hw })
			elseif o[1] == "log" then
				local jumped = false
				for _, r in obstacles do
					if r[1] == "ramp" and o[2] - r[2] > 0 and o[2] - r[2] <= 40 and r[4] - r[3] >= 6 then
						jumped = true
					end
				end
				if not jumped then
					table.insert(blocked, { o[3] - hw, o[4] + hw })
				end
			end
		end
		table.sort(blocked, function(a, b)
			return a[1] < b[1]
		end)
		local free, cursor = 0, -reach
		for _, b in blocked do
			if b[1] > cursor then
				free = math.max(free, math.min(b[1], reach) - cursor)
			end
			cursor = math.max(cursor, b[2])
		end
		free = math.max(free, reach - cursor)
		if #blocked > 0 and free < G.PassMargin then
			return false
		end
		i = j
	end
	return true
end

-- A number that is the same for the same track on both sides, to compare in logs.
function Gen.checksum(track: any): number
	local h = 17
	local function add(v: any)
		if type(v) == "number" then
			h = (h * 31 + math.floor(v * 100 + 0.5)) % 2147483629
		elseif type(v) == "string" then
			for k = 1, #v do
				h = (h * 31 + string.byte(v, k)) % 2147483629
			end
		elseif type(v) == "table" then
			for _, item in v do
				add(item)
			end
		end
	end
	add(track.length)
	add(track.halfWidth)
	add(track.obstacles)
	return h
end

return Gen
