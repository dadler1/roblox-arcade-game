--!nonstrict
-- Lists that never show a cut row at rest (ticket ui-art-and-content, R-0039, findings UI-19 and UI-22). Pure numbers, so Lune tests
-- them (tests/specs/listsnap.spec.luau) and Menus / Mog build from them:
--   * the viewport of a list is n x step - gap tall for a whole n, so the last visible row ends on the viewport's edge;
--   * a released scroll settles on a row top (`snap`), or the nearest start of any row for lists whose rows differ (`snapToStarts`);
--   * the How to Play grid: window, columns, tile and plate sizes for the three device classes, from Config.HowToPlayUI.

local Config = require(script.Parent.Config)
local WindowLayout = require(script.Parent.WindowLayout)

local ListSnap = {}

-- How many whole rows of `step` px (a row and its gap) fit in `available` px; the last row needs no gap under it. At least 1, and
-- at most `total` when the list is shorter than the room.
function ListSnap.rows(available: number, step: number, gap: number, total: number?): number
	local n = math.max(1, math.floor((available + gap) / step))
	if total then
		n = math.min(n, math.max(1, total))
	end
	return n
end

-- The viewport height that shows `n` whole rows, and n.
function ListSnap.viewport(available: number, step: number, gap: number, total: number?): (number, number)
	local n = ListSnap.rows(available, step, gap, total)
	return n * step - gap, n
end

-- The scroll offset a released list settles on: the nearest row top (a multiple of `step`), never past `maxOffset` (canvas height less
-- viewport height). The end of the list is also a stop, so a list whose canvas is not a whole number of rows still ends on its last row.
function ListSnap.snap(offset: number, step: number, maxOffset: number): number
	if maxOffset <= 0 then
		return 0
	end
	local clamped = math.clamp(offset, 0, maxOffset)
	local lower = math.floor(clamped / step) * step
	local best, bestDistance = lower, clamped - lower
	for _, candidate in { math.min(lower + step, maxOffset), maxOffset } do
		if math.abs(candidate - clamped) < bestDistance then
			best, bestDistance = candidate, math.abs(candidate - clamped)
		end
	end
	return best
end

-- The same for rows of different heights: `starts` are the rows' top offsets in the canvas (ascending, the first is 0).
function ListSnap.snapToStarts(offset: number, starts: { number }, maxOffset: number): number
	if maxOffset <= 0 or #starts == 0 then
		return 0
	end
	local clamped = math.clamp(offset, 0, maxOffset)
	local best, bestDistance = 0, math.huge
	for _, start in starts do
		local target = math.min(start, maxOffset)
		local distance = math.abs(target - clamped)
		if distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return best
end

-- The device class the How to Play window is laid out for, from the Menus gui's size (the same split as StyleMenuLayout).
function ListSnap.mode(screenW: number, screenH: number): string
	if screenH < Config.UIKit.CompactHeight then
		return "short"
	elseif screenW < 600 then
		return "narrow"
	end
	return "wide"
end

-- The How to Play window for a Menus gui of `screenW` x `screenH` and `count` guides:
--   mode, window (the Vector2 cap to pass to UI.window), body (w, h), columns, tile (w, h), stacked (art over words), plate, sprite,
--   step (tile plus gap), totalRows, rows (whole rows in the viewport), viewport (its height), more (a More games button is needed)
--   and moreY (the button's top in the body).
function ListSnap.howToPlay(screenW: number, screenH: number, count: number)
	local H = Config.HowToPlayUI
	local mode = ListSnap.mode(screenW, screenH)
	local columns = H.Columns[mode]
	local kind = if mode == "narrow" then H.Stack else (if mode == "wide" then H.RowWide else H.Row)
	local totalRows = math.ceil(count / columns)
	local step = kind.tileH + H.Gap
	local cap = H.Window[mode]
	-- the window shrinks to fit its rows when they all fit under the cap
	local chrome = WindowLayout.BodyTop + 2 * WindowLayout.ContentInset
	local allH = chrome + totalRows * step - H.Gap
	local windowW, windowH = WindowLayout.size(screenW, screenH, cap.X, math.min(cap.Y, allH))
	local bodyW = windowW - 2 * WindowLayout.ContentInset
	local bodyH = windowH - chrome
	local more = totalRows * step - H.Gap > bodyH
	local available = if more then bodyH - H.MoreHeight - H.Gap else bodyH
	local viewport, rows = ListSnap.viewport(available, step, H.Gap, totalRows)
	local tileW = math.floor((bodyW - (columns - 1) * H.Gap) / columns)
	return {
		mode = mode,
		window = Vector2.new(cap.X, math.min(cap.Y, allH)),
		windowSize = { w = windowW, h = windowH },
		body = { w = bodyW, h = bodyH },
		columns = columns,
		tile = { w = tileW, h = kind.tileH },
		stacked = mode == "narrow",
		plate = kind.plate,
		sprite = kind.sprite,
		step = step,
		totalRows = totalRows,
		rows = rows,
		viewport = viewport,
		more = more and rows < totalRows,
		moreY = viewport + H.Gap,
	}
end

return ListSnap
