--!nonstrict
-- The geometry of the Tower Stack Together field (R-0073; docs/ui/tower-stack-together.md "Numbers that must hold"), pure so a Lune
-- spec can assert it. For a field of w x h px (the arcade shell's play field) it gives the art pixel (AP), the band at the top (the
-- ring of 12 bulbs that shows whose turn it is), the wobble gauge on the left, the DROP pad on the right and the tower area between
-- them. The whole field also drops, so the pad is a second target and never the only one. Nothing here touches the engine.

local Config = require(script.Parent.Config)

local TowerStackLayout = {}

local MARGIN = 6 -- px kept clear round the field edge
local GAP_AP = 3 -- between the gauge, the tower area and the pad
local BAND_AP = 6 -- the band at the top: the bulbs
local PAD_W_AP, PAD_H_AP = 37, 28 -- the DROP pad: 111 x 84 px at AP 3
local GAUGE_W_AP = 12
local FLOOR_AP = 4 -- one floor is 4 art pixels tall

TowerStackLayout.PadMinSide = 72 -- the least the short side of the pad may be (the brief's number 1)

-- Where everything goes in a field of w x h px: { ap, band = { h }, ring = { x, y, size, step, count }, gauge = { x, y, w, h, segH, gap,
-- count }, pad = { x, y, w, h }, area = { x, w, unit }, floorH, baseY, rows }. AP is 3, and 6 when the field is 600 px tall or more.
function TowerStackLayout.compute(w: number, h: number)
	local C = Config.TowerStack
	local ap = if h >= 600 then 6 else 3
	local gap = GAP_AP * ap
	local bandH = BAND_AP * ap
	local padW, padH = PAD_W_AP * ap, PAD_H_AP * ap
	local gaugeW = GAUGE_W_AP * ap
	local gaugeX = MARGIN
	local padX = w - MARGIN - padW
	local areaX = gaugeX + gaugeW + gap
	local areaW = padX - gap - areaX
	local span = 2 * C.Amp + C.BlockW -- the units a block can cover across the field
	local floorH = FLOOR_AP * ap
	local baseY = h - MARGIN - 2 * ap -- the top of the table the tower stands on
	local ringSize = 3 * ap
	local ringStep = ringSize + ap
	local ringW = C.Gauge * ringSize + (C.Gauge - 1) * ap
	local gaugeY = bandH + gap
	local gaugeH = h - MARGIN - gaugeY
	local segGap = ap
	return {
		ap = ap,
		band = { h = bandH },
		ring = { x = areaX + (areaW - ringW) // 2, y = (bandH - ringSize) // 2, size = ringSize, step = ringStep, count = C.Gauge },
		gauge = {
			x = gaugeX,
			y = gaugeY,
			w = gaugeW,
			h = gaugeH,
			gap = segGap,
			count = C.Gauge,
			segH = (gaugeH - (C.Gauge - 1) * segGap) // C.Gauge,
		},
		pad = { x = padX, y = h - MARGIN - padH - 2 * ap, w = padW, h = padH },
		area = { x = areaX, w = areaW, unit = areaW / span },
		floorH = floorH,
		baseY = baseY,
		rows = (baseY - bandH - gap) // floorH - 4, -- floors the tower area shows before the view scrolls (4 floors of room for the swinging block)
	}
end

-- The left edge, width and top of a floor `n` (1 is the bottom) of the tower, with `shown` floors in the tower, in the field's px. The
-- view scrolls one floor at a time once the tower is taller than `rows`.
function TowerStackLayout.floorRect(layout, x: number, width: number, n: number, shown: number): (number, number, number, number)
	local scroll = math.max(0, shown - layout.rows)
	local unit = layout.area.unit
	local middle = layout.area.x + layout.area.w / 2
	local px = math.floor(middle + (x - width / 2) * unit + 0.5)
	local pw = math.max(1, math.floor(width * unit + 0.5))
	return px, layout.baseY - (n - scroll) * layout.floorH, pw, layout.floorH
end

-- The middle of the swinging block (units) to px, and the top of the swinging block's row: one floor above the top of the tower.
function TowerStackLayout.xToPx(layout, x: number): number
	return layout.area.x + layout.area.w / 2 + x * layout.area.unit
end

-- Which gauge steps are lit for a gauge of `gauge` steps: the lowest `gauge`. A step is in the lime zone (1 to 7), the Sun zone (8 to
-- 10) or the Magenta zone (11 and 12).
function TowerStackLayout.zoneOf(step: number): string
	return if step <= 7 then "Lime" elseif step <= 10 then "Sun" else "Magenta"
end

-- The ring bulbs lit for a gauge: the bulbs are the turn cue, so they are all lit in the turn's colour; the last three blink when the
-- gauge is in the Magenta zone.
function TowerStackLayout.blinking(gauge: number): boolean
	return gauge >= 11
end

-- The tickets for `floors` floors, as the layout's numbers show them on the card: the floors left to the next ticket (nil when the
-- ticket maximum is reached).
function TowerStackLayout.nextTicketIn(floors: number): number?
	local P = Config.Payouts.TowerStack
	if math.floor(floors / 10) * P.perTenFloors >= P.maxTickets then
		return nil
	end
	return 10 - floors % 10
end

return TowerStackLayout
