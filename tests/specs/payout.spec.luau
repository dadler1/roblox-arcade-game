-- Ticket payout rules: repeat-opponent reductions per game, the 24-hour
-- window, boost order, and cleanup of old saved records.

return function(t)
	local PayoutRules = t.load("src/server/PayoutRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local DAY = Config.DiminishingReturns.WindowSeconds
	local now = 1_000_000

	do
		local pairs = {}
		local key = PayoutRules.pairKey("Checkers", 42)
		local mults = {}
		for i = 1, 8 do
			mults[i] = PayoutRules.record(pairs, key, now + i)
		end
		t.check("matches 1-3 pay 100%", mults[1] == 1 and mults[2] == 1 and mults[3] == 1)
		t.check("matches 4-6 pay 50%", mults[4] == 0.5 and mults[5] == 0.5 and mults[6] == 0.5)
		t.check("matches 7+ pay 0%", mults[7] == 0 and mults[8] == 0)
	end

	do
		local pairs = {}
		for _ = 1, 6 do
			PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 42), now)
		end
		t.equal("other game starts fresh", PayoutRules.record(pairs, PayoutRules.pairKey("Mancala", 42), now), 1)
		t.equal("same game still reduced", PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 42), now), 0)
		t.equal("other opponent starts fresh", PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 7), now), 1)
	end

	do
		local pairs = {}
		local key = PayoutRules.pairKey("FourInRow", 42)
		for _ = 1, 7 do
			PayoutRules.record(pairs, key, now)
		end
		t.equal("still zero just before 24h", PayoutRules.record(pairs, key, now + DAY - 1), 0)
		t.equal("resets 24h after the first match", PayoutRules.record(pairs, key, now + DAY), 1)
	end

	t.equal("full payout", PayoutRules.amount(4, 1, false), 4)
	t.equal("half payout", PayoutRules.amount(4, 0.5, false), 2)
	t.equal("half payout rounds down", PayoutRules.amount(1, 0.5, false), 0)
	t.equal("boost doubles after the reduction", PayoutRules.amount(1, 0.5, true), 1)
	t.equal("boost never revives 0%", PayoutRules.amount(6, 0, true), 0)
	t.equal("boost on a full payout", PayoutRules.amount(6, 1, true), 12)

	do
		local pairs: any = {
			["42"] = { t = now, n = 5 }, -- old shared format
			["Checkers:42"] = { t = now, n = 2 },
			["Mancala:42"] = { t = now - DAY, n = 9 }, -- expired
		}
		PayoutRules.prune(pairs, now)
		t.check("old format dropped", pairs["42"] == nil)
		t.check("current record kept", pairs["Checkers:42"] ~= nil)
		t.check("expired record dropped", pairs["Mancala:42"] == nil)
	end
	-- The versus daily cap (B1a): a budget per window, taken in pieces.
	do
		local cap = Config.Payouts.VersusDailyCap
		local rec = { t = 0, earned = 0 }
		t.equal("the first take starts the window and is paid", PayoutRules.takeCapped(rec, now, 7, cap), 7)
		t.equal("the window starts at the first payout", rec.t, now)
		t.equal("a take inside the budget is paid in full", PayoutRules.takeCapped(rec, now + 60, cap - 7, cap), cap - 7)
		t.equal("nothing is left once the cap is reached", PayoutRules.takeCapped(rec, now + 120, 9, cap), 0)
		t.equal("the earned total stops at the cap", rec.earned, cap)

		local partial = { t = now, earned = cap - 4 }
		t.equal("a take past the cap is trimmed to what is left", PayoutRules.takeCapped(partial, now + 5, 9, cap), 4)
		t.equal("a zero payout stays zero", PayoutRules.takeCapped({ t = now, earned = 0 }, now, 0, cap), 0)
		t.equal("the budget renews a day after the window started", PayoutRules.takeCapped(rec, now + Config.SnakeCapWindowSeconds, 9, cap), 9)
		t.equal("a renewed window restarts the count", rec.earned, 9)
		local broken: any = { t = "x" }
		t.equal("a malformed record counts as an expired window", PayoutRules.takeCapped(broken, now, 5, cap), 5)
		t.equal("and is repaired", broken.earned, 5)
		local nanEarned: any = { t = now, earned = 0 / 0 }
		t.equal("a NaN total counts as an expired window", PayoutRules.takeCapped(nanEarned, now, 5, cap), 5)
		t.equal("and is repaired to a number", nanEarned.earned, 5)
		local nanStart: any = { t = 0 / 0, earned = 3 }
		t.equal("a NaN window start counts as an expired window", PayoutRules.takeCapped(nanStart, now, 5, cap), 5)
		t.equal("and starts at now", nanStart.t, now)
		local infTotal: any = { t = now, earned = math.huge }
		t.equal("an infinite total counts as an expired window", PayoutRules.takeCapped(infTotal, now, 5, cap), 5)
		t.check(
			"one account can't pass the cap by playing 20 wins",
			(function()
				local r, total = { t = 0, earned = 0 }, 0
				for i = 1, 20 do
					total += PayoutRules.takeCapped(r, now + i, Config.Payouts.FourInRow.win, cap)
				end
				return total == cap
			end)()
		)
	end

	-- TicketService.unitsOf divides a score by these; zero, negative or non-finite would break it.
	for game, field in { Snake = "fruitPerTicket", SnackDrop = "pointsPerTicket", BasketToss = "pointsPerTicket", RunEscape = "pointsPerTicket" } do
		local perTicket = Config.Payouts[game][field]
		t.check(game .. "." .. field .. " is a positive, finite number", type(perTicket) == "number" and perTicket > 0 and perTicket < math.huge)
	end
	-- The shared arcade pool (R-0048 P2): full rate to a game's share, then half rate, never 0 while the pool has room.
	do
		local pool = Config.Payouts.ArcadePool
		local D = PayoutRules.utcDay(now)
		local base = D * 86400
		local function fresh()
			local rec = PayoutRules.newPool()
			rec.day = D -- today's, so what a test sets is not cleared as an old day
			return rec
		end
		t.equal("a UTC day is a whole number of days", PayoutRules.utcDay(86400 * 5 + 3), 5)
		t.equal("the last second of a UTC day belongs to it", PayoutRules.utcDay(86400 * 5 - 1), 4)
		for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice", "FizzFloat" } do
			local share = pool.Share[game]
			t.check(game .. " has a positive, finite share", type(share) == "number" and share > 0 and share < math.huge)
		end
		do
			local rec = fresh()
			local r = PayoutRules.takePooled(rec, base + 10, "Snake", 12)
			t.equal("inside the share a run pays in full", r.amount, 12)
			t.check("and is not marked half or done", not r.half and not r.done and r.taperLost == 0 and r.poolLost == 0)
			local r2 = PayoutRules.takePooled(rec, base + 20, "Snake", 8)
			t.equal("up to the share is still full rate", r2.amount, 8)
			t.equal("the game has used its whole share", rec.games.Snake, pool.Share.Snake)
			local r3 = PayoutRules.takePooled(rec, base + 30, "Snake", 10)
			t.equal("past the share a run pays half", r3.amount, 5)
			t.check("marked half, with what the taper held back", r3.half and r3.taperLost == 5 and not r3.done)
			t.equal("full-rate use stops at the share", rec.games.Snake, pool.Share.Snake)
			t.equal("the pool counts what was paid", rec.earned, 25)
		end
		do
			local rec = fresh()
			rec.games.Snake = 18
			local r = PayoutRules.takePooled(rec, base, "Snake", 5)
			t.equal("a run that straddles the share splits: 2 at full, 3 at half (1)", r.amount, 3)
			t.check("and counts as half", r.half)
		end
		do
			-- Never 0 while the pool has room, even for one ticket past the share.
			local rec = fresh()
			rec.games.BasketToss = pool.Share.BasketToss
			t.equal("one ticket past the share still pays 1", PayoutRules.takePooled(rec, base, "BasketToss", 1).amount, 1)
			t.equal("three past the share pay 1 (half rounded down)", PayoutRules.takePooled(rec, base, "BasketToss", 3).amount, 1)
			t.equal("four past the share pay 2", PayoutRules.takePooled(rec, base, "BasketToss", 4).amount, 2)
			t.equal("a run that wanted nothing pays nothing", PayoutRules.takePooled(rec, base, "BasketToss", 0).amount, 0)
			local practice = fresh()
			practice.games.MountainRacersPractice = pool.Share.MountainRacersPractice
			t.equal("a 1-ticket practice run never tapers below 1", PayoutRules.takePooled(practice, base, "MountainRacersPractice", 1).amount, 1)
		end
		do
			-- The pool is the ceiling for the day, whatever mix of games.
			local rec = fresh()
			local total, plays = 0, 0
			for i = 1, 500 do
				local game = ({ "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice" })[i % 5 + 1]
				total += PayoutRules.takePooled(rec, base + i, game, 6).amount
				plays += 1
			end
			t.equal("500 plays pay exactly the pool", total, pool.Daily)
			t.equal("and the record agrees", rec.earned, pool.Daily)
			local over = PayoutRules.takePooled(rec, base + 999, "Snake", 9)
			t.equal("a spent pool pays nothing", over.amount, 0)
			t.check("and says so", over.done and over.poolLost > 0)
			local last = fresh()
			last.earned = pool.Daily - 1
			local trimmed = PayoutRules.takePooled(last, base, "Snake", 6)
			t.equal("the last ticket of the pool is paid", trimmed.amount, 1)
			t.check("the take that spends the pool is marked done", trimmed.done and trimmed.poolLost == 5)
		end
		do
			-- UTC days: a new day is a new pool, a minute before midnight is still the old one.
			local rec = fresh()
			for i = 1, 40 do
				PayoutRules.takePooled(rec, base + 86399 - i, "Snake", 9)
			end
			t.equal("late on a UTC day the pool is spent", rec.earned, pool.Daily)
			t.equal("the last second of the day pays nothing", PayoutRules.takePooled(rec, base + 86399, "Snake", 9).amount, 0)
			local r = PayoutRules.takePooled(rec, base + 86400, "Snake", 9)
			t.equal("the first second of the next UTC day pays in full again", r.amount, 9)
			t.equal("the new day's record starts over", rec.day, D + 1)
			t.equal("and its shares start over", rec.games.Snake, 9)
			-- Going back to an earlier day (a clock step) never stacks a second pool onto the later one.
			local back = PayoutRules.takePooled(rec, base, "Snake", 9)
			t.check("an earlier day is a fresh pool, not extra room (it replaces the record)", back.amount == 9 and rec.day == D)
		end
		do
			-- Damaged records start a fresh day and never throw.
			for label, broken in
				{
					["an empty table"] = {},
					["a text day"] = { day = "x", earned = 3, games = {} },
					["NaN earned"] = { day = D, earned = 0 / 0, games = {} },
					["infinite earned"] = { day = D, earned = math.huge, games = {} },
					["no games table"] = { day = D, earned = 3 },
				}
			do
				local rec: any = broken
				local ok, r = pcall(PayoutRules.takePooled, rec, base, "Snake", 5)
				t.check(label .. " does not throw", ok)
				t.equal(label .. " pays normally", if ok then r.amount else -1, 5)
				t.check(label .. " is repaired", rec.day == D and rec.earned == 5 and type(rec.games) == "table")
			end
			local huge = fresh()
			huge.day = D
			huge.earned = 5
			huge.games = { Snake = 1e300, SnackDrop = -4, BasketToss = 0 / 0 }
			t.equal("an absurd saved share is capped to the share", PayoutRules.takePooled(huge, base, "Snake", 6).amount, 3)
			t.equal("a negative share counts as unused", PayoutRules.takePooled(huge, base, "SnackDrop", 6).amount, 6)
			t.equal("a NaN share counts as unused", PayoutRules.takePooled(huge, base, "BasketToss", 6).amount, 6)
			t.equal(
				"a NaN or negative wanted pays nothing",
				PayoutRules.takePooled(fresh(), base, "Snake", 0 / 0).amount + PayoutRules.takePooled(fresh(), base, "Snake", -5).amount,
				0
			)
			t.check("an unknown game is an error, never a free pass", not pcall(PayoutRules.takePooled, fresh(), base, "NoSuchGame", 5))
		end
		-- The saved shape: cleanPool keeps known games inside their shares and the pool inside Daily.
		do
			local clean = PayoutRules.cleanPool({ day = D, earned = 500, games = { Snake = 99, Bogus = 5, SnackDrop = -3, BasketToss = 2.9 } })
			t.equal("earned is held inside the pool", clean.earned, pool.Daily)
			t.equal("a share is held inside the share", clean.games.Snake, pool.Share.Snake)
			t.check("an unknown game is dropped", clean.games.Bogus == nil)
			t.check("a negative share is dropped", clean.games.SnackDrop == nil)
			t.equal("a share is whole", clean.games.BasketToss, 2)
			t.equal("not a table starts empty", PayoutRules.cleanPool("x").earned, 0)
			t.equal("a negative day starts at 0", PayoutRules.cleanPool({ day = -4, earned = 1 }).day, 0)
		end
		-- A profile saved before the pool: the old caps' last 24 hours count as paid today.
		do
			local old = {
				snake = { t = now - 3600, earned = 20 },
				snackDrop = { t = now - DAY - 1, earned = 20 }, -- expired
				basketToss = { t = now - 60, earned = 7 },
				runEscape = { t = 0, earned = 0 },
				racePractice = { t = "x", earned = 4 }, -- damaged
			}
			local seeded = PayoutRules.seedPool(old, now)
			t.equal("the seeded pool is for today", seeded.day, D)
			t.equal("an old cap paid in the window counts", seeded.games.Snake, 20)
			t.equal("a partial old cap counts as used", seeded.games.BasketToss, 7)
			t.check("an expired or damaged old record counts for nothing", seeded.games.SnackDrop == nil and seeded.games.MountainRacersPractice == nil)
			t.equal("the seeded pool total is what was paid", seeded.earned, 27)
			local full = PayoutRules.seedPool({
				snake = { t = now, earned = 20 },
				snackDrop = { t = now, earned = 20 },
				basketToss = { t = now, earned = 20 },
				runEscape = { t = now, earned = 20 },
				racePractice = { t = now, earned = 10 },
			}, now)
			t.equal("every old cap spent seeds a spent pool (90)", full.earned, pool.Daily)
			t.equal("no old records seed an empty pool", PayoutRules.seedPool({}, now).earned, 0)
		end
		-- An older server sharing the save (rolling update or rollback): a spent pool seals the old records; a load takes today's
		-- old payments into the pool; yesterday's never count.
		do
			local profile: any = { snake = { t = now - 100, earned = 5 } }
			PayoutRules.sealLegacy(profile, now)
			for field, game in PayoutRules.LegacyCapFields do
				t.equal(field .. " is sealed at its share", profile[field].earned, pool.Share[game])
			end
			t.equal("a sealed record's window runs from now, so an older server stays sealed past midnight", profile.snake.t, now)
			local damaged: any = { snake = "x", snackDrop = { t = 0 / 0, earned = 1 } }
			PayoutRules.sealLegacy(damaged, now)
			t.check("damaged records are replaced and sealed", damaged.snake.earned == pool.Share.Snake and damaged.snackDrop.t == now)
			local live = fresh()
			live.earned = 20
			live.games.Snake = 20
			PayoutRules.mergeLegacy(live, { basketToss = { t = base + 5, earned = 20 }, runEscape = { t = base - 90000, earned = 20 } }, now)
			t.equal("what an older server paid today is added", live.games.BasketToss, 20)
			t.equal("and counted in the pool (20 and 20)", live.earned, 20)
			local more = fresh()
			more.earned = 5
			PayoutRules.mergeLegacy(more, { snake = { t = base + 5, earned = 20 }, snackDrop = { t = base + 6, earned = 20 } }, now)
			t.equal("the pool rises to the old servers' total", more.earned, 40)
			t.check("a record from another UTC day adds nothing", more.games.RunEscape == nil)
			local stale = { day = D - 1, earned = 3, games = {} }
			PayoutRules.mergeLegacy(stale, { snake = { t = base + 5, earned = 20 } }, now)
			t.equal("a pool from another day starts today's from the old servers' payments", stale.earned, 20)
			t.equal("and is today's", stale.day, D)
			local capped = fresh()
			PayoutRules.mergeLegacy(capped, { snake = { t = base, earned = 999 } }, now)
			t.check("the merge never passes the share or the pool", capped.games.Snake == pool.Share.Snake and capped.earned <= pool.Daily)
		end
		do
			local view = PayoutRules.poolView({ day = D, earned = 40, games = { Snake = 20 } }, now)
			t.check("the view shows today's earned and the daily total", view.earned == 40 and view.daily == pool.Daily and view.day == D)
			t.equal("yesterday's pool is shown empty today", PayoutRules.poolView({ day = D - 1, earned = 90, games = {} }, now).earned, 0)
		end
	end
end
