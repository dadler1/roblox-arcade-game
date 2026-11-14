--!nonstrict
-- Scenario 3: tickets through the real service path. Matches played at a station pay through
-- StationService -> TicketService -> PayoutRules -> DataService.addTickets: diminishing returns
-- against one opponent, the boost, the daily cap on versus tickets, the daily caps of the solo
-- cabinets, and the rule that DataService.addTickets is the only place a balance changes.

local fs = require("@lune/fs")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("tickets", "economy", "risk-high")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc, Game.config(w), w:require("src/server/PayoutRules.luau")
	end

	-- `winner` beats `loser` at the station (winner sits first and moves first).
	local function win(w, station, winner: string, loser: string)
		Game.sit(w, winner, station, 1)
		Game.sit(w, loser, station, 2)
		Game.fourInRowWin(w, winner, loser, winner)
		return Game.lastResult(w, winner)
	end

	-- Clears the versus daily counter, so a test of repeat-opponent pay is not cut short by the 60-ticket cap
	-- (board wins pay 9 to 13 since R-0047: five wins in a row reach it).
	local function clearVersusCap(w, name: string)
		Game.profile(w, name).versus = { t = 0, earned = 0 }
	end

	-- PayoutLimited analytics events logged so far, by reason.
	local function limited(w, reason: string): number
		local n = 0
		for _, entry in w:require("src/server/Analytics.luau").recent() do
			if entry.kind == "custom" and entry.args.name == "PayoutLimited" and entry.args.fields.CustomField02 == reason then
				n += entry.args.value
			end
		end
		return n
	end

	scenario(t, "repeat matches against one opponent pay less, then nothing, and the window resets", { isStudio = true }, function(w)
		local _, Config, PayoutRules = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		local base = Config.Payouts.FourInRow.win
		local total = Config.StartingTickets
		for n = 1, 8 do
			local result = win(w, station, "Ann", "Bea")
			local expected = PayoutRules.amount(base, PayoutRules.multiplierFor(n - 1), false)
			w:expectEqual(("match %d pays %d"):format(n, expected), result.tickets, expected)
			total += expected
			w:expectEqual(("balance after match %d"):format(n), Game.tickets(w, ann), total)
			if expected == 0 then
				w:expect("the zero payout explains itself", result.note ~= nil and string.find(result.note, "No tickets", 1, true) ~= nil)
			elseif expected < base then
				w:expect("a reduced payout explains itself", result.note ~= nil and string.find(result.note, "Reduced", 1, true) ~= nil)
			else
				w:expect("a full payout has no note", result.note == nil)
			end
		end
		w:expect("the reduction was logged", limited(w, "repeatOpponent") > 0)
		w:expectEqual("the opponent is counted per game", Game.profile(w, ann).pairs["FourInRow:2"].n, 8)
		w:expectEqual("the loser's record counts too", Game.profile(w, "Bea").pairs["FourInRow:1"].n, 8)
		-- A day later the record has expired and the payout is full again.
		w:advance(Config.DiminishingReturns.WindowSeconds + 1)
		w:expectEqual("full pay after the window", win(w, station, "Ann", "Bea").tickets, base)
		w:expectEqual("with a fresh count", Game.profile(w, ann).pairs["FourInRow:2"].n, 1)
	end)

	scenario(t, "a different opponent starts at full pay", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local station = Game.station(w, "FourInRow")
		Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		Game.join(w, "Cal", { userId = 3 })
		for _ = 1, 5 do
			win(w, station, "Ann", "Bea")
		end
		clearVersusCap(w, "Ann")
		w:expectEqual("a new opponent pays in full", win(w, station, "Ann", "Cal").tickets, Config.Payouts.FourInRow.win)
	end)

	scenario(t, "forfeit wins pay the small forfeit amount and also diminish", { isStudio = true }, function(w)
		local _, Config, PayoutRules = boot(w)
		local station = Game.station(w, "FourInRow")
		Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		local base = Config.Payouts.FourInRow.forfeitWin
		for n = 1, 7 do
			Game.seatPair(w, station, "Ann", "Bea")
			w:fire("Bea", "LeaveSeat")
			w:advance(0)
			local expected = PayoutRules.amount(base, PayoutRules.multiplierFor(n - 1), false)
			w:expectEqual(("forfeit %d pays %d"):format(n, expected), Game.lastResult(w, "Ann").tickets, expected)
			w:expectEqual("the forfeiter gets nothing", Game.lastResult(w, "Bea").tickets, 0)
		end
	end)

	scenario(t, "the boost doubles a payout, applies after the reduction, and ends on time", { isStudio = true }, function(w)
		local _, Config, PayoutRules = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.join(w, "Bea", { userId = 2 })
		local base = Config.Payouts.FourInRow.win
		Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 100
		w:expectEqual("a boosted win is doubled", win(w, station, "Ann", "Bea").tickets, base * Config.BoostMultiplier)
		Game.profile(w, ann).boostUntil = 0
		win(w, station, "Ann", "Bea")
		win(w, station, "Ann", "Bea")
		-- The fourth match against Bea is at half pay; switch the boost on for it only.
		Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 100
		clearVersusCap(w, "Ann")
		local fourth = win(w, station, "Ann", "Bea")
		w:expectEqual("boosted and reduced: reduction first, then the boost", fourth.tickets, PayoutRules.amount(base, 0.5, true))
		w:advance(200)
		clearVersusCap(w, "Ann")
		local unboosted = win(w, station, "Ann", "Bea")
		w:expectEqual("after the boost ended", unboosted.tickets, PayoutRules.amount(base, 0.5, false))
	end)

	scenario(t, "versus tickets stop at the daily cap and come back after a day", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local cap, base = Config.Payouts.VersusDailyCap, Config.Payouts.FourInRow.win
		local earned = 0
		local opponents = math.ceil(cap / base) + 2
		for i = 1, opponents do
			local name = "Opp" .. i
			Game.join(w, name, { userId = 100 + i })
			local result = win(w, station, "Ann", name)
			earned += result.tickets
			local expected = math.min(base, cap - (earned - result.tickets))
			w:expectEqual(("opponent %d: pays what the cap leaves"):format(i), result.tickets, math.max(0, expected))
			if result.tickets < base then
				w:expect("a capped payout explains itself", result.note ~= nil and string.find(result.note, "Daily limit", 1, true) ~= nil)
			end
		end
		w:expectEqual("exactly the cap was earned", earned, cap)
		w:expectEqual("the balance agrees", Game.tickets(w, ann), Config.StartingTickets + cap)
		w:expectEqual("the profile counts it", Game.profile(w, ann).versus.earned, cap)
		w:expect("the cap was logged", limited(w, "versusCap") > 0)
		-- The window started at the first payout and renews a day later.
		w:advance(Config.SnakeCapWindowSeconds + 1)
		Game.join(w, "Fresh", { userId = 500 })
		w:expectEqual("pay resumes the next day", win(w, station, "Ann", "Fresh").tickets, base)
	end)

	scenario(t, "the cap is per player: the loser's cap and balance are untouched", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local station = Game.station(w, "FourInRow")
		Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		win(w, station, "Ann", "Bea")
		w:expectEqual("Bea earned nothing", Game.profile(w, bea).versus.earned, 0)
		w:expectEqual("her balance", Game.tickets(w, bea), Config.StartingTickets)
		win(w, station, "Bea", "Ann")
		w:expectEqual("and her win is paid in full against the other opponent record", Game.profile(w, bea).versus.earned, Config.Payouts.FourInRow.win)
	end)

	-- The single-player caps, through TicketService with real profiles.
	local SOLO = {
		{ method = "paySnake", unit = 2, cap = "dailyCap", payout = "Snake", field = "snake" },
		{ method = "paySnackDrop", unit = 50, cap = "dailyCap", payout = "SnackDrop", field = "snackDrop" },
		{ method = "payBasketToss", unit = 3, cap = "dailyCap", payout = "BasketToss", field = "basketToss" },
		{ method = "payRunEscape", unit = 6, cap = "dailyCap", payout = "RunEscape", field = "runEscape" },
	}

	for _, game in SOLO do
		scenario(t, game.method .. " pays up to its daily cap, then nothing, until the window ends", { isStudio = true }, function(w)
			local _, Config = boot(w)
			local Tickets = w:require("src/server/TicketService.luau")
			local ann = Game.join(w, "Ann", { userId = 1 })
			local cap = Config.Payouts[game.payout][game.cap]
			local start = Game.tickets(w, ann)
			local first = Tickets[game.method](ann, (cap - 5) * game.unit)
			w:expectEqual("under the cap pays in full", first.tickets, cap - 5)
			w:expect("with no note", first.note == nil)
			local second = Tickets[game.method](ann, 100 * game.unit)
			w:expectEqual("the rest of the cap", second.tickets, 5)
			w:expect("and a note saying so", second.note ~= nil and string.find(second.note, "limit", 1, true) ~= nil)
			local third = Tickets[game.method](ann, 100 * game.unit)
			w:expectEqual("nothing more today", third.tickets, 0)
			w:expectEqual("the balance moved by exactly the cap", Game.tickets(w, ann), start + cap)
			w:expectEqual("the profile counts it", Game.profile(w, ann)[game.field].earned, cap)
			w:expect("the limit was logged", limited(w, "dailyCap") > 0)
			-- Not a day yet.
			w:advance(Config.SnakeCapWindowSeconds - 100)
			w:expectEqual("still capped just before the window ends", Tickets[game.method](ann, 100 * game.unit).tickets, 0)
			w:advance(200)
			w:expectEqual("a new window pays again", Tickets[game.method](ann, 100 * game.unit).tickets, cap)
		end)
	end

	scenario(t, "a boosted solo payout is doubled but still capped", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 1000
		local cap = Config.Payouts.Snake.dailyCap
		w:expectEqual("5 fruit-tickets boosted is 10", Tickets.paySnake(ann, 5 * Config.Payouts.Snake.fruitPerTicket).tickets, 10)
		w:expectEqual("the cap still holds", Tickets.paySnake(ann, 100 * Config.Payouts.Snake.fruitPerTicket).tickets, cap - 10)
	end)

	scenario(t, "zero, negative and odd scores pay nothing and change nothing", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		for _, score in { 0, -5, 1, 49 } do
			w:expectEqual("score " .. score .. " pays nothing", Tickets.paySnackDrop(ann, score).tickets, 0)
		end
		w:expectEqual("the balance is unchanged", Game.tickets(w, ann), before)
		w:expectEqual("the cap record is unchanged", Game.profile(w, ann).snackDrop.earned, 0)
		-- A player without a profile is paid nothing, not an error.
		local ghost = w.instances.new("Player")
		ghost.UserId = 999
		w:expectEqual("no profile, no payout", Tickets.paySnake(ghost, 100).tickets, 0)
		w:expect("and no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "invalid scores pay nothing and leave the cap record valid", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local invalid = {
			{ "NaN", 0 / 0 },
			{ "+inf", math.huge },
			{ "-inf", -math.huge },
			{ "negative", -1000 },
			{ "a string", "1000" },
			{ "a table", {} },
			{ "a boolean", true },
			{ "nil", nil },
		}
		for _, game in SOLO do
			-- The record is read again after every call: a paying call replaces or edits it, and a
			-- stale reference would never see that. A new profile has t = 0 (no window started yet).
			local function untouched(label: string)
				local rec = Game.profile(w, ann)[game.field]
				w:expectEqual(label .. ": nothing earned", rec.earned, 0)
				w:expect(label .. ": earned is a number, not NaN", type(rec.earned) == "number" and rec.earned == rec.earned)
				w:expectEqual(label .. ": the cap window did not start", rec.t, 0)
			end
			for _, case in invalid do
				local label = game.method .. " with " .. case[1]
				local ok, pay = pcall(Tickets[game.method], ann, case[2])
				w:expect(label .. " does not throw", ok)
				w:expectEqual(label .. " pays nothing", if ok then pay.tickets else -1, 0)
				untouched(label)
			end
			w:expectEqual(game.method .. ": no balance moved", Game.tickets(w, ann), before)
			w:expect(game.method .. ": no handler errors", #w.scheduler.errors == 0)

			-- Today's behaviour for a huge but finite score is kept: it pays the daily cap, no more,
			-- unboosted or boosted (the boost doubles a number that is already far above the cap).
			local cap = Config.Payouts[game.payout][game.cap]
			w:expectEqual(game.method .. ": a huge finite score pays exactly the cap", Tickets[game.method](ann, 1e300).tickets, cap)
			local rec = Game.profile(w, ann)[game.field]
			w:expectEqual(game.method .. ": the record holds the cap", rec.earned, cap)
			w:expect(game.method .. ": the record is a finite number", rec.earned == rec.earned and rec.earned < math.huge)
			w:expectEqual(game.method .. ": the balance moved by the cap", Game.tickets(w, ann), before + cap)
			w:advance(Config.SnakeCapWindowSeconds + 1)
			Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 1000
			w:expectEqual(game.method .. ": a boosted huge score pays exactly the cap", Tickets[game.method](ann, 1e300).tickets, cap)
			w:expectEqual(game.method .. ": the boosted record holds the cap", Game.profile(w, ann)[game.field].earned, cap)
			w:expectEqual(game.method .. ": the balance moved by two caps", Game.tickets(w, ann), before + 2 * cap)
			Game.profile(w, ann).boostUntil = 0
			before += 2 * cap
			-- The next game starts from a fresh window for this one, so wait the window out first.
			w:advance(Config.SnakeCapWindowSeconds + 1)
		end
		w:expect("no handler errors at the end", #w.scheduler.errors == 0)
	end)

	scenario(t, "damaged cap records in a save are repaired and pay normally", { isStudio = true }, function(w)
		boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local Config = Game.config(w)
		-- Loaded from the data store: an empty record and one with a text window start.
		w.datastore:seed("PlayerData_studio", "u_1", {
			schemaVersion = 2,
			tickets = 5,
			snake = {},
			snackDrop = { t = "x", earned = 0 },
		})
		local ann = Game.join(w, "Ann", { userId = 1 })
		-- Damage set in memory: NaN fields (the store would refuse to save them) and a non-table.
		local profile = Game.profile(w, ann)
		profile.basketToss = { t = math.floor(w.scheduler:unixNow()), earned = 0 / 0 }
		profile.runEscape = { t = 0 / 0, earned = 3 }
		profile.racePractice = 7
		local cases = {
			{ method = "paySnake", unit = 2, field = "snake", payout = "Snake" },
			{ method = "paySnackDrop", unit = 50, field = "snackDrop", payout = "SnackDrop" },
			{ method = "payBasketToss", unit = 3, field = "basketToss", payout = "BasketToss" },
			{ method = "payRunEscape", unit = 6, field = "runEscape", payout = "RunEscape" },
		}
		local expectedBalance = Game.tickets(w, ann)
		for _, case in cases do
			local ok, pay = pcall(Tickets[case.method], ann, 4 * case.unit)
			w:expect(case.method .. " does not throw on a damaged record", ok)
			w:expectEqual(case.method .. " pays normally", if ok then pay.tickets else -1, 4)
			expectedBalance += 4
			local rec = Game.profile(w, ann)[case.field]
			w:expectEqual(case.method .. ": the record is repaired", rec.earned, 4)
			w:expect(case.method .. ": with a numeric window start", type(rec.t) == "number" and rec.t == rec.t and rec.t > 0)
			-- The repaired record still enforces the cap.
			local cap = Config.Payouts[case.payout].dailyCap
			w:expectEqual(case.method .. ": and still stops at the cap", Tickets[case.method](ann, 1000 * case.unit).tickets, cap - 4)
			expectedBalance += cap - 4
		end
		local ok, pay = pcall(Tickets.payRacePractice, ann)
		w:expect("payRacePractice does not throw on a non-table record", ok)
		w:expectEqual("and pays the practice ticket", if ok then pay.tickets else -1, Config.Payouts.MountainRacers.practice)
		expectedBalance += Config.Payouts.MountainRacers.practice
		w:expectEqual("the record is a table again", Game.profile(w, ann).racePractice.earned, Config.Payouts.MountainRacers.practice)
		w:expectEqual("the balance is exactly what was paid", Game.tickets(w, ann), expectedBalance)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	-- Every route that credits tickets ends in DataService.addTickets, so one guard there keeps a NaN
	-- or infinite amount out of the balance (it would never save). Gift, quest, shop, wheel refund,
	-- play, snack and dev grants are all reasons for that one function.
	scenario(t, "no ticket route can put NaN or infinity into a balance", { isStudio = true }, function(w)
		boot(w)
		local AnalyticsEvents = w:require("src/server/AnalyticsEvents.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local data = Game.data(w)
		local reasons = {
			gift = AnalyticsEvents.gift("Daily"),
			quest = AnalyticsEvents.quest("Daily"),
			shop = AnalyticsEvents.purchase("TicketsSmall"),
			wheelRefund = AnalyticsEvents.refund("Rare", 5),
			play = AnalyticsEvents.play("Snake"),
			snack = AnalyticsEvents.snack("FizzyCola"),
			dev = AnalyticsEvents.Dev,
		}
		local bad = {
			{ "NaN", 0 / 0 },
			{ "+inf", math.huge },
			{ "-inf", -math.huge },
			{ "a string", "50" },
			{ "a table", {} },
			{ "a boolean", true },
			{ "nil", nil },
		}
		local profile = Game.profile(w, ann)
		profile.paidTickets = 7
		local tickets, paid = profile.tickets, profile.paidTickets
		local pushes = #w:events(ann, "Profile")
		for name, reason in reasons do
			for _, case in bad do
				local label = name .. " with " .. case[1]
				local ok = pcall(data.addTickets, ann, case[2], reason)
				w:expect(label .. " does not throw", ok)
				w:expectEqual(label .. ": the balance is unchanged", profile.tickets, tickets)
				w:expectEqual(label .. ": the bought count is unchanged", profile.paidTickets, paid)
				w:expectEqual(label .. ": the shown balance is unchanged", ann:GetAttribute("Tickets"), tickets)
			end
		end
		w:expectEqual("a refused change sends the client nothing", #w:events(ann, "Profile"), pushes)
		w:expect("the refusals were logged", #w:warnings("not a finite number") > 0)
		-- A real amount still goes through the same function.
		data.addTickets(ann, 10, reasons.gift)
		w:expectEqual("a finite amount still pays", profile.tickets, tickets + 10)
		data.addTickets(ann, -4, reasons.snack)
		w:expectEqual("and a finite spend still spends", profile.tickets, tickets + 6)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "a leaderboard score that is not finite is never stored in the profile", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local game = Config.BestScores.Games[1]
		for _, case in { { "NaN", 0 / 0 }, { "+inf", math.huge }, { "-inf", -math.huge }, { "zero", 0 }, { "negative", -3 }, { "a string", "9" } } do
			local ok, result = pcall(svc.BoardService.record, ann, game, case[2])
			w:expect(case[1] .. " does not throw", ok)
			w:expect(case[1] .. " is not a personal best", result == nil)
			w:expect(case[1] .. " stores nothing", Game.profile(w, ann).bests[game] == nil)
		end
		local best = svc.BoardService.record(ann, game, 12)
		w:expectEqual("a real score is recorded", best and best.score, 12)
		w:expectEqual("and kept in the profile", Game.profile(w, ann).bests[game], 12)
		w:expect("+inf does not replace it", svc.BoardService.record(ann, game, math.huge) == nil)
		w:expectEqual("the best is still the real score", Game.profile(w, ann).bests[game], 12)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "Mountain Racers practice pays its small daily cap", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local cfg = Config.Payouts.MountainRacers
		local total = 0
		for _ = 1, cfg.practiceDailyCap + 5 do
			total += Tickets.payRacePractice(ann).tickets
		end
		w:expectEqual("practice stops at the cap", total, cfg.practiceDailyCap)
	end)

	scenario(t, "old-format and expired pair records are dropped when a profile loads", { isStudio = true }, function(w)
		boot(w)
		local now = math.floor(w.scheduler:unixNow())
		w.datastore:seed("PlayerData_studio", "u_1", {
			schemaVersion = 2,
			tickets = 5,
			pairs = {
				["777"] = { t = now, n = 9 }, -- the old shared format: no game prefix
				["FourInRow:2"] = { t = now - 10, n = 4 }, -- recent
				["FourInRow:3"] = { t = now - 3 * 24 * 3600, n = 4 }, -- expired
			},
		})
		local ann = Game.join(w, "Ann", { userId = 1 })
		local pairs = Game.profile(w, ann).pairs
		w:expect("the bare-id record is gone", pairs["777"] == nil)
		w:expect("the expired record is gone", pairs["FourInRow:3"] == nil)
		w:expectEqual("the recent record stays", pairs["FourInRow:2"].n, 4)
	end)

	-- addTickets is the single entry: no other server module writes a balance.
	local function lines(path: string)
		local out = {}
		for line in string.gmatch(fs.readFile(path), "[^\r\n]+") do
			table.insert(out, line)
		end
		return out
	end

	t.test("only DataService changes a player's balance (static scan of src/server)", function()
		local allowed = { ["DataService.luau"] = true, ["ProfileSchema.luau"] = true }
		local scanned, offenders = 0, {}
		local function scan(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif string.match(name, "%.luau$") and not allowed[name] then
					scanned += 1
					for number, line in lines(path) do
						local code = string.gsub(line, "%-%-.*$", "")
						-- profile.tickets = ..., p.tickets += ..., profile.paidTickets -= ...
						if string.find(code, "[%w_%]]%.tickets%s*[%+%-]?=[^=]") or string.find(code, "[%w_%]]%.paidTickets%s*[%+%-]?=[^=]") then
							table.insert(offenders, ("%s:%d: %s"):format(path, number, line))
						end
					end
				end
			end
		end
		scan("src/server")
		t.check(("scanned the server modules (%d)"):format(scanned), scanned > 30)
		t.deepEqual("no module besides DataService and ProfileSchema assigns a balance", offenders, {})
	end)
end
