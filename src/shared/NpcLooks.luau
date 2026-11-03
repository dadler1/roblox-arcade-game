--!nonstrict
-- What every walking NPC wears (card arcade-life-crowd, docs/cards/arcade-life-crowd.md). Pure data and logic, no instances,
-- so Lune can test it: RegularService applies a Look to a rig (partColors, scales, accessories).
--
--  * A look is stable: the same roster and seed give the same look on every server and every visit. It uses its own tiny
--    random generator (FNV-1a seed, xorshift), not Roblox's Random, so the result never depends on the engine.
--  * No outside assets: sleeves, shorts and shoes are R15 parts recoloured with palette tokens (VenuePalette), plus a few
--    size bands and catalog hats and back items. The only colours that are not palette tokens are the skin tones below.
--  * No two neighbours alike: rigs within two places of each other in the roster ring never share a top colour, an
--    accessory or a silhouette (headwear class and height band). Nobody wears an item twice, nobody wears a Legendary.
--
--   Look = { key, skinIndex, skin, top, sleeve ("short" | "long" | "raglan"), sleeveTone?, bottom, legs ("shorts" |
--            "trousers"), shoes, hat?, back?, height, width, head, walkSpeed, silhouette }

local Catalog = require(script.Parent.Catalog)
local VenuePalette = require(script.Parent.VenuePalette)

local NpcLooks = {}

-- Skin tones (a documented exception to the palette: realistic tones, not venue colours; docs/venue-palette.md "NPC skin").
-- palette-exempt-begin: NPC skin tones
NpcLooks.Skin = {
	Color3.fromRGB(240, 190, 140),
	Color3.fromRGB(150, 100, 70),
	Color3.fromRGB(255, 214, 170),
	Color3.fromRGB(205, 150, 110),
	Color3.fromRGB(110, 75, 55),
	Color3.fromRGB(250, 205, 165),
	Color3.fromRGB(232, 170, 128),
	Color3.fromRGB(88, 58, 42),
}
-- palette-exempt-end

-- Palette token names (never Cyan, Gold or a Semantic colour). Each must read against the Arcade carpet (spec: >= 1.6).
NpcLooks.Tops = { "Coral", "CoralDeep", "Magenta", "Pink", "Peach", "Sun", "Lime", "Purple", "Orange", "Lilac", "Pearl", "Blush", "Steel" }
NpcLooks.Bottoms = { "Violet", "Chain", "Rosewood", "RosewoodDark", "LilacDeep", "Steel" }
NpcLooks.Shoes = { "Pearl", "Coral", "Sun", "Lime", "Magenta", "Peach", "Purple", "Steel" }
NpcLooks.Sleeves = { "short", "long", "raglan" }
NpcLooks.LegStyles = { "shorts", "trousers" }
NpcLooks.Heights = { low = 0.94, mid = 1.0, tall = 1.05 }
NpcLooks.HeightBands = { "low", "mid", "tall" }
NpcLooks.Widths = { 0.95, 1.0, 1.05 }
NpcLooks.Heads = { 0.95, 1.0 }

-- The tokens that count as an accent (a loud colour): an outfit holds at most MaxAccents of them.
NpcLooks.Accents = { Magenta = true, Coral = true, Peach = true, Pink = true, Lime = true, Sun = true, Purple = true, Orange = true }

NpcLooks.Defaults = {
	Seed = 1103,
	ExtraRarities = { Common = true, Rare = true },
	Mix = { hat = 7, back = 5, both = 4, none = 2 }, -- headwear classes of 18 extras (scaled to the count)
	MaxPerTop = 2, -- one top colour on at most this many walkers
	MaxAccents = 2,
	NeighbourRing = 2, -- places either side in the roster ring that must differ
	WalkSpeedMin = 8.5,
	WalkSpeedMax = 11,
	NamedWalkSpeed = 10,
	Attempts = 100,
}

-- A tiny deterministic random generator ---------------------------------------------------------------------------

-- FNV-1a over a string, kept inside 32 bits without losing precision (h * 16777619 = (h % 256) * 2^24 + h * 403 mod 2^32).
local function fnv1a(text: string): number
	local h = 2166136261
	for i = 1, #text do
		h = bit32.bxor(h, string.byte(text, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return h
end
NpcLooks.hash = fnv1a

local Rng = {}
Rng.__index = Rng

local function newRng(seedText: string)
	local state = fnv1a(seedText)
	if state == 0 then
		state = 1
	end
	local rng = setmetatable({ state = state }, Rng)
	for _ = 1, 4 do
		rng:next()
	end
	return rng
end

NpcLooks.newRng = newRng -- (below the class: assigned after both exist)

function Rng:next(): number
	local x = self.state
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	self.state = x
	return x / 4294967296
end

function Rng:int(lo: number, hi: number): number
	return lo + math.floor(self:next() * (hi - lo + 1))
end

function Rng:shuffled(list: { any }): { any }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = self:int(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

-- Rules ---------------------------------------------------------------------------------------------------------

-- Are two places in a ring of `count` neighbours (within `ring` places of each other)?
function NpcLooks.neighbours(i: number, j: number, count: number, ring: number?): boolean
	if i == j then
		return false
	end
	local d = math.abs(i - j)
	return math.min(d, count - d) <= (ring or NpcLooks.Defaults.NeighbourRing)
end

local function headwearClass(hat: string?, back: string?): string
	if hat and back then
		return "both"
	elseif hat then
		return "hat"
	elseif back then
		return "back"
	end
	return "none"
end

local function heightBand(height: number): string
	for _, band in NpcLooks.HeightBands do
		if math.abs(NpcLooks.Heights[band] - height) < 0.001 then
			return band
		end
	end
	return "mid"
end

-- Two looks that must not stand next to each other: the same top colour, a shared accessory or the same silhouette.
function NpcLooks.conflict(a: any, b: any): boolean
	if a.top == b.top then
		return true
	end
	if a.silhouette == b.silhouette then
		return true
	end
	if (a.hat and a.hat == b.hat) or (a.back and a.back == b.back) or (a.hat and a.hat == b.back) or (a.back and a.back == b.hat) then
		return true
	end
	return false
end

local function accentCount(top: string, sleeve: string, sleeveTone: string?, shoes: string): number
	local n = 0
	for _, token in { top, if sleeve == "raglan" then sleeveTone else nil, shoes } do
		if NpcLooks.Accents[token] then
			n += 1
		end
	end
	return n
end

-- The items an extra may wear: a Hat or Back from the catalog with a model, not a placeholder, not seasonal and of an
-- allowed rarity (never Legendary unless the options allow it), sorted by id.
function NpcLooks.itemPool(kind: string, allowed: { [string]: boolean }, taken: { [string]: boolean }): { string }
	local out = {}
	for _, item in Catalog.Items do
		if item.kind == kind and item.model and not item.test and not item.season and allowed[item.rarity] and not taken[item.id] then
			table.insert(out, item.id)
		end
	end
	table.sort(out)
	return out
end

local function dealClasses(count: number, mix: { [string]: number }, rng: any): { string }
	local total = 0
	for _, n in mix do
		total += n
	end
	local order = { "hat", "back", "both", "none" }
	local counts, used = {}, 0
	for _, c in order do
		counts[c] = math.floor((mix[c] or 0) * count / total)
		used += counts[c]
	end
	local k = 1
	while used < count do
		counts[order[k]] += 1
		used += 1
		k = k % #order + 1
	end
	local list = {}
	for _, c in order do
		for _ = 1, counts[c] do
			table.insert(list, c)
		end
	end
	return rng:shuffled(list)
end

-- Fills in a pinned (named) look: what the caller leaves out gets the plain default.
local function pinnedLook(entry: any, index: number, opts: any): any
	local pin = entry.pin
	local look = {
		key = entry.key,
		index = index,
		skinIndex = pin.skinIndex or 1,
		top = pin.top,
		sleeve = pin.sleeve or "long",
		sleeveTone = pin.sleeveTone,
		bottom = pin.bottom,
		legs = pin.legs or "trousers",
		shoes = pin.shoes,
		hat = pin.hat,
		back = pin.back,
		height = pin.height or 1.0,
		width = pin.width or 1.0,
		head = pin.head or 1.0,
		walkSpeed = pin.walkSpeed or opts.NamedWalkSpeed,
		named = true,
	}
	look.skin = NpcLooks.Skin[look.skinIndex]
	look.silhouette = headwearClass(look.hat, look.back) .. "/" .. heightBand(look.height)
	return look
end

-- One try at the whole roster. Returns the looks and whether every rule held.
local function attempt(roster: { any }, opts: any, tries: number, seed: string): ({ any }, boolean)
	local count = #roster
	local rng = newRng(("%s|%d"):format(seed, tries))
	local looks: { any } = {}
	local topUse: { [string]: number } = {}
	local bottomUse: { [string]: number } = {}
	local takenItems: { [string]: boolean } = {}
	local skinUse: { [number]: number } = {}
	local extras = 0
	for i, entry in roster do
		if entry.pin then
			local look = pinnedLook(entry, i, opts)
			looks[i] = look
			topUse[look.top] = (topUse[look.top] or 0) + 1
			bottomUse[look.bottom] = (bottomUse[look.bottom] or 0) + 1
			skinUse[look.skinIndex] = (skinUse[look.skinIndex] or 0) + 1
			if look.hat then
				takenItems[look.hat] = true
			end
			if look.back then
				takenItems[look.back] = true
			end
		else
			extras += 1
		end
	end

	-- Skin tones dealt as evenly as the roster allows: the least used tone first, ties by the shuffle.
	local skinOrder = rng:shuffled({ 1, 2, 3, 4, 5, 6, 7, 8 })
	local classes = dealClasses(extras, opts.Mix, rng)
	local sleeves = {}
	local legStyles = {}
	do
		local s = rng:shuffled(NpcLooks.Sleeves)
		local l = rng:shuffled(NpcLooks.LegStyles)
		for n = 1, extras do
			sleeves[n] = s[(n - 1) % #s + 1]
			legStyles[n] = l[(n - 1) % #l + 1]
			if n % #s == 0 then
				s = rng:shuffled(NpcLooks.Sleeves)
			end
			if n % #l == 0 then
				l = rng:shuffled(NpcLooks.LegStyles)
			end
		end
	end
	local hatPool = rng:shuffled(NpcLooks.itemPool("Hat", opts.ExtraRarities, takenItems))
	local backPool = rng:shuffled(NpcLooks.itemPool("Back", opts.ExtraRarities, takenItems))
	local ok = true

	local n = 0
	for i, entry in roster do
		if not entry.pin then
			n += 1
			local look: any = { key = entry.key, index = i, named = false }
			-- The tone used least so far.
			local bestSkin, bestUse = skinOrder[1], math.huge
			for _, s in skinOrder do
				if (skinUse[s] or 0) < bestUse then
					bestSkin, bestUse = s, skinUse[s] or 0
				end
			end
			skinUse[bestSkin] = (skinUse[bestSkin] or 0) + 1
			look.skinIndex, look.skin = bestSkin, NpcLooks.Skin[bestSkin]

			local class = classes[n]
			if class == "hat" or class == "both" then
				look.hat = table.remove(hatPool)
			end
			if class == "back" or class == "both" then
				look.back = table.remove(backPool)
			end
			if (class == "hat" or class == "both") and not look.hat or (class == "back" or class == "both") and not look.back then
				ok = false
			end

			-- A height band that does not repeat a neighbour's silhouette.
			local cls = headwearClass(look.hat, look.back)
			local bands = rng:shuffled(NpcLooks.HeightBands)
			local chosenBand = nil
			for _, band in bands do
				local sil = cls .. "/" .. band
				local clash = false
				for j, other in looks do
					if NpcLooks.neighbours(i, j, count, opts.NeighbourRing) and other.silhouette == sil then
						clash = true
						break
					end
				end
				if not clash then
					chosenBand = band
					break
				end
			end
			if not chosenBand then
				chosenBand = bands[1]
				ok = false
			end
			look.height = NpcLooks.Heights[chosenBand]
			look.silhouette = cls .. "/" .. chosenBand
			look.width = NpcLooks.Widths[rng:int(1, #NpcLooks.Widths)]
			look.head = NpcLooks.Heads[rng:int(1, #NpcLooks.Heads)]

			-- A top colour that is used least, within the per-colour cap, that no neighbour wears.
			local tops = rng:shuffled(NpcLooks.Tops)
			table.sort(tops, function(a, b)
				return (topUse[a] or 0) < (topUse[b] or 0)
			end)
			local chosenTop = nil
			for _, top in tops do
				local clash = (topUse[top] or 0) >= opts.MaxPerTop
				if not clash then
					for j, other in looks do
						if NpcLooks.neighbours(i, j, count, opts.NeighbourRing) and other.top == top then
							clash = true
							break
						end
					end
				end
				if not clash then
					chosenTop = top
					break
				end
			end
			if not chosenTop then
				chosenTop = tops[1]
				ok = false
			end
			look.top = chosenTop
			topUse[chosenTop] = (topUse[chosenTop] or 0) + 1

			look.sleeve = sleeves[n]
			look.legs = legStyles[n]

			-- The bottom: the least used base or surface token.
			local bottoms = rng:shuffled(NpcLooks.Bottoms)
			table.sort(bottoms, function(a, b)
				return (bottomUse[a] or 0) < (bottomUse[b] or 0)
			end)
			look.bottom = bottoms[1]
			bottomUse[look.bottom] = (bottomUse[look.bottom] or 0) + 1

			-- Raglan sleeves take a second top colour, shoes a third; at most MaxAccents loud colours in all.
			if look.sleeve == "raglan" then
				for _, tone in rng:shuffled(NpcLooks.Tops) do
					if tone ~= look.top and not NpcLooks.Accents[tone] then
						look.sleeveTone = tone
						break
					end
				end
				if not look.sleeveTone then
					look.sleeve = "long"
				end
			end
			look.shoes = nil
			for _, shoe in rng:shuffled(NpcLooks.Shoes) do
				if shoe ~= look.top and accentCount(look.top, look.sleeve, look.sleeveTone, shoe) <= opts.MaxAccents then
					look.shoes = shoe
					break
				end
			end
			if not look.shoes then
				look.shoes = "Pearl"
			end
			look.walkSpeed = math.floor((opts.WalkSpeedMin + rng:next() * (opts.WalkSpeedMax - opts.WalkSpeedMin)) * 10 + 0.5) / 10
			looks[i] = look
		end
	end

	-- Do the rules hold across the whole ring (the wrap-around included)?
	for i = 1, count do
		for j = i + 1, count do
			if NpcLooks.neighbours(i, j, count, opts.NeighbourRing) and NpcLooks.conflict(looks[i], looks[j]) then
				ok = false
			end
		end
	end
	return looks, ok
end

-- roster = { { key, pin = <look fields>? }, ... } in ring order (the named regulars first, then the extras by id).
-- Returns { [key] = Look }, and how many tries it took (a count above Attempts means the rules were relaxed).
function NpcLooks.assign(roster: { any }, seed: number?, overrides: any?): ({ [string]: any }, number)
	local opts = table.clone(NpcLooks.Defaults)
	for k, v in overrides or {} do
		opts[k] = v
	end
	local seedText = tostring(seed or opts.Seed)
	local best, bestTries = nil, 0
	for tries = 1, opts.Attempts do
		local looks, ok = attempt(roster, opts, tries, seedText)
		if ok then
			best, bestTries = looks, tries
			break
		end
		best = looks
	end
	if bestTries == 0 then
		bestTries = opts.Attempts + 1
	end
	local out = {}
	for _, look in best do
		out[look.key] = look
	end
	return out, bestTries
end

-- Applying a look ---------------------------------------------------------------------------------------------------

local function token(name: string): Color3
	local color = VenuePalette.color(name)
	assert(color, "not a palette token: " .. tostring(name))
	return color
end

-- The colour of each R15 body part for a look: { [partName] = Color3 }.
function NpcLooks.partColors(look: any): { [string]: Color3 }
	local top, bottom, shoes, skin = token(look.top), token(look.bottom), token(look.shoes), look.skin
	local sleeve = if look.sleeve == "raglan" and look.sleeveTone then token(look.sleeveTone) else top
	local out = { Head = skin, UpperTorso = top, LowerTorso = bottom }
	for _, side in { "Left", "Right" } do
		out[side .. "UpperArm"] = if look.sleeve == "raglan" then sleeve else top
		out[side .. "LowerArm"] = if look.sleeve == "short" then skin else sleeve
		out[side .. "Hand"] = skin
		out[side .. "UpperLeg"] = bottom
		out[side .. "LowerLeg"] = if look.legs == "shorts" then skin else bottom
		out[side .. "Foot"] = shoes
	end
	return out
end

-- The tokens a look uses, for the palette spec.
function NpcLooks.tokensOf(look: any): { string }
	local out = { look.top, look.bottom, look.shoes }
	if look.sleeve == "raglan" and look.sleeveTone then
		table.insert(out, look.sleeveTone)
	end
	return out
end

return NpcLooks
