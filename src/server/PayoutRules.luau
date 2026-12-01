--!nonstrict
-- Pure payout math, kept free of players and data stores so it can be tested
-- on its own. TicketService applies these rules to real profiles.

local Config = require(game.ReplicatedStorage.Shared.Config)

local PayoutRules = {}

export type PairRecord = { t: number, n: number }
export type Pool = { day: number, earned: number, games: { [string]: number } }
export type PoolTake = { amount: number, taperLost: number, poolLost: number, half: boolean, done: boolean }

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Key for one opponent in one game, e.g. "Checkers:12345".
function PayoutRules.pairKey(gameType: string, opponentUserId: number): string
	return gameType .. ":" .. opponentUserId
end

-- `steps` defaults to Config.DiminishingReturns.Steps; co-op games pass Config.DiminishingReturns.CoopSteps.
function PayoutRules.multiplierFor(previousMatches: number, steps: { { upTo: number, multiplier: number } }?): number
	local nth = previousMatches + 1
	for _, step in steps or Config.DiminishingReturns.Steps do
		if nth <= step.upTo then
			return step.multiplier
		end
	end
	return 0
end

-- Records a finished match in `pairs` and returns the multiplier for it,
-- based on the matches before it. Starts a fresh window when the old one
-- has expired.
function PayoutRules.record(pairs: { [string]: PairRecord }, key: string, now: number, steps: { { upTo: number, multiplier: number } }?): number
	local rec = pairs[key]
	if not rec or now - rec.t >= Config.DiminishingReturns.WindowSeconds then
		rec = { t = now, n = 0 }
		pairs[key] = rec
	end
	local mult = PayoutRules.multiplierFor(rec.n, steps)
	rec.n += 1
	return mult
end

-- Final ticket amount: the reduction, then rounding down. A 0% payout stays 0.
function PayoutRules.amount(base: number, multiplier: number): number
	if base <= 0 or multiplier <= 0 then
		return 0
	end
	return math.floor(base * multiplier)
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

-- The shared arcade pool (Config.Payouts.ArcadePool, R-0048 P2) -----------------------------------------------------------

local SECONDS_PER_DAY = 24 * 60 * 60

-- The UTC day number of a Unix time. The pool renews when this changes.
function PayoutRules.utcDay(now: number): number
	return math.floor(now / SECONDS_PER_DAY)
end

-- Saved legacy cap record (profile field) to the pool's game key. Only the migration reads these.
PayoutRules.LegacyCapFields = {
	snake = "Snake",
	snackDrop = "SnackDrop",
	basketToss = "BasketToss",
	runEscape = "RunEscape",
	racePractice = "MountainRacersPractice",
}

-- The old per-game cap field for a pool game key (nil for a game that never had one, e.g. Fizz Float).
function PayoutRules.legacyFieldFor(game: string): string?
	for field, key in PayoutRules.LegacyCapFields do
		if key == game then
			return field
		end
	end
	return nil
end

function PayoutRules.newPool(): Pool
	return { day = 0, earned = 0, games = {} }
end

-- A pool record that is safe to use: whole numbers, earned inside [0, Daily], only known games, each inside its share.
-- Anything damaged becomes empty. A day number is kept as saved (takePooled renews it when it is not today).
function PayoutRules.cleanPool(rec: any, cfg: any?): Pool
	local pool = cfg or Config.Payouts.ArcadePool
	if type(rec) ~= "table" then
		return PayoutRules.newPool()
	end
	local out = PayoutRules.newPool()
	out.day = if isFinite(rec.day) and rec.day >= 0 then math.floor(rec.day) else 0
	out.earned = if isFinite(rec.earned) then math.clamp(math.floor(rec.earned), 0, pool.Daily) else 0
	if type(rec.games) == "table" then
		for game, share in pool.Share do
			local used = rec.games[game]
			if isFinite(used) and used > 0 then
				out.games[game] = math.min(math.floor(used), share)
			end
		end
	end
	return out
end

-- Today's pool for a profile saved before the pool existed: whatever the old per-game cap windows had paid inside the last
-- 24 hours is counted as paid today, so the day of the update is not a second set of caps. `profile` holds the legacy records
-- (snake, snackDrop, basketToss, runEscape, racePractice: { t, earned }).
function PayoutRules.seedPool(profile: any, now: number, cfg: any?): Pool
	local pool = cfg or Config.Payouts.ArcadePool
	local out = PayoutRules.newPool()
	out.day = PayoutRules.utcDay(now)
	local total = 0
	for field, game in PayoutRules.LegacyCapFields do
		local rec = profile[field]
		if type(rec) == "table" and isFinite(rec.t) and isFinite(rec.earned) and rec.earned > 0 and now - rec.t < Config.SnakeCapWindowSeconds then
			local used = math.min(math.floor(rec.earned), pool.Share[game] or 0)
			out.games[game] = used
			total += math.floor(rec.earned)
		end
	end
	out.earned = math.min(total, pool.Daily)
	return out
end

-- When today's pool is spent, marks every old per-game cap record spent too, so an older server that still shares the save sees
-- nothing left to pay (without this it would pay the games the new build did not touch: up to 90 more, the economy review's
-- Major). A record whose window is over or damaged restarts at now. Nothing in this build reads these records.
function PayoutRules.sealLegacy(profile: any, now: number, cfg: any?)
	local pool = cfg or Config.Payouts.ArcadePool
	for field, game in PayoutRules.LegacyCapFields do
		local rec = profile[field]
		if type(rec) ~= "table" or not isFinite(rec.t) or not isFinite(rec.earned) or now - rec.t >= Config.SnakeCapWindowSeconds then
			rec = { t = now, earned = 0 }
			profile[field] = rec
		end
		rec.t = now -- an older server's window now runs 24 hours from here, past UTC midnight too
		rec.earned = math.max(rec.earned, pool.Share[game] or 0)
	end
end

-- On load: a saved pool from another day first starts today's empty, then takes from the old per-game records anything an older server paid today (a window that
-- began today, UTC) that the pool does not show, so a rolling update or a rollback cannot hand out a second pool. Only ever raises.
function PayoutRules.mergeLegacy(pool: Pool, profile: any, now: number, cfg: any?)
	local cfgPool = cfg or Config.Payouts.ArcadePool
	local today = PayoutRules.utcDay(now)
	if pool.day ~= today then
		-- The saved pool is from another day: today's starts empty (as takePooled would start it), so an older server's payments
		-- today are still counted and a stale pool cannot hide them.
		pool.day, pool.earned, pool.games = today, 0, {}
	end
	local total = 0
	for field, game in PayoutRules.LegacyCapFields do
		local rec = profile[field]
		if type(rec) == "table" and isFinite(rec.t) and isFinite(rec.earned) and rec.earned > 0 and PayoutRules.utcDay(rec.t) == pool.day then
			local used = math.min(math.floor(rec.earned), cfgPool.Share[game] or 0)
			pool.games[game] = math.max(pool.games[game] or 0, used)
			total += used
		end
	end
	pool.earned = math.min(math.max(pool.earned, total), cfgPool.Daily)
end

-- Takes the pay for one finished solo run from the pool and returns what to pay. `wanted` is the run's full-rate pay. The game pays full rate until its day's share is used, then TaperRate of the rest (rounded down, at least 1 for a
-- paying run); the pool's Daily is the ceiling for the UTC day, so a player never earns more than 7 x Daily in a week.
-- `rec` is changed in place. A damaged record starts a fresh day.
function PayoutRules.takePooled(rec: any, now: number, game: string, wanted: number, cfg: any?): PoolTake
	local pool = cfg or Config.Payouts.ArcadePool
	local share = pool.Share[game]
	assert(type(share) == "number", "no arcade share for " .. tostring(game))
	local today = PayoutRules.utcDay(now)
	if rec.day ~= today or not isFinite(rec.earned) or type(rec.games) ~= "table" then
		rec.day, rec.earned, rec.games = today, 0, {}
	end
	rec.earned = math.clamp(math.floor(rec.earned), 0, pool.Daily)
	local used = rec.games[game]
	used = if isFinite(used) and used > 0 then math.min(math.floor(used), share) else 0
	wanted = if isFinite(wanted) and wanted > 0 then math.floor(wanted) else 0

	local fullPart = math.min(wanted, share - used)
	local rest = wanted - fullPart
	local taperPaid = if rest > 0 then math.max(1, math.floor(rest * math.clamp(pool.TaperRate, 0, 1))) else 0
	local desired = fullPart + taperPaid
	local room = pool.Daily - rec.earned
	local amount = math.min(desired, room)

	rec.earned += amount
	rec.games[game] = used + math.min(fullPart, amount)
	return {
		amount = amount,
		taperLost = wanted - desired,
		poolLost = desired - amount,
		half = desired < wanted and amount > fullPart, -- the taper held something back and some of the pay was at the half rate
		done = rec.earned >= pool.Daily,
	}
end

-- What a client needs to draw the pool: tickets earned today, the daily total and the day it is for. The client treats a
-- day that is not its today as empty, so a bar left over from yesterday is never shown full.
function PayoutRules.poolView(rec: any, now: number): { day: number, earned: number, daily: number, games: { [string]: number } }
	local clean = PayoutRules.cleanPool(rec)
	local today = PayoutRules.utcDay(now)
	if clean.day ~= today then
		clean = PayoutRules.newPool()
		clean.day = today
	end
	return { day = clean.day, earned = clean.earned, daily = Config.Payouts.ArcadePool.Daily, games = clean.games }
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
