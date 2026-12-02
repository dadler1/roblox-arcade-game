-- Ticket economy simulator. Plays simulated players through the games using
-- the real payout rates, caps, diminishing returns, versus cap and welcome grant
-- from Config and PayoutRules, and reports how fast they earn
-- tickets and reach each wheel.
--
-- Quest board income (card X2) and the daily gift (card B1b) are modelled for
-- profiles that set `quests` and `gift`; the numbers come from Config.Quests and
-- Config.DailyGift. Economy.catalogPace turns daily income into
-- the day each share of the cosmetic catalog is reached.
--
-- Solo cabinets draw from the shared arcade pool (PayoutRules.takePooled, R-0048 P2). Payout rules come from the game code. How long a match takes and how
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
	-- Bottle Splash Team (R-0073): a round is at most 90 s plus the intro and the card, about 2 minutes; a typical pair clears 3 waves.
	BottleSplash = { minutes = 2, waves = 3 },
	-- Tower Stack Together (R-0073): a round is a few minutes of turns; a typical pair builds about 20 floors (2 tickets).
	TowerStack = { minutes = 3, floors = 20 },
	-- Snack Tray Tilt (R-0073): a round ends on the third fall or after 45 s idle; a typical pair serves 3 trays in about 2 minutes.
	SnackTray = { minutes = 2, trays = 3 },
	Snake = { minutes = 2, fruit = 12 },
	SnackDrop = { minutes = 1.25, score = 400 },
	BasketToss = { minutes = 1, score = 40 },
	-- Fizz Float (R-0027, FF-1): a play is about a minute; a median run lands two plates for 40 points (docs/reviews/fizzfloat-economy.md).
	FizzFloat = { minutes = 1, score = 40 },
	-- Mole Mallet (R-0073): a round is 45 s plus the intro, so a play is about a minute; a typical player boops 25 (docs/reviews/coop-games-economy.md, "Solo").
	MoleMallet = { minutes = 1, boops = 25 },
	-- Co-op practice (R-0073): one player alone in the co-op game `game` earns that game's pair tickets halved (Payouts.CoopPractice.divisor)
	-- from the pool key CoopPractice. Point `game` at another co-op row to model it; a new co-op game adds its own row here and to COOP_GAMES.
	CoopPractice = { minutes = 4, game = "BrickBuddies" },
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

-- Quests and the gift. A player who plays at least questMinutes in a day has
-- finished all three goals (the card's 5-8 minute visit). The gift is
-- Config.DailyGift.Rewards (5 on stamps 1 to 6, 15 on stamp 7); a
-- claim needs one counted match that day and a missed day never resets it, so a
-- player who plays every day claims every day.
-- The catalog is what the ticket wheels can drop: pets only since R-0070, 147 pets, 49/46/33/19 (the starter pet is
-- never in a pool). The retired hats, back items, animations and emotes are not counted. The spec calls
-- Economy.useCatalog(Catalog.pool(nil)) so a run counts the live pool, and checks that these defaults match it.
Economy.QUEST_ASSUMPTIONS = {
	questMinutes = 8,
	catalog = { Common = 49, Rare = 46, Epic = 33, Legendary = 19 }, -- pets only (R-0070): the ticket-wheel pool, starter pet left out
}

-- Replaces the catalog counts with the live ticket-wheel pool (Catalog.pool(nil)): the item count per rarity.
function Economy.useCatalog(pool: { [string]: { any } })
	local counts = {}
	for rarity, items in pool do
		counts[rarity] = #items
	end
	Economy.QUEST_ASSUMPTIONS.catalog = counts
end

-- What the nth daily gift claim (1, 2, ...) pays: the calendar's step for that claim,
-- from Config.DailyGift. A missed day never resets the calendar, so claims are numbered
-- in order whatever days they fall on.
function Economy.giftReward(Config: any, claim: number): number
	local rewards = Config.DailyGift.Rewards
	return rewards[(claim - 1) % #rewards + 1]
end

-- Fair-first targets from docs/design.md (Economy rules).
Economy.TARGETS = {
	firstSessionMinutes = 20, -- the first visit of a new player
	casualDaysPerBasicSpin = 2, -- a casual player earns a Basic spin at least this often
	casualDaysPerSeasonSpin = 3, -- a casual player with quests earns a Season spin at least this often
	slowSkill = 0.6, -- a weaker new player (a child, first time at the keyboard) scores this share of average
	firstClawMinutes = 8, -- R-0076: every new-player profile reaches the first Basic Claw play by this minute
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
		mix = { "BasketToss", "RunEscape", "SnackDrop", "Snake", "MountainRacersPractice", "FizzFloat" },
	},
	-- A script that plays the solo cabinets round the clock (R-0048 P2): the pool must hold it to 90 a UTC day, 630 a week.
	scriptedFarm = {
		label = "Scripted farm, solo cabinets, 24 hours a day",
		minutesPerDay = 24 * 60,
		mix = { "BasketToss", "RunEscape", "SnackDrop", "Snake", "MountainRacersPractice" },
	},
	-- Co-op (R-0073): two friends who only play the co-op game, round the clock. CoopSteps (6 full, 4 half) apply, VersusDailyCap holds.
	coopFriends = {
		label = "Co-op friends, one partner, 24 hours a day",
		minutesPerDay = 24 * 60,
		sameOpponent = true,
		mix = { "BrickBuddies" },
	},
	-- One player who only does co-op practice, round the clock: the CoopPractice share and the pool of 90 hold.
	coopPracticeFarm = {
		label = "Co-op practice farm, 24 hours a day",
		minutesPerDay = 24 * 60 - 1, -- a whole number of 4-minute plays would put the last one at midnight, in the next UTC day
		mix = { "CoopPractice" },
	},
	-- The four games added in R-0073 (Mole Mallet solo, three co-op games with one partner), played in turn by a casual player.
	newGames = {
		label = "Casual, 20 min a day, the 4 new games (Mole Mallet, Bottle Splash, Snack Tray, Tower Stack)",
		minutesPerDay = 20,
		sameOpponent = true,
		mix = { "MoleMallet", "BottleSplash", "SnackTray", "TowerStack" },
	},
	-- With the quest board and the provisional daily gift, playing every day.
	casualQuests = {
		label = "Casual, 20 min a day, with quests and the daily gift",
		minutesPerDay = 20,
		quests = true,
		gift = true,
		mix = { "FourInRow", "Snake", "Checkers", "BasketToss", "Mancala", "SnackDrop" },
	},
	newPlayerQuests = {
		label = "New player, first session, with quests and the gift",
		newProfile = true,
		minutesPerDay = 20,
		quests = true,
		gift = true,
		mix = { "Snake", "FourInRow", "BasketToss", "Checkers", "SnackDrop", "MountainRacers" },
	},
	newPlayerSlowQuests = {
		label = "New player at 0.6x skill, with quests and the gift",
		newProfile = true,
		skill = Economy.TARGETS.slowSkill,
		minutesPerDay = 20,
		quests = true,
		gift = true,
		mix = { "Snake", "FourInRow", "BasketToss", "Checkers", "SnackDrop", "MountainRacers" },
	},
	arcadeGrinderQuests = {
		label = "Arcade grinder, 120 min a day, with quests and the gift",
		minutesPerDay = 120,
		quests = true,
		gift = true,
		mix = { "BasketToss", "RunEscape", "SnackDrop", "Snake", "MountainRacersPractice", "FizzFloat" },
	},
}

-- The solo games that draw from the shared arcade pool (Config.Payouts.ArcadePool.Share), as TicketService.payPooled.
local function inPool(Config: any, game: string): boolean
	return Config.Payouts.ArcadePool.Share[game] ~= nil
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

-- Games of kind "coop" (shared/GameRegistry): they pay through payMatch (VersusDailyCap) and use DiminishingReturns.CoopSteps for the
-- same partner. A new co-op game adds its id here, to ASSUMPTIONS and to basePayout.
Economy.COOP_GAMES = { BrickBuddies = true, TowerStack = true, BottleSplash = true, SnackTray = true }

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

-- Expected base tickets for one play, before reductions and caps.
-- Fractional (an average), so a 50% win rate on a 4-ticket win is 2.
local function basePayout(Config: any, game: string, profile: any): number
	local P, A = Config.Payouts, Economy.ASSUMPTIONS[game]
	local skill = profile.skill or 1
	if game == "Checkers" or game == "Mancala" or game == "FourInRow" or game == "SpellVolley" then
		return (profile.winRate or A.winRate) * P[game].win
	elseif game == "BrickBuddies" then
		return A.levels * P.BrickBuddies.perLevel
	elseif game == "SnackTray" then
		return math.min(math.floor(A.trays * skill), Config.SnackTray.MaxTrays) * P.SnackTray.perTray
	elseif game == "TowerStack" then
		return math.min(math.floor(A.floors * skill / 10) * P.TowerStack.perTenFloors, P.TowerStack.maxTickets)
	elseif game == "BottleSplash" then
		return math.min(math.floor(A.waves * skill) * P.BottleSplash.perWave, P.BottleSplash.maxTickets)
	elseif game == "Snake" then
		return math.floor(A.fruit * skill) // P.Snake.fruitPerTicket
	elseif game == "SnackDrop" or game == "BasketToss" or game == "FizzFloat" then
		return math.floor(A.score * skill) // P[game].pointsPerTicket
	elseif game == "MoleMallet" then
		local cfg = P.MoleMallet
		return math.min(math.floor(A.boops * skill), cfg.maxBoops) // cfg.boopsPerTicket
	elseif game == "RunEscape" then
		local _, score = runEscapeRun(Config, skill)
		return score // P.RunEscape.pointsPerTicket
	elseif game == "MountainRacers" then
		local places = P.MountainRacers.places
		local lo, hi = math.floor(A.place), math.ceil(A.place)
		return (places[lo] + places[hi]) / 2
	elseif game == "MountainRacersPractice" then
		return P.MountainRacers.practice
	elseif game == "CoopPractice" then
		-- Half of the co-op tickets for the same progress, rounded down; 0 progress pays 0.
		local coop = math.floor(basePayout(Config, A.game, profile))
		return if coop < 1 then 0 else coop // P.CoopPractice.divisor
	end
	error("No payout model for " .. game)
end

-- Games that pay through TicketService.payMatch: diminishing returns against
-- the same opponent and the shared VersusDailyCap. A Mountain Racers race
-- with 2+ players does too (a solo run is practice, paid by its own cap).
local function isVersus(game: string): boolean
	return game == "Checkers"
		or game == "Mancala"
		or game == "FourInRow"
		or game == "SpellVolley"
		or game == "MountainRacers"
		or Economy.COOP_GAMES[game] == true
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
	local QA = Economy.QUEST_ASSUMPTIONS
	local perDayQuests, perDayGift, perDayMatches = {}, {}, {}
	local goalDays, weeklyPaidWeek, giftClaims = 0, 0, 0
	local questTotal, giftTotal = 0, 0
	-- The versus budget of the player, on the profile own clock (seconds since day 1 began).
	local versus = { t = 0, earned = 0 }
	for day = 1, days do
		local dayTickets, dayQuests, dayGift = 0, 0, 0
		local dayMinutes, questsDone, giftDone = 0, false, false
		local dayMatches = 0
		local week = (day - 1) // 7 + 1
		local pool = PayoutRules.newPool() -- today's shared arcade pool (a UTC day: each simulated day starts at midnight)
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
			dayMatches += 1

			local base = basePayout(Config, game, profile)
			local amount
			if isVersus(game) then
				local multiplier = 1
				if profile.sameOpponent then
					local n = pairCounts[game] or 0
					multiplier = PayoutRules.multiplierFor(n, if Economy.COOP_GAMES[game] then Config.DiminishingReturns.CoopSteps else nil)
					pairCounts[game] = n + 1
				end
				-- PayoutRules.amount floors whole matches; keep the average here.
				amount = base * multiplier
				local now = (day - 1) * Config.SnakeCapWindowSeconds + (profile.minutesPerDay - minutesLeft) * 60
				amount = PayoutRules.takeCapped(versus, now, amount, Config.Payouts.VersusDailyCap or math.huge)
			else
				local wanted = math.floor(base)
				if inPool(Config, game) then
					local now = (day - 1) * 24 * 60 * 60 + (profile.minutesPerDay - minutesLeft) * 60
					wanted = PayoutRules.takePooled(pool, now, game, wanted).amount
				end
				amount = wanted
			end

			total += amount
			dayTickets += amount
			dayMinutes += minutes

			-- Income that is not a payout, credited the moment it is earned.
			local extra = 0
			if profile.quests and not questsDone and dayMinutes >= QA.questMinutes then
				questsDone = true
				extra += Config.Quests.DailyCeiling
				dayQuests += Config.Quests.DailyCeiling
				goalDays += 1
				if goalDays >= Config.Quests.Weekly.target and weeklyPaidWeek < week then
					weeklyPaidWeek, goalDays = week, 0
					extra += Config.Quests.Weekly.reward
					dayQuests += Config.Quests.Weekly.reward
				end
			end
			if profile.gift and not giftDone then
				giftDone = true
				giftClaims += 1
				local gift = Economy.giftReward(Config, giftClaims)
				extra += gift
				dayGift += gift
			end
			total += extra
			for _, wheel in Config.Wheels do
				if not reachedAt[wheel.id] and total >= wheel.cost then
					reachedAt[wheel.id] = playedMinutes
				end
			end
		end
		table.insert(perDay, dayTickets)
		table.insert(perDayQuests, dayQuests)
		table.insert(perDayGift, dayGift)
		table.insert(perDayMatches, dayMatches)
		questTotal += dayQuests
		giftTotal += dayGift
	end
	local earned = total - grant
	return {
		total = total,
		perDay = perDay,
		perDayQuests = perDayQuests,
		perDayGift = perDayGift,
		perDayMatches = perDayMatches, -- finished games a day (each counts for the pick meter, card fair-claws)
		reachedAt = reachedAt,
		grant = grant,
		-- Quest tickets as a share of everything earned (play, quests and the gift): the
		-- card's retune trigger is 30%.
		questShare = if earned > 0 then questTotal / earned else 0,
		giftTotal = giftTotal,
	}
end

-- Days to reach each share of the cosmetic catalog (an expected-value model, so
-- the figures are smooth: no luck). opts: playPerDay (tickets from games),
-- quests and gift (as in simulate: a player who plays every day), weeklyReward
-- (default Config.Quests.Weekly.reward), days (horizon, default 400), shares
-- (default 50%, 80%, 100%). Tickets go to whichever wheel gives the most new
-- items per net ticket (spin cost less the expected duplicate refund), saving
-- for it when it is not yet affordable. Returns { [share] = day or nil }.
function Economy.catalogPace(Config: any, opts: any)
	local QA = Economy.QUEST_ASSUMPTIONS
	local catalog = QA.catalog
	local totalItems = 0
	local owned = {}
	for rarity, n in catalog do
		totalItems += n
		owned[rarity] = 0
	end
	local shares = opts.shares or { 0.5, 0.8, 1 }
	local reached: { [number]: number } = {}
	local balance = Config.StartingTickets or 0
	local goalDays, weeklyPaidWeek, claims = 0, 0, 0
	for day = 1, opts.days or 400 do
		local week = (day - 1) // 7 + 1
		balance += opts.playPerDay
		if opts.quests then
			balance += Config.Quests.DailyCeiling
			goalDays += 1
			if goalDays >= Config.Quests.Weekly.target and weeklyPaidWeek < week then
				weeklyPaidWeek, goalDays = week, 0
				balance += opts.weeklyReward or Config.Quests.Weekly.reward
			end
		end
		if opts.gift then
			claims += 1
			balance += Economy.giftReward(Config, claims)
		end
		while true do
			local best, bestValue
			for _, wheel in Config.Wheels do
				local fresh, refund = 0, 0
				for rarity, n in catalog do
					local odds = (wheel.odds[rarity] or 0) / 100
					fresh += odds * (1 - owned[rarity] / n)
					refund += odds * (owned[rarity] / n) * (Config.DuplicateRefunds[rarity] or 0)
				end
				local value = fresh / math.max(wheel.cost - refund, 1)
				if not bestValue or value > bestValue then
					best, bestValue = wheel, value
				end
			end
			if not best or balance < best.cost then
				break
			end
			local refund = 0
			for rarity, n in catalog do
				local odds = (best.odds[rarity] or 0) / 100
				refund += odds * (owned[rarity] / n) * (Config.DuplicateRefunds[rarity] or 0)
				owned[rarity] += odds * (1 - owned[rarity] / n)
			end
			balance += refund - best.cost
		end
		local have = 0
		for _, count in owned do
			have += count
		end
		for _, share in shares do
			if not reached[share] and have >= share * totalItems - (if share >= 1 then 0.5 else 0) then
				reached[share] = day
			end
		end
	end
	return reached
end

-- The pick meter (card fair-claws): the day a player first gets their pick, from income and finished games a day (no luck: the
-- day is set by income). `sim` is an Economy.simulate result; its days are cycled. opts: daysPerWeek (default 7: the player plays
-- on the first n days of each week), claw (a Config.Wheels entry, default the Epic claw), horizon (default 400), PityRules (the
-- real module: play points go through PityRules.addPlay, so the daily cap is the game's). The player spends every ticket on the claw
-- the moment the balance allows and always has a pick. Duplicate refunds are left out (they only make the day earlier).
-- Returns { day, spent, played, legendariesPer1000 } (day nil when the horizon passes first).
function Economy.pityPick(Config: any, sim: any, opts: any)
	local P = Config.Pity
	local PityRules = opts.PityRules
	local claw = opts.claw
	if not claw then
		for _, wheel in Config.Wheels do
			if wheel.id == "Epic" then
				claw = wheel
			end
		end
	end
	local daysPerWeek = opts.daysPerWeek or 7
	local horizon = opts.horizon or 400
	local state = PityRules.new()
	state.target = "model"
	local balance, spent, played, active = 0, 0, 0, 0
	local n = #sim.perDay
	local DAY = 24 * 60 * 60
	for day = 1, horizon do
		if (day - 1) % 7 < daysPerWeek then
			active += 1
			local i = (active - 1) % n + 1
			balance += sim.perDay[i] + sim.perDayQuests[i] + sim.perDayGift[i]
			for _ = 1, sim.perDayMatches[i] do
				played += PityRules.addPlay(state, day * DAY)
			end
			while balance >= claw.cost do
				balance -= claw.cost
				spent += claw.cost
				state.points += claw.cost * P.PointsPerTicket
				if state.points >= P.MeterSize then
					local luck = spent / claw.cost * (claw.odds.Legendary or 0) / 100
					local meter = (spent * P.PointsPerTicket + played) / P.MeterSize
					return { day = day, spent = spent, played = played, legendariesPer1000 = (luck + meter) / spent * 1000 }
				end
			end
		end
	end
	return { day = nil, spent = spent, played = played, legendariesPer1000 = 0 }
end

-- The most a solo player can earn in a day from the cabinets: the shared pool's Daily.
function Economy.soloDailyCapTotal(Config: any): number
	return Config.Payouts.ArcadePool.Daily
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
			sum += PayoutRules.amount(Config.Payouts[game].win, multiplier)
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
