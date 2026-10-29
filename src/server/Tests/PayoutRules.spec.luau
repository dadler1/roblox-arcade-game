--!strict
-- Tests for PayoutRules. Run from the Studio command bar:
--   print(require(game.ServerScriptService.Server.Tests.PayoutRules.spec)())

local PayoutRules = require(script.Parent.Parent.PayoutRules)
local Config = require(game.ReplicatedStorage.Shared.Config)

return function(): string
	local results = {}
	local failures = 0
	local function check(name: string, cond: boolean)
		if not cond then
			failures += 1
		end
		table.insert(results, (if cond then "PASS " else "FAIL ") .. name)
	end

	local DAY = Config.DiminishingReturns.WindowSeconds
	local now = 1_000_000

	-- Steps: 1-3 full, 4-6 half, 7+ zero
	do
		local pairs = {}
		local key = PayoutRules.pairKey("Checkers", 42)
		local mults = {}
		for i = 1, 8 do
			mults[i] = PayoutRules.record(pairs, key, now + i)
		end
		check("matches 1-3 pay 100%", mults[1] == 1 and mults[2] == 1 and mults[3] == 1)
		check("matches 4-6 pay 50%", mults[4] == 0.5 and mults[5] == 0.5 and mults[6] == 0.5)
		check("matches 7+ pay 0%", mults[7] == 0 and mults[8] == 0)
	end

	-- Each game keeps its own count against the same opponent
	do
		local pairs = {}
		for _ = 1, 6 do
			PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 42), now)
		end
		check("other game starts fresh", PayoutRules.record(pairs, PayoutRules.pairKey("Mancala", 42), now) == 1)
		check("same game still reduced", PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 42), now) == 0)
		check("other opponent starts fresh", PayoutRules.record(pairs, PayoutRules.pairKey("Checkers", 7), now) == 1)
	end

	-- 24-hour window from the pair's first match in that game
	do
		local pairs = {}
		local key = PayoutRules.pairKey("FourInRow", 42)
		for _ = 1, 7 do
			PayoutRules.record(pairs, key, now)
		end
		check("still zero just before 24h", PayoutRules.record(pairs, key, now + DAY - 1) == 0)
		check("resets at 24h after first match", PayoutRules.record(pairs, key, now + DAY) == 1)
	end

	-- Boost applies after the reduction, then round down
	do
		check("full payout", PayoutRules.amount(4, 1, false) == 4)
		check("half payout", PayoutRules.amount(4, 0.5, false) == 2)
		check("half payout rounds down", PayoutRules.amount(1, 0.5, false) == 0)
		check("boost doubles after reduction", PayoutRules.amount(1, 0.5, true) == 1)
		check("boost never revives 0%", PayoutRules.amount(6, 0, true) == 0)
		check("boost on full payout", PayoutRules.amount(6, 1, true) == 12)
	end

	-- Old shared-format records and expired records are dropped on load
	do
		local pairs: { [string]: any } = {
			["42"] = { t = now, n = 5 }, -- old format
			["Checkers:42"] = { t = now, n = 2 },
			["Mancala:42"] = { t = now - DAY, n = 9 }, -- expired
		}
		PayoutRules.prune(pairs, now)
		check("old format dropped", pairs["42"] == nil)
		check("current record kept", pairs["Checkers:42"] ~= nil)
		check("expired record dropped", pairs["Mancala:42"] == nil)
	end

	table.insert(results, ("%d checks, %d failed"):format(#results, failures))
	return table.concat(results, "\n")
end
