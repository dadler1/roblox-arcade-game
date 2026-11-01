-- Ticket economy simulator. Plays simulated players through the games using
-- the real payout rates, caps, diminishing returns, versus cap, welcome grant
-- and boost from Config and PayoutRules, and reports how fast they earn
-- tickets and reach each wheel.
--
-- Payout rules come from the game code. How long a match takes and how
-- well a typical player scores are estimates (ASSUMPTIONS below); change them
-- when analytics give real numbers.

local Economy = {}

-- Per game: minutes per play (including sitting down and the results
-- screen), and the typical outcome for an average player.
--   board/versus games: winRate (draws ignored)
--   score games: score or fruit per run
--   Brick Buddies: levels cleared; Mountain Racers: average place (1-4)
-- Mountain Racers and Run and Escape are not fixed numbers: their length and
-- score are worked out from Config (see minutesFor and runEscapeRun), so a
-- change to the generated track or level length (Config.MountainRacers.Gen,
-- Config.RunEscape.Gen) moves tickets per minute here too.
Economy.ASSUMPTIONS = {
	Checkers = { minutes = 6, winRate = 0.5 },
	Mancala = { minutes = 5, winRate = 0.5 },
	FourInRow = { minutes = 4, winRate = 0.5 },
	SpellVolley = { minutes = 3, winRate = 0.5 },
	BrickBuddies = { minutes = 4, levels = 2 },
	Snake = { minutes = 2, fruit = 12 },
	SnackDrop = { minutes = 1.25, score = 400 },
	BasketToss = { minutes = 1, score = 40 },
	-- Mountain Racers (S5): a race is the join countdown (Config.LobbySeconds),
	-- the 3-2-1-GO intro, a clean run of Gen.TargetSeconds (about 70 s), plus
	-- extra seconds for the crashes an average player has (a crash costs
	-- CrashSeconds 1.8 s and slows the car), plus walking to the rig, sitting
	-- and the results screen. A solo practice run waits the same countdown.
	MountainRacers = { crashSeconds = 10, overheadSeconds = 20, place = 2.5 },
	MountainRacersPractice = { crashSeconds = 10, overheadSeconds = 20 },
	-- Run and Escape (S5): the tokens in a level are worth Gen.TokenPointsMin to
	-- Gen.TokenPointsMax (60-90, see the levelgen spec output). An average
	-- player picks up tokenShare of them, shoots a few bots (silver 2, gold 3
	-- each) for botDropPoints, loses delaySeconds to stuns and falls on the way
	-- to the exit doors (Gen.DoorMin to Gen.DoorMax blocks at RunSpeed), and
	-- gets BonusPerSecond for every whole second left at the doors.
	-- overheadSeconds is walking up, sitting and the results screen.
	RunEscape = { tokenShare = 0.7, botDropPoints = 5, delaySeconds = 5, overheadSeconds = 25 },
}

-- Fair-first targets from docs/design.md (Economy rules).
Economy.TARGETS = {
	firstSessionMinutes = 20, -- the first visit of a new player
	casualDaysPerBasicSpin = 2, -- a casual player earns a Basic spin at least this often
	slowSkill = 0.6, -- a weaker new player (a child, first time at the keyboard) scores this share of average
}

-- Simulated player types. mix is played in order, round and round, until
-- the minutes for the day run out. sameOpponent means every versus match is
-- against the same friend (diminishing returns apply); otherwise opponents vary.
-- newProfile starts the player with Config.StartingTickets (the welcome
-- grant, given once to a brand-new profile). skill scales scores and fruit
-- (default 1 = the average player in ASSUMPTIONS). winRate overrides the
-- board-game win rate (the colluders: one account wins every match).
Economy.PROFILES = {
	newPlayer = {
		label = "New player, first session",
		newProfile = true,
		minutesPerDay = 20,
		mix = { "Snake", "FourInRow", "BasketToss", "Checkers", "SnackDrop", "MountainRacers" },
	},
	-- The first-session hint (card S1) steers a newcomer to solo cabinets only
	-- (Config.FirstSteps.Games), so this is the likelier path.
	newPlayerSolo = {
		label = "New player, solo cabinets only (S1 hint)",
		newProfile = true,
		minutesPerDay = 20,
		mix = { "Snake", "SnackDrop", "BasketToss", "RunEscape" },
	},
	newPlayerSlow = {
		label = "New player at 0.6x skill, mixed games",
		newProfile = true,
		skill = Economy.TARGETS.slowSkill,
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
	-- Two accounts trading wins in every 2-player game for two hours: this
	-- account wins every match. Shows the versus cap biting.
	colluders = {
		label = "Colluding pair, this account always wins, 120 min",
		minutesPerDay = 120,
		sameOpponent = true,
		winRate = 1,
		mix = { "FourInRow", "SpellVolley", "Checkers", "Mancala" },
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

-- One Run and Escape run for an average player: seconds it lasts at the
-- doors and the score (tokens + bot drops + time bonus). skill scales what
-- is picked up and how long the stuns and falls cost.
local function runEscapeRun(Config: any, skill: number): (number, number)
	local A, R = Economy.ASSUMPTIONS.RunEscape, Config.RunEscape
	local tokensAvg = (R.Gen.TokenPointsMin + R.Gen.TokenPointsMax) / 2
	local doorSeconds = ((R.Gen.DoorMin + R.Gen.DoorMax) / 2) / R.RunSpeed
	local runSeconds = math.min(R.RoundSeconds, doorSeconds + A.delaySeconds / skill)
	local bonus = math.floor(R.RoundSeconds - runSeconds) * R.BonusPerSecond
	local points = math.floor((tokensAvg * A.tokenShare + A.botDropPoints) * skill)
	return runSeconds, points + bonus
end

-- Minutes for one play, including sitting down and the results screen.
local function minutesFor(Config: any, game: string, skill: number): number
	local A = Economy.ASSUMPTIONS[game]
	if game == "MountainRacers" or game == "MountainRacersPractice" then
		local M = Config.MountainRacers
		local seconds = Config.LobbySeconds.MountainRacers + M.IntroSeconds + M.Gen.TargetSeconds + A.crashSeconds + A.overheadSeconds
		return seconds / 60
	elseif game == "RunEscape" then
		local runSeconds = runEscapeRun(Config, skill)
		return (Config.RunEscape.IntroSeconds + runSeconds + A.overheadSeconds) / 60
	end
	return A.minutes
end

-- Expected base tickets for one play, before reductions, boost and caps.
-- Fractional (an average), so a 50% win rate on a 4-ticket win is 2.
local function basePayout(Config: any, game: string, profile: any): number
	local P, A = Config.Payouts, Economy.ASSUMPTIONS[game]
	local skill = profile.skill or 1
	if game == "Checkers" or game == "Mancala" or game == "FourInRow" or game == "SpellVolley" then
		return (profile.winRate or A.winRate) * P[game].win
	elseif game == "BrickBuddies" then
		return A.levels * P.BrickBuddies.perLevel
	elseif game == "Snake" then
		return math.floor(A.fruit * skill) // P.Snake.fruitPerTicket
	elseif game == "SnackDrop" or game == "BasketToss" then
		return math.floor(A.score * skill) // P[game].pointsPerTicket
	elseif game == "RunEscape" then
		local _, score = runEscapeRun(Config, skill)
		return score // P.RunEscape.pointsPerTicket
	elseif game == "MountainRacers" then
		local places = P.MountainRacers.places
		local lo, hi = math.floor(A.place), math.ceil(A.place)
		return (places[lo] + places[hi]) / 2
	elseif game == "MountainRacersPractice" then
		return P.MountainRacers.practice
	end
	error("No payout model for " .. game)
end

-- Games that pay through TicketService.payMatch: diminishing returns against
-- the same opponent and the shared VersusDailyCap. A Mountain Racers race
-- with 2+ players does too (a solo run is practice, paid by its own cap).
local function isVersus(game: string): boolean
	return game == "Checkers" or game == "Mancala" or game == "FourInRow" or game == "SpellVolley" or game == "BrickBuddies" or game == "MountainRacers"
end

-- Simulates a number of days for a profile. Returns per-day tickets from play
-- (the welcome grant is not in them), the grant, and the minute (counted
-- across days of play) each wheel cost is first reached, grant included.
function Economy.simulate(Config: any, PayoutRules: any, profile: any, days: number)
	local grant = if profile.newProfile then Config.StartingTickets or 0 else 0
	local total = grant
	local perDay = {}
	local reachedAt: { [string]: number } = {}
	for _, wheel in Config.Wheels do
		if total >= wheel.cost then
			reachedAt[wheel.id] = 0
		end
	end
	local playedMinutes = 0
	local cursor = 0
	local skill = profile.skill or 1
	-- The versus budget of the player, on the profile own clock (seconds since day 1 began).
	local versus = { t = 0, earned = 0 }
	for day = 1, days do
		local dayTickets = 0
		local capped: { [string]: number } = {}
		local pairCounts: { [string]: number } = {}
		local minutesLeft = profile.minutesPerDay
		while true do
			cursor = cursor % #profile.mix + 1
			local game = profile.mix[cursor]
			local minutes = minutesFor(Config, game, skill)
			if minutes > minutesLeft then
				break
			end
			minutesLeft -= minutes
			playedMinutes += minutes

			local base = basePayout(Config, game, profile)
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
				local now = (day - 1) * Config.SnakeCapWindowSeconds + (profile.minutesPerDay - minutesLeft) * 60
				amount = PayoutRules.takeCapped(versus, now, amount, Config.Payouts.VersusDailyCap or math.huge)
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
	return { total = total, perDay = perDay, reachedAt = reachedAt, grant = grant }
end

-- The most a solo player can earn in a day from capped games.
function Economy.soloDailyCapTotal(Config: any): number
	local sum = 0
	for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice" } do
		sum += capFor(Config, game) or 0
	end
	return sum
end

-- What two colluding accounts can take from 2-player board games in a day,
-- before any per-account cap: every match has one winner, and each game pays
-- full for the first 3 matches against the same opponent, then half for 3
-- more, then nothing (Config.DiminishingReturns). Whole tickets, as the game
-- pays them (PayoutRules.amount floors each match).
function Economy.collusionPairTotal(Config: any, PayoutRules: any): number
	local sum = 0
	for _, game in { "Checkers", "Mancala", "FourInRow", "SpellVolley" } do
		local n = 0
		while true do
			local multiplier = PayoutRules.multiplierFor(n)
			if multiplier <= 0 then
				break
			end
			sum += PayoutRules.amount(Config.Payouts[game].win, multiplier, false)
			n += 1
		end
	end
	return sum
end

-- The ceiling of a pair once each account is held to VersusDailyCap, and the
-- ceiling for one hub account that wins from many alts (diminishing returns
-- are per opponent, so without a cap the hub earns collusionPairTotal from
-- every extra alt).
function Economy.collusionCeilings(Config: any, PayoutRules: any)
	local pairTotal = Economy.collusionPairTotal(Config, PayoutRules)
	local cap = Config.Payouts.VersusDailyCap or math.huge
	return {
		pairUncapped = pairTotal,
		pairCapped = math.min(pairTotal, 2 * cap),
		hubPerAltUncapped = pairTotal,
		hubCapped = cap,
	}
end

return Economy
