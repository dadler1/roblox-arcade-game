--!strict
-- Turns a game's base payout into the tickets a player actually receives:
-- diminishing returns against the same opponent, then the 2x boost, then
-- rounding down. Snake has its own daily cap instead.

local Config = require(game.ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)

local TicketService = {}

export type Payout = { tickets: number, note: string? }

local function multiplierFor(previousMatches: number): number
	local nth = previousMatches + 1
	for _, step in Config.DiminishingReturns.Steps do
		if nth <= step.upTo then
			return step.multiplier
		end
	end
	return 0
end

local function boosted(player: Player, amount: number): number
	local p = DataService.get(player)
	if p and p.boostUntil > os.time() then
		return amount * Config.BoostMultiplier
	end
	return amount
end

-- Records that a 2-player match between a and b finished. Returns each
-- player's payout multiplier for that match (based on matches before it).
function TicketService.recordPair(a: Player, b: Player): (number, number)
	local now = os.time()
	local function bump(me: Player, them: Player): number
		local p = DataService.get(me)
		if not p then
			return 0
		end
		local k = tostring(them.UserId)
		local rec = p.pairs[k]
		if not rec or now - rec.t >= Config.DiminishingReturns.WindowSeconds then
			rec = { t = now, n = 0 }
			p.pairs[k] = rec
		end
		local mult = multiplierFor(rec.n)
		rec.n += 1
		return mult
	end
	return bump(a, b), bump(b, a)
end

-- Pays a 2-player game reward that has already had its multiplier looked up.
function TicketService.payMatch(player: Player, base: number, multiplier: number): Payout
	if base <= 0 then
		return { tickets = 0 }
	end
	local amount = if multiplier <= 0 then 0 else math.floor(boosted(player, base * multiplier))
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
