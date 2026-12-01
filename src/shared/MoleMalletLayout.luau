--!nonstrict
-- The geometry of the Mole Mallet field (R-0073; docs/ui/mole-mallet.md "Numbers that must hold"), pure so a Lune spec can assert it.
-- For a field of w x h px (the arcade shell's play field, from ArcadeLayout) it gives the 3 x 3 grid: the cell (a hole's whole hit
-- area), the gap, where the grid starts, the art pixel the sprites are drawn at, the row of the time bar above the grid, and the
-- ticket pips. Nothing here touches the engine.

local Config = require(script.Parent.Config)

local MoleMalletLayout = {}

local GRID = 3 -- holes across and down
local BAND = 18 -- px at the top of the field for the time bar and the ticket pips (6 art pixels of 3 px)
local MARGIN = 6 -- px kept clear round the grid, at the sides and at the bottom
local STEP = 3 -- cell sizes are whole art pixels of 3 px
local MIN_GAP = 9
local PIP = 9 -- one ticket pip
local PIP_GAP = 3
local PIPS = 5 -- boops for one ticket (Config.Payouts.MoleMallet.boopsPerTicket)

MoleMalletLayout.Band = BAND
MoleMalletLayout.Pips = PIPS

-- The gap between holes for a cell of `cell` px: 3 px steps, at least MIN_GAP, growing with the cell.
local function gapFor(cell: number): number
	return math.max(MIN_GAP, (cell // 9) // STEP * STEP)
end

-- Where everything goes in a field of w x h px: { cell, gap, size, x, y, ap, band, margin, pips = { x, y, w, h, count }, bar = { x, y, w, h } }.
-- `x` and `y` are the grid's top-left corner; the grid is centred across the field and in the room under the band.
function MoleMalletLayout.compute(w: number, h: number)
	local avail = math.min(w - 2 * MARGIN, h - BAND - MARGIN)
	local gap = MIN_GAP
	local cell = (avail - 2 * gap) // GRID // STEP * STEP
	gap = gapFor(cell)
	cell = (avail - 2 * gap) // GRID // STEP * STEP
	local size = cell * GRID + gap * (GRID - 1)
	local x = (w - size) // 2
	local y = BAND + (h - BAND - size) // 2
	-- The sprites: a mole is 14 art pixels wide and takes a bit over half a cell.
	local ap = math.max(3, cell * 56 // 100 // 14)
	local pipsW = PIPS * PIP + (PIPS - 1) * PIP_GAP
	local pipsX = w - MARGIN - pipsW
	local barW = pipsX - 2 * MARGIN
	return {
		cell = cell,
		gap = gap,
		size = size,
		x = x,
		y = y,
		ap = ap,
		band = BAND,
		margin = MARGIN,
		pips = { x = pipsX, y = (BAND - PIP) // 2, w = pipsW, h = PIP, size = PIP, gap = PIP_GAP, count = PIPS },
		bar = { x = MARGIN, y = (BAND - PIP) // 2, w = barW, h = PIP },
	}
end

-- The top-left corner of hole `hole` (1 to 9, left to right then down) in the field.
function MoleMalletLayout.holeAt(layout, hole: number): (number, number)
	local col, row = (hole - 1) % GRID, (hole - 1) // GRID
	return layout.x + col * (layout.cell + layout.gap), layout.y + row * (layout.cell + layout.gap)
end

-- The keys of a keyboard, one for each hole, laid out like the grid: Q W E / A S D / Z X C.
MoleMalletLayout.KeyNames = { "Q", "W", "E", "A", "S", "D", "Z", "X", "C" }

-- The time bar's segments: how many are lit for `left` seconds of a `total` second round (every segment is total / count seconds).
function MoleMalletLayout.segmentsLit(left: number, total: number, count: number): number
	if total <= 0 then
		return 0
	end
	return math.clamp(math.ceil(left / total * count - 1e-6), 0, count)
end

-- The ticket pips lit after `boops` boops: one for each boop towards the next ticket, full on a ticket.
function MoleMalletLayout.pipsLit(boops: number): number
	local per = Config.Payouts.MoleMallet.boopsPerTicket
	if boops > 0 and boops % per == 0 then
		return per
	end
	return boops % per
end

return MoleMalletLayout
