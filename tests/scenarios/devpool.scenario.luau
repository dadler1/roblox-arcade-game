--!nonstrict
-- Scenario: the Studio-only ("pool") DevCommand (ticket dev-fill-arcade-pool, R-0048 criterion 2). It sets the calling player's shared
-- arcade pool so a playtest can reach the full-pool state (the Earned today card's Mastery button) and the half-rate taper, through
-- the same PayoutRules the payout uses. It never creates tickets or aura, and a live server (not Studio) refuses every command.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("devcommands", "economy")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		local dev = w:require("src/server/DevCommands.luau")
		return svc, Game.config(w), dev, w:require("src/server/PayoutRules.luau"), w:require("src/shared/PoolLayout.luau")
	end

	local function nowOf(w): number
		return w.scheduler:unixNow()
	end

	-- The fruit that pay `tickets` tickets at full rate.
	local function fruitFor(Config, tickets: number): number
		return tickets * Config.Payouts.Snake.fruitPerTicket
	end

	scenario(t, "pool 90 fills today's pool: the client view is done, tickets and aura are untouched", { isStudio = true }, function(w)
		local _, Config, dev, PayoutRules, PoolLayout = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local ticketsBefore, auraBefore = profile.tickets, profile.flex
		w:clearEvents()
		dev.run("pool", 90, nil, nil, w:player(ann))
		local rec = profile.arcadePool
		w:expectEqual("earned is the whole pool", rec.earned, Config.Payouts.ArcadePool.Daily)
		w:expectEqual("the day is today (UTC)", rec.day, PayoutRules.utcDay(nowOf(w)))
		w:expectEqual("no ticket was created", Game.tickets(w, ann), ticketsBefore)
		w:expectEqual("no aura was created", profile.flex, auraBefore)
		local push = w:lastEvent(ann, "Profile")
		w:expect("the profile was pushed so the client redraws", push ~= nil)
		local view = PoolLayout.view(push.args[1].pool, w.scheduler:unixNow())
		w:expect("the client view reports done (the Mastery button shows)", view.done and view.earned == 90)
		w:expect("the next payout reports done too", w:require("src/server/TicketService.luau").paySnake(w:player(ann), fruitFor(Config, 1)).done == true)
	end)

	scenario(t, "pool 0 empties it and the Mastery button hides; the amount is clamped to the pool", { isStudio = true }, function(w)
		local _, Config, dev, _, PoolLayout = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		dev.run("pool", 90, nil, nil, w:player(ann))
		dev.run("pool", 0, nil, nil, w:player(ann))
		w:expectEqual("earned is 0", profile.arcadePool.earned, 0)
		w:expect("the client view is not done", not PoolLayout.view(w:lastEvent(ann, "Profile").args[1].pool, w.scheduler:unixNow()).done)
		dev.run("pool", 5000, nil, nil, w:player(ann))
		w:expectEqual("too big an amount is clamped to the pool", profile.arcadePool.earned, Config.Payouts.ArcadePool.Daily)
		dev.run("pool", -7, nil, nil, w:player(ann))
		w:expectEqual("a negative amount is clamped to 0", profile.arcadePool.earned, 0)
		dev.run("pool", nil, nil, nil, w:player(ann))
		w:expectEqual("no amount fills the pool", profile.arcadePool.earned, Config.Payouts.ArcadePool.Daily)
	end)

	scenario(t, "a game's full-rate share used up makes its next payout half rate", { isStudio = true }, function(w)
		local _, Config, dev = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local Tickets = w:require("src/server/TicketService.luau")
		dev.run("pool", 20, 0, "Snake", w:player(ann))
		w:expectEqual("Snake's share is used", profile.arcadePool.games.Snake, Config.Payouts.ArcadePool.Share.Snake)
		w:expectEqual("earned is the amount", profile.arcadePool.earned, 20)
		local before = Game.tickets(w, ann)
		local payout = Tickets.paySnake(w:player(ann), fruitFor(Config, 10)) -- 10 tickets wanted: all past the share, so half
		w:expect("the payout is the taper: half, never 0", payout.half == true and payout.tickets == 5)
		w:expectEqual("the balance moved by that payout alone", Game.tickets(w, ann), before + payout.tickets)
		dev.run("pool", 30, 0, { SnackDrop = 7, Nope = 9, Snake = 999 }, w:player(ann))
		w:expectEqual("a table sets those games", profile.arcadePool.games.SnackDrop, 7)
		w:expectEqual("a game's use is clamped to its share", profile.arcadePool.games.Snake, Config.Payouts.ArcadePool.Share.Snake)
		w:expect("an unknown game is dropped", profile.arcadePool.games.Nope == nil)
		dev.run("pool", 5, 0, { Snake = 20 }, w:player(ann))
		w:expectEqual("games used raise earned to at least their sum", profile.arcadePool.earned, 20)
	end)

	scenario(t, "a past UTC day makes the next payout roll the pool as a new day", { isStudio = true }, function(w)
		local _, Config, dev, PayoutRules = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local Tickets = w:require("src/server/TicketService.luau")
		dev.run("pool", 90, -1, nil, w:player(ann))
		w:expectEqual("the record is yesterday's", profile.arcadePool.day, PayoutRules.utcDay(nowOf(w)) - 1)
		local view = w:lastEvent(ann, "Profile").args[1].pool
		w:expectEqual("the pushed view shows today empty, never yesterday's full bar", view.earned, 0)
		local payout = Tickets.paySnake(w:player(ann), fruitFor(Config, 4))
		w:expectEqual("the payout was full rate on a fresh day", payout.tickets, 4)
		w:expectEqual("the pool rolled to today", profile.arcadePool.day, PayoutRules.utcDay(nowOf(w)))
		w:expectEqual("and holds only today's tickets", profile.arcadePool.earned, 4)
	end)

	scenario(t, "outside Studio every dev command is refused and no hook is made", { isStudio = false }, function(w)
		local _, _, dev = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local before = profile.arcadePool.earned
		local answer = dev.run("pool", 90, nil, nil, w:player(ann))
		w:expect("it answers that it is refused", string.find(answer, "Studio only", 1, true) ~= nil)
		w:expectEqual("the pool is unchanged", profile.arcadePool.earned, before)
		dev.start()
		w:expect("no hook was created", w.services.ServerStorage:FindFirstChild("DevCommands") == nil)
	end)

	scenario(t, "in Studio the hook exists and ('pool') works through it", { isStudio = true }, function(w)
		local _, _, dev = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		dev.start()
		local hook = w.services.ServerStorage:FindFirstChild("DevCommands")
		w:expect("the hook exists in Studio", hook ~= nil)
		w:expect("an unknown command is refused", string.find(dev.run("nope"), "unknown", 1, true) ~= nil)
		dev.run("pool", 12, nil, nil, w:player(ann))
		w:expectEqual("the pool was set", Game.profile(w, ann).arcadePool.earned, 12)
	end)
end
