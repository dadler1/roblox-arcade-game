--!strict
-- Tunable values for Board Game Hangout. Everything marked "starting value"
-- in the design doc lives here so playtest tuning never touches game code.

local Config = {}

Config.MaxPlayers = 24
Config.CopiesPerGame = 3

Config.Movement = {
	WalkSpeed = 16,
	SprintSpeed = 26, -- while holding Shift
}

Config.GameNames = {
	Checkers = "Checkers",
	Mancala = "Mancala",
	FourInRow = "Four in a Row",
	Snake = "Snake",
	SpellVolley = "Bagel Tennis",
	BrickBuddies = "Brick Buddies",
}

-- Seats needed before a match starts.
Config.SeatsRequired = {
	Checkers = 2,
	Mancala = 2,
	FourInRow = 2,
	Snake = 1,
	SpellVolley = 2,
	BrickBuddies = 2,
}

Config.BoardGames = {
	TurnSeconds = 30,
	TimeoutsToForfeit = 2,
	CheckersDrawMoves = 40, -- turns in a row with no capture or crowning
}

-- Ticket payouts. win / forfeitWin / draw are per player.
Config.Payouts = {
	Checkers = { win = 4, forfeitWin = 1, draw = 1 },
	Mancala = { win = 4, forfeitWin = 1, draw = 1 },
	FourInRow = { win = 6, forfeitWin = 2, draw = 2 },
	SpellVolley = { win = 4, forfeitWin = 1 },
	Snake = { fruitPerTicket = 4, dailyCap = 20 },
	-- Paid per level cleared, so dying on level 1 pays nothing.
	BrickBuddies = { perLevel = 2 },
}

-- Repeat matches against the same opponent within 24 hours.
Config.DiminishingReturns = {
	WindowSeconds = 24 * 60 * 60,
	-- { upTo = matches already played before this one + 1, multiplier }
	Steps = {
		{ upTo = 3, multiplier = 1 },
		{ upTo = 6, multiplier = 0.5 },
		{ upTo = math.huge, multiplier = 0 },
	},
}

Config.SnakeCapWindowSeconds = 24 * 60 * 60
Config.BoostMultiplier = 2
Config.BoostSeconds = 7 * 24 * 60 * 60

Config.Snake = {
	GridSize = 15, -- 75% of the original 20
	StartInterval = 0.16, -- seconds per step
	SpeedUpEvery = 5, -- fruit
	SpeedUpFactor = 0.9,
	MinInterval = 0.06,
}

Config.SpellVolley = {
	Width = 160,
	Height = 100,
	PaddleHeight = 20,
	PaddleInset = 8,
	PaddleSpeed = 140, -- units per second, server cap on paddle movement
	BallRadius = 2.5,
	StartSpeed = 70,
	SpeedUpPerReturn = 1.06,
	PointsToWin = 3,
	ServeDelay = 1.2,
}

Config.BrickBuddies = {
	Width = 160,
	Height = 120,
	PaddleWidth = 19.5, -- 75% of the original 26
	WideMultiplier = 1.5,
	WideSeconds = 10,
	SpecialBricksMin = 1,
	SpecialBricksMax = 2,
	PaddleY = 112,
	PaddleSpeed = 180,
	BallRadius = 2.5,
	StartSpeed = 75,
	LevelSpeedUp = 1.1,
	BrickTop = 12,
	-- { columns, rows, brick height } per level: a few big bricks first,
	-- then more and smaller ones. Levels past the end reuse the last entry.
	LevelLayouts = {
		{ 4, 2, 9 },
		{ 5, 3, 8 },
		{ 6, 4, 7 },
		{ 8, 5, 6.5 },
		{ 10, 6, 6 },
	},
	BrickFill = 0.75, -- chance each brick cell is filled from level 2 on (level 1 is full)
	LaunchDelay = 1.5,
}

Config.Rarities = { "Common", "Rare", "Epic", "Legendary" }

Config.RarityColors = {
	Common = Color3.fromRGB(170, 178, 189),
	Rare = Color3.fromRGB(64, 156, 255),
	Epic = Color3.fromRGB(176, 92, 255),
	Legendary = Color3.fromRGB(255, 184, 48),
}

Config.DuplicateRefunds = {
	Common = 5,
	Rare = 15,
	Epic = 40,
	Legendary = 100,
}

-- Wheel odds are percentages per rarity. Seasonal wheels are paid in Robux.
Config.Wheels = {
	{
		id = "Basic",
		name = "Basic Wheel",
		cost = 50,
		odds = { Common = 70, Rare = 25, Epic = 4.5, Legendary = 0.5 },
	},
	{
		id = "Epic",
		name = "Epic Wheel",
		cost = 100,
		odds = { Common = 40, Rare = 40, Epic = 17, Legendary = 3 },
	},
	{
		id = "SuperEpic",
		name = "Super Epic Wheel",
		cost = 250,
		odds = { Common = 10, Rare = 40, Epic = 38, Legendary = 12 },
	},
}

-- The current seasonal wheel. Its items are catalog entries with
-- season = Config.Season.id. Change both when a season rotates.
Config.Season = {
	id = "Season1",
	name = "Season 1 Wheel",
	odds = { Common = 40, Rare = 35, Epic = 20, Legendary = 5 },
}

Config.AnnounceRarities = { Epic = true, Legendary = true }

-- Developer product IDs from the Creator Dashboard. A product with id 0 is
-- shown disabled in the shop until a real ID is pasted in here.
Config.Products = {
	TicketsSmall = { id = 0, name = "Ticket Pack (Small)", tickets = 100 },
	TicketsMedium = { id = 0, name = "Ticket Pack (Medium)", tickets = 300 },
	TicketsLarge = { id = 0, name = "Ticket Pack (Large)", tickets = 800 },
	Boost = { id = 0, name = "2x Tickets (7 days)" },
	SeasonalSpin = { id = 0, name = "Seasonal Wheel Spin" },
}

return Config
