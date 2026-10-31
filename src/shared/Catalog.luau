--!nonstrict
-- Every wheel prize. Items without a season drop from the ticket wheels;
-- items with season = Config.Season.id are for the seasonal wheel, which is
-- parked until it returns as a ticket wheel (A3c), so they can't be won yet.
--
-- Kinds and what they need:
--   Pet        model, or color, shape ("Ball" | "Block"), material (optional)
--   Hat        model, or color, shape         -- worn on the head
--   Back       model, or color, shape         -- worn on the back
--   Animation  slot ("idle" | "walk" | "sit"), animationId
--   Emote      animationId
--
-- `model` names a Model (pets) or Accessory (hats, back items) under
-- ReplicatedStorage.Assets.Cosmetics; see CosmeticAssets for the contract.
-- Without one, the item is built from color and shape. `icon` is an
-- rbxassetid for the wheel reveal, Customize and prize tiles.
--
-- Entries marked test = true are placeholders so the wheels can be tested.
-- Delete the whole TEST ITEMS block once real items exist.

export type Item = {
	id: string,
	name: string,
	kind: string,
	rarity: string,
	season: string?,
	test: boolean?,
	color: Color3?,
	shape: string?,
	material: Enum.Material?,
	slot: string?,
	animationId: string?,
	model: string?,
	icon: string?,
}

local items: { Item } = {}

local function add(item: Item)
	table.insert(items, item)
end

-- TEST ITEMS ----------------------------------------------------------------
do
	local grey = Color3.fromRGB(150, 150, 150)
	local tint = {
		Common = grey,
		Rare = Color3.fromRGB(80, 150, 230),
		Epic = Color3.fromRGB(160, 90, 230),
		Legendary = Color3.fromRGB(240, 180, 50),
	}
	-- Roblox's own R15 emote animations, used only as stand-ins.
	local testAnims = {
		Common = "rbxassetid://507770239", -- wave
		Rare = "rbxassetid://507770677", -- cheer
		Epic = "rbxassetid://507771019", -- dance 1
		Legendary = "rbxassetid://507776043", -- dance 2
	}
	local animSlots = { Common = "idle", Rare = "walk", Epic = "idle", Legendary = "sit" }

	for _, rarity in { "Common", "Rare", "Epic", "Legendary" } do
		add({
			id = "TestPet" .. rarity,
			name = "Test Pet " .. rarity,
			kind = "Pet",
			rarity = rarity,
			test = true,
			color = tint[rarity],
			shape = "Ball",
			material = if rarity == "Legendary" then Enum.Material.Neon else nil,
			-- Throwaway sample models (A4a) exercise the model path.
			model = if rarity == "Common" then "SamplePet" else nil,
		})
		add({
			id = "TestHat" .. rarity,
			name = "Test Hat " .. rarity,
			kind = "Hat",
			rarity = rarity,
			test = true,
			color = tint[rarity],
			shape = "Block",
			model = if rarity == "Common" then "SampleHat" else nil,
		})
		add({
			id = "TestBack" .. rarity,
			name = "Test Back " .. rarity,
			kind = "Back",
			rarity = rarity,
			test = true,
			color = tint[rarity],
			shape = "Block",
			model = if rarity == "Common" then "SampleBack" else nil,
		})
		add({
			id = "TestAnim" .. rarity,
			name = "Test " .. animSlots[rarity] .. " Anim " .. rarity,
			kind = "Animation",
			rarity = rarity,
			test = true,
			slot = animSlots[rarity],
			animationId = testAnims[rarity],
		})
		add({ id = "TestEmote" .. rarity, name = "Test Emote " .. rarity, kind = "Emote", rarity = rarity, test = true, animationId = testAnims[rarity] })
		add({
			id = "TestSeasonPet" .. rarity,
			name = "Test Season Pet " .. rarity,
			kind = "Pet",
			rarity = rarity,
			season = "Season1",
			test = true,
			color = tint[rarity],
			shape = "Block",
			material = Enum.Material.Neon,
		})
	end
end
-- END TEST ITEMS ------------------------------------------------------------

-- WAVE 1 (A4b): 3D models made with Studio generate_mesh, under
-- ReplicatedStorage.Assets.Cosmetics.<id>. Ids never change once released.

-- Pets
add({ id = "DicePup", name = "Dice Pup", kind = "Pet", rarity = "Common", model = "DicePup", icon = "rbxassetid://113713613426140" })
add({ id = "GumballSnail", name = "Gumball Snail", kind = "Pet", rarity = "Rare", model = "GumballSnail", icon = "rbxassetid://100900632108125" })
add({ id = "ClawCrab", name = "Claw Crab", kind = "Pet", rarity = "Epic", model = "ClawCrab", icon = "rbxassetid://93532495837019" })
add({ id = "ArcadeDragon", name = "Arcade Dragon", kind = "Pet", rarity = "Legendary", model = "ArcadeDragon", icon = "rbxassetid://125305089798742" })

-- Hats
add({ id = "EspressoBeanie", name = "Espresso Beanie", kind = "Hat", rarity = "Common", model = "EspressoBeanie", icon = "rbxassetid://79896105314384" })
add({ id = "SnackBarCap", name = "Snack Bar Cap", kind = "Hat", rarity = "Common", model = "SnackBarCap", icon = "rbxassetid://84032325904286" })
add({ id = "CheckersCrown", name = "Checkers Crown", kind = "Hat", rarity = "Rare", model = "CheckersCrown", icon = "rbxassetid://76841103426600" })

-- Back items
add({ id = "PopcornPack", name = "Popcorn Pack", kind = "Back", rarity = "Common", model = "PopcornPack", icon = "rbxassetid://93516979269731" })
add({ id = "JoystickJetpack", name = "Joystick Jetpack", kind = "Back", rarity = "Rare", model = "JoystickJetpack", icon = "rbxassetid://101034834685579" })
add({ id = "PaddleWings", name = "Paddle Wings", kind = "Back", rarity = "Epic", model = "PaddleWings", icon = "rbxassetid://106206401977348" })

local byId: { [string]: Item } = {}
for _, item in items do
	assert(not byId[item.id], "Duplicate catalog id " .. item.id)
	byId[item.id] = item
end

local Catalog = {}

Catalog.Items = items

function Catalog.get(id: string): Item?
	return byId[id]
end

-- Items a wheel can drop, grouped by rarity. season = nil for ticket wheels.
function Catalog.pool(season: string?): { [string]: { Item } }
	local pool: { [string]: { Item } } = { Common = {}, Rare = {}, Epic = {}, Legendary = {} }
	for _, item in items do
		if item.season == season and pool[item.rarity] then
			table.insert(pool[item.rarity], item)
		end
	end
	return pool
end

-- Kinds that occupy an equip slot, and which slot. Emotes are not equipped.
function Catalog.slotFor(item: Item): string?
	if item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back" then
		return item.kind
	elseif item.kind == "Animation" then
		return "Anim_" .. (item.slot or "idle")
	end
	return nil
end

return Catalog
