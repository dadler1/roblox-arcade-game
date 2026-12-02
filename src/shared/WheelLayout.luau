--!nonstrict
-- The prize wheel menu's layout, as numbers (card wheel-engaging). Pure: it returns named rectangles in
-- screen pixels for one view of one device, so Menus/WheelMenu size their frames from it and a Lune spec
-- (tests/specs/wheellayout.spec.luau) can run the overlap audit on the same rectangles.
-- The numbers are the card's layout map (docs/ui/wheel-engaging.md): every region tiles its parent with a gap
-- of 8 or more, and the only overlaps are the declared layers (`intended`).
--
-- `safe` is the screen less the top bar: phone landscape 750x323, phone portrait 401x720, tablet 1375x974.
-- Views: "list" (four wheel cabinets: the three ticket wheels and the season wheel), "spin" (the wheel turning, with the featured strip) and "reveal" (the
-- prize card beside or under the wheel, and the way out).

local Config = require(script.Parent.Config)
local WindowLayout = require(script.Parent.WindowLayout)

local WheelLayout = {}

local RARITIES = { "Common", "Rare", "Epic", "Legendary" }

-- Per device class sizes (px). short = phone landscape, narrow = phone portrait, wide = tablet and desktop.
WheelLayout.Sizes = {
	short = {
		pie = 72, -- R-0056: four cabinets in 710 px (was 96 with three)
		disc = 32, -- the chips are pictures here, not taps: the pie and Odds open the prize list
		chipW = 32,
		chipGap = 4,
		cabGap = 8,
		pct = 16,
		spinH = 44,
		spinText = 24, -- the word Spin: one line (a 44 px button scales a TextScaled word to 32 px, which the audit reads as a wrap)
		odds = 64,
		oddsText = 16, -- the word alone: no icon in 64 px
		soonText = 16,
		wheel = 200,
		stripDisc = 48,
		stripW = 56,
		art = 92,
		name = 20,
		gap = 8,
		sideMax = 330,
	},
	narrow = {
		pie = 92,
		disc = 42,
		chipW = 50,
		cabGap = 8,
		soonText = 20,
		pct = 16,
		spinH = 44,
		spinText = 24,
		odds = 90,
		wheel = 280,
		stripDisc = 52,
		stripW = 60,
		art = 96,
		name = 20,
		gap = 8,
		sideMax = 345,
	},
	wide = {
		pie = 208,
		disc = 42,
		chipW = 46,
		cabGap = 12,
		soonText = 20,
		pct = 20,
		spinH = 52,
		spinText = 28,
		odds = 88,
		wheel = 440,
		stripDisc = 72,
		stripW = 80,
		art = 200, -- centred on top of the reveal card (R-0061): spare tablet room goes to the prize
		name = 26,
		listName = 20, -- the cabinet's name beside the cost stub in a 212 px row
		gap = 8,
		sideMax = 360,
	},
}

-- The wheel list holds one cabinet per ticket wheel and one for the season wheel (WheelRules.listed).
WheelLayout.Cabinets = #Config.Wheels + 1
WheelLayout.CabPad = 8
WheelLayout.NameRow = 32 -- the tablet cabinet's name and cost row
-- The phone held sideways: the name row, then the pie beside the cost and chips. `tight` is for a screen under 750 px wide:
-- the narrower Odds, the smallest slot that holds the goal bar's ticket and number, the padding that wins that slot, a
-- button's side padding and a letter's width in text sizes.
WheelLayout.Short = { nameH = 24, nameGap = 6, block = 100, stubGap = 4, tight = { odds = 60, slot = 63, pad = 6, buttonPad = 10, em = 0.6 } }
WheelLayout.StarIcon = 20 -- the season cabinet's star beside its name
-- A shut cabinet: the fill and the trim fade, a veil dims the pie and the chips to 60%, and a lock badge sits on the pie.
WheelLayout.Shut = { fill = 0.5, trim = 0.5, veil = 0.6, lock = 24 }
-- The name label's width beside the star on the phone held sideways (a wide 0.55 em a letter).
function WheelLayout.nameWidth(text: string, size: number): number
	return math.ceil(#text * 0.55 * size) + 2
end

-- The wheel list's finish at every size (ticket ui-art-and-content, R-0039, UI-14): a neon rim in the tier colour, the ink band, a hub
-- and a gloss sheen, all drawn in code. Pegs, dividers and a featured prize on each wide arc only from `PegsFrom` px up (the wide list,
-- 208); the small pies stay clean. The rarity chips are on every cabinet (Daniel, 2026-11-18: the shimmer shows at every size); the
-- phone held sideways has them as pictures in a 2 x 2 grid beside the pie without the percentages, which are one tap away behind the
-- pie or the Odds button and shown before any spin.
WheelLayout.Finish = {
	PegsFrom = 100, -- px: a wheel this big or bigger gets pegs, dividers and prize discs (the reveal wheel's look)
	HubSize = 0.16, -- of the wheel: the gold hub (the reveal wheel's)
	SheenSize = 0.62, -- of the wheel: the gloss ellipse's width...
	SheenHeight = 0.22, -- ...and its height, in the upper left of the face
	SheenTransparency = 0.78,
	RimEdge = 3, -- px: the tier-colour edge on the cabinet and the rim
}
function WheelLayout.fullWheel(pie: number): boolean
	return pie >= WheelLayout.Finish.PegsFrom
end
function WheelLayout.chipsShown(_mode: string): boolean
	return true
end
-- The phone held sideways (short) carries no percentage under its chips: its chip is the disc alone.
function WheelLayout.chipPercent(mode: string): boolean
	return mode ~= "short"
end

-- The spacing scale of the menu (px): inside a chip 4, between regions 8, inside a card 12, between a card and its buttons 12,
-- between the wheel and its column 16. Nothing else is used as a margin.
WheelLayout.Space = { chip = 4, region = 8, card = 12, cardGap = 12, wheelGap = 16 }

-- Where the prizes sit on the spin wheel (fractions of its size): one ring radius for every chip, set outward so the shape reads
-- as a wheel, with the chips clear of the pegs (0.465, on the dark rim band that is 0.07 wide) and of each other (an 18 degree wedge at this radius is 0.118 wide).
WheelLayout.Ring = { chipRadius = 0.345, chipSize = 0.084, pegRadius = 0.465, rimWidth = 0.07 }

WheelLayout.Panel = { maxW = 960, maxH = 640 } -- the window's cap; its size is WindowLayout.size (the screen less 8 px at the sides, 16 above and below)
WheelLayout.NarrowMaxH = 720 -- a phone held upright takes the height it has, so the fourth cabinet shows 84 px under the other three (R-0056)
function WheelLayout.panelMax(safe: { w: number, h: number }): (number, number)
	local P = WheelLayout.Panel
	return P.maxW, if WheelLayout.mode(safe) == "narrow" then WheelLayout.NarrowMaxH else P.maxH
end
WheelLayout.Pad = 12 -- panel padding
-- The spin and reveal window takes the size of its content (R-0061; docs/ui/gate-panel-fixes.md): `RevealClear` is the room
-- kept inside the body around the wheel and under the last button.
WheelLayout.RevealClear = 12
WheelLayout.RevealPad = 8 -- px: the card's padding on a screen too low for the usual 12
-- The wheel window is UI.window (card dc8431): the tilted title tab, the ticket stub and the plus beside the red Close, and the body
-- WindowLayout.BodyTop under the top of the content. The old title plate and its marquee bulbs are gone.
WheelLayout.HeaderH = WindowLayout.BodyTop -- the header row: the 44 px Close and 8 px under it
WheelLayout.CloseInset = 0 -- px: the X sits in the content's own corner (UI.window passes inset 0; the panel already pads 12)
WheelLayout.Gap = 8 -- between regions
function WheelLayout.skipLeft(mode: string): boolean
	return mode == "short" -- on a phone held sideways the right half of the column lies next to the touch jump button (R-0074 risk 3)
end
WheelLayout.SkipGap = 12 -- between the prize strip and the Skip button of the claw view
WheelLayout.Tap = 44 -- the smallest tap target
WheelLayout.CloseSize = 44
WheelLayout.StubSize = { w = 112, h = 36 } -- the header's ticket stub (title size)
-- The reveal's shelf line ("Pets 0/58"): a kind glyph, a gap and the count label, which takes the rest of the row. `ShelfCharEm` is a
-- character's width in text sizes, measured from the review (81 px for "Pets 0/58" at 20 px); `ShelfLongest` is the longest line.
WheelLayout.ShelfGlyph = 20
WheelLayout.ShelfGap = 8
WheelLayout.ShelfTextSize = 20
WheelLayout.ShelfCharEm = 0.45
WheelLayout.ShelfLongest = "Emotes 12/40"
function WheelLayout.shelfLabelWidth(rowW: number): number
	return rowW - WheelLayout.ShelfGlyph - WheelLayout.ShelfGap
end
function WheelLayout.shelfTextWidth(text: string, size: number?): number
	return #text * WheelLayout.ShelfCharEm * (size or WheelLayout.ShelfTextSize)
end

-- The goal bar of a wheel you cannot afford yet (a ticket and "N more"), in the slot where Spin would be (LB2, studio run 2 finding 3).
-- The label gets a box as wide as its text needs (`em` text sizes a character, a wide estimate: Fredoka measures about 0.54), so the
-- text is never wider than its box; its size steps down from `size` to the smallest text size when the slot is narrow.
WheelLayout.Goal = { icon = 20, gap = 6, edge = 4, em = 0.55, h = 24, size = 20 }
-- Returns the text size, the box width and the text to show: the number alone when "N more" does not fit at the smallest size.
function WheelLayout.goalLabel(slotW: number, text: string): (number, number, string)
	local G = WheelLayout.Goal
	local room = slotW - G.icon - G.gap - 2 * G.edge
	local function fit(words: string): (number, number)
		local size = G.size
		while size > Config.UIKit.MinText and math.ceil(#words * G.em * size) + 2 > room do
			size -= 1
		end
		return size, math.ceil(#words * G.em * size) + 2
	end
	local size, width = fit(text)
	local number = string.match(text, "^(.-) more$")
	if width > room and number then
		text = number
		size, width = fit(text)
	end
	return size, width, text
end

WheelLayout.MiniStub = { w = 88, h = 30 } -- a cabinet's cost stub
WheelLayout.MicroStub = Config.UIKit.Stubs.micro -- the cost stub on a phone held sideways (the column is a little narrower)
WheelLayout.PipsSize = { w = 23, h = 6 } -- the rarity pips badge on a chip's corner

function WheelLayout.mode(safe: { w: number, h: number }): string
	if safe.h < 500 - 58 then
		return "short" -- the viewport is under 500 tall (UIKit.CompactHeight): 381 less the top bar is 323
	elseif safe.w < 600 then
		return "narrow"
	end
	return "wide"
end

type Rect = {
	name: string,
	parent: string?,
	x: number,
	y: number,
	w: number,
	h: number,
	kind: string?,
	intended: string?,
	scroll: boolean?, -- a vertical scrolling frame
	contentH: number?, -- ...and the height of its content
}

local function add(list: { Rect }, name: string, parent: string?, x: number, y: number, w: number, h: number, kind: string?, intended: string?)
	table.insert(list, { name = name, parent = parent, x = x, y = y, w = w, h = h, kind = kind, intended = intended })
	return list[#list]
end

-- The reveal card's height at a card padding `pad`, with or without the perk line; `art` replaces the mode's art size.
function WheelLayout.cardHeight(mode: string, perk: boolean?, pad: number?, art: number?): number
	local S = WheelLayout.Sizes[mode]
	local p = pad or WheelLayout.Space.card
	local lineH = if mode == "wide" then 34 else 24
	local nameH = if mode == "wide" then 40 else 32
	local textH = 22 + 4 + nameH + 4 + lineH + (if perk then 4 + 28 else 0) -- rarity, name, shelf and the 28 px perk pill
	if mode == "wide" then
		return (art or S.art) + WheelLayout.Space.card + textH + 2 * p -- the art on top of the words
	end
	return math.max(S.art, textH) + 2 * p
end

local function buttonsHeight(mode: string): number
	if mode == "narrow" then
		return 2 * WheelLayout.Tap + WheelLayout.Gap
	end
	return if mode == "wide" then WheelLayout.Sizes.wide.spinH else WheelLayout.Tap
end

-- The window of the spin and the reveal (one size for both, so it never resizes): the wheel beside the column, or above it on
-- a phone held upright, with `opts.perk` when the prize has a perk line. Returns w and h.
function WheelLayout.spinPanel(safe: { w: number, h: number }, opts: any?): (number, number)
	local mode = WheelLayout.mode(safe)
	local S = WheelLayout.Sizes[mode]
	local availW, availH = WindowLayout.size(safe.w, safe.h, WheelLayout.panelMax(safe))
	local pad, clear = WheelLayout.Pad, WheelLayout.RevealClear
	local chrome = 2 * pad + WindowLayout.BodyTop
	if mode == "narrow" then
		local below = WheelLayout.Space.wheelGap + WheelLayout.cardHeight(mode, opts and opts.perk) + WheelLayout.Space.cardGap
		return availW, math.min(availH, chrome + S.wheel + below + buttonsHeight(mode))
	end
	local w = 2 * (pad + clear) + S.wheel + WheelLayout.Space.wheelGap + S.sideMax
	return math.min(availW, w), math.min(availH, chrome + S.wheel + clear)
end

-- The panel and its standing regions: the header row (tab, stub, plus, Close) and the body under it. `view` "spin" or
-- "reveal" takes the content's size; the list takes the window family's.
function WheelLayout.frame(safe: { w: number, h: number }, view: string?, opts: any?)
	local w, h = WindowLayout.size(safe.w, safe.h, WheelLayout.panelMax(safe))
	if view == "spin" or view == "reveal" then
		w, h = WheelLayout.spinPanel(safe, opts)
	end
	local panel = { x = (safe.w - w) / 2, y = (safe.h - h) / 2, w = w, h = h }
	local pad = WheelLayout.Pad
	local header = { x = panel.x + pad, y = panel.y + pad, w = w - 2 * pad, h = WheelLayout.HeaderH }
	local body = { x = header.x, y = header.y + header.h, w = header.w, h = h - 2 * pad - header.h }
	return panel, header, body
end

-- The width the header leaves for the title tab, and the width UI.window must keep free at the right (`rightReserve`): the stub and the
-- plus beside Close, each with its gap. `headerW` is the header's width.
function WheelLayout.rightReserve(showStub: boolean, showPlus: boolean): number
	local reserve = 0
	if showStub then
		reserve += WheelLayout.StubSize.w + WheelLayout.Gap
		if showPlus then
			reserve += WheelLayout.Tap + WheelLayout.Gap
		end
	end
	return reserve
end

function WheelLayout.tabMax(headerW: number, rightReserve: number): number
	return headerW - WheelLayout.CloseSize - WheelLayout.Gap - rightReserve - WindowLayout.TitleX - WindowLayout.ClusterGap
end

-- A message in the title tab (a refusal) as the words that fit the tab at its smallest type: `variants` run from the long form to the short one
-- and the answer is the first whose tab (text plus both pads at TitleSizeSmall) is no wider than `maxTabW`; the last one when none fits.
function WheelLayout.fitMessage(variants: { string }, maxTabW: number): string
	for _, text in variants do
		if WheelLayout.shelfTextWidth(text, WindowLayout.TitleSizeSmall) + WindowLayout.TitlePadX * 2 <= maxTabW then
			return text
		end
	end
	return variants[#variants]
end

-- The pick meter's block on a tablet or desktop: Config.Pity.UI.BlockHWide high at the top of the body, BlockGap above the cards.
-- Returns the room left for the cards and the height a card keeps for its luck line.
local function underBlock(rects, body, S): ({ x: number, y: number, w: number, h: number }, number)
	local U = Config.Pity.UI
	add(rects, "Meter", "Body", body.x, body.y, body.w, U.BlockHWide, "bg")
	local taken = U.BlockHWide + U.BlockGap
	return { x = body.x, y = body.y + taken, w = body.w, h = body.h - taken }, U.LuckH + S.cabGap
end

-- `opts`: tickets (a stub in the header; default true: the header drops it on a phone held upright while the wheel
-- turns so the wheel's name fits), perk (the reveal card shows a perk line), shut (list: { [cabinet index] = true } for the shut
-- cabinets, which have a "Coming soon" slot for Spin and a lock badge), meter (the list shows the pick meter: on a tablet or desktop
-- a block over the cards; a phone held sideways has it in the header and a phone held upright in its scroll).
function WheelLayout.compute(safe: { w: number, h: number }, view: string, opts: any?)
	opts = opts or {}
	local frameMode = WheelLayout.mode(safe) -- the device's mode: it sizes the panel and the header
	local gap = WheelLayout.Gap
	local panel, header, body = WheelLayout.frame(safe, view, opts)
	local mode, S = frameMode, WheelLayout.Sizes[frameMode]
	local rects: { Rect } = {}
	add(rects, "Panel", nil, panel.x, panel.y, panel.w, panel.h, "bg")
	local headerRect = add(rects, "Header", "Panel", header.x, header.y, header.w, header.h, nil)
	local close = WheelLayout.CloseSize
	add(rects, "Close", "Header", header.x + header.w - WheelLayout.CloseInset - close, header.y + WheelLayout.CloseInset, close, close, "button")
	local right = header.x + header.w - WheelLayout.CloseInset - close - gap
	local showStub = opts.tickets ~= false and not (frameMode == "narrow" and view ~= "list")
	if showStub then
		local st = WheelLayout.StubSize
		add(rects, "Stub", "Header", right - st.w, header.y + (close - st.h) / 2, st.w, st.h, "bg")
		right -= st.w + gap
		-- The plus beside the balance: opens the Robux ticket shop (the wheel list only: a spin in progress and a prize reveal
		-- carry none, so a paid-random win never leads straight to the shop). Hidden for players whose purchases are restricted.
		if view == "list" and opts.plus ~= false then
			local size = WheelLayout.Tap
			add(rects, "Plus", "Header", right - size, header.y + (close - size) / 2, size, size, "button")
			right -= size + gap
		end
	end
	-- the tilted title tab: as wide as the space before the cluster at the right, less the cluster gap (UI.titleTab shrinks its type to fit)
	local tabX = header.x + WindowLayout.TitleX
	add(rects, "Title", "Header", tabX, header.y + WindowLayout.TitleY, right - WindowLayout.ClusterGap - tabX, WindowLayout.TitleHeight, "bg")
	add(rects, "Body", "Panel", body.x, body.y, body.w, body.h, nil)
	rects[#rects].kind = nil

	local cardPad = WheelLayout.Space.card
	if view == "list" then
		local room, extra = body, 0
		if opts.meter and frameMode == "wide" then
			room, extra = underBlock(rects, body, S)
		end
		mode, S = WheelLayout.listFit(frameMode, room, extra) -- the list may take another mode than the device's
		WheelLayout._list(rects, room, mode, S, opts.shut or {}, room ~= body)
	else
		cardPad = WheelLayout._spin(rects, body, mode, S, view == "reveal", opts)
	end
	return { mode = mode, frameMode = frameMode, sizes = S, panel = panel, header = headerRect, body = body, rects = rects, cardPad = cardPad }
end

-- The width the word Spin needs in its button at a text size (10 px padding a side).
function WheelLayout.spinWordWidth(size: number): number
	local tight = WheelLayout.Short.tight
	return 4 * tight.em * size + 2 * tight.buttonPad
end

-- The list's sizes for this body, as the mode and a Sizes table. The art follows the cabinet, which follows the body:
-- the tablet's pie shrinks on a low body and, when the four tap chips no longer fit side by side, the cabinets stack as on a
-- phone held upright. On a phone held sideways the pie leaves the chip grid its width, and a low screen closes the gap
-- under the name. Cabinets too narrow for the buttons get a narrower Odds, a smaller Spin word and, on the narrowest,
-- less padding (`cabPad`). The phone's card is Config.Pity.UI.CardShortH high: the room over its parts goes above the buttons.
-- `extra` is the height a tablet card keeps free under its parts (the luck line), taken from the pie.
function WheelLayout.listFit(mode: string, body: { w: number, h: number }, extra: number?): (string, any)
	local S = table.clone(WheelLayout.Sizes[mode])
	S.cabPad = WheelLayout.CabPad
	S.listGap = if mode == "wide" then Config.Pity.UI.CardGapWide else WheelLayout.Gap -- between two cards
	if mode == "narrow" then
		return mode, S
	end
	local gap, pad = WheelLayout.Gap, WheelLayout.CabPad
	local n = WheelLayout.Cabinets
	local iw = (body.w - (n - 1) * S.listGap) / n - 2 * pad
	if mode == "wide" then
		if iw < 4 * S.chipW + 3 * gap then -- the four tap chips stay 8 px apart
			return WheelLayout.listFit("narrow", body)
		end
		local rest = 2 * pad + WheelLayout.NameRow + S.disc + 4 + S.pct + S.spinH + 3 * S.cabGap
		S.pie = math.floor(math.min(S.pie, body.h - rest - (extra or 0)))
	else
		local short = WheelLayout.Short
		local tight = short.tight
		-- Spin at its largest word beside Odds does not fit: Odds narrows to its word and the Spin word follows its slot.
		if iw - gap - S.odds < WheelLayout.spinWordWidth(S.spinText) then
			S.odds = tight.odds
			if iw - gap - S.odds < tight.slot then
				S.cabPad = tight.pad
				iw += 2 * (pad - tight.pad)
				pad = tight.pad
			end
			S.spinText = math.min(S.spinText, math.floor((iw - gap - S.odds - 2 * tight.buttonPad) / (4 * tight.em)))
		end
		S.pie = math.min(S.pie, math.floor(iw - gap - (2 * S.chipW + S.chipGap)))
		local full = 2 * pad + short.nameH + short.nameGap + short.block + S.cabGap + S.spinH
		S.nameGap = math.clamp(short.nameGap - (full - body.h), 2, short.nameGap)
		local parts = 2 * pad + short.nameH + S.nameGap + short.block + S.spinH
		S.cabGap = math.max(S.cabGap, math.min(Config.Pity.UI.CardShortH, body.h) - parts)
	end
	return mode, S
end

-- The cabinets (WheelLayout.Cabinets of them): side by side on a phone held sideways and on a tablet, stacked on a phone held
-- upright, where they scroll up and down when they are taller than the body.
-- `fromTop`: the cards start at the room's top (under the meter's block) and are not centred in it.
function WheelLayout._list(rects, body, mode, S, shut, fromTop: boolean?)
	local gap = S.listGap
	local pad = S.cabPad
	local n = WheelLayout.Cabinets
	local short = WheelLayout.Short
	local chipH = S.disc + (if WheelLayout.chipPercent(mode) then 4 + S.pct else 0)
	local stacked = mode == "narrow"
	local cabW, cabH
	if stacked then
		cabW, cabH = body.w, 2 * pad + WheelLayout.MiniStub.h + S.gap + chipH + S.cabGap + S.spinH
	else
		cabW = (body.w - (n - 1) * gap) / n
		if mode == "short" then
			-- the name row, the pie beside the cost and the 2 x 2 chips, the buttons
			cabH = math.min(body.h, 2 * pad + short.nameH + S.nameGap + short.block + S.cabGap + S.spinH)
		else
			cabH = math.min(body.h, 2 * pad + S.pie + WheelLayout.NameRow + chipH + S.spinH + 3 * S.cabGap)
		end
	end
	local contentH = if stacked then n * cabH + (n - 1) * gap else cabH
	local view = add(rects, "Cabinets", "Body", body.x, body.y, body.w, body.h, nil)
	if contentH > view.h then
		view.scroll = true
		view.contentH = contentH
	end
	local top = body.y + (if fromTop then 0 else math.max(0, (body.h - contentH) / 2))
	for i = 1, n do
		local cx = if stacked then body.x else body.x + (i - 1) * (cabW + gap)
		local cy = if stacked then top + (i - 1) * (cabH + gap) else top
		local cab = "Cab" .. i
		add(rects, cab, "Cabinets", cx, cy, cabW, cabH, "bg")
		local ix, iy, iw = cx + pad, cy + pad, cabW - 2 * pad
		local pieY = iy
		local columnX, columnW = 0, 0
		if mode == "short" then
			add(rects, "Name" .. i, cab, ix, iy, iw, short.nameH, "text")
			local blockY = iy + short.nameH + S.nameGap
			pieY = blockY + (short.block - S.pie) / 2
			add(rects, "Pie" .. i, cab, ix, pieY, S.pie, S.pie, "image")
			columnX, columnW = ix + S.pie + gap, iw - S.pie - gap
			local stubW = math.min(WheelLayout.MicroStub.w, columnW)
			add(rects, "Stub" .. i, cab, columnX + (columnW - stubW) / 2, blockY, stubW, WheelLayout.MicroStub.h, "bg")
		elseif mode == "narrow" then
			add(rects, "Pie" .. i, cab, ix, iy, S.pie, S.pie, "image")
			local mx = ix + S.pie + gap
			local ms = WheelLayout.MiniStub
			add(rects, "Stub" .. i, cab, ix + iw - ms.w, iy, ms.w, ms.h, "bg")
			add(rects, "Name" .. i, cab, mx, iy, ix + iw - ms.w - gap - mx, ms.h, "text")
		else
			add(rects, "Pie" .. i, cab, ix + (iw - S.pie) / 2, iy, S.pie, S.pie, "image")
			local ms = WheelLayout.MiniStub
			local metaY = iy + S.pie + S.cabGap
			add(rects, "Stub" .. i, cab, ix + iw - ms.w, metaY, ms.w, ms.h, "bg")
			add(rects, "Name" .. i, cab, ix, metaY, iw - ms.w - gap, WheelLayout.NameRow, "text")
		end
		if shut[i] then
			local badge = WheelLayout.Shut.lock
			local pieX = if mode == "wide" then ix + (iw - S.pie) / 2 else ix
			add(rects, "Lock" .. i, "Pie" .. i, pieX + S.pie - badge, pieY, badge, badge, "image", "lock badge on the pie corner")
		end
		-- the chips
		local chipX, chipY, rowW = ix, 0, iw
		if mode == "narrow" then
			chipX = ix + S.pie + gap
			rowW = iw - S.pie - gap
			chipY = iy + WheelLayout.MiniStub.h + S.gap
		elseif mode == "wide" then
			chipY = iy + S.pie + 2 * S.cabGap + WheelLayout.NameRow
		end
		local spaceW = (rowW - 4 * S.chipW) / 3
		for k, rarity in RARITIES do
			local cx2, cy2 = chipX + (k - 1) * (S.chipW + spaceW), chipY
			local kind = "button"
			if mode == "short" then
				-- pictures in a 2 x 2 grid, centred in the column under the cost stub
				local gridX = columnX + (columnW - (2 * S.chipW + S.chipGap)) / 2
				cx2 = gridX + ((k - 1) % 2) * (S.chipW + S.chipGap)
				cy2 = iy + short.nameH + S.nameGap + WheelLayout.MicroStub.h + short.stubGap + ((k - 1) // 2) * (chipH + S.chipGap)
				kind = "image"
			end
			local chip = "Chip" .. i .. rarity
			add(rects, chip, cab, cx2, cy2, S.chipW, chipH, kind)
			add(rects, chip .. "Disc", chip, cx2 + (S.chipW - S.disc) / 2, cy2, S.disc, S.disc, "image")
			-- the pips badge sits on the disc's lower edge; the picture chip ends at that edge, so its badge is inside
			local pipsY = cy2 + S.disc - (if mode == "short" then WheelLayout.PipsSize.h else WheelLayout.PipsSize.h / 2)
			add(
				rects,
				chip .. "Pips",
				chip,
				cx2 + (S.chipW - WheelLayout.PipsSize.w) / 2,
				pipsY,
				WheelLayout.PipsSize.w,
				WheelLayout.PipsSize.h,
				"image",
				"rarity pips badge on the chip corner"
			)
			if WheelLayout.chipPercent(mode) then
				add(rects, chip .. "Pct", chip, cx2, cy2 + S.disc + 4, S.chipW, S.pct, "text")
			end
		end
		-- the button row: a shut cabinet has the "Coming soon" slot in Spin's place
		local by = cy + cabH - pad - S.spinH
		add(rects, (if shut[i] then "Soon" else "Spin") .. i, cab, ix, by, iw - S.odds - gap, S.spinH, "button")
		add(rects, "Odds" .. i, cab, ix + iw - S.odds, by, S.odds, S.spinH, "button")
	end
end

-- The wheel and, beside or under it, the featured strip (spin) or the prize card with the way out (reveal).
function WheelLayout._spin(rects, body, mode, S, reveal, opts): number
	local gap = WheelLayout.Gap
	local clear = WheelLayout.RevealClear
	local wheel
	if mode == "narrow" then
		local below = WheelLayout.Space.wheelGap + WheelLayout.cardHeight(mode, opts.perk) + WheelLayout.Space.cardGap + buttonsHeight(mode)
		wheel = math.min(S.wheel, body.w, body.h - below)
	else
		wheel = math.min(S.wheel, body.h - clear, body.w)
	end
	-- The wheel and its column are one group, centred in the body with equal margins either side (a phone held upright
	-- stacks them, centred across). The column is only as wide as its content needs: a card 450 px wide would leave the
	-- wheel stranded at one edge with a lonely gap.
	local wx, wy, side
	local gapWheel = WheelLayout.Space.wheelGap
	if mode == "narrow" then
		local sideH = body.h - wheel - gapWheel
		wx, wy = body.x + (body.w - wheel) / 2, body.y
		side = { x = body.x, y = body.y + wheel + gapWheel, w = body.w, h = sideH }
	else
		local sideW = math.min(S.sideMax, body.w - wheel - gapWheel)
		local groupW = wheel + gapWheel + sideW
		local left = body.x + (body.w - groupW) / 2
		wx, wy = left, body.y
		local sideH = wheel
		if reveal then
			-- a perk card on a very low screen may be a little higher than the wheel: the column takes the clear room under it
			local block = WheelLayout.cardHeight(mode, opts.perk) + WheelLayout.Space.cardGap + buttonsHeight(mode)
			sideH = math.max(wheel, math.min(block, body.h))
		end
		side = { x = left + wheel + gapWheel, y = body.y, w = sideW, h = sideH }
	end
	add(rects, "Wheel", "Body", wx, wy, wheel, wheel, "image")
	add(rects, "Pointer", "Wheel", wx + wheel / 2 - 10, wy, 20, 26, "image", "wheel art: parts of one object")
	add(rects, "Hub", "Wheel", wx + wheel * 0.4, wy + wheel * 0.4, wheel * 0.2, wheel * 0.2, "image", "wheel art: parts of one object")
	add(rects, "SideColumn", "Body", side.x, side.y, side.w, side.h, nil)
	if not reveal then
		local chipH = S.stripDisc + 4 + S.pct
		local rowW = 4 * S.stripW + 3 * gap
		-- The claw view's Skip (R-0074): half the column wide, right-aligned, WheelLayout.SkipGap under the strip. The strip and Skip are one
		-- block, centred in the column.
		local skipH = if mode == "wide" then S.spinH else WheelLayout.Tap
		local blockH = chipH + WheelLayout.SkipGap + skipH
		local sx = side.x + (side.w - rowW) / 2
		local sy = side.y + (side.h - blockH) / 2
		for k, rarity in RARITIES do
			local cx = sx + (k - 1) * (S.stripW + gap)
			local chip = "Strip" .. rarity
			add(rects, chip, "SideColumn", cx, sy, S.stripW, chipH, "button")
			add(rects, chip .. "Disc", chip, cx + (S.stripW - S.stripDisc) / 2, sy, S.stripDisc, S.stripDisc, "image")
			add(
				rects,
				chip .. "Pips",
				chip,
				cx + (S.stripW - WheelLayout.PipsSize.w) / 2,
				sy + S.stripDisc - WheelLayout.PipsSize.h / 2,
				WheelLayout.PipsSize.w,
				WheelLayout.PipsSize.h,
				"image",
				"pips badge on the chip corner"
			)
			add(rects, chip .. "Pct", chip, cx, sy + S.stripDisc + 4, S.stripW, S.pct, "text")
		end
		local skipW = (side.w - gap) / 2
		add(
			rects,
			"Skip",
			"SideColumn",
			if WheelLayout.skipLeft(mode) then side.x else side.x + side.w - skipW,
			sy + chipH + WheelLayout.SkipGap,
			skipW,
			skipH,
			"button"
		)
		return WheelLayout.Space.card
	end
	-- Reveal: the card and the way out are one block, centred in the column, with a 12 px gap between them.
	local tap = if mode == "wide" then S.spinH else WheelLayout.Tap
	local stacked = mode == "narrow"
	local buttonsH = buttonsHeight(mode)
	local cardPad = WheelLayout.Space.card
	local art = S.art
	if mode == "wide" then
		-- a low tablet screen shrinks the prize art (never the words or the buttons)
		local rest = WheelLayout.cardHeight(mode, opts.perk, cardPad, 0) + WheelLayout.Space.cardGap + buttonsH
		art = math.min(S.art, side.h - rest, side.w - 2 * cardPad)
	elseif WheelLayout.cardHeight(mode, opts.perk) + WheelLayout.Space.cardGap + buttonsH > side.h then
		cardPad = WheelLayout.RevealPad
	end
	local lineH = if mode == "wide" then 34 else 24
	local nameH = if mode == "wide" then 40 else 32
	local rarH = 22
	local cardH = WheelLayout.cardHeight(mode, opts.perk, cardPad, art)
	local blockH = cardH + WheelLayout.Space.cardGap + buttonsH
	local top = side.y + math.max(0, (side.h - blockH) / 2)
	local card = add(rects, "Card", "SideColumn", side.x, top, side.w, cardH, "bg")
	local ax, ay = card.x + cardPad, card.y + cardPad
	local tx, tw
	if mode == "wide" then
		-- the art centred on top, the words across the card under it
		add(rects, "Art", "Card", card.x + (card.w - art) / 2, ay, art, art, "image")
		tx, tw = ax, card.w - 2 * cardPad
		ay += art + WheelLayout.Space.card
	else
		add(rects, "Art", "Card", ax, ay, S.art, S.art, "image")
		tx = ax + S.art + WheelLayout.Space.card
		tw = card.x + card.w - cardPad - tx
	end
	add(rects, "Rarity", "Card", tx, ay, tw, rarH, "text")
	add(rects, "ItemName", "Card", tx, ay + rarH + 4, tw, nameH, "text")
	add(rects, "Shelf", "Card", tx, ay + rarH + 4 + nameH + 4, tw, lineH, "text")
	local by = top + cardH + WheelLayout.Space.cardGap
	if stacked then
		add(rects, "Wheels", "SideColumn", side.x, by, side.w, tap, "button")
		add(rects, "Done", "SideColumn", side.x, by + tap + gap, side.w, tap, "button")
	else
		local half = (side.w - gap) / 2
		add(rects, "Done", "SideColumn", side.x, by, half, tap, "button")
		add(rects, "Wheels", "SideColumn", side.x + half + gap, by, half, tap, "button")
	end
	-- The burst covers the body for a moment (declared, transient, only in this view).
	add(rects, "FxLayer", "Body", body.x, body.y, body.w, body.h, "image", "reveal burst over the wheel and card")
	if opts.perk then
		-- a perk line under the shelf row, still inside the card's text column
		add(rects, "Perk", "Card", tx, ay + rarH + 4 + nameH + 4 + lineH + 4, tw, 28, "text")
	end
	return cardPad
end

return WheelLayout
