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
-- `moveFamily` ("Aura" | "Disrespect" | "Goofy", ids in MogMoves) lets an emote or
-- animation be equipped as that mog move's skin. It never changes who wins.
--
-- `model` names a Model (pets) or Accessory (hats, back items) under
-- ReplicatedStorage.Assets.Cosmetics; see CosmeticAssets for the contract.
-- Without one, the item is built from color and shape. `icon` is an
-- rbxassetid for the wheel reveal, Customize and prize tiles.
--
-- `perk` (Pet, Hat and Back only) is a key of Config.Perks.Kinds: a small perk the item gives while worn, the same
-- size at every rarity (PerkRules). Items without one are purely cosmetic.
--
-- `test = true` marks a placeholder; the shop's release gate stays closed
-- while any ticket-wheel item is one. Ids never change once released, and
-- items are never removed (saved inventories reference them).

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
	moveFamily: string?,
	model: string?,
	icon: string?,
	perk: string?,
}

local items: { Item } = {}

local function add(item: Item)
	table.insert(items, item)
end

-- WAVE 1 (A4b, A4c): 3D models made with Studio generate_mesh, under
-- ReplicatedStorage.Assets.Cosmetics.<id>, and animations owned by the group
-- that owns the place (Aether Sim Studio), so every player sees them.

-- Pets
add({ id = "DicePup", name = "Dice Pup", kind = "Pet", rarity = "Common", model = "DicePup", icon = "rbxassetid://113713613426140" })
add({ id = "GumballSnail", name = "Gumball Snail", kind = "Pet", rarity = "Rare", model = "GumballSnail", icon = "rbxassetid://100900632108125" })
add({ id = "ClawCrab", name = "Claw Crab", kind = "Pet", rarity = "Epic", model = "ClawCrab", icon = "rbxassetid://93532495837019" })
add({ id = "ArcadeDragon", name = "Arcade Dragon", kind = "Pet", rarity = "Legendary", model = "ArcadeDragon", icon = "rbxassetid://125305089798742" })

-- Hats
add({
	id = "EspressoBeanie",
	name = "Espresso Beanie",
	kind = "Hat",
	rarity = "Common",
	model = "EspressoBeanie",
	icon = "rbxassetid://79896105314384",
	perk = "walk",
})
add({ id = "SnackBarCap", name = "Snack Bar Cap", kind = "Hat", rarity = "Common", model = "SnackBarCap", icon = "rbxassetid://84032325904286" })
add({ id = "CheckersCrown", name = "Checkers Crown", kind = "Hat", rarity = "Rare", model = "CheckersCrown", icon = "rbxassetid://76841103426600" })

-- Back items
add({ id = "PopcornPack", name = "Popcorn Pack", kind = "Back", rarity = "Common", model = "PopcornPack", icon = "rbxassetid://93516979269731" })
add({
	id = "JoystickJetpack",
	name = "Joystick Jetpack",
	kind = "Back",
	rarity = "Rare",
	model = "JoystickJetpack",
	icon = "rbxassetid://101034834685579",
	perk = "walk",
})
add({ id = "PaddleWings", name = "Paddle Wings", kind = "Back", rarity = "Epic", model = "PaddleWings", icon = "rbxassetid://106206401977348", perk = "walk" })

-- Animations
add({
	id = "FootTapper",
	name = "Foot Tapper",
	kind = "Animation",
	rarity = "Common",
	slot = "idle",
	animationId = "rbxassetid://123611036376423",
	moveFamily = "Disrespect",
})
add({
	id = "ArcadeStrut",
	name = "Arcade Strut",
	kind = "Animation",
	rarity = "Rare",
	slot = "walk",
	animationId = "rbxassetid://138627654798259",
	moveFamily = "Aura",
})

-- Emotes
add({ id = "BigWave", name = "Big Wave", kind = "Emote", rarity = "Common", animationId = "rbxassetid://102420266640876", moveFamily = "Goofy" })
add({ id = "VictorySpin", name = "Victory Spin", kind = "Emote", rarity = "Epic", animationId = "rbxassetid://131184264936896", moveFamily = "Goofy" })
add({ id = "ArcadeChampion", name = "Arcade Champion", kind = "Emote", rarity = "Legendary", animationId = "rbxassetid://131804340697701", moveFamily = "Aura" })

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
