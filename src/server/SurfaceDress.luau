--!nonstrict
-- Gives the staged venue's big surfaces real materials (docs/mesh-replacement-plan.md, batch 1, S1 to S10, F17) from the plan
-- in Shared/SurfacePlan: every floor and ground wedge, every solid wall slab, the columns and a few stage and ramp parts get a
-- MaterialVariant from MaterialService (generated in Studio, so they live in the place, not in git) tinted by a VenuePalette
-- token, and the entrance tunnel gets its pylon and pilaster trim. A variant that is missing from MaterialService is skipped and
-- warned about once, so a venue built without them keeps its plain colours. Idempotent: running it twice changes nothing.
-- It runs last in VenueV2.build, after the lobby and Prize Hall dressing, because walls keep the colour those gave them.

local MaterialService = game:GetService("MaterialService")

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local SurfacePlan = require(script.Parent:FindFirstChild("SurfacePlan") or game.ReplicatedStorage.Shared.SurfacePlan)

local SurfaceDress = {}

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("SurfaceDress: no MaterialVariant called " .. name .. " in MaterialService; those surfaces keep their plain colour")
	end
end

-- Is there a MaterialVariant by this name?
local function defaultHas(name: string): boolean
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

-- Applies a variant and tint to a part: the base material the variant needs, the variant's name, the token's colour.
local function apply(part: BasePart, variant: string, tint: string?)
	part.Material = (Enum.Material :: any)[SurfacePlan.Variants[variant].base]
	part.MaterialVariant = variant
	if tint then
		part.Color = Palette[tint]
	end
end

local function build(spec: any, parent: Instance, off: number, has: (string) -> boolean): Part
	local style = SurfacePlan.PartStyles[spec.style]
	local part = Instance.new("Part")
	part.Name = spec.name
	if spec.shape == "cyl" then
		part.Shape = Enum.PartType.Cylinder -- the axis of a cylinder is its X: stand it upright
		part.Size = Vector3.new(spec.h, spec.d, spec.d)
		part.CFrame = CFrame.new(spec.x + off, spec.y, spec.z) * CFrame.Angles(0, 0, math.rad(90))
	else
		part.Size = Vector3.new(spec.d, spec.h, spec.d)
		part.CFrame = CFrame.new(spec.x + off, spec.y, spec.z)
	end
	part.Material = if style.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = Palette[style.tint]
	if style.variant and has(style.variant) then
		apply(part, style.variant, style.tint)
	end
	inert(part)
	part.Parent = parent
	return part
end

-- Dresses the venue `root` (the VenueV2 folder). `ctx` = { off } (the staged offset on X). `has` tells whether a variant exists
-- (default: MaterialService has a MaterialVariant by that name). Returns { applied = { [variant] = parts }, kinds = { [kind] = parts },
-- missing = { variant names }, tunnel = parts built, skipped = parts that matched but whose variant is missing }.
function SurfaceDress.dress(root: Instance, ctx: any, has: ((string) -> boolean)?): any
	local hasVariant = has or defaultHas
	local applied, kinds, missing, seenMissing = {}, {}, {}, {}
	local skipped = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("MeshPart") then
			local look = SurfacePlan.classify(d.Name, d.Parent and d.Parent.Name)
			if look then
				if hasVariant(look.variant) then
					apply(d, look.variant, look.tint or (if look.kind == "wall" then SurfacePlan.wallTint(d.Color) else nil))
					applied[look.variant] = (applied[look.variant] or 0) + 1
					kinds[look.kind] = (kinds[look.kind] or 0) + 1
				else
					skipped += 1
					if not seenMissing[look.variant] then
						seenMissing[look.variant] = true
						table.insert(missing, look.variant)
						warnOnce(look.variant)
					end
				end
			end
		end
	end

	-- Parts a variant makes redundant (the lobby's grout lines, the food court's checker squares) go once the variant is on the floor.
	local removed = 0
	local victims = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local variant = SurfacePlan.replacedBy(d.Name)
			if variant and applied[variant] then
				table.insert(victims, d)
			end
		end
	end
	for _, d in victims do
		d:Destroy()
		removed += 1
	end

	-- The entrance tunnel (F17): the grey totem box becomes a pylon, the two pilasters get a plinth, a neon band and a capital.
	local off = ctx.off
	local old = root:FindFirstChild("SurfaceDress")
	if old then
		old:Destroy()
	end
	local zones = root:FindFirstChild("Zones")
	local tunnelZone = zones and zones:FindFirstChild("BO_EntranceTunnel")
	local totemPart = tunnelZone and tunnelZone:FindFirstChild("Landmark_TunnelTotem")
	local totem
	if totemPart and totemPart:IsA("BasePart") then
		totem = {
			x = totemPart.CFrame.Position.X - off,
			z = totemPart.CFrame.Position.Z,
			y0 = totemPart.CFrame.Position.Y - totemPart.Size.Y / 2,
			h = totemPart.Size.Y,
		}
	end
	local pilasters = {}
	local columns = root:FindFirstChild("Columns")
	for _, c in if columns then columns:GetChildren() else {} do
		if c:IsA("BasePart") and string.sub(c.Name, 1, 14) == "TunnelPilaster" then
			table.insert(pilasters, {
				name = c.Name,
				x = c.CFrame.Position.X - off,
				z = c.CFrame.Position.Z,
				y0 = c.CFrame.Position.Y - c.Size.Y / 2,
				size = c.Size.X,
				h = c.Size.Y,
			})
		end
	end
	local model = Instance.new("Model")
	model.Name = "SurfaceDress"
	model:SetAttribute("Role", "SurfaceDress")
	local tunnelParts = SurfacePlan.tunnelParts(totem, pilasters)
	for _, spec in tunnelParts do
		build(spec, model, off, hasVariant)
	end
	if totemPart and totem then
		totemPart.Transparency = 1 -- the box keeps its collision; the pylon is its look
	end
	model.Parent = root
	return { applied = applied, kinds = kinds, missing = missing, skipped = skipped, tunnel = #tunnelParts, removed = removed }
end

return SurfaceDress
