--!nonstrict
-- The Style (Customize) screen's filters and counts, as pure rules (so Lune tests them): which owned items show for the chosen
-- category and rarity, how many of each the player owns out of the whole catalog, the state the screen remembers between
-- openings, and the words for an empty list. With 150 items the screen needs a way to narrow the list and a count to chase
-- ("Pets 12 of 58"). The tiers are Config.Rarities (Common, Rare, Epic, Legendary); nothing here invents one.
-- Pets only (R-0070): Pets is the one category. Hats, back items, animations and emotes are retired: they stay in the inventory
-- but the screen neither lists nor counts them. The labels for the other kinds stay for old text and tests.

local Config = require(script.Parent.Config)

local CustomizeFilter = {}

CustomizeFilter.Kinds = { "Pet" }
CustomizeFilter.KindLabels = { Pet = "Pets", Hat = "Hats", Back = "Back items", Animation = "Animations", Emote = "Emotes" }
-- Shorter labels for the filter chips.
CustomizeFilter.ChipLabels = { Pet = "Pets", Hat = "Hats", Back = "Backs", Animation = "Moves", Emote = "Emotes" }

local function rarityRank(rarity: string): number
	return table.find(Config.Rarities, rarity) or 0
end

-- Owned and total item counts: overall, by kind and by rarity. `items` is Catalog.Items, `inventory` is { [id]: true }.
-- Items for a season that is not running count too: they are part of the catalog the player can own. Only the kinds in Kinds
-- count (pets only, R-0070), so a retired hat the player still owns is in no count.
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
		if k then
			out.all.total += 1
			k.total += 1
			if owned then
				out.all.owned += 1
				k.owned += 1
			end
			if r then
				r.total += 1
				if owned then
					r.owned += 1
				end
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

-- What the screen remembers while the game runs (a category, a rarity or all, and the perks switch). A bad value from an old
-- session or a catalog change falls back to "no filter"; the category is nil until it has been chosen once.
function CustomizeFilter.newState(): { kind: string?, rarity: string?, perkOnly: boolean }
	return { kind = nil, rarity = nil, perkOnly = false }
end

function CustomizeFilter.clean(state: any?): { kind: string?, rarity: string?, perkOnly: boolean }
	local out = CustomizeFilter.newState()
	if state and table.find(CustomizeFilter.Kinds, state.kind) then
		out.kind = state.kind
	end
	if state and table.find(Config.Rarities, state.rarity) then
		out.rarity = state.rarity
	end
	out.perkOnly = state ~= nil and state.perkOnly == true
	return out
end

-- The category shown when none has been chosen yet: the first one the player owns something in (Pets first), else Pets.
function CustomizeFilter.defaultKind(counts: any): string
	for _, kind in CustomizeFilter.Kinds do
		if counts.kind[kind] and counts.kind[kind].owned > 0 then
			return kind
		end
	end
	return CustomizeFilter.Kinds[1]
end

-- Owned and total counts for one category, by rarity (what the chips dim by), plus the category's own count.
function CustomizeFilter.kindCounts(items: { any }, inventory: { [string]: boolean }, kind: string)
	local out = { kind = { owned = 0, total = 0 }, rarity = {} }
	for _, rarity in Config.Rarities do
		out.rarity[rarity] = { owned = 0, total = 0 }
	end
	for _, item in items do
		if item.kind == kind then
			local owned = inventory[item.id] == true
			out.kind.total += 1
			if owned then
				out.kind.owned += 1
			end
			local r = out.rarity[item.rarity]
			if r then
				r.total += 1
				if owned then
					r.owned += 1
				end
			end
		end
	end
	return out
end

-- The owned items of the remembered category that pass the remembered filters, in screen order.
function CustomizeFilter.view(items: { any }, inventory: { [string]: boolean }, state: any): { any }
	local s = CustomizeFilter.clean(state)
	return CustomizeFilter.owned(items, inventory, s.kind or CustomizeFilter.Kinds[1], { rarity = s.rarity, perkOnly = s.perkOnly })
end

-- Lower-case names for sentences ("No Epic pets yet.").
CustomizeFilter.Nouns = { Pet = "pets", Hat = "hats", Back = "back items", Animation = "moves", Emote = "emotes" }

-- What an empty list says. `ownedInKind` is how many of the category the player owns with no filter at all.
-- Returns { line, showAll, spin }: showAll offers a button that clears the rarity and perk filters, spin one that opens the prize
-- wheels. A category the player owns nothing in is "no pets yet" however the filters are set (the filters are not the cause).
-- One short line and the buttons, because the window's text budget is 20 words.
function CustomizeFilter.emptyCopy(state: any, ownedInKind: number)
	local s = CustomizeFilter.clean(state)
	local noun = CustomizeFilter.Nouns[s.kind or CustomizeFilter.Kinds[1]]
	if ownedInKind <= 0 then
		return { line = ("No %s yet! Spin to win one."):format(noun), showAll = false, spin = true }
	end
	local words = {}
	if s.rarity then
		table.insert(words, s.rarity)
	end
	if s.perkOnly then
		table.insert(words, "perk")
	end
	table.insert(words, noun)
	return { line = ("No %s yet."):format(table.concat(words, " ")), showAll = true, spin = true }
end

-- How many of the category are still to win, when the list is the whole category (no rarity or perk filter): the "more to find"
-- tile at the end. 0 when nothing is left, or when a filter is on (the tile would count items the filter hides).
function CustomizeFilter.toFind(kindCount: { owned: number, total: number }, state: any): number
	local s = CustomizeFilter.clean(state)
	if s.rarity or s.perkOnly then
		return 0
	end
	return math.max(0, kindCount.total - kindCount.owned)
end

-- "12/58" for a { owned, total } count (digits, not words: the window's text budget counts words).
function CustomizeFilter.countText(count: { owned: number, total: number }): string
	return ("%d/%d"):format(count.owned, count.total)
end

return CustomizeFilter
