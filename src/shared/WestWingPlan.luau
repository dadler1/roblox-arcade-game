--!nonstrict
-- The west wing's back rooms and the venue's last blockout landmarks (docs/arcade-redesign.md, stage VR7): where every piece of the
-- Show Lounge, the Jam Rooms, the Sky Climb atrium and the Back Hall goes, as plain data. No instances, no services: the numbers
-- come from the layout, so Lune can test the budgets, the clear floor, the doors, the signs and the climb, and
-- src/server/WestWingDress turns the plan into parts and kit meshes (the LobbyPlan pattern).
--
-- Coordinates are layout coordinates (x before the staged offset); y is absolute. Angles are degrees: a yaw of 0 faces +z and 90
-- faces +x, like a station's. Part shapes: box (default), ball, cyl (axis up), cylx, cylz; `roll` turns a part about its own Z (the
-- strokes of tube lettering).
--
-- The looks (docs/venue-aesthetic-map.md): showJam (Show Lounge and Jam Rooms: stage gloss, velvet, acoustic panels, magenta and
-- purple neon, the Jam Rooms' thin cyan lights), skyClimb (a night-sky atrium: lime neon, pearl stars and clouds), backHall (dim,
-- plain, one stencil sign). No cream plate anywhere; every sign is a neon plate or neon tube lettering; no Gold.
--
-- SurfaceGuis are scarce (the venue is at 87 of 90): three plates carry text (the Show Lounge's proscenium and the two doors that
-- lead from the Lounge), every other word is tube lettering built from thin Neon parts (a stroke font below).
--
-- The nine landmark stand-ins outside the west wing (the Raceway gantry, the Sports, Video, Retro, Party and Champions signs and
-- totems) are replaced here too: the Arcade is at its parts budget, so they live in their own `Landmarks` folder.

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local VenueLayout = require(script.Parent:FindFirstChild("VenueLayout") or game.ReplicatedStorage.Shared.VenueLayout)
local SkyClimbPlan = require(script.Parent:FindFirstChild("SkyClimbPlan") or game.ReplicatedStorage.Shared.SkyClimbPlan)
local SeatPlan = require(script.Parent:FindFirstChild("SeatPlan") or game.ReplicatedStorage.Shared.SeatPlan)

local WestWingPlan = {}

WestWingPlan.Zones = { "SkyClimb", "BackHall" }
WestWingPlan.LandmarkZones = { "Raceway", "SportsCourt", "VideoAlley", "RetroCorner", "PartyRoom", "Backstage" }
-- The west wing's allowance is 1,400 parts and 18 lights (docs/arcade-redesign.md VR7); the food court and the cafe hold 250 + 300
-- parts and 4 + 5 lights of it (LobbyPlan.Budgets), so these four rooms share 850 parts and 9 lights.
WestWingPlan.Budgets = {
	SkyClimb = { parts = 210, lights = 2 },
	BackHall = { parts = 60, lights = 1 },
}
WestWingPlan.WingBudget = { parts = 850, lights = 9 }
WestWingPlan.LandmarkBudget = { parts = 90, lights = 0 }
WestWingPlan.GuiBudget = 3 -- SurfaceGuis (the venue was at 87 of 90)

-- Native size of each template (W x H x D as generated, measured in Studio) and the BaseParts a stamp makes. A mesh is scaled
-- uniformly to its `height`, so its footprint is the native width and depth times height / native height.
WestWingPlan.Kit = {
	Beanbag = { w = 1.63, h = 2.00, d = 1.64, parts = 1 },
	CRTCluster = { w = 5.56, h = 6.00, d = 5.55, parts = 1 },
	BalloonCluster = { w = 3.00, h = 5.31, d = 2.98, parts = 1 },
	CrateStack = { w = 4.08, h = 5.00, d = 3.92, parts = 1 },
	ShelvingUnit = { w = 3.34, h = 5.60, d = 2.00, parts = 1 },
	BallRack = { w = 2.44, h = 2.81, d = 2.00, parts = 1 },
	CloudPuff = { w = 5.44, h = 2.93, d = 5.00, parts = 1 },
	WaterFountain = { w = 2.50, h = 3.15, d = 2.50, parts = 1 },
}
-- Which stamps collide (the whole template is one MeshPart: a Box collider keeps the player out of it); decor stays inert.
WestWingPlan.Collide = {
	CrateStack = true,
	ShelvingUnit = true,
	BallRack = true,
	WaterFountain = true,
}

-- Geometry the plan and its specs share ------------------------------------------------------------------------------------

WestWingPlan.Ceiling = { SkyClimb = 72, BackHall = 12 }
WestWingPlan.Doors = {
	LoungeFromFood = { x = -96, z = 6, width = 24 },
	LoungeToJam = { x = -170, z = -90, width = 12 },
	LoungeToSky = { x = -95, z = -90, width = 16 },
	DoorB = { x = -40, z = -58, width = 12 },
	SkyToBackHall = { x = -118, z = -150, width = 8, top = 9 }, -- a new opening in the layout (BackHallWalls): without it the storeroom had no door
}
-- Corridors the furniture must leave open.
WestWingPlan.Lanes = {
	{ id = "FoodDoorToLounge", zone = "ShowLounge", cx = -96, cz = -41, w = 26, d = 98, yaw = 0 },
	{ id = "JamDoor", zone = "ShowLounge", cx = -170, cz = -79, w = 16, d = 22, yaw = 0 },
	{ id = "DoorB", zone = "ShowLounge", cx = -66, cz = -58, w = 48, d = 16, yaw = 0 },
	{ id = "StageApproach", zone = "ShowLounge", cx = -178, cz = -28, w = 66, d = 14, yaw = 0 },
	{ id = "JamHall", zone = "JamRooms", cx = -170, cz = -100, w = 16, d = 20, yaw = 0 },
	{ id = "SkyDoor", zone = "SkyClimb", cx = -95, cz = -100, w = 20, d = 20, yaw = 0 },
	{ id = "SkyToStart", zone = "SkyClimb", cx = -85, cz = -122, w = 22, d = 36, yaw = 0 },
	{ id = "BackHallDoor", zone = "SkyClimb", cx = -108, cz = -150, w = 20, d = 12, yaw = 0 },
	{ id = "BackHallDoorIn", zone = "BackHall", cx = -128, cz = -150, w = 20, d = 12, yaw = 0 },
}

-- Helpers ----------------------------------------------------------------------------------------------------------------------

local curZone, curGroup = "SkyClimb", "Tower"
local function at(zone: string, group: string)
	curZone, curGroup = zone, group
end

local function frame(x: number, z: number, yaw: number): (number, number) -> (number, number)
	-- u runs to the viewer's right of a thing that faces `yaw`, w out toward the viewer
	local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	return function(u: number, w: number): (number, number)
		return x + u * c + w * s, z - u * s + w * c
	end
end

local function part(plan: any, name: string, style: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, extra: any?): any
	local p = {
		name = name,
		group = curGroup,
		zone = curZone,
		style = style,
		shape = "box",
		x = x,
		y = y,
		z = z,
		sx = sx,
		sy = sy,
		sz = sz,
		yaw = 0,
		pitch = 0,
		roll = 0,
	}
	for k, v in extra or {} do
		p[k] = v
	end
	table.insert(plan.parts, p)
	return p
end

local function footprint(plan: any, id: string, kind: string, zone: string, cx: number, cz: number, w: number, d: number, yaw: number)
	table.insert(plan.footprints, { id = id, kind = kind, zone = zone, poly = VenueBlockout.rectPoly(cx, cz, w, d, yaw) })
end

-- A kit mesh scaled to `height`, standing on the floor point (x, y, z) and facing `yaw`. `extra.tint` names a palette token the dresser
-- multiplies over the generated colours; a footprint is recorded unless `extra.hung`.
local function mesh(plan: any, id: string, template: string, x: number, y: number, z: number, yaw: number, height: number, extra: any?): any
	local k = WestWingPlan.Kit[template]
	assert(k, "WestWingPlan: no kit entry for " .. template)
	-- A couch or pouf is sized for the tallest avatar and carries its seats (SeatPlan), whatever height the caller asked for.
	local size = SeatPlan.size(template)
	if size then
		height = size.height
	end
	local f = height / k.h
	local m = { id = id, template = template, group = curGroup, zone = curZone, x = x, y = y, z = z, yaw = yaw, height = height, w = k.w * f, d = k.d * f }
	for key, v in extra or {} do
		m[key] = v
	end
	if size then
		m.seats = SeatPlan.placeSeats(template, x, y, z, yaw)
	end
	table.insert(plan.meshes, m)
	if not m.hung and not m.noFoot then
		footprint(plan, id, if m.low then "low" else "solid", m.polyZone or curZone, x, z, m.w, m.d, yaw)
	end
	return m
end

local function light(plan: any, id: string, host: string, color: string, brightness: number, range: number)
	table.insert(plan.lights, { id = id, host = host, color = color, brightness = brightness, range = range, zone = curZone })
end

-- Tube lettering: a stroke font of thin Neon parts, so a word needs no SurfaceGui. A glyph lives in a 2 x 4 box (x across, y up).
local GLYPHS = {
	J = { { 2, 4, 2, 0 }, { 2, 0, 0, 0 }, { 0, 0, 0, 1 } },
	A = { { 0, 0, 1, 4 }, { 1, 4, 2, 0 }, { 0.5, 1.6, 1.5, 1.6 } },
	M = { { 0, 0, 0, 4 }, { 0, 4, 1, 2 }, { 1, 2, 2, 4 }, { 2, 4, 2, 0 } },
	S = { { 2, 4, 0, 4 }, { 0, 4, 0, 2 }, { 0, 2, 2, 2 }, { 2, 2, 2, 0 }, { 2, 0, 0, 0 } },
	T = { { 0, 4, 2, 4 }, { 1, 4, 1, 0 } },
	O = { { 0, 0, 0, 4 }, { 0, 4, 2, 4 }, { 2, 4, 2, 0 }, { 2, 0, 0, 0 } },
	R = { { 0, 0, 0, 4 }, { 0, 4, 2, 4 }, { 2, 4, 2, 2 }, { 2, 2, 0, 2 }, { 0.6, 2, 2, 0 } },
	E = { { 0, 0, 0, 4 }, { 0, 4, 2, 4 }, { 0, 2, 1.6, 2 }, { 0, 0, 2, 0 } },
	["1"] = { { 1, 0, 1, 4 }, { 0.3, 3.2, 1, 4 } },
	["2"] = { { 0, 4, 2, 4 }, { 2, 4, 2, 2 }, { 2, 2, 0, 2 }, { 0, 2, 0, 0 }, { 0, 0, 2, 0 } },
	["3"] = { { 0, 4, 2, 4 }, { 2, 4, 2, 0 }, { 2, 0, 0, 0 }, { 0, 2, 2, 2 } },
}
WestWingPlan.Glyphs = GLYPHS
WestWingPlan.GlyphAdvance = 3 -- glyph units from one letter to the next (2 wide and 1 gap)

-- Width of a word in glyph units, and the strokes it needs.
function WestWingPlan.wordUnits(text: string): number
	return #text * WestWingPlan.GlyphAdvance - 1
end

function WestWingPlan.wordStrokes(text: string): number
	local n = 0
	for i = 1, #text do
		local g = GLYPHS[string.sub(text, i, i)]
		n += if g then #g else 0
	end
	return n
end

-- Tube lettering on a plane facing `yaw`, its centre at (x, y, z), a unit being `unit` studs; `style` the tube's style.
local function tubeWord(
	plan: any,
	id: string,
	text: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	unit: number,
	style: string,
	thick: number?,
	depth: number?
)
	local o = frame(x, z, yaw)
	local t = thick or 0.32
	local d = depth or 0.3
	local total = WestWingPlan.wordUnits(text)
	local k = 0
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		local g = GLYPHS[ch]
		if g then
			local u0 = -total / 2 + (i - 1) * WestWingPlan.GlyphAdvance
			for si, s in g do
				local ux1, uy1, ux2, uy2 = u0 + s[1], s[2] - 2, u0 + s[3], s[4] - 2
				local mu, mv = (ux1 + ux2) / 2 * unit, (uy1 + uy2) / 2 * unit
				local len = math.sqrt((ux2 - ux1) ^ 2 + (uy2 - uy1) ^ 2) * unit
				local px, pz = o(mu, 0)
				k += 1
				part(plan, ("%s_%s%d_%d"):format(id, ch, i, si), style, px, y + mv, pz, len + t, t, d, {
					yaw = yaw,
					roll = math.deg(math.atan2(uy2 - uy1, ux2 - ux1)),
				})
			end
		end
	end
	return k
end

-- Pixel icons: `#` and `s` are lit cells (two styles), `.` is empty. Equal rows merge into one taller part.
local ICONS = {
	guitar = { "..#..", "..#..", "..#..", "..#..", ".###.", "#####", "##.##", "#####", ".###." },
	crt = { "#####", "#sss#", "#sss#", "#####", ".#.#." },
	balloon = { ".##.##.", "#######", "#######", ".##.##.", "..#.#..", "...#..." },
	trophy = { "#####", "#####", ".###.", "..#..", ".###." },
	ball = { "..##..", ".####.", "######", "######", ".####.", "..##.." },
	arrow = { "..#..", ".###.", "#####", "..#..", "..#..", "..#.." },
}
WestWingPlan.Icons = ICONS

local function iconCells(plan: any, id: string, icon: string, x: number, y: number, z: number, yaw: number, cell: number, styles: any, depth: number?)
	local o = frame(x, z, yaw)
	local rows = ICONS[icon]
	local W = #rows[1]
	-- runs per row, then merge a run with the same span in the row below
	local open = {}
	local n = 0
	local function flush(run: any)
		local u = (run.c0 - 1 + (run.c1 - run.c0 + 1) / 2 - W / 2) * cell
		local hRows = run.r1 - run.r0 + 1
		local v = ((#rows - 1) / 2 - ((run.r0 + run.r1) / 2 - 1)) * cell
		local px, pz = o(u, 0)
		n += 1
		part(
			plan,
			("%s_Cell%d"):format(id, n),
			styles[run.ch] or styles["#"],
			px,
			y + v,
			pz,
			(run.c1 - run.c0 + 1) * cell - 0.04,
			hRows * cell - 0.04,
			depth or 0.2,
			{ yaw = yaw }
		)
	end
	for r, row in rows do
		local nextOpen = {}
		local col = 1
		while col <= #row do
			local ch = string.sub(row, col, col)
			if ch == "." then
				col += 1
			else
				local last = col
				while last < #row and string.sub(row, last + 1, last + 1) == ch do
					last += 1
				end
				local key = ch .. col .. "-" .. last
				local run = open[key]
				if run then
					run.r1 = r
					open[key] = nil
				else
					run = { ch = ch, c0 = col, c1 = last, r0 = r, r1 = r }
				end
				nextOpen[key] = run
				col = last + 1
			end
		end
		for _, run in open do
			flush(run) -- a run that did not continue in this row ends above it
		end
		open = nextOpen
	end
	for _, run in open do
		flush(run)
	end
	return n
end

local function inflate(poly: any, d: number): any
	local cx, cz = 0, 0
	for _, v in poly do
		cx += v[1] / #poly
		cz += v[2] / #poly
	end
	local out = {}
	for _, v in poly do
		local dx, dz = v[1] - cx, v[2] - cz
		local len = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
		table.insert(out, { v[1] + dx / len * d, v[2] + dz / len * d })
	end
	return out
end

-- The Sky Climb ------------------------------------------------------------------------------------------------------------------

local function addSky(plan: any)
	local C = SkyClimbPlan
	local cx, cz = C.Centre.x, C.Centre.z
	at("SkyClimb", "Atrium")
	-- the atrium's upper walls (the blockout's lower walls stop at the neighbouring ceilings): bands up to the 72-high ceiling
	local bands = { -- name, centre x, centre z, size x, size z, y from, y to (the walls are 2 thick, centred on the layout's lines)
		{ "Wall_AtriumEastA", -40, -147, 2, 58, 14, 72 }, -- x = -40, z -176 .. -118, above the Retro Corner's wall
		{ "Wall_AtriumEastB", -40, -104, 2, 28, 30, 72 }, -- x = -40, z -118 .. -90, above the Sports Court's wall
		{ "Wall_AtriumSouth", -95, -90, 110, 2, 34, 72 }, -- z = -90, x -150 .. -40, above the lounge's wall
		{ "Wall_AtriumWestStrip", -150, -105, 2, 30, 16, 72 }, -- x = -150, z -120 .. -90
		{ "Wall_AtriumWestMid", -134, -120, 32, 2, 12, 72 }, -- z = -120, x -150 .. -118
		{ "Wall_AtriumWest", -118, -160, 2, 80, 12, 72 }, -- x = -118, z -200 .. -120, above the storeroom
	}
	for _, b in bands do
		part(plan, b[1], "wallDark", b[2], (b[6] + b[7]) / 2, b[3], b[4], b[7] - b[6], b[5], { collide = true })
	end

	-- the tower: a shaft with belts and neon rings, the crown deck (the perch), and the beacon star over it
	at("SkyClimb", "Tower")
	local sky = C.build()
	part(
		plan,
		"TowerShaft",
		"chain",
		cx,
		(C.PerchTop - 0.5) / 2,
		cz,
		C.ShaftRadius * 2,
		C.PerchTop - 0.5,
		C.ShaftRadius * 2,
		{ shape = "cyl", collide = true, variant = "BrushedMetal" } -- it stops half a stud under the deck's top, not flush with it (coplanar tops z-fight)
	)
	part(plan, "TowerFlare", "trim", cx, 0.9, cz, 19.2, 1.8, 19.2, { shape = "cyl", collide = true })
	for i, y in { 10, 22, 34, 46 } do
		part(plan, "TowerBelt" .. i, "trim", cx, y, cz, 19.2, 1.2, 19.2, { shape = "cyl", collide = true })
		part(plan, "TowerRing" .. i, "neonLime", cx, y, cz, 19.5, 0.3, 19.5, { shape = "cyl" }) -- a thin band round the belt (the belt is 19.2 across)
	end
	part(plan, "Perch", "trim", cx, C.PerchTop - 0.5, cz, C.PerchRadius * 2, 1, C.PerchRadius * 2, { shape = "cyl", collide = true })
	part(plan, "PerchRing", "neonLime", cx, C.PerchTop - 0.5, cz, C.PerchRadius * 2 + 0.3, 0.4, C.PerchRadius * 2 + 0.3, { shape = "cyl" }) -- a rim round the deck, not a disc on it
	part(plan, "BeaconPost", "chain", cx, C.PerchTop + 3.5, cz, 0.9, 7, 0.9, { shape = "cyl" })
	-- the beacon star: two crossed planes of four bars each and a bright core
	local sy = C.PerchTop + 13
	for plane, yaw in { 0, 90 } do
		local o = frame(cx, cz, yaw)
		for k, s in { { 0, 0, 0, 1 }, { 0, 0, 1, 0 } } do
			local px, pz = o(0, 0)
			part(
				plan,
				("BeaconBar%d_%d"):format(plane, k),
				"neonLime",
				px,
				sy,
				pz,
				if s[3] == 1 then 12 else 0.5,
				if s[4] == 1 then 12 else 0.5,
				0.5,
				{ yaw = yaw }
			)
		end
		for k, ang in { 45, -45 } do
			local px, pz = o(0, 0)
			part(plan, ("BeaconDiag%d_%d"):format(plane, k), "neonPearl", px, sy, pz, 7.5, 0.4, 0.4, { yaw = yaw, roll = ang })
		end
	end
	part(plan, "BeaconCore", "neonPearl", cx, sy, cz, 2.4, 2.4, 2.4, { shape = "ball" })
	light(plan, "SkyBeaconLight", "BeaconCore", "lime", 2.4, 60)

	-- the climb: a start pad on the floor and 24 steps spiralling up the shaft (SkyClimbPlan), each a Violet tread with a Lime nose
	at("SkyClimb", "Climb")
	part(plan, "StartPad", "violet", sky.pad.x, sky.pad.top / 2, sky.pad.z, sky.pad.w, sky.pad.top, sky.pad.d, { yaw = sky.pad.yaw, collide = true })
	for _, s in sky.steps do
		part(
			plan,
			"Step" .. s.i,
			if s.i % 4 == 0 then "plum" else "violet",
			s.x,
			s.top - SkyClimbPlan.StepThick / 2,
			s.z,
			s.w,
			SkyClimbPlan.StepThick,
			s.d,
			{ yaw = s.yaw, collide = true, step = s.i }
		)
		local ra, rb = math.cos(math.rad(s.angle)), math.sin(math.rad(s.angle))
		part(plan, "StepNose" .. s.i, "neonLime", s.x + ra * (s.d / 2 - 0.15), s.top + 0.06, s.z + rb * (s.d / 2 - 0.15), s.w, 0.12, 0.3, { yaw = s.yaw })
	end
	-- chevrons on the floor lead from the south door to the start pad
	for k = 0, 2 do
		part(plan, "StartChevron" .. (k + 1), "neonLime", cx, 0.08, cz + 19 + k * 2.6, 4.2, 0.1, 0.35)
	end

	-- the plaza and the fountain at the tower's foot
	at("SkyClimb", "Foot")
	part(plan, "TowerPlaza", "violet", cx, 0.12, cz, 50, 0.24, 50, { shape = "cyl" })
	part(plan, "TowerPlazaRing", "neonLime", cx, 0.12, cz, 50.4, 0.2, 50.4, { shape = "cyl" })
	local fx, fz = -52, -126
	part(plan, "FountainBasin", "trim", fx, 0.7, fz, 13, 1.4, 13, { shape = "cyl", collide = true })
	part(plan, "FountainWater", "water", fx, 1.3, fz, 11.4, 0.2, 11.4, { shape = "cyl", alpha = 0.45 })
	part(plan, "FountainRing", "neonLime", fx, 0.9, fz, 13.3, 0.2, 13.3, { shape = "cyl" })
	footprint(plan, "FountainBasin", "solid", "SkyClimb", fx, fz, 13, 13, 0)
	mesh(plan, "Fountain", "WaterFountain", fx, 1.4, fz, 0, 9, { noFoot = true })

	-- clouds hung round the atrium and a few stars on its walls
	at("SkyClimb", "Sky")
	for i, c in
		{
			{ -108, -128, 24, 20 },
			{ -52, -176, 38, 200 },
			{ -104, -188, 52, 70 },
		}
	do
		mesh(plan, "Cloud" .. i, "CloudPuff", c[1], c[3], c[2], c[4], 5, { hung = true, tint = "Pearl" })
	end
	local seed = 11
	local function rnd(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	for i = 1, 16 do
		local wall = i % 3
		local y = 20 + rnd() * 48
		if wall == 0 then
			part(plan, "Star" .. i, "neonPearl", -116.8 + 0, y, -198 + rnd() * 76, 0.6, 0.6, 0.6, { shape = "ball" })
		elseif wall == 1 then
			part(plan, "Star" .. i, "neonPearl", -112 + rnd() * 68, y, -198.4, 0.6, 0.6, 0.6, { shape = "ball" })
		else
			part(plan, "Star" .. i, "neonPearl", -41.4, math.max(y, 36), -170 + rnd() * 76, 0.6, 0.6, 0.6, { shape = "ball" })
		end
	end
	light(plan, "SkyFoundLight", "FountainRing", "lime", 1.2, 34)
	-- the door into the Back Hall (-118, -150, 8 wide and 9 high): its one dim stencil word over the lintel, so the atrium's east wall
	-- says what the doorway is (VR8 polish; tube lettering, no plate, no SurfaceGui)
	tubeWord(plan, "StoreDoorSign", "STORE", -117.3, 11, -150, 90, 0.5, "stencil", 0.25, 0.2)
end

-- The Back Hall ------------------------------------------------------------------------------------------------------------------

local function addBack(plan: any)
	at("BackHall", "Store")
	-- shelving along the west wall, crate stacks along the north wall and by the door, ball racks on the south wall
	for i, z in { -193, -187, -181, -175 } do
		mesh(plan, "Shelf" .. i, "ShelvingUnit", -147.9, 0, z, 90, 8.2)
	end
	for i, p in { { -139, -196.2 }, { -132.5, -196.2 }, { -126, -196.2 }, { -121.8, -188 }, { -121.8, -181 }, { -123.5, -128 } } do
		mesh(
			plan,
			"Crates" .. i,
			"CrateStack",
			p[1],
			0,
			p[2],
			if p[2] < -195 then 0 else if p[1] > -125 and p[2] < -150 then -90 else 180,
			4.4,
			{ tint = "RosewoodLight" }
		)
	end
	mesh(plan, "BallRackA", "BallRack", -145.5, 0, -123.4, 180, 3.8)
	mesh(plan, "BallRackB", "BallRack", -140, 0, -123.4, 180, 3.8)
	-- a roller shutter on the north wall (a locked-door look), a ceiling pipe, a light, a lane line, and the stencil sign
	for i = 1, 5 do
		part(plan, "ShutterSlat" .. i, "chain", -143, 0.9 + (i - 1) * 1.45, -198.4, 7.5, 1.3, 0.5)
	end
	part(plan, "ShutterBox", "body", -143, 8.3, -198.2, 8.4, 1.2, 0.9)
	part(plan, "BackPipe", "chain", -134, 11.2, -160, 0.8, 0.8, 76, { shape = "cylz" })
	part(plan, "BackLightBox", "neonPearl", -134, 11.7, -150, 2.4, 0.25, 2.4)
	light(plan, "BackHallLight", "BackLightBox", "dim", 0.8, 30)
	part(plan, "BackLaneA", "violet", -128.5, 0.06, -150, 18, 0.1, 0.5)
	part(plan, "BackLaneB", "violet", -134, 0.06, -160, 0.5, 0.1, 76)
	tubeWord(plan, "StoreStencil", "STORE", -134, 6.6, -121.2, 180, 0.9, "stencil", 0.3, 0.2)
end

-- The nine landmark stand-ins outside the west wing -----------------------------------------------------------------------------

-- Candidate points on rings round (cx, cz): `steps` angles on each radius.
local function ringNear(cx: number, cz: number, radii: { number }, steps: number): { { number } }
	local out = {}
	for _, r in radii do
		for i = 0, steps - 1 do
			local a = (i + 0.5) / steps * math.pi * 2
			table.insert(out, { cx + math.cos(a) * r, cz + math.sin(a) * r })
		end
	end
	return out
end

-- Places up to `count` stamps of `template` (scaled to `height`) at the first of `candidates` where the footprint is inside the zone's polygon and clear of
-- every obstacle and of what is already standing; each faces `face` (a point) or `yaw`. Returns how many it placed.
local function fitMeshes(
	plan: any,
	polys: any,
	obstacles: any,
	zone: string,
	template: string,
	height: number,
	candidates: any,
	count: number,
	prefix: string,
	face: any?,
	yaw: number?,
	extra: any?
): number
	local k = WestWingPlan.Kit[template]
	local f = height / k.h
	local placed = 0
	for _, c in candidates do
		if placed < count then
			local fy = yaw or 0
			if face then
				fy = math.deg(math.atan2(face[1] - c[1], face[2] - c[2])) -- the front faces the point
			end
			local foot = VenueBlockout.rectPoly(c[1], c[2], k.w * f, k.d * f, fy)
			local ok = true
			local poly = polys[(extra and extra.polyZone) or zone]
			for _, v in foot do
				ok = ok and VenueBlockout.contains(poly, v[1], v[2]) and VenueLayout.distanceToBoundary(poly, v[1], v[2]) >= 0.3
			end
			for _, ob in obstacles do
				ok = ok and not VenueBlockout.convexOverlap(foot, ob)
			end
			for _, fp in plan.footprints do
				ok = ok and not (fp.zone == zone and (fp.kind == "solid" or fp.kind == "low") and VenueBlockout.convexOverlap(foot, fp.poly))
			end
			if ok then
				placed += 1
				mesh(plan, prefix .. placed, template, c[1], 0, c[2], fy, height, extra)
			end
		end
	end
	return placed
end

local function addLandmarks(plan: any, layout: any, obstacles: any)
	-- the Raceway's start gantry (layout.landmarks.RacewayGantry: 34 x 3 over the fan, y 14..20), hung from the 24-high ceiling
	at("Raceway", "Gantry")
	part(plan, "GantryBeam", "pearl", 172, 17.4, 82, 34, 2.4, 2.4, { yaw = 0 })
	for i = 0, 6 do -- a black and white check: seven black squares on the pearl beam
		part(plan, "GantryCheck" .. i, "ink", 172 - 14.4 + i * 4.8, 17.4, 80.75, 2.4, 2.4, 0.1, { yaw = 0 })
	end
	part(plan, "GantryGlowA", "neonCyan", 172, 16.1, 80.7, 34.4, 0.2, 0.2)
	part(plan, "GantryGlowB", "neonCyan", 172, 18.7, 80.7, 34.4, 0.2, 0.2)
	for side, dx in { -14, 14 } do
		part(plan, "GantryCable" .. side, "chain", 172 + dx, 21.3, 82, 0.15, 5.4, 0.15)
	end

	-- the Sports Court's totem (4 x 4 x 24 at (10, -12), which keeps its collision): a scoreboard head and three ball racks
	at("SportsCourt", "Totem")
	part(plan, "SportsBase", "trim", 10, 0.5, -12, 4.4, 1, 4.4)
	part(plan, "SportsShaft", "body", 10, 9.5, -12, 2.2, 17, 2.2, { shape = "cyl" })
	part(plan, "SportsHead", "navy", 10, 21.2, -12, 7, 4.4, 1.4, { yaw = 45 })
	for _, v in { 2.4, -2.4 } do
		part(plan, "SportsFrame" .. (if v > 0 then "T" else "B"), "neonOrange", 10, 21.2 + v, -12, 7.4, 0.28, 1.7, { yaw = 45 })
	end
	iconCells(plan, "SportsBall", "ball", 10 + 0.6, 21.2, -12 + 0.6, 45, 0.5, { ["#"] = "neonOrange" }, 0.1)
	local polys = VenueBlockout.zonePolygons(layout)
	fitMeshes(
		plan,
		polys,
		obstacles,
		"SportsCourt",
		"BallRack",
		3.6,
		{ { 4, -18 }, { 4, -6 }, { 16, -4 }, { 16, -20 }, { 2, -12 }, { 6, -22 }, { 6, 0 } },
		3,
		"BallRack",
		{ 10, -12 }
	)

	-- the Video Alley's pylon (6 x 26 x 6 at (200, 10), which keeps its collision): black glass with purple rings and lime edges
	at("VideoAlley", "Pylon")
	-- (the blockout box is 26 tall in a 14-high room and pokes through the ceiling; the pylon stops under it)
	part(plan, "VideoShaft", "ink", 200, 6, 10, 4.8, 12, 4.8, { shape = "cyl" })
	for i, y in { 3, 6.5, 10 } do
		part(plan, "VideoRing" .. i, "neonPurple", 200, y, 10, 5.0, 0.3, 5.0, { shape = "cyl" })
	end
	part(plan, "VideoCap", "trim", 200, 12.3, 10, 5.4, 0.6, 5.4, { shape = "cyl" })
	part(plan, "VideoCrown", "neonLime", 200, 12.45, 10, 3.0, 0.3, 3.0, { shape = "cyl" })

	-- the Retro Corner's arch sign (9 x 10 x 9 at (26, y 18..28), hung over the loop) and its CRT cluster (10 x 6 x 10 hung at y 7..13)
	at("RetroCorner", "Sign")
	do
		local o = frame(26, -132, 45)
		local bx, bz = o(0, 0)
		part(plan, "RetroBoard", "navy", bx, 23, bz, 9, 6, 0.8, { yaw = 45 })
		for _, v in { 3.2, -3.2 } do
			local tx, tz = o(0, 0.45)
			part(plan, "RetroTube" .. (if v > 0 then "T" else "B"), "neonSun", tx, 23 + v, tz, 9.4, 0.28, 0.28, { yaw = 45 })
		end
		for side, u in { -4.6, 4.6 } do
			local tx, tz = o(u, 0.45)
			part(plan, "RetroTubeSide" .. side, "neonSun", tx, 23, tz, 0.28, 6.4, 0.28, { yaw = 45 })
		end
		local ix, iz = o(0, 0.5)
		iconCells(plan, "RetroIcon", "crt", ix, 23, iz, 45, 0.85, { ["#"] = "neonSun", s = "neonOrange" }, 0.2)
		local cxp, czp = o(-3.4, -0.1)
		part(plan, "RetroCableA", "chain", cxp, 28, czp, 0.12, 4, 0.12)
		local cxq, czq = o(3.4, -0.1)
		part(plan, "RetroCableB", "chain", cxq, 28, czq, 0.12, 4, 0.12)
	end
	at("RetroCorner", "Cluster")
	mesh(plan, "CRTCluster", "CRTCluster", 0, 7, -146, 0, 6, { hung = true })
	-- beanbags on the floor round it, facing the cluster (the Retro Corner's soft seating)
	fitMeshes(plan, polys, obstacles, "RetroCorner", "Beanbag", 2.6, ringNear(0, -146, { 9, 12, 15 }, 12), 2, "Beanbag", { 0, -146 }, nil, { tint = "Sun" })

	-- the Party Room's sign (20 x 8 at (193, y 12..20) over the glass face) with balloons beside the arch
	at("PartyRoom", "Sign")
	part(plan, "PartyBoard", "navy", 193, 16, -123.2, 18, 5, 0.8, { yaw = 0 })
	for _, v in { 2.6, -2.6 } do
		part(plan, "PartyTube" .. (if v > 0 then "T" else "B"), "neonOrange", 193, 16 + v, -122.7, 18.4, 0.28, 0.28)
	end
	for side, u in { -9.2, 9.2 } do
		part(plan, "PartyTubeSide" .. side, "neonOrange", 193 + u, 16, -122.7, 0.28, 5.4, 0.28)
	end
	iconCells(plan, "PartyBalloons", "balloon", 193, 16, -122.6, 0, 0.55, { ["#"] = "neonPink" }, 0.15)
	part(plan, "PartyCableA", "chain", 185, 24.25, -123.2, 0.12, 11.5, 0.12)
	part(plan, "PartyCableB", "chain", 201, 24.25, -123.2, 0.12, 11.5, 0.12)
	fitMeshes(
		plan,
		polys,
		obstacles,
		"PartyRoom",
		"BalloonCluster",
		5.5,
		{ { 178, -119 }, { 205, -119 }, { 191.5, -118 }, { 170, -119 }, { 212, -120 }, { 184, -117 } },
		3,
		"Balloons",
		{ 190, -150 },
		nil,
		{ low = true, polyZone = "Arcade", tint = "Magenta" } -- the generator's pastel pink, lilac and peach, pulled onto the palette
	)

	-- the Backstage's CHAMPIONS wall (40 x 10 x 2 at (100, y 6..16)): a trophy board with plaques
	at("Backstage", "Wall")
	part(plan, "ChampBoard", "navy", 100, 11, -148.4, 38, 8, 0.8, { yaw = 0 })
	for _, v in { 4.1, -4.1 } do
		part(plan, "ChampTube" .. (if v > 0 then "T" else "B"), "neonMagenta", 100, 11 + v, -147.95, 38.4, 0.28, 0.28)
	end
	for side, u in { -19.2, 19.2 } do
		part(plan, "ChampTubeSide" .. side, "neonMagenta", 100 + u, 11, -147.95, 0.28, 8.4, 0.28)
	end
	for i = 1, 5 do
		part(plan, "ChampPlaque" .. i, "violet", 100 + (i - 3) * 7, 9.6, -147.95, 5.2, 4.2, 0.3, { yaw = 0 })
	end
	iconCells(plan, "ChampTrophy", "trophy", 100, 13.6, -147.8, 0, 0.5, { ["#"] = "neonPeach" }, 0.15)
end

-- Build -------------------------------------------------------------------------------------------------------------------------

local function obstaclesOf(layout: any): { any }
	local obstacles = {}
	for _, s in VenueBlockout.aisleStrips(layout) do
		table.insert(obstacles, VenueBlockout.rectPoly(s.cx, s.cz, s.width, s.len, s.yaw))
	end
	for _, slot in layout.stations or {} do
		table.insert(obstacles, inflate(VenueLayout.slotCorners(layout, slot), 1.5))
	end
	for _, slot in layout.reserved or {} do
		table.insert(obstacles, VenueLayout.slotCorners(layout, slot))
	end
	for _, c in layout.columns or {} do
		table.insert(obstacles, VenueBlockout.rectPoly(c.x, c.z, c.size + 0.4, c.size + 0.4, 0))
	end
	return obstacles
end

function WestWingPlan.build(layout: any): any
	local plan = { parts = {}, meshes = {}, texts = {}, lights = {}, footprints = {}, unplaced = {} }
	plan.sky = SkyClimbPlan.build()
	addSky(plan)
	addBack(plan)
	plan.obstacles = obstaclesOf(layout)
	addLandmarks(plan, layout, plan.obstacles)
	-- parts flagged `skip` are placeholders the plan never builds
	local kept = {}
	for _, p in plan.parts do
		if not p.skip then
			table.insert(kept, p)
		end
	end
	plan.parts = kept
	return plan
end

local function isWing(zone: string): boolean
	return WestWingPlan.Budgets[zone] ~= nil
end

local function zoneParts(plan: any, zone: string?): number
	local n = 0
	for _, p in plan.parts do
		n += if zone == nil or p.zone == zone then 1 else 0
	end
	for _, t in plan.texts do
		n += if zone == nil or t.zone == zone then 1 else 0
	end
	for _, m in plan.meshes do
		if zone == nil or m.zone == zone then
			n += WestWingPlan.Kit[m.template].parts
		end
	end
	return n
end

-- BaseParts the plan makes in `zone`; nil counts the west wing's four rooms; "Landmarks" the nine stand-ins' rooms.
function WestWingPlan.partCount(plan: any, zone: string?): number
	if zone == nil then
		local n = 0
		for z in WestWingPlan.Budgets do
			n += zoneParts(plan, z)
		end
		return n
	elseif zone == "Landmarks" then
		local n = 0
		for _, z in WestWingPlan.LandmarkZones do
			n += zoneParts(plan, z)
		end
		return n
	end
	return zoneParts(plan, zone)
end

function WestWingPlan.lightCount(plan: any, zone: string?): number
	local n = 0
	for _, l in plan.lights do
		if zone == nil then
			n += if isWing(l.zone) then 1 else 0
		else
			n += if l.zone == zone then 1 else 0
		end
	end
	return n
end

-- SurfaceGuis: one for every text.
function WestWingPlan.guiCount(plan: any): number
	return #plan.texts
end

return WestWingPlan
