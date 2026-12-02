--!nonstrict
-- Prize wheel rules shared by the server (rolling) and the client (the
-- prize list): rolls, empty pools, duplicate refunds, availability, the
-- wheel list and the published odds. Pure, so Lune can test it; pools come
-- from Catalog.pool and the rng is a Random.

local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)

local WheelRules = {}

export type Pool = { [string]: { any } }
export type Resolution = { duplicate: boolean, refund: number }
export type Listed = { wheel: any, poolId: string?, shut: boolean }

-- Picks a rarity by `odds`, skipping rarities with no items, then an item of
-- that rarity uniformly. Floating point leftovers land on the last available
-- rarity. Returns nil when the pool is empty.
function WheelRules.roll(pool: Pool, odds: { [string]: number }, rng: Random): any?
	local total = 0
	for _, rarity in Config.Rarities do
		if #pool[rarity] > 0 then
			total += odds[rarity] or 0
		end
	end
	if total <= 0 then
		return nil
	end
	local pick = rng:NextNumber() * total
	for _, rarity in Config.Rarities do
		local items = pool[rarity]
		if #items > 0 then
			pick -= odds[rarity] or 0
			if pick <= 0 then
				return items[rng:NextInteger(1, #items)]
			end
		end
	end
	for i = #Config.Rarities, 1, -1 do
		local items = pool[Config.Rarities[i]]
		if #items > 0 then
			return items[rng:NextInteger(1, #items)]
		end
	end
	return nil
end

-- The seasonal wheel as a wheel table: a ticket wheel with its own price and odds that rolls from the season's pool
-- (Catalog.pool(Config.Season.id)), not the ticket pool. `season` marks it.
function WheelRules.seasonWheel(): any
	local season = Config.Season
	return { id = season.id, name = season.name, cost = season.cost, odds = season.odds, season = true }
end

-- A wheel by id: a ticket wheel (Config.Wheels), or the seasonal wheel under Config.Season.id once Config.Season.Open is true.
-- nil for any other id, and for the season id while the season is closed.
function WheelRules.find(id: any): any?
	if type(id) ~= "string" then
		return nil
	end
	for _, wheel in Config.Wheels do
		if wheel.id == id then
			return wheel
		end
	end
	if Config.Season.Open == true and id == Config.Season.id and type(Config.Season.cost) == "number" then
		return WheelRules.seasonWheel()
	end
	return nil
end

function WheelRules.hasPrizes(pool: Pool): boolean
	for _, rarity in Config.Rarities do
		if #pool[rarity] > 0 then
			return true
		end
	end
	return false
end

-- Records a won item: a new item joins the inventory, a duplicate refunds
-- Config.DuplicateRefunds for its rarity and changes nothing else.
function WheelRules.resolve(inventory: { [string]: boolean }, item: any): Resolution
	if inventory[item.id] == true then
		return { duplicate = true, refund = Config.DuplicateRefunds[item.rarity] or 0 }
	end
	inventory[item.id] = true
	return { duplicate = false, refund = 0 }
end

-- A wheel can only be spun when every rarity it gives odds to has at least
-- one prize. Otherwise roll() would quietly move that rarity's odds onto the
-- others and the published odds would be wrong.
function WheelRules.available(pool: Pool, odds: { [string]: number }): boolean
	local any = false
	for _, rarity in Config.Rarities do
		local p = odds[rarity] or 0
		if p > 0 then
			if #pool[rarity] == 0 then
				return false
			end
			any = true
		end
	end
	return any
end

-- The Catalog.pool id a wheel rolls from: nil for the ticket wheels, the season id for the season wheel.
function WheelRules.poolId(wheel: any): string?
	return if wheel.season then wheel.id else nil
end

-- A wheel is shut (no spin, "Coming soon") when its pool misses a rarity it gives odds to. The season wheel is also shut until
-- Config.Season.Open is true. `poolOf` replaces Catalog.pool in tests.
function WheelRules.shut(wheel: any, poolOf: ((string?) -> Pool)?): boolean
	if wheel.season and Config.Season.Open ~= true then
		return true
	end
	local source: (string?) -> any = poolOf or Catalog.pool
	return not WheelRules.available(source(WheelRules.poolId(wheel)), wheel.odds)
end

-- The wheel list in order: the ticket wheels, then the season wheel, which is listed even while it is shut.
function WheelRules.listed(poolOf: ((string?) -> Pool)?): { Listed }
	local wheels = table.clone(Config.Wheels)
	table.insert(wheels, WheelRules.seasonWheel())
	local out = {}
	for _, wheel in wheels do
		table.insert(out, { wheel = wheel, poolId = WheelRules.poolId(wheel), shut = WheelRules.shut(wheel, poolOf) })
	end
	return out
end

export type RarityOdds = { rarity: string, odds: number, count: number, each: number }

-- The published odds of a wheel, Common first: each rarity's share in
-- percent, how many prizes it holds and each prize's share. A rarity with
-- no prizes has `each` = 0.
function WheelRules.prizeOdds(pool: Pool, odds: { [string]: number }): { RarityOdds }
	local out = {}
	for _, rarity in Config.Rarities do
		local p = odds[rarity] or 0
		local count = #pool[rarity]
		table.insert(out, { rarity = rarity, odds = p, count = count, each = if count > 0 then p / count else 0 })
	end
	return out
end

-- The cost line (card fair-claws): the tickets a claw takes, on average, to give one `rarity` prize by luck alone
-- (cost * 100 / odds). nil when the claw gives that rarity no odds. The pick meter does not change it.
function WheelRules.ticketsFor(wheel: any, rarity: string): number?
	local odds = if type(wheel) == "table" and type(wheel.odds) == "table" then wheel.odds[rarity] else nil
	if type(odds) ~= "number" or odds ~= odds or odds <= 0 or type(wheel.cost) ~= "number" then
		return nil
	end
	return wheel.cost * 100 / odds
end

-- A number rounded to two significant figures: 3,333.3 -> 3,300, 2,083.3 -> 2,100, 10,000 -> 10,000. nil stays nil.
function WheelRules.about(n: number?): number?
	if type(n) ~= "number" or n ~= n or n == math.huge then
		return nil
	end
	if n <= 0 then
		return 0
	end
	local unit = 10 ^ (math.floor(math.log10(n) + 1e-9) - 1)
	return math.floor(n / unit + 0.5) * unit
end

-- A whole number with thousands separators: 10000 -> "10,000".
function WheelRules.commas(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local sign = ""
	if s:sub(1, 1) == "-" then
		sign, s = "-", s:sub(2)
	end
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return sign .. out
end

-- The claw's luck line for the meter's target rarity ("About 10,000 tickets for a Legendary by luck alone"), or nil when the claw
-- gives that rarity no odds.
function WheelRules.luckLine(wheel: any): string?
	local about = WheelRules.about(WheelRules.ticketsFor(wheel, Config.Pity.TargetRarity))
	if not about then
		return nil
	end
	return Config.Pity.Copy.Luck:format(WheelRules.commas(about))
end

-- Whether a won `item` is announced to the whole server: its rarity is in Config.AnnounceRarities, the claw gives that rarity at most
-- Config.AnnounceMaxOdds percent, and it did not come from the pick meter (`viaMeter`).
function WheelRules.shouldAnnounce(wheel: any, item: any, viaMeter: boolean?): boolean
	if viaMeter or type(item) ~= "table" or Config.AnnounceRarities[item.rarity] ~= true then
		return false
	end
	local odds = if type(wheel) == "table" and type(wheel.odds) == "table" then wheel.odds[item.rarity] else nil
	return type(odds) == "number" and odds <= Config.AnnounceMaxOdds
end

-- A percentage rounded to Config.OddsPlaces decimal places below its first
-- non-zero digit, without trailing zeros: 70 / 16 -> "4.375",
-- 25 / 12 -> "2.0833", 0.5 / 8 -> "0.0625", 14 -> "14".
function WheelRules.formatPercent(value: number): string
	if value <= 0 then
		return "0"
	end
	local decimals = math.max(0, Config.OddsPlaces - math.floor(math.log10(value)))
	local text = ("%." .. decimals .. "f"):format(value)
	if text:find(".", 1, true) then
		text = text:gsub("0+$", ""):gsub("%.$", "")
	end
	return text
end

return WheelRules
