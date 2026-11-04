--!nonstrict
-- Builds a scenery R15 rig wearing an NpcLooks look (card dance-floor-life). The dancers and the lounge's guests use it; the aisle walkers
-- in RegularService build theirs the same way (HumanoidDescription colours and scales, painted sleeves, shorts and shoes, the stock
-- smile, a hat and a back item) and keep their own copy, except the accessories: they call NpcRig.addAccessory so a hat is fitted to its head.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local NpcLooks = require(Shared.NpcLooks)
local WearScale = require(Shared.WearScale)
local CosmeticAssets = require(script.Parent.CosmeticAssets)

local NpcRig = {}

NpcRig.RootHeight = 3.1 -- HumanoidRootPart height above the floor for an R15 rig standing on it, at scale 1

-- Humanoid states scenery never needs: fewer states, less server work per rig.
local UNUSED_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Seated,
}

-- The wearer's head and torso, as WearScale wants them (the same measure CosmeticService takes of a player).
local function measureWearer(model: Model, humanoid: Humanoid): any
	local head = model:FindFirstChild("Head") :: BasePart?
	local torso = model:FindFirstChild("UpperTorso") :: BasePart?
	local function scaleValue(name: string): number?
		local v = humanoid:FindFirstChild(name)
		return if v and v:IsA("NumberValue") then v.Value else nil
	end
	return {
		headWidth = if head then math.max(head.Size.X, head.Size.Z) else nil,
		headScale = scaleValue("HeadScale"),
		torsoHeight = if torso then torso.Size.Y else nil,
		heightScale = scaleValue("BodyHeightScale"),
	}
end

-- Puts a catalog hat or back item on a scenery rig the way CosmeticService puts it on a player: Roblox scales the worn accessory by the
-- humanoid's scales itself, and WearScale adds the rest (a hat modelled bigger than a head is brought down to Config.Wear.HatFootprint head
-- widths, a small one up to it; scenery uses the smaller WearScale.SceneryHatFootprint). Without that step a hat modelled large sits on a small head far too big. Returns the accessory or nil.
function NpcRig.addAccessory(humanoid: Humanoid, itemId: string?, slot: string): Instance?
	local item = itemId and Catalog.get(itemId)
	local accessory = item and CosmeticAssets.clone(item)
	if not accessory then
		return nil
	end
	accessory.Name = "Cosmetic_" .. slot
	accessory:SetAttribute("ItemId", itemId)
	local model = humanoid.Parent
	local size = CosmeticAssets.size(accessory)
	if size and model and model:IsA("Model") then
		local factor = WearScale.factor(slot, size, measureWearer(model, humanoid), true)
		if math.abs(factor - 1) >= 0.005 then
			local holder = Instance.new("Model")
			accessory.Parent = holder
			holder:ScaleTo(factor)
			accessory.Parent = nil
			holder:Destroy()
		end
	end
	humanoid:AddAccessory(accessory)
	return accessory
end

-- How big the worn hats are against their wearers' heads: the widest worn hat's footprint divided by the head's width, over the rigs in
-- `container` (every Humanoid model below it). The audit fails above Config.Wear.HatFootprint plus a margin (WearScale.maxHatRatio).
function NpcRig.hatRatios(container: Instance): { any }
	local out = {}
	for _, model in container:GetChildren() do
		local head = model:IsA("Model") and model:FindFirstChild("Head")
		local hat = model:IsA("Model") and model:FindFirstChild("Cosmetic_Hat")
		if head and hat and head:IsA("BasePart") then
			local lo = Vector3.new(math.huge, math.huge, math.huge)
			local hi = -lo
			for _, d in hat:GetDescendants() do
				if d:IsA("BasePart") then
					local half = d.Size / 2
					for _, sx in { -1, 1 } do
						for _, sz in { -1, 1 } do
							-- in the head's own axes, so a rig turned in the world is not measured wider than it is
							local p = head.CFrame:PointToObjectSpace(d.CFrame * Vector3.new(sx * half.X, 0, sz * half.Z))
							lo = lo:Min(p)
							hi = hi:Max(p)
						end
					end
				end
			end
			local width = math.max(hi.X - lo.X, hi.Z - lo.Z)
			table.insert(out, { name = model.Name, ratio = width / math.max(head.Size.X, head.Size.Z), item = hat:GetAttribute("ItemId") })
		end
	end
	return out
end

-- The rig for `look`, named `name`, in `collisionGroup`, not yet parented. Returns { model, humanoid, root, animator, rootHeight } or nil.
function NpcRig.build(look: any, name: string, collisionGroup: string): any?
	local desc = Instance.new("HumanoidDescription")
	local colors = NpcLooks.partColors(look)
	desc.HeadColor = look.skin
	desc.TorsoColor = colors.UpperTorso
	desc.LeftArmColor = colors.LeftUpperArm
	desc.RightArmColor = colors.RightUpperArm
	desc.LeftLegColor = colors.LeftUpperLeg
	desc.RightLegColor = colors.RightUpperLeg
	desc.Face = Config.Regulars.Face
	desc.HeightScale = look.height
	desc.WidthScale = look.width
	desc.DepthScale = look.width
	desc.HeadScale = look.head
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or not model then
		warn("[NpcRig] could not build", name, model)
		return nil
	end
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- never send half a body
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not humanoid or not root or not head then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = look.walkSpeed
	humanoid.BreakJointsOnDeath = false
	for _, state in UNUSED_STATES do
		pcall(function()
			humanoid:SetStateEnabled(state, false)
		end)
	end
	for partName, color in colors do
		local part = model:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
	if not head:FindFirstChildWhichIsA("Decal") then
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = "rbxassetid://" .. Config.Regulars.Face
		face.Parent = head
	end
	NpcRig.addAccessory(humanoid, look.hat, "Hat")
	NpcRig.addAccessory(humanoid, look.back, "Back")
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = collisionGroup
		end
	end
	return { model = model, humanoid = humanoid, root = root, animator = animator, rootHeight = NpcRig.RootHeight * look.height }
end

return NpcRig
