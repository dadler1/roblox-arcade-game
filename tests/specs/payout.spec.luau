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
end
