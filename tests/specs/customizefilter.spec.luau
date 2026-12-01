-- The Style (Customize) screen's filters and counts (CustomizeFilter): counts by kind and rarity out of the real catalog,
-- filtering by rarity and perk, ordering, the remembered state and the empty-list words.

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
		t.equal("all total: pets only (R-0070)", c.all.total, 2)
		t.equal("all owned: an owned hat is not counted", c.all.owned, 1)
		t.equal("pets owned", c.kind.Pet.owned, 1)
		t.equal("pets total", c.kind.Pet.total, 2)
		t.equal("no hat category", c.kind.Hat, nil)
		t.equal("no emote category", c.kind.Emote, nil)
		t.equal("common owned", c.rarity.Common.owned, 1)
		t.equal("rare owned", c.rarity.Rare.owned, 0)
		t.equal("epic total: the emote is not counted", c.rarity.Epic.total, 0)
		t.equal("count text", F.countText(c.kind.Pet), "1/2")
		t.equal("an unknown id is not owned", F.counts(items, { Z = true }).all.owned, 0)
		t.equal("a false entry is not owned", F.counts(items, { A = false }).all.owned, 0)
	end

	-- the real catalog: every item is counted once, by kind and by rarity
	do
		local c = F.counts(Catalog.Items, {})
		local pets = 0
		for _, entry in Catalog.Items do
			if entry.kind == "Pet" then
				pets += 1
			end
		end
		t.equal("Pets is the only category (R-0070)", #F.Kinds, 1)
		t.equal("the category is Pets", F.Kinds[1], "Pet")
		t.equal("every pet is counted", c.all.total, pets)
		local byKind, byRarity = 0, 0
		for _, kind in F.Kinds do
			byKind += c.kind[kind].total
		end
		for _, rarity in Config.Rarities do
			byRarity += c.rarity[rarity].total
		end
		t.equal("kinds add up to the pets", byKind, pets)
		t.equal("rarities add up to the pets", byRarity, pets)
		t.equal("nothing owned, nothing counted", c.all.owned, 0)
		local all = {}
		for _, entry in Catalog.Items do
			all[entry.id] = true
		end
		local full = F.counts(Catalog.Items, all)
		t.equal("everything owned", full.all.owned, full.all.total)
		t.equal("58 pets at launch", full.all.total, 58)
		t.equal("150 items in the catalog (retired ones stay)", #Catalog.Items, 150)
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

	-- the remembered state: a bad value falls back to no filter
	do
		local fresh = F.newState()
		t.equal("a fresh state has no category", fresh.kind, nil)
		t.equal("a fresh state has no rarity", fresh.rarity, nil)
		t.equal("a fresh state has the perks switch off", fresh.perkOnly, false)
		local ok = F.clean({ kind = "Pet", rarity = "Epic", perkOnly = true })
		t.equal("a good category is kept", ok.kind, "Pet")
		t.equal("a retired category (Hats) is dropped", F.clean({ kind = "Hat" }).kind, nil)
		t.equal("a good rarity is kept", ok.rarity, "Epic")
		t.equal("the perks switch is kept", ok.perkOnly, true)
		local bad = F.clean({ kind = "Boots", rarity = "Mythic", perkOnly = "yes" })
		t.equal("an unknown category is dropped", bad.kind, nil)
		t.equal("an unknown rarity is dropped", bad.rarity, nil)
		t.equal("a non-boolean perks switch is off", bad.perkOnly, false)
		t.equal("nil cleans to a fresh state", F.clean(nil).perkOnly, false)
		for _, rarity in Config.Rarities do
			t.equal(rarity .. " is a rarity the chips offer", F.clean({ rarity = rarity }).rarity, rarity)
		end
		t.equal("the catalog's rarities are the four tiers", #Config.Rarities, 4)
	end

	-- the first category: the first one with something owned, else Pets
	do
		local items = { item("A", "Pet", "Common"), item("B", "Hat", "Rare"), item("C", "Emote", "Epic") }
		t.equal("nothing owned opens on Pets", F.defaultKind(F.counts(items, {})), "Pet")
		t.equal("a pet owned opens on Pets", F.defaultKind(F.counts(items, { A = true, C = true })), "Pet")
		t.equal("only a hat owned still opens on Pets", F.defaultKind(F.counts(items, { B = true })), "Pet")
		t.equal("only an emote owned still opens on Pets", F.defaultKind(F.counts(items, { C = true })), "Pet")
	end

	-- kindCounts and view
	do
		local items = {
			item("Zed", "Pet", "Common"),
			item("Amy", "Pet", "Common"),
			item("Bo", "Pet", "Legendary"),
			item("Cy", "Pet", "Rare", "walk"),
			item("Ed", "Pet", "Epic"),
			item("Di", "Hat", "Common"),
		}
		local inv = { Zed = true, Bo = true, Cy = true, Di = true }
		local c = F.kindCounts(items, inv, "Pet")
		t.equal("pets owned", c.kind.owned, 3)
		t.equal("pets total", c.kind.total, 5)
		t.equal("common pets owned", c.rarity.Common.owned, 1)
		t.equal("common pets total", c.rarity.Common.total, 2)
		t.equal("epic pets owned", c.rarity.Epic.owned, 0)
		t.equal("epic pets total", c.rarity.Epic.total, 1)
		t.equal("hats are not counted in pets", F.kindCounts(items, inv, "Hat").kind.total, 1)
		t.equal("an empty category counts 0 of 0", F.kindCounts(items, inv, "Back").kind.total, 0)

		t.equal("view: the category", #F.view(items, inv, { kind = "Pet" }), 3)
		t.equal("view: rarest first", F.view(items, inv, { kind = "Pet" })[1].id, "Bo")
		t.equal("view: a rarity", #F.view(items, inv, { kind = "Pet", rarity = "Common" }), 1)
		t.equal("view: a rarity with none owned", #F.view(items, inv, { kind = "Pet", rarity = "Epic" }), 0)
		t.equal("view: perks only", #F.view(items, inv, { kind = "Pet", perkOnly = true }), 1)
		t.equal("view: a retired category shows Pets", #F.view(items, inv, { kind = "Hat", rarity = "Common" }), 1)
		t.equal("view: never lists a hat", F.view(items, inv, { kind = "Hat", rarity = "Common" })[1].id, "Zed")
		t.equal("view: no category shows the first (Pets)", #F.view(items, inv, {}), 3)
		t.equal("view: a bad category shows the first", #F.view(items, inv, { kind = "Boots" }), 3)
	end

	-- the words for an empty list
	do
		local none = F.emptyCopy({ kind = "Pet" }, 0)
		t.equal("nothing owned: line", none.line, "No pets yet! Spin to win one.")
		t.equal("nothing owned: no Show all", none.showAll, false)
		t.equal("nothing owned: Spin", none.spin, true)
		t.equal("nothing owned in the category beats a rarity filter", F.emptyCopy({ kind = "Pet", rarity = "Epic" }, 0).line, "No pets yet! Spin to win one.")
		t.equal("a retired category speaks of pets", F.emptyCopy({ kind = "Hat" }, 0).line, "No pets yet! Spin to win one.")
		local rare = F.emptyCopy({ kind = "Pet", rarity = "Epic" }, 4)
		t.equal("nothing in a rarity: line", rare.line, "No Epic pets yet.")
		t.equal("nothing in a rarity: Show all", rare.showAll, true)
		t.equal("nothing in a rarity: Spin", rare.spin, true)
		t.equal("perks only", F.emptyCopy({ kind = "Pet", perkOnly = true }, 4).line, "No perk pets yet.")
		t.equal("a rarity and perks", F.emptyCopy({ kind = "Pet", rarity = "Legendary", perkOnly = true }, 2).line, "No Legendary perk pets yet.")
		for _, kind in F.Kinds do
			for _, rarity in Config.Rarities do
				local copy = F.emptyCopy({ kind = kind, rarity = rarity }, 3)
				t.check(kind .. " " .. rarity .. ": a line of 6 words or fewer", #string.split(copy.line, " ") <= 6)
			end
		end
	end

	-- the "more to find" tile
	do
		t.equal("to find: the rest of the category", F.toFind({ owned = 12, total = 58 }, { kind = "Pet" }), 46)
		t.equal("to find: none left", F.toFind({ owned = 58, total = 58 }, { kind = "Pet" }), 0)
		t.equal("to find: hidden under a rarity filter", F.toFind({ owned = 12, total = 58 }, { kind = "Pet", rarity = "Rare" }), 0)
		t.equal("to find: hidden under the perks switch", F.toFind({ owned = 12, total = 58 }, { kind = "Pet", perkOnly = true }), 0)
		t.equal("to find: never negative", F.toFind({ owned = 3, total = 2 }, { kind = "Pet" }), 0)
	end

	-- the real catalog: every category has items in every tier the chips offer or the chip would always be empty
	do
		for _, kind in F.Kinds do
			local c = F.kindCounts(Catalog.Items, {}, kind)
			t.check(kind .. " has items in the catalog", c.kind.total > 0)
			t.equal(
				kind .. ": the tiers add up to the category",
				c.rarity.Common.total + c.rarity.Rare.total + c.rarity.Epic.total + c.rarity.Legendary.total,
				c.kind.total
			)
		end
	end

	-- labels exist for every kind and fit a chip
	do
		for _, kind in F.Kinds do
			t.check(kind .. " has a label", type(F.KindLabels[kind]) == "string")
			t.check(kind .. " has a chip label of at most 7 characters", type(F.ChipLabels[kind]) == "string" and #F.ChipLabels[kind] <= 7)
		end
	end
end
