--!nonstrict
-- The VR1 grey blockout as pure data (docs/arcade-redesign.md, stage VR1): everything
-- VenueV2 needs to know about the venue's SHAPE, worked out from a VenueLayout layout
-- without making an Instance, so Lune can test it.
--
-- Nothing here assumes rectangles. A zone is a polygon, a wall is a polyline, a door is
-- a gate (a centre and a width) cut wherever it crosses a wall. The rectangles in
-- today's "redesign" layout are the special case, and `VenueBlockout.polygon` turns
-- them into polygons first. What a layout may provide (all optional except zones):
--
--   zones[name]     a rect { x0, x1, z0, z1 }, a polygon { points = { {x, z}, ... } }, or a
--                   bare array of { x, z } points
--   walls           { { name, points = { {x, z}, ... }, h, kind = "solid" | "glass" | "low",
--                       y0 = 0, openings = { { x, z, width, top } } } }
--                   without it the walls are worked out from the zone rectangles
--   gates[name]     { x, z, width, top? } the doors; cut into any wall that passes through
--   ceilings        { { name, zone | points, y } } without it every zone gets its ceiling
--                   from Config.Venue.Heights
--   cutouts         { [zone] = { zone, ... } } zones whose footprint is cut out of another's
--                   floor and ceiling (default: the Mog arena out of the Arcade)
--   landmarks, focalPoints   where the landmark boxes would like to stand (a landmark that
--                   would hit an aisle or a station moves to the nearest clear spot)
--   aisles, doors, stations, reserved, hooks, arena   as VenueLayout documents them
--
-- Names (zones, stations, hooks) always come from the layout. The arena bowl is built from
-- `layout.arena` and `layout.hooks`, so it still expects the fields VenueLayout gives it.

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)

local VenueBlockout = {}

VenueBlockout.ARENA = "MogArena" -- the arena group TournamentService looks for, a direct child of the Arcade
VenueBlockout.STAGED_ARENA = "MogArena_Staged" -- its name while staged, so MogService's recursive search ignores it
VenueBlockout.ARCADE = "Arcade" -- the folder RegularService and TournamentService read stations and the arena from

local EPS = 1e-6

-- Accent colours per zone (the plan's "Light" column), as { r, g, b }.
VenueBlockout.Accents = {
	Lobby = { 47, 184, 172 },
	Arcade = { 255, 60, 200 },
	EntrancePlaza = { 255, 60, 200 },
	PrizeHall = { 255, 210, 90 },
	PhotoRest = { 255, 150, 200 },
	SportsCourt = { 60, 230, 255 },
	VideoAlley = { 160, 100, 255 },
	RetroCorner = { 255, 200, 60 },
	PartyRoom = { 255, 140, 50 },
	Backstage = { 110, 100, 130 },
	MogArena = { 255, 240, 200 },
	BoardCafe = { 255, 170, 90 },
	FoodCourt = { 200, 50, 60 },
	ShowLounge = { 150, 90, 220 },
	JamRooms = { 255, 80, 200 },
	BackHall = { 90, 90, 90 },
	SkyClimb = { 80, 255, 140 },
}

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

-- Zones cut out of another zone's floor and ceiling: { [zone] = { zone, ... } }.
function VenueBlockout.cutouts(layout: any): { [string]: { string } }
	return layout.cutouts or { Arcade = { "MogArena" } }
end

-- Gates, walls and openings --------------------------------------------------------------

-- The gates as a list { name, x, z, width, top? }: the layout's gates plus, when the walls are
-- worked out here, the doors those walls need that the layout does not list.
function VenueBlockout.gates(layout: any): { any }
	local out = {}
	for name, g in layout.gates or {} do
		table.insert(out, { name = name, x = g.x, z = g.z, width = g.width, top = g.top })
	end
	if not layout.walls then
		for _, g in VenueBlockout.derivedGates(layout) do
			table.insert(out, g)
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

local function wallThickness(wall: any): number
	return wall.thickness or (if wall.kind == "low" then 3 else 2)
end
VenueBlockout.wallThickness = wallThickness

local function zoneRect(layout: any, name: string): any
	local r = VenueBlockout.asRect(VenueBlockout.polygon(layout.zones[name]))
	assert(r, "zone " .. name .. " is not a rectangle: give the layout a walls list")
	return r
end

-- Doors the derived walls need besides layout.gates (rect layouts only).
function VenueBlockout.derivedGates(layout: any): { any }
	local Z = function(name)
		return zoneRect(layout, name)
	end
	local back, sky, lounge, food, cafe, party, champions =
		Z("BackHall"), Z("SkyClimb"), Z("ShowLounge"), Z("FoodCourt"), Z("BoardCafe"), Z("PartyRoom"), Z("Backstage")
	local H = Config.Venue.Heights
	local list = {
		{ name = "CafeOpening", x = food.x0, z = (cafe.z0 + cafe.z1) / 2 - 5, width = 30 }, -- the café opens onto the food court
		{ name = "Vestibule", x = (back.x0 + back.x1) / 2, z = lounge.z0, width = 16 },
		{ name = "SkyDoor", x = (sky.x0 + sky.x1) / 2, z = lounge.z0, width = 20 },
		{ name = "BackHallDoor", x = (back.x0 + back.x1) / 2, z = back.z1, width = 6 },
		{ name = "PartyDoorA", x = party.x0 + 11, z = party.z1 - 1, width = 10 },
		{ name = "PartyDoorB", x = party.x0 + 53, z = party.z1 - 1, width = 10 },
		{
			name = "ChampionsOpening",
			x = (layout.focalPoints and layout.focalPoints.ChampionsWall and layout.focalPoints.ChampionsWall.x) or (champions.x0 + champions.x1) / 2,
			z = champions.z1 - 1,
			width = 40,
			top = H.BackstageWall,
		},
	}
	for i, room in VenueBlockout.jamRooms(layout) do
		table.insert(list, { name = "JamDoor" .. i, x = (room.x0 + room.x1) / 2, z = room.z1, width = 12 })
	end
	return list
end

-- The two 40 x 40 jam rooms inside the Jam Rooms zone (rect layouts).
function VenueBlockout.jamRooms(layout: any): { any }
	local jam = zoneRect(layout, "JamRooms")
	local z0 = jam.z0 + 4
	return { rect(jam.x0 + 4, jam.x0 + 44, z0, z0 + 40), rect(jam.x0 + 46, jam.x0 + 86, z0, z0 + 40) }
end

-- The walls worked out from a layout of rectangles: { name, points, h, kind, y0? }. Openings are
-- not listed; the gates cut them.
function VenueBlockout.derivedWalls(layout: any): { any }
	local H = Config.Venue.Heights
	local b = layout.bounds
	local Z = function(name)
		return zoneRect(layout, name)
	end
	local lobby, arcade, prize, food, cafe, lounge, jam, back, sky, party, backstage =
		Z("Lobby"),
		Z("Arcade"),
		Z("PrizeHall"),
		Z("FoodCourt"),
		Z("BoardCafe"),
		Z("ShowLounge"),
		Z("JamRooms"),
		Z("BackHall"),
		Z("SkyClimb"),
		Z("PartyRoom"),
		Z("Backstage")
	local list = {}
	local function wall(name: string, h: number, kind: string?, ...)
		table.insert(list, { name = name, points = { ... }, h = h, kind = kind or "solid" })
	end
	-- Outer walls, in lengths of the ceiling they hold up.
	wall("OuterNorthWest", H.WestWing, nil, { b.x0, b.z0 }, { sky.x0, b.z0 })
	wall("OuterNorthSky", H.SkyAtrium, nil, { sky.x0, b.z0 }, { arcade.x0, b.z0 })
	wall("OuterNorthArcade", H.Arcade, nil, { arcade.x0, b.z0 }, { b.x1, b.z0 })
	wall("OuterSouth", H.Lobby, nil, { b.x0, b.z1 }, { b.x1, b.z1 })
	wall("OuterWest", H.WestWing, nil, { b.x0, lobby.z0 }, { b.x0, b.z0 })
	wall("OuterWestLobby", H.Lobby, nil, { b.x0, b.z1 }, { b.x0, lobby.z0 })
	wall("OuterEast", H.Arcade, nil, { b.x1, b.z0 }, { b.x1, lobby.z0 })
	wall("OuterEastLobby", H.Lobby, nil, { b.x1, lobby.z0 }, { b.x1, b.z1 })
	-- The lobby's front: planters (4 high) in front of the café and food court, the Prize Hall's
	-- front, and the Arcade's facade.
	wall("LobbyPlanters", H.Planter, "low", { b.x0, lobby.z0 }, { prize.x0, lobby.z0 })
	wall("PrizeFront", H.PrizeHall, nil, { prize.x0, lobby.z0 }, { prize.x1, lobby.z0 })
	wall("ArcadeFacade", H.Arcade, nil, { prize.x1, lobby.z0 }, { b.x1, lobby.z0 })
	-- The west edge of the Arcade, and the Prize Hall's other walls.
	wall("ArcadeWest", H.Arcade, nil, { arcade.x0, arcade.z0 }, { arcade.x0, prize.z0 })
	wall("PrizeWest", H.WestWing, nil, { prize.x0, prize.z0 }, { prize.x0, prize.z1 })
	wall("PrizeEast", H.PrizeHall, nil, { prize.x1, prize.z0 }, { prize.x1, prize.z1 })
	wall("PrizeNorth", H.PrizeHall, nil, { prize.x0, prize.z0 }, { prize.x1, prize.z0 })
	-- West wing.
	wall("FoodCourtWest", H.WestWing, nil, { food.x0, food.z0 }, { food.x0, food.z1 })
	wall("CafeNorth", H.WestWing, nil, { cafe.x0, cafe.z0 }, { cafe.x1, cafe.z0 })
	wall("LoungeSouth", H.WestWing, nil, { lounge.x0, lounge.z1 }, { lounge.x1, lounge.z1 })
	wall("LoungeNorth", H.WestWing, nil, { lounge.x0, lounge.z0 }, { lounge.x1, lounge.z0 })
	wall("JamEast", H.WestWing, nil, { jam.x1, jam.z0 }, { jam.x1, jam.z1 })
	wall("SkyWest", H.SkyAtrium, nil, { sky.x0, sky.z0 }, { sky.x0, sky.z1 })
	wall("BackHallSouth", H.WestWing, nil, { back.x0, back.z1 }, { back.x1, back.z1 })
	for i, room in VenueBlockout.jamRooms(layout) do
		wall("JamRoom" .. i, H.JamRoom, nil, { room.x0, room.z1 }, { room.x0, room.z0 }, { room.x1, room.z0 }, { room.x1, room.z1 }, { room.x0, room.z1 })
	end
	-- Party Room (glass on the loop side) and Backstage.
	wall("PartyGlass", H.PartyRoom, "glass", { party.x0, party.z1 - 1 }, { party.x1, party.z1 - 1 })
	wall("PartyWest", H.PartyRoom, nil, { party.x0, party.z0 }, { party.x0, party.z1 - 1 })
	wall("BackstageSouth", H.BackstageWall, nil, { backstage.x0, backstage.z1 - 1 }, { backstage.x1, backstage.z1 - 1 })
	wall("BackstageWest", H.BackstageWall, nil, { backstage.x0, backstage.z0 }, { backstage.x0, backstage.z1 - 1 })
	return list
end

-- The walls of a layout (its own list, or the derived one), each { name, points, h, kind, y0 }.
function VenueBlockout.walls(layout: any): { any }
	local list = {}
	for _, w in layout.walls or VenueBlockout.derivedWalls(layout) do
		table.insert(
			list,
			{ name = w.name, points = w.points, h = w.h, kind = w.kind or "solid", y0 = w.y0 or 0, openings = w.openings, thickness = w.thickness }
		)
	end
	for _, s in VenueBlockout.domeSkirts(layout) do
		table.insert(list, s)
	end
	return list
end

-- How wide a gate must be near a wall's centre line to count as in it.
local GATE_REACH = 1.6

-- Every cut a wall gets: { gate, wall, segment, from, to, top, yaw } with from/to the distance
-- along that segment. A gate cuts every wall segment it stands on.
function VenueBlockout.openings(layout: any, walls: { any }?): { any }
	local H = Config.Venue.Heights
	local cuts = {}
	local gates = VenueBlockout.gates(layout)
	for _, w in walls or VenueBlockout.walls(layout) do
		local list = {}
		for _, g in gates do
			table.insert(list, g)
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
					local top = g.top or (if g.name == "Arcade" then H.GrandDoor else H.Door)
					table.insert(cuts, {
						gate = g.name,
						wall = w.name,
						segment = si,
						from = math.max(0, t - g.width / 2),
						to = math.min(len, t + g.width / 2),
						top = top,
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

-- The solid pieces of one wall segment (length `len`) once its cuts are taken out:
-- { from, to, y0, y1 } along the segment. A cut whose top is under the wall's height leaves a
-- lintel above it.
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

-- Floors and ceilings ---------------------------------------------------------------------

-- The ceilings: { name, poly, y, holes? } slabs seen from below at height y.
function VenueBlockout.ceilings(layout: any): { any }
	local H = Config.Venue.Heights
	local polys = VenueBlockout.zonePolygons(layout)
	local list = {}
	if layout.ceilings then
		for _, c in layout.ceilings do
			table.insert(list, { name = c.name, poly = c.points or polys[c.zone], y = c.y })
		end
	else
		local heights = {
			Lobby = H.Lobby,
			BoardCafe = H.WestWing,
			FoodCourt = H.WestWing,
			ShowLounge = H.WestWing,
			JamRooms = H.WestWing,
			BackHall = H.WestWing,
			SkyClimb = H.SkyAtrium,
			Arcade = H.Arcade,
			PrizeHall = H.PrizeHall,
		}
		for _, name in VenueBlockout.zoneNames(layout) do
			if heights[name] then
				table.insert(list, { name = name, poly = polys[name], y = heights[name] })
			end
		end
	end
	for _, c in list do
		local holeZones: { string } = VenueBlockout.cutouts(layout)[c.name] or {}
		for _, hole in holeZones do
			if hole == "MogArena" then
				c.holes = { VenueBlockout.polygon(VenueBlockout.arenaDome(layout)) }
				c.holeName = "Dome"
			elseif polys[hole] then
				c.holes = c.holes or {}
				table.insert(c.holes, polys[hole])
			end
		end
	end
	if layout.arena then
		table.insert(list, { name = "Dome", poly = VenueBlockout.polygon(VenueBlockout.arenaDome(layout)), y = H.Dome })
	end
	return list
end

-- The footprint of the arena's dome: the bowl, the balcony ramps and the bridge with a margin.
function VenueBlockout.arenaDome(layout: any): any
	local a = layout.arena
	local x0, x1 = a.rim.x0, a.rim.x1
	for _, r in a.balconyRamps do
		x0, x1 = math.min(x0, r.x0), math.max(x1, r.x1)
	end
	return rect(x0 - 2, x1 + 2, a.stageDeck.z0 - 6, a.bridge.z1 + 2)
end

-- The four skirt walls that close the gap between the Arcade ceiling and the dome.
function VenueBlockout.domeSkirts(layout: any): { any }
	if not layout.arena then
		return {}
	end
	local H = Config.Venue.Heights
	local d = VenueBlockout.arenaDome(layout)
	local corners = { { d.x0, d.z0 }, { d.x1, d.z0 }, { d.x1, d.z1 }, { d.x0, d.z1 }, { d.x0, d.z0 } }
	return { { name = "DomeSkirt", points = corners, h = H.Dome, y0 = H.Arcade, kind = "skirt" } }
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

-- Landmarks --------------------------------------------------------------------------------

-- One tinted box (or cylinder) at its full height per zone. `prefer` is where it would like to
-- stand when the layout does not say; `key` is the name it has in layout.landmarks or
-- layout.focalPoints. y0 is the height of its underside (a sign on a pylon, a marquee over a door).
local LANDMARKS = {
	{ zone = "Lobby", name = "PalmPlanter", shape = "cylinder", w = 6, d = 6, h = 14, prefer = { 40, 160 } },
	{ zone = "Arcade", name = "FacadeMarquee", shape = "box", w = 60, d = 3, h = 10, y0 = 30, prefer = { 100, 132.6 }, overhead = true, key = "Marquee" },
	{ zone = "EntrancePlaza", name = "Joystick", shape = "cylinder", w = 8, d = 8, h = 36, prefer = { 145, 70 }, key = "Joystick" },
	{ zone = "EntrancePlaza", name = "TicketMascot", shape = "box", w = 6, d = 6, h = 14, prefer = { 55, 70 }, key = "TicketMascot" },
	{ zone = "PrizeHall", name = "PrizeWheels", shape = "box", w = 18, d = 3, h = 22, prefer = { 0, 100 }, key = "PrizeWheels" },
	{ zone = "PhotoRest", name = "PhotoBooth1", shape = "box", w = 8, d = 8, h = 10, prefer = { 185, 112 } },
	{ zone = "PhotoRest", name = "PhotoBooth2", shape = "box", w = 8, d = 8, h = 10, prefer = { 205, 112 } },
	{ zone = "SportsCourt", name = "SportsTotem", shape = "box", w = 4, d = 4, h = 24, prefer = { -2, -38 } },
	{ zone = "VideoAlley", name = "VideoTotem", shape = "box", w = 6, d = 6, h = 26, prefer = { 198, 10 } },
	{ zone = "RetroCorner", name = "RetroSign", shape = "box", w = 14, d = 2, h = 34, prefer = { 18, -150 }, key = "RetroSign" },
	{ zone = "PartyRoom", name = "PartySign", shape = "box", w = 20, d = 2, h = 22, prefer = { 182, -146 }, key = "PartyGlass" },
	{ zone = "Backstage", name = "ChampionsWall", shape = "box", w = 40, d = 2, h = 18, y0 = 6, prefer = { 105, -139 }, key = "ChampionsWall", onWall = true },
	{
		zone = "MogArena",
		name = "ArenaScreenFrame",
		shape = "box",
		w = 46,
		d = 1,
		h = 26,
		y0 = 21,
		prefer = { 100, -114.5 },
		key = "ArenaScreen",
		overhead = true,
		fixed = true,
	},
	{ zone = "BoardCafe", name = "StackedDice", shape = "box", w = 10, d = 10, h = 24, prefer = { -230, 40 } },
	{ zone = "FoodCourt", name = "SoftServeCone", shape = "cylinder", w = 8, d = 8, h = 30, prefer = { -55, 60 } },
	{ zone = "ShowLounge", name = "Proscenium", shape = "box", w = 3, d = 44, h = 30, y0 = 4, prefer = { -238.5, -40 }, fixed = true, anchor = "westEdge" },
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

-- The landmarks, each { zone, name, shape, x, z, w, d, h, y0, overhead } with a clear spot chosen
-- in its zone: the layout's own position if it has one, else the preferred one, else the nearest
-- spot where the footprint is inside the zone and off every aisle and station.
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
				x, z = VenueBlockout.clearSpot(poly, def.w, def.d, from[1], from[2], obstacles, def.onWall)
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
-- obstacles. Falls back to (px, pz) if the zone has no such place. A footprint that may stand on
-- a wall (onWall) only has to be inside the zone's outline grown by a stud.
function VenueBlockout.clearSpot(poly: { any }, w: number, d: number, px: number, pz: number, obstacles: { any }, onWall: boolean?): (number, number)
	local function fits(x: number, z: number): boolean
		local foot = VenueBlockout.rectPoly(x, z, w, d, 0)
		for _, v in foot do
			if not VenueBlockout.contains(poly, v[1], v[2]) and not onWall then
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
	local step = 2
	local x = bb.x0 + w / 2
	while x <= bb.x1 - w / 2 do
		local z = bb.z0 + d / 2
		while z <= bb.z1 - d / 2 do
			table.insert(spots, { x, z, (x - px) ^ 2 + (z - pz) ^ 2 })
			z += step
		end
		x += step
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

-- The bowl, stage, rails and balcony as boxes and ramps worked out from layout.arena:
--   boxes  { group, name, x0, x1, z0, z1, y0, y1, kind }   kind: floor, tier, stage, glass, deck, post
--   ramps  { group, name, from = {x, y, z}, to = {x, y, z}, width, thickness, lift?, kind }
-- A ramp's walking surface runs through `from` and `to`; a rail (lift > 0) stands on that line.
function VenueBlockout.arena(layout: any): any
	local a = layout.arena
	local boxes, ramps = {}, {}
	local function add(group: string, name: string, r: any, y0: number, y1: number, kind: string)
		table.insert(boxes, { group = group, name = name, x0 = r.x0, x1 = r.x1, z0 = r.z0, z1 = r.z1, y0 = y0, y1 = y1, kind = kind })
	end
	local rim, pit, mouth = a.rim, a.pit, a.mouth
	local railH = Config.Venue.Heights.Rail
	local railT = 0.4
	add("Bowl", "PitFloor", pit, a.pitY - 1, a.pitY, "floor")
	local depthX = (pit.x0 - rim.x0) / a.tierCount
	local depthZ = (rim.z1 - pit.z1) / a.tierCount
	for k = 1, a.tierCount do
		local top = a.pitY + k * a.tierRise
		add("Bowl", "WestTier" .. k, rect(pit.x0 - k * depthX, pit.x0 - (k - 1) * depthX, pit.z0, pit.z1), a.pitY, top, "tier")
		add("Bowl", "EastTier" .. k, rect(pit.x1 + (k - 1) * depthX, pit.x1 + k * depthX, pit.z0, pit.z1), a.pitY, top, "tier")
		local z0, z1 = pit.z1 + (k - 1) * depthZ, pit.z1 + k * depthZ
		add("Bowl", "SouthWestTier" .. k, rect(rim.x0, mouth.x0, z0, z1), a.pitY, top, "tier")
		add("Bowl", "SouthEastTier" .. k, rect(mouth.x1, rim.x1, z0, z1), a.pitY, top, "tier")
	end
	-- Wings either side of the stage, the stage deck and the thrust.
	add("Bowl", "WingWest", rect(rim.x0, a.stageDeck.x0, rim.z0, a.stageDeck.z1), a.pitY, a.rimY, "floor")
	add("Bowl", "WingEast", rect(a.stageDeck.x1, rim.x1, rim.z0, a.stageDeck.z1), a.pitY, a.rimY, "floor")
	add("Stage", "Deck", a.stageDeck, a.pitY, a.stageY, "stage")
	add("Stage", "Thrust", a.thrust, a.pitY, a.stageY, "stage")
	-- The apron under the bridge, level with the rim.
	add("Bowl", "Apron", rect(rim.x0, rim.x1, rim.z1, a.bridge.z1), a.rimY - 1, a.rimY, "floor")
	-- Rim rail (glass), open at the mouth and at the stage door on the west side.
	local doorZ0, doorZ1 = rim.z0 + 4, rim.z0 + 14
	add("Rails", "RimWestA", rect(rim.x0, rim.x0 + railT, rim.z0, doorZ0), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimWestB", rect(rim.x0, rim.x0 + railT, doorZ1, rim.z1), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimEast", rect(rim.x1 - railT, rim.x1, rim.z0, rim.z1), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimNorthWest", rect(rim.x0, a.stageDeck.x0, rim.z0, rim.z0 + railT), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimNorthEast", rect(a.stageDeck.x1, rim.x1, rim.z0, rim.z0 + railT), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimSouthWest", rect(rim.x0, mouth.x0, rim.z1 - railT, rim.z1), a.rimY, a.rimY + railH, "glass")
	add("Rails", "RimSouthEast", rect(mouth.x1, rim.x1, rim.z1 - railT, rim.z1), a.rimY, a.rimY + railH, "glass")
	-- Balcony: a U (west arm, east arm, the bridge across the mouth) 12 wide at balconyY.
	local by = a.balconyY
	local arm = 12
	local armZ0 = rim.z0 + 12
	local deck = rect(a.balconyRamps[1].x0, a.balconyRamps[#a.balconyRamps].x1, a.bridge.z0, a.bridge.z1)
	add("Balcony", "ArmWest", rect(rim.x0, rim.x0 + arm, armZ0, rim.z1), by - 1, by, "deck")
	add("Balcony", "ArmEast", rect(rim.x1 - arm, rim.x1, armZ0, rim.z1), by - 1, by, "deck")
	add("Balcony", "Bridge", deck, by - 1, by, "deck")
	for i, z in { armZ0 + 2, armZ0 + 30, armZ0 + 58, rim.z1 - 6 } do
		add("Balcony", "PostWest" .. i, rect(rim.x0 + 0.5, rim.x0 + 2, z - 0.75, z + 0.75), a.rimY, by - 1, "post")
		add("Balcony", "PostEast" .. i, rect(rim.x1 - 2, rim.x1 - 0.5, z - 0.75, z + 0.75), a.rimY, by - 1, "post")
	end
	local bridgeMidZ = (a.bridge.z0 + a.bridge.z1) / 2
	for i, x in { rim.x0 + 1.25, rim.x0 + 22, rim.x1 - 22, rim.x1 - 1.25 } do
		add("Balcony", "PostBridge" .. i, rect(x - 0.75, x + 0.75, bridgeMidZ - 0.75, bridgeMidZ + 0.75), a.rimY, by - 1, "post")
	end
	local ry = by + railH
	add("Balcony", "BalconyRailWestOuter", rect(rim.x0, rim.x0 + railT, armZ0, rim.z1), by, ry, "glass")
	add("Balcony", "BalconyRailWestInner", rect(rim.x0 + arm - railT, rim.x0 + arm, armZ0, rim.z1), by, ry, "glass")
	add("Balcony", "BalconyRailWestEnd", rect(rim.x0, rim.x0 + arm, armZ0, armZ0 + railT), by, ry, "glass")
	add("Balcony", "BalconyRailEastOuter", rect(rim.x1 - railT, rim.x1, armZ0, rim.z1), by, ry, "glass")
	add("Balcony", "BalconyRailEastInner", rect(rim.x1 - arm, rim.x1 - arm + railT, armZ0, rim.z1), by, ry, "glass")
	add("Balcony", "BalconyRailEastEnd", rect(rim.x1 - arm, rim.x1, armZ0, armZ0 + railT), by, ry, "glass")
	add("Balcony", "BalconyRailBridgeNorth", rect(rim.x0 + arm, rim.x1 - arm, a.bridge.z0, a.bridge.z0 + railT), by, ry, "glass")
	add("Balcony", "BalconyRailBridgeSouth", rect(deck.x0, deck.x1, a.bridge.z1 - railT, a.bridge.z1), by, ry, "glass")
	add("Balcony", "BalconyRailBridgeWest", rect(deck.x0, deck.x0 + railT, a.bridge.z0, a.bridge.z1), by, ry, "glass")
	add("Balcony", "BalconyRailBridgeEast", rect(deck.x1 - railT, deck.x1, a.bridge.z0, a.bridge.z1), by, ry, "glass")
	-- Ramps: down the mouth into the pit, up the outside of the bowl to the bridge, up to the stage.
	local mx = (mouth.x0 + mouth.x1) / 2
	table.insert(ramps, {
		group = "Bowl",
		name = "MouthRamp",
		from = { x = mx, y = a.rimY, z = rim.z1 },
		to = { x = mx, y = a.pitY, z = rim.z1 - mouth.rampRun },
		width = mouth.x1 - mouth.x0,
		thickness = 1,
		kind = "floor",
	})
	for i, r in a.balconyRamps do
		local cx = (r.x0 + r.x1) / 2
		table.insert(ramps, {
			group = "Balcony",
			name = "BalconyRamp" .. i,
			from = { x = cx, y = a.rimY, z = r.z0 },
			to = { x = cx, y = by, z = r.z1 },
			width = r.x1 - r.x0,
			thickness = 1,
			kind = "floor",
		})
		local edge = if cx < (rim.x0 + rim.x1) / 2 then r.x0 + railT / 2 else r.x1 - railT / 2 -- the outer edge
		table.insert(ramps, {
			group = "Balcony",
			name = "BalconyRampRail" .. i,
			from = { x = edge, y = a.rimY, z = r.z0 },
			to = { x = edge, y = by, z = r.z1 },
			width = railT,
			thickness = railH,
			lift = railH / 2,
			kind = "glass",
		})
	end
	local doorZ = (doorZ0 + doorZ1) / 2
	table.insert(ramps, {
		group = "Stage",
		name = "StageRamp",
		from = { x = a.stageDeck.x0 - 12, y = a.rimY, z = doorZ },
		to = { x = a.stageDeck.x0, y = a.stageY, z = doorZ },
		width = 8,
		thickness = 1,
		kind = "floor",
	})
	return { boxes = boxes, ramps = ramps }
end

-- Other furniture-sized blocks the zones need, placed from the zone outlines so they follow the
-- layout: { zone, group, name, kind = "box" | "seat", x0..z1, y0, y1 } and a ramp or two.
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
		-- The snack counter against the food court's west wall with its six stools.
		local bb = VenueBlockout.bbox(food)
		local cz = bb.z0 + 45
		table.insert(boxes, { group = "FoodCourt", name = "SnackCounter", x0 = bb.x0 + 6, x1 = bb.x0 + 10, z0 = cz - 15, z1 = cz + 15, y0 = 0, y1 = 4 })
		for i = 1, 6 do
			table.insert(stools, { group = "FoodCourt", name = "SnackStool" .. i, x = bb.x0 + 13, z = cz + (i - 3.5) * 4.5 })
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
