--!nonstrict
-- The tournament sign-up banner's layout (client/Tournament.luau; tests/specs/tournamentlayout.spec.luau). A compact strip, 60 to 80 px
-- high, never over the middle of the screen or the thumb corners:
--   [ heading                 ] [ Join ] [X]
--   [ line (timer, count)     ]
-- Where it goes (T5, UI-08): on a wide or landscape screen it DOCKS at the top edge, in the free strip between the HUD's two top
-- clusters (the ticket readout and "+" at the left, the doors' row at the right), at the doors' own top (12 px); it never lies over
-- the avatar, the aura tag or the Goals door. On a phone held upright that strip has no room (the doors wrap to two rows), so it sits
-- directly under the doors' row, right of the menu column, as before.
-- "card" is the first look of a new sign-up (heading, a line, the no-aura-taken note when the take is on); "pill" is the
-- slim form (one line, plus Join or Leave when they apply). Both end in the X (CloseLayout). Pure numbers, no padding on
-- the frame (UIPadding would move the X off the banner's own corner).

local CloseLayout = require(script.Parent.CloseLayout)
local Config = require(script.Parent.Config)
local DoorLayout = require(script.Parent.DoorLayout)
local HudLayout = require(script.Parent.HudLayout)

local TournamentLayout = {}

TournamentLayout.NarrowWidth = 600 -- px: a narrower screen (a phone held upright) keeps the banner right of the menu column
TournamentLayout.MenuColumn = 94 -- px: the width that column takes at the left on a narrow screen
TournamentLayout.MaxWidth = 420
TournamentLayout.Margin = 8 -- px: from the screen's edge, and between the banner and what it sits beside or under
TournamentLayout.Pad = 6 -- px: above and below the text inside the card (the card is 58 px of content, held to MinHeight)
TournamentLayout.Side = 12 -- px: the text's left margin inside the banner
TournamentLayout.HeadingHeight = 24
TournamentLayout.LineHeight = 22
TournamentLayout.NoteHeight = 20
TournamentLayout.MinHeight = 60 -- px: the card is never shorter (Join is 44 plus a margin); with the note it is 78, under the 80 cap
TournamentLayout.MaxHeight = 80
TournamentLayout.JoinWidth = 92 -- px: Join or Leave under the doors' row
TournamentLayout.DockedJoinWidth = 64 -- px: in the docked strip (about 270 px wide on a phone in landscape), so the text keeps about 130 px
TournamentLayout.DockMinWidth = 260 -- px: the least the free top strip must be for the banner to dock there
TournamentLayout.DockGap = 8 -- px: between the docked banner and the readout's "+" or the first door

-- The free strip at the top edge between the readout's "+" and the doors' row for a screen size: { x, w }, or nil when the screen is a
-- phone held upright (the doors wrap) or the strip is under DockMinWidth. The doors are counted as all showing, the worst case.
function TournamentLayout.strip(view: { w: number, h: number }): { x: number, w: number }?
	local size = Vector2.new(view.w, view.h)
	if HudLayout.mode(size) == "narrow" then
		return nil
	end
	local present = {}
	for _, id in Config.Doors.Top do
		present[id] = true
	end
	local readout = DoorLayout.readout(size)
	local left = readout.right + TournamentLayout.DockGap
	local right = view.w
	for _, slot in DoorLayout.slots(size, present).slots do
		if slot.pos.Y < readout.bottom then -- the first row, level with the readout
			right = math.min(right, slot.pos.X - TournamentLayout.DockGap)
		end
	end
	if right - left < TournamentLayout.DockMinWidth then
		return nil
	end
	return { x = left, w = right - left }
end

-- The banner's top edge: the doors' own top when it docks at the top edge, else `belowDoors` (Doors.below()).
function TournamentLayout.top(view: { w: number, h: number }, belowDoors: number): number
	return if TournamentLayout.strip(view) then Config.Doors.TicketPosition.Y else belowDoors
end

-- How far the banner pushes the toasts and hints down (Doors.setTopExtra): what it covers below the doors' row plus a margin. A banner
-- docked at the top edge covers only as much of that as its bottom edge runs past it (nothing for the usual card).
function TournamentLayout.reserve(rects: { [string]: any }, belowDoors: number): number
	local b = rects.banner
	return math.max(0, b.y + b.h + TournamentLayout.Margin - belowDoors)
end

-- view: { w, h } of the screen below the engine's top bar; top: the banner's top edge when it does not dock (Doors.below()); kind: "card"
-- or "pill"; hasButton: Join or Leave shows; note: the no-aura-taken line shows (card only). Rects are in the banner's own space,
-- except `banner`, which is in screen space. `docked` is true when the banner sits in the top strip.
function TournamentLayout.compute(view: { w: number, h: number }, top: number, kind: string, hasButton: boolean, note: boolean?): { [string]: any }
	local tap = Config.UIKit.MinTap
	local m = TournamentLayout.Margin
	local strip = TournamentLayout.strip(view)
	local narrow = not strip and view.w < TournamentLayout.NarrowWidth
	local w
	if strip then
		w = math.min(strip.w, view.w * 0.94, TournamentLayout.MaxWidth)
	elseif narrow then
		w = view.w - TournamentLayout.MenuColumn - m
	else
		w = math.min(view.w * 0.94, TournamentLayout.MaxWidth)
	end
	local card = kind == "card"
	local height
	local content = 0
	if card then
		content = TournamentLayout.HeadingHeight + TournamentLayout.LineHeight + (if note then TournamentLayout.NoteHeight else 0)
		height = math.max(TournamentLayout.MinHeight, TournamentLayout.Pad * 2 + content)
	else
		height = CloseLayout.Inset * 2 + tap
	end
	local x
	if strip then
		-- centred on the screen where the strip allows it (it is the screen's own centre), else as near the centre as the strip lets it
		x = math.min(math.max((view.w - w) / 2, strip.x), strip.x + strip.w - w)
	elseif narrow then
		x = view.w - m - w
	else
		x = (view.w - w) / 2
	end
	local out: { [string]: any } = {}
	out.docked = strip ~= nil
	out.banner = { x = x, y = TournamentLayout.top(view, top), w = w, h = height }
	out.close = CloseLayout.rect(w)
	local joinW = if strip then TournamentLayout.DockedJoinWidth else TournamentLayout.JoinWidth
	local right = w - CloseLayout.reserve() -- the right edge of whatever sits beside the X
	if hasButton then
		out.join = { x = right - joinW, y = (height - tap) / 2, w = joinW, h = tap }
		right = out.join.x - CloseLayout.Gap
	end
	local left = TournamentLayout.Side
	local textW = right - left
	if card then
		local y0 = (height - content) / 2
		out.heading = { x = left, y = y0, w = textW, h = TournamentLayout.HeadingHeight }
		out.line = { x = left, y = y0 + TournamentLayout.HeadingHeight, w = textW, h = TournamentLayout.LineHeight }
		if note then
			out.note = { x = left, y = y0 + TournamentLayout.HeadingHeight + TournamentLayout.LineHeight, w = textW, h = TournamentLayout.NoteHeight }
		end
	else
		out.line = { x = left, y = m / 2, w = textW, h = height - m }
	end
	return out
end

return TournamentLayout
