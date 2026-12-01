--!nonstrict
-- Turns a game's base payout into the tickets a player actually receives:
-- diminishing returns against the same opponent, then rounding down. The solo cabinets draw from the shared daily arcade pool instead.

local Config = require(game.ReplicatedStorage.Shared.Config)
local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local PayoutRules = require(script.Parent.PayoutRules)
local CoopRules = require(script.Parent.CoopRules)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)

local TicketService = {}

export type Payout = { tickets: number, note: string?, half: boolean?, done: boolean? } -- half: some of it paid at the half rate; done: today's pool is now spent

-- Records that a match of `gameType` between a and b finished. Each game
-- keeps its own count per opponent. Returns each player's payout multiplier
-- for that match (based on the matches before it).
function TicketService.recordPair(a: Player, b: Player, gameType: string): (number, number)
	local now = os.time()
	local function bump(me: Player, them: Player): number
		local p = DataService.get(me)
		if not p then
			return 0
		end
		-- A co-op game uses the relaxed CoopSteps; every other game keeps Steps.
		return PayoutRules.record(p.pairs, PayoutRules.pairKey(gameType, them.UserId), now, CoopRules.stepsFor(gameType))
	end
	return bump(a, b), bump(b, a)
end

-- Pays a 2-player game reward that has already had its multiplier looked up.
function TicketService.payMatch(player: Player, base: number, multiplier: number, gameType: string): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local wanted = PayoutRules.amount(base, multiplier)
	local amount = wanted
	local profile = DataService.get(player) :: any
	if profile and wanted > 0 then
		amount = PayoutRules.takeCapped(profile.versus, os.time(), wanted, Config.Payouts.VersusDailyCap)
	end
	if amount > 0 then
		DataService.addTickets(player, amount, AnalyticsEvents.play(gameType))
	end
	local full = PayoutRules.amount(base, 1)
	if full > wanted then
		Analytics.custom(player, "PayoutLimited", full - wanted, gameType, "repeatOpponent", Analytics.bucket(player))
	end
	if wanted > amount then
		Analytics.custom(player, "PayoutLimited", wanted - amount, gameType, "versusCap", Analytics.bucket(player))
	end
	local note = nil
	if wanted > amount then
		note = ("Daily limit reached: %d tickets a day from matches with other players."):format(Config.Payouts.VersusDailyCap)
	elseif multiplier <= 0 or amount == 0 then
		note = "No tickets: you've played this opponent a lot today."
	elseif multiplier < 1 then
		note = ("Reduced to %d%%: you've played this opponent a lot today."):format(math.floor(multiplier * 100))
	end
	-- Friends who cooperate are not opponents: the repeat notes of a co-op game say "together" (the cap note stays).
	if note and wanted <= amount and CoopRules.isCoop(gameType) then
		note = if multiplier <= 0 or amount == 0 then GameCopy.coop.noneNote else GameCopy.coop.repeatNote:format(math.floor(multiplier * 100))
	end
	return { tickets = amount, note = note }
end

-- Whole ticket units in a score, or 0 for anything that is not a finite,
-- non-negative number (nil, a string, NaN, infinity, a negative). A NaN here
-- would poison the cap record, which the data store refuses to save.
local function unitsOf(score: any, perTicket: number): number
	assert(type(perTicket) == "number" and perTicket > 0 and perTicket < math.huge, "perTicket must be a positive number")
	if type(score) ~= "number" or score ~= score or score < 0 or score == math.huge then
		return 0
	end
	return score // perTicket
end

-- Single-player games draw from one shared daily pool (Config.Payouts.ArcadePool, R-0048 P2): each game pays full rate for
-- its first `Share` tickets of the UTC day, then half rate, never 0 while the pool has room; the pool's Daily is the ceiling.
-- The server decides everything here; the client only sees the Payout and the pool view in the Profile push.
local function payPooled(player: Player, base: number, gameName: string, gameKey: string): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local p = DataService.get(player) :: any
	if not p then
		return { tickets = 0 }
	end
	-- takePooled starts a fresh day for a record that is damaged or not today's, so a bad save cannot throw here.
	local rec = p.arcadePool
	if type(rec) ~= "table" then
		rec = PayoutRules.newPool()
		p.arcadePool = rec
	end
	local wanted = math.floor(base)
	local take = PayoutRules.takePooled(rec, os.time(), gameKey, wanted)
	if take.amount > 0 then
		-- Keep the old per-game cap record in step while an older server may still read this save (a rolling update or a
		-- rollback on the same UTC day): it would otherwise see an unspent cap and pay a second 90. Nothing here reads it.
		local field = PayoutRules.legacyFieldFor(gameKey)
		if field then
			if type(p[field]) ~= "table" then
				p[field] = { t = 0, earned = 0 }
			end
			PayoutRules.takeCapped(p[field], os.time(), take.amount, Config.Payouts.ArcadePool.Share[gameKey])
		end
		DataService.addTickets(player, take.amount, AnalyticsEvents.play(gameKey))
	end
	if take.done then
		PayoutRules.sealLegacy(p, os.time())
	end
	if take.taperLost > 0 then
		Analytics.custom(player, "PayoutLimited", take.taperLost, gameKey, "taper", Analytics.bucket(player))
	end
	if take.poolLost > 0 then
		Analytics.custom(player, "PayoutLimited", take.poolLost, gameKey, "pool", Analytics.bucket(player))
	end
	local note = nil
	if take.done then
		note = "Today's play tickets are done."
	elseif take.half then
		note = ("Half rate for %s today."):format(gameName)
	end
	return { tickets = take.amount, note = note, half = take.half, done = take.done }
end

function TicketService.paySnake(player: Player, fruit: number): Payout
	local cfg = Config.Payouts.Snake
	return payPooled(player, unitsOf(fruit, cfg.fruitPerTicket), "Snake", "Snake")
end

function TicketService.paySnackDrop(player: Player, score: number): Payout
	local cfg = Config.Payouts.SnackDrop
	return payPooled(player, unitsOf(score, cfg.pointsPerTicket), "Snack Drop", "SnackDrop")
end

function TicketService.payRacePractice(player: Player): Payout
	local cfg = Config.Payouts.MountainRacers
	return payPooled(player, cfg.practice, "Mountain Racers practice", "MountainRacersPractice")
end

function TicketService.payRunEscape(player: Player, score: number): Payout
	local cfg = Config.Payouts.RunEscape
	return payPooled(player, unitsOf(score, cfg.pointsPerTicket), "Run and Escape", "RunEscape")
end

function TicketService.payFizzFloat(player: Player, score: number): Payout
	local cfg = Config.Payouts.FizzFloat
	return payPooled(player, unitsOf(score, cfg.pointsPerTicket), "Fizz Float", "FizzFloat")
end

-- Mole Mallet: 1 ticket per boopsPerTicket boops, and at most maxBoops boops count in a round.
function TicketService.payMoleMallet(player: Player, boops: number): Payout
	local cfg = Config.Payouts.MoleMallet
	local counted = if type(boops) == "number" and boops == boops then math.min(boops, cfg.maxBoops) else 0
	return payPooled(player, unitsOf(counted, cfg.boopsPerTicket), "Mole Mallet", "MoleMallet")
end

-- Co-op practice (R-0073): one player alone in a co-op game. `coopTickets` is what the pair would have earned for the same
-- progress; the pool key CoopPractice pays half of it, rounded down. It never writes a pair record and never touches
-- VersusDailyCap. 0 progress (or a base of 1 that rounds to 0) pays 0.
function TicketService.payCoopPractice(player: Player, coopTickets: number): Payout
	return payPooled(player, CoopRules.practiceTickets(coopTickets), "Co-op practice", "CoopPractice")
end

function TicketService.payBasketToss(player: Player, score: number): Payout
	local cfg = Config.Payouts.BasketToss
	return payPooled(player, unitsOf(score, cfg.pointsPerTicket), "Basket Toss", "BasketToss")
end

return TicketService
