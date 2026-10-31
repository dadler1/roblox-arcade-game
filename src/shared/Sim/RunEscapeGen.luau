--!nonstrict
-- Builds a Run and Escape level from a seed, so every round is a new course.
-- Both the server and the client call generate(seed), so they get the same
-- level; the server stays the authority on the score by replaying inputs
-- against its own copy.
--
-- A level is a start piece, hand-made chunks picked by difficulty tier, and
-- the exit piece. Chunks are cut from the hand-made course
-- (Sim/RunEscapeLevel) plus a few new ones. Every chunk begins and ends on
-- solid ground at the floor height (its sockets), so any two chunks join
-- without a gap, and a pure reachable() check confirms every gap and ledge is
-- within the Sim's own jump physics.
--
-- Units are blocks, as in RunEscape. Chunk coordinates start at 0.

local Config = require(script.Parent.Parent.Config)
local DefaultLevel = require(script.Parent.RunEscapeLevel)
local SeedMix = require(script.Parent.SeedMix)

local C = Config.RunEscape
local G = C.Gen

local Gen = {}

-- { id, tier, weight, length, ground, platforms, movers, crushers, bots, tokens }.
-- Hazards stay 8+ blocks from a chunk's start, where a respawn drops you.
local START = {
	id = "start",
	length = 30,
	ground = { { -10, 30 } },
	tokens = { { 10, 0.8, 1 }, { 12, 0.8, 1 }, { 14, 0.8, 1 }, { 24, 0.8, 1 }, { 26, 0.8, 1 } },
}

-- The exit: a gap, a crusher and a bot before the doors at x = 52.
local FINISH = {
	id = "finish",
	length = 62,
	door = 52,
	ground = { { 0, 26 }, { 30, 62 } },
	crushers = { { 14, 3, 0.5 }, { 42, 3, 1.5 } },
	bots = { { "vac", 34, 46, 0, 4 } },
	tokens = { { 14, 0.8, 3 }, { 28, 3.2, 2 }, { 33, 0.8, 1 }, { 37, 0.8, 1 }, { 46, 4, 3 } },
}

local CHUNKS = {
	{
		id = "flat_run",
		tier = 1,
		weight = 2,
		length = 36,
		ground = { { 0, 36 } },
		tokens = { { 8, 0.8, 1 }, { 11, 0.8, 1 }, { 14, 0.8, 1 }, { 22, 0.8, 1 }, { 25, 0.8, 1 }, { 28, 0.8, 1 } },
	},
	{
		id = "small_gaps",
		tier = 1,
		weight = 2,
		length = 48,
		ground = { { 0, 14 }, { 17, 30 }, { 33, 48 } },
		tokens = { { 8, 0.8, 1 }, { 15.5, 3, 2 }, { 24, 0.8, 1 }, { 31.5, 3, 2 }, { 40, 0.8, 1 } },
	},
	{
		id = "step_up",
		tier = 1,
		weight = 2,
		length = 40,
		ground = { { 0, 40 } },
		platforms = { { 12, 17, 1.5 }, { 22, 27, 2.5 } },
		tokens = { { 14.5, 2.3, 2 }, { 24.5, 3.3, 2 }, { 8, 0.8, 1 }, { 33, 0.8, 1 } },
	},
	{
		id = "bots_alley",
		tier = 2,
		weight = 2,
		length = 52,
		ground = { { 0, 52 } },
		bots = { { "vac", 8, 22, 0, 3 }, { "vac", 26, 46, 0, 3.5 }, { "drone", 30, 42, 2.6, 2 } },
		tokens = { { 12, 0.8, 1 }, { 14, 0.8, 1 }, { 16, 0.8, 1 }, { 36, 3.5, 2 }, { 48, 0.8, 1 } },
	},
	{
		id = "wide_gaps",
		tier = 2,
		weight = 2,
		length = 50,
		ground = { { 0, 12 }, { 16, 28 }, { 33, 50 } },
		tokens = { { 14, 3.4, 2 }, { 30.5, 3.6, 2 }, { 20, 0.8, 1 }, { 42, 0.8, 1 } },
	},
	{
		id = "crusher_pair",
		tier = 2,
		weight = 2,
		length = 46,
		ground = { { 0, 46 } },
		crushers = { { 12, 3, 0 }, { 28, 3, 1.5 } },
		tokens = { { 12, 0.8, 3 }, { 28, 0.8, 3 }, { 40, 0.8, 1 } },
	},
	{
		id = "pit_platforms",
		tier = 2,
		weight = 2,
		length = 40,
		ground = { { 0, 10 }, { 30, 40 } },
		platforms = { { 13, 18, 1.5 }, { 21, 26, 2.5 } },
		tokens = { { 15.5, 2.3, 2 }, { 23.5, 3.3, 2 }, { 35, 0.8, 1 } },
	},
	{
		id = "long_jump",
		tier = 3,
		weight = 2,
		length = 44,
		ground = { { 0, 14 }, { 20, 44 } },
		tokens = { { 17, 4, 3 }, { 28, 0.8, 1 }, { 32, 0.8, 1 }, { 36, 0.8, 1 } },
	},
	{
		id = "mover_pit",
		tier = 3,
		weight = 2,
		length = 46,
		ground = { { 0, 8 }, { 38, 46 } },
		platforms = { { 11, 16, 1.5 }, { 27, 32, 2.5 } },
		movers = { { 19, 23, 2, 0, 1.2, 2.4 } },
		tokens = { { 13.5, 2.3, 2 }, { 21, 5, 3 }, { 29.5, 3.3, 2 }, { 42, 0.8, 1 } },
	},
	{
		id = "high_route",
		tier = 3,
		weight = 2,
		length = 42,
		ground = { { 0, 42 } },
		platforms = { { 4, 8, 3 }, { 11, 17, 5.5 }, { 20, 25, 7.5 } },
		tokens = { { 6, 4, 3 }, { 14, 6.5, 4 }, { 22, 8.5, 4 }, { 24, 8.5, 4 }, { 12, 0.8, 1 }, { 28, 0.8, 1 }, { 32, 0.8, 1 }, { 36, 0.8, 1 } },
	},
	{
		id = "gauntlet",
		tier = 3,
		weight = 2,
		length = 46,
		ground = { { 0, 46 } },
		bots = { { "vac", 8, 22, 0, 4 }, { "drone", 12, 26, 3, 2.5 }, { "vac", 28, 44, 0, 4.5 }, { "drone", 30, 44, 2.6, 3 } },
		tokens = { { 17, 0.8, 1 }, { 19, 0.8, 1 }, { 27, 3.6, 3 }, { 40, 0.8, 1 } },
	},
}

Gen.Chunks = CHUNKS
Gen.Start = START
Gen.Finish = FINISH

-- Jump physics ---------------------------------------------------------------

local DT = 1 / C.TickRate

-- The horizontal distance a jump covers (at the default run speed) before it
-- comes down to `dy` blocks above the take-off height, or nil if it never gets
-- that high. A margin covers coyote time and imperfect timing.
function Gen.jumpReach(dy: number): number?
	local y, vy, t = 0, C.JumpSpeed, 0
	local apex = 0
	local landed: number? = nil
	while t < 5 do
		local g = if vy > 0 and t < C.JumpHoldSeconds then C.HoldGravity else C.Gravity
		vy -= g * DT
		y += vy * DT
		t += DT
		apex = math.max(apex, y)
		if vy < 0 and y <= dy then
			landed = t
			break
		end
	end
	if not landed or apex < dy / G.HeightMargin then
		return nil
	end
	return landed * C.RunSpeed * G.ReachMargin
end

-- Every surface a runner can stand on: { x0, x1, top, wobble }. A mover
-- counts only where it always is, and its height swing is added to any
-- jump to or from it.
local function surfacesOf(level: any): { { number } }
	local out = {}
	for _, g in level.ground do
		table.insert(out, { g[1], g[2], 0, 0 })
	end
	for _, p in level.platforms do
		table.insert(out, { p[1], p[2], p[3], 0 })
	end
	for _, m in level.movers do
		local x0, x1 = m[1] + math.abs(m[4]), m[2] - math.abs(m[4])
		if x1 <= x0 then
			x0, x1 = (m[1] + m[2]) / 2 - 0.5, (m[1] + m[2]) / 2 + 0.5
		end
		table.insert(out, { x0, x1, m[3], m[5] })
	end
	return out
end

-- True if a runner who only moves right can get from the start to the doors:
-- every gap and ledge between the surfaces is within jump reach.
function Gen.reachable(level: any): boolean
	local surfaces = surfacesOf(level)
	local startX = level.checkpoints[1] + 0.5
	local seen, queue = {}, {}
	for i, s in surfaces do
		if s[1] <= startX and startX <= s[2] and s[3] == 0 then
			seen[i] = true
			table.insert(queue, i)
		end
	end
	local head = 1
	while head <= #queue do
		local a = surfaces[queue[head]]
		head += 1
		if a[1] <= level.door and level.door <= a[2] then
			return true
		end
		for i, b in surfaces do
			if not seen[i] and b[2] > a[2] then
				local gap = math.max(0, b[1] - a[2])
				local reach = Gen.jumpReach(b[3] - a[3] + a[4] + b[4])
				if reach and gap <= reach then
					seen[i] = true
					table.insert(queue, i)
				end
			end
		end
	end
	return false
end

-- The most points the tokens are worth (bronze 1 .. rainbow 4).
function Gen.tokenPoints(level: any): number
	local total = 0
	for _, tok in level.tokens do
		total += C.TokenPoints[tok[3]]
	end
	return total
end

-- Building -------------------------------------------------------------------

-- One Random per chunk, from the seed, the attempt and the chunk index. The
-- number is scrambled first so neighbouring seeds and indexes don't give
-- neighbouring results.
local function rngFor(seed: number, attempt: number, index: number): Random
	return SeedMix.random((seed + attempt * 104729) * 1000 + index)
end

local function pickChunk(rng: Random, tier: number, previous: string?): any
	local pool, total = {}, 0
	for _, c in CHUNKS do
		if c.tier == tier and c.id ~= previous then
			table.insert(pool, c)
			total += c.weight
		end
	end
	local roll = rng:NextNumber() * total
	for _, c in pool do
		roll -= c.weight
		if roll <= 0 then
			return c
		end
	end
	return pool[#pool]
end

local function tierAt(k: number): number
	local list = G.TierAt
	return list[math.min(k, #list)]
end

-- Adds a chunk's contents to the level, `x` blocks along.
local function place(level: any, chunk: any, x: number)
	for _, g in chunk.ground do
		local last = level.ground[#level.ground]
		if last and math.abs(last[2] - (g[1] + x)) < 1e-6 then
			last[2] = g[2] + x -- the chunks meet on solid ground: one surface
		else
			table.insert(level.ground, { g[1] + x, g[2] + x })
		end
	end
	for _, p in chunk.platforms or {} do
		table.insert(level.platforms, { p[1] + x, p[2] + x, p[3] })
	end
	for _, m in chunk.movers or {} do
		table.insert(level.movers, { m[1] + x, m[2] + x, m[3], m[4], m[5], m[6] })
	end
	for _, c in chunk.crushers or {} do
		table.insert(level.crushers, { c[1] + x, c[2], c[3] })
	end
	for _, b in chunk.bots or {} do
		table.insert(level.bots, { b[1], b[2] + x, b[3] + x, b[4], b[5] })
	end
	for _, tok in chunk.tokens or {} do
		table.insert(level.tokens, { tok[1] + x, tok[2], tok[3] })
	end
end

local function build(seed: number, attempt: number): any
	local count = rngFor(seed, attempt, 0):NextInteger(G.MinChunks, G.MaxChunks)
	local level = { door = 0, checkpoints = { 0 }, ground = {}, platforms = {}, movers = {}, crushers = {}, bots = {}, tokens = {} }
	local x = 0
	place(level, START, x)
	x += START.length
	local previous: string? = nil
	for i = 2, count - 1 do
		local chunk = pickChunk(rngFor(seed, attempt, i), tierAt(i - 1), previous)
		previous = chunk.id
		if i % 2 == 1 then
			table.insert(level.checkpoints, x)
		end
		place(level, chunk, x)
		x += chunk.length
	end
	table.insert(level.checkpoints, x)
	place(level, FINISH, x)
	level.door = x + FINISH.door
	return level
end

-- The level for a seed. A level is rebuilt (with another attempt number, still
-- a function of the seed) until it is reachable and its tokens are worth a fair
-- amount; the hand-made course is the last resort.
function Gen.generate(seed: number): any
	for attempt = 0, G.MaxRetries do
		local level = build(seed, attempt)
		local points = Gen.tokenPoints(level)
		if points >= G.TokenPointsMin and points <= G.TokenPointsMax and level.door >= G.DoorMin and level.door <= G.DoorMax and Gen.reachable(level) then
			return level
		end
	end
	return DefaultLevel
end

-- A number that is the same for the same level on both sides, to compare in logs.
function Gen.checksum(level: any): number
	local h = 17
	local function add(v: any)
		if type(v) == "number" then
			h = (h * 31 + math.floor(v * 100 + 0.5)) % 2147483629
		elseif type(v) == "string" then
			for i = 1, #v do
				h = (h * 31 + string.byte(v, i)) % 2147483629
			end
		elseif type(v) == "table" then
			for _, item in v do
				add(item)
			end
		end
	end
	add(level.door)
	for _, key in { "checkpoints", "ground", "platforms", "movers", "crushers", "bots", "tokens" } do
		add(key)
		add(level[key])
	end
	return h
end

return Gen
