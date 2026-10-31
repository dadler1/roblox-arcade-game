-- Shop rules: restricted players can't buy, unclear policy counts as
-- restricted, products without an id are off, receipts map to products,
-- and each pack grants its tickets once.

return function(t)
	local ShopRules = t.load("src/server/ShopRules.luau")
	local ReceiptRules = t.load("src/server/ReceiptRules.luau")
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")

	-- Made-up products, never the real Config ids.
	local products = {
		Small = { id = 1111, name = "Small", tickets = 100 },
		Medium = { id = 2222, name = "Medium", tickets = 300 },
		NoId = { id = 0, name = "No id", tickets = 50 },
	}

	-- Restricted players.
	for key in products do
		t.check("restricted can't buy " .. key, not ShopRules.canBuy(true, key, products))
	end
	for key, row in ShopRules.listing(true, products) do
		t.check("restricted listing disables " .. key, row.enabled == false)
	end
	t.check("failed policy call is restricted", ShopRules.restrictedFrom(false, nil))
	t.check("empty policy info is restricted", ShopRules.restrictedFrom(true, {}))
	t.check("non-table policy info is restricted", ShopRules.restrictedFrom(true, "nope"))
	t.check("restricted flag is restricted", ShopRules.restrictedFrom(true, { ArePaidRandomItemsRestricted = true }))
	t.check("explicit false is allowed", not ShopRules.restrictedFrom(true, { ArePaidRandomItemsRestricted = false }))

	-- Availability.
	t.check("unrestricted can buy a product with an id", ShopRules.canBuy(false, "Small", products))
	t.check("id 0 is disabled", not ShopRules.productEnabled("NoId", products))
	t.check("non-string key rejected", not ShopRules.productEnabled(1111, products))
	t.check("unknown key rejected", not ShopRules.productEnabled("Huge", products))
	t.equal("listing shows id 0 disabled", ShopRules.listing(false, products).NoId.enabled, false)
	t.equal("listing shows the live price", ShopRules.listing(false, products, { [1111] = 50 }).Small.price, 50)
	t.equal("id 0 has no price", ShopRules.listing(false, products, { [1111] = 50 }).NoId.price, nil)
	do
		local withSpin = { SeasonalSpin = { id = 3333, name = "Spin" } }
		t.check("seasonal spin off without season prizes", not ShopRules.productEnabled("SeasonalSpin", withSpin, false))
		t.check("seasonal spin on with season prizes", ShopRules.productEnabled("SeasonalSpin", withSpin, true))
		t.equal("a product without tickets grants no tickets", ShopRules.grantFor("SeasonalSpin", withSpin.SeasonalSpin), nil)
	end
	t.equal("receipt for a known id", (ShopRules.productByPurchaseId(2222, products)), "Medium")
	t.equal("receipt for id 0 is ignored", (ShopRules.productByPurchaseId(0, products)), nil)
	t.equal("receipt for an unknown id is ignored", (ShopRules.productByPurchaseId(9999, products)), nil)

	-- Grants.
	t.equal("Small grants its tickets", ShopRules.grantFor("Small", products.Small).tickets, 100)
	t.equal("Medium grants its tickets", ShopRules.grantFor("Medium", products.Medium).tickets, 300)
	t.equal("unknown key grants nothing", ShopRules.grantFor("Huge", nil), nil)
	do
		local p = ProfileSchema.new()
		local function grant(profile)
			local g = ShopRules.grantFor("Small", products.Small)
			if not g then
				return false
			end
			profile.tickets += g.tickets
			return true
		end
		ReceiptRules.apply(p, "purchase-9", grant)
		ReceiptRules.apply(p, "purchase-9", grant)
		t.equal("same PurchaseId twice adds once", p.tickets, 100)
	end
end
