--!nonstrict
-- Where an aisle walker is, as a pure function of its plan and the shared clock (card walker-clock). A plan is a polyline of
-- points a walker follows at a constant speed from time t0; the place at any time t is read off it, so a far walker is where it
-- should be without anything simulating it, a walker that streams in is already mid-walk, and the server and every client agree.
-- Distance from a player changes how a place is produced and drawn (RegularService, CrowdGlide), never whether it moves.
--
--  * Pure: no instances, no clock of its own. Lune tests it (tests/specs/walkclock.spec.luau).
--  * Continuous: a step of dt seconds moves at most speed * dt. Before t0 the plan is at its start, after its end at its end.
--  * Never off the line: every place is on a segment between two plan points, so a plan built from the approved aisle corners
--    (WalkClock.build) can only leave the corners and places the graph already checked.
--  * Small enough to publish: encode/decode turns a plan into a short string (a model attribute) and back.

local WalkClock = {}

local EPS = 0.01

export type Point = { x: number, y: number, z: number }
export type Plan = {
	points: { Point },
	speed: number,
	t0: number,
	cum: { number }, -- distance along the line to each point (cum[1] = 0)
	length: number,
}

-- Hash of a seed text and a key to a Random seed (FNV-1a), so a walker's stream is the same for the same seed on every run.
function WalkClock.seedFor(seed: any, key: any): number
	local text = tostring(seed) .. "|" .. tostring(key)
	local h = 2166136261
	for i = 1, #text do
		h = bit32.bxor(h, string.byte(text, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end

local function flat(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- A plan along `points` ({ x, y, z } tables) at `speed` studs a second from time `t0`. Points closer than a hundredth of a stud to
-- the one before are dropped.
function WalkClock.new(points: { Point }, speed: number, t0: number): Plan
	local kept: { Point } = {}
	local cum = {}
	local length = 0
	for _, p in points do
		local last = kept[#kept]
		if not last then
			table.insert(kept, { x = p.x, y = p.y, z = p.z })
			table.insert(cum, 0)
		else
			local d = flat(last, p)
			if d > EPS then
				length += d
				table.insert(kept, { x = p.x, y = p.y, z = p.z })
				table.insert(cum, length)
			end
		end
	end
	return { points = kept, speed = speed, t0 = t0, cum = cum, length = length }
end

-- Studs travelled along the line at time t (0 before t0, the whole length after the end).
function WalkClock.progress(plan: Plan, t: number): number
	return math.clamp((t - plan.t0) * plan.speed, 0, plan.length)
end

-- The place `s` studs along the line: x, y, z and the heading (a unit vector in x and z; the last segment's at the end).
function WalkClock.pointAt(plan: Plan, s: number): (number, number, number, number, number, number)
	local pts, cum = plan.points, plan.cum
	local n = #pts
	if n == 1 or plan.length <= EPS then
		return pts[1].x, pts[1].y, pts[1].z, 0, 1, 1
	end
	s = math.clamp(s, 0, plan.length)
	local i = 1
	while i < n - 1 and cum[i + 1] < s do
		i += 1
	end
	local a, b = pts[i], pts[i + 1]
	local seg = cum[i + 1] - cum[i]
	local f = if seg > 0 then (s - cum[i]) / seg else 0
	local dx, dz = (b.x - a.x) / seg, (b.z - a.z) / seg
	return a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.z + (b.z - a.z) * f, dx, dz, i
end

-- Where the walker is at time t: x, y, z, heading x, heading z, segment index.
function WalkClock.at(plan: Plan, t: number): (number, number, number, number, number, number)
	return WalkClock.pointAt(plan, WalkClock.progress(plan, t))
end

function WalkClock.endTime(plan: Plan): number
	return plan.t0 + plan.length / plan.speed
end

function WalkClock.done(plan: Plan, t: number): boolean
	return t >= WalkClock.endTime(plan)
end

-- The time the walker reaches point `index`.
function WalkClock.arrivalTime(plan: Plan, index: number): number
	return plan.t0 + (plan.cum[index] or plan.length) / plan.speed
end

-- The nearest place on the line to (x, z): its distance along the line and how far off it is. With `around` and `window` only
-- the stretch of the line from around - window to around + window is searched (a walker that lags or rushes is still found on
-- its own stretch, even where the line doubles back).
function WalkClock.project(plan: Plan, x: number, z: number, around: number?, window: number?): (number, number)
	local pts, cum = plan.points, plan.cum
	local lo = if around and window then around - window else -math.huge
	local hi = if around and window then around + window else math.huge
	local bestS, bestD = math.clamp(around or 0, 0, plan.length), math.huge
	for i = 1, #pts - 1 do
		if cum[i + 1] >= lo and cum[i] <= hi then
			local a, b = pts[i], pts[i + 1]
			local seg = cum[i + 1] - cum[i]
			local dx, dz = (b.x - a.x) / seg, (b.z - a.z) / seg
			local f = math.clamp((x - a.x) * dx + (z - a.z) * dz, 0, seg)
			local s = math.clamp(cum[i] + f, lo, hi)
			f = s - cum[i]
			local px, pz = a.x + dx * f, a.z + dz * f
			local d = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
			if d < bestD then
				bestS, bestD = s, d
			end
		end
	end
	if bestD == math.huge then
		return bestS, 0
	end
	return bestS, bestD
end

-- The distance along the line a walker at `s` should steer for: `lookahead` studs on, but never past the first corner more than
-- `cornerSlack` studs ahead, so a walker reaches each corner instead of cutting it.
function WalkClock.carrot(plan: Plan, s: number, lookahead: number, cornerSlack: number): number
	local target = math.min(s + lookahead, plan.length)
	for i = 2, #plan.points - 1 do
		local c = plan.cum[i]
		if c > s + cornerSlack then
			return math.min(target, c)
		end
	end
	return target
end

-- Moves the plan in time so that it is `s` studs along at time t (a walker that was held up or took a different line).
function WalkClock.rebase(plan: Plan, t: number, s: number)
	plan.t0 = t - s / plan.speed
end

-- The plan of one trip. `start` is where the walker stands ({ x, y, z }), `route` the corner indexes it walks, `nodes` the corner
-- coordinates ({ x, z } pairs), `spot` the place at the end ({ x, y, z }) or nil, `heightAt(x, z)` the height of a walker's root over
-- a corner (the start's height when absent).
-- When the walker does not stand on that corner (it is leaving a cabinet, a bench...), the line goes to the corner first: the legs
-- between corners were checked clear when the graph was built, and so was the leg from a place to its own corner, but a straight
-- line from the place to the second corner never was (that line is where the walkers ran into walls).
-- Returns the plan and `marks`: marks[k] is the index of the point for route[k] (route[1] is the start when the walker is on it),
-- `marks.spot` the index of the place and `marks.extra` the index of the point past it, when `extra` was given.
function WalkClock.build(
	start: Point,
	route: { number },
	nodes: { any },
	spot: Point?,
	speed: number,
	t0: number,
	heightAt: ((number, number) -> number)?,
	extra: Point?
): (Plan, { [any]: number })
	local points: { Point } = { start }
	local marks: { [any]: number } = {}
	for k, corner in route do
		local node = nodes[corner]
		local p = { x = node[1], y = if heightAt then heightAt(node[1], node[2]) else start.y, z = node[2] }
		if k == 1 and flat(start, p) <= 1.2 then
			marks[k] = 1
		else
			table.insert(points, p)
			marks[k] = #points
		end
	end
	if spot then
		table.insert(points, spot)
		marks.spot = #points
		if extra then
			table.insert(points, extra) -- one more step past the place (onto a bench's seat)
			marks.extra = #points
		end
	end
	-- WalkClock.new drops repeated points, so find each mark again by position in the finished plan.
	local plan = WalkClock.new(points, speed, t0)
	local remap: { [number]: number } = {}
	local out = 0
	local last: Point? = nil
	for i, p in points do
		if not last or flat(last, p) > EPS then
			out += 1
			last = p
		end
		remap[i] = out
	end
	for k, v in marks do
		marks[k] = remap[v]
	end
	return plan, marks
end

-- A plan as text: "t0|speed|x,y,z;x,y,z;...", about 20 characters a point.
function WalkClock.encode(plan: Plan): string
	local parts = {}
	for _, p in plan.points do
		table.insert(parts, ("%.2f,%.2f,%.2f"):format(p.x, p.y, p.z))
	end
	return ("%.3f|%.3f|%s"):format(plan.t0, plan.speed, table.concat(parts, ";"))
end

function WalkClock.decode(text: string): Plan?
	local t0, speed, rest = string.match(text, "^(%-?[%d%.]+)|([%d%.]+)|(.+)$")
	if not t0 then
		return nil
	end
	local points: { Point } = {}
	for x, y, z in string.gmatch(rest, "(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		table.insert(points, { x = tonumber(x) :: number, y = tonumber(y) :: number, z = tonumber(z) :: number })
	end
	if #points == 0 or not tonumber(t0) or not tonumber(speed) or tonumber(speed) :: number <= 0 then
		return nil
	end
	return WalkClock.new(points, tonumber(speed) :: number, tonumber(t0) :: number)
end

return WalkClock
