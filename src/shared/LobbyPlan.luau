--!nonstrict
-- The lobby promenade, the food court and the board cafe (docs/arcade-redesign.md, stage VR6): where every piece goes,
-- as plain data. No instances, no services: the numbers come from the layout, so Lune can test the budgets, the clear
-- floor, the gates and the signs, and src/server/LobbyDress turns the plan into parts and kit meshes (the
-- PrizeHallPlan pattern).
--
-- Coordinates are layout coordinates (x before the staged offset); y is absolute. Angles are degrees: a yaw of 0 faces
-- +z (the lobby side) and 90 faces +x, like a station's. Part shapes, "meshes", "texts" and "lights" work as in
-- Shared/PrizeHallPlan (box, ball, cyl, cylx, cylz). Every part carries its `zone` ("Lobby", "FoodCourt" or "BoardCafe"),
-- which the dresser files it under so the counts can be read per zone.
--
-- The looks (docs/venue-aesthetic-map.md; the daylight family):
--   lobby      a bright mall at dusk: terrazzo, Violet painted metal (was Mall Teal), palms in planters, dusk skylights; the ONLY neon is
--              on the storefront frames (each in its destination's identity colour: amber for the cafe, red for the diner,
--              coral for the Prize Hall, magenta for the photo corner and the Arcade)
--   diner      a retro diner: red vinyl, violet tile, chrome, white, coral and peach neon plates, the giant soft-serve cone
--   boardCafe  cosy: warm wood, rugs, pendant lamps with amber glow, shelves of board-game boxes, the dice sculpture
-- No cream plates anywhere (every sign is a neon plate, SignStyle), no Gold, no real brands.
--
-- Budgets (docs/arcade-redesign.md section 5; the lobby row is the plan's, the food court and the cafe share the
-- west wing's allowance): see Budgets below.

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local VenueLayout = require(script.Parent:FindFirstChild("VenueLayout") or game.ReplicatedStorage.Shared.VenueLayout)
local ArcadeDressPlan = require(script.Parent:FindFirstChild("ArcadeDressPlan") or game.ReplicatedStorage.Shared.ArcadeDressPlan)

local LobbyPlan = {}

LobbyPlan.Zones = { "Lobby", "FoodCourt", "BoardCafe" }
LobbyPlan.Budgets = {
	Lobby = { parts = 500, lights = 8 },
	FoodCourt = { parts = 250, lights = 4 },
	BoardCafe = { parts = 300, lights = 5 },
}
LobbyPlan.GuiBudget = 12 -- SurfaceGuis (the venue had 76 of 90)
LobbyPlan.WallFace = { LobbyNorth = 131.0, CafeNorth = 35.0, FoodEast = -41.0, CafeWest = -239.0 } -- inner faces of the 2-thick walls (the zone boundary is their centre line)

-- BaseParts a stamp of each template makes (the generator splits a model into named parts).
LobbyPlan.MeshParts = { PalmPlanter = 3, PalmPlanterB = 3, SoftServeCone = 3, CafeTableSet = 3, PartyBooth = 4, DinerBooth = 4, Bench = 3, Bin = 3 }

-- Measured on the generated templates (ServerStorage.ArcadeKit, 2026-11-02) then scaled to the height below: the
-- footprint (w across, d deep) of the scaled stamp. The dresser reports the real numbers.
LobbyPlan.Kit = {
	PalmPlanter = { height = 10.5, w = 5.6, d = 5.6 }, -- the pot (the fronds overhang above head height)
	PalmPlanterB = { height = 8.4, w = 7.8, d = 7.4 },
	SoftServeCone = { height = 22, w = 9.2, d = 9.2 },
	CafeTableSet = { height = 4.9, w = 7.7, d = 4.5 },
	PartyBooth = { height = 6.0, w = 7.9, d = 6.0 },
	DinerBooth = { height = 5.2, w = 7.6, d = 5.6 },
}
-- Which parts of a stamp collide (by name prefix; the rest is inert decor): the pots, the table tops, the booths.
LobbyPlan.Collide =
	{ PalmPlanter = { "pot" }, PalmPlanterB = { "planter" }, CafeTableSet = { "table" }, PartyBooth = { "seat", "backrest" }, DinerBooth = { "body" } }
LobbyPlan.Bench = ArcadeDressPlan.Bench
LobbyPlan.Bin = ArcadeDressPlan.Bin

LobbyPlan.Words = { "BOARD CAFE", "FOOD COURT", "PRIZES", "SNACK BAR" }

-- Helpers (the PrizeHallPlan ones) --------------------------------------------------------------------------------------

local function frame(x: number, z: number, yaw: number): (number, number) -> (number, number)
	local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw))
	return function(u: number, w: number): (number, number)
		return x + u * c + w * s, z - u * s + w * c
	end
end

local function at(x: number, z: number, yaw: number): any
	return { f = frame(x, z, yaw), yaw = yaw, x = x, z = z }
end

local Z = "Lobby" -- the zone the next parts belong to

local function put(
	plan: any,
	name: string,
	group: string,
	style: string,
	o: any,
	y: number,
	u: number,
	w: number,
	sx: number,
	sy: number,
	sz: number,
	extra: any?
): any
	local x, z = o.f(u, w)
	local part =
		{ name = name, group = group, zone = Z, style = style, shape = "box", x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, yaw = o.yaw, roll = 0, pitch = 0 }
	for k, v in extra or {} do
		part[k] = v
	end
	table.insert(plan.parts, part)
	return part
end

local function footprint(plan: any, id: string, kind: string, zone: string, cx: number, cz: number, w: number, d: number, yaw: number)
	table.insert(plan.footprints, { id = id, kind = kind, zone = zone, poly = VenueBlockout.rectPoly(cx, cz, w, d, yaw) })
end

local function mesh(plan: any, id: string, template: string, group: string, x: number, z: number, yaw: number, height: number, extra: any?): any
	local m = { id = id, template = template, group = group, zone = Z, x = x, y = 0, z = z, yaw = yaw, height = height }
	for k, v in extra or {} do
		m[k] = v
	end
	table.insert(plan.meshes, m)
	return m
end

local function light(plan: any, id: string, host: string, color: string, brightness: number, range: number)
	table.insert(plan.lights, { id = id, host = host, color = color, brightness = brightness, range = range, zone = Z })
end

-- Pixel icons: every character that is not "." is a lit cell of the style the sign's own map names (`#` the accent).
local ICONS = {
	dice = { "#####", "#o.o#", "#.o.#", "#o.o#", "#####" },
	cone = { "...#...", "..###..", ".#####.", "#######", ".wwwww.", "..www..", "...w..." },
	gift = { ".#...#.", "..#.#..", "#######", "#..w..#", "#..w..#", "#######" },
}
LobbyPlan.Icons = ICONS

-- A sign of its own: a navy lightbox with a neon tube frame in `tube` (the destination's identity colour), the zone's
-- pixel icon and a neon text plate (SignStyle.Boards[board]); not a text label on a plate (quality lessons, row 13).
-- It is built in the frame `o` at depth `w0` (the body's centre), W wide and H tall, centred `cy` above the floor.
local function signBox(
	plan: any,
	id: string,
	group: string,
	o: any,
	w0: number,
	cy: number,
	W: number,
	H: number,
	tube: string,
	icon: string,
	iconStyles: any,
	board: string,
	text: string
)
	put(plan, id .. "_Body", group, "navy", o, cy, 0, w0, W, H, 0.9)
	for _, v in { H / 2 + 0.1, -(H / 2 + 0.1) } do
		put(plan, id .. (if v > 0 then "_TubeTop" else "_TubeBottom"), group, tube, o, cy + v, 0, w0 + 0.5, W + 0.5, 0.28, 0.28)
	end
	for side, u in { -(W / 2 + 0.1), W / 2 + 0.1 } do
		put(plan, id .. "_TubeSide" .. side, group, tube, o, cy, u, w0 + 0.5, 0.28, H + 0.5, 0.28)
	end
	local rows = ICONS[icon]
	local cell = 0.55
	local u0 = -W / 2 + 1.1
	for r, row in rows do
		local v = cy + ((#rows - 1) / 2 - (r - 1)) * cell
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
				local n = last - col + 1
				put(
					plan,
					("%s_Icon%d_%d"):format(id, r, col),
					group,
					iconStyles[ch] or tube,
					o,
					v,
					u0 + (col - 1 + n / 2) * cell,
					w0 + 0.5,
					n * cell - 0.04,
					cell - 0.04,
					0.2
				)
				col = last + 1
			end
		end
	end
	local iconW = #rows[1] * cell
	local p0, p1 = u0 + iconW + 0.8, W / 2 - 0.9
	put(plan, id .. "_Plate", group, "navy", o, cy, (p0 + p1) / 2, w0 + 0.5, p1 - p0, H - 1.0, 0.25)
	table.insert(plan.texts, { part = id .. "_Plate", face = "Back", text = text, board = board, zone = Z })
	return { plateW = p1 - p0, plateH = H - 1.0 }
end

-- A hanging pendant lamp: a cable from the ceiling, a shade and a bulb.
local function pendant(plan: any, id: string, group: string, x: number, z: number, ceiling: number, y: number, shade: string, bulb: string, diameter: number)
	local o = at(x, z, 0)
	put(plan, id .. "_Shade", group, shade, o, y, 0, 0, diameter, 1.1, diameter, { shape = "cyl" })
	put(plan, id .. "_Bulb", group, bulb, o, y - 0.7, 0, 0, diameter * 0.35, diameter * 0.35, diameter * 0.35, { shape = "ball" })
	local top = y + 0.55
	put(plan, id .. "_Cable", group, "chain", o, (top + ceiling) / 2, 0, 0, 0.12, ceiling - top, 0.12)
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

-- The Lobby -------------------------------------------------------------------------------------------------------------------

-- The gates on the lobby's north wall (the layout's own: x, width), each opening into one room. `tube` is the destination's
-- identity colour; `strip` the destination's floor trim colour.
LobbyPlan.Gates = {
	{ id = "Cafe", gate = "BoardCafe", tube = "neonAmber", strip = "wood", light = "amber", sign = true, sy = 19.0 },
	{ id = "Food", gate = "FoodCourt", tube = "neonRed", strip = "dinerRed", light = "red", sign = true, sy = 21.4 },
	{ id = "Prize", gate = "PrizeHall", tube = "neonCoral", strip = "plum", light = "coral", sign = true, sy = 19.2 },
	{ id = "Photo", gate = "Photo", tube = "neonMagenta", strip = "plum", sign = false },
}
LobbyPlan.GateReach = 15 -- studs in front of a gate that stay clear of everything standing

local function addThreshold(plan: any, id: string, gx: number, width: number, near: string, far: string?, led: string?, zNear: number?)
	-- docs/venue-aesthetic-map.md section 5, rule 2: a 6-stud strip across the doorway, the lobby's trim on its lobby half and
	-- the destination's on the other, an LED line of the destination's identity colour between. Laid just above the blockout's aisle marks.
	local o = at(gx, 0, 0)
	local z0 = zNear or 130
	put(plan, id .. "_StripLobby", "Thresholds", near, o, 0.23, 0, z0 + 1.5, width, 0.04, 3)
	if far then
		put(plan, id .. "_StripInside", "Thresholds", far, o, 0.23, 0, z0 - 1.5, width, 0.04, 3)
	end
	if led then
		put(plan, id .. "_Led", "Thresholds", led, o, 0.28, 0, z0, width, 0.05, 0.28) -- 0.28, not 0.25: the strips beside it top out at 0.25, and 0.025 apart z-fights at a distance
	end
end

local function addGate(plan: any, layout: any, g: any)
	local gate = layout.gates[g.gate]
	local W, gx = gate.width, gate.x
	local zf = LobbyPlan.WallFace.LobbyNorth
	local o = at(gx, 0, 0)
	local grp = "Gate_" .. g.id
	local id = g.id
	local postH, headY = 14.9, 14.9
	-- the frame: two posts and a header in Violet (painted metal), the neon tube round the opening
	for side, u in { -(W / 2 + 0.9), W / 2 + 0.9 } do
		put(plan, id .. "_Post" .. side, grp, "paint", o, postH / 2, u, zf + 0.75, 1.6, postH, 1.5)
	end
	put(plan, id .. "_Header", grp, "paint", o, headY, 0, zf + 0.75, W + 3.6, 1.2, 1.5)
	for side, u in { -(W / 2 - 0.14), W / 2 - 0.14 } do
		put(plan, id .. "_TubePost" .. side, grp, g.tube, o, 7.0, u, zf + 0.4, 0.28, 14.0, 0.28)
	end
	put(plan, id .. "_TubeLintel", grp, g.tube, o, 13.86, 0, zf + 0.4, W - 0.28, 0.28, 0.28)
	table.insert(plan.gates, { id = id, gate = g.gate, x = gx, width = W, tube = g.tube })
	-- the destination's look above the opening (each gate is its own: a stepped pediment, a striped awning, tall fins)
	if id == "Cafe" then
		-- cosy: a stepped pediment under the sign, a lantern on each post
		put(plan, id .. "_StepA", grp, "woodDark", o, 22.4, 0, zf + 0.75, 20, 1.2, 1.4)
		put(plan, id .. "_StepB", grp, "woodDark", o, 23.5, 0, zf + 0.75, 12, 1.0, 1.3)
		put(plan, id .. "_StepATube", grp, g.tube, o, 23.05, 0, zf + 1.5, 20.4, 0.2, 0.2)
		put(plan, id .. "_StepBTube", grp, g.tube, o, 24.05, 0, zf + 1.45, 12.4, 0.2, 0.2)
		for side, u in { -(W / 2 + 0.9), W / 2 + 0.9 } do
			put(plan, id .. "_Lantern" .. side, grp, "neonAmber", o, postH + 0.95, u, zf + 0.75, 1.3, 1.3, 1.3, { shape = "ball" })
		end
	elseif id == "Food" then
		-- the diner: a red and white striped awning that pitches down toward the lobby, with a sawtooth valance
		local n, aw = 9, (W + 3.6) / 9
		for k = 1, n do
			local u = -(W + 3.6) / 2 + (k - 0.5) * aw
			local red = k % 2 == 1
			put(plan, ("%s_Awning%d"):format(id, k), grp, if red then "dinerRed" else "white", o, 16.9, u, zf + 1.7, aw - 0.04, 0.25, 3.4, { pitch = 14 })
			put(
				plan,
				("%s_Valance%d"):format(id, k),
				grp,
				if red then "dinerRed" else "white",
				o,
				15.55,
				u,
				zf + 3.35,
				aw * 0.62,
				aw * 0.62,
				0.2,
				{ roll = 45 }
			)
		end
		for side, u in { -(W / 2 + 0.9), W / 2 + 0.9 } do
			put(plan, id .. "_Cap" .. side, grp, "chrome", o, postH + 0.3, u, zf + 0.75, 1.9, 0.5, 1.9)
		end
	elseif id == "Prize" then
		-- warm and bright: two tall fins beside the sign and a row of dashes under it (never chasing bulbs)
		for side, u in { -15.4, 15.4 } do
			put(plan, id .. "_Fin" .. side, grp, "neonCoral", o, 19.6, u, zf + 0.7, 0.5, 8.6, 0.5)
			put(plan, id .. "_FinTip" .. side, grp, "white", o, 24.4, u, zf + 0.7, 1.1, 1.1, 1.1, { shape = "ball" })
		end
		for k = 1, 7 do
			put(plan, ("%s_Dash%d"):format(id, k), grp, "neonCoral", o, 15.95, (k - 4) * 3.1, zf + 0.5, 1.6, 0.22, 0.22)
		end
	end
	-- its sign: the lightbox with the destination's icon
	if g.sign then
		local texts = { Cafe = "BOARD CAFE", Food = "FOOD COURT", Prize = "PRIZES" }
		local icons = { Cafe = "dice", Food = "cone", Prize = "gift" }
		local boards = { Cafe = "cafe", Food = "diner", Prize = "hall" }
		local styles = { Cafe = { o = "neonWhite" }, Food = { w = "neonWhite" }, Prize = { w = "neonWhite" } }
		signBox(plan, id .. "_Sign", grp, o, zf + 0.45, g.sy, 26, 5.4, g.tube, icons[id], styles[id], boards[id], texts[id])
	end
	local host = put(plan, id .. "_GlowHost", grp, "hidden", o, 17, 0, zf + 3, 0.5, 0.5, 0.5, { shape = "ball" })
	if g.light then
		light(plan, id .. "_Glow", host.name, g.light, 1.1, 34)
	end
end

-- Palms and planters, benches and bins along the promenade: each planter is `template`, centre, height, yaw.
LobbyPlan.Planters = {
	{ "Palm1", "PalmPlanter", 56, 141, 11.5, 20 }, -- flank the tunnel lip (the view from the spawn runs between them)
	{ "Palm2", "PalmPlanter", 144, 141, 11.5, -35 },
	{ "Planter3", "PalmPlanterB", -135, 139, 8.4, 180 },
	{ "Planter4", "PalmPlanterB", -36, 139, 8.8, 160 },
	{ "Planter5", "PalmPlanterB", 170, 139, 8.4, 200 },
	{ "Palm6", "PalmPlanter", -224, 139, 12, 70 },
	{ "Planter7", "PalmPlanterB", 233, 140, 9, 150 },
	{ "Palm8", "PalmPlanter", 72, 162, 10.5, 110 }, -- a pair framing the spawn's runner
	{ "Palm9", "PalmPlanter", 128, 162, 10.5, -60 },
	{ "Planter10", "PalmPlanterB", -60, 182, 8.4, 20 },
	{ "Palm11", "PalmPlanter", -150, 182, 11, 300 },
	{ "Planter12", "PalmPlanterB", -212, 174, 8.6, 90 },
	{ "Planter13", "PalmPlanterB", 182, 182, 8.4, 330 },
	{ "Palm14", "PalmPlanter", 212, 172, 11, 200 },
}
LobbyPlan.Benches = { -212, -150, -120, -50, -22, 40, 157, 184 } -- against the north wall between the gates, facing the promenade
LobbyPlan.Bins = { -142, -30, 148 }
LobbyPlan.Skylights = { -190, -110, -30, 50, 150, 210 } -- centre x of each (24 x 15), over z 160
LobbyPlan.Runner = { x0 = 93, x1 = 107, z0 = 133, z1 = 176 }
LobbyPlan.Spawn = { x = 100, z = 170, half = 6 }

local function addLobby(plan: any, layout: any)
	Z = "Lobby"
	local sp = layout.spawn
	-- the floor: terrazzo (the dresser recolours the blockout floor); a welcome runner from the spawn to the tunnel lip with chevrons
	local r = LobbyPlan.Runner
	local rc, rl = (r.x0 + r.x1) / 2, r.z1 - r.z0
	put(plan, "Runner", "Floor", "carpet", at(rc, (r.z0 + r.z1) / 2, 0), 0.24, 0, 0, r.x1 - r.x0, 0.04, rl)
	for side, u in { -(r.x1 - r.x0) / 2 + 0.35, (r.x1 - r.x0) / 2 - 0.35 } do
		put(plan, "RunnerEdge" .. side, "Floor", "paint", at(rc, (r.z0 + r.z1) / 2, 0), 0.29, u, 0, 0.5, 0.04, rl) -- 0.29: the runner tops out at 0.26
	end
	for k = 0, 4 do
		local zc = 142 + k * 7
		for side, sgn in { -1, 1 } do
			put(plan, ("Chevron%d_%d"):format(k, side), "Floor", "magentaFlat", at(rc + sgn * 2.1, zc, 0), 0.275, 0, 0, 4.6, 0.04, 0.7, { yaw = -sgn * 38 })
		end
	end
	-- the compass inlay round the spawn
	local c = at(sp.x, sp.z, 0)
	put(plan, "Compass_Ring", "Floor", "paint", c, 0.28, 0, 0, 19.4, 0.04, 19.4, { shape = "cyl" })
	put(plan, "Compass_Disc", "Floor", "terrazzoDark", c, 0.3, 0, 0, 17.8, 0.04, 17.8, { shape = "cyl" })
	put(plan, "Compass_Core", "Floor", "paint", c, 0.32, 0, 0, 9.0, 0.04, 9.0, { shape = "cyl" })
	put(plan, "Compass_NS", "Floor", "magentaFlat", c, 0.36, 0, 0, 0.9, 0.04, 17.4)
	put(plan, "Compass_EW", "Floor", "magentaFlat", c, 0.39, 0, 0, 17.4, 0.04, 0.9) -- the bars cross at the centre: each 0.03 above the last
	put(plan, "Compass_D1", "Floor", "terrazzo", at(sp.x, sp.z, 45), 0.42, 0, 0, 0.7, 0.04, 12.5)
	put(plan, "Compass_D2", "Floor", "terrazzo", at(sp.x, sp.z, -45), 0.45, 0, 0, 0.7, 0.04, 12.5)
	-- hairline grout between 20-stud tiles: the terrazzo reads as laid slabs, not one white sheet
	for k = -11, 11 do
		put(plan, "Grout" .. (k + 12), "Floor", "terrazzoDark", at(k * 20, 160, 0), 0.21, 0, 0, 0.18, 0.04, 58)
	end
	-- two promenade lines, broken where the runner crosses them
	for side, line in { { 157.2, "paint", 1.2 }, { 159.2, "terrazzoDark", 0.6 } } do
		put(plan, ("Line%d_West"):format(side), "Floor", line[2], at(-60.5, line[1], 0), 0.24, 0, 0, 301, 0.04, line[3])
		put(plan, ("Line%d_East"):format(side), "Floor", line[2], at(169.5, line[1], 0), 0.24, 0, 0, 111, 0.04, line[3])
	end

	-- the gates and their thresholds
	plan.gates = {}
	for _, g in LobbyPlan.Gates do
		addGate(plan, layout, g)
		local gate = layout.gates[g.gate]
		if g.id == "Prize" then
			-- the hall is raised: two risers of 0.6 sit on its lobby side (z 131 to 133.5), so the strip starts beyond them
			addThreshold(plan, "Prize", gate.x, gate.width, "paint", nil, "neonCoral", 134.2)
		else
			addThreshold(plan, g.id, gate.x, gate.width, "paint", g.strip, g.tube, 130)
		end
	end
	-- the tunnel lip (the Arcade's threshold): the facade arch is VR4's; the floor carries the lobby's violet, the Arcade's carpet and the lip's magenta line
	local lip = layout.gates.Arcade
	addThreshold(plan, "Lip", lip.x, lip.width, "paint", "carpet", "neonMagenta", 130)

	-- the sky: six dusk skylights under the ceiling (lavender to peach), each framed in violet with a cross of mullions
	for k, x in LobbyPlan.Skylights do
		local o = at(x, 160, 0)
		local y = 31.85
		put(plan, ("Sky%d_Lav"):format(k), "Skylights", "skyLav", o, y, 0, -3.8, 24, 0.12, 7.4)
		put(plan, ("Sky%d_Peach"):format(k), "Skylights", "skyPeach", o, y, 0, 3.8, 24, 0.12, 7.4)
		for side, w in { -7.7, 7.7 } do
			put(plan, ("Sky%d_FrameZ%d"):format(k, side), "Skylights", "paint", o, y - 0.08, 0, w, 24.8, 0.3, 0.5)
		end
		for side, u in { -12.2, 12.2 } do
			put(plan, ("Sky%d_FrameX%d"):format(k, side), "Skylights", "paint", o, y - 0.08, u, 0, 0.5, 0.3, 15.4)
		end
		put(plan, ("Sky%d_MullionZ"):format(k), "Skylights", "paint", o, y - 0.06, 0, 0, 24, 0.24, 0.35)
		put(plan, ("Sky%d_MullionX"):format(k), "Skylights", "paint", o, y - 0.06, 0, 0, 0.35, 0.24, 15)
	end
	-- fills: warm white, shadowless (a 4000 K feel at dusk)
	for k, x in { -150, -50, 50, 150 } do
		local host = put(plan, "Fill" .. k .. "_Host", "Lights", "hidden", at(x, 150, 0), 27, 0, 0, 0.5, 0.5, 0.5, { shape = "ball" })
		light(plan, "Fill" .. k, host.name, "warm", 0.85, 70)
	end
	local sh = put(plan, "Spawn_Host", "Lights", "hidden", at(sp.x, sp.z, 0), 27, 0, 0, 0.5, 0.5, 0.5, { shape = "ball" })
	light(plan, "Spawn_Fill", sh.name, "warm", 0.8, 60)

	-- planters, benches and bins
	local cfgB, cfgN = LobbyPlan.Bench, LobbyPlan.Bin
	for _, p in LobbyPlan.Planters do
		local k = LobbyPlan.Kit[p[2]]
		mesh(plan, p[1], p[2], "Planters", p[3], p[4], p[6], p[5])
		footprint(plan, p[1], "solid", "Lobby", p[3], p[4], k.w, k.d, p[6])
	end
	for n, x in LobbyPlan.Benches do
		local z = 131.15 + cfgB.depth / 2
		mesh(plan, "Bench" .. n, cfgB.template, "Furniture", x, z, 0, cfgB.height) -- backs to the wall, faces the promenade
		footprint(plan, "Bench" .. n, "bench", "Lobby", x, z, cfgB.width, cfgB.depth, 0)
	end
	for n, x in LobbyPlan.Bins do
		local z = 131.15 + cfgN.depth / 2
		mesh(plan, "Bin" .. n, cfgN.template, "Furniture", x, z, 0, cfgN.height)
		footprint(plan, "Bin" .. n, "bin", "Lobby", x, z, cfgN.width, cfgN.depth, 0)
	end

	-- wayfinding blades: one over the approach to each storefront, double-sided so they read along the promenade
	-- (each faces east and west), with the destination's icon, colour and name
	plan.blades = {}
	local blades = {
		{ "Cafe", "BOARD CAFE", "cafe", "neonAmber", "dice", { o = "neonWhite" }, "wood", "step", 17 },
		{ "Food", "FOOD COURT", "diner", "neonRed", "cone", { w = "neonWhite" }, "dinerRed", "pill", 21 },
		{ "Prize", "PRIZES", "hall", "neonCoral", "gift", { w = "neonWhite" }, "plum", "stub", 15 },
	}
	for _, b in blades do
		local gate = layout.gates[({ Cafe = "BoardCafe", Food = "FoodCourt", Prize = "PrizeHall" })[b[1]]]
		local id = "Blade_" .. b[1]
		local o = at(gate.x, 150, 90)
		local W, H, cy = b[9], 3.8, 20
		-- the body: the pill has round ends, the step a crown, the stub two end bars; every one a navy lightbox with a neon tube frame
		local grp = id
		if b[8] == "pill" then
			put(plan, id .. "_Body", grp, "navy", o, cy, 0, 0, W - H, H, 0.7)
			for side, u in { -(W - H) / 2, (W - H) / 2 } do
				put(plan, id .. "_Cap" .. side, grp, "navy", o, cy, u, 0, H, H, 0.7, { shape = "cylz" })
				put(plan, id .. "_CapTube" .. side, grp, b[4], o, cy, u, 0, H + 0.4, H + 0.4, 0.2, { shape = "cylz" })
			end
			put(plan, id .. "_TubeTop", grp, b[4], o, cy + H / 2 + 0.1, 0, 0, W - H, 0.26, 0.26)
			put(plan, id .. "_TubeBottom", grp, b[4], o, cy - H / 2 - 0.1, 0, 0, W - H, 0.26, 0.26)
		else
			put(plan, id .. "_Body", grp, "navy", o, cy, 0, 0, W, H, 0.7)
			for _, v in { H / 2 + 0.1, -(H / 2 + 0.1) } do
				put(plan, id .. (if v > 0 then "_TubeTop" else "_TubeBottom"), grp, b[4], o, cy + v, 0, 0.1, W + 0.5, 0.26, 0.26)
			end
			for side, u in { -(W / 2 + 0.1), W / 2 + 0.1 } do
				put(plan, id .. "_TubeSide" .. side, grp, b[4], o, cy, u, 0.1, 0.26, H + 0.5, 0.26)
			end
			if b[8] == "step" then
				put(plan, id .. "_Crown", grp, "woodDark", o, cy + H / 2 + 0.75, 0, 0, W - 5, 1.2, 0.6)
				put(plan, id .. "_CrownTube", grp, b[4], o, cy + H / 2 + 1.45, 0, 0.1, W - 4.6, 0.2, 0.2)
			else
				for side, u in { -(W / 2 + 0.7), W / 2 + 0.7 } do
					put(plan, id .. "_End" .. side, grp, "plum", o, cy, u, 0, 0.9, H + 0.9, 0.7)
				end
			end
		end
		-- the icon, then the plate with the name (both faces: the blade is turned to face east and west)
		local rows = ICONS[b[5]]
		local cell = 0.5
		local u0 = -W / 2 + (if b[8] == "pill" then 1.7 else 1.1)
		for rr, row in rows do
			local v = cy + ((#rows - 1) / 2 - (rr - 1)) * cell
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
					local n = last - col + 1
					for _, w in { 0.4, -0.4 } do
						put(
							plan,
							("%s_Icon%d_%d_%s"):format(id, rr, col, if w > 0 then "F" else "B"),
							grp,
							b[6][ch] or b[4],
							o,
							v,
							u0 + (col - 1 + n / 2) * cell,
							w,
							n * cell - 0.04,
							cell - 0.04,
							0.2
						)
					end
					col = last + 1
				end
			end
		end
		local iconW = #rows[1] * cell
		local p0, p1 = u0 + iconW + 0.7, W / 2 - (if b[8] == "pill" then 2.2 else 0.9)
		for _, face in { "Front", "Back" } do
			put(plan, id .. "_Plate" .. face, grp, "navy", o, cy, (p0 + p1) / 2, if face == "Back" then 0.45 else -0.45, p1 - p0, H - 0.9, 0.25)
			table.insert(plan.texts, { part = id .. "_Plate" .. face, face = face, text = b[2], board = b[3], zone = Z })
		end
		-- two chains to the ceiling
		local ceiling = layout.ceilingY.Lobby
		for side, u in { -(W / 2 - 3), W / 2 - 3 } do
			local top = cy + H / 2 + (if b[8] == "step" then 1.35 else 0.1)
			put(plan, id .. "_Chain" .. side, grp, "chain", o, (top + ceiling) / 2, u, 0, 0.2, ceiling - top, 0.2)
		end
		table.insert(plan.blades, { id = id, text = b[2], x = gate.x, z = 150, y = cy, width = W, height = H, yaw = 90, ceiling = ceiling })
	end
end

-- The Food Court ------------------------------------------------------------------------------------------------------------------------

LobbyPlan.Counter = { x0 = -49.8, x1 = -45.8, front = -49.2, z0 = 43, z1 = 73, top = 4.2 } -- the blockout's SnackCounter box is the collider (x -50 to -46, z 43 to 73, 4 high)
LobbyPlan.Booths = { { z = 76, x = -125 }, { z = 114, x = -125 } } -- pairs of diner seats facing across a table, against the west wall
LobbyPlan.DinerTables = { { -52, 118 }, { -58, 100 }, { -110, 100 }, { -114, 120 } }
LobbyPlan.Checker = { cx = -88, cz = 98, cols = 8, rows = 6, tile = 5 }

local function addFood(plan: any, layout: any)
	Z = "FoodCourt"
	local extras = VenueBlockout.extras(layout)
	local ceiling = layout.ceilingY.FoodCourt
	local C = LobbyPlan.Counter
	local len = C.z1 - C.z0
	local zc = (C.z0 + C.z1) / 2
	local o = at(0, zc, 0)
	-- the counter: red vinyl panels with a white stripe, a chrome edge, a violet top and a footrail; closed ends reach the wall
	put(plan, "Counter_Body", "Counter", "dinerRed", o, 1.95, -47.6, 0, 3.2, 3.1, len)
	put(plan, "Counter_Stripe", "Counter", "white", o, 2.0, -49.25, 0, 0.1, 0.9, len)
	for k = 1, 4 do
		put(plan, "Counter_Seam" .. k, "Counter", "dinerRedDark", o, 1.95, -49.24, -len / 2 + k * len / 5, 0.08, 3.0, 0.14)
	end
	put(plan, "Counter_Edge", "Counter", "chrome", o, 3.85, -47.8, 0, 4.1, 0.3, len + 0.1)
	put(plan, "Counter_Top", "Counter", "tile", o, 4.1, -47.8, 0, 3.9, 0.25, len)
	put(plan, "Counter_Footrail", "Counter", "chrome", o, 1.1, -49.6, 0, 0.34, 0.34, len - 1, { shape = "cylx", yaw = 90 })
	put(plan, "Counter_CapNorth", "Counter", "dinerRed", at(-45.5, C.z0 - 0.4, 0), 2.1, 0, 0, 9.0, 4.2, 0.8, { collide = true })
	put(plan, "Counter_CapSouth", "Counter", "dinerRed", at(-45.5, C.z1 + 0.4, 0), 2.1, 0, 0, 9.0, 4.2, 0.8, { collide = true })
	-- on the counter: napkin boxes, sauce bottles and a soft-serve machine at the north end
	for k = 1, 3 do
		local zz = C.z0 + 5 + (k - 1) * 10
		put(plan, "Napkins" .. k, "Counter", "chrome", at(-47.4, zz, 0), 4.55, 0, 0, 1.0, 0.7, 1.4)
		put(plan, "SauceRed" .. k, "Counter", "dinerRed", at(-47.9, zz + 1.6, 0), 4.7, 0, 0, 0.5, 1.0, 0.5, { shape = "cyl" })
		put(plan, "SauceYellow" .. k, "Counter", "mustard", at(-47.1, zz + 1.9, 0), 4.7, 0, 0, 0.5, 1.0, 0.5, { shape = "cyl" })
	end
	put(plan, "Machine_Body", "Counter", "chrome", at(-47.4, C.z0 + 1.6, 0), 5.7, 0, 0, 2.6, 3.2, 2.2)
	put(plan, "Machine_Top", "Counter", "dinerRed", at(-47.4, C.z0 + 1.6, 0), 7.6, 0, 0, 2.8, 0.6, 2.4)
	put(plan, "Machine_Spout", "Counter", "white", at(-48.4, C.z0 + 1.6, 0), 5.2, 0, 0, 0.5, 0.6, 0.5, { shape = "cyl" })
	-- the back bar against the east wall: a low cabinet, two shelves of cups and jars
	put(plan, "BackBar_Wall", "BackBar", "plaster", at(-41.15, zc, 0), 8.3, 0, 0, 0.2, 16.6, len) -- mint tile up the wall behind the bar, so the diner is bright against the hall's plum wall
	put(plan, "BackBar_Cabinet", "BackBar", "dinerRedDark", at(-42.5, zc, 0), 1.7, 0, 0, 3.0, 3.2, len - 6)
	put(plan, "BackBar_Top", "BackBar", "chrome", at(-42.5, zc, 0), 3.4, 0, 0, 3.2, 0.25, len - 5.8)
	for k, y in { 6.0, 8.4 } do
		put(plan, "BackBar_Shelf" .. k, "BackBar", "white", at(-41.9, zc, 0), y, 0, 0, 1.6, 0.25, len - 8)
		for j = 1, 4 do
			local zz = zc - (len - 10) / 2 + (j - 0.5) * (len - 10) / 4
			local style = ({ "dinerRed", "tile", "white", "mustard" })[(j + k) % 4 + 1]
			put(plan, ("BackBar_Item%d_%d"):format(k, j), "BackBar", style, at(-41.9, zz, 0), y + 0.65, 0, 0, 0.9, 1.0, 0.9, { shape = "cyl" })
		end
	end
	-- the SNACK BAR sign over it: a lightbox with a red neon tube, a peach inner line and the cone icon
	local so = at(LobbyPlan.WallFace.FoodEast, zc, 270)
	signBox(plan, "SnackSign", "SnackSign", so, 0.45, 13.6, 18, 4.6, "neonRed", "cone", { w = "neonWhite" }, "diner", "SNACK BAR")
	local peachTube = "neonPeach"
	put(plan, "SnackSign_TealTop", "SnackSign", peachTube, so, 13.6 + 2.3 - 0.25, 0, 0.95, 17.4, 0.14, 0.14)
	put(plan, "SnackSign_TealBottom", "SnackSign", peachTube, so, 13.6 - 2.3 + 0.25, 0, 0.95, 17.4, 0.14, 0.14)
	local sh = put(plan, "Counter_WashHost", "SnackSign", "hidden", at(-46.5, zc, 0), 11, 0, 0, 0.5, 0.5, 0.5, { shape = "ball" })
	light(plan, "Counter_Wash", sh.name, "red", 1.0, 30)

	-- the six stools (the blockout's SnackStool1..6 seats stay, invisible, and keep their names and the SnackStool attribute): a chrome pole, a base and a red vinyl cushion
	plan.stools = {}
	for _, s in extras.stools do
		local n = string.match(s.name, "(%d+)$")
		local so2 = at(s.x, s.z, 0)
		put(plan, "Stool" .. n .. "_Base", "Stools", "chrome", so2, 0.1, 0, 0, 1.9, 0.2, 1.9, { shape = "cyl" })
		put(plan, "Stool" .. n .. "_Pole", "Stools", "chrome", so2, 1.6, 0, 0, 0.36, 3.0, 0.36, { shape = "cyl" })
		put(plan, "Stool" .. n .. "_Cushion", "Stools", "dinerRed", so2, 3.2, 0, 0, 2.1, 0.44, 2.1, { shape = "cyl" })
		put(plan, "Stool" .. n .. "_Rim", "Stools", "chrome", so2, 2.95, 0, 0, 2.25, 0.12, 2.25, { shape = "cyl" })
		table.insert(plan.stools, { name = s.name, x = s.x, z = s.z })
	end
	footprint(plan, "Counter", "solid", "FoodCourt", (C.x0 + C.x1) / 2, zc, C.x1 - C.x0, len, 0)

	-- the giant soft-serve cone: the landmark, at the blockout's own spot, with a collider on its pedestal and a lit red ring
	local cone
	for _, lm in VenueBlockout.landmarks(layout) do
		if lm.name == "SoftServeCone" then
			cone = lm
		end
	end
	local ck = LobbyPlan.Kit.SoftServeCone
	mesh(plan, "Cone", "SoftServeCone", "Cone", cone.x, cone.z, 0, ck.height)
	put(plan, "Cone_Collider", "Cone", "hidden", at(cone.x, cone.z, 0), 2, 0, 0, ck.w - 0.4, 4, ck.d - 0.4, { shape = "cyl", collide = true })
	put(plan, "Cone_Ring", "Cone", "neonRed", at(cone.x, cone.z, 0), 0.07, 0, 0, ck.w + 1.4, 0.1, ck.w + 1.4, { shape = "cyl" })
	local ch = put(plan, "Cone_Lamp", "Cone", "hidden", at(cone.x, cone.z, 0), 15, 0, 0, 0.5, 0.5, 0.5, { shape = "ball" })
	light(plan, "Cone_Glow", ch.name, "pink", 1.1, 34)
	footprint(plan, "Cone", "solid", "FoodCourt", cone.x, cone.z, ck.w, ck.d, 0)
	plan.cone = { x = cone.x, z = cone.z }

	-- diner booths along the west wall: two red-and-white seats facing across a table
	local bk = LobbyPlan.Kit.DinerBooth
	for n, b in LobbyPlan.Booths do
		local zA, zB = b.z - 6, b.z + 6
		mesh(plan, "BoothA" .. n, "DinerBooth", "Booths", b.x, zA, 0, bk.height)
		mesh(plan, "BoothB" .. n, "DinerBooth", "Booths", b.x, zB, 180, bk.height)
		put(plan, "BoothTable" .. n, "Booths", "tile", at(b.x, b.z, 0), 2.9, 0, 0, 5.2, 0.3, 4.6)
		put(plan, "BoothTableEdge" .. n, "Booths", "chrome", at(b.x, b.z, 0), 2.74, 0, 0, 5.4, 0.12, 4.8)
		put(plan, "BoothTablePost" .. n, "Booths", "chrome", at(b.x, b.z, 0), 1.4, 0, 0, 0.6, 2.8, 0.6, { shape = "cyl" })
		put(plan, "BoothNapkins" .. n, "Booths", "chrome", at(b.x - 1.4, b.z, 0), 3.3, 0, 0, 0.9, 0.6, 1.2)
		put(plan, "BoothSauce" .. n, "Booths", "dinerRed", at(b.x + 1.2, b.z + 0.6, 0), 3.5, 0, 0, 0.45, 0.9, 0.45, { shape = "cyl" })
		footprint(plan, "Booth" .. n, "solid", "FoodCourt", b.x, b.z, bk.w, bk.d * 2 + 6.4, 0)
		pendant(plan, "BoothLamp" .. n, "Booths", b.x, b.z, ceiling, 17, "dinerRed", "neonRed", 3.4)
	end
	light(plan, "Booth_Wash", "BoothLamp1_Shade", "red", 1.0, 28)

	-- four round tables with three stools each (checker floor under the middle of the room)
	for n, t in LobbyPlan.DinerTables do
		local to = at(t[1], t[2], 0)
		put(plan, "DTable" .. n .. "_Top", "Tables", "tile", to, 3.1, 0, 0, 4.4, 0.3, 4.4, { shape = "cyl" })
		put(plan, "DTable" .. n .. "_Edge", "Tables", "chrome", to, 2.92, 0, 0, 4.6, 0.12, 4.6, { shape = "cyl" })
		put(plan, "DTable" .. n .. "_Post", "Tables", "chrome", to, 1.5, 0, 0, 0.5, 3.0, 0.5, { shape = "cyl" })
		put(plan, "DTable" .. n .. "_Base", "Tables", "chrome", to, 0.1, 0, 0, 2.2, 0.2, 2.2, { shape = "cyl" })
		put(plan, "DTable" .. n .. "_Sauce", "Tables", if n % 2 == 0 then "mustard" else "dinerRed", to, 3.6, 0.5, 0.3, 0.45, 0.9, 0.45, { shape = "cyl" })
		for k = 0, 2 do
			local a = math.rad(90 + k * 120 + n * 25)
			local so3 = at(t[1] + math.cos(a) * 3.4, t[2] + math.sin(a) * 3.4, 0)
			put(
				plan,
				("DTable%d_Stool%d"):format(n, k),
				"Tables",
				if (n + k) % 2 == 0 then "dinerRed" else "tile",
				so3,
				2.2,
				0,
				0,
				1.8,
				0.4,
				1.8,
				{ shape = "cyl" }
			)
			put(plan, ("DTable%d_StoolPole%d"):format(n, k), "Tables", "chrome", so3, 1.0, 0, 0, 0.3, 2.0, 0.3, { shape = "cyl" })
		end
		footprint(plan, "DTable" .. n, "solid", "FoodCourt", t[1], t[2], 9.2, 9.2, 0)
	end
	pendant(plan, "TableLamp1", "Tables", -58, 100, ceiling, 18, "tile", "neonRed", 3)
	pendant(plan, "TableLamp2", "Tables", -110, 110, ceiling, 18, "dinerRed", "neonRed", 3)
	light(plan, "Tables_Wash", "TableLamp2_Shade", "warm", 0.95, 32)

	-- the checker floor: violet tiles on the white tile floor, in a patch under the middle of the room
	local ck2 = LobbyPlan.Checker
	for i = 1, ck2.cols do
		for j = 1, ck2.rows do
			if (i + j) % 2 == 0 then
				local x = ck2.cx + (i - (ck2.cols + 1) / 2) * ck2.tile
				local z = ck2.cz + (j - (ck2.rows + 1) / 2) * ck2.tile
				put(plan, ("Checker_%d_%d"):format(i, j), "Floor", "checker", at(x, z, 0), 0.04, 0, 0, ck2.tile, 0.04, ck2.tile)
			end
		end
	end
	-- the wainscot: a violet tile band with a chrome cap along the west and south walls
	local ceilingStyle = "tile"
	put(plan, "Wainscot_WestA", "Walls", ceilingStyle, at(-128.9, 74, 0), 2.6, 0, 0, 0.2, 5.2, 28)
	put(plan, "Wainscot_WestB", "Walls", ceilingStyle, at(-128.9, 116, 0), 2.6, 0, 0, 0.2, 5.2, 26)
	put(plan, "WainscotCap_WestA", "Walls", "chrome", at(-128.85, 74, 0), 5.3, 0, 0, 0.3, 0.2, 28)
	put(plan, "WainscotCap_WestB", "Walls", "chrome", at(-128.85, 116, 0), 5.3, 0, 0, 0.3, 0.2, 26)
	-- the doors: Door A to the Prize Hall (the diner's red and the hall's coral share a frame, rule 5) and the cafe door
	local da = layout.gates.DoorA
	local dxo = at(-40, da.z, 0)
	for side, dz in { -(da.width / 2 - 0.14), da.width / 2 - 0.14 } do
		put(plan, "DoorA_Tube" .. side, "Doors", "neonCoral", dxo, 7.0, -1.2, dz, 0.28, 14.0, 0.28)
	end
	put(plan, "DoorA_Lintel", "Doors", "neonCoral", dxo, 13.86, -1.2, 0, 0.28, 0.28, da.width - 0.28)
	put(plan, "DoorA_FloorRed", "Doors", "neonRed", dxo, 0.06, -4.2, 0, 0.26, 0.05, da.width)
	local cd = { x = -130, z = 95, width = 14 }
	for _, side in { { "Red", "neonRed", -128.86 }, { "Amber", "neonAmber", -131.14 } } do
		for n, dz in { -(cd.width / 2 - 0.14), cd.width / 2 - 0.14 } do
			put(plan, "CafeDoor_Tube" .. side[1] .. n, "Doors", side[2], at(side[3], cd.z, 0), 7.0, 0, dz, 0.28, 14.0, 0.28)
		end
		put(plan, "CafeDoor_Lintel" .. side[1], "Doors", side[2], at(side[3], cd.z, 0), 13.86, 0, 0, 0.28, 0.28, cd.width - 0.28)
	end
end

-- The Board Cafe ---------------------------------------------------------------------------------------------------------------------------

LobbyPlan.Shelves = { { "ShelfA", -210 }, { "ShelfB", -168 } } -- x centres on the north wall
LobbyPlan.TableSets = { { "TableSet1", -226, 121 }, { "TableSet2", -149, 121 }, { "TableSet3", -151, 50 }, { "TableSet4", -229, 52 } }

local PIPS = {
	{ { 0, 0 } },
	{ { -0.5, -0.5 }, { 0.5, 0.5 } },
	{ { -0.5, -0.5 }, { 0, 0 }, { 0.5, 0.5 } },
	{ { -0.5, -0.5 }, { 0.5, -0.5 }, { -0.5, 0.5 }, { 0.5, 0.5 } },
	{ { -0.5, -0.5 }, { 0.5, -0.5 }, { 0, 0 }, { -0.5, 0.5 }, { 0.5, 0.5 } },
	{ { -0.5, -0.6 }, { -0.5, 0 }, { -0.5, 0.6 }, { 0.5, -0.6 }, { 0.5, 0 }, { 0.5, 0.6 } },
}

local function lcg(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

local function addCafe(plan: any, layout: any)
	Z = "BoardCafe"
	local ceiling = layout.ceilingY.BoardCafe
	-- the three rugs, one under each game's three tables, centred on them; the lamp hangs over the middle
	local sums = {}
	for _, s in layout.stations do
		if s.zone == "BoardCafe" then
			local c = sums[s.gameType] or { x = 0, z = 0, n = 0 }
			c.x += s.cf.x
			c.z += s.cf.z
			c.n += 1
			sums[s.gameType] = c
		end
	end
	plan.rugs = {}
	local rugs = {
		{ "Checkers", "terracotta", "terrazzoDark", "woodDark" },
		{ "Mancala", "mustard", "terracotta", "woodDark" },
		{ "FourInRow", "oat", "wood", "terracotta" },
	}
	for _, r in rugs do
		local c = sums[r[1]]
		local cx, cz = c.x / c.n, c.z / c.n
		local o = at(cx, cz, 0)
		local id = "Rug_" .. r[1]
		put(plan, id .. "_Outer", "Rugs", r[2], o, 0.05, 0, 0, 34, 0.06, 34, { shape = "cyl" })
		put(plan, id .. "_Ring", "Rugs", r[3], o, 0.08, 0, 0, 29.4, 0.06, 29.4, { shape = "cyl" })
		put(plan, id .. "_Field", "Rugs", r[2], o, 0.1, 0, 0, 25.8, 0.06, 25.8, { shape = "cyl" })
		put(plan, id .. "_Core", "Rugs", r[4], o, 0.12, 0, 0, 10.6, 0.06, 10.6, { shape = "cyl" })
		table.insert(plan.rugs, { name = r[1], x = cx, z = cz, radius = 17 })
		-- the game's pattern in the middle, so the three rugs read apart
		if r[1] == "Checkers" then
			put(plan, id .. "_Board", "Rugs", "oat", o, 0.15, 0, 0, 8.4, 0.05, 8.4)
			for i = 1, 4 do
				for j = 1, 4 do
					if (i + j) % 2 == 0 then
						put(plan, ("%s_Sq%d%d"):format(id, i, j), "Rugs", "woodDark", o, 0.18, (i - 2.5) * 2.1, (j - 2.5) * 2.1, 2.0, 0.05, 2.0)
					end
				end
			end
		elseif r[1] == "Mancala" then
			for k = 0, 5 do
				local a = math.rad(k * 60 + 30)
				put(plan, ("%s_Pit%d"):format(id, k), "Rugs", "terracotta", o, 0.15, math.cos(a) * 3.5, math.sin(a) * 3.5, 2.0, 0.05, 2.0, { shape = "cyl" })
			end
			put(plan, id .. "_Store", "Rugs", "woodDark", o, 0.15, 0, 0, 2.6, 0.05, 2.6, { shape = "cyl" })
		else
			for i = 1, 3 do
				for j = 1, 3 do
					put(
						plan,
						("%s_Disc%d%d"):format(id, i, j),
						"Rugs",
						if (i + j) % 2 == 0 then "mustard" else "terracotta",
						o,
						0.15,
						(i - 2) * 2.4,
						(j - 2) * 2.4,
						1.9,
						0.05,
						1.9,
						{ shape = "cyl" }
					)
				end
			end
		end
		pendant(plan, "Lamp_" .. r[1], "Lamps", cx, cz, ceiling, 15.5, "wood", "neonAmber", 4.4)
		light(plan, "Lamp_" .. r[1] .. "_Glow", "Lamp_" .. r[1] .. "_Shade", "amber", 1.0, 36)
	end

	-- the dice sculpture in the north-west corner: three stacked dice with pips on the faces that look into the room
	local dice
	for _, lm in VenueBlockout.landmarks(layout) do
		if lm.name == "StackedDice" then
			dice = lm
		end
	end
	local dx, dz = dice.x, dice.z
	local sizes, styles, pipStyles = { 8.4, 6.6, 5.0 }, { "woodDark", "mustard", "terracotta" }, { "oat", "woodDark", "oat" }
	local yaws = { 0, -24, 30 }
	local offsets = { { 0, 0 }, { 0.3, 0.2 }, { -0.2, 0.3 } }
	local faces = { { 4, 3 }, { 5, 2 }, { 6, 3 } } -- the pips on the face toward +z and the face toward +x
	local base = 0
	for k, s in sizes do
		local o = at(dx + offsets[k][1], dz + offsets[k][2], yaws[k])
		local cy = base + s / 2
		put(plan, "Die" .. k, "Dice", styles[k], o, cy, 0, 0, s, s, s)
		local ox = at(dx + offsets[k][1], dz + offsets[k][2], yaws[k] + 90)
		for _, face in { { o, faces[k][1] }, { ox, faces[k][2] } } do
			for i, p in PIPS[face[2]] do
				put(
					plan,
					("Die%d_Pip%d_%d"):format(k, face[2], i),
					"Dice",
					pipStyles[k],
					face[1],
					cy + p[2] * s * 0.7,
					p[1] * s * 0.7,
					s / 2 + 0.04,
					s * 0.17,
					s * 0.17,
					0.1,
					{ shape = "cylz" }
				)
			end
		end
		if k == 3 then
			put(plan, "Die3_PipTop", "Dice", pipStyles[k], o, base + s + 0.04, 0, 0, s * 0.2, 0.1, s * 0.2, { shape = "cyl" })
		end
		base += s
	end
	footprint(plan, "Dice", "solid", "BoardCafe", dx, dz, 8.8, 8.8, 0)
	local dh = put(plan, "Dice_Lamp", "Dice", "hidden", at(dx + 6, dz + 6, 0), 12, 0, 0, 0.5, 0.5, 0.5, { shape = "ball" })
	light(plan, "Dice_Glow", dh.name, "amber", 0.9, 30)

	-- shelves of board-game boxes on the north wall (their faces are plain colour: no text, no brands)
	local rand = lcg(20261103)
	local PAL = { "box1", "box2", "box3", "box4", "terracotta", "mustard", "oat", "boxViolet" }
	for _, sh in LobbyPlan.Shelves do
		local id, x = sh[1], sh[2]
		local o = at(x, LobbyPlan.WallFace.CafeNorth + 1.1, 0)
		put(plan, id .. "_Base", "Shelves", "woodDark", o, 1.1, 0, 0, 14, 2.2, 2.0, { collide = true })
		put(plan, id .. "_Back", "Shelves", "wood", o, 7.2, 0, -0.9, 13.8, 10, 0.2)
		for side, u in { -6.9, 6.9 } do
			put(plan, id .. "_Side" .. side, "Shelves", "woodDark", o, 7.2, u, 0, 0.3, 10, 2.0)
		end
		put(plan, id .. "_Valance", "Shelves", "woodDark", o, 12.4, 0, 0, 14.2, 0.8, 2.2)
		put(plan, id .. "_Glow", "Shelves", "neonAmber", o, 11.9, 0, 1.05, 12.4, 0.14, 0.14)
		for k, y in { 4.6, 7.4, 10.2 } do
			put(plan, ("%s_Board%d"):format(id, k), "Shelves", "woodLight", o, y - 0.12, 0, 0, 13.4, 0.24, 1.9)
			for j = 1, 5 do
				local w = 1.8 + rand() * 0.9
				local h = 1.9 + rand() * 0.7
				put(
					plan,
					("%s_Box%d_%d"):format(id, k, j),
					"Shelves",
					PAL[math.floor(rand() * #PAL) + 1],
					o,
					y + h / 2,
					(j - 3) * 2.5 + (rand() - 0.5) * 0.4,
					0.1,
					w,
					h,
					1.3,
					{ yaw = (rand() - 0.5) * 10 }
				)
			end
		end
		footprint(plan, id, "solid", "BoardCafe", x, LobbyPlan.WallFace.CafeNorth + 1.1, 14, 2.0, 0)
	end
	light(plan, "Shelves_Glow", "ShelfB_Valance", "amber", 0.9, 26)

	-- the window sign on the north wall between the shelves: a lightbox in amber with the dice icon
	local so = at(-189, 0, 0)
	signBox(plan, "CafeSign", "CafeSign", so, LobbyPlan.WallFace.CafeNorth + 0.45, 17, 16, 4.4, "neonAmber", "dice", { o = "neonWhite" }, "cafe", "BOARD CAFE")

	-- wainscot (warm wood planks with a trim) along the north, west and south walls
	local function band(id: string, x: number, z: number, yaw: number, length: number)
		put(plan, id, "Walls", "woodDark", at(x, z, yaw), 3.0, 0, 0, length, 6.0, 0.3)
		put(plan, id .. "_Trim", "Walls", "woodLight", at(x, z, yaw), 6.1, 0, 0.05, length, 0.25, 0.4)
	end
	band("Wain_North", -197.5, 35.15, 0, 83)
	band("Wain_West", -238.85, 82, 90, 94)
	band("Wain_SouthW", -222, 128.85, 0, 34)
	band("Wain_SouthE", -148, 128.85, 0, 34)

	-- party booths on the west wall (the blockout's four boxes are their colliders), a cafe table set in each corner of the floor
	local bk = LobbyPlan.Kit.PartyBooth
	for _, b in VenueBlockout.extras(layout).boxes do
		local n = string.match(b.name, "^PartyBooth(%d+)$")
		if n then
			local x, z = LobbyPlan.WallFace.CafeWest + bk.d / 2 + 0.05, (b.z0 + b.z1) / 2
			mesh(plan, "Party" .. n, "PartyBooth", "Booths", x, z, 90, bk.height)
			footprint(plan, "Party" .. n, "solid", "BoardCafe", x, z, bk.w, bk.d, 90)
		end
	end
end

-- The plan -----------------------------------------------------------------------------------------------------------------------------

-- Searches round `spot` for a place where a w x d rectangle fits inside the zone, off the obstacles and the footprints so far.
local function fit(plan: any, zonePoly: any, obstacles: any, spot: any, w: number, d: number): (number?, number?, number?)
	local offsets = { { 0, 0 } }
	for r = 1, 10 do
		for a = 0, 330, 30 do
			table.insert(offsets, { r * math.cos(math.rad(a)), r * math.sin(math.rad(a)) })
		end
	end
	for _, off in offsets do
		for _, yaw in { 0, 90 } do
			local x, z = spot[1] + off[1], spot[2] + off[2]
			local foot = VenueBlockout.rectPoly(x, z, w, d, yaw)
			local ok = true
			for _, v in foot do
				ok = ok and VenueBlockout.contains(zonePoly, v[1], v[2]) and VenueLayout.distanceToBoundary(zonePoly, v[1], v[2]) >= 1.6
			end
			for _, ob in obstacles do
				ok = ok and not VenueBlockout.convexOverlap(foot, ob)
			end
			for _, f in plan.footprints do
				ok = ok and not VenueBlockout.convexOverlap(foot, f.poly)
			end
			if ok then
				return x, z, yaw
			end
		end
	end
	return nil, nil, nil
end

function LobbyPlan.build(layout: any): any
	local plan = { parts = {}, meshes = {}, texts = {}, lights = {}, footprints = {}, unplaced = {}, gates = {}, blades = {} }
	-- everything on the floor the dressing must not stand on: the aisles, the stations and slots (stations a little inflated, so their seats keep clear), the columns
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
	-- and the clear lanes: the spawn pad, the runner's corridor, the way into each gate
	local clear = {}
	local sp = LobbyPlan.Spawn
	table.insert(clear, { id = "SpawnPad", poly = VenueBlockout.rectPoly(sp.x, sp.z, sp.half * 2, sp.half * 2, 0) })
	table.insert(clear, { id = "RunnerLane", poly = VenueBlockout.rectPoly(100, 155, 28, 46, 0) })
	for _, name in { "BoardCafe", "FoodCourt", "PrizeHall", "Photo", "Arcade" } do
		local g = layout.gates[name]
		table.insert(clear, { id = "Gate_" .. name, poly = VenueBlockout.rectPoly(g.x, 130 + LobbyPlan.GateReach / 2 + 0.5, g.width, LobbyPlan.GateReach, 0) })
	end
	plan.clear = clear
	plan.obstacles = obstacles

	addLobby(plan, layout)
	addFood(plan, layout)
	addCafe(plan, layout)
	-- the cafe's loose table sets, fitted to clear floor
	Z = "BoardCafe"
	local polys = VenueBlockout.zonePolygons(layout)
	local k = LobbyPlan.Kit.CafeTableSet
	for _, ts in LobbyPlan.TableSets do
		local x, z, yaw = fit(plan, polys.BoardCafe, obstacles, { ts[2], ts[3] }, k.w, k.d)
		if x then
			mesh(plan, ts[1], "CafeTableSet", "TableSets", x, z, yaw, k.height)
			footprint(plan, ts[1], "solid", "BoardCafe", x, z, k.w, k.d, yaw)
		else
			table.insert(plan.unplaced, ts[1])
		end
	end
	return plan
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
			n += LobbyPlan.MeshParts[m.template] or 1
		end
	end
	return n
end

-- BaseParts the plan makes in `zone` (all three when nil): parts, a plate part for each text, the mesh parts.
function LobbyPlan.partCount(plan: any, zone: string?): number
	return zoneParts(plan, zone)
end

function LobbyPlan.lightCount(plan: any, zone: string?): number
	local n = 0
	for _, l in plan.lights do
		n += if zone == nil or l.zone == zone then 1 else 0
	end
	return n
end

-- SurfaceGuis: one for every text.
function LobbyPlan.guiCount(plan: any): number
	return #plan.texts
end

return LobbyPlan
