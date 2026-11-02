--!nonstrict
-- The Arcade floor's dressing (docs/arcade-redesign.md, stage VR4): where every piece goes, as plain
-- data. No instances, no services: the numbers come from the layout, so Lune can test the budgets, the
-- clear floor round the benches and the sightlines, and src/server/ArcadeDress turns the plan into
-- parts and kit meshes. The cabinet shells themselves are VenueKit's job (Config.Venue.DressStations).
--
-- Coordinates are layout coordinates (x before the staged offset); angles are degrees (a yaw of 0 faces
-- +z, 90 faces +x, the same convention as a station's). A "part" is a box the dresser builds itself: its
-- size is (sx, sy, sz) in its own axes, turned `yaw` about the vertical and then `roll` about its own z
-- (so a bar lying along x can slope up a facade's arch). A "mesh" is a stamp of an ArcadeKit template
-- scaled to `height`. A "text" is a SurfaceGui label on a part.
--
-- What it plans:
--   blades    one hanging wayfinding blade per entry of layout.sections and layout.roomSigns
--   facade    the 60-wide marquee arch over the tunnel's lip, and the sign band above it
--   leds      cyan floor dashes on both edges of the main loop (ArcadeUpgrade.ledDashes, passed in)
--   gold      the gold chevrons that lead from the plaza to the Prize Hall's gold door
--   memphis   neon triangles, squiggles and rings hung under the ceilings
--   props     benches and bins on clear floor, and the giant joystick with its colliders
--
-- Budgets (docs/arcade-redesign.md section 5): the Arcade without the arena has 1,900 parts and 18 lights.

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local VenueLayout = require(script.Parent:FindFirstChild("VenueLayout") or game.ReplicatedStorage.Shared.VenueLayout)

local ArcadeDressPlan = {}

ArcadeDressPlan.PartBudget = 1900
ArcadeDressPlan.LightBudget = 18

-- How many BaseParts a stamp of each template makes (the generator splits a model into named parts).
ArcadeDressPlan.MeshParts = { Bench = 3, Bin = 3, GiantJoystick2 = 6 }

ArcadeDressPlan.Accents = { lime = true, sun = true, purple = true, orange = true, cyan = true, magenta = true }

-- Blades ------------------------------------------------------------------------------------------------
local BLADE_HEIGHT_PER_WIDTH = 0.15
local BLADE_MIN_HEIGHT, BLADE_MAX_HEIGHT = 3.2, 4.4
ArcadeDressPlan.BladeParts = 7 -- panel, four frame bars, two chains
ArcadeDressPlan.BladeTextFill = 0.62 -- the label's letters are this much of the panel's height at most
-- The Arcade font's mean advance, as a fraction of its em, for working out how big a word can be in a width.
ArcadeDressPlan.FontAdvance = 0.6
-- A capital's height as a fraction of its line (what a TextScaled label's size is): about two thirds in the Arcade font
-- (read off screenshots). "Readable" below means the capitals, not the line.
ArcadeDressPlan.CapRatio = 0.65

-- The style name of an accent: "lime" -> "neonLime" (the dresser maps styles to colours and materials).
function ArcadeDressPlan.accentStyle(accent: string): string
	return "neon" .. string.upper(string.sub(accent, 1, 1)) .. string.sub(accent, 2)
end

-- Readability: a letter's height in pixels at `distance` studs on a screen `viewport` pixels tall with a
-- vertical field of view of `fov` degrees (Roblox's default camera is 70).
function ArcadeDressPlan.pixels(studs: number, distance: number, viewport: number?, fov: number?): number
	local height = viewport or 381 -- phone landscape, 750 x 381
	return studs / (2 * distance * math.tan(math.rad((fov or 70) / 2))) * height
end

function ArcadeDressPlan.bladeHeight(width: number): number
	return math.clamp(width * BLADE_HEIGHT_PER_WIDTH, BLADE_MIN_HEIGHT, BLADE_MAX_HEIGHT)
end

-- The tallest the letters of `text` can be on a blade `width` wide: by the panel's height, or by the
-- width the word needs.
function ArcadeDressPlan.bladeLetterHeight(text: string, width: number): number
	local byHeight = ArcadeDressPlan.bladeHeight(width) * ArcadeDressPlan.BladeTextFill
	local byWidth = width * 0.92 / (math.max(#text, 1) * ArcadeDressPlan.FontAdvance)
	return math.min(byHeight, byWidth)
end

-- Helpers -------------------------------------------------------------------------------------------------

local function bar(
	plan: any,
	name: string,
	group: string,
	style: string,
	ax: number,
	ay: number,
	bx: number,
	by: number,
	z: number,
	thickness: number,
	yaw: number?
)
	-- A square tube in the vertical plane at depth `z`, from (ax, ay) to (bx, by) (x across, y up); the plane
	-- itself is turned by `yaw` about its midpoint's vertical axis (0 = facing +z).
	local dx, dy = bx - ax, by - ay
	table.insert(plan.parts, {
		name = name,
		group = group,
		style = style,
		x = (ax + bx) / 2,
		y = (ay + by) / 2,
		z = z,
		sx = math.sqrt(dx * dx + dy * dy) + thickness * 0.7,
		sy = thickness,
		sz = thickness,
		yaw = yaw or 0,
		roll = math.deg(math.atan2(dy, dx)),
	})
end

local function box(
	plan: any,
	name: string,
	group: string,
	style: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number?,
	extra: any?
)
	local part = { name = name, group = group, style = style, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, yaw = yaw or 0, roll = 0 }
	for k, v in extra or {} do
		part[k] = v
	end
	table.insert(plan.parts, part)
	return part
end

-- A plain id from a name: no spaces.
local function slug(name: string): string
	return (string.gsub(name, "[^%w]", ""))
end

-- Blades ------------------------------------------------------------------------------------------------

-- The entries that get a blade: the sections, then the room signs (the Raceway and the Sports Court have no
-- section of their own, since a section's banks are added copies of one cabinet game).
function ArcadeDressPlan.bladeEntries(layout: any): { any }
	local out = {}
	for _, e in layout.sections or {} do
		table.insert(out, e)
	end
	for _, e in layout.roomSigns or {} do
		table.insert(out, e)
	end
	return out
end

local function addBlade(plan: any, layout: any, e: any)
	local s = e.sign
	local ceiling = layout.ceilingY[e.zone]
	local h = ArcadeDressPlan.bladeHeight(s.width)
	local id = "Blade_" .. slug(e.name)
	local ux, uz = math.cos(math.rad(s.yaw)), -math.sin(math.rad(s.yaw)) -- the panel's own x axis
	local accent = e.accent
	local style = ArcadeDressPlan.accentStyle(accent)
	local function at(along: number, y: number): (number, number, number)
		return s.x + ux * along, y, s.z + uz * along
	end
	local x, y, z = at(0, s.y)
	box(plan, id .. "_Panel", "Blades", "panel", x, y, z, s.width, h, 0.5, s.yaw)
	x, y, z = at(0, s.y + h / 2 - 0.12)
	box(plan, id .. "_FrameTop", "Blades", style, x, y, z, s.width, 0.24, 0.66, s.yaw)
	x, y, z = at(0, s.y - h / 2 + 0.12)
	box(plan, id .. "_FrameBottom", "Blades", style, x, y, z, s.width, 0.24, 0.66, s.yaw)
	for k, side in { -1, 1 } do
		x, y, z = at(side * (s.width / 2 - 0.12), s.y)
		box(plan, id .. "_FrameSide" .. k, "Blades", style, x, y, z, 0.24, h, 0.66, s.yaw)
	end
	local chain = ceiling - (s.y + h / 2)
	for k, side in { -1, 1 } do
		x, y, z = at(side * (s.width / 2 - 2), s.y + h / 2 + chain / 2)
		box(plan, id .. "_Chain" .. k, "Blades", "chain", x, y, z, 0.2, chain, 0.2, s.yaw)
	end
	local text = string.upper(e.name)
	for _, face in { "Front", "Back" } do
		table.insert(plan.texts, { part = id .. "_Panel", face = face, text = text, accent = accent, font = "Arcade" })
	end
	table.insert(plan.lights, { id = id .. "_Fill", host = id .. "_FrameBottom", role = "Fill", color = accent, brightness = 1.1, range = 26 })
	table.insert(plan.blades, {
		id = id,
		name = e.name,
		text = text,
		zone = e.zone,
		accent = accent,
		x = s.x,
		y = s.y,
		z = s.z,
		width = s.width,
		height = h,
		yaw = s.yaw,
		ceiling = ceiling,
		letter = ArcadeDressPlan.bladeLetterHeight(text, s.width),
	})
end

-- The facade -----------------------------------------------------------------------------------------------

ArcadeDressPlan.Facade = {
	x = 100, -- the tunnel's axis
	z = 135.2, -- the arch stands this far out on the lobby side of the facade wall (z 130, 2 thick)
	halfWidth = 32, -- the middle tube; the three tubes make the arch about 66 across
	spring = 14.5, -- where the posts end and the curve starts
	rise = 14, -- the curve's height above the spring line
	segments = 20, -- bars per tube
	tubes = { { "neonMagenta", 1.2 }, { "neonCyan", 0 }, { "neonPurple", -1.2 } }, -- style and offset from the middle tube
	bandY = 35, -- the sign band's centre (the FacadeMarquee landmark: 72 x 10, y 30 to 40, z 131.1 to 134.1)
	bandZ = 134.1,
	bandWidth = 72,
	bandHeight = 10,
}

local function addFacade(plan: any)
	local f = ArcadeDressPlan.Facade
	for k, tube in f.tubes do
		local style, grow = tube[1], tube[2]
		local a, b = f.halfWidth + grow, f.rise + grow
		local prev
		for i = 0, f.segments do
			local t = math.pi * i / f.segments
			local p = { f.x + a * math.cos(t), f.spring + b * math.sin(t) }
			if prev then
				bar(plan, ("Arch%d_%02d"):format(k, i), "Facade", style, prev[1], prev[2], p[1], p[2], f.z, 0.9)
			end
			prev = p
		end
		-- the posts, down to the floor on both sides
		for side, sx in { -1, 1 } do
			bar(plan, ("Arch%d_Post%d"):format(k, side), "Facade", style, f.x + sx * a, 0, f.x + sx * a, f.spring, f.z, 0.9)
		end
	end
	for side, sx in { -1, 1 } do
		box(plan, "Arch_Plinth" .. side, "Facade", "panel", f.x + sx * f.halfWidth, 0.6, f.z, 6, 1.2, 3.4)
	end
	-- The sign band: the blockout's FacadeMarquee box (recoloured by the dresser) carries a dark panel with the name.
	box(plan, "Facade_Board", "Facade", "panel", f.x, f.bandY, f.bandZ + 0.1, f.bandWidth - 4, f.bandHeight - 1.6, 0.14)
	table.insert(plan.texts, { part = "Facade_Board", face = "Back", text = "MOG ARCADE", accent = "magenta", font = "Arcade" })
	local half = f.bandWidth / 2
	box(plan, "Facade_FrameTop", "Facade", "neonCyan", f.x, f.bandY + f.bandHeight / 2, f.bandZ + 0.1, f.bandWidth, 0.5, 0.6)
	box(plan, "Facade_FrameBottom", "Facade", "neonCyan", f.x, f.bandY - f.bandHeight / 2, f.bandZ + 0.1, f.bandWidth, 0.5, 0.6)
	for side, sx in { -1, 1 } do
		box(plan, "Facade_FrameSide" .. side, "Facade", "neonMagenta", f.x + sx * half, f.bandY, f.bandZ + 0.1, 0.5, f.bandHeight + 0.5, 0.6)
	end
	table.insert(plan.lights, { id = "Facade_Wash", host = "Arch2_10", role = "Wash", color = "magenta", brightness = 1.6, range = 48 })
	plan.facade = { x = f.x, z = f.z, landmark = "FacadeMarquee" }
end

-- Loop LEDs ---------------------------------------------------------------------------------------------------

ArcadeDressPlan.Led = { pitch = 6, length = 3, inset = 7.2 } -- dashes on both edges of the 16-wide loop

-- A closed polygon moved `d` studs outward (negative: inward) along every edge's normal, corners
-- mitred. The normal points away from the polygon's centre, so the order of the points does not matter.
local function offsetPolygon(points: { any }, d: number): { any }
	local c = VenueBlockout.centroid(points)
	local lines = {}
	for i = 1, #points do
		local p, q = points[i], points[i % #points + 1]
		local dx, dz = q[1] - p[1], q[2] - p[2]
		local len = math.sqrt(dx * dx + dz * dz)
		local nx, nz = dz / len, -dx / len
		if nx * ((p[1] + q[1]) / 2 - c[1]) + nz * ((p[2] + q[2]) / 2 - c[2]) < 0 then
			nx, nz = -nx, -nz
		end
		lines[i] = { p = { p[1] + nx * d, p[2] + nz * d }, dx = dx / len, dz = dz / len }
	end
	local out = {}
	for i = 1, #points do
		local a, b = lines[(i - 2) % #points + 1], lines[i] -- the edge into point i and the edge out of it
		local cross = a.dx * b.dz - a.dz * b.dx
		if math.abs(cross) < 1e-9 then
			out[i] = { b.p[1], b.p[2] }
		else
			local t = ((b.p[1] - a.p[1]) * b.dz - (b.p[2] - a.p[2]) * b.dx) / cross
			out[i] = { a.p[1] + a.dx * t, a.p[2] + a.dz * t }
		end
	end
	return out
end
ArcadeDressPlan.offsetPolygon = offsetPolygon

local function addLeds(plan: any, layout: any, ledDashes: any)
	if not ledDashes then
		return
	end
	local loop
	for _, aisle in layout.aisles do
		if aisle.name == "Loop" then
			loop = aisle
		end
	end
	if not loop then
		return
	end
	local others = {}
	for _, s in VenueBlockout.aisleStrips(layout) do
		if s.aisle ~= "Loop" then
			table.insert(others, VenueBlockout.rectPoly(s.cx, s.cz, s.width, s.len, s.yaw))
		end
	end
	local cfg = ArcadeDressPlan.Led
	local edge = cfg.inset -- the dashes' distance from the centre line (the loop is 16 wide: 0.8 from each edge)
	for e, d in { outer = edge, inner = -edge } do
		local path = offsetPolygon(loop.points, d)
		local n = 0
		for _, dash in ledDashes(path, cfg.pitch, cfg.length) do
			local blocked = false
			for _, poly in others do
				blocked = blocked or VenueBlockout.contains(poly, dash.x, dash.z)
			end
			if not blocked then
				n += 1
				box(plan, ("Led_%s_%03d"):format(e, n), "Led", "neonCyan", dash.x, 0.28, dash.z, 0.6, 0.1, cfg.length, dash.yaw, { led = true })
			end
		end
	end
	plan.loopEdge = edge
end

-- The gold path ------------------------------------------------------------------------------------------------

ArcadeDressPlan.Gold = { step = 3.6, arm = 1.7, back = 1.0, width = 0.55 }

local function addGold(plan: any, layout: any)
	local gate = layout.gates.PrizeEast
	local cfg = ArcadeDressPlan.Gold
	local fromX = 94
	local toX = gate.x + 6
	local n = math.floor((fromX - toX) / cfg.step + 1e-6) + 1
	for k = 1, n do
		local cx = fromX - (k - 1) * cfg.step
		-- a chevron pointing -x (toward the door): two flat bars meeting at its tip
		for side, sz in { -1, 1 } do
			local ax, az = cx + cfg.back, gate.z + sz * cfg.arm
			local bx, bz = cx - cfg.back, gate.z
			local dx, dz = bx - ax, bz - az
			box(
				plan,
				("Gold_%02d_%d"):format(k, side),
				"Gold",
				"gold",
				(ax + bx) / 2,
				0.28,
				(az + bz) / 2,
				cfg.width,
				0.1,
				math.sqrt(dx * dx + dz * dz) + 0.3,
				math.deg(math.atan2(dx, dz))
			)
		end
	end
	plan.gold = { chevrons = n, fromX = fromX, toX = toX, z = gate.z }
end

-- Memphis shapes ------------------------------------------------------------------------------------------------

-- How many shapes hang over each room (the Arcade is the loop and the gaps between the rooms).
ArcadeDressPlan.Memphis = {
	rooms = {
		{ zone = "EntrancePlaza", count = 8 },
		{ zone = "Raceway", count = 5 },
		{ zone = "SportsCourt", count = 7 },
		{ zone = "PartyRoom", count = 3 },
		{ zone = "Arcade", count = 12 },
		{ zone = "RetroCorner", count = 3 },
		{ zone = "VideoAlley", count = 3 },
		{ zone = "PhotoRest", count = 3 },
	},
	inset = 6, -- from a room's wall
	spacing = 11, -- between two shapes
	fromBlade = 7, -- from a blade (only the shapes in the blade's own room matter)
	fromColumn = 4,
	lowestBottom = 9.5, -- a shape's underside is at least this high (head height 5, a jump 7.5)
	tube = 0.28,
}
local MEMPHIS_COLORS = { "neonMagenta", "neonCyan", "neonPurple", "neonSun", "neonLime" }
local MEMPHIS_KINDS = { "triangle", "squiggle", "ring" }

local function addMemphis(plan: any, layout: any)
	local cfg = ArcadeDressPlan.Memphis
	local polys = VenueBlockout.zonePolygons(layout)
	local areas = {}
	for name, poly in polys do
		areas[name] = math.abs(VenueBlockout.area(poly))
	end
	local function zoneOfPoint(x: number, z: number): string?
		local best, bestArea = nil, math.huge
		for name, poly in polys do
			if areas[name] < bestArea and VenueBlockout.contains(poly, x, z) then
				best, bestArea = name, areas[name]
			end
		end
		return best
	end
	local columns = {}
	for _, c in layout.columns or {} do
		table.insert(columns, c)
	end
	for _, c in layout.arena and layout.arena.columns or {} do
		table.insert(columns, c)
	end
	local seed = 20261102
	local function rand(): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	local placed = {}
	for _, room in cfg.rooms do
		local poly = polys[room.zone]
		local bb = VenueBlockout.bbox(poly)
		local ceiling = layout.ceilingY[room.zone]
		local low = ceiling <= 16
		local made, tries = 0, 0
		while made < room.count and tries < 4000 do
			tries += 1
			local x, z = bb.x0 + rand() * (bb.x1 - bb.x0), bb.z0 + rand() * (bb.z1 - bb.z0)
			local ok = zoneOfPoint(x, z) == room.zone and VenueLayout.distanceToBoundary(poly, x, z) >= cfg.inset
			for _, p in placed do
				ok = ok and (p.x - x) ^ 2 + (p.z - z) ^ 2 >= cfg.spacing ^ 2
			end
			for _, b in plan.blades do
				ok = ok and (b.zone ~= room.zone or (b.x - x) ^ 2 + (b.z - z) ^ 2 >= cfg.fromBlade ^ 2)
			end
			for _, c in columns do
				ok = ok and (c.x - x) ^ 2 + (c.z - z) ^ 2 >= (cfg.fromColumn + c.size / 2) ^ 2
			end
			local kind = MEMPHIS_KINDS[made % #MEMPHIS_KINDS + 1]
			local color = MEMPHIS_COLORS[(made + #placed) % #MEMPHIS_COLORS + 1]
			local size = if low then 2.6 else 3 + rand() * 1.4
			local yaw = rand() * 180
			local gap = if low then 1.0 else 1.5 + rand() * 2
			local y = ceiling - gap - size / 2
			ok = ok and y - size / 2 >= cfg.lowestBottom
			if ok then
				made += 1
				local id = ("Memphis_%s_%02d"):format(room.zone, made)
				table.insert(placed, { x = x, z = z })
				table.insert(
					plan.memphis,
					{ id = id, kind = kind, zone = room.zone, x = x, y = y, z = z, size = size, yaw = yaw, color = color, ceiling = ceiling }
				)
				-- the shape's bars, drawn in a vertical plane through (x, y, z) turned by `yaw`
				local ux, uz = math.cos(math.rad(yaw)), -math.sin(math.rad(yaw))
				local function line(name: string, ax: number, ay: number, bx: number, by: number)
					local dx, dy = bx - ax, by - ay
					table.insert(plan.parts, {
						name = id .. "_" .. name,
						group = "Memphis",
						style = color,
						x = x + ux * (ax + bx) / 2,
						y = y + (ay + by) / 2,
						z = z + uz * (ax + bx) / 2,
						sx = math.sqrt(dx * dx + dy * dy) + cfg.tube,
						sy = cfg.tube,
						sz = cfg.tube,
						yaw = yaw,
						roll = math.deg(math.atan2(dy, dx)),
					})
				end
				local r = size / 2
				if kind == "triangle" then
					local pts = { { -r, -r * 0.8 }, { r, -r * 0.8 }, { 0, r * 1.1 } }
					for i = 1, 3 do
						local p, q = pts[i], pts[i % 3 + 1]
						line("Bar" .. i, p[1], p[2], q[1], q[2])
					end
				elseif kind == "squiggle" then
					local pts = {}
					for i = 0, 4 do
						pts[i + 1] = { -r + i * size / 4, if i % 2 == 0 then -r * 0.4 else r * 0.4 }
					end
					for i = 1, 4 do
						line("Bar" .. i, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2])
					end
				else
					for i = 1, 6 do
						local t0, t1 = math.pi * 2 * (i - 1) / 6, math.pi * 2 * i / 6
						line("Bar" .. i, r * math.cos(t0), r * math.sin(t0), r * math.cos(t1), r * math.sin(t1))
					end
				end
				-- the cable from the ceiling to the top of the shape
				local top = y + r * (if kind == "triangle" then 1.1 else 1)
				box(plan, id .. "_Cable", "Memphis", "chain", x, (top + ceiling) / 2, z, 0.12, ceiling - top, 0.12, 0)
			end
		end
	end
end

-- Props --------------------------------------------------------------------------------------------------------

ArcadeDressPlan.Bench = { template = "Bench", width = 5.0, depth = 2.4, height = 3.4, margin = 1.2 }
ArcadeDressPlan.Bin = { template = "Bin", width = 3.0, depth = 3.0, height = 3.6, margin = 1.0 }
ArcadeDressPlan.Joystick = { template = "GiantJoystick2", height = 28, base = 24, boot = 21 } -- the mesh is 12 x 14: scaled 2x
ArcadeDressPlan.FitRadius = 10 -- how far a prop may be nudged from where the plan would like it

-- Where props would like to stand: { kind, zone, x, z, face = { x, z } }, nudged to clear floor by the fitter.
ArcadeDressPlan.PropSpots = {
	-- Entrance plaza: benches on the axis' west side and on the island's far side look at the joystick (its
	-- 24-wide base fills the island); bins by the island and by the Snake bank.
	{ "bench", "EntrancePlaza", 85, 52, { 124, 60 } },
	{ "bench", "EntrancePlaza", 85, 68, { 124, 60 } },
	{ "bench", "EntrancePlaza", 138, 70, { 124, 60 } },
	{ "bin", "EntrancePlaza", 142, 60 },
	{ "bin", "EntrancePlaza", 109, 70 },
	{ "bin", "EntrancePlaza", 84, 60 },
	-- Raceway: spectators watch the rigs from the colonnade side.
	{ "bench", "Raceway", 156, 100, { 172, 91 } },
	{ "bench", "Raceway", 152, 84, { 172, 82 } },
	{ "bench", "Raceway", 158, 66, { 172, 73 } },
	{ "bin", "Raceway", 148, 112 },
	{ "bin", "Raceway", 182, 100 },
	-- Photo and Rest.
	{ "bench", "PhotoRest", 200, 90, { 214, 90 } },
	{ "bench", "PhotoRest", 224, 96, { 214, 96 } },
	{ "bench", "PhotoRest", 200, 66, { 214, 66 } },
	{ "bin", "PhotoRest", 199, 104 },
	{ "bin", "PhotoRest", 224, 106 },
	-- Retro Corner, Party Room, Video Alley, Sports Court.
	{ "bench", "RetroCorner", -33, -152, { 0, -146 } },
	{ "bench", "RetroCorner", -33, -166, { 0, -146 } },
	{ "bin", "RetroCorner", -34, -140 },
	{ "bench", "PartyRoom", 184, -138, { 194, -144 } },
	{ "bin", "PartyRoom", 200, -131 },
	{ "bench", "VideoAlley", 203, -70, { 229, -58 } },
	{ "bin", "VideoAlley", 203, -48 },
	{ "bench", "SportsCourt", 30, 38, { 16, 20 } },
	{ "bench", "SportsCourt", -20, 30, { -20, 10 } },
	{ "bin", "SportsCourt", 40, 34 },
	{ "bin", "SportsCourt", -34, 38 },
}

-- Everything that stands on the floor and must not be built over: aisles, stations and reserved slots, columns
-- and the landmarks that stand (not the hung ones), plus the joystick's base.
function ArcadeDressPlan.floorObstacles(layout: any): { any }
	local list = VenueBlockout.floorObstacles(layout)
	for _, c in layout.columns or {} do
		table.insert(list, VenueBlockout.rectPoly(c.x, c.z, c.size + 0.4, c.size + 0.4, 0))
	end
	for _, c in layout.arena and layout.arena.columns or {} do
		table.insert(list, VenueBlockout.rectPoly(c.x, c.z, c.size + 0.4, c.size + 0.4, 0))
	end
	for _, lm in VenueBlockout.landmarks(layout) do
		if not lm.overhead then
			table.insert(list, VenueBlockout.rectPoly(lm.x, lm.z, lm.w, lm.d, 0))
		end
	end
	local j = layout.landmarks.Joystick
	table.insert(list, VenueBlockout.rectPoly(j.x, j.z, ArcadeDressPlan.Joystick.base, ArcadeDressPlan.Joystick.base, 0))
	return list
end

-- The footprint of a prop of `kind` at (x, z) turned `yaw`, with its margin: a polygon.
function ArcadeDressPlan.propFootprint(kind: string, x: number, z: number, yaw: number): { any }
	local cfg = if kind == "bench" then ArcadeDressPlan.Bench else ArcadeDressPlan.Bin
	return VenueBlockout.rectPoly(x, z, cfg.width + cfg.margin, cfg.depth + cfg.margin, yaw)
end

local function addProps(plan: any, layout: any)
	local polys = VenueBlockout.zonePolygons(layout)
	local obstacles = ArcadeDressPlan.floorObstacles(layout)
	local taken = {}
	local function fits(kind: string, zone: string, x: number, z: number, yaw: number): boolean
		local foot = ArcadeDressPlan.propFootprint(kind, x, z, yaw)
		local poly = polys[zone]
		for _, v in foot do
			if not VenueBlockout.contains(poly, v[1], v[2]) or VenueLayout.distanceToBoundary(poly, v[1], v[2]) < 0.6 then
				return false
			end
		end
		for _, o in obstacles do
			if VenueBlockout.convexOverlap(foot, o) then
				return false
			end
		end
		for _, t in taken do
			if VenueBlockout.convexOverlap(foot, t) then
				return false
			end
		end
		return true
	end
	-- the offsets to try, nearest first
	local offsets = { { 0, 0 } }
	for r = 1, ArcadeDressPlan.FitRadius do
		for a = 0, 330, 30 do
			table.insert(offsets, { r * math.cos(math.rad(a)), r * math.sin(math.rad(a)) })
		end
	end
	local count = { bench = 0, bin = 0 }
	for _, spot in ArcadeDressPlan.PropSpots do
		local kind, zone, px, pz, face = spot[1], spot[2], spot[3], spot[4], spot[5]
		local found
		for _, o in offsets do
			local x, z = px + o[1], pz + o[2]
			local yaw = if face then math.deg(math.atan2(face[1] - x, face[2] - z)) else 0
			if fits(kind, zone, x, z, yaw) then
				found = { x = x, z = z, yaw = yaw }
				break
			end
		end
		count[kind] += 1
		local cfg = if kind == "bench" then ArcadeDressPlan.Bench else ArcadeDressPlan.Bin
		local id = ("%s_%02d"):format(if kind == "bench" then "Bench" else "Bin", count[kind])
		if found then
			table.insert(taken, ArcadeDressPlan.propFootprint(kind, found.x, found.z, found.yaw))
			table.insert(plan.meshes, {
				id = id,
				template = cfg.template,
				group = if kind == "bench" then "Benches" else "Bins",
				x = found.x,
				z = found.z,
				y = 0,
				yaw = found.yaw,
				height = cfg.height,
				zone = zone,
			})
		else
			table.insert(plan.unplaced, { id = id, zone = zone, x = px, z = pz })
		end
	end
	-- the giant joystick: the mesh stands on the island, with two invisible colliders (the base plate, and the boot)
	local j = layout.landmarks.Joystick
	local cfg = ArcadeDressPlan.Joystick
	table.insert(
		plan.meshes,
		{ id = "Joystick", template = cfg.template, group = "Joystick", x = j.x, z = j.z, y = 0, yaw = 0, height = cfg.height, zone = "EntrancePlaza" }
	)
	box(plan, "Joystick_BasePlate", "Joystick", "hidden", j.x, 1.6, j.z, cfg.base, 3.2, cfg.base, 0, { round = true, collide = true })
	box(plan, "Joystick_Boot", "Joystick", "hidden", j.x, 5, j.z, cfg.boot * 0.55, 9, cfg.boot * 0.55, 0, { round = true, collide = true })
	table.insert(plan.lights, { id = "Joystick_Glow", host = "Joystick_Boot", role = "Glow", color = "cyan", brightness = 1.4, range = 38 })
end

-- The plan ----------------------------------------------------------------------------------------------------------

-- `ledDashes` is ArcadeUpgrade.ledDashes (server module; passed in so this stays pure and shared).
function ArcadeDressPlan.build(layout: any, ledDashes: any?): any
	local plan = { parts = {}, meshes = {}, texts = {}, lights = {}, blades = {}, memphis = {}, unplaced = {} }
	for _, e in ArcadeDressPlan.bladeEntries(layout) do
		addBlade(plan, layout, e)
	end
	addFacade(plan)
	addLeds(plan, layout, ledDashes)
	addGold(plan, layout)
	addMemphis(plan, layout)
	addProps(plan, layout)
	return plan
end

function ArcadeDressPlan.partCount(plan: any): number
	local n = #plan.parts
	for _, m in plan.meshes do
		n += ArcadeDressPlan.MeshParts[m.template] or 1
	end
	return n
end

function ArcadeDressPlan.lightCount(plan: any): number
	return #plan.lights
end

return ArcadeDressPlan
