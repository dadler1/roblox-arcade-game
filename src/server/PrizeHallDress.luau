--!nonstrict
-- Dresses the staged Prize Hall, photo corner and ticket mascot (docs/arcade-redesign.md, stage VR5) from the plan in
-- Shared/PrizeHallPlan: the prize wheel in its new place with a dais, posts and sign round it; the curved prize
-- counter (three generated modules), the prize shelves, the ticket muncher, the PRIZE HALL banner and lamps, six
-- claw slots left as plain platforms with a bench each, two photo booths, a selfie backdrop, vending machines and
-- the ticket mascot. A warm floor goes on the Prize Hall and a soft pink one on the photo corner.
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
local PrizeHallPlan = require(script.Parent:FindFirstChild("PrizeHallPlan") or game.ReplicatedStorage.Shared.PrizeHallPlan)

local PrizeHallDress = {}

local SMOOTH, NEON, METAL, WOOD, FABRIC = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric

-- The Prize Hall's warm palette: cream, peach, coral and honey wood, with a teal and a pink accent. Gold stays for
-- tickets (the muncher's strip and its display).
local STYLES = {
	rug = { Color3.fromRGB(238, 168, 136), SMOOTH },
	dais = { Color3.fromRGB(255, 238, 212), SMOOTH },
	plateWarm = { Color3.fromRGB(96, 52, 46), SMOOTH },
	wood = { Color3.fromRGB(150, 98, 62), WOOD },
	woodLight = { Color3.fromRGB(214, 164, 112), WOOD },
	plinth = { Color3.fromRGB(255, 208, 164), SMOOTH },
	signBoard = { Color3.fromRGB(44, 26, 32), SMOOTH },
	cream = { Color3.fromRGB(255, 242, 224), SMOOTH },
	coral = { Color3.fromRGB(240, 122, 102), SMOOTH },
	wainscot = { Color3.fromRGB(252, 216, 184), SMOOTH },
	plate = { Color3.fromRGB(42, 24, 30), SMOOTH },
	photoPink = { Color3.fromRGB(226, 112, 164), SMOOTH },
	ticket = { Color3.fromRGB(255, 218, 128), SMOOTH },
	white = { Color3.fromRGB(250, 248, 244), SMOOTH },
	black = { Color3.fromRGB(22, 18, 26), SMOOTH },
	chain = { Color3.fromRGB(110, 90, 96), METAL },
	hidden = { Color3.new(), SMOOTH },
	neonPeach = { Color3.fromRGB(255, 172, 112), NEON },
	neonPink = { Color3.fromRGB(255, 120, 190), NEON },
	neonTeal = { Color3.fromRGB(70, 232, 206), NEON },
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

local TEXT_COLORS = {
	textCream = Color3.fromRGB(255, 244, 226),
	textPeach = Color3.fromRGB(255, 184, 128),
	textPink = Color3.fromRGB(255, 146, 204),
	textTicket = Color3.fromRGB(255, 200, 70),
}
local LIGHT_COLORS = { peach = Color3.fromRGB(255, 192, 142), pink = Color3.fromRGB(255, 150, 200) }
PrizeHallDress.FloorColors = { PrizeHall = Color3.fromRGB(250, 224, 192), PhotoRest = Color3.fromRGB(250, 212, 224) }
PrizeHallDress.PlateColor = Color3.fromRGB(240, 150, 120) -- the claw slots' empty platforms
PrizeHallDress.WallColor = Color3.fromRGB(255, 232, 208) -- the hall's own walls (the blockout's grey becomes warm cream)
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
	part.Parent = parent
	return part
end

-- A label on one face of a part. `face` is the part's own face: the side a viewer in front of a plan part (its +Z)
-- sees is "Back".
local function addText(host: BasePart, spec: any, ppsCap: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PrizeSign"
	gui.Face = Enum.NormalId[spec.face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.min(ppsCap or 40, 700 / math.max(host.Size.X, host.Size.Y, host.Size.Z))
	gui.LightInfluence = 0
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = spec.text
	label.TextScaled = true
	label.Font = Enum.Font[spec.font or "FredokaOne"]
	label.TextColor3 = TEXT_COLORS[spec.style]
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.14, 0)
	pad.PaddingBottom = UDim.new(0.14, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = TEXT_COLORS[spec.style]
	stroke.Thickness = 1
	stroke.Transparency = 0.6
	stroke.Parent = label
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
			addText(host, spec)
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
			s.shell:SetAttribute("PanelStyle", p.style)
			s.shell:SetAttribute("PanelV", p.vFrac)
			s.shell:SetAttribute("PanelW", p.wFrac)
			s.shell:SetAttribute("PanelH", p.hFrac)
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

-- Puts the signs on the generated meshes (the counter's three, the booths'), found with a ray from the front at the
-- height of the blank panel the generator left there. Needs the venue in the workspace (call it after parenting);
-- returns how many it placed.
function PrizeHallDress.finish(root: Instance): number
	local placed = 0
	for _, shell in root:GetDescendants() do
		if shell:IsA("Model") and shell:GetAttribute("PanelText") ~= nil then
			local text, style = shell:GetAttribute("PanelText"), shell:GetAttribute("PanelStyle")
			local vFrac, wFrac, hFrac = shell:GetAttribute("PanelV"), shell:GetAttribute("PanelW"), shell:GetAttribute("PanelH")
			local frame, lo, hi = shell:GetAttribute("PanelFrame"), shell:GetAttribute("PanelLo"), shell:GetAttribute("PanelHi")
			for _, name in { "PanelText", "PanelStyle", "PanelV", "PanelW", "PanelH", "PanelFrame", "PanelLo", "PanelHi" } do
				shell:SetAttribute(name, nil)
			end
			local inWorld, found = pcall(shell.IsDescendantOf, shell, workspace)
			if inWorld and found then
				local size = hi - lo
				local origin = frame * Vector3.new((lo.X + hi.X) / 2, lo.Y + size.Y * vFrac, hi.Z + 3)
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CanQuery = true
					end
				end
				local ok, hit = pcall(function()
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Include
					params.FilterDescendantsInstances = { shell }
					return workspace:Raycast(origin, -frame.ZVector * (size.Z + 6), params)
				end)
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CanQuery = false
					end
				end
				if ok and hit then
					local front = frame.ZVector
					local normal = if hit.Normal:Dot(front) > 0.5 then hit.Normal else front
					local panel = Instance.new("Part")
					panel.Name = "SignPanel"
					panel.Color = STYLES.plate[1]
					panel.Material = SMOOTH
					inert(panel)
					panel.Size = Vector3.new(size.X * wFrac, size.Y * hFrac, 0.05)
					panel.CFrame = CFrame.lookAt(hit.Position + normal * 0.03, hit.Position + normal * 2)
					panel.Parent = shell
					addText(panel, { face = "Front", text = text, style = style, font = "FredokaOne" }, 40)
					placed += 1
				end
			end
		end
	end
	return placed
end

return PrizeHallDress
