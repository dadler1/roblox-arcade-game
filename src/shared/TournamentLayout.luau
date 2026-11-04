--!nonstrict
-- The tournament sign-up banner's layout (client/Tournament.luau; tests/specs/tournamentlayout.spec.luau). A compact strip at the top
-- of the screen, directly under the doors row (and the toasts' slot), never over the middle of the screen or the thumb corners:
--   [ heading                 ] [ Join ] [X]
--   [ line (timer, count)     ]
-- "card" is the first look of a new sign-up (heading, a line, the no-aura-taken note when the take is on); "pill" is the
-- slim form (one line, plus Join or Leave when they apply). Both end in the X (CloseLayout). Pure numbers, no padding on
-- the frame (UIPadding would move the X off the banner's own corner).

local CloseLayout = require(script.Parent.CloseLayout)
local Config = require(script.Parent.Config)

local TournamentLayout = {}

TournamentLayout.NarrowWidth = 600 -- px: a narrower screen (a phone held upright) keeps the banner right of the menu column
TournamentLayout.MenuColumn = 94 -- px: the width that column takes at the left on a narrow screen
TournamentLayout.MaxWidth = 420
TournamentLayout.Margin = 8 -- px: from the screen's edge, and inside the banner round its text
TournamentLayout.Side = 12 -- px: the text's left margin inside the banner
TournamentLayout.HeadingHeight = 24
TournamentLayout.LineHeight = 22
TournamentLayout.NoteHeight = 20
TournamentLayout.JoinWidth = 92

type Rect = { x: number, y: number, w: number, h: number }

-- view: { w, h } of the screen below the engine's top bar; top: the banner's top edge (Doors.below()); kind: "card" or "pill";
-- hasButton: Join or Leave shows; note: the no-aura-taken line shows (card only). Rects are in the banner's own space,
-- except `banner`, which is in screen space.
function TournamentLayout.compute(view: { w: number, h: number }, top: number, kind: string, hasButton: boolean, note: boolean?): { [string]: Rect }
	local tap = Config.UIKit.MinTap
	local m = TournamentLayout.Margin
	local narrow = view.w < TournamentLayout.NarrowWidth
	local w = if narrow then view.w - TournamentLayout.MenuColumn - m else math.min(view.w * 0.94, TournamentLayout.MaxWidth)
	local card = kind == "card"
	local height
	if card then
		height = m + TournamentLayout.HeadingHeight + TournamentLayout.LineHeight + m + (if note then TournamentLayout.NoteHeight else 0)
	else
		height = CloseLayout.Inset * 2 + tap
	end
	local x = if narrow then view.w - m - w else (view.w - w) / 2
	local out: { [string]: Rect } = {}
	out.banner = { x = x, y = top, w = w, h = height }
	out.close = CloseLayout.rect(w)
	local right = w - CloseLayout.reserve() -- the right edge of whatever sits beside the X
	if hasButton then
		out.join = { x = right - TournamentLayout.JoinWidth, y = (height - tap) / 2, w = TournamentLayout.JoinWidth, h = tap }
		right = out.join.x - CloseLayout.Gap
	end
	local left = TournamentLayout.Side
	local textW = right - left
	if card then
		out.heading = { x = left, y = m, w = textW, h = TournamentLayout.HeadingHeight }
		out.line = { x = left, y = m + TournamentLayout.HeadingHeight, w = textW, h = TournamentLayout.LineHeight }
		if note then
			out.note = { x = left, y = m + TournamentLayout.HeadingHeight + TournamentLayout.LineHeight, w = textW, h = TournamentLayout.NoteHeight }
		end
	else
		out.line = { x = left, y = m / 2, w = textW, h = height - m }
	end
	return out
end

return TournamentLayout
