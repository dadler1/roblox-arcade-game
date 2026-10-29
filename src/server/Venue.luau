--!strict
-- Builds the venue (entrance hall, café lounge, arcade wing, prize corner
-- and all game stations) into Workspace.Venue. It only builds when
-- Workspace.Venue is missing, so edits made to the venue in Studio stick.
--
-- Layout, looking from the spawn point (south) toward the prize wheel (north):
--   west  x -120..-25  Café lounge  (board game tables)
--   mid   x  -25.. 25  Entrance hall (spawn, prize wheel, signs)
--   east  x   25..120  Arcade wing  (cabinets)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Config = require(game.ReplicatedStorage.Shared.Config)

local Venue = {}

local HEIGHT = 22
local WALL = 1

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

local function sign(parent: Instance, cf: CFrame, size: Vector3, text: string, color: Color3, face: Enum.NormalId?)
	local board = part(parent, {
		Name = "Sign",
		Size = size,
		CFrame = cf,
		Color = Color3.fromRGB(30, 30, 36),
		CanCollide = false,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color
	label.Parent = gui
	return board
end

local function billboard(parent: BasePart, text: string, color: Color3, offset: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 46)
	gui.StudsOffset = Vector3.new(0, offset, 0)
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

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

-- A seat players sit in through the station's prompt. Seats face -Z by
-- default; pass a CFrame already rotated toward the table.
local function seat(model: Model, name: string, cf: CFrame, color: Color3, withBack: boolean)
	local s = Instance.new("Seat")
	s.Name = name
	s.Anchored = true
	s.Size = Vector3.new(2.4, 0.8, 2.4)
	s.CFrame = cf
	s.Color = color
	s.Material = Enum.Material.Fabric
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = model
	part(model, {
		Name = "SeatBase",
		Size = Vector3.new(1, cf.Position.Y - 0.4, 1),
		CFrame = CFrame.new(cf.Position.X, (cf.Position.Y - 0.4) / 2, cf.Position.Z),
		Color = Color3.fromRGB(60, 50, 45),
	})
	if withBack then
		part(model, {
			Name = "SeatBack",
			Size = Vector3.new(2.4, 1.4, 0.4),
			CFrame = cf * CFrame.new(0, 0.9, 1.2),
			Color = color,
			Material = Enum.Material.Fabric,
		})
	end
end

local function station(parent: Instance, gameType: string, n: number): Model
	local model = Instance.new("Model")
	model.Name = ("%s_%d"):format(gameType, n)
	model:SetAttribute("GameType", gameType)
	CollectionService:AddTag(model, "GameStation")
	model.Parent = parent
	return model
end

-- Café tables -------------------------------------------------------------------

local WOOD = Color3.fromRGB(122, 84, 56)
local DARK_WOOD = Color3.fromRGB(84, 56, 38)

local function checkersTop(model: Model, top: CFrame)
	for r = 1, 8 do
		for c = 1, 8 do
			part(model, {
				Name = "Square",
				Size = Vector3.new(0.6, 0.1, 0.6),
				CFrame = top * CFrame.new((c - 4.5) * 0.6, 0.05, (r - 4.5) * 0.6),
				Color = if (r + c) % 2 == 1 then Color3.fromRGB(70, 40, 30) else Color3.fromRGB(235, 220, 190),
				CanCollide = false,
			})
		end
	end
end

local function mancalaTop(model: Model, top: CFrame)
	part(model, {
		Name = "MancalaBoard",
		Size = Vector3.new(4.6, 0.3, 1.8),
		CFrame = top * CFrame.new(0, 0.15, 0),
		Color = Color3.fromRGB(160, 110, 60),
		Material = Enum.Material.Wood,
		CanCollide = false,
	})
	for i = 1, 6 do
		for _, z in { -0.45, 0.45 } do
			part(model, {
				Name = "Pit",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.1, 0.55, 0.55),
				CFrame = top * CFrame.new((i - 3.5) * 0.6, 0.31, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(90, 60, 30),
				CanCollide = false,
			})
		end
	end
end

local function fourTop(model: Model, top: CFrame)
	-- Upright frame in an original warm wood and gold style.
	part(model, {
		Name = "Frame",
		Size = Vector3.new(4.2, 3.6, 0.3),
		CFrame = top * CFrame.new(0, 1.9, 0),
		Color = Color3.fromRGB(196, 140, 60),
		Material = Enum.Material.Wood,
		CanCollide = false,
	})
	for r = 1, 6 do
		for c = 1, 7 do
			local colorIndex = (r * 7 + c) % 5
			part(model, {
				Name = "Hole",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.32, 0.42, 0.42),
				CFrame = top * CFrame.new((c - 4) * 0.55, 0.4 + r * 0.52, 0) * CFrame.Angles(0, math.rad(90), 0),
				Color = if r <= 2 and colorIndex == 0
					then Color3.fromRGB(220, 50, 50)
					elseif r <= 2 and colorIndex == 1 then Color3.fromRGB(50, 110, 230)
					else Color3.fromRGB(60, 40, 25),
				CanCollide = false,
			})
		end
	end
end

local function boardTable(parent: Instance, gameType: string, n: number, pos: Vector3)
	local model = station(parent, gameType, n)
	local top = CFrame.new(pos + Vector3.new(0, 2.6, 0))
	part(model, { Name = "TableTop", Size = Vector3.new(6, 0.4, 5), CFrame = top, Color = WOOD, Material = Enum.Material.Wood })
	part(model, { Name = "TableLeg", Size = Vector3.new(1, 2.4, 1), CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)), Color = DARK_WOOD })
	local surface = top * CFrame.new(0, 0.2, 0)
	if gameType == "Checkers" then
		checkersTop(model, surface)
	elseif gameType == "Mancala" then
		mancalaTop(model, surface)
	else
		fourTop(model, surface)
	end
	local chair = Color3.fromRGB(150, 70, 60)
	seat(model, "Seat1", CFrame.new(pos + Vector3.new(0, 1.6, 4.4)), chair, true)
	seat(model, "Seat2", CFrame.new(pos + Vector3.new(0, 1.6, -4.4)) * CFrame.Angles(0, math.pi, 0), chair, true)
	local labelAnchor = part(model, {
		Name = "Label",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = top * CFrame.new(0, 5, 0),
		Transparency = 1,
		CanCollide = false,
	})
	billboard(labelAnchor, Config.GameNames[gameType], Color3.fromRGB(255, 236, 200), 0)
	local lamp = part(model, {
		Name = "Lamp",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.4, 1.4, 1.4),
		CFrame = top * CFrame.new(0, 9, 0),
		Color = Color3.fromRGB(255, 210, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	light(lamp, Color3.fromRGB(255, 190, 120), 16, 1.4)
end

local function couch(parent: Instance, cf: CFrame)
	local color = Color3.fromRGB(120, 140, 100)
	part(parent, { Name = "CouchBase", Size = Vector3.new(9, 1.6, 3.4), CFrame = cf * CFrame.new(0, 0.8, 0), Color = color, Material = Enum.Material.Fabric })
	part(parent, { Name = "CouchBack", Size = Vector3.new(9, 3, 1), CFrame = cf * CFrame.new(0, 2, 1.7), Color = color, Material = Enum.Material.Fabric })
	for _, x in { -4.8, 4.8 } do
		part(parent, { Name = "CouchArm", Size = Vector3.new(1, 2.4, 3.4), CFrame = cf * CFrame.new(x, 1.2, 0), Color = color, Material = Enum.Material.Fabric })
	end
end

local function plant(parent: Instance, pos: Vector3)
	part(parent, { Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 2.4, 2.4), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(180, 100, 70) })
	part(parent, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(3.4, 3.4, 3.4), CFrame = CFrame.new(pos + Vector3.new(0, 3.4, 0)), Color = Color3.fromRGB(70, 140, 70), Material = Enum.Material.Grass })
end

local function buildCafe(venue: Instance)
	local cafe = Instance.new("Folder")
	cafe.Name = "CafeLounge"
	cafe.Parent = venue
	part(cafe, { Name = "Floor", Size = Vector3.new(95, 1, 90), CFrame = CFrame.new(-72.5, -0.5, 0), Color = Color3.fromRGB(150, 105, 70), Material = Enum.Material.WoodPlanks })
	part(cafe, { Name = "Rug", Size = Vector3.new(70, 0.1, 70), CFrame = CFrame.new(-72, 0.05, 0), Color = Color3.fromRGB(104, 122, 92), Material = Enum.Material.Fabric, CanCollide = false })

	local games = { "Checkers", "Mancala", "FourInRow" }
	for row, gameType in games do
		for n = 1, Config.CopiesPerGame do
			local x = -100 + (n - 1) * 28
			local z = -26 + (row - 1) * 26
			boardTable(cafe, gameType, n, Vector3.new(x, 0, z))
		end
	end

	-- Counter along the west wall
	part(cafe, { Name = "Counter", Size = Vector3.new(4, 3.6, 40), CFrame = CFrame.new(-115, 1.8, 0), Color = DARK_WOOD, Material = Enum.Material.Wood })
	part(cafe, { Name = "CounterTop", Size = Vector3.new(4.6, 0.4, 40.6), CFrame = CFrame.new(-115, 3.8, 0), Color = Color3.fromRGB(230, 225, 215), Material = Enum.Material.Marble })
	sign(cafe, CFrame.new(-119.4, 11, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(26, 5, 0.4), "Café Lounge", Color3.fromRGB(255, 220, 170), Enum.NormalId.Back)

	couch(cafe, CFrame.new(-60, 0, 41) * CFrame.Angles(0, 0, 0))
	couch(cafe, CFrame.new(-90, 0, 41))
	couch(cafe, CFrame.new(-60, 0, -41) * CFrame.Angles(0, math.pi, 0))
	couch(cafe, CFrame.new(-90, 0, -41) * CFrame.Angles(0, math.pi, 0))
	for _, p in { Vector3.new(-30, 0, 40), Vector3.new(-30, 0, -40), Vector3.new(-110, 0, 40), Vector3.new(-110, 0, -40), Vector3.new(-75, 0, 41), Vector3.new(-75, 0, -41) } do
		plant(cafe, p)
	end
	for x = -110, -35, 25 do
		for z = -30, 30, 30 do
			local lamp = part(cafe, { Name = "CeilingLamp", Size = Vector3.new(2, 0.4, 2), CFrame = CFrame.new(x, HEIGHT - 0.6, z), Color = Color3.fromRGB(255, 220, 170), Material = Enum.Material.Neon, CanCollide = false })
			light(lamp, Color3.fromRGB(255, 196, 130), 30, 0.8)
		end
	end
end

-- Arcade cabinets ---------------------------------------------------------------

local NEON = {
	Snake = Color3.fromRGB(80, 255, 140),
	SpellVolley = Color3.fromRGB(150, 110, 255),
	BrickBuddies = Color3.fromRGB(255, 120, 60),
}

local function cabinet(parent: Instance, gameType: string, n: number, pos: Vector3)
	local model = station(parent, gameType, n)
	local two = Config.SeatsRequired[gameType] == 2
	local width = if two then 7 else 5
	local glow = NEON[gameType]
	part(model, { Name = "Body", Size = Vector3.new(width, 9, 4), CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color = Color3.fromRGB(25, 25, 40) })
	local screen = part(model, {
		Name = "Screen",
		Size = Vector3.new(width - 1.2, 3.6, 0.2),
		CFrame = CFrame.new(pos + Vector3.new(0, 5.8, 2.05)),
		Color = Color3.fromRGB(10, 10, 20),
		Material = Enum.Material.Glass,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	gui.Parent = screen
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundColor3 = Color3.fromRGB(8, 8, 18)
	title.Text = Config.GameNames[gameType]
	title.TextScaled = true
	title.Font = Enum.Font.Arcade
	title.TextColor3 = glow
	title.Parent = gui
	part(model, { Name = "Marquee", Size = Vector3.new(width, 1, 0.4), CFrame = CFrame.new(pos + Vector3.new(0, 8.6, 2.1)), Color = glow, Material = Enum.Material.Neon, CanCollide = false })
	part(model, { Name = "Panel", Size = Vector3.new(width, 0.4, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, 3.4, 2.6)) * CFrame.Angles(math.rad(-15), 0, 0), Color = Color3.fromRGB(40, 40, 60) })
	local glowPart = part(model, { Name = "Glow", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos + Vector3.new(0, 5, 4)), Transparency = 1, CanCollide = false })
	light(glowPart, glow, 12, 1.2)
	local stool = Color3.fromRGB(200, 40, 90)
	if two then
		seat(model, "Seat1", CFrame.new(pos + Vector3.new(-1.8, 1.6, 5.2)), stool, false)
		seat(model, "Seat2", CFrame.new(pos + Vector3.new(1.8, 1.6, 5.2)), stool, false)
	else
		seat(model, "Seat1", CFrame.new(pos + Vector3.new(0, 1.6, 5.2)), stool, false)
	end
end

local function buildArcade(venue: Instance)
	local arcade = Instance.new("Folder")
	arcade.Name = "ArcadeWing"
	arcade.Parent = venue
	part(arcade, { Name = "Floor", Size = Vector3.new(95, 1, 90), CFrame = CFrame.new(72.5, -0.5, 0), Color = Color3.fromRGB(22, 20, 34), Material = Enum.Material.Fabric })
	local games = { "Snake", "SpellVolley", "BrickBuddies" }
	for row, gameType in games do
		for n = 1, Config.CopiesPerGame do
			local x = 46 + (n - 1) * 26
			local z = -34 + (row - 1) * 26
			cabinet(arcade, gameType, n, Vector3.new(x, 0, z))
			-- Neon floor strip in front of each row
			if n == 1 then
				part(arcade, { Name = "FloorStrip", Size = Vector3.new(80, 0.1, 0.4), CFrame = CFrame.new(72, 0.06, z + 9), Color = NEON[gameType], Material = Enum.Material.Neon, CanCollide = false })
			end
		end
	end
	sign(arcade, CFrame.new(119.4, 12, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(26, 5, 0.4), "ARCADE", Color3.fromRGB(255, 80, 200), Enum.NormalId.Back)
	for x = 35, 110, 25 do
		for z = -40, 40, 80 do
			part(arcade, { Name = "WallNeon", Size = Vector3.new(18, 0.4, 0.4), CFrame = CFrame.new(x, 14, z * 1.08), Color = Color3.fromRGB(255, 60, 200), Material = Enum.Material.Neon, CanCollide = false })
		end
	end
end

-- Entrance hall and prize corner ---------------------------------------------------

local function buildHall(venue: Instance)
	local hall = Instance.new("Folder")
	hall.Name = "EntranceHall"
	hall.Parent = venue
	part(hall, { Name = "Floor", Size = Vector3.new(50, 1, 90), CFrame = CFrame.new(0, -0.5, 0), Color = Color3.fromRGB(235, 232, 225), Material = Enum.Material.Marble })

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.CFrame = CFrame.new(0, 0.2, 30)
	spawn.Color = Color3.fromRGB(230, 190, 110)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = hall
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	sign(hall, CFrame.new(0, 14, 44.4), Vector3.new(24, 4, 0.4), "Board Game Hangout", Color3.fromRGB(255, 220, 120), Enum.NormalId.Front)
	sign(hall, CFrame.new(-14, 11, 10), Vector3.new(16, 3.4, 0.4), "← Café Lounge", Color3.fromRGB(255, 220, 170))
	sign(hall, CFrame.new(14, 11, 10), Vector3.new(16, 3.4, 0.4), "Arcade →", Color3.fromRGB(255, 90, 210))
	for _, x in { -14, 14 } do
		part(hall, { Name = "SignPost", Size = Vector3.new(0.6, 9.4, 0.6), CFrame = CFrame.new(x, 4.6, 10), Color = Color3.fromRGB(60, 60, 70) })
	end

	-- Prize corner: a big decorative wheel the client slowly spins.
	local corner = Instance.new("Model")
	corner.Name = "PrizeCorner"
	corner.Parent = hall
	part(corner, { Name = "Stage", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 22, 22), CFrame = CFrame.new(0, 0.5, -30) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 40, 90), Material = Enum.Material.SmoothPlastic })
	part(corner, { Name = "Stand", Size = Vector3.new(2, 10, 2), CFrame = CFrame.new(0, 5, -36), Color = Color3.fromRGB(200, 170, 60), Material = Enum.Material.Metal })
	local wheel = Instance.new("Model")
	wheel.Name = "Wheel"
	wheel.Parent = corner
	local center = CFrame.new(0, 12, -35) -- disc faces +Z toward the spawn
	local hub = part(wheel, { Name = "Hub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 3, 3), CFrame = center * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(240, 210, 90), Material = Enum.Material.Metal, CanCollide = false })
	wheel.PrimaryPart = hub
	local colors = { Config.RarityColors.Common, Config.RarityColors.Rare, Config.RarityColors.Epic, Config.RarityColors.Legendary }
	for i = 1, 12 do
		local angle = (i - 1) * (math.pi * 2 / 12)
		part(wheel, {
			Name = "Segment",
			Size = Vector3.new(2.9, 7, 0.6),
			CFrame = center * CFrame.Angles(0, 0, angle) * CFrame.new(0, 4, 0),
			Color = colors[(i - 1) % 4 + 1],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	part(wheel, { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 16.5, 16.5), CFrame = center * CFrame.new(0, 0, -0.4) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(40, 30, 60), CanCollide = false })
	part(corner, { Name = "Pointer", Size = Vector3.new(1, 2, 0.6), CFrame = CFrame.new(0, 20.6, -34.4) * CFrame.Angles(0, 0, math.rad(45)), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon, CanCollide = false })
	sign(corner, CFrame.new(0, 2.6, -24), Vector3.new(14, 2.4, 0.4), "Prize Wheels", Color3.fromRGB(255, 220, 120))
	local glow = part(corner, { Name = "Glow", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(0, 12, -28), Transparency = 1, CanCollide = false })
	light(glow, Color3.fromRGB(255, 220, 160), 24, 1.5)

	for z = -30, 30, 30 do
		local lamp = part(hall, { Name = "CeilingLamp", Size = Vector3.new(3, 0.4, 3), CFrame = CFrame.new(0, HEIGHT - 0.6, z), Color = Color3.fromRGB(255, 245, 225), Material = Enum.Material.Neon, CanCollide = false })
		light(lamp, Color3.fromRGB(255, 240, 220), 34, 1)
	end
	plant(hall, Vector3.new(-20, 0, 40))
	plant(hall, Vector3.new(20, 0, 40))
end

local function buildShell(venue: Instance)
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	shell.Parent = venue
	local wallColor = Color3.fromRGB(225, 210, 190)
	local arcadeWall = Color3.fromRGB(30, 26, 50)
	-- Outer walls
	part(shell, { Name = "WallNorthCafe", Size = Vector3.new(95, HEIGHT, WALL), CFrame = CFrame.new(-72.5, HEIGHT / 2, -45.5), Color = wallColor })
	part(shell, { Name = "WallSouthCafe", Size = Vector3.new(95, HEIGHT, WALL), CFrame = CFrame.new(-72.5, HEIGHT / 2, 45.5), Color = wallColor })
	part(shell, { Name = "WallWest", Size = Vector3.new(WALL, HEIGHT, 92), CFrame = CFrame.new(-120.5, HEIGHT / 2, 0), Color = wallColor })
	part(shell, { Name = "WallNorthHall", Size = Vector3.new(50, HEIGHT, WALL), CFrame = CFrame.new(0, HEIGHT / 2, -45.5), Color = Color3.fromRGB(245, 240, 230) })
	part(shell, { Name = "WallSouthHall", Size = Vector3.new(50, HEIGHT, WALL), CFrame = CFrame.new(0, HEIGHT / 2, 45.5), Color = Color3.fromRGB(245, 240, 230) })
	part(shell, { Name = "WallNorthArcade", Size = Vector3.new(95, HEIGHT, WALL), CFrame = CFrame.new(72.5, HEIGHT / 2, -45.5), Color = arcadeWall })
	part(shell, { Name = "WallSouthArcade", Size = Vector3.new(95, HEIGHT, WALL), CFrame = CFrame.new(72.5, HEIGHT / 2, 45.5), Color = arcadeWall })
	part(shell, { Name = "WallEast", Size = Vector3.new(WALL, HEIGHT, 92), CFrame = CFrame.new(120.5, HEIGHT / 2, 0), Color = arcadeWall })
	-- Inner walls with wide doorways (z -12..12)
	for _, x in { -25, 25 } do
		local color = if x < 0 then wallColor else arcadeWall
		part(shell, { Name = "InnerWall", Size = Vector3.new(WALL, HEIGHT, 33), CFrame = CFrame.new(x, HEIGHT / 2, -28.5), Color = color })
		part(shell, { Name = "InnerWall", Size = Vector3.new(WALL, HEIGHT, 33), CFrame = CFrame.new(x, HEIGHT / 2, 28.5), Color = color })
		part(shell, { Name = "Lintel", Size = Vector3.new(WALL, HEIGHT - 12, 24), CFrame = CFrame.new(x, 12 + (HEIGHT - 12) / 2, 0), Color = color })
	end
	part(shell, { Name = "Ceiling", Size = Vector3.new(242, 1, 92), CFrame = CFrame.new(0, HEIGHT + 0.5, 0), Color = Color3.fromRGB(50, 45, 55) })
end

local function setLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(150, 140, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 150)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4
	if not Lighting:FindFirstChildOfClass("Bloom") and not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 20
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
	end
end

function Venue.build(): Folder
	local venue = Instance.new("Folder")
	venue.Name = "Venue"
	buildShell(venue)
	buildHall(venue)
	buildCafe(venue)
	buildArcade(venue)
	setLighting()
	venue.Parent = workspace
	return venue
end

-- Builds the venue if it doesn't exist yet.
function Venue.ensure()
	if workspace:FindFirstChild("Venue") then
		return
	end
	Venue.build()
end

return Venue
