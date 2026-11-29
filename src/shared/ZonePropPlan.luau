--!nonstrict
-- The zone dress of R-0063 (docs/cards/gate-venue-dress-zone-plan.md) as plain data: the idle board and pieces on the
-- nine board tables, a table tent per table, the Board Cafe's sign icon, the Food Court's wall bands and three stalls,
-- the Party Room's props and the Video Alley's props. No instances and no services, so Lune can test counts, sizes and
-- clearances; src/server/ZonePropDress turns it into parts.
--
-- A part is { name, shape = "box" | "cyl" | "ball", x, y, z, sx, sy, sz, rx, ry, rz (degrees), color = VenuePalette
-- token, mat = "smooth" | "wood" | "neon" | "metal", alpha }. Everything is anchored decor except a part with
-- `seat = true`. World parts are in layout studs; board and tent parts are local to the table's top face.

local ZonePropPlan = {}

local function part(list: { any }, name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: string, o: any?): any
	local p = { name = name, shape = "box", x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, color = color, mat = "smooth" }
	for k, v in o or {} do
		p[k] = v
	end
	table.insert(list, p)
	return p
end

-- A flat disc lying on a floor or a board (the cylinder's axis is up).
local function disc(list, name, x, y, z, dia, thick, color, o: any?)
	local p = part(list, name, x, y, z, thick, dia, dia, color, o)
	p.shape, p.rz = "cyl", 90
	return p
end

-- A disc that faces along Z (a coin seen from a chair).
local function coin(list, name, x, y, z, dia, thick, color, o: any?)
	local p = part(list, name, x, y, z, thick, dia, dia, color, o)
	p.shape, p.ry = "cyl", 90
	return p
end

local function ball(list, name, x, y, z, dia, color, o: any?)
	local p = part(list, name, x, y, z, dia, dia, dia, color, o)
	p.shape = "ball"
	return p
end

-- A thin round beam from `a` to `b` ({x, y, z}); its axis is X.
local function beam(list, name, a, b, thick, color, o: any?)
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local flat = math.sqrt(dx * dx + dz * dz)
	local len = math.sqrt(flat * flat + dy * dy)
	local p = part(list, name, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2, len, thick, thick, color, o)
	p.ry = math.deg(math.atan2(-dz, dx))
	p.rz = math.deg(math.atan2(dy, flat))
	return p
end

-- A frame of its own (origin and yaw in degrees): local x runs along the front, local +z points out of it.
local function placed(list: { any }, ox: number, oz: number, yaw: number, parts: { any })
	local c, s = math.cos(math.rad(yaw)), math.sin(math.rad(yaw))
	for _, p in parts do
		local x, z = p.x, p.z
		p.x = ox + x * c + z * s
		p.z = oz - x * s + z * c
		p.ry = (p.ry or 0) + yaw
		table.insert(list, p)
	end
end

-- Board tables --------------------------------------------------------------------------

ZonePropPlan.Board = {
	Games = { "Checkers", "Mancala", "FourInRow" },
	TableHalfX = 3, -- the table top is 6 x 5 studs (Venue.boardTable)
	TableHalfZ = 2.5,
	MaxParts = 70, -- board and pieces of one table
	CheckerX = -0.6, -- the checkers board's centre on the table: room for the tent at +x
	CheckerSize = 4.8,
	CheckerFrame = 0.3,
	MancalaX = -0.6,
}

local function checkers(): { any }
	local B = ZonePropPlan.Board
	local list, x0 = {}, B.CheckerX
	local inner = B.CheckerSize - 2 * B.CheckerFrame
	local cell = inner / 8
	part(list, "BoardFrame", x0, 0.06, 0, B.CheckerSize, 0.12, B.CheckerSize, "Rosewood", { mat = "wood" })
	part(list, "BoardField", x0, 0.14, 0, inner, 0.04, inner, "Blush")
	for r = 1, 8 do
		for c = 1, 8 do
			if (r + c) % 2 == 1 then
				local x, z = x0 + (c - 4.5) * cell, (r - 4.5) * cell
				part(list, "BoardSquare", x, 0.17, z, cell, 0.02, cell, "Plum")
				if r <= 3 then
					disc(list, "PieceA", x, 0.255, z, 0.44, 0.15, "Coral")
				elseif r >= 6 then
					disc(list, "PieceRim", x, 0.235, z, 0.46, 0.11, "Peach")
					disc(list, "PieceB", x, 0.31, z, 0.3, 0.06, "Ink")
				end
			end
		end
	end
	return list
end

local BEADS = { "Coral", "Sun", "Lilac", "Lime" }

local function mancala(): { any }
	local list, x0 = {}, ZonePropPlan.Board.MancalaX
	part(list, "MancalaBoard", x0, 0.15, 0, 4.7, 0.3, 1.9, "Rosewood", { mat = "wood" })
	for _, side in { -1, 1 } do
		disc(list, "Store", x0 + side * 2.05, 0.31, 0, 0.5, 0.03, "RosewoodDark")
	end
	local n = 0
	for i = 1, 6 do
		for _, z in { -0.48, 0.48 } do
			local x = x0 + (i - 3.5) * 0.58
			disc(list, "Pit", x, 0.31, z, 0.52, 0.02, "RosewoodDark")
			for _, b in { { -0.12, -0.1 }, { 0.12, -0.1 }, { -0.1, 0.12 }, { 0.12, 0.11 } } do
				ball(list, "Bead", x + b[1], 0.42, z + b[2], 0.22, BEADS[n % #BEADS + 1])
				n += 1
			end
		end
	end
	return list
end

-- The upright 7 x 6 frame; the eight played discs fill their holes (a hole with a disc has no separate hole part).
local PLAYED =
	{ ["1:2"] = "Coral", ["1:3"] = "Sun", ["1:4"] = "Coral", ["1:5"] = "Sun", ["2:3"] = "Coral", ["2:4"] = "Sun", ["1:6"] = "Coral", ["2:5"] = "Sun" }

local function fourInRow(): { any }
	local list = {}
	part(list, "FourFrame", 0, 1.85, 0, 4.2, 3.6, 0.3, "Violet", { mat = "wood" })
	for r = 1, 6 do
		for c = 1, 7 do
			local tint = PLAYED[r .. ":" .. c]
			coin(list, if tint then "PieceDisc" else "Hole", (c - 4) * 0.55, 0.27 + r * 0.5, 0, 0.42, 0.34, tint or "Ink")
		end
	end
	part(list, "Tray", -0.7, 0.05, -1.9, 3.8, 0.1, 0.8, "Rosewood", { mat = "wood" })
	for i = 1, 6 do
		disc(list, "SpareDisc", -2.3 + (i - 1) * 0.62, 0.175, -1.9, 0.5, 0.15, if i % 2 == 1 then "Coral" else "Sun")
	end
	return list
end

local BOARDS = { Checkers = checkers, Mancala = mancala, FourInRow = fourInRow }

-- The parts a running match hides: the pieces and beads. The boards, frames, squares, pits and holes stay.
ZonePropPlan.PieceNames = { PieceA = true, PieceB = true, PieceRim = true, Bead = true, PieceDisc = true, SpareDisc = true }

function ZonePropPlan.board(gameType: string): { any }
	local make = BOARDS[gameType]
	assert(make, "no board for " .. tostring(gameType))
	return make()
end

-- The table tent: a 1.2 stud card with the game's pictogram and two seat dots, readable from both chairs.
ZonePropPlan.Tent = { x = 2.4, z = 1.75, width = 1.2, height = 1.1 }

function ZonePropPlan.tent(gameType: string): { any }
	assert(BOARDS[gameType], "no tent for " .. tostring(gameType))
	local T = ZonePropPlan.Tent
	local list = {}
	local function face(name, dx, y, dia, color)
		coin(list, name, T.x + dx, y, T.z, dia, 0.2, color)
	end
	part(list, "TentCard", T.x, T.height / 2, T.z, T.width, T.height, 0.12, "Pearl")
	if gameType == "Checkers" then
		face("TentIcon", -0.2, 0.76, 0.4, "Coral")
		face("TentIcon", 0.2, 0.76, 0.4, "Ink")
	elseif gameType == "Mancala" then
		part(list, "TentIcon", T.x, 0.76, T.z, 1.04, 0.36, 0.16, "Rosewood")
		for i = -1, 1 do
			face("TentPit", i * 0.32, 0.76, 0.24, "Sun")
		end
	else
		for i = 1, 4 do
			face("TentIcon", (i - 2.5) * 0.27, 0.76, 0.22, "Coral")
		end
	end
	face("TentSeat", -0.17, 0.28, 0.2, "Violet")
	face("TentSeat", 0.17, 0.28, 0.2, "Violet")
	return list
end

-- Board Cafe ----------------------------------------------------------------------------

-- The window sign's icon: a die with a Coral pip face over a Sun disc, in the sign's left panel (layout studs).
ZonePropPlan.CafeIcon = { x = -194.5, y = 17, z = 36.05, disc = 3.8 }
-- The die sculpture and its collider move into the room, so the whole die is in view and clear of the table sets and shelves
-- (studs from where LobbyPlan builds it).
ZonePropPlan.DiceShift = { x = 14, z = 2 }
ZonePropPlan.DiceCollider = "Landmark_StackedDice"
ZonePropPlan.CafeLamp = { color = { 255, 196, 120 }, brightness = 1.4, range = 36 }

function ZonePropPlan.cafeIcon(): { any }
	local I = ZonePropPlan.CafeIcon
	local list = {}
	coin(list, "ZoneIcon_Sun", I.x, I.y, I.z, I.disc, 0.1, "Sun", { mat = "neon" })
	part(list, "ZoneIcon_Die", I.x, I.y, I.z + 0.15, 2.3, 2.3, 0.2, "Pearl")
	for i, p in { { -0.65, 0.65 }, { 0.65, 0.65 }, { 0, 0 }, { -0.65, -0.65 }, { 0.65, -0.65 } } do
		coin(list, "ZoneIcon_Pip" .. i, I.x + p[1], I.y + p[2], I.z + 0.28, 0.5, 0.08, "Coral")
	end
	return list
end

-- Food Court ----------------------------------------------------------------------------

ZonePropPlan.Food = {
	Center = { x = -85, z = 68 }, -- a point inside the room: wall skins go on the side that faces it
	Walls = { "FoodFront", "CafeFoodWall", "FoodLoungeWall", "PrizeWest" }, -- shell wall names (Wall_<name>_<n>)
	Band = 5, -- top of the tile band
	Stripe = 0.6,
	Layer = 0.04, -- thickness of a skin layer; a doorway sign stands 0.06 off its wall and must stay in front
	-- The three stall fronts, on the south walls (the north wall is a doorway): origin on the wall face, yaw into the room.
	Stalls = { { x = -118, z = 7, yaw = 0 }, { x = -74, z = 7, yaw = 0 }, { x = -52.82, z = 18.82, yaw = -45 } },
	StallWidth = 14,
	LightColor = { 255, 214, 150 },
}

-- The wall bands of one shell wall: `w` = { x, y, z (centre), thick (local X), height, len (local Z), nx, nz (the unit
-- normal of local X, in the XZ plane) }.
function ZonePropPlan.wallSkin(w: any): { any }
	local F = ZonePropPlan.Food
	local nx, nz = w.nx, w.nz
	if (F.Center.x - w.x) * nx + (F.Center.z - w.z) * nz < 0 then
		nx, nz = -nx, -nz
	end
	local yaw = math.deg(math.atan2(-nz, nx)) -- local X of the skin points along the normal
	local y0, y1 = w.y - w.height / 2, w.y + w.height / 2
	local list = {}
	local function layer(name, from, to, depth, color)
		if to - from < 0.1 then
			return
		end
		local d = w.thick / 2 + depth
		part(list, name, w.x + nx * d, (from + to) / 2, w.z + nz * d, F.Layer, to - from, w.len - 0.1, color, { ry = yaw })
	end
	local low = F.Band
	if y0 < 0.5 then
		layer("WallTile", math.max(y0, 0), low, 0.03, "Pearl")
		layer("WallStripe", low - F.Stripe / 2, low + F.Stripe / 2, 0.08, "CoralDeep")
		layer("WallUpper", low + F.Stripe / 2, y1, 0.03, "Lilac")
	else
		layer("WallUpper", y0, y1, 0.03, "Lilac")
	end
	return list
end

local function stallLocal(): { any }
	local W = ZonePropPlan.Food.StallWidth
	local list = {}
	part(list, "StallBack", 0, 4.5, 0.4, W - 0.6, 9, 0.2, "Pearl")
	for _, side in { -1, 1 } do
		part(list, "StallPost", side * (W / 2 - 0.25), 5, 1, 0.5, 10, 0.5, "CoralDeep")
	end
	part(list, "StallCounter", 0, 1.6, 1.5, W - 1, 3.2, 1.4, "CoralDeep")
	part(list, "StallShelf", 0, 3.35, 1.8, W - 0.4, 0.3, 2.2, "Pearl")
	local stripe = W / 7
	for i = 1, 7 do
		part(list, "StallAwning", (i - 4) * stripe, 8.75, 1.9, stripe, 0.4, 2.8, if i % 2 == 1 then "Coral" else "Pearl", { rx = 16 })
		part(list, "StallValance", (i - 4) * stripe, 8.0, 3.25, stripe - 0.05, 0.6, 0.15, if i % 2 == 1 then "Pearl" else "Coral")
	end
	part(list, "StallNeon", 0, 7.65, 3.1, W - 1.2, 0.2, 0.2, "Coral", { mat = "neon" })
	-- the menu board: a cone, a cup and fries, no text
	part(list, "MenuBoard", 0, 5.8, 0.6, 9, 2.8, 0.2, "Violet")
	local z = 0.8
	ball(list, "MenuScoop", -3, 6.35, z, 1.0, "Pearl")
	part(list, "MenuCone", -3, 5.5, z, 0.55, 0.9, 0.2, "Peach")
	part(list, "MenuConeTip", -3, 4.95, z, 0.3, 0.3, 0.2, "Peach")
	part(list, "MenuCup", 0, 5.5, z, 1.0, 1.4, 0.2, "Coral")
	part(list, "MenuLid", 0, 6.3, z, 1.2, 0.2, 0.2, "Pearl")
	part(list, "MenuStraw", 0.25, 6.75, z, 0.18, 0.8, 0.18, "Peach", { rz = -20 })
	part(list, "MenuFryBox", 3, 5.4, z, 1.3, 1.1, 0.25, "CoralDeep")
	for i = -2, 2 do
		part(list, "MenuFry", 3 + i * 0.24, 6.35 + (i % 2) * 0.18, z - 0.02, 0.17, 0.9, 0.17, "Peach", { rz = -i * 6 })
	end
	return list
end

function ZonePropPlan.stalls(): { any }
	local list = {}
	for i, s in ZonePropPlan.Food.Stalls do
		local made = stallLocal()
		for _, p in made do
			p.name = ("Stall%d_%s"):format(i, p.name)
		end
		placed(list, s.x, s.z, s.yaw, made)
	end
	return list
end

function ZonePropPlan.foodLights(): { any }
	local list = {}
	for i, p in { { -115, 12 }, { -74, 12 }, { -55, 22 } } do
		table.insert(list, { name = "FoodWash" .. i, x = p[1], y = 12, z = p[2], rgb = ZonePropPlan.Food.LightColor, brightness = 1, range = 22 })
	end
	return list
end

-- Floor rings -----------------------------------------------------------------------------

ZonePropPlan.FloorY = 0.26 -- the centre of a 0.08 floor mark: its top stands clear of the aisle strips (top 0.2)

-- A ring of `sides` flat neon bars, `dia` across, 0.3 wide, a hair above the floor.
function ZonePropPlan.ring(name: string, x: number, z: number, dia: number, sides: number, color: string): { any }
	local list = {}
	local r = dia / 2
	local side = 2 * r * math.tan(math.pi / sides)
	for i = 1, sides do
		local a = (i - 1) / sides * 2 * math.pi
		part(list, name, x + math.sin(a) * r, ZonePropPlan.FloorY, z + math.cos(a) * r, side - 0.12, 0.08, 0.3, color, { mat = "neon", ry = math.deg(a) })
	end
	return list
end

local function append(list, more)
	for _, p in more do
		table.insert(list, p)
	end
end

-- Party Room ------------------------------------------------------------------------------

ZonePropPlan.Party = {
	Ceiling = 20,
	Balloons = { { 172, -170 }, { 219, -134 }, { 161, -141 }, { 227, -146 }, { 196.5, -173.5 }, { 221.5, -141 } },
	Arch = { from = { 195.5, -170.5 }, to = { 219.5, -144.5 }, base = 10, top = 17.5, balls = 17 },
	Tables = { { 178, -160 }, { 186, -168 } },
	-- `x1` is where the string is tied (a wall, or an arch balloon); flags stop at `flags`.
	Bunting = { { z = -164, x0 = 156.5, x1 = 200.8, flags = 199 }, { z = -142, x0 = 156.5, x1 = 231.5, flags = 231 } },
	BuntingY = 15.4,
	RingDia = 6.4,
	RingForward = 1.2, -- studs from the middle of a cabinet's seats, away from the cabinet
	LightColor = { 255, 160, 60 },
	ArcColor = { 255, 214, 102 },
	LowerShapes = { prefix = "Memphis_PartyRoom_03_", by = 3.5 }, -- the hanging shape the camera cut at the top
}

local PARTY_COLORS = { "Magenta", "Orange", "Sun" } -- no Lime: it is the ball pit's alone (docs/venue-aesthetic-map.md)

local function partyTable(x: number, z: number): { any }
	local list = {}
	disc(list, "PartyTableTop", x, 2.7, z, 4, 0.3, "Orange")
	disc(list, "PartyTableFoot", x, 0.15, z, 2, 0.3, "Ink")
	part(list, "PartyTableLeg", x, 1.4, z, 0.5, 2.4, 0.5, "Ink")
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local cx, cz = x + math.sin(a) * 3.1, z + math.cos(a) * 3.1
		local yaw = math.deg(a) -- a seat faces its -Z: toward the table
		part(list, "PartySeat", cx, 1.55, cz, 1.8, 0.4, 1.8, "Magenta", { ry = yaw, seat = true })
		part(list, "PartySeatLeg", cx, 0.675, cz, 0.5, 1.35, 0.5, "Ink", { ry = yaw })
		part(list, "PartySeatBack", cx + math.sin(a) * 0.95, 2.7, cz + math.cos(a) * 0.95, 1.8, 1.9, 0.25, "Magenta", { ry = yaw })
	end
	return list
end

-- `cabinets` = { { x, z } ... }: the spot in front of each Brick Buddies cabinet (the middle of its seats).
function ZonePropPlan.party(cabinets: { any }): { any }
	local P = ZonePropPlan.Party
	local list = {}
	for i, c in P.Balloons do
		for k, o in { { 0, 7.4, 0 }, { -0.9, 6.1, 0.4 }, { 0.8, 5.8, -0.4 } } do
			local color = PARTY_COLORS[(i + k) % #PARTY_COLORS + 1]
			ball(list, "Balloon", c[1] + o[1], o[2], c[2] + o[3], 1.8, color)
			beam(list, "BalloonString", { c[1], 0.3, c[2] }, { c[1] + o[1], o[2] - 0.85, c[2] + o[3] }, 0.08, "Pearl")
		end
		disc(list, "BalloonWeight", c[1], 0.2, c[2], 0.8, 0.4, "Ink")
	end
	local A = P.Arch
	for i = 0, A.balls - 1 do
		local t = i / (A.balls - 1)
		local y = A.base + (A.top - A.base) * math.sin(t * math.pi)
		ball(list, "ArchBalloon", A.from[1] + (A.to[1] - A.from[1]) * t, y, A.from[2] + (A.to[2] - A.from[2]) * t, 2.2, PARTY_COLORS[i % #PARTY_COLORS + 1])
	end
	for _, e in { A.from, A.to } do
		beam(list, "ArchPole", { e[1], 0.2, e[2] }, { e[1], A.base - 0.8, e[2] }, 0.3, "Ink")
	end
	for _, b in P.Bunting do
		beam(list, "BuntingString", { b.x0, P.BuntingY + 0.7, b.z }, { b.x1, P.BuntingY + 0.7, b.z }, 0.1, "Pearl")
		local n = math.floor((b.flags - b.x0) / 3)
		for i = 1, n do
			local x = b.x0 + (i - 0.5) * (b.flags - b.x0) / n
			part(list, "BuntingFlag", x, P.BuntingY, b.z, 0.95, 0.95, 0.12, PARTY_COLORS[i % #PARTY_COLORS + 1], { rz = 45 })
		end
	end
	for _, t in P.Tables do
		append(list, partyTable(t[1], t[2]))
	end
	for _, c in cabinets do
		append(list, ZonePropPlan.ring("CabinetRing", c.x, c.z, ZonePropPlan.Party.RingDia, 8, "Orange"))
	end
	return list
end

function ZonePropPlan.partyLights(): { any }
	local P = ZonePropPlan.Party
	local list = {}
	for i, p in { { 177, -165 }, { 208, -164 }, { 174, -138 }, { 214, -137 } } do
		table.insert(list, { name = "PartyFill" .. i, x = p[1], y = 15, z = p[2], rgb = P.LightColor, brightness = 1.4, range = 28 })
	end
	for i, p in { { 203, -158 }, { 213, -148 } } do
		table.insert(list, { name = "PartyArc" .. i, x = p[1], y = 14, z = p[2], rgb = P.ArcColor, brightness = 1, range = 18 })
	end
	return list
end

-- Video Alley -----------------------------------------------------------------------------

ZonePropPlan.Video = {
	Ceiling = 14,
	WallWest = 193.05, -- the inner faces of the alley's side walls
	WallEast = 230.95,
	TapeStep = 20,
	TapeClear = 4.8, -- no tape within this many studs (along the wall) of a cabinet's seat
	TapeZ = { -104, 28 },
	LightLock = { z0 = -64, z1 = -52, x = 204.4, top = 9.6 },
	Chevrons = { x = 214, z0 = 22, z1 = -104, step = 12 }, -- x: the alley aisle's centre
	Panels = { { "W", -92 }, { "E", -73 }, { "W", -34 }, { "E", -26 }, { "W", 8 }, { "E", 17 } },
	LightColor = { 150, 60, 255 },
	LightZ = { -100, -76, -52, -28, -4, 20 },
}

local function videoPanel(side: string, z: number, i: number): { any }
	local V = ZonePropPlan.Video
	local face = if side == "W" then V.WallWest else V.WallEast
	local inward = if side == "W" then 1 else -1
	local list = {}
	local function layer(name, depth, y, dz, h, w, color, o: any?)
		part(list, name, face + inward * depth, y, z + dz, 0.1, h, w, color, o)
	end
	layer("PanelPlate", 0.1, 11, 0, 4, 8, "Ink")
	local a, b = if i % 2 == 1 then "Magenta" else "Lime", if i % 2 == 1 then "Lime" else "Magenta"
	layer("PanelShape", 0.25, 11.3, -2.2, 1.5, 1.5, a, { mat = "neon", rx = 45 })
	local c = coin(list, "PanelShape", face + inward * 0.25, 10.4, z + 0.3, 1.6, 0.1, b, { mat = "neon" })
	c.ry = 0
	layer("PanelShape", 0.25, 11.9, 2.1, 0.3, 2.6, a, { mat = "neon", rx = 20 })
	return list
end

-- `stools` = { { x, z } ... }: every Run and Escape seat.
function ZonePropPlan.video(stools: { any }): { any }
	local V = ZonePropPlan.Video
	local L = V.LightLock
	local list = {}
	for z = V.TapeZ[1], V.TapeZ[2], V.TapeStep do
		for _, side in { { V.WallWest + 0.05, "W" }, { V.WallEast - 0.05, "E" } } do
			-- the west wall opens at the light-lock: no tape in the gap
			local blocked = false
			for _, s in stools do
				blocked = blocked or (math.abs(s.x - side[1]) < 12 and math.abs(s.z - z) < V.TapeClear)
			end
			if not blocked and (side[2] == "E" or z < L.z0 or z > L.z1) then
				part(list, "GlowTape", side[1], 6, z, 0.1, 4, 0.3, "Purple", { mat = "neon" })
			end
		end
	end
	local C = V.Chevrons
	for z = C.z0, C.z1, -C.step do
		for _, s in { -1, 1 } do
			-- two bars that meet at the point (toward -z, the far cabinets)
			part(list, "Chevron", C.x + s * 1.0, ZonePropPlan.FloorY + (s + 1) * 0.004, z, 2.5, 0.08, 0.6, "Lime", { mat = "neon", ry = -s * 38 })
		end
	end
	for i, p in V.Panels do
		append(list, videoPanel(p[1], p[2], i))
	end
	for _, z in { L.z0 + 1.25, L.z1 - 1.25 } do
		part(list, "LockPost", L.x, L.top / 2, z, 0.4, L.top, 0.4, "Purple", { mat = "neon" })
	end
	part(list, "LockHead", L.x, L.top + 0.2, (L.z0 + L.z1) / 2, 0.4, 0.4, L.z1 - L.z0 - 2.1, "Purple", { mat = "neon" })
	for _, s in stools do
		append(list, ZonePropPlan.ring("StoolRing", s.x, s.z, 3.6, 6, "Lime"))
	end
	return list
end

function ZonePropPlan.videoLights(): { any }
	local V = ZonePropPlan.Video
	local list = {}
	for i, z in V.LightZ do
		table.insert(list, { name = "AlleyViolet" .. i, x = V.Chevrons.x, y = 11, z = z, rgb = V.LightColor, brightness = 1.6, range = 26 })
	end
	return list
end

return ZonePropPlan
