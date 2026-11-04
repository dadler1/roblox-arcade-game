--!nonstrict
-- The Arcade's empty floor, filled (2026-11-03, after Daniel's playtest of the cutover: "huge empty clumps of floor"): where the
-- lounges, the snack stops, the ball walls and the party centrepiece go, as plain data. Pure, like ArcadeDressPlan (which calls
-- `add` at the end of its build): no instances, so Lune can test the budgets, the clear floor and the walk lines.
--
-- A POCKET is a small group of kit meshes round one round rug (the rug is the pocket's single floor treatment: one rounded pad,
-- no plate under it). Each pocket is a recipe (below) put at a wanted spot facing a point; the fitter nudges it (up to
-- `FitRadius` studs) until every piece is inside its room, off the aisles, the stations (with their front clearance), the reserved
-- slots, the columns, the landmarks and the benches and bins, and off every earlier pocket. A pocket that cannot fit is left out
-- and listed in `plan.unplaced` (the spec fails on it), so a layout change cannot bury a prop in a cabinet.
--
-- Props are all ArcadeKit meshes the venue already uses elsewhere (the west wing, the lobby): no new templates, no lights, no
-- SurfaceGuis. Budgets: a piece counts as the template's part count (`Templates`), and `Tris` is what the meshes add to the
-- placed-triangle row (docs/arcade-redesign.md section 5b). Coordinates and yaw as in ArcadeDressPlan (yaw 0 faces +z).

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local VenueLayout = require(script.Parent:FindFirstChild("VenueLayout") or game.ReplicatedStorage.Shared.VenueLayout)

local ArcadeFloorPlan = {}

-- Native size of each template (x across, y tall, z deep, as measured in ServerStorage.ArcadeKit), its part count and its triangles.
ArcadeFloorPlan.Templates = {
	LoungeCouch = { w = 5.2, h = 2.4, d = 2.4, parts = 1, tris = 874 },
	LoungePouf = { w = 1.9, h = 1.4, d = 1.9, parts = 1, tris = 800 },
	CloudPuff = { w = 5.4, h = 2.9, d = 5.0, parts = 1, tris = 1500 },
	BalloonCluster = { w = 3.0, h = 5.3, d = 3.0, parts = 1, tris = 1498 },
	BenchB = { w = 5.0, h = 2.8, d = 1.9, parts = 1, tris = 846 },
	BallRack = { w = 2.4, h = 2.8, d = 2.0, parts = 1, tris = 1500 },
	SpeakerStack = { w = 1.9, h = 3.0, d = 2.0, parts = 1, tris = 804 },
	CrateStack = { w = 4.1, h = 5.0, d = 3.9, parts = 1, tris = 984 },
	WaterFountain = { w = 2.5, h = 3.1, d = 2.5, parts = 1, tris = 1498 },
	PalmPlanter = { w = 5.0, h = 5.0, d = 3.8, parts = 3, tris = 3000 },
	VendingMachine = { w = 5.0, h = 8.0, d = 3.8, parts = 5, tris = 4000 },
	Scoreboard = { w = 6.4, h = 10.0, d = 6.4, parts = 5, tris = 6000 },
}

ArcadeFloorPlan.FitRadius = 9 -- how far a pocket may be nudged from where the plan would like it
ArcadeFloorPlan.Margin = 0.7 -- clear floor round every piece, on top of its own size
ArcadeFloorPlan.WallGap = 0.5 -- a piece's corners stay this far inside the room
ArcadeFloorPlan.RugThickness = 0.1
ArcadeFloorPlan.RugY = 0.15 -- the rug's centre: the rooms' floors top out at 0.1, so the rug is a 0.1 plate on top of them
ArcadeFloorPlan.PartCap = 90 -- the most parts the pockets may add together (the Arcade had 1,845 of 1,900 without the pad insets; the LED dashes gave back 36)
ArcadeFloorPlan.TriCap = 90000 -- and the most triangles they may add to the placed total

-- Recipes: pieces in the pocket's frame (+z is where the pocket faces, +x to its right, in studs).
--   { template, dx, dz, yawOffset, height, collide }   a mesh
--   { "rug", dx, dz, diameter }                        a round rug (a Cylinder part)
-- `ring(n, r, ...)` puts n pieces on a circle of radius r facing the centre.
local function ring(list: { any }, template: string, n: number, r: number, first: number, height: number)
	for i = 0, n - 1 do
		local a = math.rad(first + i * 360 / n)
		table.insert(list, { template, math.sin(a) * r, math.cos(a) * r, math.deg(a) + 180, height, true })
	end
end

local function recipe(name: string): { any }
	local list = {}
	if name == "chatPit" then
		-- two couches facing each other across a rug, a pouf at each end, a balloon cluster in a corner
		table.insert(list, { "rug", 0, 0, 12.4 })
		table.insert(list, { "LoungeCouch", 0, -4.3, 0, 3.1, true })
		table.insert(list, { "LoungeCouch", 0, 4.3, 180, 3.1, true })
		table.insert(list, { "LoungePouf", -5.0, 0, 90, 2.3, true })
		table.insert(list, { "LoungePouf", 5.0, 0, -90, 2.3, true })
		table.insert(list, { "BalloonCluster", 5.4, -5.4, 0, 7.4, false })
	elseif name == "beanRing" then
		-- a cloud puff ringed by four poufs: the kids' corner
		table.insert(list, { "rug", 0, 0, 11 })
		table.insert(list, { "CloudPuff", 0, 0, 0, 3.2, true })
		ring(list, "LoungePouf", 4, 4.7, 45, 2.4)
	elseif name == "snack" then
		-- a vending machine and a water fountain against a wall (the pocket faces away from it)
		table.insert(list, { "VendingMachine", -2.8, 0, 0, 8.6, true })
		table.insert(list, { "WaterFountain", 1.8, 0.3, 0, 3.4, true })
	elseif name == "ballWall" then
		-- three ball racks and a speaker at each end, against a wall
		for i = -1, 1 do
			table.insert(list, { "BallRack", i * 3.4, 0, 0, 3.2, true })
		end
		table.insert(list, { "SpeakerStack", -6.6, 0, 0, 4.6, true })
		table.insert(list, { "SpeakerStack", 6.6, 0, 0, 4.6, true })
	elseif name == "scoreStand" then
		-- a standing scoreboard against a wall, two benches facing it
		table.insert(list, { "Scoreboard", 0, -1.4, 0, 10, true })
		table.insert(list, { "BenchB", -3.6, 5.4, 180, 3.0, false })
		table.insert(list, { "BenchB", 3.6, 5.4, 180, 3.0, false })
	elseif name == "partyHub" then
		-- the Party Room's centrepiece: a big rug, a cloud puff, three poufs and three balloon clusters
		table.insert(list, { "rug", 0, 0, 11.4 })
		table.insert(list, { "CloudPuff", 0, 0, 0, 3.0, true })
		ring(list, "LoungePouf", 3, 4.2, 30, 1.7)
		ring(list, "BalloonCluster", 3, 4.9, 90, 7.0)
	elseif name == "pitCrew" then
		-- the Raceway's pit corner: tyre stacks, a bench and a speaker
		table.insert(list, { "rug", 0, 0, 10.4 })
		table.insert(list, { "CrateStack", -3.2, -1.6, 0, 4.6, true })
		table.insert(list, { "CrateStack", 3.2, -1.6, 0, 4.6, true })
		table.insert(list, { "BenchB", 0, 3.2, 180, 3.0, false })
	elseif name == "planters" then
		table.insert(list, { "PalmPlanter", -3.3, 0, 0, 5.6, true })
		table.insert(list, { "PalmPlanter", 3.3, 0, 0, 5.6, true })
	end
	return list
end

-- Where each pocket would like to stand: { id, recipe, zone, x, z, face = { x, z } or nil, rug = style }.
-- The rug styles are ArcadeDress's: dark tints of the room's own palette.
ArcadeFloorPlan.Pockets = {
	-- Sports Court: the floor south of the lanes' door was a 50 x 90 empty slab.
	{ "SC_ChatA", "chatPit", "SportsCourt", -18, -26, { 10, -26 }, "rugTrim" },
	{ "SC_ChatB", "chatPit", "SportsCourt", -18, 14, { 10, 14 }, "rugTrim" },
	{ "SC_Score", "scoreStand", "SportsCourt", -37, -6, { 0, -6 }, "rugTrim" },
	{ "SC_Balls", "ballWall", "SportsCourt", -37.5, 27, { 0, 27 }, "rugTrim" },
	{ "SC_Snack", "snack", "SportsCourt", -22, 41, { -22, 20 }, "rugTrim" },
	{ "SC_BeanA", "beanRing", "SportsCourt", -3, -38, { -18, -38 }, "rugTrim" },
	{ "SC_BeanB", "beanRing", "SportsCourt", -3, 2, { -18, 2 }, "rugTrim" },
	-- Raceway: the pit corner by the facade and the fan's open middle.
	{ "RW_Pit", "pitCrew", "Raceway", 166, 120, { 166, 90 }, "rugTrim" },
	{ "RW_Chat", "beanRing", "Raceway", 182, 47, { 182, 70 }, "rugTrim" },
	-- Video Alley: the west side of the spine.
	{ "VA_ChatA", "chatPit", "VideoAlley", 200, 25, { 214, 25 }, "rugViolet" },
	{ "VA_Snack", "snack", "VideoAlley", 197, -96, { 214, -96 }, "rugViolet" },
	-- Party Room: the ring of Brick Buddies faces this spot.
	{ "PR_Hub", "partyHub", "PartyRoom", 194, -144, nil, "rugPlum" },
	-- Photo and Rest, Retro Corner, the loop's corners.
	{ "AR_NW", "beanRing", "Arcade", 10, -108, { 30, -90 }, "rugTrim" },
}

local function rotate(yawDeg: number, dx: number, dz: number): (number, number)
	local s, c = math.sin(math.rad(yawDeg)), math.cos(math.rad(yawDeg))
	return dx * c + dz * s, -dx * s + dz * c
end

-- The footprint of one piece at the pocket's anchor (ax, az) turned `yaw`: a polygon.
local function pieceFootprint(piece: any, ax: number, az: number, yaw: number): { any }
	local margin = ArcadeFloorPlan.Margin
	if piece[1] == "rug" then
		local x, z = rotate(yaw, piece[2], piece[3])
		return VenueBlockout.rectPoly(ax + x, az + z, piece[4], piece[4], yaw)
	end
	local t = ArcadeFloorPlan.Templates[piece[1]]
	local scale = piece[5] / t.h
	local x, z = rotate(yaw, piece[2], piece[3])
	return VenueBlockout.rectPoly(ax + x, az + z, t.w * scale + margin * 2, t.d * scale + margin * 2, yaw + piece[4])
end

-- `obstacles` are polygons already on the floor (ArcadeDressPlan.floorObstacles), `taken` the benches' and bins' footprints.
-- Adds to plan.parts (the rugs) and plan.meshes, and records plan.pockets and plan.unplaced. Returns the footprints it used.
function ArcadeFloorPlan.add(plan: any, layout: any, obstacles: { any }, taken: { any }?)
	local polys = VenueBlockout.zonePolygons(layout)
	local used = {}
	local earlier: { any } = taken or {}
	for _, t in earlier do
		table.insert(used, t)
	end
	-- the walls too (a room's inner walls are not in the zone polygon of the room that holds it): each segment, its thickness and a stud
	for _, wall in VenueBlockout.walls(layout) do
		for i = 1, #wall.points - 1 do
			local p, q = wall.points[i], wall.points[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0 then
				table.insert(used, VenueBlockout.rectPoly((p[1] + q[1]) / 2, (p[2] + q[2]) / 2, (wall.thickness or 1) + 1, len, math.deg(math.atan2(dx, dz))))
			end
		end
	end
	plan.pockets = plan.pockets or {}
	plan.unplaced = plan.unplaced or {}
	local offsets = { { 0, 0 } }
	for r = 1, ArcadeFloorPlan.FitRadius do
		for a = 0, 315, 45 do
			table.insert(offsets, { r * math.cos(math.rad(a)), r * math.sin(math.rad(a)) })
		end
	end
	for _, spec in ArcadeFloorPlan.Pockets do
		local id, name, zone, px, pz, face, rug = spec[1], spec[2], spec[3], spec[4], spec[5], spec[6], spec[7]
		local list = recipe(name)
		local poly = polys[zone]
		local found
		for _, o in offsets do
			local x, z = px + o[1], pz + o[2]
			local yaw = if face then math.deg(math.atan2(face[1] - x, face[2] - z)) else 0
			local ok = true
			-- the rug's whole square stays in the room; the solid pieces also stay clear of everything
			for _, piece in list do
				for _, v in pieceFootprint(piece, x, z, yaw) do
					-- inside the room's polygon, and in THIS room: the Arcade polygon holds the Retro Corner, the Raceway and the others
					if
						not VenueBlockout.contains(poly, v[1], v[2])
						or VenueLayout.distanceToBoundary(poly, v[1], v[2]) < ArcadeFloorPlan.WallGap
						or VenueBlockout.zoneAt(layout, v[1], v[2]) ~= zone
					then
						ok = false
						break
					end
				end
				if not ok then
					break
				end
			end
			if ok then
				-- the whole pocket (rug included) must be clear of aisles, stations, reserved slots, columns, landmarks and earlier pockets
				for _, piece in list do
					local foot = pieceFootprint(piece, x, z, yaw)
					for _, other in obstacles do
						if VenueBlockout.convexOverlap(foot, other) then
							ok = false
							break
						end
					end
					if ok then
						for _, other in used do
							if VenueBlockout.convexOverlap(foot, other) then
								ok = false
								break
							end
						end
					end
					if not ok then
						break
					end
				end
			end
			if ok then
				found = { x = x, z = z, yaw = yaw }
				break
			end
		end
		if not found then
			table.insert(plan.unplaced, { id = id, zone = zone, x = px, z = pz })
		else
			local parts, tris = 0, 0
			for i, piece in list do
				local foot = pieceFootprint(piece, found.x, found.z, found.yaw)
				table.insert(used, foot)
				local dx, dz = rotate(found.yaw, piece[2], piece[3])
				if piece[1] == "rug" then
					table.insert(plan.parts, {
						name = ("%s_Rug"):format(id),
						group = "Floor_Rugs",
						style = rug,
						x = found.x + dx,
						y = ArcadeFloorPlan.RugY,
						z = found.z + dz,
						sx = piece[4],
						sy = ArcadeFloorPlan.RugThickness,
						sz = piece[4],
						yaw = 0,
						roll = 0,
						round = true,
					})
					parts += 1
				else
					local t = ArcadeFloorPlan.Templates[piece[1]]
					table.insert(plan.meshes, {
						id = ("%s_%02d_%s"):format(id, i, piece[1]),
						template = piece[1],
						group = "Floor_" .. name,
						x = found.x + dx,
						z = found.z + dz,
						y = 0,
						yaw = found.yaw + piece[4],
						height = piece[5],
						zone = zone,
						collide = piece[6],
						pocket = id,
					})
					parts += t.parts
					tris += t.tris
				end
			end
			table.insert(plan.pockets, { id = id, recipe = name, zone = zone, x = found.x, z = found.z, yaw = found.yaw, parts = parts, tris = tris })
		end
	end
	return used
end

-- What the pockets cost: { parts, tris }.
function ArcadeFloorPlan.cost(plan: any): (number, number)
	local parts, tris = 0, 0
	for _, p in plan.pockets or {} do
		parts += p.parts
		tris += p.tris
	end
	return parts, tris
end

return ArcadeFloorPlan
