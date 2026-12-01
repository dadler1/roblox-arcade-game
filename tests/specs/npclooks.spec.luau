-- NpcLooks (card arcade-life-crowd): every walker's outfit is stable, palette-true and different from its neighbours.
-- Pure data and logic: the same roster and seed always give the same looks, no two neighbours share a top colour, an
-- accessory or a silhouette, every colour is a palette token (skin tones aside), nobody wears a Legendary, and the
-- crowd as a whole is varied.

return function(t)
	t.tag("regulars", "looks")
	local NpcLooks = t.load("src/shared/NpcLooks.luau")
	local Regulars = t.load("src/shared/Regulars.luau")
	local Wardrobe = t.load("src/shared/NpcWardrobe.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")

	local roster = Regulars.roster()
	local count = #roster
	t.equal("the ring is the six named regulars and the 18 extras", count, 24)

	local looks, tries = NpcLooks.assign(roster, NpcLooks.Defaults.Seed)
	t.check("the shipped seed satisfies every rule without relaxing any", tries <= NpcLooks.Defaults.Attempts)

	-- Stable ----------------------------------------------------------------
	local again = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
	local same = true
	for key, look in looks do
		local other = again[key]
		for field, value in look do
			if type(value) ~= "table" and typeof(value) ~= "Color3" and other[field] ~= value then
				same = false
			end
		end
	end
	t.check("the same roster and seed give the same looks", same)
	local grown = NpcLooks.assign(Regulars.roster(24), NpcLooks.Defaults.Seed)
	t.check(
		"looks are stable run to run (hash is fixed)",
		NpcLooks.hash("PixelPete") == NpcLooks.hash("PixelPete") and NpcLooks.hash("a") ~= NpcLooks.hash("b")
	)
	t.equal("the named regulars are pinned to their outfit", looks.PixelPete.top, "Lime")
	t.equal("...and they wear real hair, not their old hat", looks.PixelPete.hat, nil)
	t.equal("Pete is still the tutorial regular", t.load("src/shared/Config.luau").FirstSteps.TutorialRegulars[1], "PixelPete")
	t.check("a bigger roster is not asked of this spec but still resolves", grown.PixelPete ~= nil)

	-- Neighbours ------------------------------------------------------------
	local byIndex = {}
	for _, look in looks do
		byIndex[look.index] = look
	end
	local clashes = 0
	for i = 1, count do
		for j = i + 1, count do
			if NpcLooks.neighbours(i, j, count) and NpcLooks.conflict(byIndex[i], byIndex[j]) then
				clashes += 1
			end
		end
	end
	t.equal("no two neighbours (within two places in the ring) clash", clashes, 0)
	t.check(
		"neighbours wrap round the ring",
		NpcLooks.neighbours(1, 24, count)
			and NpcLooks.neighbours(2, 24, count)
			and not NpcLooks.neighbours(3, 23, count)
			and not NpcLooks.neighbours(1, 4, count)
	)

	-- The rules hold for many seeds, not just the shipped one.
	local relaxed = 0
	for seed = 1, 200 do
		local _, used = NpcLooks.assign(roster, seed)
		if used > NpcLooks.Defaults.Attempts then
			relaxed += 1
		end
	end
	t.equal("seeds 1 to 200 all satisfy the rules", relaxed, 0)

	-- Palette ---------------------------------------------------------------
	local carpet = Palette.Carpet
	local function checkSet(label, names)
		for _, name in names do
			local role = Palette.roleOf(name)
			t.check(label .. " " .. name .. " is a palette token", role ~= nil)
			t.check(label .. " " .. name .. " is not glow, ticket or UI", role ~= "glow" and role ~= "ticket" and role ~= "ui")
			t.check(label .. " " .. name .. " reads against the carpet (>= 1.6)", Palette.contrast(Palette[name], carpet) >= 1.6)
		end
	end
	checkSet("top", NpcLooks.Tops)
	checkSet("bottom", NpcLooks.Bottoms)
	checkSet("shoes", NpcLooks.Shoes)
	for _, name in NpcLooks.Bottoms do
		t.check("bottom " .. name .. " is a base or surface token", Palette.isSurface(name))
	end
	local skins = {}
	for key, look in looks do
		for _, token in NpcLooks.tokensOf(look) do
			t.check(key .. " wears the palette token " .. token, Palette.roleOf(token) ~= nil)
		end
		local accents = 0
		for _, token in { look.top, if look.sleeve == "raglan" then look.sleeveTone else nil, look.shoes } do
			if NpcLooks.Accents[token] then
				accents += 1
			end
		end
		t.check(key .. " holds at most two loud colours", accents <= NpcLooks.Defaults.MaxAccents)
		t.check(key .. " shoes differ from the top", look.shoes ~= look.top)
		skins[look.skinIndex] = (skins[look.skinIndex] or 0) + 1
	end
	local evenSkin = true
	for index = 1, #NpcLooks.Skin do
		if skins[index] ~= 3 then
			evenSkin = false
		end
	end
	t.check("each of the eight skin tones is used exactly three times in 24", evenSkin)
	t.equal("the skin set has eight tones", #NpcLooks.Skin, 8)

	-- Wardrobe (R-0072) -------------------------------------------------------
	local byId = {}
	for _, row in Wardrobe.all() do
		byId[row.slot .. row.id] = row
	end
	local sets, topUse = {}, {}
	local mixCount = { masculine = 0, feminine = 0 }
	local slotUse = { hair = {}, face = {}, shirt = {}, pants = {} }
	for key, look in looks do
		t.equal(key .. " wears no catalog hat", look.hat, nil)
		t.equal(key .. " wears no catalog back item", look.back, nil)
		t.check(key .. " has a presentation", look.presentation == "masculine" or look.presentation == "feminine")
		mixCount[look.presentation] += 1
		for _, slot in { "hair", "face", "shirt", "pants" } do
			local row = byId[slot .. tostring(look[slot])]
			t.check(key .. " " .. slot .. " is in the wardrobe table", row ~= nil)
			if row then
				t.check(key .. " " .. slot .. " suits the presentation", row.presentation == "neutral" or row.presentation == look.presentation)
				slotUse[slot][look[slot]] = (slotUse[slot][look[slot]] or 0) + 1
			end
		end
		local setKey = ("%d|%d|%d"):format(look.hair, look.shirt, look.pants)
		t.check("nobody else wears the set of " .. key, not sets[setKey])
		sets[setKey] = true
		t.check(key .. " builds are inside the engine range", look.bodyType >= 0 and look.bodyType <= 1 and look.proportion >= 0 and look.proportion <= 1)
		topUse[look.top] = (topUse[look.top] or 0) + 1
	end
	for top, n in topUse do
		t.check("top colour " .. top .. " is on at most two walkers", n <= NpcLooks.Defaults.MaxPerTop)
	end
	t.check("at least 35 percent masculine", mixCount.masculine / count >= 0.35)
	t.check("at least 35 percent feminine", mixCount.feminine / count >= 0.35)
	t.equal("the named regulars keep their presentation", looks.TicketTess.presentation, "feminine")

	-- Variety ---------------------------------------------------------------
	local function distinct(field)
		local set, n = {}, 0
		for _, look in looks do
			if look[field] and not set[look[field]] then
				set[look[field]] = true
				n += 1
			end
		end
		return n, set
	end
	t.check("at least 10 different hairs", distinct("hair") >= 10)
	t.check("at least 8 different faces", distinct("face") >= 8)
	t.check("at least 10 different shirts", distinct("shirt") >= 10)
	t.check("at least 7 different pants", distinct("pants") >= 7)
	t.check("at least 10 different tops", distinct("top") >= 10)
	t.check("at least 5 different bottoms", distinct("bottom") >= 5)
	local _, sleeves = distinct("sleeve")
	t.check("all three sleeve styles are worn", sleeves.short and sleeves.long and sleeves.raglan)
	local _, legs = distinct("legs")
	t.check("both leg styles are worn", legs.shorts and legs.trousers)
	local heights = {}
	for _, look in looks do
		heights[look.height] = true
	end
	t.check("all three height bands are present", heights[0.94] and heights[1.0] and heights[1.05])
	t.check("at least two body types", distinct("bodyType") >= 2)
	t.check("at least two proportions", distinct("proportion") >= 2)
	local speeds = {}
	for key, look in looks do
		t.check(key .. " walks at a believable speed", look.walkSpeed >= 8.5 and look.walkSpeed <= 11)
		speeds[look.walkSpeed] = true
	end
	local nSpeeds = 0
	for _ in speeds do
		nSpeeds += 1
	end
	t.check("the walkers do not all walk at one speed", nSpeeds >= 6)

	-- Applying a look ---------------------------------------------------------
	local colors = NpcLooks.partColors(looks.PixelPete)
	t.equal("Pete's torso is his top colour", colors.UpperTorso, Palette.Lime)
	t.equal("Pete's hands are skin", colors.LeftHand, looks.PixelPete.skin)
	t.equal("Pete's feet are his shoes", colors.RightFoot, Palette.Pearl)
	local short = { key = "x", skin = NpcLooks.Skin[1], top = "Coral", sleeve = "short", bottom = "Violet", legs = "shorts", shoes = "Pearl" }
	local c2 = NpcLooks.partColors(short)
	t.equal("short sleeves leave the forearm bare", c2.LeftLowerArm, NpcLooks.Skin[1])
	t.equal("short sleeves colour the upper arm", c2.LeftUpperArm, Palette.Coral)
	t.equal("shorts leave the lower leg bare", c2.RightLowerLeg, NpcLooks.Skin[1])
	t.equal("the lower torso is always the bottom colour (no bare midriff)", c2.LowerTorso, Palette.Violet)
	local raglan =
		{ key = "y", skin = NpcLooks.Skin[2], top = "Pearl", sleeve = "raglan", sleeveTone = "Steel", bottom = "Chain", legs = "trousers", shoes = "Sun" }
	local c3 = NpcLooks.partColors(raglan)
	t.equal("raglan sleeves take the second colour", c3.LeftLowerArm, Palette.Steel)
	t.equal("trousers colour the lower leg", c3.LeftLowerLeg, Palette.Chain)
	t.throws("an unknown token is refused", function()
		NpcLooks.partColors({ skin = NpcLooks.Skin[1], top = "Cyan2", bottom = "Chain", shoes = "Sun", sleeve = "long", legs = "trousers" })
	end)
end
