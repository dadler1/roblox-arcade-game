--!nonstrict
-- Makes the venue's glass read as glass (Daniel, 2026-11-03: panes were so clear that players could not tell glass from an open
-- doorway and walked into them). Every glass pane gets a thin lit edge along its top (a cyan tube: glass edges are the one place the
-- palette's glow colour may line a surface); a tall pane (a storefront, the party room's glass, the jam room windows) also gets a
-- frosted band at chest height, the safety-sticker band real shopfronts wear, and chrome mullions at its ends and every few studs.
-- The panes themselves turn to a frosted tint on the Glass material at the half transparency of Config.Venue.Glass, so they are
-- still see-through but no longer vanish in a dark room. Doorways are the opposite: open, framed in neon and signed (DoorwayDress).
--
-- It works on whatever is built (a part named like a pane, or marked with the Glass attribute), so the same code dresses a fresh build
-- and the saved venue (scripts/studio/doors-glass.luau). All of it is decor: no collision, nothing queried, no lights. The trim goes in
-- Venue/GlassTrim; `dress` replaces an earlier folder and re-tints without stacking.

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local Config = require(script.Parent:FindFirstChild("Config") or game.ReplicatedStorage.Shared.Config)

local GlassDress = {}

GlassDress.FolderName = "GlassTrim"
GlassDress.Budget = { parts = 150 } -- the trim of every pane in the venue
-- Names that are panes (a build marks its own with the Glass attribute; the saved venue is found by these).
GlassDress.Patterns = { "^Wall_PartyGlass", "^Wall_PrizeStorefront", "^Wall_RimRail", "^Wall_BalconyRail", "^JamGlass" }

local NEON, SMOOTH, METAL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal

function GlassDress.isPane(part: Instance): boolean
	if not part:IsA("BasePart") or part.Transparency <= 0 or part.Transparency >= 1 then
		return false
	end
	if part:GetAttribute("Glass") == true then
		return true
	end
	for _, pattern in GlassDress.Patterns do
		if string.find(part.Name, pattern) then
			return true
		end
	end
	return false
end

-- Where the mullions of a pane `len` long stand (distances from its middle): both ends and an even spacing of at most `spacing`.
function GlassDress.mullionOffsets(len: number, spacing: number): { number }
	local n = math.max(1, math.ceil(len / spacing))
	local out = {}
	for i = 0, n do
		table.insert(out, -len / 2 + len * i / n)
	end
	return out
end

local function decor(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material
	p.Color = color
	p.Transparency = transparency or 0
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- Re-tints every pane under `root` and adds the trim. Returns { panes, tall, parts }.
function GlassDress.dress(root: Instance): any
	local cfg = Config.Venue.Glass
	local old = root:FindFirstChild(GlassDress.FolderName)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = GlassDress.FolderName
	local tint = Palette[cfg.Tint]
	local material = Enum.Material[cfg.Material]
	local counts = { panes = 0, tall = 0, parts = 0 }
	local posts = {} -- mullion places already used (x, z, y), so two panes meeting at a corner share one

	local panes = {}
	for _, d in root:GetDescendants() do
		if GlassDress.isPane(d) and not d:IsDescendantOf(folder) then
			table.insert(panes, d)
		end
	end
	for _, pane in panes do
		local size = pane.Size
		local alongZ = size.Z >= size.X
		local len = if alongZ then size.Z else size.X
		local thin = if alongZ then size.X else size.Z
		local tall = size.Y >= cfg.TallFrom
		pane.Color = tint
		pane.Material = material
		pane.MaterialVariant = "" -- SurfaceDress gave the wall a variant of its base material; a glass pane has none
		pane.Transparency = if tall then cfg.Transparency else cfg.RailTransparency
		pane:SetAttribute("Glass", true)
		counts.panes += 1

		-- the horizontal axes of a trim piece: `across` the pane's thickness (a little wider), `along` its length
		local function box(across: number, height: number, along: number): Vector3
			return if alongZ then Vector3.new(across, height, along) else Vector3.new(along, height, across)
		end
		local function at(along: number, y: number): CFrame
			return pane.CFrame * CFrame.new(if alongZ then Vector3.new(0, y, along) else Vector3.new(along, y, 0))
		end

		decor(folder, "Edge", box(thin + 0.3, cfg.EdgeThickness, len), at(0, size.Y / 2 - cfg.EdgeThickness / 2), Palette.Cyan, NEON)
		counts.parts += 1
		if tall then
			counts.tall += 1
			local bandY = -size.Y / 2 + cfg.BandAt + cfg.BandHeight / 2
			decor(folder, "Band", box(thin + 0.08, cfg.BandHeight, len), at(0, bandY), Palette.Pearl, SMOOTH, cfg.BandTransparency)
			counts.parts += 1
			for _, along in GlassDress.mullionOffsets(len, cfg.MullionSpacing) do
				local cf = at(along, 0)
				local key = ("%d,%d,%d"):format(math.floor(cf.X * 2 + 0.5), math.floor(cf.Z * 2 + 0.5), math.floor(cf.Y + 0.5))
				if not posts[key] then
					posts[key] = true
					decor(folder, "Mullion", box(thin + 0.3, size.Y, cfg.MullionWidth), cf, Palette.Steel, METAL)
					counts.parts += 1
				end
			end
		end
	end
	folder.Parent = root
	return counts
end

return GlassDress
