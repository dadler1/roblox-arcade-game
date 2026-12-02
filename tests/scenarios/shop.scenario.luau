--!nonstrict
-- Scenario 1: Robux purchases through the real ShopService and DataService.
-- Covers: ProcessReceipt granted once per PurchaseId, the grant landing in the same save as the
-- receipt id, duplicate / late / out-of-order / racing deliveries, unknown products, a save that
-- fails and is retried, a player who left or whose profile could not load, and the BuyProduct and
-- GetShop remotes (restricted players, closed shop, bad keys).

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("shop", "receipts", "risk-high")

	local SMALL = "TicketsSmall"

	local function boot(w)
		-- These scenarios count balances from a 20-ticket welcome grant; the shipped grant (40, R-0076) is checked in firsthint.scenario.
		w:require("src/shared/Config.luau").StartingTickets = 20
		Game.start(w, { "Analytics", "DataService", "ShopService" })
		local Config = Game.config(w)
		return Config.Products[SMALL], Config.Products.TicketsMedium
	end

	scenario(t, "a purchase is granted once and saved with its receipt", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")
		w:expectEqual("a new player starts with the starting tickets", Game.tickets(w, ann), 20)

		local decision = w:deliverReceipt(ann, small.id, "p1")
		w:expect("the receipt is granted", w.market.isGranted(decision))
		w:expectEqual("the pack's tickets arrive", Game.tickets(w, ann), 20 + small.tickets)
		w:expectEqual("the tickets count as bought", Game.profile(w, ann).paidTickets, small.tickets)

		-- Grant before save: the value the data store holds right now already has the grant AND
		-- the receipt id, written together.
		local stored = Game.stored(w, ann)
		w:expectEqual("the save holds the new balance", stored.tickets, 20 + small.tickets)
		w:expect("the save holds the receipt id", table.find(stored.receipts, "p1") ~= nil)
		w:expect("the save keeps this server's lock", stored.session ~= nil and stored.session.id == Game.data(w).sessionId(ann))

		-- The client was told the new balance.
		local pushed = w:lastEvent(ann, "Profile")
		w:expectEqual("the Profile push has the new balance", pushed and pushed.args[1].tickets, 20 + small.tickets)
		w:expectEqual("the Profile push has the paid count", pushed and pushed.args[1].paidTickets, small.tickets)
	end)

	-- R-0065: the Medium pack grants its 350 tickets (300 plus a bonus of 50) through DataService.addTickets.
	scenario(t, "a Medium purchase grants 350 tickets through addTickets", { isStudio = true }, function(w)
		local _, medium = boot(w)
		w:expectEqual("the Medium pack is 350 tickets", medium.tickets, 350)
		local bob = Game.join(w, "Bob")
		local data = Game.data(w)
		local calls = {}
		local real = data.addTickets
		data.addTickets = function(player, amount, ...)
			table.insert(calls, amount)
			return real(player, amount, ...)
		end
		local decision = w:deliverReceipt(bob, medium.id, "m1")
		data.addTickets = real
		w:expect("the receipt is granted", w.market.isGranted(decision))
		w:expectEqual("addTickets was called once", #calls, 1)
		w:expectEqual("addTickets got 350", calls[1], 350)
		w:expectEqual("350 tickets arrive", Game.tickets(w, bob), 20 + 350)
		w:expectEqual("the 350 count as bought", Game.profile(w, bob).paidTickets, 350)
		w:expectEqual("the save holds the new balance", Game.stored(w, bob).tickets, 20 + 350)
	end)

	scenario(t, "a duplicate delivery of a granted purchase grants nothing more", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")
		w:deliverReceipt(ann, small.id, "p1")
		local savesBefore = w.datastore:count("UpdateAsync")
		for i = 1, 3 do
			local again = w:call(function()
				return w.market:deliverAgain("p1")
			end)
			w:expect("duplicate " .. i .. " is confirmed", w.market.isGranted(again))
		end
		w:expectEqual("the balance is unchanged after duplicates", Game.tickets(w, ann), 20 + small.tickets)
		w:expectEqual("one receipt id is stored", #Game.stored(w, ann).receipts, 1)
		w:expect("duplicates still confirm only after a save", w.datastore:count("UpdateAsync") > savesBefore)
	end)

	scenario(t, "a failed save is not confirmed, and the retry grants once", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")

		-- Every attempt of the receipt's save fails (DataService retries 4 times).
		w.datastore:failNext("UpdateAsync", 4)
		local decision = w:deliverReceipt(ann, small.id, "p1")
		w:expect("the receipt is NotProcessedYet", not w.market.isGranted(decision))
		w:expect("it stays pending for a retry", w.market.pending.p1 ~= nil)
		w:expect("the save failures were logged", #w:warnings("Receipt not processed, save failed") == 1)

		-- Nothing reached the data store: the grant is in memory only.
		local stored = Game.stored(w, ann)
		w:expectEqual("the stored balance did not change", stored.tickets, 20)
		w:expect("the stored receipts do not have it", table.find(stored.receipts, "p1") == nil)
		w:expectEqual("memory holds the grant", Game.tickets(w, ann), 20 + small.tickets)

		-- The store recovers; the engine delivers the same receipt again.
		local retried = w:marketCall("redeliver", "p1")
		w:expect("the retry is confirmed", w.market.isGranted(retried.p1))
		w:expectEqual("the grant happened once", Game.tickets(w, ann), 20 + small.tickets)
		w:expectEqual("now the save has it", Game.stored(w, ann).tickets, 20 + small.tickets)
		w:expect("and the receipt id", table.find(Game.stored(w, ann).receipts, "p1") ~= nil)
		w:expect("nothing is pending", next(w.market.pending) == nil)
	end)

	scenario(t, "a purchase that arrives after the player left is granted when they return", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann", { userId = 4242 })
		Game.leave(w, "Ann", 2)
		w:expectEqual("the final save kept the starting tickets", w.datastore:peek(Game.data(w).activeStoreName(), "u_4242").tickets, 20)

		-- The receipt arrives while nobody with that id is in the server.
		local decision = w:deliverReceipt(4242, small.id, "late-1")
		w:expect("it cannot be granted yet", not w.market.isGranted(decision))
		w:expect("it stays pending", w.market.pending["late-1"] ~= nil)
		w:expectEqual("nothing was written", w.datastore:peek(Game.data(w).activeStoreName(), "u_4242").tickets, 20)

		-- They come back; the engine delivers the pending purchase when they join.
		local back = Game.join(w, "Ann", { userId = 4242 })
		local retried = w:marketCall("redeliver")
		w:expect("granted after the return", w.market.isGranted(retried["late-1"]))
		w:expectEqual("tickets arrive on the new profile", Game.tickets(w, back), 20 + small.tickets)
		w:expectEqual("and are saved", Game.stored(w, back).tickets, 20 + small.tickets)
	end)

	scenario(t, "a purchase delivered while the profile is still loading waits for it", { isStudio = true, latency = 3 }, function(w)
		local small = boot(w)
		local ann = w:join("Ann") -- the load takes a few seconds of data store time
		w:expect("the profile is not there yet", Game.profile(w, ann) == nil)
		local decision = w:deliverReceipt(ann, small.id, "early-1")
		w:expect("the receipt waited for the profile and was granted", w.market.isGranted(decision))
		w:expectEqual("one grant on top of the starting tickets", Game.tickets(w, ann), 20 + small.tickets)
		w:expect("and it is stored", table.find(Game.stored(w, ann).receipts, "early-1") ~= nil)
	end)

	scenario(t, "a temporary profile is never charged or granted", { isStudio = true }, function(w)
		local small = boot(w)
		-- Every load attempt fails, so the player gets a temporary profile that is never saved.
		w.datastore:failNext("UpdateAsync", 4)
		local ann = Game.join(w, "Ann", { settle = 15 })
		w:expect("the player is on a temporary profile", Game.data(w).isTemporary(ann))
		w:expect("a Notice told them", w:lastEvent(ann, "Notice") ~= nil)

		local decision = w:deliverReceipt(ann, small.id, "temp-1")
		w:expect("the receipt is not confirmed", not w.market.isGranted(decision))
		w:expectEqual("no tickets were granted (a temporary profile starts empty)", Game.tickets(w, ann), 0)
		w:expect("it stays pending", w.market.pending["temp-1"] ~= nil)
		w:expect("BuyProduct refuses to take Robux", w:invoke(ann, "BuyProduct", SMALL) == false)
		w:expectEqual("no purchase prompt was opened", #w.market.prompts, 0)
	end)

	scenario(t, "an unknown product is never granted", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann")
		for _, id in { 0, 1, 99999, -5 } do
			local decision = w:deliverReceipt(ann, id, "unknown-" .. id)
			w:expect("product " .. id .. " is not confirmed", not w.market.isGranted(decision))
		end
		w:expectEqual("nothing was granted", Game.tickets(w, ann), 20)
		w:expectEqual("nothing was recorded as received", #Game.profile(w, ann).receipts, 0)
		w:expect("each was warned about", #w:warnings("Unknown product") == 4)
	end)

	-- A pack whose ticket amount is not a finite number above zero must never be confirmed: the
	-- player would be charged Robux and get nothing. The receipt stays unrecorded and pending, and a
	-- later valid delivery of the same id grants exactly once.
	scenario(t, "a pack with a bad ticket amount is refused, and a valid redelivery grants once", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")
		local good = small.tickets
		local cases = {
			{ "NaN", 0 / 0 },
			{ "+inf", math.huge },
			{ "-inf", -math.huge },
			{ "a string", "100" },
			{ "negative", -5 },
			{ "zero", 0 },
		}
		local granted = 0
		for _, case in cases do
			local label, bad = case[1], case[2]
			local id = "bad-" .. label
			small.tickets = bad
			local decision = w:deliverReceipt(ann, small.id, id)
			w:expect(label .. ": the receipt is NotProcessedYet", not w.market.isGranted(decision))
			w:expect(label .. ": it stays pending", w.market.pending[id] ~= nil)
			w:expect(label .. ": the receipt id is not recorded in memory", table.find(Game.profile(w, ann).receipts, id) == nil)
			w:expect(label .. ": nor in the save", table.find(Game.stored(w, ann).receipts, id) == nil)
			w:expectEqual(label .. ": nothing was granted", Game.tickets(w, ann), 20 + good * granted)
			w:expectEqual(label .. ": no bought tickets", Game.profile(w, ann).paidTickets, good * granted)

			-- The pack is fixed; the engine delivers the same receipt again.
			small.tickets = good
			local retried = w:marketCall("redeliver", id)
			w:expect(label .. ": the redelivery is confirmed", w.market.isGranted(retried[id]))
			granted += 1
			w:expectEqual(label .. ": it granted exactly once", Game.tickets(w, ann), 20 + good * granted)
			w:expect(label .. ": and the receipt id is recorded", table.find(Game.stored(w, ann).receipts, id) ~= nil)
			local again = w:marketCall("redeliver", id)
			w:expect(label .. ": nothing is pending any more, so a further delivery has nothing to deliver", again[id] == nil)
			w:expectEqual(label .. ": still granted once", Game.tickets(w, ann), 20 + good * granted)
		end
		w:expect("every refusal was warned about", #w:warnings("Grant failed") == #cases)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	-- The second line of defence: even when ShopRules lets a bad amount through, DataService
	-- refuses it, and the grant must report that, so the receipt is not confirmed.
	scenario(t, "a ticket change DataService refuses is never confirmed as a purchase", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")
		local ShopRules = w:require("src/server/ShopRules.luau")
		local realGrantFor = ShopRules.grantFor
		for _, case in { { "NaN", 0 / 0 }, { "+inf", math.huge }, { "-inf", -math.huge } } do
			local label = case[1]
			local id = "refused-" .. label
			local warnedBefore = #w:warnings("refused a ticket change")
			ShopRules.grantFor = function()
				return { tickets = case[2] }
			end
			local decision = w:deliverReceipt(ann, small.id, id)
			w:expect(label .. ": the receipt is NotProcessedYet", not w.market.isGranted(decision))
			w:expect(label .. ": it stays pending", w.market.pending[id] ~= nil)
			w:expect(label .. ": the receipt id is not recorded in memory", table.find(Game.profile(w, ann).receipts, id) == nil)
			w:expect(label .. ": nor in the save", table.find(Game.stored(w, ann).receipts, id) == nil)
			w:expectEqual(label .. ": the balance is unchanged", Game.tickets(w, ann), 20)
			w:expectEqual(label .. ": no bought tickets", Game.profile(w, ann).paidTickets, 0)
			w:expectEqual(label .. ": the refusal was logged once", #w:warnings("refused a ticket change") - warnedBefore, 1)

			ShopRules.grantFor = realGrantFor
			local retried = w:marketCall("redeliver", id)
			w:expect(label .. ": the redelivery is confirmed", w.market.isGranted(retried[id]))
			w:expectEqual(label .. ": it granted the pack once", Game.tickets(w, ann), 20 + small.tickets)
			-- Back to a new player's balance for the next case.
			Game.data(w).addTickets(ann, -small.tickets, nil)
			w:expectEqual(label .. ": reset for the next case", Game.tickets(w, ann), 20)
		end
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "purchases delivered out of order, with a duplicate, grant exactly their sum", { isStudio = true }, function(w)
		local small, medium = boot(w)
		local ann = Game.join(w, "Ann")
		local decisions = w:call(function()
			return w.market:deliverInOrder({
				{ ann, small.id, "a" },
				{ ann, medium.id, "b" },
				{ ann, small.id, "c" },
			}, { 2, 3, 1, 2, 1 }) -- b, c, a, then b and a again as duplicates
		end)
		for i, decision in decisions do
			w:expect("delivery " .. i .. " is confirmed", w.market.isGranted(decision))
		end
		local extra = w:deliverReceipt(ann, small.id, "d")
		w:expect("a later purchase is granted too", w.market.isGranted(extra))
		local expected = 20 + small.tickets * 3 + medium.tickets
		w:expectEqual("tickets are the sum of four distinct purchases", Game.tickets(w, ann), expected)
		w:expectEqual("and the stored value agrees", Game.stored(w, ann).tickets, expected)
		w:expectEqual("four receipt ids are stored", #Game.stored(w, ann).receipts, 4)
	end)

	scenario(t, "two deliveries of one purchase racing each other grant once", { isStudio = true, latency = 1 }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann", { settle = 3 })
		local receipt = w.market:newReceipt(ann, small.id, "race-1")
		local decisions = {}
		for i = 1, 2 do
			w.scheduler:spawn(function()
				decisions[i] = w.market.ProcessReceipt(receipt)
			end)
		end
		w:advance(10)
		w:expect("both finished", decisions[1] ~= nil and decisions[2] ~= nil)
		w:expect("both are confirmed", w.market.isGranted(decisions[1]) and w.market.isGranted(decisions[2]))
		w:expectEqual("tickets were granted once", Game.tickets(w, ann), 20 + small.tickets)
		w:expectEqual("the stored value agrees", Game.stored(w, ann).tickets, 20 + small.tickets)
		w:expectEqual("one receipt id", #Game.stored(w, ann).receipts, 1)
	end)

	scenario(t, "the receipt list is trimmed to the configured size", { isStudio = true }, function(w)
		local small = boot(w)
		local Config = Game.config(w)
		local ann = Game.join(w, "Ann")
		local max = Config.Data.MaxReceipts
		for i = 1, max + 5 do
			w:deliverReceipt(ann, small.id, "n" .. i)
		end
		w:expectEqual("memory keeps only the newest", #Game.profile(w, ann).receipts, max)
		w:expectEqual("the save does too", #Game.stored(w, ann).receipts, max)
		w:expect("the newest is kept", table.find(Game.stored(w, ann).receipts, "n" .. (max + 5)) ~= nil)
		w:expect("the oldest is gone", table.find(Game.stored(w, ann).receipts, "n1") == nil)
		w:expectEqual("every purchase was granted", Game.tickets(w, ann), 20 + small.tickets * (max + 5))
	end)

	scenario(t, "BuyProduct only prompts for a real, enabled product to a player who can be saved", { isStudio = true }, function(w)
		local small = boot(w)
		local ann = Game.join(w, "Ann")
		w:expect("a real product is accepted", w:invoke(ann, "BuyProduct", SMALL) == true)
		w:expectEqual("the Robux prompt opened once", #w.market.prompts, 1)
		w:expectEqual("for that product", w.market.prompts[1].productId, small.id)
		for _, bad in { "Nope", "", "__index", 5, true, {}, "ticketssmall" } do
			w:expect("key " .. tostring(bad) .. " is refused", w:invoke(ann, "BuyProduct", bad) == false)
		end
		w:expect("no key at all is refused", w:invoke(ann, "BuyProduct") == false)
		w:expectEqual("no other prompt opened", #w.market.prompts, 1)
	end)

	scenario(t, "a restricted player sees no shop and cannot buy", { isStudio = true }, function(w)
		boot(w)
		w.policy.default = { ArePaidRandomItemsRestricted = true }
		local ann = Game.join(w, "Ann")
		w:expectEqual("the HUD attribute is set", ann:GetAttribute("ShopRestricted"), true)
		local shop = w:invoke(ann, "GetShop")
		w:expect("the shop reports restricted", shop.restricted == true)
		for key, product in shop.products do
			w:expect(key .. " is not offered", product.enabled == false)
		end
		w:expect("BuyProduct is refused", w:invoke(ann, "BuyProduct", SMALL) == false)
		w:expectEqual("no prompt", #w.market.prompts, 0)
	end)

	scenario(t, "a policy lookup that fails counts as restricted", { isStudio = true }, function(w)
		boot(w)
		w.policy.failFor[7] = true
		local bea = Game.join(w, "Bea", { userId = 7 })
		w:expectEqual("restricted when the lookup fails", bea:GetAttribute("ShopRestricted"), true)
		w:expect("BuyProduct is refused", w:invoke(bea, "BuyProduct", SMALL) == false)
		local cal = Game.join(w, "Cal", { userId = 8 })
		w:expectEqual("another player is unaffected", cal:GetAttribute("ShopRestricted"), false)
		w:expect("and can buy", w:invoke(cal, "BuyProduct", SMALL) == true)
	end)

	scenario(t, "GetShop lists the live price from the dashboard", { isStudio = true }, function(w)
		local small, medium = boot(w)
		w.market:setProduct(small.id, { PriceInRobux = small.robux })
		w.market:setProduct(medium.id, { PriceInRobux = medium.robux })
		local ann = Game.join(w, "Ann")
		local shop = w:invoke(ann, "GetShop")
		w:expect("not restricted", shop.restricted == false)
		w:expectEqual("small pack price", shop.products[SMALL].price, small.robux)
		w:expectEqual("medium pack price", shop.products.TicketsMedium.price, medium.robux)
		w:expect("small pack enabled", shop.products[SMALL].enabled == true)
	end)

	scenario(t, "a live server keeps the ticket packs closed while prizes are placeholders", { isStudio = false }, function(w)
		boot(w)
		local Catalog = w:require("src/shared/Catalog.luau")
		local placeholders = false
		for _, item in Catalog.Items do
			if item.test and not item.season then
				placeholders = true
			end
		end
		local ann = Game.join(w, "Ann")
		local shop = w:invoke(ann, "GetShop")
		local buy = w:invoke(ann, "BuyProduct", SMALL)
		w:expectEqual("BuyProduct matches the release gate", buy, not placeholders)
		w:expectEqual("so does the listing", shop.products[SMALL].enabled, not placeholders)
		-- A receipt for a purchase made earlier is still honoured while the shop is closed.
		local decision = w:deliverReceipt(ann, Game.config(w).Products[SMALL].id, "gate-1")
		w:expect("receipts are processed regardless of the gate", w.market.isGranted(decision))
	end)
end
