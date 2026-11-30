--!nonstrict
-- Where the HUD doors go (docs/ui/hud-doors.md). Pure, so Lune can test it at the three
-- device sizes; client/Doors applies it. Two groups:
--   top      Style, Emotes, Arena and Help in the top-right corner, from the corner inward (Config.Doors.Top)
--   bottom   the doors worth a tap: Gift with Goals stacked above it at the bottom left, just inside the thumbstick zone,
--            and Spin! at the bottom right, centred under a top door column that is clear of the jump button
--            (Config.Doors.BottomLeft / BottomRight). The top doors read Help, Battle, Emotes, Style on every screen.
-- A hidden door is skipped and the rest close up.
--
--   compact (phone landscape)  top: one row. bottom: left and right of the thumb zones
--   narrow  (phone portrait)   top: two rows of two. bottom: above the thumb zones (the bottom 190 px stay free)
--   wide    (tablet, desktop)  one row, larger doors

local Config = require(game.ReplicatedStorage.Shared.Config)
local HudLayout = require(game.ReplicatedStorage.Shared.HudLayout)

local DoorLayout = {}

-- "phone" or "tablet": which door sizes a screen uses.
function DoorLayout.device(size: Vector2): string
	return if HudLayout.mode(size) == "wide" then "tablet" else "phone"
end

-- The door sizes for a safe-area size (Config.Doors.Phone or Config.Doors.Tablet).
function DoorLayout.spec(size: Vector2): any
	return Config.Doors[if DoorLayout.device(size) == "tablet" then "Tablet" else "Phone"]
end

-- The ticket readout and the shop "+" for a safe-area size (T5, UI-05): a phone keeps the 136 x 44 stub and the 44 px "+"; a tablet
-- gets Stubs.hudTablet (170 x 55) and a 55 px "+". Returns { stub = the Config.UIKit.Stubs name, stubSize, pos (the readout's top-left),
-- plusPos, plusSize, poolPos / poolSize / poolBottom (the earned-today bar under the readout), chipPos (the resting aura pill and its +N
-- pulse, ChipGap under the bar), pillBottom (the aura pill's bottom: it is the readout's stub size, R-0067), right (the "+"'s right
-- edge), bottom (the readout's) }.
function DoorLayout.readout(size: Vector2): any
	local tablet = DoorLayout.device(size) == "tablet"
	local stubName = if tablet then "hudTablet" else "hud"
	local stub = Config.UIKit.Stubs[stubName]
	local pos = Config.Doors.TicketPosition
	local plusSize = if tablet then Config.Doors.TabletPlusSize else Config.Doors.PlusSize
	local plusPos = Vector2.new(pos.X + stub.w + Config.Doors.PlusGap, pos.Y)
	-- The earned-today bar (R-0048 P4, R-0049 phase 2): as wide as the whole pill-and-"+" cluster, stub height, PoolBar.gap under it; the
	-- aura +N slot sits ChipGap under the bar.
	local poolPos = Vector2.new(pos.X, pos.Y + stub.h + Config.UIKit.PoolBar.gap)
	local poolBottom = poolPos.Y + stub.h
	local clusterW = plusPos.X + plusSize.X - pos.X
	return {
		poolPos = poolPos,
		poolSize = Vector2.new(clusterW, stub.h),
		poolBottom = poolBottom,
		stub = stubName,
		stubSize = Vector2.new(stub.w, stub.h),
		pos = pos,
		plusPos = plusPos,
		plusSize = plusSize,
		chipPos = Vector2.new(pos.X, poolBottom + Config.Doors.ChipGap),
		pillBottom = poolBottom + Config.Doors.ChipGap + stub.h,
		right = plusPos.X + plusSize.X,
		bottom = pos.Y + stub.h,
	}
end

-- The bars of the drawn + on a button `size` across: the two outline bars (z 2) then the two white ones (z 3), each
-- { w, h, corner, white, z, x, y } with x, y the top-left in the button. All are centred on the button (R-0060).
function DoorLayout.plusBars(size: number): { any }
	local mark = Config.Doors.PlusMark[if size > Config.Doors.PlusSize.X then "tablet" else "phone"]
	local bars = {}
	for _, white in { false, true } do
		local grow = if white then 0 else 2 * mark.outline
		local long, short = mark.length + grow, mark.thickness + grow
		for _, dim in { { long, short }, { short, long } } do
			table.insert(bars, {
				w = dim[1],
				h = dim[2],
				x = (size - dim[1]) / 2,
				y = (size - dim[2]) / 2,
				corner = if white then mark.corner else mark.outlineCorner,
				white = white,
				z = if white then 3 else 2,
			})
		end
	end
	return bars
end

-- What the Spin! meter says (R-0060): `earned` tickets toward a wheel of `cost`, `tickets` the whole balance. Nil hides the tag:
-- bought tickets already pay for the wheel, so "Earn N" would claim the player cannot spin.
function DoorLayout.spinTag(earned: number, cost: number, tickets: number): { text: string, ready: boolean }?
	if earned >= cost then
		return { text = Config.Doors.SpinTag.Ready, ready = true }
	end
	if tickets >= cost then
		return nil
	end
	return { text = Config.Doors.SpinTag.Earn:format(cost - math.max(0, earned)), ready = false }
end

-- Where the meter tag's top sits in the Spin! door at a device's sizes: AboveWord px over the word.
function DoorLayout.spinTagY(d: any): number
	return d.ph - d.pWordH - d.tagH - Config.Doors.SpinTag.AboveWord
end

-- The hit box of a door at a device's sizes: Spin! is the primary door, Gift and Goals the big ones.
function DoorLayout.boxOf(id: string, d: any): Vector2
	local kind = Config.Doors.Kind[id]
	if kind == "primary" then
		return Vector2.new(d.pw, d.ph)
	elseif kind == "big" then
		return Vector2.new(d.bw, d.bh)
	end
	return Vector2.new(d.w, d.h)
end

-- Spin!'s right edge on a touch screen that is not narrow: centred on the column of the third top door from the corner
-- (Battle), or of the fourth (Help) when the third runs into the jump button. It is worked out from the full door sizes,
-- never from the doors that show, so Spin! keeps one place. A window too narrow for either column and the left column
-- keeps the thumb-zone inset.
local function spinRight(size: Vector2, d: any, bottom: number): number
	local inset = math.max(Config.Doors.Margin, math.min(d.inset, (size.X - d.bw - d.pw - d.gap) // 2))
	local jump = Config.ArcadeHud.Jump
	local big = math.min(size.X, size.Y) >= Config.ArcadeHud.Thumb.BigFrom
	local jumpLeft = size.X - (if big then jump.BigRight + jump.BigSize else jump.Right + jump.Size)
	local jumpTop = size.Y - (if big then jump.BigBottom + jump.BigSize else jump.Bottom + jump.Size)
	for column = 3, 4 do
		local centre = size.X - Config.Doors.Margin - (column - 1) * (d.w + d.gap) - d.w / 2
		local right = math.floor(centre + d.pw / 2)
		local clearsJump = right <= jumpLeft - jump.Margin or bottom <= jumpTop - jump.Margin
		if clearsJump and right - d.pw >= inset + d.bw + d.gap then
			return right
		end
	end
	return size.X - inset
end

-- Slots for the doors in `present` (a set of door ids that are showing) at a safe-area size. `touch` (default true)
-- says the engine's thumbstick and jump button are on screen, so the bottom doors keep clear of their corners.
-- Returns { slots = { [id] = { pos = top-left Vector2, size = hit-box Vector2 } }, bottom = y 8 px (a gap) under
-- the lowest top door }.
function DoorLayout.slots(size: Vector2, present: { [string]: boolean }, touch: boolean?): { slots: { [string]: any }, bottom: number }
	local d = DoorLayout.spec(size)
	local onTouch = touch ~= false
	local right = size.X - Config.Doors.Margin
	local slots = {}
	local mode = HudLayout.mode(size)

	-- The top row. A row ends after two doors on a phone held upright, and when the next door in a row beside the
	-- ticket readout would reach it and the shop "+" (LeftBound).
	local readout = DoorLayout.readout(size)
	local leftBound = math.max(Config.Doors.LeftBound, readout.right + 4) -- 206 on a phone, as before
	local readoutBottom = math.max(Config.Doors.ReadoutBottom, readout.poolBottom + 8) -- the readout and the earned-today bar: 116 on a phone
	-- The resting aura pill under the bar (R-0067) is only the readout's width: a row beside it keeps 8 px clear of its right edge.
	local pillBottom = readout.pillBottom + 8
	local pillBound = readout.chipPos.X + readout.stubSize.X + 8
	-- Config.Doors.Top is listed from the corner inward; the screen reads it the other way, left to right then top to
	-- bottom, on every device (R-0060). So each row takes the next doors of the reading list that fit and places them from
	-- the corner, the last one first.
	local reading = {}
	for i = #Config.Doors.Top, 1, -1 do
		if present[Config.Doors.Top[i]] then
			table.insert(reading, Config.Doors.Top[i])
		end
	end
	local top, lowest, first = d.top, 0, 1
	while first <= #reading do
		local x, last = right, first
		x -= DoorLayout.boxOf(reading[first], d).X + d.gap
		while last < #reading do
			local box = DoorLayout.boxOf(reading[last + 1], d)
			local full = (mode == "narrow" and last - first + 1 == 2)
				or (top < readoutBottom and x - box.X < leftBound)
				or (top < pillBottom and x - box.X < pillBound)
				or x - box.X < Config.Doors.Margin
			if full then
				break
			end
			x -= box.X + d.gap
			last += 1
		end
		x = right
		local rowBottom = top
		for i = last, first, -1 do
			local box = DoorLayout.boxOf(reading[i], d)
			x -= box.X
			slots[reading[i]] = { pos = Vector2.new(x, top), size = box }
			x -= d.gap
			rowBottom = math.max(rowBottom, top + box.Y)
		end
		lowest = rowBottom
		top = rowBottom + d.gap
		first = last + 1
	end

	-- The bottom doors share one bottom edge, so their words sit on one baseline. On a touch screen they stay inside the
	-- thumb zones: beside them on a landscape screen, above them on a phone held upright.
	local leftW, rightW = 0, 0
	for _, id in Config.Doors.BottomLeft do
		if present[id] then
			leftW = math.max(leftW, DoorLayout.boxOf(id, d).X) -- a column: as wide as its widest door
		end
	end
	for _, id in Config.Doors.BottomRight do
		if present[id] then
			rightW += DoorLayout.boxOf(id, d).X + (if rightW > 0 then d.gap else 0)
		end
	end
	local between = if leftW > 0 and rightW > 0 then d.gap else 0
	-- a narrow window cannot keep the full inset on both sides: the groups move in until they just fit
	local inset = if onTouch and mode ~= "narrow" then d.inset else Config.Doors.Margin
	inset = math.max(Config.Doors.Margin, math.min(inset, (size.X - leftW - rightW - between) // 2))
	local bottomMargin = d.bottomMargin
	if onTouch and mode == "wide" and d.touchBottomMargin and math.min(size.X, size.Y) >= Config.ArcadeHud.Thumb.BigFrom then
		bottomMargin = d.touchBottomMargin
	end
	local bottom = size.Y - (if onTouch and mode == "narrow" then Config.Hud.TouchBottomReserve else bottomMargin)
	local up = bottom -- the left column grows upward: Gift on the bottom edge, Goals above it
	-- A column that would reach up beside the resting aura pill (R-0067: a short window with no thumbstick inset) moves right of it;
	-- the right group moves in by the same amount, so the row keeps equal margins.
	local columnH = 0
	for _, id in Config.Doors.BottomLeft do
		if present[id] then
			columnH += DoorLayout.boxOf(id, d).Y + (if columnH > 0 then d.gap else 0)
		end
	end
	if columnH > 0 and bottom - columnH < pillBottom and inset < pillBound then
		inset = math.min(pillBound, math.max(inset, (size.X - leftW - rightW - between) // 2))
	end
	local leftX = inset
	for _, id in Config.Doors.BottomLeft do
		if present[id] then
			local box = DoorLayout.boxOf(id, d)
			slots[id] = { pos = Vector2.new(leftX, up - box.Y), size = box }
			up -= box.Y + d.gap
		end
	end
	local rightEdge = size.X - inset
	if onTouch and mode ~= "narrow" then
		rightEdge = spinRight(size, d, bottom)
	end
	for _, id in Config.Doors.BottomRight do
		if present[id] then
			local box = DoorLayout.boxOf(id, d)
			rightEdge -= box.X
			slots[id] = { pos = Vector2.new(rightEdge, bottom - box.Y), size = box }
			rightEdge -= d.gap
		end
	end
	return { slots = slots, bottom = lowest + d.gap }
end

-- The top edge, in pixels, for a toast, a hint line or a banner that must clear the doors.
-- On a phone held upright the ticket pill, the "+" and the earned-today bar fill the width beside the doors, so a notice cannot sit beside
-- them: it starts under the bar and the resting aura pill too (R-0049 phase 2, R-0067).
function DoorLayout.below(size: Vector2, present: { [string]: boolean }): number
	local bottom = DoorLayout.slots(size, present).bottom
	if HudLayout.mode(size) == "narrow" then
		return math.max(bottom, DoorLayout.readout(size).pillBottom + Config.Doors.NoticeGap) -- under the aura pill too (R-0067)
	end
	return bottom
end

-- The bottom-left column (Gift with Goals above it) as { x0, x1, top, bottom } in the Hud's pixels, or nil when neither door shows.
function DoorLayout.leftColumn(size: Vector2, present: { [string]: boolean }, touch: boolean?): { x0: number, x1: number, top: number, bottom: number }?
	local result = DoorLayout.slots(size, present, touch)
	local column = nil
	for _, id in Config.Doors.BottomLeft do
		local slot = result.slots[id]
		if slot then
			if not column then
				column = { x0 = slot.pos.X, x1 = slot.pos.X + slot.size.X, top = slot.pos.Y, bottom = slot.pos.Y + slot.size.Y }
			else
				column.x0 = math.min(column.x0, slot.pos.X)
				column.x1 = math.max(column.x1, slot.pos.X + slot.size.X)
				column.top = math.min(column.top, slot.pos.Y)
				column.bottom = math.max(column.bottom, slot.pos.Y + slot.size.Y)
			end
		end
	end
	return column
end

-- The height a hint line or toast spanning x to x + w has below `top` before it would touch the bottom-left column (Config.Doors.NoticeGap
-- clear of it); math.huge when it does not reach the column sideways (R-0049 phase 2, finding 2).
function DoorLayout.roomAbove(size: Vector2, present: { [string]: boolean }, touch: boolean?, x: number, w: number, top: number): number
	local column = DoorLayout.leftColumn(size, present, touch)
	local gap = Config.Doors.NoticeGap
	if not column or x >= column.x1 + gap or x + w <= column.x0 - gap then
		return math.huge
	end
	return column.top - gap - top
end

-- The left edge a hint line or toast whose top edge is `top` must keep to so it clears the ticket pill, the "+", the earned-today bar
-- and the resting aura pill under it (R-0067): the cluster's right edge plus NoticeGap while `top` is still above the bar's bottom,
-- the aura pill's right edge plus NoticeGap while it is still above the pill's bottom, else 0 (the notice is below them).
function DoorLayout.readoutLimit(size: Vector2, top: number): number
	local readout = DoorLayout.readout(size)
	if top < readout.poolBottom + Config.Doors.NoticeGap then
		return readout.right + Config.Doors.NoticeGap
	elseif top < readout.pillBottom + Config.Doors.NoticeGap then
		return readout.chipPos.X + readout.stubSize.X + Config.Doors.NoticeGap
	end
	return 0
end

-- The width a notice centred on `cx` can have without crossing the readout cluster's limit (at most `w`).
function DoorLayout.noticeWidth(size: Vector2, top: number, cx: number, w: number): number
	local half = math.min(cx - DoorLayout.readoutLimit(size, top), size.X - Config.Doors.Margin - cx)
	return math.max(0, math.min(w, 2 * half))
end

-- The band right of the readout cluster: centred between the readout's limit (NoticeGap clear of the pill, the "+" and the bar, or the
-- left margin once `top` is under them) and the right margin, at most `w` wide. A notice that the readout squeezes to a sliver when
-- centred (a 626 px wide window: 116 px, four one-word lines) takes this band instead (R-0049, ticket ui-wave-cheap-fixes).
function DoorLayout.bandRight(size: Vector2, top: number, w: number): { cx: number, w: number }
	local left = DoorLayout.readoutLimit(size, top)
	local right = size.X - Config.Doors.Margin
	return { cx = (left + right) / 2, w = math.max(0, math.min(w, right - left)) }
end

-- The axis of a notice or hint line with no banner above it: centred on `cx` and `w` wide, cut clear of the readout; when that leaves
-- less than Config.Doors.NoticeMinWidth (or `w`, if smaller) it moves to the band right of the readout instead of being squeezed.
function DoorLayout.noticeAxis(size: Vector2, top: number, cx: number, w: number): { cx: number, w: number }
	local centred = DoorLayout.noticeWidth(size, top, cx, w)
	if centred < math.min(w, Config.Doors.NoticeMinWidth) then
		local band = DoorLayout.bandRight(size, top, w)
		if band.w > centred then
			return band
		end
	end
	return { cx = cx, w = centred }
end

-- Where a toast `w` wide and `h` tall, whose top edge is `top`, goes sideways: centred on the screen (narrower if it would touch the
-- readout cluster; in the band right of the readout when that would squeeze it under Config.Doors.NoticeMinWidth), unless that would
-- put it over the bottom-left column, then centred in the band right of the column (still NoticeGap clear of it and of the readout)
-- and no wider than the band. Returns { cx = the centre x, w = the width }.
function DoorLayout.noticeSpan(size: Vector2, present: { [string]: boolean }, touch: boolean?, top: number, h: number, w: number): { cx: number, w: number }
	w = math.min(w, size.X - 2 * Config.Doors.Margin)
	local axis = DoorLayout.noticeAxis(size, top, size.X / 2, w)
	if DoorLayout.roomAbove(size, present, touch, axis.cx - axis.w / 2, axis.w, top) >= h then
		return axis
	end
	local column = DoorLayout.leftColumn(size, present, touch)
	local left = math.max(column.x1 + Config.Doors.NoticeGap, DoorLayout.readoutLimit(size, top))
	local right = size.X - Config.Doors.Margin
	return { cx = (left + right) / 2, w = math.min(w, right - left) }
end

return DoorLayout
