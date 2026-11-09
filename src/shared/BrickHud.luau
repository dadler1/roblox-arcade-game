--!nonstrict
-- The pure rules of Brick Buddies' HUD (and the column plaques Snake shares: R-0041) (card arcade-polish-live, R-0033 criterion 11 "every element has a function"), so Lune can
-- test them: which of the top-left tab's parts show, and where the LEVEL and BRICKS plaques sit in the wall round the field.

local BrickHud = {}

BrickHud.PlaqueW = 114 -- the narrowest plaque (the tablet's column is 126 px: 114 + 12)
BrickHud.PlaqueWMax = 120 -- and the widest (the phone sideways's column is 150 px)
BrickHud.PlaqueH = 66
local GAP = 12 -- the least free wall a plaque needs round it, over its own size

-- The top-left tab holds the heart (balls in play) and the flame (bricks in a row). Neither shows alone with nothing to say: the flame
-- from a streak of `showFrom`; the heart from two balls on, and while the flame shows (so the tab never has an empty half); with neither
-- the whole tab is away.
function BrickHud.tabs(balls: number, streak: number, showFrom: number): { heart: boolean, flame: boolean, tab: boolean }
	local flame = streak >= showFrom
	local heart = balls >= 2 or flame
	return { heart = heart, flame = flame, tab = heart or flame }
end

-- The column plaques of a screen with a wall (or a scene) each side of the field (R-0041): `side` "L" or "R", `row` 1 or 2 of `rows`
-- stacked in the middle of the column, 12 px apart. { x, y, w, h } in the panel's px, or nil when the column is too narrow. The plaque is
-- as wide as the column allows, at most PlaqueWMax, on the 3 px grid; the pair is centred on the field's middle (a lone one too).
function BrickHud.columnPlaque(side: string, row: number, rows: number, screen: any, field: any): { x: number, y: number, w: number, h: number }?
	local h = BrickHud.PlaqueH
	local columnW = if side == "L" then field.x - screen.x else screen.x + screen.w - field.x - field.w
	local w = math.min(BrickHud.PlaqueWMax, math.floor((columnW - GAP) / 3) * 3)
	if w < BrickHud.PlaqueW then
		return nil
	end
	local x = if side == "L" then screen.x else field.x + field.w
	local total = rows * h + (rows - 1) * GAP
	local top = field.y + field.h / 2 - total / 2
	return {
		x = screen.x + math.floor((x + (columnW - w) / 2 - screen.x) / 3) * 3,
		y = screen.y + math.floor((top - screen.y) / 3) * 3 + (row - 1) * (h + GAP),
		w = w,
		h = h,
	}
end

-- The plaque `index` (1 = LEVEL, 2 = BRICKS, 3 = LIVES, 4 = COMBO) as { x, y, w, h } in the panel's px, or nil when there is no wall to
-- hold it. `screen` and `field` are the layout's rects; `bar` is the strip height. Side columns when each is wide enough (the phone
-- sideways, the tablet): LEVEL over LIVES on the left, BRICKS over COMBO on the right. Else (the upright phone) LEVEL is in the wall above
-- the field and BRICKS below it, and LIVES and COMBO are words in the top bar (no plaque: nil). Everything on the 3 px grid.
function BrickHud.plaqueAt(index: number, screen: any, field: any, bar: number): { x: number, y: number, w: number, h: number }?
	local w, h = BrickHud.PlaqueW, BrickHud.PlaqueH
	local columnW = field.x - screen.x
	if columnW >= w + GAP then
		return BrickHud.columnPlaque(if index % 2 == 1 then "L" else "R", if index <= 2 then 1 else 2, 2, screen, field)
	end
	if index > 2 then
		return nil
	end
	local x = screen.x + math.floor((field.x + (field.w - w) / 2 - screen.x) / 3) * 3 -- (on the screen's 3 px grid)
	local top = screen.y + bar
	local freeTop = field.y - top
	local bottom = field.y + field.h
	local freeBottom = screen.y + screen.h - bar - bottom
	if index == 1 and freeTop >= h + GAP then
		return { x = x, y = top + math.floor((freeTop - h) / 6) * 3, w = w, h = h }
	elseif index == 2 and freeBottom >= h + GAP then
		return { x = x, y = bottom + math.floor((freeBottom - h) / 6) * 3, w = w, h = h }
	end
	return nil
end

return BrickHud
