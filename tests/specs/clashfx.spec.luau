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

	-- the 3 Hz limit holds across the stage: an entry's flashes, the roar's pops and a Perfect burst share one limiter
	local function worst(times)
		local most = 0
		for _, t in times do
			local n = 0
			for _, u in times do
				if u >= t and u < t + 1 then
					n += 1
				end
			end
			most = math.max(most, n)
		end
		return most
	end
	local lim = ClashFx.newFlashLimiter()
	t.check("three flashes at once are taken", ClashFx.takeFlash(lim, 10, 3))
	t.check("a fourth in the same second is refused", not ClashFx.takeFlash(lim, 10.4, 1))
	t.check("a refused flash takes nothing", #lim.times == 3)
	t.check("a second later a flash is taken again", ClashFx.takeFlash(lim, 11, 1))
	t.check("an entry bigger than the limit is refused whole", not ClashFx.takeFlash(ClashFx.newFlashLimiter(), 0, 4))
	for _, rarity in RARITIES do
		for _, kind in ClashShowcase.Kinds do
			for _, beat in ClashShowcase.BeatsFor[kind] do
				local entry = ClashShowcase.effectFor(kind, rarity, beat)
				-- worst case: the entry's flashes, the roar's pops, a Perfect burst and a second player's entry all in the same moment
				local limiter, taken = ClashFx.newFlashLimiter(), {}
				local function ask(now, n)
					if ClashFx.takeFlash(limiter, now, n) then
						for _ = 1, n do
							table.insert(taken, now)
						end
					end
				end
				for _, id in ClashFx.layersOf(entry) do
					if ClashFx.Effects[id].flashes > 0 then
						ask(0, ClashFx.Effects[id].flashes)
					end
				end
				ask(0, 1)
				for _, at in ClashFx.PopTimes do
					ask(at, 1)
					ask(at + 0.1, 1)
				end
				t.check(
					("%s %s %s with pops and a Perfect burst: at most 3 flashes in any second (%d)"):format(kind, beat, rarity, worst(taken)),
					worst(taken) <= 3
				)
			end
		end
	end

	-- the client builder: one builder per effect, the sweep never builds, and nothing reaches the server or the camera
	local stage = fs.readFile("src/client/ClashStage.luau")
	for id in ClashFx.Effects do
		t.check("ClashStage builds " .. id, string.find(stage, "BUILD." .. id, 1, true) ~= nil or string.find(stage, 'BUILD["' .. id .. '"]', 1, true) ~= nil)
	end
	-- review fixes: flashes go through the limiter, the trick counter is module-wide (never restarts per match), the attribute is cleared
	t.check("ClashStage asks the shared flash limiter", string.find(stage, "ClashFx.takeFlash", 1, true) ~= nil)
	t.check(
		"the pet trick serial is module-wide",
		string.find(stage, "\nlocal trickSerial", 1, true) ~= nil and string.find(stage, "self.trickCounter", 1, true) == nil
	)
	t.check("destroy clears the ClashTrick attribute", string.find(stage, 'SetAttribute("ClashTrick", nil)', 1, true) ~= nil)
	local animator = fs.readFile("src/client/PetAnimator.client.luau")
	t.check(
		"the animator forgets a cleared ClashTrick",
		string.find(animator, "lastClashTrick = nil", 1, true) ~= nil and string.find(animator, "ask == nil", 1, true) ~= nil
	)
	t.check(
		"the rim pulse reads the neon colour once and restores it",
		string.find(stage, "self.rimBase == nil", 1, true) ~= nil and string.find(stage, "local base = neon.Color", 1, true) == nil
	)
	-- The cannon trail (card 94a379): the double's name is the server clone's, the trail is the winner's colour, short-lived and not in Calm.
	do
		local gold = Config.RarityColors.Legendary
		local spec = ClashFx.cannonTrail(gold, true)
		t.check("a trail is built in the colour it was given", spec ~= nil and spec.color == gold)
		t.check("...it lives under the particle lifetime cap", spec ~= nil and spec.lifetime > 0 and spec.lifetime <= Config.CosmeticFx.MaxLifetime)
		t.equal("Calm and Reduced Motion get no trail", ClashFx.cannonTrail(gold, false), nil)
		t.equal("no colour, no trail", ClashFx.cannonTrail(nil, true), nil)
		t.equal("the colour is not a string or a number", ClashFx.cannonTrail("gold" :: any, true), nil)
		local server = fs.readFile("src/server/MogService.luau")
		t.check("the server names its clone as the trail looks for it", string.find(server, 'clone.Name = "' .. ClashFx.StuntDoubleName .. '"', 1, true) ~= nil)
		t.check(
			"ClashStage builds the trail from ClashFx.cannonTrail",
			string.find(stage, "ClashFx.cannonTrail(self.cannonColor, self.tweens)", 1, true) ~= nil
		)
		t.check("...and disconnects what it watches at destroy", string.find(stage, "connection:Disconnect()", 1, true) ~= nil)
		-- the double lives in the server's clone folder, not in Workspace itself (review of 94a379: the first build watched the wrong place)
		t.check(
			"the server keeps its clones in the folder the trail watches",
			string.find(server, 'folder.Name = "' .. ClashFx.CloneFolderName .. '"', 1, true) ~= nil
		)
		t.check(
			"ClashStage watches that folder and not workspace children for the double",
			string.find(stage, "workspace:FindFirstChild(ClashFx.CloneFolderName)", 1, true) ~= nil
		)
		t.check("...and leaves another match's double alone (the range check)", string.find(stage, "ClashFx.CannonTrailRange", 1, true) ~= nil)
	end
	t.check("ClashStage sends nothing to the server", string.find(stage, "FireServer", 1, true) == nil and string.find(stage, "InvokeServer", 1, true) == nil)
	t.check("ClashStage never moves the camera", string.find(stage, "CurrentCamera", 1, true) == nil)
	t.check("ClashStage never touches Humanoid movement", string.find(stage, "WalkSpeed", 1, true) == nil and string.find(stage, "MoveTo", 1, true) == nil)
end
