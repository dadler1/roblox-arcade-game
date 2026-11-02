--!nonstrict
-- Where the HUD's menu dock goes (card HUD1, docs/cards/hud-overhaul.md). Pure,
-- so Lune can test it at the three device sizes; Main.client applies it.
--
-- Three layouts, picked from the Hud ScreenGui's size:
--   compact  a short screen (a phone in landscape): a 2x2 grid of icon buttons
--            under the ticket counter, clear of the thumb zone at the bottom
--   narrow   a narrow screen (a phone upright): an icon column on the left
--   wide     tablets and desktops: a column of buttons with captions
-- Nothing ever scales: the layout changes instead, so a button is never under
-- Config.UIKit.MinTap.

local Config = require(game.ReplicatedStorage.Shared.Config)

local HudLayout = {}

-- "compact", "narrow" or "wide" for a safe-area size.
function HudLayout.mode(size: Vector2): string
	if size.Y < Config.UIKit.CompactHeight then
		return "compact"
	elseif size.X < Config.Hud.NarrowWidth then
		return "narrow"
	end
	return "wide"
end

-- The dock for `count` buttons at a safe-area size: { mode, cell, captions, positions }.
-- `positions[i]` is the top-left of button i in the Hud's own pixels, in dock order.
-- `touch` says whether the bottom thumb zone must stay free.
function HudLayout.dock(size: Vector2, touch: boolean, count: number?)
	local hud = Config.Hud
	local n = count or #hud.DockOrder
	local mode = HudLayout.mode(size)
	local positions = {}
	if mode == "compact" then
		local cell = hud.CompactCell
		for i = 1, n do
			local col, row = (i - 1) % 2, (i - 1) // 2
			positions[i] = Vector2.new(hud.CompactLeft + col * (cell + hud.Gap), hud.CompactTop + row * (cell + hud.Gap))
		end
		return { mode = mode, cell = Vector2.new(cell, cell), captions = false, positions = positions }
	end
	local cell = if mode == "narrow" then Vector2.new(hud.NarrowCell, hud.NarrowCell) else hud.WideSize
	local bottom = size.Y - (if touch then hud.TouchBottomReserve else hud.MouseBottom)
	local top = bottom - (n * cell.Y + (n - 1) * hud.Gap)
	for i = 1, n do
		positions[i] = Vector2.new(hud.CompactLeft, top + (i - 1) * (cell.Y + hud.Gap))
	end
	return { mode = mode, cell = cell, captions = mode == "wide", positions = positions }
end

return HudLayout
