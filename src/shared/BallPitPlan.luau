--!nonstrict
-- The Party Room's ball pit as data and maths (card ball-pit, R-0045), pure so Lune can test it. server/BallPitBuild builds
-- `parts`, client/BallPit wades the local avatar with `wade` and `stepSink`, server/BallPitService counts visits with `newVisit`.
--
-- The pit is a square of `size` studs round (x, z): a 1-stud kerb ring, an inside ("inner") square, and a deep zone where the sink
-- is full. Depth is an illusion: inside the kerb the client lowers its own HipHeight by up to SinkDepth, ramping over ShallowBand
-- studs from the inner edge, and the opaque bed (top at SurfaceY) hides the legs. Pit floor stays the venue's floor at y 0.

local Config = require(script.Parent.Config)

local BallPitPlan = {}

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

-- The pit's geometry from VenueLayout's `ballPit` entry ({ x, z, size }).
function BallPitPlan.geometry(entry: any, cfg: any?): any
	local c = cfg or Config.BallPit
	local half = entry.size / 2
	local inner = half - c.KerbWidth
	return {
		x = entry.x,
		z = entry.z,
		size = entry.size,
		half = half, -- to the kerb's outer face
		innerHalf = inner, -- to the kerb's inner face
		deepHalf = inner - c.ShallowBand, -- the deep zone, where the sink is full
	}
end

-- Within the outer square, grown by `margin` studs on every side.
function BallPitPlan.inOuter(g: any, x: number, z: number, margin: number?): boolean
	local m = margin or 0
	return math.abs(x - g.x) <= g.half + m and math.abs(z - g.z) <= g.half + m
end

-- Strictly inside the kerb's inner face: where the player wades.
function BallPitPlan.inInner(g: any, x: number, z: number): boolean
	return math.abs(x - g.x) < g.innerHalf and math.abs(z - g.z) < g.innerHalf
end

-- Studs from the inner face towards the middle (negative outside the kerb).
function BallPitPlan.edgeDistance(g: any, x: number, z: number): number
	return g.innerHalf - math.max(math.abs(x - g.x), math.abs(z - g.z))
end

-- 0 at the inner face, 1 from ShallowBand studs in; smooth, so the avatar never lurches.
function BallPitPlan.depthFraction(g: any, x: number, z: number, cfg: any?): number
	local c = cfg or Config.BallPit
	local f = clamp(BallPitPlan.edgeDistance(g, x, z) / c.ShallowBand, 0, 1)
	return f * f * (3 - 2 * f)
end

-- How far the avatar sinks at (x, z), in studs.
function BallPitPlan.sinkAt(g: any, x: number, z: number, cfg: any?): number
	local c = cfg or Config.BallPit
	return c.SinkDepth * BallPitPlan.depthFraction(g, x, z, c)
end

-- Walk speed multiplier at (x, z): the wade inside the kerb, 1 elsewhere. Sprint and perks multiply on top of it.
function BallPitPlan.speedAt(g: any, x: number, z: number, cfg: any?): number
	local c = cfg or Config.BallPit
	return if BallPitPlan.inInner(g, x, z) then c.WadeSpeedMultiplier else 1
end

-- The HipHeight for `base` after sinking `sink` studs: never below MinHipHeight, and never raised above what the avatar had.
function BallPitPlan.hipFor(base: number, sink: number, cfg: any?): number
	local c = cfg or Config.BallPit
	return math.min(base, math.max(c.MinHipHeight, base - sink))
end

-- What the local avatar should be doing this frame.
--   input = { x, z, r15 = bool, sitting = bool, inGame = bool, alive = bool, moved = studs since the last frame }
-- Returns { sink = target studs, speed = multiplier, instant = true when the height must be put back at once }.
-- Sitting, a game, a dead or missing avatar and a move of RestoreTeleportStuds or more restore at once; leaving the kerb just
-- lets the sink ramp back down over SinkTweenSeconds (under the 0.3 s the card allows).
function BallPitPlan.wade(g: any, input: any, cfg: any?): any
	local c = cfg or Config.BallPit
	if input.sitting or input.inGame or not input.alive or (input.moved or 0) >= c.RestoreTeleportStuds then
		return { sink = 0, speed = 1, instant = true }
	end
	local sink = if input.r15 then BallPitPlan.sinkAt(g, input.x, input.z, c) else 0 -- R6 gets no sink, only the slower wade
	return { sink = sink, speed = BallPitPlan.speedAt(g, input.x, input.z, c), instant = false }
end

-- Moves `current` towards `target` by at most SinkDepth / SinkTweenSeconds per second going in, and RiseFactor times that coming
-- out: a wading avatar crosses the 1.5-stud shallow band in about 0.12 s, so the rise has to keep up with it or the avatar
-- reaches the kerb still sunk and stalls stepping out.
function BallPitPlan.stepSink(current: number, target: number, dt: number, cfg: any?): number
	local c = cfg or Config.BallPit
	local step = c.SinkDepth / c.SinkTweenSeconds * dt
	if current < target then
		return math.min(target, current + step)
	end
	return math.max(target, current - step * c.RiseFactor)
end

-- Park-Miller: small enough that the product stays exact in a double, so every client and the spec get the same sequence.
local function lcg(seed: number): () -> number
	local state = (seed * 7919 + 1) % 2147483647
	if state <= 0 then
		state = 1
	end
	return function()
		state = state * 16807 % 2147483647
		return state / 2147483647
	end
end

-- Where the loose balls rest: a jittered grid inside the kerb, the same on every client (Seed). Never overlapping, never past
-- the inner face. Each is { x, y (the ball's centre), z, colour = palette token name, index }.
function BallPitPlan.ballHomes(g: any, cfg: any?): { any }
	local c = cfg or Config.BallPit
	local rand = lcg(c.Seed)
	local radius = c.BallDiameter / 2
	local n = math.ceil(math.sqrt(c.LooseBalls))
	local edge = radius + 0.3 -- clear of the kerb
	local cell = (g.innerHalf * 2 - edge * 2) / n
	local jitter = math.max(0, cell / 2 - radius - 0.05) -- neighbours stay at least a ball apart
	local homes = {}
	for row = 0, n - 1 do
		for col = 0, n - 1 do
			if #homes < c.LooseBalls then
				local x = g.x - g.innerHalf + edge + cell * (col + 0.5) + (rand() * 2 - 1) * jitter
				local z = g.z - g.innerHalf + edge + cell * (row + 0.5) + (rand() * 2 - 1) * jitter
				table.insert(homes, {
					x = x,
					y = c.SurfaceY + c.BallDiameter * 0.35, -- a little sunk in the bed
					z = z,
					colour = c.Colours[(row * 2 + col) % #c.Colours + 1],
					index = #homes + 1,
				})
			end
		end
	end
	return homes
end

-- The server's parts, in the pit's own frame placed at (g.x, g.z): { name, x, y, z, sx, sy, sz, colour, material, shape, collide }.
-- `material` is "Fabric", "SmoothPlastic" or "Neon" (only the thin top line); `shape` is "Block" or "Cylinder" (axis vertical).
-- The bunch of balloons (a mesh template, 1 part) hangs from `ceilingY` on one Tether part; see BallPitPlan.balloon.
function BallPitPlan.parts(g: any, ceilingY: number, cfg: any?): { any }
	local c = cfg or Config.BallPit
	local list = {}
	local function add(spec: any)
		spec.shape = spec.shape or "Block"
		table.insert(list, spec)
	end
	local lineH = 0.1
	local bodyH = c.KerbHeight - lineH
	local kw = c.KerbWidth
	local mid = g.half - kw / 2 -- the kerb's centre line
	local pad = c.CornerPadDiameter
	local between = (mid - pad / 2) * 2 -- the lines run between the corner pads (their inner edges)
	-- the bed: one block, top at SurfaceY, no collision (the avatar walks on the floor under it)
	add({
		name = "Bed",
		x = g.x,
		y = c.SurfaceY / 2,
		z = g.z,
		sx = g.innerHalf * 2,
		sy = c.SurfaceY,
		sz = g.innerHalf * 2,
		colour = c.KerbColour,
		material = "Fabric",
		collide = false,
	})
	for _, side in { { "North", 0, -1 }, { "South", 0, 1 }, { "West", -1, 0 }, { "East", 1, 0 } } do
		local name, dx, dz = side[1], side[2], side[3]
		local alongX = dz ~= 0 -- North and South run along x
		local cx, cz = g.x + dx * mid, g.z + dz * mid
		add({
			name = "Kerb" .. name,
			x = cx,
			y = bodyH / 2,
			z = cz,
			sx = if alongX then g.half * 2 else kw,
			sy = bodyH,
			sz = if alongX then kw else g.innerHalf * 2,
			colour = c.KerbColour,
			material = "Fabric",
			collide = true,
		})
		add({
			name = "KerbLine" .. name,
			x = cx,
			y = bodyH + lineH / 2,
			z = cz,
			sx = if alongX then between - 0.2 else 0.3,
			sy = lineH,
			sz = if alongX then 0.3 else between - 0.2,
			colour = c.KerbLineColour,
			material = "Neon",
			collide = false,
		})
	end
	-- four padded round corners, the same height as the kerb
	for _, corner in { { "NW", -1, -1 }, { "NE", 1, -1 }, { "SW", -1, 1 }, { "SE", 1, 1 } } do
		add({
			name = "Pad" .. corner[1],
			x = g.x + corner[2] * mid,
			y = c.KerbHeight / 2,
			z = g.z + corner[3] * mid,
			sx = c.KerbHeight, -- a Cylinder's axis is its X: the builder stands it up
			sy = pad,
			sz = pad,
			colour = c.KerbColour,
			material = "SmoothPlastic",
			shape = "Cylinder",
			collide = true,
		})
	end
	local balloon = BallPitPlan.balloon(ceilingY, c)
	add({
		name = "Tether",
		x = g.x,
		y = (ceilingY + balloon.top) / 2,
		z = g.z,
		sx = 0.12,
		sy = ceilingY - balloon.top,
		sz = 0.12,
		colour = c.KerbColour,
		material = "SmoothPlastic",
		collide = false,
	})
	return list
end

-- How tall a part spec stands: a Cylinder's axis is its X (the builder stands it up), every other part's is its Y.
function BallPitPlan.heightOf(spec: any): number
	return if spec.shape == "Cylinder" then spec.sx else spec.sy
end

-- The balloon bunch over the pit (D2: the party room's old hub balloons, re-hung): the template stands on `bottom`.
-- It hangs one stud below the ceiling on a tether, and its bottom stays at or above SignBottomY.
function BallPitPlan.balloon(ceilingY: number, cfg: any?): any
	local c = cfg or Config.BallPit
	local tether = 1.0
	local top = ceilingY - tether
	return { top = top, bottom = top - c.BalloonHeight, height = c.BalloonHeight }
end

-- Counts one player's time in the pit for the server's analytics: `step(inside, dt)` returns true the first time the player is
-- inside, and `seconds` is the total spent inside so far.
function BallPitPlan.newVisit(): any
	local visit = { seconds = 0, visited = false }
	function visit.step(inside: boolean, dt: number): boolean
		if not inside then
			return false
		end
		visit.seconds += dt
		if not visit.visited then
			visit.visited = true
			return true
		end
		return false
	end
	return visit
end

return BallPitPlan
