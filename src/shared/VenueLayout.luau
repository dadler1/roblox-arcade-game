--!nonstrict
-- The venue's layout as pure data (docs/arcade-redesign.md section 1, docs/venue-layout-v2.md):
-- the zone polygons, the octagonal loop and aisles, the aisle nodes the NPC regulars walk,
-- where every station and reserved game slot goes, the walls, the arena rotunda and its
-- hooks, and the zone-grade polygons. No instances, no services, no Config, so Lune can test
-- it and the VR1 blockout builder can read the same numbers.
--
-- Two layouts live here:
--   "current"   TODAY's live venue (400 x 320). Only what the code reads from it:
--               the regulars' aisle corners and the Arcade's dark-look bounds.
--               This is what Config.Venue.Layout selects until the VR9 cutover.
--   "redesign"  the 480 x 390 venue with the non-rectangular 280 x 330 Arcade (layout v2).
--
-- Conventions: north is -z. A point is { x, z }. A polygon is a list of points, closed
-- implicitly; zones are polygons (a rect { x0, x1, z0, z1 } is still accepted wherever a
-- shape is, and "current" uses one). A station's `cf` is { x, y, z, yaw } with yaw in
-- degrees about Y, exactly as CFrame.Angles(0, yaw, 0): the cabinet's front (the +Z side,
-- where the screen faces and the player sits) points along (sin yaw, cos yaw) in (x, z).
-- Yaw 0 faces south (+z), yaw -90 faces west, yaw 90 faces east. VenueLayout.toCFrame makes
-- the CFrame, and `cf.y` is the floor height of the slot's zone.
--
-- What "redesign" provides (the blockout generator, VenueBlockout/VenueV2, reads these):
--   name, version, bounds (a rect), shell (the outer polygon), spawn
--   zones[name]       polygon (19 zones); floorY[name] (default 0; PrizeHall 1.2); ceilingY[name]
--   walls             { { name, points, h, kind = "solid" | "glass" | "low", y0 = 0, openings } }
--   gates[name]       { x, z, width, top? }       ceilings   { { name, zone, y, ... } }
--   cutouts           { Arcade = { children... } } zones cut out of the Arcade's floor and ceiling
--   columns           { { name, x, z, size, h, shape } } every column outside the arena
--   aisles            { { name, width, points, closed? } }   doors, roomEnds   aisle ends
--   footprints, stations, reserved     (see below)   grades, walk, sightline
--   landmarks, focalPoints
--   arenaFocus-compatible: arena.focus
--
-- ARENA fields (layout.arena). Names the first blockout read keep their old SHAPE (a bounding
-- rect) so it still runs; the polygon versions are new fields with a Poly suffix:
--   focus             { x, y, z }  the centre of the rotunda (100, -4, -58)
--   rim, pit, stageDeck   RECTS { x0, x1, z0, z1 }: bounding boxes of the polygons below (compat)
--   rimPoly           8 points, apothem 56, y rimY        pitPoly   8 points, apothem 32, y pitY
--   stageDeckPoly     6 points: the deck, top y stageY, front edge at z -90
--   thrust            RECT x 90..110, z -90..-66 (unchanged)      stageY, pitY, rimY  numbers
--   mouth             { x0, x1, z, rampRun }  x 86..114, the ramp runs north from z -2
--   tierCount, tierRise, tierDepth   3, 4/3, 8: tier t of a sector tops at pitY + t * tierRise
--   tierSectors       { West, East, SouthWest, SouthEast, WingWest, WingEast } = polygons
--   balconyY          deck top (16); rail top is balconyY + 2.5
--   balcony           12 points: the horseshoe deck polygon (a ring cut open on the north)
--   bridge            RECT x 76..124, z -10..-1, the balcony's south side over the mouth
--   balconyRamps      list of 2 RECTS: bounding boxes of the two ramps (compat)
--   balconyRampPaths  { West = { {x, y, z}, ... }, East = ..., width = 10 } the ramp centrelines
--   columns           the 8 dome columns { name, x, z, size = 3, h = 72 }
--   dome              { y0 = 56, y1 = 72, ringApothem = 54 }
--   markClearRadius   8
-- HOOKS (layout.hooks) keep every old name and shape: podium { promptAnchor, yaw }, stageMarks,
-- screen { center, width, height, yaw }, screenMirrors, challengePad { center, ringDiameter,
-- marks }, crowdSpots (36, { name, side, tier, x, y, z }), cameraSpots { name, from, look,
-- proposed? }, tunnel (3 points), nextUpMarks (2 points). Only the numbers moved.

local VenueLayout = {}

local EPS = 1e-6
local LEG_MARGIN = 0.1 -- aisle legs are cut a little under the limit so rounding never tips one over
local TURN_STEP = 45 -- every aisle turn is a multiple of this many degrees

local function rect(x0: number, x1: number, z0: number, z1: number)
	return { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
end

local function r3(n: number): number
	return math.floor(n * 1000 + 0.5) / 1000
end

-- A yaw in degrees brought into -180..180, rounded to a thousandth.
local function yawOf(degrees: number): number
	return r3((degrees + 180) % 360 - 180)
end

local function distance(a: any, b: any): number
	local dx, dz = a[1] - b[1], a[2] - b[2]
	return math.sqrt(dx * dx + dz * dz)
end

-- Shapes and tests ---------------------------------------------------------------------

-- Does an axis-aligned rectangle contain the point?
function VenueLayout.inRect(r: any, x: number, z: number): boolean
	return x >= r.x0 - EPS and x <= r.x1 + EPS and z >= r.z0 - EPS and z <= r.z1 + EPS
end

local function rectPolygon(r: any)
	return { { r.x0, r.z0 }, { r.x1, r.z0 }, { r.x1, r.z1 }, { r.x0, r.z1 } }
end

-- A shape (rect, { points = ... } or a bare list of points) as a polygon.
function VenueLayout.toPolygon(shape: any): { any }
	if shape.points then
		return shape.points
	elseif shape.x0 then
		return rectPolygon(shape)
	end
	return shape
end

-- The distance from a point to the segment a-b.
local function segmentDistance(px: number, pz: number, a: any, b: any): number
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp(((px - a[1]) * dx + (pz - a[2]) * dz) / len2, 0, 1) else 0
	local cx, cz = a[1] + dx * t, a[2] + dz * t
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

-- The distance from a point to the nearest edge of a polygon.
function VenueLayout.distanceToBoundary(poly: { any }, x: number, z: number): number
	local best = math.huge
	for i = 1, #poly do
		best = math.min(best, segmentDistance(x, z, poly[i], poly[i % #poly + 1]))
	end
	return best
end

-- Is the point inside the polygon? The boundary counts as inside. Works for concave polygons.
function VenueLayout.inPolygon(poly: { any }, x: number, z: number): boolean
	if VenueLayout.distanceToBoundary(poly, x, z) <= 1e-6 then
		return true
	end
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

-- Inside a shape, and at least `inset` studs from its edge (inset 0: the boundary counts).
function VenueLayout.insideShape(shape: any, x: number, z: number, inset: number?): boolean
	local poly = VenueLayout.toPolygon(shape)
	if not VenueLayout.inPolygon(poly, x, z) then
		return false
	end
	return (inset or 0) <= 0 or VenueLayout.distanceToBoundary(poly, x, z) >= inset
end

-- The bounding rect of a polygon.
function VenueLayout.polygonBox(poly: { any }): any
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in poly do
		x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2])
	end
	return rect(x0, x1, z0, z1)
end

-- Signed area: positive when the points run counter-clockwise (x right, z up the page).
function VenueLayout.polygonArea(poly: { any }): number
	local sum = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		sum += p[1] * q[2] - q[1] * p[2]
	end
	return sum / 2
end

local function cross(o: any, a: any, b: any): number
	return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1])
end

-- Do the segments p1-p2 and p3-p4 cross or touch?
local function segmentsMeet(p1: any, p2: any, p3: any, p4: any): boolean
	local d1, d2, d3, d4 = cross(p3, p4, p1), cross(p3, p4, p2), cross(p1, p2, p3), cross(p1, p2, p4)
	if ((d1 > EPS and d2 < -EPS) or (d1 < -EPS and d2 > EPS)) and ((d3 > EPS and d4 < -EPS) or (d3 < -EPS and d4 > EPS)) then
		return true
	end
	local function onSeg(a: any, b: any, c: any): boolean -- c on segment a-b, given they are collinear
		return c[1] >= math.min(a[1], b[1]) - EPS
			and c[1] <= math.max(a[1], b[1]) + EPS
			and c[2] >= math.min(a[2], b[2]) - EPS
			and c[2] <= math.max(a[2], b[2]) + EPS
	end
	return (math.abs(d1) <= EPS and onSeg(p3, p4, p1))
		or (math.abs(d2) <= EPS and onSeg(p3, p4, p2))
		or (math.abs(d3) <= EPS and onSeg(p1, p2, p3))
		or (math.abs(d4) <= EPS and onSeg(p1, p2, p4))
end

-- A simple polygon has no repeated corner and no two edges that cross or touch except
-- neighbours at their shared corner.
function VenueLayout.isSimple(poly: { any }): boolean
	local n = #poly
	if n < 3 then
		return false
	end
	for i = 1, n do
		for j = i + 1, n do
			if poly[i][1] == poly[j][1] and poly[i][2] == poly[j][2] then
				return false
			end
		end
	end
	for i = 1, n do
		for j = i + 1, n do
			local adjacent = j == i + 1 or (i == 1 and j == n)
			if not adjacent and segmentsMeet(poly[i], poly[i % n + 1], poly[j], poly[j % n + 1]) then
				return false
			end
		end
	end
	return true
end

-- Do two convex polygons ({ {x, z}, ... }) overlap by more than a hair? Touching edges don't count.
local function polygonsOverlap(a: { any }, b: { any }): boolean
	for _, poly in { a, b } do
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			local nx, nz = -(q[2] - p[2]), q[1] - p[1] -- an edge normal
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
				return false -- a gap, or only touching, along this axis
			end
		end
	end
	return true
end
VenueLayout.convexOverlap = polygonsOverlap

-- The floor rectangle a slot needs, as four { x, z } corners: its width across, and how far it
-- reaches behind and in front of its origin (the front is where the player stands or sits).
function VenueLayout.slotCorners(layout: any, slot: any): { any }
	local fp = layout.footprints[slot.gameType]
	local yaw = math.rad(slot.cf.yaw)
	local s, c = math.sin(yaw), math.cos(yaw)
	local out = {}
	for _, corner in { { -fp.w / 2, -fp.back }, { fp.w / 2, -fp.back }, { fp.w / 2, fp.front }, { -fp.w / 2, fp.front } } do
		local lx, lz = corner[1], corner[2]
		table.insert(out, { slot.cf.x + lx * c + lz * s, slot.cf.z - lx * s + lz * c })
	end
	return out
end

-- Does a slot overlap a CONVEX shape (an aisle polygon, a rect)? Rotated rectangles are exact.
function VenueLayout.slotOverlapsPolygon(layout: any, slot: any, shape: any): boolean
	return polygonsOverlap(VenueLayout.slotCorners(layout, slot), VenueLayout.toPolygon(shape))
end
VenueLayout.slotOverlapsRect = VenueLayout.slotOverlapsPolygon

function VenueLayout.slotsOverlap(layout: any, a: any, b: any): boolean
	return polygonsOverlap(VenueLayout.slotCorners(layout, a), VenueLayout.slotCorners(layout, b))
end

-- Is the whole slot inside a shape (a polygon or a rect)? All four corners are tested.
function VenueLayout.slotInside(layout: any, slot: any, shape: any): boolean
	for _, v in VenueLayout.slotCorners(layout, slot) do
		if not VenueLayout.insideShape(shape, v[1], v[2]) then
			return false
		end
	end
	return true
end

-- Where Seat1 sits (x, z): `seat` studs in front of the origin.
function VenueLayout.seatPoint(layout: any, slot: any): { number }
	local fp = layout.footprints[slot.gameType]
	local yaw = math.rad(slot.cf.yaw)
	local d = fp.seat or fp.front
	return { slot.cf.x + math.sin(yaw) * d, slot.cf.z + math.cos(yaw) * d }
end

function VenueLayout.toCFrame(cf: any): CFrame
	return CFrame.new(cf.x, cf.y, cf.z) * CFrame.Angles(0, math.rad(cf.yaw), 0)
end

-- Total length of a walk through points ({ x, z } pairs).
function VenueLayout.pathLength(points: { any }): number
	local total = 0
	for i = 2, #points do
		total += distance(points[i - 1], points[i])
	end
	return total
end

-- Version check for Venue.ensure: a saved venue with no LayoutVersion is the old layout (1).
-- "ok", "older" (the venue predates the code) or "newer" (the venue is ahead of the code).
function VenueLayout.versionStatus(stored: any, expected: number): string
	local version = if type(stored) == "number" then stored else 1
	if version == expected then
		return "ok"
	end
	return if version < expected then "older" else "newer"
end

-- The floor height of a zone (0 unless the layout says otherwise).
function VenueLayout.floorY(layout: any, zone: string): number
	return layout.floorY and layout.floorY[zone] or 0
end

function VenueLayout.gradeAt(layout: any, x: number, z: number): string
	local found = "neutral"
	for _, g in layout.grades do
		if VenueLayout.insideShape(g.rect, x, z) then
			found = g.grade -- later entries sit inside earlier ones, so the last match wins
		end
	end
	return found
end

-- Aisles ---------------------------------------------------------------------------------

-- The legs of an aisle as { p, q } pairs, the closing leg included for a closed aisle.
local function aisleLegs(aisle: any): { any }
	local legs = {}
	local pts = aisle.points
	local count = if aisle.closed then #pts else #pts - 1
	for i = 1, count do
		table.insert(legs, { pts[i], pts[i % #pts + 1] })
	end
	return legs
end

-- The floor of each aisle leg as an oriented rectangle with a square cap half the width past
-- each end, so corners and junctions are covered: { name, aisle, corners = { {x, z} x 4 } }.
-- The corners run round the rectangle, so each is a convex polygon.
function VenueLayout.aislePolygons(layout: any): { any }
	local out = {}
	for _, aisle in layout.aisles or {} do
		local half = aisle.width / 2
		for i, leg in aisleLegs(aisle) do
			local p, q = leg[1], leg[2]
			local len = distance(p, q)
			local ux, uz = (q[1] - p[1]) / len, (q[2] - p[2]) / len
			local nx, nz = -uz, ux
			local ax, az = p[1] - ux * half, p[2] - uz * half
			local bx, bz = q[1] + ux * half, q[2] + uz * half
			table.insert(out, {
				name = ("%s_%d"):format(aisle.name, i),
				aisle = aisle.name,
				corners = {
					{ ax + nx * half, az + nz * half },
					{ bx + nx * half, bz + nz * half },
					{ bx - nx * half, bz - nz * half },
					{ ax - nx * half, az - nz * half },
				},
			})
		end
	end
	return out
end

-- The aisle corners the regulars walk, as { { x, z }, ... } (the Config.Regulars.Aisles format),
-- and the legs between neighbours as { { i, j }, ... }. Legs may run at any angle (every turn must
-- be a multiple of 45 degrees). Each leg is cut into pieces no longer than `maxLeg`
-- (Config.Regulars.LinkDistance), and a junction where one aisle's waypoint lies on another's leg
-- becomes a node on both. "current" is a fixed hand-placed list and returns no legs.
function VenueLayout.aisleNodes(layout: any, maxLeg: number): ({ any }, { any }?)
	if not layout.aisles then
		return layout.nodes, nil
	end
	local waypoints = {}
	for _, aisle in layout.aisles do
		for _, p in aisle.points do
			table.insert(waypoints, p)
		end
	end
	local nodes, index, legs, legSeen = {}, {}, {}, {}
	local function nodeAt(p: any): number
		local x, z = tonumber(("%.2f"):format(p[1])) :: number, tonumber(("%.2f"):format(p[2])) :: number
		local key = x .. "," .. z
		if not index[key] then
			table.insert(nodes, { x, z })
			index[key] = #nodes
		end
		return index[key]
	end
	local function addLeg(a: any, b: any)
		local i, j = nodeAt(a), nodeAt(b)
		if i == j then
			return
		end
		local lo, hi = math.min(i, j), math.max(i, j)
		local key = lo .. "," .. hi
		if not legSeen[key] then
			legSeen[key] = true
			table.insert(legs, { lo, hi })
		end
	end
	for _, aisle in layout.aisles do
		local list = aisleLegs(aisle)
		for k, leg in list do
			local p, q = leg[1], leg[2]
			local len = distance(p, q)
			assert(len > EPS, "an aisle leg has no length: " .. aisle.name)
			-- Every turn is a multiple of 45 degrees.
			local nextLeg = list[k % #list + 1]
			if nextLeg and (k < #list or aisle.closed) then
				local a, b = nextLeg[1], nextLeg[2]
				local ang = math.deg(
					math.atan2((q[1] - p[1]) * (b[2] - a[2]) - (q[2] - p[2]) * (b[1] - a[1]), (q[1] - p[1]) * (b[1] - a[1]) + (q[2] - p[2]) * (b[2] - a[2]))
				)
				assert(math.abs(ang / TURN_STEP - math.floor(ang / TURN_STEP + 0.5)) < 0.01, "aisle turns must be multiples of 45 degrees: " .. aisle.name)
			end
			local stops = { p, q }
			for _, w in waypoints do
				local t = ((w[1] - p[1]) * (q[1] - p[1]) + (w[2] - p[2]) * (q[2] - p[2])) / len
				local off = math.abs((w[1] - p[1]) * (q[2] - p[2]) - (w[2] - p[2]) * (q[1] - p[1])) / len
				if off < 1e-4 and t > 1e-4 and t < len - 1e-4 then
					table.insert(stops, w)
				end
			end
			table.sort(stops, function(a, b)
				return distance(p, a) < distance(p, b)
			end)
			for s = 1, #stops - 1 do
				local u, v = stops[s], stops[s + 1]
				local d = distance(u, v)
				if d > EPS then
					local pieces = math.max(1, math.ceil(d / (maxLeg - LEG_MARGIN)))
					local prev = u
					for step = 1, pieces do
						local at = if step == pieces then v else { u[1] + (v[1] - u[1]) * step / pieces, u[2] + (v[2] - u[2]) * step / pieces }
						addLeg(prev, at)
						prev = at
					end
				end
			end
		end
	end
	return nodes, legs
end

-- The layouts -----------------------------------------------------------------------------

local layouts: { [string]: any } = {}

-- Today's live venue. The corners are the hand-placed list RegularService has always used.
layouts.current = {
	name = "current",
	version = 1,
	nodes = {
		{ 72, 84 },
		{ 72, 44 },
		{ 72, 6 },
		{ 72, -40 },
		{ 72, -84 },
		{ 72, -120 },
		{ 100, -120 },
		{ 130, -120 },
		{ 160, -120 },
		{ 168, -90 },
		{ 168, -50 },
		{ 168, -10 },
		{ 168, 28 },
		{ 168, 60 },
		{ 168, 90 },
		{ 132, 84 },
		{ 100, 84 },
		{ 130, 52 },
		{ 100, 28 },
		{ 130, 28 },
		{ 160, 28 },
		{ 100, -62 },
		{ 140, -72 },
		{ 96, -30 },
	},
	arcadeBounds = rect(60, 200, -160, 100),
	arcadeExclude = {},
}

-- The generators for slots (docs/venue-layout-v2.md section 6). Each returns { x, z, yaw } entries.
-- arc: slot n sits at c - r * (sin psi, cos psi) facing yaw psi, so every front looks at the centre c.
local function arcSlots(c: { number }, r: number, psis: { number }): { any }
	local out = {}
	for _, psi in psis do
		local rad = math.rad(psi)
		table.insert(out, { c[1] - r * math.sin(rad), c[2] - r * math.cos(rad), psi })
	end
	return out
end

-- row: slot n sits at start + (n - 1) * step, all with the same yaw.
local function rowSlots(start: { number }, step: { number }, count: number, yaw: number): { any }
	local out = {}
	for n = 1, count do
		table.insert(out, { start[1] + (n - 1) * step[1], start[2] + (n - 1) * step[2], yaw })
	end
	return out
end

local function buildRedesign()
	-- Zones (polygons) -----------------------------------------------------------------------
	local shell = { { -210, -200 }, { 210, -200 }, { 240, -170 }, { 240, 170 }, { 220, 190 }, { -220, 190 }, { -240, 170 }, { -240, -170 } }
	local zones = {
		Lobby = { { -240, 130 }, { 240, 130 }, { 240, 170 }, { 220, 190 }, { -220, 190 }, { -240, 170 } },
		Arcade = { { -40, -200 }, { 210, -200 }, { 240, -170 }, { 240, 130 }, { -40, 130 } },
		EntranceTunnel = { { 64, 130 }, { 136, 130 }, { 115, 109 }, { 85, 109 } },
		EntrancePlaza = { { 85, 109 }, { 115, 109 }, { 152, 72 }, { 152, 26 }, { 48, 26 }, { 48, 72 } },
		Raceway = { { 136, 130 }, { 190, 130 }, { 190, 54 }, { 206, 38 }, { 152, 38 }, { 152, 72 }, { 115, 109 } },
		PhotoRest = { { 190, 130 }, { 240, 130 }, { 240, 38 }, { 206, 38 }, { 190, 54 } },
		PrizeHall = { { -40, 130 }, { 64, 130 }, { 85, 109 }, { 48, 72 }, { 48, 44 }, { -40, 44 } },
		SportsCourt = { { -40, 44 }, { 48, 44 }, { 48, 18 }, { 10, -20 }, { 10, -96 }, { -12, -118 }, { -40, -118 } },
		RetroCorner = { { -40, -200 }, { 44, -200 }, { 44, -150 }, { 0, -106 }, { -12, -118 }, { -40, -118 } },
		Backstage = { { 44, -200 }, { 156, -200 }, { 156, -160 }, { 146, -150 }, { 54, -150 }, { 44, -160 } },
		PartyRoom = { { 156, -200 }, { 210, -200 }, { 240, -170 }, { 240, -150 }, { 214, -124 }, { 172, -124 }, { 156, -140 } },
		VideoAlley = { { 192, -104 }, { 200, -112 }, { 240, -112 }, { 240, 30 }, { 232, 38 }, { 200, 38 }, { 192, 30 } },
		MogArena = { { 72, -125 }, { 128, -125 }, { 167, -86 }, { 167, -30 }, { 128, 9 }, { 72, 9 }, { 33, -30 }, { 33, -86 } },
		BoardCafe = { { -240, 34 }, { -156, 34 }, { -130, 60 }, { -130, 130 }, { -240, 130 } },
		FoodCourt = { { -130, 130 }, { -40, 130 }, { -40, 30 }, { -64, 6 }, { -128, 6 }, { -156, 34 }, { -130, 60 } },
		ShowLounge = { { -240, -90 }, { -40, -90 }, { -40, 30 }, { -64, 6 }, { -128, 6 }, { -156, 34 }, { -240, 34 } },
		JamRooms = { { -210, -200 }, { -150, -200 }, { -150, -90 }, { -240, -90 }, { -240, -170 } },
		BackHall = { { -150, -200 }, { -118, -200 }, { -118, -120 }, { -150, -120 } },
		SkyClimb = { { -118, -200 }, { -40, -200 }, { -40, -90 }, { -150, -90 }, { -150, -120 }, { -118, -120 } },
	}
	-- Zones that sit inside the Arcade polygon; their floor and ceiling are cut out of the Arcade's.
	local arcadeChildren = {
		"EntranceTunnel",
		"EntrancePlaza",
		"Raceway",
		"PhotoRest",
		"PrizeHall",
		"SportsCourt",
		"RetroCorner",
		"Backstage",
		"PartyRoom",
		"VideoAlley",
		"MogArena",
	}
	local floorY = { PrizeHall = 1.2 }
	local ceilingY = {
		Lobby = 32,
		EntranceTunnel = 18, -- sloping to 16 at z 109, see `ceilings`
		EntrancePlaza = 40,
		Raceway = 24,
		PhotoRest = 16,
		PrizeHall = 22,
		Arcade = 30, -- the loop ring; 32 over the south flat
		SportsCourt = 36,
		RetroCorner = 14,
		VideoAlley = 14,
		PartyRoom = 20,
		Backstage = 20,
		MogArena = 72,
		BoardCafe = 36,
		FoodCourt = 30,
		ShowLounge = 34,
		JamRooms = 16,
		BackHall = 12,
		SkyClimb = 72,
	}
	local ceilings = {}
	for _, name in
		{
			"Lobby",
			"EntranceTunnel",
			"EntrancePlaza",
			"Raceway",
			"PhotoRest",
			"PrizeHall",
			"Arcade",
			"SportsCourt",
			"RetroCorner",
			"VideoAlley",
			"PartyRoom",
			"Backstage",
			"BoardCafe",
			"FoodCourt",
			"ShowLounge",
			"JamRooms",
			"BackHall",
			"SkyClimb",
		}
	do
		table.insert(ceilings, { name = name, zone = name, y = ceilingY[name] })
	end
	-- The tunnel's ceiling drops from 18 at the lip to 16 at the pinch (the blockout may use `y`).
	ceilings[2].slope = { z0 = 130, y0 = 18, z1 = 109, y1 = 16 }
	-- The Arcade's ceiling is 32 over the south flat of the loop.
	ceilings[7].south = { z0 = 10, z1 = 26, y = 32 }

	-- Aisles (section 3) -----------------------------------------------------------------------
	local aisles = {
		{
			name = "Loop",
			width = 16,
			closed = true,
			points = { { 68, 18 }, { 132, 18 }, { 176, -26 }, { 176, -90 }, { 132, -134 }, { 68, -134 }, { 24, -90 }, { 24, -26 } },
		},
		{ name = "EntranceAxis", width = 20, points = { { 100, 130 }, { 100, 94 }, { 100, 40 }, { 100, 18 } } },
		{ name = "PrizeWalk", width = 12, points = { { 100, 94 }, { -40, 94 } } },
		{ name = "RaceApron", width = 10, points = { { 100, 40 }, { 146, 40 }, { 146, 72 }, { 124, 94 }, { 100, 94 } } },
		{ name = "DoorB", width = 10, points = { { 24, -58 }, { -40, -58 } } },
		{ name = "RetroWalk", width = 10, points = { { 46, -112 }, { 12, -146 } } },
		{ name = "PartyWalk", width = 10, points = { { 149, -117 }, { 190, -158 } } },
		{ name = "VideoDoor", width = 10, points = { { 176, -58 }, { 214, -58 } } },
		{ name = "VideoSpine", width = 10, points = { { 214, -104 }, { 214, -58 }, { 214, 130 } } },
	}

	-- Footprints: width across, reach behind and in front of the origin, and where Seat1 sits.
	local cabinet = { w = 5, back = 2, front = 7, seat = 5.2 }
	local footprints = {
		Snake = cabinet,
		SnackDrop = cabinet,
		RunEscape = cabinet,
		BrickBuddies = { w = 7, back = 2, front = 7, seat = 5.2 },
		MountainRacers = { w = 16, back = 2, front = 7.5, seat = 5.4 },
		SpellVolley = { w = 6, back = 8.2, front = 8.2, seat = 6.8 },
		BasketToss = { w = 6, back = 7.5, front = 10.5, seat = 9.2 },
		Checkers = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		Mancala = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		FourInRow = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		-- Reserved game slots (never dummy cabinets, plan 1c)
		RampRoll = { w = 6, back = 18, front = 18 },
		MoleMallet = cabinet,
		TargetGallery = cabinet,
		TowerStack = cabinet,
		BottleSplash = cabinet,
		ShuffleSlide = { w = 6, back = 8, front = 8 },
		Claw = { w = 8, back = 4, front = 4 },
	}

	-- Stations and reserved slots (section 6) ----------------------------------------------------
	local stations, reserved = {}, {}
	local function put(list: { any }, name: string, gameType: string, zone: string, at: { number }, extra: any?)
		local slot = {
			name = name,
			gameType = gameType,
			zone = zone,
			cf = { x = r3(at[1]), y = floorY[zone] or 0, z = r3(at[2]), yaw = yawOf(at[3]) },
		}
		for k, v in extra or {} do
			slot[k] = v
		end
		table.insert(list, slot)
	end
	local function station(gameType: string, zone: string, placed: { any }, first: number?)
		for n, at in placed do
			put(stations, ("%s_%d"):format(gameType, n + (first or 1) - 1), gameType, zone, at)
		end
	end
	local function hold(gameType: string, zone: string, wave: string, placed: { any }, first: number?)
		for n, at in placed do
			put(reserved, ("Reserved_%s_%d"):format(gameType, n + (first or 1) - 1), gameType, zone, at, { wave = wave })
		end
	end

	-- Board Café: three rugs of three tables around a lamp, each table facing the lamp (unchanged).
	for _, rug in { { "Checkers", -208, 98 }, { "Mancala", -162, 98 }, { "FourInRow", -185, 55 } } do
		local placed = {}
		for n = 1, 3 do
			local theta = math.rad(90 + (n - 1) * 120)
			local x, z = rug[2] + math.cos(theta) * 11, rug[3] + math.sin(theta) * 11
			-- Seat1 is on the +Z side, away from the lamp, as in Venue.boardTable.
			placed[n] = { x, z, math.deg(math.atan2(rug[2] - x, rug[3] - z)) + 180 }
		end
		station(rug[1], "BoardCafe", placed)
	end
	station("Snake", "EntrancePlaza", arcSlots({ 75, 80 }, 18, { 15, 45, 75 }))
	station("MountainRacers", "Raceway", arcSlots({ 120, 82 }, 56, { -100, -80 }))
	hold("MountainRacers", "Raceway", "racer", arcSlots({ 120, 82 }, 56, { -120, -60 }), 3)
	station("SnackDrop", "RetroCorner", arcSlots({ 0, -158 }, 26, { -5, 15, 35 }))
	hold("TowerStack", "RetroCorner", "1b", arcSlots({ 0, -158 }, 26, { 55, 75, 95 }))
	station("BrickBuddies", "PartyRoom", arcSlots({ 196, -152 }, 30, { -20, -45, -70 }))
	hold("ShuffleSlide", "PartyRoom", "1b", rowSlots({ 166, -166 }, { 10, -10 }, 3, 0))
	station("RunEscape", "VideoAlley", arcSlots({ 197, -58 }, 32, { -75, -90, -105 }))
	hold("MoleMallet", "VideoAlley", "1", rowSlots({ 199, -90 }, { 0, 8 }, 3, 45))
	hold("TargetGallery", "VideoAlley", "1", rowSlots({ 199, -40 }, { 0, 8 }, 3, 135))
	station("BasketToss", "SportsCourt", rowSlots({ -31, -101 }, { 0, 14 }, 3, 60))
	station("SpellVolley", "SportsCourt", rowSlots({ -6, -106 }, { 0, 17 }, 3, 45))
	hold("BottleSplash", "SportsCourt", "1b", rowSlots({ -36, -44 }, { 0, 10 }, 2, 120))
	hold("RampRoll", "SportsCourt", "1", rowSlots({ 29.27, 26.73 }, { -4.95, -4.95 }, 6, 135))
	hold("Claw", "PrizeHall", "claw", arcSlots({ 4, 74 }, 24, { -60, -36, -12, 12, 36, 60 }))

	-- The arena rotunda (section 7) ------------------------------------------------------------
	local rimPoly = { { 76, -114 }, { 124, -114 }, { 156, -82 }, { 156, -34 }, { 124, -2 }, { 76, -2 }, { 44, -34 }, { 44, -82 } }
	local pitPoly = { { 86, -90 }, { 114, -90 }, { 132, -72 }, { 132, -44 }, { 114, -26 }, { 86, -26 }, { 68, -44 }, { 68, -72 } }
	local stageDeckPoly = { { 76, -114 }, { 124, -114 }, { 140, -98 }, { 140, -90 }, { 60, -90 }, { 60, -98 } }
	local rampPaths = {
		West = { { x = 38, y = 0, z = -82 }, { x = 38, y = 12.62, z = -31.51 }, { x = 47.55, y = 16, z = -21.96 } },
		East = { { x = 162, y = 0, z = -82 }, { x = 162, y = 12.62, z = -31.51 }, { x = 152.45, y = 16, z = -21.96 } },
	}
	local rampWidth = 10
	local function rampBox(path: { any }): any
		local box = VenueLayout.polygonBox((function()
			local pts = {}
			for _, p in path do
				table.insert(pts, { p.x, p.z })
			end
			return pts
		end)())
		return rect(box.x0 - rampWidth / 2, box.x1 + rampWidth / 2, box.z0, box.z1)
	end
	local domeColumns = {}
	for i, c in { { 76.86, -112 }, { 123.14, -112 }, { 154, -81.14 }, { 154, -34.86 }, { 123.14, -4 }, { 76.86, -4 }, { 46, -34.86 }, { 46, -81.14 } } do
		table.insert(domeColumns, { name = ("DomeColumn_%d"):format(i), x = c[1], z = c[2], size = 3, h = 72, shape = "square" })
	end
	local arena = {
		focus = { x = 100, y = -4, z = -58 },
		rimPoly = rimPoly,
		pitPoly = pitPoly,
		stageDeckPoly = stageDeckPoly,
		rim = VenueLayout.polygonBox(rimPoly),
		pit = VenueLayout.polygonBox(pitPoly),
		stageDeck = VenueLayout.polygonBox(stageDeckPoly),
		pitY = -4,
		rimY = 0,
		tierCount = 3,
		tierRise = 4 / 3,
		tierDepth = 8,
		stageY = 2,
		thrust = rect(90, 110, -90, -66),
		mouth = { x0 = 86, x1 = 114, z = -2, rampRun = 24 }, -- 1:6 from y 0 down to the pit's south flat
		balconyY = 16, -- deck top; rail top 18.5; open over the NW, N and NE sides (stage and screen)
		balcony = {
			{ 43, -81.61 },
			{ 43, -34.39 },
			{ 76.39, -1 },
			{ 123.61, -1 },
			{ 157, -34.39 },
			{ 157, -81.61 },
			{ 148, -77.88 },
			{ 148, -38.12 },
			{ 119.88, -10 },
			{ 80.12, -10 },
			{ 52, -38.12 },
			{ 52, -77.88 },
		},
		bridge = rect(76, 124, -10, -1), -- the balcony's south side, over the mouth
		balconyRamps = { rampBox(rampPaths.West), rampBox(rampPaths.East) },
		balconyRampPaths = { West = rampPaths.West, East = rampPaths.East, width = rampWidth }, -- 1:4, open underneath with glass sides
		tierSectors = {
			West = { { 44, -82 }, { 68, -72 }, { 68, -44 }, { 44, -34 } },
			East = { { 156, -82 }, { 132, -72 }, { 132, -44 }, { 156, -34 } },
			SouthWest = { { 44, -34 }, { 68, -44 }, { 86, -26 }, { 86, -2 }, { 76, -2 } },
			SouthEast = { { 156, -34 }, { 132, -44 }, { 114, -26 }, { 114, -2 }, { 124, -2 } },
			WingWest = { { 44, -82 }, { 60, -98 }, { 60, -90 }, { 86, -90 }, { 68, -72 } }, -- wing stairs up to the deck
			WingEast = { { 156, -82 }, { 140, -98 }, { 140, -90 }, { 114, -90 }, { 132, -72 } },
		},
		markClearRadius = 8,
		dome = { y0 = 56, y1 = 72, ringApothem = 54 },
		columns = domeColumns,
	}

	-- Crowd spots: 36, numbered West, East, then South (the SW and SE diagonals).
	local crowd = {}
	local function spot(side: string, tier: number, x: number, z: number)
		local y = arena.rimY - (arena.tierCount - tier) * arena.tierRise
		table.insert(crowd, { name = ("CrowdSpot_%02d"):format(#crowd + 1), side = side, tier = tier, x = r3(x), y = r3(y), z = r3(z) })
	end
	for _, side in { "West", "East" } do
		for tier = 1, 3 do
			local xWest = 68 - (tier - 0.5) * 8
			for _, z in { -70, -62, -54, -46 } do
				spot(side, tier, if side == "West" then xWest else 200 - xWest, z)
			end
		end
	end
	for tier = 1, 3 do
		local v = 112 - (tier - 0.5) * 8 * math.sqrt(2) -- x - z on the diagonal
		for _, u in { 32, 52 } do -- x + z
			spot("South", tier, (u + v) / 2, (u - v) / 2)
		end
		for _, u in { 32, 52 } do
			spot("South", tier, 200 - (u + v) / 2, (u - v) / 2)
		end
	end

	local function point(x: number, y: number, z: number)
		return { x = x, y = y, z = z }
	end
	local hooks = {
		-- Podium.PromptAnchor: the mouth's east jamb, on the apron between the rim and the loop.
		podium = { promptAnchor = point(118, 3.2, 6), yaw = 0 },
		-- Stage children with Contestant 1 and 2, on the thrust.
		stageMarks = { point(93, 2, -74), point(107, 2, -74) },
		-- Screen.Display, 44 x 24, facing +z. ScreenMirror parts copy its labels on the client.
		screen = { center = point(100, 34, -114), width = 44, height = 24, yaw = 0 },
		screenMirrors = {
			{ name = "Scoreboard", center = point(100, 53, -58), width = 24, height = 14, faces = 4 },
			{ name = "RibbonWest", center = point(52, 14, -58), width = 40, height = 2, faces = 2 },
			{ name = "RibbonEast", center = point(148, 14, -58), width = 40, height = 2, faces = 2 },
			{ name = "RibbonSouth", center = point(100, 14, -10), width = 40, height = 2, faces = 2 },
		},
		-- ChallengePad with its Contestant marks, on the pit floor.
		challengePad = { center = point(100, -4, -46), ringDiameter = 14, marks = { point(97, -4, -46), point(103, -4, -46) } },
		crowdSpots = crowd,
		-- Camera spots: `from` is where the camera sits, `look` where it aims. The first four keep
		-- today's names; the rest are proposed, and docs/mog-cutscene.md owns the final list.
		cameraSpots = {
			{ name = "Wide", from = point(100, 22, -6), look = point(100, 2, -62) },
			{ name = "StageFront", from = point(100, 5, -56), look = point(100, 4, -74) },
			{ name = "PadSide", from = point(86, 1, -38), look = point(100, -3, -46) },
			{ name = "Reverse", from = point(100, 10, -92), look = point(100, 5, -60) },
			{ name = "Crane", from = point(100, 30, -50), look = point(100, 0, -74), proposed = true },
			{ name = "BalconyWest", from = point(48, 20, -58), look = point(100, 2, -74), proposed = true },
			{ name = "BalconyEast", from = point(152, 20, -58), look = point(100, 2, -74), proposed = true },
			{ name = "AisleSouth", from = point(100, 5, 28), look = point(100, 2, -70), proposed = true },
			{ name = "Shoulder1", from = point(91, -1.5, -41), look = point(104, -2.5, -47), proposed = true },
			{ name = "Shoulder2", from = point(109, -1.5, -41), look = point(96, -2.5, -47), proposed = true },
			{ name = "Overhead", from = point(100, 40, -44), look = point(100, -4, -50), proposed = true },
		},
		-- Backstage.Tunnel: the walk-on to the stage. It runs under the north loop. NextUpMarks are
		-- where contestants wait on the deck's front edge.
		tunnel = { point(100, 0, -156), point(100, -3, -134), point(100, 2, -104) },
		nextUpMarks = { point(93, 2, -100), point(107, 2, -100) },
	}

	-- Zone grades: the zone polygons in this order, the last match winning (section 10).
	local grades = {}
	for _, entry in
		{
			{ "Lobby", "neutral" },
			{ "BoardCafe", "warm" },
			{ "FoodCourt", "warm" },
			{ "ShowLounge", "dimPurple" },
			{ "JamRooms", "pinkCyan" },
			{ "BackHall", "none" },
			{ "SkyClimb", "coolGreen" },
			{ "Arcade", "dark" },
			{ "EntranceTunnel", "magenta" },
			{ "Raceway", "racingBlue" },
			{ "PrizeHall", "warm" },
			{ "PhotoRest", "softPink" },
			{ "SportsCourt", "cyan" },
			{ "VideoAlley", "blackLight" },
			{ "RetroCorner", "sunYellow" },
			{ "PartyRoom", "orange" },
			{ "Backstage", "dim" },
			{ "MogArena", "keySpots" },
		}
	do
		table.insert(grades, { name = entry[1], rect = zones[entry[1]], grade = entry[2] })
	end

	-- Gates (section 9): storefronts, inner doors and arches. width is along the wall.
	local gates = {
		Arcade = { x = 100, z = 130, width = 72, top = 18 }, -- the tunnel lip; the pinch at z 109 is 30
		PrizeHall = { x = 12, z = 130, width = 40 },
		PrizeEast = { x = 70, z = 94, width = 18 }, -- the gold door, on the 45-degree storefront
		DoorA = { x = -40, z = 94, width = 14 },
		DoorB = { x = -40, z = -58, width = 12 },
		FoodCourt = { x = -85, z = 130, width = 40 },
		BoardCafe = { x = -185, z = 130, width = 40 },
		Photo = { x = 214, z = 130, width = 24 },
		ShowLounge = { x = -96, z = 6, width = 24 }, -- the food court's north edge is now z 6
		JamRooms = { x = -170, z = -90, width = 12 },
		RetroArch = { x = 26, z = -132, width = 16 },
		PartyArch = { x = 164, z = -132, width = 14, top = 12 },
		VideoLock = { x = 192, z = -58, width = 12 },
		VideoSouth = { x = 214, z = 38, width = 12 },
	}

	-- Walls (section 4). h is above the local floor. Openings are cut by the gates above; a wall's own
	-- `openings` list holds the ones that are not gates. The rim rail, balcony rail and mouth side
	-- walls are part of the arena and are built from layout.arena, so they are not listed here.
	local walls = {
		-- The Arcade facade, the tunnel and the Prize Hall.
		{ name = "ArcadeFacade", points = { { -40, 130 }, { 240, 130 } }, h = 48, kind = "solid" },
		{ name = "TunnelWest", points = { { 64, 130 }, { 85, 109 } }, h = 18, kind = "solid" },
		{ name = "TunnelEast", points = { { 136, 130 }, { 115, 109 } }, h = 18, kind = "solid" },
		{ name = "PrizeStorefront", points = { { 85, 109 }, { 48, 72 } }, h = 12, kind = "glass" },
		{ name = "PrizeBulkhead", points = { { 85, 109 }, { 48, 72 } }, h = 10, kind = "solid", y0 = 12 },
		{ name = "PrizePlazaWall", points = { { 48, 72 }, { 48, 44 } }, h = 22, kind = "solid" },
		{ name = "PrizeNorth", points = { { 48, 44 }, { -40, 44 } }, h = 22, kind = "solid" },
		{ name = "PrizeWest", points = { { -40, 44 }, { -40, 130 } }, h = 22, kind = "solid" },
		-- The Sports Court.
		{ name = "SportsWest", points = { { -40, -118 }, { -40, 44 } }, h = 30, kind = "solid" },
		{ name = "SportsEastEdge", points = { { 10, -96 }, { 10, -20 } }, h = 4, kind = "low", openings = { { x = 10, z = -58, width = 12 } } },
		{ name = "SportsLaneEnds", points = { { 48, 18 }, { 10, -20 } }, h = 1, kind = "low" },
		-- The Retro Corner and Backstage.
		{ name = "RetroFace", points = { { 44, -150 }, { 0, -106 } }, h = 14, kind = "solid" },
		{ name = "RetroSports", points = { { 0, -106 }, { -12, -118 }, { -40, -118 } }, h = 14, kind = "solid" },
		{ name = "RetroBackstage", points = { { 44, -200 }, { 44, -150 } }, h = 20, kind = "solid" },
		{ name = "RetroWest", points = { { -40, -200 }, { -40, -118 } }, h = 14, kind = "solid" },
		{ name = "ChampionsWall", points = { { 44, -160 }, { 54, -150 }, { 146, -150 }, { 156, -160 } }, h = 20, kind = "solid" },
		-- The Party Room: solid west wall, glass face with an open archway.
		{ name = "PartyWest", points = { { 156, -200 }, { 156, -140 } }, h = 20, kind = "solid" },
		{ name = "PartyGlass", points = { { 156, -140 }, { 172, -124 }, { 214, -124 }, { 240, -150 } }, h = 12, kind = "glass" },
		-- The Video Alley: the light-lock and its baffles.
		{ name = "VideoWest", points = { { 200, -112 }, { 192, -104 }, { 192, 30 }, { 200, 38 } }, h = 14, kind = "solid" },
		{ name = "VideoBaffleNorth", points = { { 192, -64 }, { 204, -64 } }, h = 14, kind = "solid" },
		{ name = "VideoBaffleSouth", points = { { 192, -52 }, { 204, -52 } }, h = 14, kind = "solid" },
		{ name = "VideoNorth", points = { { 200, -112 }, { 240, -112 } }, h = 14, kind = "solid" },
		{ name = "VideoSouth", points = { { 200, 38 }, { 232, 38 }, { 240, 30 } }, h = 14, kind = "solid" },
		-- The Raceway and Photo and Rest.
		{ name = "RacewayPhoto", points = { { 190, 130 }, { 190, 54 }, { 206, 38 } }, h = 16, kind = "solid" },
		-- The west wing (unchanged rooms): a wall holds up the lower of the ceilings it divides.
		{ name = "CafeFront", points = { { -240, 130 }, { -130, 130 } }, h = 32, kind = "solid" },
		{ name = "FoodFront", points = { { -130, 130 }, { -40, 130 } }, h = 30, kind = "solid" },
		{
			name = "CafeFoodWall",
			points = { { -130, 130 }, { -130, 60 }, { -156, 34 } },
			h = 30,
			kind = "solid",
			openings = { { x = -130, z = 95, width = 14 } },
		},
		{ name = "CafeLoungeWall", points = { { -240, 34 }, { -156, 34 } }, h = 34, kind = "solid" },
		{ name = "FoodLoungeWall", points = { { -156, 34 }, { -128, 6 }, { -64, 6 }, { -40, 30 } }, h = 30, kind = "solid" },
		{ name = "LoungeSouthOfJam", points = { { -240, -90 }, { -150, -90 } }, h = 16, kind = "solid" },
		{ name = "LoungeSkyWall", points = { { -150, -90 }, { -40, -90 } }, h = 34, kind = "solid", openings = { { x = -95, z = -90, width = 16 } } },
		{ name = "JamBackWall", points = { { -150, -200 }, { -150, -90 } }, h = 16, kind = "solid" },
		{ name = "BackHallWalls", points = { { -118, -200 }, { -118, -120 }, { -150, -120 } }, h = 12, kind = "solid" },
		-- The outer shell, in runs by the ceiling each holds up.
		{ name = "ShellNorthWest", points = { { -240, -170 }, { -210, -200 }, { -118, -200 } }, h = 16, kind = "solid" },
		{ name = "ShellSkyClimb", points = { { -118, -200 }, { -40, -200 } }, h = 72, kind = "solid" },
		{ name = "ShellNorth", points = { { -40, -200 }, { 210, -200 }, { 240, -170 } }, h = 20, kind = "solid" },
		{ name = "ShellEast", points = { { 240, -170 }, { 240, 130 } }, h = 20, kind = "solid" },
		{ name = "ShellLobby", points = { { 240, 130 }, { 240, 170 }, { 220, 190 }, { -220, 190 }, { -240, 170 }, { -240, 130 } }, h = 32, kind = "solid" },
		{ name = "ShellWest", points = { { -240, 130 }, { -240, -170 } }, h = 36, kind = "solid" },
	}

	-- Columns outside the arena (section 5): the dome columns are in layout.arena.columns.
	local columns = {}
	for i, c in { { 128, 108 }, { 144, 92 }, { 155, 60 }, { 155, 44 } } do
		table.insert(columns, { name = ("RacewayColumn_%d"):format(i), x = c[1], z = c[2], size = 2.5, h = 24, shape = "round" })
	end
	for i, c in { { 62.5, 86.5 }, { 77.5, 101.5 } } do
		table.insert(columns, { name = ("GoldPilaster_%d"):format(i), x = c[1], z = c[2], size = 2.5, h = 22, shape = "square" })
	end
	for i, c in { { 85, 109 }, { 115, 109 } } do
		table.insert(columns, { name = ("TunnelPilaster_%d"):format(i), x = c[1], z = c[2], size = 3, h = 16, shape = "square" })
	end

	-- Walk times from spawn at Config.Movement.WalkSpeed (section 11). `via` entries are gate names or
	-- { x, z } points; `to` is `at` or the nearest seat of `gameType`. `seconds` is the plan's number.
	local walk = {
		tolerance = 1,
		targets = {
			{ name = "Snake", gameType = "Snake", via = { "Arcade" }, seconds = 6, main = true },
			{ name = "ArenaMouth", at = { 100, 6 }, via = { "Arcade" }, seconds = 10, main = true },
			{ name = "BoardCafe", at = { -185, 130 }, via = {}, seconds = 18, main = true },
			{ name = "ShowLounge", at = { -96, 6 }, via = { "FoodCourt" }, seconds = 19, main = true },
			{ name = "JamRooms", at = { -170, -90 }, via = { "FoodCourt", "ShowLounge" }, seconds = 27, sprintSeconds = 17 },
			{ name = "PrizeWheels", at = { 4, 74 }, via = { "Arcade", { 100, 94 }, "PrizeEast" }, seconds = 11, main = true },
			{ name = "Raceway", gameType = "MountainRacers", via = { "Arcade", { 115, 109 } }, seconds = 8, main = true },
			{ name = "SportsCourt", gameType = "BasketToss", via = { "Arcade", { 100, 40 }, { 56, 6 }, { 24, -26 }, { 24, -58 } }, seconds = 19, main = true },
			{
				name = "VideoAlley",
				gameType = "RunEscape",
				via = { "Arcade", { 115, 109 }, { 150, 30 }, { 176, -26 }, { 176, -58 }, { 214, -58 } },
				seconds = 18,
				main = true,
			},
			{
				name = "RetroCorner",
				gameType = "SnackDrop",
				via = { "Arcade", { 100, 40 }, { 56, 6 }, { 24, -26 }, { 24, -90 }, { 46, -112 }, { 12, -146 } },
				seconds = 26,
				sprintSeconds = 16,
			},
			{
				name = "PartyRoom",
				gameType = "BrickBuddies",
				via = { "Arcade", { 115, 109 }, { 150, 30 }, { 176, -26 }, { 176, -90 }, { 149, -117 }, "PartyArch" },
				seconds = 25,
				sprintSeconds = 15,
			},
		},
	}

	return {
		name = "redesign",
		version = 2,
		bounds = rect(-240, 240, -200, 190),
		shell = shell,
		spawn = { x = 100, y = 3, z = 170, yaw = 0 }, -- facing -z, at the tunnel lip
		zones = zones,
		arcadeChildren = arcadeChildren,
		cutouts = { Arcade = arcadeChildren },
		floorY = floorY,
		ceilingY = ceilingY,
		ceilings = ceilings,
		walls = walls,
		columns = columns,
		aisles = aisles,
		doors = { { 100, 130 }, { -40, 94 }, { -40, -58 }, { 214, 130 } }, -- aisle ends that open into a doorway
		roomEnds = { { 12, -146 }, { 190, -158 }, { 214, -104 } }, -- aisle ends inside an alcove, on purpose
		footprints = footprints,
		stations = stations,
		reserved = reserved,
		arena = arena,
		hooks = hooks,
		grades = grades,
		gates = gates,
		walk = walk,
		-- The sightline from spawn to the main screen (section 12): the heights it must clear.
		sightline = {
			eye = 5,
			lipZ = 130,
			lipY = 18,
			pinchZ = 109,
			pinchY = 16,
			soffitZ0 = 10,
			soffitZ1 = 26,
			soffitY = 32,
			railTop = 18.5,
			bridgeZ0 = -10,
			bridgeZ1 = -1,
		},
		-- What closes each straight run (section 9) and the landmarks with fixed coordinates.
		focalPoints = {
			RetroSign = { x = 26, y = 30, z = -132 },
			PartyGlass = { x = 193, y = 12, z = -124 },
			ChampionsWall = { x = 100, y = 12, z = -150 },
			ArenaScreen = { x = 100, y = 34, z = -114 },
		},
		landmarks = {
			Joystick = { x = 124, z = 60 },
			TicketMascot = { x = 118, z = 80 },
			PrizeWheels = { x = 4, z = 74 },
			CRTCluster = { x = 0, y = 10, z = -158 },
			RacewayGantry = { x = 172, y = 17, z = 82 },
			DomeRing = { x = 100, y = 64, z = -58 },
			SkyTower = { x = -78, z = -150 },
		},
		-- The Arcade polygon's box, for the dark look (Config keeps a rectangle), and the bright room
		-- cut out of it: the Prize Hall POLYGON, not its box.
		arcadeBounds = VenueLayout.polygonBox(zones.Arcade),
		arcadeExclude = { zones.PrizeHall },
	}
end

-- The first (rectangular) redesign, kept ONLY until VenueBlockout/VenueV2 are adapted to the
-- polygon layout above: tests/specs/venuev2.spec.luau builds it. Nothing else reads it, and it is
-- deleted with that adaptation.
local function buildRedesignRects()
	local zones = {
		Lobby = rect(-240, 240, 130, 190),
		Arcade = rect(-40, 240, -200, 130),
		EntrancePlaza = rect(40, 160, 33, 130),
		PrizeHall = rect(-40, 40, 50, 130),
		PhotoRest = rect(160, 240, 50, 130),
		SportsCourt = rect(-40, 10, -138, 50),
		VideoAlley = rect(190, 240, -138, 50),
		RetroCorner = rect(-40, 60, -200, -138),
		PartyRoom = rect(150, 240, -200, -138),
		Backstage = rect(60, 150, -200, -138),
		MogArena = rect(40, 160, -112, 6),
		BoardCafe = rect(-240, -130, 30, 130),
		FoodCourt = rect(-130, -40, 10, 130),
		ShowLounge = rect(-240, -40, -90, 10),
		JamRooms = rect(-240, -150, -200, -90),
		BackHall = rect(-150, -115, -200, -120),
		SkyClimb = rect(-115, -40, -200, -90),
	}

	-- Loop and aisles (plan 1c). Widths: loop 16, the entrance axis 30, secondary aisles 10.
	-- Every junction is a point shared by both aisles' lines.
	local aisles = {
		{
			name = "Loop",
			width = 16,
			closed = true,
			points = { { 18, 25 }, { 182, 25 }, { 182, -130 }, { 18, -130 } },
		},
		{ name = "EntranceAxis", width = 30, points = { { 100, 130 }, { 100, 25 } } },
		{ name = "PrizePath", width = 10, points = { { 40, 57 }, { 100, 57 } } },
		{ name = "PhotoWest", width = 10, points = { { 100, 86 }, { 182, 86 } } },
		{ name = "PhotoLink", width = 10, points = { { 182, 25 }, { 182, 86 } } },
		{ name = "VideoSouth", width = 10, points = { { 182, 41 }, { 230, 41 } } },
		{ name = "VideoEast", width = 10, points = { { 230, 41 }, { 230, -130 } } },
		{ name = "VideoNorth", width = 10, points = { { 230, -130 }, { 182, -130 } } },
		{ name = "SportsSpine", width = 10, points = { { -15, -130 }, { -15, 0 } } },
		{ name = "SportsNorth", width = 10, points = { { -15, -130 }, { 18, -130 } } },
		{ name = "DoorB", width = 10, points = { { -40, 0 }, { 18, 0 } } },
	}

	-- Footprints: width across, reach behind and in front of the origin, and where Seat1 sits.
	local cabinet = { w = 5, back = 2, front = 7, seat = 5.2 }
	local footprints = {
		Snake = cabinet,
		SnackDrop = cabinet,
		RunEscape = cabinet,
		BrickBuddies = { w = 7, back = 2, front = 7, seat = 5.2 },
		MountainRacers = { w = 16, back = 2, front = 7.5, seat = 5.4 },
		SpellVolley = { w = 6, back = 8.2, front = 8.2, seat = 6.8 },
		BasketToss = { w = 6, back = 7.5, front = 10.5, seat = 9.2 },
		Checkers = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		Mancala = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		FourInRow = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		-- Reserved game slots (never dummy cabinets, plan 1c)
		RampRoll = { w = 6, back = 18, front = 18 },
		MoleMallet = cabinet,
		TargetGallery = cabinet,
		TowerStack = cabinet,
		BottleSplash = cabinet,
		ShuffleSlide = { w = 6, back = 8, front = 8 },
		Claw = { w = 8, back = 4, front = 4 },
	}

	local stations, reserved = {}, {}
	local function station(gameType: string, n: number, zone: string, x: number, z: number, yaw: number)
		table.insert(
			stations,
			{ name = ("%s_%d"):format(gameType, n), gameType = gameType, zone = zone, cf = { x = r3(x), y = 0, z = r3(z), yaw = yawOf(yaw) } }
		)
	end
	local function hold(gameType: string, n: number, wave: string, zone: string, x: number, z: number, yaw: number)
		table.insert(reserved, {
			name = ("Reserved_%s_%d"):format(gameType, n),
			gameType = gameType,
			wave = wave,
			zone = zone,
			cf = { x = r3(x), y = 0, z = r3(z), yaw = yawOf(yaw) },
		})
	end

	-- Board Café: three rugs of three tables around a lamp, each table facing the lamp.
	for _, rug in { { "Checkers", -208, 98 }, { "Mancala", -162, 98 }, { "FourInRow", -185, 55 } } do
		for n = 1, 3 do
			local theta = math.rad(90 + (n - 1) * 120)
			local x, z = rug[2] + math.cos(theta) * 11, rug[3] + math.sin(theta) * 11
			-- Seat1 is on the +Z side, away from the lamp, as in Venue.boardTable.
			station(rug[1], n, "BoardCafe", x, z, math.deg(math.atan2(rug[2] - x, rug[3] - z)) + 180)
		end
	end

	-- Entrance Plaza: the Snake arc west of the axis, its screens facing the doors; Mountain
	-- Racers east of the axis with their screens facing west.
	local arc = { x = 64, z = 90 }
	for n = 1, 3 do
		local theta = math.rad(-60 + (n - 1) * 60)
		local x, z = arc.x + math.sin(theta) * 18, arc.z - math.cos(theta) * 18
		station("Snake", n, "EntrancePlaza", x, z, math.deg(math.atan2(arc.x - x, arc.z - z)))
	end
	for n, z in { 121, 104 } do
		station("MountainRacers", n, "EntrancePlaza", 155, z, -90)
		hold("MountainRacers", n + 2, "racer", "EntrancePlaza", 140, z, -90)
	end

	-- Retro Corner: a wall row facing the loop.
	for n, x in { 12, 26, 40 } do
		station("SnackDrop", n, "RetroCorner", x, -190, 0)
	end
	for n, x in { -30, -16, -2 } do
		hold("TowerStack", n, "1b", "RetroCorner", x, -190, 0)
	end

	-- Party Room: Brick Buddies in a row; shuffle tables in front of them.
	for n, x in { 165, 187, 209 } do
		station("BrickBuddies", n, "PartyRoom", x, -192, 0)
	end
	for n, x in { 170, 195, 220 } do
		hold("ShuffleSlide", n, "1b", "PartyRoom", x, -160, 0)
	end

	-- Video Alley: two columns back to back at x 213; the west one faces the loop.
	for n, z in { -100, -85, -70 } do
		station("RunEscape", n, "VideoAlley", 211, z, -90)
	end
	for n, z in { -105, -90, -75 } do
		hold("MoleMallet", n, "1", "VideoAlley", 215, z, 90)
	end
	for n, z in { -60, -45, -30 } do
		hold("TargetGallery", n, "1", "VideoAlley", 215, z, 90)
	end

	-- Sports Court: hoops against the west wall facing east, air hockey either side of the spine,
	-- six Ramp Roll lanes along the south end.
	for n, z in { -108, -88, -68 } do
		station("BasketToss", n, "SportsCourt", -32, z, 90)
		station("SpellVolley", n, "SportsCourt", -1, z, 0)
	end
	for n, z in { -45, -30 } do
		hold("BottleSplash", n, "1b", "SportsCourt", -37, z, 90)
	end
	for n = 1, 6 do
		hold("RampRoll", n, "1", "SportsCourt", -35 + (n - 1) * 8, 31, 0)
	end

	-- Prize Hall: six empty 8 x 8 claw slots on the north wall (CLAW1). Benches and plants until then.
	for n = 1, 6 do
		hold("Claw", n, "claw", "PrizeHall", -20 + (n - 1) * 8, 54, 0)
	end

	-- The mog arena (plan 1d) ----------------------------------------------------------------
	local arena = {
		rim = rect(40, 160, -112, -8),
		pit = rect(64, 136, -86, -24),
		pitY = -4,
		rimY = 0,
		tierCount = 3,
		tierRise = 4 / 3,
		stageDeck = rect(70, 130, -112, -86),
		stageY = 2,
		thrust = rect(90, 110, -86, -66),
		mouth = { x0 = 84, x1 = 116, z = -8, rampRun = 24 },
		balconyY = 16,
		bridge = rect(40, 160, -8, 6),
		balconyRamps = { rect(28, 38, -72, -8), rect(162, 172, -72, -8) },
		markClearRadius = 8,
		focus = { x = 100, y = -4, z = -55 },
		-- West and East tiers run along the pit; South tiers flank the mouth.
		tierBands = {
			West = rect(40, 64, -86, -24),
			East = rect(136, 160, -86, -24),
			SouthWest = rect(40, 84, -24, -8),
			SouthEast = rect(116, 160, -24, -8),
		},
	}

	local crowd = {}
	local function spot(side: string, tier: number, x: number, z: number)
		local y = arena.rimY - (arena.tierCount - tier) * arena.tierRise
		table.insert(crowd, { name = ("CrowdSpot_%02d"):format(#crowd + 1), side = side, tier = tier, x = r3(x), y = r3(y), z = r3(z) })
	end
	for _, side in { "West", "East" } do
		for tier = 1, 3 do
			local xWest = 64 - (tier - 0.5) * 8
			for _, z in { -78, -62, -46, -30 } do
				spot(side, tier, if side == "West" then xWest else 200 - xWest, z)
			end
		end
	end
	for tier = 1, 3 do
		local z = -24 + (tier - 0.5) * 16 / 3
		for _, x in { 56, 70, 130, 144 } do
			spot("South", tier, x, z)
		end
	end

	local function point(x: number, y: number, z: number)
		return { x = x, y = y, z = z }
	end
	local hooks = {
		-- Podium.PromptAnchor, at the mouth on the south loop, facing the plaza (+z).
		podium = { promptAnchor = point(100, 3.2, 12), yaw = 0 },
		-- Stage children with Contestant 1 and 2, on the thrust.
		stageMarks = { point(93, 2, -74), point(107, 2, -74) },
		-- Screen.Display, 44 x 24, facing +z. ScreenMirror parts copy its labels on the client.
		screen = { center = point(100, 34, -114), width = 44, height = 24, yaw = 0 },
		screenMirrors = {
			{ name = "Scoreboard", center = point(100, 53, -55), width = 24, height = 14, faces = 4 },
			{ name = "RibbonWest", center = point(44, 14, -55), width = 60, height = 2, faces = 2 },
			{ name = "RibbonEast", center = point(156, 14, -55), width = 60, height = 2, faces = 2 },
			{ name = "RibbonSouth", center = point(100, 14, -1), width = 60, height = 2, faces = 2 },
		},
		-- ChallengePad with its Contestant marks, on the pit floor.
		challengePad = { center = point(100, -4, -46), ringDiameter = 14, marks = { point(97, -4, -46), point(103, -4, -46) } },
		crowdSpots = crowd,
		-- Camera spots: `from` is where the camera sits, `look` where it aims. The first four keep
		-- today's names; the rest are proposed, and docs/mog-cutscene.md owns the final list.
		cameraSpots = {
			{ name = "Wide", from = point(100, 22, -1), look = point(100, 2, -62) },
			{ name = "StageFront", from = point(100, 5, -56), look = point(100, 4, -74) },
			{ name = "PadSide", from = point(86, 1, -38), look = point(100, -3, -46) },
			{ name = "Reverse", from = point(100, 10, -92), look = point(100, 5, -60) },
			{ name = "Crane", from = point(100, 30, -50), look = point(100, 0, -74), proposed = true },
			{ name = "BalconyWest", from = point(44, 20, -60), look = point(100, 2, -70), proposed = true },
			{ name = "BalconyEast", from = point(156, 20, -60), look = point(100, 2, -70), proposed = true },
			{ name = "AisleSouth", from = point(100, 5, 28), look = point(100, 2, -70), proposed = true },
			{ name = "Shoulder1", from = point(91, -1.5, -41), look = point(104, -2.5, -47), proposed = true },
			{ name = "Shoulder2", from = point(109, -1.5, -41), look = point(96, -2.5, -47), proposed = true },
			{ name = "Overhead", from = point(100, 40, -44), look = point(100, -4, -50), proposed = true },
		},
		-- Backstage.Tunnel: the walk-on to the stage. It has to cross the north loop (z -138..-122),
		-- so it runs under it. NextUpMarks are where contestants wait on the deck's front edge.
		tunnel = { point(100, 0, -150), point(100, -3, -130), point(100, 2, -104) },
		nextUpMarks = { point(93, 2, -100), point(107, 2, -100) },
	}

	local grades = {
		{ name = "Lobby", rect = zones.Lobby, grade = "neutral" },
		{ name = "BoardCafe", rect = zones.BoardCafe, grade = "warm" },
		{ name = "FoodCourt", rect = zones.FoodCourt, grade = "warm" },
		{ name = "ShowLounge", rect = zones.ShowLounge, grade = "dimPurple" },
		{ name = "JamRooms", rect = zones.JamRooms, grade = "pinkCyan" },
		{ name = "BackHall", rect = zones.BackHall, grade = "none" },
		{ name = "SkyClimb", rect = zones.SkyClimb, grade = "coolGreen" },
		{ name = "Arcade", rect = zones.Arcade, grade = "dark" },
		{ name = "PrizeHall", rect = zones.PrizeHall, grade = "warm" },
		{ name = "PhotoRest", rect = zones.PhotoRest, grade = "softPink" },
		{ name = "SportsCourt", rect = zones.SportsCourt, grade = "cyan" },
		{ name = "VideoAlley", rect = zones.VideoAlley, grade = "purple" },
		{ name = "RetroCorner", rect = zones.RetroCorner, grade = "sunYellow" },
		{ name = "PartyRoom", rect = zones.PartyRoom, grade = "orange" },
		{ name = "Backstage", rect = zones.Backstage, grade = "dim" },
		{ name = "MogArena", rect = zones.MogArena, grade = "keySpots" },
	}

	-- Lobby storefront gates and inner doors (x, z of the door centre; width across).
	local gates = {
		Arcade = { x = 100, z = 130, width = 60 },
		PrizeHall = { x = 0, z = 130, width = 40 },
		FoodCourt = { x = -85, z = 130, width = 40 },
		BoardCafe = { x = -185, z = 130, width = 40 },
		DoorA = { x = -40, z = 90, width = 12 }, -- Food Court <-> Prize Hall
		DoorB = { x = -40, z = 0, width = 12 }, -- Show Lounge <-> Sports Court
		PrizeEast = { x = 40, z = 57, width = 10 }, -- Prize Hall <-> Entrance Plaza (the gold path)
		JamRooms = { x = -170, z = -90, width = 12 },
		ShowLounge = { x = -85, z = 10, width = 24 },
	}

	-- Walk times from spawn at Config.Movement.WalkSpeed (plan 1e). `via` are gate names, `to` is a
	-- point or the nearest seat of a game type. `seconds` is the plan's number.
	local walk = {
		tolerance = 1,
		targets = {
			{ name = "Snake", gameType = "Snake", via = { "Arcade" }, seconds = 6 },
			{ name = "ArenaMouth", at = { 100, 12 }, via = { "Arcade" }, seconds = 10 },
			{ name = "BoardCafe", at = { -185, 130 }, via = {}, seconds = 18 },
			{ name = "ShowLounge", at = { -85, 10 }, via = { "FoodCourt" }, seconds = 19 },
			{ name = "JamRooms", at = { -170, -90 }, via = { "FoodCourt", "ShowLounge" }, seconds = 27, sprintSeconds = 17 },
		},
	}

	return {
		name = "redesignRects",
		version = 2,
		bounds = rect(-240, 240, -200, 190),
		spawn = { x = 100, y = 3, z = 170, yaw = 0 }, -- facing -z, at the Arcade's grand entrance
		zones = zones,
		aisles = aisles,
		doors = { { 100, 130 }, { 40, 57 }, { -40, 0 } }, -- aisle ends that open into a doorway, not a dead end
		footprints = footprints,
		stations = stations,
		reserved = reserved,
		arena = arena,
		hooks = hooks,
		grades = grades,
		gates = gates,
		walk = walk,
		-- What closes each loop leg and the axis (plan 1c) and the landmarks with fixed coordinates.
		focalPoints = {
			RetroSign = { x = 18, y = 30, z = -150 },
			PartyGlass = { x = 182, y = 12, z = -150 },
			ChampionsWall = { x = 105, y = 12, z = -139 },
			ArenaScreen = { x = 100, y = 34, z = -114 },
		},
		landmarks = {
			Joystick = { x = 145, z = 70 },
			TicketMascot = { x = 55, z = 70 },
			PrizeWheels = { x = 0, z = 100 },
			SkyTower = { x = -78, z = -150 },
		},
		arcadeBounds = zones.Arcade,
		arcadeExclude = { zones.PrizeHall }, -- bright and warm, outside the dark tint
	}
end

-- The layout called `name` ("current", "redesign", or the legacy "redesignRects"). The redesigns are built on first use.
function VenueLayout.get(name: string)
	if name == "redesign" and not layouts.redesign then
		layouts.redesign = buildRedesign()
	elseif name == "redesignRects" and not layouts.redesignRects then
		layouts.redesignRects = buildRedesignRects()
	end
	local layout = layouts[name]
	assert(layout, "unknown venue layout " .. tostring(name))
	return layout
end

return VenueLayout
