-- The HUD corner marks (R-0052; docs/cards/hud-corner-marks.md): which door shows "!" or a tick. shared/CornerMarks holds the rules;
-- client/Gift, Quests, Main.client and Menus apply them. The last block guards the wiring and that no saved-data file is touched.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local Marks = t.load("src/shared/CornerMarks.luau")

	local function sourceOf(path)
		return (fs.readFile(path):gsub("\r\n", "\n"))
	end

	t.test("spin_never_marked", function()
		t.equal("spin has no mark", Marks.spin(), nil)
		-- ring full, empty, after a spend: the rule takes no input, so no state can raise one
		t.equal("spin has no mark with arguments", (Marks.spin(true, 10, 0)), nil)
	end)

	t.test("gift_bang_only_while_ready", function()
		t.equal("ready gives a bang", Marks.gift({ ready = true }), "bang")
		t.equal("ready and savable gives a bang", Marks.gift({ ready = true, canSave = true }), "bang")
		t.equal("claimed today gives nothing (no tick)", Marks.gift({ ready = false, claimedToday = true }), nil)
		t.equal("claimed and not ready gives nothing", Marks.gift({ claimedToday = true, ready = false, seen = true }), nil)
		t.equal("ready but saving is off gives nothing", Marks.gift({ ready = true, canSave = false }), nil)
		t.equal("not ready gives nothing", Marks.gift({ ready = false }), nil)
		t.equal("no view yet gives nothing", Marks.gift(nil), nil)
	end)

	t.test("style_and_unseen", function()
		t.equal("no unseen items gives nothing", Marks.style(0), nil)
		t.equal("one unseen item gives a bang", Marks.style(1), "bang")
		t.equal("many unseen items give a bang", Marks.style(7), "bang")

		-- everything owned at join counts as seen
		local inventory = { pet_a = true, hat_b = true }
		local seen = {}
		Marks.markAllSeen(inventory, seen)
		t.equal("owned at join raises nothing", #Marks.unseen(inventory, seen), 0)
		t.equal("owned at join: no mark", Marks.style(#Marks.unseen(inventory, seen)), nil)

		-- a prize arrives later in the session
		inventory.back_c = true
		inventory.emote_d = true
		local unseen = Marks.unseen(inventory, seen)
		t.deepEqual("new items are unseen, sorted", unseen, { "back_c", "emote_d" })
		t.equal("new items raise the bang", Marks.style(#unseen), "bang")

		-- opening Customize clears it
		Marks.markAllSeen(inventory, seen)
		t.equal("opening Style clears it", #Marks.unseen(inventory, seen), 0)
		t.equal("cleared: no mark", Marks.style(#Marks.unseen(inventory, seen)), nil)

		-- a bought item counts like any other
		inventory.hat_e = true
		t.equal("a bought item raises the bang again", Marks.style(#Marks.unseen(inventory, seen)), "bang")

		t.equal("false entries are not owned", #Marks.unseen({ x = false }, {}), 0)
		t.equal("nil inventory is empty", #Marks.unseen(nil, nil), 0)
	end)

	t.test("goals_bang_until_viewed_tick_outranks", function()
		t.equal("locked gives nothing", Marks.goals({ unlocked = false, viewedThisSession = false, prizeWaiting = false }), nil)
		t.equal("locked even with a prize gives nothing", Marks.goals({ unlocked = false, viewedThisSession = false, prizeWaiting = true }), nil)
		t.equal("unviewed gives a bang", Marks.goals({ unlocked = true, viewedThisSession = false, prizeWaiting = false }), "bang")
		t.equal("viewed gives nothing", Marks.goals({ unlocked = true, viewedThisSession = true, prizeWaiting = false }), nil)
		t.equal("a finished goal gives a tick", Marks.goals({ unlocked = true, viewedThisSession = true, prizeWaiting = true }), "tick")
		t.equal("the tick outranks the bang", Marks.goals({ unlocked = true, viewedThisSession = false, prizeWaiting = true }), "tick")
		t.equal("no state gives nothing", Marks.goals(nil), nil)
	end)

	t.test("pets_bang_for_unseen_or_ready_goal", function()
		t.equal("nothing unseen, nothing ready: no mark", Marks.pets(0, 0), nil)
		t.equal("a new pet: bang", Marks.pets(1, 0), "bang")
		t.equal("a ready goal: bang", Marks.pets(0, 1), "bang")
		t.equal("both: bang", Marks.pets(3, 2), "bang")
		t.equal("bad input: no mark", Marks.pets(nil :: any, nil :: any), nil)
		t.equal("a negative count: no mark", Marks.pets(-1, -2), nil)
	end)

	t.test("wiring_and_no_saved_data", function()
		t.check("CornerMarks has no Roblox services", not sourceOf("src/shared/CornerMarks.luau"):find("GetService", 1, true))
		local gift = sourceOf("src/client/Gift.luau")
		t.check("Gift asks CornerMarks", gift:find("CornerMarks.gift(view)", 1, true) ~= nil)
		t.check("Gift badges only what CornerMarks says", gift:find("entry.setBadge(mark)", 1, true) ~= nil and not gift:find('setBadge("tick")', 1, true))
		local quests = sourceOf("src/client/Quests.luau")
		t.check("Quests asks CornerMarks", quests:find("CornerMarks.goals", 1, true) ~= nil)
		local main = sourceOf("src/client/Main.client.luau")
		t.check("Main asks CornerMarks for Spin", main:find("CornerMarks.spin()", 1, true) ~= nil)
		t.check("Main asks CornerMarks for the Pets door (R-0084)", main:find("CornerMarks.pets(", 1, true) ~= nil)
		t.check("Main counts the ready Pet Book goals", main:find("PetMilestones.claimable(", 1, true) ~= nil)
		t.check("Spin never gets a tick", not main:find('Doors.get("spin").setBadge(if full', 1, true))
		local menus = sourceOf("src/client/Menus.luau")
		t.check("openCustomize reports that Style was opened", menus:find("Menus.styleOpened", 1, true) ~= nil)
		-- the saved-data path is not part of this card (no seen flag is saved)
		for _, path in { "src/server/DataService.luau", "src/shared/ProfileSchema.luau", "src/shared/Net.luau" } do
			if fs.isFile(path) then
				t.check(path .. " does not mention corner marks", not sourceOf(path):lower():find("cornermarks", 1, true))
			end
		end
	end)
end
