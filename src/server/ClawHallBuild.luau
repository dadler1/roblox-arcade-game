--!nonstrict
-- Builds the prize claws of the Prize Hall from Shared/ClawHallPlan (R-0074, slice C): the six claw cabinets in the Reserved_Claw
-- slots and the hero claw on the dais, and moves a saved venue from the prize wheel to them. Everything is plain parts: no mesh, no asset.
--
-- `ensure(venue)` is the Venue.ensure step. It is idempotent: it returns how many changes it made, so a second boot returns 0. It
--   * removes the wheel's disc, pointer, back plate, back ring, posts and the six claw benches,
--   * builds the hero claw on the dais (tag VenueWheel stays on the PrizeCorner model, count 1) and a cabinet in each claw slot,
--   * gives every claw the prompt "Play / Prize Claws" and rewrites the sign and plinth words.
-- The cabinets carry the Config.Venue.ClawTag tag and a ClawTier attribute (a Config.Wheels id); the client opens the list from them.
-- A staged venue (`staged`) keeps the tag in a CutoverTag attribute, like the wheel, until the cutover.

local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Palette = require(game.ReplicatedStorage.Shared.VenuePalette)
local ClawHallPlan = require(game.ReplicatedStorage.Shared.ClawHallPlan)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)

local ClawHallBuild = {}

local MATERIALS = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
	Metal = Enum.Material.Metal,
	Glass = Enum.Material.Glass,
}
local OLD_WORDS = { ["PRIZE WHEELS"] = ClawHallPlan.Words.sign, ["ODDS SHOWN BEFORE EVERY SPIN"] = ClawHallPlan.Words.plinth }
local WHEEL_PARTS = { "Wheel_BackPlate", "Wheel_BackRing", "Wheel_Post1", "Wheel_Post2", "Wheel_PostCap1", "Wheel_PostCap2" }
local DAIS_TOP = 0.66 -- the dais's top over the floor (PrizeHallPlan: the dais is 0.6 thick on a 0.06 rug)

-- Builds the parts of one piece into a new model at `cf` (the piece's floor point and facing). Returns the model.
local function buildPiece(parent: Instance, name: string, parts: { any }, cf: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	for _, spec in parts do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.CanCollide = spec.collide == true
		part.Massless = true
		part.Color = Palette[spec.color]
		part.Material = MATERIALS[spec.material]
		part.Transparency = spec.transparency or 0
		if spec.shape == "ball" then
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.new(spec.sx, spec.sx, spec.sx)
		else
			part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
		end
		part.CFrame = cf * CFrame.new(spec.x, spec.y, spec.z) * CFrame.Angles(math.rad(spec.pitch or 0), 0, 0)
		if spec.flash then
			part:SetAttribute("ClawFlash", true)
		end
		if spec.moving then
			part:SetAttribute("ClawMoving", spec.moving)
		end
		if spec.role then
			part:SetAttribute("ClawRole", spec.role)
		end
		part.Parent = model
	end
	model.PrimaryPart = model:FindFirstChild("Base")
	model.Parent = parent
	return model
end

local function addPrompt(host: BasePart, name: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = ClawHallPlan.Words.action
	prompt.ObjectText = ClawHallPlan.Words.object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.VenueClaw.PromptReach
	prompt.RequiresLineOfSight = false
	prompt.Parent = host
end

-- Tags a cabinet for the client now, or at the cutover when the venue is staged.
local function tagCabinet(model: Model, staged: boolean?)
	if staged then
		model:SetAttribute("CutoverTag", Config.Venue.ClawTag)
	else
		CollectionService:AddTag(model, Config.Venue.ClawTag)
	end
end

-- One claw cabinet at `floor` (the top of its slot's plate) facing `yaw` degrees (0 faces +Z). `n` is the slot number.
function ClawHallBuild.buildCabinet(parent: Instance, n: number, floor: Vector3, yaw: number, staged: boolean?): Model
	local tier = ClawHallPlan.tierOfSlot(n)
	local model = buildPiece(parent, "ClawCabinet_" .. n, ClawHallPlan.cabinetParts(tier), CFrame.new(floor) * CFrame.Angles(0, math.rad(yaw), 0))
	model:SetAttribute(ClawHallPlan.TagAttribute, tier)
	model:SetAttribute("Slot", n)
	local promptPart = model:FindFirstChild("PromptPart")
	if promptPart then
		addPrompt(promptPart, "ClawPrompt")
	end
	tagCabinet(model, staged)
	return model
end

-- The hero claw in the PrizeCorner model, on the dais at `floor` (the dais's top), facing the entrance. The corner keeps what the client and the
-- rehearsal look for: the VenueWheel tag, the WheelPromptPart with its WheelPrompt, a Glow light and (the plan's) Sign.
function ClawHallBuild.buildHero(corner: Model, floor: Vector3, promptAt: Vector3)
	if not corner:FindFirstChild("HeroClaw") then
		buildPiece(corner, "HeroClaw", ClawHallPlan.heroParts(), CFrame.new(floor))
	end
	if not corner:FindFirstChild("Glow") then
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Size = Vector3.new(0.2, 0.2, 0.2)
		glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch = true, false, false, false
		glow.Transparency = 1
		glow.CFrame = CFrame.new(floor + Vector3.new(0, ClawHallPlan.HeroSize.h * 0.6, ClawHallPlan.HeroSize.d / 2 + 3))
		local light = Instance.new("PointLight")
		light.Color = Palette.Peach:Lerp(Palette.Pearl, 0.35)
		light.Range = 28
		light.Brightness = 1.3
		light.Shadows = false
		light.Parent = glow
		glow.Parent = corner
	end
	local spot = corner:FindFirstChild("WheelPromptPart")
	if not spot then
		spot = Instance.new("Part")
		spot.Name = "WheelPromptPart"
		spot.Size = Vector3.new(4, 1, 4)
		spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
		spot.Transparency = 1
		spot.CFrame = CFrame.new(promptAt)
		spot.Parent = corner
	end
	local prompt = spot:FindFirstChild("WheelPrompt")
	if not prompt then
		addPrompt(spot, "WheelPrompt")
	end
end

-- Sets the words of every claw prompt under `root`; returns how many it changed.
local function wordPrompts(root: Instance): number
	local changed = 0
	for _, d in root:GetDescendants() do
		if d:IsA("ProximityPrompt") and (d.Name == "WheelPrompt" or d.Name == "ClawPrompt") then
			if d.ActionText ~= ClawHallPlan.Words.action or d.ObjectText ~= ClawHallPlan.Words.object then
				d.ActionText = ClawHallPlan.Words.action
				d.ObjectText = ClawHallPlan.Words.object
				changed += 1
			end
		end
	end
	return changed
end

-- Rewrites the old wheel words on every sign label under `root`; returns how many labels it changed.
local function wordSigns(root: Instance): number
	local changed = 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") and OLD_WORDS[d.Text] then
			d.Text = OLD_WORDS[d.Text]
			changed += 1
		end
	end
	return changed
end

-- Moves a saved redesign venue from the prize wheel to the prize claws. Returns how many changes it made (0 when nothing was left to do).
function ClawHallBuild.ensure(venue: Instance): number
	local arcade = venue:FindFirstChild("Arcade")
	local hall = arcade and arcade:FindFirstChild("PrizeHall")
	local corner = hall and hall:FindFirstChild("PrizeCorner")
	if not (arcade and hall and corner) then
		return 0
	end
	local layout = VenueLayout.get(Config.Venue.Layout)
	local changes = 0
	local function remove(inst: Instance?)
		if inst then
			inst:Destroy()
			changes += 1
		end
	end

	-- 1. The wheel's disc and pointer, its back plate, back ring and posts, and the six claw benches.
	remove(corner:FindFirstChild("Wheel"))
	remove(corner:FindFirstChild("Pointer"))
	local dress = arcade:FindFirstChild("PrizeHallDress")
	local wheelGroup = dress and dress:FindFirstChild("Wheel")
	for _, name in WHEEL_PARTS do
		remove(wheelGroup and wheelGroup:FindFirstChild(name))
	end
	remove(dress and dress:FindFirstChild("SlotBenches"))

	-- 2. The hero claw on the dais.
	local wheel = layout.landmarks.PrizeWheels
	local fy = VenueLayout.floorY(layout, "PrizeHall")
	if not corner:FindFirstChild("HeroClaw") then
		local floor = Vector3.new(wheel.x, fy + DAIS_TOP, wheel.z)
		ClawHallBuild.buildHero(corner, floor, Vector3.new(wheel.x, fy + 2, wheel.z + 9.5))
		changes += 1
	end

	-- 3. A cabinet in each claw slot.
	for _, slot in layout.reserved or {} do
		if slot.gameType == "Claw" then
			local n = tonumber(string.match(slot.name, "(%d+)$"))
			if n and not hall:FindFirstChild("ClawCabinet_" .. n) then
				ClawHallBuild.buildCabinet(hall, n, Vector3.new(slot.cf.x, slot.cf.y + 0.3, slot.cf.z), slot.cf.yaw)
				changes += 1
			end
		end
	end

	-- 4. The words.
	changes += wordPrompts(corner) + wordPrompts(hall) + wordSigns(corner)
	if dress then
		changes += wordSigns(dress)
	end
	if corner:GetAttribute("ClawVersion") ~= Config.VenueClaw.Version then
		corner:SetAttribute("ClawVersion", Config.VenueClaw.Version)
		changes += 1
	end
	return changes
end

return ClawHallBuild
