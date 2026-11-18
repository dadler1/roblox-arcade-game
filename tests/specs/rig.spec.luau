--!nonstrict
-- The playtest rig's pure parts (R-0054, docs/cards/playtest-rig.md): the seed model (the same seed gives the same loop), the bot's
-- detectors (each fed a planted fault: a stuck state, an empty panel, an off-centre window, a console error, a softlock) and the
-- findings format. The engine runs are the rig's own (scripts/rig/run.py); nothing here needs Studio.

local Rig = require("../adapters/rig_common")
local Console = require("../../tools/rbxtest/studio/console")

local GAMES = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "FizzFloat" }

return function(t)
	t.tag("rig", "meta")

	t.test("the same seed gives the same plan, and the same numbers", function()
		for seed = 1, 20 do
			t.deepEqual("plan of seed " .. seed, Rig.plan(seed, GAMES), Rig.plan(seed, GAMES))
		end
		local a, b = Rig.prng(7), Rig.prng(7)
		for i = 1, 10 do
			t.equal("prng value " .. i, a.next(), b.next())
		end
		t.check(
			"seeds differ",
			Rig.plan(1, GAMES).steps[1].noise ~= Rig.plan(2, GAMES).steps[1].noise or Rig.plan(1, GAMES).steps[1].game ~= Rig.plan(2, GAMES).steps[1].game
		)
	end)

	t.test("a plan has the whole loop: play, spin, goals, gift, menus and sometimes a battle", function()
		local profiles = {}
		for seed = 1, 10 do
			local plan = Rig.plan(seed, GAMES)
			profiles[plan.profile] = true
			local kinds = {}
			local games = {}
			for _, step in plan.steps do
				kinds[step.kind] = (kinds[step.kind] or 0) + 1
				if step.kind == "play" then
					t.check(("seed %d plays a known game (%s)"):format(seed, step.game), table.find(GAMES, step.game) ~= nil)
					t.check(("seed %d plays no game twice"):format(seed), games[step.game] == nil)
					games[step.game] = true
					t.check("a game is played 3 to 7 s", step.seconds >= 3 and step.seconds <= 7)
				end
			end
			t.check(("seed %d plays 2 or 3 cabinets"):format(seed), (kinds.play or 0) >= 2 and (kinds.play or 0) <= 3)
			t.check(
				("seed %d spins, claims goals and the gift, opens the menus"):format(seed),
				kinds.spin == 1 and kinds.goals == 1 and kinds.gift == 1 and kinds.menus == 1
			)
			t.equal(("seed %d: a battle on even seeds only"):format(seed), (kinds.mog or 0) == 1, seed % 2 == 0)
			t.equal("the tickets follow the profile", plan.tickets, Rig.PROFILE_TICKETS[plan.profile])
		end
		t.check("seeds 1 to 10 cover new, mid and rich starts", profiles.new and profiles.mid and profiles.rich)
	end)

	t.test("seed lists parse", function()
		t.deepEqual("range", Rig.parseSeeds("1-5"), { 1, 2, 3, 4, 5 })
		t.deepEqual("list", Rig.parseSeeds("1,3,7"), { 1, 3, 7 })
		t.deepEqual("mixed", Rig.parseSeeds("2, 4-5"), { 2, 4, 5 })
		t.deepEqual("single", Rig.parseSeeds("9"), { 9 })
	end)

	-- Detectors: a planted fault is reported, a healthy state is not -------------------------------------------------

	t.test("stuck: no progress for 20 s is reported", function()
		t.equal("healthy", #Rig.detectStuck("sit", 100, 110), 0)
		local found = Rig.detectStuck("play Snake", 100, 125)
		t.equal("planted", #found, 1)
		t.equal("kind", found[1].kind, "stuck")
		t.check(
			"it names the step and the wait",
			string.find(found[1].detail, "play Snake", 1, true) ~= nil and string.find(found[1].detail, "25 s", 1, true) ~= nil
		)
	end)

	t.test("softlock: seated or InGame after a stand-up, a dead or frozen character", function()
		t.equal("healthy", #Rig.detectSoftlock("stand", { expectSeated = false, seated = false, inGame = false, health = 100, walkSpeed = 16 }), 0)
		t.equal(
			"seated while expected free",
			Rig.detectSoftlock("stand", { expectSeated = false, seated = true, health = 100, walkSpeed = 16 })[1].kind,
			"softlock"
		)
		t.equal("InGame left on", #Rig.detectSoftlock("stand", { expectSeated = false, seated = false, inGame = true, health = 100, walkSpeed = 16 }), 1)
		t.equal("not seated when expected", #Rig.detectSoftlock("sit", { expectSeated = true, seated = false, health = 100, walkSpeed = 16 }), 1)
		t.equal("WalkSpeed 0", #Rig.detectSoftlock("play", { health = 100, walkSpeed = 0 }), 1)
		t.equal("platform stand", #Rig.detectSoftlock("play", { health = 100, walkSpeed = 16, platformStand = true }), 1)
	end)

	t.test("empty panel: a big window with nothing in it is reported", function()
		t.equal("healthy", #Rig.detectEmptyPanel({ name = "Shop", w = 300, h = 400, texts = 6, images = 2, buttons = 3 }), 0)
		local found = Rig.detectEmptyPanel({ name = "Goals", w = 300, h = 400, texts = 0, images = 0, buttons = 1 })
		t.equal("planted", #found, 1)
		t.equal("kind and severity", found[1].kind .. "/" .. found[1].severity, "empty-panel/major")
		t.equal("a small chip is not a panel", #Rig.detectEmptyPanel({ name = "Chip", w = 60, h = 30, texts = 0, images = 0 }), 0)
		t.equal(
			"an empty banner of 440 x 75 is reported (the bot's first run showed one)",
			#Rig.detectEmptyPanel({ name = "Hud/Banner", w = 440, h = 75, texts = 0, images = 0, buttons = 0 }),
			1
		)
		t.equal(
			"one element in a huge panel is a minor",
			Rig.detectEmptyPanel({ name = "Help", w = 400, h = 300, texts = 1, images = 0, buttons = 0 })[1].severity,
			"minor"
		)
	end)

	t.test("off-centre: a window away from the screen centre and a label away from its button's centre", function()
		local viewport = { x = 750, y = 381 }
		t.equal("a centred window", #Rig.detectOffCentre({ { name = "Shop", kind = "window", cx = 375, cy = 190 } }, viewport), 0)
		local found = Rig.detectOffCentre({ { name = "Shop", kind = "window", cx = 410, cy = 190 } }, viewport)
		t.equal("a window 35 px right", #found, 1)
		t.check("it says which way", string.find(found[1].detail, "35 px right", 1, true) ~= nil)
		t.equal("a centred label", #Rig.detectOffCentre({ { name = "Buy", kind = "label", cx = 100, cy = 50, parentCx = 102, parentCy = 49 } }, viewport), 0)
		t.equal("a label 12 px low", #Rig.detectOffCentre({ { name = "Buy", kind = "label", cx = 100, cy = 62, parentCx = 100, parentCy = 50 } }, viewport), 1)
		t.equal("the tolerance can be set", #Rig.detectOffCentre({ { name = "Shop", kind = "window", cx = 410, cy = 190 } }, viewport, 50), 0)
	end)

	t.test("console: an error that is not on the allowlist is reported, an allowed one is not", function()
		local allow = { { pattern = "203785492", plain = true, kinds = { "Error" }, reason = "Rojo" } }
		local entries = {
			{ message = "ContentId 203785492 mismatch", kind = "Error" },
			{ message = "attempt to index nil with 'Visible'", kind = "Error" },
			{ message = "just info", kind = "Info" },
		}
		local found = Rig.detectConsole(entries, allow, Console.classify)
		t.equal("one finding", #found, 1)
		t.check("it quotes the error", string.find(found[1].detail, "attempt to index nil", 1, true) ~= nil)
		t.equal("severity", found[1].severity, "major")
	end)

	t.test("findings carry the id, the step and the screenshot", function()
		local row = Rig.finding(
			3,
			2,
			{ kind = "empty-panel", severity = "major", detail = "Goals (300x400) has no text and no image" },
			"menu goals",
			{ id = 312, ms = 1700000000000 }
		)
		t.equal("id", row.id, "bot-3-2")
		t.check("not ok", row.ok == false)
		t.equal("shot", row.shot.id, 312)
		t.check("detail names severity, kind and step", string.find(row.detail, "major empty-panel [menu goals]", 1, true) ~= nil)
		local seed = Rig.seedRow(3, { profile = "new" }, 1, 9, 41.2)
		t.check("a seed that finished is ok", seed.ok and seed.id == "bot-seed-3")
		t.check("a crash is not", not Rig.seedRow(3, { profile = "new" }, 0, 2, 5, "boom").ok)
		local summary = Rig.summarize({ seed, Rig.seedRow(4, { profile = "mid" }, 0, 9, 40, "boom"), row })
		t.equal("seeds", summary.seeds, 2)
		t.equal("crashes", summary.crashes, 1)
		t.equal("findings", summary.findings, 1)
		t.equal("by kind", summary.byKind["empty-panel"], 1)
	end)
end
