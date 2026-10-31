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
	table.insert(wheels, { id = "Seasonal", odds = Config.Season.odds })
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
		local inventory = {}
		local result = WheelRules.resolve(inventory, { id = "New", rarity = "Epic" })
		t.check("new item isn't a duplicate", not result.duplicate)
		t.equal("new item refunds nothing", result.refund, 0)
		t.equal("new item joins the inventory", inventory.New, true)
	end
end
