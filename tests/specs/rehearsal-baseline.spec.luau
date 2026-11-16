--!nonstrict
-- The studio-rehearsal adapter's baseline decisions (tests/adapters/rehearsal.luau): the post-cutover place is the
-- baseline, a pre-cutover place fails clearly, Venue_Retired is no leftover, and the restore comparison sees changes.
-- Pure functions only; the engine run is the verifier's. Nothing here needs Studio.

local Rehearsal = require("../adapters/rehearsal")

local POST =
	{ venue = "7462:1818662556", staged = "absent", retired = "812:555", layout = "redesign", workspace = "Venue", serverStorage = "DevCommands,Venue_Retired" }

local function with(overrides: any): any
	local out = table.clone(POST)
	for k, v in overrides do
		out[k] = v
	end
	return out
end

return function(t)
	t.tag("meta", "L3")
	local Config = t.load("src/shared/Config.luau")

	t.test("the baseline layout is the one Config ships", function()
		t.equal("adapter layout", Rehearsal.baselineLayout, Config.Venue.Layout)
	end)

	t.test("a place past the cutover is a valid baseline", function()
		local verdict = Rehearsal.classifyBaseline(POST)
		t.check("ok", verdict.ok)
		t.equal("mode", verdict.mode, "post-cutover")
		t.check("the detail names the state", verdict.detail:find("Venue_Retired 812:555", 1, true) ~= nil and verdict.detail:find("redesign", 1, true) ~= nil)
	end)

	t.test("a pre-cutover place fails with the old state in the message", function()
		local pre = with({ staged = "9000:123", retired = "absent", layout = "current" })
		local verdict = Rehearsal.classifyBaseline(pre)
		t.check("not ok", not verdict.ok)
		t.equal("mode", verdict.mode, "pre-cutover")
		t.check("it prints the old row's fields", verdict.detail:find("live Venue 7462:1818662556, staged VenueV2 9000:123", 1, true) ~= nil)
		t.check("it says what it expects", verdict.detail:find("expects the post-cutover place", 1, true) ~= nil)
		t.check("it says the place is before the cutover", verdict.detail:find("before the cutover", 1, true) ~= nil)
	end)

	t.test("every single missing piece of the baseline fails it", function()
		t.check("no live venue", not Rehearsal.classifyBaseline(with({ venue = "absent" })).ok)
		t.check("a staged VenueV2 is still there", not Rehearsal.classifyBaseline(with({ staged = "10:1" })).ok)
		t.check("no Venue_Retired", not Rehearsal.classifyBaseline(with({ retired = "absent" })).ok)
		t.check("Config says current", not Rehearsal.classifyBaseline(with({ layout = "current" })).ok)
		local unreadable = table.clone(POST)
		unreadable.layout = nil
		t.check("Config layout unreadable", not Rehearsal.classifyBaseline(unreadable).ok)
		t.equal("an odd place is unknown, not pre-cutover", Rehearsal.classifyBaseline(with({ retired = "absent" })).mode, "unknown")
	end)

	t.test("Venue_Retired is no leftover; temp instances still are", function()
		t.deepEqual("clean post-cutover place", Rehearsal.leftovers({ "DevCommands", "Venue_Retired" }, { "Venue", "Terrain" }), {})
		t.deepEqual(
			"an abandoned run",
			Rehearsal.leftovers({ "KitTemp", "Venue_Retired" }, { "Venue", "VenueV2Temp", "Regulars" }),
			{ "ServerStorage.KitTemp", "Workspace.VenueV2Temp", "Workspace.Regulars" }
		)
	end)

	t.test("the restore comparison names what changed", function()
		t.deepEqual("same place", Rehearsal.differences(POST, table.clone(POST)), {})
		t.deepEqual("changed fields", Rehearsal.differences(POST, with({ retired = "absent", layout = "current" })), { "layout", "retired" })
	end)
end
