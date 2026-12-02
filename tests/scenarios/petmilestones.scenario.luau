--!nonstrict
-- Scenario: Pet Book milestones (card pet-book-milestones, R-0084) through the real DataService, PetMilestoneService and remotes.
-- A claim pays the Config amount with one DataService.addTickets call (SKU PetBook_<id>) and sets the saved flag; a second claim, a
-- short count, a bad id, a profile that cannot save and a flood are refused with no change; two claims in one frame pay once; a claim,
-- a leave, a rejoin and the same claim again pays once; a veteran with 52 pets claims m10, m25 and m50 once each; the Profile push
-- carries the flags.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("economy", "risk-high", "petmilestones")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "PetMilestoneService" })
		local Config = Game.config(w)
		local Catalog = w:require("src/shared/Catalog.luau")
		local PetBook = w:require("src/shared/PetBook.luau")
		-- count every addTickets call the claim makes
		local Data = Game.data(w)
		local calls = {}
		local real = Data.addTickets
		Data.addTickets = function(player, amount, reason)
			table.insert(calls, { amount = amount, sku = reason and reason.sku })
			return real(player, amount, reason)
		end
		return Config, Catalog, PetBook, calls
	end

	-- the player owns exactly the first n listed pets
	local function own(w, PetBook, Catalog, name: string, n: number)
		local p = Game.profile(w, name)
		for i, item in PetBook.pets(Catalog.Items) do
			p.inventory[item.id] = if i <= n then true else nil
		end
	end

	local function claim(w, name: string, id: any)
		w:fire(name, "PetMilestoneClaim", id)
		w:advance(0.1)
		local event = w:lastEvent(name, "PetMilestoneResult")
		return event and event.args[1]
	end

	scenario(t, "a valid claim pays once through addTickets with the PetBook sku; a second claim is refused", { isStudio = true }, function(w)
		local Config, Catalog, PetBook, calls = boot(w)
		local ann = Game.join(w, "Ann")
		own(w, PetBook, Catalog, "Ann", 12)
		local before = Game.tickets(w, "Ann")
		local result = claim(w, "Ann", "m10")
		w:expectEqual("the answer pays 30", result and result.tickets, 30)
		w:expectEqual("the balance rose by the Config amount", Game.tickets(w, "Ann"), before + Config.PetBook.Milestones[1].tickets)
		w:expectEqual("exactly one addTickets call", #calls, 1)
		w:expectEqual("with the SKU PetBook_m10", calls[1].sku, "PetBook_m10")
		w:expectEqual("the flag is set", Game.profile(w, ann).petBookClaimed.m10, true)
		local push = w:lastEvent(ann, "Profile")
		w:expect("the profile push carries the flag", push and push.args[1].petBookClaimed and push.args[1].petBookClaimed.m10 == true)
		w:advance(5) -- past the rate limit
		local again = claim(w, "Ann", "m10")
		w:expectEqual("a second claim is refused: claimed", again and again.refused, "claimed")
		w:expectEqual("the balance does not change", Game.tickets(w, "Ann"), before + 30)
		w:expectEqual("still one addTickets call", #calls, 1)
	end)

	scenario(t, "short, bad ids and a flood are refused with no ticket or flag change", { isStudio = true }, function(w)
		local _, Catalog, PetBook, calls = boot(w)
		local ann = Game.join(w, "Ann")
		own(w, PetBook, Catalog, "Ann", 9)
		local before = Game.tickets(w, "Ann")
		w:expectEqual("9 pets: short", claim(w, "Ann", "m10").refused, "short")
		w:advance(2)
		w:expectEqual("an unknown id: id", claim(w, "Ann", "m5").refused, "id")
		w:advance(2)
		w:expectEqual("a number id: id", claim(w, "Ann", 10).refused, "id")
		w:advance(2)
		w:expectEqual("a table id: id", claim(w, "Ann", { "m10" }).refused, "id")
		w:advance(2)
		w:expectEqual("a long id: id", claim(w, "Ann", string.rep("m", 500)).refused, "id")
		w:advance(5)
		w:expectEqual("no ticket change", Game.tickets(w, "Ann"), before)
		w:expectEqual("no addTickets call", #calls, 0)
		w:expect("no flag", next(Game.profile(w, ann).petBookClaimed) == nil)
		-- a flood: the burst (4) is answered, the rest gets no answer and changes nothing
		own(w, PetBook, Catalog, "Ann", 12)
		w:clearEvents()
		for _ = 1, 30 do
			w:fire("Ann", "PetMilestoneClaim", "m10")
		end
		w:advance(0.1)
		w:expectEqual("the flood pays once", #calls, 1)
		w:expectEqual("the balance rose by 30 only", Game.tickets(w, "Ann"), before + 30)
		w:expect("calls over the limit get no answer", #w:events(ann, "PetMilestoneResult") <= 4)
	end)

	scenario(t, "two claims of the same goal in one frame pay once", { isStudio = true }, function(w)
		local _, Catalog, PetBook, calls = boot(w)
		Game.join(w, "Ann")
		own(w, PetBook, Catalog, "Ann", 30)
		local before = Game.tickets(w, "Ann")
		w:fire("Ann", "PetMilestoneClaim", "m10")
		w:fire("Ann", "PetMilestoneClaim", "m10")
		w:advance(0.1)
		w:expectEqual("one addTickets call", #calls, 1)
		w:expectEqual("paid once", Game.tickets(w, "Ann"), before + 30)
	end)

	scenario(t, "a profile that cannot save is refused with saving", { isStudio = true }, function(w)
		local _, Catalog, PetBook, calls = boot(w)
		w.datastore:failNext("UpdateAsync", 4)
		local ann = Game.join(w, "Ann", { userId = 11, settle = 15 })
		w:expect("a temporary profile", Game.data(w).isTemporary(ann))
		own(w, PetBook, Catalog, "Ann", 30)
		local before = Game.tickets(w, "Ann")
		w:expectEqual("refused: saving", claim(w, "Ann", "m10").refused, "saving")
		w:expectEqual("no ticket change", Game.tickets(w, "Ann"), before)
		w:expectEqual("no addTickets call", #calls, 0)
		w:expect("no flag", Game.profile(w, ann).petBookClaimed.m10 == nil)
	end)

	scenario(t, "claim, leave, rejoin, claim again: refused and paid once", { isStudio = true }, function(w)
		local _, Catalog, PetBook, calls = boot(w)
		Game.join(w, "Ann", { userId = 11 })
		own(w, PetBook, Catalog, "Ann", 12)
		w:expectEqual("the first claim pays", claim(w, "Ann", "m10").tickets, 30)
		local after = Game.tickets(w, "Ann")
		Game.leave(w, "Ann", 2)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expect("the save holds the flag", stored.petBookClaimed and stored.petBookClaimed.m10 == true)
		w:expectEqual("and the balance", stored.tickets, after)
		Game.join(w, "Ann", { userId = 11 })
		w:expectEqual("the rejoin loads the balance", Game.tickets(w, "Ann"), after)
		w:expectEqual("a claim after the rejoin is refused", claim(w, "Ann", "m10").refused, "claimed")
		w:expectEqual("the balance equals the balance after the first claim", Game.tickets(w, "Ann"), after)
		w:expectEqual("one addTickets call in all", #calls, 1)
	end)

	scenario(t, "a veteran with 52 pets claims m10, m25 and m50 once each and never m100", { isStudio = true }, function(w)
		local _, Catalog, PetBook, calls = boot(w)
		w.datastore:seed("PlayerData_studio", "u_12", { schemaVersion = 2, tickets = 100 }) -- an old save: no petBookClaimed field
		local bob = Game.join(w, "Bob", { userId = 12 })
		w:expect("the old save gets no flags", next(Game.profile(w, bob).petBookClaimed) == nil)
		own(w, PetBook, Catalog, "Bob", 52)
		local paid = 0
		for _, id in { "m10", "m25", "m50", "m100", "m10", "m25", "m50" } do
			local r = claim(w, "Bob", id)
			paid += (r and r.tickets) or 0
			w:advance(2)
		end
		w:expectEqual("paid 30 + 60 + 100 once", paid, 190)
		w:expectEqual("three addTickets calls", #calls, 3)
		w:expectEqual("the balance", Game.tickets(w, "Bob"), 100 + 190)
		w:expect("m100 is not claimed", Game.profile(w, bob).petBookClaimed.m100 == nil)
	end)
end
