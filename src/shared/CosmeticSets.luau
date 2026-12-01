--!nonstrict
-- Themed cosmetic sets (R-0043 P5, docs/cards/aura-timing-clash-spec.md section 4). Eight starter sets of Common and Rare
-- items only, so a free player can reach every set from the ticket wheels. Wearing one Hat, one Back item and one Pet of the
-- SAME set completes it (Daniel, D3 = A, 2026-11-12): two of three pieces give nothing and sets never stack. A complete set
-- earns the small battle set bonus (AuraRules.setBonusMilli); nothing here reads a battle state. No item is in two sets.
-- Pure data and lookups, so Lune tests it.
--
-- Pets only (R-0070): hats and back items are retired, so no set can be worn. Config.AuraClash.SetsLive = false switches sets
-- off: completeFor finds no set and progress counts nothing, so the set bonus pays 0. The list stays for a later return.

local Config = require(script.Parent.Config)

local CosmeticSets = {}

-- Are sets switched on (Config.AuraClash.SetsLive)?
function CosmeticSets.live(): boolean
	return Config.AuraClash.SetsLive == true
end

export type Set = { id: string, name: string, hats: { string }, backs: { string }, pets: { string } }

CosmeticSets.List = {
	{
		id = "SnackAttack",
		name = "Snack Attack",
		hats = { "PizzaSliceHat", "SnackBarCap" },
		backs = { "GiantPretzel", "PopcornPack" },
		pets = { "SnackPanda", "PopcornBee" },
	},
	{ id = "CoffeeBreak", name = "Coffee Break", hats = { "EspressoBeanie" }, backs = { "GiantCoffeeCup" }, pets = { "BobaFrog" } },
	{
		id = "TicketRush",
		name = "Ticket Rush",
		hats = { "PixelHeadband" },
		backs = { "TicketRollPack", "TokenSack" },
		pets = { "TicketMouse" },
	},
	{ id = "RetroTunes", name = "Retro Tunes", hats = { "CatEarHeadset" }, backs = { "Boombox", "RetroCassette" }, pets = { "PulseWolf" } },
	{ id = "SpaceTrip", name = "Space Trip", hats = { "AstroBubbleHelmet" }, backs = { "StarryCape" }, pets = { "SpaceCorgi", "CandyUfo" } },
	{ id = "BeachDay", name = "Beach Day", hats = { "SunVisor" }, backs = { "PoolFloatRing" }, pets = { "BathDuck" } },
	{ id = "CosyNap", name = "Cosy Nap", hats = { "SnowBeanie" }, backs = { "BlanketCape" }, pets = { "SleepySloth", "CloudPuff" } },
	{ id = "PinballParty", name = "Pinball Party", hats = { "NeonTopHat" }, backs = { "PinballPack" }, pets = { "PinballHedgehog" } },
} :: { Set }

-- item id -> the set it belongs to (built once; an id listed twice would keep its last set, which the spec forbids).
local setOf: { [string]: Set } = {}
local byId: { [string]: Set } = {}
for _, set in CosmeticSets.List do
	byId[set.id] = set
	for _, list in { set.hats, set.backs, set.pets } do
		for _, itemId in list do
			setOf[itemId] = set
		end
	end
end

function CosmeticSets.get(setId: string): Set?
	return byId[setId]
end

-- The set an item belongs to, or nil.
function CosmeticSets.setOf(itemId: any): Set?
	if type(itemId) ~= "string" then
		return nil
	end
	return setOf[itemId]
end

local function has(list: { string }, itemId: string): boolean
	return table.find(list, itemId) ~= nil
end

-- The set that the worn Hat, Back and Pet complete together, or nil. Each id must sit in its own slot's list of the same set
-- (a Pet id offered as the Hat is not a Hat of any set).
function CosmeticSets.completeFor(hatId: any, backId: any, petId: any): Set?
	if not CosmeticSets.live() then
		return nil
	end
	if type(hatId) ~= "string" or type(backId) ~= "string" or type(petId) ~= "string" then
		return nil
	end
	local set = setOf[hatId]
	if set == nil or not has(set.hats, hatId) or not has(set.backs, backId) or not has(set.pets, petId) then
		return nil
	end
	return set
end

-- How many of the three slots wear a piece of `setId` (the Customize card's "2/3"), 0 to 3.
function CosmeticSets.progress(setId: string, hatId: any, backId: any, petId: any): number
	local set = byId[setId]
	if set == nil or not CosmeticSets.live() then
		return 0
	end
	local n = 0
	if type(hatId) == "string" and has(set.hats, hatId) then
		n += 1
	end
	if type(backId) == "string" and has(set.backs, backId) then
		n += 1
	end
	if type(petId) == "string" and has(set.pets, petId) then
		n += 1
	end
	return n
end

return CosmeticSets
