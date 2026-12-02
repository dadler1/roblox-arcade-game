-- The Pet Book window's layout (StyleMenuLayout; cards style-menu-tabs and pet-book): a rail of five section buttons down the left and
-- the card grid in the right column, on a phone held sideways, a phone held upright, a tablet and a desktop. The numbers Menus.luau
-- builds with are asserted here: tap sizes, gaps, no overlap, whole cards in the grid, columns that fit, the title row.

return function(t)
	t.tag("ui")
	local L = t.load("src/shared/StyleMenuLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local PetBook = t.load("src/shared/PetBook.luau")

	t.equal("the rail has the five sections", L.Categories, #PetBook.Sections)
	t.equal("a card is Config.PetBook.CardHeight high", L.CardHeight, Config.PetBook.CardHeight)

	-- The screen sizes the Menus gui gets: the mockup frames are 750x381, 401x778 and 1375x1032 (the safe area is a little smaller)
	local DEVICES = {
		{ name = "phone landscape", w = 750, h = 381, compact = true },
		{ name = "phone landscape (safe area)", w = 750, h = 323, compact = true },
		{ name = "phone portrait", w = 401, h = 778, compact = false },
		{ name = "tablet", w = 1375, h = 1032, compact = false },
		{ name = "desktop", w = 1920, h = 1044, compact = false },
	}
	local function rect(r)
		return { x = r.x, y = r.y, w = r.w, h = r.h }
	end
	local function overlap(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end

	for _, dev in DEVICES do
		local r = L.resolve(dev.w, dev.h)
		local name = dev.name .. ": "
		local n = L.Categories

		t.equal(name .. "compact only on the short screen", r.compact, dev.compact)
		t.check(name .. "the panel fits the screen with a margin", r.panel.h <= dev.h * 0.99 and r.panel.w <= dev.w * 0.97)

		-- the rail
		t.check(name .. "rail buttons are at least 44 px tall (" .. r.rail.buttonH .. ")", r.rail.buttonH >= Config.UIKit.MinTap)
		t.check(name .. "rail buttons are 44 px or more wide", r.rail.w >= Config.UIKit.MinTap)
		t.check(name .. "rail gaps are 8 px or more (3 px only on the shortest screen)", r.rail.gap >= 8 or r.rail.gap >= L.CompactGapMin)
		t.equal(name .. "the rail height is the buttons and the gaps", r.rail.h, n * r.rail.buttonH + (n - 1) * r.rail.gap)
		t.check(name .. "the rail fits the body", r.rail.h <= r.body.h)
		t.check(
			name .. "the rail ends within 3 px of the body's bottom (" .. r.body.h - r.rail.h .. ")",
			r.body.h - r.rail.h < 3 or r.rail.gap == L.CompactGapMin
		)

		-- regions in the body tile it: rail and grid do not overlap, 8 px between the columns
		local rail, grid = rect(r.rail), rect(r.grid)
		t.check(name .. "rail and grid do not overlap", not overlap(rail, grid))
		t.equal(name .. "8 px between the rail and the column", grid.x - (rail.x + rail.w), 8)
		t.check(name .. "the grid ends inside the body", grid.y + grid.h <= r.body.h)
		t.check(name .. "the column ends inside the body", grid.x + grid.w <= r.body.w)
		if r.countRow then
			t.check(name .. "the count row does not overlap the grid", not overlap(rect(r.countRow), grid))
			t.equal(name .. "the count row is 44 high", r.countRow.h, Config.UIKit.MinTap)
			local below = if r.rack.kind == "two" then r.rack.y else grid.y -- the goal rack sits between them on a phone held upright
			t.equal(name .. "8 px between the count row and the region under it", below - (r.countRow.y + r.countRow.h), 8)
			t.check(name .. "the count row does not overlap the rail", not overlap(rect(r.countRow), rail))
		end

		-- the grid shows at least a whole row of cards, and its columns fit
		t.check(name .. "the grid is at least one card row tall (" .. r.grid.h .. ")", r.grid.h >= r.cardH)
		t.check(name .. "2 to 6 columns", r.columns >= 2 and r.columns <= 6)
		t.check(name .. "cards are at least " .. L.TileMin .. " px wide (" .. r.cellW .. ")", r.cellW >= L.TileMin)
		t.equal(name .. "every card is " .. r.cardH .. " high", r.cardH, if dev.compact then L.CompactCardHeight else L.CardHeight)
		t.check(name .. "the columns fit the grid", r.columns * r.cellW + (r.columns - 1) * 8 <= r.grid.w - L.ScrollBar)

		-- the title: on a short screen the tab sits over the right column, clear of the rail
		if r.compact then
			t.equal(name .. "the title tab starts where the column does", r.titleInset, r.colX)
			t.equal(name .. "the body is the whole content", r.bodyTop, 0)
			t.equal(name .. "the grid starts under the title row", r.grid.y, L.TabRow + L.Gap)
		else
			t.equal(name .. "no title shift on a tall screen", r.titleInset, 0)
			t.equal(name .. "the body starts under the title row", r.bodyTop, 52)
		end
	end

	-- UI1: the binding layout, 750x381 (the numbers of the mockup)
	do
		local r = L.resolve(750, 381)
		t.equal("750x381: panel width", r.panel.w, 720)
		t.equal("750x381: content", r.content.w, 696)
		t.equal("750x381: grid x", r.grid.x, 132)
		t.equal("750x381: grid y", r.grid.y, 52)
		t.equal("750x381: grid w (the goal rack takes 116, R-0084)", r.grid.w, 448)
		t.check("750x381: grid h is 297 (to a pixel)", math.abs(r.grid.h - 297) <= 1)
		t.equal("750x381: 4 columns (the goal rack, R-0084)", r.columns, 4)
		t.check("750x381: cards 104 wide (tolerance 1)", math.abs(r.cellW - 104) <= 1)
		t.equal("750x381: the rail buttons are 56 high", r.rail.buttonH, 56)
		-- at least 2 full rows of 4 cards (8 cards) are in view (R-0084 decision 2026-12-02: 8 cards with scroll)
		local rows = math.floor((r.grid.h + 8) / (r.cardH + 8))
		t.check("750x381: at least 2 full rows (" .. rows .. ")", rows >= 2)
		t.check("750x381: the pill sits in the title row", r.wideHeader and r.countRow == nil)
		t.equal("750x381: the Hide aura chip is the icon alone, clear of the title tab (card 496)", r.hideLabel, false)
		local tall = L.resolve(1024, 768)
		t.equal("1024x768: the Hide aura chip keeps its words", tall.hideLabel, true)
	end

	-- AC10 and UI1 on the phone's real safe area (the Menus gui is 750x323): 2 whole rows and 56 px rail buttons
	do
		local r = L.resolve(750, 323)
		local rows = math.floor((r.grid.h + 8) / (r.cardH + 8))
		t.check("750x323: 2 full rows (" .. rows .. ", grid " .. r.grid.h .. ", card " .. r.cardH .. ")", rows >= 2 and 2 * r.cardH + 8 <= r.grid.h)
		t.equal("750x323: the card is the compact height", r.cardH, Config.PetBook.CompactCardHeight)
		t.equal("750x323: the rail buttons are 56 high", r.rail.buttonH, 56)
		t.check("750x323: the rail fits the body (" .. r.rail.h .. " of " .. r.body.h .. ")", r.rail.h <= r.body.h)
		t.check("750x323: art + name + rate + 8 fill the card", 4 + r.artSize + Config.PetBook.NameHeight + Config.PetBook.RateHeight + 4 == r.cardH)
		t.check("750x323: cards are at least 96 wide (" .. r.cellW .. ")", r.cellW >= 96)
		local r381 = L.resolve(750, 381)
		t.check("750x381: also 2 full rows of compact cards", 2 * r381.cardH + 8 <= r381.grid.h)
	end

	-- UI2: the phone held upright and the tablet
	do
		local r = L.resolve(401, 778)
		t.equal("401x778: 2 columns", r.columns, 2)
		t.check("401x778: cards at least 96 wide", r.cellW >= 96)
		t.check("401x778: the rail buttons are 103 or 104 high", r.rail.buttonH >= 103 and r.rail.buttonH <= 104)
		t.check("401x778: the count pill has a row of its own", r.countRow ~= nil and r.wideHeader == false)
		t.check("401x778: the grid is 221 wide (to a pixel)", math.abs(r.grid.w - 221) <= 1)
		t.check("401x778: the grid is 2 whole rows or more high (count row and goal rack above it, " .. r.grid.h .. ")", r.grid.h >= 2 * r.cardH + 8)
		local t2 = L.resolve(1375, 1032)
		t.equal("1375x1032: 5 columns (the goal rack, R-0084)", t2.columns, 5)
		t.check("1375x1032: cards at least 96 wide", t2.cellW >= 96)
		-- UI8: the fourth row is not clipped on the tablet (MaxPanel.h 660)
		local fourRows = 4 * t2.cardH + 3 * 8
		t.check("1375x1032: four whole rows fit (" .. fourRows .. " of " .. t2.grid.h .. ")", fourRows <= t2.grid.h)
		t.check("1375x1032: the rail buttons are 103 or 104 high", t2.rail.buttonH >= 103 and t2.rail.buttonH <= 104)
	end

	-- The goal rack (card pet-book-milestones, R-0084; docs/ui/pet-book-milestones.md "Numbers that must hold" 1 to 5). Rects are in
	-- the body; on a phone held sideways the body is the content, on a tall screen the content is the body plus 52 (the title row).
	local function near(a, b)
		return math.abs(a - b) <= 1
	end
	local stubs = #Config.PetBook.Milestones
	t.equal("the rack has one stub a goal (4)", stubs, 4)
	for _, dev in DEVICES do
		local r = L.resolve(dev.w, dev.h)
		local name = dev.name .. ": "
		local rack = r.rack
		t.equal(name .. "the rack has 4 stubs", #rack.stubs, stubs)
		t.check(name .. "the rack does not overlap the grid", not overlap(rect(rack), rect(r.grid)))
		t.check(name .. "the rack does not overlap the rail", not overlap(rect(rack), rect(r.rail)))
		if r.countRow then
			t.check(name .. "the rack does not overlap the count row", not overlap(rect(rack), rect(r.countRow)))
		end
		t.check(name .. "the rack ends inside the body", rack.y + rack.h <= r.body.h + 0.01 and rack.x + rack.w <= r.body.w + 0.01)
		for i, s in rack.stubs do
			t.check(name .. "stub " .. i .. " is a 44 px target or more", math.min(s.w, s.h) >= Config.UIKit.MinTap)
			if i > 1 then
				local p = rack.stubs[i - 1]
				local gap = if s.y == p.y then s.x - (p.x + p.w) else s.y - (p.y + p.h)
				t.check(name .. "8 px between stubs " .. i - 1 .. " and " .. i .. " (" .. gap .. ")", near(gap, 8))
			end
		end
		if rack.kind ~= "two" then
			t.equal(name .. "8 px from the grid to the rack", rack.x - (r.grid.x + r.grid.w), 8)
			t.equal(name .. "the rack starts at the grid's top", rack.y, r.grid.y)
		else
			t.equal(name .. "8 px from the rack to the grid", r.grid.y - (rack.y + rack.h), 8)
		end
	end
	do -- 1 and 2: 750x323 usable, the binding layout
		local r = L.resolve(750, 323)
		local rack = r.rack
		t.equal("750x323: rack kind col", rack.kind, "col")
		t.check("750x323: grid at (132, 52), 448 x 240", r.grid.x == 132 and r.grid.y == 52 and r.grid.w == 448 and near(r.grid.h, 240))
		t.equal("750x323: 4 columns", r.columns, 4)
		t.check("750x323: cards 104 x 112", near(r.cellW, 104) and r.cardH == 112)
		t.check("750x323: two whole rows (232 of 240)", 2 * r.cardH + 8 <= r.grid.h)
		t.check("750x323: rack at (588, 52), 108 wide", rack.x == 588 and rack.y == 52 and rack.w == 108)
		local ys = {}
		for _, s in rack.stubs do
			t.check("750x323: stub 108 x 52", near(s.w, 108) and near(s.h, 52))
			table.insert(ys, s.y)
		end
		t.deepEqual("750x323: stubs at y 52, 112, 172, 232", ys, { 52, 112, 172, 232 })
		local row1Top, row1Bottom = r.grid.y, r.grid.y + r.cardH
		local row2Top, row2Bottom = row1Bottom + 8, row1Bottom + 8 + r.cardH
		local s = rack.stubs
		t.check("750x323: stubs 1 and 2 span card row 1", near(s[1].y, row1Top) and near(s[2].y + s[2].h, row1Bottom))
		t.check("750x323: stubs 3 and 4 span card row 2", near(s[3].y, row2Top) and near(s[4].y + s[4].h, row2Bottom))
		t.equal("750x323: width adds up (rail 124 + 8 + grid 448 + 8 + rack 108 = 696)", r.rail.w + 8 + r.grid.w + 8 + rack.w, r.content.w)
	end
	do -- 4: 401x720 usable (a phone held upright); content y = body y + 52
		local r = L.resolve(401, 720)
		local rack = r.rack
		t.equal("401x720: rack kind two", rack.kind, "two")
		t.check("401x720: the count row is 221 x 44 at (124, 52)", near(r.countRow.w, 221) and r.countRow.x == 124 and r.countRow.y + r.bodyTop == 52)
		t.check("401x720: stubs 106.5 x 52", near(rack.stubs[1].w, 106.5) and rack.stubs[1].h == 52)
		t.check("401x720: stub rows at y 104 and 164", rack.stubs[1].y + r.bodyTop == 104 and rack.stubs[3].y + r.bodyTop == 164)
		t.check(
			"401x720: grid at (124, 224), 221 wide, 385 high",
			r.grid.x == 124 and r.grid.y + r.bodyTop == 224 and near(r.grid.w, 221) and near(r.grid.h, 385)
		)
		t.check("401x720: 2 columns of 102", r.columns == 2 and near(r.cellW, 102))
		t.check("401x720: two whole rows (280 of 385)", 2 * r.cardH + 8 <= r.grid.h)
	end
	do -- 5: 1375x974 usable (a tablet)
		local r = L.resolve(1375, 974)
		local rack = r.rack
		t.equal("1375x974: rack kind row", rack.kind, "row")
		t.check("1375x974: rack at (688, 52)", rack.x == 688 and rack.y + r.bodyTop == 52)
		local ys = {}
		for _, s in rack.stubs do
			t.check("1375x974: stub 108 x 136", s.w == 108 and s.h == 136)
			table.insert(ys, s.y + r.bodyTop)
		end
		t.deepEqual("1375x974: stubs at y 52, 196, 340, 484", ys, { 52, 196, 340, 484 })
		t.check("1375x974: grid (135, 52) 545 x 584", r.grid.x == 135 and r.grid.y + r.bodyTop == 52 and r.grid.w == 545 and near(r.grid.h, 584))
		t.check("1375x974: 5 columns of at least 96 (" .. r.cellW .. ")", r.columns == 5 and r.cellW >= 96)
		t.check("1375x974: 4 whole rows (568 of 584)", 4 * r.cardH + 3 * 8 <= r.grid.h)
		for i, s in rack.stubs do
			t.check("1375x974: stub " .. i .. " top is a card row top", near(s.y, r.grid.y + (i - 1) * (r.cardH + 8)))
		end
	end

	-- Menus builds the window from the layout
	local fs = require("@lune/fs")
	local menus = fs.readFile("src/client/Menus.luau")
	t.check("Menus reads StyleMenuLayout.resolve", menus:find("StyleMenuLayout.resolve(", 1, true) ~= nil)
	t.check("the grid scrolls up and down only", menus:find("Enum.ScrollingDirection.Y", 1, true) ~= nil)
	t.check("the canvas is fixed from PetBook.canvasHeight", menus:find("PetBook.canvasHeight(", 1, true) ~= nil)
	t.check("nothing scrolls sideways (no wrapping chip row)", menus:find("Wraps = true", 1, true) == nil)
	t.check("Menus builds the goal rack from layout.rack", menus:find("layout.rack", 1, true) ~= nil)
end
