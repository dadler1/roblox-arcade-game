--!nonstrict
-- Shop rules: which products can be bought, what the shop lists, which
-- product a receipt is for, the paid-random-items restriction and what each
-- product grants. Pure, so Lune can test it. ShopService applies them.
--
-- Every function takes the product table (Config.Products by default) so
-- tests can use made-up ids.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ShopRules = {}

export type Grant = { tickets: number }

-- PolicyService result -> restricted. Anything unclear counts as
-- restricted: a failed call, a missing table or a missing field.
function ShopRules.restrictedFrom(ok: boolean, info: any): boolean
	return not ok or type(info) ~= "table" or info.ArePaidRandomItemsRestricted ~= false
end

-- A product with id 0 has no Creator Dashboard id yet.
function ShopRules.productEnabled(key: any, products: any?): boolean
	local list = products or Config.Products
	if type(key) ~= "string" then
		return false
	end
	local product = list[key]
	if type(product) ~= "table" or type(product.id) ~= "number" or product.id == 0 then
		return false
	end
	return true
end

function ShopRules.canBuy(restricted: boolean, key: any, products: any?): boolean
	return not restricted and ShopRules.productEnabled(key, products)
end

-- What the shop shows: every product, enabled only when it can be bought.
-- `prices` maps product id to the live Robux price.
function ShopRules.listing(restricted: boolean, products: any?, prices: { [number]: number }?): { [string]: any }
	local list = products or Config.Products
	local out = {}
	for key, product in list do
		out[key] = {
			name = product.name,
			tickets = product.tickets,
			enabled = ShopRules.canBuy(restricted, key, list),
			price = if product.id ~= 0 and prices then prices[product.id] else nil,
		}
	end
	return out
end

function ShopRules.productByPurchaseId(id: any, products: any?): (string?, any?)
	local list = products or Config.Products
	if type(id) ~= "number" or id == 0 then
		return nil, nil
	end
	for key, product in list do
		if product.id == id then
			return key, product
		end
	end
	return nil, nil
end

-- What a ticket product grants, or nil when it grants no tickets.
function ShopRules.grantFor(key: any, product: any): Grant?
	if type(key) ~= "string" or type(product) ~= "table" then
		return nil
	end
	local tickets = product.tickets
	-- Finite and above zero: a NaN, infinite, zero or negative amount grants nothing, so the
	-- receipt is not confirmed for a purchase that paid out nothing.
	if type(tickets) ~= "number" or not (tickets > 0 and tickets < math.huge) then
		return nil
	end
	return { tickets = tickets }
end

return ShopRules
