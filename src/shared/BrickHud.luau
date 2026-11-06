--!nonstrict
-- The two pure rules of Brick Buddies' HUD (card arcade-polish-live, R-0033 criterion 11 "every element has a function"), so Lune can
-- test them: which of the top-left tab's parts show, and where the LEVEL and BRICKS plaques sit in the wall round the field.

local BrickHud = {}

BrickHud.PlaqueW = 114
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

-- The plaque `index` (1 = LEVEL, 2 = BRICKS) as { x, y, w, h } in the panel's px, or nil when there is no wall to hold it. `screen` and
-- `field` are the layout's rects; `bar` is the strip height. Side columns when each is wide enough (the phone sideways, the tablet),
-- else the wall above (1) and below (2) the field (the upright phone). Everything on the 3 px grid.
function BrickHud.plaqueAt(index: number, screen: any, field: any, bar: number): { x: number, y: number, w: number, h: number }?
	local w, h = BrickHud.PlaqueW, BrickHud.PlaqueH
	local columnW = field.x - screen.x
	if columnW >= w + GAP then
		local x = if index == 1 then screen.x else field.x + field.w
		return { x = math.floor((x + (columnW - w) / 2) / 3) * 3, y = math.floor((field.y + field.h / 2 - h / 2) / 3) * 3, w = w, h = h }
	end
	local x = math.floor((field.x + (field.w - w) / 2) / 3) * 3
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
