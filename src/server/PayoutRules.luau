--!nonstrict
-- Pure payout math, kept free of players and data stores so it can be tested
-- on its own. TicketService applies these rules to real profiles.

local Config = require(game.ReplicatedStorage.Shared.Config)

local PayoutRules = {}

export type PairRecord = { t: number, n: number }

-- Key for one opponent in one game, e.g. "Checkers:12345".
function PayoutRules.pairKey(gameType: string, opponentUserId: number): string
	return gameType .. ":" .. opponentUserId
end

function PayoutRules.multiplierFor(previousMatches: number): number
	local nth = previousMatches + 1
	for _, step in Config.DiminishingReturns.Steps do
		if nth <= step.upTo then
			return step.multiplier
		end
	end
	return 0
end

-- Records a finished match in `pairs` and returns the multiplier for it,
-- based on the matches before it. Starts a fresh window when the old one
-- has expired.
function PayoutRules.record(pairs: { [string]: PairRecord }, key: string, now: number): number
	local rec = pairs[key]
	if not rec or now - rec.t >= Config.DiminishingReturns.WindowSeconds then
		rec = { t = now, n = 0 }
		pairs[key] = rec
	end
	local mult = PayoutRules.multiplierFor(rec.n)
	rec.n += 1
	return mult
end

-- Final ticket amount: the reduction first, then the boost, then rounding
-- down. A 0% payout stays 0 even with the boost.
function PayoutRules.amount(base: number, multiplier: number, boostActive: boolean): number
	if base <= 0 or multiplier <= 0 then
		return 0
	end
	local value = base * multiplier
	if boostActive then
		value *= Config.BoostMultiplier
	end
	return math.floor(value)
end

local function isFinite(value: any): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

-- Takes up to `wanted` tickets from a daily budget of `cap`, tracked in
-- `rec` ({ t = window start, earned }). The window starts at the first
-- payout and renews after a day. Returns the tickets granted.
function PayoutRules.takeCapped(rec: { t: number, earned: number }, now: number, wanted: number, cap: number): number
	-- A damaged record (a missing, non-numeric, NaN or infinite field) starts a fresh window.
	if not isFinite(rec.t) or not isFinite(rec.earned) or now - rec.t >= Config.SnakeCapWindowSeconds then
		rec.t = now
		rec.earned = 0
	end
	local amount = math.max(0, math.min(wanted, cap - rec.earned))
	rec.earned += amount
	return amount
end

-- Drops expired records and any saved in the old shared format (a bare
-- user id with no game prefix).
function PayoutRules.prune(pairs: { [string]: PairRecord }, now: number)
	for key, rec in pairs do
		if not key:find(":", 1, true) or type(rec) ~= "table" or now - (rec.t or 0) >= Config.DiminishingReturns.WindowSeconds then
			pairs[key] = nil
		end
	end
end

return PayoutRules
