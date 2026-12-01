--!nonstrict
-- The Pet Book's rules as pure maths (card pet-book, R-0070, docs/ui/pet-book.md), so Lune tests them: which pets each section lists,
-- the counts for the rail and the header ("N of T", T read from the Catalog), where a pet comes from, which pets are new this session,
-- the rows to draw for a scroll position (lazy icons), the fixed canvas height, what a tap does, the section the book reopens on and
-- the empty line. No Instances. Every number and word is Config.PetBook, Config.Season, Config.Wheels or Config.Aura.

local Config = require(script.Parent.Config)

local PetBook = {}

-- The rail, top to bottom: Mine (every pet you own) and one section for each tier.
PetBook.Sections = { "Mine", "Common", "Rare", "Epic", "Legendary" }

-- Is this item a pet the book lists? Retired items (hats, back items, moves, emotes; R-0070) are in no section and no count.
function PetBook.isListed(item: any): boolean
	return type(item) == "table" and item.kind == "Pet" and item.retired ~= true
end

-- Every listed pet, in Catalog order.
function PetBook.pets(items: { any }): { any }
	local out = {}
	for _, item in items do
		if PetBook.isListed(item) then
			table.insert(out, item)
		end
	end
	return out
end

-- T of "N of T": how many pets there are to collect. Counted from the Catalog, never typed here.
function PetBook.total(items: { any }): number
	return #PetBook.pets(items)
end

local function rarityRank(rarity: string): number
	return table.find(Config.Rarities, rarity) or 0
end

-- The cards of one section, in book order. A rarity section lists every pet of that tier in Catalog order (an owned card and a dark
-- shape keep their place, so a won pet fills its slot). Mine lists the owned pets only: the worn pet first, then the rarest, then
-- by name. Each entry is { item, owned }. `equippedId` only orders Mine.
function PetBook.entries(items: { any }, inventory: { [string]: boolean }, section: string, equippedId: string?): { any }
	local out = {}
	if section == "Mine" then
		for _, item in PetBook.pets(items) do
			if inventory[item.id] == true then
				table.insert(out, { item = item, owned = true })
			end
		end
		table.sort(out, function(a, b)
			local aw, bw = a.item.id == equippedId, b.item.id == equippedId
			if aw ~= bw then
				return aw
			end
			local ar, br = rarityRank(a.item.rarity), rarityRank(b.item.rarity)
			if ar ~= br then
				return ar > br
			end
			if a.item.name ~= b.item.name then
				return a.item.name < b.item.name
			end
			return a.item.id < b.item.id
		end)
		return out
	end
	for _, item in PetBook.pets(items) do
		if item.rarity == section then
			table.insert(out, { item = item, owned = inventory[item.id] == true })
		end
	end
	return out
end

-- Owned and total pets: overall (`mine` is the owned count, `owned` and `total` the header's N and T) and for each tier.
function PetBook.counts(items: { any }, inventory: { [string]: boolean })
	local out = { owned = 0, total = 0, rarity = {} }
	for _, rarity in Config.Rarities do
		out.rarity[rarity] = { owned = 0, total = 0 }
	end
	for _, item in PetBook.pets(items) do
		local own = inventory[item.id] == true
		out.total += 1
		if own then
			out.owned += 1
		end
		local r = out.rarity[item.rarity]
		if r then
			r.total += 1
			if own then
				r.owned += 1
			end
		end
	end
	out.mine = out.owned
	return out
end

-- Where a pet comes from, as one key (the source mark on a dark card). `starter`: the free pet. `season`: a pet of the running, open
-- season. `wheels`: a ticket-wheel pet (no season, not the starter, a wheel gives odds to its tier). `unknown`: anything else (a pet
-- no pool gives yet, one of a closed season, a test item), so the book never says "limited" or "soon". `cfg` is for specs.
function PetBook.sourceOf(item: any, cfg: any?): string
	local c = cfg or Config
	if type(item) ~= "table" or item.retired == true or item.test == true then
		return "unknown"
	end
	if item.starter == true then
		return "starter"
	end
	if item.season ~= nil then
		if item.season == c.Season.id and c.Season.Open == true then
			return "season"
		end
		return "unknown"
	end
	for _, wheel in c.Wheels do
		if (wheel.odds[item.rarity] or 0) > 0 then
			return "wheels"
		end
	end
	return "unknown"
end

-- The words for a source key (the tag shown for a moment after a tap on a dark card). The season word is the season's own name.
-- `unknown` has no tag: the "?" mark is the answer.
function PetBook.sourceWord(key: string, cfg: any?): string?
	local c = cfg or Config
	if key == "season" then
		return c.Season.name
	end
	return c.PetBook.SourceWords[key]
end

-- The ids that came into the inventory after the first profile push: `prev` is the inventory before this push (nil before the first
-- push, so a profile's first load marks nothing). Only listed pets. Sorted, so the result is stable.
function PetBook.newIds(prev: { [string]: boolean }?, nextInventory: { [string]: boolean }, items: { any }?): { string }
	local out = {}
	if prev == nil then
		return out
	end
	local listed = nil
	if items then
		listed = {}
		for _, item in PetBook.pets(items) do
			listed[item.id] = true
		end
	end
	for id, owned in nextInventory do
		if owned == true and prev[id] ~= true and (listed == nil or listed[id] == true) then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- The rows of a `count`-card section that must be drawn. Row sizes come from Config.PetBook (or `p`). Returns the first and the last
-- card index (1-based) of the rows in view plus `Overscan` rows each side; (1, 0) when there are no cards.
function PetBook.visibleRange(count: number, columns: number, canvasY: number, viewH: number, p: any?): (number, number)
	local cfg = p or Config.PetBook
	if count <= 0 or columns <= 0 then
		return 1, 0
	end
	local rowH = cfg.CardHeight + cfg.Gap
	local rows = math.ceil(count / columns)
	local first = math.floor(math.max(0, canvasY) / rowH) + 1 -- the row holding the top edge
	local last = math.ceil((math.max(0, canvasY) + viewH) / rowH) -- the row holding the bottom edge
	first = math.clamp(first - cfg.Overscan, 1, rows)
	last = math.clamp(last + cfg.Overscan, 1, rows)
	return (first - 1) * columns + 1, math.min(count, last * columns)
end

-- The fixed canvas height of a section: its rows of cards and the gaps between them, so the scroll bar never jumps while cards build.
function PetBook.canvasHeight(count: number, columns: number, p: any?): number
	local cfg = p or Config.PetBook
	if count <= 0 or columns <= 0 then
		return 0
	end
	local rows = math.ceil(count / columns)
	return rows * cfg.CardHeight + (rows - 1) * cfg.Gap
end

-- What a tap on a card does. The server toggles (EquipRules), so `equip` and `unequip` both fire the Equip remote with the id.
function PetBook.tapAction(owned: boolean, worn: boolean, pending: boolean): string
	if pending then
		return "wait"
	end
	if not owned then
		return "none"
	end
	if worn then
		return "unequip"
	end
	return "equip"
end

-- The section to open on: the one remembered this session if it is a section, else Mine for a player who owns more than the starter pet
-- and Common for one who owns only that.
function PetBook.clean(remembered: any?, ownedCount: number): string
	if type(remembered) == "string" and table.find(PetBook.Sections, remembered) then
		return remembered
	end
	return if ownedCount > 1 then "Mine" else "Common"
end

-- The line and the button for an empty Mine section (a fixture profile or a broken one: a real profile owns the starter pet).
-- nil for any section that has cards. The button opens the wheel menu, never the shop.
function PetBook.emptyCopy(section: string, ownedCount: number): { line: string, button: string }?
	if section == "Mine" and ownedCount <= 0 then
		return { line = Config.PetBook.EmptyLine, button = Config.PetBook.EmptyButton }
	end
	return nil
end

-- "loading" before the first profile push (placeholder cards, no count), else "ready".
function PetBook.phase(loaded: boolean): string
	return if loaded then "ready" else "loading"
end

-- The aura number on an owned card: one decimal and a unit ("1.2/min").
function PetBook.rateText(rate: number): string
	return string.format(Config.PetBook.RateFormat, rate)
end

-- The header words: "12 of 58".
function PetBook.headerText(owned: number, total: number): string
	return string.format("%d of %d", owned, total)
end

return PetBook
