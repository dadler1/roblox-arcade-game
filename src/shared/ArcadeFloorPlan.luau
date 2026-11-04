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
local SeatPlan = require(script.Parent:FindFirstChild("SeatPlan") or game.ReplicatedStorage.Shared.SeatPlan)

local ArcadeFloorPlan = {}

-- Native size of each template (x across, y tall, z deep, as measured in ServerStorage.ArcadeKit), its part count and its triangles.
ArcadeFloorPlan.Templates = {
	LoungeCouch = { w = 5.2, h = 2.4, d = 2.4, parts = 1, tris = 874 },
	LoungePouf = { w = 1.9, h = 1.4, d = 1.9, parts = 1, tris = 800 },
	BalloonCluster = { w = 3.0, h = 5.3, d = 3.0, parts = 1, tris = 1498 },
	BenchB = { w = 5.0, h = 2.8, d = 1.9, parts = 1, tris = 846 },
	Bin = { w = 2.0, h = 2.5, d = 2.0, parts = 3, tris = 1000 },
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
--   { "seat", dx, dz, yawOffset, width, depth, y, label } an invisible Seat part with a Sit prompt: what makes a couch, a bench or a pouf really sittable
-- Everything that looks like a seat is one (Daniel, 2026-11-03: cushions that cannot be sat on read as broken); everything that is not
-- (planters, a vending machine, a scoreboard) is plainly a fixture. `ring` puts n pieces on a circle of radius r facing the centre.
local function rotate(yawDeg: number, dx: number, dz: number): (number, number)
	local s, c = math.sin(math.rad(yawDeg)), math.cos(math.rad(yawDeg))
	return dx * c + dz * s, -dx * s + dz * c
end

-- A couch or pouf (sized and seated by Shared/SeatPlan: big enough for the tallest avatar, 2.45 studs of cushion a person) or a bench, with its
-- Seat parts. `label` is what the Sit prompt says ("Couch", "Pouf", "Bench"). The seats come out in the pocket's frame.
local function seatedPiece(list: { any }, template: string, dx: number, dz: number, yaw: number)
	local size = SeatPlan.size(template)
	table.insert(list, { template, dx, dz, yaw, size.height, true })
	-- placeSeats works in the same frame (x + u cos + v sin, z - u sin + v cos), so a stamp at (dx, dz) turned yaw gives the seats in the pocket's
	for _, seat in SeatPlan.placeSeats(template, dx, 0, dz, yaw) do
		table.insert(list, { "seat", seat.x, seat.z, yaw, seat.width, seat.depth, seat.y - 0.25, if template == "LoungePouf" then "Pouf" else "Couch" })
	end
end

local function bench(list: { any }, dx: number, dz: number, yaw: number)
	-- BenchB at 4.0 high (7.1 wide): a seat top of 1.8 and two seats of 2.6 (the Arcade's parts left no room for a third)
	table.insert(list, { "BenchB", dx, dz, yaw, 4.0, true })
	for i = -1, 1, 2 do
		local ox, oz = rotate(yaw, i * 1.8, 0)
		table.insert(list, { "seat", dx + ox, dz + oz, yaw, 2.6, 1.8, 1.8 - 0.25, "Bench" })
	end
end

local function ring(list: { any }, template: string, n: number, r: number, first: number, seated: boolean?)
	for i = 0, n - 1 do
		local a = math.rad(first + i * 360 / n)
		local x, z, yaw = math.sin(a) * r, math.cos(a) * r, math.deg(a) + 180
		if seated then
			seatedPiece(list, template, x, z, yaw)
		else
			table.insert(list, { template, x, z, yaw, 9.0, true })
		end
	end
end

local function recipe(name: string): { any }
	local list = {}
	if name == "lounge" then
		-- two couches facing each other across a rug with a pouf at each end: a real place to sit and talk (2 seats a couch, 1 a pouf)
		table.insert(list, { "rug", 0, 0, 16 })
		seatedPiece(list, "LoungeCouch", 0, -4.4, 0)
		seatedPiece(list, "LoungeCouch", 0, 4.4, 180)
		seatedPiece(list, "LoungePouf", -6.9, 0, 90)
		seatedPiece(list, "LoungePouf", 6.9, 0, -90)
	elseif name == "nook" then
		-- a lounge for a narrow room: one couch along the wall, a rug in front of it and two poufs facing it (Video Alley's west side)
		table.insert(list, { "rug", 0, 0, 12 })
		seatedPiece(list, "LoungeCouch", 0, -3.8, 0)
		seatedPiece(list, "LoungePouf", -3.2, 3.4, 180)
		seatedPiece(list, "LoungePouf", 3.2, 3.4, 180)
	elseif name == "snack" then
		-- a vending machine, a water fountain and a bin against a wall (the pocket faces away from it): a stop for the players, not a prop
		table.insert(list, { "VendingMachine", -3.4, 0, 0, 8.6, true })
		table.insert(list, { "WaterFountain", 1.2, 0.2, 0, 3.4, true })
		table.insert(list, { "Bin", 4.2, 0.2, 0, 3.0, true })
	elseif name == "scoreStand" then
		-- a standing scoreboard against a wall and a bench facing it (the watchers' bench; 2 seats)
		table.insert(list, { "Scoreboard", 0, -1.4, 0, 10, true })
		bench(list, 0, 6.8, 180)
	elseif name == "partyHub" then
		-- the Party Room's centrepiece: four poufs round a rug, facing a balloon bunch tied at the middle
		table.insert(list, { "rug", 0, 0, 12.4 })
		table.insert(list, { "BalloonCluster", 0, 0, 0, 9.0, true })
		ring(list, "LoungePouf", 4, 4.6, 45, true)
	elseif name == "loopBench" then
		-- a bench on the loop's edge facing the walkers with a planter at its end: a place to wait for a friend
		bench(list, -2.6, 0, 0)
		table.insert(list, { "PalmPlanter", 4.6, 0, 0, 5.4, true })
	elseif name == "planters" then
		table.insert(list, { "PalmPlanter", -3.3, 0, 0, 5.6, true })
		table.insert(list, { "PalmPlanter", 3.3, 0, 0, 5.6, true })
	end
	return list
end

-- Where each pocket would like to stand: { id, recipe, zone, x, z, face = { x, z } or nil, rug = style }. One lounge or bench group
-- to a room (no clusters of the same item); each thing sits where its room can use it (docs/venue-aesthetic-map.md): the Sports Court's
-- scoreboard and watchers' bench at its side wall, the Raceway's planters at the pit end, the Video Alley's lounge and snack stop on the
-- spine's quiet side, the Party Room's circle where the Brick Buddies ring faces. The rug styles are ArcadeDress's: dark tints of the
-- room's own palette.
ArcadeFloorPlan.Pockets = {
	-- Sports Court: the floor south of the lanes' door was a 50 x 90 empty slab.
	{ "SC_Score", "scoreStand", "SportsCourt", -37, -6, { 0, -6 }, "rugTrim" },
	{ "SC_Lounge", "lounge", "SportsCourt", -16, 16, { 10, 16 }, "rugTrim" },
	{ "SC_Snack", "snack", "SportsCourt", -22, 41, { -22, 20 }, "rugTrim" },
	{ "SC_Bench", "loopBench", "SportsCourt", 6, -34, { -18, -34 }, "rugTrim" },
	-- Raceway: the pit end by the facade.
	{ "RW_Plant", "planters", "Raceway", 166, 121, { 166, 90 }, "rugTrim" },
	-- Video Alley: the west side of the spine.
	{ "VA_Lounge", "nook", "VideoAlley", 199, 25, { 214, 25 }, "rugViolet" },
	{ "VA_Snack", "snack", "VideoAlley", 197, -96, { 214, -96 }, "rugViolet" },
	-- Party Room: the ring of Brick Buddies faces this spot.
	{ "PR_Hub", "partyHub", "PartyRoom", 194, -144, nil, "rugPlum" },
	-- The loop's north-west corner, on its outer edge.
	{ "AR_Bench", "loopBench", "Arcade", 12, -106, { 30, -90 }, "rugTrim" },
}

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
		local solids = {} -- the pieces that take floor: a Seat sits inside its couch's footprint
		for _, piece in list do
			if piece[1] ~= "seat" then
				table.insert(solids, piece)
			end
		end
		local poly = polys[zone]
		local found
		for _, o in offsets do
			local x, z = px + o[1], pz + o[2]
			local yaw = if face then math.deg(math.atan2(face[1] - x, face[2] - z)) else 0
			local ok = true
			-- the rug's whole square stays in the room; the solid pieces also stay clear of everything
			for _, piece in solids do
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
				for _, piece in solids do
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
				local dx, dz = rotate(found.yaw, piece[2], piece[3])
				if piece[1] == "seat" then
					-- an invisible Seat: its front (the way a sitter faces) is the piece's front, and a Seat's front is its -z, so it turns 180 more
					table.insert(plan.parts, {
						name = ("%s_%02d_Seat"):format(id, i),
						group = "Floor_Seats",
						style = "hidden",
						x = found.x + dx,
						y = piece[7],
						z = found.z + dz,
						sx = piece[5],
						sy = 0.5,
						sz = piece[6],
						yaw = found.yaw + piece[4] + 180,
						roll = 0,
						seat = true,
						label = piece[8],
					})
					parts += 1
					continue
				end
				table.insert(used, pieceFootprint(piece, found.x, found.z, found.yaw))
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
