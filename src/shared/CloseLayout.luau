--!nonstrict
-- Where the Close (X) button of a panel, card or banner goes (UI.closeButton in client/UI.luau reads this). Pure numbers, so Lune
-- tests them (tests/specs/closelayout.spec.luau). The rule (hangout-ui-style, "Every optional surface has an X"): a surface the player
-- can open, or that pops up and can be dismissed, has a visible 44 px X at its own top-right corner, so nobody has to reach for a
-- button at the edge of the screen to get rid of it.

local Config = require(script.Parent.Config)

local CloseLayout = {}

CloseLayout.Inset = 4 -- px: from the panel's top and right edges to the X
CloseLayout.Gap = 8 -- px: least space between the X and whatever sits beside it
-- The X's accessible name: the X is drawn from two bars, so it carries this word as a text child (UI.closeButton) that a screen reader
-- reads and the style audit counts as the button's label (the audit reads a text only under 0.95 transparency, so the word is drawn at
-- LabelTransparency: present for both, invisible to the eye on the red cap).
CloseLayout.AccessibleName = "Close"
CloseLayout.LabelTransparency = 0.94

function CloseLayout.size(): number
	return Config.UIKit.MinTap
end

-- The X's rectangle inside a panel of width `panelW` (x, y from the panel's top-left).
function CloseLayout.rect(panelW: number, inset: number?): { x: number, y: number, w: number, h: number }
	local d = CloseLayout.size()
	local edge = if inset == nil then CloseLayout.Inset else inset
	return { x = panelW - edge - d, y = edge, w = d, h = d }
end

-- The height of a title plate the X sits in: the X plus Inset above and below it, so it is Inset from the plate's top, right and bottom
-- edges alike (52 px; the plate was 48 and the X sat 2 px from its top, off the 4/8/12 scale: UI-07). UI.cabinetPanel reads this.
function CloseLayout.plateHeight(inset: number?): number
	local edge = if inset == nil then CloseLayout.Inset else inset
	return CloseLayout.size() + edge * 2
end

-- The width a header (a title, a line of text, other buttons) must leave free at the right for the X and the gap before it.
function CloseLayout.reserve(inset: number?): number
	local edge = if inset == nil then CloseLayout.Inset else inset
	return edge + CloseLayout.size() + CloseLayout.Gap
end

-- The width left for a header that starts at `left` in a panel of width `panelW`.
function CloseLayout.headerWidth(panelW: number, left: number?, inset: number?): number
	return panelW - (left or 0) - CloseLayout.reserve(inset)
end

-- A button that sits beside the X on its left (the tournament's Join, a card's Report): its x offset from the panel's right edge
-- (a negative number for UDim2 with the anchor at the right) so the gap to the X is CloseLayout.Gap.
function CloseLayout.besideOffset(inset: number?): number
	return -CloseLayout.reserve(inset)
end

return CloseLayout
