--!nonstrict
-- Dresses the staged Prize Hall, photo corner and ticket mascot (docs/arcade-redesign.md, stage VR5) from the plan in
-- Shared/PrizeHallPlan: the prize wheel in its new place with a dais, posts and sign round it; the curved prize
-- counter (three generated modules), the prize shelves, the ticket muncher, the PRIZE HALL banner and lamps, six
-- claw slots left as plain platforms with a bench each, two photo booths, a selfie backdrop, vending machines and
-- the ticket mascot. The Prize Hall is dressed in the arcade's own neon-at-night look (Daniel, 2026-11-02: it is
-- dimmed to match the arcade; docs/venue-aesthetic-map.md, sub-aesthetic `prizeHall`): a dark plum floor and walls,
-- coral, peach and honey neon trim, neon sign plates and spot lights on the counter, shelves and wheel. A soft
-- violet floor and hot-pink neon go on the photo corner (also dimmed to match the arcade, Daniel 2026-11-02).
--
-- The wheel is Venue.buildPrizeWheel's, unchanged: the same Wheel model, Pointer, Glow and WheelPromptPart (with
-- its "Open Prize Wheels" prompt), moved into place. The PrizeCorner model that holds them is tagged for the client
-- (Config.Venue.WheelTag) at the cutover: while the venue is staged the tag waits in a CutoverTag attribute, like
-- the arena's crowd, so the live wheel is the only one the client finds. Nothing else here touches wheel logic.
--
-- Meshes come from ServerStorage.ArcadeKit (generated in Studio, so they live in the place, not in git); everything
-- else is plain parts. A template that is missing is skipped and warned about once. Everything goes into one Model
-- called "PrizeHallDress" in the venue's Arcade folder, grouped by piece. It is all decor: nothing is raycast, and
-- the only things that collide are the counter, the muncher's body and the shelf bases (the walls of the room are
-- the blockout's). There is no claw prop and no sign about claws anywhere.

local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local Venue = require(script.Parent:FindFirstChild("Venue") or script.Parent.Venue)
local SignPlate = require(script.Parent:FindFirstChild("SignPlate") or script.Parent.SignPlate)
local SignStyle = require(script.Parent:FindFirstChild("SignStyle") or game.ReplicatedStorage.Shared.SignStyle)
local PrizeHallPlan = require(script.Parent:FindFirstChild("PrizeHallPlan") or game.ReplicatedStorage.Shared.PrizeHallPlan)

local PrizeHallDress = {}

local SMOOTH, NEON, METAL, WOOD, FABRIC = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric

-- The Prize Hall's palette: dark plum surfaces like the arcade's (a touch warmer), honey wood where there is wood,
-- and coral, peach, pink, teal and honey as NEON. Gold stays for tickets (the muncher's strip and its display).
local STYLES = {
	rug = { Color3.fromRGB(86, 50, 92), SMOOTH }, -- the rug round the wheel: a plum a shade lighter than the floor
	dais = { Color3.fromRGB(62, 46, 92), SMOOTH },
	plateWarm = { Color3.fromRGB(26, 16, 36), SMOOTH }, -- dark backing (the wheel's back plate, posts, shelf valances)
	wood = { Color3.fromRGB(150, 98, 62), WOOD }, -- honey wood (shelf bases): lit by the spots
	woodLight = { Color3.fromRGB(184, 130, 84), WOOD },
	plinth = { Color3.fromRGB(14, 11, 28), SMOOTH }, -- the odds plinth: navy, the neon plate fills its face
	frame = { Color3.fromRGB(10, 9, 24), SMOOTH }, -- the deep navy board of a neon sign (the plate fills it)
	neonBoard = { Color3.fromRGB(10, 9, 24), SMOOTH }, -- the same navy for the photo corner's boards
	frameTicket = { Color3.fromRGB(10, 9, 24), SMOOTH },
	shelfBack = { Color3.fromRGB(34, 22, 46), SMOOTH }, -- the backing of a shelf unit: dark, so the prizes read
	wainscot = { Color3.fromRGB(74, 42, 84), SMOOTH }, -- the north wall's lower band
	plate = { Color3.fromRGB(42, 24, 30), SMOOTH },
	backdrop = { Color3.fromRGB(64, 26, 92), SMOOTH }, -- the selfie backdrop: a deep violet panel in a hot-pink neon frame
	ticket = { Color3.fromRGB(255, 218, 128), SMOOTH },
	white = { Color3.fromRGB(250, 248, 244), SMOOTH },
	black = { Color3.fromRGB(22, 18, 26), SMOOTH },
	chain = { Color3.fromRGB(110, 90, 96), METAL },
	hidden = { Color3.new(), SMOOTH },
	neonPeach = { Color3.fromRGB(255, 172, 112), NEON },
	neonCoral = { Color3.fromRGB(255, 112, 92), NEON }, -- the hall's identity colour (SignStyle.Accents.coral, lit)
	neonTicket = { Color3.fromRGB(255, 196, 64), NEON }, -- tickets only: the muncher's tally strip
	neonPink = { Color3.fromRGB(255, 120, 190), NEON },
	neonMagenta = { Color3.fromRGB(255, 40, 190), NEON }, -- the photo corner's hot pink (VenueStyle.Magenta, a shade deeper so it does not bloom to white)
	plush1 = { Color3.fromRGB(255, 140, 180), FABRIC },
	plush2 = { Color3.fromRGB(140, 200, 255), FABRIC },
	plush3 = { Color3.fromRGB(255, 224, 120), FABRIC },
	plush4 = { Color3.fromRGB(160, 240, 160), FABRIC },
	plush5 = { Color3.fromRGB(204, 164, 255), FABRIC },
	box1 = { Color3.fromRGB(255, 174, 138), SMOOTH },
	box2 = { Color3.fromRGB(120, 214, 204), SMOOTH },
	box3 = { Color3.fromRGB(255, 232, 160), SMOOTH },
	box4 = { Color3.fromRGB(230, 150, 210), SMOOTH },
}
PrizeHallDress.Styles = STYLES

local LIGHT_COLORS = {
	peach = Color3.fromRGB(255, 192, 142),
	pink = Color3.fromRGB(255, 150, 200),
	coral = Color3.fromRGB(255, 146, 120), -- the spots on the counter and the wheel: the hall's identity colour
	honey = Color3.fromRGB(255, 214, 140), -- the spots on the shelves: warm white-gold, so plush and boxes keep their colours
}
PrizeHallDress.FloorColors = { PrizeHall = Color3.fromRGB(54, 34, 66), PhotoRest = Color3.fromRGB(46, 26, 66) } -- the hall: dark plum carpet (the Arcade's is #120E22); the photo corner: dark violet (hot-pink neon on dark, 2026-11-02)
PrizeHallDress.PlateColor = Color3.fromRGB(78, 38, 60) -- the claw slots' empty platforms: dark plum, a shade lighter than the floor
PrizeHallDress.WallColor = Color3.fromRGB(52, 36, 68) -- the hall's own walls (the blockout's grey becomes dark warm plum, near the Arcade's #1A1430)
PrizeHallDress.WarmWalls = { PrizeNorth = true, PrizeWest = true, PrizePlazaWall = true }

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("PrizeHallDress: no ArcadeKit template called " .. name .. "; that piece is skipped")
	end
end

local function inert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
end

local function buildPart(spec: any, parent: Instance, off: number): Part
	local style = STYLES[spec.style]
	assert(style, "PrizeHallDress: unknown style " .. tostring(spec.style))
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Color = style[1]
	part.Material = style[2]
	local at = CFrame.new(spec.x + off, spec.y, spec.z)
		* CFrame.Angles(0, math.rad(spec.yaw), 0)
		* CFrame.Angles(math.rad(spec.pitch or 0), 0, math.rad(spec.roll or 0))
	if spec.shape == "ball" then
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(spec.sx, spec.sx, spec.sx)
		part.CFrame = at
	elseif spec.shape == "cyl" then
		part.Shape = Enum.PartType.Cylinder -- the axis of a cylinder is its X: turn it upright
		part.Size = Vector3.new(spec.sy, spec.sx, spec.sx)
		part.CFrame = at * CFrame.Angles(0, 0, math.rad(90))
	elseif spec.shape == "cylx" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(spec.sx, spec.sy, spec.sy)
		part.CFrame = at
	elseif spec.shape == "cylz" then
		part.Shape = Enum.PartType.Cylinder -- a disc facing front: the axis (X) turned to Z
		part.Size = Vector3.new(spec.sz, spec.sx, spec.sx)
		part.CFrame = at * CFrame.Angles(0, math.rad(90), 0)
	else
		part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
		part.CFrame = at
	end
	inert(part)
	if spec.style == "hidden" then
		part.Transparency = 1
	end
	if spec.collide then
		part.CanCollide = true
	end
	if spec.tag then
		CollectionService:AddTag(part, spec.tag)
		part:SetAttribute("Slot", spec.slot)
	end
	part.Parent = parent
	return part
end

-- A sign plate laid on one face of a plan part (a board with a coloured frame): it fills the board inside the frame
-- (or `spec.size` studs at `spec.at` from its centre), in the look SignStyle.Boards names. `face` is the part's own
-- face: the side a viewer in front of a plan part (its +Z) sees is "Back". The plate is a child of the board, so the
-- client's VenueWheel finds the wheel sign's labels under "Sign".
local function addSign(host: BasePart, spec: any): BasePart
	local board = SignStyle.Boards[spec.board]
	assert(board, "PrizeHallDress: unknown sign board " .. tostring(spec.board))
	local area = spec.size or { host.Size.X - 2 * board.frame, host.Size.Y - 2 * board.frame }
	local gap = 0.03
	local at = spec.at or { 0, 0 }
	local cf
	if spec.face == "Back" then
		cf = host.CFrame * CFrame.new(at[1], at[2], host.Size.Z / 2 + gap) * CFrame.Angles(0, math.pi, 0)
	else
		cf = host.CFrame * CFrame.new(at[1], at[2], -(host.Size.Z / 2 + gap))
	end
	local plate = SignPlate.make({
		parent = host,
		name = "SignPlate_" .. spec.face,
		cf = cf,
		area = area,
		text = spec.text,
		accent = SignStyle.Accents[board.accent],
		areaColor = board.area,
		round = board.round,
		zone = board.zone,
		inset = 0.02,
		tint = board.tint,
		fill = board.fill,
	})
	return plate
end

local function addLight(spec: any, host: BasePart): PointLight
	local light = Instance.new("PointLight")
	light.Name = spec.id
	light.Color = LIGHT_COLORS[spec.color]
	light.Brightness = spec.brightness
	light.Range = spec.range
	light.Shadows = false
	light:SetAttribute("PrizeHallDress", true)
	light.Parent = host
	return light
end

local function findIn(root: Instance, path: { string }): Instance?
	local node = root
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- Moves the wheel (built where the live lobby has it) to the plan's place, as it was built: the same parts and
-- sizes, only shifted. Its prompt part stands on the dais edge, at floor height.
local function placeWheel(corner: Model, plan: any, off: number)
	local from = Vector3.new(-45, 13, 121) -- Venue.buildPrizeWheel's disc centre (its PRIZE point, 4 toward the lobby wall)
	local delta = Vector3.new(plan.wheel.x + off, plan.wheel.y, plan.wheel.z) - from
	for _, d in corner:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = d.CFrame + delta
		end
	end
	local promptPart = corner:FindFirstChild("WheelPromptPart")
	if promptPart then
		promptPart.CFrame = CFrame.new(plan.wheel.x + off, plan.wheel.promptY, plan.wheel.promptZ)
	end
end

-- Dresses the venue `root` (the VenueV2 folder) with the plan for `ctx.layout`. `lookup` finds a template by name
-- (default: ServerStorage.ArcadeKit). Returns { parts, lights, guis, missing = { names }, planned, plan, corner }.
function PrizeHallDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local off = ctx.off
	local plan = PrizeHallPlan.build(ctx.layout)
	local arcade = root:FindFirstChild("Arcade") or root
	local old = arcade:FindFirstChild("PrizeHallDress")
	if old then
		old:Destroy()
	end
	local hallFolder = arcade:FindFirstChild("PrizeHall")
	if not hallFolder then
		hallFolder = Instance.new("Folder")
		hallFolder.Name = "PrizeHall"
		hallFolder.Parent = arcade
	end
	local oldCorner = hallFolder:FindFirstChild("PrizeCorner")
	if oldCorner then
		oldCorner:Destroy()
	end

	-- The wheel: Venue's own builder, then moved. It tags the model for the client as it builds; a staged venue must
	-- not be found by the client, so the tag becomes a CutoverTag that VenueV2.tagLandmarks turns back at the cutover.
	local corner = Instance.new("Model")
	corner.Name = "PrizeCorner"
	Venue.buildPrizeWheel(corner)
	placeWheel(corner, plan, off)
	if ctx.staged then
		CollectionService:RemoveTag(corner, Config.Venue.WheelTag)
		corner:SetAttribute("CutoverTag", Config.Venue.WheelTag)
	end
	corner.Parent = hallFolder

	local dress = Instance.new("Model")
	dress.Name = "PrizeHallDress"
	dress:SetAttribute("Role", "PrizeHallDress")
	local groups = {}
	local function group(name: string): Model
		if not groups[name] then
			local m = Instance.new("Model")
			m.Name = name
			m.Parent = dress
			groups[name] = m
		end
		return groups[name]
	end

	local byName = {}
	for _, spec in plan.parts do
		local parent = if spec.parent == "corner" then corner else group(spec.group)
		byName[spec.name] = buildPart(spec, parent, off)
	end
	for _, spec in plan.texts do
		local host = byName[spec.part]
		if host then
			addSign(host, spec)
		end
	end

	local missing, seen = {}, {}
	local shells = {}
	for _, m in plan.meshes do
		if find(m.template) then
			local floorPoint = Vector3.new(m.x + off, m.y, m.z)
			local facing = CFrame.Angles(0, math.rad(m.yaw), 0)
			local shell = VenueKit.place(m.template, group(m.group), floorPoint, facing, m.height, m.maxWidth, find)
			if shell then
				shell.Name = m.id
				shell:SetAttribute("Template", m.template)
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CastShadow = false
					end
				end
				shells[m.id] = { shell = shell, frame = CFrame.new(floorPoint) * facing }
			end
		elseif not seen[m.template] then
			seen[m.template] = true
			table.insert(missing, m.template)
			warnOnce(m.template)
		end
	end
	-- Signs on the generated meshes wait for the venue to be in the world (rays only hit what is there):
	-- PrizeHallDress.finish places them.
	for _, p in plan.panels do
		local s = shells[p.host]
		if s then
			local lo, hi = VenueKit.extents(s.shell, s.frame)
			s.shell:SetAttribute("PanelText", p.text)
			s.shell:SetAttribute("PanelAccent", SignStyle.Accents[p.accent])
			s.shell:SetAttribute("PanelZone", p.zone)
			s.shell:SetAttribute("PanelFrame", s.frame)
			s.shell:SetAttribute("PanelLo", lo)
			s.shell:SetAttribute("PanelHi", hi)
		end
	end

	local lights = 0
	for _, spec in plan.lights do
		local host = byName[spec.host]
		if host then
			addLight(spec, host)
			lights += 1
		end
	end

	-- The claw slots stay what the layout reserved: their plates (name, Reserved, GameType and Wave attributes) are
	-- recoloured into plain warm platforms. Nothing is added to them but a bench.
	for _, c in plan.claws do
		local plate = hallFolder:FindFirstChild(c.name)
		if plate and plate:IsA("BasePart") then
			plate.Color = PrizeHallDress.PlateColor
			plate.Transparency = 0
			plate.Material = SMOOTH
		end
	end

	-- The blockout's boxes that the dressing takes over go invisible (the photo booths and the mascot keep their
	-- collision; the wheel's box stops colliding, the posts and plinth define the dais), and the floors turn warm.
	local zones = root:FindFirstChild("Zones")
	local function hide(zone: string, landmark: string, collide: boolean)
		local box = zones and findIn(zones, { "BO_" .. zone, "Landmark_" .. landmark })
		if box and box:IsA("BasePart") then
			box.Transparency = 1
			box.CanCollide = collide
		end
	end
	hide("PrizeHall", "PrizeWheels", false)
	hide("PhotoRest", "PhotoBooth1", true)
	hide("PhotoRest", "PhotoBooth2", true)
	hide("EntrancePlaza", "TicketMascot", true)
	for zone, color in PrizeHallDress.FloorColors do
		local model = zones and zones:FindFirstChild("BO_" .. zone)
		for _, d in if model then model:GetChildren() else {} do
			if d:IsA("BasePart") and (d.Name == "Floor" or d.Name == "FloorPiece") then
				d.Color = color
			end
		end
	end

	local shell = root:FindFirstChild("Shell")
	for _, d in if shell then shell:GetChildren() else {} do
		local wall = string.match(d.Name, "^Wall_(%a+)_%d+$")
		if wall and PrizeHallDress.WarmWalls[wall] and d:IsA("BasePart") then
			d.Color = PrizeHallDress.WallColor
		end
	end

	dress.Parent = arcade
	local count, guis = 0, 0
	for _, d in dress:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	for _, d in corner:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	for _, d in dress:GetDescendants() do
		if d:IsA("SurfaceGui") then
			guis += 1
		end
	end
	for _, d in corner:GetDescendants() do
		if d:IsA("SurfaceGui") then
			guis += 1
		end
	end
	return {
		parts = count,
		lights = lights + 1,
		guis = guis,
		missing = missing,
		planned = PrizeHallPlan.partCount(plan),
		plan = plan,
		corner = corner,
		byName = byName,
	}
end

-- Puts the signs on the generated meshes (the counter's three, the booths'): a plate that fills the mesh's own sign
-- area (SignStyle.Areas for the template, through VenueKit.marquee), found with a ray from the front. Needs the venue
-- in the workspace (call it after parenting); returns how many it placed.
function PrizeHallDress.finish(root: Instance): number
	local placed = 0
	for _, shell in root:GetDescendants() do
		if shell:IsA("Model") and shell:GetAttribute("PanelText") ~= nil then
			local text, accent, zone = shell:GetAttribute("PanelText"), shell:GetAttribute("PanelAccent"), shell:GetAttribute("PanelZone")
			local frame, lo, hi = shell:GetAttribute("PanelFrame"), shell:GetAttribute("PanelLo"), shell:GetAttribute("PanelHi")
			for _, name in { "PanelText", "PanelAccent", "PanelFrame", "PanelLo", "PanelHi", "PanelZone" } do
				shell:SetAttribute(name, nil)
			end
			local inWorld, found = pcall(shell.IsDescendantOf, shell, workspace)
			if inWorld and found and VenueKit.marquee(shell, frame, lo, hi, text, accent, { zone = zone, name = "SignPanel" }) then
				placed += 1
			end
		end
	end
	return placed
end

return PrizeHallDress
