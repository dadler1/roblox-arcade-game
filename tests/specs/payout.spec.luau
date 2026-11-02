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
	for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape" } do
		local cap = Config.Payouts[game].dailyCap
		t.check(game .. " dailyCap is a positive, finite number", type(cap) == "number" and cap > 0 and cap < math.huge)
	end
end
