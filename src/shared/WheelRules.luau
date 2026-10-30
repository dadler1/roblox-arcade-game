--!nonstrict
-- Prize wheel rules shared by the server (rolling) and the client (the
-- prize list): rolls, empty pools and duplicate refunds. Pure, so Lune can
-- test it; pools come from Catalog.pool and the rng is a Random.

local Config = require(script.Parent.Config)

local WheelRules = {}

export type Pool = { [string]: { any } }
export type Resolution = { duplicate: boolean, refund: number }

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

return WheelRules
