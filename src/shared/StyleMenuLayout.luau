--!nonstrict
-- Where everything in the Style (Customize) window goes (card style-menu-tabs, docs/ui/style-menu-tabs.md). Pure numbers, so Lune
-- tests them (tests/specs/stylemenulayout.spec.luau) and Menus.openCustomize reads them. Every rect is in pixels, relative to the
-- window's body (the area under the title row; on a short screen the body is the whole content and the title row shares the right
-- column). The shape: a rail of category buttons down the left, then a row of rarity chips and the item grid in the right column.
-- Only the grid scrolls, and only up and down.

local Config = require(script.Parent.Config)

local StyleMenuLayout = {}

StyleMenuLayout.Categories = 5 -- Pets, Hats, Backs, Moves, Emotes (CustomizeFilter.Kinds)
StyleMenuLayout.Margin = 12 -- the cabinet panel's margin all round
StyleMenuLayout.TitleRow = 52 -- the tilted title tab and the Close: the body starts under it on a tall screen
StyleMenuLayout.TabRow = 44 -- the same row beside the rail on a short screen (tab 38 at y 4, Close 44)
StyleMenuLayout.Gap = 8 -- between regions, chips and tiles
StyleMenuLayout.ChipHeight = Config.UIKit.MinTap
StyleMenuLayout.TileMin = 96 -- the narrowest an item tile gets
StyleMenuLayout.ScrollBar = 8 -- the grid's scroll bar and the room beside it
StyleMenuLayout.MaxPanel = { w = 820, h = 640 }
StyleMenuLayout.CompactRail = 124 -- px: icon and two lines side by side
StyleMenuLayout.RailMin, StyleMenuLayout.RailMax = 116, 136 -- px: icon above two lines
StyleMenuLayout.ButtonMin, StyleMenuLayout.ButtonMaxCompact, StyleMenuLayout.ButtonMax = 44, 56, 104
StyleMenuLayout.ButtonStackedFrom = 72 -- a rail button this tall puts its icon above the words

-- A screen shorter than this (a phone held sideways) is "compact": the rail takes the full height and the title shares the right
-- column. The same threshold the games use (Config.UIKit.CompactHeight).
function StyleMenuLayout.isCompact(screenH: number): boolean
	return screenH < Config.UIKit.CompactHeight
end

-- How many rows `widths` (px) fill when they flow left to right in `available` px with `gap` between them and wrap (what a
-- horizontal UIListLayout with Wraps does).
function StyleMenuLayout.chipRows(widths: { number }, available: number, gap: number?): number
	local space = gap or StyleMenuLayout.Gap
	local rows, used = 1, 0
	for _, w in widths do
		if used > 0 and used + space + w > available then
			rows += 1
			used = 0
		end
		used += (if used > 0 then space else 0) + w
	end
	return rows
end

-- The height of `rows` rows of chips.
function StyleMenuLayout.chipsHeight(rows: number): number
	return rows * StyleMenuLayout.ChipHeight + (rows - 1) * StyleMenuLayout.Gap
end

-- The whole window for a screen of `w` x `h` (the Menus ScreenGui's size, the safe area) and `chipRows` rows of chips.
function StyleMenuLayout.resolve(w: number, h: number, chipRows: number?)
	local L = StyleMenuLayout
	local compact = L.isCompact(h)
	local panelW = math.min(w * (if compact then 0.96 else 0.92), L.MaxPanel.w)
	local panelH = math.min(h * (if compact then 0.96 else 0.88), L.MaxPanel.h)
	local contentW, contentH = panelW - 2 * L.Margin, panelH - 2 * L.Margin
	local bodyTop = if compact then 0 else L.TitleRow
	local bodyH = contentH - bodyTop

	-- the rail: five buttons, evenly spaced, the full height of the body
	local gap = if compact then L.Gap else 12 -- the least; the leftover height is shared out between the buttons below
	local buttonH = math.floor((bodyH - (L.Categories - 1) * gap) / L.Categories)
	if buttonH < L.ButtonMin and compact then
		gap = 4 -- a very short screen: 44 px buttons stay, the gaps shrink
		buttonH = math.max(L.ButtonMin, math.floor((bodyH - (L.Categories - 1) * gap) / L.Categories))
	end
	buttonH = math.clamp(buttonH, L.ButtonMin, if compact then L.ButtonMaxCompact else L.ButtonMax)
	gap = math.max(gap, math.floor((bodyH - L.Categories * buttonH) / (L.Categories - 1))) -- the rail ends where the grid does
	local stacked = buttonH >= L.ButtonStackedFrom
	local railW = if compact then L.CompactRail else math.clamp(math.floor(contentW * 0.16), L.RailMin, L.RailMax)
	local rail = { x = 0, y = 0, w = railW, h = L.Categories * buttonH + (L.Categories - 1) * gap, buttonH = buttonH, gap = gap, stacked = stacked }

	-- the right column: chips, then the grid
	local colX = railW + L.Gap
	local colW = contentW - colX
	local top = if compact then L.TabRow + L.Gap else 0 -- on a short screen the title row is the column's first row
	local rows = chipRows or 1
	local chipsH = L.chipsHeight(rows)
	local chips = { x = colX, y = top, w = colW, h = chipsH, rows = rows }
	local gridY = top + chipsH + L.Gap
	local grid = { x = colX, y = gridY, w = colW, h = bodyH - gridY }
	local inner = colW - L.ScrollBar
	local columns = math.clamp(math.floor((inner + L.Gap) / (L.TileMin + L.Gap)), 2, 6)
	local cellW = math.floor((inner - (columns - 1) * L.Gap) / columns)

	return {
		compact = compact,
		panel = { w = panelW, h = panelH },
		content = { w = contentW, h = contentH },
		bodyTop = bodyTop,
		body = { w = contentW, h = bodyH },
		titleInset = if compact then colX else 0, -- the title tab's x shift (the tab sits over the right column)
		rail = rail,
		chips = chips,
		grid = grid,
		columns = columns,
		cellW = cellW,
	}
end

return StyleMenuLayout
