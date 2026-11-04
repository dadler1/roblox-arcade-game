--!nonstrict
-- Builds a scenery R15 rig wearing an NpcLooks look (card dance-floor-life). The dancers and the lounge's guests use it; the aisle walkers
-- in RegularService build theirs the same way (HumanoidDescription colours and scales, painted sleeves, shorts and shoes, the stock
-- smile, a hat and a back item) and keep their own copy.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local NpcLooks = require(Shared.NpcLooks)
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

local function addAccessory(humanoid: Humanoid, itemId: string?, slot: string)
	local item = itemId and Catalog.get(itemId)
	local accessory = item and CosmeticAssets.clone(item)
	if accessory then
		accessory.Name = "Cosmetic_" .. slot
		humanoid:AddAccessory(accessory)
	end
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
	addAccessory(humanoid, look.hat, "Hat")
	addAccessory(humanoid, look.back, "Back")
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
