--!nonstrict
-- Dresses the staged Arcade floor (docs/arcade-redesign.md, stage VR4) from the plan in
-- Shared/ArcadeDressPlan: the facade arch and sign band, one hanging wayfinding blade per section, the
-- loop's floor LEDs, the gold chevrons to the Prize Hall, Memphis neon shapes under the ceilings, benches
-- and bins and the giant joystick. The cabinet shells, the hoop machines and the air hockey tables are
-- VenueKit's (Config.Venue.DressStations); this module is everything else on the floor.
--
-- Meshes come from ServerStorage.ArcadeKit (generated in Studio, so they live in the place, not in git);
-- everything else is plain parts. A template that is missing is skipped and warned about once, so the
-- Arcade still builds without the kit. Everything goes into one Model called "ArcadeDress" in the
-- venue's Arcade folder, grouped by piece, so the part and light counts can be read off one place. It
-- is all decor: nothing collides and nothing is raycast, except the joystick's two invisible colliders
-- (the blockout's joystick landmark keeps its own collider; its box goes invisible).

local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueStyle = require(script.Parent:FindFirstChild("VenueStyle") or game.ReplicatedStorage.Shared.VenueStyle)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local ArcadeUpgrade = require(script.Parent:FindFirstChild("ArcadeUpgrade") or script.Parent.ArcadeUpgrade)
local ArcadeDressPlan = require(script.Parent:FindFirstChild("ArcadeDressPlan") or game.ReplicatedStorage.Shared.ArcadeDressPlan)
local ArcadeSignPlan = require(script.Parent:FindFirstChild("ArcadeSignPlan") or game.ReplicatedStorage.Shared.ArcadeSignPlan)

local ArcadeDress = {}

local SMOOTH, NEON, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal

-- The accent colours (VenueStyle's identity colours).
local ACCENTS = {
	lime = VenueStyle.Lime,
	sun = VenueStyle.Sun,
	purple = VenueStyle.Purple,
	orange = VenueStyle.Orange,
	cyan = VenueStyle.Cyan, -- the Raceway sign's glow: a thin line, never a surface
	magenta = VenueStyle.Magenta,
	peach = Palette.Peach, -- the warm tint of the primary pair
	coral = Palette.Coral,
	red = Palette.Coral, -- the Sports Court (it was red: coral is the palette's warm neon)
}
ArcadeDress.Accents = ACCENTS

local STYLES = {
	panel = { Palette.Ink, SMOOTH },
	chain = { Palette.Chain, METAL },
	gold = { VenueStyle.Gold, NEON },
	hidden = { Color3.new(), SMOOTH },
	plate = { Palette.Ink, SMOOTH }, -- the dark text plate of a sign
	neonWhite = { Palette.Pearl, NEON },
	-- The pockets' round rugs (Shared/ArcadeFloorPlan): a dark tint of the room's own palette, never a neon surface.
	rugTrim = { Palette.Trim, SMOOTH },
	rugViolet = { Palette.Violet, SMOOTH },
	rugPlum = { Palette.Plum, SMOOTH },
}
for name, color in ACCENTS do
	STYLES["neon" .. string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)] = { color, NEON }
end

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("ArcadeDress: no ArcadeKit template called " .. name .. "; that piece is skipped")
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

-- A box (or an upright cylinder, for `round`) from a plan part.
local function buildPart(spec: any, parent: Instance, off: number): BasePart
	local style = STYLES[spec.style]
	assert(style, "ArcadeDress: unknown style " .. tostring(spec.style))
	local part = if spec.seat then Instance.new("Seat") else Instance.new("Part")
	part.Name = spec.name
	part.Color = style[1]
	part.Material = style[2]
	local pos = Vector3.new(spec.x + off, spec.y, spec.z)
	if spec.round == "z" then
		part.Shape = Enum.PartType.Cylinder -- a disc facing along the part's own depth: the axis (X) turned to Z
		part.Size = Vector3.new(spec.sz, spec.sy, spec.sx)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(spec.yaw) + math.rad(90), 0)
	elseif spec.round then
		part.Shape = Enum.PartType.Cylinder -- the axis of a cylinder is its X: turn it upright
		part.Size = Vector3.new(spec.sy, spec.sx, spec.sz)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(spec.yaw), math.rad(90))
	else
		part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(spec.yaw), 0) * CFrame.Angles(0, 0, math.rad(spec.roll or 0))
	end
	inert(part)
	if spec.style == "hidden" then
		part.Transparency = 1
	end
	if spec.collide then
		part.CanCollide = true
	end
	if spec.seat then
		-- A real seat (Shared/ArcadeFloorPlan, sized by Shared/SeatPlan): invisible, inside the couch, bench or pouf it belongs to. Like
		-- server/SeatDress's seats it never sits you on touch (that would sit everyone who walks past); a "Sit" prompt seats whoever triggers it,
		-- and SeatDress.start wires every seat tagged "CouchSeat" at run time (it also hides the prompt while a guest NPC sits there).
		part.CanTouch = false
		part:SetAttribute("DecorSeat", true)
		part:SetAttribute("CouchSeat", true)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SitPrompt"
		prompt.ActionText = "Sit"
		prompt.ObjectText = spec.label or "Seat"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		CollectionService:AddTag(part, "CouchSeat")
	end
	if spec.bulb then
		part:SetAttribute("BulbIdx", spec.bulb) -- the client's chaser lights every third bulb and steps along
	end
	part.Parent = parent
	return part
end

-- A flat triangle `thick` deep along its normal from two WedgeParts (the construction VenueV2 uses for floors), its
-- corners in world coordinates (x before the staged offset). Returns the two parts.
local function buildTriangle(spec: any, parent: Instance, off: number): { Part }
	local function point(p: any): Vector3
		return Vector3.new(p[1] + off, p[2], p[3])
	end
	local a, b, c = point(spec.a), point(spec.b), point(spec.c)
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
	local style = STYLES[spec.style]
	local made = {}
	local function wedge(size: Vector3, cf: CFrame)
		local w = Instance.new("WedgePart")
		w.Name = spec.name
		w.Color = style[1]
		w.Material = style[2]
		w.Size = size
		w.CFrame = cf
		inert(w)
		w.Parent = parent
		table.insert(made, w)
	end
	wedge(Vector3.new(spec.thick, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(Vector3.new(spec.thick, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
	return made
end

-- A label on one face of a part, in the arcade font on dark glass: a dark shadow offset under the letters and a
-- glow stroke in the sign's colour round them, so the name reads as neon tube lettering.
local function addText(host: BasePart, spec: any)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ArcadeSign"
	gui.Face = Enum.NormalId[spec.face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.min(40, 700 / math.max(host.Size.X, host.Size.Y))
	gui.LightInfluence = 0
	gui.Parent = host
	-- The letters fill this much of the plate's height (Shared/ArcadeSignPlan.TextFill; the facade says its own).
	local margin = (1 - (spec.fill or ArcadeSignPlan.TextFill)) / 2
	local function label(name: string, color: Color3, offset: number, zIndex: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Position = UDim2.fromScale(offset, offset * 2)
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = STYLES.plate[1]
		l.BackgroundTransparency = if zIndex == 1 then 0 else 1
		l.Text = spec.text
		l.TextScaled = true
		l.Font = Enum.Font.Arcade
		l.TextColor3 = color
		l.ZIndex = zIndex
		l.Parent = gui
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(margin, 0)
		pad.PaddingBottom = UDim.new(margin, 0)
		pad.PaddingLeft = UDim.new(0.04, 0)
		pad.PaddingRight = UDim.new(0.04, 0)
		pad.Parent = l
		return l
	end
	local shadow = label("Shadow", Palette.Ink, 0.008, 1)
	shadow.TextTransparency = 0.25
	local main = label("Text", ACCENTS[spec.accent], 0, 2)
	local stroke = Instance.new("UIStroke")
	stroke.Color = ACCENTS[spec.accent]
	stroke.Thickness = 1.5
	stroke.Transparency = 0.55
	stroke.Parent = main
end

local function addLight(spec: any, host: BasePart): PointLight
	local light = Instance.new("PointLight")
	light.Name = spec.id
	light.Color = ACCENTS[spec.color]
	light.Brightness = spec.brightness
	light.Range = spec.range
	light.Shadows = false
	light:SetAttribute("ArcadeDress", true)
	light:SetAttribute("Role", spec.role)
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

-- Stamps the plan's meshes into `group(name)` models. A mesh with `collide` keeps a collision box (CanQuery stays off, so the
-- regulars' leg checks and the camera ignore it). Returns the names of the templates that were missing.
local function placeMeshes(meshes: { any }, group: (string) -> Model, off: number, find: (string) -> Model?): { string }
	local missing, seen = {}, {}
	for _, m in meshes do
		if find(m.template) then
			local floorPoint = Vector3.new(m.x + off, m.y, m.z)
			local shell = VenueKit.place(m.template, group(m.group), floorPoint, CFrame.Angles(0, math.rad(m.yaw), 0), m.height, nil, find)
			if shell then
				shell.Name = m.id
				shell:SetAttribute("Template", m.template)
				for _, d in shell:GetDescendants() do
					if d:IsA("BasePart") then
						d.CastShadow = false
						if m.collide then
							d.CanCollide = true
							if d:IsA("MeshPart") then
								d.CollisionFidelity = Enum.CollisionFidelity.Box
							end
						end
					end
				end
				if m.id == "Joystick" then
					-- The light of the joystick sits on its collider; nothing else needs the mesh parts.
					shell:SetAttribute("Landmark", "Joystick")
				end
			end
		elseif not seen[m.template] then
			seen[m.template] = true
			table.insert(missing, m.template)
			warnOnce(m.template)
		end
	end
	return missing
end

-- Dresses the venue `root` (the VenueV2 folder) with the plan for `ctx.layout`. `lookup` finds a template by
-- name (default: ServerStorage.ArcadeKit). Returns { parts, lights, missing = { names }, planned, plan }.
function ArcadeDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local off = ctx.off
	local plan = ArcadeDressPlan.build(ctx.layout, ArcadeUpgrade.ledDashes, Config.ArcadeSigns.Disabled)
	local arcade = root:FindFirstChild("Arcade") or root
	local old = arcade:FindFirstChild("ArcadeDress")
	if old then
		old:Destroy()
	end
	local dress = Instance.new("Model")
	dress.Name = "ArcadeDress"
	dress:SetAttribute("Role", "ArcadeDress")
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
		if spec.tri then
			byName[spec.name] = buildTriangle(spec, group(spec.group), off)[1]
		else
			byName[spec.name] = buildPart(spec, group(spec.group), off)
		end
	end
	-- Every sign is a Model of its own (Blade_<name>) tagged for the client, which chases the bulbs of those in range
	-- (client/ArcadeSigns). While the venue is staged the tag waits in a CutoverTag attribute, like the arena's crowd.
	for name, m in groups do
		if string.sub(name, 1, 6) == "Blade_" then
			m:SetAttribute("ArcadeSign", true)
			if ctx.staged then
				m:SetAttribute("CutoverTag", Config.ArcadeSigns.Tag)
			else
				CollectionService:AddTag(m, Config.ArcadeSigns.Tag)
			end
		end
	end
	-- The Memphis shapes drift on the client (client/CeilingDrift); the tag waits for the cutover like the signs'.
	if groups.Memphis then
		if ctx.staged then
			groups.Memphis:SetAttribute("CutoverTag", Config.CeilingDrift.Tag)
		else
			CollectionService:AddTag(groups.Memphis, Config.CeilingDrift.Tag)
		end
	end
	for _, spec in plan.texts do
		local host = byName[spec.part]
		if host then
			addText(host, spec)
		end
	end

	local missing = placeMeshes(plan.meshes, group, off, find)

	local lights = 0
	for _, spec in plan.lights do
		local host = byName[spec.host]
		if host then
			addLight(spec, host)
			lights += 1
		end
	end

	-- The blockout's own boxes that the dressing takes over: the facade's sign band becomes dark glass behind
	-- the lit board, and the joystick's tall box (which keeps its collision) goes invisible.
	local zones = root:FindFirstChild("Zones")
	local band = zones and findIn(zones, { "BO_Arcade", "Landmark_FacadeMarquee" })
	if band and band:IsA("BasePart") then
		band.Color = STYLES.panel[1]
		band.Material = SMOOTH
	end
	local stick = zones and findIn(zones, { "BO_EntrancePlaza", "Landmark_Joystick" })
	if stick and stick:IsA("BasePart") and groups.Joystick and groups.Joystick:FindFirstChild("Joystick") then
		stick.Transparency = 1
	end

	dress.Parent = arcade
	local count = 0
	for _, d in dress:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	return { parts = count, lights = lights, missing = missing, planned = ArcadeDressPlan.partCount(plan), plan = plan }
end

-- The groups the floor pass owns besides the Floor_* pockets: the loop's LED dashes (fewer, longer) and the gold chevrons (one bar of each
-- pair 0.04 higher, so they do not z-fight).
local FLOOR_GROUPS = { Led = true, Gold = true }
local function isFloorGroup(name: string): boolean
	return string.sub(name, 1, 6) == "Floor_" or FLOOR_GROUPS[name] == true
end

-- Rebuilds only the floor pass's groups (Shared/ArcadeFloorPlan's pockets: rugs, lounges, snack stops, the party hub; the LED dashes;
-- the gold chevrons) inside the existing ArcadeDress model of `root`, leaving every other piece alone: the Studio script that applies
-- the floor pass to the saved venue (scripts/studio/arcade-floor.luau) calls it, so the saved place matches what a rebuild makes.
-- Returns { parts, meshes, built, missing, pockets, unplaced } (`built` counts every BasePart made, mesh parts included).
function ArcadeDress.dressFloor(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local plan = ArcadeDressPlan.build(ctx.layout, ArcadeUpgrade.ledDashes, Config.ArcadeSigns.Disabled)
	local arcade = root:FindFirstChild("Arcade") or root
	local dress = arcade:FindFirstChild("ArcadeDress")
	assert(dress, "ArcadeDress.dressFloor: no ArcadeDress model in " .. root:GetFullName())
	for _, child in dress:GetChildren() do
		if isFloorGroup(child.Name) then
			child:Destroy()
		end
	end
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
	local parts = 0
	for _, spec in plan.parts do
		if isFloorGroup(spec.group) then
			if spec.tri then
				buildTriangle(spec, group(spec.group), ctx.off)
				parts += 2
			else
				buildPart(spec, group(spec.group), ctx.off)
				parts += 1
			end
		end
	end
	local meshes = {}
	for _, m in plan.meshes do
		if isFloorGroup(m.group) then
			table.insert(meshes, m)
		end
	end
	local missing = placeMeshes(meshes, group, ctx.off, find)
	local built = 0
	for _, g in groups do
		for _, d in g:GetDescendants() do
			if d:IsA("BasePart") then
				built += 1
			end
		end
	end
	local planned = parts
	for _, m in meshes do
		planned += ArcadeDressPlan.MeshParts[m.template] or 1
	end
	return { parts = parts, meshes = #meshes, built = built, planned = planned, missing = missing, pockets = plan.pockets, unplaced = plan.unplaced }
end

return ArcadeDress
