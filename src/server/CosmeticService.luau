--!nonstrict
-- Equips owned cosmetics on the player's character: a following pet, hats
-- and back items worn as accessories (real models from CosmeticAssets, or
-- primitives), and animation replacements. Emotes
-- are played by the client and need nothing here.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local CosmeticAssets = require(script.Parent.CosmeticAssets)
local DataService = require(script.Parent.DataService)
local EquipRules = require(script.Parent.EquipRules)

local CosmeticService = {}

local petsFolder = Instance.new("Folder")
petsFolder.Name = "Pets"
petsFolder.Parent = workspace

local pets: { [Player]: Instance } = {}

-- Where each animation slot lives in the default R15 Animate script.
local ANIM_PATHS = {
	idle = { { "idle", "Animation1" }, { "idle", "Animation2" } },
	walk = { { "walk", "WalkAnim" }, { "run", "RunAnim" } },
	sit = { { "sit", "SitAnim" } },
}

local function makePart(item: Catalog.Item, size: Vector3): Part
	local part = Instance.new("Part")
	part.Shape = if item.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
	part.Size = size
	part.Color = item.color or Color3.new(1, 1, 1)
	part.Material = item.material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

local function clearPet(player: Player)
	local pet = pets[player]
	if pet then
		pet:Destroy()
		pets[player] = nil
	end
end

local function applyPet(player: Player, character: Model, item: Catalog.Item?)
	clearPet(player)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not item or not root then
		return
	end
	local start = root.CFrame * CFrame.new(3, 1, 2)
	-- A real model follows by its PrimaryPart; the primitive is one part.
	local pet: Instance
	local body: BasePart
	local model = CosmeticAssets.clone(item) :: Model?
	if model then
		body = model.PrimaryPart :: BasePart
		model:PivotTo(start)
		pet = model
	else
		local part = makePart(item, Vector3.new(1.6, 1.6, 1.6))
		part.CFrame = start
		body = part
		pet = part
	end
	pet.Name = player.Name .. "_Pet"

	local petAttach = Instance.new("Attachment")
	petAttach.Parent = body
	local anchor = Instance.new("Attachment")
	anchor.Name = "PetAnchor"
	anchor.Position = Vector3.new(3, 1, 2)
	anchor.Parent = root

	local align = Instance.new("AlignPosition")
	align.Attachment0 = petAttach
	align.Attachment1 = anchor
	align.Responsiveness = 18
	align.MaxForce = 1e5
	align.Parent = body
	local orient = Instance.new("AlignOrientation")
	orient.Attachment0 = petAttach
	orient.Attachment1 = anchor
	orient.Responsiveness = 12
	orient.Parent = body

	pet.Destroying:Connect(function()
		anchor:Destroy()
	end)
	pet.Parent = petsFolder
	pcall(function()
		body:SetNetworkOwner(player)
	end)
	pets[player] = pet
end

local function applyAccessory(character: Model, slot: string, item: Catalog.Item?)
	local name = "Cosmetic_" .. slot
	local existing = character:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not item or not humanoid then
		return
	end
	local accessory = CosmeticAssets.clone(item) :: Accessory?
	if not accessory then
		accessory = Instance.new("Accessory")
		local handle = makePart(item, if slot == "Hat" then Vector3.new(1.3, 0.7, 1.3) else Vector3.new(1.4, 1.6, 0.4))
		handle.Name = "Handle"
		local attach = Instance.new("Attachment")
		attach.Name = if slot == "Hat" then "HatAttachment" else "BodyBackAttachment"
		attach.Position = if slot == "Hat" then Vector3.new(0, -0.2, 0) else Vector3.zero
		attach.Parent = handle
		handle.Parent = accessory
	end
	local acc = accessory :: Accessory
	acc.Name = name
	humanoid:AddAccessory(acc)
end

local function applyAnimation(character: Model, animSlot: string, item: Catalog.Item?)
	local animate = character:FindFirstChild("Animate")
	local paths = ANIM_PATHS[animSlot]
	if not animate or not paths then
		return
	end
	for _, path in paths do
		local folder = animate:FindFirstChild(path[1])
		local anim = folder and folder:FindFirstChild(path[2])
		if anim and anim:IsA("Animation") then
			-- Remember the default so unequipping can restore it.
			if anim:GetAttribute("DefaultId") == nil then
				anim:SetAttribute("DefaultId", anim.AnimationId)
			end
			anim.AnimationId = if item and item.animationId then item.animationId else anim:GetAttribute("DefaultId")
		end
	end
end

local function applySlot(player: Player, slot: string, item: Catalog.Item?)
	local character = player.Character
	if not character then
		return
	end
	if slot == "Pet" then
		applyPet(player, character, item)
	elseif slot == "Hat" or slot == "Back" then
		applyAccessory(character, slot, item)
	elseif slot:sub(1, 5) == "Anim_" then
		applyAnimation(character, slot:sub(6), item)
	end
end

local function applyAll(player: Player)
	local p = DataService.get(player)
	if not p then
		return
	end
	for _, entry in EquipRules.toApply(p.equipped, p.inventory, Catalog.get) do
		applySlot(player, entry.slot, entry.item)
	end
end

local function onEquip(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	local p = DataService.get(player)
	if not p then
		return
	end
	local item = Catalog.get(itemId)
	local result, slot = EquipRules.toggle(p.inventory, p.equipped, item)
	if result == "equipped" then
		applySlot(player, slot :: string, item)
		local equippedItem = item :: Catalog.Item
		Analytics.custom(player, "CosmeticEquipped", 1, equippedItem.kind, equippedItem.rarity, Analytics.bucket(player))
		Analytics.step(player, "FirstEquip")
	elseif result == "unequipped" then
		applySlot(player, slot :: string, nil)
	else
		return
	end
	DataService.push(player)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		if not DataService.waitFor(player) then
			return
		end
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Animate", 10)
		applyAll(player)
	end)
	if player.Character then
		task.spawn(function()
			if DataService.waitFor(player) then
				applyAll(player)
			end
		end)
	end
end

function CosmeticService.start()
	Net.event("Equip").OnServerEvent:Connect(onEquip)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(clearPet)
end

return CosmeticService
