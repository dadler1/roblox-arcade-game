--!nonstrict
-- The Prize Hall, the photo corner and the ticket mascot (docs/arcade-redesign.md, stage VR5): where every piece
-- goes, as plain data. No instances, no services: the numbers come from the layout, so Lune can test the budgets,
-- the clear floor, the claw reserve and the sightlines, and src/server/PrizeHallDress turns the plan into parts and
-- kit meshes (the ArcadeDress pattern).
--
-- Coordinates are layout coordinates (x before the staged offset); y is absolute. Angles are degrees: a yaw of 0
-- faces +z and 90 faces +x, like a station's. A "part" is a box, ball or cylinder the dresser builds itself: its
-- size is (sx, sy, sz) in its own axes, turned `yaw` about the vertical (then `pitch` about its own x and `roll`
-- about its own z). The `shape` says what the size means:
--   box   (sx, sy, sz)
--   ball  a sphere of diameter sx
--   cyl   an upright cylinder: diameter sx, height sy
--   cylx  a cylinder lying along the part's x: length sx, diameter sy
--   cylz  a cylinder along the part's z (a disc facing front): length sz, diameter sx
-- A "mesh" is a stamp of an ArcadeKit template scaled to `height`. A "panel" is a sign plate laid on a generated
-- mesh's own sign area (Shared/SignStyle.Areas) where a ray finds the surface (the dresser does that once the venue
-- is in the world). A "text" is a sign plate laid on a plan part (a board with a coloured frame): `board` names its
-- look in SignStyle.Boards, the plate fills the board inside its frame (or `size` studs at `at` = { across, up } from
-- the board's centre), on the part's `face`.
--
-- What it plans:
--   wheel     the dais, back plate and posts round the wheel (the wheel itself is Venue.buildPrizeWheel's), its sign
--   counter   the curved prize counter: three PrizeCounter modules along the west wall, with hidden colliders
--   shelves   prize shelf units on the plaza wall, stocked with generic boxes, tins and plush shapes (parts)
--   muncher   the ticket-muncher (a generated monster-shaped counting machine) in the south-west pocket, with a tally board (decor)
--   hall      warm wainscot and trim on the north wall, the PRIZE HALL banner, hanging lamps, the rug round the wheel
--   claws     the six Reserved_Claw slots, left as plain platforms with a bench each: no claw prop, no sign
--   photo     two photo booths, a selfie backdrop, benches and vending machines in the photo corner
--   mascot    the ticket mascot on its round kiosk, in the plaza island
--
-- The look (Daniel, 2026-11-02: the Prize Hall is dimmed to match the arcade; docs/venue-aesthetic-map.md, `prizeHall`):
-- dark plum surfaces, coral, peach and honey neon trim on the wall, the shelves, the wheel's dais and the signs, neon
-- sign plates, and three spot lights (wheel, counter, shelves) so the prizes read in a dark room. The generated
-- counter keeps its own colours and gets lit edges instead of a recolour.
--
-- Budgets (docs/arcade-redesign.md section 5): this joins the Arcade's 1,900 parts and 18 lights (it was 1,541 and 8).

local Config = require(script.Parent:FindFirstChild("Config") or game.ReplicatedStorage.Shared.Config)
local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local VenueLayout = require(script.Parent:FindFirstChild("VenueLayout") or game.ReplicatedStorage.Shared.VenueLayout)
local ArcadeDressPlan = require(script.Parent:FindFirstChild("ArcadeDressPlan") or game.ReplicatedStorage.Shared.ArcadeDressPlan)

local PrizeHallPlan = {}

PrizeHallPlan.PartBudget = 345 -- this plan's parts (the wheel's own 22 included): the Arcade had 1,541 of 1,900
PrizeHallPlan.LightBudget = 9 -- the Arcade had 8 of 18; the neon restyle added three spots (wheel, counter, shelves)
PrizeHallPlan.GuiBudget = 24 -- SurfaceGuis: the venue had 62 of 90

-- What Venue.buildPrizeWheel builds: Hub, Outline, Rim, Pointer, Glow and WheelPromptPart (6), plus two wedges a segment (16)
-- when the face is not the printed decal (Config.VenueWheel.FaceDecal).
PrizeHallPlan.WheelParts = if Config.VenueWheel.FaceDecal then 6 else 22
PrizeHallPlan.ShowcaseSlots = { -3 * 1.7, -1.7, 1.7, 3 * 1.7 } -- x offsets of the four prize pedestals on the dais (Common to Legendary)
PrizeHallPlan.ShowcaseZ = 4.2 -- in front of the wheel's disc, behind the plinth
PrizeHallPlan.ShowcaseHeight = 4.0 -- the drum is tall so the prize shows over the plinth and its sign
PrizeHallPlan.WheelY = 10.6 -- the disc's centre: the Prize Hall's ceiling is 22 and the pointer stands 10 above the centre
PrizeHallPlan.WheelPromptReach = 9.5 -- the wheel's prompt part stands this far in front of the disc, on the dais edge

-- How many BaseParts a stamp of each template makes (the generator splits a model into named parts).
PrizeHallPlan.MeshParts = { PrizeCounter = 7, TicketMascot = 5, TicketMuncher = 6, PhotoBooth = 6, VendingMachine = 5, Bench = 3 }

-- Measured on the generated templates (ServerStorage.ArcadeKit, 2026-11-02), then scaled to the height below:
-- width (x), depth (z) and height of the scaled stamp. The dresser reports the real numbers.
PrizeHallPlan.Counter = { template = "PrizeCounter", height = 13.2, width = 9.66, depth = 7.99, count = 3, stepDeg = 6, centre = { -35.0, 65 }, wallFace = -39 }
PrizeHallPlan.Booth = { template = "PhotoBooth", height = 11.3, maxWidth = 7.9, width = 7.89, depth = 7.52 }
PrizeHallPlan.Mascot = { template = "TicketMascot", height = 10.8, base = 8.0 }
PrizeHallPlan.Vending = { template = "VendingMachine", height = 8.5, width = 5.31, depth = 4.08 }
PrizeHallPlan.Bench = ArcadeDressPlan.Bench

PrizeHallPlan.Words = { "PRIZE WHEELS", "PRIZES", "PRIZE HALL", "TICKETS", "PHOTOS", "SMILE!", "ODDS SHOWN BEFORE EVERY SPIN" }

-- A deterministic generator for the shelf stock.
local function lcg(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

-- The frame of a piece: u across (the part's own x), w to the front (its own z). Returns a function from (u, w) to a
-- layout point.
local function frame(x: number, z: number, yaw: number): (number, number) -> (number, number)
	local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	return function(u: number, w: number): (number, number)
		return x + u * c + w * s, z - u * s + w * c
	end
end

local function put(
	plan: any,
	name: string,
	group: string,
	style: string,
	at: any,
	y: number,
	u: number,
	w: number,
	sx: number,
	sy: number,
	sz: number,
	extra: any?
): any
	local x, z = at.f(u, w)
	local part = { name = name, group = group, style = style, shape = "box", x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, yaw = at.yaw, roll = 0, pitch = 0 }
	for k, v in extra or {} do
		part[k] = v
	end
	table.insert(plan.parts, part)
	return part
end

local function at(x: number, z: number, yaw: number): any
	return { f = frame(x, z, yaw), yaw = yaw, x = x, z = z }
end

local function footprint(plan: any, id: string, kind: string, zone: string, cx: number, cz: number, w: number, d: number, yaw: number)
	table.insert(plan.footprints, { id = id, kind = kind, zone = zone, poly = VenueBlockout.rectPoly(cx, cz, w, d, yaw) })
end

-- The wheel -----------------------------------------------------------------------------------------------------

local function addWheel(plan: any, layout: any, fy: number)
	local lm = layout.landmarks.PrizeWheels
	local o = at(lm.x, lm.z, 0)
	local wy = PrizeHallPlan.WheelY
	local daisTop = fy + 0.66
	plan.wheel = { x = lm.x, z = lm.z, y = wy, floorY = fy, promptY = fy + 2, promptZ = lm.z + PrizeHallPlan.WheelPromptReach, radius = 10 }
	put(plan, "Wheel_Rug", "Wheel", "rug", o, fy + 0.03, 0, 0, 34, 0.06, 34, { shape = "cyl" })
	put(plan, "Wheel_GlowRing", "Wheel", "neonCoral", o, fy + 0.12, 0, 0, 21, 0.12, 21, { shape = "cyl" })
	put(plan, "Wheel_Dais", "Wheel", "dais", o, fy + 0.36, 0, 0, 20, 0.6, 20, { shape = "cyl" })
	-- the backing the wheel stands against (the claw ring sees its back), a neon ring behind it and two posts
	put(plan, "Wheel_BackPlate", "Wheel", "plateWarm", o, wy, 0, -1.1, 19.6, 19.6, 0.5, { shape = "cylz" })
	put(plan, "Wheel_BackRing", "Wheel", "neonCoral", o, wy, 0, -1.5, 20.6, 20.6, 0.3, { shape = "cylz" })
	local postTop = 15.4
	for side, u in { -10.8, 10.8 } do
		put(plan, "Wheel_Post" .. side, "Wheel", "plateWarm", o, (daisTop + postTop) / 2, u, -1.1, 1.4, postTop - daisTop, 1.4, { shape = "cyl" })
		put(plan, "Wheel_PostCap" .. side, "Wheel", "neonPeach", o, postTop + 0.5, u, -1.1, 2.0, 2.0, 2.0, { shape = "ball" })
	end
	-- the plinth in front (the odds, in words) and the sign on it. "Sign" is the part the client's VenueWheel turns into
	-- the winner's name after a Legendary win, so it keeps that name and sits in the PrizeCorner model.
	local plinthW = 6.2
	put(plan, "Wheel_Plinth", "Wheel", "plinth", o, daisTop + 0.7, 0, plinthW, 14.4, 1.4, 1.0)
	put(plan, "Sign", "Wheel", "frame", o, daisTop + 1.4 + 1.0, 0, plinthW, 13, 2.0, 0.4, { parent = "corner" })
	table.insert(plan.texts, { part = "Sign", face = "Back", text = "PRIZE WHEELS", board = "wheel" })
	table.insert(plan.texts, { part = "Sign", face = "Front", text = "PRIZE WHEELS", board = "wheel" })
	table.insert(plan.texts, { part = "Wheel_Plinth", face = "Back", text = "ODDS SHOWN BEFORE EVERY SPIN", board = "odds" })
	-- the plinth and the sign are lit objects: a peach neon edge along the plinth's top and the sign's top and bottom, and a
	-- spot on the plinth (its light also falls on the wheel's face and the dais)
	put(plan, "Wheel_PlinthGlow", "Wheel", "neonPeach", o, daisTop + 1.4 + 0.07, 0, plinthW, 14.6, 0.14, 1.2)
	for side, dy in { -1.07, 1.07 } do
		put(plan, "Wheel_SignGlow" .. side, "Wheel", "neonPeach", o, daisTop + 1.4 + 1.0 + dy, 0, plinthW, 13.4, 0.14, 0.5)
	end
	-- the prize showcase: four slender drums behind the plinth, a neon ring on each (the service recolours it by rarity)
	-- and a real prize model on top (server/WheelShowcaseService); the drums carry the tag that finds them.
	for i, u in PrizeHallPlan.ShowcaseSlots do
		local h = PrizeHallPlan.ShowcaseHeight
		put(
			plan,
			"Showcase_Drum" .. i,
			"Wheel",
			"plateWarm",
			o,
			daisTop + h / 2,
			u,
			PrizeHallPlan.ShowcaseZ,
			1.6,
			h,
			1.6,
			{ shape = "cyl", tag = "WheelPedestal", slot = i }
		)
		put(plan, "Showcase_Ring" .. i, "Wheel", "neonPeach", o, daisTop + h + 0.1, u, PrizeHallPlan.ShowcaseZ, 2.2, 0.2, 2.2, { shape = "cyl", slot = i })
	end
	table.insert(plan.lights, { id = "Wheel_Spot", host = "Wheel_Plinth", color = "coral", brightness = 1.3, range = 30 })
	footprint(plan, "WheelDais", "dais", "PrizeHall", lm.x, lm.z, 20, 20, 0)
	footprint(plan, "WheelPosts", "solid", "PrizeHall", lm.x, lm.z - 1.1, 22.2, 1.6, 0)
end

-- The claw reserve ---------------------------------------------------------------------------------------------

-- Six slots in a ring round the wheel: plain platforms with a bench each. No claw, no sign.
local function addClaws(plan: any, layout: any)
	plan.claws = {}
	local cfg = ArcadeDressPlan.Bench
	for _, slot in layout.reserved or {} do
		if slot.gameType == "Claw" then
			table.insert(plan.claws, { name = slot.name, x = slot.cf.x, z = slot.cf.z, yaw = slot.cf.yaw, y = slot.cf.y })
			table.insert(plan.meshes, {
				id = "ClawBench_" .. (string.match(slot.name, "(%d+)$") :: string),
				template = cfg.template,
				group = "SlotBenches",
				x = slot.cf.x,
				z = slot.cf.z,
				y = slot.cf.y + 0.3, -- on the slot's plate (its top is 0.3 over the floor)
				yaw = slot.cf.yaw, -- every front faces the wheel
				height = cfg.height,
				zone = "PrizeHall",
			})
			footprint(plan, "ClawBench_" .. slot.name, "bench", "PrizeHall", slot.cf.x, slot.cf.z, cfg.width, cfg.depth, slot.cf.yaw)
		end
	end
end

-- The prize counter ------------------------------------------------------------------------------------------------

local function addCounter(plan: any, fy: number)
	local c = PrizeHallPlan.Counter
	local chord = c.width + 0.55 -- the front corners of two turned modules draw together by about 0.4
	local r = chord / (2 * math.sin(math.rad(c.stepDeg / 2)))
	local cx = c.wallFace + c.depth / 2 + r -- the circle's centre is out in the hall: the counter hugs the wall in the middle
	plan.counter = { modules = {}, radius = r }
	for i = 1, c.count do
		local phi = (i - (c.count + 1) / 2) * c.stepDeg
		local x = cx - r * math.cos(math.rad(phi))
		local z = c.centre[2] + r * math.sin(math.rad(phi))
		local yaw = 90 + phi
		local id = "PrizeCounter_" .. i
		table.insert(plan.meshes, { id = id, template = c.template, group = "Counter", x = x, y = fy, z = z, yaw = yaw, height = c.height, zone = "PrizeHall" })
		table.insert(plan.panels, { host = id, text = "PRIZES", accent = "coral", zone = "PrizeHall" })
		local o = at(x, z, yaw)
		put(plan, id .. "_Collider", "Counter", "hidden", o, fy + 1.8, 0, 0, c.width, 3.6, c.depth, { collide = true })
		-- the counter keeps its own cream and coral (it is a generated mesh); a coral neon line on the floor along its front
		-- makes it read as a lit object in the dark room
		put(plan, id .. "_FloorGlow", "Counter", "neonCoral", o, fy + 0.08, 0, c.depth / 2 + 0.4, c.width - 0.3, 0.1, 0.18)
		footprint(plan, id, "solid", "PrizeHall", x, z, c.width, c.depth, yaw)
		table.insert(plan.counter.modules, { id = id, x = x, z = z, yaw = yaw })
	end
end

-- The shelf units ------------------------------------------------------------------------------------------------------

PrizeHallPlan.Shelves = { wallFace = 47, width = 8.6, depth = 1.8, zs = { 49.6, 58.7, 67.8 }, shelfHeights = { 4.4, 6.9, 9.4 }, perShelf = 4 }
local PLUSH = { "plush1", "plush2", "plush3", "plush4", "plush5" }
local BOXES = { "box1", "box2", "box3", "box4" }

local function addShelves(plan: any, fy: number)
	local s = PrizeHallPlan.Shelves
	local rand = lcg(20261102)
	for n, z in s.zs do
		local o = at(s.wallFace - s.depth / 2 - 0.1, z, 270) -- the front looks west, into the hall
		local id = "Shelf" .. n
		put(plan, id .. "_Base", "Shelves", "wood", o, fy + 1.1, 0, 0, s.width, 2.2, s.depth, { collide = true })
		put(plan, id .. "_Back", "Shelves", "shelfBack", o, fy + 6.9, 0, -s.depth / 2 + 0.1, s.width - 0.2, 9.4, 0.2)
		for side, u in { -(s.width / 2 - 0.15), s.width / 2 - 0.15 } do
			put(plan, id .. "_Side" .. side, "Shelves", "woodLight", o, fy + 6.9, u, 0, 0.3, 9.4, s.depth)
		end
		put(plan, id .. "_Valance", "Shelves", "plateWarm", o, fy + 12.05, 0, 0.1, s.width + 0.2, 0.9, s.depth + 0.4)
		-- a neon edge up both front corners: the unit reads as a lit cabinet from across the room
		for side, u in { -(s.width / 2 + 0.05), s.width / 2 + 0.05 } do
			put(plan, ("%s_Edge%d"):format(id, side), "Shelves", "neonCoral", o, fy + 6.9, u, s.depth / 2, 0.14, 10.6, 0.14)
		end
		put(plan, id .. "_Glow", "Shelves", "neonPeach", o, fy + 11.5, 0, s.depth / 2 + 0.05, s.width - 0.4, 0.15, 0.15)
		for k, h in s.shelfHeights do
			put(plan, ("%s_Board%d"):format(id, k), "Shelves", "woodLight", o, fy + h - 0.125, 0, 0.1, s.width - 0.6, 0.25, s.depth - 0.2)
			for j = 1, s.perShelf do
				local u = (j - (s.perShelf + 1) / 2) * 2.05 + (rand() - 0.5) * 0.3
				local kind = math.floor(rand() * 3)
				local size = 1.4 + rand() * 0.5
				local name = ("%s_Item%d_%d"):format(id, k, j)
				if kind == 0 then
					put(plan, name, "Shelves", PLUSH[math.floor(rand() * #PLUSH) + 1], o, fy + h + size / 2, u, 0.1, size, size, size, { shape = "ball" })
				elseif kind == 1 then
					put(
						plan,
						name,
						"Shelves",
						BOXES[math.floor(rand() * #BOXES) + 1],
						o,
						fy + h + size / 2,
						u,
						0.1,
						size,
						size,
						size * 0.9,
						{ yaw = rand() * 20 - 10 }
					)
				else
					put(
						plan,
						name,
						"Shelves",
						BOXES[math.floor(rand() * #BOXES) + 1],
						o,
						fy + h + size * 0.45,
						u,
						0.1,
						size * 0.8,
						size * 0.9,
						size * 0.8,
						{ shape = "cyl" }
					)
				end
			end
		end
		footprint(plan, id, "solid", "PrizeHall", o.x, z, s.width, s.depth, 270)
		if n == 2 then
			table.insert(plan.lights, { id = "Shelves_Wash", host = id .. "_Valance", color = "peach", brightness = 1.1, range = 30 })
		elseif n == 3 then
			table.insert(plan.lights, { id = "Shelves_Spot", host = id .. "_Valance", color = "honey", brightness = 1.2, range = 24 })
		end
	end
end

-- The hall: wainscot, banner, lamps ---------------------------------------------------------------------------------------

PrizeHallPlan.Pendants = {
	{ "Pendant_1", -27, 57 },
	{ "Pendant_2", -27, 73 },
	{ "Pendant_3", -8, 92 },
	{ "Pendant_4", 18, 92 },
	{ "Pendant_5", -24, 114 },
}

local function pendant(plan: any, id: string, x: number, z: number, ceiling: number, y: number, group: string, style: string)
	local o = at(x, z, 0)
	put(plan, id .. "_Disc", group, style, o, y, 0, 0, 3.4, 0.35, 3.4, { shape = "cyl" })
	local top = y + 0.2
	put(plan, id .. "_Cable", group, "chain", o, (top + ceiling) / 2, 0, 0, 0.12, ceiling - top, 0.12)
end

local function addHall(plan: any, layout: any, fy: number)
	local ceiling = layout.ceilingY.PrizeHall
	-- wainscot and trim along the north wall (its hall face is at z 45)
	put(plan, "North_Wainscot", "Hall", "wainscot", at(4, 45.15, 0), fy + 3.4, 0, 0, 86, 6.8, 0.3)
	put(plan, "North_Trim", "Hall", "neonCoral", at(4, 45.25, 0), fy + 7.0, 0, 0, 86, 0.25, 0.25)
	-- the PRIZE HALL banner on the wall, left of the wheel from the lobby door
	local bx, by = -27, fy + 14
	put(plan, "Banner_Board", "Hall", "frame", at(bx, 45.35, 0), by, 0, 0, 24, 4.2, 0.3)
	table.insert(plan.texts, { part = "Banner_Board", face = "Back", text = "PRIZE HALL", board = "hall" })
	put(plan, "Banner_FrameTop", "Hall", "neonCoral", at(bx, 45.55, 0), by + 2.2, 0, 0, 24.6, 0.3, 0.3)
	put(plan, "Banner_FrameBottom", "Hall", "neonCoral", at(bx, 45.55, 0), by - 2.2, 0, 0, 24.6, 0.3, 0.3)
	for side, u in { -12.15, 12.15 } do
		put(plan, "Banner_FrameSide" .. side, "Hall", "neonCoral", at(bx, 45.55, 0), by, u, 0, 0.3, 4.7, 0.3)
	end
	for _, p in PrizeHallPlan.Pendants do
		pendant(plan, p[1], p[2], p[3], ceiling, 17.5, "Hall", "neonPeach")
	end
	-- The gold door's threshold (docs/venue-aesthetic-map.md section 5, rules 1 and 2): a coral neon tube frame round the
	-- opening in the glass storefront and a coral LED line across the floor just inside, so the plaza's violet and the hall's
	-- coral share one element (the neon tube). The storefront runs at 45 degrees; the hall is on its west side.
	local gate = layout.gates.PrizeEast
	local wall
	for _, w in layout.walls do
		if w.name == "PrizeStorefront" then
			wall = w
		end
	end
	local dx, dz = wall.points[2][1] - wall.points[1][1], wall.points[2][2] - wall.points[1][2]
	local len = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / len, dz / len -- along the wall, toward the hall's far end
	local along = math.deg(math.atan2(-dz, dx)) -- the yaw that turns a part's own x onto that direction
	local half = gate.width / 2
	local doorH = 10.5
	for side, s in { -1, 1 } do
		put(plan, "Gate_Post" .. side, "Hall", "neonCoral", at(gate.x + s * dx * half, gate.z + s * dz * half, 0), fy + doorH / 2, 0, 0, 0.3, doorH, 0.3)
	end
	put(plan, "Gate_Lintel", "Hall", "neonCoral", at(gate.x, gate.z, along), fy + doorH + 0.15, 0, 0, gate.width + 0.3, 0.3, 0.3)
	put(plan, "Gate_FloorStrip", "Hall", "neonCoral", at(gate.x + dz * 1.2, gate.z - dx * 1.2, along), fy + 0.06, 0, 0, gate.width, 0.1, 0.3)
	table.insert(plan.lights, { id = "Counter_Wash", host = "Pendant_1_Disc", color = "peach", brightness = 1.2, range = 40 })
	table.insert(plan.lights, { id = "Counter_Spot", host = "Pendant_2_Disc", color = "coral", brightness = 1.2, range = 28 })
	table.insert(plan.lights, { id = "Pocket_Wash", host = "Pendant_5_Disc", color = "peach", brightness = 1.0, range = 26 })
end

-- The ticket muncher ---------------------------------------------------------------------------------------------------

PrizeHallPlan.Muncher = { template = "TicketMuncher", x = -35.5, z = 113, yaw = 90, height = 9, width = 5.5, depth = 5.5 }

local function addMuncher(plan: any, fy: number)
	local m = PrizeHallPlan.Muncher
	table.insert(
		plan.meshes,
		{ id = "Muncher", template = m.template, group = "Muncher", x = m.x, y = fy, z = m.z, yaw = m.yaw, height = m.height, zone = "PrizeHall" }
	)
	local o = at(m.x, m.z, m.yaw)
	put(plan, "Muncher_Collider", "Muncher", "hidden", o, fy + 3, 0, 0, m.width - 0.3, 6, m.depth - 0.3, { collide = true })
	-- the tally board on the wall behind it: the "counting" of a ticket-counting machine, in the ticket colour
	local board = at(-38.8, m.z, 90)
	put(plan, "Muncher_Board", "Muncher", "frameTicket", board, fy + 11.4, 0, 0, 6.6, 1.8, 0.2)
	table.insert(plan.texts, { part = "Muncher_Board", face = "Back", text = "TICKETS", board = "ticket" })
	put(plan, "Muncher_BoardGlow", "Muncher", "neonTicket", at(-38.7, m.z, 90), fy + 10.4, 0, 0, 6.8, 0.15, 0.15)
	footprint(plan, "Muncher", "solid", "PrizeHall", m.x, m.z, m.width, m.depth, m.yaw)
end

-- The photo corner ---------------------------------------------------------------------------------------------------------

PrizeHallPlan.Backdrop = { x = 230.8, z = 98, width = 14, height = 8, bottom = 1.0 }
PrizeHallPlan.VendingSpots = { { 193.6, 124 }, { 193.6, 118.4 } } -- against the west wall by the lobby side, fronts to the east
PrizeHallPlan.ExtraBenches = { { 199, 78, { 214, 78 } }, { 199, 102, { 214, 102 } } }

local function addPhoto(plan: any, layout: any, taken: { any }, obstacles: { any })
	local b = PrizeHallPlan.Booth
	local polys = VenueBlockout.zonePolygons(layout)
	local lmByName = {}
	for _, lm in VenueBlockout.landmarks(layout) do
		lmByName[lm.name] = lm
	end
	-- two booths at the blockout's PhotoBooth landmarks, curtains toward the spine they flank
	for i, name in { "PhotoBooth1", "PhotoBooth2" } do
		local lm = lmByName[name]
		local yaw = if lm.x < 214 then 90 else -90
		local id = "PhotoBooth_" .. i
		table.insert(plan.meshes, {
			id = id,
			template = b.template,
			group = "Photo",
			x = lm.x,
			y = 0,
			z = lm.z,
			yaw = yaw,
			height = b.height,
			maxWidth = b.maxWidth,
			zone = "PhotoRest",
		})
		table.insert(plan.panels, { host = id, text = "PHOTOS", accent = "magenta", zone = "PhotoRest" })
		footprint(plan, id, "solid", "PhotoRest", lm.x, lm.z, b.width, b.depth, yaw)
	end
	-- a hanging PHOTOS sign over the doorway, readable from the lobby and from the booths (both faces)
	local ceiling = layout.ceilingY.PhotoRest
	local so = at(214, 124, 0)
	put(plan, "Photo_Sign", "Photo", "neonBoard", so, 12.3, 0, 0, 18, 3.2, 0.4)
	table.insert(plan.texts, { part = "Photo_Sign", face = "Back", text = "PHOTOS", board = "photo" })
	table.insert(plan.texts, { part = "Photo_Sign", face = "Front", text = "PHOTOS", board = "photo" })
	-- a hot-pink neon frame on all four sides, so the navy board is never a bare black rectangle
	put(plan, "Photo_SignTop", "Photo", "neonMagenta", so, 12.3 + 1.7, 0, 0, 18.5, 0.25, 0.5)
	put(plan, "Photo_SignBottom", "Photo", "neonMagenta", so, 12.3 - 1.7, 0, 0, 18.5, 0.25, 0.5)
	for side, u in { -9.1, 9.1 } do
		put(plan, "Photo_SignEdge" .. side, "Photo", "neonMagenta", so, 12.3, u, 0, 0.25, 3.4, 0.5)
	end
	for side, u in { -7, 7 } do
		local top = 12.3 + 1.7 + 0.125
		put(plan, "Photo_SignCable" .. side, "Photo", "chain", so, (top + ceiling) / 2, u, 0, 0.12, ceiling - top, 0.12)
	end
	-- a hot-pink floor line across the doorway (docs/venue-aesthetic-map.md section 5, rule 2): the corner reads as a lit room
	put(plan, "Photo_DoorGlow", "Photo", "neonMagenta", at(214, 127, 0), 0.08, 0, 0, 24, 0.1, 0.3)
	pendant(plan, "PhotoLamp", 214, 112, layout.ceilingY.PhotoRest, 12.5, "Photo", "neonPink")
	table.insert(plan.lights, { id = "Photo_Glow", host = "PhotoLamp_Disc", color = "pink", brightness = 1.2, range = 30 })
	-- the selfie backdrop on the east wall
	local d = PrizeHallPlan.Backdrop
	local o = at(d.x, d.z, 270) -- its front looks west, into the room
	local cy = d.bottom + d.height / 2
	put(plan, "Backdrop_Panel", "Photo", "backdrop", o, cy, 0, 0, d.width, d.height, 0.25)
	-- (the backdrop is a wall, not a sign: only a plate with the word on it, near its top)
	table.insert(plan.texts, { part = "Backdrop_Panel", face = "Back", text = "SMILE!", board = "photo", size = { 10, 3.1 }, at = { 0, 1.5 } })
	put(plan, "Backdrop_FrameTop", "Photo", "neonMagenta", o, d.bottom + d.height, 0, 0.15, d.width + 0.5, 0.3, 0.3)
	put(plan, "Backdrop_FrameBottom", "Photo", "neonMagenta", o, d.bottom, 0, 0.15, d.width + 0.5, 0.3, 0.3)
	for side, u in { -d.width / 2 - 0.1, d.width / 2 + 0.1 } do
		put(plan, "Backdrop_FrameSide" .. side, "Photo", "neonMagenta", o, cy, u, 0.15, 0.3, d.height + 0.3, 0.3)
	end
	-- vending machines on the lobby side of the nook
	local v = PrizeHallPlan.Vending
	for i, spot in PrizeHallPlan.VendingSpots do
		local id = "Vending_" .. i
		table.insert(
			plan.meshes,
			{ id = id, template = v.template, group = "Vending", x = spot[1], y = 0, z = spot[2], yaw = 90, height = v.height, zone = "PhotoRest" }
		)
		footprint(plan, id, "solid", "PhotoRest", spot[1], spot[2], v.width, v.depth, 90)
	end
	-- two more benches, fitted to clear floor like the Arcade's (they look at the spine)
	local cfg = ArcadeDressPlan.Bench
	local offsets = { { 0, 0 } }
	for r = 1, ArcadeDressPlan.FitRadius do
		for a = 0, 330, 30 do
			table.insert(offsets, { r * math.cos(math.rad(a)), r * math.sin(math.rad(a)) })
		end
	end
	for n, spot in PrizeHallPlan.ExtraBenches do
		local found
		for _, off in offsets do
			local x, z = spot[1] + off[1], spot[2] + off[2]
			local yaw = math.deg(math.atan2(spot[3][1] - x, spot[3][2] - z))
			local foot = ArcadeDressPlan.propFootprint("bench", x, z, yaw)
			local ok = true
			for _, v2 in foot do
				ok = ok and VenueBlockout.contains(polys.PhotoRest, v2[1], v2[2]) and VenueLayout.distanceToBoundary(polys.PhotoRest, v2[1], v2[2]) >= 1.6
			end
			for _, ob in obstacles do
				ok = ok and not VenueBlockout.convexOverlap(foot, ob)
			end
			for _, t in taken do
				ok = ok and not VenueBlockout.convexOverlap(foot, t)
			end
			for _, f in plan.footprints do
				ok = ok and not VenueBlockout.convexOverlap(foot, f.poly)
			end
			if ok then
				found = { x = x, z = z, yaw = yaw }
				break
			end
		end
		if found then
			table.insert(plan.meshes, {
				id = "PhotoBench_" .. n,
				template = cfg.template,
				group = "Photo",
				x = found.x,
				y = 0,
				z = found.z,
				yaw = found.yaw,
				height = cfg.height,
				zone = "PhotoRest",
			})
			footprint(plan, "PhotoBench_" .. n, "bench", "PhotoRest", found.x, found.z, cfg.width, cfg.depth, found.yaw)
		else
			table.insert(plan.unplaced, "PhotoBench_" .. n)
		end
	end
end

-- The mascot -------------------------------------------------------------------------------------------------------------------

local function addMascot(plan: any, layout: any)
	local lm = layout.landmarks.TicketMascot
	local cfg = PrizeHallPlan.Mascot
	-- it faces the tunnel mouth (both of its sides have a face, so it greets the plaza from anywhere)
	local yaw = math.deg(math.atan2(layout.gates.Arcade.x - lm.x, layout.gates.Arcade.z - lm.z))
	table.insert(
		plan.meshes,
		{ id = "Mascot", template = cfg.template, group = "Mascot", x = lm.x, y = 0, z = lm.z, yaw = yaw, height = cfg.height, zone = "EntrancePlaza" }
	)
	local o = at(lm.x, lm.z, 0)
	put(plan, "Mascot_Halo", "Mascot", "neonPink", o, 0.17, 0, 0, 9.6, 0.1, 9.6, { shape = "cyl" })
	put(plan, "Mascot_Lamp", "Mascot", "hidden", o, cfg.height + 1.4, 0, 0, 0.9, 0.9, 0.9, { shape = "ball" })
	table.insert(plan.lights, { id = "Mascot_Glow", host = "Mascot_Lamp", color = "peach", brightness = 1.0, range = 24 })
	footprint(plan, "Mascot", "solid", "EntrancePlaza", lm.x, lm.z, cfg.base, cfg.base, 0)
end

-- The plan ---------------------------------------------------------------------------------------------------------------------------

function PrizeHallPlan.build(layout: any): any
	local plan = { parts = {}, meshes = {}, panels = {}, texts = {}, lights = {}, footprints = {}, unplaced = {} }
	local fy = VenueLayout.floorY(layout, "PrizeHall")
	-- what the Arcade's own dressing (VR4) already put on the floor
	local base = ArcadeDressPlan.build(layout, nil, nil)
	local taken = {}
	for _, m in base.meshes do
		if m.template == "Bench" or m.template == "Bin" then
			table.insert(taken, ArcadeDressPlan.propFootprint(if m.template == "Bench" then "bench" else "bin", m.x, m.z, m.yaw))
		end
	end
	plan.taken = taken
	-- everything that stands on the floor, except the blockout landmarks this plan replaces
	local replaced = { PrizeWheels = true, PhotoBooth1 = true, PhotoBooth2 = true, TicketMascot = true }
	local obstacles = VenueBlockout.floorObstacles(layout)
	for _, c in layout.columns or {} do
		table.insert(obstacles, VenueBlockout.rectPoly(c.x, c.z, c.size + 0.4, c.size + 0.4, 0))
	end
	for _, lm in VenueBlockout.landmarks(layout) do
		if not lm.overhead and not replaced[lm.name] then
			table.insert(obstacles, VenueBlockout.rectPoly(lm.x, lm.z, lm.w, lm.d, 0))
		end
	end
	plan.obstacles = obstacles
	addWheel(plan, layout, fy)
	addClaws(plan, layout)
	addCounter(plan, fy)
	addShelves(plan, fy)
	addHall(plan, layout, fy)
	addMuncher(plan, fy)
	addPhoto(plan, layout, taken, obstacles)
	addMascot(plan, layout)
	return plan
end

function PrizeHallPlan.partCount(plan: any): number
	local n = PrizeHallPlan.WheelParts + #plan.parts + #plan.texts -- (a plate part for each text)
	for _, m in plan.meshes do
		n += PrizeHallPlan.MeshParts[m.template] or 1
	end
	return n
end

function PrizeHallPlan.lightCount(plan: any): number
	return #plan.lights + 1 -- and the wheel's own Glow light
end

-- SurfaceGuis: one for every text, and one for every panel on a mesh.
function PrizeHallPlan.guiCount(plan: any): number
	return #plan.texts + #plan.panels
end

return PrizeHallPlan
