--!nonstrict
-- What every walking NPC wears (card arcade-life-crowd, docs/cards/arcade-life-crowd.md). Pure data and logic, no instances,
-- so Lune can test it: RegularService applies a Look to a rig (partColors, scales, accessories).
--
--  * A look is stable: the same roster and seed give the same look on every server and every visit. It uses its own tiny
--    random generator (FNV-1a seed, xorshift), not Roblox's Random, so the result never depends on the engine.
--  * Painted base: sleeves, shorts and shoes are R15 parts recoloured with palette tokens (VenuePalette), plus a few size
--    bands. That is also the fallback when a worn item fails to load. The only colours that are not palette tokens are the
--    skin tones below.
--  * Real-player wardrobe (card npc-real-looks, R-0072): each look also names a hair, a face, a shirt and pants from
--    Shared.NpcWardrobe (free Roblox-made items) and a presentation. Nobody wears a Catalog hat or back item (T3 retired them).
--  * No two neighbours alike: rigs within two places of each other in the roster ring never share a top colour, a hair, a
--    face, a shirt or a pair of pants. No two rigs share the same hair, shirt and pants set.
--
--   Look = { key, skinIndex, skin, presentation ("masculine" | "feminine"), top, sleeve ("short" | "long" | "raglan"),
--            sleeveTone?, bottom, legs ("shorts" | "trousers"), shoes, hair, face, shirt, pants (asset ids), height, width,
--            head, bodyType, proportion, walkSpeed, silhouette }

local NpcWardrobe = require(script.Parent.NpcWardrobe)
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
NpcLooks.BodyTypes = { 0, 0.2, 0.4 } -- HumanoidDescription.BodyTypeScale (0 to 1 is the engine range)
NpcLooks.Proportions = { 0, 0.25, 0.5 } -- HumanoidDescription.ProportionScale (0 to 1)

-- How the six named regulars present (the extras are dealt half and half).
NpcLooks.NamedPresentation = {
	PixelPete = "masculine",
	JoystickJo = "feminine",
	TicketTess = "feminine",
	ComboCarl = "masculine",
	RetroRae = "feminine",
	BonusBenny = "masculine",
}

-- The tokens that count as an accent (a loud colour): an outfit holds at most MaxAccents of them.
NpcLooks.Accents = { Magenta = true, Coral = true, Peach = true, Pink = true, Lime = true, Sun = true, Purple = true, Orange = true }

NpcLooks.Defaults = {
	Seed = 1103,
	MaxPerTop = 2, -- one top colour on at most this many walkers
	MaxAccents = 2,
	HairFootprint = 1.15, -- head widths: the widest a worn hair may be (the hat rule, WearScale.SceneryHatFootprint)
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

-- Two looks that must not stand next to each other: the same top colour, hair, face, shirt or pants.
function NpcLooks.conflict(a: any, b: any): boolean
	if a.top == b.top then
		return true
	end
	for _, field in { "hair", "face", "shirt", "pants" } do
		if a[field] ~= nil and a[field] == b[field] then
			return true
		end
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

-- Half the extras masculine and half feminine (the odd one out is dealt at random), in a shuffled order.
local function dealPresentation(count: number, rng: any): { string }
	local list = {}
	local first = if rng:next() < 0.5 then "masculine" else "feminine"
	local second = if first == "masculine" then "feminine" else "masculine"
	for n = 1, count do
		table.insert(list, if n % 2 == 1 then first else second)
	end
	return rng:shuffled(list)
end

-- Fills in a pinned (named) look: what the caller leaves out gets the plain default. A named regular's catalog hat and back item
-- (Shared.Regulars) are not worn by the walker any more: its hair is real hair.
local function pinnedLook(entry: any, index: number, opts: any): any
	local pin = entry.pin
	local look = {
		key = entry.key,
		index = index,
		skinIndex = pin.skinIndex or 1,
		presentation = NpcLooks.NamedPresentation[entry.key] or "masculine",
		top = pin.top,
		sleeve = pin.sleeve or "long",
		sleeveTone = pin.sleeveTone,
		bottom = pin.bottom,
		legs = pin.legs or "trousers",
		shoes = pin.shoes,
		height = pin.height or 1.0,
		width = pin.width or 1.0,
		head = pin.head or 1.0,
		bodyType = pin.bodyType or 0,
		proportion = pin.proportion or 0,
		walkSpeed = pin.walkSpeed or opts.NamedWalkSpeed,
		named = true,
	}
	look.skin = NpcLooks.Skin[look.skinIndex]
	return look
end

-- Hair, face, shirt and pants for every look, in ring order. Each pick is the least used item of the look's presentation that no
-- neighbour wears (the shuffle breaks ties). Returns whether every rule held.
local function dealWardrobe(looks: { any }, count: number, opts: any, rng: any): boolean
	local ok = true
	local use: { [string]: { [number]: number } } = { hair = {}, face = {}, shirt = {}, pants = {} }
	local pools = { hair = NpcWardrobe.Hair, face = NpcWardrobe.Faces, shirt = NpcWardrobe.Shirts, pants = NpcWardrobe.Pants }
	local sets: { [string]: boolean } = {}
	for i = 1, count do
		local look = looks[i]
		for _, slot in { "hair", "face", "shirt", "pants" } do
			local candidates = {}
			for _, item in rng:shuffled(NpcWardrobe.usable(pools[slot], look.presentation)) do
				table.insert(candidates, item)
			end
			table.sort(candidates, function(x, y)
				return (use[slot][x.id] or 0) < (use[slot][y.id] or 0)
			end)
			local chosen = nil
			for _, item in candidates do
				local clash = false
				for j = 1, i - 1 do
					if NpcLooks.neighbours(i, j, count, opts.NeighbourRing) and looks[j][slot] == item.id then
						clash = true
						break
					end
				end
				if not clash then
					chosen = item
					break
				end
			end
			if not chosen then
				chosen = candidates[1]
				ok = false
			end
			-- A pool with nothing usable left (every id failed to load): the walker keeps the painted look for that part.
			look[slot] = if chosen then chosen.id else nil
			if chosen then
				use[slot][chosen.id] = (use[slot][chosen.id] or 0) + 1
			end
		end
		local setKey = ("%s|%s|%s"):format(tostring(look.hair), tostring(look.shirt), tostring(look.pants))
		if sets[setKey] and look.hair and look.shirt and look.pants then
			ok = false
		end
		sets[setKey] = true
		look.silhouette = ("%s/%s"):format(tostring(look.hair), tostring(look.height))
	end
	return ok
end

-- One try at the whole roster. Returns the looks and whether every rule held.
local function attempt(roster: { any }, opts: any, tries: number, seed: string): ({ any }, boolean)
	local count = #roster
	local rng = newRng(("%s|%d"):format(seed, tries))
	local looks: { any } = {}
	local topUse: { [string]: number } = {}
	local bottomUse: { [string]: number } = {}
	local skinUse: { [number]: number } = {}
	local extras = 0
	for i, entry in roster do
		if entry.pin then
			local look = pinnedLook(entry, i, opts)
			looks[i] = look
			topUse[look.top] = (topUse[look.top] or 0) + 1
			bottomUse[look.bottom] = (bottomUse[look.bottom] or 0) + 1
			skinUse[look.skinIndex] = (skinUse[look.skinIndex] or 0) + 1
		else
			extras += 1
		end
	end

	-- Skin tones dealt as evenly as the roster allows: the least used tone first, ties by the shuffle.
	local skinOrder = rng:shuffled({ 1, 2, 3, 4, 5, 6, 7, 8 })
	local presentations = dealPresentation(extras, rng)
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
	local ok = true

	local n = 0
	for i, entry in roster do
		if not entry.pin then
			n += 1
			local look: any = { key = entry.key, index = i, named = false, presentation = presentations[n] }
			-- The tone used least so far.
			local bestSkin, bestUse = skinOrder[1], math.huge
			for _, s in skinOrder do
				if (skinUse[s] or 0) < bestUse then
					bestSkin, bestUse = s, skinUse[s] or 0
				end
			end
			skinUse[bestSkin] = (skinUse[bestSkin] or 0) + 1
			look.skinIndex, look.skin = bestSkin, NpcLooks.Skin[bestSkin]

			look.height = NpcLooks.Heights[NpcLooks.HeightBands[rng:int(1, #NpcLooks.HeightBands)]]
			look.width = NpcLooks.Widths[rng:int(1, #NpcLooks.Widths)]
			look.head = NpcLooks.Heads[rng:int(1, #NpcLooks.Heads)]
			look.bodyType = NpcLooks.BodyTypes[rng:int(1, #NpcLooks.BodyTypes)]
			look.proportion = NpcLooks.Proportions[rng:int(1, #NpcLooks.Proportions)]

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

	if not dealWardrobe(looks, count, opts, rng) then
		ok = false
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

-- The colour of each R15 body part for a look: { [partName] = Color3 }. With `clothed` true the look's worn shirt and pants (classic
-- clothing, drawn over the part colour, with see-through gaps) get skin under them like a real avatar, and the painted colour stays only for
-- a part whose item is missing or marked bad (the fallback of card npc-real-looks).
function NpcLooks.partColors(look: any, clothed: boolean?): { [string]: Color3 }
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
	if clothed then
		local shirt = look.shirt ~= nil and not NpcWardrobe.isBad(look.shirt)
		local pants = look.pants ~= nil and not NpcWardrobe.isBad(look.pants)
		for partName in out do
			local onTop = partName == "UpperTorso" or partName:find("Arm$") or partName:find("Hand$")
			if (shirt and onTop) or (pants and not onTop and partName ~= "Head") then
				out[partName] = skin
			end
		end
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
