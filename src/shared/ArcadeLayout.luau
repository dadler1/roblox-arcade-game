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
--   * Leave X (33 x 33, hit area 45 x 45) never sits on the play surface: it always has its own tab or the right end of the bar.
--   * Bagel Tennis scores are bottom tabs; the top-right tab holds the X alone.
--   * Snack Drop stays FULL-BLEED (the field is the whole screen); its move pad sits at the left edge, over the field's edge, with
--     the top bar over the field's top 39 px (`safeTop` tells the game where its play starts).
--   * Portrait uses the same 9-slice frame images as landscape, drawn wider than the safe area so only 2 AP of the side body show
--     (`frame` is the image's rectangle; the shell clips it).

local Config = require(game.ReplicatedStorage.Shared.Config)
local GameLayout = require(game.ReplicatedStorage.Shared.GameLayout)

local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local BrickHud = require(game.ReplicatedStorage.Shared.BrickHud)

local ArcadeLayout = {}

local AP = Config.ArcadeHud.AP
local BAR = Config.ArcadeHud.Bar
local KEY = Config.ArcadeHud.Key
local KEYHIT = Config.ArcadeHud.KeyHit
local GAP = Config.ArcadeHud.Gap
local INSET = Config.ArcadeHud.Inset
local TEXTY = Config.ArcadeHud.TextY

-- Presentation constants of the grown layouts (card arcade-polish-fieldsize).
local TALL = Config.ArcadeHud.Tall
local TOP_CLEAR = 3 + KEY + Config.ArcadeHud.ChipFieldGap -- the field starts this far below the screen's top: the tournament chip fits above it
local PAD_ROW = Config.ArcadeHud.PadRow
local EDGE = Config.ArcadeHud.Edge
local BAND_MIN = Config.ArcadeHud.BandMin

-- Each game: the station frame, the stat slots of its strips, its pads, and whether its field is the whole screen.
-- A slot is { key, icon, digits }: `digits` is the most characters it ever shows (the strip is sized for it, so nothing shifts).
-- tl = top left, tc = top centre, bl = bottom left, br = bottom right.
local GAMES = {
	Snake = { frame = "cab", tl = { { "score", "iStar", 3 }, { "streak", "iFlame", 2 } }, bl = { { "best", "iCrown", 3 } } },
	SnackDrop = {
		frame = "cab",
		full = true,
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		pads = { { "PadL", "L", "padMove" } },
	},
	BasketToss = {
		frame = "hoop",
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
	},
	RunEscape = {
		frame = "cab",
		tl = { { "score", "iStar", 3 } },
		tc = { { "time", "iClock", 2 } },
		bl = { { "streak", "iFlame", 2 } },
		br = { { "best", "iCrown", 3 } },
		pads = { { "PadL", "L", "padBolt" }, { "PadR", "R", "padJump" } },
	},
	MountainRacers = {
		frame = "rig",
		tl = { { "place", "iTrophy", 1 } },
		bl = { { "progress", "track", 0 } },
		br = { { "speed", "iBolt", 3 } },
		pads = { { "PadL", "L", "padLeft" }, { "PadR", "R", "padRight" } },
	},
	BrickBuddies = { frame = "cab", tl = { { "life", "iHeart", 1 }, { "streak", "iFlame", 2 } } },
	SpellVolley = { frame = "table", tabs = true, bl = { { "mine", "iPadCyan", 1 } }, br = { { "theirs", "iPadRed", 1 } } },
}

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
ArcadeLayout.C = { AP = AP, Bar = BAR, Key = KEY, KeyHit = KEYHIT, Gap = GAP, Inset = INSET, TextY = TEXTY }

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

function ArcadeLayout.games(): { string }
	local out = {}
	for name in GAMES do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- A stat's width in px: icon (7 AP) plus `digits` characters of 6 AP, with the 1 AP margins of the art (width 6n + 10 AP).
local function statW(slot): number
	if slot[2] == "track" then
		return 35 * AP -- the course progress: car, dashed track, flag
	end
	return (6 * slot[3] + 10) * AP
end
ArcadeLayout.statWidth = statW

local function rowW(list): number
	local w = 0
	for i, slot in list do
		w += statW(slot) + (if i > 1 then GAP else 0)
	end
	return w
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
			r.group = edge
			table.insert(slots, r)
			x += w + GAP
		end
	end
	local keyX = sw - INSET - KEY
	local tl, tc = g.tl or {}, g.tc or {}
	local topRight = {}
	if not topFull then
		for _, s in tc do
			table.insert(topRight, s)
		end
	end
	if topFull then
		table.insert(strips, add("TopBar", 0, 0, sw, BAR, "bar", "top"))
		slotsIn(tl, INSET, 0, "top")
		if #tc > 0 then
			local cw = statW(tc[1])
			slotsIn(tc, math.floor((sw - cw) / (2 * AP)) * AP, 0, "top")
		end
	else
		if #tl > 0 then
			table.insert(strips, add("TopTabL", 0, 0, INSET + rowW(tl) + INSET, BAR, "tabL", "top"))
			slotsIn(tl, INSET, 0, "top")
		end
		local wr = INSET + (if #topRight > 0 then rowW(topRight) + GAP else 0) + KEY + INSET
		table.insert(strips, add("TopTabR", sw - wr, 0, wr, BAR, "tabR", "top"))
		slotsIn(topRight, sw - wr + INSET, 0, "top")
	end
	local leave = add("Leave", keyX, 3, KEY, KEY, "key", "top")
	local hitW = ArcadeLayout.hitSize(scale)
	-- centred on the key, then pushed back inside the screen (the right edge) and at most 6 px above it (into the frame's body)
	local hitX = math.min(ox + keyX - (hitW - KEY) / 2, ox + sw - hitW)
	local hitY = math.max(oy + 3 - (hitW - KEY) / 2, oy - 6)
	leave.hit = { x = hitX, y = hitY, w = hitW, h = hitW }
	local by = sh - BAR
	local bl, br = g.bl or {}, g.br or {}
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

	-- pads: on the stage beside the field, or under it in a portrait column, or at the edge of a full-bleed field
	local padList = {}
	if hasPad then
		local padsBeside = (not g.full) and not grown and (sw - fw) / 2 >= 123
		local py = sh - BAR - (if padsBeside then 84 elseif g.full then 72 else PAD_ROW)
		for _, p in pads do
			local px = if p[2] == "L" then Config.ArcadeHud.PadInset else sw - Config.ArcadeHud.PadInset - Config.ArcadeHud.PadW
			local r = add(p[1], px, py, Config.ArcadeHud.PadW, Config.ArcadeHud.PadH, "pad", nil)
			r.icon = p[3]
			r.side = p[2]
			table.insert(padList, r)
		end
	end

	-- the intro card and the flash ribbon, centred on the field
	local iw, ih = math.min(Config.ArcadeHud.IntroW, sw - 2 * INSET), Config.ArcadeHud.IntroH
	local intro = add("Intro", math.floor((sw - iw) / (2 * AP)) * AP, math.floor((sh - ih) / (2 * AP)) * AP, iw, ih, "layer")
	local flashW = math.min(sw - 2 * INSET, 12 * 24 + 4 * AP)
	local flash = add("Flash", math.floor((sw - flashW) / (2 * AP)) * AP, fy + math.floor(fh / (3 * AP)) * AP, flashW, 12 * AP, "layer")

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

	-- The tournament chip's slot: where the Aura Tournament banner shrinks to while a game is open, so it never lies on the play. It is
	-- the widest free stretch, right-aligned, of the top strip's row (beside the stats and the Leave hit), else of the row just under
	-- the strip in a stage gutter beside the field (Brick Buddies, Mountain Racers and Bagel Tennis on a wide screen fill the strip's
	-- row with the field). Always clear of the stats, tabs, pads, Leave hit, intro card and the field, and never over the play.
	local chip = nil
	local chipH = KEY
	local function chipIn(y: number)
		local blocked = {}
		local function blockRect(r, margin: number)
			if r.y < y + chipH + margin and r.y + r.h > y - margin then
				table.insert(blocked, { r.x - margin, r.x + r.w + margin })
			end
		end
		for _, r in rects do
			if r.kind == "stat" or r.kind == "tabL" or r.kind == "tabR" or r.kind == "pad" then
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
	return {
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
