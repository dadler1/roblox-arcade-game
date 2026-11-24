--!nonstrict
-- The prize wheel menu's layout, as numbers (card wheel-engaging). Pure: it returns named rectangles in
-- screen pixels for one view of one device, so Menus/WheelMenu size their frames from it and a Lune spec
-- (tests/specs/wheellayout.spec.luau) can run the overlap audit on the same rectangles.
-- The numbers are the card's layout map (docs/ui/wheel-engaging.md): every region tiles its parent with a gap
-- of 8 or more, and the only overlaps are the declared layers (`intended`).
--
-- `safe` is the screen less the top bar: phone landscape 750x323, phone portrait 401x720, tablet 1375x974.
-- Views: "list" (three wheel cabinets), "spin" (the wheel turning, with the featured strip) and "reveal" (the
-- prize card beside or under the wheel, and the way out).

local Config = require(script.Parent.Config)
local WindowLayout = require(script.Parent.WindowLayout)

local WheelLayout = {}

local RARITIES = { "Common", "Rare", "Epic", "Legendary" }

-- Per device class sizes (px). short = phone landscape, narrow = phone portrait, wide = tablet and desktop.
WheelLayout.Sizes = {
	short = {
		pie = 96, -- Daniel, 2026-11-08 (ticket ui-art-and-content): the reveal wheel's finish at small size; the odds chips moved behind Odds
		disc = 40,
		chipW = 44,
		pct = 16,
		spinH = 44,
		spinText = 24, -- the word Spin: one line (a 44 px button scales a TextScaled word to 32 px, which the audit reads as a wrap)
		odds = 84,
		wheel = 204,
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
		pie = 240,
		disc = 58,
		chipW = 60,
		pct = 20,
		spinH = 52,
		spinText = 28,
		odds = 96,
		wheel = 440,
		stripDisc = 72,
		stripW = 80,
		art = 150,
		name = 26,
		gap = 8,
		sideMax = 440,
	},
}

-- The wheel list's finish at every size (ticket ui-art-and-content, R-0039, UI-14): a neon rim in the tier colour, the ink band, a hub
-- and a gloss sheen, all drawn in code. Pegs, dividers and a featured prize on each wide arc only from `PegsFrom` px up (the wide list,
-- 240); the small pies stay clean. The rarity chips are on every cabinet (Daniel, 2026-11-18: the shimmer shows at every size); the
-- phone held sideways has them in a 2 x 2 grid beside the pie without the percentages, which are one tap away behind the Odds
-- button and shown before any spin.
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
-- The phone held sideways (short) carries no percentage under its chips: its chip is the disc and 4 px.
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
WheelLayout.Pad = 12 -- panel padding
-- The wheel window is UI.window (card dc8431): the tilted title tab, the ticket stub and the plus beside the red Close, and the body
-- WindowLayout.BodyTop under the top of the content. The old title plate and its marquee bulbs are gone.
WheelLayout.HeaderH = WindowLayout.BodyTop -- the header row: the 44 px Close and 8 px under it
WheelLayout.CloseInset = 0 -- px: the X sits in the content's own corner (UI.window passes inset 0; the panel already pads 12)
WheelLayout.Gap = 8 -- between regions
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
function WheelLayout.goalLabel(slotW: number, text: string): (number, number)
	local G = WheelLayout.Goal
	local room = slotW - G.icon - G.gap - 2 * G.edge
	local size = G.size
	while size > Config.UIKit.MinText and math.ceil(#text * G.em * size) + 2 > room do
		size -= 1
	end
	return size, math.ceil(#text * G.em * size) + 2
end

WheelLayout.MiniStub = { w = 88, h = 30 } -- a cabinet's cost stub
WheelLayout.PipsSize = { w = 23, h = 6 } -- the rarity pips badge on a chip's corner

function WheelLayout.mode(safe: { w: number, h: number }): string
	if safe.h < 500 - 58 then
		return "short" -- the viewport is under 500 tall (UIKit.CompactHeight): 381 less the top bar is 323
	elseif safe.w < 600 then
		return "narrow"
	end
	return "wide"
end

type Rect = { name: string, parent: string?, x: number, y: number, w: number, h: number, kind: string?, intended: string? }

local function add(list: { Rect }, name: string, parent: string?, x: number, y: number, w: number, h: number, kind: string?, intended: string?)
	table.insert(list, { name = name, parent = parent, x = x, y = y, w = w, h = h, kind = kind, intended = intended })
	return list[#list]
end

-- The panel and its standing regions: the header row (tab, stub, plus, Close) and the body under it.
function WheelLayout.frame(safe: { w: number, h: number })
	local P = WheelLayout.Panel
	local w, h = WindowLayout.size(safe.w, safe.h, P.maxW, P.maxH)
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

-- `opts`: tickets (a stub in the header; default true: the header drops it on a phone held upright while the wheel
-- turns so the wheel's name fits), perk (the reveal card shows a perk line), short names are the spec's concern.
function WheelLayout.compute(safe: { w: number, h: number }, view: string, opts: any?)
	opts = opts or {}
	local mode = WheelLayout.mode(safe)
	local S = WheelLayout.Sizes[mode]
	local gap = WheelLayout.Gap
	local panel, header, body = WheelLayout.frame(safe)
	local rects: { Rect } = {}
	add(rects, "Panel", nil, panel.x, panel.y, panel.w, panel.h, "bg")
	local headerRect = add(rects, "Header", "Panel", header.x, header.y, header.w, header.h, nil)
	local close = WheelLayout.CloseSize
	add(rects, "Close", "Header", header.x + header.w - WheelLayout.CloseInset - close, header.y + WheelLayout.CloseInset, close, close, "button")
	local right = header.x + header.w - WheelLayout.CloseInset - close - gap
	local showStub = opts.tickets ~= false and not (mode == "narrow" and view ~= "list")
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

	if view == "list" then
		WheelLayout._list(rects, body, mode, S)
	else
		WheelLayout._spin(rects, body, mode, S, view == "reveal", opts)
	end
	return { mode = mode, sizes = S, panel = panel, header = headerRect, body = body, rects = rects }
end

-- Three cabinets: side by side on a phone held sideways and on a tablet, stacked on a phone held upright.
function WheelLayout._list(rects, body, mode, S)
	local gap = WheelLayout.Gap
	local pad = 8
	local cabW, cabH, step
	local stacked = mode == "narrow"
	if stacked then
		cabW, cabH = body.w, 2 * pad + WheelLayout.MiniStub.h + S.gap + (S.disc + 4 + S.pct) + S.gap + S.spinH
		step = cabH + gap
	else
		cabW = (body.w - 2 * gap) / 3
		if mode == "short" then
			-- the name and cost row, the pie with its 2 x 2 chips, the buttons
			cabH = math.min(body.h, 2 * pad + WheelLayout.MiniStub.h + WheelLayout.Space.chip + S.pie + S.gap + S.spinH)
		else
			cabH = math.min(body.h, S.pie + 8 + 32 + 8 + (S.disc + 4 + S.pct) + 8 + S.spinH + 2 * pad)
		end
		step = cabW + gap
	end
	local top = body.y + (if stacked then (body.h - (3 * cabH + 2 * gap)) / 2 else (body.h - cabH) / 2)
	for i = 1, 3 do
		local cx = if stacked then body.x else body.x + (i - 1) * step
		local cy = if stacked then top + (i - 1) * step else top
		local cab = "Cab" .. i
		add(rects, cab, "Body", cx, cy, cabW, cabH, "bg")
		local ix, iy, iw = cx + pad, cy + pad, cabW - 2 * pad
		local row1H
		if mode == "short" then
			-- name left and cost stub right on one row; under it the pie (left) and the 2 x 2 chips (right); buttons
			local ms = WheelLayout.MiniStub
			add(rects, "Name" .. i, cab, ix, iy, iw - ms.w - gap, ms.h, "text")
			add(rects, "Stub" .. i, cab, ix + iw - ms.w, iy, ms.w, ms.h, "bg")
			local pieY = iy + ms.h + WheelLayout.Space.chip
			add(rects, "Pie" .. i, cab, ix, pieY, S.pie, S.pie, "image")
			row1H = ms.h + WheelLayout.Space.chip + S.pie
		elseif mode == "narrow" then
			add(rects, "Pie" .. i, cab, ix, iy, S.pie, S.pie, "image")
			local mx = ix + S.pie + gap
			local ms = WheelLayout.MiniStub
			add(rects, "Stub" .. i, cab, ix + iw - ms.w, iy, ms.w, ms.h, "bg")
			add(rects, "Name" .. i, cab, mx, iy, ix + iw - ms.w - gap - mx, ms.h, "text")
			row1H = S.pie
		else
			add(rects, "Pie" .. i, cab, ix + (iw - S.pie) / 2, iy, S.pie, S.pie, "image")
			local ms = WheelLayout.MiniStub
			add(rects, "Stub" .. i, cab, ix + iw - ms.w, iy + S.pie + gap, ms.w, ms.h, "bg")
			add(rects, "Name" .. i, cab, ix, iy + S.pie + gap, iw - ms.w - gap, 32, "text")
			row1H = S.pie + gap + 32
		end
		-- the chip row (none on the short screen)
		local chipH = S.disc + 4 + S.pct
		local chipX, chipY, rowW
		if mode == "narrow" then
			chipX = ix + S.pie + gap
			rowW = iw - S.pie - gap
			chipY = iy + WheelLayout.MiniStub.h + 6
		else
			chipX, rowW = ix, iw
			chipY = iy + row1H + S.gap
		end
		local spaceW = (rowW - 4 * S.chipW) / 3
		for k, rarity in RARITIES do
			local cx2, cy2, ch = chipX + (k - 1) * (S.chipW + spaceW), chipY, chipH
			if mode == "short" then
				-- the 2 x 2 grid, centred in the room right of the pie, its rows as tall as the pie together
				local roomX = ix + S.pie + gap
				local gridX = roomX + (iw - S.pie - gap - (2 * S.chipW + gap)) / 2
				ch = S.disc + 4
				cx2 = gridX + ((k - 1) % 2) * (S.chipW + gap)
				cy2 = iy + WheelLayout.MiniStub.h + WheelLayout.Space.chip + ((k - 1) // 2) * (ch + gap)
			end
			local chip = "Chip" .. i .. rarity
			add(rects, chip, cab, cx2, cy2, S.chipW, ch, "button")
			add(rects, chip .. "Disc", chip, cx2 + (S.chipW - S.disc) / 2, cy2, S.disc, S.disc, "image")
			add(
				rects,
				chip .. "Pips",
				chip,
				cx2 + (S.chipW - WheelLayout.PipsSize.w) / 2,
				cy2 + S.disc - WheelLayout.PipsSize.h / 2,
				WheelLayout.PipsSize.w,
				WheelLayout.PipsSize.h,
				"image",
				"rarity pips badge on the chip corner"
			)
			if WheelLayout.chipPercent(mode) then
				add(rects, chip .. "Pct", chip, cx2, cy2 + S.disc + 4, S.chipW, S.pct, "text")
			end
		end
		-- the button row
		local by = cy + cabH - pad - S.spinH
		add(rects, "Spin" .. i, cab, ix, by, iw - S.odds - gap, S.spinH, "button")
		add(rects, "Odds" .. i, cab, ix + iw - S.odds, by, S.odds, S.spinH, "button")
	end
end

-- The wheel and, beside or under it, the featured strip (spin) or the prize card with the way out (reveal).
function WheelLayout._spin(rects, body, mode, S, reveal, opts)
	local gap = WheelLayout.Gap
	local wheel = math.min(S.wheel, body.h, body.w)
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
		wx, wy = left, body.y + (body.h - wheel) / 2
		side = { x = left + wheel + gapWheel, y = body.y, w = sideW, h = body.h }
	end
	add(rects, "Wheel", "Body", wx, wy, wheel, wheel, "image")
	add(rects, "Pointer", "Wheel", wx + wheel / 2 - 10, wy, 20, 26, "image", "wheel art: parts of one object")
	add(rects, "Hub", "Wheel", wx + wheel * 0.4, wy + wheel * 0.4, wheel * 0.2, wheel * 0.2, "image", "wheel art: parts of one object")
	add(rects, "SideColumn", "Body", side.x, side.y, side.w, side.h, nil)
	if not reveal then
		local chipH = S.stripDisc + 4 + S.pct
		local rowW = 4 * S.stripW + 3 * gap
		local sx = side.x + (side.w - rowW) / 2
		local sy = side.y + (side.h - chipH) / 2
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
		return
	end
	-- Reveal: the card and the way out are one block, centred in the column, with a 12 px gap between them.
	local tap = if mode == "wide" then S.spinH else WheelLayout.Tap
	local stacked = mode == "narrow"
	local buttonsH = if stacked then 2 * tap + gap else tap
	local cardPad = WheelLayout.Space.card
	local lineH = if mode == "wide" then 34 else 24
	local nameH = if mode == "wide" then 40 else 32
	local rarH = 22
	local perkH = if opts.perk then 4 + 28 else 0 -- the perk pill (Perks.revealLine) is 28 tall
	local textH = rarH + 4 + nameH + 4 + lineH + perkH
	local cardH = math.max(S.art, textH) + 2 * cardPad
	local blockH = cardH + WheelLayout.Space.cardGap + buttonsH
	local top = side.y + math.max(0, (side.h - blockH) / 2)
	local card = add(rects, "Card", "SideColumn", side.x, top, side.w, cardH, "bg")
	local ax, ay = card.x + cardPad, card.y + cardPad
	add(rects, "Art", "Card", ax, ay, S.art, S.art, "image")
	local tx = ax + S.art + WheelLayout.Space.card
	local tw = card.x + card.w - cardPad - tx
	add(rects, "Rarity", "Card", tx, ay, tw, rarH, "text")
	add(rects, "ItemName", "Card", tx, ay + rarH + 4, tw, nameH, "text")
	add(rects, "Shelf", "Card", tx, ay + rarH + 4 + nameH + 4, tw, lineH, "text")
	local by = top + cardH + WheelLayout.Space.cardGap
	if stacked then
		add(rects, "Wheels", "SideColumn", side.x, by, side.w, tap, "button")
		add(rects, "Done", "SideColumn", side.x, by + tap + gap, side.w, tap, "button")
	else
		local usable = side.w - gap
		add(rects, "Done", "SideColumn", side.x, by, usable * 0.4, tap, "button")
		add(rects, "Wheels", "SideColumn", side.x + usable * 0.4 + gap, by, usable * 0.6, tap, "button")
	end
	-- The burst covers the body for a moment (declared, transient, only in this view).
	add(rects, "FxLayer", "Body", body.x, body.y, body.w, body.h, "image", "reveal burst over the wheel and card")
	if opts.perk then
		-- a perk line under the shelf row, still inside the card's text column
		add(rects, "Perk", "Card", tx, ay + rarH + 4 + nameH + 4 + lineH + 4, tw, 28, "text")
	end
end

return WheelLayout
