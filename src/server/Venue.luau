--!nonstrict
-- Builds the venue into Workspace.Venue. It only builds when Workspace.Venue
-- is missing, so edits made to the venue in Studio stick.
--
-- A 400 x 320 stud entertainment arcade. Zones are spread out so proximity
-- voice in one zone doesn't carry into the next (Roblox voice fades out over
-- roughly 80 studs). Looking north from the spawn:
--
--   z 100..160  Lobby: spawn, prize wheel, prize display walls, directory
--   west  x -200..-60   z  -20..100  Board game café (9 tables)
--                       z -160..-20  Karaoke rooms, lounge pit 1
--   mid   x  -60.. 60   z   20..100  Snack bar
--                       z  -60.. 10  Lounge pit 2
--                       z -160..-70  Jumping puzzle up to the Sky Perch
--   east  x   60..200   z -160..100  Arcade floor (9 cabinets + machines)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)
local VenueStyle = require(script.Parent:FindFirstChild("VenueStyle") or game.ReplicatedStorage.Shared.VenueStyle)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local ArcadeUpgrade = require(script.Parent.ArcadeUpgrade)
local QuestBoardBuild = require(script.Parent.QuestBoardBuild)
local BallPitBuild = require(script.Parent.BallPitBuild)
local WestAnnexBuild = require(script.Parent.WestAnnexBuild)
local BumperRinkDress = require(script.Parent.BumperRinkDress)

local Venue = {}

local HEIGHT = 44
local WALL = 2
local X0, X1, Z0, Z1 = -200, 200, -160, 160

local WOOD = Color3.fromRGB(122, 84, 56)
local DARK_WOOD = Color3.fromRGB(84, 56, 38)
local NAVY = Color3.fromRGB(28, 24, 48)
local NEON_PINK = Color3.fromRGB(255, 60, 200)
local NEON_CYAN = Color3.fromRGB(60, 230, 255)
local NEON_GREEN = Color3.fromRGB(80, 255, 140)
local NEON_ORANGE = Color3.fromRGB(255, 140, 50)
local NEON_PURPLE = Color3.fromRGB(160, 100, 255)

-- Helpers -------------------------------------------------------------------------

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: { [string]: any } = { Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return part(parent, props)
end

local function deco(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return box(parent, name, size, cf, color, material, { CanCollide = false, CanQuery = false, CanTouch = false })
end

local function cylinder(
	parent: Instance,
	name: string,
	height: number,
	diameter: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	-- Cylinders run along their X axis; this stands them upright.
	return box(parent, name, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, {
		Shape = Enum.PartType.Cylinder,
		CanCollide = collide ~= false,
	})
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

local function spotlight(parent: BasePart, color: Color3, angle: number, range: number)
	local l = Instance.new("SpotLight")
	l.Color = color
	l.Angle = angle
	l.Range = range
	l.Brightness = 4
	l.Face = Enum.NormalId.Bottom
	l.Parent = parent
end

local function surfaceText(target: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?, background: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- Keep big signs' canvases a sensible size so their text always renders.
	gui.PixelsPerStud = math.min(40, 1000 / math.max(target.Size.X, target.Size.Y, target.Size.Z))
	gui.LightInfluence = 0
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = if background then 0 else 1
	label.BackgroundColor3 = background or Color3.new()
	label.Text = text
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = font or Enum.Font.FredokaOne
	label.TextColor3 = color
	label.Parent = gui
end

-- A double-sided hanging or standing sign. `cf` faces its text toward -Z
-- (Front) and +Z (Back).
local function sign(parent: Instance, cf: CFrame, size: Vector3, text: string, color: Color3, font: Enum.Font?)
	local board = deco(parent, "Sign", size, cf, Color3.fromRGB(26, 22, 36))
	surfaceText(board, Enum.NormalId.Front, text, color, font)
	surfaceText(board, Enum.NormalId.Back, text, color, font)
	return board
end

local function billboard(parent: BasePart, text: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 46)
	gui.MaxDistance = 36
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
end

-- An ordinary Roblox seat (sit by walking into it). Faces -Z of `cf`.
local function plainSeat(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Seat
	local s = Instance.new("Seat")
	s.Name = "Seat"
	s.Anchored = true
	s.Size = size
	s.CFrame = cf
	s.Color = color
	s.Material = Enum.Material.Fabric
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = parent
	return s
end

-- Floor slabs covering a rectangle except for rectangular holes (pits).
local function floorWithHoles(
	parent: Instance,
	name: string,
	xa: number,
	xb: number,
	za: number,
	zb: number,
	holes: { { number } },
	color: Color3,
	material: Enum.Material,
	topY: number
)
	local xs = { xa, xb }
	for _, h in holes do
		table.insert(xs, h[1])
		table.insert(xs, h[2])
	end
	table.sort(xs)
	for i = 1, #xs - 1 do
		local x0, x1 = xs[i], xs[i + 1]
		if x1 - x0 > 0.01 then
			local cuts = {}
			for _, h in holes do
				if h[1] <= x0 and h[2] >= x1 then
					table.insert(cuts, { h[3], h[4] })
				end
			end
			table.sort(cuts, function(a, b)
				return a[1] < b[1]
			end)
			local z = za
			for _, cut in cuts do
				if cut[1] > z then
					box(parent, name, Vector3.new(x1 - x0, 1, cut[1] - z), CFrame.new((x0 + x1) / 2, topY - 0.5, (z + cut[1]) / 2), color, material)
				end
				z = math.max(z, cut[2])
			end
			if zb > z then
				box(parent, name, Vector3.new(x1 - x0, 1, zb - z), CFrame.new((x0 + x1) / 2, topY - 0.5, (z + zb) / 2), color, material)
			end
		end
	end
end

local function newFolder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	return f
end

-- Is `instance` inside a staged venue (VenueV2 before its cutover, marked with a `Staged`
-- attribute)? Staged stations are built without the GameStation tag, so the live game
-- (StationService, Boards, FirstHint, DevCommands) does not register a second copy.
local function isStaged(instance: Instance?): boolean
	local node = instance
	while node do
		if node:GetAttribute("Staged") == true then
			return true
		end
		node = node.Parent
	end
	return false
end

local function station(parent: Instance, gameType: string, n: number): Model
	local model = Instance.new("Model")
	model.Name = ("%s_%d"):format(gameType, n)
	model:SetAttribute("GameType", gameType)
	if not isStaged(parent) then
		CollectionService:AddTag(model, "GameStation")
	end
	model.Parent = parent
	return model
end

-- A seat players sit in through the station's prompt. Faces -Z of `cf`.
local function stationSeat(model: Model, name: string, cf: CFrame, color: Color3, withBack: boolean)
	local s = Instance.new("Seat")
	s.Name = name
	s.Anchored = true
	s.Size = Vector3.new(2.4, 0.8, 2.4)
	s.CFrame = cf
	s.Color = color
	s.Material = Enum.Material.Fabric
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = model
	box(
		model,
		"SeatBase",
		Vector3.new(1, cf.Position.Y - 0.4, 1),
		CFrame.new(cf.Position.X, (cf.Position.Y - 0.4) / 2, cf.Position.Z),
		Color3.fromRGB(60, 50, 45)
	)
	if withBack then
		box(model, "SeatBack", Vector3.new(2.4, 1.4, 0.4), cf * CFrame.new(0, 0.9, 1.2), color, Enum.Material.Fabric)
	end
end

-- Board game tables -------------------------------------------------------------

local function checkersTop(model: Model, top: CFrame)
	for r = 1, 8 do
		for c = 1, 8 do
			deco(
				model,
				"Square",
				Vector3.new(0.6, 0.1, 0.6),
				top * CFrame.new((c - 4.5) * 0.6, 0.05, (r - 4.5) * 0.6),
				if (r + c) % 2 == 1 then Color3.fromRGB(70, 40, 30) else Color3.fromRGB(235, 220, 190)
			)
		end
	end
end

local function mancalaTop(model: Model, top: CFrame)
	deco(model, "MancalaBoard", Vector3.new(4.6, 0.3, 1.8), top * CFrame.new(0, 0.15, 0), Color3.fromRGB(160, 110, 60), Enum.Material.Wood)
	for i = 1, 6 do
		for _, z in { -0.45, 0.45 } do
			local pit = cylinder(model, "Pit", 0.1, 0.55, top * CFrame.new((i - 3.5) * 0.6, 0.31, z), Color3.fromRGB(90, 60, 30), nil, false)
			pit.CanQuery = false
		end
	end
end

local function fourTop(model: Model, top: CFrame)
	deco(model, "Frame", Vector3.new(4.2, 3.6, 0.3), top * CFrame.new(0, 1.9, 0), Color3.fromRGB(196, 140, 60), Enum.Material.Wood)
	for r = 1, 6 do
		for c = 1, 7 do
			local tint = (r * 7 + c) % 5
			deco(
				model,
				"Hole",
				Vector3.new(0.32, 0.42, 0.42),
				top * CFrame.new((c - 4) * 0.55, 0.4 + r * 0.52, 0) * CFrame.Angles(0, math.rad(90), 0),
				if r <= 2 and tint == 0
					then Color3.fromRGB(220, 50, 50)
					elseif r <= 2 and tint == 1 then Color3.fromRGB(50, 110, 230)
					else Color3.fromRGB(60, 40, 25)
			).Shape =
				Enum.PartType.Cylinder
		end
	end
end

local function boardTable(parent: Instance, gameType: string, n: number, cf: CFrame)
	local model = station(parent, gameType, n)
	local top = cf * CFrame.new(0, 2.6, 0)
	box(model, "TableTop", Vector3.new(6, 0.4, 5), top, WOOD, Enum.Material.Wood)
	box(model, "TableLeg", Vector3.new(1, 2.4, 1), cf * CFrame.new(0, 1.2, 0), DARK_WOOD)
	local surface = top * CFrame.new(0, 0.2, 0)
	if gameType == "Checkers" then
		checkersTop(model, surface)
	elseif gameType == "Mancala" then
		mancalaTop(model, surface)
	else
		fourTop(model, surface)
	end
	local chair = Color3.fromRGB(150, 70, 60)
	stationSeat(model, "Seat1", cf * CFrame.new(0, 1.6, 4.4), chair, true)
	stationSeat(model, "Seat2", cf * CFrame.new(0, 1.6, -4.4) * CFrame.Angles(0, math.pi, 0), chair, true)
	local label = deco(model, "Label", Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 5, 0), Color3.new())
	label.Transparency = 1
	billboard(label, Config.GameNames[gameType], Color3.fromRGB(255, 236, 200))
end

-- Arcade cabinets -----------------------------------------------------------------

-- Stool colors match each racer's car color.
local CAR_SEAT_COLORS = {
	Color3.fromRGB(230, 60, 60),
	Color3.fromRGB(60, 130, 240),
	Color3.fromRGB(70, 200, 90),
	Color3.fromRGB(250, 200, 50),
}

local CABINET_GLOW = { Snake = NEON_GREEN, BrickBuddies = NEON_ORANGE, SnackDrop = Color3.fromRGB(255, 210, 60), RunEscape = NEON_PURPLE }

-- The screen faces +Z of `cf`; players sit on the +Z side facing it.
local function cabinet(parent: Instance, gameType: string, n: number, cf: CFrame)
	local model = station(parent, gameType, n)
	local two = Config.SeatsRequired[gameType] == 2
	local width = if two then 7 else 5
	local glow = CABINET_GLOW[gameType]
	box(model, "Body", Vector3.new(width, 9, 4), cf * CFrame.new(0, 4.5, 0), Color3.fromRGB(25, 25, 40))
	local screen = box(model, "Screen", Vector3.new(width - 1.2, 3.6, 0.2), cf * CFrame.new(0, 5.8, 2.05), Color3.fromRGB(10, 10, 20), Enum.Material.Glass)
	surfaceText(screen, Enum.NormalId.Back, Config.GameNames[gameType], glow, Enum.Font.Arcade, Color3.fromRGB(8, 8, 18))
	deco(model, "Marquee", Vector3.new(width, 1, 0.4), cf * CFrame.new(0, 8.6, 2.1), glow, Enum.Material.Neon)
	box(model, "Panel", Vector3.new(width, 0.4, 1.6), cf * CFrame.new(0, 3.4, 2.6) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(40, 40, 60))
	local glowPart = deco(model, "Glow", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 5, 4), glow)
	glowPart.Transparency = 1
	light(glowPart, glow, 12, 1.2)
	local stool = Color3.fromRGB(200, 40, 90)
	if two then
		stationSeat(model, "Seat1", cf * CFrame.new(-1.8, 1.6, 5.2), stool, false)
		stationSeat(model, "Seat2", cf * CFrame.new(1.8, 1.6, 5.2), stool, false)
	else
		stationSeat(model, "Seat1", cf * CFrame.new(0, 1.6, 5.2), stool, false)
	end
end

-- Shared furniture --------------------------------------------------------------

local function plant(parent: Instance, pos: Vector3, scale: number?)
	local s = scale or 1
	cylinder(parent, "Pot", 2.4 * s, 2.2 * s, CFrame.new(pos + Vector3.new(0, 1.2 * s, 0)), Color3.fromRGB(180, 100, 70))
	deco(parent, "Leaves", Vector3.new(3.4, 3.4, 3.4) * s, CFrame.new(pos + Vector3.new(0, 3.6 * s, 0)), Color3.fromRGB(70, 140, 70), Enum.Material.Grass).Shape =
		Enum.PartType.Ball
end

local function floorLamp(parent: Instance, pos: Vector3, color: Color3)
	box(parent, "LampPole", Vector3.new(0.4, 7, 0.4), CFrame.new(pos + Vector3.new(0, 3.5, 0)), Color3.fromRGB(40, 36, 30), Enum.Material.Metal)
	local shade = cylinder(parent, "LampShade", 1.6, 2.4, CFrame.new(pos + Vector3.new(0, 7.4, 0)), color, Enum.Material.Neon, false)
	light(shade, Color3.fromRGB(255, 190, 120), 18, 1.2)
end

-- A couch whose cushions are ordinary seats. Faces -Z of `cf`.
local function couch(parent: Instance, cf: CFrame, color: Color3, seats: number)
	local width = seats * 3
	box(parent, "CouchBase", Vector3.new(width + 2, 1.4, 3.4), cf * CFrame.new(0, 0.7, 0), color, Enum.Material.Fabric)
	box(parent, "CouchBack", Vector3.new(width + 2, 3, 1), cf * CFrame.new(0, 2, 1.7), color, Enum.Material.Fabric)
	for _, x in { -(width / 2 + 0.5), width / 2 + 0.5 } do
		box(parent, "CouchArm", Vector3.new(1, 2.4, 3.4), cf * CFrame.new(x, 1.2, 0), color, Enum.Material.Fabric)
	end
	for i = 1, seats do
		plainSeat(parent, cf * CFrame.new((i - (seats + 1) / 2) * 3, 1.6, -0.2), Vector3.new(2.8, 0.4, 2.6), color:Lerp(Color3.new(1, 1, 1), 0.1))
	end
end

-- A bar stool with an ordinary seat. Faces -Z of `cf`.
local function stool(parent: Instance, cf: CFrame, color: Color3): Seat
	box(parent, "StoolPole", Vector3.new(0.4, 3, 0.4), cf * CFrame.new(0, 1.5, 0), Color3.fromRGB(180, 180, 190), Enum.Material.Metal)
	cylinder(parent, "StoolFoot", 0.3, 1.8, cf * CFrame.new(0, 0.15, 0), Color3.fromRGB(180, 180, 190), Enum.Material.Metal)
	return plainSeat(parent, cf * CFrame.new(0, 3.2, 0), Vector3.new(1.8, 0.4, 1.8), color)
end

local function screenTV(parent: Instance, cf: CFrame, text: string)
	box(parent, "TVStand", Vector3.new(1, 5, 1), cf * CFrame.new(0, 2.5, 0.6), Color3.fromRGB(30, 30, 36), Enum.Material.Metal)
	local screen = box(parent, "TV", Vector3.new(14, 8, 0.6), cf * CFrame.new(0, 8, 0), Color3.fromRGB(12, 12, 18))
	surfaceText(screen, Enum.NormalId.Front, text, Color3.fromRGB(120, 220, 255), Enum.Font.FredokaOne, Color3.fromRGB(20, 30, 60))
	local glow = deco(parent, "TVGlow", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 8, -3), Color3.new())
	glow.Transparency = 1
	light(glow, Color3.fromRGB(120, 200, 255), 16, 1)
end

-- Shell: floors, walls, ceiling ------------------------------------------------------

local PIT1 = { -180, -136, -90, -56 } -- x0, x1, z0, z1
local PIT2 = { -24, 24, -48, -8 }
local PIT_DEPTH = 2.5

local function buildShell(venue: Instance)
	local shell = newFolder("Shell")
	-- Base floor (concrete-look walkways) with holes for the lounge pits
	floorWithHoles(shell, "Floor", X0, X1, Z0, Z1, { PIT1, PIT2 }, Color3.fromRGB(70, 66, 74), Enum.Material.Concrete, 0)
	local wall = Color3.fromRGB(46, 40, 64)
	box(shell, "WallNorth", Vector3.new(X1 - X0 + WALL * 2, HEIGHT, WALL), CFrame.new(0, HEIGHT / 2, Z0 - WALL / 2), wall)
	box(shell, "WallSouth", Vector3.new(X1 - X0 + WALL * 2, HEIGHT, WALL), CFrame.new(0, HEIGHT / 2, Z1 + WALL / 2), wall)
	box(shell, "WallWest", Vector3.new(WALL, HEIGHT, Z1 - Z0), CFrame.new(X0 - WALL / 2, HEIGHT / 2, 0), wall)
	box(shell, "WallEast", Vector3.new(WALL, HEIGHT, Z1 - Z0), CFrame.new(X1 + WALL / 2, HEIGHT / 2, 0), wall)
	box(shell, "Ceiling", Vector3.new(X1 - X0 + WALL * 2, 1, Z1 - Z0 + WALL * 2), CFrame.new(0, HEIGHT + 0.5, 0), Color3.fromRGB(30, 26, 40))

	-- Partial walls between zones, 16 high so the space still feels open
	local h = 16
	local inner = Color3.fromRGB(60, 52, 80)
	local function wallX(x: number, za: number, zb: number)
		box(shell, "InnerWall", Vector3.new(WALL, h, zb - za), CFrame.new(x, h / 2, (za + zb) / 2), inner)
		deco(shell, "WallTrim", Vector3.new(WALL + 0.2, 0.4, zb - za), CFrame.new(x, h, (za + zb) / 2), NEON_PURPLE, Enum.Material.Neon)
	end
	local function wallZ(z: number, xa: number, xb: number)
		box(shell, "InnerWall", Vector3.new(xb - xa, h, WALL), CFrame.new((xa + xb) / 2, h / 2, z), inner)
		deco(shell, "WallTrim", Vector3.new(xb - xa, 0.4, WALL + 0.2), CFrame.new((xa + xb) / 2, h, z), NEON_PURPLE, Enum.Material.Neon)
	end
	-- Lobby / zones boundary at z = 100, with openings to the café, middle and arcade
	wallZ(100, -200, -145)
	wallZ(100, -105, -20)
	wallZ(100, 20, 105)
	wallZ(100, 145, 200)
	-- Café east wall (x = -60), opening at z 40..64
	wallX(-60, -20, 40)
	wallX(-60, 64, 100)
	-- Arcade west wall (x = 60), openings at z 40..64 and -100..-76
	wallX(60, -160, -100)
	wallX(60, -76, 40)
	wallX(60, 64, 100)

	-- Ceiling lights
	for x = -175, 175, 50 do
		for z = -135, 135, 54 do
			local lamp = deco(shell, "CeilingLamp", Vector3.new(3, 0.4, 3), CFrame.new(x, HEIGHT - 0.4, z), Color3.fromRGB(255, 240, 220), Enum.Material.Neon)
			light(lamp, Color3.fromRGB(255, 236, 214), 44, 0.9)
		end
	end
	shell.Parent = venue
end

-- Lobby and prize corner -------------------------------------------------------------

-- Prize wheel -----------------------------------------------------------------------

local PRIZE = Vector3.new(-45, 0, 125) -- the stage's centre in the lobby
local WHEEL_VERSION = 3
local WHEEL_RADIUS = 8.2 -- the gold disc; the wedges sit just inside it
local WHEEL_SEGMENTS = Config.WheelArt.Segments -- as in the spin menu
local WHEEL_LIGHT = Palette.Violet -- the two neutral tones; they never map to rarity
local WHEEL_DARK = Palette.Trim

-- A flat triangle from two WedgeParts, `thickness` deep along the plane's normal.
local function triangle(parent: Instance, a: Vector3, b: Vector3, c: Vector3, thickness: number, color: Color3)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local function wedge(size: Vector3, cf: CFrame)
		local w = Instance.new("WedgePart")
		w.Name = "Wedge"
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
		w.Material = Enum.Material.SmoothPlastic
		w.Color = color
		w.Size = size
		w.CFrame = cf
		w.Parent = parent
	end
	wedge(Vector3.new(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(Vector3.new(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
end

-- The lobby prize wheel: eight wedges in two neutral tones on a gold disc, a
-- hub and a pointer. Parts sit at separate depths, so nothing z-fights. The
-- client turns the "Wheel" model (see client/VenueWheel) and opens Prize
-- Wheels from the prompt.
function Venue.buildPrizeWheel(corner: Model)
	local center = CFrame.new(PRIZE + Vector3.new(0, 13, -4)) -- the disc faces +Z, toward the entrance
	CollectionService:AddTag(corner, Config.Venue.WheelTag) -- clients find the wheel by this tag, not by its path
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	wheel.Parent = corner
	-- The hub is a cylinder whose axis (its local X) is the disc's normal.
	local hub = deco(
		wheel,
		"Hub",
		Vector3.new(0.8, 3.2, 3.2),
		center * CFrame.new(0, 0, 0.9) * CFrame.Angles(0, math.rad(90), 0),
		if Config.VenueWheel.FaceDecal then Palette.Cyan else Palette.Gold, -- a small cyan hub with the printed face (glow colour, small)
		Enum.Material.Metal
	)
	hub.Shape = Enum.PartType.Cylinder
	wheel.PrimaryPart = hub
	deco(
		wheel,
		"Outline",
		Vector3.new(0.4, WHEEL_RADIUS * 2.12, WHEEL_RADIUS * 2.12),
		center * CFrame.new(0, 0, -0.5) * CFrame.Angles(0, math.rad(90), 0),
		Palette.Wall
	).Shape =
		Enum.PartType.Cylinder
	local rim = deco(
		wheel,
		"Rim",
		Vector3.new(0.5, WHEEL_RADIUS * 2, WHEEL_RADIUS * 2),
		center * CFrame.new(0, 0, -0.2) * CFrame.Angles(0, math.rad(90), 0),
		if Config.VenueWheel.FaceDecal then Palette.Steel else Palette.Gold, -- chrome, so the gold Legendary flash reads
		Enum.Material.Metal
	)
	rim.Shape = Enum.PartType.Cylinder
	if Config.VenueWheel.FaceDecal then
		-- The printed face: one decal on the cylinder's cap that looks toward the entrance (local -X after the quarter turn).
		local decal = Instance.new("Decal")
		decal.Name = "Face"
		decal.Face = Enum.NormalId.Left
		decal.Texture = Config.VenueWheel.FaceDecal
		decal.Parent = rim
	end
	local r = WHEEL_RADIUS * 0.92
	local half = math.rad(180 / WHEEL_SEGMENTS)
	local face = Config.VenueWheel.FaceDecal
	for i = 1, if face then 0 else WHEEL_SEGMENTS do
		local mid = (i - 1) * half * 2 -- clockwise from the top
		local function at(angle: number): Vector3
			return (center * CFrame.new(math.sin(angle) * r, math.cos(angle) * r, 0.2)).Position
		end
		triangle(wheel, (center * CFrame.new(0, 0, 0.2)).Position, at(mid - half), at(mid + half), 0.4, if i % 2 == 1 then WHEEL_LIGHT else WHEEL_DARK)
	end
	deco(
		corner,
		"Pointer",
		Vector3.new(1.2, 2, 0.6),
		CFrame.new(PRIZE + Vector3.new(0, 13 + WHEEL_RADIUS + 0.8, -3.2)) * CFrame.Angles(0, 0, math.rad(45)),
		if Config.VenueWheel.FaceDecal then Palette.Cyan else Palette.Coral, -- a small cyan pointer, never red against a gold flash
		Enum.Material.SmoothPlastic
	)
	local glow = deco(corner, "Glow", Vector3.new(0.2, 0.2, 0.2), CFrame.new(PRIZE + Vector3.new(0, 13, 4)), Color3.new())
	glow.Transparency = 1
	light(glow, Color3.fromRGB(255, 220, 160), 28, 1.5)
	-- One prompt opens Prize Wheels; the client hides it while seated.
	local spot = deco(corner, "WheelPromptPart", Vector3.new(4, 1, 4), CFrame.new(PRIZE + Vector3.new(0, 2, 6)), Color3.new())
	spot.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WheelPrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Prize Wheels"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	corner:SetAttribute("WheelVersion", WHEEL_VERSION)
end

-- Swaps a saved venue's old prize wheel for the current one.
function Venue.replacePrizeWheel(lobby: Instance)
	local corner = lobby:FindFirstChild("PrizeCorner")
	if not corner then
		return
	end
	CollectionService:AddTag(corner, Config.Venue.WheelTag) -- a saved venue gets the tag even when its wheel is current
	if corner:GetAttribute("WheelVersion") == WHEEL_VERSION then
		return
	end
	for _, name in { "Wheel", "Pointer", "Glow", "WheelPromptPart" } do
		local old = corner:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	Venue.buildPrizeWheel(corner)
end

local function buildLobby(venue: Instance)
	local lobby = newFolder("Lobby")
	box(lobby, "Floor", Vector3.new(400, 0.1, 60), CFrame.new(0, 0.05, 130), Color3.fromRGB(235, 230, 222), Enum.Material.Marble)
	-- Checkered entrance runner
	for i = 0, 9 do
		deco(
			lobby,
			"Runner",
			Vector3.new(12, 0.1, 6),
			CFrame.new(0, 0.12, 157 - i * 6),
			if i % 2 == 0 then Color3.fromRGB(30, 30, 36) else Color3.fromRGB(240, 236, 228)
		)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, 0.2, 140) * CFrame.Angles(0, 0, 0)
	spawn.Color = Color3.fromRGB(230, 190, 110)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = lobby
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	-- Glass entrance doors on the south wall
	for _, x in { -8, 8 } do
		deco(lobby, "Door", Vector3.new(14, 14, 0.4), CFrame.new(x, 7, 159.6), Color3.fromRGB(160, 210, 230), Enum.Material.Glass).Transparency = 0.4
	end
	sign(lobby, CFrame.new(0, 22, 158.8), Vector3.new(60, 8, 0.4), "Board Game Hangout", Color3.fromRGB(255, 210, 90))

	-- Zone signs over each opening in the lobby wall
	sign(lobby, CFrame.new(-125, 19, 100), Vector3.new(36, 5, 0.4), "Board Game Café", Color3.fromRGB(255, 220, 170))
	sign(lobby, CFrame.new(0, 19, 100), Vector3.new(44, 5, 0.4), "Snack Bar · Lounge · Sky Climb", Color3.fromRGB(150, 230, 255))
	sign(lobby, CFrame.new(125, 19, 100), Vector3.new(36, 5, 0.4), "ARCADE", NEON_PINK, Enum.Font.Arcade)

	-- Directory board near the spawn
	local board = box(lobby, "Directory", Vector3.new(16, 10, 0.6), CFrame.new(24, 7, 132) * CFrame.Angles(0, math.rad(-25), 0), Color3.fromRGB(26, 22, 36))
	surfaceText(
		board,
		Enum.NormalId.Front,
		"WHERE TO?\n\n← Board Game Café\n↑ Snack Bar & Lounge\n↑ Karaoke · Sky Climb (back)\n→ Arcade\n\nPrize Wheels: just to your left!",
		Color3.fromRGB(255, 236, 200),
		Enum.Font.GothamBold
	)
	surfaceText(
		board,
		Enum.NormalId.Back,
		"WHERE TO?\n\n← Board Game Café\n↑ Snack Bar & Lounge\n↑ Karaoke · Sky Climb (back)\n→ Arcade\n\nPrize Wheels: just to your left!",
		Color3.fromRGB(255, 236, 200),
		Enum.Font.GothamBold
	)
	box(lobby, "DirectoryPost", Vector3.new(1, 2, 1), CFrame.new(24, 1, 132), Color3.fromRGB(40, 40, 50), Enum.Material.Metal)

	-- Prize corner: the wheel (see buildPrizeWheel), on the west side of the
	-- lobby so it doesn't block the doorway north.
	local corner = Instance.new("Model")
	corner.Name = "PrizeCorner"
	corner.Parent = lobby
	cylinder(corner, "Stage", 1, 26, CFrame.new(PRIZE + Vector3.new(0, 0.5, 0)), Color3.fromRGB(60, 40, 90))
	box(corner, "Stand", Vector3.new(2, 10, 2), CFrame.new(PRIZE + Vector3.new(0, 5, -5)), Color3.fromRGB(200, 170, 60), Enum.Material.Metal)
	sign(corner, CFrame.new(PRIZE + Vector3.new(0, 2.6, 11)), Vector3.new(14, 2.4, 0.4), "Prize Wheels", Color3.fromRGB(255, 220, 120))
	Venue.buildPrizeWheel(corner)

	-- Prize display walls: shelves of plush prizes along the south wall
	local plushColors = {
		Color3.fromRGB(255, 140, 180),
		Color3.fromRGB(140, 200, 255),
		Color3.fromRGB(255, 220, 120),
		Color3.fromRGB(160, 240, 160),
		Color3.fromRGB(200, 160, 255),
	}
	for _, side in { -1, 1 } do
		local cx = side * 120
		box(lobby, "PrizeWall", Vector3.new(70, 18, 2), CFrame.new(cx, 9, 158.5), Color3.fromRGB(60, 30, 80))
		sign(lobby, CFrame.new(cx, 20, 157), Vector3.new(30, 4, 0.4), "PRIZE COUNTER", Color3.fromRGB(255, 220, 120))
		for shelf = 0, 3 do
			local y = 2 + shelf * 4
			deco(lobby, "Shelf", Vector3.new(66, 0.4, 2), CFrame.new(cx, y, 156.6), Color3.fromRGB(230, 220, 200), Enum.Material.Wood)
			for k = 0, 10 do
				local p = deco(
					lobby,
					"Plush",
					Vector3.new(2.2, 2.2, 2.2),
					CFrame.new(cx - 30 + k * 6, y + 1.3, 156.6),
					plushColors[(k + shelf + side) % #plushColors + 1],
					Enum.Material.Fabric
				)
				p.Shape = Enum.PartType.Ball
			end
		end
		box(lobby, "Counter", Vector3.new(40, 4, 4), CFrame.new(cx, 2, 150), Color3.fromRGB(80, 40, 100))
		deco(lobby, "CounterTop", Vector3.new(41, 0.4, 4.6), CFrame.new(cx, 4.2, 150), NEON_PINK, Enum.Material.Neon)
	end
	for _, x in { -60, -35, 35, 60 } do
		plant(lobby, Vector3.new(x, 0, 104))
	end
	lobby.Parent = venue
end

-- Board game café --------------------------------------------------------------------

local function buildCafe(venue: Instance)
	local cafe = newFolder("BoardGameCafe")
	box(cafe, "Floor", Vector3.new(140, 0.1, 120), CFrame.new(-130, 0.05, 40), Color3.fromRGB(150, 105, 70), Enum.Material.WoodPlanks)

	-- Three cozy clusters, one per game, each on its own rug around a lamp
	local clusters = {
		{ game = "Checkers", center = Vector3.new(-170, 0, 68), rug = Color3.fromRGB(104, 122, 92) },
		{ game = "Mancala", center = Vector3.new(-108, 0, 72), rug = Color3.fromRGB(150, 90, 70) },
		{ game = "FourInRow", center = Vector3.new(-140, 0, 14), rug = Color3.fromRGB(90, 110, 150) },
	}
	for _, c in clusters do
		cylinder(cafe, "Rug", 0.1, 34, CFrame.new(c.center + Vector3.new(0, 0.12, 0)), c.rug, Enum.Material.Fabric, false)
		floorLamp(cafe, c.center, Color3.fromRGB(255, 210, 150))
		for n = 1, Config.CopiesPerGame do
			local theta = math.rad(90 + (n - 1) * 120)
			local pos = c.center + Vector3.new(math.cos(theta) * 11, 0, math.sin(theta) * 11)
			-- Seats point toward and away from the lamp
			local cf = CFrame.lookAt(pos, c.center) * CFrame.Angles(0, 0, 0)
			boardTable(cafe, c.game, n, CFrame.new(pos) * cf.Rotation)
		end
		-- Pendant lamp above each cluster
		local pendant =
			deco(cafe, "Pendant", Vector3.new(4, 1.4, 4), CFrame.new(c.center + Vector3.new(0, 18, 0)), Color3.fromRGB(255, 200, 140), Enum.Material.Neon)
		pendant.Shape = Enum.PartType.Ball
		light(pendant, Color3.fromRGB(255, 190, 120), 28, 1.2)
		deco(
			cafe,
			"PendantCord",
			Vector3.new(0.2, HEIGHT - 18, 0.2),
			CFrame.new(c.center + Vector3.new(0, 18 + (HEIGHT - 18) / 2, 0)),
			Color3.fromRGB(30, 30, 30)
		)
	end

	-- Bookshelves along the west wall
	local bookColors =
		{ Color3.fromRGB(180, 60, 60), Color3.fromRGB(60, 120, 180), Color3.fromRGB(220, 180, 60), Color3.fromRGB(80, 150, 90), Color3.fromRGB(150, 90, 160) }
	for i = 0, 4 do
		local z = -10 + i * 22
		box(cafe, "Bookshelf", Vector3.new(3, 14, 16), CFrame.new(-198, 7, z), DARK_WOOD, Enum.Material.Wood)
		for shelf = 0, 3 do
			for b = 0, 6 do
				deco(
					cafe,
					"Book",
					Vector3.new(1.4, 2.2, 1.2),
					CFrame.new(-196.4, 2 + shelf * 3.2, z - 6 + b * 2),
					bookColors[(i + shelf + b) % #bookColors + 1]
				)
			end
		end
	end
	-- Couches facing the clusters, plants and a sign
	couch(cafe, CFrame.new(-90, 0, 96) * CFrame.Angles(0, 0, 0), Color3.fromRGB(120, 140, 100), 3)
	couch(cafe, CFrame.new(-185, 0, -12) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(150, 110, 90), 3)
	for _, p in { Vector3.new(-70, 0, 92), Vector3.new(-70, 0, -12), Vector3.new(-190, 0, 92), Vector3.new(-120, 0, 44), Vector3.new(-155, 0, 44) } do
		plant(cafe, p)
	end
	sign(cafe, CFrame.new(-130, 24, 40) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(30, 5, 0.4), "Board Game Café", Color3.fromRGB(255, 220, 170))
	cafe.Parent = venue
end

-- Snack bar ------------------------------------------------------------------------

local function buildSnackBar(venue: Instance)
	local bar = newFolder("SnackBar")
	box(bar, "Floor", Vector3.new(120, 0.1, 80), CFrame.new(0, 0.05, 60), Color3.fromRGB(200, 60, 60), Enum.Material.Slate)
	-- Checker border
	for i = 0, 19 do
		deco(bar, "Tile", Vector3.new(6, 0.1, 4), CFrame.new(-57 + i * 6, 0.12, 22), if i % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromRGB(20, 20, 20))
	end
	-- Counter along the east side, kitchen wall behind it. Kept north of the
	-- arcade doorway (z 40..64) and clear of the central walkway.
	box(bar, "Counter", Vector3.new(4, 4, 30), CFrame.new(46, 2, 82), Color3.fromRGB(240, 240, 235))
	deco(bar, "CounterTop", Vector3.new(5, 0.5, 32), CFrame.new(46, 4.25, 82), Color3.fromRGB(30, 30, 36), Enum.Material.Marble)
	deco(bar, "CounterNeon", Vector3.new(0.4, 0.4, 30), CFrame.new(43.9, 1, 82), NEON_CYAN, Enum.Material.Neon)
	box(bar, "KitchenWall", Vector3.new(2, 16, 32), CFrame.new(57, 8, 82), Color3.fromRGB(240, 236, 228), Enum.Material.Brick)
	local menu = box(bar, "MenuBoard", Vector3.new(0.5, 9, 26), CFrame.new(55.8, 12, 82), Color3.fromRGB(24, 24, 28))
	surfaceText(
		menu,
		Enum.NormalId.Left,
		"SNACKS\nCheesy Dice Fries · Checkmate Nachos · Pixel Pizza\nBagel Bites · Rainbow Slush · Ticket Twister Pretzel",
		Color3.fromRGB(255, 230, 150),
		Enum.Font.GothamBold
	)
	for z = 70, 94, 8 do
		local lamp = deco(bar, "BarLamp", Vector3.new(2, 2, 2), CFrame.new(46, 12, z), Color3.fromRGB(255, 220, 160), Enum.Material.Neon)
		lamp.Shape = Enum.PartType.Ball
		light(lamp, Color3.fromRGB(255, 210, 160), 14, 1)
		deco(bar, "BarLampCord", Vector3.new(0.2, HEIGHT - 12, 0.2), CFrame.new(46, 12 + (HEIGHT - 12) / 2, z), Color3.fromRGB(30, 30, 30))
	end
	-- 6 bar stools along the counter, facing it (east)
	for i = 0, 5 do
		-- Sitting on a counter stool opens the snack menu (SnackService).
		stool(bar, CFrame.new(41, 0, 71 + i * 4.5) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(220, 50, 60)):SetAttribute("SnackStool", true)
	end
	-- High-top tables with stools, off the central walkway
	for _, pos in { Vector3.new(-42, 0, 86), Vector3.new(-42, 0, 72), Vector3.new(-22, 0, 34), Vector3.new(24, 0, 34) } do
		box(bar, "HighTopLeg", Vector3.new(0.8, 4, 0.8), CFrame.new(pos + Vector3.new(0, 2, 0)), Color3.fromRGB(40, 40, 46), Enum.Material.Metal)
		cylinder(bar, "HighTop", 0.4, 5, CFrame.new(pos + Vector3.new(0, 4.2, 0)), Color3.fromRGB(240, 240, 235))
		stool(bar, CFrame.new(pos + Vector3.new(0, 0, 3.6)), Color3.fromRGB(60, 160, 220))
		stool(bar, CFrame.new(pos + Vector3.new(0, 0, -3.6)) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(60, 160, 220))
	end
	sign(bar, CFrame.new(46, 21, 82) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(24, 5, 0.4), "Snack Bar", Color3.fromRGB(255, 120, 120))
	bar.Parent = venue
end

-- Lounge pits ------------------------------------------------------------------------

local function loungePit(parent: Instance, rect: { number }, name: string, couchColor: Color3, tvText: string)
	local pit = newFolder(name)
	local x0, x1, z0, z1 = rect[1], rect[2], rect[3], rect[4]
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local w, d = x1 - x0, z1 - z0
	box(pit, "PitFloor", Vector3.new(w, 1, d), CFrame.new(cx, -PIT_DEPTH - 0.5, cz), Color3.fromRGB(70, 50, 90), Enum.Material.Fabric)
	-- Pit walls (the edge of the main floor) with a neon lip
	for _, side in { { cx, z0, w, true }, { cx, z1, w, true }, { x0, cz, d, false }, { x1, cz, d, false } } do
		local alongX = side[4] :: boolean
		local size = if alongX then Vector3.new(side[3] :: number, PIT_DEPTH, 0.6) else Vector3.new(0.6, PIT_DEPTH, side[3] :: number)
		box(pit, "PitWall", size, CFrame.new(side[1] :: number, -PIT_DEPTH / 2, side[2] :: number), Color3.fromRGB(50, 40, 70))
		deco(
			pit,
			"PitLip",
			size + Vector3.new(0.2, -PIT_DEPTH + 0.3, 0.2),
			CFrame.new(side[1] :: number, 0.15, side[2] :: number),
			NEON_CYAN,
			Enum.Material.Neon
		)
	end
	-- Steps down on the south side
	box(pit, "Step", Vector3.new(8, PIT_DEPTH / 2, 3), CFrame.new(cx, -PIT_DEPTH * 0.75, z1 - 1.5), Color3.fromRGB(90, 70, 110))
	-- U of couches facing the big screen on the north side
	local floorY = -PIT_DEPTH
	screenTV(pit, CFrame.new(cx, floorY, z0 + 2) * CFrame.Angles(0, math.pi, 0), tvText)
	couch(pit, CFrame.new(cx, floorY, z1 - 9), couchColor, 4)
	couch(pit, CFrame.new(x0 + 3, floorY, cz) * CFrame.Angles(0, math.rad(-90), 0), couchColor, 3)
	couch(pit, CFrame.new(x1 - 3, floorY, cz) * CFrame.Angles(0, math.rad(90), 0), couchColor, 3)
	cylinder(pit, "CoffeeTable", 1.6, 6, CFrame.new(cx, floorY + 0.8, cz), DARK_WOOD, Enum.Material.Wood)
	pit.Parent = parent
end

-- Karaoke rooms ----------------------------------------------------------------------

local function karaokeRoom(parent: Instance, name: string, x0: number, z0: number, accent: Color3)
	local room = newFolder(name)
	local size = 40
	local cx, cz = x0 + size / 2, z0 + size / 2
	local h = 18
	box(room, "Floor", Vector3.new(size, 0.1, size), CFrame.new(cx, 0.08, cz), Color3.fromRGB(30, 20, 40), Enum.Material.Fabric)
	local wallColor = Color3.fromRGB(40, 30, 60)
	-- Walls on all sides; the south wall has a doorway
	box(room, "Wall", Vector3.new(size, h, 1), CFrame.new(cx, h / 2, z0), wallColor)
	box(room, "Wall", Vector3.new(1, h, size), CFrame.new(x0, h / 2, cz), wallColor)
	box(room, "Wall", Vector3.new(1, h, size), CFrame.new(x0 + size, h / 2, cz), wallColor)
	box(room, "Wall", Vector3.new(14, h, 1), CFrame.new(x0 + 7, h / 2, z0 + size), wallColor)
	box(room, "Wall", Vector3.new(14, h, 1), CFrame.new(x0 + size - 7, h / 2, z0 + size), wallColor)
	box(room, "Lintel", Vector3.new(12, h - 10, 1), CFrame.new(cx, 10 + (h - 10) / 2, z0 + size), wallColor)
	box(room, "Roof", Vector3.new(size, 1, size), CFrame.new(cx, h + 0.5, cz), wallColor)
	sign(room, CFrame.new(cx, h - 3, z0 + size + 0.8), Vector3.new(16, 4, 0.4), "KARAOKE", accent, Enum.Font.FredokaOne)
	-- Stage along the north wall
	box(room, "Stage", Vector3.new(24, 1.6, 10), CFrame.new(cx, 0.8, z0 + 6), Color3.fromRGB(60, 40, 30), Enum.Material.WoodPlanks)
	deco(room, "StageEdge", Vector3.new(24, 0.3, 0.3), CFrame.new(cx, 1.6, z0 + 11), accent, Enum.Material.Neon)
	-- Mic stand
	box(room, "MicStand", Vector3.new(0.3, 5, 0.3), CFrame.new(cx, 4.1, z0 + 8), Color3.fromRGB(40, 40, 46), Enum.Material.Metal)
	cylinder(room, "MicBase", 0.3, 1.6, CFrame.new(cx, 1.75, z0 + 8), Color3.fromRGB(40, 40, 46), Enum.Material.Metal)
	deco(
		room,
		"Mic",
		Vector3.new(0.5, 0.9, 0.5),
		CFrame.new(cx, 6.9, z0 + 8) * CFrame.Angles(math.rad(-20), 0, 0),
		Color3.fromRGB(30, 30, 30),
		Enum.Material.Metal
	)
	-- Speakers
	for _, dx in { -10, 10 } do
		box(room, "Speaker", Vector3.new(3, 6, 3), CFrame.new(cx + dx, 4.6, z0 + 3), Color3.fromRGB(20, 20, 24))
		deco(room, "Cone", Vector3.new(0.2, 2, 2), CFrame.new(cx + dx, 5, z0 + 4.6) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(70, 70, 80)).Shape =
			Enum.PartType.Cylinder
	end
	-- Spotlights on the stage and a disco ball
	for _, dx in { -6, 0, 6 } do
		local can = deco(room, "SpotCan", Vector3.new(1.2, 1.4, 1.2), CFrame.new(cx + dx, h - 1, z0 + 14), Color3.fromRGB(30, 30, 30), Enum.Material.Metal)
		spotlight(can, if dx == 0 then Color3.fromRGB(255, 240, 220) else accent, 40, 26)
	end
	local disco = deco(room, "DiscoBall", Vector3.new(2.4, 2.4, 2.4), CFrame.new(cx, h - 3, cz + 4), Color3.fromRGB(220, 220, 230), Enum.Material.Foil)
	disco.Shape = Enum.PartType.Ball
	light(disco, accent, 24, 1.5)
	-- Audience couches
	couch(room, CFrame.new(cx, 0, z0 + 30) * CFrame.Angles(0, 0, 0), Color3.fromRGB(120, 60, 140), 4)
	couch(room, CFrame.new(x0 + 4, 0, cz + 6) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(120, 60, 140), 2)
	room.Parent = parent
end

-- Jumping puzzle (Sky Climb) ------------------------------------------------------------

local function buildSkyClimb(venue: Instance)
	local climb = newFolder("SkyClimb")
	local base = Vector3.new(0, 0, -120)
	box(climb, "Floor", Vector3.new(80, 0.1, 80), CFrame.new(base + Vector3.new(0, 0.05, 0)), Color3.fromRGB(40, 60, 90), Enum.Material.Fabric)
	-- Soft landing mat around the tower, so a fall lands you back at the start
	cylinder(climb, "Mat", 0.4, 52, CFrame.new(base + Vector3.new(0, 0.2, 0)), Color3.fromRGB(60, 140, 220), Enum.Material.Fabric)
	box(climb, "Pillar", Vector3.new(8, 36, 8), CFrame.new(base + Vector3.new(0, 18, 0)), Color3.fromRGB(70, 60, 100))
	box(climb, "StartPad", Vector3.new(8, 0.6, 8), CFrame.new(base + Vector3.new(0, 0.5, 30)), NEON_GREEN, Enum.Material.Neon)
	sign(climb, CFrame.new(base + Vector3.new(0, 7, 35)), Vector3.new(18, 4, 0.4), "SKY CLIMB: jump to the top!", NEON_GREEN)

	-- Platforms spiral around the pillar, 2 studs higher each time
	local colors = { NEON_PINK, NEON_CYAN, NEON_ORANGE, NEON_PURPLE, NEON_GREEN }
	local steps = 17
	for i = 1, steps do
		local angle = math.rad(90 + i * 26)
		local radius = if i % 3 == 0 then 15 else 13
		local y = 1 + i * 2
		local size = if i % 4 == 0 then 4 else 5
		local p = box(
			climb,
			"Platform",
			Vector3.new(size, 1, size),
			CFrame.new(base + Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)),
			colors[(i - 1) % #colors + 1],
			Enum.Material.Neon
		)
		p:SetAttribute("Step", i)
	end
	-- The Sky Perch on top of the pillar
	local top = 36
	box(climb, "Perch", Vector3.new(16, 1, 16), CFrame.new(base + Vector3.new(0, top + 0.5, 0)), Color3.fromRGB(240, 210, 90), Enum.Material.Metal)
	for _, side in { { 0, -8, 16, 0.4 }, { 0, 8, 16, 0.4 }, { -8, 0, 0.4, 16 }, { 8, 0, 0.4, 16 } } do
		deco(
			climb,
			"Rail",
			Vector3.new(side[3], 0.3, side[4]),
			CFrame.new(base + Vector3.new(side[1], top + 3, side[2])),
			Color3.fromRGB(255, 255, 255),
			Enum.Material.Neon
		)
	end
	local trophyBase = box(climb, "TrophyBase", Vector3.new(2, 1, 2), CFrame.new(base + Vector3.new(0, top + 1.5, -4)), Color3.fromRGB(60, 40, 30))
	deco(climb, "Trophy", Vector3.new(2, 3, 2), trophyBase.CFrame * CFrame.new(0, 2, 0), Color3.fromRGB(255, 200, 60), Enum.Material.Foil).Shape =
		Enum.PartType.Cylinder
	sign(climb, CFrame.new(base + Vector3.new(0, top + 6, -7.6)), Vector3.new(12, 2.4, 0.4), "SKY PERCH", Color3.fromRGB(255, 220, 120))
	-- Seats on the perch facing out over the venue (south)
	for _, dx in { -4, 0, 4 } do
		plainSeat(
			climb,
			CFrame.new(base + Vector3.new(dx, top + 1.2, 5)) * CFrame.Angles(0, math.pi, 0),
			Vector3.new(2.6, 0.4, 2.6),
			Color3.fromRGB(200, 60, 120)
		)
	end
	climb.Parent = venue
end

-- Arcade floor ---------------------------------------------------------------------

local function clawMachine(parent: Instance, cf: CFrame, color: Color3)
	box(parent, "ClawBase", Vector3.new(5, 4, 5), cf * CFrame.new(0, 2, 0), color)
	local glass = deco(parent, "ClawGlass", Vector3.new(5, 6, 5), cf * CFrame.new(0, 7, 0), Color3.fromRGB(200, 230, 255), Enum.Material.Glass)
	glass.Transparency = 0.6
	glass.CanCollide = true
	box(parent, "ClawTop", Vector3.new(5.2, 1, 5.2), cf * CFrame.new(0, 10.5, 0), color)
	local rng = Random.new(cf.Position.X * 7 + cf.Position.Z)
	for _ = 1, 10 do
		local plush = deco(
			parent,
			"Prize",
			Vector3.new(1.2, 1.2, 1.2),
			cf * CFrame.new(rng:NextNumber(-1.8, 1.8), 4.7 + rng:NextNumber(0, 0.8), rng:NextNumber(-1.8, 1.8)),
			Color3.fromHSV(rng:NextNumber(), 0.5, 1),
			Enum.Material.Fabric
		)
		plush.Shape = Enum.PartType.Ball
	end
	deco(parent, "Claw", Vector3.new(0.6, 1.4, 0.6), cf * CFrame.new(0.5, 9.2, -0.5), Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	deco(parent, "ClawSign", Vector3.new(5.2, 0.4, 0.4), cf * CFrame.new(0, 11.2, 2.6), NEON_PINK, Enum.Material.Neon)
end

local function rollerLane(parent: Instance, cf: CFrame, color: Color3)
	-- A ticket-style ball-roll lane: ramp toward scoring rings
	local ramp = box(
		parent,
		"Lane",
		Vector3.new(3.4, 0.4, 12),
		cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(-6), 0, 0),
		Color3.fromRGB(230, 200, 140),
		Enum.Material.Wood
	)
	box(parent, "LaneSide", Vector3.new(0.3, 1.4, 12), ramp.CFrame * CFrame.new(-1.85, 0.5, 0), color)
	box(parent, "LaneSide", Vector3.new(0.3, 1.4, 12), ramp.CFrame * CFrame.new(1.85, 0.5, 0), color)
	box(parent, "Backboard", Vector3.new(3.8, 8, 1), cf * CFrame.new(0, 4.5, -6.5), Color3.fromRGB(30, 30, 50))
	for k, d in { 2.6, 1.8, 1 } do
		deco(
			parent,
			"Ring",
			Vector3.new(0.2, d, d),
			cf * CFrame.new(0, 3.5 + k * 1.1, -5.9) * CFrame.Angles(0, math.rad(90), 0),
			({ NEON_CYAN, NEON_PINK, NEON_ORANGE })[k],
			Enum.Material.Neon
		).Shape =
			Enum.PartType.Cylinder
	end
	deco(parent, "Score", Vector3.new(3.4, 1, 0.3), cf * CFrame.new(0, 8, -5.9), color, Enum.Material.Neon)
end

-- Bagel Tennis is played at air hockey tables: a stool at each end.
local AIR_HOCKEY_SPOTS = {
	CFrame.new(120, 0, -70),
	CFrame.new(140, 0, -95) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(150, 0, 15) * CFrame.Angles(0, math.rad(45), 0),
}

local function airHockeyTable(parent: Instance, n: number, cf: CFrame)
	local model = station(parent, "SpellVolley", n)
	model:SetAttribute("AirHockey", true)
	box(model, "TableBase", Vector3.new(6, 3, 10), cf * CFrame.new(0, 1.5, 0), Color3.fromRGB(30, 30, 50))
	deco(model, "TableTop", Vector3.new(5.4, 0.2, 9.4), cf * CFrame.new(0, 3.1, 0), Color3.fromRGB(230, 240, 255), Enum.Material.Glass)
	deco(model, "CenterLine", Vector3.new(5.4, 0.22, 0.2), cf * CFrame.new(0, 3.12, 0), Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
	for _, z in { -4.7, 4.7 } do
		deco(model, "Rail", Vector3.new(6, 0.6, 0.3), cf * CFrame.new(0, 3.3, z), NEON_CYAN, Enum.Material.Neon)
	end
	deco(model, "Puck", Vector3.new(0.2, 0.9, 0.9), cf * CFrame.new(0.6, 3.25, 1) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 50, 50)).Shape =
		Enum.PartType.Cylinder
	for _, z in { -3.5, 3.5 } do
		deco(model, "Mallet", Vector3.new(0.5, 1.2, 1.2), cf * CFrame.new(0, 3.4, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 200, 40)).Shape =
			Enum.PartType.Cylinder
	end
	local stoolColor = Color3.fromRGB(200, 40, 90)
	stationSeat(model, "Seat1", cf * CFrame.new(0, 1.6, 6.8), stoolColor, false)
	stationSeat(model, "Seat2", cf * CFrame.new(0, 1.6, -6.8) * CFrame.Angles(0, math.pi, 0), stoolColor, false)
	local label = deco(model, "Label", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 7, 0), Color3.new())
	label.Transparency = 1
	billboard(label, Config.GameNames.SpellVolley, NEON_CYAN)
	local glow = deco(model, "Glow", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 5, 0), NEON_CYAN)
	glow.Transparency = 1
	light(glow, NEON_CYAN, 12, 1)
end

function Venue.addAirHockeyTables(arcade: Instance)
	for n, cf in AIR_HOCKEY_SPOTS do
		airHockeyTable(arcade, n, cf)
	end
end

-- Older saved venues have Bagel Tennis cabinets on an island and two
-- decorative air hockey tables made of loose parts. Swap them for the tables.
local OLD_AIR_HOCKEY_PARTS = { TableBase = true, TableTop = true, CenterLine = true, Rail = true, Puck = true, Mallet = true }
local OLD_TABLE_CENTERS = { Vector3.new(120, 0, -70), Vector3.new(140, 0, -95) }

function Venue.migrateBagelTennis(arcade: Instance)
	local first = arcade:FindFirstChild("SpellVolley_1")
	if first and first:GetAttribute("AirHockey") then
		return
	end
	for _, child in arcade:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("GameType") == "SpellVolley" then
			child:Destroy()
		elseif child:IsA("BasePart") then
			if child.Name == "IslandCore" or child.Name == "IslandTop" then
				child:Destroy()
			elseif OLD_AIR_HOCKEY_PARTS[child.Name] then
				local flat = Vector3.new(child.Position.X, 0, child.Position.Z)
				for _, c in OLD_TABLE_CENTERS do
					if (flat - c).Magnitude < 7 then
						child:Destroy()
						break
					end
				end
			end
		end
	end
	Venue.addAirHockeyTables(arcade)
end

-- Basket Toss hoop machines: the hoop is at -Z of `cf`, the player's stool at +Z.
local HOOP_SPOTS = {
	{ CFrame.new(150, 0, -135), NEON_ORANGE },
	{ CFrame.new(160, 0, -135), NEON_GREEN },
	{ CFrame.new(190, 0, 80) * CFrame.Angles(0, math.rad(-90), 0), NEON_PINK },
}

local function hoopGame(parent: Instance, n: number, cf: CFrame, color: Color3)
	parent = station(parent, "BasketToss", n)
	box(parent, "HoopCage", Vector3.new(6, 1, 14), cf * CFrame.new(0, 0.5, 0), Color3.fromRGB(30, 30, 46))
	deco(
		parent,
		"HoopFloor",
		Vector3.new(5, 0.2, 10),
		cf * CFrame.new(0, 2.2, -1) * CFrame.Angles(math.rad(8), 0, 0),
		Color3.fromRGB(200, 140, 70),
		Enum.Material.WoodPlanks
	)
	box(parent, "Backboard", Vector3.new(5, 4, 0.3), cf * CFrame.new(0, 9, -7), Color3.fromRGB(240, 240, 250), Enum.Material.Glass).Transparency = 0.2
	deco(parent, "Hoop", Vector3.new(0.2, 2, 2), cf * CFrame.new(0, 8, -6) * CFrame.Angles(0, 0, math.rad(90)), NEON_ORANGE, Enum.Material.Neon).Shape =
		Enum.PartType.Cylinder
	box(parent, "HoopPost", Vector3.new(0.5, 9, 0.5), cf * CFrame.new(0, 4.5, -7.4), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	local marquee = deco(parent, "Marquee", Vector3.new(6, 1.2, 0.4), cf * CFrame.new(0, 12, -7), color, Enum.Material.Neon)
	billboard(marquee, Config.GameNames.BasketToss, color)
	stationSeat(parent :: Model, "Seat1", cf * CFrame.new(0, 1.6, 9.2), Color3.fromRGB(200, 40, 90), false)
end

function Venue.addHoopGames(arcade: Instance)
	for n, spot in HOOP_SPOTS do
		hoopGame(arcade, n, spot[1], spot[2])
	end
end

-- Older saved venues have the hoop machines as loose decorative parts.
local OLD_HOOP_PARTS = { HoopCage = true, HoopFloor = true, Backboard = true, Hoop = true, HoopPost = true, Marquee = true }
local OLD_HOOP_CENTERS = { Vector3.new(150, 0, -135), Vector3.new(160, 0, -135), Vector3.new(190, 0, 80) }

function Venue.migrateHoopGames(arcade: Instance)
	if arcade:FindFirstChild("BasketToss_1") then
		return
	end
	for _, child in arcade:GetChildren() do
		if child:IsA("BasePart") and OLD_HOOP_PARTS[child.Name] then
			local flat = Vector3.new(child.Position.X, 0, child.Position.Z)
			for _, c in OLD_HOOP_CENTERS do
				if (flat - c).Magnitude < 9 then
					child:Destroy()
					break
				end
			end
		end
	end
	Venue.addHoopGames(arcade)
end

-- Snack Drop: a row of 3 cabinets in the middle of the arcade, facing south.
function Venue.addSnackDropCabinets(arcade: Instance)
	for n = 1, Config.CopiesPerGame do
		cabinet(arcade, "SnackDrop", n, CFrame.new(84 + (n - 1) * 14, 0, -104))
	end
	deco(arcade, "SnackDropStrip", Vector3.new(44, 0.1, 0.5), CFrame.new(98, 0.12, -96), Color3.fromRGB(255, 210, 60), Enum.Material.Neon)
end

-- The bumper rink (R-0044): built into the Sky Climb atrium of a saved redesign venue that lacks it, and the Sky door's panel goes.
-- Idempotent; nothing happens when Config.BumperCars.Enabled is false.
function Venue.addBumperRink(venue: Instance): Instance?
	return BumperRinkDress.ensure(venue)
end

-- Run and Escape: a row of 3 cabinets north of the air hockey tables, facing north.
function Venue.addRunEscapeCabinets(arcade: Instance)
	for n = 1, Config.CopiesPerGame do
		cabinet(arcade, "RunEscape", n, CFrame.new(120 + (n - 1) * 14, 0, 35))
	end
end

-- Mountain Racers: wide racing rigs with 4 stools in a row, facing west.
local RACING_RIGS = {
	CFrame.new(186, 0, 45) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(186, 0, 18) * CFrame.Angles(0, math.rad(-90), 0),
}

local function racingRig(parent: Instance, n: number, cf: CFrame)
	local model = station(parent, "MountainRacers", n)
	local orange = Color3.fromRGB(255, 140, 40)
	box(model, "Body", Vector3.new(16, 9, 4), cf * CFrame.new(0, 4.5, 0), Color3.fromRGB(25, 25, 40))
	local screen = box(model, "Screen", Vector3.new(14.4, 4.2, 0.2), cf * CFrame.new(0, 5.8, 2.05), Color3.fromRGB(10, 10, 20), Enum.Material.Glass)
	surfaceText(screen, Enum.NormalId.Back, Config.GameNames.MountainRacers, orange, Enum.Font.Arcade, Color3.fromRGB(8, 8, 18))
	deco(model, "Marquee", Vector3.new(16, 1.2, 0.4), cf * CFrame.new(0, 8.6, 2.1), orange, Enum.Material.Neon)
	box(model, "Dash", Vector3.new(16, 0.4, 1.8), cf * CFrame.new(0, 3.4, 2.7) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(40, 40, 60))
	for k = 1, 4 do
		local x = -6 + (k - 1) * 4
		-- A steering wheel in front of each stool
		deco(
			model,
			"Wheel",
			Vector3.new(0.3, 1.4, 1.4),
			cf * CFrame.new(x, 4.1, 3.3) * CFrame.Angles(0, math.rad(90), math.rad(-15)),
			Color3.fromRGB(30, 30, 30)
		).Shape =
			Enum.PartType.Cylinder
		stationSeat(model, "Seat" .. k, cf * CFrame.new(x, 1.6, 5.4), CAR_SEAT_COLORS[k], false)
	end
	local glow = deco(model, "Glow", Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 5, 4), orange)
	glow.Transparency = 1
	light(glow, orange, 14, 1.2)
end

function Venue.addRacingRigs(arcade: Instance)
	for n, cf in RACING_RIGS do
		racingRig(arcade, n, cf)
	end
end

-- Mog Arena: the stage, screen, sign-up podium, challenge pad and bleachers in
-- the middle of the Arcade (docs/arcade-plan.md section 3c, sized in section
-- 5a: the Reflex and Aim Gallery band, x 106..158, z -46..2). North is -z: the
-- stage and big screen are at the back and face the entrance plaza (+z).
-- About 95 parts and 7 lights, so the Arcade stays near 520 parts and 24
-- lights. `blockout` builds the same shapes in grey with no lights or screens
-- (docs/venue-plan.md blockout rules); `offset` moves it (the blockout sits at
-- +1000 on X, away from the live venue).
local ARENA = { x = 132, z = -22 } -- centre of the arena floor
local ARENA_GREY = Color3.fromRGB(150, 150, 156)

function Venue.buildMogArena(parent: Instance, offset: Vector3, blockout: boolean): Model
	local model = Instance.new("Model")
	model.Name = if blockout then "BO_MogArena" else "MogArena"
	-- A colour in the live build; grey in the blockout (a landmark keeps its tint).
	local function tone(color: Color3, landmark: boolean?): Color3
		if blockout and not landmark then
			return ARENA_GREY
		end
		return color
	end
	local function put(x: number, y: number, z: number): CFrame
		return CFrame.new(x + offset.X, y + offset.Y, z + offset.Z)
	end
	local function neon(): Enum.Material
		return if blockout then Enum.Material.SmoothPlastic else Enum.Material.Neon
	end
	local function solid(parentGroup: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, landmark: boolean?): Part
		return box(parentGroup, name, size, cf, tone(color, landmark), if blockout then Enum.Material.SmoothPlastic else material)
	end
	local function glow(parentGroup: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, landmark: boolean?): Part
		return deco(parentGroup, name, size, cf, tone(color, landmark), neon())
	end
	local function ghost(parentGroup: Instance, name: string, size: Vector3, cf: CFrame): Part
		local p = deco(parentGroup, name, size, cf, Color3.new())
		p.Transparency = 1
		return p
	end
	local function group(name: string, role: string): Model
		local g = Instance.new("Model")
		g.Name = name
		g:SetAttribute("Role", role)
		g.Parent = model
		return g
	end
	local function lamp(host: BasePart, color: Color3, range: number, brightness: number)
		if blockout then
			return
		end
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = brightness
		l.Shadows = false
		l.Parent = host
	end

	-- Floor: a raised carpet pad (top y 0.3) with neon edges, so the arena reads from every aisle.
	solid(model, "Floor", Vector3.new(52, 0.3, 48), put(ARENA.x, 0.15, ARENA.z), Color3.fromRGB(44, 30, 78), Enum.Material.Fabric)
	glow(model, "EdgeSouth", Vector3.new(52, 0.1, 0.5), put(ARENA.x, 0.35, ARENA.z + 23.8), NEON_PINK)
	glow(model, "EdgeNorth", Vector3.new(52, 0.1, 0.5), put(ARENA.x, 0.35, ARENA.z - 23.8), NEON_PINK)
	glow(model, "EdgeWest", Vector3.new(0.5, 0.1, 48), put(ARENA.x - 25.8, 0.35, ARENA.z), NEON_CYAN)
	glow(model, "EdgeEast", Vector3.new(0.5, 0.1, 48), put(ARENA.x + 25.8, 0.35, ARENA.z), NEON_CYAN)

	-- Main stage: a deck 3 high at the north end, a ramp at its front-left, two
	-- marks for the contestants and a lighting truss with four key lights.
	local stage = group("Stage", "MogStage")
	solid(stage, "Deck", Vector3.new(26, 3, 12), put(132, 1.5, -35), Color3.fromRGB(60, 40, 110), Enum.Material.SmoothPlastic)
	glow(stage, "DeckTrim", Vector3.new(26, 0.3, 0.4), put(132, 3.15, -28.8), NEON_PINK, true)
	local rise = math.atan2(2.7, 9)
	solid(stage, "Ramp", Vector3.new(5, 0.6, 9.5), put(122, 1.4, -24.5) * CFrame.Angles(rise, 0, 0), Color3.fromRGB(80, 60, 130), Enum.Material.SmoothPlastic)
	for i, x in { 125, 139 } do
		local mark = cylinder(stage, "Mark" .. i, 0.1, 4.8, put(x, 3.05, -35), tone(if i == 1 then NEON_CYAN else NEON_PINK), neon(), false)
		mark:SetAttribute("Contestant", i)
	end
	for i, x in { 118, 146 } do
		solid(stage, "TrussPost" .. i, Vector3.new(1.2, 12.4, 1.2), put(x, 6.2, -40.2), Color3.fromRGB(34, 32, 46), Enum.Material.Metal)
	end
	solid(stage, "TrussBeam", Vector3.new(30, 1.2, 1.2), put(132, 11.8, -40.2), Color3.fromRGB(34, 32, 46), Enum.Material.Metal)
	local keyColors = { Color3.fromRGB(255, 240, 220), NEON_PINK, NEON_CYAN, Color3.fromRGB(255, 240, 220) }
	for i, x in { 122, 129, 135, 142 } do
		local bar = deco(stage, "KeyLight" .. i, Vector3.new(1.4, 0.8, 1.4), put(x, 10.8, -38.8), tone(keyColors[i]), neon())
		if not blockout then
			local s = Instance.new("SpotLight")
			s.Color = keyColors[i]
			s.Angle = 40
			s.Range = 34
			s.Brightness = 3
			s.Face = Enum.NormalId.Bottom
			s.Shadows = false
			s.Parent = bar
		end
	end

	-- Big screen behind the stage (placeholder text until the tournament manager drives it).
	local screenGroup = group("Screen", "MogScreen")
	solid(screenGroup, "Frame", Vector3.new(24, 12, 1), put(132, 16.2, -43.5), Color3.fromRGB(26, 22, 36), Enum.Material.SmoothPlastic)
	for i, x in { 120.5, 143.5 } do
		solid(screenGroup, "Leg" .. i, Vector3.new(1.5, 10, 1.5), put(x, 5, -43.5), Color3.fromRGB(34, 32, 46), Enum.Material.Metal)
	end
	local screen = solid(
		screenGroup,
		"Display",
		Vector3.new(22, 10, 0.3),
		CFrame.lookAt(put(132, 16.2, -42.8).Position, put(132, 16.2, -40).Position),
		Color3.fromRGB(10, 10, 24),
		Enum.Material.SmoothPlastic
	)
	if not blockout then
		Venue.mogScreenGui(screen)
		local l = Instance.new("SurfaceLight")
		l.Face = Enum.NormalId.Front
		l.Color = NEON_CYAN
		l.Range = 26
		l.Brightness = 0.8
		l.Shadows = false
		l.Parent = screen
	end

	-- Sign-up podium at the south end: the tournament manager attaches its prompt to PromptAnchor.
	local podium = group("Podium", "SignupPodium")
	local podiumBase = solid(
		podium,
		"Base",
		Vector3.new(3.6, 3.6, 2.4),
		CFrame.lookAt(put(132, 2.1, -6).Position, put(132, 2.1, 0).Position),
		Color3.fromRGB(34, 32, 50),
		Enum.Material.SmoothPlastic
	)
	glow(podium, "Top", Vector3.new(3.8, 0.3, 2.6), put(132, 4.0, -6) * CFrame.Angles(math.rad(-12), 0, 0), NEON_ORANGE)
	local anchor = ghost(podium, "PromptAnchor", Vector3.one, put(132, 3.2, -4.6))
	if not blockout then
		surfaceText(podiumBase, Enum.NormalId.Front, "SIGN\nUP", NEON_ORANGE, Enum.Font.Arcade, Color3.fromRGB(14, 12, 24))
		lamp(anchor, NEON_ORANGE, 14, 1)
	end

	-- Challenge pad: two foot marks inside a neon ring, close to the stage for the cinematic casual mog.
	local pad = group("ChallengePad", "ChallengePad")
	if not blockout then
		CollectionService:AddTag(pad, Config.Venue.ChallengePadTag) -- FirstHint points at it by this tag
	end
	cylinder(pad, "RingOuter", 0.25, 12.6, put(140, 0.43, -20), tone(NEON_CYAN), neon(), false)
	cylinder(pad, "RingInner", 0.3, 11.4, put(140, 0.45, -20), tone(Color3.fromRGB(30, 26, 56)), Enum.Material.SmoothPlastic, false)
	for i, x in { 137.4, 142.6 } do
		local mark = cylinder(pad, "Mark" .. i, 0.1, 3, put(x, 0.65, -20), tone(if i == 1 then NEON_CYAN else NEON_PINK), neon(), false)
		mark:SetAttribute("Contestant", i)
	end
	lamp(ghost(pad, "Glow", Vector3.new(0.2, 0.2, 0.2), put(140, 2.5, -20)), NEON_CYAN, 16, 1)

	-- Bleachers on both flanks: three steps of 1.5, crowd spots for the NPC regulars on the two upper
	-- steps and a flat silhouette backdrop behind the top step.
	local crowd = group("Crowd", "CrowdSpots")
	local backdrops = group("Backdrops", "CrowdBackdrop")
	local spotNumber = 0
	for _, side in { { name = "West", sign = -1, x0 = 115 }, { name = "East", sign = 1, x0 = 149 } } do
		local stands = group("Bleachers" .. side.name, "Bleachers")
		for tier = 1, 3 do
			local x = side.x0 + side.sign * (tier - 1) * 2.6
			local top = 0.3 + tier * 1.5
			solid(
				stands,
				"Tier" .. tier,
				Vector3.new(2.6, top, 28),
				put(x, top / 2, -25),
				if tier % 2 == 1 then Color3.fromRGB(70, 44, 120) else Color3.fromRGB(52, 34, 96),
				Enum.Material.SmoothPlastic
			)
			glow(stands, "TierTrim" .. tier, Vector3.new(0.2, 0.2, 28), put(x - side.sign * 1.3, top + 0.1, -25), if tier == 3 then NEON_PINK else NEON_CYAN)
			if tier >= 2 then
				local rows = if tier == 2 then { -34, -24, -14 } else { -29, -19 }
				for _, z in rows do
					spotNumber += 1
					local spot = ghost(
						crowd,
						("CrowdSpot_%02d"):format(spotNumber),
						Vector3.new(1, 0.2, 1),
						CFrame.lookAt(put(x, top + 0.1, z).Position, put(ARENA.x, top + 0.1, z).Position)
					)
					spot:SetAttribute("Side", side.name)
					spot:SetAttribute("Tier", tier)
				end
			end
		end
		-- The silhouette backdrop: a dark board with flat cut-out figures above the top step, so the
		-- stands look full without animated rigs.
		local backX = side.x0 + side.sign * 7.9
		solid(backdrops, "Backdrop" .. side.name, Vector3.new(0.4, 8.7, 28), put(backX, 4.65, -25), Color3.fromRGB(24, 20, 44), Enum.Material.SmoothPlastic)
		for i = 1, 9 do
			local z = -37.5 + (i - 1) * 3.1
			local lift = if i % 2 == 0 then 0.3 else 0
			local faceX = backX - side.sign * 0.35
			deco(backdrops, "Figure", Vector3.new(0.3, 2.4, 2.2), put(faceX, 6 + lift, z), tone(Color3.fromRGB(74, 60, 128)), Enum.Material.SmoothPlastic)
			local head = deco(
				backdrops,
				"FigureHead",
				Vector3.new(1.5, 1.5, 1.5),
				put(faceX, 7.8 + lift, z),
				tone(Color3.fromRGB(74, 60, 128)),
				Enum.Material.SmoothPlastic
			)
			head.Shape = Enum.PartType.Ball
		end
	end

	-- Camera spots for the cinematic cuts (small invisible parts; `Look` is where each aims).
	local cameras = group("CameraSpots", "CameraSpots")
	for _, c in
		{
			{ "Wide", Vector3.new(132, 14, 1), Vector3.new(132, 6, -32) },
			{ "StageFront", Vector3.new(132, 8, -17), Vector3.new(132, 5, -35) },
			{ "PadSide", Vector3.new(128, 6, -12), Vector3.new(140, 2, -20) },
			{ "Reverse", Vector3.new(132, 10, -39), Vector3.new(132, 6, -10) },
		}
	do
		local from, look = c[2], c[3]
		local spot =
			ghost(cameras, "CameraSpot_" .. c[1], Vector3.one, CFrame.lookAt(put(from.X, from.Y, from.Z).Position, put(look.X, look.Y, look.Z).Position))
		spot:SetAttribute("Look", look + offset)
	end

	model.Parent = parent
	return model
end

-- The big screen's placeholder content: the timer, the bracket and arcade
-- highlights, each a labelled TextLabel the tournament manager can find by name.
function Venue.mogScreenGui(screen: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScreenGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = screen
	local function label(name: string, text: string, position: UDim2, size: UDim2, color: Color3)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position = position
		l.Size = size
		l.Text = text
		l.TextScaled = true
		l.TextWrapped = true
		l.Font = Enum.Font.Arcade
		l.TextColor3 = color
		l.Parent = gui
	end
	-- Big, separate labels (the canvas is 880 x 400 px): the timer is the loudest thing on it.
	label("Title", "AURA ARENA", UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.2), NEON_PINK)
	label("TimerHeader", "NEXT BATTLE", UDim2.fromScale(0.03, 0.26), UDim2.fromScale(0.32, 0.14), NEON_CYAN)
	label("Timer", "--:--", UDim2.fromScale(0.03, 0.42), UDim2.fromScale(0.32, 0.42), NEON_CYAN)
	label("BracketHeader", "BRACKET", UDim2.fromScale(0.38, 0.26), UDim2.fromScale(0.28, 0.14), Color3.new(1, 1, 1))
	for i, text in { "Semi 1: TBD", "Semi 2: TBD", "Final: TBD" } do
		label("Bracket" .. i, text, UDim2.fromScale(0.38, 0.42 + (i - 1) * 0.15), UDim2.fromScale(0.28, 0.13), Color3.new(1, 1, 1))
	end
	label("HighlightsHeader", "HIGHLIGHTS", UDim2.fromScale(0.69, 0.26), UDim2.fromScale(0.28, 0.14), NEON_ORANGE)
	for i, text in { "Top scores", "Big wins" } do
		label("Highlights" .. i, text, UDim2.fromScale(0.69, 0.42 + (i - 1) * 0.15), UDim2.fromScale(0.28, 0.13), NEON_ORANGE)
	end
end

-- Adds the arena to an existing saved Arcade if it is missing; delete
-- Arcade.MogArena in Studio to have it rebuilt from this code.
function Venue.addMogArena(arcade: Instance)
	if not arcade:FindFirstChild("MogArena") then
		Venue.buildMogArena(arcade, Vector3.zero, false)
	end
end

-- Arcade look upgrades ---------------------------------------------------------------
-- docs/arcade-overhaul.md. Each step is idempotent (it finds things by name), and
-- Venue.upgradeArcade runs the ones a saved Arcade is missing, in order.

-- ServerStorage.ArcadeKit holds the generated mesh templates the Arcade clones.
function Venue.arcadeKit(): Folder
	local kit = ServerStorage:FindFirstChild("ArcadeKit")
	if not kit then
		kit = Instance.new("Folder")
		kit.Name = "ArcadeKit"
		kit.Parent = ServerStorage
	end
	return kit :: Folder
end

-- A flat invisible part that carries a light.
local function lightHost(parent: Instance, name: string, position: Vector3): Part
	local p = deco(parent, name, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), Color3.new())
	p.Transparency = 1
	return p
end

-- The spots of the cluster fills: one shadowless light per cluster, in the
-- cluster's identity colour. (AO1 starts with 7; the final cap is 9.)
local ARCADE_FILLS = {
	{ "Entrance", Vector3.new(130, 16, 82), VenueStyle.Magenta },
	{ "Snake", Vector3.new(96, 14, 64), VenueStyle.Lime },
	{ "RunEscape", Vector3.new(134, 14, 40), VenueStyle.Purple },
	{ "Racing", Vector3.new(176, 14, 30), VenueStyle.Cyan },
	{ "PartyPit", Vector3.new(176, 14, -56), VenueStyle.Orange },
	{ "SportsCourt", Vector3.new(140, 14, -100), VenueStyle.Cyan },
	{ "RetroCorner", Vector3.new(98, 14, -104), VenueStyle.Sun },
}

-- The main loop the floor LEDs trace: the corners of the aisle ring.
local ARCADE_LOOP = { { 72, 84 }, { 168, 84 }, { 168, -120 }, { 72, -120 } }

-- AO1: dark carpet, floor LEDs along the main loop, cluster fills in place of
-- every cabinet's own light, purple ceiling rings (6).
local function arcadeLookStep1(arcade: Instance)
	local arena = arcade:FindFirstChild("MogArena")
	local function inArena(inst: Instance): boolean
		return arena ~= nil and inst:IsDescendantOf(arena)
	end

	local floor = arcade:FindFirstChild("Floor")
	if floor and floor:IsA("BasePart") then
		floor.Color = VenueStyle.Carpet
	end

	-- The scattered neon confetti goes; the material carries the pattern.
	for _, child in arcade:GetChildren() do
		if child.Name == "Carpet" then
			child:Destroy()
		end
	end

	-- Cabinets lose their own lights (and the invisible parts that held them).
	local fills = arcade:FindFirstChild("ClusterFills")
	for _, d in arcade:GetDescendants() do
		if d:IsA("Light") and not inArena(d) and not (fills and d:IsDescendantOf(fills)) then
			d:Destroy()
		end
	end
	for _, d in arcade:GetDescendants() do
		if d.Name == "Glow" and d:IsA("BasePart") and d.Transparency == 1 and #d:GetChildren() == 0 and not inArena(d) then
			d:Destroy()
		end
	end

	if not fills then
		fills = Instance.new("Folder")
		fills.Name = "ClusterFills"
		for _, fill in ARCADE_FILLS do
			local host = lightHost(fills, "Fill_" .. fill[1], fill[2])
			local l = Instance.new("PointLight")
			l.Color = fill[3]
			l.Range = 30
			l.Brightness = 1.2
			l.Shadows = false
			l.Parent = host
		end
		fills.Parent = arcade
	end

	-- Floor LEDs: short magenta dashes every 25 studs around the main loop. Not collidable,
	-- so the regulars' legs ignore them.
	if not arcade:FindFirstChild("FloorLEDs") then
		local leds = Instance.new("Folder")
		leds.Name = "FloorLEDs"
		for _, dash in ArcadeUpgrade.ledDashes(ARCADE_LOOP, 25, 12) do
			deco(
				leds,
				"FloorLED",
				if dash.alongX then Vector3.new(12, 0.1, 0.5) else Vector3.new(0.5, 0.1, 12),
				CFrame.new(dash.x, 0.17, dash.z),
				VenueStyle.Magenta, -- the loop LEDs are magenta (the palette's primary neon), not cyan
				Enum.Material.Neon
			)
		end
		leds.Parent = arcade
	end

	-- Ceiling rings: the four pink ones turn purple, two more are added.
	for _, d in arcade:GetChildren() do
		if d.Name == "CeilingRing" and d:IsA("BasePart") then
			d.Color = VenueStyle.Purple
		end
	end
	for i, pos in { Vector3.new(170, 30, 20), Vector3.new(90, 30, -60) } do
		if not arcade:FindFirstChild("CeilingRingNew" .. i) then
			deco(
				arcade,
				"CeilingRingNew" .. i,
				Vector3.new(0.6, 22, 22),
				CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
				VenueStyle.Purple,
				Enum.Material.Neon
			).Shape =
				Enum.PartType.Cylinder
		end
		if not arcade:FindFirstChild("CeilingRingNewInner" .. i) then
			local inner = deco(
				arcade,
				"CeilingRingNewInner" .. i,
				Vector3.new(0.7, 20, 20),
				CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
				VenueStyle.Wall,
				Enum.Material.SmoothPlastic
			)
			inner.Shape = Enum.PartType.Cylinder
		end
	end
	Venue.arcadeKit()
end

local ARCADE_STEPS = { [1] = arcadeLookStep1 }

-- Brings an Arcade up to ArcadeUpgrade.LATEST: runs every step above its
-- LookVersion, in order. Running it again changes nothing.
function Venue.upgradeArcade(arcade: Instance)
	for _, id in ArcadeUpgrade.stepsFrom(arcade:GetAttribute("LookVersion")) do
		ARCADE_STEPS[id](arcade)
		arcade:SetAttribute("LookVersion", id)
	end
	-- Generated materials live in the saved place (MaterialService), not in git, so they
	-- are applied every time and a variant added after an upgrade still gets picked up.
	local floor = arcade:FindFirstChild("Floor")
	local variant = MaterialService:FindFirstChild("ArcadeCarpet")
	if floor and floor:IsA("BasePart") and variant and variant:IsA("MaterialVariant") then
		floor.Material = variant.BaseMaterial
		floor.MaterialVariant = variant.Name
	end
end

local function buildArcade(venue: Instance)
	local arcade = newFolder("Arcade")
	box(arcade, "Floor", Vector3.new(140, 0.1, 260), CFrame.new(130, 0.05, -30), NAVY, Enum.Material.Fabric)
	-- Patterned carpet: scattered neon shapes on dark carpet
	local rng = Random.new(42)
	local confetti = { NEON_PINK, NEON_CYAN, NEON_GREEN, NEON_ORANGE, NEON_PURPLE }
	for _ = 1, 110 do
		local x = rng:NextNumber(64, 196)
		local z = rng:NextNumber(-156, 96)
		local c = confetti[rng:NextInteger(1, #confetti)]
		if rng:NextNumber() < 0.5 then
			deco(arcade, "Carpet", Vector3.new(0.1, 1.6, 1.6), CFrame.new(x, 0.12, z) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Neon).Shape =
				Enum.PartType.Cylinder
		else
			deco(arcade, "Carpet", Vector3.new(2.6, 0.1, 0.5), CFrame.new(x, 0.12, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), c, Enum.Material.Neon)
		end
	end

	-- Snake: an arc of 3 cabinets facing a shared aisle
	local snakeCenter = Vector3.new(100, 0, 70)
	for n = 1, Config.CopiesPerGame do
		local theta = math.rad(-60 + (n - 1) * 60)
		local pos = snakeCenter + Vector3.new(math.sin(theta) * 18, 0, -math.cos(theta) * 18)
		-- Screen (+Z of the cabinet) faces the arc's centre
		cabinet(arcade, "Snake", n, CFrame.lookAt(pos, Vector3.new(snakeCenter.X, 0, snakeCenter.Z)) * CFrame.Angles(0, math.pi, 0))
	end
	-- Bagel Tennis: air hockey tables with a stool at each end
	Venue.addAirHockeyTables(arcade)
	-- Brick Buddies: an angled row along the east wall
	for n = 1, Config.CopiesPerGame do
		local pos = Vector3.new(185, 0, -40 - (n - 1) * 16)
		cabinet(arcade, "BrickBuddies", n, CFrame.new(pos) * CFrame.Angles(0, math.rad(-90 + 20), 0))
	end

	Venue.addSnackDropCabinets(arcade)
	Venue.addRunEscapeCabinets(arcade)
	Venue.addRacingRigs(arcade)

	-- Decorative machines
	local clawColors = { Color3.fromRGB(220, 40, 120), Color3.fromRGB(40, 140, 220), Color3.fromRGB(240, 170, 30), Color3.fromRGB(120, 60, 200) }
	for i, color in clawColors do
		clawMachine(arcade, CFrame.new(72 + i * 7, 0, -20) * CFrame.Angles(0, 0, 0), color)
	end
	for i = 0, 5 do
		rollerLane(arcade, CFrame.new(78 + i * 5, 0, -140), confetti[i % #confetti + 1])
	end
	Venue.addHoopGames(arcade)

	-- Neon ceiling rings and wall stripes
	for _, pos in { Vector3.new(100, 30, 70), Vector3.new(150, 30, 15), Vector3.new(120, 30, -80), Vector3.new(180, 30, -60) } do
		deco(arcade, "CeilingRing", Vector3.new(0.6, 22, 22), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), NEON_PINK, Enum.Material.Neon).Shape =
			Enum.PartType.Cylinder
		deco(arcade, "CeilingRingInner", Vector3.new(0.7, 20, 20), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), NAVY, Enum.Material.SmoothPlastic).Shape =
			Enum.PartType.Cylinder
	end
	for z = -150, 90, 30 do
		deco(arcade, "WallStripe", Vector3.new(0.4, 0.6, 20), CFrame.new(199, 18, z), confetti[((z // 30) % #confetti) + 1], Enum.Material.Neon)
	end
	sign(arcade, CFrame.new(130, 26, -30) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(40, 7, 0.4), "ARCADE", NEON_PINK, Enum.Font.Arcade)
	Venue.addMogArena(arcade)
	Venue.upgradeArcade(arcade)
	arcade.Parent = venue
end

-- Back of the west wing: karaoke and lounge pit 1 ------------------------------------------

local function buildBackWest(venue: Instance)
	local back = newFolder("KaraokeAndLounge")
	floorWithHoles(back, "Floor", -200, -60, -160, -20, { PIT1 }, Color3.fromRGB(56, 44, 70), Enum.Material.Fabric, 0.1)
	karaokeRoom(back, "KaraokeRoom1", -198, -158, NEON_PINK)
	karaokeRoom(back, "KaraokeRoom2", -150, -158, NEON_CYAN)
	loungePit(back, PIT1, "LoungePit1", Color3.fromRGB(70, 110, 160), "Board Game Hangout TV\nNow showing: Highlights!")
	sign(back, CFrame.new(-130, 24, -40) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(30, 5, 0.4), "Karaoke & Lounge", NEON_PINK)
	for _, p in { Vector3.new(-90, 0, -30), Vector3.new(-80, 0, -110) } do
		plant(back, p, 1.3)
	end
	-- A photo booth for fun
	box(back, "PhotoBooth", Vector3.new(8, 10, 8), CFrame.new(-82, 5, -140), Color3.fromRGB(220, 60, 90))
	local booth = box(back, "PhotoBoothSign", Vector3.new(8, 2, 0.4), CFrame.new(-82, 11, -135.8), Color3.fromRGB(20, 20, 28))
	surfaceText(booth, Enum.NormalId.Back, "PHOTO BOOTH", Color3.fromRGB(255, 220, 120))
	back.Parent = venue
end

local function buildMiddleLounge(venue: Instance)
	local mid = newFolder("CenterLounge")
	loungePit(mid, PIT2, "LoungePit2", Color3.fromRGB(150, 80, 110), "Board Game Hangout TV\nTonight: Bagel Tennis finals")
	for _, p in { Vector3.new(-32, 0, -4), Vector3.new(32, 0, -4), Vector3.new(-32, 0, -52), Vector3.new(32, 0, -52) } do
		plant(mid, p, 1.2)
	end
	mid.Parent = venue
end

local function setLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(130, 120, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 120, 140)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 20
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
	end
end

-- Tags the things clients look for by tag (not by path, so they keep working under streaming):
-- the lobby prize wheel and the arena's challenge pad. Idempotent; it also tags a saved venue.
function Venue.tagLandmarks(venue: Instance)
	local lobby = venue:FindFirstChild("Lobby")
	local corner = lobby and lobby:FindFirstChild("PrizeCorner")
	if corner then
		CollectionService:AddTag(corner, Config.Venue.WheelTag)
	end
	local arcade = venue:FindFirstChild("Arcade") or venue:FindFirstChild("ArcadeWing")
	local arena = arcade and arcade:FindFirstChild("MogArena")
	local pad = arena and arena:FindFirstChild("ChallengePad")
	if pad then
		CollectionService:AddTag(pad, Config.Venue.ChallengePadTag)
	end
end

-- The layout version the code builds (VenueLayout.get(Config.Venue.Layout).version) against the
-- LayoutVersion attribute on the saved venue; a venue saved before versioning is layout 1.
-- Returns true when they match. A mismatch only warns: a live server never rebuilds the whole venue.
local function layoutMatches(venue: Instance): boolean
	local expected = VenueLayout.get(Config.Venue.Layout).version
	local stored = venue:GetAttribute("LayoutVersion")
	local status = VenueLayout.versionStatus(stored, expected)
	if status ~= "ok" then
		warn(
			("[Venue] the saved venue is layout %s but this build expects layout %d (%s): not rebuilding, and not adding stations to it. Restore a matching place or finish the cutover."):format(
				tostring(stored or 1),
				expected,
				status
			)
		)
	end
	return status == "ok"
end

function Venue.build(): Folder
	local venue = Instance.new("Folder")
	venue.Name = "Venue"
	venue:SetAttribute("LayoutVersion", VenueLayout.get(Config.Venue.Layout).version)
	venue.Parent = workspace
	-- Each zone is built detached, then parented, to keep each insert small.
	for _, build in { buildShell, buildLobby, buildCafe, buildSnackBar, buildMiddleLounge, buildBackWest, buildSkyClimb, buildArcade } do
		build(venue)
		task.wait()
	end
	setLighting()
	return venue
end

-- Builds the venue if it doesn't exist yet, and updates an existing saved
-- venue with game stations introduced or moved since it was saved.
function Venue.ensure()
	local venue = workspace:FindFirstChild("Venue")
	if not venue then
		Venue.build()
		local built = workspace:FindFirstChild("Venue")
		if built then
			QuestBoardBuild.ensure(built) -- the quest board (X2)
		end
		return
	end
	Venue.tagLandmarks(venue)
	if not layoutMatches(venue) then
		return -- the steps below add stations at the old layout's places
	end
	if Config.Venue.Layout ~= "current" then
		-- The redesign arrives complete from VenueV2 at the VR9 cutover. The steps below are the old venue's upgrades (the AO
		-- steps: SnackDrop, Bagel Tennis, hoops, Run and Escape, racers, an arena, the arcade dressing) and would add stations at
		-- the OLD layout's places inside the new one (the first playtest after the cutover showed 73 stations, not 59).
		BallPitBuild.ensure(venue) -- the Party Room's ball pit (R-0045): added to the saved redesign venue that lacks it
		Venue.addBumperRink(venue) -- the bumper rink (R-0044) in the Sky Climb atrium; before WestAnnexBuild, so the Sky door is open when it checks the panel
		WestAnnexBuild.ensure(venue, Venue) -- the west arcade annex (R-0026): its stations, wall, Jam gap fill and Sky door panel, added when missing
		return
	end
	local lobby = venue:FindFirstChild("Lobby")
	if lobby then
		Venue.replacePrizeWheel(lobby)
		QuestBoardBuild.ensure(venue) -- the quest board (X2): added to a saved venue that lacks it
	end
	local arcade = venue:FindFirstChild("Arcade") or venue:FindFirstChild("ArcadeWing")
	if arcade and not arcade:FindFirstChild("SnackDrop_1") then
		Venue.addSnackDropCabinets(arcade)
	end
	if arcade then
		Venue.migrateBagelTennis(arcade)
		Venue.migrateHoopGames(arcade)
		if not arcade:FindFirstChild("RunEscape_1") then
			Venue.addRunEscapeCabinets(arcade)
		end
		if not arcade:FindFirstChild("MountainRacers_1") then
			Venue.addRacingRigs(arcade)
		end
		Venue.addMogArena(arcade)
		Venue.upgradeArcade(arcade)
	end
end

-- The station and part builders, shared with VenueV2 (the redesign's grey blockout builds the
-- same stations, so their names, seats, Body and Screen match the live ones).
Venue.box = box
Venue.deco = deco
Venue.cylinder = cylinder
Venue.cabinet = cabinet
Venue.boardTable = boardTable
Venue.airHockeyTable = airHockeyTable
Venue.hoopGame = hoopGame
Venue.racingRig = racingRig

return Venue
