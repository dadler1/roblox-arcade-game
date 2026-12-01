-- Lists that show whole rows (shared/ListSnap; ticket ui-art-and-content, R-0039, UI-19, UI-22): the viewport is n x step - gap tall for
-- a whole n, a released scroll settles on a row top, and the How to Play window fits its tiles on every device. The client files are
-- searched for the calls that use the module, so removing one fails here.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local ListSnap = t.load("src/shared/ListSnap.luau")
	local Config = t.load("src/shared/Config.luau")
	local HowToPlay = t.load("src/client/HowToPlay.luau")

	-- rows and viewport: for a Snack Bar step of 72 (row 64, gap 8) over many heights, the viewport is whole rows and fits
	local STEP, GAP = Config.UIKit.ListSnap.SnackStep, 8
	for available = 64, 700, 7 do
		local height, n = ListSnap.viewport(available, STEP, GAP)
		t.equal(("%d px: the viewport is n rows less the gap"):format(available), height, n * STEP - GAP)
		t.check(("%d px: the viewport fits the room"):format(available), height <= available or n == 1)
		t.check(("%d px: one more row would not fit"):format(available), (n + 1) * STEP - GAP > available)
	end
	t.equal("a list shorter than the room shows all its rows", select(2, ListSnap.viewport(700, STEP, GAP, 4)), 4)
	t.equal("at least one row on a tiny room", ListSnap.rows(10, STEP, GAP), 1)
	t.equal("the Snack Bar's two-row room (136) is exactly two rows", ListSnap.viewport(136, STEP, GAP), 136)
	t.equal("one pixel short of two rows is one row", select(2, ListSnap.viewport(135, STEP, GAP)), 1)

	-- snap: a released list settles on a row top, never past the end
	for offset = 0, 400, 5 do
		local snapped = ListSnap.snap(offset, STEP, 288)
		t.check(("offset %d settles on a row top or the end (%s)"):format(offset, snapped), snapped % STEP == 0 or snapped == 288)
		t.check(("offset %d settles within half a row (%s)"):format(offset, snapped), math.abs(snapped - math.clamp(offset, 0, 288)) <= STEP / 2 + 1e-6)
	end
	t.equal("35 px settles back to the top", ListSnap.snap(35, STEP, 288), 0)
	t.equal("37 px settles on the next row", ListSnap.snap(37, STEP, 288), 72)
	t.equal("past the end settles on the end", ListSnap.snap(999, STEP, 288), 288)
	t.equal("a list with nothing to scroll stays at 0", ListSnap.snap(40, STEP, 0), 0)
	t.equal("the end of a canvas that is not whole rows is a stop", ListSnap.snap(100, STEP, 110), 110)
	-- rows of different heights (Aura Battles): the nearest row start
	local starts = { 0, 56, 120, 150, 300 }
	t.equal("different rows: settles on the nearest start", ListSnap.snapToStarts(130, starts, 400), 120)
	t.equal("different rows: the end clamps the last start", ListSnap.snapToStarts(390, starts, 310), 300)
	t.equal("different rows: nothing to scroll", ListSnap.snapToStarts(20, starts, 0), 0)

	-- the How to Play window on the four devices (the Menus gui is the screen less the top bar)
	local DEVICES = {
		{ name = "750x381", w = 750, h = 323, mode = "short" },
		{ name = "401x778", w = 401, h = 720, mode = "narrow" },
		{ name = "1375x1032", w = 1375, h = 974, mode = "wide" },
		{ name = "1032x1375", w = 1032, h = 1317, mode = "wide" },
	}
	local H = Config.HowToPlayUI
	for _, dev in DEVICES do
		local L = ListSnap.howToPlay(dev.w, dev.h, #HowToPlay)
		local name = dev.name .. ": "
		t.equal(name .. "mode", L.mode, dev.mode)
		t.check(name .. "the window fits the screen", L.windowSize.w <= dev.w - 16 and L.windowSize.h <= dev.h - 32)
		t.check(name .. "the tiles fit the body's width", L.columns * L.tile.w + (L.columns - 1) * H.Gap <= L.body.w)
		t.check(name .. "the tiles use the body's width (under one column of waste)", L.body.w - (L.columns * L.tile.w + (L.columns - 1) * H.Gap) < L.columns)
		t.equal(name .. "the viewport is whole rows", L.viewport, L.rows * L.step - H.Gap)
		t.check(name .. "the viewport shows at least two rows", L.rows >= 2)
		local used = L.viewport + (if L.more then H.Gap + H.MoreHeight else 0)
		t.check(name .. "the viewport and the More button fit the body (" .. used .. " of " .. L.body.h .. ")", used <= L.body.h)
		t.equal(name .. "More games only when a row is hidden", L.more, L.rows < L.totalRows)
		t.check(name .. "the plate has room: tile height holds the plate and padding", L.tile.h >= L.plate + 2 * H.Pad)
		t.check(name .. "the sprite sits inside the plate with 6 px or more of padding", L.plate - L.sprite >= 12 or L.stacked)
		t.check(name .. "the More button is a 44 px tap", H.MoreHeight >= Config.UIKit.MinTap)
		t.check(name .. "the text is 16 px", H.TextSize == Config.UIKit.MinText)
		if L.stacked then
			-- plate over the words: plate + 8 + name line + 4 + count line + padding all fit the tile
			t.check(name .. "stacked tile holds plate, one name line and the count", L.tile.h >= L.plate + H.PlateGap + 2 * 20 + H.LineGap + H.Pad)
		else
			-- art beside the words: two name lines, the gap and the count line fit the tile's inside height
			t.check(name .. "row tile holds two name lines and the count", L.tile.h - 2 * H.Pad >= H.NameLines * 18 + H.LineGap + 18)
			t.check(name .. "the words column is at least 80 px", L.tile.w - 2 * H.Pad - L.plate - H.PlateGap >= 80)
		end
	end
	local short = ListSnap.howToPlay(750, 323, #HowToPlay)
	t.equal("750x381: three columns of 160", short.columns .. "x" .. short.tile.w, "3x160")
	t.equal("750x381: two whole rows and a More button", short.rows .. "/" .. tostring(short.more), "2/true")
	local narrow = ListSnap.howToPlay(401, 720, #HowToPlay)
	-- eleven guides (Fizz Float, R-0027): six rows, four of them visible, and the More button
	t.equal("401x778: four rows and a More button", narrow.rows .. "/" .. tostring(narrow.more), "4/true")
	t.equal("401x778: two columns", narrow.columns, 2)
	local wide = ListSnap.howToPlay(1375, 974, #HowToPlay)
	t.equal("1375x1032: four columns, three rows, no More button", wide.columns .. "x" .. wide.totalRows .. "/" .. tostring(wide.more), "4x4/false") -- thirteen guides (Bottle Splash Team, R-0073) make a fourth row
	t.equal("a wide window is 694 wide (four 161 px tiles)", wide.windowSize.w, 694)

	-- the client calls the module
	local menus = fs.readFile("src/client/Menus.luau")
	t.check("How to Play lays out through ListSnap.howToPlay", menus:find("ListSnap.howToPlay(", 1, true) ~= nil)
	t.check("the Snack Bar's viewport comes from ListSnap.viewport", menus:find("ListSnap.viewport(", 1, true) ~= nil)
	t.check("lists settle through ListSnap.snap", menus:find("ListSnap.snap(", 1, true) ~= nil)
	local settle = fs.readFile("src/client/ListSettle.luau")
	t.check(
		"the settle asks the mouse directly and clears touches on focus loss (no counter that can stick)",
		settle:find("GetMouseButtonsPressed()", 1, true) ~= nil
			and settle:find("WindowFocusReleased", 1, true) ~= nil
			and settle:find("held += 1", 1, true) == nil
	)
	local mog = fs.readFile("src/client/Mog.luau")
	t.check("Aura Battles settles through ListSnap.snapToStarts", mog:find("ListSnap.snapToStarts(", 1, true) ~= nil)
	t.check(
		"Aura Battles puts the switches in two columns on a short screen",
		mog:find("local twoColumns = gui.AbsoluteSize.Y < Config.UIKit.CompactHeight", 1, true) ~= nil
			and mog:find("CellSize = UDim2.new(0.5, -4, 0, 56)", 1, true) ~= nil
	)
	t.check(
		"Aura Battles keeps its wording (Battles off, Hide aura)",
		mog:find('label = "Battles off"', 1, true) ~= nil and mog:find('label = "Hide aura"', 1, true) ~= nil
	)
end
