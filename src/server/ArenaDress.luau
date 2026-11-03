--!nonstrict
-- Dresses the staged Mog Arena as a film set (docs/arcade-redesign.md, stage VR3) from the plan in
-- Shared/ArenaKitPlan: the stage fascia and its pilasters, the main screen's frame, the scoreboard
-- cage, two lighting trusses with spot cans, tier edge strips, rail caps, crowd backdrop panels,
-- ribbon neon and the camera dolly and crane. Meshes come from ServerStorage.ArcadeKit (generated in
-- Studio, so they live in the place, not in git); everything else is plain parts. A template that
-- is missing is skipped and warned about once, so the arena still builds without the kit.
--
-- Everything goes into one Model called "Dress" inside the arena group, grouped by piece, so the
-- arena's part and light counts (500 and 12) can be read off one place. It is all decor: nothing
-- collides and nothing is raycast, so the cutscene's camera rays and the players' walking are not
-- affected. The dresser also dims or lights the "bowl fills" for the show mode (`setShowMode`).

local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueStyle = require(script.Parent:FindFirstChild("VenueStyle") or game.ReplicatedStorage.Shared.VenueStyle)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local ArenaKitPlan = require(script.Parent:FindFirstChild("ArenaKitPlan") or game.ReplicatedStorage.Shared.ArenaKitPlan)
local CrowdPlan = require(script.Parent:FindFirstChild("CrowdPlan") or game.ReplicatedStorage.Shared.CrowdPlan)

local ArenaDress = {}

ArenaDress.BowlFillTag = "ArenaBowlFill" -- the lights the show mode dims
ArenaDress.ShowDim = 0.2 -- a bowl fill's brightness as a fraction of its own while the show mode is on

local SMOOTH, NEON, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal
local STYLES = {
	panel = { Palette.Wall, SMOOTH },
	plinth = { VenueStyle.Trim, SMOOTH },
	neonMagenta = { VenueStyle.Magenta, NEON },
	neonCyan = { VenueStyle.Cyan, NEON }, -- thin lines only (the screen frame, the stage lip): Cyan is a glow, never a surface
	chrome = { Palette.Steel, METAL },
	cable = { Palette.Chain, SMOOTH },
}
-- The fans' tints: the neon colours and two pale ones, each softened toward white so the skin and the
-- clothes of the mesh still read.
local FAN_TINTS = {
	VenueStyle.Magenta,
	Palette.Peach, -- (the crowd had a cyan tint: cyan is a glow, never a colour to wear)
	VenueStyle.Purple,
	VenueStyle.Orange,
	VenueStyle.Lime,
	VenueStyle.Sun,
	Palette.Pearl,
	Palette.Pink,
}
local SCREEN_GLASS = Palette.Ink -- the blank faces of the scoreboard and the ribbons

-- The light of each role: colour, brightness, range, cone angle.
local LIGHTS = {
	Key = { color = Palette.Pearl, brightness = 2.4, range = 80, angle = 36 },
	Fill = { color = Palette.Lilac, brightness = 1.4, range = 80, angle = 46 },
	Back = { color = Palette.Magenta, brightness = 2.0, range = 80, angle = 40 },
	BowlFill = { color = VenueStyle.Purple, brightness = 0.9, range = 48 },
	Screen = { color = VenueStyle.Cyan, brightness = 1.0, range = 26, angle = 110 },
}

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("ArenaDress: no ArcadeKit template called " .. name .. "; that piece is skipped")
	end
end

local function groupOf(name: string): string
	if string.sub(name, 1, 7) == "Fascia_" then
		return "Fascia"
	elseif string.sub(name, 1, 6) == "Frame_" or string.sub(name, 1, 11) == "Proscenium_" then
		return "ScreenFrame"
	elseif string.sub(name, 1, 5) == "Truss" then
		return "Truss"
	elseif string.sub(name, 1, 8) == "RailCap_" then
		return "RailCaps"
	elseif string.sub(name, 1, 7) == "Nosing_" then
		return "Nosing"
	elseif string.sub(name, 1, 6) == "Ribbon" then
		return "Ribbons"
	end
	return "Decor"
end

local function inert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
end

-- A box (or a rounded cap) from a plan part.
local function buildPart(spec: any, parent: Instance, off: number): Part
	local style = STYLES[spec.style]
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Color = style[1]
	part.Material = style[2]
	local pos = Vector3.new(spec.x + off, spec.y, spec.z)
	if spec.round then
		part.Shape = Enum.PartType.Cylinder -- the axis of a cylinder is its X
		part.Size = Vector3.new(spec.sz, spec.sx, spec.sx)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(spec.yaw) - math.pi / 2, 0)
	else
		part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(spec.yaw), 0)
	end
	inert(part)
	part.Parent = parent
	return part
end

-- Where a mesh goes: its front faces `aim`/`faceTo` (horizontally for faceTo), or `yaw` turns it.
local function meshFrame(m: any, off: number): CFrame
	local pos = Vector3.new(m.x + off, m.y, m.z)
	if m.aim then
		return CFrame.lookAt(pos, Vector3.new(m.aim[1] + off, m.aim[2], m.aim[3]))
	elseif m.faceTo then
		return CFrame.lookAt(pos, Vector3.new(m.faceTo[1] + off, pos.Y, m.faceTo[3]))
	end
	return CFrame.new(pos) * CFrame.Angles(0, math.rad(m.yaw or 0), 0)
end

-- A copy of an ArcadeKit template scaled to `size` (its own axes), flattened into one Model of
-- MeshParts, its front (-Z, or +Z when the template says Front = "+Z") turned to the frame's -Z.
-- Returns the model and its parts.
local function stamp(template: Model, m: any, parent: Instance, cf: CFrame): (Model, { BasePart })
	local copy = template:Clone()
	local lo, hi = VenueKit.bounds(copy)
	local size0 = hi - lo
	local centre = (lo + hi) / 2
	local scale = Vector3.new(m.size[1] / size0.X, m.size[2] / size0.Y, m.size[3] / size0.Z)
	local turn = if copy:GetAttribute("Front") == "+Z" then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	local model = Instance.new("Model")
	model.Name = m.id
	local parts = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = d.CFrame.Position - centre
			local rotation = d.CFrame.Rotation
			local skipped = false
			for _, word in m.skip or {} do
				skipped = skipped or string.find(string.lower(d.Name), word, 1, true) ~= nil
			end
			if not skipped then
				d.Size = d.Size * scale
				d.CFrame = cf * turn * CFrame.new(rel * scale) * rotation
				inert(d)
				d.Parent = model
				table.insert(parts, d)
			end
		elseif d:IsA("BaseScript") or d:IsA("Tool") then
			d:Destroy()
		end
	end
	copy:Destroy()
	model.Parent = parent
	return model, parts
end

local function lightHost(parts: { BasePart }, face: string?): BasePart
	if face == "lens" then
		for _, p in parts do
			if string.find(string.lower(p.Name), "lens", 1, true) then
				return p
			end
		end
	end
	return parts[1]
end

local function addLight(spec: any, host: BasePart, frontFace: Enum.NormalId?): Light
	local cfg = LIGHTS[spec.role]
	local light
	if spec.kind == "Spot" then
		light = Instance.new("SpotLight")
		light.Angle = cfg.angle
		light.Face = frontFace or Enum.NormalId.Front
	elseif spec.kind == "Point" then
		light = Instance.new("PointLight")
	else
		light = Instance.new("SurfaceLight")
		light.Angle = cfg.angle
		light.Face = Enum.NormalId[spec.face or "Front"]
	end
	light.Name = spec.id
	light.Color = cfg.color
	light.Brightness = cfg.brightness
	light.Range = cfg.range
	light.Shadows = false
	light:SetAttribute("ArenaDress", true)
	light:SetAttribute("Role", spec.role)
	if spec.mark then
		light:SetAttribute("Mark", spec.mark)
	end
	if spec.role == "BowlFill" then
		light:SetAttribute("ShowBrightness", cfg.brightness * ArenaDress.ShowDim)
		light:SetAttribute("LitBrightness", cfg.brightness)
	end
	light.Parent = host
	return light
end

local function findPath(root: Instance, path: string): Instance?
	local node = root
	for name in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- Show mode: while it is on, the bowl fills dim to ShowBrightness (the stage keeps its spots and the
-- screens keep theirs). The attribute `ShowMode` on the arena group is the hook; the cutscene's
-- client code can drive the lights itself from the same attributes, or call this on the server.
function ArenaDress.setShowMode(arena: Instance, on: boolean)
	arena:SetAttribute("ShowMode", on)
	for _, d in arena:GetDescendants() do
		if d:IsA("Light") and d:GetAttribute("Role") == "BowlFill" then
			d.Brightness = if on then d:GetAttribute("ShowBrightness") else d:GetAttribute("LitBrightness")
		end
	end
end

-- The crowd: one MeshPart per fan (Shared/CrowdPlan says where), in a Model called Fans in the arena
-- group, apart from the Dress model so the crowd's own budget (Config.ArenaCrowd.Budget) is counted
-- separately from the arena's. The fans are static decor: anchored, no collision, not queried, no
-- lights. client/ArenaCrowd animates them, finding the Model by the Config.ArenaCrowd.Tag tag (added at
-- the cutover from the CutoverTag attribute while the arena is staged). Returns the number of fans.
function ArenaDress.dressCrowd(arena: Model, ctx: any, lookup: ((string) -> Model?)?): (number, { string })
	local find = lookup or VenueKit.template
	local cfg = Config.ArenaCrowd
	local old = arena:FindFirstChild("Fans")
	if old then
		old:Destroy()
	end
	local templates, missing = {}, {}
	for i, name in cfg.Templates do
		templates[i] = find(name)
		if not templates[i] then
			table.insert(missing, name)
			warnOnce(name)
		end
	end
	local fallback = templates[1] or templates[2]
	local fans = Instance.new("Model")
	fans.Name = "Fans"
	fans:SetAttribute("Role", "ArenaCrowd")
	local count = 0
	if fallback then
		for _, m in CrowdPlan.build(ctx.layout, cfg).members do
			local template = templates[m.variant] or fallback
			local copy = template:Clone()
			local part
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					part = part or d
				end
			end
			if part then
				local height = cfg.Height * m.scale
				part.Size = part.Size * (height / part.Size.Y)
				part.CFrame = CFrame.new(m.x + ctx.off, m.y + height / 2, m.z) * CFrame.Angles(0, math.rad(m.yaw), 0)
				part.Name = m.id
				-- MeshPart.Color does not tint a textured mesh; a SurfaceAppearance over the same texture does.
				local tint = FAN_TINTS[m.tint]:Lerp(Palette.Pearl, 0.3)
				part.Color = tint
				if part:IsA("MeshPart") and part.TextureID ~= "" then
					local look = Instance.new("SurfaceAppearance")
					look.ColorMap = part.TextureID
					pcall(function()
						look.Color = tint
					end)
					look.Parent = part
				end
				part:SetAttribute("Phase", m.phase)
				part:SetAttribute("Wave", m.wave)
				part:SetAttribute("Tier", m.tier)
				inert(part)
				part.Parent = fans
				count += 1
			end
			copy:Destroy()
		end
	end
	if ctx.staged then
		fans:SetAttribute("CutoverTag", cfg.Tag) -- VenueV2.tagLandmarks adds the tag at the cutover
	else
		CollectionService:AddTag(fans, cfg.Tag)
	end
	fans.Parent = arena
	return count, missing
end

-- Dresses `arena` (the MogArena group) with the plan for `ctx.layout`. `shell` is the venue's Shell folder,
-- where the rim and mouth walls are. `lookup` finds a template by name (default: ServerStorage.ArcadeKit).
-- Returns { parts, lights, missing = { names } }.
function ArenaDress.dress(arena: Model, shell: Instance?, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local off = ctx.off
	local plan = ArenaKitPlan.build(ctx.layout)
	local old = arena:FindFirstChild("Dress")
	if old then
		old:Destroy()
	end
	for _, d in arena:GetDescendants() do
		if d:IsA("Light") and d:GetAttribute("ArenaDress") then
			d:Destroy() -- the screen lights sit on blockout parts, outside the Dress model
		end
	end
	local dress = Instance.new("Model")
	dress.Name = "Dress"
	dress:SetAttribute("Role", "ArenaDress")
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

	local missing, seen = {}, {}
	local hosts = {} -- mesh id -> { parts, template }
	for _, m in plan.meshes do
		local template = find(m.template)
		if template then
			local model, parts = stamp(template, m, group(m.group), meshFrame(m, off))
			hosts[m.id] = { parts = parts, front = template:GetAttribute("Front") }
			model:SetAttribute("Template", m.template)
		elseif not seen[m.template] then
			seen[m.template] = true
			table.insert(missing, m.template)
			warnOnce(m.template)
		end
	end
	for _, spec in plan.parts do
		buildPart(spec, group(groupOf(spec.name)), off)
	end

	-- Lights: on a can's lens, a truss end, or a screen face.
	local lights = {}
	for _, spec in plan.lights do
		local host, frontFace
		if spec.host then
			local entry = hosts[spec.host]
			if entry then
				host = lightHost(entry.parts, spec.face)
				frontFace = if entry.front == "+Z" then Enum.NormalId.Back else Enum.NormalId.Front
			end
		elseif spec.hostPath then
			host = findPath(arena, spec.hostPath)
		end
		if host and host:IsA("BasePart") then
			local light = addLight(spec, host, frontFace)
			table.insert(lights, light)
			if spec.role == "BowlFill" then
				if ctx.staged then
					light:SetAttribute("CutoverTag", ArenaDress.BowlFillTag) -- VenueV2.tagLandmarks adds it at the cutover
				else
					CollectionService:AddTag(light, ArenaDress.BowlFillTag)
				end
			end
		end
	end

	-- The blank faces: the scoreboard's and the ribbons' stand-ins become dark glass.
	local mirrors = arena:FindFirstChild("ScreenMirrors")
	for _, mirror in if mirrors then mirrors:GetChildren() else {} do
		if mirror:IsA("BasePart") then
			mirror.Color = SCREEN_GLASS
			mirror.Material = SMOOTH
			-- client/ScreenMirrors puts the big screen's text on it (VR8); the tag waits for the cutover like the crowd's
			if ctx.staged then
				mirror:SetAttribute("CutoverTag", Config.ScreenMirrors.Tag)
			else
				CollectionService:AddTag(mirror, Config.ScreenMirrors.Tag)
			end
		end
	end

	-- The mouth's side walls are replaced by rail modules (the wall stays for collision, unseen).
	if shell and hosts["MouthWall1_Module1"] ~= nil then
		for _, name in plan.mouthWalls or {} do
			for _, d in shell:GetChildren() do
				if d:IsA("BasePart") and string.find(d.Name, "Wall_" .. name .. "_", 1, true) == 1 then
					d.Transparency = 1
				end
			end
		end
	end

	dress.Parent = arena
	arena:SetAttribute("ShowMode", false)
	local count = 0
	for _, d in dress:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	local fanCount, fanMissing = ArenaDress.dressCrowd(arena, ctx, find)
	for _, name in fanMissing do
		table.insert(missing, name)
	end
	return { parts = count, lights = #lights, missing = missing, planned = ArenaKitPlan.partCount(plan), fans = fanCount }
end

return ArenaDress
