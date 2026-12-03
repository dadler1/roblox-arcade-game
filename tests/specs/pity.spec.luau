-- The pick meter (card fair-claws, R-0048 criterion 3; shared/PityRules): points per claw play and per counted game with the daily
-- cap, the guarantee by play 80 / 40 / 16 over 10,000 seeded runs per claw, a lucky pick, changing the pick, no pick (points stop
-- and the published odds hold over 50,000 rolls), the meter prize's checks, nextPlay for the odds list, no Robux path to points,
-- and the policy row. The server path (WheelService, StationService, the remote) is in tests/scenarios/pity.scenario.luau.

local fs = require("@lune/fs")

local RUNS = 10_000
local ROLLS = 50_000
local CHI_3DF = 16.27 -- chi-square critical value at alpha 0.001, 3 degrees of freedom

return function(t)
	t.tag("wheel", "economy", "risk-high")
	local PityRules = t.load("src/shared/PityRules.luau")
	local WheelRules = t.load("src/shared/WheelRules.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")
	local P = Config.Pity
	local Random = t.Random

	local byId = {}
	for _, wheel in Config.Wheels do
		byId[wheel.id] = wheel
	end
	local pool = Catalog.pool(nil)
	local legendaries = PityRules.choices({})
	local target = legendaries[1].id
	local other = legendaries[2].id
	local DAY = 24 * 60 * 60

	t.test("config", function()
		t.equal("MeterSize 4,000 (Daniel 2026-12-02)", P.MeterSize, 4000)
		t.equal("1 point a ticket", P.PointsPerTicket, 1)
		t.equal("10 points a finished game", P.PlayPoints, 10)
		t.equal("60 a day from games", P.PlayDailyCap, 60)
		t.equal("the pick is a Legendary (no Epic pets in v1)", P.TargetRarity, "Legendary")
		t.check("the pool has Legendary pets to pick", #legendaries >= 2)
		for _, item in legendaries do
			t.check(item.id .. " is a pickable pet", (PityRules.pickable(item.id, {})))
		end
	end)

	-- Criterion 5: a ticket-claw play adds cost * PointsPerTicket; a season play adds 0. (A refused play adds 0: scenario.)
	t.test("spin points", function()
		for _, wheel in Config.Wheels do
			local s = PityRules.new()
			local added = PityRules.spin(s, wheel, {})
			t.equal(wheel.id .. ": adds its price in points", added, wheel.cost * P.PointsPerTicket)
			t.equal(wheel.id .. ": the meter holds them", s.points, wheel.cost * P.PointsPerTicket)
		end
		local s = PityRules.new()
		s.target = target
		s.points = P.MeterSize - 1
		local added, prize = PityRules.spin(s, WheelRules.seasonWheel(), {})
		t.equal("the season claw adds 0 points", added, 0)
		t.equal("the season claw never gives the pick", prize, nil)
		t.equal("the season claw leaves the meter", s.points, P.MeterSize - 1)
	end)

	-- Criterion 6 (pure part): PlayPoints a counted game, at most PlayDailyCap a UTC day; a new UTC day starts again.
	t.test("play points and the daily cap", function()
		local s = PityRules.new()
		local day0 = 20000 * DAY + 3600
		local total = 0
		for _ = 1, 10 do
			total += PityRules.addPlay(s, day0)
		end
		t.equal("ten games on one day add the cap", total, P.PlayDailyCap)
		t.equal("the day's count is the cap", s.playToday, P.PlayDailyCap)
		t.equal("one more game that day adds 0", PityRules.addPlay(s, day0 + 3000), 0)
		t.equal("a game just before midnight UTC adds 0", PityRules.addPlay(s, 20001 * DAY - 1), 0)
		t.equal("the next UTC day adds again", PityRules.addPlay(s, 20001 * DAY), P.PlayPoints)
		t.equal("the meter has both days", s.points, P.PlayDailyCap + P.PlayPoints)
		local full = PityRules.new()
		full.points = P.MeterSize - 3
		t.equal("play points stop at MeterSize", PityRules.addPlay(full, day0), 3)
		t.equal("the meter is full", full.points, P.MeterSize)
	end)

	-- Criterion 8: empty meter, a pick, spins only: the pick arrives by play 80 / 40 / 16, never later.
	t.test("guarantee by play 80 / 40 / 16 (10,000 seeded runs a claw)", function()
		local expected = { Basic = 80, Epic = 40, SuperEpic = 16 }
		for _, wheel in Config.Wheels do
			local limit = expected[wheel.id]
			t.equal(wheel.id .. ": MeterSize / cost is the published play count", P.MeterSize / (wheel.cost * P.PointsPerTicket), limit)
			local rng = Random.new(7 + wheel.cost)
			local worst, meterGrants, lucky = 0, 0, 0
			for _ = 1, RUNS do
				local s = PityRules.new()
				local inventory = {}
				PityRules.setTarget(s, target, inventory)
				local plays = 0
				while inventory[target] ~= true and plays < limit + 5 do
					plays += 1
					-- The server's order: roll, then the meter may replace the roll.
					local item = WheelRules.roll(pool, wheel.odds, rng)
					local _, prizeId = PityRules.spin(s, wheel, inventory)
					if prizeId then
						item = Catalog.get(prizeId)
						meterGrants += 1
					elseif item.id == target then
						lucky += 1
					end
					WheelRules.resolve(inventory, item)
					PityRules.onPrize(s, item.id)
				end
				worst = math.max(worst, plays)
			end
			t.check(("%s: the pick arrives by play %d (worst %d)"):format(wheel.id, limit, worst), worst <= limit)
			t.check(wheel.id .. ": most runs end on the meter", meterGrants > lucky)
		end
	end)

	-- Criterion 9: a lucky win of the pick clears the pick and keeps the points; any other Legendary keeps both.
	t.test("lucky pick", function()
		local s = PityRules.new()
		s.target, s.points = target, 1234
		PityRules.onPrize(s, other)
		t.equal("another Legendary keeps the pick", s.target, target)
		t.equal("another Legendary keeps the points", s.points, 1234)
		PityRules.onPrize(s, target)
		t.equal("the pick won by luck is cleared", s.target, "")
		t.equal("the points stay", s.points, 1234)
	end)

	-- Criterion 10: changing or clearing the pick keeps the points.
	t.test("change and clear", function()
		local s = PityRules.new()
		s.points = 2500
		t.check("pick", (PityRules.setTarget(s, target, {})))
		t.check("change", (PityRules.setTarget(s, other, {})))
		t.equal("the new pick", s.target, other)
		t.equal("changing keeps the points", s.points, 2500)
		t.check("clear", (PityRules.setTarget(s, "", {})))
		t.equal("cleared", s.target, "")
		t.equal("clearing keeps the points", s.points, 2500)
	end)

	-- Criterion 11: with no pick the points stop at MeterSize and every play rolls the published odds.
	t.test("no pick: the cap and the published odds", function()
		for _, wheel in Config.Wheels do
			local s = PityRules.new()
			local rng = Random.new(1000 + wheel.cost)
			local counts = {}
			local inventory = {}
			for _ = 1, ROLLS do
				local item = WheelRules.roll(pool, wheel.odds, rng)
				local _, prizeId = PityRules.spin(s, wheel, inventory)
				if prizeId then
					item = Catalog.get(prizeId)
				end
				counts[item.rarity] = (counts[item.rarity] or 0) + 1
			end
			t.equal(wheel.id .. ": points stop at MeterSize", s.points, P.MeterSize)
			local chi = 0
			for _, rarity in Config.Rarities do
				local want = ROLLS * (wheel.odds[rarity] or 0) / 100
				if want > 0 then
					chi += ((counts[rarity] or 0) - want) ^ 2 / want
				end
			end
			t.check(("%s: 50,000 plays with no pick fit the published odds (chi-square %.2f)"):format(wheel.id, chi), chi < CHI_3DF)
		end
	end)

	-- Criterion 12 (pure part): the meter prize is the exact pick and never a duplicate (an owned pick is cleared and rolls normally).
	t.test("the meter prize", function()
		local s = PityRules.new()
		s.target, s.points = target, P.MeterSize - 100
		local added, prize = PityRules.spin(s, byId.Epic, {})
		t.equal("the Epic play adds 100", added, 100)
		t.equal("the prize is the exact pick", prize, target)
		t.equal("the meter drops by MeterSize", s.points, 0)
		local rest = PityRules.new()
		rest.target, rest.points = target, P.MeterSize - 100
		PityRules.spin(rest, byId.SuperEpic, {})
		t.equal("the rest stays (250 - 100)", rest.points, 150)
		local raced = PityRules.new()
		raced.target, raced.points = target, P.MeterSize - 50
		local _, none = PityRules.spin(raced, byId.Basic, { [target] = true })
		t.equal("an owned pick is never given (no duplicate)", none, nil)
		t.equal("the owned pick is cleared", raced.target, "")
		t.equal("the meter is kept", raced.points, P.MeterSize)
	end)

	-- Review finding roblox 4: pickable and Catalog.pool(nil) share one filter, so the pickable pets are the pool's Legendary pets.
	t.test("pickable equals the ticket claws' Legendary pool", function()
		local inPool = {}
		for _, item in pool[P.TargetRarity] do
			inPool[item.id] = true
		end
		for _, item in Catalog.Items do
			local ok = PityRules.pickable(item.id, {})
			t.equal(item.id .. ": pickable exactly when it is a pool Legendary pet", ok == true, inPool[item.id] == true and item.kind == "Pet")
		end
	end)

	-- Criterion 13 (pure part): what can be a pick.
	t.test("pickable", function()
		local function reason(id, inv)
			local ok, why = PityRules.pickable(id, inv or {})
			return if ok then "ok" else why
		end
		t.equal("an unowned pool Legendary", reason(target), "ok")
		t.equal("a non-string", reason(42), "type")
		t.equal("over MaxTargetId characters", reason(string.rep("a", P.MaxTargetId + 1)), "type")
		t.equal("an unknown id", reason("NoSuchPet"), "unknown")
		local epicPet = pool.Epic[1]
		t.equal("an Epic pet", reason(epicPet.id), "rarity")
		local retired, seasonal = nil, nil
		for _, item in Catalog.Items do
			if item.retired == true and item.rarity == "Legendary" and not retired then
				retired = item
			end
			if item.season ~= nil and item.rarity == "Legendary" and not seasonal then
				seasonal = item
			end
		end
		if retired then
			t.equal("a retired Legendary (not a pet)", reason(retired.id), "kind")
		end
		if seasonal then
			t.equal("a season Legendary", reason(seasonal.id), "season")
		end
		t.equal("an owned pet", reason(target, { [target] = true }), "owned")
		local s = PityRules.new()
		s.target = target
		t.check("a refused pick changes nothing", not PityRules.setTarget(s, "NoSuchPet", {}))
		t.equal("the old pick stays", s.target, target)
	end)

	-- Criterion 18 (pure part): the 100% line shows when this play fills the meter.
	t.test("nextPlay", function()
		local view = PityRules.view({ target = target, points = 3920, playDay = 0, playToday = 0 })
		t.equal("the view carries the size", view.size, P.MeterSize)
		t.equal("3,920 + Basic 50 does not fill", PityRules.nextPlay(view, byId.Basic), false)
		t.equal("3,920 + Epic 100 fills", PityRules.nextPlay(view, byId.Epic), true)
		t.equal("3,920 + Super Epic 250 fills", PityRules.nextPlay(view, byId.SuperEpic), true)
		t.equal("the season claw never", PityRules.nextPlay(view, WheelRules.seasonWheel()), false)
		local nopick = PityRules.view({ target = "", points = 4000, playDay = 0, playToday = 0 })
		t.equal("no pick: never", PityRules.nextPlay(nopick, byId.Basic), false)
		t.equal("no view: never", PityRules.nextPlay(nil, byId.Basic), false)
	end)

	-- Criterion 16: no Robux path to points.
	t.test("no Robux product, perk or shop line adds points", function()
		for key, product in Config.Products do
			for field in product do
				local f = string.lower(tostring(field))
				t.check(key .. " has no points field (" .. f .. ")", f ~= "points" and not f:find("pity") and not f:find("meter"))
			end
		end
		for key in P do
			local k = string.lower(key)
			t.check("Config.Pity." .. key .. " names no Robux or boost", not k:find("robux") and not k:find("boost"))
		end
		for _, path in { "src/server/ShopService.luau", "src/server/PerkService.luau", "src/shared/PerkRules.luau", "src/client/Perks.luau" } do
			if fs.isFile(path) then
				local text = string.lower(fs.readFile(path))
				t.check(path .. " never touches the meter", not text:find("pity") and not text:find("pityrules"))
			end
		end
	end)

	-- Criterion 21: the policy row is in docs/review-policy-odds.md and marked Done.
	t.test("policy row", function()
		local doc = fs.readFile("docs/review-policy-odds.md")
		local row = nil
		for line in doc:gmatch("[^\n]+") do
			if line:find("Probability modifier (pick meter)", 1, true) then
				row = line
			end
		end
		t.check("docs/review-policy-odds.md has the pick meter row", row ~= nil)
		t.check("the row is marked Done", row ~= nil and row:find("| Done", 1, true) ~= nil)
	end)

	-- Card 503: a copy string with "%%" must go through :format. A string that a screen sets as it is carries one percent sign.
	t.test("percent signs in the copy", function()
		for key, text in P.Copy do
			if type(text) == "string" and text:find("%%%%") then
				t.check(key .. ": has '%%', so it is a format string with a value", text:find("%%s") ~= nil)
			end
		end
		t.equal("the sticker's words", P.Copy.ThisPlayShort, "This play\n100%")
		t.equal("the luck tag's words after :format", P.Copy.ThisPlay:format("Arcade Dragon"), "This play: Arcade Dragon 100%.")
		local menu = fs.readFile("src/client/WheelMenu.luau")
		t.check("the sticker takes ThisPlayShort as it is", menu:find("sticker.Text = Config.Pity.Copy.ThisPlayShort", 1, true) ~= nil)
	end)

	-- Card 503 pass 3 (AC10 temporary profile, AC20 veil).
	t.test("a paused meter and the shut cabinet's veil", function()
		local view = PityRules.view(PityRules.new())
		t.check("a loaded meter shows", PityRules.shownView(true, view, false) == view)
		t.check("paused before the first push", PityRules.shownView(false, view, false) == nil)
		t.check("paused on a temporary profile", PityRules.shownView(true, view, true) == nil)
		t.check("paused with no view", PityRules.shownView(true, nil, false) == nil)
		t.equal("the paused words", P.Copy.Paused, "Meter paused.")
		local menu = fs.readFile("src/client/WheelMenu.luau")
		t.check("the client reads the paused attribute", menu:find("GetAttribute(Config.Pity.PausedAttribute)", 1, true) ~= nil)
		t.check("the capsule says it in its bar", menu:find("elseif capsule then copy.Paused", 1, true) ~= nil)
		t.check("the veil is a named overlap", menu:find('cover:SetAttribute("IntendedOverlap"', 1, true) ~= nil)
	end)

	-- Card 503 pass 2 (AC23, AC10): a refused pick's notice shows over the open picker; a sentence in the meter can take two lines.
	t.test("refused pick notice and the full line", function()
		for _, key in { "RefusedPet", "RefusedWait", "Paused" } do
			t.check(key .. " is a pick notice", PityRules.isPickNotice(P.Copy[key]))
		end
		t.check("another notice waits for the window", not PityRules.isPickNotice("Daniel won a Legendary!") and not PityRules.isPickNotice(nil))
		local main = fs.readFile("src/client/Main.client.luau")
		t.check("Main shows a pick notice at once", main:find("PityRules.isPickNotice(text)", 1, true) ~= nil)
		local U = P.UI
		t.check("the two-line state line and the bar fit the block", U.LineTwoH + 4 + U.BarH <= U.BlockH - 2 * U.MeterPadY)
		t.check("...and the odds list's card", U.LineTwoH + 4 + U.BarH <= U.CardMeterH - 2 * U.MeterPadY)
		t.check("two lines of 16 px fit the line", U.LineTwoH >= 2 * 16)
	end)
end
