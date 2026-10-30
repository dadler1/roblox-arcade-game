-- Ticket economy simulator. Plays simulated players through the games using
-- the real payout rates, caps, diminishing returns and boost from Config and
-- PayoutRules, and reports how fast they earn tickets and reach each wheel.
--
-- Payout rules come from the game's code. How long a match takes and how
-- well a typical player scores are estimates (ASSUMPTIONS below); change them
-- when analytics give real numbers.

local Economy = {}

-- Per game: minutes per play (including sitting down and the results
-- screen), and the typical outcome for an average player.
--   board/versus games: winRate (draws ignored)
--   score games: score or fruit per run
--   Brick Buddies: levels cleared; Mountain Racers: average place (1-4)
Economy.ASSUMPTIONS = {
	Checkers = { minutes = 6, winRate = 0.5 },
	Mancala = { minutes = 5, winRate = 0.5 },
	FourInRow = { minutes = 4, winRate = 0.5 },
	SpellVolley = { minutes = 3, winRate = 0.5 },
	BrickBuddies = { minutes = 4, levels = 2 },
	Snake = { minutes = 2, fruit = 12 },
	SnackDrop = { minutes = 1.25, score = 400 },
	BasketToss = { minutes = 1, score = 40 },
	RunEscape = { minutes = 1.5, score = 60 },
	MountainRacers = { minutes = 2, place = 2.5 },
	MountainRacersPractice = { minutes = 2 },
}

-- Fair-first targets from docs/design.md ("Economy rules").
Economy.TARGETS = {
	firstSessionMinutes = 20, -- a new player's first visit
	casualDaysPerBasicSpin = 2, -- a casual player earns a Basic spin at least this often
}

-- Simulated player types. `mix` is played in order, round and round, until
-- the day's minutes run out. `sameOpponent` means every versus match is
-- against the same friend (diminishing returns apply); otherwise opponents vary.
Economy.PROFILES = {
	newPlayer = {
		label = "New player, first session",
		minutesPerDay = 20,
		mix = { "Snake", "FourInRow", "BasketToss", "Checkers", "SnackDrop", "MountainRacers" },
	},
	casual = {
		label = "Casual, 20 min a day, mixed games",
		minutesPerDay = 20,
		mix = { "FourInRow", "Snake", "Checkers", "BasketToss", "Mancala", "SnackDrop" },
	},
	boardGamer = {
		label = "Board gamer, 45 min a day, varied opponents",
		minutesPerDay = 45,
		mix = { "Checkers", "Mancala", "FourInRow" },
	},
	friendPair = {
		label = "Two friends farming 2 quick games, 60 min",
		minutesPerDay = 60,
		sameOpponent = true,
		mix = { "FourInRow", "SpellVolley" },
	},
	arcadeGrinder = {
		label = "Arcade grinder, 120 min a day, solo games",
		minutesPerDay = 120,
		mix = { "BasketToss", "RunEscape", "SnackDrop", "Snake", "MountainRacersPractice" },
	},
	arcadeGrinderBoosted = {
		label = "Arcade grinder with the 2x boost",
		minutesPerDay = 120,
		boost = true,
		mix = { "BasketToss", "RunEscape", "SnackDrop", "Snake", "MountainRacersPractice" },
	},
}

-- Daily cap fields, matching TicketService.
local function capFor(Config: any, game: string): number?
	local P = Config.Payouts
	if game == "Snake" then
		return P.Snake.dailyCap
	elseif game == "SnackDrop" then
		return P.SnackDrop.dailyCap
	elseif game == "BasketToss" then
		return P.BasketToss.dailyCap
	elseif game == "RunEscape" then
		return P.RunEscape.dailyCap
	elseif game == "MountainRacersPractice" then
		return P.MountainRacers.practiceDailyCap
	end
	return nil
end

-- Expected base tickets for one play, before reductions, boost and caps.
-- Fractional (an average), so a 50% win rate on a 4-ticket win is 2.
local function basePayout(Config: any, game: string): number
	local P, A = Config.Payouts, Economy.ASSUMPTIONS[game]
	if game == "Checkers" or game == "Mancala" or game == "FourInRow" or game == "SpellVolley" then
		return A.winRate * P[game].win
	elseif game == "BrickBuddies" then
		return A.levels * P.BrickBuddies.perLevel
	elseif game == "Snake" then
		return A.fruit // P.Snake.fruitPerTicket
	elseif game == "SnackDrop" or game == "BasketToss" or game == "RunEscape" then
		return A.score // P[game].pointsPerTicket
	elseif game == "MountainRacers" then
		local places = P.MountainRacers.places
		local lo, hi = math.floor(A.place), math.ceil(A.place)
		return (places[lo] + places[hi]) / 2
	elseif game == "MountainRacersPractice" then
		return P.MountainRacers.practice
	end
	error("No payout model for " .. game)
end

local function isVersus(game: string): boolean
	return game == "Checkers" or game == "Mancala" or game == "FourInRow" or game == "SpellVolley" or game == "BrickBuddies"
end

-- Simulates `days` days for a profile. Returns per-day tickets and the
-- minute (counted across days of play) each wheel cost is first reached.
function Economy.simulate(Config: any, PayoutRules: any, profile: any, days: number)
	local total = 0
	local perDay = {}
	local reachedAt: { [string]: number } = {}
	local playedMinutes = 0
	local cursor = 0
	for _ = 1, days do
		local dayTickets = 0
		local capped: { [string]: number } = {}
		local pairCounts: { [string]: number } = {}
		local minutesLeft = profile.minutesPerDay
		while true do
			cursor = cursor % #profile.mix + 1
			local game = profile.mix[cursor]
			local minutes = Economy.ASSUMPTIONS[game].minutes
			if minutes > minutesLeft then
				break
			end
			minutesLeft -= minutes
			playedMinutes += minutes

			local base = basePayout(Config, game)
			local amount
			if isVersus(game) then
				local multiplier = 1
				if profile.sameOpponent then
					local n = pairCounts[game] or 0
					multiplier = PayoutRules.multiplierFor(n)
					pairCounts[game] = n + 1
				end
				-- PayoutRules.amount floors whole matches; keep the average here.
				amount = base * multiplier * (if profile.boost then Config.BoostMultiplier else 1)
			else
				local wanted = math.floor(base * (if profile.boost then Config.BoostMultiplier else 1))
				local cap = capFor(Config, game)
				if cap then
					local earned = capped[game] or 0
					wanted = math.min(wanted, math.max(0, cap - earned))
					capped[game] = earned + wanted
				end
				amount = wanted
			end

			total += amount
			dayTickets += amount
			for _, wheel in Config.Wheels do
				if not reachedAt[wheel.id] and total >= wheel.cost then
					reachedAt[wheel.id] = playedMinutes
				end
			end
		end
		table.insert(perDay, dayTickets)
	end
	return { total = total, perDay = perDay, reachedAt = reachedAt }
end

-- The most a solo player can earn in a day from capped games.
function Economy.soloDailyCapTotal(Config: any): number
	local sum = 0
	for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice" } do
		sum += capFor(Config, game) or 0
	end
	return sum
end

return Economy
