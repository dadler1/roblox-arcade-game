--!nonstrict
-- The earned-today bar and its card (R-0048 P4, docs/ui/progression-without-a-wall.md). Pure, so Lune can test the numbers at the three
-- device sizes; client/PoolBar and client/PoolCard apply them. The server owns the pool (PayoutRules.takePooled): this reads the
-- view the Profile push carries ({ day, earned, daily, games }) and never decides what a game pays.
--
-- Words: the player-facing text is "Earned today", "Full rate", "Half rate", "Mastery" (the brief's copy table). The system words
-- (pool, taper, cap, limit, wall) never reach the screen; PoolLayout.Copy holds every string and a spec scans it for the banned ones.

local Config = require(script.Parent.Config)
local DoorLayout = require(script.Parent.DoorLayout)

local PoolLayout = {}

-- The cabinets in the pool, in the order the card shows them, with the name the card prints.
PoolLayout.Games = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice", "FizzFloat", "MoleMallet" }
PoolLayout.GameNames = {
	Snake = "Snake",
	SnackDrop = "Snack Drop",
	BasketToss = "Basket Toss",
	RunEscape = "Run and Escape",
	MountainRacersPractice = "Racers",
	FizzFloat = "Fizz Float",
	MoleMallet = "Mole Mallet",
}

-- Every string the earned-today surfaces print (U9: short, kid-friendly, no loss words, no shop words).
PoolLayout.Copy = {
	title = "Earned today",
	titleFull = "Today",
	legendFull = "Full rate",
	legendHalf = "Half rate",
	done = "Today's play tickets are done",
	mastery = "Mastery",
	footnote = "Games still earn Mastery XP",
	half = "Half",
	doneStub = "Done",
}

-- Words that never appear in the copy above or in the results lines (the brief's banned list; a spec asserts it).
PoolLayout.Banned =
	{ "hours", "left", "expires", "lost", "lose", "missed", "penalty", "limit", "cap", "wall", "only", "last chance", "hurry", "buy", "shop", "pool", "taper" }

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- What the bar shows for a pool view and the client's own UTC day: tickets earned today (0 when the view is from another day, so
-- yesterday's full bar is never shown today), the daily total, a fraction from 0 to 1 and whether today's tickets are done.
function PoolLayout.view(pool: any, now: number): { earned: number, daily: number, fraction: number, done: boolean, games: { [string]: number } }
	local daily = Config.Payouts.ArcadePool.Daily
	local earned = 0
	local games = {}
	if type(pool) == "table" and isFinite(pool.earned) and pool.day == math.floor(now / 86400) then -- the server's UTC day (PayoutRules.utcDay)
		daily = if isFinite(pool.daily) and pool.daily > 0 then pool.daily else daily
		earned = math.clamp(math.floor(pool.earned), 0, daily)
		if type(pool.games) == "table" then
			games = pool.games
		end
	end
	return { earned = earned, daily = daily, fraction = earned / daily, done = earned >= daily, games = games }
end

-- Width in pixels of the bar's fill inside a track `innerWidth` wide: proportional, never under 1 px once anything is earned (a
-- 1-ticket half-rate payout is about 1 percent), and the whole track when the day's tickets are done.
function PoolLayout.fillWidth(earned: number, daily: number, innerWidth: number): number
	if not isFinite(earned) or earned <= 0 or daily <= 0 then
		return 0
	end
	if earned >= daily then
		return innerWidth
	end
	return math.max(1, math.floor(innerWidth * earned / daily + 0.5))
end

-- The words on the bar (LB2, studio run 2 finding 4: the bar is a button, and a button with no words says nothing about what it
-- does): "Today 45/90". It is the name of the card the tap opens, with the count the fill shows.
function PoolLayout.barLabel(v: { earned: number, daily: number }): string
	return ("%s %d/%d"):format(PoolLayout.Copy.titleFull, v.earned, v.daily)
end

-- The bar on the HUD for a safe-area size: the box (the readout cluster's width, under it), the fill's track `inset` px inside it
-- and the ticket icon and words as one group, `iconGap` apart, centred on the box (R-0060). All offsets are relative to the box.
function PoolLayout.bar(size: Vector2): any
	local readout = DoorLayout.readout(size)
	local tablet = DoorLayout.device(size) == "tablet"
	local K = Config.UIKit.PoolBar
	local box = readout.poolSize
	return {
		pos = readout.poolPos,
		size = box,
		icon = { size = if tablet then K.iconTablet else K.icon, gap = K.iconGap },
		track = { x = K.inset, y = K.inset, w = box.X - 2 * K.inset, h = box.Y - 2 * K.inset },
		radius = K.radius,
		fillRadius = K.fillRadius,
		text = if tablet then K.textTablet else K.text, -- the size of the words on the bar (barLabel)
		bottom = readout.poolBottom,
	}
end

-- The results card's Mastery line from the server's `xp` ({ gained, level, levelUp, toNext, halved, ceiling }), or nil when the finish
-- earned none: "+15 XP · Level 3 · 80 to go", and "+15 XP · Level 4!" on a level up. It is shown after the pool is spent too, so a
-- finish never ends on "+0" (AC4). No loss words.
function PoolLayout.xpLine(xp: any): string?
	if type(xp) ~= "table" or not isFinite(xp.gained) or xp.gained <= 0 or not isFinite(xp.level) then
		return nil
	end
	if xp.levelUp then
		return ("+%d XP \u{B7} Level %d!"):format(xp.gained, xp.level)
	end
	if isFinite(xp.toNext) then
		return ("+%d XP \u{B7} Level %d \u{B7} %d to go"):format(xp.gained, xp.level, xp.toNext)
	end
	return ("+%d XP \u{B7} Level %d"):format(xp.gained, xp.level)
end

-- The card's game tiles: one per cabinet with whether its next ticket pays full or half rate (a game that has used its share is half).
function PoolLayout.tiles(games: { [string]: number }?): { { game: string, name: string, half: boolean } }
	local out = {}
	for _, game in PoolLayout.Games do
		local used = if games then games[game] else nil
		table.insert(out, {
			game = game,
			name = PoolLayout.GameNames[game],
			half = isFinite(used) and used >= Config.Payouts.ArcadePool.Share[game],
		})
	end
	return out
end

-- The card's window size for a safe-area size (phone landscape 580 x 290, portrait and tablet scale from the same pieces) and its rows
-- stacked: title row 44, hero bar 44, the tile grid and the legend 28, 8 px between, inside a 12 px margin.
function PoolLayout.card(size: Vector2): any
	local width = math.min(580, size.X - 16)
	-- Seven tiles (Mole Mallet joined, R-0073) take 4 columns on the wide card so the landscape phone keeps its 2 rows.
	local columns = if width >= 540 then (if #PoolLayout.Games > 6 then 4 else 3) else 2
	local rows = math.ceil(#PoolLayout.Games / columns)
	local tileH = 56
	local grid = rows * tileH + (rows - 1) * 8
	local height = 12 + 44 + 8 + 44 + 8 + grid + 8 + 28 + 12
	return { w = width, h = math.min(height, size.Y - 32), columns = columns, rows = rows, tileH = tileH, gridH = grid, wanted = height }
end

return PoolLayout
