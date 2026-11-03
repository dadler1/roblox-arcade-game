--!nonstrict
-- The Customize screen's filters and counts, as pure rules (so Lune tests them): which owned items show for a kind
-- and rarity filter, and how many of each kind and rarity the player owns out of the whole catalog. With 150 items
-- the screen needs a way to narrow the list and a count to chase ("Pets 12 of 58").

local Config = require(script.Parent.Config)

local CustomizeFilter = {}

CustomizeFilter.Kinds = { "Pet", "Hat", "Back", "Animation", "Emote" }
CustomizeFilter.KindLabels = { Pet = "Pets", Hat = "Hats", Back = "Back items", Animation = "Animations", Emote = "Emotes" }
-- Shorter labels for the filter chips.
CustomizeFilter.ChipLabels = { Pet = "Pets", Hat = "Hats", Back = "Backs", Animation = "Moves", Emote = "Emotes" }

local function rarityRank(rarity: string): number
	return table.find(Config.Rarities, rarity) or 0
end

-- Owned and total item counts: overall, by kind and by rarity. `items` is Catalog.Items, `inventory` is { [id]: true }.
-- Items for a season that is not running count too: they are part of the catalog the player can own.
function CustomizeFilter.counts(items: { any }, inventory: { [string]: boolean })
	local out = {
		all = { owned = 0, total = 0 },
		kind = {},
		rarity = {},
	}
	for _, kind in CustomizeFilter.Kinds do
		out.kind[kind] = { owned = 0, total = 0 }
	end
	for _, rarity in Config.Rarities do
		out.rarity[rarity] = { owned = 0, total = 0 }
	end
	for _, item in items do
		local owned = inventory[item.id] == true
		local k, r = out.kind[item.kind], out.rarity[item.rarity]
		out.all.total += 1
		if owned then
			out.all.owned += 1
		end
		if k then
			k.total += 1
			if owned then
				k.owned += 1
			end
		end
		if r then
			r.total += 1
			if owned then
				r.owned += 1
			end
		end
	end
	return out
end

-- The owned items of one kind that pass the filter, rarest first and then by name. filter: { rarity: string?,
-- perkOnly: boolean? } (the kind is chosen by the caller, because the screen draws a section per kind).
function CustomizeFilter.owned(items: { any }, inventory: { [string]: boolean }, kind: string, filter: any?): { any }
	local out = {}
	for _, item in items do
		if item.kind == kind and inventory[item.id] == true then
			local ok = true
			if filter and filter.rarity and item.rarity ~= filter.rarity then
				ok = false
			end
			if filter and filter.perkOnly and item.perk == nil then
				ok = false
			end
			if ok then
				table.insert(out, item)
			end
		end
	end
	table.sort(out, function(a, b)
		if a.rarity ~= b.rarity then
			return rarityRank(a.rarity) > rarityRank(b.rarity)
		end
		return a.name < b.name
	end)
	return out
end

-- The kinds whose section shows: just the chosen kind, or every kind when none is chosen.
function CustomizeFilter.visibleKinds(kind: string?): { string }
	if kind and table.find(CustomizeFilter.Kinds, kind) then
		return { kind }
	end
	return CustomizeFilter.Kinds
end

-- A chip toggles its filter: choosing the active value clears it.
function CustomizeFilter.toggle(current: string?, chosen: string): string?
	if current == chosen then
		return nil
	end
	return chosen
end

-- "12 of 58" for a { owned, total } count.
function CustomizeFilter.countText(count: { owned: number, total: number }): string
	return ("%d of %d"):format(count.owned, count.total)
end

return CustomizeFilter
