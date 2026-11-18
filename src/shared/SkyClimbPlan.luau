--!nonstrict
-- The Sky Climb's spiral (docs/arcade-redesign.md, stage VR7): where every step of the climb goes around the new tower, and the
-- jump maths that proves a player can climb it. Plain data and pure functions (no instances), so Lune can test the reach and
-- src/server/WestWingDress builds the steps from it.
--
-- The old climb (Venue.buildSkyClimb: 17 neon platforms 2 studs apart round a pillar, a 16 x 16 perch) is re-anchored here: the
-- same idea (a stepping spiral round a tower, 2 studs higher each step, a start pad on the floor and a perch on top) round the
-- staged venue's tower at layout.landmarks.SkyTower. The steps hug the shaft like the treads of a stair, so they read as part
-- of the tower, and the perch deck is flush with the shaft.
--
-- Jump maths. A Humanoid jump with the engine defaults (StarterPlayer.CharacterJumpHeight 7.2, Workspace.Gravity 196.2) rises
-- 7.2 studs and is in the air about 0.54 s over level ground. To land on something `rise` studs higher the player must still be
-- rising or falling through it, so the time in the air is  sqrt(2 H / g) + sqrt(2 (H - rise) / g)  and the distance covered is
-- that times the walk speed (Config.Movement.WalkSpeed, 16; sprinting is faster, never counted on). Every step must be well inside
-- that: the gap between two steps at most SafeGap of the reach and the rise at most SafeRise of the jump height.

local Config = require(script.Parent:FindFirstChild("Config") or game.ReplicatedStorage.Shared.Config)

local SkyClimbPlan = {}

SkyClimbPlan.Jump = { Height = 7.2, Gravity = 196.2 } -- the engine defaults (StarterPlayer.CharacterJumpHeight, Workspace.Gravity); Studio-checked by the (deleted, R-0026 W4) westwing-check script
SkyClimbPlan.SafeGap = 0.5 -- the widest gap between two steps as a share of the jump's reach at that rise
SkyClimbPlan.SafeRise = 0.5 -- the tallest rise as a share of the jump height
SkyClimbPlan.HeadRoom = 9 -- studs of clear height above a step's top (the character is 5 tall and rises while it jumps)

SkyClimbPlan.Centre = { x = -78, z = -150 } -- layout.landmarks.SkyTower
SkyClimbPlan.StepCount = 24
SkyClimbPlan.Rise = 2 -- studs from one step's top to the next (the old climb's 2)
SkyClimbPlan.ShaftRadius = 8.5
SkyClimbPlan.PerchRadius = 10 -- the crown deck, flush with the steps' inner edge
SkyClimbPlan.StepRadius = 13.5 -- from the tower's axis to a step's centre (inner edge 10, outer 17)
SkyClimbPlan.StepWidth = 8 -- along the spiral (wide treads: the pathfinder drops anything narrower, and a phone player needs the room)
SkyClimbPlan.StepDepth = 7 -- out from the tower
SkyClimbPlan.StepThick = 0.8
SkyClimbPlan.Angle0 = 90 -- degrees: the start pad faces the south door (+z)
SkyClimbPlan.AngleStep = 50 -- degrees from one step to the next (3.3 turns in all, 7.2 steps a turn: 14 studs between turns)
SkyClimbPlan.PerchTop = 50 -- the crown deck's top: one Rise above the last step
SkyClimbPlan.StartPad = { w = 8, d = 8, top = 0.4 }

local function corners(cx: number, cz: number, w: number, d: number, tx: number, tz: number, rx: number, rz: number): { { number } }
	-- a rectangle w along the unit vector (tx, tz) and d along (rx, rz), centred at (cx, cz)
	local out = {}
	for _, sw in { -1, 1 } do
		for _, sd in { -1, 1 } do
			table.insert(out, { cx + tx * w / 2 * sw + rx * d / 2 * sd, cz + tz * w / 2 * sw + rz * d / 2 * sd })
		end
	end
	-- order them around the rectangle
	return { out[1], out[3], out[4], out[2] }
end

-- The step `i` (1 .. StepCount): centre, yaw (degrees, the convention of a part: local +X turned to the tangent), size, top, corners.
local function step(i: number): any
	local C = SkyClimbPlan
	local a = math.rad(C.Angle0 + i * C.AngleStep)
	local rx, rz = math.cos(a), math.sin(a) -- outward
	local tx, tz = -math.sin(a), math.cos(a) -- along the spiral
	local cx, cz = C.Centre.x + rx * C.StepRadius, C.Centre.z + rz * C.StepRadius
	return {
		i = i,
		x = cx,
		z = cz,
		yaw = math.deg(math.atan2(-rx, -rz)) % 360, -- local +X = (cos yaw, -sin yaw) = (tx, tz)
		angle = C.Angle0 + i * C.AngleStep,
		w = C.StepWidth,
		d = C.StepDepth,
		top = C.Rise * i,
		corners = corners(cx, cz, C.StepWidth, C.StepDepth, tx, tz, rx, rz),
	}
end

-- The tower is retired (R-0026 slice, bumper-cars phase P0; Daniel 2026-11-13 and 2026-11-16): the atrium is the bumper rink's room.
-- `Config.Venue.SkyClimbTower` (false) keeps the dresser from building the tower, the climb and the plaza with the fountain; the plan
-- above stays as data so the switch can be turned back on (and so the climb maths keeps its tests until the dead-code phase deletes it).
-- The atrium's walls, clouds, stars and the STORE door word are not part of the tower and stay.
SkyClimbPlan.TowerGroups = { Tower = true, Climb = true, Foot = true } -- WestWingPlan.addSky's groups: shaft, perch, beacon / pad, steps, chevrons / plaza, fountain

-- Is the tower built? `override` (a dresser context's `skyClimbTower`) wins over the Config switch.
function SkyClimbPlan.towerOn(override: boolean?): boolean
	if override ~= nil then
		return override
	end
	return Config.Venue.SkyClimbTower == true
end

-- A copy of a WestWingPlan.build plan without the tower's parts, meshes, lights hung on them, texts on them and footprints. Nothing else
-- changes, so every count (partCount, lightCount) and every other room's rows are the same as in the whole plan.
function SkyClimbPlan.withoutTower(plan: any): any
	local function isTower(item: any): boolean
		return item.zone == "SkyClimb" and SkyClimbPlan.TowerGroups[item.group] == true
	end
	local gone = {}
	local out = table.clone(plan)
	out.parts = {}
	for _, p in plan.parts do
		if isTower(p) then
			gone[p.name] = true
		else
			table.insert(out.parts, p)
		end
	end
	out.meshes = {}
	for _, m in plan.meshes do
		if isTower(m) then
			gone[m.id] = true
		else
			table.insert(out.meshes, m)
		end
	end
	out.lights = {}
	for _, l in plan.lights do
		if not gone[l.host] then
			table.insert(out.lights, l)
		end
	end
	out.texts = {}
	for _, t in plan.texts do
		if not gone[t.part] then
			table.insert(out.texts, t)
		end
	end
	out.footprints = {}
	for _, f in plan.footprints do
		if not gone[f.id] then
			table.insert(out.footprints, f)
		end
	end
	return out
end

-- Everything the dresser and the specs need.
function SkyClimbPlan.build(): any
	local C = SkyClimbPlan
	local steps = {}
	for i = 1, C.StepCount do
		table.insert(steps, step(i))
	end
	-- the start pad: on the floor, one step back along the spiral (angle Angle0), at the step radius
	local a = math.rad(C.Angle0)
	local px, pz = C.Centre.x + math.cos(a) * C.StepRadius, C.Centre.z + math.sin(a) * C.StepRadius
	local yaw = math.deg(math.atan2(-math.cos(a), -math.sin(a))) % 360
	local pad = {
		x = px,
		z = pz,
		yaw = yaw,
		w = C.StartPad.w,
		d = C.StartPad.d,
		top = C.StartPad.top,
		corners = corners(px, pz, C.StartPad.w, C.StartPad.d, -math.sin(a), math.cos(a), math.cos(a), math.sin(a)),
	}
	return {
		steps = steps,
		pad = pad,
		perch = { x = C.Centre.x, z = C.Centre.z, radius = C.PerchRadius, top = C.PerchTop },
		shaft = { x = C.Centre.x, z = C.Centre.z, radius = C.ShaftRadius },
	}
end

-- The distance a jump covers (studs) when it ends `rise` studs above where it began, at `speed` studs per second.
function SkyClimbPlan.reach(rise: number, speed: number?): number
	local J = SkyClimbPlan.Jump
	local v = speed or Config.Movement.WalkSpeed
	if rise >= J.Height then
		return 0
	end
	local up = math.sqrt(2 * J.Height / J.Gravity)
	local down = math.sqrt(2 * (J.Height - rise) / J.Gravity)
	return v * (up + down)
end

local function segmentDistance(a: { number }, b: { number }, c: { number }, d: { number }): number
	local function pointToSegment(p: { number }, s: { number }, e: { number }): number
		local dx, dz = e[1] - s[1], e[2] - s[2]
		local len2 = dx * dx + dz * dz
		local t = if len2 == 0 then 0 else math.clamp(((p[1] - s[1]) * dx + (p[2] - s[2]) * dz) / len2, 0, 1)
		local qx, qz = s[1] + dx * t, s[2] + dz * t
		return math.sqrt((p[1] - qx) ^ 2 + (p[2] - qz) ^ 2)
	end
	return math.min(pointToSegment(a, c, d), pointToSegment(b, c, d), pointToSegment(c, a, b), pointToSegment(d, a, b))
end

local function crosses(a: { number }, b: { number }, c: { number }, d: { number }): boolean
	local function side(p: { number }, q: { number }, r: { number }): number
		return (q[1] - p[1]) * (r[2] - p[2]) - (q[2] - p[2]) * (r[1] - p[1])
	end
	return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0
end

-- The shortest distance between two convex polygons seen from above (0 when they touch or overlap).
function SkyClimbPlan.distance(p: { any }, q: { any }): number
	local best = math.huge
	for i = 1, #p do
		local a, b = p[i], p[i % #p + 1]
		for j = 1, #q do
			local c, d = q[j], q[j % #q + 1]
			if crosses(a, b, c, d) then
				return 0
			end
			best = math.min(best, segmentDistance(a, b, c, d))
		end
	end
	-- one polygon inside the other
	local function inside(poly: { any }, pt: { number }): boolean
		local sign = 0
		for i = 1, #poly do
			local a, b = poly[i], poly[i % #poly + 1]
			local cr = (b[1] - a[1]) * (pt[2] - a[2]) - (b[2] - a[2]) * (pt[1] - a[1])
			if cr ~= 0 then
				if sign == 0 then
					sign = if cr > 0 then 1 else -1
				elseif (cr > 0) ~= (sign > 0) then
					return false
				end
			end
		end
		return true
	end
	if inside(p, q[1]) or inside(q, p[1]) then
		return 0
	end
	return best
end

-- The shortest distance from a polygon to a circle's edge (0 when they touch or overlap): how far a step is from the perch deck.
function SkyClimbPlan.distanceToCircle(poly: { any }, cx: number, cz: number, radius: number): number
	local best = math.huge
	for i = 1, #poly do
		local a, b = poly[i], poly[i % #poly + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len2 = dx * dx + dz * dz
		local t = if len2 == 0 then 0 else math.clamp(((cx - a[1]) * dx + (cz - a[2]) * dz) / len2, 0, 1)
		local qx, qz = a[1] + dx * t, a[2] + dz * t
		best = math.min(best, math.sqrt((cx - qx) ^ 2 + (cz - qz) ^ 2))
	end
	return math.max(0, best - radius)
end

-- The links of the climb in order: { from, to, gap, rise, reach } from the floor through the start pad, every step and the perch.
-- `gap` is the horizontal distance between the two surfaces and `rise` how much higher the next one is.
function SkyClimbPlan.links(plan: any): { any }
	local out = {}
	local function link(label: string, gap: number, rise: number)
		table.insert(out, { label = label, gap = gap, rise = rise, reach = SkyClimbPlan.reach(math.max(rise, 0)) })
	end
	local prev = { poly = plan.pad.corners, top = plan.pad.top, name = "StartPad" }
	-- from the floor (top 0) to the start pad and from the pad to step 1
	link("floor -> StartPad", 0, plan.pad.top)
	for _, s in plan.steps do
		link(prev.name .. " -> Step" .. s.i, SkyClimbPlan.distance(prev.poly, s.corners), s.top - prev.top)
		prev = { poly = s.corners, top = s.top, name = "Step" .. s.i }
	end
	link(prev.name .. " -> Perch", SkyClimbPlan.distanceToCircle(prev.poly, plan.perch.x, plan.perch.z, plan.perch.radius), plan.perch.top - prev.top)
	return out
end

return SkyClimbPlan
