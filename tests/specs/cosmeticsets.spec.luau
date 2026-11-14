-- The themed cosmetic sets (R-0043 P5, AC12 and AC14): eight starter sets of Common and Rare ticket-wheel items, no item in two
-- sets, one Hat, Back and Pet of one set complete it (Daniel D3 = A), and the perk flag stays false until the policy section is
-- signed.

local fs = require("@lune/fs")

return function(t)
	t.tag("aura", "economy", "policy")
	local CosmeticSets = t.load("src/shared/CosmeticSets.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")

	-- The eight approved starter sets, in the card's order.
	local APPROVED = { "Snack Attack", "Coffee Break", "Ticket Rush", "Retro Tunes", "Space Trip", "Beach Day", "Cosy Nap", "Pinball Party" }
	t.equal("eight starter sets", #CosmeticSets.List, 8)
	for i, name in APPROVED do
		t.equal("set " .. i .. " is " .. name, CosmeticSets.List[i].name, name)
	end

	-- Every id is a real ticket-wheel item of the right kind, Common or Rare, and in one set only.
	local wheel = Catalog.pool(nil)
	local inWheel = {}
	for _, items in wheel do
		for _, item in items do
			inWheel[item.id] = true
		end
	end
	local seenSet, seenItem = {}, {}
	for _, set in CosmeticSets.List do
		t.check(set.name .. ": the set id is new", not seenSet[set.id])
		seenSet[set.id] = true
		t.check(
			set.name .. ": the name is not 'limited' or 'exclusive'",
			not string.find(string.lower(set.name), "limited") and not string.find(string.lower(set.name), "exclusive")
		)
		for _, slot in { { "Hat", set.hats }, { "Back", set.backs }, { "Pet", set.pets } } do
			local kind, list = slot[1], slot[2]
			t.check(set.name .. ": at least one " .. kind, #list >= 1)
			for _, id in list do
				local item = Catalog.get(id)
				t.check(set.name .. ": " .. id .. " is in the Catalog", item ~= nil)
				if item then
					t.equal(set.name .. ": " .. id .. " is a " .. kind, item.kind, kind)
					t.check(set.name .. ": " .. id .. " is Common or Rare (no paid-random rarity)", item.rarity == "Common" or item.rarity == "Rare")
					t.equal(set.name .. ": " .. id .. " is not seasonal", item.season, nil)
					t.check(set.name .. ": " .. id .. " drops from the ticket wheels", inWheel[id] == true)
				end
				t.check(id .. " is in one set only", not seenItem[id])
				seenItem[id] = true
				t.equal(id .. " finds its set", CosmeticSets.setOf(id).id, set.id)
			end
		end
	end

	-- Complete means worn: one Hat, one Back and one Pet of the same set.
	local snack = CosmeticSets.get("SnackAttack")
	t.equal("a Hat, Back and Pet of one set complete it", CosmeticSets.completeFor("SnackBarCap", "PopcornPack", "PopcornBee").id, "SnackAttack")
	t.equal("any option per slot counts", CosmeticSets.completeFor("PizzaSliceHat", "GiantPretzel", "SnackPanda").id, snack.id)
	t.equal("two of three pieces give nothing", CosmeticSets.completeFor("SnackBarCap", "PopcornPack", nil), nil)
	t.equal("a missing hat gives nothing", CosmeticSets.completeFor(nil, "PopcornPack", "PopcornBee"), nil)
	t.equal("pieces of two sets give nothing", CosmeticSets.completeFor("SnackBarCap", "PopcornPack", "BobaFrog"), nil)
	t.equal("a Pet offered as the Hat is not a Hat", CosmeticSets.completeFor("SnackPanda", "PopcornPack", "PopcornBee"), nil)
	t.equal("garbage gives nothing", CosmeticSets.completeFor(1, {}, true), nil)
	t.equal("an unknown id gives nothing", CosmeticSets.setOf("NoSuchItem"), nil)
	t.equal("progress counts worn pieces", CosmeticSets.progress("SnackAttack", "SnackBarCap", "PopcornPack", nil), 2)
	t.equal("progress of a full set", CosmeticSets.progress("SnackAttack", "SnackBarCap", "PopcornPack", "PopcornBee"), 3)
	t.equal("progress of a foreign piece is 0", CosmeticSets.progress("SnackAttack", "EspressoBeanie", nil, nil), 0)
	t.equal("progress of an unknown set is 0", CosmeticSets.progress("Nope", "SnackBarCap", nil, nil), 0)

	-- Every set can actually be completed from its own lists, and only by those.
	for _, set in CosmeticSets.List do
		for _, hat in set.hats do
			for _, back in set.backs do
				for _, pet in set.pets do
					t.check(set.name .. ": " .. hat .. " + " .. back .. " + " .. pet .. " completes it", CosmeticSets.completeFor(hat, back, pet) == set)
				end
			end
		end
	end

	-- The perk flag (AC14): presentation only, off until the policy section is signed.
	local Perk = Config.AuraClash.Perk
	t.equal("PerksLive ships false", Perk.PerksLive, false)
	t.equal("the perk never scores a round", Perk.ScoresOutcome, false)
	t.equal("Perfect is shown on the raw score", Perk.DisplayCompare, "raw")
	t.check("the perk cap is at most 5 percent", Perk.PerkCap <= 0.05)
	local policy = fs.readFile("docs/review-policy-aura.md")
	local section = string.match(policy, "\n#+[^\n]*Timing Clash perk[^\n]*\n(.-)\n#+ ") or string.match(policy, "\n#+[^\n]*Timing Clash perk[^\n]*\n(.*)$")
	if Perk.PerksLive then
		t.check(
			"PerksLive needs a signed 'Timing Clash perk' section in docs/review-policy-aura.md",
			section ~= nil and string.find(string.lower(section), "signed", 1, true) ~= nil
		)
	end
end
