--!nonstrict
-- The pure geometry of the retro arcade screens (card arcade-hud-juice, requirement R-0033; docs/ui/arcade-hud-juice.md sections 1
-- to 4, built from the approved mockup v9 and the judge's round-4 defects). For one game and one safe area it gives every rectangle
-- in pixels from the safe area's top-left: the station FRAME (cabinet, hoop machine, racing rig, air hockey table), the SCREEN inside
-- it (about 90 percent of the view), the FIELD the game draws into, the thin STRIPS (frame tabs) with their stat slots, the Leave
-- keycap, the pad keycaps, and the intro card. Nothing here touches the engine, so Lune tests it (tests/specs/arcadelayout.spec).
--
-- Grid: one art pixel (AP) is 3 px and every position and size inside the screen is a multiple of it. Four devices are designed:
-- phone held sideways (750 x 323 safe), phone upright (401 x 720), tablet (1375 x 974) and tablet upright (1032 x 1317). The safe
-- area is the viewport less Roblox's 58 px top bar. A screen taller or wider than a design (`designFor`) gets a design of its own
-- size, never the landscape image scaled (card arcade-polish-fieldsize, finding F3): the field grows to the largest size of the
-- same shape that fits (a whole number of cells for Snake), and the room it leaves above and below is a MARQUEE (the station's
-- sign) and a DECK (its controls), drawn by shared/ArcadeScenery, never empty floor.
--
-- Decisions the build fixes against the mockup (docs/reviews/arcade-retro-judge-4.md):
--   * Leave X (a 42 px keycap in its own 48 x 48 corner tab, hit area 45 x 45; R-0041) never sits on the play surface.
--   * No stat is an icon alone (R-0041, UI-38): a stat in a full bar carries its word (SCORE, TIME, COMBO...); where a tab cannot widen
--     (the field is 9 px from it) the word is a DECAL on the stage above the tab, and Snake and Brick Buddies on the phone held sideways
--     show their stats as PLAQUES in the side columns. Pads name themselves (BLAST, JUMP, LEFT, RIGHT, MOVE).
--   * The phone upright's marquee and deck carry controls and how-to content (UI-37): the title plate, how-to cells, big thumb keys, the
--     wide POWER meter, the scoreboards; `purpose` is their share of the two bands.
--   * Bagel Tennis scores are bottom tabs; the top-right tab holds the X alone.
--   * Snack Drop stays FULL-BLEED (the field is the whole screen); its move pad sits at the left edge, over the field's edge, with
--     the top bar over the field's top 39 px (`safeTop` tells the game where its play starts).
--   * Portrait uses the same 9-slice frame images as landscape, drawn wider than the safe area so only 2 AP of the side body show
--     (`frame` is the image's rectangle; the shell clips it).

local Config = require(game.ReplicatedStorage.Shared.Config)
local GameLayout = require(game.ReplicatedStorage.Shared.GameLayout)

local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local BrickHud = require(game.ReplicatedStorage.Shared.BrickHud)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)

local ArcadeLayout = {}

local AP = Config.ArcadeHud.AP
local BAR = Config.ArcadeHud.Bar
local KEY = Config.ArcadeHud.LeaveKey -- the drawn Leave keycap, 42 px
local KEYTAB = Config.ArcadeHud.LeaveTab -- its corner tab, 48 x 48
local CHIP_H = Config.ArcadeHud.ChipH
local WORD_W, WORD_GAP = Config.ArcadeHud.WordW, Config.ArcadeHud.WordGap
local BAND = Config.ArcadeHud.Band
local KEYHIT = Config.ArcadeHud.KeyHit
local GAP = Config.ArcadeHud.Gap
local INSET = Config.ArcadeHud.Inset
local TEXTY = Config.ArcadeHud.TextY

-- Presentation constants of the grown layouts (card arcade-polish-fieldsize).
local TALL = Config.ArcadeHud.Tall
local TOP_CLEAR = 3 + CHIP_H + Config.ArcadeHud.ChipFieldGap -- the field starts this far below the screen's top: the tournament chip fits above it
local PAD_ROW = Config.ArcadeHud.PadRow
local EDGE = Config.ArcadeHud.Edge
local BAND_MIN = Config.ArcadeHud.BandMin

-- Each game: the station frame, the stat slots of its strips, its pads, and whether its field is the whole screen.
-- A slot is { key, icon, digits }: `digits` is the most characters it ever shows (the strip is sized for it, so nothing shifts).
-- tl = top left, tc = top centre, bl = bottom left, br = bottom right. `narrow` replaces the lists on the phone upright (a strip there
-- is 387 px wide). `plaques` (by mode) moves stats out of the strips into plaques in the side columns, L and R, as keys.
-- A pad is { name, side, icon, word }; its word names it (R-0041). `band` says what the phone upright's marquee and deck carry.
local GAMES = {
	Snake = {
		frame = "cab",
		tl = { { "score", "iStar", 3 }, { "streak", "iFlame", 2 } },
		bl = { { "best", "iCrown", 3 } },
		narrow = { tl = { { "score", "iStar", 3 } }, bl = { { "streak", "iFlame", 2 } }, br = { { "best", "iCrown", 3 } } },
		plaques = { short = { L = { "score", "best" }, R = { "streak" } } },
		band = { marquee = "plate", deck = "cells" },
	},
	SnackDrop = {
		frame = "cab",
		full = true,
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		pads = { { "PadL", "L", "padMove", "move" } },
	},
	BasketToss = {
		frame = "hoop",
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		band = { marquee = "cells", deck = "meter" },
	},
	RunEscape = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		pads = { { "PadL", "L", "padBolt", "fire" }, { "PadR", "R", "padJump", "jump" } },
		band = { marquee = "cells", deck = "keys" },
	},
	FizzFloat = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		br = { { "best", "iCrown", 3 } },
		pads = { { "PadL", "L", "padMove", "steer" }, { "PadR", "R", "padJump", "shake" } },
		band = { marquee = "cells", deck = "keys" },
	},
	-- Mole Mallet (R-0073): tap a hole in the field, so no pad. The time bar is the game's own, inside the field; the strips hold the
	-- boops (SCORE), the combo (COMBO) and the best.
	MoleMallet = {
		frame = "cab",
		tl = { { "score", "iStar", 3 }, { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		narrow = { tl = { { "score", "iStar", 3 } }, bl = { { "streak", "iFlame", 2 } }, br = { { "best", "iCrown", 3 } } },
		band = { marquee = "plate", deck = "cells" },
	},
	-- Bottle Splash Team (R-0073): tap a bottle in the field, so no pad. The water bar and the wave pips are the game's own, inside the
	-- field; the strip holds the splashes (SCORE); the waves are the pips.
	BottleSplash = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		narrow = { tl = { { "score", "iStar", 3 } } },
		band = { marquee = "plate", deck = "cells" },
	},
	-- Snack Tray Tilt (R-0073): the two tilt pads (LEFT and RIGHT, or UP and DOWN) stand in the columns beside the tray, inside the field
	-- (client/Games/SnackTray); the strips hold the trays served (SCORE) and the shared lives.
	SnackTray = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		br = { { "life", "iHeart", 1 } },
		band = { marquee = "plate", deck = "cells" },
	},
	-- Tower Stack Together (R-0073): the whole field drops and the DROP pad is inside it, so no pad key. The strip holds the floors (SCORE);
	-- the gauge, the ring and the ticket pips are the game's own, inside the field.
	TowerStack = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		narrow = { tl = { { "score", "iStar", 3 } } },
		band = { marquee = "plate", deck = "cells" },
	},
	MountainRacers = {
		frame = "rig",
		tl = { { "place", "iTrophy", 1 } },
		bl = { { "progress", "track", 0 } },
		br = { { "speed", "iBolt", 3 } },
		pads = { { "PadL", "L", "padLeft", "left" }, { "PadR", "R", "padRight", "right" } },
		band = { marquee = "cells", deck = "keys" },
	},
	BrickBuddies = {
		frame = "cab",
		tl = { { "life", "iHeart", 1 }, { "streak", "iFlame", 2 } },
		-- (LEVEL and BRICKS are the game's own plaques, in the first row of each column; LIVES and COMBO are the second)
		plaques = {
			short = { L = { "level", "life" }, R = { "bricks", "streak" } },
			wide = { L = { "level", "life" }, R = { "bricks", "streak" } },
		},
	},
	SpellVolley = {
		frame = "table",
		tabs = true,
		bl = { { "mine", "iPadCyan", 1 } },
		br = { { "theirs", "iPadRed", 1 } },
		band = { marquee = "cells", deck = "scores" },
	},
}

-- The colour name (a palette name) of a plaque's lip and its icon, by stat.
local STAT_COLOR = { score = "Sun", best = "Sun", streak = "Orange", life = "Red", time = "Cyan", mine = "Cyan", theirs = "Red" }

-- The frame images: their body thickness in px on each side (the 9-slice borders of the art in art/games/retro_manifest.json), and
-- the image names. Portrait cabinets use the tall image (its base carries the coin door).
local FRAMES = {
	cab = {
		image = "frameCabinet",
		stripe = "frameCabinetStripe",
		side = 21,
		top = 6,
		bottom = 6,
		tall = { image = "frameCabinetTall", stripe = "frameCabinetTallStripe", bottom = 24 },
	},
	hoop = { image = "frameHoop", stripe = nil, side = 21, top = 6, bottom = 6, tall = { image = "frameHoop", stripe = nil, bottom = 6 } },
	rig = {
		image = "frameRig",
		stripe = "frameRigStripe",
		side = 21,
		top = 6,
		bottom = 12,
		tall = { image = "frameRig", stripe = "frameRigStripe", bottom = 12 },
	},
	table = { image = "frameTable", stripe = nil, side = 9, top = 9, bottom = 9, tall = { image = "frameTable", stripe = nil, bottom = 9 } },
}

ArcadeLayout.Games = GAMES
ArcadeLayout.C = { AP = AP, Bar = BAR, Key = KEY, KeyTab = KEYTAB, KeyHit = KEYHIT, Gap = GAP, Inset = INSET, TextY = TEXTY }

-- The designed play field per game and device, in px: the card pack's minimum (GameLayout.MinPlay) rounded down to the grid, as in the
-- mockup. Snack Drop has no minimum row (it is full-bleed) and takes the whole screen.
function ArcadeLayout.fieldSize(gameType: string, mode: string): (number?, number?)
	local row = GameLayout.MinPlay[gameType]
	if not row then
		return nil
	end
	local size = row[if mode == "tall" then "narrow" else mode] -- the upright tablet starts from the phone upright's shape and grows
	return math.floor(size[1] / AP) * AP, math.floor(size[2] / AP) * AP
end

-- The layout mode of a safe area: GameLayout's short, narrow and wide, plus "tall" (a wide screen held upright, 1032 x 1317).
function ArcadeLayout.modeOf(safe): string
	local mode = GameLayout.mode(safe)
	if mode == "wide" and safe.h > safe.w * TALL.Ratio then
		return "tall"
	end
	return mode
end

-- The design size an arcade stage is drawn for on a viewport (the game's ScreenGui) of w x h px, and the UIScale that fits it: a phone
-- held sideways keeps the one design (750 x 323, scaled to fit); every other screen gets a design as tall as the screen is (the phone
-- upright 401 wide, the tablet 1375 wide, the tablet upright 1032 wide), so a taller phone or an iPad gets a layout of its own shape.
function ArcadeLayout.designFor(w: number, h: number): ({ w: number, h: number }, number)
	local designs = Config.GameShell.Design
	local mode = GameLayout.mode({ w = w, h = h })
	if mode == "short" then
		local d = designs.short
		return { w = d.X, h = d.Y }, math.clamp(math.min(w / d.X, h / d.Y), Config.GameShell.MinScale, Config.GameShell.MaxScale)
	end
	local base
	if mode == "narrow" then
		base = designs.narrow
	elseif h > w * TALL.Ratio then
		base = { X = TALL.W, Y = TALL.H }
	else
		base = designs.wide
	end
	local scale = math.clamp(math.min(w / base.X, h / base.Y), Config.GameShell.MinScale, Config.GameShell.MaxScale)
	return { w = math.floor(w / scale), h = math.floor(h / scale) }, scale
end

-- The table or cabinet is drawn FrameMargin px inside the screen on every side, so all four borders show (card gate-game-screens,
-- R-0062; docs/ui/gate-game-screens.md). The shells lay the game out on `design` and put it on a stage this much larger, which the
-- stage's UIScale fits to the screen.
ArcadeLayout.FrameMargin = 9

function ArcadeLayout.stageFor(design: { w: number, h: number }): { w: number, h: number }
	local m = ArcadeLayout.FrameMargin
	return { w = design.w + 2 * m, h = design.h + 2 * m }
end

function ArcadeLayout.games(): { string }
	local out = {}
	for name in GAMES do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- A stat's width in px: icon (7 AP) plus `digits` characters of 6 AP, with the 1 AP margins of the art (width 6n + 10 AP), plus its
-- word (WORD_W a letter and a WORD_GAP) where it carries one.
local function statW(slot): number
	if slot[2] == "track" then
		return 35 * AP -- the course progress: car, dashed track, flag
	end
	local word = slot.word
	return (6 * slot[3] + 10) * AP + (if word then WORD_W * #word + WORD_GAP else 0)
end
ArcadeLayout.statWidth = statW

-- The word a stat carries (GameCopy.arcade.stat), or nil.
function ArcadeLayout.wordOf(key: string): string?
	return GameCopy.arcade.stat[key]
end

local function rowW(list): number
	local w = 0
	for i, slot in list do
		w += statW(slot) + (if i > 1 then GAP else 0)
	end
	return w
end

-- A copy of `list` whose slots carry their words (`inline`), or none. The TIME stat of a strip 387 px wide is the one stat that stays
-- wordless: the clock counts down beside a number, and the strip holds SCORE, the clock and the Leave tab with 9 px gaps (judge v2,
-- finding A13); everything else says its word.
local function worded(list, inline: boolean, mode: string)
	local out = {}
	for _, slot in list do
		local copy = table.clone(slot)
		local key = slot[1]
		copy.word = if inline and slot[2] ~= "track" and not (key == "time" and mode == "narrow") then GameCopy.arcade.stat[key] else nil
		table.insert(out, copy)
	end
	return out
end

local function without(list, drop)
	local out = {}
	for _, slot in list do
		if not drop[slot[1]] then
			table.insert(out, slot)
		end
	end
	return out
end

type Rect = { name: string, x: number, y: number, w: number, h: number, kind: string?, edge: string? }

-- The device rectangle (frame image, screen, safe) for a mode. Landscape and tablet draw the frame inside the safe area; portrait
-- draws it wider so only 2 AP of the body show on each side.
local function device(mode: string, safe, kind: string)
	local f = FRAMES[kind]
	local W, H = safe.w, safe.h
	if mode == "narrow" or mode == "tall" then
		local tall = f.tall
		local cw, ch = math.floor(W / AP), math.floor(H / AP)
		local ox = math.floor((W - cw * AP) / 2) + 2 * AP
		local oy = 4 * AP
		local bottom = tall.bottom
		local sw = (cw - 4) * AP
		local sh = H - oy - bottom - (H - ch * AP)
		sh = math.floor(sh / AP) * AP
		return {
			screen = { x = ox, y = oy, w = sw, h = sh },
			frame = { x = ox - f.side, y = oy - f.top, w = sw + 2 * f.side, h = sh + f.top + bottom, image = tall.image, stripe = tall.stripe },
		}
	end
	local cw, ch = math.floor(W / AP), math.floor(H / AP)
	local ox = math.floor((W - cw * AP) / 2) + f.side
	local oy = math.floor((H - ch * AP) / 2) + f.top
	local sw = cw * AP - 2 * f.side
	local sh = ch * AP - f.top - f.bottom
	return {
		screen = { x = ox, y = oy, w = sw, h = sh },
		frame = { x = ox - f.side, y = oy - f.top, w = sw + 2 * f.side, h = sh + f.top + f.bottom, image = f.image, stripe = f.stripe },
	}
end

-- Where the engine draws its touch thumbstick, in px from the safe area's top-left (LB2): bottom left, 74 px (148 on a big screen),
-- Config.ArcadeHud.Thumb. `safe` is the arcade design's safe area (the viewport less the 58 px top bar).
function ArcadeLayout.thumbstick(safe)
	local K = Config.ArcadeHud.Thumb
	local s = if math.min(safe.w, safe.h + GameLayout.C.TopBar) >= K.BigFrom then 2 else 1
	local size = K.Size * s
	return { x = K.Left * s, y = safe.h - K.Bottom * s - size, w = size, h = size }
end

-- The thumbstick and the Margin round it: the keep-out no pad may enter.
function ArcadeLayout.keepOut(safe)
	local t, m = ArcadeLayout.thumbstick(safe), Config.ArcadeHud.Thumb.Margin
	return { x = t.x - m, y = t.y - m, w = t.w + 2 * m, h = t.h + 2 * m }
end

-- Where the engine draws its touch jump button, in px from the safe area's top-left (LB5 finding 2): bottom right, 70 px (120 on a big
-- screen), Config.ArcadeHud.Jump. It is hidden while a player sits in a game, but a pad never lies in it.
function ArcadeLayout.jumpButton(safe)
	local K = Config.ArcadeHud.Jump
	local big = math.min(safe.w, safe.h + GameLayout.C.TopBar) >= Config.ArcadeHud.Thumb.BigFrom
	local size = if big then K.BigSize else K.Size
	local right = if big then K.BigRight else K.Right
	local bottom = if big then K.BigBottom else K.Bottom
	return { x = safe.w - right - size, y = safe.h - bottom - size, w = size, h = size }
end

-- The jump button and the Margin round it: the second keep-out no pad may enter.
function ArcadeLayout.jumpKeepOut(safe)
	local j, m = ArcadeLayout.jumpButton(safe), Config.ArcadeHud.Jump.Margin
	return { x = j.x - m, y = j.y - m, w = j.w + 2 * m, h = j.h + 2 * m }
end

-- The Leave key's hit area is KeyHit on the design grid, but the stage is scaled to fit (GameStage): on a screen that scales it down the
-- hit must still be MinTap px on the glass. `scale` is the stage's UIScale (1 when unknown); the hit grows in design px to cover it.
function ArcadeLayout.hitSize(scale: number?): number
	local s = math.clamp(scale or 1, 0.1, 4)
	return math.max(KEYHIT, math.ceil(Config.UIKit.MinTap / s))
end

-- The thickness in px of Snake's wall for a field of `fieldW` px: one block per PerPx of field (rounded, at least one). Games/Snake.luau draws
-- with it and `grow` sizes the field with it, so the two cannot drift apart (a cell is a whole number of art pixels).
function ArcadeLayout.snakeWall(fieldW: number): number
	local wall = Config.ArcadeHud.SnakeWall
	return wall.BlockPx * math.max(1, math.floor(fieldW / wall.PerPx + 0.5))
end

-- The field of a grown layout: the largest field of the minimum's own shape that fits `availW` x `availH` px, on the 3 px grid (the games
-- fit their art to the field, so a bigger field is the same game drawn larger); never smaller than the minimum (`minW` x `minH`).
-- Snake's grid is drawn a whole number of art pixels per cell (the largest such cell that fits), so its pixels stay square.
function ArcadeLayout.grow(gameType: string, minW: number, minH: number, availW: number, availH: number): (number, number)
	local k = math.min(availW / minW, availH / minH)
	if k <= 1 then
		return minW, minH
	end
	if gameType == "Snake" then
		-- Snake draws a wall (ArcadeLayout.snakeWall) and derives its cell from what is left
		local wallPx = Config.ArcadeHud.SnakeWall.BlockPx
		local limit = math.floor(math.min(availW, availH) / AP) * AP
		local n = Config.Snake.GridSize
		local cell = math.floor(limit / n / AP) * AP
		while cell >= AP do
			for blocks = 1, 6 do
				local field = n * cell + 2 * wallPx * blocks
				if field <= limit and field >= minW and ArcadeLayout.snakeWall(field) == wallPx * blocks then
					return field, field
				end
			end
			cell -= AP
		end
		return minW, minH
	end
	return math.floor(minW * k / AP) * AP, math.floor(minH * k / AP) * AP
end

-- Everything for one game on one safe area ({ w, h } in px). Rectangles are in px from the safe area's top-left. `scale`: the stage's
-- UIScale, so the Leave hit area stays at least MinTap px on the screen (default 1).
function ArcadeLayout.compute(gameType: string, safe, scale: number?)
	local g = GAMES[gameType]
	assert(g, "ArcadeLayout: unknown game " .. tostring(gameType))
	local mode = ArcadeLayout.modeOf(safe)
	local dev = device(mode, safe, g.frame)
	local screen = dev.screen
	local sw, sh = screen.w, screen.h
	local ox, oy = screen.x, screen.y
	local rects: { Rect } = {}
	local function add(name: string, x: number, y: number, w: number, h: number, kind: string, edge: string?)
		local r = { name = name, x = ox + x, y = oy + y, w = w, h = h, kind = kind, edge = edge }
		table.insert(rects, r)
		return r
	end

	-- the field, in screen coordinates
	local fw, fh = ArcadeLayout.fieldSize(gameType, mode)
	local pads = g.pads or {}
	local hasPad = #pads > 0
	local grown = mode ~= "short" -- the phone held sideways is the binding layout and keeps its designed fields
	local fx, fy
	local topFull, botFull
	local safeTop = 0
	if g.full then
		fw, fh, fx, fy = sw, sh, 0, 0
		topFull, botFull = true, false
		safeTop = BAR
	elseif grown then
		-- Bars clear above and below (tabs games too), the pad row under the field, the field the largest of its own shape that fits
		-- (the tournament chip's row above it: TOP_CLEAR), centred in what is left. Room beyond it is the marquee and the deck.
		local reserve = if hasPad then PAD_ROW else 0
		-- Brick Buddies' LEVEL and BRICKS plaques sit in side columns on a wide landscape screen (BrickHud.plaqueAt): the field leaves them room
		local columns = if gameType == "BrickBuddies" and mode == "wide" then BrickHud.PlaqueW + 12 else 0
		local availW = sw - 2 * math.max(EDGE, columns)
		local availH = sh - BAR - reserve - TOP_CLEAR
		fw, fh = ArcadeLayout.grow(gameType, fw, fh, availW, availH)
		fx = math.floor((sw - fw) / (2 * AP)) * AP
		fy = TOP_CLEAR + math.floor((availH - fh) / (2 * AP)) * AP
		topFull, botFull = not g.tabs, not g.tabs
	else
		fw, fh = math.min(fw, sw), math.min(fh, sh)
		fx = math.floor((sw - fw) / (2 * AP)) * AP
		local padsBeside = (sw - fw) / 2 >= 123
		local reserve = if hasPad and not padsBeside then 66 else 0
		if not g.tabs and sh - 2 * BAR - reserve - fh >= 0 then
			fy = BAR + math.floor((sh - 2 * BAR - reserve - fh) / (2 * AP)) * AP
			topFull, botFull = true, true
		elseif not g.tabs and sh - BAR - fh >= 0 then
			fy = BAR + math.floor((sh - BAR - fh) / (2 * AP)) * AP
			topFull, botFull = true, false
		else
			fy = math.max(0, math.floor((sh - fh) / (2 * AP)) * AP)
			topFull, botFull = false, false
		end
	end
	local field = add("Field", fx, fy, fw, fh, "field")

	-- The marquee (the station's sign) above the field and the deck (its controls, with the pads on it) under it: the room a grown layout
	-- leaves is drawn as station, never empty floor. Rectangles in screen coordinates like the rest; nil where the room is under BAND_MIN.
	local marquee, deck
	if grown and not g.full then
		local top0, bottom1 = BAR, sh - BAR
		if fy - top0 >= BAND_MIN then
			marquee = { x = ox, y = oy + top0, w = sw, h = fy - top0 }
		end
		if bottom1 - (fy + fh) >= BAND_MIN then
			deck = { x = ox, y = oy + fy + fh, w = sw, h = bottom1 - (fy + fh) }
		end
	end
	local upright = mode == "narrow" or mode == "tall"
	local band = if upright and not g.full then g.band else nil

	-- Which stats leave the strips for plaques in the side columns (R-0041): Snake on the phone held sideways, Brick Buddies wherever its
	-- wall has columns. All or none: a column too narrow for a plaque keeps its stats in the strips.
	local lists = { tl = g.tl or {}, tc = g.tc or {}, bl = g.bl or {}, br = g.br or {} }
	if mode == "narrow" and g.narrow then
		for k, v in g.narrow do
			lists[k] = v
		end
	end
	local defs = {}
	for _, list in { lists.tl, lists.tc, lists.bl, lists.br } do
		for _, slot in list do
			defs[slot[1]] = slot
		end
	end
	local plaqueRects = {}
	local plaqueSpec = g.plaques and g.plaques[mode]
	if plaqueSpec then
		local drop = {}
		local fits = true
		for side, keys in plaqueSpec do
			for row, key in keys do
				local at = BrickHud.columnPlaque(side, row, #keys, screen, field)
				if at then
					if defs[key] then
						table.insert(plaqueRects, { key = key, at = at, side = side })
						drop[key] = true
					end
				else
					fits = false
				end
			end
		end
		if fits then
			for k, list in lists do
				lists[k] = without(list, drop)
			end
		else
			plaqueRects = {}
		end
	end
	-- Bagel Tennis on a screen with a deck: the scores are two big plaques in the deck, the corner tabs go
	local scoreboards = band ~= nil and band.deck == "scores" and deck ~= nil
	if scoreboards then
		for _, list in { lists.bl, lists.br } do
			for _, slot in list do
				defs[slot[1]] = slot
			end
		end
		lists.bl, lists.br = {}, {}
	end

	-- strips and stat slots
	local slots = {}
	local strips = {}
	local function slotsIn(list, x0: number, y: number, edge: string)
		local x = x0
		for _, slot in list or {} do
			local w = statW(slot)
			local r = add("Stat:" .. slot[1], x, y + TEXTY, w, 7 * AP, "stat", edge)
			r.slot = slot[1]
			r.icon = slot[2]
			r.digits = slot[3]
			r.word = slot.word
			r.group = edge
			table.insert(slots, r)
			x += w + GAP
		end
	end
	local keyX = sw - 3 - KEY
	local inlineTop = topFull and not g.tabs
	local tl, tc = worded(lists.tl, inlineTop, mode), worded(lists.tc, inlineTop, mode)
	local topRight = {}
	if not topFull then
		for _, st in tc do
			table.insert(topRight, st)
		end
	end
	if topFull then
		table.insert(strips, add("TopBar", 0, 0, sw - KEYTAB, BAR, "bar", "top"))
		slotsIn(tl, INSET, 0, "top")
		if #tc > 0 then
			local cw = statW(tc[1])
			local x = math.floor((sw - cw) / (2 * AP)) * AP
			if mode == "narrow" then -- centred in the free stretch between the left stat and the Leave tab
				x = math.floor((INSET + rowW(tl) + sw - KEYTAB - cw) / (2 * AP)) * AP
			end
			slotsIn(tc, x, 0, "top")
		end
	else
		if #tl > 0 then
			table.insert(strips, add("TopTabL", 0, 0, INSET + rowW(tl) + INSET, BAR, "tabL", "top"))
			slotsIn(tl, INSET, 0, "top")
		end
		if #topRight > 0 then
			local wr = INSET + rowW(topRight) + INSET
			table.insert(strips, add("TopTabR", sw - KEYTAB - wr, 0, wr, BAR, "tabR", "top"))
			slotsIn(topRight, sw - KEYTAB - wr + INSET, 0, "top")
		end
	end
	-- the Leave key's own corner tab: a 42 px keycap with a 3 px margin on every side
	table.insert(strips, add("KeyTab", sw - KEYTAB, 0, KEYTAB, KEYTAB, "tabR", "top"))
	local leave = add("Leave", keyX, 3, KEY, KEY, "key", "top")
	local hitW = ArcadeLayout.hitSize(scale)
	-- centred on the key, then pushed back inside the screen (the right edge) and at most 6 px above it (into the frame's body)
	local hitX = math.min(ox + keyX - (hitW - KEY) / 2, ox + sw - hitW)
	local hitY = math.max(oy + 3 - (hitW - KEY) / 2, oy - 6)
	leave.hit = { x = hitX, y = hitY, w = hitW, h = hitW }
	local by = sh - BAR
	-- the bottom stats: in a bar or a tab that may widen (the full-bleed screen's), with their words; else the word is a decal on the stage
	-- right above the tab, 3 px clear of it (the field is within 9 px of a side tab, so the tab itself cannot grow)
	local inlineBottom = (botFull or g.full == true) and not g.tabs
	local bl, br = worded(lists.bl, inlineBottom, mode), worded(lists.br, inlineBottom, mode)
	if botFull and (#bl > 0 or #br > 0) then
		table.insert(strips, add("BottomBar", 0, by, sw, BAR, "bar", "bottom"))
		slotsIn(bl, INSET, by, "bottom")
		if #br > 0 then
			slotsIn(br, sw - INSET - rowW(br), by, "bottom")
		end
	else
		if #bl > 0 then
			table.insert(strips, add("BottomTabL", 0, by, INSET + rowW(bl) + INSET, BAR, "tabL", "bottom"))
			slotsIn(bl, INSET, by, "bottom")
		end
		if #br > 0 then
			local wb = INSET + rowW(br) + INSET
			table.insert(strips, add("BottomTabR", sw - wb, by, wb, BAR, "tabR", "bottom"))
			slotsIn(br, sw - wb + INSET, by, "bottom")
		end
	end
	local decalY = by - 3 - 24 -- a decal is 24 px tall, 3 px above its bottom tab
	if not topFull and not g.tabs then -- a top tab that cannot widen (Mountain Racers': the field starts at the top): the word hangs 3 px under it
		for _, slot in lists.tl do
			local word = GameCopy.arcade.stat[slot[1]]
			if word and slot[2] ~= "track" then
				local r = add("Decal:" .. slot[1], INSET, BAR + 3, WORD_W * #word, 24, "decal", "top")
				r.slot, r.word = slot[1], word
			end
		end
	end
	if not inlineBottom and not g.tabs then
		for side, list in { L = lists.bl, R = lists.br } do
			for _, slot in list do
				local word = GameCopy.arcade.stat[slot[1]]
				if word and slot[2] ~= "track" then
					local w = WORD_W * #word
					local r = add("Decal:" .. slot[1], if side == "L" then INSET else sw - INSET - w, decalY, w, 24, "decal", "bottom")
					r.slot, r.word = slot[1], word
				end
			end
		end
	end
	-- plaques in the side columns (Snake, Brick Buddies) and the scoreboards in Bagel Tennis's deck
	local function plaque(key: string, at, edge: string, big: boolean?)
		local def = defs[key]
		local r = add("Stat:" .. key, at.x - ox, at.y - oy, at.w, at.h, "plaque", edge)
		r.slot, r.icon, r.digits, r.word = key, def[2], def[3], GameCopy.arcade.stat[key]
		r.lip = STAT_COLOR[key]
		r.big = big
		table.insert(slots, r)
		return r
	end
	for _, pr in plaqueRects do
		plaque(pr.key, pr.at, pr.side)
	end
	local keyW = math.min(BAND.KeyW, math.floor((sw - 3 * BAND.Edge) / 2 / AP) * AP)
	local deckRel = if deck then { y = deck.y - oy, h = deck.h } else nil
	if scoreboards then
		local y = deckRel.y + math.floor((deckRel.h - BAND.PlaqueH) / (2 * AP)) * AP
		for i, key in { "mine", "theirs" } do
			local x = if i == 1 then BAND.Edge else sw - BAND.Edge - keyW
			local r = plaque(key, { x = ox + x, y = oy + y, w = keyW, h = BAND.PlaqueH }, "deck", true)
			r.band = true
		end
	end

	-- A pad never lies in the engine's touch thumbstick or the margin round it (LB2, card 6af5dc0e; Config.ArcadeHud.Thumb). A pad that
	-- does is raised until it rests on the keep-out; where that puts it on the field, the strips or another element (the tablet's deck
	-- row under the field) it moves right to the keep-out's edge instead. Both moves keep the 3 px grid and the pad's own size.
	local keep = ArcadeLayout.keepOut(safe)
	local SOLID =
		{ bar = true, tabL = true, tabR = true, key = true, stat = true, plaque = true, decal = true, cell = true, meter = true, plate = true, pad = true }
	local function usable(c, self): boolean
		if c.x < ox or c.y < oy + BAR + GAP or c.x + c.w > ox + sw or c.y + c.h > oy + sh then
			return false
		end
		if (not g.full and ArcadeLayout.intersects(c, field)) or ArcadeLayout.intersects(c, leave.hit) then
			return false
		end
		for _, o in rects do
			if o ~= self and SOLID[o.kind] and ArcadeLayout.intersects(c, o) then
				return false
			end
		end
		return true
	end
	local keepJump = ArcadeLayout.jumpKeepOut(safe)
	-- a candidate place that is usable and clear of both keep-outs
	local function free(c, self): boolean
		return usable(c, self) and not ArcadeLayout.intersects(c, keep) and not ArcadeLayout.intersects(c, keepJump)
	end
	-- Raise `r` until it rests on the keep-out `k`; where that is not free, move it sideways out of `k`: right for the thumbstick (the
	-- pad is on the left), left for the jump button (the pad is on the right).
	local function clearOf(r, k, sideways: number)
		if not ArcadeLayout.intersects(r, k) then
			return
		end
		local up = math.ceil((r.y + r.h - k.y) / AP) * AP
		local raised = { x = r.x, y = r.y - up, w = r.w, h = r.h }
		if free(raised, r) then
			r.y = raised.y
			return
		end
		local dx = if sideways > 0 then math.ceil((k.x + k.w - r.x) / AP) * AP else -math.ceil((r.x + r.w - k.x) / AP) * AP
		local moved = { x = r.x + dx, y = r.y, w = r.w, h = r.h }
		if free(moved, r) then
			r.x = moved.x
		end
	end
	local function clearOfThumbstick(r)
		clearOf(r, keep, 1)
		clearOf(r, keepJump, -1)
	end

	-- pads: they name themselves. Beside the field on the phone held sideways (up in the side column, their word inside and the stat's
	-- decal under them), big thumb keys in the deck on an upright screen, at the edge of a full-bleed field, else a row under the field
	local padList = {}
	if hasPad then
		local PK = Config.ArcadeHud.PadKey
		local bigKeys = upright and deckRel ~= nil
		for _, p in pads do
			local left = p[2] == "L"
			local r
			if bigKeys then
				local kh = math.min(BAND.KeyH, deckRel.h - 12 - BAND.Edge)
				r = add(p[1], if left then BAND.Edge else sw - BAND.Edge - keyW, deckRel.y + deckRel.h - 12 - kh, keyW, kh, "pad")
				r.band = true
				r.big = true
			elseif g.full then
				r = add(p[1], Config.ArcadeHud.PadInset, by - 12 - PK.H, PK.W, PK.H, "pad")
			elseif mode == "short" then
				r = add(p[1], if left then Config.ArcadeHud.PadInset else sw - Config.ArcadeHud.PadInset - PK.W, decalY - GAP - PK.H, PK.W, PK.H, "pad")
			else -- the tablet's deck row: a pad that names itself where the deck is tall enough, else its word alone
				local tallEnough = deckRel ~= nil and deckRel.h - 6 >= PK.H
				local pw = if tallEnough then PK.W else Config.ArcadeHud.PadW
				local ph = if tallEnough then PK.H else Config.ArcadeHud.PadH
				r = add(p[1], if left then Config.ArcadeHud.PadInset else sw - Config.ArcadeHud.PadInset - pw, by - 6 - ph, pw, ph, "pad")
			end
			clearOfThumbstick(r)
			r.icon = p[3]
			r.side = p[2]
			r.word = GameCopy.arcade.pads[p[4]]
			table.insert(padList, r)
		end
		-- a pad went up: its partner follows to the same top edge, so the pair stays level (where there is room for it)
		if #padList == 2 and padList[1].y ~= padList[2].y then
			local high, low = padList[1], padList[2]
			if low.y < high.y then
				high, low = low, high
			end
			local level = { x = low.x, y = high.y, w = low.w, h = low.h }
			if free(level, low) then
				low.y = level.y
			end
		end
	end

	-- the intro card and the flash ribbon, centred on the field
	local iw, ih = math.min(Config.ArcadeHud.IntroW, sw - 2 * INSET), Config.ArcadeHud.IntroH
	local intro = add("Intro", math.floor((sw - iw) / (2 * AP)) * AP, math.floor((sh - ih) / (2 * AP)) * AP, iw, ih, "layer")
	local flashW = math.min(sw - 2 * INSET, 12 * 24 + 4 * AP)
	local flash = add("Flash", math.floor((sw - flashW) / (2 * AP)) * AP, fy + math.floor(fh / (3 * AP)) * AP, flashW, 12 * AP, "layer")

	-- The band panels of an upright screen (UI-37): the title plate and how-to cells in the marquee, the POWER meter and cells in the
	-- deck. Content is centred in its band on the 3 px grid, 12 px between the plate and what is under it.
	local purposeful, bandArea = 0, 0
	if band and marquee and deck then
		local function centred(room, h: number): number
			return room.y + math.floor((room.h - h) / (2 * AP)) * AP
		end
		local mRel = { y = marquee.y - oy, h = marquee.h }
		local plateW = math.min(sw - 2 * BAND.Edge, if sw >= 700 then 480 else 369)
		local plateX = math.floor((sw - plateW) / (2 * AP)) * AP
		local words = if gameType == "SpellVolley" then { string.upper(GameCopy.firstTo(Config.SpellVolley.PointsToWin)) } else GameCopy.arcade.cells[gameType]
		local function cellRow(y: number, name: string)
			if #words == 1 then
				local w = if gameType == "SpellVolley" then 192 else math.min(sw - 2 * BAND.Edge, 369)
				local r = add(name .. 1, math.floor((sw - w) / (2 * AP)) * AP, y, w, BAND.CellH, "cell")
				r.word, r.index, r.band = words[1], 1, true
			else
				local row = #words * BAND.CellW + (#words - 1) * BAND.CellGap
				local x0 = math.floor((sw - row) / (2 * AP)) * AP
				for i, word in words do
					local r = add(name .. i, x0 + (i - 1) * (BAND.CellW + BAND.CellGap), y, BAND.CellW, BAND.CellH, "cell")
					r.word, r.index, r.band = word, i, true
				end
			end
		end
		local underPlate = if band.marquee == "cells" then BAND.CellH else 24 -- Snake's fruit row is art, 24 px
		local stackH = BAND.PlateH + 12 + underPlate
		if mRel.h >= stackH then
			local py = centred(mRel, stackH)
			local plate = add("Plate", plateX, py, plateW, BAND.PlateH, "plate")
			plate.band = true
			if band.marquee == "cells" then
				cellRow(py + BAND.PlateH + 12, "MarqueeCell")
			end
		end
		if band.deck == "cells" and deckRel.h >= BAND.CellH then
			cellRow(centred(deckRel, BAND.CellH), "DeckCell")
		elseif band.deck == "meter" and deckRel.h >= BAND.MeterH then
			local mw = math.min(sw - 2 * BAND.Edge, 369)
			local meter = add("Meter", math.floor((sw - mw) / (2 * AP)) * AP, centred(deckRel, BAND.MeterH), mw, BAND.MeterH, "meter")
			meter.band = true
		end
		for _, r in rects do
			if r.band then
				purposeful += r.w * r.h
			end
		end
		bandArea = marquee.w * marquee.h + deck.w * deck.h
	end

	-- The tournament chip's slot: where the Aura Tournament banner shrinks to while a game is open, so it never lies on the play. It is
	-- the widest free stretch, right-aligned, of the top strip's row (beside the stats and the Leave hit), else of the row just under
	-- the strip in a stage gutter beside the field (Brick Buddies, Mountain Racers and Bagel Tennis on a wide screen fill the strip's
	-- row with the field). Always clear of the stats, tabs, pads, Leave hit, intro card and the field, and never over the play.
	local chip = nil
	local chipH = CHIP_H
	local function chipIn(y: number)
		local blocked = {}
		local function blockRect(r, margin: number)
			if r.y < y + chipH + margin and r.y + r.h > y - margin then
				table.insert(blocked, { r.x - margin, r.x + r.w + margin })
			end
		end
		for _, r in rects do
			if r.kind == "stat" or r.kind == "tabL" or r.kind == "tabR" or r.kind == "pad" or r.kind == "plaque" or r.kind == "decal" then
				blockRect(r, GAP)
			end
		end
		blockRect(leave.hit, GAP)
		blockRect(intro, GAP)
		if not g.full then
			blockRect(field, Config.ArcadeHud.ChipFieldGap)
		end
		table.sort(blocked, function(a, b)
			return a[1] < b[1]
		end)
		local cursor, bestFrom, bestTo = ox + INSET, 0, 0
		local right = ox + sw - INSET
		for _, b in blocked do
			if b[1] > cursor and math.min(b[1], right) - cursor > bestTo - bestFrom then
				bestFrom, bestTo = cursor, math.min(b[1], right)
			end
			cursor = math.max(cursor, b[2])
		end
		if right - cursor > bestTo - bestFrom then
			bestFrom, bestTo = cursor, right
		end
		local w = math.floor(math.min(Config.ArcadeHud.ChipMaxW, bestTo - bestFrom) / AP) * AP
		if w >= Config.ArcadeHud.ChipMinW then
			return { x = ox + math.floor((bestTo - w - ox) / AP) * AP, y = y, w = w, h = chipH }
		end
		return nil
	end
	chip = chipIn(oy + 3)
	if not chip and not g.full then
		chip = chipIn(oy + BAR + GAP)
	end
	if not chip and not g.full then -- under the word that hangs from a top tab (Mountain Racers on the phone sideways)
		chip = chipIn(oy + BAR + 3 + 24 + GAP)
	end
	if not chip and g.full then
		-- A full-bleed game whose top strip is full (Snack Drop on the phone upright: SCORE, TIME and the Leave tab) takes a chip row of its
		-- own under the strip; the arena starts under that row (`safeTop`), so the chip never lies on the play (card d15574).
		chip = chipIn(oy + BAR + GAP)
		if chip then
			safeTop = BAR + GAP + CHIP_H + GAP
		end
	end

	local by_name = {}
	for _, r in rects do
		by_name[r.name] = r
	end
	return {
		gameType = gameType,
		mode = mode,
		safe = safe,
		frameKind = g.frame,
		frame = dev.frame,
		screen = screen,
		field = field,
		fullBleed = g.full == true,
		safeTop = if g.full then oy + safeTop else field.y,
		strips = strips,
		slots = slots,
		leave = leave,
		chip = chip,
		marquee = marquee,
		deck = deck,
		pads = padList,
		purpose = if bandArea > 0 then purposeful / bandArea else nil,
		intro = intro,
		flash = flash,
		rects = rects,
		by = by_name,
		screenShare = screen.w * screen.h / (safe.w * safe.h),
		fieldFill = ArcadeLayout.fieldFill(field, screen),
	}
end

-- What ArcadeScenery draws into the room round the field: the frame kind, the game's identity colour, its title, the marquee and the deck
-- and the pads on it, all in px from the screen's corner (ArcadeScenery's header). `layout` is a `compute` result.
function ArcadeLayout.bands(layout, title: string)
	local screen = layout.screen
	local function inScreen(r)
		return r and { x = r.x - screen.x, y = r.y - screen.y, w = r.w, h = r.h }
	end
	local pads = {}
	for _, pad in layout.pads do
		table.insert(pads, inScreen(pad))
	end
	-- the top of the deck's own panels (the keys, the meter, the cells, the scoreboards): the deck's art stays above it
	local deckTop
	if layout.deck then
		for _, r in layout.rects do
			if r.band and r.y >= layout.deck.y and (not deckTop or r.y < deckTop) then
				deckTop = r.y
			end
		end
	end
	return {
		plate = inScreen(layout.by.Plate),
		fruit = layout.gameType == "Snake" and layout.by.Plate ~= nil,
		deckTop = deckTop and deckTop - screen.y or nil,
		kind = layout.frameKind,
		identity = ArcadePalette.Identity[layout.gameType] or "Cyan",
		title = string.upper(title),
		marquee = inScreen(layout.marquee),
		deck = inScreen(layout.deck),
		pads = pads,
	}
end

-- How much of the screen's SHORTER side the field spans (Daniel, 2026-11-07): the field's extent across that side over the side itself, so a
-- field as wide as a phone held upright reads 1.0 and one as tall as a tablet held sideways reads its height over the screen's.
function ArcadeLayout.fieldFill(field, screen): number
	if screen.w <= screen.h then
		return field.w / screen.w
	end
	return field.h / screen.h
end

function ArcadeLayout.intersects(a, b): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

return ArcadeLayout
