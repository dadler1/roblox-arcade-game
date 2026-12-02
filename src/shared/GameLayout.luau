--!nonstrict
-- The game screens' layout, as numbers (card games-ui-overhaul, slice GS0). Pure: it returns named rectangles in
-- screen pixels for one game, one device and one view, so GameShell and the ten game screens size their frames
-- from it and a Lune spec (tests/specs/gamelayout.spec.luau) can run the overlap audit on the same rectangles.
-- The numbers are the UI brief's layout map (docs/ui/games-ui-overhaul.md): side rails on a phone held sideways,
-- a column on a phone held upright, a cabinet panel on a tablet. Every region tiles its parent with a gap of 8 or
-- more and the only overlaps are the declared layers (`intended`, with the brief's reason strings).
--
-- `safe` is the screen less the top bar: phone landscape 750x323, phone portrait 401x720, tablet 1375x974.
-- Views: "play" (also your turn, their turn, urgent and ended: turn states never move a rect), "intro" (the
-- cabinet's marquee card, or the brass plate on a board), "flash" (a word over the play area), "confirm" (Leave
-- armed: its drain bar) and "waiting" (the seat panel, before a match). Results has its own function.

local Config = require(game.ReplicatedStorage.Shared.Config)

local GameLayout = {}

-- Every number of the layout (px). Nothing else is used inline below, except halves for centring.
local C = {
	TopBar = 58, -- the screen less this is the safe area; with CompactHeight it makes the short threshold
	NarrowWidth = 600, -- a safe area narrower than this is a phone held upright
	Margin = { short = 8, narrow = 8, wide = 16 },
	Gap = 8, -- between regions
	TapMin = Config.UIKit.MinTap, -- the smallest tap target (Config names it once)
	Thumb = 88, -- the smallest thumb control (Jump, Blast, steer pads)
	RailMin = 132, -- the narrowest side rail
	Leave = { w = 120, wNarrow = 112, h = Config.UIKit.MinTap },
	Bar = { h = 52 }, -- portrait: marquee and Leave (and a level pill)
	BarLeaveInset = 4, -- the Leave button sits this far below the bar's top (44 in 52)
	Header = { h = 72, card = 300, marquee = 272, racerMarquee = 264 }, -- tablet: cards, marquee, Leave
	Strip = { h = 36, modeX = 142 }, -- portrait racers: speed and mode pills
	Action = { h = 52, doneW = 160, doneH = 52 }, -- portrait boards: Hint | Done
	Footer = { h = 64, hintW = 400, doneOffset = 28 }, -- tablet boards: Hint | Done
	Deck = { narrow = 140, wide = 96, runNarrowW = 160, runWideW = 200, steerWideW = 300, stripOffset = 60.5, stripGap = 16 }, -- the touch controls under the play area
	Rail = { top = 8 }, -- rails start at the top margin
	Pill = { h = 36, w = 124, modeW = 129, smallW = 70, railW = 132, soloNarrowW = 100, wideSpeedW = 140, wideModeW = 172 },
	RailY = { duelCardY = 52, duelCardH = 104, soloVH = 104, soloHH = 72, turnH = 72, mancalaH = 146 }, -- offsets below the rail top
	Card = {
		turnH = 72,
		padRail = 4, -- inside a card in a side rail
		padWide = 8, -- inside a card in a column or the tablet header
		padY = 6, -- above the first row
		ring = 62, -- the avatar ring: avatar 44, bulbs on radius 28
		avatar = 44,
		ringInset = 9, -- (ring - avatar) / 2
		avatarRacer = 32,
		avatarRacerWide = 44,
		badge = 24, -- seconds badge
		sideChip = 18,
		name = 24, -- the name row (20 px text)
		status = 20,
		pips = 12,
		rowGap = 2,
		tagW = 36,
		tagH = 20,
		tagGap = 4,
		tagInNameBelow = 126, -- an info column narrower than this moves the "You" tag into the name row
		pillGap = 9, -- portrait solo card: the pills start this far past the name box
		nameBoxSolo = 100,
		liveGap = 8,
		chipL = { h = 40, place = 28, avatar = 32, nameX = 72, nameRight = 6 },
		chipN = { w = 90.25, h = 72, avatar = 32, place = 20 },
		chipW = { w = 148, h = 72, avatar = 44, place = 28, nameX = 88 },
	},
	Panel = { w = 1040, h = 900, pad = 12 }, -- the tablet's cabinet panel
	Box = { wide = 720, deck = 688 }, -- the tablet's play box height (with a deck, 32 less)
	Field = { inset = 6 }, -- the game art inside the play bezel
	Intro = { maxW = 400, h = 208, pad = 12, gap = 6, bulbs = 6, name = 40, pictos = 64, digit = 56, icon = 40, caption = 20, cellGap = 8 },
	Plate = { w = 240, h = 132, pad = 12 },
	Flash = { h = 44, at = 0.4, w = 245 }, -- the flash word's height, where it sits (share of the play height), the widest default
	Drain = { h = 4 }, -- the Leave button's confirm bar
	Chip = { w = Config.ArcadeHud.ChipMaxW, h = Config.ArcadeHud.Key }, -- the board games' tournament chip slot (one small corner each layout reserves)
	Waiting = {
		pad = 12,
		row = 44,
		leaveW = 112,
		-- The word on Leave is one line at every size (LB2). A TextScaled word grows to the button's height: 32 px in a 44 px button, and
		-- the audit reads a line over 30 px as a wrap (scripts/studio/measure-ui.luau). 24 px is one clear line, 16 or more.
		leaveText = 24,
		infoName = 24,
		infoStatus = 20,
		bulbH = 6,
		bulbInset = 3,
		seatGap = 6,
		short = { w = 400, h = 100, disc = 44, seat = 24 },
		narrow = { w = 385, h = 100, disc = 36, seat = 24 },
		wide = { w = 420, h = 108, disc = 44, seat = 28 },
	},
	World = {
		short = { score = { 8, 8, 180, 64 }, timer = { 300, 8, 150, 48 }, stick = { 8, 175, 140, 140 } },
		narrow = { score = { 8, 8, 180, 64 }, timer = { 125.5, 80, 150, 48 }, stick = { 8, 572, 140, 140 } },
		wide = { score = { 16, 16, 200, 72 }, timer = { 612.5, 16, 150, 56 }, stick = { 16, 818, 140, 140 } },
		introMargin = 16,
	},
	Results = {
		card = { short = { w = 550, h = 307 }, narrow = { w = 385, h = 340 }, wide = { w = 560, h = 320 } },
		pad = 12,
		game = 18,
		header = 44, -- the window family's title row (the lime tab and the red X); replaces the game line when `opts.header` is set
		gap = 4, -- between the header (or game line), the title and the detail: on the 4/8/12/16/24 scale (card d778fc)
		title = 32,
		detailLine = 22,
		noteLine = 20,
		best = 20,
		hero = 72,
		heroGap = 4, -- 4 px less than before so the 4 px gaps above keep the card the same height (short phone: no room to grow)
		stubGap = 12,
		meter = 64,
		meterGap = 8,
		meterCount = 60, -- 48 held "20/50" with no margin: a full meter's "50/50" wrapped its last digit off the box ("50/5", nice-studio-1)
		meterCountText = 16, -- the count's text size (the caption size): "20/50" is about 42 px of it, so it fits the 48 px box; at 20 px it was clipped
		meterCountEm = 0.66, -- the widest glyph's width in ems (a digit of the heavy rounded face), for the fit check in the spec
		meterCountH = 24,
		buttonH = 48,
		againW = 170, -- Again, Leave and Done are one size (the window family's chunky buttons)
		leaveW = 170,
		doneW = 170,
		buttonGap = 16,
		-- "Play again together" and Invite (R-0082, docs/ui/play-with-friends.md): the primary is wider for its three words and the
		-- partner chip; Leave beside it is narrower; Invite is the smallest and always last. A row that is wider than the card's
		-- content (portrait) wraps onto a second row `rowGap` below.
		playW = 240,
		leaveTwoW = 120,
		inviteW = 120,
		rowGap = 8,
		chip = 32, -- the partner face chip inside the primary
		chipRight = 8, -- px from the chip's right edge to the button's right edge
		chipTick = 16, -- the ready tick on the chip's corner
		chipTextPad = 50, -- the primary's right text padding while it carries the chip (text never runs under the chip)
		spacerMin = 4,
		-- `opts.fit` (R-0061): the card takes the height of its content, and the Spin! meter's tag sits on the ring's lower edge
		fitSpacer = 16, -- px between the last line and the buttons
		tagW = 96,
		tagH = 24,
		ringInset = 16, -- px: the ring's left edge from the tag's left edge (centres the 64 px ring over the 96 px tag)
		ringH = 48, -- px: the ring's box in the fitted card, over the tag...
		ringRadius = 21, -- ...with a smaller ring and icon, so the tag does not cover the Spin! sticker
		ringIcon = 28,
		stubMin = 200,
		stubExtra = 91, -- the stub's art around the value (notches, perforation, padding)
		stubBig = 48,
		stubSmall = 26,
		glyph = { digit = 29, comma = 2, plus = 41 }, -- widths of the stub's glyphs at 48 px, from the brief's stub table
		bulbH = 6,
		bulbInset = 3,
		detailLines = { short = 1, narrow = 2, wide = 1 }, -- the worst detail line count the brief sizes the card for
		hud = { x = 12, y = 12, w = 168, h = 48 }, -- the HUD ticket counter, outside this gui
	},
	Checkers = { cells = 8, band = { phone = 8, tablet = 16 }, hitRadius = 22 },
	Four = { cols = 7, rows = 6, band = { phone = 8, tablet = 16 } },
	WidePlay = 600, -- a play area at least this wide uses the tablet band
}
GameLayout.C = C

-- The reason strings the brief declares (docs/ui/games-ui-overhaul.md, "Intended overlaps").
GameLayout.Reasons = {
	intro = "intro marquee card over the play area",
	flash = "flash words over the play area",
	ring = "turn ring bulbs around the avatar",
	seconds = "seconds badge on the turn ring",
	sideChip = "side chip on the avatar ring",
	placeDisc = "place badge on the racer avatar",
	field = "game art inside the play area",
	catcher = "board input catcher over the board art",
	drain = "confirm drain bar on the Leave button",
	bulbs = "marquee bulbs on the plate edge",
	stub = "ticket stub art: notches, perforation and value are one object",
	meter = "meter dashes around the spin sticker",
	meterTag = "the count sits on the claw's lower edge",
	status = "status line over the top of the play area, until the game shows its own pills",
	backdrop = "ink fill behind the stage",
	rail = "the rail's skin sits under its cards, the hint and the buttons",
	board = "board art: the wood, tints, pits, tiles, holes and pieces are layers of one object",
}
local R = GameLayout.Reasons

-- One row per game: its family and the three play sizes. short: the two rails and the play area.
local GAMES = {
	Checkers = {
		family = "board",
		short = { left = 205, right = 206, w = 307, h = 307 },
		narrow = { w = 385, h = 385 },
		wide = { w = 720, h = 720 },
		hintShort = { y = 207, h = 48 },
		done = true,
	},
	FourInRow = {
		family = "board",
		short = { left = 180, right = 180, w = 358, h = 307 },
		narrow = { w = 385, h = 330 },
		wide = { w = 840, h = 720 },
		hintShort = { y = 263, h = 52 },
	},
	Mancala = {
		family = "board",
		vertical = true,
		short = { left = 132, right = 132, w = 454, h = 252 },
		narrow = { w = 385, h = 214 },
		wide = { w = 1000, h = 556 },
		hintShort = { y = 271, h = 44 },
	},
	Snake = {
		family = "solo",
		horizontal = true,
		short = { left = 205, right = 206, w = 307, h = 307 },
		narrow = { w = 385, h = 385 },
		wide = { w = 720, h = 720 },
		pills = { "FruitPill", "BestPill" },
	},
	SpellVolley = {
		family = "duel",
		short = { left = 132, right = 132, w = 454, h = 284 },
		narrow = { w = 385, h = 241 },
		wide = { w = 1000, h = 625 },
		pill = "TargetPill",
	},
	BrickBuddies = {
		family = "duel",
		short = { left = 154, right = 155, w = 409, h = 307 },
		narrow = { w = 385, h = 289 },
		wide = { w = 960, h = 720 },
		pill = "LevelPill",
	},
	BasketToss = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 231 },
		wide = { w = 1000, h = 600 },
		pills = { "ScorePill", "TimePill" },
	},
	RunEscape = {
		family = "solo",
		deck = true,
		short = { left = 132, right = 132, w = 454, h = 255 },
		narrow = { w = 385, h = 217 },
		wide = { w = 1000, h = 562 },
		pills = { "ScorePill", "TimePill" },
	},
	MountainRacers = {
		family = "race",
		deck = true,
		short = { left = 132, right = 132, w = 454, h = 284 },
		narrow = { w = 385, h = 241 },
		wide = { w = 1000, h = 625 },
	},
	-- Fizz Float: this is the legacy (pre-retro) geometry, the same as Basket Toss; the screen is laid out by ArcadeLayout.Games.FizzFloat.
	FizzFloat = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 231 },
		wide = { w = 1000, h = 600 },
		pills = { "ScorePill", "TimePill" },
	},
	-- Mole Mallet (R-0073): a tap game on a square-ish field; the screen is laid out by ArcadeLayout.Games.MoleMallet.
	MoleMallet = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 385 },
		wide = { w = 720, h = 720 },
		pills = { "ScorePill", "TimePill" },
	},
	-- Bottle Splash Team (R-0073): two belts of bottles; the screen is laid out by ArcadeLayout.Games.BottleSplash.
	BottleSplash = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 300 },
		wide = { w = 900, h = 600 },
		pills = { "ScorePill", "TimePill" },
	},
	-- Snack Tray Tilt (R-0073): a square tray between two columns; the two tilt pads stand in the columns, inside the field.
	SnackTray = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 231 },
		wide = { w = 840, h = 600 },
		pills = { "ScorePill", "TimePill" },
	},
	-- Tower Stack Together (R-0073): one tower field with the gauge, the ring and the DROP pad inside it; laid out by ArcadeLayout.Games.TowerStack.
	TowerStack = {
		family = "solo",
		short = { left = 132, right = 132, w = 454, h = 272 },
		narrow = { w = 385, h = 300 },
		wide = { w = 900, h = 600 },
		pills = { "ScorePill", "TimePill" },
	},
	SnackDrop = { family = "world" },
}

-- The smallest play area per game and device (the card pack's minimum table, asserted by the layout spec).
GameLayout.MinPlay = {
	Checkers = { short = { 307, 307 }, narrow = { 385, 385 }, wide = { 720, 720 } },
	FourInRow = { short = { 358, 307 }, narrow = { 385, 330 }, wide = { 840, 720 } },
	Mancala = { short = { 398, 221 }, narrow = { 385, 214 }, wide = { 1000, 556 } },
	Snake = { short = { 307, 307 }, narrow = { 385, 385 }, wide = { 720, 720 } },
	SpellVolley = { short = { 454, 284 }, narrow = { 385, 241 }, wide = { 1000, 625 } },
	BrickBuddies = { short = { 409, 307 }, narrow = { 385, 289 }, wide = { 960, 720 } },
	BasketToss = { short = { 454, 272 }, narrow = { 385, 231 }, wide = { 1000, 600 } },
	RunEscape = { short = { 454, 255 }, narrow = { 385, 217 }, wide = { 1000, 562 } },
	MountainRacers = { short = { 454, 284 }, narrow = { 385, 241 }, wide = { 1000, 625 } },
	-- Snack Drop is full-bleed: its arena is fitted into the screen below the top bar and clear of the move keycap (Billboard.fitArena);
	-- these are the least that region may be (tests/specs/billboard.spec).
	SnackDrop = { short = { 454, 225 }, narrow = { 375, 231 }, wide = { 1000, 600 } },
	FizzFloat = { short = { 454, 272 }, narrow = { 385, 231 }, wide = { 1000, 600 } },
	MoleMallet = { short = { 454, 272 }, narrow = { 385, 385 }, wide = { 720, 720 } },
	BottleSplash = { short = { 454, 272 }, narrow = { 385, 300 }, wide = { 900, 600 } },
	TowerStack = { short = { 454, 272 }, narrow = { 385, 300 }, wide = { 900, 600 } },
	SnackTray = { short = { 454, 272 }, narrow = { 385, 231 }, wide = { 840, 600 } },
}

-- Intro pictograms shown per game (up to 3 cells), unless opts.pictos says otherwise.
local PICTOS = {
	Snake = 1,
	SpellVolley = 1,
	BrickBuddies = 1,
	BasketToss = 3,
	RunEscape = 3,
	MountainRacers = 1,
	SnackDrop = 2,
	FizzFloat = 3,
	MoleMallet = 3,
	BottleSplash = 3,
	TowerStack = 3,
	SnackTray = 3,
}

type Safe = { w: number, h: number }
type Rect = {
	name: string,
	parent: string?,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string?,
	intended: string?,
	scope: string?,
	live: boolean?,
}

-- Which layout a screen uses: short (phone landscape), narrow (phone portrait) or wide (tablet, desktop).
function GameLayout.mode(safe: Safe): string
	if safe.h < Config.UIKit.CompactHeight - C.TopBar then
		return "short" -- the viewport is under CompactHeight tall: 381 less the top bar is 323
	elseif safe.w < C.NarrowWidth then
		return "narrow"
	end
	return "wide"
end

-- board (Checkers, Mancala, Four in a Row), duel (Bagel Tennis, Brick Buddies), solo (Snake, Basket Toss,
-- Run and Escape), race (Mountain Racers), world (Snack Drop). Nil for anything else (Arcade.luau is a helper).
function GameLayout.family(gameType: string): string?
	local g = GAMES[gameType]
	return g and g.family or nil
end

function GameLayout.games(): { string }
	local out = {}
	for name in GAMES do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

local function put(
	list: { Rect },
	name: string,
	parent: string?,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string?,
	intended: string?,
	extra: { [string]: any }?
): Rect
	local rect: Rect = { name = name, parent = parent, x = x, y = y, w = w, h = h, kind = kind, intended = intended }
	if extra then
		for k, v in extra do
			(rect :: any)[k] = v
		end
	end
	table.insert(list, rect)
	return rect
end

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

-- Players -----------------------------------------------------------------------------------------------

-- The avatar ring: one art object (avatar, bulbs, seconds badge, side chip) in a 62 px box.
local function ringParts(list: { Rect }, card: string, x: number, y: number)
	local ring = C.Card.ring
	put(list, card .. "Ring", card, x, y, ring, ring, nil, R.ring, { scope = "inside" })
	put(list, card .. "Avatar", card .. "Ring", x + C.Card.ringInset, y + C.Card.ringInset, C.Card.avatar, C.Card.avatar, "image")
	put(list, card .. "Bulbs", card .. "Ring", x, y, ring, ring, "image")
	put(list, card .. "Seconds", card .. "Ring", x + ring - C.Card.badge, y, C.Card.badge, C.Card.badge, "bg", R.seconds)
	put(list, card .. "SideChip", card .. "Ring", x + ring - C.Card.sideChip, y + ring - C.Card.sideChip, C.Card.sideChip, C.Card.sideChip, "bg", R.sideChip)
end

-- A name row, with the "You" tag at its end when it belongs there.
local function nameRow(list: { Rect }, card: string, x: number, y: number, w: number, isYou: boolean, tagInRow: boolean)
	local K = C.Card
	local nameW = if isYou and tagInRow then w - K.tagW - K.tagGap else w
	put(list, card .. "Name", card, x, y, nameW, K.name, "text")
	if isYou and tagInRow then
		put(list, card .. "You", card, x + w - K.tagW, y + (K.name - K.tagH) / 2, K.tagW, K.tagH, "text")
	end
end

-- The inside of one player card. Variants: turn (board card, horizontal), turnV (Mancala rail, vertical), live
-- (duels: vertical in a rail, horizontal elsewhere), solo (one player: horizontal, vertical in a rail, or with pills),
-- chip (a racer). `card` is the card's rect; `isYou` adds the tag (the racer chip says "You" in its name instead).
local function cardParts(list: { Rect }, card: Rect, variant: string, mode: string, isYou: boolean, pills: { string }?, pillW: number?)
	local K = C.Card
	local pad = if mode == "short" then K.padRail else K.padWide
	if variant == "turn" then
		local ringY = card.y + (card.h - K.ring) / 2
		ringParts(list, card.name, card.x + pad, ringY)
		local ix = card.x + pad + K.ring + C.Gap
		local iw = card.x + card.w - pad - ix
		local tagIn = iw < K.tagInNameBelow
		nameRow(list, card.name, ix, card.y + K.padY, iw, isYou, tagIn)
		local sy = card.y + K.padY + K.name + K.rowGap
		if isYou and not tagIn then
			put(list, card.name .. "You", card.name, ix, sy, K.tagW, K.tagH, "text")
			put(list, card.name .. "Status", card.name, ix + K.tagW + K.tagGap, sy, iw - K.tagW - K.tagGap, K.status, "text")
		else
			put(list, card.name .. "Status", card.name, ix, sy, iw, K.status, "text")
		end
		put(list, card.name .. "Pips", card.name, ix, sy + K.status + K.rowGap, iw, K.pips, "image")
	elseif variant == "turnV" then
		ringParts(list, card.name, card.x + (card.w - K.ring) / 2, card.y + C.Gap)
		local ix, iw = card.x + C.Gap, card.w - 2 * C.Gap
		local ny = card.y + C.Gap + K.ring + K.tagGap
		nameRow(list, card.name, ix, ny, iw, isYou, true)
		put(list, card.name .. "Status", card.name, ix, ny + K.name + K.tagGap, iw, K.status, "text")
		put(list, card.name .. "Pips", card.name, ix, ny + K.name + K.tagGap + K.status + K.tagGap, iw, K.pips, "image")
	elseif variant == "liveV" or variant == "soloV" then
		-- vertical: avatar over the name over a row of [pips] [You]
		local ix, iw = card.x + K.padY, card.w - 2 * K.padY
		put(list, card.name .. "Avatar", card.name, card.x + (card.w - K.avatar) / 2, card.y + K.padY, K.avatar, K.avatar, "image")
		local ny = card.y + K.padY + K.avatar + K.tagGap
		put(list, card.name .. "Name", card.name, ix, ny, iw, K.name, "text")
		local ry = ny + K.name + K.rowGap
		if variant == "liveV" then
			put(list, card.name .. "Pips", card.name, ix, ry + (K.tagH - K.pips) / 2, iw - K.tagW - K.tagGap, K.pips, "image")
		end
		if isYou then
			put(list, card.name .. "You", card.name, ix + iw - K.tagW, ry, K.tagW, K.tagH, "text")
		end
	elseif variant == "liveH" or variant == "soloH" then
		-- horizontal: avatar left; name over a row of [pips] [You]
		local ax = card.x + pad
		put(list, card.name .. "Avatar", card.name, ax, card.y + (card.h - K.avatar) / 2, K.avatar, K.avatar, "image")
		local ix = ax + K.avatar + K.liveGap
		local iw = card.x + card.w - pad - ix
		put(list, card.name .. "Name", card.name, ix, card.y + K.liveGap, iw, K.name, "text")
		local ry = card.y + K.liveGap + K.name + K.rowGap + K.tagGap
		if variant == "liveH" then
			put(list, card.name .. "Pips", card.name, ix, ry + (K.tagH - K.pips) / 2, iw - K.tagW - K.tagGap, K.pips, "image")
		end
		if isYou then
			put(list, card.name .. "You", card.name, ix + iw - K.tagW, ry, K.tagW, K.tagH, "text")
		end
	elseif variant == "soloP" then
		-- portrait solo card: avatar, a 100 px name box with the tag under it, and the two pills at the right
		local ax = card.x + pad
		put(list, card.name .. "Avatar", card.name, ax, card.y + (card.h - K.avatar) / 2, K.avatar, K.avatar, "image")
		local nx = ax + K.avatar + K.liveGap
		put(list, card.name .. "Name", card.name, nx, card.y + K.liveGap, K.nameBoxSolo, K.name, "text")
		if isYou then
			put(list, card.name .. "You", card.name, nx, card.y + K.liveGap + K.name + K.rowGap + K.tagGap, K.tagW, K.tagH, "text")
		end
		local names = pills or {}
		local pw = pillW or C.Pill.soloNarrowW
		local px = card.x + card.w - pad - #names * pw - (#names - 1) * C.Gap
		for i, pill in names do
			put(list, pill, card.name, px + (i - 1) * (pw + C.Gap), card.y + (card.h - C.Pill.h) / 2, pw, C.Pill.h, "bg")
		end
	end
end

-- A racer chip: place, avatar and a short name (or "You"). L: 132x40. P: 90x72 with the place on the avatar. T: 148x72.
local function chipParts(list: { Rect }, chip: Rect, mode: string)
	local K = C.Card
	if mode == "short" then
		local L = K.chipL
		put(list, chip.name .. "Place", chip.name, chip.x + K.padRail, chip.y + K.padRail, L.place, chip.h - 2 * K.padRail, "text")
		put(list, chip.name .. "Avatar", chip.name, chip.x + K.padRail + L.place + K.padRail, chip.y + (chip.h - L.avatar) / 2, L.avatar, L.avatar, "image")
		put(
			list,
			chip.name .. "Name",
			chip.name,
			chip.x + L.nameX,
			chip.y + K.padRail + K.padRail,
			chip.w - L.nameX - L.nameRight,
			chip.h - 4 * K.padRail,
			"text"
		)
	elseif mode == "narrow" then
		local N = K.chipN
		local ax = chip.x + (chip.w - N.avatar) / 2
		put(list, chip.name .. "Avatar", chip.name, ax, chip.y + K.padY, N.avatar, N.avatar, "image")
		put(list, chip.name .. "Place", chip.name, ax - K.padRail, chip.y + K.rowGap, N.place, N.place, "bg", R.placeDisc)
		put(list, chip.name .. "Name", chip.name, chip.x + K.padRail, chip.y + K.padY + N.avatar + K.padY, chip.w - 2 * K.padRail, K.status, "text")
	else
		local W = K.chipW
		put(list, chip.name .. "Place", chip.name, chip.x + K.padWide, chip.y + (chip.h - K.name) / 2, W.place, K.name, "text")
		put(list, chip.name .. "Avatar", chip.name, chip.x + K.padWide + W.place + K.tagGap, chip.y + (chip.h - W.avatar) / 2, W.avatar, W.avatar, "image")
		put(list, chip.name .. "Name", chip.name, chip.x + W.nameX, chip.y + (chip.h - K.name) / 2, chip.w - W.nameX - K.padWide, K.name, "text")
	end
end

-- The play area ---------------------------------------------------------------------------------------------

-- Hit geometry of the board games, shared by the screens and the spec.

-- A tap rectangle grown, about its centre, so both sides are still Config.UIKit.MinTap px on the glass: the stage is scaled to fit
-- the screen (GameStage), so a screen that scales it down (a tablet held upright: 0.75) would show a 44 design px control at 33 px.
-- `scale` is the stage's UIScale (1 when unknown). A rectangle that is already big enough comes back unchanged.
function GameLayout.tapRect(rect: { x: number, y: number, w: number, h: number }, scale: number?)
	local need = math.ceil(Config.UIKit.MinTap / math.clamp(scale or 1, 0.1, 4))
	local w, h = math.max(rect.w, need), math.max(rect.h, need)
	return { x = rect.x - (w - rect.w) / 2, y = rect.y - (h - rect.h) / 2, w = w, h = h }
end

-- Mancala's columns as shares of the board's width: eight equal cells (a store, six pits, a store), each carved pit inset a little from its
-- cell, so every one is at least Config.UIKit.MinTap px wide on the narrowest board (MinPlay.Mancala and the table's 384 px phone
-- board). Rows (shares of the board's height) are the pits' own: two halves with a hair between them. Returns the shares and the x of
-- each column. (Card ui-board-games-arcade-family: the pits fill their cells; the old margins and gaps are the cell insets.)
function GameLayout.mancalaColumns()
	local cell = 1 / 8
	local inset = 0.005
	local tap = cell - 2 * inset
	local pitX = {}
	for n = 1, 6 do
		pitX[n] = n * cell + inset
	end
	return {
		store = tap,
		pit = tap,
		margin = inset,
		storeGap = 2 * inset,
		pitGap = 2 * inset,
		leftStoreX = inset,
		rightStoreX = 7 * cell + inset,
		pitX = pitX,
		rows = { their = { y = 0.012, h = 0.476 }, mine = { y = 0.512, h = 0.476 }, store = { y = 0.012, h = 0.976 } },
		-- the count label on a store, as shares of that store (not wider than the store: the board frame clips what overhangs it)
		count = { x = 0.5, y = 0.02, w = 1, h = 0.12 },
	}
end

-- Checkers: 8x8 cells, a band of wood around them, pieces only on the dark squares ((row + col) odd). Taps are
-- 44 px circles on the legal centres (a board-wide catcher picks the nearest centre inside the radius), because
-- 44 px squares on diagonal neighbours overlap. Returns the cell size, the board rect, the dark centres and the radius.
function GameLayout.checkers(play: { x: number, y: number, w: number, h: number })
	local K = C.Checkers
	local band = if play.w >= C.WidePlay then K.band.tablet else K.band.phone
	local cell = math.floor(math.min(play.w - 2 * band, play.h - 2 * band) / K.cells)
	local size = cell * K.cells
	local board = { x = play.x + (play.w - size) / 2, y = play.y + (play.h - size) / 2, w = size, h = size }
	local centres = {}
	for row = 1, K.cells do
		for col = 1, K.cells do
			if (row + col) % 2 == 1 then
				table.insert(centres, { row = row, col = col, x = board.x + (col - 0.5) * cell, y = board.y + (row - 0.5) * cell })
			end
		end
	end
	return { cell = cell, band = band, board = board, centres = centres, radius = K.hitRadius }
end

-- The centre a tap at (x, y) picks: the nearest one inside `radius`, or nil.
function GameLayout.pickCircle(centres: { { x: number, y: number } }, radius: number, x: number, y: number)
	local best, bestD = nil, radius * radius
	for _, c in centres do
		local d = (c.x - x) ^ 2 + (c.y - y) ^ 2
		if d <= bestD then
			best, bestD = c, d
		end
	end
	return best
end

-- Four in a Row: 7 columns of `cell` wide strips that tile the grid (each one a tap target).
function GameLayout.fourInRow(play: { x: number, y: number, w: number, h: number })
	local K = C.Four
	local band = if play.w >= C.WidePlay then K.band.tablet else K.band.phone
	local cell = math.floor(math.min((play.w - 2 * band) / K.cols, (play.h - 2 * band) / K.rows))
	local grid = { x = play.x + (play.w - cell * K.cols) / 2, y = play.y + (play.h - cell * K.rows) / 2, w = cell * K.cols, h = cell * K.rows }
	local columns = {}
	for i = 1, K.cols do
		table.insert(columns, { x = grid.x + (i - 1) * cell, y = grid.y, w = cell, h = grid.h })
	end
	return { cell = cell, band = band, grid = grid, columns = columns }
end

-- The play area (bezel) with the game art inside it, and the input catcher over a board.
local function playParts(list: { Rect }, play: Rect, gameType: string)
	local g = GAMES[gameType]
	local field
	if gameType == "Checkers" then
		local b = GameLayout.checkers(play).board
		field = put(list, "Field", "Play", b.x, b.y, b.w, b.h, "image", R.field)
	elseif gameType == "FourInRow" then
		local b = GameLayout.fourInRow(play).grid
		field = put(list, "Field", "Play", b.x, b.y, b.w, b.h, "image", R.field)
	else
		local inset = if gameType == "Mancala" then C.Gap else C.Field.inset
		field = put(list, "Field", "Play", play.x + inset, play.y + inset, play.w - 2 * inset, play.h - 2 * inset, "image", R.field)
	end
	if g.family == "board" then
		put(list, "BoardInput", "Play", field.x, field.y, field.w, field.h, "catcher", R.catcher)
	end
end

-- Layers -----------------------------------------------------------------------------------------------------

-- The marquee card (arcade) or the brass plate (boards) over the play area.
local function introLayer(list: { Rect }, play: Rect, gameType: string, parent: string?, opts: { [string]: any })
	local g = GAMES[gameType]
	local on = play
	if g.family == "board" then
		local P = C.Plate
		local plate = put(list, "Plate", parent, on.x + (on.w - P.w) / 2, on.y + (on.h - P.h) / 2, P.w, P.h, "bg", R.intro)
		put(list, "PlateName", "Plate", plate.x + P.pad, plate.y + P.pad, P.w - 2 * P.pad, P.h - 2 * P.pad, "text")
		return
	end
	local I = C.Intro
	local w = if g.family == "world" then math.min(on.w - 2 * C.World.introMargin, I.maxW) else math.min(on.w - 2 * C.Gap, I.maxW)
	local card = put(list, "Intro", parent, on.x + (on.w - w) / 2, on.y + (on.h - I.h) / 2, w, I.h, "bg", R.intro)
	local ix, iw = card.x + I.pad, w - 2 * I.pad
	local y = card.y + I.pad
	put(list, "IntroBulbs", "Intro", ix, y, iw, I.bulbs, "image")
	y += I.bulbs + I.gap
	put(list, "IntroName", "Intro", ix, y, iw, I.name, "text")
	y += I.name + I.gap
	local n = clamp(opts.pictos or PICTOS[gameType] or 1, 1, 3)
	put(list, "IntroPictos", "Intro", ix, y, iw, I.pictos, nil)
	local cw = (iw - (n - 1) * I.cellGap) / n
	for i = 1, n do
		local cx = ix + (i - 1) * (cw + I.cellGap)
		local cell = "Picto" .. i
		put(list, cell, "IntroPictos", cx, y, cw, I.pictos, nil)
		put(list, cell .. "Icon", cell, cx + (cw - I.icon) / 2, y, I.icon, I.icon, "image")
		put(list, cell .. "Caption", cell, cx, y + I.pictos - I.caption, cw, I.caption, "text")
	end
	y += I.pictos + I.gap
	put(list, "IntroDigit", "Intro", ix, y, iw, I.digit, "text")
end

local function flashLayer(list: { Rect }, play: Rect, parent: string?, opts: { [string]: any })
	local F = C.Flash
	local w = clamp(opts.flashW or F.w, 1, play.w - 2 * C.Gap)
	put(list, "Flash", parent, play.x + (play.w - w) / 2, play.y + play.h * F.at - F.h / 2, w, F.h, "text", R.flash)
end

-- Layout builders per device class ----------------------------------------------------------------------------------

local function pillWidth(opts: { [string]: any }, fallback: number, maxW: number): number
	return math.min(opts.pillW or fallback, maxW)
end

-- The Leave button's size for a stage drawn at `scale` (the stage's UIScale, 1 when unknown): grown from `baseW` x C.Leave.h until both
-- sides are Config.UIKit.MinTap px on the glass (GameLayout.tapRect's rule). The callers keep its top and right edges where the unscaled
-- button had them (it grows down and to the left), so the margins and the rail or bar it sits in keep their room.
local function leaveSize(baseW: number, scale: number?): (number, number)
	local grown = GameLayout.tapRect({ x = 0, y = 0, w = baseW, h = C.Leave.h }, scale)
	return grown.w, grown.h
end
GameLayout.leaveSize = leaveSize

-- Phone landscape: a left rail, the play area, a right rail; margins 8; Leave at the top of the right rail.
local function shortLayout(list: { Rect }, gameType: string, safe: Safe, opts: { [string]: any }, you: number): Rect
	local g = GAMES[gameType]
	local S = g.short
	local m, gap = C.Margin.short, C.Gap
	local top, railH = C.Rail.top, safe.h - 2 * C.Margin.short
	local lx = m
	local rx = safe.w - m - S.right
	local px = lx + S.left + gap
	local py = top + (railH - S.h) / 2
	put(list, "LeftRail", "GamePanel", lx, top, S.left, railH, nil)
	put(list, "RightRail", "GamePanel", rx, top, S.right, railH, nil)
	local play = put(list, "Play", "GamePanel", px, py, S.w, S.h, "bg")
	playParts(list, play, gameType)
	local leaveW, leaveH = leaveSize(C.Leave.w, opts.scale)
	local leave = put(list, "Leave", "RightRail", safe.w - m - leaveW, top, leaveW, leaveH, "button")
	local bottom = top + railH
	local fam = g.family
	if fam == "board" then
		local cardH = if g.vertical then C.RailY.mancalaH else C.RailY.turnH
		local variant = if g.vertical then "turnV" else "turn"
		local c1 = put(list, "Card1", "LeftRail", lx, top, S.left, cardH, "bg")
		local c2 = put(list, "Card2", "LeftRail", lx, bottom - cardH, S.left, cardH, "bg")
		cardParts(list, c1, variant, "short", you == 1)
		cardParts(list, c2, variant, "short", you == 2)
		put(list, "Hint", "RightRail", rx, g.hintShort.y, S.right, g.hintShort.h, "text")
		-- the tournament chip's slot: the right rail's free stretch just under Leave's real rectangle (Leave grows on a scaled-down stage)
		local chipW = math.min(C.Chip.w, S.right)
		put(list, "TournamentChipSlot", "RightRail", safe.w - m - chipW, leave.y + leave.h + gap, chipW, C.Chip.h)
		if g.done and opts.context ~= false then
			put(
				list,
				"Done",
				"RightRail",
				safe.w - m - C.Action.doneW,
				bottom - C.Action.doneH,
				C.Action.doneW,
				C.Action.doneH,
				"button",
				nil,
				{ role = "Context" }
			)
		end
	elseif fam == "duel" then
		local cardY = top + C.RailY.duelCardY
		local touchY = cardY + C.RailY.duelCardH + gap
		local pw = pillWidth(opts, C.Pill.smallW, S.left)
		put(list, g.pill, "LeftRail", lx, top, pw, C.Pill.h, "bg")
		local c1 = put(list, "Card1", "LeftRail", lx, cardY, S.left, C.RailY.duelCardH, "bg")
		local c2 = put(list, "Card2", "RightRail", rx, cardY, S.right, C.RailY.duelCardH, "bg")
		cardParts(list, c1, "liveV", "short", you == 1)
		cardParts(list, c2, "liveV", "short", you == 2)
		put(list, "TouchA1", "LeftRail", lx, touchY, S.left, bottom - touchY, "input", nil, { live = you == 1 })
		put(list, "TouchA2", "RightRail", rx, touchY, S.right, bottom - touchY, "input", nil, { live = you == 2 })
	elseif fam == "solo" then
		local cardH = if g.horizontal then C.RailY.soloHH else C.RailY.soloVH
		local card = put(list, "Card", "LeftRail", lx, top, S.left, cardH, "bg")
		cardParts(list, card, if g.horizontal then "soloH" else "soloV", "short", true)
		local pw = pillWidth(opts, C.Pill.w, S.left)
		local y = top + cardH + gap
		for _, pill in g.pills do
			put(list, pill, "LeftRail", lx, y, pw, C.Pill.h, "bg")
			y += C.Pill.h + gap
		end
		if g.deck then
			-- Run and Escape: Blast (left rail) and Jump (right rail) take the rest of each rail, under the thumbs.
			put(list, "Blast", "LeftRail", lx, y, S.left, bottom - y, "button")
			put(list, "Jump", "RightRail", rx, y, S.right, bottom - y, "button")
		end
	elseif fam == "race" then
		local n = clamp(opts.players or 4, 1, 4)
		local chipH = C.Card.chipL.h
		for i = 1, n do
			local chip = put(list, "Chip" .. i, "LeftRail", lx, top + (i - 1) * (chipH + gap), S.left, chipH, "bg")
			chipParts(list, chip, "short")
		end
		local padY = top + 4 * (chipH + gap)
		put(list, "SteerL", "LeftRail", lx, padY, S.left, bottom - padY, "button")
		put(list, "SteerR", "RightRail", rx, padY, S.right, bottom - padY, "button")
		local pw = pillWidth(opts, C.Pill.w, S.right)
		put(list, "SpeedPill", "RightRail", rx, top + C.RailY.duelCardY, pw, C.Pill.h, "bg")
		put(list, "ModePill", "RightRail", rx, top + C.RailY.duelCardY + C.Pill.h + gap, math.min(C.Pill.modeW, S.right), C.Pill.h, "bg")
	end
	return leave
end

-- Phone portrait: a column, 8 px between items. Games with a deck sit at the bottom (under the thumbs), the rest are
-- centred. Each item is {name, height, build(y)}.
local function narrowLayout(list: { Rect }, gameType: string, safe: Safe, opts: { [string]: any }, you: number): Rect
	local g = GAMES[gameType]
	local m, gap = C.Margin.narrow, C.Gap
	local cw = safe.w - 2 * m
	local S = g.narrow
	local leaveW, leaveH = leaveSize(C.Leave.wNarrow, opts.scale)
	-- the bar is as tall as Leave needs (a stage scaled to 0.75 grows Leave to 59 px, which does not fit the 52 px bar)
	local barH = math.max(C.Bar.h, leaveH + C.BarLeaveInset)
	local fam = g.family
	local hasDeck = g.deck or fam == "duel"
	local items = {}
	local leave
	local function item(h: number, build: (number) -> ())
		table.insert(items, { h = h, build = build })
	end
	-- the bar: marquee (and a level pill on Brick Buddies) and Leave
	item(barH, function(y)
		put(list, "Bar", "GamePanel", m, y, cw, barH, nil)
		local marqueeW = cw - gap - leaveW
		if gameType == "BrickBuddies" then
			local pw = pillWidth(opts, C.Pill.smallW, marqueeW)
			marqueeW -= gap + pw
			put(list, "Marquee", "Bar", m, y, marqueeW, barH, "bg")
			put(list, "LevelPill", "Bar", m + marqueeW + gap, y + (barH - C.Pill.h) / 2, pw, C.Pill.h, "bg")
		else
			put(list, "Marquee", "Bar", m, y, marqueeW, barH, "bg")
		end
		leave = put(list, "Leave", "Bar", m + cw - leaveW, y + C.BarLeaveInset, leaveW, leaveH, "button")
	end)
	if fam == "board" then
		item(C.Card.turnH, function(y)
			local c = put(list, "Card1", "GamePanel", m, y, cw, C.Card.turnH, "bg")
			cardParts(list, c, "turn", "narrow", you == 1)
		end)
	elseif fam == "duel" then
		item(C.Card.turnH, function(y)
			put(list, "People", "GamePanel", m, y, cw, C.Card.turnH, nil)
			local w = (cw - gap) / 2
			local c1 = put(list, "Card1", "People", m, y, w, C.Card.turnH, "bg")
			local c2 = put(list, "Card2", "People", m + w + gap, y, w, C.Card.turnH, "bg")
			cardParts(list, c1, "liveH", "narrow", you == 1)
			cardParts(list, c2, "liveH", "narrow", you == 2)
		end)
	elseif fam == "solo" then
		item(C.Card.turnH, function(y)
			local c = put(list, "Card", "GamePanel", m, y, cw, C.Card.turnH, "bg")
			cardParts(list, c, "soloP", "narrow", true, g.pills, opts.pillW and math.min(opts.pillW, C.Pill.soloNarrowW) or nil)
		end)
	elseif fam == "race" then
		item(C.Card.turnH, function(y)
			put(list, "People", "GamePanel", m, y, cw, C.Card.turnH, nil)
			for i = 1, clamp(opts.players or 4, 1, 4) do
				local c = put(list, "Chip" .. i, "People", m + (i - 1) * (C.Card.chipN.w + gap), y, C.Card.chipN.w, C.Card.chipN.h, "bg")
				chipParts(list, c, "narrow")
			end
		end)
	end
	item(S.h, function(y)
		local play = put(list, "Play", "GamePanel", m + (cw - S.w) / 2, y, S.w, S.h, "bg")
		playParts(list, play, gameType)
	end)
	if fam == "board" then
		item(C.Card.turnH, function(y)
			local c = put(list, "Card2", "GamePanel", m, y, cw, C.Card.turnH, "bg")
			cardParts(list, c, "turn", "narrow", you == 2)
		end)
		item(C.Action.h, function(y)
			put(list, "Action", "GamePanel", m, y, cw, C.Action.h, nil)
			if g.done and opts.context ~= false then
				put(list, "Hint", "Action", m, y, cw - gap - C.Action.doneW, C.Action.h, "text")
				put(list, "Done", "Action", m + cw - C.Action.doneW, y, C.Action.doneW, C.Action.doneH, "button", nil, { role = "Context" })
			else
				put(list, "Hint", "Action", m, y, cw, C.Action.h, "text")
			end
		end)
		-- the tournament chip's slot: a row of its own under the hint, the chip at its right
		item(C.Chip.h, function(y)
			put(list, "ChipRow", "GamePanel", m, y, cw, C.Chip.h, nil)
			local chipW = math.min(C.Chip.w, cw)
			put(list, "TournamentChipSlot", "ChipRow", m + cw - chipW, y, chipW, C.Chip.h)
		end)
	elseif fam == "race" then
		item(C.Strip.h, function(y)
			put(list, "Strip", "GamePanel", m, y, cw, C.Strip.h, nil)
			put(list, "SpeedPill", "Strip", m, y, pillWidth(opts, C.Pill.w, C.Strip.modeX - gap), C.Strip.h, "bg")
			put(list, "ModePill", "Strip", m + C.Strip.modeX, y, C.Pill.modeW, C.Strip.h, "bg")
		end)
	end
	if hasDeck then
		item(C.Deck.narrow, function(y)
			put(list, "Deck", "GamePanel", m, y, cw, C.Deck.narrow, nil)
			if fam == "duel" then
				put(list, "TouchA", "Deck", m, y, cw, C.Deck.narrow, "input", nil, { live = true })
			elseif fam == "solo" then
				local w = C.Deck.runNarrowW
				put(list, "Blast", "Deck", m, y, w, C.Deck.narrow, "button")
				put(list, "Jump", "Deck", m + cw - w, y, w, C.Deck.narrow, "button")
			else
				local w = (cw - gap) / 2
				put(list, "SteerL", "Deck", m, y, w, C.Deck.narrow, "button")
				put(list, "SteerR", "Deck", m + w + gap, y, w, C.Deck.narrow, "button")
			end
		end)
	end
	local total = (#items - 1) * gap
	for _, it in items do
		total += it.h
	end
	local y = if hasDeck then safe.h - m - total else (safe.h - total) / 2
	for _, it in items do
		it.build(y)
		y += it.h + gap
	end
	return leave
end

-- Tablet and desktop: one cabinet panel, a header (cards, marquee, Leave), the play box and a footer or deck.
local function wideLayout(list: { Rect }, gameType: string, safe: Safe, opts: { [string]: any }, you: number): Rect
	local g = GAMES[gameType]
	local gap = C.Gap
	local P = C.Panel
	local pw = math.min(P.w, safe.w - 2 * C.Margin.wide)
	local ph = math.min(P.h, safe.h - 2 * C.Margin.wide)
	local panel = put(list, "GamePanel", nil, (safe.w - pw) / 2, (safe.h - ph) / 2, pw, ph, "bg")
	local cx, cy, cw = panel.x + P.pad, panel.y + P.pad, pw - 2 * P.pad
	local H = C.Header.h
	local fam = g.family
	put(list, "Header", "GamePanel", cx, cy, cw, H, nil)
	local leaveW, leaveH = leaveSize(C.Leave.w, opts.scale)
	leaveH = math.min(leaveH, H) -- the header holds it down to a stage scale of about 0.6
	local leave = put(list, "Leave", "Header", cx + cw - leaveW, cy + (H - leaveH) / 2, leaveW, leaveH, "button")
	local cardW, marqueeW = C.Header.card, C.Header.marquee
	if fam == "board" or fam == "duel" then
		local c1 = put(list, "Card1", "Header", cx, cy, cardW, H, "bg")
		put(list, "Marquee", "Header", cx + cardW + gap, cy, marqueeW, H, "bg")
		local c2 = put(list, "Card2", "Header", cx + cardW + gap + marqueeW + gap, cy, cardW, H, "bg")
		local variant = if fam == "board" then "turn" else "liveH"
		cardParts(list, c1, variant, "wide", you == 1)
		cardParts(list, c2, variant, "wide", you == 2)
	elseif fam == "solo" then
		local c = put(list, "Card", "Header", cx, cy, cardW, H, "bg")
		cardParts(list, c, "soloH", "wide", true)
		local ppw = pillWidth(opts, C.Pill.w, C.Pill.w)
		local pillsW = #g.pills * ppw + (#g.pills - 1) * gap
		local pillsX = cx + cw - leaveW - gap - pillsW
		local mx = cx + cardW + gap
		put(list, "Marquee", "Header", mx, cy, pillsX - gap - mx, H, "bg")
		put(list, "Pills", "Header", pillsX, cy, pillsW, H, nil)
		for i, pill in g.pills do
			put(list, pill, "Pills", pillsX + (i - 1) * (ppw + gap), cy + (H - C.Pill.h) / 2, ppw, C.Pill.h, "bg")
		end
	else
		local rm = C.Header.racerMarquee
		put(list, "Marquee", "Header", cx, cy, rm, H, "bg")
		local chipW = C.Card.chipW.w
		put(list, "People", "Header", cx + rm + gap, cy, 4 * chipW + 3 * gap, H, nil)
		for i = 1, clamp(opts.players or 4, 1, 4) do
			local c = put(list, "Chip" .. i, "People", cx + rm + gap + (i - 1) * (chipW + gap), cy, chipW, H, "bg")
			chipParts(list, c, "wide")
		end
	end
	-- the play box, and what sits under it
	local boxY = cy + H + gap
	local boxH = if g.deck then C.Box.deck else C.Box.wide
	local S = g.wide
	local playW, playH = math.min(S.w, cw), math.min(S.h, boxH)
	local play = put(list, "Play", "GamePanel", cx + (cw - playW) / 2, boxY + (boxH - playH) / 2, playW, playH, "bg")
	playParts(list, play, gameType)
	local underY = boxY + boxH + gap
	if fam == "board" then
		put(list, "Footer", "GamePanel", cx, underY, cw, C.Footer.h, nil)
		put(list, "Hint", "Footer", cx, underY, C.Footer.hintW, C.Footer.h, "text")
		-- the tournament chip's slot: the footer's free right corner
		put(list, "TournamentChipSlot", "Footer", cx + cw - C.Chip.w, underY + (C.Footer.h - C.Chip.h) / 2, C.Chip.w, C.Chip.h)
		if g.done and opts.context ~= false then
			local dx = cx + C.Footer.hintW + C.Footer.doneOffset
			put(list, "Done", "Footer", dx, underY + (C.Footer.h - C.Action.doneH) / 2, C.Action.doneW, C.Action.doneH, "button", nil, { role = "Context" })
		end
	elseif g.deck then
		local D = C.Deck.wide
		put(list, "Deck", "GamePanel", cx, underY, cw, D, nil)
		if fam == "solo" then
			local bw = C.Deck.runWideW
			put(list, "Blast", "Deck", cx, underY, bw, D, "button")
			put(list, "Jump", "Deck", cx + cw - bw, underY, bw, D, "button")
		else
			local padW = C.Deck.steerWideW
			put(list, "SteerL", "Deck", cx, underY, padW, D, "button")
			put(list, "SteerR", "Deck", cx + cw - padW, underY, padW, D, "button")
			put(list, "SpeedPill", "Deck", cx + padW + C.Deck.stripOffset, underY + (D - C.Pill.h) / 2, C.Pill.wideSpeedW, C.Pill.h, "bg")
			put(
				list,
				"ModePill",
				"Deck",
				cx + padW + C.Deck.stripOffset + C.Pill.wideSpeedW + C.Deck.stripGap,
				underY + (D - C.Pill.h) / 2,
				C.Pill.wideModeW,
				C.Pill.h,
				"bg"
			)
		end
	end
	return leave
end

-- Snack Drop draws no frame: score, timer, Leave and the stick sit over the 3D view.
local function worldLayout(list: { Rect }, safe: Safe, mode: string, opts: { [string]: any }): Rect
	local W = C.World[mode]
	local m = C.Margin[mode]
	put(list, "Play", nil, 0, 0, safe.w, safe.h, nil)
	put(list, "Score", nil, W.score[1], W.score[2], W.score[3], W.score[4], "bg")
	put(list, "Timer", nil, W.timer[1], W.timer[2], W.timer[3], W.timer[4], "bg")
	local leaveW, leaveH = leaveSize(if mode == "narrow" then C.Leave.wNarrow else C.Leave.w, opts.scale)
	local leave = put(list, "Leave", nil, safe.w - m - leaveW, m, leaveW, leaveH, "button")
	put(list, "Stick", nil, W.stick[1], W.stick[2], W.stick[3], W.stick[4], "image", nil, { live = true })
	return leave
end

-- The waiting panel: a cabinet panel low on the screen, over the 3D view, before a match starts. opts: seats (1 to 4), scale (the
-- stage's UIScale, default 1: Leave grows until it is MinTap px on the glass).
function GameLayout.waiting(safe: Safe, optsIn: { [string]: any }?)
	local opts = optsIn or {}
	local mode = GameLayout.mode(safe)
	local K = C.Waiting
	local S = K[mode]
	local list: { Rect } = {}
	local m = C.Margin[mode]
	local px = (safe.w - S.w) / 2
	if mode == "narrow" then
		px = m
	end
	local py = safe.h - m - S.h
	put(list, "Panel", nil, px, py, S.w, S.h, "bg")
	put(list, "Bulbs", "Panel", px + K.pad, py + K.bulbInset, S.w - 2 * K.pad, K.bulbH, "image", R.bulbs)
	local cx, cy, cw = px + K.pad, py + K.pad, S.w - 2 * K.pad
	put(list, "GameDisc", "Panel", cx, cy + (K.row - S.disc) / 2, S.disc, S.disc, "image")
	local ix = cx + S.disc + C.Gap
	local iw = cw - S.disc - C.Gap - C.Gap - K.leaveW
	put(list, "Info", "Panel", ix, cy, iw, K.row, nil)
	put(list, "Name", "Info", ix, cy, iw, K.infoName, "text")
	put(list, "Status", "Info", ix, cy + K.infoName, iw, K.infoStatus, "text")
	-- Leave is grown for a scaled-down stage (a tablet held upright: 0.75) so it is MinTap px on the glass; it grows down and to the left, so
	-- its top and right edges stay on the row (the bulbs above it and the panel's padding at the right keep their room).
	local tap = GameLayout.tapRect({ x = cx + cw - K.leaveW, y = cy, w = K.leaveW, h = C.Leave.h }, opts.scale)
	local leave = put(list, "Leave", "Panel", cx + cw - tap.w, cy, tap.w, tap.h, "button")
	local sy = cy + K.row + C.Gap
	put(list, "SeatRow", "Panel", cx, sy, cw, S.seat, nil)
	for i = 1, clamp(opts.seats or 2, 1, 4) do
		put(list, "Seat" .. i, "SeatRow", cx + (i - 1) * (S.seat + K.seatGap), sy, S.seat, S.seat, "image")
	end
	local by = {}
	for _, r in list do
		by[r.name] = r
	end
	return { mode = mode, family = nil, view = "waiting", rects = list, by = by, panel = by.Panel, leave = leave }
end

-- compute --------------------------------------------------------------------------------------------------------

-- `opts`: you (your seat, 1 or 2; boards default 2, duels 1), players (racers, 1 to 4), context (Checkers' Done slot;
-- default shown), pictos (intro cells, 1 to 3), pillW (the pills' width), flashW (the flash word's width), scale (the stage's UIScale,
-- default 1: Leave grows until it is MinTap px on the glass and what sits under or beside it follows its real rectangle).
-- Returns { mode, family, view, rects, by (name to rect), play, leave, panel }.
function GameLayout.compute(safe: Safe, gameType: string, viewIn: string?, optsIn: { [string]: any }?)
	local opts = optsIn or {}
	local view = viewIn or "play"
	local g = GAMES[gameType]
	assert(g, "GameLayout: unknown game " .. tostring(gameType))
	if view == "waiting" then
		local w = GameLayout.waiting(safe, opts)
		w.family = g.family
		return w
	end
	local mode = GameLayout.mode(safe)
	local you = opts.you or (if g.family == "board" then 2 else 1)
	local list: { Rect } = {}
	local leave
	if g.family == "world" then
		leave = worldLayout(list, safe, mode, opts)
	else
		if mode ~= "wide" then
			put(list, "GamePanel", nil, 0, 0, safe.w, safe.h, "bg")
		end
		if mode == "short" then
			leave = shortLayout(list, gameType, safe, opts, you)
		elseif mode == "narrow" then
			leave = narrowLayout(list, gameType, safe, opts, you)
		else
			leave = wideLayout(list, gameType, safe, opts, you)
		end
	end
	local by = {}
	for _, r in list do
		by[r.name] = r
	end
	local play = by.Play
	local layerParent = if g.family == "world" then nil else "GamePanel"
	if view == "intro" then
		introLayer(list, play, gameType, layerParent, opts)
	elseif view == "flash" then
		flashLayer(list, play, layerParent, opts)
	elseif view == "confirm" then
		put(list, "DrainBar", "Leave", leave.x, leave.y + leave.h - C.Drain.h, leave.w, C.Drain.h, "image", R.drain)
	end
	for _, r in list do
		by[r.name] = r
	end
	return {
		mode = mode,
		family = g.family,
		view = view,
		rects = list,
		by = by,
		play = play,
		leave = by.Leave,
		panel = by.GamePanel,
		chip = by.TournamentChipSlot,
	}
end

-- Results ---------------------------------------------------------------------------------------------------------

local function commas(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- The ticket stub's value width at `size` (the stub is drawn at 48 px and steps down).
local function valueWidth(text: string, size: number): number
	local G = C.Results.glyph
	local w = 0
	for ch in text:gmatch(".") do
		if ch == "," then
			w += G.comma
		elseif ch == "+" then
			w += G.plus
		else
			w += G.digit
		end
	end
	return w * size / C.Results.stubBig
end

-- The Results card for any gain. `opts`: gain (tickets, default 0), noteLines (0 to 2), best (a best-score line),
-- replay (Again and Leave instead of Done), detailLines (1 or 2; default the worst the brief sized the card for), header (the window
-- family's title row, 44 px, in place of the game line: the lime tab with the game's name and the red X; client/Results), scale (the
-- stage's UIScale, default 1: the stage is scaled to fit the screen, so on a screen that scales it down the red X and the buttons grow in
-- design px until they are still TapMin on the glass; the card grows with them; verifier V4, R-0037). grown (internal): extra card height
-- in design px, set when the lines did not fit and the screen has room. fit (R-0061; docs/ui/gate-panel-fixes.md): the card
-- is as high as its content and centred up and down, the hero row (stub and meter) is centred across, and MeterCount is the
-- meter's tag under the ring.
-- Returns { mode, card, content, rects, by, stub = {w, size, text}, spacer, fits, hud, tap (the least design px a tap target has) }.
function GameLayout.results(safe: Safe, optsIn: { [string]: any }?)
	local opts = optsIn or {}
	local K = C.Results
	local mode = GameLayout.mode(safe)
	local base = K.card[mode]
	local tap = math.ceil(C.TapMin / clamp(opts.scale or 1, 0.1, 4))
	local headerH = if opts.header then math.max(K.header, tap) else K.header
	local buttonH = math.max(K.buttonH, tap)
	-- The buttons, in order, packed into rows: as many as fit the content width, then a new row (R-0082: Invite is last).
	local items: { { name: string, w: number, role: string } } = {}
	if opts.together then
		table.insert(items, { name = "Play", w = K.playW, role = "primary" })
		table.insert(items, { name = "Leave", w = K.leaveTwoW, role = "secondary" })
	elseif opts.replay then
		table.insert(items, { name = "Again", w = K.againW, role = "primary" })
		table.insert(items, { name = "Leave", w = K.leaveW, role = "secondary" })
	else
		table.insert(items, { name = "Done", w = K.doneW, role = "primary" })
	end
	if opts.invite then
		table.insert(items, { name = "Invite", w = K.inviteW, role = "secondary" })
	end
	local rowsOfButtons: { { any } } = { {} }
	local rowW = 0
	for _, item in items do
		local row = rowsOfButtons[#rowsOfButtons]
		local wide = if #row == 0 then item.w else rowW + K.buttonGap + item.w
		if #row > 0 and wide > base.w - 2 * K.pad then
			table.insert(rowsOfButtons, { item })
			rowW = item.w
		else
			table.insert(row, item)
			rowW = wide
		end
	end
	local extraRows = (#rowsOfButtons - 1) * (buttonH + K.rowGap)
	-- the red X and the buttons grow to `tap`; the card is as much taller as they are
	local size = {
		w = base.w,
		h = base.h + (if opts.header then headerH - K.header else 0) + (buttonH - K.buttonH) + extraRows + (opts.grown or 0),
	}
	local m = C.Margin[mode]
	local detailLines = clamp(opts.detailLines or K.detailLines[mode], 1, 2)
	local noteLines = clamp(opts.noteLines or 0, 0, 2)
	if opts.fit then
		local top = if opts.header then headerH else K.game
		local content = K.pad * 2 + top + K.gap + K.title + K.gap + detailLines * K.detailLine + C.Gap + K.hero + K.heroGap
		content += (if opts.best then K.best else 0) + noteLines * K.noteLine + K.fitSpacer + buttonH + extraRows
		size.h = math.min(content, safe.h - 2 * m)
		-- A low or scaled phone: before a line is dropped, the card takes half of each margin (the least spacer stays).
		-- It stays centred, so m / 4 or more is clear above and below it.
		local least = content - K.fitSpacer + K.spacerMin
		if least > size.h then
			size.h = math.min(least, safe.h - m / 2)
		end
	end
	-- the card sits at the right on a phone held sideways (the HUD counter keeps the left), centred otherwise
	local x = if mode == "short" then safe.w - m - size.w else (safe.w - size.w) / 2
	local y = if mode == "short" and not opts.fit then m else (safe.h - size.h) / 2
	local list: { Rect } = {}
	local card = put(list, "ResultsCard", nil, x, y, size.w, size.h, "bg")
	put(list, "ResultsBulbs", "ResultsCard", x + K.pad, y + K.bulbInset, size.w - 2 * K.pad, K.bulbH, "image", R.bulbs)
	local cx, cy, cw, ch = x + K.pad, y + K.pad, size.w - 2 * K.pad, size.h - 2 * K.pad
	local cursor = cy
	if opts.header then
		put(list, "Header", "ResultsCard", cx, cursor, cw, headerH, nil)
		cursor += headerH + K.gap
	else
		put(list, "Game", "ResultsCard", cx, cursor, cw, K.game, "text")
		cursor += K.game + K.gap
	end
	put(list, "Title", "ResultsCard", cx, cursor, cw, K.title, "text")
	cursor += K.title + K.gap
	put(list, "Detail", "ResultsCard", cx, cursor, cw, detailLines * K.detailLine, "text")
	cursor += detailLines * K.detailLine + C.Gap
	-- the hero row: stub, meter and its count
	local text = "+" .. commas(opts.gain or 0)
	-- the content less what stands beside the stub: the meter's tag column (`fit`), or the meter and its count
	local beside = if opts.fit then K.stubGap + K.tagW else K.stubGap + K.meter + K.meterGap + K.meterCount
	local maxW = cw - beside
	local stubSize = K.stubBig
	local stubW = clamp(valueWidth(text, stubSize) + K.stubExtra, K.stubMin, maxW)
	if valueWidth(text, stubSize) + K.stubExtra > maxW then
		stubSize = K.stubSmall
		stubW = clamp(valueWidth(text, stubSize) + K.stubExtra, K.stubMin, maxW)
	end
	put(list, "Hero", "ResultsCard", cx, cursor, cw, K.hero, nil)
	local stubX = if opts.fit then x + (size.w - (stubW + beside)) / 2 else cx
	put(list, "Stub", "Hero", stubX, cursor, stubW, K.hero, "image", R.stub, { scope = "inside" })
	local mx = stubX + stubW + K.stubGap
	if opts.fit then
		put(list, "Meter", "Hero", mx + K.ringInset, cursor, K.meter, K.ringH, "image", R.meter, { scope = "inside" })
		put(list, "MeterCount", "Hero", mx, cursor + K.hero - K.tagH, K.tagW, K.tagH, "text", R.meterTag, { scope = "inside" })
	else
		put(list, "Meter", "Hero", mx, cursor + (K.hero - K.meter) / 2, K.meter, K.meter, "image", R.meter, { scope = "inside" })
		put(list, "MeterCount", "Hero", mx + K.meter + K.meterGap, cursor + (K.hero - K.meterCountH) / 2, K.meterCount, K.meterCountH, "text")
	end
	cursor += K.hero + K.heroGap
	if opts.best then
		put(list, "Best", "ResultsCard", cx, cursor, cw, K.best, "text")
		cursor += K.best
	end
	if noteLines > 0 then
		put(list, "Note", "ResultsCard", cx, cursor, cw, noteLines * K.noteLine, "text")
		cursor += noteLines * K.noteLine
	end
	local buttonsY = cy + ch - buttonH - extraRows
	local spacer = buttonsY - cursor
	-- Not enough room for the lines (a note and the Mastery line with the best line): the card grows by the shortfall, as far as the
	-- screen allows, so both lines keep their 16 px text instead of one being dropped (card 3252cc). The phone held sideways has no room.
	if spacer < K.spacerMin and not opts.grown and not opts.fit then -- a fitted card is already as high as it can be
		local need = K.spacerMin - spacer
		if size.h + need <= safe.h - 2 * m then
			local again = table.clone(opts)
			again.grown = need
			return GameLayout.results(safe, again)
		end
	end
	put(list, "Spacer", "ResultsCard", cx, cursor, cw, math.max(spacer, 0), nil)
	put(list, "Buttons", "ResultsCard", cx, buttonsY, cw, buttonH + extraRows, nil)
	-- every row is centred as a group on the card
	for r, row in rowsOfButtons do
		local total = -K.buttonGap
		for _, item in row do
			total += K.buttonGap + item.w
		end
		local bx = cx + (cw - total) / 2
		local rowY = buttonsY + (r - 1) * (buttonH + K.rowGap)
		for _, item in row do
			put(list, item.name, "Buttons", bx, rowY, item.w, buttonH, "button", nil, { role = item.role })
			bx += item.w + K.buttonGap
		end
	end
	local by = {}
	for _, r in list do
		by[r.name] = r
	end
	return {
		mode = mode,
		card = card,
		content = { x = cx, y = cy, w = cw, h = ch },
		rects = list,
		by = by,
		stub = { w = stubW, size = stubSize, text = text },
		spacer = spacer,
		fits = spacer >= K.spacerMin,
		buttonRows = #rowsOfButtons,
		hud = K.hud,
		tap = tap,
	}
end

-- Rect by name from a compute or results result.
function GameLayout.find(result, name: string): Rect?
	return result.by[name]
end

return GameLayout
