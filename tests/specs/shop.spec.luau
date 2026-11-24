-- Shop rules: restricted players can't buy, unclear policy counts as
-- restricted, products without an id are off, receipts map to products,
-- and each pack grants its tickets once.

local fs = require("@lune/fs")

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
	t.equal("a product without tickets grants nothing", ShopRules.grantFor("Pass", { id = 3333, name = "Pass" }), nil)
	t.equal("receipt for a known id", (ShopRules.productByPurchaseId(2222, products)), "Medium")
	t.equal("receipt for id 0 is ignored", (ShopRules.productByPurchaseId(0, products)), nil)
	t.equal("receipt for an unknown id is ignored", (ShopRules.productByPurchaseId(9999, products)), nil)

	-- Grants.
	t.equal("Small grants its tickets", ShopRules.grantFor("Small", products.Small).tickets, 100)
	t.equal("Medium grants its tickets", ShopRules.grantFor("Medium", products.Medium).tickets, 300)
	t.equal("unknown key grants nothing", ShopRules.grantFor("Huge", nil), nil)
	-- An amount that is not a finite number above zero grants nothing (the receipt must not be
	-- confirmed for a purchase that pays out nothing).
	for label, bad in
		{
			["NaN"] = 0 / 0,
			["+inf"] = math.huge,
			["-inf"] = -math.huge,
			["a string"] = "100",
			["negative"] = -5,
			["zero"] = 0,
			["a table"] = {},
			["a boolean"] = true,
		}
	do
		t.equal(label .. " tickets grant nothing", ShopRules.grantFor("Bad", { id = 4444, name = "Bad", tickets = bad }), nil)
	end
	t.equal("a fractional amount above zero still grants", ShopRules.grantFor("Half", { id = 5555, name = "Half", tickets = 0.5 }).tickets, 0.5)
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

	-- The real products (A3a): a flat 0.5 R$ per ticket, whole Basic spins,
	-- and nothing but the two packs.
	do
		local Config = t.load("src/shared/Config.luau")
		local basic = Config.Wheels[1].cost
		local count = 0
		for key, product in Config.Products do
			count += 1
			t.equal(key .. " is whole Basic spins", product.tickets % basic, 0)
			t.equal(key .. " costs 0.5 R$ a ticket", product.robux / product.tickets, 0.5)
			t.check(key .. " has a dashboard id", type(product.id) == "number" and product.id > 0)
		end
		t.equal("exactly two products", count, 2)
		for _, gone in { "TicketsLarge", "Boost", "SeasonalSpin" } do
			t.equal(gone .. " is gone", Config.Products[gone], nil)
		end
		-- The ticket boost is gone (card remove-ticket-boost, card 336): nothing reads these two keys. The racer keys live in Config.MountainRacers.
		t.equal("Config.BoostMultiplier is gone", Config.BoostMultiplier, nil)
		t.equal("Config.BoostSeconds is gone", Config.BoostSeconds, nil)
	end

	-- Ticket ui-art-and-content (R-0039, UI-21): the Shop footer is under 12 words, the Buy buttons are the coral primary, the Medium pack
	-- is the hero, and the purchase path is as it was. The window is read from Menus.luau (a client file, searched as text).
	do
		local menus = fs.readFile("src/client/Menus.luau")
		local footer = menus:match('local SHOP_FOOTER = "([^"]+)"')
		t.check("the footer constant exists", footer ~= nil)
		local words = 0
		for _ in (footer or ""):gmatch("%S+") do
			words += 1
		end
		t.check("the footer is under 12 words (" .. words .. ")", words > 0 and words < 12)
		t.check(
			"the footer is drawn at 16 px or more",
			menus:find("Text = SHOP_FOOTER", 1, true) ~= nil and menus:find("MaxTextSize = Config.UIKit.MinText", 1, true) ~= nil
		)
		local shop = menus:sub(menus:find("function Menus.openShop()", 1, true), (menus:find("-- Snack bar ---", 1, true)))
		t.check("the Buy buttons are chunky primary (coral)", shop:find('role = "primary",', 1, true) ~= nil)
		t.check("no purple Secondary Buy button is left", shop:find("BackgroundColor3 = UI.Colors.Secondary,", 1, true) == nil)
		t.check("the best-value pack is marked", shop:find('Text = "Best value"', 1, true) ~= nil and shop:find("bestKey", 1, true) ~= nil)
		t.check("the purchase call is unchanged", shop:find('Net.func("BuyProduct"):InvokeServer(key)', 1, true) ~= nil)
		t.check(
			"the restricted and unavailable messages are unchanged",
			shop:find("Ticket packs aren't available on your account. Keep earning tickets by playing!", 1, true) ~= nil
				and shop:find("The shop is unavailable right now. Your tickets are safe.", 1, true) ~= nil
		)
	end
end
