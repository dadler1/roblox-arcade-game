-- The Customize screen's filters and counts (CustomizeFilter): counts by kind and rarity out of the real catalog,
-- filtering by rarity and perk, ordering, and the chip toggle.

return function(t)
	local F = t.load("src/shared/CustomizeFilter.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")

	local function item(id, kind, rarity, perk)
		return { id = id, name = id, kind = kind, rarity = rarity, perk = perk }
	end

	-- counts on a small set
	do
		local items = {
			item("A", "Pet", "Common"),
			item("B", "Pet", "Rare"),
			item("C", "Hat", "Common", "walk"),
			item("D", "Emote", "Epic"),
		}
		local c = F.counts(items, { A = true, C = true })
		t.equal("all total", c.all.total, 4)
		t.equal("all owned", c.all.owned, 2)
		t.equal("pets owned", c.kind.Pet.owned, 1)
		t.equal("pets total", c.kind.Pet.total, 2)
		t.equal("hats owned", c.kind.Hat.owned, 1)
		t.equal("back items none", c.kind.Back.total, 0)
		t.equal("common owned", c.rarity.Common.owned, 2)
		t.equal("rare owned", c.rarity.Rare.owned, 0)
		t.equal("epic total", c.rarity.Epic.total, 1)
		t.equal("count text", F.countText(c.kind.Pet), "1 of 2")
		t.equal("an unknown id is not owned", F.counts(items, { Z = true }).all.owned, 0)
		t.equal("a false entry is not owned", F.counts(items, { A = false }).all.owned, 0)
	end

	-- the real catalog: every item is counted once, by kind and by rarity
	do
		local c = F.counts(Catalog.Items, {})
		t.equal("the whole catalog is counted", c.all.total, #Catalog.Items)
		local byKind, byRarity = 0, 0
		for _, kind in F.Kinds do
			byKind += c.kind[kind].total
		end
		for _, rarity in Config.Rarities do
			byRarity += c.rarity[rarity].total
		end
		t.equal("kinds add up to the catalog", byKind, #Catalog.Items)
		t.equal("rarities add up to the catalog", byRarity, #Catalog.Items)
		t.equal("nothing owned, nothing counted", c.all.owned, 0)
		local all = {}
		for _, entry in Catalog.Items do
			all[entry.id] = true
		end
		local full = F.counts(Catalog.Items, all)
		t.equal("everything owned", full.all.owned, full.all.total)
		t.equal("150 items at launch", full.all.total, 150)
	end

	-- owned(): kind, rarity, perk, order
	do
		local items = {
			item("Zed", "Pet", "Common"),
			item("Amy", "Pet", "Common"),
			item("Bo", "Pet", "Legendary"),
			item("Cy", "Pet", "Rare", "walk"),
			item("Di", "Hat", "Common"),
			item("Ed", "Pet", "Epic"),
		}
		local inv = { Zed = true, Amy = true, Bo = true, Cy = true, Di = true }
		local pets = F.owned(items, inv, "Pet")
		t.equal("four owned pets", #pets, 4)
		t.equal("rarest first", pets[1].id, "Bo")
		t.equal("then by rarity", pets[2].id, "Cy")
		t.equal("ties by name, A", pets[3].id, "Amy")
		t.equal("ties by name, Z", pets[4].id, "Zed")
		t.equal("an unowned item is hidden", #F.owned(items, inv, "Pet", nil), 4)
		t.equal("hats are separate", #F.owned(items, inv, "Hat"), 1)
		t.equal("rarity filter", #F.owned(items, inv, "Pet", { rarity = "Common" }), 2)
		t.equal("rarity filter with none", #F.owned(items, inv, "Pet", { rarity = "Epic" }), 0)
		t.equal("perk filter", #F.owned(items, inv, "Pet", { perkOnly = true }), 1)
		t.equal("perk filter item", F.owned(items, inv, "Pet", { perkOnly = true })[1].id, "Cy")
		t.equal("both filters", #F.owned(items, inv, "Pet", { rarity = "Rare", perkOnly = true }), 1)
		t.equal("both filters, no match", #F.owned(items, inv, "Pet", { rarity = "Common", perkOnly = true }), 0)
		t.equal("a nil filter is no filter", #F.owned(items, inv, "Pet", {}), 4)
	end

	-- visible kinds and the chip toggle
	do
		t.equal("no kind shows every section", #F.visibleKinds(nil), #F.Kinds)
		t.deepEqual("a kind shows only itself", F.visibleKinds("Hat"), { "Hat" })
		t.equal("an unknown kind shows every section", #F.visibleKinds("Boots"), #F.Kinds)
		t.equal("choosing sets", F.toggle(nil, "Hat"), "Hat")
		t.equal("choosing another switches", F.toggle("Hat", "Pet"), "Pet")
		t.equal("choosing the same clears", F.toggle("Hat", "Hat"), nil)
	end

	-- labels exist for every kind and fit a chip
	do
		for _, kind in F.Kinds do
			t.check(kind .. " has a label", type(F.KindLabels[kind]) == "string")
			t.check(kind .. " has a chip label of at most 7 characters", type(F.ChipLabels[kind]) == "string" and #F.ChipLabels[kind] <= 7)
		end
	end
end
