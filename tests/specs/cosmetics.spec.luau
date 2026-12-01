-- Equip rules: only owned items equip, emotes have no slot, one item per
-- slot, re-equipping unequips, animation slots, and what a fresh character
-- gets.

return function(t)
	local EquipRules = t.load("src/server/EquipRules.luau")

	local items = {
		Pup = { id = "Pup", kind = "Pet", rarity = "Common" },
		Cap = { id = "Cap", kind = "Hat", rarity = "Common" },
		Crown = { id = "Crown", kind = "Hat", rarity = "Rare" },
		Wave = { id = "Wave", kind = "Emote", rarity = "Common" },
		Strut = { id = "Strut", kind = "Animation", rarity = "Rare", slot = "walk" },
	}
	local inventory = { Pup = true, Cap = true, Crown = true, Wave = true, Strut = true }

	do
		local equipped: { [string]: string } = {}
		local result = EquipRules.toggle({}, equipped, items.Cap)
		t.equal("unowned can't equip", result, "notOwned")
		t.equal("unowned changes nothing", next(equipped), nil)
		t.equal("missing item can't equip", (EquipRules.toggle(inventory, equipped, nil)), "notOwned")
		t.equal("emotes have no slot", (EquipRules.toggle(inventory, equipped, items.Wave)), "noSlot")
	end

	do
		local equipped: { [string]: string } = {}
		local result, slot = EquipRules.toggle(inventory, equipped, items.Cap)
		t.equal("hat equips", result, "equipped")
		t.equal("hat slot", slot, "Hat")
		EquipRules.toggle(inventory, equipped, items.Crown)
		t.equal("second hat replaces the first", equipped.Hat, "Crown")
		result = EquipRules.toggle(inventory, equipped, items.Crown)
		t.equal("re-equipping unequips", result, "unequipped")
		t.equal("slot is empty after unequipping", equipped.Hat, nil)
		local _, animSlot = EquipRules.toggle(inventory, equipped, items.Strut)
		t.equal("walk animation goes to Anim_walk", animSlot, "Anim_walk")
		t.equal("animation recorded", equipped.Anim_walk, "Strut")
	end

	do
		local equipped = { Pet = "Pup", Hat = "Gone", Back = "Cap", Anim_walk = "Strut" }
		local owned = { Pup = true, Strut = true }
		local apply = EquipRules.toApply(equipped, owned, function(id)
			return items[id]
		end)
		local bySlot = {}
		for _, entry in apply do
			bySlot[entry.slot] = entry.item.id
		end
		t.equal("owned pet applied", bySlot.Pet, "Pup")
		t.equal("owned animation applied", bySlot.Anim_walk, "Strut")
		t.equal("unknown id skipped", bySlot.Hat, nil)
		t.equal("unowned id skipped", bySlot.Back, nil)
	end

	-- Pets only (R-0070): a retired item is refused with no change and never put on; a pet still equips.
	do
		local retired = {
			OldCap = { id = "OldCap", kind = "Hat", rarity = "Common", retired = true },
			OldWave = { id = "OldWave", kind = "Emote", rarity = "Common", retired = true },
		}
		local owned = { Pup = true, OldCap = true, OldWave = true }
		local equipped: { [string]: string } = {}
		local result, slot = EquipRules.toggle(owned, equipped, retired.OldCap)
		t.equal("a retired hat is refused", result, "retired")
		t.equal("...with no slot", slot, nil)
		t.equal("...and no change", next(equipped), nil)
		t.equal("a retired emote is refused", (EquipRules.toggle(owned, equipped, retired.OldWave)), "retired")
		t.equal("an unowned retired item is not owned", (EquipRules.toggle({}, equipped, retired.OldCap)), "notOwned")
		t.equal("a pet still equips", (EquipRules.toggle(owned, equipped, items.Pup)), "equipped")
		local apply = EquipRules.toApply({ Pet = "Pup", Hat = "OldCap" }, owned, function(id)
			return items[id] or retired[id]
		end)
		t.equal("only the pet is put on", #apply, 1)
		t.equal("...the pet", apply[1] and apply[1].slot, "Pet")

		-- The real catalog: every owned non-pet is refused.
		local Catalog = t.load("src/shared/Catalog.luau")
		local all = {}
		for _, entry in Catalog.Items do
			all[entry.id] = true
		end
		for _, entry in Catalog.Items do
			if entry.kind ~= "Pet" then
				local r = EquipRules.toggle(all, {}, entry)
				if r ~= "retired" then
					t.check(entry.id .. " (" .. entry.kind .. ") is refused", false)
				end
			end
		end
	end
end
