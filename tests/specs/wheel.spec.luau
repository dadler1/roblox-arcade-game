-- Prize wheel rules: every wheel's rarity odds hold over many seeded rolls
-- (chi-square and a ±4σ band per rarity), item picks are uniform, empty
-- rarities are skipped, rng edges, and duplicate refunds.

local ROLLS = 50_000
-- Chi-square critical values at α = 0.001 by degrees of freedom.
local CHI_CRITICAL = { 10.83, 13.82, 16.27, 18.47 }

return function(t)
	local WheelRules = t.load("src/shared/WheelRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Random = t.Random

	-- A made-up pool: `counts[rarity]` items per rarity.
	local function makePool(counts: { [string]: number })
		local pool = {}
		for _, rarity in Config.Rarities do
			pool[rarity] = {}
			for i = 1, counts[rarity] or 0 do
				table.insert(pool[rarity], { id = rarity .. i, rarity = rarity })
			end
		end
		return pool
	end

	local full = makePool({ Common = 5, Rare = 5, Epic = 5, Legendary = 5 })

	-- Rolls ROLLS times; returns counts by rarity and by item id.
	local function rollMany(pool, odds, seed)
		local rng = Random.new(seed)
		local byRarity, byItem = {}, {}
		for _ = 1, ROLLS do
			local item = WheelRules.roll(pool, odds, rng)
			byRarity[item.rarity] = (byRarity[item.rarity] or 0) + 1
			byItem[item.id] = (byItem[item.id] or 0) + 1
		end
		return byRarity, byItem
	end

	-- Checks one rarity distribution against expected shares (summing to 1).
	local function checkOdds(label: string, counts, shares: { [string]: number })
		local chi, cells = 0, 0
		for rarity, p in shares do
			if p > 0 then
				cells += 1
				local observed = counts[rarity] or 0
				local expected = p * ROLLS
				chi += (observed - expected) ^ 2 / expected
				local sigma = math.sqrt(p * (1 - p) / ROLLS)
				t.check(
					("%s: %s within ±4σ (%.3f%% vs %.3f%%)"):format(label, rarity, observed / ROLLS * 100, p * 100),
					math.abs(observed / ROLLS - p) <= 4 * sigma
				)
			else
				t.equal(label .. ": " .. rarity .. " never drops", counts[rarity] or 0, 0)
			end
		end
		if cells > 1 then
			t.check(("%s: chi-square %.2f below %.2f"):format(label, chi, CHI_CRITICAL[cells - 1]), chi < CHI_CRITICAL[cells - 1])
		end
	end

	local function sharesOf(odds)
		local total = 0
		for _, rarity in Config.Rarities do
			total += odds[rarity] or 0
		end
		local shares = {}
		for _, rarity in Config.Rarities do
			shares[rarity] = (odds[rarity] or 0) / total
		end
		return shares
	end

	local wheels = table.clone(Config.Wheels)
	table.insert(wheels, WheelRules.seasonWheel())
	for i, wheel in wheels do
		local byRarity, byItem = rollMany(full, wheel.odds, 1000 + i)
		checkOdds(wheel.id, byRarity, sharesOf(wheel.odds))
		-- Items within the most common rarity are picked uniformly.
		local rarity, most = nil, -1
		for r, n in byRarity do
			if n > most then
				rarity, most = r, n
			end
		end
		local chi = 0
		for _, item in full[rarity] do
			local expected = most / #full[rarity]
			chi += ((byItem[item.id] or 0) - expected) ^ 2 / expected
		end
		t.check(("%s: %s item picks uniform (chi-square %.2f)"):format(wheel.id, rarity, chi), chi < CHI_CRITICAL[4])
	end

	-- Empty rarities are skipped and their odds spread over the rest.
	do
		local pool = makePool({ Common = 5, Rare = 5 })
		local basic = Config.Wheels[1].odds
		local byRarity = rollMany(pool, basic, 77)
		local total = basic.Common + basic.Rare
		checkOdds("Basic, Epic and Legendary empty", byRarity, { Common = basic.Common / total, Rare = basic.Rare / total, Epic = 0, Legendary = 0 })
	end
	-- An empty leading rarity: the walk must not hand its share to the next one.
	do
		local pool = makePool({ Rare = 5, Epic = 5, Legendary = 5 })
		local season = Config.Season.odds
		local byRarity = rollMany(pool, season, 78)
		local total = season.Rare + season.Epic + season.Legendary
		checkOdds(
			"Season, Common empty",
			byRarity,
			{ Common = 0, Rare = season.Rare / total, Epic = season.Epic / total, Legendary = season.Legendary / total }
		)
	end

	-- Every wheel's odds add up to 100.
	for _, wheel in wheels do
		local sum = 0
		for _, rarity in Config.Rarities do
			sum += wheel.odds[rarity] or 0
		end
		t.check(wheel.id .. " odds add up to 100", math.abs(sum - 100) < 1e-9)
	end

	-- The seasonal wheel is a ticket wheel with its own price, odds and pool (card A3c).
	do
		local season = WheelRules.seasonWheel()
		t.equal("the season wheel has the season id", season.id, Config.Season.id)
		t.equal("the season wheel has the season price", season.cost, Config.Season.cost)
		t.equal("the season wheel has the season odds", season.odds, Config.Season.odds)
		t.equal("the season wheel is marked", season.season, true)
		t.equal("find: a ticket wheel", WheelRules.find(Config.Wheels[2].id), Config.Wheels[2])
		t.equal("find: the season wheel is closed by default", Config.Season.Open, false)
		t.equal("find: a closed season has no wheel", WheelRules.find(Config.Season.id), nil)
		Config.Season.Open = true
		t.equal("find: the season wheel by the season id once the season is open", WheelRules.find(Config.Season.id).season, true)
		Config.Season.Open = false
		t.equal("find: an unknown id", WheelRules.find("Season99"), nil)
		t.equal("find: a number", WheelRules.find(5), nil)
		t.equal("find: nil", WheelRules.find(nil), nil)
		for _, wheel in Config.Wheels do
			t.check("the season id is not the id of " .. wheel.id, wheel.id ~= Config.Season.id)
			t.check("find does not return the season wheel for " .. wheel.id, not WheelRules.find(wheel.id).season)
		end
		-- The season wheel opens only with a prize in every rarity it gives odds to.
		t.check("an empty season pool keeps it shut", not WheelRules.available(makePool({}), season.odds))
		t.check("a season pool with no Legendary keeps it shut", not WheelRules.available(makePool({ Common = 1, Rare = 1, Epic = 1 }), season.odds))
		t.check("a complete season pool opens it", WheelRules.available(makePool({ Common = 1, Rare = 1, Epic = 1, Legendary = 1 }), season.odds))
	end

	-- The wheel list (R-0056): the three ticket wheels, then the season wheel, shut until it opens with a complete pool.
	do
		local complete = makePool({ Common = 1, Rare = 1, Epic = 1, Legendary = 1 })
		local noLegendary = makePool({ Common = 1, Rare = 1, Epic = 1 })
		local asked = {}
		local function pools(seasonPool)
			return function(id)
				asked[id or "tickets"] = true
				return if id == Config.Season.id then seasonPool else complete
			end
		end
		local listed = WheelRules.listed(pools(complete))
		local ids = {}
		for _, entry in listed do
			table.insert(ids, entry.wheel.id)
		end
		t.equal("the list order", table.concat(ids, ","), "Basic,Epic,SuperEpic," .. Config.Season.id)
		t.equal("the season price", listed[4].wheel.cost, 150)
		t.equal("the season price is the Config price", listed[4].wheel.cost, Config.Season.cost)
		for i, cost in { 50, 100, 250 } do
			t.equal(listed[i].wheel.id .. " keeps its price", listed[i].wheel.cost, cost)
			t.equal(listed[i].wheel.id .. " keeps its own table", listed[i].wheel, Config.Wheels[i])
			t.equal(listed[i].wheel.id .. " rolls the ticket pool", listed[i].poolId, nil)
			t.equal(listed[i].wheel.id .. " is open with a full pool", listed[i].shut, false)
		end
		t.equal("the season wheel rolls the season pool", listed[4].poolId, Config.Season.id)
		t.check("the list asked for the ticket pool", asked.tickets)
		t.equal("closed season, full pool: shut", listed[4].shut, true)
		-- Config is shared with the later specs: the season closes again even if a call throws
		Config.Season.Open = true
		local ran, err = pcall(function()
			t.equal("open season, full pool: open", WheelRules.listed(pools(complete))[4].shut, false)
			t.check("an open season asks for the season pool", asked[Config.Season.id])
			t.equal("open season, empty pool: shut", WheelRules.listed(pools(makePool({})))[4].shut, true)
			t.equal("open season, no Legendary: shut", WheelRules.listed(pools(noLegendary))[4].shut, true)
		end)
		Config.Season.Open = false
		t.check("the open season checks ran: " .. tostring(err), ran)
		t.equal(
			"a ticket wheel with no Legendary is shut",
			WheelRules.listed(function()
				return noLegendary
			end)[1].shut,
			true
		)
		-- the menu builds Play only after the shut branch, so a shut cabinet has none
		local menu = require("@lune/fs").readFile("src/client/WheelMenu.luau")
		local slots = menu:match('local function renderSlots.-text = "Play"') or ""
		t.check(
			"renderSlots takes the shut branch before it builds Play",
			slots:find("if e.shut then", 1, true) ~= nil and slots:find("elseif spinnable >= wheel.cost then", 1, true) ~= nil
		)
		-- the real catalogue: no season item yet, and no ticket pool holds a season item
		t.equal("today the season cabinet is shut", WheelRules.listed()[4].shut, true)
		local Catalog = t.load("src/shared/Catalog.luau")
		for _, items in Catalog.pool(nil) do
			for _, item in items do
				t.check(item.id .. " in the ticket pool has no season", item.season == nil)
			end
		end
	end

	-- The menus use each wheel's own pool and its own definition (R-0056), and promise no date or scarcity.
	do
		local fs = require("@lune/fs")
		local menu = fs.readFile("src/client/WheelMenu.luau")
		local menus = fs.readFile("src/client/Menus.luau")
		t.check("WheelMenu never asks for the ticket pool by name", menu:find("Catalog.pool(nil)", 1, true) == nil)
		local from = menus:find("function Menus.openPrizes", 1, true)
		local to = menus:find("function Menus.showSpin", 1, true)
		local prizes = menus:sub(from, to)
		t.check("Prizes & odds uses the wheel's pool", prizes:find("Catalog.pool(WheelRules.poolId(wheel))", 1, true) ~= nil)
		t.check("Prizes & odds does not use the ticket pool", prizes:find("Catalog.pool(nil)", 1, true) == nil)
		t.check("the spin finds its wheel by id", menu:find("WheelRules.find(result.wheel)", 1, true) ~= nil)
		t.check("the spin has no first-wheel fallback", menu:find("Config.Wheels[1]", 1, true) == nil)
		for _, source in { menu, prizes } do
			for text in source:gmatch('"([^"\n]*)"') do
				local lower = " " .. text:lower() .. " "
				for _, word in { "limited", "last chance", "ends" } do
					t.check(("%q has no %q"):format(text, word), lower:find("%f[%a]" .. word .. "%f[%A]") == nil)
				end
			end
		end
	end

	do
		local empty = makePool({})
		t.equal("empty pool rolls nothing", WheelRules.roll(empty, Config.Wheels[1].odds, Random.new(1)), nil)
		t.check("empty pool has no prizes", not WheelRules.hasPrizes(empty))
		t.check("full pool has prizes", WheelRules.hasPrizes(full))
	end

	-- rng edges.
	do
		local function stub(value)
			return {
				NextNumber = function()
					return value
				end,
				NextInteger = function(_, min)
					return min
				end,
			}
		end
		local odds = Config.Wheels[1].odds
		t.equal("rng 0 picks the first rarity", WheelRules.roll(full, odds, stub(0)).rarity, "Common")
		t.equal("rng 0 skips an empty first rarity", WheelRules.roll(makePool({ Rare = 1, Epic = 1 }), odds, stub(0)).rarity, "Rare")
		t.equal("rng 0.9999999 picks the last rarity", WheelRules.roll(full, odds, stub(0.9999999)).rarity, "Legendary")
		t.equal("rng 0.9999999 with Legendary empty picks Epic", WheelRules.roll(makePool({ Common = 1, Epic = 1 }), odds, stub(0.9999999)).rarity, "Epic")

		-- A floating point leftover (0.1 + 0.2 - 0.1 - 0.2 > 0) reaches the
		-- fallback, which picks the last available rarity.
		local leftover = { Common = 0.1, Rare = 0.2, Epic = 5, Legendary = 5 }
		t.check("leftover case really leaves a remainder", (leftover.Common + leftover.Rare) - leftover.Common - leftover.Rare > 0)
		local item = WheelRules.roll(makePool({ Common = 1, Rare = 1 }), leftover, stub(1))
		t.equal("leftover lands on the last available rarity", item and item.rarity, "Rare")
	end

	-- Duplicate refunds.
	for _, rarity in Config.Rarities do
		local item = { id = "X" .. rarity, rarity = rarity }
		local inventory = { [item.id] = true, Other = true }
		local result = WheelRules.resolve(inventory, item)
		t.check(rarity .. " duplicate is a duplicate", result.duplicate)
		t.equal(rarity .. " duplicate refund", result.refund, Config.DuplicateRefunds[rarity])
		local n = 0
		for _ in inventory do
			n += 1
		end
		t.equal(rarity .. " duplicate leaves the inventory unchanged", n, 2)
	end
	do
		local inventory: { [string]: boolean } = {}
		local result = WheelRules.resolve(inventory, { id = "New", rarity = "Epic" })
		t.check("new item isn't a duplicate", not result.duplicate)
		t.equal("new item refunds nothing", result.refund, 0)
		t.equal("new item joins the inventory", inventory.New, true)
	end

	-- Published odds (A3b): per-item odds add up to 100, empty rarities make
	-- a wheel unavailable, and rounding.
	do
		local uneven = makePool({ Common = 16, Rare = 7, Epic = 3, Legendary = 2 })
		for _, wheel in wheels do
			local sum = 0
			for _, r in WheelRules.prizeOdds(uneven, wheel.odds) do
				sum += r.each * r.count
			end
			t.check(wheel.id .. " per-item odds add up to 100", math.abs(sum - 100) < 1e-9)
			t.check(wheel.id .. " is available with every rarity filled", WheelRules.available(uneven, wheel.odds))
			t.check(wheel.id .. " is unavailable with Legendary empty", not WheelRules.available(makePool({ Common = 1, Rare = 1, Epic = 1 }), wheel.odds))
		end
		t.check("a rarity with 0 odds may be empty", WheelRules.available(makePool({ Common = 1 }), { Common = 100, Rare = 0 }))
		t.check("an empty pool is unavailable", not WheelRules.available(makePool({}), Config.Wheels[1].odds))
		t.check("all-zero odds are unavailable", not WheelRules.available(uneven, { Common = 0, Rare = 0 }))
		local basic = WheelRules.prizeOdds(uneven, { Common = 70, Rare = 25, Epic = 4.5, Legendary = 0.5 })
		t.equal("Common first", basic[1].rarity, "Common")
		t.equal("70 / 16 formats as 4.375", WheelRules.formatPercent(basic[1].each), "4.375")
		t.equal("0.5 / 2 formats as 0.25", WheelRules.formatPercent(basic[4].each), "0.25")
		t.equal("25 / 12 keeps 4 places", WheelRules.formatPercent(25 / 12), "2.0833")
		t.equal("0.5 / 8 keeps 4 places below the first digit", WheelRules.formatPercent(0.5 / 8), "0.0625")
		t.equal("0.5 / 3 keeps 4 places below the first digit", WheelRules.formatPercent(0.5 / 3), "0.16667")
		t.equal("whole numbers have no decimals", WheelRules.formatPercent(14), "14")
		-- No prize that can drop is ever shown as 0%.
		for _, wheel in wheels do
			for _, r in WheelRules.prizeOdds(makePool({ Common = 16, Rare = 12, Epic = 8, Legendary = 4 }), wheel.odds) do
				if r.each > 0 then
					t.check(wheel.id .. " " .. r.rarity .. " odds shown above 0", tonumber(WheelRules.formatPercent(r.each)) > 0)
				end
			end
		end
		t.equal("empty rarity has 0 each", WheelRules.prizeOdds(makePool({}), { Common = 70 })[1].each, 0)
	end

	-- Pets only (R-0070): every ticket wheel rolls from the real pool, which holds live pets only. Each wheel is open, its rarity
	-- odds are unchanged, every prize's share is listed and the shares add up to the whole wheel.
	do
		local Catalog = t.load("src/shared/Catalog.luau")
		local pool = Catalog.pool(nil)
		for _, wheel in Config.Wheels do
			t.check(wheel.id .. ": open with the pets-only pool", not WheelRules.shut(wheel))
			local total, listed = 0, 0
			for _, r in WheelRules.prizeOdds(pool, wheel.odds) do
				if r.odds > 0 then
					t.check(wheel.id .. " " .. r.rarity .. ": at least 2 pets", r.count >= 2)
				end
				for _, item in pool[r.rarity] do
					t.check(wheel.id .. ": " .. item.id .. " is a live pet", item.kind == "Pet" and item.retired ~= true)
					total += r.each
					listed += 1
				end
			end
			t.check(wheel.id .. ": the prize shares add up to 100% (" .. total .. ")", math.abs(total - 100) < 1e-6)
			t.check(wheel.id .. ": every prize is listed", listed > 0)
		end
		t.equal("Basic odds unchanged", Config.Wheels[1].odds.Legendary, 0.5)
		local rng = Random.new(7)
		for _ = 1, 500 do
			local item = WheelRules.roll(pool, Config.Wheels[1].odds, rng)
			if not (item and item.kind == "Pet" and item.retired ~= true) then
				t.check("a Basic spin rolled a non-pet", false)
				break
			end
		end
	end

	-- The cost line and the announce gate (card fair-claws, criteria 1 and 3) -------------------------------------------------------
	t.test("fair-claws cost line", function()
		local byId = {}
		for _, wheel in Config.Wheels do
			byId[wheel.id] = wheel
		end
		t.equal("Basic: 10,000 tickets for a Legendary by luck", WheelRules.ticketsFor(byId.Basic, "Legendary"), 10000)
		t.near("Epic: 3,333.3 exact", WheelRules.ticketsFor(byId.Epic, "Legendary"), 10000 / 3, 1e-6)
		t.near("Super Epic: 2,083.3 exact", WheelRules.ticketsFor(byId.SuperEpic, "Legendary"), 25000 / 12, 1e-6)
		t.equal("season (when open): 3,000", WheelRules.ticketsFor(WheelRules.seasonWheel(), "Legendary"), 3000)
		t.equal("about: Basic 10,000", WheelRules.about(WheelRules.ticketsFor(byId.Basic, "Legendary")), 10000)
		t.equal("about: Epic 3,300", WheelRules.about(WheelRules.ticketsFor(byId.Epic, "Legendary")), 3300)
		t.equal("about: Super Epic 2,100", WheelRules.about(WheelRules.ticketsFor(byId.SuperEpic, "Legendary")), 2100)
		t.equal("about: season 3,000", WheelRules.about(WheelRules.ticketsFor(WheelRules.seasonWheel(), "Legendary")), 3000)
		local copy = table.clone(byId.Epic)
		copy.odds = table.clone(copy.odds)
		copy.odds.Legendary = 6
		t.equal("a test copy with Epic Legendary odds 6% gives 1,700", WheelRules.about(WheelRules.ticketsFor(copy, "Legendary")), 1700)
		local basic1 = table.clone(byId.Basic)
		basic1.odds = { Common = 70, Rare = 25, Epic = 4, Legendary = 1 }
		t.equal("a copy with Basic Legendary 1% gives 5,000", WheelRules.ticketsFor(basic1, "Legendary"), 5000)
		t.equal("odds 0 gives nil", WheelRules.ticketsFor({ cost = 50, odds = { Legendary = 0 } }, "Legendary"), nil)
		t.equal("no odds gives nil", WheelRules.ticketsFor({ cost = 50, odds = {} }, "Legendary"), nil)
		t.equal("about(nil) is nil", WheelRules.about(nil), nil)
		t.equal("the luck line reads its number from the odds", WheelRules.luckLine(byId.Epic), "About 3,300 tickets for a Legendary by luck alone")
		t.equal("the luck line for Basic", WheelRules.luckLine(byId.Basic), "About 10,000 tickets for a Legendary by luck alone")
		t.equal("commas", WheelRules.commas(1240), "1,240")
	end)

	t.test("fair-claws announce gate", function()
		local byId = {}
		for _, wheel in Config.Wheels do
			byId[wheel.id] = wheel
		end
		local legendary = { id = "L", rarity = "Legendary" }
		local epic = { id = "E", rarity = "Epic" }
		t.equal("AnnounceMaxOdds is 3", Config.AnnounceMaxOdds, 3)
		t.equal("a Basic Legendary announces", WheelRules.shouldAnnounce(byId.Basic, legendary, false), true)
		t.equal("an Epic-claw Legendary announces", WheelRules.shouldAnnounce(byId.Epic, legendary, false), true)
		t.equal("a Super Epic Legendary does not", WheelRules.shouldAnnounce(byId.SuperEpic, legendary, false), false)
		t.equal("a season Legendary does not", WheelRules.shouldAnnounce(WheelRules.seasonWheel(), legendary, false), false)
		for _, wheel in Config.Wheels do
			t.equal(wheel.id .. ": an Epic-rarity item never announces", WheelRules.shouldAnnounce(wheel, epic, false), false)
			t.equal(wheel.id .. ": a meter prize never announces", WheelRules.shouldAnnounce(wheel, legendary, true), false)
		end
		-- The Epic claw sits exactly on the limit (3 <= 3). If its Legendary odds rise above AnnounceMaxOdds, its wins stop announcing
		-- with no error: this row names the change so it is a choice, not an accident.
		t.check(
			"the Epic claw's Legendary odds are within Config.AnnounceMaxOdds (raise AnnounceMaxOdds with them, or accept no Epic announcements)",
			byId.Epic.odds.Legendary <= Config.AnnounceMaxOdds
		)
		local raised = table.clone(byId.Epic)
		raised.odds = table.clone(raised.odds)
		raised.odds.Legendary = 3.5
		t.equal("a copy with Epic Legendary 3.5% stops announcing", WheelRules.shouldAnnounce(raised, legendary, false), false)
	end)
end
