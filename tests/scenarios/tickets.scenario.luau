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

	-- The single-player cabinets draw from one shared daily pool (R-0048 P2), through TicketService with real profiles.
	local SOLO = {
		{ method = "paySnake", unit = 2, payout = "Snake", key = "Snake" },
		{ method = "paySnackDrop", unit = 50, payout = "SnackDrop", key = "SnackDrop" },
		{ method = "payBasketToss", unit = 3, payout = "BasketToss", key = "BasketToss" },
		{ method = "payRunEscape", unit = 6, payout = "RunEscape", key = "RunEscape" },
	}

	-- Seconds from now to the next UTC midnight.
	local function untilMidnight(w): number
		local now = math.floor(w.scheduler:unixNow())
		return 86400 - now % 86400
	end

	for _, game in SOLO do
		scenario(
			t,
			game.method .. " pays full rate to its share, then half, then nothing once the pool is spent, until the UTC day ends",
			{ isStudio = true },
			function(w)
				local _, Config = boot(w)
				local Tickets = w:require("src/server/TicketService.luau")
				local ann = Game.join(w, "Ann", { userId = 1 })
				local pool = Config.Payouts.ArcadePool
				local share = pool.Share[game.key]
				local start = Game.tickets(w, ann)
				local first = Tickets[game.method](ann, (share - 5) * game.unit)
				w:expectEqual("inside the share pays in full", first.tickets, share - 5)
				w:expect("with no note", first.note == nil and not first.half)
				-- 100 tickets wanted: 5 at full rate, the other 95 at half (47), still inside the pool.
				local second = Tickets[game.method](ann, 100 * game.unit)
				w:expectEqual("past the share pays 5 at full rate and half of the rest", second.tickets, 5 + 47)
				w:expect(
					"it is marked half and says Half rate",
					second.half == true and second.note ~= nil and string.find(second.note, "Half rate", 1, true) ~= nil
				)
				local earned = share - 5 + 5 + 47
				local third = Tickets[game.method](ann, 100 * game.unit)
				w:expectEqual("another run pays half of 100 (50) until the pool runs out", third.tickets, pool.Daily - earned)
				w:expect(
					"the run that spends the pool says today's play tickets are done",
					third.done == true and third.note == "Today's play tickets are done."
				)
				local fourth = Tickets[game.method](ann, 100 * game.unit)
				w:expectEqual("nothing more today", fourth.tickets, 0)
				w:expect("and it says so", fourth.done == true and fourth.note ~= nil)
				w:expectEqual("the balance moved by exactly the pool", Game.tickets(w, ann), start + pool.Daily)
				w:expectEqual("the profile counts it", Game.profile(w, ann).arcadePool.earned, pool.Daily)
				w:expect("the taper was logged", limited(w, "taper") > 0)
				w:expect("and the pool spent was logged", limited(w, "pool") > 0)
				-- The pool renews at UTC midnight, not 24 hours after the first payout.
				w:advance(untilMidnight(w) - 5)
				w:expectEqual("still spent just before midnight UTC", Tickets[game.method](ann, 100 * game.unit).tickets, 0)
				w:advance(10)
				w:expectEqual("a new UTC day pays in full again", Tickets[game.method](ann, share * game.unit).tickets, share)
				w:expectEqual("its pool starts from that run", Game.profile(w, ann).arcadePool.earned, share)
			end
		)
	end

	scenario(t, "the old per-game cap record follows the pool, so an older server sharing the save sees a spent cap", { isStudio = true }, function(w)
		local _, Config, PayoutRules = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		for _, game in SOLO do
			local field = PayoutRules.legacyFieldFor(game.key)
			Game.profile(w, ann).arcadePool = PayoutRules.newPool() -- room for the whole share, whatever the others paid
			Tickets[game.method](ann, 30 * game.unit)
			local rec = Game.profile(w, ann)[field]
			w:expectEqual(game.method .. ": the old cap record shows the share used", rec.earned, Config.Payouts.ArcadePool.Share[game.key])
			w:expect(game.method .. ": with a window start", rec.t > 0)
		end
		-- A spent pool seals every old record, so an older server has nothing left to pay (the games this build never touched too).
		Game.profile(w, ann).arcadePool = PayoutRules.newPool()
		Game.profile(w, ann).snake = { t = 0, earned = 0 }
		Tickets.payBasketToss(ann, 10000)
		w:expect("the pool is spent", Game.profile(w, ann).arcadePool.earned == Config.Payouts.ArcadePool.Daily)
		w:expectEqual("Snake's old cap is sealed though Snake was never played", Game.profile(w, ann).snake.earned, Config.Payouts.ArcadePool.Share.Snake)
		w:expectEqual("so is the practice cap", Game.profile(w, ann).racePractice.earned, Config.Payouts.ArcadePool.Share.MountainRacersPractice)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "one pool is shared by every cabinet, so a week never pays more than 630", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local pool = Config.Payouts.ArcadePool
		local start = Game.tickets(w, ann)
		w:advance(untilMidnight(w) + 3600) -- start an hour into a UTC day
		for day = 1, 7 do
			local before = Game.tickets(w, ann)
			for round = 1, 30 do
				for _, game in SOLO do
					Tickets[game.method](ann, 40 * game.unit)
				end
				Tickets.payRacePractice(ann)
			end
			w:expectEqual(("day %d: every cabinet together pays exactly the pool"):format(day), Game.tickets(w, ann) - before, pool.Daily)
			w:advance(86400)
		end
		w:expectEqual("seven days pay 630", Game.tickets(w, ann) - start, 7 * pool.Daily)
	end)

	scenario(
		t,
		"a farm that plays across UTC midnight gets two pools in the hours around it but never more than one a UTC day",
		{ isStudio = true },
		function(w)
			local _, Config = boot(w)
			local Tickets = w:require("src/server/TicketService.luau")
			local ann = Game.join(w, "Ann", { userId = 1 })
			local pool = Config.Payouts.ArcadePool
			w:advance(untilMidnight(w) - 1800) -- half an hour before midnight UTC
			local before = Game.tickets(w, ann)
			for _ = 1, 20 do
				Tickets.paySnake(ann, 100)
			end
			w:expectEqual("the old day's pool is the most it can pay", Game.tickets(w, ann) - before, pool.Daily)
			w:advance(1800 + 1)
			local mid = Game.tickets(w, ann)
			for _ = 1, 20 do
				Tickets.paySnake(ann, 100)
			end
			w:expectEqual("the new UTC day pays its own pool", Game.tickets(w, ann) - mid, pool.Daily)
			for _ = 1, 20 do
				Tickets.paySnake(ann, 100)
			end
			w:expectEqual("and no more that day", Game.tickets(w, ann) - mid, pool.Daily)
		end
	)

	scenario(t, "a boosted solo payout is doubled inside the pool, which still holds", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 1000
		local pool = Config.Payouts.ArcadePool
		w:expectEqual("5 fruit-tickets boosted is 10", Tickets.paySnake(ann, 5 * Config.Payouts.Snake.fruitPerTicket).tickets, 10)
		-- Boosted: 200 wanted, 10 at full rate, 95 at half, trimmed to what the pool has left.
		w:expectEqual("the pool still holds", Tickets.paySnake(ann, 100 * Config.Payouts.Snake.fruitPerTicket).tickets, pool.Daily - 10)
		w:expectEqual("and nothing more", Tickets.paySnake(ann, 100 * Config.Payouts.Snake.fruitPerTicket).tickets, 0)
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
		w:expectEqual("the pool is unchanged", Game.profile(w, ann).arcadePool.earned, 0)
		-- A player without a profile is paid nothing, not an error.
		local ghost = w.instances.new("Player")
		ghost.UserId = 999
		w:expectEqual("no profile, no payout", Tickets.paySnake(ghost, 100).tickets, 0)
		w:expect("and no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "invalid scores pay nothing and leave the pool record valid", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local pool = Config.Payouts.ArcadePool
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
			-- The record is read again after every call: a paying call edits it. A new profile has day = 0 (no day started yet).
			local function untouched(label: string)
				local rec = Game.profile(w, ann).arcadePool
				w:expectEqual(label .. ": nothing earned", rec.earned, 0)
				w:expect(label .. ": earned is a number, not NaN", type(rec.earned) == "number" and rec.earned == rec.earned)
				w:expectEqual(label .. ": the pool day did not start", rec.day, 0)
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

			-- A huge but finite score pays the pool, no more, unboosted or boosted (the boost doubles a number that is already
			-- far above it).
			w:expectEqual(game.method .. ": a huge finite score pays exactly the pool", Tickets[game.method](ann, 1e300).tickets, pool.Daily)
			local rec = Game.profile(w, ann).arcadePool
			w:expectEqual(game.method .. ": the record holds the pool", rec.earned, pool.Daily)
			w:expect(game.method .. ": the record is a finite number", rec.earned == rec.earned and rec.earned < math.huge)
			w:expectEqual(game.method .. ": the balance moved by the pool", Game.tickets(w, ann), before + pool.Daily)
			w:advance(86401)
			Game.profile(w, ann).boostUntil = math.floor(w.scheduler:unixNow()) + 1000
			w:expectEqual(game.method .. ": a boosted huge score pays exactly the pool", Tickets[game.method](ann, 1e300).tickets, pool.Daily)
			w:expectEqual(game.method .. ": the boosted record holds the pool", Game.profile(w, ann).arcadePool.earned, pool.Daily)
			w:expectEqual(game.method .. ": the balance moved by two pools", Game.tickets(w, ann), before + 2 * pool.Daily)
			Game.profile(w, ann).boostUntil = 0
			before += 2 * pool.Daily
			-- The next game starts from a fresh pool, so wait the UTC day out first and reset the day marker.
			w:advance(86401)
			Game.profile(w, ann).arcadePool = { day = 0, earned = 0, games = {} }
		end
		w:expect("no handler errors at the end", #w.scheduler.errors == 0)
	end)

	scenario(t, "a damaged pool record in a save is repaired and pays normally", { isStudio = true }, function(w)
		boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local Config = Game.config(w)
		local pool = Config.Payouts.ArcadePool
		-- Loaded from the data store: an arcadePool with text fields and no games table.
		w.datastore:seed("PlayerData_studio", "u_1", {
			schemaVersion = 2,
			tickets = 5,
			arcadePool = { day = "x", earned = "lots", games = 5 },
		})
		local ann = Game.join(w, "Ann", { userId = 1 })
		local loaded = Game.profile(w, ann).arcadePool
		w:expect(
			"the saved pool is repaired on load and is today's",
			loaded.earned == 0 and type(loaded.games) == "table" and loaded.day == math.floor(w.scheduler:unixNow() / 86400)
		)
		-- Damage set in memory: NaN fields (the store would refuse to save them), a non-table, a bad games table.
		local damage = {
			function()
				return { day = math.floor(w.scheduler:unixNow() / 86400), earned = 0 / 0, games = {} }
			end,
			function()
				return { day = 0 / 0, earned = 3, games = {} }
			end,
			function()
				return 7
			end,
			function()
				return { day = math.floor(w.scheduler:unixNow() / 86400), earned = 3, games = "no" }
			end,
		}
		local expectedBalance = Game.tickets(w, ann)
		for i, make in damage do
			for _, case in SOLO do
				Game.profile(w, ann).arcadePool = make()
				local ok, pay = pcall(Tickets[case.method], ann, 4 * case.unit)
				w:expect(("damage %d: %s does not throw"):format(i, case.method), ok)
				w:expectEqual(("damage %d: %s pays normally"):format(i, case.method), if ok then pay.tickets else -1, 4)
				expectedBalance += 4
				local rec = Game.profile(w, ann).arcadePool
				w:expectEqual(("damage %d: %s: the record is repaired"):format(i, case.method), rec.earned, 4)
				w:expect(("damage %d: %s: with a numeric day"):format(i, case.method), type(rec.day) == "number" and rec.day == rec.day and rec.day > 0)
				-- The repaired record still holds the pool.
				w:expectEqual(
					("damage %d: %s: and still stops at the pool"):format(i, case.method),
					Tickets[case.method](ann, 1000 * case.unit).tickets,
					pool.Daily - 4
				)
				expectedBalance += pool.Daily - 4
			end
		end
		Game.profile(w, ann).arcadePool = 7
		local ok, pay = pcall(Tickets.payRacePractice, ann)
		w:expect("payRacePractice does not throw on a non-table record", ok)
		w:expectEqual("and pays the practice ticket", if ok then pay.tickets else -1, Config.Payouts.MountainRacers.practice)
		expectedBalance += Config.Payouts.MountainRacers.practice
		w:expectEqual("the record is a table again", Game.profile(w, ann).arcadePool.earned, Config.Payouts.MountainRacers.practice)
		w:expectEqual("the balance is exactly what was paid", Game.tickets(w, ann), expectedBalance)
		w:expect("no handler errors", #w.scheduler.errors == 0)
	end)

	scenario(t, "a profile saved before the pool loads without loss and counts what the old caps paid", { isStudio = true }, function(w)
		boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local Config = Game.config(w)
		local now = math.floor(w.scheduler:unixNow())
		-- A v2 save from the build before R-0048: per-game cap records and no arcadePool.
		w.datastore:seed("PlayerData_studio", "u_1", {
			schemaVersion = 2,
			tickets = 321,
			snake = { t = now - 600, earned = 20 }, -- Snake's old cap, spent ten minutes ago
			basketToss = { t = now - 600, earned = 8 },
			snackDrop = { t = now - 3 * 86400, earned = 20 }, -- long expired
		})
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		w:expectEqual("no tickets lost", profile.tickets, 321)
		w:expectEqual("today's pool counts what the old caps paid", profile.arcadePool.earned, 28)
		w:expectEqual("Snake's share is used up", profile.arcadePool.games.Snake, Config.Payouts.ArcadePool.Share.Snake)
		w:expectEqual("so Snake pays half rate now (10 fruit-tickets wanted: 5)", Tickets.paySnake(ann, 10 * Config.Payouts.Snake.fruitPerTicket).tickets, 5)
		w:expectEqual(
			"Snack Drop's expired cap counts for nothing: full rate",
			Tickets.paySnackDrop(ann, 10 * Config.Payouts.SnackDrop.pointsPerTicket).tickets,
			10
		)
		w:expect("the old fields are kept for an older server", profile.snake ~= nil and profile.snake.earned == 20)
		w:expect("no handler errors", #w.scheduler.errors == 0)
		-- A save without the old fields either (a brand-new key) starts with an empty pool.
		w.datastore:seed("PlayerData_studio", "u_2", { schemaVersion = 2, tickets = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:expectEqual("a save with no caps seeds an empty pool", Game.profile(w, bea).arcadePool.earned, 0)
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

	scenario(t, "Mountain Racers practice pays its small share at full rate, then 1 a finish while the pool has room", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local Tickets = w:require("src/server/TicketService.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local pool = Config.Payouts.ArcadePool
		local total, halfSeen = 0, false
		for _ = 1, pool.Share.MountainRacersPractice + 5 do
			local pay = Tickets.payRacePractice(ann)
			total += pay.tickets
			halfSeen = halfSeen or pay.half == true
		end
		w:expectEqual("a 1-ticket practice finish never tapers below 1", total, pool.Share.MountainRacersPractice + 5)
		w:expect("a 1-ticket finish past the share is paid in full, so it is not marked half", not halfSeen)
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
