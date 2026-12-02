--!nonstrict
-- Where everything in the Pet Book window (the old Style menu) goes (cards style-menu-tabs and pet-book, docs/ui/pet-book.md). Pure
-- numbers, so Lune tests them (tests/specs/stylemenulayout.spec.luau) and Menus.openCustomize reads them. Every rect is in pixels,
-- relative to the window's body (the area under the title row; on a short screen the body is the whole content and the title row shares
-- the right column). The shape: a rail of five section buttons down the left, then the card grid in the right column (on a narrow
-- window a count row of its own sits over the grid). Only the grid scrolls, and only up and down.
--
-- The goal rack (card pet-book-milestones, R-0084, docs/ui/pet-book-milestones.md): four ticket stubs, one a Pet Book goal, in the
-- right column. Three shapes, `rack.kind`:
--  * "col" (a phone held sideways): a 108 px column right of the cards, stubs 52 high, two to a compact card row (52 + 8 + 52 = 112).
--  * "row" (a tablet, a desktop): the same column, one stub a card row (136 high when the grid has room for four rows).
--  * "two" (a phone held upright): a 2 x 2 block over the grid, under the count row; the grid starts under it.
-- The rack never scrolls and keeps its four stubs in every state, so the layout never jumps.

local Config = require(script.Parent.Config)

local StyleMenuLayout = {}

StyleMenuLayout.Categories = 5 -- the rail: Mine, Common, Rare, Epic, Legendary (PetBook.Sections)
StyleMenuLayout.Margin = 12 -- the cabinet panel's margin all round
StyleMenuLayout.TitleRow = 52 -- the tilted title tab and the Close: the body starts under it on a tall screen
StyleMenuLayout.TabRow = 44 -- the same row beside the rail on a short screen (tab 38 at y 4, Close 44)
StyleMenuLayout.Gap = 8 -- between regions, chips and tiles
StyleMenuLayout.ChipHeight = Config.UIKit.MinTap -- the header row's height: the Hide aura chip, the count pill and the Close are all this tall
StyleMenuLayout.TileMin = 96 -- the narrowest an item tile gets
StyleMenuLayout.ScrollBar = 8 -- the grid's scroll bar and the room beside it
StyleMenuLayout.MaxPanel = { w = 820, h = 660 } -- 660 (not 640) so four rows of cards fit the tablet grid whole (4 x 136 + 3 x 8 = 568)
StyleMenuLayout.CardHeight = Config.PetBook.CardHeight -- px: every card, owned or dark
StyleMenuLayout.CompactCardHeight = Config.PetBook.CompactCardHeight -- px: the card on a short screen
StyleMenuLayout.CompactArtSize = Config.PetBook.CompactArtSize
StyleMenuLayout.CompactPanelH = 0.98 -- the compact panel's share of the screen height (Menus sets the same scale)
StyleMenuLayout.CompactGapMin = 3 -- px between rail buttons on the shortest screen (56 px buttons stay)
StyleMenuLayout.CompactRail = 124 -- px: icon and two lines side by side
StyleMenuLayout.RailMin, StyleMenuLayout.RailMax = 116, 136 -- px: icon above two lines
StyleMenuLayout.ButtonMin, StyleMenuLayout.ButtonMaxCompact, StyleMenuLayout.ButtonMax = 44, 56, 104
StyleMenuLayout.ButtonStackedFrom = 72 -- a rail button this tall puts its icon above the words
StyleMenuLayout.RackWidth = Config.PetBook.RackWidth -- px: the goal rack's column (R-0084)
StyleMenuLayout.StubHeight = Config.PetBook.StubHeight -- px: a stub on a phone

-- A screen shorter than this (a phone held sideways) is "compact": the rail takes the full height and the title shares the right
-- column. The same threshold the games use (Config.UIKit.CompactHeight).
function StyleMenuLayout.isCompact(screenH: number): boolean
	return screenH < Config.UIKit.CompactHeight
end

-- The whole window for a screen of `w` x `h` (the Menus ScreenGui's size, the safe area).
function StyleMenuLayout.resolve(w: number, h: number)
	local L = StyleMenuLayout
	local compact = L.isCompact(h)
	local panelW = math.min(w * (if compact then 0.96 else 0.92), L.MaxPanel.w)
	local panelH = math.min(h * (if compact then L.CompactPanelH else 0.88), L.MaxPanel.h)
	local contentW, contentH = panelW - 2 * L.Margin, panelH - 2 * L.Margin
	local bodyTop = if compact then 0 else L.TitleRow
	local bodyH = contentH - bodyTop

	-- the rail: Categories buttons, evenly spaced, the full height of the body (one button sits at the top, with no gap)
	local gap = if compact then L.Gap else 12 -- the least; the leftover height is shared out between the buttons below
	local buttonH = math.floor((bodyH - (L.Categories - 1) * gap) / L.Categories)
	if compact then
		-- a phone held sideways: the buttons are 56 px (the rule) and the gaps take what is left, down to CompactGapMin
		buttonH = L.ButtonMaxCompact
		gap = math.floor((bodyH - L.Categories * buttonH) / (L.Categories - 1))
		if gap < L.CompactGapMin then
			gap = L.CompactGapMin
			buttonH = math.max(L.ButtonMin, math.floor((bodyH - (L.Categories - 1) * gap) / L.Categories))
		end
	end
	buttonH = math.clamp(buttonH, L.ButtonMin, if compact then L.ButtonMaxCompact else L.ButtonMax)
	if L.Categories > 1 then
		gap = math.max(gap, math.floor((bodyH - L.Categories * buttonH) / (L.Categories - 1))) -- the rail ends where the grid does
	else
		gap = 0
	end
	local stacked = buttonH >= L.ButtonStackedFrom
	local railW = if compact then L.CompactRail else math.clamp(math.floor(contentW * 0.16), L.RailMin, L.RailMax)
	local rail = { x = 0, y = 0, w = railW, h = L.Categories * buttonH + (L.Categories - 1) * gap, buttonH = buttonH, gap = gap, stacked = stacked }

	-- the right column: the grid. On a wide window the count pill sits in the title row (with the Hide aura chip and the Close); on a
	-- narrow one (a phone held upright) the title row has no room for it, so the pill is a row of its own over the grid.
	local colX = railW + L.Gap
	local colW = contentW - colX
	local wideHeader = contentW >= Config.Aura.HideChip.WideFrom
	local top = if compact then L.TabRow + L.Gap elseif wideHeader then 0 else L.ChipHeight + L.Gap -- compact: the title row is the column's first row
	local countRow = if wideHeader then nil else { x = colX, y = 0, w = colW, h = L.ChipHeight }
	local stubs = #Config.PetBook.Milestones
	local cardH = if compact then L.CompactCardHeight else L.CardHeight
	local rack
	local gridY, gridW = top, colW
	if not compact and not wideHeader then
		-- "two": 2 x 2 over the grid
		local perRow = 2
		local rowsOfStubs = math.ceil(stubs / perRow)
		local stubW = (colW - (perRow - 1) * L.Gap) / perRow
		local rackH = rowsOfStubs * L.StubHeight + (rowsOfStubs - 1) * L.Gap
		rack = { kind = "two", x = colX, y = top, w = colW, h = rackH, stubW = stubW, stubH = L.StubHeight, perRow = perRow }
		gridY = top + rackH + L.Gap
	else
		gridW = colW - L.Gap - L.RackWidth
		local bodyLeft = bodyH - top
		local stubH
		if compact then
			stubH = (cardH - L.Gap) / 2 -- "col": two stubs a card row
		else
			stubH = math.min(cardH, math.floor((bodyLeft - (stubs - 1) * L.Gap) / stubs)) -- "row": one stub a card row
		end
		local rackH = stubs * stubH + (stubs - 1) * L.Gap
		rack = {
			kind = if compact then "col" else "row",
			x = colX + gridW + L.Gap,
			y = top,
			w = L.RackWidth,
			h = rackH,
			stubW = L.RackWidth,
			stubH = stubH,
			perRow = 1,
		}
	end
	-- each stub's rect, top-left first, row by row
	rack.stubs = {}
	for i = 1, stubs do
		local col = (i - 1) % rack.perRow
		local row = math.floor((i - 1) / rack.perRow)
		table.insert(rack.stubs, {
			x = rack.x + col * (rack.stubW + L.Gap),
			y = rack.y + row * (rack.stubH + L.Gap),
			w = rack.stubW,
			h = rack.stubH,
		})
	end
	local grid = { x = colX, y = gridY, w = gridW, h = bodyH - gridY }
	local inner = gridW - L.ScrollBar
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
		countRow = countRow,
		wideHeader = wideHeader,
		-- The Hide aura chip shows its words only where the title row has room. On a short screen the title tab shares the row with the
		-- chip, the count pill (with its goal ticket) and the Close: with the words the chip covered the tab (card 496, R-0084), so it
		-- is the 44 px icon there.
		hideLabel = wideHeader and not compact,
		colX = colX,
		grid = grid,
		columns = columns,
		cellW = cellW,
		cardH = cardH,
		rack = rack,
		artSize = if compact then L.CompactArtSize else Config.PetBook.ArtSize,
	}
end

return StyleMenuLayout
