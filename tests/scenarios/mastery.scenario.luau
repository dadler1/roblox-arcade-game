--!nonstrict
-- Scenario: Mastery through the real service path (R-0048 P3). A finished match at a station reaches MasteryService from
-- StationService; the XP lands in the profile, the client is told, and nothing else moves: no tickets from Mastery, no aura.

local fs = require("@lune/fs")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("mastery", "economy", "risk-high")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService", "MasteryService" })
		w:require("src/server/MasteryService.luau").start()
		return svc, Game.config(w), w:require("src/shared/MasteryRules.luau")
	end

	-- Shorter than a turn (Config.BoardGames.TurnSeconds, 30), so nobody times out; still over the 15 s minimum.
	local PLAY = 25

	-- `winner` beats `loser` after `seconds` of play (the match length Mastery counts).
	local function win(w, station, winner: string, loser: string, seconds: number)
		Game.sit(w, winner, station, 1)
		Game.sit(w, loser, station, 2)
		w:advance(seconds)
		Game.fourInRowWin(w, winner, loser, winner)
		return Game.lastResult(w, winner)
	end

	scenario(t, "a counted finish earns XP, a win earns the bonus, and Mastery pays no tickets", { isStudio = true }, function(w)
		local _, Config, Rules = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local annBefore, beaBefore = Game.tickets(w, ann), Game.tickets(w, bea)
		local result = win(w, station, "Ann", "Bea", PLAY)
		local mastery = Game.profile(w, ann).mastery
		local minutes = Rules.baseXp({ outcome = "loss", seconds = PLAY })
		w:expectEqual("the winner earned the minutes and the bonus", mastery.xp.FourInRow, minutes + Config.Mastery.BonusXp)
		w:expectEqual("the loser earned the minutes only", Game.profile(w, bea).mastery.xp.FourInRow, minutes)
		w:expect("the results line carries the XP", result.xp ~= nil and result.xp.gained == minutes + Config.Mastery.BonusXp and result.xp.level == 0)
		w:expectEqual("tickets moved by the payout alone (winner)", Game.tickets(w, ann), annBefore + result.tickets)
		w:expectEqual("tickets moved by the payout alone (loser)", Game.tickets(w, bea), beaBefore + Game.lastResult(w, bea).tickets)
		w:expect("the client got its Mastery state", w:lastEvent(ann, "MasteryState") ~= nil)
		local state = w:lastEvent(ann, "MasteryState").args[1]
		w:expect(
			"with the grant for the results",
			state.grant ~= nil and state.grant.gained == minutes + Config.Mastery.BonusXp and #state.view.rows == #Config.Mastery.Tracks
		)
		w:expect("no handler errors", #w.scheduler.errors == 0)
		local _ = Rules
	end)

	scenario(t, "a match too short, or a forfeit, earns no XP", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		local result = win(w, station, "Ann", "Bea", 1) -- an instant match
		w:expect("under the minimum nothing is earned", next(Game.profile(w, ann).mastery.xp) == nil)
		w:expect("and the results line is empty", result.xp == nil)
	end)

	scenario(t, "the same opponent pays half XP from the 6th match in 24 hours, never 0", { isStudio = true }, function(w)
		local _, Config, Rules = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		local gains = {}
		local full = Rules.baseXp({ outcome = "win", seconds = PLAY, bonus = true })
		for n = 1, 7 do
			-- Clear the versus cap (an unrelated limit) so every match is a full ticket match.
			Game.profile(w, "Ann").versus = { t = 0, earned = 0 }
			local before = Game.profile(w, ann).mastery.xp.FourInRow or 0
			win(w, station, "Ann", "Bea", PLAY)
			gains[n] = (Game.profile(w, ann).mastery.xp.FourInRow or 0) - before
		end
		for n = 1, 5 do
			w:expectEqual(("match %d against the same opponent is full XP"):format(n), gains[n], full)
		end
		w:expectEqual("the 6th is half (15 to 7)", gains[6], math.floor(full * Config.Mastery.RepeatFactor))
		w:expect("the 7th is not 0", gains[7] > 0)
	end)

	scenario(t, "a fault inside Mastery never stops a match from ending or the results from showing", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		-- A live profile whose Mastery state throws when read: the fault happens inside Mastery, after the match is decided.
		Game.profile(w, ann).mastery = setmetatable({}, {
			__index = function()
				error("boom")
			end,
		})
		Game.profile(w, bea).mastery = 5
		local result = win(w, station, "Ann", "Bea", PLAY)
		w:expect("the winner still gets results", result ~= nil and result.title == "You win!")
		w:expect("and so does the loser", Game.lastResult(w, bea) ~= nil)
		w:expect("both are free of the seats", not Game.seated(w, ann) and not Game.seated(w, bea))
		w:expect("a result line is simply absent", result.xp == nil or type(result.xp) == "table")
	end)

	scenario(t, "a client can show only a title it has earned; it cannot grant XP, levels or titles", { isStudio = true }, function(w)
		local _, Config, Rules = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		w:fire(ann, "MasteryTitle", "Checkers:50")
		w:advance(1)
		w:expectEqual("an unearned title is refused", profile.titleShown, "")
		for _, bad in { 5, {}, true, string.rep("x", 100), "Snake:10 ", "Aura:1" } do
			w:fire(ann, "MasteryTitle", bad)
			w:advance(1)
		end
		w:expectEqual("odd payloads change nothing", profile.titleShown, "")
		profile.mastery.xp.Snake = Rules.cumulative(10)
		w:fire(ann, "MasteryTitle", "Snake:10")
		w:advance(1)
		w:expectEqual("an earned title is set", profile.titleShown, "Snake:10")
		w:fire(ann, "MasteryTitle", "")
		w:advance(1)
		w:expectEqual("and can be cleared", profile.titleShown, "")
		w:fire(ann, "MasteryRequest")
		w:advance(1)
		local view = w:lastEvent(ann, "MasteryState").args[1].view
		w:expectEqual("the request answers with the list", #view.rows, #Config.Mastery.Tracks)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "damaged Mastery data in a save is repaired on load and the aura ledgers are untouched by Mastery", { isStudio = true }, function(w)
		boot(w)
		w.datastore:seed("PlayerData_studio", "u_1", {
			schemaVersion = 2,
			tickets = 7,
			flex = 321,
			auraPassive = 40000,
			mastery = { xp = { Snake = -2, Bogus = 9, Checkers = -4, Mancala = 1e15 }, day = "x", today = {} },
			titleShown = string.rep("z", 99),
		})
		local ann = Game.join(w, "Ann", { userId = 1 })
		local p = Game.profile(w, ann)
		w:expect("bad XP entries are dropped", p.mastery.xp.Snake == nil and p.mastery.xp.Checkers == nil and p.mastery.xp.Bogus == 9)
		w:expect("a huge one is capped", p.mastery.xp.Mancala == Game.config(w).Mastery.MaxXp)
		w:expectEqual("a long title id is cleared", p.titleShown, "")
		w:expectEqual("tickets are as saved", p.tickets, 7)
		w:expectEqual("the battle ledger is as saved", p.flex, 321)
		w:expectEqual("the passive ledger is as saved", p.auraPassive, 40000)
		-- A save from before Mastery has no fields at all and loads with the defaults.
		w.datastore:seed("PlayerData_studio", "u_2", { schemaVersion = 2, tickets = 3 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:expect("an old save loads with empty Mastery", next(Game.profile(w, bea).mastery.xp) == nil and Game.profile(w, bea).titleShown == "")
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	-- No Mastery path calls addTickets or touches either aura ledger (AC3): MasteryService and its pure rules never name them.
	t.test("no Mastery source mentions tickets or the aura ledgers (static scan)", function()
		for _, path in { "src/server/MasteryService.luau", "src/shared/MasteryRules.luau", "src/shared/MasteryAura.luau" } do
			local source = fs.readFile(path):gsub("%-%-[^\n]*", "")
			for _, word in
				{
					"addTickets",
					"TicketService",
					"TicketWallet",
					"AuraLedger",
					"AuraRules",
					"AuraService",
					"auraPassive",
					"%.flex",
					"ShopService",
					"ProcessReceipt",
				}
			do
				t.check(path .. " never mentions " .. word, source:find(word) == nil)
			end
		end
	end)
end
