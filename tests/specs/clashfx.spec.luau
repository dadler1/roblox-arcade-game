-- The world effects of the aura timing clash (R-0043 P7, AC9): every effect id of the presentation table is built by ClashFx, sustained
-- emitters are held to the rarity's CosmeticFx cap, bursts to Showcase.MaxBurst, an entry flashes at most 3 times a second, the crowd's
-- reaction follows the outfit's variety, and the client builder (ClashStage) has a builder for every id.

local fs = require("@lune/fs")

return function(t)
	t.tag("aura", "ui")
	local ClashFx = t.load("src/shared/ClashFx.luau")
	local ClashShowcase = t.load("src/shared/ClashShowcase.luau")
	local CrowdMotion = t.load("src/shared/CrowdMotion.luau")
	local Config = t.load("src/shared/Config.luau")

	local RARITIES = { "Common", "Rare", "Epic", "Legendary" }

	-- every layer the table can ask for is a known effect (and so is built)
	local seen = {}
	local entries = 0
	for _, kind in ClashShowcase.Kinds do
		for _, beat in ClashShowcase.BeatsFor[kind] do
			for _, rarity in RARITIES do
				local entry = ClashShowcase.effectFor(kind, rarity, beat)
				entries += 1
				t.check(("%s %s %s has an entry"):format(kind, beat, rarity), entry ~= nil)
				for _, id in entry.layers do
					seen[id] = true
					t.check(("%s is a known effect (%s %s %s)"):format(id, kind, beat, rarity), ClashFx.Effects[id] ~= nil)
				end
				t.equal(("%s %s %s: every layer is known to the builder"):format(kind, beat, rarity), #ClashFx.layersOf(entry), #entry.layers)
				-- at most 3 flashes a second over the entry's own length (Roblox's photosensitivity limit)
				t.check(
					("%s %s %s: %d flashes in %.2f s is at most 3 a second"):format(kind, beat, rarity, ClashFx.flashesOf(entry), entry.seconds),
					ClashFx.flashesOf(entry) <= math.max(1, math.floor(3 * entry.seconds))
				)
			end
		end
	end
	t.equal("the table was walked: hat, back, pet entrance and the emote on two beats, four rarities each", entries, 20)
	for id in ClashFx.Effects do
		t.check(id .. " is used by the table", seen[id] == true)
	end

	-- caps
	for id, effect in ClashFx.Effects do
		for _, rarity in RARITIES do
			local rate = ClashFx.rateFor(id, rarity)
			t.check(
				("%s at %s emits at most the rarity's cap (%.1f of %d)"):format(id, rarity, rate, Config.CosmeticFx.MaxRate[rarity]),
				rate <= Config.CosmeticFx.MaxRate[rarity]
			)
			if effect.rate == nil then
				t.equal(id .. " has no sustained emitter", rate, 0)
			end
		end
		t.check(id .. " bursts stay inside Showcase.MaxBurst", ClashFx.countFor(id) <= Config.AuraClash.Showcase.MaxBurst)
	end
	t.equal("a Common item emits nothing sustained", ClashFx.rateFor("ThemeSparkle", "Common"), 0)
	t.equal("a Rare sparkle is the Rare cap", ClashFx.rateFor("ThemeSparkle", "Rare"), Config.CosmeticFx.MaxRate.Rare)
	t.check("an unknown effect emits nothing", ClashFx.rateFor("Nope", "Legendary") == 0 and ClashFx.countFor("Nope") == 0)

	-- colour: the rarity's own, gold for the gold effects
	for _, rarity in RARITIES do
		t.equal(rarity .. " effects take the rarity colour", ClashFx.colorFor("SparkleBurst", rarity), Config.RarityColors[rarity])
	end
	t.equal("the gold frame is gold at any rarity", ClashFx.colorFor("PlaqueGoldFrame", "Rare"), Config.RarityColors.Legendary)

	-- pet tricks
	t.equal("a Common pet hops", ClashFx.trickFor("PetHop"), "Hop")
	t.equal("a Legendary pet runs a lap", ClashFx.trickFor("PetLap"), "Orbit")
	t.equal("an Epic pet plays Twirl by default", ClashFx.trickFor("PetTrick"), "Twirl")
	t.equal("an Epic pet plays its own Nuzzle", ClashFx.trickFor("PetTrick", { "Wiggle", "Nuzzle" }), "Nuzzle")
	t.equal("an Epic pet with neither plays Twirl", ClashFx.trickFor("PetTrick", { "Wiggle" }), "Twirl")
	t.equal("a layer with no trick plays none", ClashFx.trickFor("HatGlint"), nil)
	for id, effect in ClashFx.Effects do
		if effect.trick then
			t.check(id .. "'s trick exists in PetMotion", Config.PetMotion.Tricks[effect.trick] ~= nil)
		end
	end

	-- the crowd follows the outfit's variety (spec table): 0 or 1 kinds clap, 2 cheer, 3 cheer and sign, 4 roar and flash pops
	local function look(n, rarity)
		local out = {}
		for i, kind in { "Hat", "Back", "Pet", "Emote" } do
			if i <= n then
				out[kind] = { id = kind .. "X", rarity = rarity or "Common" }
			end
		end
		return out
	end
	local expect = { [0] = "clap", [1] = "clap", [2] = "cheer", [3] = "cheer", [4] = "roar" }
	for n = 0, 4 do
		local c = ClashFx.crowdFor(look(n))
		t.equal(("variety %d counts"):format(n), c.variety, n)
		t.equal(("variety %d reaction"):format(n), c.cheer, expect[n])
		t.equal(("variety %d waves a sign only from 3"):format(n), c.sign, n >= 3)
		t.equal(("variety %d has flash pops only at 4"):format(n), c.flash, n >= 4)
		t.check(("the reaction %q is a crowd cheer"):format(c.cheer), CrowdMotion.cheerFor(c.cheer) ~= nil)
	end
	t.equal("nothing worn is a clap", ClashFx.crowdFor(nil).cheer, "clap")
	t.equal(
		"the crowd takes the highest worn rarity",
		ClashFx.topRarity({ Hat = { rarity = "Rare" }, Pet = { rarity = "Epic" }, Back = { rarity = "Common" } }),
		"Epic"
	)
	t.equal("the glowsticks take that rarity's colour", ClashFx.crowdFor(look(2, "Legendary")).color, Config.RarityColors.Legendary)
	t.equal("nothing worn has no top rarity", ClashFx.topRarity({}), nil)
	-- a bigger reaction is never smaller
	local last = 0
	for _, name in { "clap", "cheer", "roar" } do
		local c = CrowdMotion.cheerFor(name)
		t.check(name .. " is at least as big as the one below", c.strength > last)
		last = c.strength
	end

	-- the client builder: one builder per effect, the sweep never builds, and nothing reaches the server or the camera
	local stage = fs.readFile("src/client/ClashStage.luau")
	for id in ClashFx.Effects do
		t.check("ClashStage builds " .. id, string.find(stage, "BUILD." .. id, 1, true) ~= nil or string.find(stage, 'BUILD["' .. id .. '"]', 1, true) ~= nil)
	end
	t.check("ClashStage sends nothing to the server", string.find(stage, "FireServer", 1, true) == nil and string.find(stage, "InvokeServer", 1, true) == nil)
	t.check("ClashStage never moves the camera", string.find(stage, "CurrentCamera", 1, true) == nil)
	t.check("ClashStage never touches Humanoid movement", string.find(stage, "WalkSpeed", 1, true) == nil and string.find(stage, "MoveTo", 1, true) == nil)
end
