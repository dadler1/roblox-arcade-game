--!nonstrict
-- The board games' table, as numbers (card ui-board-games-arcade-family, R-0040; mockup docs/ui/ui-board-games-arcade-family.html).
-- Pure: for one board game and one safe area it returns the rectangles of the table shell (the turn ring, the turn words, the
-- opponent's name, Leave and its word, the hint, Checkers' Done pad, the plaque, the board, the tournament chip, the notches the
-- engine's touch controls need and the free gaps that hold table props), so client/TableShell sizes its frames from them and a Lune
-- spec (tests/specs/tablelayout.spec.luau) can audit the same rectangles the mockup audits: no overlaps, least gap 9, text 12 from the
-- board, nothing in a notch, no target under 44.
--
-- It is the mockup's layout() ported line for line. Devices (ArcadeLayout.modeOf): short (750x323), narrow (401x720), wide (1375x974)
-- and tall (1032x1317). Landscape tables keep the turn cluster in the left column and Leave and the hint in the right; upright ones are a
-- column (top strip, turn band, board, hint). A safe area that is not exactly a design (a desktop window) keeps the board's size,
-- centres it and measures the notches from the corners. Every number is Config.ArcadeHud.Table or Config.ArcadeHud.

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadeLayout = require(game.ReplicatedStorage.Shared.ArcadeLayout)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)
local Checkers = require(game.ReplicatedStorage.Shared.Rules.Checkers)

local TableLayout = {}

local H = Config.ArcadeHud
local T = H.Table
local GAP, KEY = H.Gap, H.Key

local GAMES = { "Checkers", "FourInRow", "Mancala" }
TableLayout.Games = GAMES

local function snap3(v: number): number
	return math.floor(v / 3) * 3
end

local function round(v: number): number
	return math.floor(v + 0.5)
end

function TableLayout.games(): { string }
	return table.clone(GAMES)
end

-- A rectangle gap: 0 when they touch or overlap, the distance between their nearest edges otherwise.
function TableLayout.gap(a, b): number
	local dx = math.max(a.x - (b.x + b.w), b.x - (a.x + a.w), 0)
	local dy = math.max(a.y - (b.y + b.h), b.y - (a.y + a.h), 0)
	return math.sqrt(dx * dx + dy * dy)
end

TableLayout.intersects = ArcadeLayout.intersects

-- Greedy word wrap at CharW px a character into a box `w` wide: the lines (a word longer than the box stays whole).
function TableLayout.wrap(text: string, w: number): { string }
	local per = math.max(1, math.floor(w / T.CharW))
	local lines, line = {}, ""
	for word in string.gmatch(text, "%S+") do
		if line == "" then
			line = word
		elseif #line + 1 + #word <= per then
			line ..= " " .. word
		else
			table.insert(lines, line)
			line = word
		end
	end
	if line ~= "" then
		table.insert(lines, line)
	end
	return lines
end

-- The most characters a name may have in a box `w` px wide.
function TableLayout.chars(w: number): number
	return math.max(1, math.floor(w / T.CharW))
end

-- The rectangles that make up the table's surface inset by `d` px: one rectangle, or three where the tablet's corners are notched
-- (a left, a middle and a right slice, each reaching down to its own notch).
function TableLayout.surface(L, d: number): { { x: number, y: number, w: number, h: number } }
	local W, Hh = L.safe.w, L.safe.h
	local n = L.notch
	if not n then
		return { { x = d, y = d, w = W - 2 * d, h = Hh - 2 * d } }
	end
	local lx, rx = n.l.w + d, W - n.r.w - d
	return {
		{ x = d, y = d, w = lx - d, h = Hh - n.l.h - 2 * d },
		{ x = lx, y = d, w = rx - lx, h = Hh - 2 * d },
		{ x = rx, y = d, w = W - d - rx, h = Hh - n.r.h - 2 * d },
	}
end

-- `rect` with `hole` cut out: up to four strips (top, bottom, left, right) that together cover rect minus hole and never touch the hole.
-- A rect the hole does not reach comes back whole; one it swallows comes back as nothing.
function TableLayout.minus(rect, hole): { { x: number, y: number, w: number, h: number } }
	local x0, y0 = math.max(rect.x, hole.x), math.max(rect.y, hole.y)
	local x1, y1 = math.min(rect.x + rect.w, hole.x + hole.w), math.min(rect.y + rect.h, hole.y + hole.h)
	if x1 <= x0 or y1 <= y0 then
		return { rect }
	end
	local out = {}
	local function add(x, y, w, h)
		if w > 0 and h > 0 then
			table.insert(out, { x = x, y = y, w = w, h = h })
		end
	end
	add(rect.x, rect.y, rect.w, y0 - rect.y) -- above the hole
	add(rect.x, y1, rect.w, rect.y + rect.h - y1) -- below it
	add(rect.x, y0, x0 - rect.x, y1 - y0) -- left of it
	add(x1, y0, rect.x + rect.w - x1, y1 - y0) -- right of it
	return out
end

local function clampTo(rect, bounds)
	local x0, y0 = math.max(rect.x, bounds.x), math.max(rect.y, bounds.y)
	local x1, y1 = math.min(rect.x + rect.w, bounds.x + bounds.w), math.min(rect.y + rect.h, bounds.y + bounds.h)
	return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end

-- The table scenery as rectangles that NEVER cover the board (verifier V1, R-0040). The shell's gui draws by absolute ZIndex (Global) and
-- the games draw their board at layers 1 to 9, so any scenery box that spans the board's area, even one meant to sit "behind" it, paints
-- over its squares, pieces and pits. So the scenery is cut round the board: the rim and felt are the table's surface minus the board's
-- shadow, and the shadow (Void, T.Lip px) and the lip (Peach, T.Lip px) are two rings of four strips, each on the felt and never over
-- the rim. `hole` is the area the board, its lip and its shadow own. Returns { rim = {rects}, peach = {rects}, felt = {rects},
-- shadow = {rects}, lip = {rects}, hole = rect }; the rim, peach and felt rects are the surface at 0, 3 and T.Rim px in.
function TableLayout.scenery(L)
	local b = L.board
	local felt = { x = T.Rim, y = T.Rim, w = L.safe.w - 2 * T.Rim, h = L.safe.h - 2 * T.Rim }
	local shadow = clampTo({ x = b.x - 2 * T.Lip, y = b.y - 2 * T.Lip, w = b.w + 4 * T.Lip, h = b.h + 4 * T.Lip }, felt)
	local lip = clampTo({ x = b.x - T.Lip, y = b.y - T.Lip, w = b.w + 2 * T.Lip, h = b.h + 2 * T.Lip }, felt)
	local function surface(d)
		local out = {}
		for _, r in TableLayout.surface(L, d) do
			for _, piece in TableLayout.minus(r, shadow) do
				table.insert(out, piece)
			end
		end
		return out
	end
	return {
		rim = surface(0),
		peach = surface(3),
		felt = surface(T.Rim),
		shadow = TableLayout.minus(shadow, lip),
		lip = TableLayout.minus(lip, b),
		hole = shadow,
	}
end

-- Checkers' Done pad is lit only on your own turn while a jump chain is open (`lock` is the piece that must keep jumping); on the
-- opponent's turn, outside a chain and before the first state it is dim and takes no taps (the server accepts `endTurn` mid-chain only).
function TableLayout.doneLit(turn: number?, you: number, lock: number?): boolean
	return turn ~= nil and turn == you and lock ~= nil
end

-- How many pieces of seat `side` are off the Checkers board (card gate-game-screens): 12 less the ones still on it, a king counting
-- once. 0 before the first state (no board yet).
local PIECES = 12
function TableLayout.taken(board: { number }?, side: number): number
	if not board then
		return 0
	end
	local left = 0
	for i = 1, 64 do
		if Checkers.owner(board[i] or 0) == side then
			left += 1
		end
	end
	return PIECES - left
end

-- The Checkers captured tally ("TAKEN" and a count for each colour): shape "wide" (two pairs in a row) or "tall" (stacked).
TableLayout.TallyShapes = { wide = { w = 156, h = 66 }, tall = { w = 78, h = 96 } }

-- Where the tally goes on a computed Checkers table: centred in the first free gap that holds the wide shape, else the first that holds
-- the tall one, else in the plaque's place. Returns { x, y, w, h, shape, gap (index in L.free), plaque } or nil.
function TableLayout.tally(L)
	if L.gameType ~= "Checkers" then
		return nil
	end
	local function centred(r, shape: string)
		local s = TableLayout.TallyShapes[shape]
		return { x = r.x + snap3((r.w - s.w) / 2), y = r.y + snap3((r.h - s.h) / 2), w = s.w, h = s.h, shape = shape }
	end
	for _, shape in { "wide", "tall" } do
		local s = TableLayout.TallyShapes[shape]
		for i, gap in L.free do
			if gap.w >= s.w and gap.h >= s.h then
				local r = centred(gap, shape)
				r.gap = i
				return r
			end
		end
	end
	if L.by.Plaque then
		local r = centred(L.by.Plaque, "wide")
		r.plaque = true
		return r
	end
	return nil
end

-- The text each text item shows. `ctx`: yours (your turn), opponent (the name, nil for a solo or waiting table), hint (the game's hint
-- line), chain (Checkers: a jump can go on). One string, lines joined by "\n".
function TableLayout.textFor(L, name: string, ctx: any): string
	local copy = GameCopy.table
	if name == "TurnText" then
		local words = if ctx.yours then copy.yourTurn else copy.theirTurn
		if L.col then
			return words
		end
		return (string.gsub(words, " ", "\n"))
	elseif name == "Vs" then
		if not ctx.opponent then
			return ""
		end
		local box = L.by.Vs.w
		-- upright the name carries VS only where both fit: a name is never cut to make room for it ("PRACTICE BOT")
		if L.col and #copy.vs + 1 + #ctx.opponent <= TableLayout.chars(box) then
			return copy.vs .. " " .. GameCopy.tableName(ctx.opponent, #ctx.opponent)
		end
		return GameCopy.tableName(ctx.opponent, TableLayout.chars(box))
	elseif name == "LeaveWord" then
		return copy.leave
	elseif name == "Hint" then
		local text = if ctx.yours then (if ctx.chain then copy.chain else ctx.hint) else copy.wait
		return table.concat(TableLayout.wrap(text, L.by.Hint.w), "\n")
	end
	return ""
end

-- The table for `gameType` in `safe` ({ w, h }). `scale` is the stage's UIScale (the Leave hit grows to stay 44 px on the glass).
-- Returns { mode, safe, col, pad, board, items, by, notch, zones, free, chip, plate, rim, fieldShare, group }.
function TableLayout.compute(gameType: string, safe: { w: number, h: number }, scale: number?)
	local sizes = T.Boards[gameType]
	assert(sizes, "TableLayout: unknown game " .. tostring(gameType))
	local mode = ArcadeLayout.modeOf(safe)
	local W, Hh = safe.w, safe.h
	local bw, bh = sizes[mode][1], sizes[mode][2]
	local done = gameType == "Checkers"
	local wideMancala = gameType == "Mancala" and mode == "wide"
	local land = (mode == "short" or mode == "wide") and not wideMancala
	local pad = T.Pad[mode]
	local ring = T.Ring
	local lineH = T.LineH

	local notch, zones = nil, nil
	if mode == "wide" or mode == "tall" then
		local l, r = T.NotchLeft, T.NotchRight
		notch = { l = { x = 0, y = Hh - l.h, w = l.w, h = l.h }, r = { x = W - r.w, y = Hh - r.h, w = r.w, h = r.h } }
		local zl, zr = T.ZoneLeft, T.ZoneRight
		zones = { { name = "thumbstick", x = 0, y = Hh - zl.h, w = zl.w, h = zl.h }, { name = "jump", x = W - zr.w, y = Hh - zr.h, w = zr.w, h = zr.h } }
	elseif mode == "narrow" then
		local band = T.PhoneBottomBand
		zones = {
			{ name = "thumbstick", x = 0, y = Hh - band, w = band, h = band },
			{ name = "jump", x = W - T.PhoneZoneRight, y = Hh - band, w = T.PhoneZoneRight, h = band },
		}
	end

	local items, by = {}, {}
	local function add(name: string, x: number, y: number, w: number, h: number, kind: string, extra: any?)
		local r = { name = name, x = x, y = y, w = w, h = h, kind = kind }
		if extra then
			for k, v in extra do
				r[k] = v
			end
		end
		table.insert(items, r)
		by[name] = r
		return r
	end
	local hitPx = ArcadeLayout.hitSize(scale)
	local function addKey(name: string, x: number, y: number)
		local hit = { x = x - (hitPx - KEY) / 2, y = y - (hitPx - KEY) / 2, w = hitPx, h = hitPx }
		return add(name, x, y, KEY, KEY, "key", { hit = hit })
	end

	local board
	local group = nil -- the upright column's group (plaque, band, board, hint)
	if land then
		local bx, by0 = math.floor((W - bw) / 2), round((Hh - bh) / 2)
		if notch then
			if bx + bw > W - notch.r.w - GAP then
				by0 = math.min(by0, Hh - notch.r.h - GAP - bh)
			end
			if bx < notch.l.w + GAP then
				by0 = math.min(by0, Hh - notch.l.h - GAP - bh)
			end
			by0 = snap3(by0)
		end
		board = { x = bx, y = by0, w = bw, h = bh }
		local rx = bx + bw + T.TextGap
		local rw = W - pad - rx
		local lw = bx - pad - T.TextGap
		local hintH = 2 * lineH
		add("Ring", pad, pad, ring, ring, "ring")
		add("TurnText", pad, pad + 60, lw, 2 * lineH, "text")
		addKey("Leave", W - pad - T.LeaveKeyX, pad)
		add("LeaveWord", W - pad - T.LeaveWordW, pad + 48, T.LeaveWordW, lineH, "text", { align = "Right" })
		add("Vs", pad, if mode == "short" then Hh - pad - lineH else T.LandLow, lw, lineH, "text")
		if done then
			local dy = if mode == "short" then Hh - pad - H.PadH else T.DoneY
			add("Done", W - pad - H.PadW, dy, H.PadW, H.PadH, "pad")
			add("Hint", rx, dy - GAP - hintH, rw, hintH, "text")
		else
			add("Hint", rx, if mode == "short" then Hh - pad - hintH else T.LandLow, rw, hintH, "text")
		end
	elseif wideMancala then
		-- the 2:1 board is as wide as the notches allow; the turn row sits above it
		local bx = snap3((W - bw) / 2)
		local by0 = pad + ring + GAP
		board = { x = bx, y = by0, w = bw, h = bh }
		add("Ring", bx, pad, ring, ring, "ring")
		add("TurnText", bx + 60, pad + 13, T.TurnW, lineH, "text")
		add("Vs", bx + bw - T.VsW, pad + 13, T.VsW, lineH, "text", { align = "Right" })
		-- the 2:1 board leaves 99 px each side: Leave sits at the short pad so its word keeps 12 px from the board
		local edge = T.Pad.short
		addKey("Leave", W - edge - T.LeaveKeyX, pad)
		add("LeaveWord", W - edge - T.LeaveWordW, pad + 48, T.LeaveWordW, lineH, "text", { align = "Right" })
		add("Hint", bx, by0 + bh + T.TextGap, T.MancalaHint, lineH, "text")
	else
		local top0 = T.GroupTop
		local lim = (if mode == "narrow" then Hh - T.PhoneBottomBand else Hh - T.TabletBottomBand) - GAP
		local bx = math.floor((W - bw) / 2)
		local bandH = if done then H.PadH else ring
		add("Vs", pad, 15, T.VsW, lineH, "text")
		addKey("Leave", W - pad - KEY, 9)
		add("LeaveWord", W - pad - KEY - 15 - T.LeaveWordW, 15, T.LeaveWordW, lineH, "text", { align = "Right" })
		local groupH = bandH + GAP + bh + T.TextGap + lineH
		local slack = (lim - top0) - groupH
		local plaqueH = 0
		if slack >= T.PlaqueH + GAP then
			plaqueH = T.PlaqueH
			slack -= plaqueH + GAP
		end
		local y = top0 + snap3(slack / 6)
		group = { y = y, h = groupH + (if plaqueH > 0 then plaqueH + GAP else 0) }
		if plaqueH > 0 then
			add("Plaque", bx, y, bw, plaqueH, "plaque")
			y += plaqueH + GAP
		end
		local ry = y + (if done then 3 else 0)
		add("Ring", bx, ry, ring, ring, "ring")
		add("TurnText", bx + 60, ry + 13, T.TurnW, lineH, "text")
		if done then
			add("Done", bx + bw - H.PadW, y, H.PadW, H.PadH, "pad")
		end
		y += bandH + GAP
		board = { x = bx, y = y, w = bw, h = bh }
		y += bh
		add("Hint", bx, y + T.TextGap, if mode == "tall" then T.HintW else bw, lineH, "text")
	end

	local L = {
		mode = mode,
		safe = { w = W, h = Hh },
		col = not land,
		pad = pad,
		board = board,
		items = items,
		by = by,
		notch = notch,
		zones = zones,
		group = group,
		gameType = gameType,
		done = done,
		hitSize = hitPx,
		rim = T.Rim,
		fieldShare = math.max(board.w / W, board.h / Hh),
		plate = { x = board.x + (board.w - 240) / 2, y = board.y + (board.h - 132) / 2, w = 240, h = 132 },
	}
	L.strip = if (mode == "narrow" or mode == "tall") and not wideMancala then { x = T.Rim, y = T.Rim, w = W - 2 * T.Rim, h = T.StripH } else nil

	-- the rectangles that must not touch each other: items by their hit area, plus the board
	local function hitOf(e)
		return e.hit or e
	end
	L.hitOf = hitOf
	local blockers = {}
	for _, e in items do
		table.insert(blockers, hitOf(e))
	end
	table.insert(blockers, board)

	-- The tournament chip's slot (Tournament finds a Frame named TournamentChipSlot): the first corner that is clear of everything.
	local function clear(r)
		for _, b in blockers do
			if TableLayout.gap(r, b) < GAP then
				return false
			end
		end
		if notch then
			for _, n in { notch.l, notch.r } do
				if TableLayout.gap(r, n) < GAP then
					return false
				end
			end
		end
		if zones and not notch then
			for _, z in zones do
				if TableLayout.gap(r, z) < GAP then
					return false
				end
			end
		end
		if L.strip and TableLayout.intersects(r, { x = 0, y = 0, w = W, h = L.strip.y + L.strip.h + GAP }) then
			return false
		end
		local edge = T.Rim + H.Inset -- the same inset the side columns use
		return r.x >= edge and r.y >= edge and r.x + r.w <= W - edge and r.y + r.h <= Hh - edge
	end
	local candidates = {}
	local lw = by.LeaveWord
	if land then
		local x = W - pad - H.ChipMaxW
		local room = math.min(H.ChipMaxW, W - pad - (board.x + board.w + T.TextGap))
		table.insert(candidates, { x = W - pad - room, y = lw.y + lw.h + GAP, w = room, h = H.Key })
		table.insert(candidates, { x = x, y = lw.y + lw.h + GAP, w = H.ChipMaxW, h = H.Key })
	elseif wideMancala then
		local vs = by.Vs
		table.insert(candidates, { x = vs.x - GAP - H.ChipMaxW, y = vs.y + (vs.h - H.Key) / 2, w = H.ChipMaxW, h = H.Key })
	else
		local tt = by.TurnText
		local right = if by.Done then by.Done.x else W - pad
		local room = right - GAP - (tt.x + T.TurnW + GAP)
		table.insert(candidates, { x = tt.x + T.TurnW + GAP, y = by.Ring.y + (by.Ring.h - H.Key) / 2, w = math.min(H.ChipMaxW, room), h = H.Key })
		local midL = if zones then zones[1].x + zones[1].w + GAP else T.Rim + GAP
		local midR = if zones then zones[2].x - GAP else W - T.Rim - GAP
		local w = math.min(H.ChipMaxW, midR - midL)
		table.insert(candidates, { x = round((W - w) / 2), y = Hh - T.Rim - GAP - H.Key, w = w, h = H.Key })
	end
	for _, c in candidates do
		if c.w >= H.ChipMinW and clear(c) then
			L.chip = c
			break
		end
	end
	if L.chip then
		table.insert(blockers, L.chip)
	end

	-- Free gaps for table props: in each column, the vertical stretches 9 px clear of every element, the board and the notches.
	local B = {}
	for _, b in blockers do
		table.insert(B, b)
	end
	if notch then
		table.insert(B, notch.l)
		table.insert(B, notch.r)
	end
	if L.strip then
		table.insert(B, { x = 0, y = 0, w = W, h = L.strip.y + L.strip.h })
	end
	if zones and not notch then
		for _, z in zones do
			table.insert(B, z)
		end
	end
	local pad2 = pad
	local cols
	if land or mode == "wide" then
		cols = {
			{ pad2, board.x - T.TextGap },
			{ board.x + board.w + T.TextGap, W - pad2 },
			{
				if notch then math.max(board.x, notch.l.w + GAP) else board.x,
				if notch then math.min(board.x + board.w, W - notch.r.w - GAP) else board.x + board.w,
			},
		}
	elseif mode == "tall" then
		cols = { { notch.l.w + GAP, W - notch.r.w - GAP } }
	else
		cols = { { zones[1].x + zones[1].w + GAP, zones[2].x - GAP } }
	end
	local free = {}
	for ci, c in cols do
		local list = {}
		for _, b in B do
			if b.x < c[2] and b.x + b.w > c[1] then
				table.insert(list, b)
			end
		end
		table.sort(list, function(a, b)
			return a.y < b.y
		end)
		local cur = T.Rim + GAP
		local function take(a: number, b: number)
			if b - a >= T.ArtMin and c[2] - c[1] >= T.ArtMin then
				-- the gap above the board in the middle column of a landscape table is the board's own margin, not a gap for art
				if not (ci == 3 and land and b <= board.y + board.h) then
					table.insert(free, { x = c[1], y = a, w = c[2] - c[1], h = b - a, column = ci })
				end
			end
		end
		for _, b in list do
			if b.y - GAP > cur then
				take(cur, b.y - GAP)
			end
			cur = math.max(cur, b.y + b.h + GAP)
		end
		take(cur, Hh - T.Rim - GAP)
	end
	L.free = free
	return L
end

-- The audit the mockup runs on every frame, on a `compute` result and the texts for `ctx` (see textFor): returns
-- { overlaps = { "A/B" }, minGap, textGap, inNotch, small = { names }, tooWide = { names }, clipped = { names }, bigEmpty }.
function TableLayout.audit(L, ctx: any)
	local real = {}
	for _, e in L.items do
		table.insert(real, { name = e.name, kind = e.kind, r = L.hitOf(e) })
	end
	table.insert(real, { name = "Board", kind = "board", r = L.board })
	if L.chip then
		table.insert(real, { name = "Chip", kind = "chip", r = L.chip })
	end
	local out = { overlaps = {}, minGap = math.huge, textGap = math.huge, inNotch = {}, small = {}, tooWide = {}, clipped = {} }
	for i = 1, #real do
		for j = i + 1, #real do
			local a, b = real[i], real[j]
			if TableLayout.intersects(a.r, b.r) then
				table.insert(out.overlaps, a.name .. "/" .. b.name)
			end
			local g = TableLayout.gap(a.r, b.r)
			out.minGap = math.min(out.minGap, g)
			if (a.kind == "text" and b.kind == "board") or (b.kind == "text" and a.kind == "board") then
				out.textGap = math.min(out.textGap, g)
			end
		end
	end
	local W, Hh = L.safe.w, L.safe.h
	local blocks = {}
	if L.notch then
		table.insert(blocks, L.notch.l)
		table.insert(blocks, L.notch.r)
	end
	if L.zones then
		for _, z in L.zones do
			table.insert(blocks, z)
		end
	end
	for _, it in real do
		for _, z in blocks do
			if TableLayout.intersects(it.r, z) then
				table.insert(out.inNotch, it.name)
				break
			end
		end
		local r = it.r
		if r.x < 0 or r.y < 0 or r.x + r.w > W or r.y + r.h > Hh then
			table.insert(out.clipped, it.name)
		end
	end
	for _, e in L.items do
		if e.kind == "key" or e.kind == "pad" then
			local r = L.hitOf(e)
			if math.max(r.w, e.w) < Config.UIKit.MinTap or math.max(r.h, e.h) < Config.UIKit.MinTap then
				table.insert(out.small, e.name)
			end
		elseif e.kind == "text" and ctx then
			local text = TableLayout.textFor(L, e.name, ctx)
			local lines = string.split(text, "\n")
			local widest = 0
			for _, line in lines do
				widest = math.max(widest, #line)
			end
			if text ~= "" and (widest * T.CharW > e.w + 0.5 or #lines * T.LineH > e.h + 0.5) then
				table.insert(out.tooWide, e.name)
			end
		end
	end
	out.bigEmpty = TableLayout.biggestEmpty(L)
	return out
end

-- The side of the largest square with no element, notch or engine zone in it once every free gap counts as filled with art.
function TableLayout.biggestEmpty(L): number
	local W, Hh = L.safe.w, L.safe.h
	local R = {}
	for _, e in L.items do
		table.insert(R, L.hitOf(e))
	end
	table.insert(R, L.board)
	if L.chip then
		table.insert(R, L.chip)
	end
	for _, f in L.free do
		table.insert(R, f)
	end
	if L.zones then
		for _, z in L.zones do
			table.insert(R, z)
		end
	end
	if L.notch then
		table.insert(R, L.notch.l)
		table.insert(R, L.notch.r)
	end
	local rim = T.Rim
	local worst = 0
	for s = 69, 300, 3 do
		local found = false
		local x = rim
		while x + s <= W - rim and not found do
			local y = rim
			while y + s <= Hh - rim and not found do
				local q = { x = x, y = y, w = s, h = s }
				local hit = false
				for _, b in R do
					if TableLayout.intersects(q, b) then
						hit = true
						break
					end
				end
				if not hit then
					found = true
				end
				y += 12
			end
			x += 12
		end
		if found then
			worst = s
		else
			break
		end
	end
	return worst
end

return TableLayout
