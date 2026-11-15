--!nonstrict
-- Turns a game's base payout into the tickets a player actually receives:
-- diminishing returns against the same opponent, then the 2x boost, then
-- rounding down. Snake has its own daily cap instead.

local Config = require(game.ReplicatedStorage.Shared.Config)
local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local PayoutRules = require(script.Parent.PayoutRules)

local TicketService = {}

export type Payout = { tickets: number, note: string? }

local function boostActive(player: Player): boolean
	local p = DataService.get(player)
	return p ~= nil and p.boostUntil > os.time()
end

local function boosted(player: Player, amount: number): number
	return if boostActive(player) then amount * Config.BoostMultiplier else amount
end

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
		return PayoutRules.record(p.pairs, PayoutRules.pairKey(gameType, them.UserId), now)
	end
	return bump(a, b), bump(b, a)
end

-- Pays a 2-player game reward that has already had its multiplier looked up.
function TicketService.payMatch(player: Player, base: number, multiplier: number, gameType: string): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local wanted = PayoutRules.amount(base, multiplier, boostActive(player))
	local amount = wanted
	local profile = DataService.get(player) :: any
	if profile and wanted > 0 then
		amount = PayoutRules.takeCapped(profile.versus, os.time(), wanted, Config.Payouts.VersusDailyCap)
	end
	if amount > 0 then
		DataService.addTickets(player, amount, AnalyticsEvents.play(gameType))
	end
	local full = PayoutRules.amount(base, 1, boostActive(player))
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

-- Single-player games pay up to a daily cap, tracked per game in the
-- profile field `capField`. The cap window starts at the first payout.
local function payCapped(player: Player, base: number, capField: string, dailyCap: number, gameName: string, gameKey: string): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local p = DataService.get(player) :: any
	if not p then
		return { tickets = 0 }
	end
	-- takeCapped starts a fresh window for a record that is expired or damaged
	-- (missing or non-numeric fields), so a bad save cannot throw here.
	local rec = p[capField]
	if type(rec) ~= "table" then
		rec = { t = 0, earned = 0 }
		p[capField] = rec
	end
	local wanted = math.floor(boosted(player, base))
	local amount = PayoutRules.takeCapped(rec, os.time(), wanted, dailyCap)
	if amount > 0 then
		DataService.addTickets(player, amount, AnalyticsEvents.play(gameKey))
	end
	local note = nil
	if amount < wanted then
		Analytics.custom(player, "PayoutLimited", wanted - amount, gameKey, "dailyCap", Analytics.bucket(player))
		note = ("Daily %s limit reached (%d tickets a day)."):format(gameName, dailyCap)
	end
	return { tickets = amount, note = note }
end

function TicketService.paySnake(player: Player, fruit: number): Payout
	local cfg = Config.Payouts.Snake
	return payCapped(player, unitsOf(fruit, cfg.fruitPerTicket), "snake", cfg.dailyCap, "Snake", "Snake")
end

function TicketService.paySnackDrop(player: Player, score: number): Payout
	local cfg = Config.Payouts.SnackDrop
	return payCapped(player, unitsOf(score, cfg.pointsPerTicket), "snackDrop", cfg.dailyCap, "Snack Drop", "SnackDrop")
end

function TicketService.payRacePractice(player: Player): Payout
	local cfg = Config.Payouts.MountainRacers
	return payCapped(player, cfg.practice, "racePractice", cfg.practiceDailyCap, "Mountain Racers practice", "MountainRacersPractice")
end

function TicketService.payRunEscape(player: Player, score: number): Payout
	local cfg = Config.Payouts.RunEscape
	return payCapped(player, unitsOf(score, cfg.pointsPerTicket), "runEscape", cfg.dailyCap, "Run and Escape", "RunEscape")
end

function TicketService.payFizzFloat(player: Player, score: number): Payout
	local cfg = Config.Payouts.FizzFloat
	return payCapped(player, unitsOf(score, cfg.pointsPerTicket), "fizzFloat", cfg.dailyCap, "Fizz Float", "FizzFloat")
end

function TicketService.payBasketToss(player: Player, score: number): Payout
	local cfg = Config.Payouts.BasketToss
	return payCapped(player, unitsOf(score, cfg.pointsPerTicket), "basketToss", cfg.dailyCap, "Basket Toss", "BasketToss")
end

return TicketService
