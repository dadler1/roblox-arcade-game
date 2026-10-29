--!strict
-- Turns a game's base payout into the tickets a player actually receives:
-- diminishing returns against the same opponent, then the 2x boost, then
-- rounding down. Snake has its own daily cap instead.

local Config = require(game.ReplicatedStorage.Shared.Config)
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
function TicketService.payMatch(player: Player, base: number, multiplier: number): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local amount = PayoutRules.amount(base, multiplier, boostActive(player))
	if amount > 0 then
		DataService.addTickets(player, amount)
	end
	local note = nil
	if multiplier <= 0 or amount == 0 then
		note = "No tickets: you've played this opponent a lot today."
	elseif multiplier < 1 then
		note = ("Reduced to %d%%: you've played this opponent a lot today."):format(math.floor(multiplier * 100))
	end
	return { tickets = amount, note = note }
end

function TicketService.paySnake(player: Player, fruit: number): Payout
	local cfg = Config.Payouts.Snake
	local base = fruit // cfg.fruitPerTicket
	if base <= 0 then
		return { tickets = 0 }
	end
	local p = DataService.get(player)
	if not p then
		return { tickets = 0 }
	end
	local now = os.time()
	if now - p.snake.t >= Config.SnakeCapWindowSeconds then
		p.snake = { t = now, earned = 0 }
	end
	local wanted = math.floor(boosted(player, base))
	local room = math.max(0, cfg.dailyCap - p.snake.earned)
	local amount = math.min(wanted, room)
	p.snake.earned += amount
	if amount > 0 then
		DataService.addTickets(player, amount)
	end
	local note = nil
	if amount < wanted then
		note = ("Daily Snake limit reached (%d tickets a day)."):format(cfg.dailyCap)
	end
	return { tickets = amount, note = note }
end

return TicketService
