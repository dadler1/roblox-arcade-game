-- The prize catalog: ids, names, kinds and rarities are valid, real items
-- have their art, every wheel can roll every rarity it gives odds to, and
-- released ids never disappear.

-- Ids that have shipped to players. Saved inventories reference them, so
-- they must never be renamed or removed. Add each id here when it launches.
local RELEASED = {}

-- Roblox's own R15 animations, allowed only as placeholders on test items.
local STOCK_ANIMATIONS = {
	["rbxassetid://507770239"] = true,
	["rbxassetid://507770677"] = true,
	["rbxassetid://507771019"] = true,
	["rbxassetid://507776043"] = true,
}

return function(t)
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")

	local KINDS = { Pet = true, Hat = true, Back = true, Animation = true, Emote = true }
	local SLOTS = { idle = true, walk = true, sit = true }
	local seen = {}
	for _, item in Catalog.Items do
		local label = tostring(item.id)
		t.check(label .. ": id is PascalCase", type(item.id) == "string" and item.id:match("^[A-Z][A-Za-z0-9]*$") ~= nil)
		t.check(label .. ": id is unique", not seen[item.id])
		seen[item.id] = true
		t.check(label .. ": kind is valid", KINDS[item.kind] == true)
		t.check(label .. ": rarity is valid", table.find(Config.Rarities, item.rarity) ~= nil)
		if item.perk ~= nil then
			t.check(label .. ": perk is a Config.Perks kind", Config.Perks.Kinds[item.perk] ~= nil)
			t.check(label .. ": only a pet, hat or back item has a perk", item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back")
			t.check(label .. ": its perk kind is switched on", Config.Perks.Kinds[item.perk] ~= nil and Config.Perks.Kinds[item.perk].enabled == true)
		end
		if item.kind == "Animation" then
			t.check(label .. ": animation has an idle, walk or sit slot", SLOTS[item.slot] == true)
		end
		if not item.test then
			t.check(label .. ": name fits a tile (18 characters)", type(item.name) == "string" and #item.name <= 18)
			if item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back" then
				t.check(label .. ": has a model", type(item.model) == "string" and item.model ~= "")
			end
			if item.kind == "Animation" or item.kind == "Emote" then
				t.check(label .. ": has its own animation", type(item.animationId) == "string" and not STOCK_ANIMATIONS[item.animationId])
			end
			t.check(label .. ": icon is an asset id", item.icon == nil or item.icon:match("^rbxassetid://%d+$") ~= nil)
		end
	end

	-- Mog move families: every emote is tagged (the family is saved data and no longer restricts a slot), and only with a real family id.
	local MogMoves = t.load("src/shared/MogMoves.luau")
	for _, item in Catalog.Items do
		if item.moveFamily ~= nil then
			t.check(item.id .. ": moveFamily is a known family", table.find(MogMoves.Slots, item.moveFamily) ~= nil and item.moveFamily ~= "Signature")
			t.check(item.id .. ": a move skin has an animation", type(item.animationId) == "string")
		end
		if item.kind == "Emote" then
			t.check(item.id .. ": emote has a moveFamily", item.moveFamily ~= nil)
		end
	end
	for _, id in { "BigWave", "VictorySpin", "ArcadeChampion", "FootTapper", "ArcadeStrut" } do
		t.check(id .. ": tagged into a family", Catalog.get(id).moveFamily ~= nil)
	end

	-- Every rarity a ticket wheel can roll has at least 2 prizes.
	local pool = Catalog.pool(nil)
	for _, rarity in Config.Rarities do
		t.check("ticket pool has 2+ " .. rarity .. " prizes", #pool[rarity] >= 2)
	end

	-- A ticket-priced season wheel (A3c) needs a prize in every rarity. The wheel stays hidden while the season pool is empty,
	-- so a pool that exists must be complete. Before A4h and A4i add items, the pool is empty and nothing is checked.
	local season = Catalog.pool(Config.Season.id)
	local seasonStarted = false
	for _, rarity in Config.Rarities do
		seasonStarted = seasonStarted or #season[rarity] > 0
	end
	if seasonStarted then
		for _, rarity in Config.Rarities do
			t.check("season pool has a " .. rarity .. " prize", #season[rarity] >= 1)
		end
	end

	-- Card 6af5dc44: a tile's placeholder art names the kind in a word that fits the 72 px art at 16 px (7 letters of the body font are
	-- about 63 px); the raw kind "Animation" scaled down to 15.0 px in studio, under the 15.5 px floor.
	local fs = require("@lune/fs")
	t.equal("an animation's placeholder says Moves, as the wheels do", Catalog.kindWord("Animation"), "Moves")
	t.equal("an unknown kind falls back to itself", Catalog.kindWord("Zzz"), "Zzz")
	for _, rarity in Config.Rarities do
		for _, item in Catalog.pool(nil)[rarity] do
			t.check(item.id .. ": the kind word '" .. Catalog.kindWord(item.kind) .. "' is 7 letters or fewer", #Catalog.kindWord(item.kind) <= 7)
		end
	end
	local ui = fs.readFile("src/client/UI.luau"):gsub("\r\n", "\n")
	t.check("the placeholder shows the kind word", ui:find("Text = Catalog.kindWord(item.kind),", 1, true) ~= nil)
	t.check("and holds the 16 px floor", ui:find("MinTextSize = Config.UIKit.MinText,\n\t\tParent = art,", 1, true) ~= nil)

	for _, id in RELEASED do
		t.check("released id still exists: " .. id, Catalog.get(id) ~= nil)
	end

	-- R-0067: the starter pet exists, is a Common pet and no wheel can drop it (every profile with no pet already has it).
	local starter = Catalog.get(Config.Aura.Passive.StarterPet)
	t.check(
		"the starter pet is a Common Pet marked starter",
		starter ~= nil and starter.kind == "Pet" and starter.rarity == "Common" and starter.starter == true
	)
	local starters = 0
	for _, item in Catalog.Items do
		if item.starter == true then
			starters += 1
		end
	end
	t.equal("only one item is a starter", starters, 1)
	for _, poolId in { nil, Config.Season.id } do
		for _, list in Catalog.pool(poolId) do
			for _, item in list do
				if item.starter == true then
					t.check("no wheel pool holds the starter pet: " .. item.id, false)
				end
			end
		end
	end
end
