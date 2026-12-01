--!nonstrict
-- Equip rules: equipping and unequipping owned cosmetics, one item per slot,
-- and what to put on a fresh character. Pure, so Lune can test it.
-- CosmeticService applies the results to characters. A retired item (R-0070: every non-pet) is never equipped or put on.

local Catalog = require(game.ReplicatedStorage.Shared.Catalog)

local EquipRules = {}

export type ToggleResult = "notOwned" | "retired" | "noSlot" | "equipped" | "unequipped"

-- Equips `item`, or unequips it when it's already equipped. Returns what
-- happened and the slot it changed. A retired item is refused ("retired"): the caller drops the request with no error.
function EquipRules.toggle(inventory: { [string]: boolean }, equipped: { [string]: string }, item: any?): (ToggleResult, string?)
	if not item or inventory[item.id] ~= true then
		return "notOwned", nil
	end
	if item.retired == true then
		return "retired", nil
	end
	local slot = Catalog.slotFor(item)
	if not slot then
		return "noSlot", nil
	end
	if equipped[slot] == item.id then
		equipped[slot] = nil
		return "unequipped", slot
	end
	equipped[slot] = item.id
	return "equipped", slot
end

-- The slot/item pairs to put on a character, skipping ids that aren't in
-- the catalog, aren't owned or are retired.
function EquipRules.toApply(equipped: { [string]: string }, inventory: { [string]: boolean }, getItem: (string) -> any?): { { slot: string, item: any } }
	local out = {}
	for slot, id in equipped do
		local item = getItem(id)
		if item and inventory[id] == true and item.retired ~= true then
			table.insert(out, { slot = slot, item = item })
		end
	end
	return out
end

return EquipRules
