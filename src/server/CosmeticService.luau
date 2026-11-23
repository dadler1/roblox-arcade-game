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
local Config = require(Shared.Config)
local WearScale = require(Shared.WearScale)
local CosmeticAssets = require(script.Parent.CosmeticAssets)
local DataService = require(script.Parent.DataService)
local EquipRules = require(script.Parent.EquipRules)
local PerkService = require(script.Parent.PerkService)
local RemoteGuard = require(script.Parent.RemoteGuard)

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
	local home = Config.PetMotion.Home
	-- A real model follows by its PrimaryPart; the primitive is one part.
	local pet: Instance
	local body: BasePart
	local model = CosmeticAssets.clone(item) :: Model?
	if model then
		body = model.PrimaryPart :: BasePart
		pet = model
	else
		local part = makePart(item, Vector3.new(1.6, 1.6, 1.6))
		body = part
		pet = part
	end
	pet.Name = player.Name .. "_Pet"
	pet:SetAttribute("ItemId", item.id) -- the aura battle's entrance reads what an opponent wears (a public cosmetic id, no data)
	-- A model can float higher (PetHover, studs) and pick how it moves
	-- (PetStyle, see Config.PetMotion). The client's PetAnimator moves the
	-- anchor around this home position.
	local hover = tonumber(pet:GetAttribute("PetHover")) or 0
	if hover ~= hover then
		hover = 0
	end
	home += Vector3.new(0, math.clamp(hover, 0, Config.PetMotion.MaxHover), 0)
	if model then
		model:PivotTo(root.CFrame * CFrame.new(home))
	else
		body.CFrame = root.CFrame * CFrame.new(home)
	end

	local petAttach = Instance.new("Attachment")
	petAttach.Name = "PetAttach"
	petAttach.Parent = body
	local anchor = Instance.new("Attachment")
	anchor.Name = "PetAnchor"
	anchor.Position = home
	anchor:SetAttribute("Home", home)
	anchor:SetAttribute("PetStyle", pet:GetAttribute("PetStyle"))
	anchor:SetAttribute("PetTricks", pet:GetAttribute("PetTricks"))
	anchor.Parent = root

	local align = Instance.new("AlignPosition")
	align.Attachment0 = petAttach
	align.Attachment1 = anchor
	align.Responsiveness = Config.PetMotion.PositionResponsiveness
	align.MaxForce = 1e5
	align.Parent = body
	local orient = Instance.new("AlignOrientation")
	orient.Attachment0 = petAttach
	orient.Attachment1 = anchor
	orient.Responsiveness = Config.PetMotion.OrientationResponsiveness
	orient.Parent = body

	pet.Destroying:Connect(function()
		anchor:Destroy()
	end)
	pet.Parent = petsFolder
	local owned, ownerError = pcall(function()
		body:SetNetworkOwner(player)
	end)
	if not owned then
		-- Without it the pet is simulated by the server and never animates.
		warn(("[CosmeticService] could not give %s their pet: %s"):format(player.Name, tostring(ownerError)))
	end
	pets[player] = pet
end

-- The wearer's head and torso, as WearScale wants them.
local function measureWearer(character: Model, humanoid: Humanoid): any
	local head = character:FindFirstChild("Head") :: BasePart?
	local torso = character:FindFirstChild("UpperTorso") :: BasePart?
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

local function measureKey(measure: any): string
	return ("%s|%s|%s|%s"):format(tostring(measure.headWidth), tostring(measure.headScale), tostring(measure.torsoHeight), tostring(measure.heightScale))
end

-- Roblox scales a worn accessory by the humanoid's scale values itself; this
-- adds the rest (WearScale) before it goes on, so hats are readable and fit
-- big or small heads. ScaleTo needs a Model, so the accessory visits a
-- temporary one.
local function scaleToWearer(acc: Accessory, kind: string, character: Model, humanoid: Humanoid)
	local size = CosmeticAssets.size(acc)
	if not size then
		return
	end
	local measure = measureWearer(character, humanoid)
	character:SetAttribute("WearFitted_" .. kind, measureKey(measure)) -- so a scale change that changes nothing doesn't rebuild it
	local factor = WearScale.factor(kind, size, measure)
	if math.abs(factor - 1) < 0.005 then
		return
	end
	local holder = Instance.new("Model")
	acc.Parent = holder
	holder:ScaleTo(factor)
	acc.Parent = nil
	holder:Destroy()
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
		local handle = makePart(item, if slot == "Hat" then Config.Wear.PrimitiveHat else Config.Wear.PrimitiveBack)
		handle.Name = "Handle"
		local attach = Instance.new("Attachment")
		attach.Name = if slot == "Hat" then "HatAttachment" else "BodyBackAttachment"
		attach.Position = if slot == "Hat" then Vector3.new(0, -0.2, 0) else Vector3.zero
		attach.Parent = handle
		handle.Parent = accessory
	end
	local acc = accessory :: Accessory
	acc.Name = name
	acc:SetAttribute("ItemId", item.id) -- as NpcRig does: the aura battle's entrance reads what an opponent wears
	scaleToWearer(acc, slot, character, humanoid)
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

-- Hats and back items are fitted to the wearer's size when they go on, so a
-- later change to the head or body (a new avatar description, a scale value
-- set by a game) puts them on again at the new size.
local function refit(player: Player, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local p = DataService.get(player)
	if not humanoid or not p then
		return
	end
	local key = measureKey(measureWearer(character, humanoid))
	for _, entry in EquipRules.toApply(p.equipped, p.inventory, Catalog.get) do
		if (entry.slot == "Hat" or entry.slot == "Back") and character:GetAttribute("WearFitted_" .. entry.slot) ~= key then
			applyAccessory(character, entry.slot, entry.item)
		end
	end
end

local function watchWearerSize(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local head = character:WaitForChild("Head", 10)
	if not humanoid or not head then
		return
	end
	local pending = 0
	local function schedule()
		pending += 1
		local mine = pending
		task.delay(Config.Wear.RefitDelay, function()
			if mine == pending and player.Character == character and character.Parent then
				refit(player, character)
			end
		end)
	end
	local function watch(child: Instance)
		if child:IsA("NumberValue") and child.Name:sub(-5) == "Scale" then
			child.Changed:Connect(schedule)
		end
	end
	for _, child in humanoid:GetChildren() do
		watch(child)
	end
	humanoid.ChildAdded:Connect(function(child)
		watch(child)
		schedule()
	end)
	humanoid.ChildRemoved:Connect(schedule)
	head:GetPropertyChangedSignal("Size"):Connect(schedule)
	local torso = character:WaitForChild("UpperTorso", 10)
	if torso then
		torso:GetPropertyChangedSignal("Size"):Connect(schedule)
	end
end

-- Equip is a tap, not a stream: one player cannot make the server rebuild accessories and push the whole profile in a loop
-- (security audit M1). Calls past the bucket are dropped before any work.
local equipLimiter = RemoteGuard.limiter(Config.RemoteGuard.Equip)
local equipLogLimiter = RemoteGuard.limiter(Config.RemoteGuard.EquipAnalytics)

local function onEquip(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	if not equipLimiter:allow(player, os.clock()) then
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
		Analytics.step(player, "FirstEquip")
		-- Equip events share the custom-event budget with every other event, so a player who toggles in a loop logs only a few.
		if equipLogLimiter:allow(player, os.clock()) then
			Analytics.custom(player, "CosmeticEquipped", 1, equippedItem.kind, equippedItem.rarity, Analytics.bucket(player))
			if equippedItem.perk then
				-- The kind and slot only, never an item id.
				Analytics.custom(player, "PerkEquipped", 1, equippedItem.perk, equippedItem.kind, Analytics.bucket(player))
			end
		end
	elseif result == "unequipped" then
		applySlot(player, slot :: string, nil)
	else
		return
	end
	DataService.push(player)
	PerkService.refresh(player)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		if not DataService.waitFor(player) then
			return
		end
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Animate", 10)
		applyAll(player)
		PerkService.refresh(player)
		watchWearerSize(player, character)
	end)
	if player.Character then
		task.spawn(function()
			if DataService.waitFor(player) then
				applyAll(player)
				PerkService.refresh(player)
				if player.Character then
					watchWearerSize(player, player.Character)
				end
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
	Players.PlayerRemoving:Connect(function(player)
		clearPet(player)
		equipLimiter:clear(player)
		equipLogLimiter:clear(player)
	end)
end

return CosmeticService
