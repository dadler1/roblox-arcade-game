-- The venue layout as data (VR0, layout v2): the redesign's polygon zones, octagonal loop and
-- aisles, station and reserved slots, walls, arena rotunda, hooks, grades and walk times hold
-- together, and TODAY's live venue still reads exactly the values it always did.

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local ArcadeLook = t.load("src/shared/ArcadeLook.luau")
	local Config = t.load("src/shared/Config.luau")

	local current = VenueLayout.get("current")
	local layout = VenueLayout.get("redesign")
	local LINK = Config.Regulars.LinkDistance

	local function strictlyInside(poly: { any }, x: number, z: number): boolean
		return VenueLayout.inPolygon(poly, x, z) and VenueLayout.distanceToBoundary(poly, x, z) > 0.01
	end
	local function dist(a: any, b: any): number
		return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
	end

	-- The old venue's data is unchanged (the live venue is the redesign since the VR9 cutover) ------------
	t.equal("the live venue uses the redesign layout since the VR9 cutover", Config.Venue.Layout, "redesign")
	local liveAisles = {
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
	}
	local oldAisles = VenueLayout.aisleNodes(current, LINK)
	t.equal("the old layout keeps its 24 aisle corners", #oldAisles, #liveAisles)
	local sameAisles = #oldAisles == #liveAisles
	for i, node in liveAisles do
		local got = oldAisles[i]
		sameAisles = sameAisles and got ~= nil and got[1] == node[1] and got[2] == node[2]
	end
	t.check("every old aisle corner is where it was", sameAisles)
	local b = current.arcadeBounds
	t.check("the old dark-look bounds are unchanged", b.x0 == 60 and b.x1 == 200 and b.z0 == -160 and b.z1 == 100)
	t.equal("the old look has no bright rooms cut out", #current.arcadeExclude, 0)
	t.equal("the old look has no tinted rooms either (the old venue has no Prize Hall)", next(Config.ArcadeLook.RoomsOf(current)), nil)
	t.equal("the old layout is version 1", current.version, 1)
	t.equal("Config reads the redesign's dark-look bounds", Config.ArcadeLook.Bounds, VenueLayout.get("redesign").arcadeBounds)

	-- The version check -----------------------------------------------------------------
	t.equal("a venue with no LayoutVersion is the old layout", VenueLayout.versionStatus(nil, 1), "ok")
	t.equal("a matching version is fine", VenueLayout.versionStatus(2, 2), "ok")
	t.equal("an old venue under newer code warns", VenueLayout.versionStatus(nil, 2), "older")
	t.equal("a newer venue under older code warns", VenueLayout.versionStatus(2, 1), "newer")
	t.equal("a junk version counts as 1", VenueLayout.versionStatus("two", 1), "ok")

	-- Geometry helpers ------------------------------------------------------------------
	local probe = { footprints = { X = { w = 4, back = 1, front = 3 } } }
	local slot = { gameType = "X", cf = { x = 0, y = 0, z = 0, yaw = 0 } }
	t.check("a slot overlaps a rectangle across it", VenueLayout.slotOverlapsPolygon(probe, slot, { x0 = -1, x1 = 1, z0 = 2, z1 = 5 }))
	t.check("a slot only touching a rectangle does not overlap it", not VenueLayout.slotOverlapsPolygon(probe, slot, { x0 = 2, x1 = 5, z0 = -1, z1 = 1 }))
	t.check("a slot clear of a rectangle does not overlap it", not VenueLayout.slotOverlapsPolygon(probe, slot, { x0 = 3, x1 = 6, z0 = -1, z1 = 1 }))
	local east = { gameType = "X", cf = { x = 0, y = 0, z = 0, yaw = 90 } }
	t.check("yaw 90 reaches east in front", VenueLayout.slotOverlapsPolygon(probe, east, { x0 = 2, x1 = 4, z0 = -1, z1 = 1 }))
	t.check("yaw 90 no longer reaches south", not VenueLayout.slotOverlapsPolygon(probe, east, { x0 = -1, x1 = 1, z0 = 2, z1 = 5 }))
	local diagonal = { { 2, 0 }, { 6, 4 }, { 4, 6 }, { 0, 2 } } -- a slanted bar the slot's box corner does not reach
	t.check(
		"a rotated polygon is tested exactly, not by its box",
		not VenueLayout.slotOverlapsPolygon(
			probe,
			{ gameType = "X", cf = { x = 0, y = 0, z = 0, yaw = 0 } },
			{ { 3.5, 2 }, { 6, 4.5 }, { 4.5, 6 }, { 2, 3.5 } }
		)
	)
	t.check("a rotated polygon that reaches in does overlap", VenueLayout.slotOverlapsPolygon(probe, slot, diagonal))
	local seat = VenueLayout.seatPoint({ footprints = { X = { w = 1, back = 1, front = 3, seat = 2 } } }, east)
	t.check("a seat sits in front along the facing", math.abs(seat[1] - 2) < 1e-6 and math.abs(seat[2]) < 1e-6)
	local made = VenueLayout.toCFrame({ x = 1, y = 2, z = 3, yaw = 0 })
	t.check("CFrame data becomes a CFrame at the same spot", made.X == 1 and made.Y == 2 and made.Z == 3)

	local ell = { { 0, 0 }, { 10, 0 }, { 10, 4 }, { 4, 4 }, { 4, 10 }, { 0, 10 } } -- an L
	t.check("a point in the L's long arm is inside", VenueLayout.inPolygon(ell, 8, 2))
	t.check("a point in the L's notch is outside", not VenueLayout.inPolygon(ell, 8, 8))
	t.check("a point on an edge counts as inside", VenueLayout.inPolygon(ell, 10, 2) and VenueLayout.inPolygon(ell, 4, 7))
	t.check("a corner counts as inside", VenueLayout.inPolygon(ell, 4, 4))
	t.check("a point past the box is outside", not VenueLayout.inPolygon(ell, -1, 5))
	t.equal("the L's area", VenueLayout.polygonArea(ell), 64)
	t.equal("a clockwise polygon has negative area", VenueLayout.polygonArea({ { 0, 0 }, { 0, 4 }, { 4, 4 }, { 4, 0 } }), -16)
	t.check("the L is simple", VenueLayout.isSimple(ell))
	t.check("a bow-tie is not simple", not VenueLayout.isSimple({ { 0, 0 }, { 4, 4 }, { 4, 0 }, { 0, 4 } }))
	t.check("a polygon with a repeated corner is not simple", not VenueLayout.isSimple({ { 0, 0 }, { 4, 0 }, { 4, 0 }, { 4, 4 } }))
	local box = VenueLayout.polygonBox(ell)
	t.check("the L's box", box.x0 == 0 and box.x1 == 10 and box.z0 == 0 and box.z1 == 10)
	t.check("an inset keeps a point away from the edge", VenueLayout.insideShape(ell, 8, 2, 1.5) and not VenueLayout.insideShape(ell, 8, 0.5, 1.5))
	t.check("insideShape also takes a rect", VenueLayout.insideShape({ x0 = 0, x1 = 4, z0 = 0, z1 = 4 }, 2, 2, 1))

	-- Aisle nodes at any angle ------------------------------------------------------------
	local slanted = { aisles = { { name = "Slant", width = 10, points = { { 0, 0 }, { 100, 100 } } } } }
	local sn, sl = VenueLayout.aisleNodes(slanted, 52)
	t.check("a 141-stud slanted leg is cut to pieces of 52 or less", #sl == 3 and #sn == 4)
	for _, leg in sl do
		t.check("each slanted piece is 52 or less", dist(sn[leg[1]], sn[leg[2]]) <= 52)
	end
	local bend =
		{ aisles = { { name = "Bend", width = 10, points = { { 0, 0 }, { 40, 0 }, { 40 + 30 * math.cos(math.rad(30)), 30 * math.sin(math.rad(30)) } } } } }
	t.check("a 30 degree turn is refused", not pcall(VenueLayout.aisleNodes, bend, 52))
	local crossing = {
		aisles = {
			{ name = "A", width = 10, points = { { 0, 0 }, { 100, 100 } } },
			{ name = "B", width = 10, points = { { 100, 0 }, { 50, 50 } } }, -- ends on A's middle
		},
	}
	local cn = VenueLayout.aisleNodes(crossing, 200)
	local hasMiddle = false
	for _, n in cn do
		hasMiddle = hasMiddle or (n[1] == 50 and n[2] == 50)
	end
	t.check("a junction in the middle of a diagonal leg becomes a node", hasMiddle and #cn == 4)

	-- Zones -----------------------------------------------------------------------------
	t.equal("the venue box is 480 wide", layout.bounds.x1 - layout.bounds.x0, 480)
	t.equal("the venue box is 390 deep", layout.bounds.z1 - layout.bounds.z0, 390)
	t.check("the shell is a simple polygon", VenueLayout.isSimple(layout.shell))
	local arcade = layout.zones.Arcade
	local arcadeBox = VenueLayout.polygonBox(arcade)
	-- The density pass pulled the north wall from z -200 to -176 and the east wall from x 240 to 232.
	t.equal("the Arcade box is 272 wide", arcadeBox.x1 - arcadeBox.x0, 272)
	t.equal("the Arcade box is 306 deep", arcadeBox.z1 - arcadeBox.z0, 306)
	t.check("the Arcade's north wall is at z -176 and its east wall at x 232", arcadeBox.z0 == -176 and arcadeBox.x1 == 232)
	local zoneNames = {}
	for name, zone in layout.zones do
		table.insert(zoneNames, name)
		t.check(name .. " has at least 3 points", #zone >= 3)
		t.check(name .. " is a simple polygon", VenueLayout.isSimple(zone))
		t.check(name .. " has a positive area", math.abs(VenueLayout.polygonArea(zone)) > 100)
		for i, p in zone do
			t.check(("%s corner %d is inside the shell"):format(name, i), VenueLayout.inPolygon(layout.shell, p[1], p[2]))
		end
	end
	table.sort(zoneNames)
	t.equal("every zone of layout v2 is listed (the west annex made it 20)", #zoneNames, 20)
	t.check("the tunnel and the Raceway are new zones", layout.zones.EntranceTunnel ~= nil and layout.zones.Raceway ~= nil)
	local isChild = {}
	for _, name in layout.arcadeChildren do
		isChild[name] = true
		for i, p in layout.zones[name] do
			t.check(("%s corner %d is inside the Arcade"):format(name, i), VenueLayout.inPolygon(arcade, p[1], p[2]))
		end
	end
	t.equal("eleven zones sit inside the Arcade", #layout.arcadeChildren, 11)
	for _, name in
		{
			"EntranceTunnel",
			"EntrancePlaza",
			"Raceway",
			"PhotoRest",
			"PrizeHall",
			"SportsCourt",
			"VideoAlley",
			"RetroCorner",
			"PartyRoom",
			"Backstage",
			"MogArena",
		}
	do
		t.check(name .. " is an Arcade child", isChild[name] == true)
	end
	t.check("the cutouts list the Arcade's children", layout.cutouts.Arcade == layout.arcadeChildren)
	-- No two zones overlap (a 2-stud grid), except the Arcade and the zones inside it.
	local overlaps = {}
	local zoneBoxes = {} -- a cheap bounding-box test first: same result, far fewer polygon walks
	for _, name in zoneNames do
		local box = VenueLayout.polygonBox(layout.zones[name])
		zoneBoxes[name] = box
	end
	for x = layout.bounds.x0 + 1, layout.bounds.x1, 2 do
		for z = layout.bounds.z0 + 1, layout.bounds.z1, 2 do
			local inZones = {}
			for _, name in zoneNames do
				local box = zoneBoxes[name]
				if x >= box.x0 and x <= box.x1 and z >= box.z0 and z <= box.z1 and strictlyInside(layout.zones[name], x, z) then
					table.insert(inZones, name)
				end
			end
			for i = 1, #inZones do
				for j = i + 1, #inZones do
					local a, c = inZones[i], inZones[j]
					local allowed = (a == "Arcade" and isChild[c]) or (c == "Arcade" and isChild[a])
					if not allowed then
						overlaps[a .. " + " .. c] = ("(%g, %g)"):format(x, z)
					end
				end
			end
		end
	end
	for pair, where in overlaps do
		t.check(("zones %s overlap at %s"):format(pair, where), false)
	end
	t.check("no two zones overlap", next(overlaps) == nil)
	t.check("the spawn is in the lobby facing -z", VenueLayout.inPolygon(layout.zones.Lobby, layout.spawn.x, layout.spawn.z) and layout.spawn.yaw == 0)
	t.check(
		"the dark-look bounds are the Arcade polygon's box",
		layout.arcadeBounds.x0 == arcadeBox.x0
			and layout.arcadeBounds.x1 == arcadeBox.x1
			and layout.arcadeBounds.z0 == arcadeBox.z0
			and layout.arcadeBounds.z1 == arcadeBox.z1
	)
	t.check("no bright room is cut out of it (the Prize Hall was dimmed to match the arcade)", #layout.arcadeExclude == 0)
	t.check("the Prize Hall polygon is a tinted room of the dark look", layout.arcadeRooms.PrizeHall == layout.zones.PrizeHall)
	t.equal("the Prize Hall floor is raised 1.2", VenueLayout.floorY(layout, "PrizeHall"), 1.2)
	t.equal("other floors are at 0", VenueLayout.floorY(layout, "Lobby"), 0)
	t.equal(
		"every zone has a ceiling",
		(function()
			local n = 0
			for _, name in zoneNames do
				n += if layout.ceilingY[name] then 1 else 0
			end
			return n
		end)(),
		20
	)
	t.equal("the Retro Corner is low", layout.ceilingY.RetroCorner, 14)
	t.equal("the plaza is an atrium", layout.ceilingY.EntrancePlaza, 40)
	t.equal("the rotunda is a dome", layout.ceilingY.MogArena, 72)
	local ceilingZones = {}
	for _, c in layout.ceilings do
		ceilingZones[c.zone] = c
		t.check(c.name .. " ceiling names a zone", layout.zones[c.zone] ~= nil and c.y == layout.ceilingY[c.zone])
	end
	t.check("the tunnel ceiling slopes from 18 to 16", ceilingZones.EntranceTunnel.slope.y0 == 18 and ceilingZones.EntranceTunnel.slope.y1 == 16)

	-- The loop and the aisles -------------------------------------------------------------
	local function turn(a: any, c: any, d: any): number -- the signed turn at c, in degrees
		local u1x, u1z, u2x, u2z = c[1] - a[1], c[2] - a[2], d[1] - c[1], d[2] - c[2]
		return math.deg(math.atan2(u1x * u2z - u1z * u2x, u1x * u2x + u1z * u2z))
	end
	local loop
	for _, aisle in layout.aisles do
		if aisle.name == "Loop" then
			loop = aisle
		end
		t.check(
			aisle.name .. " is at least 10 wide, and 10, 12, 16 or 20 (the annex spine, R-0026 D8, is 24)",
			aisle.width >= 10
				and (aisle.width == 10 or aisle.width == 12 or aisle.width == 16 or aisle.width == 20 or (aisle.name == "AnnexSpine" and aisle.width == 24))
		)
		local pts = aisle.points
		local count = if aisle.closed then #pts else #pts - 2
		for i = 1, count do
			local ang = turn(pts[i], pts[i % #pts + 1], pts[(i + 1) % #pts + 1])
			t.check(("%s turn %d is a multiple of 45 degrees (%.2f)"):format(aisle.name, i, ang), math.abs(ang / 45 - math.floor(ang / 45 + 0.5)) < 0.001)
		end
	end
	t.check("the main loop is 16 wide and closed with 8 points", loop ~= nil and loop.width == 16 and loop.closed == true and #loop.points == 8)
	for i = 1, 8 do
		local ang = math.abs(turn(loop.points[i], loop.points[i % 8 + 1], loop.points[(i + 1) % 8 + 1]))
		t.check("the loop turns 45 degrees at corner " .. i, math.abs(ang - 45) < 0.001)
	end
	local lx, lz = {}, {}
	for _, p in loop.points do
		lx[p[1]] = true
		lz[p[2]] = true
	end
	t.check("the loop's flats are on x 24 and 176 and z 18 and -134", lx[24] and lx[176] and lz[18] and lz[-134])
	local cx, cz = 0, 0
	for _, p in loop.points do
		cx, cz = cx + p[1] / 8, cz + p[2] / 8
	end
	t.check("the loop is centred on (100, -58)", math.abs(cx - 100) < 1e-6 and math.abs(cz + 58) < 1e-6)

	local polys = VenueLayout.aislePolygons(layout)
	t.check("the aisles make polygons", #polys >= 20)
	for _, poly in polys do
		t.check(poly.name .. " is a convex rectangle", #poly.corners == 4 and VenueLayout.isSimple(poly.corners))
		for i, p in poly.corners do
			t.check(("%s corner %d is inside the shell"):format(poly.name, i), VenueLayout.inPolygon(layout.shell, p[1], p[2]))
		end
	end

	local nodes, legs = VenueLayout.aisleNodes(layout, LINK)
	t.check("a few dozen aisle nodes (37 once the legs are cut)", #nodes >= 30 and #nodes <= 100)
	t.equal("Config.Regulars.Aisles is the live (redesign) layout's list", #Config.Regulars.Aisles, #VenueLayout.aisleNodes(layout, LINK))
	local longest = 0
	for _, leg in legs do
		local d = dist(nodes[leg[1]], nodes[leg[2]])
		longest = math.max(longest, d)
		t.check(("the leg %d-%d is %d studs or less"):format(leg[1], leg[2], LINK), d <= LINK)
	end
	t.check("long legs were cut into pieces (the loop's sides are 64 and 62)", longest <= LINK and longest > 30)
	local tight = VenueLayout.aisleNodes(layout, 20)
	t.check("a smaller link distance makes more nodes", #tight > #nodes)

	local function walkable(x: number, z: number): boolean
		for _, poly in polys do
			if VenueLayout.inPolygon(poly.corners, x, z) then
				return true
			end
		end
		return false
	end
	for i, node in nodes do
		t.check(("node %d (%g, %g) is on an aisle"):format(i, node[1], node[2]), walkable(node[1], node[2]))
	end
	-- A straight leg is clear when it stays on the aisles all the way (the real game raycasts).
	local graph = RegularRules.buildGraph(nodes, LINK, function(i, j)
		local a, c = nodes[i], nodes[j]
		local steps = math.max(1, math.ceil(dist(a, c) / 2))
		for s = 0, steps do
			if not walkable(a[1] + (c[1] - a[1]) * s / steps, a[2] + (c[2] - a[2]) * s / steps) then
				return false
			end
		end
		return true
	end)
	local reach = RegularRules.reachable(graph, 1)
	local reached = 0
	for _ in reach do
		reached += 1
	end
	t.equal("every aisle node is reachable from the first", reached, #nodes)
	for _, leg in legs do
		t.check(("the leg %d-%d is a link in the graph"):format(leg[1], leg[2]), table.find(graph.links[leg[1]], leg[2]) ~= nil)
	end
	local function nodeIndex(p: any): number?
		for i, n in nodes do
			if math.abs(n[1] - p[1]) < 0.01 and math.abs(n[2] - p[2]) < 0.01 then
				return i
			end
		end
		return nil
	end
	local isOpen = {}
	for _, door in layout.doors do
		isOpen[nodeIndex(door) or 0] = true
		t.check(("the door at %g, %g is an aisle node"):format(door[1], door[2]), nodeIndex(door) ~= nil)
	end
	local roomZone = { RetroCorner = true, PartyRoom = true, VideoAlley = true, WestAnnex = true }
	for _, p in layout.roomEnds do
		isOpen[nodeIndex(p) or 0] = true
		t.check(("the room end at %g, %g is an aisle node"):format(p[1], p[2]), nodeIndex(p) ~= nil)
		local inRoom = false
		for name in roomZone do
			inRoom = inRoom or VenueLayout.inPolygon(layout.zones[name], p[1], p[2])
		end
		t.check(("the room end at %g, %g is inside the Retro Corner, the Party Room, the Video Alley or the West Annex"):format(p[1], p[2]), inRoom)
	end
	for i, node in nodes do
		local degree = 0
		for _, leg in legs do
			if leg[1] == i or leg[2] == i then
				degree += 1
			end
		end
		t.check(("node %d (%g, %g) is no dead end"):format(i, node[1], node[2]), degree >= 2 or isOpen[i] == true)
	end
	-- Every aisle starts and ends on a doorway, a room end, or exactly on another aisle's leg.
	for _, aisle in layout.aisles do
		if not aisle.closed then
			for _, p in { aisle.points[1], aisle.points[#aisle.points] } do
				local ok = isOpen[nodeIndex(p) or 0] == true
				for _, other in layout.aisles do
					if other ~= aisle then
						local n = #other.points
						for i = 1, if other.closed then n else n - 1 do
							local a, c = other.points[i], other.points[i % n + 1]
							local len = dist(a, c)
							local off = math.abs((p[1] - a[1]) * (c[2] - a[2]) - (p[2] - a[2]) * (c[1] - a[1])) / len
							local along = ((p[1] - a[1]) * (c[1] - a[1]) + (p[2] - a[2]) * (c[2] - a[2])) / len
							ok = ok or (off < 1e-6 and along > -1e-6 and along < len + 1e-6)
						end
					end
				end
				t.check(("%s ends at %g, %g on a door, a room end or another aisle"):format(aisle.name, p[1], p[2]), ok)
			end
		end
	end

	-- Stations and reserved slots ---------------------------------------------------------
	-- The first 29 cabinets and tables, then the "more playable copies" pass (section 16): 30 more
	-- of the four cabinet games, numbered on from the first ones.
	local original = {
		Checkers = 3,
		Mancala = 3,
		FourInRow = 3,
		Snake = 3,
		SpellVolley = 3,
		BrickBuddies = 3,
		SnackDrop = 3,
		BasketToss = 3,
		RunEscape = 3,
		MountainRacers = 2,
	}
	local expected = {
		Checkers = 3,
		Mancala = 3,
		FourInRow = 3,
		Snake = 10,
		SpellVolley = 5, -- 3 in the Sports Court, 2 in the west annex (R-0026)
		BrickBuddies = 10,
		SnackDrop = 9,
		BasketToss = 6, -- 3 in the Sports Court, 3 in the west annex (R-0026)
		RunEscape = 13,
		MountainRacers = 2,
	}
	local total = 0
	for gameType, count in expected do
		t.check(gameType .. " is a real game", Config.GameNames[gameType] ~= nil and Config.SeatsRequired[gameType] ~= nil)
		for n = 1, count do
			total += 1
			local name = ("%s_%d"):format(gameType, n)
			local found = 0
			for _, s in layout.stations do
				if s.name == name then
					found += 1
				end
			end
			t.equal(name .. " is in the slot list exactly once", found, 1)
		end
	end
	t.equal("all 64 stations are listed (59, and the west annex's five)", total, 64)
	t.equal("and no others", #layout.stations, 64)
	-- The west annex (R-0026, D2): BasketToss_4..6 and SpellVolley_4..5. They are not "added copies" of a section's cabinet game.
	local annexExtra = { BasketToss = 3, SpellVolley = 2 }
	local added = 0
	for gameType, count in expected do
		t.check(gameType .. " has at least as many cabinets as before", count >= original[gameType])
		if gameType ~= "Snake" and gameType ~= "SnackDrop" and gameType ~= "RunEscape" and gameType ~= "BrickBuddies" then
			t.equal(gameType .. " is given no extra copies but the west annex's", count, original[gameType] + (annexExtra[gameType] or 0))
		else
			added += count - original[gameType]
		end
	end
	t.check(("20 to 30 extra cabinets (got %d)"):format(added), added >= 20 and added <= 30)
	-- Games whose cabinets are not in the layout yet: Fizz Float's bank (R-0027.2, ticket FF-2) is added by an Edit-mode Studio script
	-- together with the saved place, so FF-1 ships the game first. Delete the row when FF-2 adds the stations.
	local NO_STATIONS_YET = { FizzFloat = true, MoleMallet = true, BottleSplash = true, SnackTray = true, TowerStack = true } -- Mole Mallet (R-0073): its three cabinets are built into the reserved VideoAlley slots by Venue.addMoleMalletCabinets, so the layout keeps them reserved (Snack Tray Tilt's tables are built into the reserved ShuffleSlide slots by Venue.addSnackTrayTables)
	for gameType in Config.GameNames do
		t.check(gameType .. " has stations in the layout", expected[gameType] ~= nil or NO_STATIONS_YET[gameType] == true)
	end

	local all = {}
	local names = {}
	for _, s in layout.stations do
		table.insert(all, s)
	end
	for _, s in layout.reserved do
		table.insert(all, s)
	end
	for _, s in all do
		t.check(s.name .. " has a footprint", layout.footprints[s.gameType] ~= nil)
		t.check(s.name .. " has a unique name", not names[s.name])
		names[s.name] = true
		t.check(s.name .. " is named for its game", s.name:find(s.gameType, 1, true) ~= nil)
		t.check(
			s.name .. " has a CFrame as data",
			type(s.cf.x) == "number" and type(s.cf.z) == "number" and type(s.cf.yaw) == "number" and s.cf.yaw >= -180 and s.cf.yaw <= 180
		)
		t.equal(s.name .. " stands on its zone's floor", s.cf.y, VenueLayout.floorY(layout, s.zone))
		local zone = layout.zones[s.zone]
		t.check(s.name .. " names a real zone", zone ~= nil)
		t.check(s.name .. " fits inside " .. tostring(s.zone), zone ~= nil and VenueLayout.slotInside(layout, s, zone))
	end
	for _, s in all do
		for _, poly in polys do
			if VenueLayout.slotOverlapsPolygon(layout, s, poly.corners) then
				t.check(("%s overlaps the %s aisle"):format(s.name, poly.name), false)
			end
		end
	end
	t.check("no slot overlaps a loop or aisle polygon", true)
	for i = 1, #all do
		for j = i + 1, #all do
			if VenueLayout.slotsOverlap(layout, all[i], all[j]) then
				t.check(("%s overlaps %s"):format(all[i].name, all[j].name), false)
			end
		end
	end
	t.check("no two slots overlap", true)

	-- No slot crosses a solid or glass wall (a wall is its centre line; low rails are walked past).
	for _, s in all do
		local corners = VenueLayout.slotCorners(layout, s)
		local cbox = VenueLayout.polygonBox(corners)
		for _, wall in layout.walls do
			if wall.kind ~= "low" then
				for i = 1, #wall.points - 1 do
					local p, q = wall.points[i], wall.points[i + 1]
					local len = dist(p, q)
					local steps = math.ceil(len / 0.25)
					for k = 0, steps do
						local x, z = p[1] + (q[1] - p[1]) * k / steps, p[2] + (q[2] - p[2]) * k / steps
						if x >= cbox.x0 and x <= cbox.x1 and z >= cbox.z0 and z <= cbox.z1 and strictlyInside(corners, x, z) then
							t.check(("%s is crossed by the wall %s at %.1f, %.1f"):format(s.name, wall.name, x, z), false)
							break
						end
					end
				end
			end
		end
	end
	t.check("no slot is crossed by a wall", true)

	-- The reserved slots: 20 for Wave 1 and 1b, 2 more racers and 6 claws.
	local waves = { ["1"] = 0, ["1b"] = 0, racer = 0, claw = 0 }
	for _, s in layout.reserved do
		waves[s.wave] = (waves[s.wave] or 0) + 1
		t.check(s.name .. " is not a station", s.name:sub(1, 9) == "Reserved_")
	end
	t.equal("12 Wave 1 slots", waves["1"], 12)
	t.equal("8 Wave 1b slots", waves["1b"], 8)
	t.equal("2 reserved racing rigs", waves.racer, 2)
	t.equal("6 claw slots", waves.claw, 6)
	local wheels = layout.landmarks.PrizeWheels
	for _, s in layout.reserved do
		if s.wave == "claw" then
			t.equal(s.name .. " is in the Prize Hall", s.zone, "PrizeHall")
			local fp = layout.footprints.Claw
			t.check(s.name .. " is an 8 x 8 slot", fp.w == 8 and fp.back + fp.front == 8)
			t.check(s.name .. " is 24 from the wheels", math.abs(dist({ s.cf.x, s.cf.z }, { wheels.x, wheels.z }) - 24) < 0.01)
			local aim = math.deg(math.atan2(wheels.x - s.cf.x, wheels.z - s.cf.z))
			t.check(s.name .. " faces the wheels", math.abs((s.cf.yaw - aim + 180) % 360 - 180) < 0.5)
			t.equal(s.name .. " is on the raised floor", s.cf.y, 1.2)
		end
	end

	-- A few resolved coordinates, as the layout document lists them.
	local byName = {}
	for _, s in all do
		byName[s.name] = s
	end
	local function at(name: string, x: number, z: number, yaw: number)
		local s = byName[name]
		t.check(
			("%s is at %g, %g facing %g"):format(name, x, z, yaw),
			s ~= nil and math.abs(s.cf.x - x) < 0.002 and math.abs(s.cf.z - z) < 0.002 and math.abs(s.cf.yaw - yaw) < 0.002
		)
	end
	at("Snake_1", 70.341, 62.613, 15)
	at("Snake_3", 57.613, 75.341, 75)
	at("MountainRacers_1", 172.294, 91.179, -98.8)
	at("MountainRacers_2", 172.294, 72.821, -81.2)
	at("Reserved_MountainRacers_3", 166.743, 108.678, -116.4)
	at("Reserved_MountainRacers_4", 166.743, 55.322, -63.6)
	at("SnackDrop_1", 2.092, -169.909, -5)
	at("Reserved_TowerStack_3", -22.720, -138.266, 108.8)
	at("BrickBuddies_3", 217.968, -154.075, -67.2)
	at("Reserved_ShuffleSlide_3", 165, -153.5, 90)
	at("RunEscape_1", 227.91, -66.282, -75)
	at("Reserved_MoleMallet_1", 199, -90, 45)
	at("Reserved_TargetGallery_3", 199, -24, 135)
	at("BasketToss_3", -31, -77.2, 60)
	at("SpellVolley_2", -6, -86.3, 45)
	at("Reserved_BottleSplash_2", -36, -34, 120)
	at("Reserved_RampRoll_1", 29.27, 26.73, 135)
	at("Reserved_RampRoll_6", 4.52, 1.98, 135)
	at("Reserved_Claw_1", 24.785, 62, -60)
	at("Reserved_Claw_6", -16.785, 62, 60)

	-- Density (the packing pass): the cabinets stand in banks about 9 studs apart ---------------
	-- The gap between a cabinet and its nearest neighbour of the same game, measured across the
	-- cabinets' width (the way a player walks along the bank). A bank is tight but never touching;
	-- the Board Cafe tables are a different kind of room and are not part of this.
	local bankGames = {}
	for _, s in all do
		if s.zone ~= "BoardCafe" then
			bankGames[s.gameType] = bankGames[s.gameType] or {}
			table.insert(bankGames[s.gameType], s)
		end
	end
	local tightest, loosest = math.huge, 0
	for gameType, list in bankGames do
		local fp = layout.footprints[gameType]
		for _, a in list do
			local best, bestAcross = math.huge, nil
			for _, c in list do
				-- A cabinet back to back with this one (the other row of an island) stands on the island's far
				-- side, not along this bank, so it is not a neighbour.
				local backToBack = math.cos(math.rad(c.cf.yaw - a.cf.yaw)) < -0.5
				if c ~= a and not backToBack then
					local d = dist({ a.cf.x, a.cf.z }, { c.cf.x, c.cf.z })
					if d < best then
						local yaw = math.rad(a.cf.yaw)
						best = d
						bestAcross = math.abs((c.cf.x - a.cf.x) * math.cos(yaw) - (c.cf.z - a.cf.z) * math.sin(yaw)) - fp.w
					end
				end
			end
			if bestAcross then
				tightest, loosest = math.min(tightest, bestAcross), math.max(loosest, bestAcross)
				t.check(
					("%s stands %.1f studs from its neighbour across the bank (0.5 to 4.1)"):format(a.name, bestAcross),
					bestAcross >= 0.5 and bestAcross <= 4.1
				)
			end
		end
	end
	t.check("no bank is looser than 4.1 studs between cabinets", loosest <= 4.1)
	t.check("and none is touching", tightest >= 0.5)
	-- Centre to centre, the playable banks keep to the targets: 9 for the 5-wide cabinets, 10 for the
	-- 7-wide BrickBuddies, 18 for the 16-wide racing rigs.
	local function pitchOf(gameType: string): number
		local least = math.huge
		for _, a in bankGames[gameType] do
			for _, c in bankGames[gameType] do
				if a ~= c then
					least = math.min(least, dist({ a.cf.x, a.cf.z }, { c.cf.x, c.cf.z }))
				end
			end
		end
		return least
	end
	for gameType, limit in { Snake = 9.5, SnackDrop = 9.1, TowerStack = 10.3, BrickBuddies = 10.1, RunEscape = 9.1, MountainRacers = 18.5 } do
		t.check(("%s is at most %.1f from its neighbour (got %.2f)"):format(gameType, limit, pitchOf(gameType)), pitchOf(gameType) <= limit)
	end
	-- Every reserved slot stands in a bank: no lone slot, a neighbour within 20 studs.
	for _, s in layout.reserved do
		local nearest = math.huge
		for _, o in all do
			if o ~= s and o.zone == s.zone then
				nearest = math.min(nearest, dist({ o.cf.x, o.cf.z }, { s.cf.x, s.cf.z }))
			end
		end
		t.check(("%s stands in a bank (a neighbour %.1f away, 20 at most)"):format(s.name, nearest), nearest <= 20)
	end
	-- The floor: the Arcade shell was pulled in at the north (z -176) and east (x 232), the arena, loop
	-- and west wing untouched. Before the pass: 91,950 studs squared for 48 slots (1,916 each).
	local arcadeSlots, roomArea, roomSlots = 0, 0, 0
	local slotsIn = {}
	for _, s in all do
		if s.zone ~= "BoardCafe" then
			arcadeSlots += 1
			slotsIn[s.zone] = (slotsIn[s.zone] or 0) + 1
		end
	end
	for name, count in slotsIn do
		roomArea += math.abs(VenueLayout.polygonArea(layout.zones[name]))
		roomSlots += count
	end
	t.equal("83 slots stand outside the cafe (48, 30 more copies and the west annex's 5)", arcadeSlots, 83)
	local arcadeArea = math.abs(VenueLayout.polygonArea(layout.zones.Arcade))
	t.check(("the Arcade floor is under 85,000 (got %d)"):format(arcadeArea), arcadeArea < 85000)
	t.check(("the Arcade floor per slot is under 1,800 (got %d)"):format(arcadeArea / arcadeSlots), arcadeArea / arcadeSlots < 1800)
	t.check(("the rooms that hold slots come to under 950 per slot (got %d)"):format(roomArea / roomSlots), roomArea / roomSlots < 950)
	local shellArea = math.abs(VenueLayout.polygonArea(layout.shell))
	t.check(("the whole shell is under 180,000 (got %d)"):format(shellArea), shellArea < 180000)
	t.check("the tunnel's start still has 20 studs of Backstage behind it", layout.hooks.tunnel[1].z - layout.zones.Backstage[1][2] >= 20)

	-- Sections (section 16): each cabinet game has its own themed area -------------------------------
	local stationByName = {}
	for _, s in layout.stations do
		stationByName[s.name] = s
	end
	local inSection = {}
	local sectionNames = {}
	local sectionOfGame = {}
	local cabinetGames = { Snake = true, SnackDrop = true, RunEscape = true, BrickBuddies = true }
	local kindsOk = { wall = true, island = true, ring = true }
	for _, sec in layout.sections do
		t.check("the section " .. sec.name .. " has a unique name", not sectionNames[sec.name])
		sectionNames[sec.name] = true
		t.check(sec.name .. " is one of the four cabinet games", cabinetGames[sec.gameType] == true)
		sectionOfGame[sec.gameType] = (sectionOfGame[sec.gameType] or 0) + 1
		local zone = layout.zones[sec.zone]
		t.check(sec.name .. " names a real zone", zone ~= nil)
		local sign = sec.sign
		t.check(
			sec.name .. " has a sign hook with a position, a height and a width",
			type(sign.x) == "number"
				and type(sign.y) == "number"
				and type(sign.z) == "number"
				and sign.width >= 12
				and sign.width <= 30
				and type(sign.yaw) == "number"
		)
		t.check(sec.name .. " hangs its sign inside its room", zone ~= nil and VenueLayout.inPolygon(zone, sign.x, sign.z))
		t.check(
			sec.name .. " hangs its sign under the ceiling and above head height",
			sign.y >= 9 and sign.y + 2 <= layout.ceilingY[sec.zone] and sign.y <= layout.ceilingY[sec.zone] - 2
		)
		t.check(sec.name .. " has banks", #sec.banks >= 1)
		for _, bk in sec.banks do
			t.check(sec.name .. " has a known bank kind (" .. tostring(bk.kind) .. ")", kindsOk[bk.kind] == true)
			t.check(sec.name .. " has a bank with cabinets", #bk.stations >= 2)
			for _, name in bk.stations do
				local s = stationByName[name]
				t.check(name .. " is a station of " .. sec.name, s ~= nil and s.gameType == sec.gameType and s.zone == sec.zone)
				t.check(name .. " is in one section only", not inSection[name])
				inSection[name] = sec.name
				-- A section is a clear area of one game: the cabinets beside the bank are the same game.
				t.check(name .. " is one of the added copies", s ~= nil and tonumber(name:match("(%d+)$")) > original[sec.gameType])
			end
		end
	end
	local addedNames = 0
	for _, s in layout.stations do
		local n = tonumber(s.name:match("(%d+)$"))
		if n > original[s.gameType] and cabinetGames[s.gameType] then
			addedNames += 1
			t.check(s.name .. " (an added copy) belongs to a section", inSection[s.name] ~= nil)
		end
	end
	t.equal("every added copy is in a section", addedNames, added)
	for gameType in cabinetGames do
		t.check(gameType .. " has a section", (sectionOfGame[gameType] or 0) >= 1)
	end
	-- Added copies of one game share a room's section: no row mixes two games, and the numbers run
	-- on without a gap or a repeat.
	for gameType in cabinetGames do
		local seen = {}
		for _, s in layout.stations do
			if s.gameType == gameType then
				seen[tonumber(s.name:match("(%d+)$"))] = true
			end
		end
		for n = 1, expected[gameType] do
			t.check(("%s_%d exists (numbers run 1 to %d)"):format(gameType, n, expected[gameType]), seen[n] == true)
		end
	end
	-- An island is two rows back to back: every cabinet has a partner 4 studs behind it facing away.
	for _, sec in layout.sections do
		for _, bk in sec.banks do
			if bk.kind == "island" then
				for _, name in bk.stations do
					local a = stationByName[name]
					local partner
					for _, other in layout.sections do
						for _, ob in other.banks do
							if ob ~= bk and ob.kind == "island" then
								for _, oname in ob.stations do
									local c = stationByName[oname]
									if c.gameType == a.gameType and dist({ a.cf.x, a.cf.z }, { c.cf.x, c.cf.z }) < 4.01 then
										partner = c
									end
								end
							end
						end
					end
					t.check(name .. " is back to back with a partner 4 studs away", partner ~= nil and math.cos(math.rad(partner.cf.yaw - a.cf.yaw)) < -0.99)
				end
			end
		end
	end
	-- Every room that holds stations holds a bank (two or more of one game in a row), and the added
	-- banks reach every room of the arcade that has cabinets.
	local perRoom = {}
	for _, s in layout.stations do
		if s.zone ~= "BoardCafe" then
			perRoom[s.zone] = perRoom[s.zone] or {}
			perRoom[s.zone][s.gameType] = (perRoom[s.zone][s.gameType] or 0) + 1
		end
	end
	local rooms = 0
	for zone, games in perRoom do
		rooms += 1
		local best = 0
		for _, count in games do
			best = math.max(best, count)
		end
		t.check(("%s holds a bank (%d of one game)"):format(zone, best), best >= 2)
	end
	t.equal("eight rooms hold stations (the west annex is the eighth)", rooms, 8)
	for _, zone in { "EntrancePlaza", "RetroCorner", "VideoAlley", "PartyRoom", "PhotoRest" } do
		local sectionHere = false
		for _, sec in layout.sections do
			sectionHere = sectionHere or sec.zone == zone
		end
		t.check(zone .. " has a section", sectionHere)
	end
	t.equal("the 28 reserved slots are untouched (no section took one)", #layout.reserved, 28)

	-- Walk times ------------------------------------------------------------------------
	local spawnPoint = { layout.spawn.x, layout.spawn.z }
	local measured = {}
	for _, target in layout.walk.targets do
		local path = { spawnPoint }
		for _, via in target.via do
			if type(via) == "string" then
				local g = layout.gates[via]
				t.check(target.name .. " goes through a real gate " .. via, g ~= nil)
				table.insert(path, { g.x, g.z })
			else
				table.insert(path, via)
			end
		end
		local length
		if target.gameType then
			length = math.huge
			for _, s in layout.stations do
				if s.gameType == target.gameType then
					local p = table.clone(path)
					table.insert(p, VenueLayout.seatPoint(layout, s))
					length = math.min(length, VenueLayout.pathLength(p))
				end
			end
		else
			table.insert(path, target.at)
			length = VenueLayout.pathLength(path)
		end
		local seconds = length / Config.Movement.WalkSpeed
		measured[target.name] = seconds
		t.check(
			("walk to %s is about %d s at walk speed (got %.1f)"):format(target.name, target.seconds, seconds),
			math.abs(seconds - target.seconds) <= layout.walk.tolerance
		)
		if target.sprintSeconds then
			local sprint = length / Config.Movement.SprintSpeed
			t.check(
				("sprint to %s is about %d s (got %.1f)"):format(target.name, target.sprintSeconds, sprint),
				math.abs(sprint - target.sprintSeconds) <= layout.walk.tolerance
			)
		end
		t.check(("%s is within 28 s (got %.1f)"):format(target.name, seconds), seconds <= 28)
		if target.main then
			t.check(("main zone %s is within 20 s (got %.1f)"):format(target.name, seconds), seconds <= 20)
		end
	end
	t.equal("ten walk targets (the Jam Rooms' went with its gate, R-0026)", #layout.walk.targets, 10)
	t.check("the first solo cabinet is within 15 s", measured.Snake <= 15)
	t.check("the racers are further than the plaza's cabinet (they moved off the axis)", measured.Raceway > 4)

	-- Walls, gates and columns ------------------------------------------------------------
	local kinds = { solid = true, glass = true, low = true }
	local seenWall = {}
	for _, wall in layout.walls do
		t.check(wall.name .. " has a unique name", not seenWall[wall.name])
		seenWall[wall.name] = true
		t.check(wall.name .. " has at least two points, a height and a kind", #wall.points >= 2 and wall.h > 0 and kinds[wall.kind] == true)
		for i, p in wall.points do
			t.check(("%s point %d is inside the shell"):format(wall.name, i), VenueLayout.inPolygon(layout.shell, p[1], p[2]))
		end
	end
	for name, g in layout.gates do
		local found = false
		for _, wall in layout.walls do
			for i = 1, #wall.points - 1 do
				local p, q = wall.points[i], wall.points[i + 1]
				local len = dist(p, q)
				local off = math.abs((g.x - p[1]) * (q[2] - p[2]) - (g.z - p[2]) * (q[1] - p[1])) / len
				local along = ((g.x - p[1]) * (q[1] - p[1]) + (g.z - p[2]) * (q[2] - p[2])) / len
				if off <= 1.6 and along - g.width / 2 >= -1e-6 and along + g.width / 2 <= len + 1e-6 then
					found = true
				end
			end
		end
		t.check(("the gate %s is %d wide on a wall that fits it"):format(name, g.width), found)
	end
	t.check(
		"the tunnel lip is 72 wide and the pinch 30",
		layout.gates.Arcade.width == 72 and layout.zones.EntranceTunnel[3][1] - layout.zones.EntranceTunnel[4][1] == 30
	)
	t.check(
		"the gold door is 18 wide on the 45 degree storefront",
		layout.gates.PrizeEast.width == 18 and layout.gates.PrizeEast.x - layout.gates.PrizeEast.z == -24
	)
	-- An aisle crosses a wall only through a gate or an opening.
	local function opening(wall: any, x: number, z: number): boolean
		for _, g in layout.gates do
			if math.abs(x - g.x) <= g.width / 2 + 0.6 and math.abs(z - g.z) <= g.width / 2 + 0.6 then
				return true
			end
		end
		for _, o in wall.openings or {} do
			if math.abs(x - o.x) <= o.width / 2 + 0.6 and math.abs(z - o.z) <= o.width / 2 + 0.6 then
				return true
			end
		end
		return false
	end
	for _, wall in layout.walls do
		if wall.kind ~= "low" or wall.openings then
			for i = 1, #wall.points - 1 do
				local p, q = wall.points[i], wall.points[i + 1]
				local steps = math.ceil(dist(p, q) / 0.5)
				for k = 0, steps do
					local x, z = p[1] + (q[1] - p[1]) * k / steps, p[2] + (q[2] - p[2]) * k / steps
					for _, poly in polys do
						if strictlyInside(poly.corners, x, z) and not opening(wall, x, z) then
							t.check(("%s crosses the %s aisle at %.1f, %.1f with no gate"):format(wall.name, poly.name, x, z), false)
						end
					end
				end
			end
		end
	end
	t.check("no wall blocks an aisle", true)
	for _, c in layout.columns do
		local half = c.size / 2
		local square = { { c.x - half, c.z - half }, { c.x + half, c.z - half }, { c.x + half, c.z + half }, { c.x - half, c.z + half } }
		for _, poly in polys do
			t.check(c.name .. " stands clear of the " .. poly.name .. " aisle", not VenueLayout.convexOverlap(square, poly.corners))
		end
		for _, s in all do
			t.check(c.name .. " stands clear of " .. s.name, not VenueLayout.convexOverlap(square, VenueLayout.slotCorners(layout, s)))
		end
	end
	t.equal("four colonnade columns, two gold pilasters and two tunnel pilasters", #layout.columns, 8)

	-- Arena hooks -------------------------------------------------------------------------
	local arena, hooks = layout.arena, layout.hooks
	local function onPoly(poly, p)
		return VenueLayout.inPolygon(poly, p.x, p.z)
	end
	t.check("the focus is the rotunda's centre", arena.focus.x == 100 and arena.focus.z == -58)
	t.check(
		"the podium anchor is at the mouth's east jamb, facing the plaza",
		hooks.podium.promptAnchor.x == 118 and hooks.podium.promptAnchor.y == 3.2 and hooks.podium.promptAnchor.z == 6 and hooks.podium.yaw == 0
	)
	local podiumBox = { { 116, 4 }, { 120, 4 }, { 120, 8 }, { 116, 8 } }
	for _, poly in polys do
		t.check("the podium stands clear of the " .. poly.name .. " aisle", not VenueLayout.convexOverlap(podiumBox, poly.corners))
	end
	t.check("the podium stays out of the mouth", hooks.podium.promptAnchor.x - 2 > arena.mouth.x1)
	t.equal("two contestant marks on the stage", #hooks.stageMarks, 2)
	for i, mark in hooks.stageMarks do
		t.check(("stage mark %d is on the thrust"):format(i), VenueLayout.inRect(arena.thrust, mark.x, mark.z) and mark.y == arena.stageY)
	end
	local deckFront = -math.huge
	for _, p in arena.stageDeckPoly do
		deckFront = math.max(deckFront, p[2])
	end
	local pitBack = -math.huge
	for _, p in arena.pitPoly do
		pitBack = math.max(pitBack, p[2])
	end
	t.check("the thrust starts at the deck's front edge and ends inside the pit", arena.thrust.z0 == deckFront and arena.thrust.z1 <= pitBack)
	t.check(
		"the thrust's front end is inside the pit and its back corners sit on the wing stairs (VR3: 50 wide for marks 42 apart)",
		VenueLayout.inPolygon(arena.pitPoly, arena.thrust.x0, arena.thrust.z1)
			and VenueLayout.inPolygon(arena.pitPoly, arena.thrust.x1, arena.thrust.z1)
			and VenueLayout.inPolygon(arena.tierSectors.WingWest, arena.thrust.x0 + 0.5, arena.thrust.z0 + 0.5)
			and VenueLayout.inPolygon(arena.tierSectors.WingEast, arena.thrust.x1 - 0.5, arena.thrust.z0 + 0.5)
	)
	t.check("the thrust stays inside the stage deck's width", arena.thrust.x0 >= arena.stageDeck.x0 and arena.thrust.x1 <= arena.stageDeck.x1)
	-- Contestants stand 3 times as far apart as before the widening (marks 14 apart, pad marks 6 apart).
	t.equal("the stage marks are 42 apart", hooks.stageMarks[2].x - hooks.stageMarks[1].x, 3 * 14)
	t.equal("and level", hooks.stageMarks[2].z, hooks.stageMarks[1].z)
	t.check(
		"each stage mark is 4 or more from the thrust's side edges",
		hooks.stageMarks[1].x - arena.thrust.x0 >= 4 and arena.thrust.x1 - hooks.stageMarks[2].x >= 4
	)
	t.check("and centred on the stage", hooks.stageMarks[1].x + hooks.stageMarks[2].x == 2 * arena.focus.x)
	t.check("the stage marks are 8 or more from the thrust's front end", arena.thrust.z1 - hooks.stageMarks[1].z >= 8)
	t.equal("the pad marks are 18 apart", hooks.challengePad.marks[2].x - hooks.challengePad.marks[1].x, 3 * 6)
	t.check(
		"the main screen is 44 x 24 and faces the plaza",
		hooks.screen.width == 44 and hooks.screen.height == 24 and hooks.screen.yaw == 0 and hooks.screen.center.y == 34
	)
	local mirrors = {}
	for _, m in hooks.screenMirrors do
		mirrors[m.name] = m
	end
	t.check(
		"the scoreboard is a 4-face 24 x 14 mirror at (100, 53, -58)",
		mirrors.Scoreboard ~= nil
			and mirrors.Scoreboard.faces == 4
			and mirrors.Scoreboard.width == 24
			and mirrors.Scoreboard.center.x == 100
			and mirrors.Scoreboard.center.y == 53
			and mirrors.Scoreboard.center.z == -58
	)
	t.check(
		"the ribbons hang on the balcony's inner faces, 40 wide",
		mirrors.RibbonWest.center.x == 52 and mirrors.RibbonEast.center.x == 148 and mirrors.RibbonSouth.center.z == -10 and mirrors.RibbonSouth.width == 40
	)
	local pad = hooks.challengePad
	t.check(
		"the challenge pad is in the pit with a 22-wide ring (VR3: room for marks 18 apart)",
		pad.ringDiameter == 22 and onPoly(arena.pitPoly, pad.center) and pad.center.y == arena.pitY
	)
	t.equal("the pad has two contestant marks", #pad.marks, 2)
	for i, mark in pad.marks do
		t.check(("pad mark %d is inside the ring"):format(i), math.sqrt((mark.x - pad.center.x) ^ 2 + (mark.z - pad.center.z) ^ 2) < pad.ringDiameter / 2)
	end
	t.check("the pad is clear of the thrust", pad.center.z - pad.ringDiameter / 2 - arena.thrust.z1 >= 12)
	t.check("the pad sits on the route through the mouth", pad.center.x >= arena.mouth.x0 and pad.center.x <= arena.mouth.x1)
	t.check("the mouth is x 86 to 114", arena.mouth.x0 == 86 and arena.mouth.x1 == 114)

	t.check(
		"the rim, the pit and the deck are simple polygons",
		VenueLayout.isSimple(arena.rimPoly) and VenueLayout.isSimple(arena.pitPoly) and VenueLayout.isSimple(arena.stageDeckPoly)
	)
	t.check(
		"the rim is an octagon with apothem 56 round the focus",
		#arena.rimPoly == 8 and arena.rim.x0 == 44 and arena.rim.x1 == 156 and arena.rim.z0 == -114 and arena.rim.z1 == -2
	)
	t.check("the pit is an octagon with apothem 32", #arena.pitPoly == 8 and arena.pit.x1 - arena.pit.x0 == 64 and arena.pit.z1 - arena.pit.z0 == 64)
	for i, p in arena.rimPoly do
		t.check(("rim corner %d is inside the MogArena polygon"):format(i), VenueLayout.inPolygon(layout.zones.MogArena, p[1], p[2]))
	end
	for i, p in arena.pitPoly do
		t.check(("pit corner %d is inside the rim"):format(i), VenueLayout.inPolygon(arena.rimPoly, p[1], p[2]))
	end
	-- Rim apothem 56 plus 12 (ramps and rail) clears the loop's inner edge at apothem 68.
	local loopApothem = loop.points[1][2] - -58 -- the south flat's distance from the focus
	t.check("the rim plus 12 clears the loop's inner edge", 56 + 12 <= loopApothem - loop.width / 2)
	t.check("the compat rects are the polygons' boxes", arena.rim.x0 == VenueLayout.polygonBox(arena.rimPoly).x0 and arena.stageDeck.z1 == deckFront)

	t.equal("36 crowd spots", #hooks.crowdSpots, 36)
	local bySide = { West = 0, East = 0, South = 0 }
	local seenSpot = {}
	local mouthRamp = { x0 = arena.mouth.x0, x1 = arena.mouth.x1, z0 = arena.mouth.z - arena.mouth.rampRun, z1 = arena.mouth.z }
	for n, spot in hooks.crowdSpots do
		t.equal("crowd spot " .. n .. " is numbered", spot.name, ("CrowdSpot_%02d"):format(n))
		t.check(spot.name .. " has a side", bySide[spot.side] ~= nil)
		bySide[spot.side] += 1
		t.check(spot.name .. " has tier 1 to 3", spot.tier >= 1 and spot.tier <= 3)
		local rise = arena.tierRise * (arena.tierCount - spot.tier)
		t.check(spot.name .. " stands at its tier's height", math.abs(spot.y - (arena.rimY - rise)) < 0.01)
		t.check(spot.name .. " is inside the rim", VenueLayout.inPolygon(arena.rimPoly, spot.x, spot.z))
		t.check(spot.name .. " is outside the pit", not VenueLayout.inPolygon(arena.pitPoly, spot.x, spot.z))
		t.check(spot.name .. " is outside the mouth ramp", not VenueLayout.inRect(mouthRamp, spot.x, spot.z))
		local key = spot.x .. "," .. spot.z
		t.check(spot.name .. " is not a duplicate", not seenSpot[key])
		seenSpot[key] = true
	end
	t.check("12 spots on each side", bySide.West == 12 and bySide.East == 12 and bySide.South == 12)
	t.check(
		"the first spots are where the layout document puts them",
		hooks.crowdSpots[1].x == 64
			and hooks.crowdSpots[1].z == -70
			and math.abs(hooks.crowdSpots[25].x - 69.172) < 0.001
			and math.abs(hooks.crowdSpots[25].z + 37.172) < 0.001
	)

	local cameras = {}
	for _, c in hooks.cameraSpots do
		cameras[c.name] = c
		t.check(c.name .. " camera aims somewhere else", c.from.x ~= c.look.x or c.from.y ~= c.look.y or c.from.z ~= c.look.z)
	end
	for _, name in { "Wide", "StageFront", "PadSide", "Reverse", "Crane", "BalconyWest", "BalconyEast", "AisleSouth", "Shoulder1", "Shoulder2", "Overhead" } do
		t.check("CameraSpot_" .. name .. " exists", cameras[name] ~= nil)
	end
	t.check(
		"Wide is the bridge centre at (100, 22, -6)",
		cameras.Wide.from.x == 100
			and cameras.Wide.from.y == 22
			and cameras.Wide.from.z == -6
			and VenueLayout.inRect(arena.bridge, cameras.Wide.from.x, cameras.Wide.from.z)
	)
	t.check("Crane is over the pit at y 30", cameras.Crane.from.y == 30 and onPoly(arena.pitPoly, cameras.Crane.from))
	t.check(
		"the balcony cameras sit on the inner faces",
		cameras.BalconyWest.from.x == 48 and cameras.BalconyEast.from.x == 152 and cameras.BalconyWest.look.z == -74
	)
	t.equal(
		"the original four camera names are kept, not proposed",
		(cameras.Wide.proposed or cameras.StageFront.proposed or cameras.PadSide.proposed or cameras.Reverse.proposed) and 1 or 0,
		0
	)
	t.equal("the walk-on tunnel has a start, a dip under the loop and an exit", #hooks.tunnel, 3)
	t.check("the tunnel starts in Backstage and dips to -3 under the north loop", onPoly(layout.zones.Backstage, hooks.tunnel[1]) and hooks.tunnel[2].y == -3)
	t.check("the tunnel ends on the stage deck", onPoly(arena.stageDeckPoly, hooks.tunnel[3]))
	t.equal("two next-up marks", #hooks.nextUpMarks, 2)
	for i, mark in hooks.nextUpMarks do
		t.check(("next-up mark %d is on the stage deck"):format(i), onPoly(arena.stageDeckPoly, mark))
	end
	t.equal("eight dome columns", #arena.columns, 8)
	for _, c in arena.columns do
		t.check(c.name .. " is inside the MogArena polygon", VenueLayout.inPolygon(layout.zones.MogArena, c.x, c.z))
		for i, mark in hooks.stageMarks do
			t.check(("%s is more than 8 from stage mark %d"):format(c.name, i), dist({ c.x, c.z }, { mark.x, mark.z }) > arena.markClearRadius)
		end
		for i, mark in pad.marks do
			t.check(("%s is more than 8 from pad mark %d"):format(c.name, i), dist({ c.x, c.z }, { mark.x, mark.z }) > arena.markClearRadius)
		end
	end
	t.check("the dome ring is at apothem 54, y 56 to 72", arena.dome.ringApothem == 54 and arena.dome.y0 == 56 and arena.dome.y1 == 72)
	-- The balcony and its ramps.
	t.check("the balcony horseshoe is a simple polygon of 12 points", #arena.balcony == 12 and VenueLayout.isSimple(arena.balcony))
	t.check("the balcony is 16 up and open over the stage side", arena.balconyY == 16 and not VenueLayout.inPolygon(arena.balcony, 100, -100))
	t.check("the bridge is the balcony's south side", arena.bridge.z0 == -10 and arena.bridge.z1 == -1 and VenueLayout.inPolygon(arena.balcony, 100, -5))
	for side, path in { West = arena.balconyRampPaths.West, East = arena.balconyRampPaths.East } do
		t.equal(side .. " ramp starts at the floor", path[1].y, 0)
		t.equal(side .. " ramp ends at the balcony deck", path[#path].y, arena.balconyY)
		for i = 2, #path do
			local run = math.sqrt((path[i].x - path[i - 1].x) ^ 2 + (path[i].z - path[i - 1].z) ^ 2)
			t.check(("%s ramp leg %d is no steeper than 1:4"):format(side, i - 1), (path[i].y - path[i - 1].y) / run <= 0.251) -- the layout document rounds the ramp points to hundredths
		end
	end
	t.equal("two compat ramp rects", #arena.balconyRamps, 2)
	local sectorCount = 0
	for name, sector in arena.tierSectors do
		sectorCount += 1
		t.check("tier sector " .. name .. " is a simple polygon inside the rim", VenueLayout.isSimple(sector))
		for i, p in sector do
			t.check(("tier sector %s corner %d is inside the rim"):format(name, i), VenueLayout.inPolygon(arena.rimPoly, p[1], p[2]))
		end
		for x = 44, 156, 2 do
			for z = -114, -2, 2 do
				if strictlyInside(sector, x, z) and strictlyInside(arena.pitPoly, x, z) then
					t.check(("tier sector %s overlaps the pit at %g, %g"):format(name, x, z), false)
				end
			end
		end
	end
	t.equal("six tier sectors", sectorCount, 6)

	-- Landmarks and focal points ------------------------------------------------------------
	t.check(
		"the joystick and mascot are in the plaza",
		VenueLayout.inPolygon(layout.zones.EntrancePlaza, layout.landmarks.Joystick.x, layout.landmarks.Joystick.z)
			and VenueLayout.inPolygon(layout.zones.EntrancePlaza, layout.landmarks.TicketMascot.x, layout.landmarks.TicketMascot.z)
	)
	t.check("the wheels are in the Prize Hall", VenueLayout.inPolygon(layout.zones.PrizeHall, wheels.x, wheels.z))
	for _, key in { "RetroSign", "PartyGlass", "ChampionsWall", "ArenaScreen" } do
		t.check("the focal point " .. key .. " exists", layout.focalPoints[key] ~= nil)
	end
	for _, key in { "Joystick", "TicketMascot", "PrizeWheels", "CRTCluster", "RacewayGantry", "DomeRing", "SkyTower" } do
		t.check("the landmark " .. key .. " exists", layout.landmarks[key] ~= nil)
	end
	for _, key in { "Joystick", "TicketMascot" } do
		local l = layout.landmarks[key]
		for _, poly in polys do
			t.check(key .. " stands clear of the " .. poly.name .. " aisle", not VenueLayout.insideShape(poly.corners, l.x, l.z))
		end
	end

	-- Zone grades -----------------------------------------------------------------------
	t.equal("the plaza is graded dark", VenueLayout.gradeAt(layout, 100, 60), "dark")
	t.equal("the tunnel is graded magenta", VenueLayout.gradeAt(layout, 100, 120), "magenta")
	t.equal("the Raceway is graded racing blue", VenueLayout.gradeAt(layout, 150, 100), "racingBlue")
	t.equal("the Prize Hall is graded dark-warm (Daniel 2026-11-02)", VenueLayout.gradeAt(layout, 0, 90), "darkWarm")
	t.equal("the café is graded warm", VenueLayout.gradeAt(layout, -185, 80), "warm")
	t.equal("the lobby is graded neutral", VenueLayout.gradeAt(layout, 0, 160), "neutral")
	t.equal("the arena is graded for its key spots", VenueLayout.gradeAt(layout, 100, -50), "keySpots")
	t.equal("the Video Alley is graded black light", VenueLayout.gradeAt(layout, 225, -20), "blackLight")
	t.equal("a point outside the shell's cut corner is neutral", VenueLayout.gradeAt(layout, -238, -198), "neutral")

	-- The dark look with the redesign's polygons --------------------------------------------
	local savedBounds, savedExclude, savedRooms = Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude, Config.ArcadeLook.Rooms
	local rooms = {}
	for name, shape in layout.arcadeRooms do
		local tint = Config.ArcadeLook.RoomTints[name]
		rooms[name] = { Shape = shape, Ambient = tint.Ambient, OutdoorAmbient = tint.OutdoorAmbient, Brightness = tint.Brightness }
	end
	Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude, Config.ArcadeLook.Rooms = layout.arcadeBounds, layout.arcadeExclude, rooms
	t.check("the plaza is dark", ArcadeLook.inside(false, 100, 60))
	t.check("the tunnel is dark (the Prize Hall's box would have caught it)", ArcadeLook.inside(false, 100, 120))
	t.check("the plaza beside the storefront is dark, and so is the hall behind it", ArcadeLook.inside(false, 80, 90) and ArcadeLook.inside(false, 60, 100))
	-- Daniel, 2026-11-02: the Prize Hall is dimmed to match the arcade. It is inside the look, in a room tint of its own.
	t.check("the Prize Hall is dark, like the Arcade", ArcadeLook.inside(false, 0, 70) and ArcadeLook.inside(true, 0, 70))
	t.equal("the Prize Hall wears the PrizeHall room tint", ArcadeLook.room(nil, 0, 70), "PrizeHall")
	t.equal("the plaza wears the plain Arcade tint", ArcadeLook.room(nil, 100, 60), nil)
	t.equal("the Video Alley wears its own black-light tint (VR8)", ArcadeLook.room(nil, 225, -20), "VideoAlley")
	t.equal("the photo corner wears the plain Arcade look (dimmed with the Prize Hall, no tint of its own)", ArcadeLook.room(nil, 215, 90), nil)
	-- VR8: the west wing and the cafe grade themselves too, although they sit outside the Arcade's box
	local inLounge, loungeRoom = ArcadeLook.state(false, nil, -100, -40)
	t.check("the west annex is a tinted room of its own (the Sports Court's tint, R-0026)", inLounge and loungeRoom == "WestAnnex")
	local inSealed, sealedRoom = ArcadeLook.state(false, nil, -170, -28)
	t.check("the sealed old lounge (grade none) keeps the venue's lighting", not inSealed and sealedRoom == nil)
	local inTower, towerRoom = ArcadeLook.state(false, nil, -78, -150)
	t.check("the Sky Climb is a tinted room of its own", inTower and towerRoom == "SkyClimb")
	local inCafe, cafeRoom = ArcadeLook.state(false, nil, -185, 80)
	t.check("the cafe is a tinted room of its own", inCafe and cafeRoom == "BoardCafe")
	local inLobby, lobbyRoom = ArcadeLook.state(false, nil, 100, 160)
	t.check("the lobby keeps the venue's own bright lighting", not inLobby and lobbyRoom == nil)
	local inBack, backRoom = ArcadeLook.state(false, nil, -135, -160)
	t.check("the Back Hall (grade none) keeps the venue's lighting", not inBack and backRoom == nil)
	t.check(
		"the whole hall is inside the dark look (no gap where it would go bright)",
		ArcadeLook.inside(false, 12, 125) and ArcadeLook.inside(false, -30, 60) and ArcadeLook.inside(false, 55, 100)
	)
	t.check("outside the gold door is dark and plain", ArcadeLook.inside(false, 76, 94) and ArcadeLook.room(nil, 76, 94) == nil)
	t.equal("a step inside the gold door goes to the room tint", ArcadeLook.room(nil, 64, 94), "PrizeHall")
	t.equal("just inside the gold door stays plain while coming from the plaza", ArcadeLook.room(nil, 68, 94), nil)
	t.equal("and once in the room the tint holds up to its edge", ArcadeLook.room("PrizeHall", 68, 94), "PrizeHall")
	t.check("the lobby is outside", not ArcadeLook.inside(false, 100, 160))
	t.check("the Show Lounge is outside", not ArcadeLook.inside(false, -100, -40))
	Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude, Config.ArcadeLook.Rooms = savedBounds, savedExclude, savedRooms

	-- Sightlines (section 12) -----------------------------------------------------------
	local sl2 = layout.sightline
	local screen = hooks.screen.center
	local slope = (screen.y - sl2.eye) / (layout.spawn.z - screen.z)
	local function eyeAt(z: number): number
		return sl2.eye + (layout.spawn.z - z) * slope
	end
	t.check("the spawn-to-screen line clears the tunnel lip", eyeAt(sl2.lipZ) < sl2.lipY)
	t.check("the line clears the pinch", eyeAt(sl2.pinchZ) < sl2.pinchY)
	t.check("the line clears the south loop's soffit", eyeAt(sl2.soffitZ0) < sl2.soffitY and eyeAt(sl2.soffitZ1) < sl2.soffitY)
	t.check("the line clears the bridge rail", eyeAt(sl2.bridgeZ0) > sl2.railTop and eyeAt(sl2.bridgeZ1) > sl2.railTop)
	local topSlope = (46 - sl2.eye) / (layout.spawn.z - screen.z)
	t.check("the screen's top edge clears the pinch too", sl2.eye + (layout.spawn.z - sl2.pinchZ) * topSlope < sl2.pinchY)
	local joy = layout.landmarks.Joystick
	local joyAt = layout.spawn.x + (joy.x - layout.spawn.x) * (layout.spawn.z - sl2.pinchZ) / (layout.spawn.z - joy.z)
	t.check("the joystick peeks through the pinch's right side", joyAt > 100 and joyAt < layout.zones.EntranceTunnel[3][1] - 0.0 and joyAt <= 115)
	-- From the tunnel mouth to the racers, the line passes the colonnade at least 9.5 from a column.
	for _, name in { "MountainRacers_1", "MountainRacers_2" } do
		local s = byName[name]
		local from, to = { 100, 109 }, { s.cf.x, s.cf.z }
		local d = { to[1] - from[1], to[2] - from[2] }
		-- the colonnade line u = x + z = 236
		local tt = (236 - (from[1] + from[2])) / (d[1] + d[2])
		local hit = { from[1] + d[1] * tt, from[2] + d[2] * tt }
		local nearest = math.huge
		for _, c in layout.columns do
			if c.name:sub(1, 7) == "Raceway" then
				nearest = math.min(nearest, dist(hit, { c.x, c.z }))
			end
		end
		t.check(("the line to %s passes the colonnade %.1f from a column"):format(name, nearest), nearest >= 9.5)
	end

	-- The Party Room's ball pit (card ball-pit, D1; the geometry, wading and build are ballpit.spec's) ------------------------
	do
		local pit = layout.ballPit
		t.check("the redesign layout holds the ball pit entry", pit ~= nil and pit.x == 200 and pit.z == -146 and pit.size == 12 and pit.zone == "PartyRoom")
		t.check("the old layout has no ball pit", current.ballPit == nil)
		t.equal("the pit adds no walk time target (the ten stay; its four targets are the contract audit's)", #layout.walk.targets, 10)
		t.equal("four ball pit walk targets", #pit.walkTargets, 4)
		local room = layout.zones.PartyRoom
		for _, target in pit.walkTargets do
			t.check(target.name .. " is inside the Party Room", VenueLayout.inPolygon(room, target.at[1], target.at[2]))
			-- one stud's lane clear of the pit's kerb, on the side it names
			local dx, dz = math.abs(target.at[1] - pit.x), math.abs(target.at[2] - pit.z)
			t.check(target.name .. " is 3 to 4.5 studs outside the kerb", math.max(dx, dz) - pit.size / 2 >= 3 and math.max(dx, dz) - pit.size / 2 <= 4.5)
		end
		-- the PartyWalk's end target stays clear of the pit's nearest corner by more than the target radius (4)
		t.check(
			"the Party Room aisle end (190, -158) stays clear of the pit corner",
			dist({ 190, -158 }, { pit.x - pit.size / 2, pit.z - pit.size / 2 }) > 4 + 3
		)
		t.check(
			"the pit is clear of every other zone's polygon",
			not VenueLayout.inPolygon(layout.zones.Backstage, pit.x, pit.z) and not VenueLayout.inPolygon(layout.zones.VideoAlley, pit.x, pit.z)
		)
	end

	-- The west annex (R-0026, remove-west-wing-annex): the Show Lounge's east half becomes a small arcade annex ----------------------
	do
		local annex = layout.zones.WestAnnex
		-- AC1: the zone, its ceiling, the sealed west part, the new wall and the gates
		t.deepEqual("AC1 WestAnnex is the old lounge's east half", annex, { { -128, 6 }, { -64, 6 }, { -40, 30 }, { -40, -90 }, { -128, -90 } })
		t.equal("AC1 WestAnnex has a ceiling of 34", layout.ceilingY.WestAnnex, 34)
		local lounge = VenueLayout.polygonBox(layout.zones.ShowLounge)
		t.check("AC1 ShowLounge (the sealed west part) is x -240 to -128", lounge.x0 == -240 and lounge.x1 == -128)
		t.deepEqual("AC1 JamRooms keeps its polygon", layout.zones.JamRooms, { { -210, -200 }, { -150, -200 }, { -150, -90 }, { -240, -90 }, { -240, -170 } })
		t.check("AC1 ShowLounge and JamRooms have no gate", layout.gates.ShowLounge == nil and layout.gates.JamRooms == nil)
		local oldJamGate = false
		for _, g in layout.gates do
			if math.abs(g.x + 170) < 1 and math.abs(g.z + 90) < 1 then
				oldJamGate = true
			end
		end
		t.check("AC1 no gate stands at the old Jam gate (-170, -90)", not oldJamGate)
		local gate = layout.gates.WestAnnex
		t.check("AC1 the Food Court gate (-96, 6) is the annex's, 24 wide", gate ~= nil and gate.x == -96 and gate.z == 6 and gate.width == 24)
		local wallByName = {}
		for _, w in layout.walls do
			wallByName[w.name] = w
		end
		local aw = wallByName.AnnexWest
		t.check(
			"AC1 the solid wall AnnexWest (h 34) runs (-128, 6) to (-128, -90)",
			aw ~= nil
				and aw.kind == "solid"
				and aw.h == 34
				and aw.points[1][1] == -128
				and aw.points[1][2] == 6
				and aw.points[2][1] == -128
				and aw.points[2][2] == -90
		)
		t.equal("the layout is version 3", layout.version, 3)
		t.check(
			"the annex has a grade (cyan, the Sports Court's) and the sealed zones none",
			VenueLayout.gradeAt(layout, -60, -30) == "cyan"
				and VenueLayout.gradeAt(layout, -180, -28) == "none"
				and VenueLayout.gradeAt(layout, -190, -140) == "none"
		)

		-- AC2: the two lanes are clear, wide enough and connected; the walkers' graph reaches both ends from the Food Court gate
		local spine, doorB
		for _, a in layout.aisles do
			if a.name == "AnnexSpine" then
				spine = a
			elseif a.name == "AnnexDoorB" then
				doorB = a
			end
		end
		t.check(
			"AC2 the spine is 24 wide from the Food Court gate (-96, 6) north",
			spine ~= nil and spine.width >= 24 and spine.points[1][1] == -96 and spine.points[1][2] == 6
		)
		t.check(
			"AC2 the spine's floor reaches the Sky door's wall (z -90: its end plus the half-width cap)",
			spine ~= nil and spine.points[2][1] == -96 and spine.points[2][2] - spine.width / 2 == -90
		)
		t.check(
			"AC2 the DoorB lane is 12 wide from DoorB (-40, -58) to the spine",
			doorB ~= nil and doorB.width >= 12 and doorB.points[1][1] == -40 and doorB.points[1][2] == -58 and doorB.points[2][1] == -96
		)
		local fromGate = RegularRules.reachable(graph, nodeIndex({ -96, 6 }) or 0)
		t.check("AC2 a walker from the Food Court gate reaches DoorB (-40, -58)", fromGate[nodeIndex({ -40, -58 }) or 0] ~= nil)
		t.check("AC2 ...and the Sky door's side (-96, -78)", fromGate[nodeIndex({ -96, -78 }) or 0] ~= nil)
		local fromDoorB = RegularRules.reachable(graph, nodeIndex({ -40, -58 }) or 0)
		t.check(
			"AC2 from DoorB a walker reaches the Sky door's side and the Food Court gate",
			fromDoorB[nodeIndex({ -96, -78 }) or 0] ~= nil and fromDoorB[nodeIndex({ -96, 6 }) or 0] ~= nil
		)
		local skyOpening = wallByName.LoungeSkyWall and wallByName.LoungeSkyWall.openings and wallByName.LoungeSkyWall.openings[1]
		t.check(
			"AC2 the Sky door's opening (x -95, 16 wide) is in the wall the spine ends at",
			skyOpening ~= nil and skyOpening.x == -95 and skyOpening.z == -90 and skyOpening.width == 16
		)
		-- no station or reserved slot enters either lane
		local laneCount = 0
		for _, poly in polys do
			if poly.aisle == "AnnexSpine" or poly.aisle == "AnnexDoorB" then
				laneCount += 1
				for _, list in { layout.stations, layout.reserved } do
					for _, s in list do
						t.check(("AC2 %s stands clear of the %s lane"):format(s.name, poly.name), not VenueLayout.slotOverlapsPolygon(layout, s, poly.corners))
					end
				end
			end
		end
		t.equal("AC2 two lane polygons", laneCount, 2)

		-- The walks above can also pass through the arcade (DoorB and the Sky door's side are reachable from the Food Court by other aisles; R-0026
		-- review of W1, card 8ca707). So walk again with every link that leaves the annex box cut: the two lanes alone must join the gate, DoorB and
		-- the Sky door's side, and a layout without the two lanes must not.
		local function annexOnlyReaches(from: { number }, targets: { { number } }, withLanes: boolean): boolean
			local copy = table.clone(layout)
			if not withLanes then
				copy.aisles = {}
				for _, a in layout.aisles do
					if a.name ~= "AnnexSpine" and a.name ~= "AnnexDoorB" then
						table.insert(copy.aisles, a)
					end
				end
			end
			local ns = VenueLayout.aisleNodes(copy, LINK)
			local ps = VenueLayout.aislePolygons(copy)
			local function inBox(p: any): boolean
				return p[1] >= -128 and p[1] <= -40 and p[2] >= -92 and p[2] <= 8
			end
			local g = RegularRules.buildGraph(ns, LINK, function(i, j)
				local a, c = ns[i], ns[j]
				if not (inBox(a) and inBox(c)) then
					return false
				end
				local steps = math.max(1, math.ceil(dist(a, c) / 2))
				for s = 0, steps do
					local x, z = a[1] + (c[1] - a[1]) * s / steps, a[2] + (c[2] - a[2]) * s / steps
					local on = false
					for _, poly in ps do
						if VenueLayout.inPolygon(poly.corners, x, z) then
							on = true
							break
						end
					end
					if not on then
						return false
					end
				end
				return true
			end)
			local function indexOf(p: any): number?
				for i, n in ns do
					if math.abs(n[1] - p[1]) < 0.01 and math.abs(n[2] - p[2]) < 0.01 then
						return i
					end
				end
				return nil
			end
			local start = indexOf(from)
			if not start then
				return false
			end
			local seen = RegularRules.reachable(g, start)
			for _, target in targets do
				local k = indexOf(target)
				if not k or seen[k] == nil then
					return false
				end
			end
			return true
		end
		t.check("AC2 inside the annex alone the gate reaches DoorB and the Sky door's side", annexOnlyReaches({ -96, 6 }, { { -40, -58 }, { -96, -78 } }, true))
		t.check(
			"AC2 ...and without the two lanes it does not (so the walk checks above need the lanes)",
			not annexOnlyReaches({ -96, 6 }, { { -40, -58 }, { -96, -78 } }, false)
		)

		-- AC3: the old lounge's west part and the Jam Rooms are sealed: every edge of them is a solid wall, and no gate or opening is on one
		local function wallNear(x: number, z: number): any
			for _, w in layout.walls do
				for i = 1, #w.points - 1 do
					if VenueLayout.distanceToBoundary({ w.points[i], w.points[i + 1] }, x, z) <= 0.6 then
						return w
					end
				end
			end
			return nil
		end
		for _, name in { "ShowLounge", "JamRooms" } do
			local poly = layout.zones[name]
			for i = 1, #poly do
				local p, q = poly[i], poly[i % #poly + 1]
				local steps = math.ceil(dist(p, q) / 2)
				for k = 0, steps do
					local x, z = p[1] + (q[1] - p[1]) * k / steps, p[2] + (q[2] - p[2]) * k / steps
					local w = wallNear(x, z)
					t.check(("AC3 %s's edge at %.0f, %.0f is a solid wall"):format(name, x, z), w ~= nil and w.kind == "solid")
					local opened = false
					for _, g in layout.gates do
						opened = opened or (math.abs(x - g.x) <= g.width / 2 and math.abs(z - g.z) <= g.width / 2)
					end
					for _, wall in layout.walls do
						for _, o in wall.openings or {} do
							-- the Sky door (x -95) is east of the sealed part: it is the annex's
							opened = opened or (x < -128 + 0.5 and math.abs(x - o.x) <= o.width / 2 and math.abs(z - o.z) <= o.width / 2)
						end
					end
					t.check(("AC3 no gate or opening on %s's edge at %.0f, %.0f"):format(name, x, z), not opened)
				end
			end
		end
		for _, probe in { { -170, -28 }, { -222, -28 }, { -195, -140 } } do
			t.check(("AC3 the probe %g, %g is not on an aisle"):format(probe[1], probe[2]), not walkable(probe[1], probe[2]))
			t.check(
				("AC3 the probe %g, %g is inside a sealed zone"):format(probe[1], probe[2]),
				VenueLayout.inPolygon(layout.zones.ShowLounge, probe[1], probe[2]) or VenueLayout.inPolygon(layout.zones.JamRooms, probe[1], probe[2])
			)
		end

		-- AC4 and AC5: the five stations, in the annex, in the Sports Court's step and clear of the lanes
		local byGame = { BasketToss = {}, SpellVolley = {} }
		for _, s in layout.stations do
			if s.zone == "WestAnnex" then
				table.insert(byGame[s.gameType], s)
			end
		end
		t.equal("AC4 three Basket Toss lanes are in the annex", #byGame.BasketToss, 3)
		t.equal("AC4 two Bagel Tennis tables (SpellVolley) are in the annex", #byGame.SpellVolley, 2)
		for n = 4, 6 do
			t.check(("AC4 BasketToss_%d is an annex station"):format(n), byName["BasketToss_" .. n] ~= nil and byName["BasketToss_" .. n].zone == "WestAnnex")
		end
		for n = 4, 5 do
			t.check(
				("AC4 SpellVolley_%d is an annex station"):format(n),
				byName["SpellVolley_" .. n] ~= nil and byName["SpellVolley_" .. n].zone == "WestAnnex"
			)
		end
		t.check(
			"AC5 Basket Toss lanes step 10.4 in z",
			math.abs(byGame.BasketToss[2].cf.z - byGame.BasketToss[1].cf.z - 10.4) < 0.01
				and math.abs(byGame.BasketToss[3].cf.z - byGame.BasketToss[2].cf.z - 10.4) < 0.01
		)
		t.check("AC5 Bagel Tennis tables step 12.7 or more", byGame.SpellVolley[2].cf.z - byGame.SpellVolley[1].cf.z >= 12.7 - 0.01)
		for _, s in layout.stations do
			if s.zone == "WestAnnex" then
				local seat = VenueLayout.seatPoint(layout, s)
				t.check(s.name .. " seat is inside the annex", VenueLayout.insideShape(annex, seat[1], seat[2], 1))
				t.check(s.name .. " seat is not in a lane", not walkable(seat[1], seat[2]))
			end
		end
		for gname, g in layout.gates do
			t.check(("AC5 gate %s is at least 8 wide"):format(gname), g.width >= 8)
		end
	end
end
