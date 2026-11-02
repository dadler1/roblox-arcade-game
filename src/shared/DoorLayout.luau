--!nonstrict
-- Where the HUD doors go (docs/ui/hud-doors.md). Pure, so Lune can test it at the three
-- device sizes; client/Doors applies it. The doors sit in the top-right corner, in the order
-- Config.Doors.Order from the corner inward; a hidden door is skipped and the rest close up.
--
--   compact (phone landscape)  one row
--   narrow  (phone portrait)   row 1: Spin! and Style; row 2: the others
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

-- Slots for the doors in `present` (a set of door ids that are showing) at a safe-area size.
-- Returns { slots = { [id] = { pos = top-left Vector2, size = hit-box Vector2 } }, bottom = y
-- 8 px (a gap) under the lowest door }.
function DoorLayout.slots(size: Vector2, present: { [string]: boolean }): { slots: { [string]: any }, bottom: number }
	local d = DoorLayout.spec(size)
	local right = size.X - Config.Doors.Margin
	local slots = {}
	local mode = HudLayout.mode(size)
	local order = {}
	for _, id in Config.Doors.Order do
		if present[id] then
			table.insert(order, id)
		end
	end
	-- Fill rows from the corner inward. A row ends after two doors on a phone held upright (Spin!
	-- and Style), and when the next door in a row beside the ticket readout would reach it and the shop "+"
	-- (LeftBound).
	local top, x, rowBottom, inRow, lowest = d.top, right, d.top, 0, 0
	for _, id in order do
		local primary = id == "spin"
		local w, h = if primary then d.pw else d.w, if primary then d.ph else d.h
		local full = (mode == "narrow" and inRow == 2 and top == d.top)
			or (inRow > 0 and top < Config.Doors.ReadoutBottom and x - w < Config.Doors.LeftBound)
			or (inRow > 0 and x - w < Config.Doors.Margin)
		if full then
			top = rowBottom + d.gap
			x, rowBottom, inRow = right, top, 0
		end
		x -= w
		slots[id] = { pos = Vector2.new(x, top), size = Vector2.new(w, h) }
		x -= d.gap
		rowBottom = math.max(rowBottom, top + h)
		lowest = math.max(lowest, rowBottom)
		inRow += 1
	end
	return { slots = slots, bottom = lowest + d.gap }
end

-- The top edge, in pixels, for a toast, a hint line or a banner that must clear the doors.
function DoorLayout.below(size: Vector2, present: { [string]: boolean }): number
	return DoorLayout.slots(size, present).bottom
end

return DoorLayout
