--!nonstrict
-- Dresses the staged lobby promenade, food court and board cafe (docs/arcade-redesign.md, stage VR6) from the plan in
-- Shared/LobbyPlan: terrazzo floor with a compass inlay and a welcome runner, dusk skylights, three storefront gates
-- (each its own look, a neon tube frame in its destination's colour, a lightbox sign with an icon), wayfinding blades,
-- palms and planters, benches and bins; the diner's counter with its six stools, the giant soft-serve cone, booths, tables
-- and a checker floor; the cafe's rugs, pendant lamps, dice sculpture, shelves of board-game boxes, party booths and table
-- sets. The nine board tables and the six SnackStool seats are the blockout's own and keep their names, tags, seats and
-- prompts: nothing here moves them (the stools only turn to face the counter and go invisible under their new cushions).
--
-- Meshes come from ServerStorage.ArcadeKit (generated in Studio, so they live in the place, not in git); everything else is
-- plain parts. A template that is missing is skipped and warned about once. Each zone's dressing is one Model in that
-- zone's folder (Lobby/LobbyDress, FoodCourt/FoodCourtDress, BoardCafe/BoardCafeDress), grouped by piece, so the part and
-- light counts can be read per zone. It is all decor: nothing is raycast; only a few hidden colliders, the counter's end
-- caps and the pots, booths and tables collide.

local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local SignPlate = require(script.Parent:FindFirstChild("SignPlate") or script.Parent.SignPlate)
local SignStyle = require(script.Parent:FindFirstChild("SignStyle") or game.ReplicatedStorage.Shared.SignStyle)
local LobbyPlan = require(script.Parent:FindFirstChild("LobbyPlan") or game.ReplicatedStorage.Shared.LobbyPlan)

local LobbyDress = {}

local SMOOTH, NEON, METAL, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood

local STYLES = {
	navy = { Color3.fromRGB(10, 9, 24), SMOOTH }, -- a sign's deep navy body (the plate fills it)
	teal = { Color3.fromRGB(47, 184, 172), SMOOTH }, -- Mall Teal: the lobby's painted metal
	neonAmber = { Color3.fromRGB(255, 200, 60), NEON }, -- the cafe's identity colour (VenueStyle.Sun)
	neonRed = { Color3.fromRGB(255, 72, 84), NEON }, -- the diner's (Diner Red, lit)
	neonCoral = { Color3.fromRGB(255, 112, 92), NEON }, -- the Prize Hall's
	neonMagenta = { Color3.fromRGB(255, 40, 190), NEON }, -- the Arcade's and the photo corner's
	neonTeal = { Color3.fromRGB(60, 230, 210), NEON },
	neonWhite = { Color3.fromRGB(255, 244, 226), NEON },
	wood = { Color3.fromRGB(150, 106, 72), WOOD }, -- Warm Wood
	woodDark = { Color3.fromRGB(112, 76, 50), WOOD },
	woodLight = { Color3.fromRGB(186, 136, 92), WOOD },
	dinerRed = { Color3.fromRGB(200, 50, 60), SMOOTH }, -- Diner Red vinyl
	dinerRedDark = { Color3.fromRGB(150, 34, 46), SMOOTH },
	white = { Color3.fromRGB(246, 244, 240), SMOOTH },
	chrome = { Color3.fromRGB(205, 210, 218), METAL },
	mintTile = { Color3.fromRGB(190, 226, 220), SMOOTH },
	tealTile = { Color3.fromRGB(60, 168, 160), SMOOTH },
	tealFloor = { Color3.fromRGB(38, 140, 134), SMOOTH },
	plum = { Color3.fromRGB(54, 34, 66), SMOOTH }, -- the Prize Hall's floor (PrizeHallDress.FloorColors)
	carpet = { Color3.fromRGB(30, 26, 62), SMOOTH }, -- the welcome runner and the Arcade's side of the lip
	magentaFlat = { Color3.fromRGB(214, 52, 170), SMOOTH }, -- flat paint on the floor, not neon
	terrazzo = { Color3.fromRGB(233, 226, 214), SMOOTH },
	terrazzoDark = { Color3.fromRGB(206, 194, 180), SMOOTH },
	skyLav = { Color3.fromRGB(176, 150, 222), SMOOTH }, -- the dusk skylights: lavender to peach
	skyPeach = { Color3.fromRGB(255, 184, 138), SMOOTH },
	mustard = { Color3.fromRGB(214, 160, 52), SMOOTH },
	terracotta = { Color3.fromRGB(176, 96, 66), SMOOTH },
	oat = { Color3.fromRGB(222, 204, 176), SMOOTH },
	box1 = { Color3.fromRGB(255, 174, 138), SMOOTH },
	box2 = { Color3.fromRGB(120, 214, 204), SMOOTH },
	box3 = { Color3.fromRGB(255, 232, 160), SMOOTH },
	box4 = { Color3.fromRGB(230, 150, 210), SMOOTH },
	tealBox = { Color3.fromRGB(60, 150, 150), SMOOTH },
	chain = { Color3.fromRGB(110, 90, 96), METAL },
	hidden = { Color3.new(), SMOOTH },
}
LobbyDress.Styles = STYLES

local LIGHT_COLORS = {
	amber = Color3.fromRGB(255, 200, 110),
	red = Color3.fromRGB(255, 120, 120),
	coral = Color3.fromRGB(255, 146, 120),
	warm = Color3.fromRGB(255, 236, 210), -- the lobby's neutral (about 4000 K at dusk)
	pink = Color3.fromRGB(255, 190, 200),
	magenta = Color3.fromRGB(255, 120, 210),
}
LobbyDress.LightColors = LIGHT_COLORS

-- The floors and walls of the three rooms (the blockout's grey parts are recoloured; no parts added).
LobbyDress.Floors = {
	Lobby = { Color3.fromRGB(233, 226, 214), SMOOTH }, -- Terrazzo
	BoardCafe = { Color3.fromRGB(150, 106, 72), WOOD }, -- planks
	FoodCourt = { Color3.fromRGB(238, 236, 230), SMOOTH }, -- white tile (the checker patch is parts)
}
LobbyDress.TableColors = {
	top = { Color3.fromRGB(186, 136, 92), WOOD },
	leg = { Color3.fromRGB(112, 76, 50), WOOD },
	seat1 = Color3.fromRGB(214, 160, 52),
	seat2 = Color3.fromRGB(176, 96, 66),
}
LobbyDress.Walls = {
	ShellLobby = Color3.fromRGB(222, 212, 226), -- dusk lavender plaster
	CafeFront = Color3.fromRGB(216, 190, 158), -- warm plaster
	FoodFront = Color3.fromRGB(200, 228, 224), -- mint tile
	CafeFoodWall = Color3.fromRGB(236, 228, 214), -- the wall both rooms share: a plain light plaster
	FoodLoungeWall = Color3.fromRGB(200, 228, 224),
	CafeLoungeWall = Color3.fromRGB(216, 190, 158),
	ArcadeFacade = Color3.fromRGB(26, 20, 48), -- the Arcade's Wall navy: the facade is the Arcade's face, lit by its arch
}

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("LobbyDress: no ArcadeKit template called " .. name .. "; that piece is skipped")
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
	assert(style, "LobbyDress: unknown style " .. tostring(spec.style))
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

-- A sign plate laid on the +Z ("Back") or -Z ("Front") face of a plan part (a navy board): the neon plate SignStyle.Boards names.
local function addSign(host: BasePart, spec: any): BasePart
	local board = SignStyle.Boards[spec.board]
	assert(board, "LobbyDress: unknown sign board " .. tostring(spec.board))
	local area = { host.Size.X - 2 * board.frame, host.Size.Y - 2 * board.frame }
	local gap = 0.03
	local cf
	if spec.face == "Back" then
		cf = host.CFrame * CFrame.new(0, 0, host.Size.Z / 2 + gap) * CFrame.Angles(0, math.pi, 0)
	else
		cf = host.CFrame * CFrame.new(0, 0, -(host.Size.Z / 2 + gap))
	end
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
	l:SetAttribute("LobbyDress", true)
	l.Parent = host
	return l
end

local function folderFor(root: Instance, zone: string): Instance
	local f = root:FindFirstChild(zone)
	if not f then
		f = Instance.new("Folder")
		f.Name = zone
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
-- ServerStorage.ArcadeKit). Returns { parts = { zone = n }, lights = { zone = n }, guis, missing = { names }, planned, plan }.
function LobbyDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local off = ctx.off
	local plan = LobbyPlan.build(ctx.layout)
	local models, groups, byName = {}, {}, {}
	for _, zone in LobbyPlan.Zones do
		local folder = folderFor(root, zone)
		local old = folder:FindFirstChild(zone .. "Dress")
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = zone .. "Dress"
		m:SetAttribute("Role", "LobbyDress")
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
				local solid = LobbyPlan.Collide[m.template] or {}
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CastShadow = false
						for _, prefix in solid do
							if string.sub(d.Name, 1, #prefix) == prefix then
								d.CanCollide = true
								if d:IsA("MeshPart") then
									d.CollisionFidelity = Enum.CollisionFidelity.Box
								end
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

	local lights = { Lobby = 0, FoodCourt = 0, BoardCafe = 0 }
	for _, spec in plan.lights do
		local host = byName[spec.host]
		if host then
			addLight(spec, host)
			lights[spec.zone] += 1
		end
	end

	-- The blockout's own pieces the dressing takes over.
	local zones = root:FindFirstChild("Zones")
	local function box(path: { string }): BasePart?
		local b = zones and findIn(zones, path)
		return if b and b:IsA("BasePart") then b else nil
	end
	local palm = box({ "BO_Lobby", "Landmark_PalmPlanter" })
	if palm then
		palm.Transparency, palm.CanCollide = 1, false -- the planters are the plan's
	end
	local cone = box({ "BO_FoodCourt", "Landmark_SoftServeCone" })
	if cone then
		cone.Transparency, cone.CanCollide = 1, false -- the cone's pedestal has its own collider
	end
	local dice = box({ "BO_BoardCafe", "Landmark_StackedDice" })
	if dice then
		dice.Transparency = 1 -- keeps its collision: the dice stand on the same footprint
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "SnackCounter" or string.match(d.Name, "^PartyBooth%d+$")) then
			d.Transparency = 1 -- they stay as colliders under the counter and the booths
		end
	end
	-- the six stools: the seats and their SnackStool attribute stay; they go invisible under the plan's cushions and turn to face the counter
	local foodFolder = root:FindFirstChild("FoodCourt")
	for _, st in plan.stools do
		local seat = foodFolder and foodFolder:FindFirstChild(st.name)
		if seat and seat:IsA("Seat") then
			seat.Transparency = 1
			seat.CFrame = CFrame.new(st.x + off, seat.CFrame.Position.Y, st.z) * CFrame.Angles(0, math.rad(-90), 0)
		end
		local pole = foodFolder and foodFolder:FindFirstChild(st.name .. "Pole")
		if pole and pole:IsA("BasePart") then
			pole.Transparency, pole.CanCollide = 1, false
		end
	end
	-- the nine board tables stay exactly as built (names, seats, places); only their colours join the cafe: wood tops, dark wood legs, cushions
	local cafeFolder = root:FindFirstChild("BoardCafe")
	for _, model in if cafeFolder then cafeFolder:GetChildren() else {} do
		if model:IsA("Model") and type(model:GetAttribute("GameType")) == "string" then
			for _, d in model:GetChildren() do
				if d.Name == "TableTop" and d:IsA("BasePart") then
					d.Color, d.Material = LobbyDress.TableColors.top[1], LobbyDress.TableColors.top[2]
				elseif (d.Name == "TableLeg" or d.Name == "SeatBack" or d.Name == "SeatBase") and d:IsA("BasePart") then
					d.Color, d.Material = LobbyDress.TableColors.leg[1], LobbyDress.TableColors.leg[2] -- the leg and the chairs: dark wood
				elseif d:IsA("Seat") then
					d.Color = if d.Name == "Seat1" then LobbyDress.TableColors.seat1 else LobbyDress.TableColors.seat2
				end
			end
		end
	end
	-- the spawn pad goes invisible so the compass inlay shows (the SpawnLocation is unchanged)
	local lobbyFolder = root:FindFirstChild("Lobby")
	local spawn = lobbyFolder and lobbyFolder:FindFirstChild("Spawn")
	if spawn and spawn:IsA("BasePart") then
		spawn.Transparency = 1
	end
	-- floors and walls
	for zone, look in LobbyDress.Floors do
		local model = zones and zones:FindFirstChild("BO_" .. zone)
		for _, d in if model then model:GetChildren() else {} do
			if d:IsA("BasePart") and (d.Name == "Floor" or d.Name == "FloorPiece") then
				d.Color, d.Material = look[1], look[2]
			end
		end
	end
	local shell = root:FindFirstChild("Shell")
	for _, d in if shell then shell:GetChildren() else {} do
		if d:IsA("BasePart") and (string.match(d.Name, "^Riser_PrizeHall_%d+$") or string.match(d.Name, "^Riser_DoorA_%d+$")) then
			d.Color = STYLES.plum[1] -- the hall's steps are its own floor colour (the lobby door and Door A)
		end
		local wall = string.match(d.Name, "^Wall_(%a+)_%d+$")
		if wall and LobbyDress.Walls[wall] and d:IsA("BasePart") then
			d.Color = LobbyDress.Walls[wall]
		end
	end

	local counts = { Lobby = 0, FoodCourt = 0, BoardCafe = 0 }
	local guis = 0
	for zone, model in models do
		model.Parent = folderFor(root, zone)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				counts[zone] += 1
			elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
				guis += 1
			end
		end
	end
	return { parts = counts, lights = lights, guis = guis, missing = missing, planned = LobbyPlan.partCount(plan), plan = plan, byName = byName }
end

return LobbyDress
