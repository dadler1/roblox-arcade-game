-- Crowd mix (lesson (i), docs/quality-lessons.md 2026-11-04: "all the crowd members are male"). The lesson says a crowd, audience or NPC cast
-- mixes presentation (masculine and feminine, roughly half each, never below 35 percent) and skin tones, and that each new crowd gets a spec
-- that counts the mix.
--
-- Today no crowd declares a presentation: a walker's Look has `skinIndex` but no `presentation`, and an arena fan (CrowdPlan member) has a
-- `variant` (one of two male hoodie meshes) and a `tint`. So this spec does two things:
--   1. `mix` is the counting helper, tested on synthetic crowds (50/50 passes, 90/10 fails the 35 percent floor, a missing value counts as unknown);
--   2. every real crowd is run through `audit`. A crowd that declares `presentation` on every member must keep each value at 35 percent or more.
--      A crowd that does not is pinned as UNMEASURED: when the field lands, the pin fails and forces the author to move the crowd out of
--      UNMEASURED, which turns the floor on. Card: docs/cards/arena-crowd-diversity.md (not built).
-- (The 24 walkers declare presentation since card npc-real-looks, R-0072, so their floor applies.)
-- The skin-tone evenness of the 24 walkers stays in npclooks.spec (each of 8 tones exactly 3 times); this spec adds the floor for any crowd that
-- declares `skinIndex` (no tone above half the crowd, at least three tones).

local FLOOR = 0.35 -- the lesson: never below 35 percent of the crowd for either presentation

-- Crowds that cannot be measured yet. Remove a name when its members declare `presentation`.
local UNMEASURED: { [string]: boolean } = {
	arena = true, -- CrowdPlan members have variant and tint only
}

-- Counts the values of `key` over `members`. Returns the counts by value, how many members had no value, and the total.
local function mix(members: { any }, key: string): ({ [string]: number }, number, number)
	local counts: { [string]: number } = {}
	local unknown = 0
	for _, m in members do
		local v = m[key]
		if v == nil then
			unknown += 1
		else
			counts[tostring(v)] = (counts[tostring(v)] or 0) + 1
		end
	end
	return counts, unknown, #members
end

-- Whether every value in `wanted` has at least `floor` of the crowd. A crowd with any unknown member does not pass.
local function holdsFloor(members: { any }, key: string, wanted: { string }, floor: number): boolean
	local counts, unknown, total = mix(members, key)
	if unknown > 0 or total == 0 then
		return false
	end
	for _, value in wanted do
		if (counts[value] or 0) / total < floor - 1e-9 then
			return false
		end
	end
	return true
end

return function(t)
	t.tag("regulars", "crowd", "lessons")

	t.test("the counting helper", function()
		local half = {}
		for i = 1, 20 do
			table.insert(half, { presentation = if i % 2 == 0 then "feminine" else "masculine" })
		end
		t.check("a 50/50 crowd holds the 35 percent floor", holdsFloor(half, "presentation", { "feminine", "masculine" }, FLOOR))
		local lopsided = {}
		for i = 1, 20 do
			table.insert(lopsided, { presentation = if i <= 2 then "feminine" else "masculine" })
		end
		t.check("a 90/10 crowd fails the floor", not holdsFloor(lopsided, "presentation", { "feminine", "masculine" }, FLOOR))
		t.check(
			"a crowd of one value fails the floor",
			not holdsFloor({ { presentation = "masculine" }, { presentation = "masculine" } }, "presentation", { "feminine", "masculine" }, FLOOR)
		)
		local edge = {}
		for i = 1, 20 do
			table.insert(edge, { presentation = if i <= 7 then "feminine" else "masculine" })
		end
		t.check("exactly 35 percent passes", holdsFloor(edge, "presentation", { "feminine", "masculine" }, FLOOR))
		local counts, unknown, total = mix({ { presentation = "a" }, {}, { presentation = "a" } }, "presentation")
		t.check("a member with no value counts as unknown, not as a value", counts.a == 2 and unknown == 1 and total == 3)
		t.check(
			"a crowd with an unknown member does not pass",
			not holdsFloor({ { presentation = "feminine" }, {} }, "presentation", { "feminine", "masculine" }, 0.1)
		)
		t.check("an empty crowd does not pass", not holdsFloor({}, "presentation", { "feminine", "masculine" }, FLOOR))
	end)

	-- The real crowds ------------------------------------------------------------------------------------------------------------------
	local function audit(name: string, members: { any })
		local presentations, unknown = mix(members, "presentation")
		local declared = #members - unknown
		if declared == 0 then
			t.check(
				name
					.. " declares no presentation, so it is pinned UNMEASURED: if you added the field, remove `"
					.. name
					.. "` from UNMEASURED so the 35 percent floor applies",
				UNMEASURED[name] == true
			)
			return
		end
		t.check(name .. " is no longer UNMEASURED: remove it from the pin", UNMEASURED[name] ~= true)
		t.equal(name .. ": every member declares a presentation", unknown, 0)
		local feminine, masculine = presentations.feminine or 0, presentations.masculine or 0
		t.check(
			("%s mixes presentation: %d feminine, %d masculine of %d (each at least %d percent)"):format(name, feminine, masculine, #members, FLOOR * 100),
			holdsFloor(members, "presentation", { "feminine", "masculine" }, FLOOR)
		)
	end

	local function skinAudit(name: string, members: { any })
		local _, unknown = mix(members, "skinIndex")
		if unknown == #members then
			return
		end
		local counts, _, total = mix(members, "skinIndex")
		local tones = 0
		for _ in counts do
			tones += 1
		end
		t.check(name .. " uses at least three skin tones", tones >= 3)
		for value, n in counts do
			t.check(("%s: skin tone %s is %d of %d, not more than half the crowd"):format(name, value, n, total), n / total <= 0.5)
		end
	end

	t.test("the walkers (24: six named regulars and 18 extras)", function()
		local NpcLooks = t.load("src/shared/NpcLooks.luau")
		local Regulars = t.load("src/shared/Regulars.luau")
		local looks = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
		local members = {}
		for _, look in looks do
			table.insert(members, look)
		end
		t.equal("24 walkers", #members, 24)
		audit("walkers", members)
		skinAudit("walkers", members)
	end)

	t.test("the arena crowd", function()
		local VenueLayout = t.load("src/shared/VenueLayout.luau")
		local Config = t.load("src/shared/Config.luau")
		local CrowdPlan = t.load("src/shared/CrowdPlan.luau")
		local plan = CrowdPlan.build(VenueLayout.get("redesign"), Config.ArenaCrowd)
		t.check("the crowd is planned (at least 120 fans)", #plan.members >= 120)
		audit("arena", plan.members)
	end)
end
