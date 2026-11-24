--!nonstrict
-- The seasonal ticket wheel (card A3c) through the real WheelService, DataService and Catalog: it spins under Config.Season.id for
-- Config.Season.cost tickets, rolls only from the season's pool, stays shut while that pool is missing a rarity, and follows the
-- same rules as the ticket wheels (duplicate refunds, earned tickets only where paid random items are restricted).
-- Season items do not exist in the catalog yet (A4h and A4i), so each scenario adds its own. Each scenario loads its own copy of the modules.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("wheel", "season", "risk-high")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "WheelService" })
		local Config = Game.config(w)
		Config.Season.Open = true -- the season is closed in the shipped Config; the scenarios here test an open one
		local Catalog = w:require("src/shared/Catalog.luau")
		return Config, Catalog
	end

	-- Adds one fake season item for each rarity named. Every item is for Config.Season.id.
	local function addSeasonItems(Config, Catalog, rarities: { string })
		for _, rarity in rarities do
			table.insert(Catalog.Items, {
				id = "TestSeason" .. rarity,
				name = "Test Season " .. rarity,
				kind = "Pet",
				rarity = rarity,
				season = Config.Season.id,
			})
		end
	end

	local function spin(w, name: string, wheelId: any)
		local ok, message = w:invoke(name, "SpinWheel", wheelId)
		w:advance(4) -- the spin cooldown
		return ok, message
	end

	-- Catalog.get reads a table built when the module loads, so items added by a scenario are looked up in the list.
	local function itemOf(Catalog, id: string)
		for _, item in Catalog.Items do
			if item.id == id then
				return item
			end
		end
		return nil
	end

	local ALL = { "Common", "Rare", "Epic", "Legendary" }

	scenario(t, "a closed season has no wheel, whatever the pool holds (card 336)", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		Config.Season.Open = false
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		local ok, message = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the spin is refused", ok, false)
		w:expectEqual("it is an unknown wheel", message, "Unknown wheel.")
		w:expectEqual("no ticket is taken", Game.tickets(w, ann), 1000)
	end)

	scenario(t, "the seasonal wheel is shut while the season has no items", { isStudio = true }, function(w)
		local Config = boot(w)
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		local before = Game.tickets(w, ann)
		local ok, message = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the spin is refused", ok, false)
		w:expectEqual("it says coming soon", message, "This wheel is coming soon.")
		w:expectEqual("no ticket is taken", Game.tickets(w, ann), before)
	end)

	scenario(t, "a season pool that misses a rarity keeps the wheel shut", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, { "Common", "Rare", "Epic" }) -- no Legendary
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		local ok, message = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the spin is refused", ok, false)
		w:expectEqual("it says coming soon", message, "This wheel is coming soon.")
		w:expectEqual("no ticket is taken", Game.tickets(w, ann), 1000)
	end)

	scenario(t, "a complete season pool spins for the season price and drops a season item", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		local ok = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the spin works", ok, true)
		w:expectEqual("it costs Config.Season.cost", Game.tickets(w, ann), 1000 - Config.Season.cost)
		local result = w:lastEvent(ann, "WheelResult")
		w:expect("the client is told which wheel", result ~= nil and result.args[1].wheel == Config.Season.id)
		local itemId = result.args[1].itemId
		w:expect("the prize is a season item", itemOf(Catalog, itemId) ~= nil and itemOf(Catalog, itemId).season == Config.Season.id)
		w:expect("it is in the inventory", Game.profile(w, ann).inventory[itemId] == true)
	end)

	scenario(t, "the ticket wheels never drop a season item, and the season wheel never drops a ticket-pool item", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		local ann = Game.join(w, "Ann")
		local seasonCount, ticketCount = 0, 0
		for _ = 1, 30 do
			Game.profile(w, ann).tickets = 10000
			spin(w, "Ann", Config.Wheels[1].id)
			local fromTicket = w:lastEvent(ann, "WheelResult").args[1].itemId
			if itemOf(Catalog, fromTicket).season ~= nil then
				ticketCount += 1
			end
			spin(w, "Ann", Config.Season.id)
			local fromSeason = w:lastEvent(ann, "WheelResult").args[1].itemId
			if itemOf(Catalog, fromSeason).season ~= Config.Season.id then
				seasonCount += 1
			end
		end
		w:expectEqual("30 Basic spins gave no season item", ticketCount, 0)
		w:expectEqual("30 season spins gave only season items", seasonCount, 0)
	end)

	scenario(t, "a duplicate season prize refunds by rarity, as on the ticket wheels", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		local ann = Game.join(w, "Ann")
		local profile = Game.profile(w, ann)
		-- Own every season item: the next spin must be a duplicate.
		for _, rarity in ALL do
			profile.inventory["TestSeason" .. rarity] = true
		end
		profile.tickets = 1000
		spin(w, "Ann", Config.Season.id)
		local result = w:lastEvent(ann, "WheelResult").args[1]
		w:expectEqual("it is a duplicate", result.duplicate, true)
		local refund = Config.DuplicateRefunds[itemOf(Catalog, result.itemId).rarity]
		w:expectEqual("the refund is the rarity's refund", result.refund, refund)
		w:expectEqual("the balance is the price less the refund", Game.tickets(w, ann), 1000 - Config.Season.cost + refund)
	end)

	scenario(t, "the season wheel needs its price, and only earned tickets where paid random items are restricted", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		local ann = Game.join(w, "Ann")
		local profile = Game.profile(w, ann)
		profile.tickets = Config.Season.cost - 1
		profile.paidTickets = 0
		local ok, message = spin(w, "Ann", Config.Season.id)
		w:expectEqual("a short balance is refused", ok, false)
		w:expectEqual("it names the price", message, ("You need %d tickets."):format(Config.Season.cost))
		-- Bought tickets only, and the player is (or may be) restricted: refused. An unknown state counts as restricted.
		profile.tickets = 500
		profile.paidTickets = 500
		ok, message = spin(w, "Ann", Config.Season.id)
		w:expectEqual("bought tickets are refused where restricted", ok, false)
		w:expect("with the earned-tickets message", message ~= nil and message:find("earn by playing", 1, true) ~= nil)
		w:expectEqual("no ticket is taken", Game.tickets(w, ann), 500)
		ann:SetAttribute("ShopRestricted", false)
		ok = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the same tickets spin where paid random items are allowed", ok, true)
	end)

	scenario(t, "other wheel ids are still unknown", { isStudio = true }, function(w)
		local Config, Catalog = boot(w)
		addSeasonItems(Config, Catalog, ALL)
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		for _, bad in { "Season99", "", "Seasonal", 5, true } do
			local ok, message = spin(w, "Ann", bad)
			w:expectEqual("id " .. tostring(bad) .. " is refused", ok, false)
			w:expectEqual("as an unknown wheel", message, "Unknown wheel.")
		end
		w:expectEqual("no ticket is taken", Game.tickets(w, ann), 1000)
	end)
end
