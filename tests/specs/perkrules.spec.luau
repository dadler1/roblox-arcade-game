-- Cosmetic perks (PerkRules): the config is sound, the player's situation maps to one context, perks work only
-- where a kind says and never against a person, a kind counts once, values stay flat and capped.

local fs = require("@lune/fs")

return function(t)
	local PerkRules = t.load("src/shared/PerkRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local P = Config.Perks

	local function item(id, kind, perk, rarity)
		return { id = id, kind = kind, perk = perk, rarity = rarity or "Common" }
	end

	-- The config.
	do
		local problems = PerkRules.configProblems()
		t.equal("the perk config has no problems", #problems, 0)
		for _, problem in problems do
			t.check("config problem: " .. problem, false)
		end
		t.equal("ten kinds", #P.Order, 10)
		local count = 0
		for _ in P.Kinds do
			count += 1
		end
		t.equal("every kind is in the order", count, 10)
		for _, context in { "versus", "coop", "race", "mog", "tournament" } do
			t.check(context .. " is a never-context", table.find(P.NeverContexts, context) ~= nil)
		end
		for kind, def in P.Kinds do
			for _, context in P.NeverContexts do
				t.check(kind .. " does not work in " .. context, table.find(def.contexts, context) == nil)
			end
		end
	end

	-- contextFor: worst situation first.
	do
		t.equal("nothing is the hub", PerkRules.contextFor({}), "hub")
		t.equal("seated", PerkRules.contextFor({ seated = true }), "seated")
		t.equal("in a game", PerkRules.contextFor({ inGame = true, seated = true }), "game")
		t.equal("in a solo game", PerkRules.contextFor({ inGame = true, mode = "solo" }), "solo")
		t.equal("in a versus game", PerkRules.contextFor({ inGame = true, mode = "versus" }), "versus")
		t.equal("a mog beats a game", PerkRules.contextFor({ mog = true, inGame = true }), "mog")
		t.equal("a tournament beats a mog", PerkRules.contextFor({ tournament = true, mog = true }), "tournament")
		t.equal("a tournament entrant in the hub", PerkRules.contextFor({ tournament = true }), "tournament")
		t.equal("a missing state is off", PerkRules.contextFor(nil), "off")
		t.equal("an unknown mode is a plain game", PerkRules.contextFor({ inGame = true, mode = "x" }), "game")
	end

	-- worn: each kind once, in rack order, pet hat and back only.
	do
		local pup = item("A", "Pet", "walk")
		local hat = item("B", "Hat", "walk")
		local back = item("C", "Back", "friendFinder")
		local worn = PerkRules.worn({ pup, hat, back })
		t.equal("two kinds from three items", #worn, 2)
		t.equal("walk first, in rack order", worn[1].kind, "walk")
		t.equal("the first item of a kind is kept", worn[1].item, "A")
		t.equal("friendFinder second", worn[2].kind, "friendFinder")
		t.equal("no items, no kinds", #PerkRules.worn({}), 0)
		t.equal("an item without a perk gives none", #PerkRules.worn({ item("D", "Hat", nil) }), 0)
		t.equal("an unknown kind is ignored", #PerkRules.worn({ item("E", "Hat", "teleport") }), 0)
		t.equal("an emote cannot carry a perk", #PerkRules.worn({ item("F", "Emote", "walk") }), 0)
		t.equal("an animation cannot carry a perk", #PerkRules.worn({ item("G", "Animation", "walk") }), 0)
	end

	-- allowed and effective.
	do
		t.check("walk works in the hub", PerkRules.allowed("walk", "hub"))
		for _, context in { "seated", "game", "solo", "versus", "coop", "race", "mog", "tournament", "off" } do
			t.check("walk is off in " .. context, not PerkRules.allowed("walk", context))
		end
		t.check("a switched-off kind never works", not PerkRules.allowed("outfitSlot", "hub"))
		t.check("an unknown kind never works", not PerkRules.allowed("teleport", "hub"))
		for kind, def in P.Kinds do
			for _, context in P.NeverContexts do
				t.check(kind .. " never works in " .. context, not PerkRules.allowed(kind, context))
			end
			if not def.enabled then
				t.check(kind .. " is off while its card isn't built", not PerkRules.allowed(kind, "hub"))
			end
		end
		local worn = { item("A", "Pet", "walk"), item("B", "Hat", "friendFinder"), item("C", "Back", "fastReveal") }
		local hub = PerkRules.effective(worn, "hub")
		t.equal("walk is its value", hub.walk, P.Kinds.walk.value)
		t.check("friendFinder is on", hub.friendFinder ~= nil)
		t.check("fastReveal is on", hub.fastReveal ~= nil)
		local mog = PerkRules.effective(worn, "mog")
		t.check("nothing is on in a mog", next(mog) == nil)
		local tournament = PerkRules.effective(worn, "tournament")
		t.check("nothing is on for a tournament entrant", next(tournament) == nil)
		t.check("nothing is on while seated", next(PerkRules.effective(worn, "seated")) == nil)
	end

	-- A kind counts once, however many items carry it.
	do
		local two = { item("A", "Pet", "walk"), item("B", "Hat", "walk"), item("C", "Back", "walk") }
		t.equal("three walk items give one walk", PerkRules.effective(two, "hub").walk, P.Kinds.walk.value)
		t.equal("the multiplier is 1 plus one walk", PerkRules.walkMultiplier(two, "hub"), 1 + P.Kinds.walk.value)
	end

	-- Walk: the multiplier and the cap.
	do
		t.equal("no perk, no change", PerkRules.walkMultiplier({}, "hub"), 1)
		t.equal("a walk item outside the hub, no change", PerkRules.walkMultiplier({ item("A", "Hat", "walk") }, "mog"), 1)
		local mult = PerkRules.walkMultiplier({ item("A", "Hat", "walk") }, "hub")
		t.check("walk is a small share", mult > 1 and mult <= 1 + P.WalkCap + 1e-9)
		t.equal("walk speed in the hub", Config.Movement.WalkSpeed * mult, 16 * 1.06)
		t.check("sprint speed stays close to 27.56", math.abs(Config.Movement.SprintSpeed * mult - 27.56) < 1e-9)
	end

	-- Reveal time.
	do
		t.equal("no perk, the whole reveal", PerkRules.revealFactor({}, "hub"), 1)
		local quick = PerkRules.revealFactor({ item("A", "Pet", "fastReveal") }, "hub")
		t.check("a quicker reveal is shorter but not instant", quick < 1 and quick > 0.4)
		t.equal("a quicker reveal in a mog is the whole reveal", PerkRules.revealFactor({ item("A", "Pet", "fastReveal") }, "mog"), 1)
	end

	-- status: what is on and what is paused, and why.
	do
		local worn = { item("A", "Pet", "walk"), item("B", "Hat", "friendFinder"), item("C", "Back", "outfitSlot") }
		t.check("emoteSlot waits for a favourites bar", not P.Kinds.emoteSlot.enabled)
		local hub = PerkRules.status(worn, "hub")
		t.equal("two on in the hub", #hub.on, 2)
		t.equal("none paused in the hub", #hub.paused, 0)
		local mog = PerkRules.status(worn, "mog")
		t.equal("none on in a mog", #mog.on, 0)
		t.equal("two paused in a mog", #mog.paused, 2)
		t.equal("the reason names aura battles", mog.paused[1].reason, "Off in aura battles")
		local tournament = PerkRules.status(worn, "tournament")
		t.equal("the reason names tournaments", tournament.paused[1].reason, "Off in tournaments")
		t.equal("a kind that isn't built is in neither list", #hub.on + #hub.paused, 2)
	end

	-- Every kind has an icon in the client's icon set.
	do
		local source = fs.readFile("src/client/Icons.luau")
		for kind, def in P.Kinds do
			t.check(kind .. " icon '" .. def.icon .. "' is in Icons.luau", source:find("\n\t" .. def.icon .. " = {", 1, false) ~= nil)
		end
	end

	-- Copy.
	do
		for _, kind in P.Order do
			local copy = PerkRules.copy(kind)
			t.check(kind .. " has copy", copy ~= nil and copy.short ~= "" and copy.line ~= "" and copy.toast ~= "")
		end
		t.equal("unknown kind has no copy", PerkRules.copy("teleport"), nil)
	end

	-- The config check catches a bad config (a never-context, a banned word, a long toast).
	do
		local def = P.Kinds.walk
		local saved = def.contexts
		def.contexts = { "hub", "mog" }
		t.check("a perk in a mog is reported", #PerkRules.configProblems() > 0)
		def.contexts = saved
		local savedToast = def.toast
		def.toast = "A brand new boost"
		t.check("a banned word is reported", #PerkRules.configProblems() > 0)
		def.toast = "one two three four five six seven"
		t.check("a long toast is reported", #PerkRules.configProblems() > 0)
		def.toast = savedToast
		t.equal("the config is fine again", #PerkRules.configProblems(), 0)
	end

	-- The catalog: every perk item names a switched-on kind, and a kind sits on a Common once any item carries it.
	do
		local byKind, commons = {}, {}
		for _, entry in Catalog.Items do
			if entry.perk then
				byKind[entry.perk] = (byKind[entry.perk] or 0) + 1
				if entry.rarity == "Common" then
					commons[entry.perk] = true
				end
			end
		end
		for kind in byKind do
			t.check(kind .. " has a Common once any item carries it", commons[kind] == true)
		end
		t.equal("walk is on six items", byKind.walk, 6)
		t.equal("friendFinder is on three items", byKind.friendFinder, 3)
		t.equal("fastReveal is on three items", byKind.fastReveal, 3)
	end

	-- Pets only (R-0070): a retired item gives no perk; the perks on the 5 pets keep working.
	do
		local petPerks, retiredPerks = {}, {}
		for _, entry in Catalog.Items do
			if entry.perk then
				if entry.kind == "Pet" then
					table.insert(petPerks, entry)
				else
					table.insert(retiredPerks, entry)
				end
			end
		end
		t.equal("5 pets carry a perk", #petPerks, 5)
		for _, pet in petPerks do
			local worn = PerkRules.worn({ pet })
			t.check(pet.id .. ": its " .. pet.perk .. " perk still works", #worn == 1 and worn[1].kind == pet.perk)
		end
		t.check("some retired items carried a perk", #retiredPerks > 0)
		for _, entry in retiredPerks do
			t.equal(entry.id .. ": a retired " .. entry.kind .. " gives no perk", #PerkRules.worn({ entry }), 0)
		end
		t.equal("a retired hat worn with nothing else: walk speed 1", PerkRules.walkMultiplier({ Catalog.get("EspressoBeanie") }, "hub"), 1)
		local mixed = PerkRules.worn({ Catalog.get("EspressoBeanie"), Catalog.get("SprintPup") })
		t.check("a pet's walk perk counts, from the pet", #mixed == 1 and mixed[1].item == "SprintPup")
	end
end
