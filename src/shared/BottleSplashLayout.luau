--!nonstrict
-- The geometry of the Bottle Splash Team field (R-0073; docs/ui/bottle-splash-team.md "Numbers that must hold"), pure so a Lune spec can
-- assert it. For a field of w x h px (the arcade shell's play field) it gives the art pixel (AP), the square bottle cell (the whole
-- cell is the tap target), the two belts, the deck with the two squirters, and the water bar and wave pips in the band at the top.
-- Nothing here touches the engine.

local Config = require(script.Parent.Config)

local BottleSplashLayout = {}

local BAND = 18 -- px at the top of the field for the water bar and the wave pips
local MARGIN = 6 -- px kept clear round the belts, at the sides and the bottom
local PIP = 9
local PIP_GAP = 3
local CELL_AP = 27 -- a bottle cell is 27 art pixels square (docs/ui: 26 x 27)
local DECK_AP = 10 -- the deck under the belts is 10 art pixels tall (a squirter is 8)
local GAP_AP = 3 -- between belts, and between belt and deck
local MIN_CELL = 72 -- the smallest tap target the card allows

BottleSplashLayout.Band = BAND
BottleSplashLayout.MinCell = MIN_CELL
BottleSplashLayout.CellAp = CELL_AP

-- The bottles must not overlap on a belt: two bottles are at least LaneGap * JitterLow seconds apart and a belt is BeltSeconds long,
-- so their cells are at least (laneW - cell) * LaneGap * JitterLow / BeltSeconds apart.
local function spacing(laneW: number, cell: number): number
	local C = Config.BottleSplash
	return (laneW - cell) * C.LaneGap * C.JitterLow / C.BeltSeconds
end

-- Where everything goes in a field of w x h px: { ap, cell, lane = { x, w, h, y = { y1, y2 }, rail }, deck = { x, y, w, h }, squirter =
-- { own = { x, y }, pal = { x, y }, w, h }, bar = { x, y, w, h }, pips = { x, y, size, gap, count } }. The biggest AP (6 down to 3)
-- that fits in the height and keeps the bottles apart is used; the block of belts and deck is centred in the room under the band.
function BottleSplashLayout.compute(w: number, h: number)
	local laneW = w - 2 * MARGIN
	local ap = 3
	for try = 6, 3, -1 do
		local cell = CELL_AP * try
		local need = 2 * cell + 3 * GAP_AP * try + DECK_AP * try
		if need <= h - BAND - MARGIN and spacing(laneW, cell) >= cell then
			ap = try
			break
		end
	end
	local cell = CELL_AP * ap
	local gap = GAP_AP * ap
	local deckH = DECK_AP * ap
	local block = 2 * cell + 2 * gap + deckH
	local top = BAND + (h - BAND - block) // 2
	local y1 = top
	local y2 = y1 + cell + gap
	local deckY = y2 + cell + gap
	local laneX = (w - laneW) // 2
	local sw, sh = 8 * ap, 8 * ap
	local mid = w // 2
	local pips = Config.BottleSplash.Waves
	local pipsW = pips * PIP + (pips - 1) * PIP_GAP
	local pipsX = w - MARGIN - pipsW
	return {
		ap = ap,
		cell = cell,
		gap = gap,
		band = BAND,
		margin = MARGIN,
		lane = { x = laneX, w = laneW, h = cell, y = { y1, y2 }, rail = 4 * ap },
		deck = { x = laneX, y = deckY, w = laneW, h = deckH },
		-- the own squirter is on the left of the centre line, the pal's on the right, 3 art pixels from it
		squirter = {
			own = { x = mid - 3 * ap - sw, y = deckY + (deckH - sh) // 2 },
			pal = { x = mid + 3 * ap, y = deckY + (deckH - sh) // 2 },
			w = sw,
			h = sh,
		},
		bar = { x = MARGIN, y = (BAND - PIP) // 2, w = pipsX - 2 * MARGIN, h = PIP },
		pips = { x = pipsX, y = (BAND - PIP) // 2, size = PIP, gap = PIP_GAP, count = pips },
	}
end

-- The top-left corner of a bottle cell on belt `lane` (1 or 2) at `fraction` (0 to 1) of the way along it. Belt 1 moves right, belt 2 left.
function BottleSplashLayout.cellAt(layout, lane: number, fraction: number): (number, number)
	local f = if lane == 1 then fraction else 1 - fraction
	return layout.lane.x + math.floor(f * (layout.lane.w - layout.cell) + 0.5), layout.lane.y[lane]
end

-- The water bar's segments lit for `left` seconds of a `total` second round (every segment is total / count seconds).
function BottleSplashLayout.segmentsLit(left: number, total: number, count: number): number
	if total <= 0 then
		return 0
	end
	return math.clamp(math.ceil(left / total * count - 1e-6), 0, count)
end

-- The wave pips lit: one for each wave done.
function BottleSplashLayout.pipsLit(waves: number): number
	return math.clamp(waves, 0, Config.BottleSplash.Waves)
end

-- Which player's colour a bottle owner is: 1 blue, 2 orange, 0 gold (both).
function BottleSplashLayout.colourOf(owner: number): string
	return if owner == 1 then "Blue" elseif owner == 2 then "Orange" else "Sun"
end

return BottleSplashLayout
