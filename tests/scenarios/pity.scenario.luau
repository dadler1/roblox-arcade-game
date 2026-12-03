--!nonstrict
-- Scenario: the pick meter and the announce gate (card fair-claws, R-0048 criterion 3) through the real WheelService, DataService,
-- StationService and remotes. A claw play adds its price in points, a refused or season play adds none; a counted game adds
-- PlayPoints up to PlayDailyCap a day, a forfeit, a short game and a bot game add none; the meter changes no match result; the play
-- that fills the meter gives the exact pick at the normal price with pity = true and no announcement; SetPityTarget refuses what it
-- must; a restricted player fills and gets the meter with earned tickets; every change reaches the client in the Profile push.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("wheel", "economy", "risk-high")

	local PLAY = 25 -- seconds of play: over the 15 s minimum, under a board-game turn

	local function boot(w, extra)
		local names = { "Analytics", "DataService", "StationService", "WheelService", "BoardService", "QuestService" }
		for _, name in extra or {} do
			table.insert(names, name)
		end
		Game.start(w, names)
		local Config = Game.config(w)
		local PityRules = w:require("src/shared/PityRules.luau")
		local Catalog = w:require("src/shared/Catalog.luau")
		return Config, PityRules, Catalog
	end

	local function wheelOf(Config, id: string)
		for _, wheel in Config.Wheels do
			if wheel.id == id then
				return wheel
			end
		end
		return nil
	end

	local function spin(w, name: string, wheelId: any)
		local ok, message = w:invoke(name, "SpinWheel", wheelId)
		w:advance(5) -- the spin cooldown and the delayed announcement
		return ok, message
	end

	local function meter(w, name: string)
		return Game.profile(w, name).pity
	end

	-- The pity view in the player's latest Profile push.
	local function pushed(w, name: string)
		local event = w:lastEvent(name, "Profile")
		return event and event.args[1].pity
	end

	local function pick(w, name: string, id: any)
		w:fire(name, "SetPityTarget", id)
		w:advance(1.5) -- past PickGapSeconds, so the next call is a fresh one
	end

	-- `winner` beats `loser` at a Four in a Row station after `seconds` of play.
	local function win(w, station, winner: string, loser: string, seconds: number)
		Game.sit(w, winner, station, 1)
		Game.sit(w, loser, station, 2)
		w:advance(seconds)
		Game.fourInRowWin(w, winner, loser, winner)
		w:advance(0.5)
		return Game.lastResult(w, winner), Game.lastResult(w, loser)
	end

	-- Criterion 4 ----------------------------------------------------------------------------------------------------------------
	scenario(t, "a forced Basic Legendary is announced and a forced Super Epic Legendary is not", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann")
		local Wheel = w:require("src/server/WheelService.luau")
		Game.profile(w, ann).tickets = 1000
		w:clearEvents()
		Wheel.forceRarity(ann, "Legendary")
		spin(w, "Ann", "Basic")
		w:expect("Basic: the prize is a Legendary", w:lastEvent(ann, "WheelResult") ~= nil)
		w:expect("Basic: Announce fired", w:lastEvent(ann, "Announce") ~= nil)
		w:expect("Basic: VenueWheelWin fired", w:lastEvent(ann, "VenueWheelWin") ~= nil)
		w:clearEvents()
		Wheel.forceRarity(ann, "Legendary")
		spin(w, "Ann", "SuperEpic")
		w:expect("Super Epic: a prize came", w:lastEvent(ann, "WheelResult") ~= nil)
		w:expect("Super Epic: no Announce", w:lastEvent(ann, "Announce") == nil)
		w:expect("Super Epic: no VenueWheelWin", w:lastEvent(ann, "VenueWheelWin") == nil)
	end)

	-- Criteria 5 and 17 ----------------------------------------------------------------------------------------------------------
	scenario(t, "a claw play adds its price in points; a refused play and a season play add none; the push carries the meter", { isStudio = true }, function(w)
		local Config, _, Catalog = boot(w)
		local ann = Game.join(w, "Ann")
		Game.profile(w, ann).tickets = 1000
		spin(w, "Ann", "Epic")
		w:expectEqual("an Epic play adds 100", meter(w, "Ann").points, 100)
		w:expectEqual("the push after the play carries the points", pushed(w, "Ann").points, 100)
		w:expectEqual("the push carries the size", pushed(w, "Ann").size, Config.Pity.MeterSize)
		spin(w, "Ann", "Basic")
		w:expectEqual("a Basic play adds 50", meter(w, "Ann").points, 150)
		Game.profile(w, ann).tickets = 10
		local ok = spin(w, "Ann", "SuperEpic")
		w:expectEqual("a play with too few tickets is refused", ok, false)
		w:expectEqual("a refused play adds 0", meter(w, "Ann").points, 150)
		spin(w, "Ann", "NoSuchClaw")
		w:expectEqual("an unknown claw adds 0", meter(w, "Ann").points, 150)
		-- The season claw, opened with one test item a rarity.
		Config.Season.Open = true
		for _, rarity in Config.Rarities do
			table.insert(Catalog.Items, { id = "PitySeason" .. rarity, name = "Season " .. rarity, kind = "Pet", rarity = rarity, season = Config.Season.id })
		end
		Game.profile(w, ann).tickets = 1000
		local seasonOk = spin(w, "Ann", Config.Season.id)
		w:expectEqual("the season claw plays", seasonOk, true)
		w:expectEqual("a season play adds 0", meter(w, "Ann").points, 150)
	end)

	-- Criteria 6, 7 and 17 -------------------------------------------------------------------------------------------------------
	scenario(t, "a counted game adds PlayPoints, at most PlayDailyCap a day, and the push carries it", { isStudio = true }, function(w)
		local Config = boot(w)
		local station = Game.station(w, "FourInRow")
		Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		win(w, station, "Ann", "Bea", PLAY)
		w:expectEqual("the winner's game adds PlayPoints", meter(w, "Ann").points, Config.Pity.PlayPoints)
		w:expectEqual("the loser's game adds the same", meter(w, "Bea").points, Config.Pity.PlayPoints)
		w:expectEqual("the push after the game carries it", pushed(w, "Ann").points, Config.Pity.PlayPoints)
		for _ = 1, 7 do
			Game.profile(w, "Ann").versus = { t = 0, earned = 0 }
			win(w, station, "Ann", "Bea", PLAY)
		end
		w:expectEqual("eight games in one day add the cap", meter(w, "Ann").points, Config.Pity.PlayDailyCap)
		w:expectEqual("the day's count is the cap", meter(w, "Ann").playToday, Config.Pity.PlayDailyCap)
	end)

	scenario(t, "a short game, a forfeit and a bot game add no points", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		win(w, station, "Ann", "Bea", 1) -- under MinMatchSeconds
		w:expectEqual("a game under 15 s adds 0 (winner)", meter(w, "Ann").points, 0)
		w:expectEqual("a game under 15 s adds 0 (loser)", meter(w, "Bea").points, 0)
		-- A forfeit: Bea leaves her seat after 25 s of play.
		Game.sit(w, "Ann", station, 1)
		Game.sit(w, "Bea", station, 2)
		w:advance(PLAY)
		w:fire("Bea", "LeaveSeat")
		w:advance(1)
		local result = Game.lastResult(w, "Ann")
		w:expect("Ann's result is a forfeit win", result ~= nil and result.outcome ~= "win")
		w:expectEqual("a forfeit win adds 0", meter(w, "Ann").points, 0)
		w:expectEqual("a forfeit adds 0", meter(w, "Bea").points, 0)
		-- A bot game (StationService passes botMatch): onMatch is never called for it, and a direct call with a non-counted outcome adds 0.
		local Wheel = w:require("src/server/WheelService.luau")
		Wheel.onMatch(w:player("Ann"), { outcome = "forfeitWin", seconds = 60 })
		Wheel.onMatch(w:player("Ann"), { outcome = "dnf", seconds = 60 })
		Wheel.onMatch(w:player("Ann"), { outcome = "left", seconds = 60 })
		w:expectEqual("forfeit win, dnf and left add 0", meter(w, "Ann").points, 0)
	end)

	scenario(t, "with the meter on and off, the same games give the same tickets, outcomes, XP and messages", { isStudio = true }, function(w)
		boot(w, { "MasteryService" })
		local one = Game.station(w, "FourInRow")
		local two = Game.station(w, "FourInRow")
		for i, name in { "Ann", "Bea", "Cal", "Dee" } do
			Game.join(w, name, { userId = i })
		end
		local before = { Ann = Game.tickets(w, "Ann"), Bea = Game.tickets(w, "Bea"), Cal = Game.tickets(w, "Cal"), Dee = Game.tickets(w, "Dee") }
		local onWin, onLoss = win(w, one, "Ann", "Bea", PLAY)
		-- The meter off: the same game for a new pair, with WheelService.onMatch doing nothing.
		local Wheel = w:require("src/server/WheelService.luau")
		local real = Wheel.onMatch
		Wheel.onMatch = function() end
		local offWin, offLoss = win(w, two, "Cal", "Dee", PLAY)
		Wheel.onMatch = real
		w:expect("the meter was on for the first pair", meter(w, "Ann").points > 0)
		w:expectEqual("and off for the second", meter(w, "Cal").points, 0)
		for _, key in { "outcome", "tickets", "title", "note" } do
			w:expectEqual("winner's result " .. key, onWin[key], offWin[key])
			w:expectEqual("loser's result " .. key, onLoss[key], offLoss[key])
		end
		-- The detail line names the other player: the same line once the names are swapped.
		local function same(a, b, from, to)
			return (a or ""):gsub(from, to) == (b or "")
		end
		w:expect("winner's detail line", same(onWin.detail, offWin.detail, "Bea", "Dee"))
		w:expect("loser's detail line", same(onLoss.detail, offLoss.detail, "Ann", "Cal"))
		w:expectEqual("winner's XP line", onWin.xp and onWin.xp.gained, offWin.xp and offWin.xp.gained)
		w:expectEqual("winner's tickets moved the same", Game.tickets(w, "Ann") - before.Ann, Game.tickets(w, "Cal") - before.Cal)
		w:expectEqual("loser's tickets moved the same", Game.tickets(w, "Bea") - before.Bea, Game.tickets(w, "Dee") - before.Dee)
		w:expectEqual("winner's Mastery XP", Game.profile(w, "Ann").mastery.xp.FourInRow, Game.profile(w, "Cal").mastery.xp.FourInRow)
	end)

	-- Criteria 12 and 17 ---------------------------------------------------------------------------------------------------------
	scenario(t, "the play that fills the meter gives the exact pick at the normal price, with pity = true and no announcement", { isStudio = true }, function(w)
		local Config, PityRules = boot(w)
		local ann = Game.join(w, "Ann")
		local target = PityRules.choices(Game.profile(w, ann).inventory)[1].id
		pick(w, "Ann", target)
		w:expectEqual("the pick is saved", meter(w, "Ann").target, target)
		w:expectEqual("the push carries the pick", pushed(w, "Ann").target, target)
		local basic = wheelOf(Config, "Basic")
		Game.profile(w, ann).tickets = 1000
		meter(w, "Ann").points = Config.Pity.MeterSize - basic.cost
		w:clearEvents()
		spin(w, "Ann", "Basic")
		local result = w:lastEvent(ann, "WheelResult").args[1]
		w:expectEqual("the prize is the exact pick", result.itemId, target)
		local logged = false
		for _, e in w:require("src/server/Analytics.luau").recent() do
			if e.kind == "custom" and e.args.name == "WheelPrize" and e.args.fields.CustomField03 == "meter" then
				logged = true
			end
		end
		w:expect("WheelPrize logs the meter prize as meter (review finding 4)", logged)
		w:expectEqual("pity = true", result.pity, true)
		w:expectEqual("not a duplicate", result.duplicate, false)
		w:expectEqual("no refund", result.refund, 0)
		w:expectEqual("the normal price", Game.tickets(w, ann), 1000 - basic.cost)
		w:expect("the pet is owned", Game.profile(w, ann).inventory[target] == true)
		w:expectEqual("the pick is cleared", meter(w, "Ann").target, "")
		w:expectEqual("the meter dropped by MeterSize", meter(w, "Ann").points, 0)
		w:expectEqual("the push carries the cleared meter", pushed(w, "Ann").target, "")
		w:expect("a meter prize is not announced (even on the Basic claw)", w:lastEvent(ann, "Announce") == nil)
		w:expect("nor on the lobby wheel sign", w:lastEvent(ann, "VenueWheelWin") == nil)
		-- An ordinary play after it rolls as normal and never carries pity.
		spin(w, "Ann", "Basic")
		w:expectEqual("the next play is an ordinary roll", w:lastEvent(ann, "WheelResult").args[1].pity, nil)
	end)

	scenario(t, "a pick owned by the time the meter fills is cleared and the play rolls as normal", { isStudio = true }, function(w)
		local Config, PityRules = boot(w)
		local ann = Game.join(w, "Ann")
		local target = PityRules.choices(Game.profile(w, ann).inventory)[1].id
		pick(w, "Ann", target)
		Game.profile(w, ann).inventory[target] = true -- won somewhere else in between
		Game.profile(w, ann).tickets = 1000
		meter(w, "Ann").points = Config.Pity.MeterSize - 50
		spin(w, "Ann", "Basic")
		local result = w:lastEvent(ann, "WheelResult").args[1]
		w:expectEqual("no meter prize", result.pity, nil)
		w:expectEqual("the pick is cleared", meter(w, "Ann").target, "")
		w:expectEqual("the meter is kept", meter(w, "Ann").points, Config.Pity.MeterSize)
	end)

	-- Criterion 13 ---------------------------------------------------------------------------------------------------------------
	scenario(t, "SetPityTarget refuses bad picks and accepts an unowned pool Legendary and an empty pick", { isStudio = true }, function(w)
		local Config, PityRules, Catalog = boot(w)
		local ann = Game.join(w, "Ann")
		local choices = PityRules.choices(Game.profile(w, ann).inventory)
		local target, other = choices[1].id, choices[2].id
		local function refused(label: string, id: any)
			pick(w, "Ann", id)
			w:expectEqual(label .. " is refused", meter(w, "Ann").target, target)
		end
		pick(w, "Ann", target)
		w:expectEqual("an unowned pool Legendary is accepted", meter(w, "Ann").target, target)
		refused("a non-string", 42)
		refused("a table", { target })
		refused("an id over 64 characters", string.rep("x", Config.Pity.MaxTargetId + 1))
		refused("an unknown id", "NoSuchPet")
		local retired, epic
		for _, item in Catalog.Items do
			if item.retired == true and not retired then
				retired = item
			end
		end
		epic = Catalog.pool(nil).Epic[1]
		if retired then
			refused("a non-pet", retired.id)
		end
		refused("a non-Legendary", epic.id)
		Config.Season.Open = true
		table.insert(Catalog.Items, { id = "PitySeasonL", name = "Season L", kind = "Pet", rarity = "Legendary", season = Config.Season.id })
		refused("a season item", "PitySeasonL")
		Game.profile(w, ann).inventory[other] = true
		refused("an owned pet", other)
		Game.profile(w, ann).inventory[other] = nil
		-- Two calls inside PickGapSeconds: the second is refused.
		w:advance(Config.Pity.NoticeGapSeconds)
		w:clearEvents()
		w:fire("Ann", "SetPityTarget", other)
		w:fire("Ann", "SetPityTarget", "")
		w:advance(0.1)
		w:expectEqual("the first of two quick calls is taken", meter(w, "Ann").target, other)
		w:expect("the second was refused with a toast", w:lastEvent(ann, "Notice") ~= nil)
		w:advance(1.5)
		pick(w, "Ann", "")
		w:expectEqual("an empty pick clears it", meter(w, "Ann").target, "")
		meter(w, "Ann").points = 777
		pick(w, "Ann", target)
		pick(w, "Ann", other)
		w:expectEqual("changing the pick keeps the points", meter(w, "Ann").points, 777)
	end)

	scenario(t, "SetPityTarget refuses a loading profile", { isStudio = true, latency = 5 }, function(w)
		local _, PityRules = boot(w)
		local target = PityRules.choices({})[1].id
		local bea = Game.join(w, "Bea", { userId = 12, settle = 0 })
		w:expect("the profile is still loading", Game.profile(w, bea) == nil)
		w:fire(bea, "SetPityTarget", target)
		w:advance(15)
		w:expect("then it loaded", Game.profile(w, bea) ~= nil)
		w:expectEqual("the call while loading changed nothing", Game.profile(w, bea).pity.target, "")
	end)

	scenario(t, "SetPityTarget and game points refuse a temporary profile", { isStudio = true }, function(w)
		local _, PityRules = boot(w)
		local target = PityRules.choices({})[1].id
		-- A temporary profile (the data store cannot be read).
		w.datastore:failNext("UpdateAsync", 4)
		local ann = Game.join(w, "Ann", { userId = 11, settle = 15 })
		w:expect("Ann has a temporary profile", Game.data(w).isTemporary(ann))
		w:expectEqual("the client is told the meter is paused", ann:GetAttribute(w:require("src/shared/Config.luau").Pity.PausedAttribute), true)
		pick(w, "Ann", target)
		w:expectEqual("a temporary profile keeps no pick", Game.profile(w, ann).pity.target, "")
		Game.data(w).get(ann).tickets = 500
		w:advance(0)
		local Wheel = w:require("src/server/WheelService.luau")
		Wheel.onMatch(ann, { outcome = "win", seconds = 60 })
		w:expectEqual("a temporary profile gets no play points", Game.profile(w, ann).pity.points, 0)
	end)

	scenario(t, "a flood of SetPityTarget calls gets one push and at most one toast (RemoteGuard, review finding 1)", { isStudio = true }, function(w)
		local Config, PityRules = boot(w)
		local ann = Game.join(w, "Ann")
		local choices = PityRules.choices(Game.profile(w, ann).inventory)
		w:advance(2)
		w:clearEvents()
		for i = 1, 50 do
			w:fire("Ann", "SetPityTarget", choices[(i % 2) + 1].id)
			w:advance(0.02)
		end
		w:advance(0.1)
		w:expectEqual("50 calls in one second give one push (the one real change)", #w:events(ann, "Profile"), 1)
		w:expect("and at most one toast", #w:events(ann, "Notice") <= 1)
		w:expectEqual("the first call's pick is kept", meter(w, "Ann").target, choices[2].id)
		-- The same pick again is no change: no push.
		w:advance(Config.Pity.NoticeGapSeconds)
		w:clearEvents()
		w:fire("Ann", "SetPityTarget", choices[2].id)
		w:advance(0.1)
		w:expectEqual("setting the same pick sends no push", #w:events(ann, "Profile"), 0)
	end)

	scenario(t, "a play whose charge fails moves no meter and grants nothing (review roblox 3)", { isStudio = true }, function(w)
		local Config, PityRules = boot(w)
		local ann = Game.join(w, "Ann")
		local target = PityRules.choices(Game.profile(w, ann).inventory)[1].id
		pick(w, "Ann", target)
		Game.profile(w, ann).tickets = 1000
		meter(w, "Ann").points = Config.Pity.MeterSize - 50
		local Data = Game.data(w)
		local real = Data.addTickets
		Data.addTickets = function()
			return false
		end
		w:clearEvents()
		local ok = spin(w, "Ann", "Basic")
		Data.addTickets = real
		w:expectEqual("the play is refused", ok, false)
		w:expectEqual("the meter did not move", meter(w, "Ann").points, Config.Pity.MeterSize - 50)
		w:expectEqual("the pick stays", meter(w, "Ann").target, target)
		w:expect("no prize was sent", w:lastEvent(ann, "WheelResult") == nil)
		w:expect("the pet is not owned", Game.profile(w, ann).inventory[target] ~= true)
		local again = spin(w, "Ann", "Basic")
		w:expectEqual("the next play works (the spin lock was freed)", again, true)
	end)

	-- Criterion 15 ---------------------------------------------------------------------------------------------------------------
	scenario(t, "a restricted player fills and gets the meter with earned tickets; bought tickets stay blocked", { isStudio = true }, function(w)
		local Config, PityRules = boot(w)
		local ann = Game.join(w, "Ann")
		ann:SetAttribute("ShopRestricted", true)
		local target = PityRules.choices(Game.profile(w, ann).inventory)[1].id
		pick(w, "Ann", target)
		local profile = Game.profile(w, ann)
		profile.tickets, profile.paidTickets = 500, 500
		local ok = spin(w, "Ann", "Basic")
		w:expectEqual("bought tickets cannot be spun", ok, false)
		w:expectEqual("so they add no points", meter(w, "Ann").points, 0)
		profile.tickets, profile.paidTickets = 1000, 500 -- 500 earned
		meter(w, "Ann").points = Config.Pity.MeterSize - 50
		local ok2 = spin(w, "Ann", "Basic")
		w:expectEqual("earned tickets spin", ok2, true)
		local result = w:lastEvent(ann, "WheelResult").args[1]
		w:expectEqual("the meter gives the pick", result.itemId, target)
		w:expectEqual("with pity = true", result.pity, true)
		w:expectEqual("the bought tickets are untouched", Game.profile(w, ann).paidTickets, 500)
		-- The unrestricted treatment for contrast: nil (unknown) is restricted too.
		ann:SetAttribute("ShopRestricted", nil)
		profile.tickets, profile.paidTickets = 300, 300
		w:expectEqual("unknown restriction blocks bought tickets", (spin(w, "Ann", "Basic")), false)
	end)
end
