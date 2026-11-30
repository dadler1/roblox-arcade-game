--!nonstrict
-- The numbers of the one window family (UI.window in client/UI.luau; card ui-window-family, requirement R-0037): Menus, Quests,
-- Gift, Aura Battles and the venue Results card share one frame, one tilted title tab and one red Close. Also the geometry of a
-- chunky button's lit face, so it is centred on the button whatever the icon and words are. Pure numbers, so Lune tests them
-- (tests/specs/windowlayout.spec.luau).

local CloseLayout = require(script.Parent.CloseLayout)
local Config = require(script.Parent.Config)

local WindowLayout = {}

-- The window ---------------------------------------------------------------------------------------------------------

WindowLayout.MarginX = 8 -- px: a window is never closer than this to the screen's left and right edges
WindowLayout.MarginY = 16 -- px: nor to the top and bottom of the usable area (so the window is 291 px high on a 323 px area)
WindowLayout.TitleHeight = 38 -- px: the tilted title tab
WindowLayout.TitleX = 2 -- px: the tab's left edge in the content box
WindowLayout.TitleY = 4
WindowLayout.TitlePadX = 16 -- px: space inside the tab on each side of the title
WindowLayout.TitleSize = 26 -- px: the title's type
WindowLayout.TitleSizeSmall = 22 -- px: when 26 would crowd the right cluster; never smaller
WindowLayout.TitleTilt = -2 -- degrees
WindowLayout.TitleHysteresis = 8 -- px: a title that shrank to TitleSizeSmall grows back only with this much more room (stops the 26/22 flip-flop)
WindowLayout.ClusterGap = 8 -- px: least space between the tab's end and whatever sits at the right (Close, a ticket pill)
WindowLayout.BodyTop = 52 -- px: where the body starts under the content's top (the 44 px Close plus 8)
WindowLayout.ContentInset = 12 -- px: the panel's padding all round

-- Where the title tab's colour comes from: the window's own identity colour, named by a UI.Colors key (client/UI.luau). The colour
-- shows on the title tab and on one key button only; the frame, outline and gloss are the same in every window.
WindowLayout.Identity = {
	Quests = "Accent", -- gold
	Gift = "Pink", -- the palette's magenta
	Aura = "Purple",
	Results = "Green", -- the lime tab of the venue Results card
	Mastery = "Cyan", -- the Mastery window (R-0048 P4)
}

-- The window's width and height on a screen `screenW` wide whose usable height is `usableH`, for a window that grows to at most
-- `maxW` by `maxH` (UI.window sets Size to the screen less the margins and caps it with a UISizeConstraint).
function WindowLayout.size(screenW: number, usableH: number, maxW: number, maxH: number): (number, number)
	return math.min(maxW, screenW - WindowLayout.MarginX * 2), math.min(maxH, usableH - WindowLayout.MarginY * 2)
end

-- The title's type size. `titleW` is the title's width at TitleSize, `contentW` the content box's width, `titleInset` how far the tab
-- is pushed right (the Style window shares its row with a rail), `extraRight` the width of anything else at the right of the row
-- besides Close (the Wheels window's ticket pill, with its gap). The tab shrinks from 26 to 22, never below, when it would end less
-- than ClusterGap before the right cluster.
function WindowLayout.titleSize(titleW: number, contentW: number, titleInset: number?, extraRight: number?): number
	local tabEnd = WindowLayout.TitleX + (titleInset or 0) + titleW + WindowLayout.TitlePadX * 2
	local clusterStart = contentW - Config.UIKit.MinTap - (extraRight or 0)
	if tabEnd + WindowLayout.ClusterGap <= clusterStart then
		return WindowLayout.TitleSize
	end
	return WindowLayout.TitleSizeSmall
end

-- One step of the title's fit (client/UI.titleTab). `current` is the title's TextSize now and `boundsX` its TextBounds.X at that size.
-- Measuring at the small size and scaling up to 26 is off by a pixel or two, so a title right at the edge used to flip between 26 and 22
-- on every TextBounds change until the engine stopped it ("Maximum event re-entrancy depth exceeded for TextBoundsChanged", bot
-- findings 2026-11-18). A title that is small now needs TitleHysteresis more room to grow back, so the answer settles after one step.
function WindowLayout.stepTitleSize(current: number, boundsX: number, contentW: number, titleInset: number?, extraRight: number?): number
	local atFull = boundsX * WindowLayout.TitleSize / current
	local extra = if current <= WindowLayout.TitleSizeSmall then WindowLayout.TitleHysteresis else 0
	return WindowLayout.titleSize(atFull, contentW, titleInset, (extraRight or 0) + extra)
end

-- The window's pieces in the content box (x, y from its top-left): the tab at its start (width `titleW` at the title's size),
-- the Close at the top-right corner and the body under both. Used by the specs and the overlap checks.
function WindowLayout.parts(contentW: number, contentH: number, titleW: number, titleInset: number?)
	local close = CloseLayout.rect(contentW, 0)
	local tab = {
		x = WindowLayout.TitleX + (titleInset or 0),
		y = WindowLayout.TitleY,
		w = titleW + WindowLayout.TitlePadX * 2,
		h = WindowLayout.TitleHeight,
	}
	local body = { x = 0, y = WindowLayout.BodyTop, w = contentW, h = contentH - WindowLayout.BodyTop }
	return { tab = tab, close = close, body = body }
end

-- The chunky button's lit face --------------------------------------------------------------------------------------------

WindowLayout.FaceInset = 4 -- px: from the button's edge in to the inner rim
WindowLayout.IconGap = 8 -- px: between a button's icon and its words (one scale step: 4/8/12/16)
WindowLayout.ShineInset = 2 -- px: the gloss strip is this far in from each side of the button
WindowLayout.ShineTop = 3 -- px: the gloss strip's distance below the button's top edge
WindowLayout.ShineHeight = 4 -- px

-- A button's UIPadding is { left, right, top, bottom } in px. Its children are placed inside that padding, so a frame meant to
-- cover the whole button (the inner rim) or to sit at its middle (the gloss) must undo the padding. The old rim was a fixed
-- `-6,-2` and `+12,+4`, which is right only for left padding 10 and right padding 10; an icon beside the words grows the left padding
-- and pushed the rim, and the gloss, to the right (UI-27).
function WindowLayout.rim(pad: { left: number, right: number, top: number, bottom: number })
	local inset = WindowLayout.FaceInset
	return {
		x = inset - pad.left, -- offset of the rim's top-left corner inside the padded box
		y = 1 - pad.top,
		w = pad.left + pad.right - inset * 2, -- offset added to scale width 1 of the padded box
		h = pad.top + pad.bottom - 2,
	}
end

-- The gloss strip, anchored at its top centre: offset x from the padded box's centre, y from its top, and the width offset added to
-- scale width 1 of the padded box.
function WindowLayout.shine(pad: { left: number, right: number, top: number, bottom: number })
	return {
		x = (pad.right - pad.left) / 2,
		y = WindowLayout.ShineTop - pad.top,
		w = pad.left + pad.right - WindowLayout.ShineInset * 2,
	}
end

-- The icon of a button that also has words: where its left edge goes (from the padded box's left edge, a negative number reaches
-- into the padding) so that the icon and the words are ONE group centred on the button. `textW` is the words' width, `buttonW` the
-- button's. The words are centred in the padded box, which is the group's centre shifted by half the icon and gap, so this and the
-- left padding `iconPx + gap` agree.
function WindowLayout.iconLeft(buttonW: number, padLeft: number, iconPx: number, textW: number, gap: number?): number
	local g = gap or WindowLayout.IconGap
	local groupW = iconPx + g + textW
	return (buttonW - groupW) / 2 - padLeft
end

-- The face's centre minus the button's centre, in px, for a button `buttonW` by `buttonH` with padding `pad`: the spec's measure of
-- UI-27. Zero for every padding when the rim is placed by `rim`.
function WindowLayout.faceOffset(buttonW: number, buttonH: number, pad: { left: number, right: number, top: number, bottom: number })
	local r = WindowLayout.rim(pad)
	local left = pad.left + r.x
	local top = pad.top + r.y
	local width = buttonW - pad.left - pad.right + r.w
	local height = buttonH - pad.top - pad.bottom + r.h
	return left + width / 2 - buttonW / 2, top + height / 2 - buttonH / 2
end

-- Like faceOffset, but for a face that was placed for the padding `built` while the button now has the padding `live` (the padding grew
-- after the button was made and nobody placed the face again): the verifier's V2 on the Wheels list's Odds buttons, whose icon took the
-- left padding from 10 to 32 and left the face 11 px right of centre. Zero when `built` equals `live`.
function WindowLayout.faceOffsetAfter(
	buttonW: number,
	buttonH: number,
	built: { left: number, right: number, top: number, bottom: number },
	live: { left: number, right: number, top: number, bottom: number }
)
	local r = WindowLayout.rim(built)
	local left = live.left + r.x
	local top = live.top + r.y
	local width = buttonW - live.left - live.right + r.w
	local height = buttonH - live.top - live.bottom + r.h
	return left + width / 2 - buttonW / 2, top + height / 2 - buttonH / 2
end

-- Windows that take the height of their content (card gate-panel-fixes, R-0061; docs/ui/gate-panel-fixes.md) ----------------

-- A window's height for a body `bodyH` high: the padding above, the title row, the body, the padding below.
function WindowLayout.fitHeight(bodyH: number): number
	return WindowLayout.ContentInset * 2 + WindowLayout.BodyTop + bodyH
end

-- The pack that earns the "Best value" tag: the one that gives strictly more tickets for each Robux than EVERY other pack on
-- sale. nil on a tie, and with fewer than two packs on sale: a tag with nothing to compare is not a true claim.
function WindowLayout.bestValue(products: { [string]: any }, order: { string }): string?
	local sold = {}
	for _, key in order do
		local p = products[key]
		if p and p.enabled and (p.price or 0) > 0 and (p.tickets or 0) > 0 then
			table.insert(sold, { key = key, tickets = p.tickets, price = p.price })
		end
	end
	if #sold < 2 then
		return nil
	end
	for _, a in sold do
		local best = true
		for _, b in sold do
			if a ~= b and a.tickets * b.price <= b.tickets * a.price then
				best = false
			end
		end
		if best then
			return a.key
		end
	end
	return nil
end

-- The extra tickets the pack `key` gives over the best rate of every other pack on sale (R-0065): Medium 350 for 150 R$
-- against Small at 2 tickets a Robux gives 50. Rounded down, so the tag never claims more than the player gets. nil when
-- the pack is not the best value or the bonus is under 1 ticket: then the Shop shows no number.
function WindowLayout.bonusTickets(products: { [string]: any }, order: { string }, key: string): number?
	if WindowLayout.bestValue(products, order) ~= key then
		return nil
	end
	local p = products[key]
	local rate = 0
	for _, other in order do
		local o = products[other]
		if other ~= key and o and o.enabled and (o.price or 0) > 0 and (o.tickets or 0) > 0 then
			rate = math.max(rate, o.tickets / o.price)
		end
	end
	local bonus = math.floor(p.tickets - p.price * rate + 1e-9)
	return if bonus >= 1 then bonus else nil
end

-- The Shop window on a screen `safeW` by `safeH`. `state` is "list" (also while loading) or "message" (restricted or
-- unavailable: one block of words). Returns w (the window's cap), h, stacked (Buy under the name) and rowH.
function WindowLayout.shop(safeW: number, safeH: number, state: string, packs: number)
	local M = Config.MenuLayout
	local stacked = safeW < M.ShopStackBelow
	if state == "message" then
		return { w = M.ShopMaxW, h = WindowLayout.fitHeight(M.ShopMessageH), stacked = stacked, rowH = 0 }
	end
	local gap = 12
	local rowH = M.ShopRowStacked
	if not stacked then
		local room = safeH - WindowLayout.MarginY * 2 - WindowLayout.fitHeight(M.ShopFooterH + packs * gap)
		rowH = math.clamp(math.floor(room / packs), M.ShopRowMin, M.ShopRow)
	end
	local h = WindowLayout.fitHeight(packs * (rowH + gap) + M.ShopFooterH)
	return { w = M.ShopMaxW, h = h, stacked = stacked, rowH = rowH }
end

-- The words of one goal row, `innerH` px high inside its padding: the title, the progress bar's row and, when `tagged`, the
-- note under them. Returns { title, bar, tag? } as { y, h }; every box ends inside the row.
function WindowLayout.goalRow(innerH: number, tagged: boolean): any
	local barH = WindowLayout.GoalBarH
	if tagged then
		local tagH = WindowLayout.GoalTagH
		local titleH = innerH - barH - tagH - 2
		return { title = { y = 0, h = titleH }, bar = { y = titleH + 1, h = barH }, tag = { y = innerH - tagH, h = tagH } }
	end
	local barY = math.min(math.floor(innerH * 0.62), innerH - barH)
	return { title = { y = 0, h = math.min(math.floor(innerH * 0.55), barY) }, bar = { y = barY, h = barH } }
end
WindowLayout.GoalBarH = 22
WindowLayout.GoalTagH = 16

-- The Goals window on a screen `safeW` by `safeH`. `state` is "unlocked" or anything else (locked, loading, error), `slots`
-- the daily goals. Returns w and h (the window's cap), compact (two columns: a short screen), big, rowH, weeklyH, icon and
-- wide.
function WindowLayout.goals(safeW: number, safeH: number, state: string, slots: number)
	local Q = Config.Quests
	local E = Config.MenuLayout.GoalsEmpty
	local short = safeH < Config.UIKit.CompactHeight - 58
	local wide = not short and safeW >= 600
	if state ~= "unlocked" then
		local icon = if wide then E.wideIcon else E.icon
		-- the icon, 12, the line, 16, the button
		local line = if wide then 34 else 28
		return {
			w = if wide then E.wideW else E.w,
			h = WindowLayout.fitHeight(icon + 12 + line + 16 + 52),
			compact = false,
			big = false,
			rowH = 0,
			weeklyH = 0,
			icon = icon,
			line = line,
			wide = wide,
		}
	end
	local maxW = Q.PanelMax.X
	local compact = safeH - WindowLayout.MarginY * 2 < Q.CompactBelow
	local big = not compact and math.min(maxW, safeW - WindowLayout.MarginX * 2) >= 560
	-- a phone held upright takes 80 px rows, so a long goal wraps to two lines instead of being cut
	local rowH = if big then 88 elseif compact then 64 else 80
	-- the two-column card is as high as the three rows beside it; the stacked card holds its content (title, pips, paid line)
	local weeklyH = if compact then 130 else 112
	local rows = slots * rowH + math.max(0, slots - 1) * 8
	local bodyH
	if compact then
		bodyH = math.max(rows, weeklyH + 8 + 44 + 8 + 18) -- the rows beside the weekly card, the swap button and its caption
	else
		bodyH = rows + 8 + weeklyH + 8 + 44 + 8 + 22
	end
	return {
		w = maxW,
		h = math.min(Q.PanelMax.Y, WindowLayout.fitHeight(bodyH)),
		compact = compact,
		big = big,
		rowH = rowH,
		weeklyH = weeklyH,
		icon = 0,
		line = 0,
		wide = wide,
	}
end

return WindowLayout
