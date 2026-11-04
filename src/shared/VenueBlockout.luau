--!nonstrict
-- The VR1 grey blockout as pure data (docs/arcade-redesign.md, stage VR1): everything
-- VenueV2 needs to know about the venue's SHAPE, worked out from a VenueLayout layout
-- without making an Instance, so Lune can test it.
--
-- Nothing here assumes rectangles. A zone is a polygon, a wall is a polyline, a door is a
-- gate (a centre and a width) cut wherever it crosses a wall, an aisle is a polyline with a
-- width. What the layout provides (docs/venue-layout-v2.md, VenueLayout's header):
--
--   shell, zones[name], floorY[zone], ceilingY[zone], ceilings, cutouts
--   walls   { { name, points, h, kind = "solid" | "glass" | "low", y0 = 0, openings = { { x, z, width, top? } } } }
--           a wall stands from y0 to y0 + h
--   gates[name] = { x, z, width, top? }   doors, cut into every wall that passes through them
--   columns, aisles, doors, roomEnds, stations, reserved, footprints, landmarks, focalPoints
--   arena   rimPoly, pitPoly, stageDeckPoly, balcony, tierSectors, balconyRampPaths, dome, columns ...
--   hooks   podium, stageMarks, screen, screenMirrors, challengePad, crowdSpots, cameraSpots, tunnel ...
--
-- Zones in a rect shape ({ x0, x1, z0, z1 }) are still read. Names (zones, stations, hooks) always
-- come from the layout.

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)

local VenueBlockout = {}

VenueBlockout.ARENA = "MogArena" -- the arena group TournamentService looks for, a direct child of the Arcade
VenueBlockout.STAGED_ARENA = "MogArena_Staged" -- its name while staged, so MogService's recursive search ignores it
VenueBlockout.ARCADE = "Arcade" -- the folder RegularService and TournamentService read stations and the arena from
VenueBlockout.PAD_INSETS = "PadInsets" -- Arcade/PadInsets: the lit insets of the reserved pads, a parts-budget row of their own (`padinsets_parts`)

local EPS = 1e-6

-- (The zone accent colours are VenuePalette.ZoneAccents: one palette for the whole venue, docs/venue-palette.md.)

-- Geometry -----------------------------------------------------------------------------

local function rect(x0: number, x1: number, z0: number, z1: number)
	return { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
end
VenueBlockout.rect = rect

-- A zone shape as a polygon { {x, z}, ... }, counter-clockwise when seen with x to the right
-- and z up the page (the sign of the area says which way a polygon runs).
function VenueBlockout.polygon(shape: any): { any }
	if shape.points then
		return shape.points
	elseif shape.x0 then
		return { { shape.x0, shape.z0 }, { shape.x1, shape.z0 }, { shape.x1, shape.z1 }, { shape.x0, shape.z1 } }
	end
	return shape
end

-- The rect { x0, x1, z0, z1 } if the polygon is an axis-aligned rectangle, else nil.
function VenueBlockout.asRect(poly: { any }): any?
	if #poly ~= 4 then
		return nil
	end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in poly do
		x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2])
	end
	for _, p in poly do
		if not ((math.abs(p[1] - x0) < EPS or math.abs(p[1] - x1) < EPS) and (math.abs(p[2] - z0) < EPS or math.abs(p[2] - z1) < EPS)) then
			return nil
		end
	end
	local area = math.abs(VenueBlockout.area(poly))
	return if math.abs(area - (x1 - x0) * (z1 - z0)) < 1e-4 then rect(x0, x1, z0, z1) else nil
end

-- Signed area: positive when the points run counter-clockwise.
function VenueBlockout.area(poly: { any }): number
	local sum = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		sum += p[1] * q[2] - q[1] * p[2]
	end
	return sum / 2
end

function VenueBlockout.bbox(poly: { any }): any
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in poly do
		x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2])
	end
	return rect(x0, x1, z0, z1)
end

function VenueBlockout.centroid(poly: { any }): { number }
	local a, cx, cz = 0, 0, 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		local cross = p[1] * q[2] - q[1] * p[2]
		a += cross
		cx += (p[1] + q[1]) * cross
		cz += (p[2] + q[2]) * cross
	end
	if math.abs(a) < EPS then
		local bb = VenueBlockout.bbox(poly)
		return { (bb.x0 + bb.x1) / 2, (bb.z0 + bb.z1) / 2 }
	end
	return { cx / (3 * a), cz / (3 * a) }
end

function VenueBlockout.contains(poly: { any }, x: number, z: number): boolean
	local inside = false
	local j = #poly
	for i = 1, #poly do
		local pi, pj = poly[i], poly[j]
		if (pi[2] > z) ~= (pj[2] > z) and x < (pj[1] - pi[1]) * (z - pi[2]) / (pj[2] - pi[2]) + pi[1] then
			inside = not inside
		end
		j = i
	end
	return inside
end

-- A rectangle `w` across (x) and `d` along (z) centred on (cx, cz), turned by `yaw` degrees
-- (VenueLayout's convention: yaw 0 runs along z) as a polygon.
function VenueBlockout.rectPoly(cx: number, cz: number, w: number, d: number, yaw: number): { any }
	local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	local out = {}
	for _, corner in { { -w / 2, -d / 2 }, { w / 2, -d / 2 }, { w / 2, d / 2 }, { -w / 2, d / 2 } } do
		table.insert(out, { cx + corner[1] * c + corner[2] * s, cz - corner[1] * s + corner[2] * c })
	end
	return out
end

-- Do two convex polygons overlap by more than a hair? Touching edges don't count.
function VenueBlockout.convexOverlap(a: { any }, b: { any }): boolean
	for _, poly in { a, b } do
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			local nx, nz = -(q[2] - p[2]), q[1] - p[1]
			local aMin, aMax, bMin, bMax = math.huge, -math.huge, math.huge, -math.huge
			for _, v in a do
				local d = v[1] * nx + v[2] * nz
				aMin, aMax = math.min(aMin, d), math.max(aMax, d)
			end
			for _, v in b do
				local d = v[1] * nx + v[2] * nz
				bMin, bMax = math.min(bMin, d), math.max(bMax, d)
			end
			local len = math.sqrt(nx * nx + nz * nz)
			if aMax - bMin <= 0.001 * len or bMax - aMin <= 0.001 * len then
				return false
			end
		end
	end
	return true
end

-- The pieces of a rectangle left after cutting rectangular holes out of it. Holes may touch
-- the rectangle's edge. Largest piece first.
function VenueBlockout.rectMinus(base: any, holes: { any }): { any }
	local pieces = { base }
	for _, h in holes do
		local nextPieces = {}
		for _, p in pieces do
			local x0, x1 = math.max(p.x0, h.x0), math.min(p.x1, h.x1)
			local z0, z1 = math.max(p.z0, h.z0), math.min(p.z1, h.z1)
			if x0 >= x1 or z0 >= z1 then
				table.insert(nextPieces, p)
			else
				if p.z0 < z0 then
					table.insert(nextPieces, rect(p.x0, p.x1, p.z0, z0))
				end
				if z1 < p.z1 then
					table.insert(nextPieces, rect(p.x0, p.x1, z1, p.z1))
				end
				if p.x0 < x0 then
					table.insert(nextPieces, rect(p.x0, x0, z0, z1))
				end
				if x1 < p.x1 then
					table.insert(nextPieces, rect(x1, p.x1, z0, z1))
				end
			end
		end
		pieces = nextPieces
	end
	table.sort(pieces, function(a, b)
		return (a.x1 - a.x0) * (a.z1 - a.z0) > (b.x1 - b.x0) * (b.z1 - b.z0)
	end)
	return pieces
end

-- Triangulation: a polygon (with holes cut out of it) as triangles ------------------------

local function samePoint(p: any, q: any): boolean
	return math.abs(p[1] - q[1]) < EPS and math.abs(p[2] - q[2]) < EPS
end

local function cross(a: any, b: any, c: any): number
	return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
end

-- Do segments p1-p2 and q1-q2 cross or touch anywhere except at a shared end?
local function segmentsMeet(p1: any, p2: any, q1: any, q2: any): boolean
	if samePoint(p1, q1) or samePoint(p1, q2) or samePoint(p2, q1) or samePoint(p2, q2) then
		return false
	end
	local d1, d2 = cross(q1, q2, p1), cross(q1, q2, p2)
	local d3, d4 = cross(p1, p2, q1), cross(p1, p2, q2)
	if ((d1 > EPS and d2 < -EPS) or (d1 < -EPS and d2 > EPS)) and ((d3 > EPS and d4 < -EPS) or (d3 < -EPS and d4 > EPS)) then
		return true
	end
	local function onSegment(a: any, b: any, p: any): boolean
		return math.abs(cross(a, b, p)) < EPS
			and p[1] >= math.min(a[1], b[1]) - EPS
			and p[1] <= math.max(a[1], b[1]) + EPS
			and p[2] >= math.min(a[2], b[2]) - EPS
			and p[2] <= math.max(a[2], b[2]) + EPS
	end
	return onSegment(q1, q2, p1) or onSegment(q1, q2, p2) or onSegment(p1, p2, q1) or onSegment(p1, p2, q2)
end

local function reversed(poly: { any }): { any }
	local out = {}
	for i = #poly, 1, -1 do
		table.insert(out, poly[i])
	end
	return out
end

-- Joins a hole to the outline along a segment between a hole corner and an outline corner that
-- can see each other. Returns the merged outline, or nil if no such segment exists (the hole
-- is not inside the outline).
local function bridge(outer: { any }, hole: { any }): { any }?
	local candidates = {}
	for hi = 1, #hole do
		for oi = 1, #outer do
			local dx, dz = hole[hi][1] - outer[oi][1], hole[hi][2] - outer[oi][2]
			table.insert(candidates, { hi = hi, oi = oi, d = dx * dx + dz * dz })
		end
	end
	table.sort(candidates, function(a, b)
		return a.d < b.d
	end)
	for _, c in candidates do
		local a, b = hole[c.hi], outer[c.oi]
		local clear = true
		for i = 1, #outer do
			if segmentsMeet(a, b, outer[i], outer[i % #outer + 1]) then
				clear = false
				break
			end
		end
		if clear then
			for i = 1, #hole do
				if segmentsMeet(a, b, hole[i], hole[i % #hole + 1]) then
					clear = false
					break
				end
			end
		end
		if clear then
			local mid = { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 }
			clear = VenueBlockout.contains(outer, mid[1], mid[2]) and not VenueBlockout.contains(hole, mid[1], mid[2])
		end
		if clear then
			local merged = {}
			for i = 1, c.oi do
				table.insert(merged, outer[i])
			end
			for k = 1, #hole + 1 do
				table.insert(merged, hole[(c.hi - 2 + k) % #hole + 1])
			end
			table.insert(merged, outer[c.oi])
			for i = c.oi + 1, #outer do
				table.insert(merged, outer[i])
			end
			return merged
		end
	end
	return nil
end

local function insideTriangle(p: any, a: any, b: any, c: any, strict: boolean): boolean
	local lo = if strict then EPS else -EPS
	return cross(a, b, p) > lo and cross(b, c, p) > lo and cross(c, a, p) > lo
end

-- Ear clipping. `poly` runs counter-clockwise and may touch itself along bridges.
local function earClip(poly: { any }): { any }
	local order = {}
	for i = 1, #poly do
		table.insert(order, i)
	end
	local triangles = {}
	local strict = false
	local guard = 0
	while #order > 3 and guard < 20000 do
		guard += 1
		local clipped = false
		for k = 1, #order do
			local i0, i1, i2 = order[(k - 2) % #order + 1], order[k], order[k % #order + 1]
			local a, b, c = poly[i0], poly[i1], poly[i2]
			local turn = cross(a, b, c)
			if math.abs(turn) <= EPS then
				table.remove(order, k) -- a straight or doubled-back corner makes no triangle
				clipped = true
				break
			elseif turn > 0 then
				local free = true
				for _, j in order do
					local p = poly[j]
					if
						j ~= i0
						and j ~= i1
						and j ~= i2
						and not samePoint(p, a)
						and not samePoint(p, b)
						and not samePoint(p, c)
						and insideTriangle(p, a, b, c, strict)
					then
						free = false
						break
					end
				end
				if free then
					table.insert(triangles, { a, b, c })
					table.remove(order, k)
					clipped = true
					break
				end
			end
		end
		if not clipped then
			if strict then
				break
			end
			strict = true -- a vertex sitting on an ear's edge blocked every ear; allow it
		end
	end
	if #order == 3 then
		local a, b, c = poly[order[1]], poly[order[2]], poly[order[3]]
		if cross(a, b, c) > EPS then
			table.insert(triangles, { a, b, c })
		end
	end
	return triangles
end

-- `outer` with each polygon in `holes` cut out, as triangles { {x, z}, {x, z}, {x, z} }.
-- A hole that cannot be joined to the outline (it is not inside it) is ignored; the second
-- result lists the holes that were left out.
function VenueBlockout.triangulate(outer: { any }, holes: { any }?): ({ any }, { any })
	local ring = if VenueBlockout.area(outer) < 0 then reversed(outer) else table.clone(outer)
	local skipped = {}
	local holeList: { any } = holes or {}
	for _, hole in holeList do
		local h = if VenueBlockout.area(hole) > 0 then reversed(hole) else hole -- holes run the other way
		local merged = bridge(ring, h)
		if merged then
			ring = merged
		else
			table.insert(skipped, hole)
		end
	end
	return earClip(ring), skipped
end

-- Clipping --------------------------------------------------------------------------------

-- A convex polygon clipped to the half-plane a * x + b * z <= c (Sutherland-Hodgman).
function VenueBlockout.clipHalfPlane(poly: { any }, a: number, b: number, c: number): { any }
	local out = {}
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		local dp, dq = a * p[1] + b * p[2] - c, a * q[1] + b * q[2] - c
		if dp <= EPS then
			table.insert(out, p)
		end
		if (dp < -EPS and dq > EPS) or (dp > EPS and dq < -EPS) then
			local t = dp / (dp - dq)
			table.insert(out, { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t })
		end
	end
	return out
end

-- A convex polygon as triangles from its first corner, dropping slivers.
function VenueBlockout.fan(poly: { any }): { any }
	local out = {}
	for i = 2, #poly - 1 do
		local a, b, c = poly[1], poly[i], poly[i + 1]
		if math.abs(cross(a, b, c)) > 1e-4 then
			table.insert(out, { a, b, c })
		end
	end
	return out
end

-- Triangles clipped to the half-plane a * x + b * z <= c, as triangles.
function VenueBlockout.clipTriangles(tris: { any }, a: number, b: number, c: number): { any }
	local out = {}
	for _, tri in tris do
		for _, t in VenueBlockout.fan(VenueBlockout.clipHalfPlane(tri, a, b, c)) do
			table.insert(out, t)
		end
	end
	return out
end

-- Triangles with rectangular holes cut out of them, as triangles.
function VenueBlockout.carve(tris: { any }, rects: { any }): { any }
	local current = tris
	for _, r in rects do
		local nextTris = {}
		for _, tri in current do
			local mid = VenueBlockout.clipHalfPlane(VenueBlockout.clipHalfPlane(tri, -1, 0, -r.x0), 1, 0, r.x1)
			local pieces = {
				VenueBlockout.clipHalfPlane(tri, 1, 0, r.x0),
				VenueBlockout.clipHalfPlane(tri, -1, 0, -r.x1),
				if #mid >= 3 then VenueBlockout.clipHalfPlane(mid, 0, 1, r.z0) else {},
				if #mid >= 3 then VenueBlockout.clipHalfPlane(mid, 0, -1, -r.z1) else {},
			}
			for _, piece in pieces do
				if #piece >= 3 then
					for _, t in VenueBlockout.fan(piece) do
						table.insert(nextTris, t)
					end
				end
			end
		end
		current = nextTris
	end
	return current
end

-- Is the polygon convex (every turn the same way)?
function VenueBlockout.isConvex(poly: { any }): boolean
	local sign = 0
	for i = 1, #poly do
		local turn = cross(poly[i], poly[i % #poly + 1], poly[(i + 1) % #poly + 1])
		if math.abs(turn) > 1e-9 then
			if sign ~= 0 and (turn > 0) ~= (sign > 0) then
				return false
			end
			sign = if turn > 0 then 1 else -1
		end
	end
	return true
end

-- A convex polygon clipped to another convex polygon.
function VenueBlockout.clipConvex(subject: { any }, clip: { any }): { any }
	local winding = if VenueBlockout.area(clip) > 0 then 1 else -1
	local out = subject
	for i = 1, #clip do
		if #out < 3 then
			return {}
		end
		local p, q = clip[i], clip[i % #clip + 1]
		-- Keep the side the polygon's inside is on: cross(p, q, point) has the polygon's winding sign.
		local a, b = q[2] - p[2], -(q[1] - p[1])
		local c = a * p[1] + b * p[2]
		out = VenueBlockout.clipHalfPlane(out, a * winding, b * winding, c * winding)
	end
	return out
end

function VenueBlockout.trianglesArea(tris: { any }): number
	local sum = 0
	for _, t in tris do
		sum += math.abs(VenueBlockout.area(t))
	end
	return sum
end

-- Does the rectangle touch the polygon's bounding box?
function VenueBlockout.rectTouches(poly: { any }, r: any): boolean
	local bb = VenueBlockout.bbox(poly)
	return r.x0 < bb.x1 and r.x1 > bb.x0 and r.z0 < bb.z1 and r.z1 > bb.z0
end

-- A polygon scaled about a point.
function VenueBlockout.scalePoly(poly: { any }, cx: number, cz: number, f: number): { any }
	local out = {}
	for _, p in poly do
		table.insert(out, { cx + (p[1] - cx) * f, cz + (p[2] - cz) * f })
	end
	return out
end

-- The distance from the centre of a regular-ish convex polygon to its first edge.
local function apothem(poly: { any }, cx: number, cz: number): number
	local p, q = poly[1], poly[2]
	local dx, dz = q[1] - p[1], q[2] - p[2]
	return math.abs((cx - p[1]) * dz - (cz - p[2]) * dx) / math.sqrt(dx * dx + dz * dz)
end

-- Zones ---------------------------------------------------------------------------------

-- Zone name -> polygon, from the layout (rects and polygons alike).
function VenueBlockout.zonePolygons(layout: any): { [string]: { any } }
	local out = {}
	for name, shape in layout.zones do
		out[name] = VenueBlockout.polygon(shape)
	end
	return out
end

-- The zones in a fixed order (alphabetical) so the build is the same every time.
function VenueBlockout.zoneNames(layout: any): { string }
	local names = {}
	for name in layout.zones do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function VenueBlockout.zoneModelName(zone: string): string
	return "BO_" .. zone
end

-- Is the zone sitting inside a larger one (so its floor must sit a little above the other's)?
function VenueBlockout.nestedZones(layout: any): { [string]: boolean }
	local polys = VenueBlockout.zonePolygons(layout)
	local nested = {}
	for name, poly in polys do
		local c = VenueBlockout.centroid(poly)
		for other, op in polys do
			if other ~= name and math.abs(VenueBlockout.area(op)) > math.abs(VenueBlockout.area(poly)) and VenueBlockout.contains(op, c[1], c[2]) then
				nested[name] = true
			end
		end
	end
	return nested
end

-- Which zone a point is in: the smallest one that contains it, or nil.
function VenueBlockout.zoneAt(layout: any, x: number, z: number): string?
	local best, bestArea = nil, math.huge
	for name, poly in VenueBlockout.zonePolygons(layout) do
		local a = math.abs(VenueBlockout.area(poly))
		if a < bestArea and VenueBlockout.contains(poly, x, z) then
			best, bestArea = name, a
		end
	end
	return best
end

-- The floor height of a zone, and of the floor at a point (the smallest zone that has it).
function VenueBlockout.floorOf(layout: any, zone: string): number
	return VenueLayout.floorY(layout, zone)
end

function VenueBlockout.floorAt(layout: any, x: number, z: number): number
	local zone = VenueBlockout.zoneAt(layout, x, z)
	return if zone then VenueLayout.floorY(layout, zone) else 0
end

-- Zones whose floor is cut out of another zone's slab: { [zone] = { child, ... } }.
function VenueBlockout.cutouts(layout: any): { [string]: { string } }
	return layout.cutouts or {}
end

-- The hole the arena's bowl leaves in the Arcade's floor: the rim polygon with the walk-on
-- tunnel's trench joining it, or nil if the layout has no arena.
function VenueBlockout.bowlHole(layout: any): { any }?
	return if layout.arena and layout.arena.rimPoly then layout.arena.rimPoly else nil
end

-- Gates, walls and openings --------------------------------------------------------------

local function wallThickness(wall: any): number
	if wall.thickness then
		return wall.thickness
	end
	return if wall.kind == "low" then 3 elseif wall.kind == "glass" or wall.kind == "skirt" then 0.6 else 2
end
VenueBlockout.wallThickness = wallThickness

-- A point on the closest edge of a polyline to (x, z), and the distance to it.
local function nearestOnPolyline(points: { any }, x: number, z: number): (number, number, number, number)
	local bx, bz, best, bi = points[1][1], points[1][2], math.huge, 1
	for i = 1, #points - 1 do
		local p, q = points[i], points[i + 1]
		local dx, dz = q[1] - p[1], q[2] - p[2]
		local len2 = math.max(dx * dx + dz * dz, 1e-9)
		local t = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / len2, 0, 1)
		local px, pz = p[1] + dx * t, p[2] + dz * t
		local d = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
		if d < best then
			bx, bz, best, bi = px, pz, d, i
		end
	end
	return bx, bz, best, bi
end

local function closed(poly: { any }): { any }
	local pts = table.clone(poly)
	table.insert(pts, poly[1])
	return pts
end

-- The tunnel's trench (the walk-on from Backstage to the stage, under the north loop): the cut it
-- makes in the floors and the deck, and the ramps and walls that make it, or nil.
function VenueBlockout.trench(layout: any): any?
	local tunnel = layout.hooks and layout.hooks.tunnel
	if not tunnel or #tunnel < 3 or not layout.arena then
		return nil
	end
	local half = 8
	local cx = tunnel[1].x
	local rimBox = VenueBlockout.bbox(layout.arena.rimPoly)
	local deckBox = VenueBlockout.bbox(layout.arena.stageDeckPoly)
	-- Where the loop crosses the trench: the closed aisle called Loop, if there is one.
	local roof
	for _, aisle in layout.aisles or {} do
		if aisle.name == "Loop" and aisle.closed then
			local pts = closed(aisle.points)
			for i = 1, #pts - 1 do
				local p, q = pts[i], pts[i + 1]
				if p[2] == q[2] and math.min(p[1], q[1]) <= cx and math.max(p[1], q[1]) >= cx and p[2] < rimBox.z0 then
					roof = rect(cx - half, cx + half, p[2] - aisle.width / 2, p[2] + aisle.width / 2)
				end
			end
		end
	end
	return {
		cx = cx,
		half = half,
		points = tunnel,
		cut = rect(cx - half, cx + half, tunnel[1].z, rimBox.z0), -- through the floors, from Backstage to the rim
		notch = rect(cx - half, cx + half, deckBox.z0 - 0.5, tunnel[3].z), -- through the stage deck
		roof = roof,
	}
end

-- Doors the walk-on tunnel needs where it crosses a wall (the CHAMPIONS wall).
local function tunnelGates(layout: any): { any }
	local trench = VenueBlockout.trench(layout)
	local out = {}
	if not trench then
		return out
	end
	local a, b = trench.points[1], trench.points[#trench.points]
	local rx, rz = 0, b.z - a.z
	for _, w in layout.walls or {} do
		for i = 1, #w.points - 1 do
			local p, q = w.points[i], w.points[i + 1]
			local sx, sz = q[1] - p[1], q[2] - p[2]
			local denom = rx * sz - rz * sx
			if math.abs(denom) > 1e-9 then
				local t = ((p[1] - a.x) * sz - (p[2] - a.z) * sx) / denom
				local u = ((p[1] - a.x) * rz - (p[2] - a.z) * rx) / denom
				if t >= 0 and t <= 1 and u >= 0 and u <= 1 then
					table.insert(out, { name = "TunnelMouth_" .. w.name, x = a.x, z = a.z + rz * t, width = trench.half * 2, top = 14 })
				end
			end
		end
	end
	return out
end

-- The gates as a list { name, x, z, width, top? }: the layout's own plus the walk-on tunnel's.
function VenueBlockout.gates(layout: any): { any }
	local out = {}
	for name, g in layout.gates or {} do
		table.insert(out, { name = name, x = g.x, z = g.z, width = g.width, top = g.top })
	end
	for _, g in tunnelGates(layout) do
		table.insert(out, g)
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

VenueBlockout.CameraGap = 8 -- how wide the balcony rail opens at a balcony camera spot
VenueBlockout.CameraGapRail = 1 -- and how high the rail that closes the gap is

-- Rails and walls the arena's data implies: the rim rail (open at the mouth, the stage and the stage
-- door), the mouth's side walls, the balcony rail (open where the ramps land) and the dome's LED ring.
-- Same shape as layout.walls.
function VenueBlockout.arenaWalls(layout: any): { any }
	local a = layout.arena
	if not a or not a.rimPoly then
		return {}
	end
	local H = Config.Venue.Heights
	local out: { any } = {}
	local pitBox = VenueBlockout.bbox(a.pitPoly)
	local mouthX = (a.mouth.x0 + a.mouth.x1) / 2
	local stageEdge = { a.rimPoly[1], a.rimPoly[2] } -- the north flat is the first edge
	local wing = a.tierSectors and a.tierSectors.WingWest
	local openings = {
		{ x = mouthX, z = a.mouth.z, width = a.mouth.x1 - a.mouth.x0 },
		{ x = (stageEdge[1][1] + stageEdge[2][1]) / 2, z = stageEdge[1][2], width = math.abs(stageEdge[2][1] - stageEdge[1][1]) },
	}
	if wing then -- the stage door: a gap in the rim where the wing meets it
		table.insert(openings, { x = (wing[1][1] + wing[2][1]) / 2, z = (wing[1][2] + wing[2][2]) / 2, width = 10 })
	end
	table.insert(out, { name = "RimRail", points = closed(a.rimPoly), h = H.Rail, y0 = a.rimY, kind = "glass", thickness = 0.4, openings = openings })
	for i, x in { a.mouth.x0, a.mouth.x1 } do
		table.insert(
			out,
			{ name = "MouthWall" .. i, points = { { x, pitBox.z1 }, { x, a.mouth.z } }, h = H.Rail, y0 = a.rimY, kind = "glass", thickness = 0.4 }
		)
	end
	if a.balcony then
		local rail = { name = "BalconyRail", points = closed(a.balcony), h = H.BalconyRail, y0 = a.balconyY, kind = "glass", thickness = 0.4, openings = {} }
		-- An opening's `top` is the height it is open to, so it has to reach the rail's top to leave no lintel.
		local openTop = a.balconyY + H.BalconyRail + 1
		for _, path in { a.balconyRampPaths.West, a.balconyRampPaths.East } do
			local last = path[#path]
			local x, z = nearestOnPolyline(rail.points, last.x, last.z)
			table.insert(rail.openings, { x = x, z = z, width = a.balconyRampPaths.width + 4, top = openTop })
		end
		table.insert(out, rail)
		-- A camera spot flagged `balcony` stands on the deck behind the rail: the rail opens where the spot
		-- is (so the cutscene's camera ray to the stage marks is clear) and a knee-high rail closes the gap.
		for _, spot in layout.hooks and layout.hooks.cameraSpots or {} do
			if spot.balcony then
				local x, z, _, edge = nearestOnPolyline(rail.points, spot.from.x, spot.from.z)
				local p, q = rail.points[edge], rail.points[edge + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local len = math.sqrt(dx * dx + dz * dz)
				local half = VenueBlockout.CameraGap / 2
				table.insert(rail.openings, { x = x, z = z, width = VenueBlockout.CameraGap, top = openTop })
				table.insert(out, {
					name = "BalconyRailGap_" .. spot.name,
					points = { { x - dx / len * half, z - dz / len * half }, { x + dx / len * half, z + dz / len * half } },
					h = VenueBlockout.CameraGapRail,
					y0 = a.balconyY,
					kind = "glass",
					thickness = 0.4,
				})
			end
		end
		-- The dome's LED ring: the rim octagon scaled in to the ring's apothem, from y0 to y1.
		local f = a.dome.ringApothem / apothem(a.rimPoly, a.focus.x, a.focus.z)
		table.insert(out, {
			name = "DomeRing",
			points = closed(VenueBlockout.scalePoly(a.rimPoly, a.focus.x, a.focus.z, f)),
			h = a.dome.y1 - a.dome.y0,
			y0 = a.dome.y0,
			kind = "skirt",
		})
	end
	return out
end

-- Every wall of the layout, normalised: { name, points, h, y0, top, kind, thickness, openings }.
function VenueBlockout.walls(layout: any): { any }
	assert(layout.walls, "the layout needs a walls list")
	local list: { any } = {}
	local function add(w: any)
		table.insert(list, {
			name = w.name,
			points = w.points,
			h = w.h,
			y0 = w.y0 or 0,
			top = (w.y0 or 0) + w.h,
			kind = w.kind or "solid",
			thickness = wallThickness(w),
			openings = w.openings,
		})
	end
	for _, w in layout.walls do
		add(w)
	end
	for _, w in VenueBlockout.arenaWalls(layout) do
		add(w)
	end
	return list
end

-- How far from a wall's centre line a gate may stand and still cut it.
local GATE_REACH = 1.6

-- Every cut a wall gets: { gate, wall, segment, from, to, top, yaw, x, z, width } with from/to the
-- distance along that segment. A gate cuts every wall segment it stands on.
function VenueBlockout.openings(layout: any, walls: { any }?): { any }
	local H = Config.Venue.Heights
	local cuts = {}
	local gates = VenueBlockout.gates(layout)
	for _, w in walls or VenueBlockout.walls(layout) do
		local list = {}
		if w.kind ~= "skirt" then
			for _, g in gates do
				table.insert(list, g)
			end
		end
		for i, o in w.openings or {} do
			table.insert(list, { name = w.name .. "_opening" .. i, x = o.x, z = o.z, width = o.width, top = o.top })
		end
		for si = 1, #w.points - 1 do
			local p, q = w.points[si], w.points[si + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			for _, g in list do
				local t = ((g.x - p[1]) * dx + (g.z - p[2]) * dz) / len
				local off = math.abs((g.x - p[1]) * dz - (g.z - p[2]) * dx) / len
				if off <= GATE_REACH and t >= -EPS and t <= len + EPS then
					table.insert(cuts, {
						gate = g.name,
						wall = w.name,
						segment = si,
						from = math.max(0, t - g.width / 2),
						to = math.min(len, t + g.width / 2),
						top = g.top or H.Door,
						yaw = math.deg(math.atan2(dx, dz)),
						x = g.x,
						z = g.z,
						width = g.width,
					})
				end
			end
		end
	end
	return cuts
end

-- The solid pieces of one wall segment (length `len`, from y0 to y1) once its cuts are taken out:
-- { from, to, y0, y1 } along the segment. A cut whose top is under y1 leaves a lintel above it (from
-- the cut's top, or y0 if the cut is below the wall's foot).
function VenueBlockout.segmentPieces(len: number, y0: number, y1: number, cuts: { any }): { any }
	local sorted = table.clone(cuts)
	table.sort(sorted, function(a, b)
		return a.from < b.from
	end)
	local pieces = {}
	local cursor = 0
	for _, c in sorted do
		if c.from > cursor + EPS then
			table.insert(pieces, { from = cursor, to = c.from, y0 = y0, y1 = y1 })
		end
		if c.top < y1 then
			table.insert(pieces, { from = math.max(c.from, cursor), to = c.to, y0 = math.max(y0, c.top), y1 = y1 })
		end
		cursor = math.max(cursor, c.to)
	end
	if cursor < len - EPS then
		table.insert(pieces, { from = cursor, to = len, y0 = y0, y1 = y1 })
	end
	return pieces
end

-- Risers at every door between floors of different heights: { name, x, z, yaw, w, d, top }, boxes
-- w across the door and d deep, centred on (x, z) and turned by yaw. A step rises at most 0.6.
function VenueBlockout.risers(layout: any, cuts: { any }?): { any }
	local out = {}
	local seen = {}
	for _, c in cuts or VenueBlockout.openings(layout) do
		if not string.find(c.gate, "_opening", 1, true) and not seen[c.gate] then
			seen[c.gate] = true
			local yaw = math.rad(c.yaw)
			local nx, nz = math.cos(yaw), -math.sin(yaw) -- across the wall
			local fa = VenueBlockout.floorAt(layout, c.x + nx * 3, c.z + nz * 3)
			local fb = VenueBlockout.floorAt(layout, c.x - nx * 3, c.z - nz * 3)
			if math.abs(fa - fb) > 0.05 then
				local hi, lo, sx, sz = fa, fb, -nx, -nz -- sx, sz point from the high side to the low side
				if fb > fa then
					hi, lo, sx, sz = fb, fa, nx, nz
				end
				local steps = math.ceil((hi - lo) / 0.6 - 1e-6)
				for k = 1, steps do
					-- The top step sits in the doorway; the lower ones step out on the low side.
					local j = steps - k
					local offset = if j == 0 then 0 else 1 + (j - 1) * 2.5 + 1.25
					table.insert(out, {
						name = ("Riser_%s_%d"):format(c.gate, k),
						x = c.x + sx * offset,
						z = c.z + sz * offset,
						yaw = c.yaw,
						w = c.width,
						d = if j == 0 then 2 else 2.5,
						top = lo + (hi - lo) * k / steps,
					})
				end
			end
		end
	end
	return out
end

-- Floors and ceilings ---------------------------------------------------------------------

local function loopAisle(layout: any): any?
	for _, aisle in layout.aisles or {} do
		if aisle.name == "Loop" and aisle.closed then
			return aisle
		end
	end
	return nil
end

-- The ceilings: { name, poly, y, holes?, slope? } slabs seen from below at height y.
--   * one slab per zone in layout.ceilings, except the Arcade, which is a soffit round the loop: the
--     ring between the loop band's edges (its south flat is higher, as the layout says);
--   * a tunnel with a `slope` { z0, y0, z1, y1 } drops from y0 at z0 to y1 at z1;
--   * the dome over the rotunda at dome.y1.
function VenueBlockout.ceilings(layout: any): { any }
	local polys = VenueBlockout.zonePolygons(layout)
	local list: { any } = {}
	for _, c in layout.ceilings or {} do
		local poly = c.points or polys[c.zone]
		if c.zone == "Arcade" and loopAisle(layout) then
			local aisle = loopAisle(layout)
			local centre = VenueBlockout.centroid(aisle.points)
			local a = apothem(aisle.points, centre[1], centre[2])
			table.insert(list, {
				name = c.name,
				poly = VenueBlockout.scalePoly(aisle.points, centre[1], centre[2], (a + aisle.width / 2) / a),
				holes = { VenueBlockout.scalePoly(aisle.points, centre[1], centre[2], (a - aisle.width / 2) / a) },
				y = c.y,
			})
			if c.south then
				-- The south flat: the loop's southernmost run, between the two vertices with the greatest z.
				local sorted = table.clone(aisle.points)
				table.sort(sorted, function(p, q)
					return p[2] > q[2]
				end)
				local x0, x1 = math.min(sorted[1][1], sorted[2][1]), math.max(sorted[1][1], sorted[2][1])
				table.insert(list, { name = c.name .. "South", poly = VenueBlockout.polygon(rect(x0, x1, c.south.z0, c.south.z1)), y = c.south.y })
			end
		elseif poly then
			table.insert(list, { name = c.name, poly = poly, y = c.y, slope = c.slope })
		end
	end
	local a = layout.arena
	if a and a.rimPoly then
		local f = a.dome.ringApothem / apothem(a.rimPoly, a.focus.x, a.focus.z)
		table.insert(list, { name = "Dome", poly = VenueBlockout.scalePoly(a.rimPoly, a.focus.x, a.focus.z, f), y = a.dome.y1 })
	end
	return list
end

-- Aisles ----------------------------------------------------------------------------------

-- Floor strips for the loop and aisles, each { name, cx, cz, len, width, yaw } (yaw in degrees as
-- VenueLayout uses it). Ends are squared off past the corner, except where an aisle ends in a door.
function VenueBlockout.aisleStrips(layout: any): { any }
	local doors = layout.doors or {}
	local function isDoor(p: any): boolean
		for _, d in doors do
			if math.abs(d[1] - p[1]) < 0.5 and math.abs(d[2] - p[2]) < 0.5 then
				return true
			end
		end
		return false
	end
	local out = {}
	for _, aisle in layout.aisles or {} do
		local pts = table.clone(aisle.points)
		if aisle.closed then
			table.insert(pts, pts[1])
		end
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local ux, uz = dx / len, dz / len
			local startPad = if isDoor(p) then 0 else aisle.width / 2
			local endPad = if isDoor(q) then 0 else aisle.width / 2
			local total = len + startPad + endPad
			local mid = (endPad - startPad) / 2 + len / 2
			table.insert(out, {
				name = ("%s_%d"):format(aisle.name, i),
				aisle = aisle.name,
				cx = p[1] + ux * mid,
				cz = p[2] + uz * mid,
				len = total,
				width = aisle.width,
				yaw = math.deg(math.atan2(dx, dz)),
			})
		end
	end
	return out
end

-- A convex polygon minus a convex polygon, as convex pieces (none of them inside `clip`). Disjoint polygons come back whole.
local function subtractConvex(subject: { any }, clip: { any }): { any }
	if not VenueBlockout.convexOverlap(subject, clip) then
		return { subject }
	end
	local winding = if VenueBlockout.area(clip) > 0 then 1 else -1
	local pieces = {}
	local rest = subject
	for i = 1, #clip do
		if #rest < 3 then
			break
		end
		local p, q = clip[i], clip[i % #clip + 1]
		local a, b = q[2] - p[2], -(q[1] - p[1])
		local c = a * p[1] + b * p[2]
		local outside = VenueBlockout.clipHalfPlane(rest, -a * winding, -b * winding, -c * winding)
		if #outside >= 3 and math.abs(VenueBlockout.area(outside)) > 0.02 then
			table.insert(pieces, outside)
		end
		rest = VenueBlockout.clipHalfPlane(rest, a * winding, b * winding, c * winding)
	end
	return pieces
end

-- The aisle network as convex pieces that do not overlap (the floor pass, 2026-11-03): every corner of an aisle is mitred (the two
-- legs meet on the line between their outer edges, not in two squares poking past each other), an aisle that ends ON the closed
-- loop stops at its centre line (the loop's band is already there), and every piece is cut away from the pieces placed before it, so
-- no two pieces share floor. Returns { { name, aisle, poly } } in the order of layout.aisles; a strip that is cut into several pieces
-- returns several entries with the same name. `name` is "<Aisle>_<leg>" as in aisleStrips.
function VenueBlockout.aisleBlocks(layout: any): { any }
	local doors = layout.doors or {}
	local function near(p: any, q: any): boolean
		return math.abs(p[1] - q[1]) < 0.5 and math.abs(p[2] - q[2]) < 0.5
	end
	local function isDoor(p: any): boolean
		for _, d in doors do
			if near(d, p) then
				return true
			end
		end
		return false
	end
	local function onClosedLoop(p: any, self: any): boolean
		for _, other in layout.aisles or {} do
			if other.closed and other ~= self then
				local pts = other.points
				for i = 1, #pts do
					local a, b = pts[i], pts[i % #pts + 1]
					local dx, dz = b[1] - a[1], b[2] - a[2]
					local t = math.clamp(((p[1] - a[1]) * dx + (p[2] - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
					if math.sqrt((p[1] - (a[1] + dx * t)) ^ 2 + (p[2] - (a[2] + dz * t)) ^ 2) < 0.5 then
						return true
					end
				end
			end
		end
		return false
	end
	local placed = {}
	local out = {}
	for _, aisle in layout.aisles or {} do
		local pts = aisle.points
		local n = #pts
		local half = aisle.width / 2
		local legs = if aisle.closed then n else n - 1
		-- the two edge points at every vertex: a mitre between two legs, a square end (padded, or flush at a door or the loop) at the ends
		local left, right = {}, {}
		for i = 1, n do
			local prev = if i > 1 then pts[i - 1] elseif aisle.closed then pts[n] else nil
			local nextP = if i < n then pts[i + 1] elseif aisle.closed then pts[1] else nil
			local function unit(a: any, b: any): (number, number)
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local len = math.sqrt(dx * dx + dz * dz)
				return dx / len, dz / len
			end
			local p = pts[i]
			if prev and nextP then
				local u1x, u1z = unit(prev, p)
				local u2x, u2z = unit(p, nextP)
				local n1x, n1z, n2x, n2z = -u1z, u1x, -u2z, u2x
				local k = 1 + n1x * n2x + n1z * n2z
				local mx, mz = (n1x + n2x) / k * half, (n1z + n2z) / k * half
				left[i], right[i] = { p[1] + mx, p[2] + mz }, { p[1] - mx, p[2] - mz }
			else
				local ux, uz
				local pad
				if nextP then
					ux, uz = unit(p, nextP)
					pad = if isDoor(p) or onClosedLoop(p, aisle) then 0 else half
					pad = -pad -- the start moves back along the leg
				else
					ux, uz = unit(prev, p)
					pad = if isDoor(p) or onClosedLoop(p, aisle) then 0 else half
				end
				local cx, cz = p[1] + ux * pad, p[2] + uz * pad
				left[i], right[i] = { cx - uz * half, cz + ux * half }, { cx + uz * half, cz - ux * half }
			end
		end
		for i = 1, legs do
			local j = i % n + 1
			local quad = { left[i], left[j], right[j], right[i] }
			if VenueBlockout.area(quad) < 0 then
				quad = { right[i], right[j], left[j], left[i] }
			end
			local pieces = { quad }
			for _, other in placed do
				local next = {}
				for _, piece in pieces do
					for _, cut in subtractConvex(piece, other) do
						table.insert(next, cut)
					end
				end
				pieces = next
			end
			for _, piece in pieces do
				table.insert(out, { name = ("%s_%d"):format(aisle.name, i), aisle = aisle.name, poly = piece })
			end
			table.insert(placed, quad)
		end
	end
	return out
end

-- Things on the floor a landmark must not stand on: the aisles, the stations and reserved slots.
local function floorObstacles(layout: any): { any }
	local list = {}
	for _, s in VenueBlockout.aisleStrips(layout) do
		table.insert(list, VenueBlockout.rectPoly(s.cx, s.cz, s.width, s.len, s.yaw))
	end
	for _, slot in layout.stations or {} do
		table.insert(list, VenueLayout.slotCorners(layout, slot))
	end
	for _, slot in layout.reserved or {} do
		table.insert(list, VenueLayout.slotCorners(layout, slot))
	end
	return list
end
VenueBlockout.floorObstacles = floorObstacles

-- Landmarks --------------------------------------------------------------------------------

-- One tinted box (or cylinder) at its full height per zone, plus the layout's hung landmarks.
-- `prefer` is where it would like to stand when the layout does not say; `key` is its name in
-- layout.landmarks or layout.focalPoints. y0 is the height of its underside above the floor; a
-- landmark with y0 of 12 or more (or `overhead`) hangs and is not checked against the floor.
-- `fixed` ones go exactly where they are given. `anchor = "westEdge"` puts it on the zone's west wall.
local LANDMARKS = {
	{ zone = "Lobby", name = "PalmPlanter", shape = "cylinder", w = 6, d = 6, h = 14, prefer = { 40, 160 } },
	{ zone = "Arcade", name = "FacadeMarquee", shape = "box", w = 72, d = 3, h = 10, y0 = 30, prefer = { 100, 132.6 }, overhead = true, fixed = true },
	{ zone = "EntranceTunnel", name = "TunnelTotem", shape = "box", w = 3, d = 3, h = 10, prefer = { 82, 121 } },
	{ zone = "EntrancePlaza", name = "Joystick", shape = "cylinder", w = 12, d = 12, h = 36, prefer = { 124, 60 }, key = "Joystick" },
	{ zone = "EntrancePlaza", name = "TicketMascot", shape = "box", w = 8, d = 8, h = 14, prefer = { 118, 80 }, key = "TicketMascot" },
	{
		zone = "Raceway",
		name = "RacewayGantry",
		shape = "box",
		w = 34,
		d = 3,
		h = 6,
		y0 = 14,
		prefer = { 172, 82 },
		key = "RacewayGantry",
		overhead = true,
		fixed = true,
	},
	{ zone = "PrizeHall", name = "PrizeWheels", shape = "box", w = 18, d = 3, h = 22, prefer = { 4, 74 }, key = "PrizeWheels" },
	{ zone = "PhotoRest", name = "PhotoBooth1", shape = "box", w = 8, d = 8, h = 10, prefer = { 202, 115 } },
	{ zone = "PhotoRest", name = "PhotoBooth2", shape = "box", w = 8, d = 8, h = 10, prefer = { 226, 115 } },
	{ zone = "SportsCourt", name = "SportsTotem", shape = "box", w = 4, d = 4, h = 24, prefer = { 25, 0 } },
	{ zone = "VideoAlley", name = "VideoTotem", shape = "box", w = 6, d = 6, h = 26, prefer = { 200, 10 } },
	{
		zone = "RetroCorner",
		name = "RetroSign",
		shape = "box",
		w = 9,
		d = 9,
		h = 10,
		y0 = 18,
		prefer = { 26, -132 },
		key = "RetroSign",
		overhead = true,
		fixed = true,
	},
	{
		zone = "RetroCorner",
		name = "CRTCluster",
		shape = "box",
		w = 10,
		d = 10,
		h = 6,
		y0 = 7,
		prefer = { 0, -158 },
		key = "CRTCluster",
		overhead = true,
		fixed = true,
	},
	{
		zone = "PartyRoom",
		name = "PartySign",
		shape = "box",
		w = 20,
		d = 2,
		h = 8,
		y0 = 12,
		prefer = { 193, -124 },
		key = "PartyGlass",
		overhead = true,
		fixed = true,
	},
	{
		zone = "Backstage",
		name = "ChampionsWall",
		shape = "box",
		w = 40,
		d = 2.4,
		h = 10,
		y0 = 6,
		prefer = { 100, -150 },
		key = "ChampionsWall",
		overhead = true,
		fixed = true,
	},
	{
		zone = "MogArena",
		name = "ArenaScreenFrame",
		shape = "box",
		w = 46,
		d = 1,
		h = 26,
		y0 = 21,
		prefer = { 100, -114 },
		key = "ArenaScreen",
		overhead = true,
		fixed = true,
	},
	{ zone = "BoardCafe", name = "StackedDice", shape = "box", w = 10, d = 10, h = 24, prefer = { -230, 40 } },
	{ zone = "FoodCourt", name = "SoftServeCone", shape = "cylinder", w = 8, d = 8, h = 30, prefer = { -100, 60 } },
	{ zone = "ShowLounge", name = "Proscenium", shape = "box", w = 3, d = 44, h = 30, y0 = 4, prefer = { -238.5, -28 }, fixed = true, anchor = "westEdge" },
	{ zone = "JamRooms", name = "GuitarSign", shape = "box", w = 10, d = 2, h = 34, prefer = { -195, -120 } },
	{ zone = "BackHall", name = "Crates", shape = "box", w = 6, d = 6, h = 6, prefer = { -132, -190 } },
	{ zone = "SkyClimb", name = "SkyTower", shape = "box", w = 10, d = 10, h = 62, prefer = { -78, -150 }, key = "SkyTower" },
	{
		zone = "SkyClimb",
		name = "Beacon",
		shape = "box",
		w = 4,
		d = 4,
		h = 4,
		y0 = 62,
		prefer = { -78, -150 },
		key = "SkyTower",
		overhead = true,
		fixed = true,
	},
}

-- The landmarks, each { zone, name, shape, x, z, w, d, h, y0, overhead } with y0 the height of the
-- underside above the zone's floor (the floor height is added by the builder), standing on a clear
-- spot in its zone: the layout's own position if it has one, else the preferred one, else the
-- nearest spot where the footprint is inside the zone and off every aisle and station.
function VenueBlockout.landmarks(layout: any): { any }
	local polys = VenueBlockout.zonePolygons(layout)
	local obstacles = floorObstacles(layout)
	local out = {}
	local placedByKey = {}
	for _, def in LANDMARKS do
		local poly = polys[def.zone]
		if poly then
			local from = def.prefer
			local given = layout.landmarks and layout.landmarks[def.key or def.name] or layout.focalPoints and layout.focalPoints[def.key or def.name]
			if given then
				from = { given.x, given.z }
			end
			local x, z = from[1], from[2]
			if def.anchor == "westEdge" then
				local bb = VenueBlockout.bbox(poly) -- on the zone's west wall, halfway along it
				x, z = bb.x0 + def.w / 2, (bb.z0 + bb.z1) / 2
			elseif def.key and placedByKey[def.key] and def.fixed then
				x, z = placedByKey[def.key][1], placedByKey[def.key][2] -- a beacon stays on its tower
			elseif not def.fixed and not def.overhead then
				x, z = VenueBlockout.clearSpot(poly, def.w, def.d, from[1], from[2], obstacles)
			end
			if def.key then
				placedByKey[def.key] = { x, z }
			end
			table.insert(out, {
				zone = def.zone,
				name = def.name,
				shape = def.shape,
				x = x,
				z = z,
				w = def.w,
				d = def.d,
				h = def.h,
				y0 = def.y0 or 0,
				overhead = def.overhead == true or (def.y0 or 0) >= 12,
			})
		end
	end
	return out
end

-- The point nearest to (px, pz) where a w x d footprint sits inside `poly` and clear of the
-- obstacles. Falls back to (px, pz) if the zone has no such place.
function VenueBlockout.clearSpot(poly: { any }, w: number, d: number, px: number, pz: number, obstacles: { any }): (number, number)
	local function fits(x: number, z: number): boolean
		local foot = VenueBlockout.rectPoly(x, z, w, d, 0)
		for _, v in foot do
			if not VenueBlockout.contains(poly, v[1], v[2]) then
				return false
			end
		end
		for _, o in obstacles do
			if VenueBlockout.convexOverlap(foot, o) then
				return false
			end
		end
		return true
	end
	if fits(px, pz) then
		return px, pz
	end
	local bb = VenueBlockout.bbox(poly)
	local spots = {}
	local x = bb.x0 + w / 2
	while x <= bb.x1 - w / 2 do
		local z = bb.z0 + d / 2
		while z <= bb.z1 - d / 2 do
			table.insert(spots, { x, z, (x - px) ^ 2 + (z - pz) ^ 2 })
			z += 2
		end
		x += 2
	end
	table.sort(spots, function(a, b)
		return a[3] < b[3]
	end)
	for _, s in spots do
		if fits(s[1], s[2]) then
			return s[1], s[2]
		end
	end
	return px, pz
end

-- The mog arena -----------------------------------------------------------------------------

-- The frame of a tier sector: the pit edge it shares (both of its end points are corners of the sector)
-- gives the outward normal n (away from the focus) and c = n . p on that edge. A point's depth into
-- the stands is n . p - c; tier t covers depths (t - 1) * tierDepth to t * tierDepth.
local function sectorFrame(sector: { any }, pit: { any }, focus: any): (number?, number?, number?)
	local function hasCorner(p: any): boolean
		for _, v in sector do
			if math.abs(v[1] - p[1]) < 1e-6 and math.abs(v[2] - p[2]) < 1e-6 then
				return true
			end
		end
		return false
	end
	for i = 1, #pit do
		local p, q = pit[i], pit[i % #pit + 1]
		if hasCorner(p) and hasCorner(q) then
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local nx, nz = dz / len, -dx / len
			if nx * ((p[1] + q[1]) / 2 - focus.x) + nz * ((p[2] + q[2]) / 2 - focus.z) < 0 then
				nx, nz = -nx, -nz
			end
			return nx, nz, nx * p[1] + nz * p[2]
		end
	end
	return nil, nil, nil
end

VenueBlockout.sectorFrame = sectorFrame

-- What the arena's floor is at (x, z): { y, kind } for the stage, the thrust, a tier (by sector), the pit,
-- or nil outside the bowl's solids. This is the same data the blocks are built from.
function VenueBlockout.surfaceAt(layout: any, x: number, z: number): (number?, string?)
	local a = layout.arena
	if a.thrust and x >= a.thrust.x0 and x <= a.thrust.x1 and z >= a.thrust.z0 and z <= a.thrust.z1 then
		return a.stageY, "thrust"
	end
	if VenueBlockout.contains(a.stageDeckPoly, x, z) then
		return a.stageY, "stage"
	end
	for name, sector in a.tierSectors do
		if VenueBlockout.contains(sector, x, z) then
			local nx, nz, c = sectorFrame(sector, a.pitPoly, a.focus)
			if nx then
				local depth = nx * x + nz * z - c
				local tier = math.clamp(math.floor(depth / a.tierDepth) + 1, 1, a.tierCount)
				return a.pitY + tier * a.tierRise, "tier:" .. name .. ":" .. tier
			end
		end
	end
	if VenueBlockout.contains(a.pitPoly, x, z) then
		return a.pitY, "pit"
	end
	return nil, nil
end

-- The rotunda's solids and ramps from layout.arena:
--   prisms  { group, name, poly | tris, y0, y1, kind, cuts? } polygons (or triangles) with a height range;
--           kind: floor, tier, stage, deck
--   boxes   { group, name, x0, x1, z0, z1, y0, y1, kind } axis-aligned blocks (thrust, balcony posts)
--   ramps   { group, name, from = {x, y, z}, to = {x, y, z}, width, thickness, lift?, kind }
--           a ramp's walking surface runs through `from` and `to`; a rail (lift > 0) stands on that line
--   columns the dome columns
function VenueBlockout.arena(layout: any): any
	local a = layout.arena
	local prisms, boxes, ramps = {}, {}, {}
	local trench = VenueBlockout.trench(layout)
	local H = Config.Venue.Heights
	table.insert(prisms, { group = "Bowl", name = "PitFloor", poly = a.pitPoly, y0 = a.pitY - 1, y1 = a.pitY, kind = "floor" })
	-- Tiers: each sector is stepped in bands tierDepth deep, parallel to the pit edge it shares.
	local names = {}
	for name in a.tierSectors do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local sector = a.tierSectors[name]
		local nx, nz, c = sectorFrame(sector, a.pitPoly, a.focus)
		assert(nx, "tier sector " .. name .. " shares no edge with the pit")
		local tris = VenueBlockout.triangulate(sector)
		for t = 1, a.tierCount do
			local inner = if t == 1 then tris else VenueBlockout.clipTriangles(tris, -nx, -nz, -(c + (t - 1) * a.tierDepth))
			table.insert(prisms, {
				group = "Bowl",
				name = ("%sTier%d"):format(name, t),
				tris = inner,
				y0 = a.pitY,
				y1 = a.pitY + t * a.tierRise,
				kind = "tier",
				sector = name,
				tier = t,
			})
		end
	end
	table.insert(prisms, {
		group = "Stage",
		name = "Deck",
		poly = a.stageDeckPoly,
		y0 = a.pitY,
		y1 = a.stageY,
		kind = "stage",
		cuts = if trench then { trench.notch } else nil,
	})
	table.insert(
		boxes,
		{ group = "Stage", name = "Thrust", x0 = a.thrust.x0, x1 = a.thrust.x1, z0 = a.thrust.z0, z1 = a.thrust.z1, y0 = a.pitY, y1 = a.stageY, kind = "stage" }
	)
	-- Balcony: the horseshoe deck, with posts under its outer corners.
	if a.balcony then
		table.insert(prisms, { group = "Balcony", name = "Deck", poly = a.balcony, y0 = a.balconyY - 1, y1 = a.balconyY, kind = "deck" })
		for i = 1, #a.balcony / 2 do
			local p = a.balcony[i]
			local dx, dz = a.focus.x - p[1], a.focus.z - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local px, pz = p[1] + dx / len * 2, p[2] + dz / len * 2
			table.insert(boxes, {
				group = "Balcony",
				name = "Post" .. i,
				x0 = px - 0.75,
				x1 = px + 0.75,
				z0 = pz - 0.75,
				z1 = pz + 0.75,
				y0 = a.rimY,
				y1 = a.balconyY - 1,
				kind = "post",
			})
		end
	end
	-- The mouth ramp: 1:6 from the rim down to the pit's south flat.
	local mx = (a.mouth.x0 + a.mouth.x1) / 2
	table.insert(ramps, {
		group = "Bowl",
		name = "MouthRamp",
		from = { x = mx, y = a.rimY, z = a.mouth.z },
		to = { x = mx, y = a.pitY, z = a.mouth.z - a.mouth.rampRun },
		width = a.mouth.x1 - a.mouth.x0,
		thickness = 1,
		kind = "floor",
	})
	-- The balcony ramps: one slab per leg of each centre line, glass rails along the edges.
	local width = a.balconyRampPaths.width
	for _, side in { "West", "East" } do
		local path = a.balconyRampPaths[side]
		for i = 1, #path - 1 do
			local p, q = path[i], path[i + 1]
			local dx, dz = q.x - p.x, q.z - p.z
			local run = math.sqrt(dx * dx + dz * dz)
			local ux, uz = dx / run, dz / run
			local slope = (q.y - p.y) / run
			-- Overlap the slab into the next leg so the bend has no gap.
			local backPad = if i > 1 then width / 2 else 0
			local frontPad = if i < #path - 1 then width / 2 else 0
			local from = { x = p.x - ux * backPad, y = p.y - slope * backPad, z = p.z - uz * backPad }
			local to = { x = q.x + ux * frontPad, y = q.y + slope * frontPad, z = q.z + uz * frontPad }
			table.insert(ramps, { group = "Balcony", name = ("%sRamp%d"):format(side, i), from = from, to = to, width = width, thickness = 1, kind = "floor" })
			for _, lateral in { -1, 1 } do
				local ox, oz = -uz * lateral * (width / 2 - 0.2), ux * lateral * (width / 2 - 0.2)
				-- The side nearer the focus is open on the last leg, where the ramp meets the deck.
				local towardFocus = ((p.x + ox) - a.focus.x) ^ 2 + ((p.z + oz) - a.focus.z) ^ 2 < (p.x - a.focus.x) ^ 2 + (p.z - a.focus.z) ^ 2
				if not (i == #path - 1 and towardFocus) then
					table.insert(ramps, {
						group = "Balcony",
						name = ("%sRamp%dRail%s"):format(side, i, if lateral < 0 then "A" else "B"),
						from = { x = p.x + ox, y = p.y, z = p.z + oz },
						to = { x = q.x + ox, y = q.y, z = q.z + oz },
						width = 0.4,
						thickness = H.BalconyRail,
						lift = H.BalconyRail / 2,
						kind = "glass",
					})
				end
			end
		end
	end
	return { prisms = prisms, boxes = boxes, ramps = ramps, columns = a.columns or {}, trench = trench }
end

-- Furniture-sized blocks the zones need, placed from the zone outlines so they follow the layout:
-- boxes { group, name, x0..z1, y0, y1 }, ramps and stools.
function VenueBlockout.extras(layout: any): any
	local polys = VenueBlockout.zonePolygons(layout)
	local boxes, ramps, stools = {}, {}, {}
	local lounge, cafe, food = polys.ShowLounge, polys.BoardCafe, polys.FoodCourt
	if lounge then
		-- The Show Lounge stage on its west wall, a 1:4 ramp up to it.
		local bb = VenueBlockout.bbox(lounge)
		local cz = (bb.z0 + bb.z1) / 2
		table.insert(boxes, { group = "ShowLounge", name = "StageDeck", x0 = bb.x0, x1 = bb.x0 + 30, z0 = cz - 22, z1 = cz + 22, y0 = 0, y1 = 4 })
		table.insert(ramps, {
			group = "ShowLounge",
			name = "StageRamp",
			from = { x = bb.x0 + 30 + 16, y = 0, z = cz },
			to = { x = bb.x0 + 30, y = 4, z = cz },
			width = 8,
			thickness = 1,
			kind = "floor",
		})
	end
	if cafe then
		-- Four party booths along the café's west wall.
		local bb = VenueBlockout.bbox(cafe)
		for i = 0, 3 do
			local z = bb.z0 + 30 + i * 14
			table.insert(boxes, { group = "BoardCafe", name = "PartyBooth" .. (i + 1), x0 = bb.x0 + 1, x1 = bb.x0 + 7, z0 = z - 5, z1 = z + 5, y0 = 0, y1 = 4 })
		end
	end
	if food then
		-- The snack counter against the food court's east wall (south of Door A) with its six stools.
		local bb = VenueBlockout.bbox(food)
		local cz = bb.z0 + 52
		table.insert(boxes, { group = "FoodCourt", name = "SnackCounter", x0 = bb.x1 - 10, x1 = bb.x1 - 6, z0 = cz - 15, z1 = cz + 15, y0 = 0, y1 = 4 })
		for i = 1, 6 do
			table.insert(stools, { group = "FoodCourt", name = "SnackStool" .. i, x = bb.x1 - 13, z = cz + (i - 3.5) * 4.5 })
		end
	end
	return { boxes = boxes, ramps = ramps, stools = stools }
end

-- Names ---------------------------------------------------------------------------------------

-- Where a station or reserved slot lives under the venue root: "Arcade/<Zone>" for the arcade
-- zones, "BoardCafe" for the café's tables (the old venue kept them apart from the Arcade).
function VenueBlockout.slotFolder(slot: any): string
	if slot.zone == "BoardCafe" then
		return "BoardCafe"
	end
	return VenueBlockout.ARCADE .. "/" .. slot.zone
end

-- Every path (under the venue root) the blockout must have, as slash-separated names. `staged`
-- picks the arena's name.
function VenueBlockout.requiredPaths(layout: any, staged: boolean): { string }
	local out = {}
	local arena = if staged then VenueBlockout.STAGED_ARENA else VenueBlockout.ARENA
	local base = VenueBlockout.ARCADE .. "/" .. arena
	for _, zone in VenueBlockout.zoneNames(layout) do
		table.insert(out, "Zones/" .. VenueBlockout.zoneModelName(zone) .. "/Floor")
	end
	for _, slot in layout.stations do
		table.insert(out, VenueBlockout.slotFolder(slot) .. "/" .. slot.name)
	end
	for _, slot in layout.reserved or {} do
		table.insert(out, VenueBlockout.slotFolder(slot) .. "/" .. slot.name)
	end
	for _, path in
		{
			"Podium/PromptAnchor",
			"Stage",
			"Screen/Display",
			"ChallengePad",
			"Crowd",
			"CameraSpots",
			"Backstage/Tunnel",
			"Backstage/NextUpMarks",
			"ScreenMirrors",
		}
	do
		table.insert(out, base .. "/" .. path)
	end
	for _, spot in layout.hooks.crowdSpots do
		table.insert(out, base .. "/Crowd/" .. spot.name)
	end
	for _, spot in layout.hooks.cameraSpots do
		table.insert(out, base .. "/CameraSpots/CameraSpot_" .. spot.name)
	end
	for _, mirror in layout.hooks.screenMirrors do
		table.insert(out, base .. "/ScreenMirrors/" .. mirror.name)
	end
	table.insert(out, "Lobby/Spawn")
	return out
end

return VenueBlockout
