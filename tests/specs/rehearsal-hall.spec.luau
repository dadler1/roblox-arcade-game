--!nonstrict
-- The rehearsal's `hall_redressed` row (tests/adapters/rehearsal.luau): the saved Prize Hall must match what the current code
-- would build. The place file is not in git, so a hall built by older code can sit in the saved place. These checks run the
-- same pure functions the boot phase calls (hallExpected, hallProblems) on the real plan, and read the adapter's source to make
-- sure the boot phase still files the row. The engine run is the verifier's.

local fs = require("@lune/fs")
local Rehearsal = require("../adapters/rehearsal")

return function(t)
	t.tag("meta", "L3")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local PrizeHallPlan = t.load("src/shared/PrizeHallPlan.luau")
	local Config = t.load("src/shared/Config.luau")
	-- The boot row builds its plan from the adapter's baseline layout, this spec from Config: they must be the same word (R-0043 review Minor, 335).
	t.test("the boot row and this spec read the same layout", function()
		t.equal("the adapter's baseline layout is the one Config ships", Rehearsal.baselineLayout, Config.Venue.Layout)
		local source = fs.readFile("tests/adapters/rehearsal.luau")
		t.check("the boot row builds its plan from the baseline layout", source:find("VenueLayout).get(BASELINE_LAYOUT)", 1, true) ~= nil)
	end)
	local plan = PrizeHallPlan.build(VenueLayout.get(Rehearsal.baselineLayout))

	-- what the saved hall holds when it was built by the current code: every plan part, plus extras (the wheel, the sign plates)
	local function saved(): { any }
		local list = Rehearsal.hallExpected(plan, 0)
		table.insert(list, { name = "Wheel_Disc", x = 1, y = 2, z = 3, a = 4, b = 5, c = 6 })
		return list
	end

	t.test("the plan has a hall to check", function()
		local expected = Rehearsal.hallExpected(plan, 0)
		t.check("the plan has parts", #expected > 100)
		t.equal("one entry for each plan part", #expected, #plan.parts)
	end)

	t.test("a hall built by the current code passes", function()
		local found = Rehearsal.hallProblems(Rehearsal.hallExpected(plan, 0), saved())
		t.equal("missing", #found.missing, 0)
		t.equal("moved", #found.moved, 0)
		t.equal("matched", found.matched, #plan.parts)
	end)

	t.test("float32 noise does not fail the row, and the venue offset is applied", function()
		local noisy = saved()
		for _, o in noisy do
			o.x += 0.0004
			o.a -= 0.0004
		end
		t.equal("noise", #Rehearsal.hallProblems(Rehearsal.hallExpected(plan, 0), noisy).moved, 0)
		local shifted = Rehearsal.hallExpected(plan, 7)
		t.check("the offset moves x only", shifted[1].x == plan.parts[1].x + 7 and shifted[1].z == plan.parts[1].z)
		t.check("a staged hall (offset 7) is not a live hall", #Rehearsal.hallProblems(shifted, saved()).moved > 0)
	end)

	t.test("a stale hall fails: a part is missing, moved or resized", function()
		local expected = Rehearsal.hallExpected(plan, 0)
		local gone = saved()
		local removed = table.remove(gone, 1)
		local f1 = Rehearsal.hallProblems(expected, gone)
		t.check("the removed part is named missing", table.find(f1.missing, removed.name) ~= nil)

		local moved = saved()
		moved[2].x += 1
		local f2 = Rehearsal.hallProblems(expected, moved)
		t.check("a moved part is named moved", #f2.moved >= 1 and table.find(f2.moved, moved[2].name) ~= nil)

		local resized = saved()
		resized[3].b += 0.5
		t.check("a resized part is named moved", table.find(Rehearsal.hallProblems(expected, resized).moved, resized[3].name) ~= nil)

		t.equal("an empty place fails every part", #Rehearsal.hallProblems(expected, {}).missing, #expected)
	end)

	t.test("one saved part answers one planned part", function()
		-- two planned parts of the same name and place need two saved parts
		local twin = { name = "Twin", x = 1, y = 1, z = 1, a = 1, b = 1, c = 1 }
		local found = Rehearsal.hallProblems({ twin, twin }, { twin })
		t.equal("one is left over", #found.missing + #found.moved, 1)
	end)

	t.test("the boot phase still files the row", function()
		local source = fs.readFile("tests/adapters/rehearsal.luau")
		local boot = source:match("P%.boot = {(.-)\nP%.[%w_]+ = {")
		t.check("P.boot is found", boot ~= nil)
		t.check("boot files hall_redressed", boot ~= nil and boot:find('"hall_redressed"', 1, true) ~= nil)
		t.check("boot calls hallProblems on the saved hall", boot ~= nil and boot:find("Adapter.hallProblems(", 1, true) ~= nil)
		t.check("boot reads the plan from the repo's modules", boot ~= nil and boot:find("PrizeHallPlan", 1, true) ~= nil)
		t.check("the skill lists the row", fs.readFile(".claude/skills/studio-rehearsal/SKILL.md"):find("hall_redressed", 1, true) ~= nil)
		t.check("the testing doc lists the row", fs.readFile("docs/testing.md"):find("hall_redressed", 1, true) ~= nil)
	end)
end
