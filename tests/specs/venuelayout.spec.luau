-- The venue layout as data (VR0): the redesign's zones, loop and aisles, station
-- and reserved slots, arena hooks, grades and walk times hold together, and
-- TODAY's live venue still reads exactly the values it always did.

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local ArcadeLook = t.load("src/shared/ArcadeLook.luau")
	local Config = t.load("src/shared/Config.luau")

	local current = VenueLayout.get("current")
	local layout = VenueLayout.get("redesign")
	local LINK = Config.Regulars.LinkDistance

	-- The live venue is unchanged -------------------------------------------------------
	t.equal("the live venue still uses the current layout", Config.Venue.Layout, "current")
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
	t.equal("the regulars keep their 24 aisle corners", #Config.Regulars.Aisles, #liveAisles)
	local sameAisles = #Config.Regulars.Aisles == #liveAisles
	for i, node in liveAisles do
		local got = Config.Regulars.Aisles[i]
		sameAisles = sameAisles and got ~= nil and got[1] == node[1] and got[2] == node[2]
	end
	t.check("every live aisle corner is where it was", sameAisles)
	local b = Config.ArcadeLook.Bounds
	t.check("the live dark-look bounds are unchanged", b.x0 == 60 and b.x1 == 200 and b.z0 == -160 and b.z1 == 100)
	t.equal("the live look has no bright rooms cut out", #Config.ArcadeLook.Exclude, 0)
	t.equal("the live layout is version 1", current.version, 1)

	-- The version check -----------------------------------------------------------------
	t.equal("a venue with no LayoutVersion is the old layout", VenueLayout.versionStatus(nil, 1), "ok")
	t.equal("a matching version is fine", VenueLayout.versionStatus(2, 2), "ok")
	t.equal("an old venue under newer code warns", VenueLayout.versionStatus(nil, 2), "older")
	t.equal("a newer venue under older code warns", VenueLayout.versionStatus(2, 1), "newer")
	t.equal("a junk version counts as 1", VenueLayout.versionStatus("two", 1), "ok")

	-- Geometry helpers ------------------------------------------------------------------
	local probe = { footprints = { X = { w = 4, back = 1, front = 3 } } }
	local slot = { gameType = "X", cf = { x = 0, y = 0, z = 0, yaw = 0 } }
	t.check("a slot overlaps a rectangle across it", VenueLayout.slotOverlapsRect(probe, slot, { x0 = -1, x1 = 1, z0 = 2, z1 = 5 }))
	t.check("a slot only touching a rectangle does not overlap it", not VenueLayout.slotOverlapsRect(probe, slot, { x0 = 2, x1 = 5, z0 = -1, z1 = 1 }))
	t.check("a slot clear of a rectangle does not overlap it", not VenueLayout.slotOverlapsRect(probe, slot, { x0 = 3, x1 = 6, z0 = -1, z1 = 1 }))
	local east = { gameType = "X", cf = { x = 0, y = 0, z = 0, yaw = 90 } }
	t.check("yaw 90 reaches east in front", VenueLayout.slotOverlapsRect(probe, east, { x0 = 2, x1 = 4, z0 = -1, z1 = 1 }))
	t.check("yaw 90 no longer reaches south", not VenueLayout.slotOverlapsRect(probe, east, { x0 = -1, x1 = 1, z0 = 2, z1 = 5 }))
	local seat = VenueLayout.seatPoint({ footprints = { X = { w = 1, back = 1, front = 3, seat = 2 } } }, east)
	t.check("a seat sits in front along the facing", math.abs(seat[1] - 2) < 1e-6 and math.abs(seat[2]) < 1e-6)
	local made = VenueLayout.toCFrame({ x = 1, y = 2, z = 3, yaw = 0 })
	t.check("CFrame data becomes a CFrame at the same spot", made.X == 1 and made.Y == 2 and made.Z == 3)

	-- Zones -----------------------------------------------------------------------------
	t.equal("the venue is 480 wide", layout.bounds.x1 - layout.bounds.x0, 480)
	t.equal("the venue is 390 deep", layout.bounds.z1 - layout.bounds.z0, 390)
	local arcade = layout.zones.Arcade
	t.equal("the Arcade is 280 wide", arcade.x1 - arcade.x0, 280)
	t.equal("the Arcade is 330 deep", arcade.z1 - arcade.z0, 330)
	local zoneCount = 0
	for name, zone in layout.zones do
		zoneCount += 1
		t.check(name .. " is a real rectangle", zone.x1 > zone.x0 and zone.z1 > zone.z0)
		t.check(
			name .. " is inside the venue",
			zone.x0 >= layout.bounds.x0 and zone.x1 <= layout.bounds.x1 and zone.z0 >= layout.bounds.z0 and zone.z1 <= layout.bounds.z1
		)
	end
	t.equal("every zone of plan 1b is listed", zoneCount, 17)
	for _, name in { "EntrancePlaza", "PrizeHall", "PhotoRest", "SportsCourt", "VideoAlley", "RetroCorner", "PartyRoom", "Backstage", "MogArena" } do
		local z = layout.zones[name]
		t.check(name .. " is inside the Arcade", z.x0 >= arcade.x0 and z.x1 <= arcade.x1 and z.z0 >= arcade.z0 and z.z1 <= arcade.z1)
	end
	t.check("the spawn is in the lobby facing -z", VenueLayout.inRect(layout.zones.Lobby, layout.spawn.x, layout.spawn.z) and layout.spawn.yaw == 0)
	t.check("the arcade bounds and the Config bounds come from the same rectangle", layout.arcadeBounds == layout.zones.Arcade)

	-- The loop and the aisles -------------------------------------------------------------
	local loop
	for _, aisle in layout.aisles do
		if aisle.name == "Loop" then
			loop = aisle
		end
		t.check(aisle.name .. " has a width of 10, 16 or 30", aisle.width == 10 or aisle.width == 16 or aisle.width == 30)
	end
	t.check("the main loop is 16 wide", loop ~= nil and loop.width == 16)
	local centre = { x = {}, z = {} }
	for _, p in loop.points do
		centre.x[p[1]] = true
		centre.z[p[2]] = true
	end
	t.check("the loop runs on x 18 and 182 and z 25 and -130", centre.x[18] and centre.x[182] and centre.z[25] and centre.z[-130])

	local rects = VenueLayout.aisleRects(layout)
	t.check("the aisles make rectangles", #rects >= 12)
	for _, r in rects do
		t.check(
			r.aisle .. " stays inside the venue",
			r.x0 >= layout.bounds.x0 and r.x1 <= layout.bounds.x1 and r.z0 >= layout.bounds.z0 and r.z1 <= layout.bounds.z1
		)
	end

	local nodes, legs = VenueLayout.aisleNodes(layout, LINK)
	t.check("there are aisle nodes", #nodes > 30)
	t.equal("Config.Regulars.Aisles is the same list for the active layout", #Config.Regulars.Aisles, #VenueLayout.aisleNodes(current, LINK))
	for _, leg in legs do
		local a, bNode = nodes[leg[1]], nodes[leg[2]]
		local d = math.sqrt((a[1] - bNode[1]) ^ 2 + (a[2] - bNode[2]) ^ 2)
		t.check(("the leg %d-%d is %d studs or less"):format(leg[1], leg[2], LINK), d <= LINK)
	end
	local longest = 0
	for _, leg in legs do
		local a, bNode = nodes[leg[1]], nodes[leg[2]]
		longest = math.max(longest, math.sqrt((a[1] - bNode[1]) ^ 2 + (a[2] - bNode[2]) ^ 2))
	end
	t.check("a long leg was cut into pieces (the loop's sides are 164 and 155)", longest <= LINK and longest > 30)
	local tight = VenueLayout.aisleNodes(layout, 20)
	t.check("a smaller link distance makes more nodes", #tight > #nodes)

	local function walkable(x: number, z: number): boolean
		for _, r in rects do
			if VenueLayout.inRect(r, x, z) then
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
		local steps = math.max(1, math.ceil(math.sqrt((a[1] - c[1]) ^ 2 + (a[2] - c[2]) ^ 2) / 2))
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
	local isDoor = {}
	for _, door in layout.doors do
		isDoor[door[1] .. "," .. door[2]] = true
	end
	for i, node in nodes do
		local degree = 0
		for _, leg in legs do
			if leg[1] == i or leg[2] == i then
				degree += 1
			end
		end
		t.check(("node %d (%g, %g) is no dead end"):format(i, node[1], node[2]), degree >= 2 or isDoor[node[1] .. "," .. node[2]] == true)
	end
	for _, door in layout.doors do
		local found = false
		for _, node in nodes do
			found = found or (node[1] == door[1] and node[2] == door[2])
		end
		t.check(("the door at %g, %g is an aisle node"):format(door[1], door[2]), found)
	end

	-- Stations and reserved slots ---------------------------------------------------------
	local expected = {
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
	t.equal("all 29 stations are listed", total, 29)
	t.equal("and no others", #layout.stations, 29)
	for gameType in Config.GameNames do
		t.check(gameType .. " has stations in the layout", expected[gameType] ~= nil)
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
		t.check(s.name .. " has a CFrame as data", type(s.cf.x) == "number" and type(s.cf.z) == "number" and type(s.cf.yaw) == "number" and s.cf.y == 0)
		local zone = layout.zones[s.zone]
		t.check(s.name .. " names a real zone", zone ~= nil)
		t.check(s.name .. " fits inside " .. tostring(s.zone), zone ~= nil and VenueLayout.slotInside(layout, s, zone))
	end
	for _, s in all do
		for _, r in rects do
			if VenueLayout.slotOverlapsRect(layout, s, r) then
				t.check(("%s overlaps the %s aisle (%g..%g, %g..%g)"):format(s.name, r.aisle, r.x0, r.x1, r.z0, r.z1), false)
			end
		end
	end
	t.check("no slot overlaps a loop or aisle rectangle", true)
	for i = 1, #all do
		for j = i + 1, #all do
			if VenueLayout.slotsOverlap(layout, all[i], all[j]) then
				t.check(("%s overlaps %s"):format(all[i].name, all[j].name), false)
			end
		end
	end
	t.check("no two slots overlap", true)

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
	for _, s in layout.reserved do
		if s.wave == "claw" then
			t.equal(s.name .. " is in the Prize Hall", s.zone, "PrizeHall")
			local fp = layout.footprints.Claw
			t.check(s.name .. " is an 8 x 8 slot", fp.w == 8 and fp.back + fp.front == 8)
			t.check(s.name .. " sits on the north wall", s.cf.z - fp.back == layout.zones.PrizeHall.z0)
		end
	end

	-- Walk times ------------------------------------------------------------------------
	local function around(points): number
		return VenueLayout.pathLength(points)
	end
	for _, target in layout.walk.targets do
		local path = { { layout.spawn.x, layout.spawn.z } }
		for _, gate in target.via do
			local g = layout.gates[gate]
			t.check(target.name .. " goes through a real gate " .. gate, g ~= nil)
			table.insert(path, { g.x, g.z })
		end
		local length
		if target.gameType then
			length = math.huge
			for _, s in layout.stations do
				if s.gameType == target.gameType then
					local p = table.clone(path)
					table.insert(p, VenueLayout.seatPoint(layout, s))
					length = math.min(length, around(p))
				end
			end
		else
			table.insert(path, target.at)
			length = around(path)
		end
		local seconds = length / Config.Movement.WalkSpeed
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
		t.check(target.name .. " is within 28 s", seconds <= 28)
	end
	t.check(
		"the first solo cabinet is within 15 s",
		(function()
			for _, target in layout.walk.targets do
				if target.name == "Snake" then
					return target.seconds <= 15
				end
			end
			return false
		end)()
	)

	-- Arena hooks -------------------------------------------------------------------------
	local arena, hooks = layout.arena, layout.hooks
	local function onRect(r, p)
		return VenueLayout.inRect(r, p.x, p.z)
	end
	t.check(
		"the podium anchor is at the mouth on the south loop, facing the plaza",
		hooks.podium.promptAnchor.x == 100 and hooks.podium.promptAnchor.z == 12 and hooks.podium.yaw == 0
	)
	t.equal("two contestant marks on the stage", #hooks.stageMarks, 2)
	for i, mark in hooks.stageMarks do
		t.check(("stage mark %d is on the thrust"):format(i), onRect(arena.thrust, mark) and mark.y == arena.stageY)
		t.check(("stage mark %d has room to stand"):format(i), mark.z - arena.thrust.z0 >= 0 and arena.thrust.z1 - mark.z >= 0)
	end
	t.check("the thrust reaches off the deck into the pit", arena.thrust.z0 == arena.stageDeck.z1 and arena.thrust.z1 <= arena.pit.z1)
	t.check(
		"the main screen is 44 x 24 and faces the plaza",
		hooks.screen.width == 44 and hooks.screen.height == 24 and hooks.screen.yaw == 0 and hooks.screen.center.y == 34
	)
	local mirrorNames = {}
	for _, m in hooks.screenMirrors do
		mirrorNames[m.name] = m
	end
	t.check(
		"the scoreboard is a 4-face 24 x 14 mirror at y 46..60",
		mirrorNames.Scoreboard ~= nil and mirrorNames.Scoreboard.faces == 4 and mirrorNames.Scoreboard.width == 24 and mirrorNames.Scoreboard.center.y - 7 == 46
	)
	t.check("there are ribbon mirrors on the balcony", mirrorNames.RibbonWest ~= nil and mirrorNames.RibbonEast ~= nil and mirrorNames.RibbonSouth ~= nil)
	local pad = hooks.challengePad
	t.check("the challenge pad is in the pit with a 14-wide ring", pad.ringDiameter == 14 and onRect(arena.pit, pad.center) and pad.center.y == arena.pitY)
	t.equal("the pad has two contestant marks", #pad.marks, 2)
	for i, mark in pad.marks do
		t.check(("pad mark %d is inside the ring"):format(i), math.sqrt((mark.x - pad.center.x) ^ 2 + (mark.z - pad.center.z) ^ 2) < pad.ringDiameter / 2)
	end
	t.check("the pad sits on the route through the mouth", pad.center.x >= arena.mouth.x0 and pad.center.x <= arena.mouth.x1)

	t.equal("36 crowd spots", #hooks.crowdSpots, 36)
	local bySide = { West = 0, East = 0, South = 0 }
	local seenSpot = {}
	for n, spot in hooks.crowdSpots do
		t.equal("crowd spot " .. n .. " is numbered", spot.name, ("CrowdSpot_%02d"):format(n))
		t.check(spot.name .. " has a side", bySide[spot.side] ~= nil)
		bySide[spot.side] += 1
		t.check(spot.name .. " has tier 1 to 3", spot.tier >= 1 and spot.tier <= 3)
		local rise = arena.tierRise * (arena.tierCount - spot.tier)
		t.check(spot.name .. " stands at its tier's height", math.abs(spot.y - (arena.rimY - rise)) < 0.01)
		t.check(spot.name .. " is on the stands", onRect(arena.rim, spot) and not onRect(arena.pit, spot))
		local key = spot.x .. "," .. spot.z
		t.check(spot.name .. " is not a duplicate", not seenSpot[key])
		seenSpot[key] = true
	end
	t.check("12 spots on each side", bySide.West == 12 and bySide.East == 12 and bySide.South == 12)

	local cameras = {}
	for _, c in hooks.cameraSpots do
		cameras[c.name] = c
		t.check(c.name .. " camera aims somewhere else", c.from.x ~= c.look.x or c.from.y ~= c.look.y or c.from.z ~= c.look.z)
	end
	for _, name in { "Wide", "StageFront", "PadSide", "Reverse", "Crane", "BalconyWest", "BalconyEast", "AisleSouth", "Shoulder1", "Shoulder2", "Overhead" } do
		t.check("CameraSpot_" .. name .. " exists", cameras[name] ~= nil)
	end
	t.check("Wide is the balcony bridge centre at y 22", cameras.Wide.from.y == 22 and onRect(arena.bridge, cameras.Wide.from))
	t.check("Crane is over the pit at y 30", cameras.Crane.from.y == 30 and onRect(arena.pit, cameras.Crane.from))
	t.equal(
		"the original four camera names are kept, not proposed",
		(cameras.Wide.proposed or cameras.StageFront.proposed or cameras.PadSide.proposed or cameras.Reverse.proposed) and 1 or 0,
		0
	)
	t.equal("the walk-on tunnel has a start, a dip under the loop and an exit", #hooks.tunnel, 3)
	t.check("the tunnel ends on the stage deck", onRect(arena.stageDeck, hooks.tunnel[3]))
	t.equal("two next-up marks", #hooks.nextUpMarks, 2)
	for i, mark in hooks.nextUpMarks do
		t.check(("next-up mark %d is on the stage deck"):format(i), onRect(arena.stageDeck, mark))
	end
	t.check(
		"the arena is inside the MogArena zone",
		arena.rim.x0 >= layout.zones.MogArena.x0 and arena.rim.x1 <= layout.zones.MogArena.x1 and arena.rim.z0 >= layout.zones.MogArena.z0
	)
	t.check("the arena clears the loop", arena.rim.x0 > 26 and arena.rim.x1 < 174 and arena.rim.z0 > -122 and arena.rim.z1 < 17)

	-- Zone grades -----------------------------------------------------------------------
	t.equal("the plaza is graded dark", VenueLayout.gradeAt(layout, 100, 100), "dark")
	t.equal("the Prize Hall is graded warm", VenueLayout.gradeAt(layout, 0, 90), "warm")
	t.equal("the café is graded warm", VenueLayout.gradeAt(layout, -185, 80), "warm")
	t.equal("the lobby is graded neutral", VenueLayout.gradeAt(layout, 0, 160), "neutral")
	t.equal("the arena is graded for its key spots", VenueLayout.gradeAt(layout, 100, -50), "keySpots")
	t.equal("a point on no zone is neutral", VenueLayout.gradeAt(layout, -240, 20), "neutral")

	-- The dark look with the redesign's rectangles ----------------------------------------
	local savedBounds, savedExclude = Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude
	Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude = layout.arcadeBounds, layout.arcadeExclude
	t.check("the plaza is dark", ArcadeLook.inside(false, 100, 100))
	t.check("the Prize Hall is bright", not ArcadeLook.inside(false, 0, 90))
	t.check(
		"walking from the plaza into the Prize Hall stays dark until a step inside",
		ArcadeLook.inside(true, 39, 90) and not ArcadeLook.inside(true, 40 - Config.ArcadeLook.Margin - 1, 90)
	)
	t.check("the lobby is outside", not ArcadeLook.inside(false, 100, 160))
	t.check("the Show Lounge is outside", not ArcadeLook.inside(false, -100, -40))
	Config.ArcadeLook.Bounds, Config.ArcadeLook.Exclude = savedBounds, savedExclude
end
