--!nonstrict
-- Dresses the staged west wing's back rooms and the venue's last blockout landmarks (docs/arcade-redesign.md, stage VR7) from the
-- plan in Shared/WestWingPlan: the Show Lounge (the merged stage and DJ booth, the proscenium with its plate, a dance floor with a mirror
-- ball, a couch terrace, lounge seating), the Jam Rooms (three rooms with kits, amps, speakers, keytars and acoustic panels, tube-lettered
-- JAM 1 to 3, a hall with a guitar sign), the Sky Climb atrium (the tower, its beacon star, the spiral climb of Shared/SkyClimbPlan, clouds, a
-- fountain), the Back Hall storeroom (shelving, crates, ball racks, a stencil sign), and the nine blockout landmarks of other rooms
-- (the Raceway gantry, the Sports, Video, Retro, Party and Champions pieces, the CRT cluster) in their own `Landmarks` folder.
--
-- Meshes come from ServerStorage.ArcadeKit (generated in Studio, so they live in the place, not in git); everything else is plain parts. A
-- template that is missing is skipped and warned about once. Each zone's dressing is one Model in that zone's folder (ShowLounge/ShowLoungeDress,
-- JamRooms/JamRoomsDress, SkyClimb/SkyClimbDress, BackHall/BackHallDress; the landmarks in Landmarks/<Zone>Landmarks) so the counts can be
-- read per zone. Decor is inert; the walls, the tower, the steps, the decks and the big furniture collide.

local MaterialService = game:GetService("MaterialService")

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local SeatDress = require(script.Parent:FindFirstChild("SeatDress") or script.Parent.SeatDress)
local SignPlate = require(script.Parent:FindFirstChild("SignPlate") or script.Parent.SignPlate)
local SignStyle = require(script.Parent:FindFirstChild("SignStyle") or game.ReplicatedStorage.Shared.SignStyle)
local SkyClimbPlan = require(script.Parent:FindFirstChild("SkyClimbPlan") or game.ReplicatedStorage.Shared.SkyClimbPlan)
local SurfacePlan = require(script.Parent:FindFirstChild("SurfacePlan") or game.ReplicatedStorage.Shared.SurfacePlan)
local WestWingPlan = require(script.Parent:FindFirstChild("WestWingPlan") or game.ReplicatedStorage.Shared.WestWingPlan)

local WestWingDress = {}

local SMOOTH, NEON, METAL, WOOD, FABRIC, GLASS, RUBBER =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Glass, Enum.Material.Rubber

-- Every colour is a VenuePalette token (docs/venue-palette.md). Neon styles are thin tubes, strips, bezels and bulbs; the surfaces are base darks.
local STYLES = {
	navy = { Palette.Ink, SMOOTH }, -- a sign board's deep navy (the plate fills it)
	ink = { Palette.Ink, SMOOTH },
	trim = { Palette.Trim, SMOOTH },
	plum = { Palette.Plum, SMOOTH },
	violet = { Palette.Violet, SMOOTH },
	body = { Palette.Body, SMOOTH },
	pearl = { Palette.Pearl, SMOOTH },
	wallDark = { Palette.Wall, SMOOTH }, -- partitions and the atrium's upper walls: SurfaceDress lifts them to Trim in WallPanel, like every wall
	chain = { Palette.Chain, METAL },
	steel = { Palette.Steel, METAL },
	disco = { Palette.Pearl, METAL },
	rug = { Palette.Violet, FABRIC },
	velvetPlum = { Palette.Plum, FABRIC },
	velvetViolet = { Palette.Violet, FABRIC },
	velvetTrim = { Palette.Trim, FABRIC },
	foamPlum = { Palette.Plum, FABRIC }, -- acoustic foam
	foamViolet = { Palette.Violet, FABRIC },
	stageBlack = { Palette.Ink, SMOOTH }, -- the dance floor's slab (StageGloss)
	padA = { Palette.Violet, SMOOTH },
	padB = { Palette.Plum, SMOOTH },
	glass = { Palette.Pearl, GLASS },
	water = { Palette.Pearl, GLASS },
	wood = { Palette.Rosewood, WOOD },
	rubber = { Palette.Chain, RUBBER },
	neonMagenta = { Palette.Magenta, NEON },
	neonPurple = { Palette.Purple, NEON },
	neonPink = { Palette.Pink, NEON },
	neonPeach = { Palette.Peach, NEON },
	neonLime = { Palette.Lime, NEON },
	neonSun = { Palette.Sun, NEON },
	neonOrange = { Palette.Orange, NEON },
	neonPearl = { Palette.Pearl, NEON },
	neonCyan = { Palette.Cyan, NEON }, -- the Jam Rooms' and the Raceway's thin glow lines only
	stencil = { Palette.Violet, NEON }, -- the Back Hall's one dim stencil sign
}
WestWingDress.Styles = STYLES

local function soft(token: Color3): Color3 -- a light's colour: the token eased toward white so a fill does not tint the room hard
	return token:Lerp(Palette.Pearl, 0.35)
end
local LIGHT_COLORS = {
	magenta = soft(Palette.Magenta),
	pink = soft(Palette.Pink),
	purple = soft(Palette.Purple),
	cyan = soft(Palette.Cyan),
	lime = soft(Palette.Lime),
	dim = Palette.Steel,
}
WestWingDress.LightColors = LIGHT_COLORS

-- Boxes the plan replaces: zone -> landmark name -> whether the box keeps its collision (a totem the dressing stands on). The SkyClimb entries
-- stay while the tower is retired (Config.Venue.SkyClimbTower = false): the blockout's SkyTower and Beacon boxes must not show up or block the
-- rink's room in a rebuilt venue (VenueBlockout drops them with the tower's landmark in the annex phase W1).
WestWingDress.Takeover = {
	ShowLounge = { Proscenium = false },
	JamRooms = { GuitarSign = false },
	BackHall = { Crates = false },
	SkyClimb = { SkyTower = false, Beacon = false },
	Raceway = { RacewayGantry = false },
	SportsCourt = { SportsTotem = true },
	VideoAlley = { VideoTotem = true },
	RetroCorner = { RetroSign = false, CRTCluster = false },
	PartyRoom = { PartySign = false },
	Backstage = { ChampionsWall = false },
}

-- Landmark boxes that stay on purpose, as the backing of a dressed sign: another dresser builds the lit board or screen in front of them.
WestWingDress.Backing = { Arcade = { FacadeMarquee = "ArcadeDress" }, MogArena = { ArenaScreenFrame = "ArenaDress" } }

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("WestWingDress: no ArcadeKit template called " .. name .. "; that piece is skipped")
	end
end

local function hasVariant(name: string): boolean
	local ok, found = pcall(function()
		return MaterialService:FindFirstChild(name)
	end)
	return ok and found ~= nil and found:IsA("MaterialVariant")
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
	assert(style, "WestWingDress: unknown style " .. tostring(spec.style))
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
		part.Shape = Enum.PartType.Cylinder -- the axis of a cylinder is its X: stand it upright
		part.Size = Vector3.new(spec.sy, spec.sx, spec.sx)
		part.CFrame = at * CFrame.Angles(0, 0, math.rad(90))
	elseif spec.shape == "cylz" then
		part.Shape = Enum.PartType.Cylinder -- laid along Z
		part.Size = Vector3.new(spec.sz, spec.sx, spec.sx)
		part.CFrame = at * CFrame.Angles(0, math.rad(90), 0)
	else
		part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
		part.CFrame = at
	end
	inert(part)
	if spec.variant and SurfacePlan.Variants[spec.variant] and hasVariant(spec.variant) then
		part.Material = (Enum.Material :: any)[SurfacePlan.Variants[spec.variant].base]
		part.MaterialVariant = spec.variant
	end
	if spec.alpha then
		part.Transparency = spec.alpha
	end
	if spec.reflect then
		part.Reflectance = spec.reflect
	end
	if spec.collide then
		part.CanCollide = true
		part.CanQuery = true
	end
	if spec.step then
		part:SetAttribute("Step", spec.step)
	end
	part.Parent = parent
	return part
end

-- A sign plate laid on the +Z ("Back") face of a plan part (a navy board): the neon plate SignStyle.Boards names.
local function addSign(host: BasePart, spec: any): BasePart
	local board = SignStyle.Boards[spec.board]
	assert(board, "WestWingDress: unknown sign board " .. tostring(spec.board))
	local area = { host.Size.X - 2 * board.frame, host.Size.Y - 2 * board.frame }
	local gap = 0.03
	local cf = host.CFrame * CFrame.new(0, 0, host.Size.Z / 2 + gap) * CFrame.Angles(0, math.pi, 0)
	return SignPlate.make({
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
end

local function addLight(spec: any, host: BasePart): PointLight
	local l = Instance.new("PointLight")
	l.Name = spec.id
	l.Color = LIGHT_COLORS[spec.color]
	l.Brightness = spec.brightness
	l.Range = spec.range
	l.Shadows = false
	l:SetAttribute("WestWingDress", true)
	l.Parent = host
	return l
end

local function folderFor(root: Instance, name: string): Instance
	local f = root:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
	end
	return f
end

local function findIn(root: Instance, path: { string }): Instance?
	local node = root
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- Dresses the venue `root` (the VenueV2 folder) with the plan for `ctx.layout`. `lookup` finds a template by name (default:
-- ServerStorage.ArcadeKit). Returns { parts = { zone = n }, lights = { zone = n }, guis, missing = { names }, planned, plan, byName, hidden,
-- towerOn }. The Sky Climb tower, its climb and the plaza with the fountain are left out unless Config.Venue.SkyClimbTower (or the
-- context's `skyClimbTower`) is true: the atrium belongs to the bumper rink (bumper-cars P0, R-0026).
function WestWingDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local off = ctx.off
	local plan = WestWingPlan.build(ctx.layout)
	local towerOn = SkyClimbPlan.towerOn(ctx.skyClimbTower)
	if not towerOn then
		plan = SkyClimbPlan.withoutTower(plan)
	end
	local zones = {}
	for _, z in WestWingPlan.Zones do
		table.insert(zones, z)
	end
	for _, z in WestWingPlan.LandmarkZones do
		table.insert(zones, z)
	end
	local isWing = {}
	for _, z in WestWingPlan.Zones do
		isWing[z] = true
	end
	local landmarks = folderFor(root, "Landmarks")
	local models, groups, byName = {}, {}, {}
	for _, zone in zones do
		local parentFolder = if isWing[zone] then folderFor(root, zone) else landmarks
		local modelName = if isWing[zone] then zone .. "Dress" else zone .. "Landmarks"
		local old = parentFolder:FindFirstChild(modelName)
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = modelName
		m:SetAttribute("Role", "WestWingDress")
		models[zone] = m
		groups[zone] = {}
	end
	local function group(zone: string, name: string): Model
		if not groups[zone][name] then
			local m = Instance.new("Model")
			m.Name = name
			m.Parent = models[zone]
			groups[zone][name] = m
		end
		return groups[zone][name]
	end

	for _, spec in plan.parts do
		byName[spec.name] = buildPart(spec, group(spec.zone, spec.group), off)
	end
	for _, spec in plan.texts do
		local host = byName[spec.part]
		if host then
			addSign(host, spec)
		end
	end

	local missing, seen = {}, {}
	for _, m in plan.meshes do
		if find(m.template) then
			local floorPoint = Vector3.new(m.x + off, m.y, m.z)
			local shell = VenueKit.place(m.template, group(m.zone, m.group), floorPoint, CFrame.Angles(0, math.rad(m.yaw), 0), m.height, nil, find)
			if shell then
				shell.Name = m.id
				shell:SetAttribute("Template", m.template)
				if m.seats then
					SeatDress.add(shell, m, off)
				end
				local solid = WestWingPlan.Collide[m.template] and not m.hung
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CastShadow = false
						if m.tint then
							d.Color = Palette[m.tint]
						end
						if solid then
							d.CanCollide = true
							d.CanQuery = true
							if d:IsA("MeshPart") then
								d.CollisionFidelity = Enum.CollisionFidelity.Box
							end
						end
					end
				end
			end
		elseif not seen[m.template] then
			seen[m.template] = true
			table.insert(missing, m.template)
			warnOnce(m.template)
		end
	end

	local lights = {}
	for _, zone in zones do
		lights[zone] = 0
	end
	for _, spec in plan.lights do
		local host = byName[spec.host]
		if host then
			addLight(spec, host)
			lights[spec.zone] += 1
		end
	end

	-- The blockout's landmark boxes the dressing takes over: invisible, and no longer colliding unless a totem stands on the same footprint.
	local hidden = {}
	local zoneModels = root:FindFirstChild("Zones")
	for zone, names in WestWingDress.Takeover do
		for name, keepsCollision in names do
			local box = zoneModels and findIn(zoneModels, { "BO_" .. zone, "Landmark_" .. name })
			if box and box:IsA("BasePart") then
				box.Transparency = 1
				if not keepsCollision then
					box.CanCollide = false
				end
				box:SetAttribute("DressedBy", "WestWingDress")
				table.insert(hidden, name)
			end
		end
	end

	for zone, names in WestWingDress.Backing do
		for name, by in names do
			local box = zoneModels and findIn(zoneModels, { "BO_" .. zone, "Landmark_" .. name })
			if box and box:IsA("BasePart") then
				box:SetAttribute("DressedBy", by)
			end
		end
	end

	local counts, guis = {}, 0
	for _, zone in zones do
		counts[zone] = 0
	end
	for zone, model in models do
		model.Parent = if isWing[zone] then folderFor(root, zone) else landmarks
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				counts[zone] += 1
			elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
				guis += 1
			end
		end
	end
	return {
		parts = counts,
		lights = lights,
		guis = guis,
		missing = missing,
		planned = WestWingPlan.partCount(plan),
		plan = plan,
		byName = byName,
		hidden = hidden,
		towerOn = towerOn,
	}
end

return WestWingDress
