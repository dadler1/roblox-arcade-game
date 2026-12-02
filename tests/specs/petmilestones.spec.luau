-- Pet Book milestones (card pet-book-milestones, R-0084): the goal ladder in Config, the next goal and the progress, which goals can be
-- claimed, each stub's state, the header meter, the claim's fixed order (one pay, refusals change nothing, a failed pay rolls back),
-- a retired pet never takes a claim back, and the words the rack adds. The L2 scenario (tests/scenarios/petmilestones.scenario.luau)
-- runs the same claim through the real services and remotes.

return function(t)
	t.tag("economy", "ui", "risk-high")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local PetBook = t.load("src/shared/PetBook.luau")
	local M = t.load("src/shared/PetMilestones.luau")
	local goals = Config.PetBook.Milestones

	t.test("ladder_valid_and_under_total", function() -- AC1, E1, E3
		local total = PetBook.total(Catalog.Items)
		t.deepEqual("the approved ladder (2026-12-02): 10/30, 25/60, 50/100, 100/200", goals, {
			{ id = "m10", pets = 10, tickets = 30 },
			{ id = "m25", pets = 25, tickets = 60 },
			{ id = "m50", pets = 50, tickets = 100 },
			{ id = "m100", pets = 100, tickets = 200 },
		})
		local ids = {}
		for i, g in goals do
			t.check(g.id .. ": a unique string id of at most " .. M.MaxId, type(g.id) == "string" and #g.id <= M.MaxId and ids[g.id] == nil)
			ids[g.id] = true
			t.check(g.id .. ": tickets are a positive whole number", type(g.tickets) == "number" and g.tickets > 0 and g.tickets % 1 == 0)
			t.check(g.id .. ": pets are under the book total (" .. total .. ")", g.pets < total)
			t.check(g.id .. ": at least 10 pets under the book total", g.pets <= total - 10)
			if i > 1 then
				t.check(g.id .. ": pets rise", g.pets > goals[i - 1].pets)
			end
		end
	end)

	t.test("next_and_progress", function() -- AC2
		local p = M.progress(1, {})
		t.deepEqual("a new player: have 1, need 10, 30 tickets", { p.have, p.need, p.tickets, p.id }, { 1, 10, 30, "m10" })
		t.equal("next of a new player is m10", M.next(1, {}).id, "m10")
		t.equal("with m10 claimed the next is m25", M.next(30, { m10 = true }).id, "m25")
		t.equal("the lowest unclaimed goal, even past a gap", M.next(60, { m10 = true, m50 = true }).id, "m25")
		local all = { m10 = true, m25 = true, m50 = true, m100 = true }
		t.equal("after the last claim: no next", M.next(120, all), nil)
		t.equal("after the last claim: no progress", M.progress(120, all), nil)
	end)

	t.test("claimable_counts_listed_pets_only", function() -- AC3
		t.equal("7 pets: nothing to claim", #M.claimable(7, {}), 0)
		t.equal("10 pets: m10", M.claimable(10, {})[1].id, "m10")
		local veteran = M.claimable(52, {})
		t.deepEqual("a veteran with 52 pets: m10, m25, m50", { veteran[1].id, veteran[2].id, veteran[3].id, veteran[4] }, { "m10", "m25", "m50", nil })
		t.equal("claimed goals are not claimable", #M.claimable(52, { m10 = true, m25 = true, m50 = true }), 0)
		-- the count: listed pets only (retired items and non-pets never count)
		local items = {
			{ id = "a", kind = "Pet", rarity = "Common" },
			{ id = "b", kind = "Pet", rarity = "Common", retired = true },
			{ id = "c", kind = "Hat", rarity = "Common" },
			{ id = "d", kind = "Pet", rarity = "Rare" },
		}
		t.equal("owned counts listed pets only", M.owned(items, { a = true, b = true, c = true, d = true, zz = true }), 2)
		t.equal("a missing inventory owns 0", M.owned(items, nil), 0)
		t.equal("the count is the header's N", M.owned(Catalog.Items, { [PetBook.pets(Catalog.Items)[1].id] = true }), 1)
	end)

	t.test("stub_states_and_meter", function() -- UI6, UI7
		local function statuses(owned, claimed)
			local out = {}
			for _, s in M.state(owned, claimed) do
				table.insert(out, s.status)
			end
			return out
		end
		t.deepEqual("7 pets: next, later, later, later", statuses(7, {}), { "next", "later", "later", "later" })
		t.deepEqual("10 pets: ready, next, later, later", statuses(10, {}), { "ready", "next", "later", "later" })
		t.deepEqual("52 pets, m10 claimed: done, ready, ready, next", statuses(52, { m10 = true }), { "done", "ready", "ready", "next" })
		t.deepEqual("100 pets: four ready", statuses(100, {}), { "ready", "ready", "ready", "ready" })
		t.deepEqual("all claimed: four done", statuses(120, { m10 = true, m25 = true, m50 = true, m100 = true }), { "done", "done", "done", "done" })
		for _, owned in { 1, 9, 10, 24, 30, 49, 99, 100, 147 } do
			local s = M.state(owned, {})
			local nexts = 0
			for _, e in s do
				nexts += if e.status == "next" then 1 else 0
			end
			t.check(owned .. " pets: exactly 4 stubs and at most one next", #s == 4 and nexts <= 1)
		end
		local total = PetBook.total(Catalog.Items)
		t.check("7 pets: the meter is 7/10 with the ticket cell", math.abs(M.meter(7, {}, total).fill - 0.7) < 1e-9 and M.meter(7, {}, total).ticket)
		t.equal("a ready goal fills the meter", M.meter(12, {}, total).fill, 1)
		t.check("after m10: 12 of 25", math.abs(M.meter(12, { m10 = true }, total).fill - 12 / 25) < 1e-9)
		local all = { m10 = true, m25 = true, m50 = true, m100 = true }
		local after = M.meter(120, all, total)
		t.check("after the last claim: owned / total, no ticket cell", math.abs(after.fill - 120 / total) < 1e-9 and after.ticket == false)
		t.check("the meter never shows owned / total while a goal remains", M.meter(20, { m10 = true }, total).fill ~= 20 / total)
		t.equal("anyReady with nothing ready", M.anyReady(9, {}), false)
		t.equal("anyReady with m10 ready", M.anyReady(10, {}), true)
	end)

	t.test("claim_order", function() -- AC4 to AC7 and AC9 (pure part)
		local paid = {}
		local function pay(n)
			table.insert(paid, n)
			return true
		end
		local claimed: any = {}
		local tickets, why = M.claim(claimed, 12, "m10", true, pay)
		t.check("a valid claim pays 30 once and sets the flag", tickets == 30 and why == nil and #paid == 1 and paid[1] == 30 and claimed.m10 == true)
		tickets, why = M.claim(claimed, 12, "m10", true, pay)
		t.check("a second claim is refused with claimed and pays nothing", tickets == nil and why == "claimed" and #paid == 1)
		local function refused(c, owned, id, canSave)
			local before = table.clone(c)
			local n = #paid
			local got, reason = M.claim(c, owned, id, canSave, pay)
			t.deepEqual("refused " .. tostring(reason) .. ": the flags do not change", c, before)
			t.equal("refused " .. tostring(reason) .. ": nothing paid", #paid, n)
			return got, reason
		end
		t.equal("below the threshold: short", select(2, refused({}, 9, "m10", true)), "short")
		t.equal("an unknown id: id", select(2, refused({}, 200, "m5", true)), "id")
		t.equal("a non-string id: id", select(2, refused({}, 200, 10, true)), "id")
		t.equal("a table id: id", select(2, refused({}, 200, { "m10" }, true)), "id")
		t.equal("a long id: id", select(2, refused({}, 200, string.rep("m", 40), true)), "id")
		t.equal("a profile that cannot save: saving", select(2, refused({}, 200, "m10", false)), "saving")
		-- AC9: a pay that fails before it credits clears the flag
		local c: any = {}
		local got, reason = M.claim(c, 12, "m10", true, function()
			return false
		end)
		t.check("addTickets returned false: error and no flag", got == nil and reason == "error" and c.m10 == nil)
		got, reason = M.claim(c, 12, "m10", true, function()
			error("boom")
		end, function()
			return false
		end)
		t.check("pay threw before the credit: error and no flag", got == nil and reason == "error" and c.m10 == nil)
		got, reason = M.claim(c, 12, "m10", true, function()
			error("boom")
		end, function()
			return true
		end)
		t.check("pay threw after the credit: the claim stands", got == 30 and reason == nil and c.m10 == true)
	end)

	t.test("retired_pet_keeps_claim", function() -- AC11
		local c = { m10 = true }
		t.equal("the count fell to 8: m10 stays done", M.state(8, c)[1].status, "done")
		t.equal(
			"and is not claimable again",
			select(
				2,
				M.claim(c, 8, "m10", true, function()
					return true
				end)
			),
			"claimed"
		)
		t.equal("the flag stays", c.m10, true)
	end)

	t.test("sanitize", function() -- AC10 (pure part)
		t.deepEqual("not a table", M.sanitize(5), {})
		t.deepEqual("keeps true string keys only", M.sanitize({ m10 = true, m25 = 1, [3] = true, x = true }), { m10 = true, x = true })
		local raw = { m10 = true }
		t.check("a new table", M.sanitize(raw) ~= raw)
		-- every goal id ever used counts against MaxSaved (a removed id stays in old saves), so the cap never cuts a real flag
		t.check("the goals fit in MaxSaved", #goals <= M.MaxSaved)
		local many: any = {}
		for i = 1, 40 do
			many["a" .. i] = true -- unknown ids that sort before "m10"
		end
		for _, g in goals do
			many[g.id] = true
		end
		local kept = M.sanitize(many)
		local n = 0
		for _ in kept do
			n += 1
		end
		t.equal("at most MaxSaved flags", n, M.MaxSaved)
		for _, g in goals do
			t.equal(g.id .. " is kept before unknown ids", kept[g.id], true)
		end
	end)

	t.test("words", function() -- AC13, UI9
		local banned = { "limited", "left", "hurry", "behind", "only", "robux", "new", "soon" }
		local strings = {}
		for key, value in Config.PetBook do
			if type(value) == "string" then
				table.insert(strings, { key, value })
			elseif key == "SourceWords" or key == "MilestoneWords" then
				for k, v in value do
					table.insert(strings, { key .. "." .. k, v })
				end
			end
		end
		for _, pair in strings do
			local lower = pair[2]:lower()
			for _, word in banned do
				-- "new" and "soon" are banned for the milestone words (UI9); the older book strings are checked for the AC13 list
				local applies = (word ~= "new" and word ~= "soon") or pair[1]:find("Milestone", 1, true) ~= nil
				if applies then
					t.check(pair[1] .. " has no '" .. word .. "'", not lower:find("%f[%a]" .. word .. "%f[%A]"))
				end
			end
		end
		for key, value in Config.PetBook.MilestoneWords do
			local lower = value:lower()
			t.check(
				"MilestoneWords." .. key .. " has no time unit",
				not lower:find("%d%s*[smhd]%f[%A]")
					and not lower:find("%f[%a]min")
					and not lower:find("%f[%a]sec")
					and not lower:find("%f[%a]hour")
					and not lower:find("%f[%a]day")
			)
		end
		t.check("the toast is a number and no word", not Config.PetBook.MilestoneToast:gsub("%%d", ""):find("%a"))
		local count = 0
		for _, value in Config.PetBook.MilestoneWords do
			for _ in value:gmatch("%a+") do
				count += 1
			end
		end
		t.check("the rack adds at most 7 words (" .. count .. ")", count <= 7)
		local fs = require("@lune/fs")
		local menus = fs.readFile("src/client/Menus.luau")
		t.check("the rack reads its words from MilestoneWords", menus:find("Config.PetBook.MilestoneWords", 1, true) ~= nil)
		t.check("no refusal words typed into Menus", not menus:find('"Try again"', 1, true) and not menus:find('"Need more pets"', 1, true))
	end)
end
