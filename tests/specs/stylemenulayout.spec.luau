-- The Style (Customize) window's layout (StyleMenuLayout): a rail of five category buttons down the left, rarity chips and the
-- item grid in the right column, on a phone held sideways, a phone held upright, a tablet and a desktop. The numbers Menus.luau
-- builds with are asserted here: tap sizes, gaps, no overlap, the grid tall enough for a row of tiles, columns that fit.

return function(t)
	t.tag("ui")
	local L = t.load("src/shared/StyleMenuLayout.luau")
	local Config = t.load("src/shared/Config.luau")

	local DEVICES = {
		{ name = "phone landscape", w = 750, h = 323 },
		{ name = "phone portrait", w = 401, h = 720 },
		{ name = "tablet", w = 1375, h = 974 },
		{ name = "desktop", w = 1920, h = 1044 },
	}
	local TILE_H = 158 -- UI.TILE_HEIGHT
	-- Estimated chip widths (text plus 24 px of padding): All, Common, Rare, Epic, Legendary, Perks. Menus measures the real ones.
	local CHIPS = { 52, 88, 64, 64, 100, 84 }

	local function rect(r)
		return { x = r.x, y = r.y, w = r.w, h = r.h }
	end
	local function overlap(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end

	for _, dev in DEVICES do
		local compact = L.isCompact(dev.h)
		local colW = nil
		do
			-- the chips' row count depends on the column's width, which depends on the rail: resolve once, count, resolve again
			local first = L.resolve(dev.w, dev.h, 1)
			colW = first.chips.w
		end
		local rows = L.chipRows(CHIPS, colW, L.Gap)
		local r = L.resolve(dev.w, dev.h, rows)
		local name = dev.name .. ": "

		t.equal(name .. "compact only on the short screen", r.compact, dev.name == "phone landscape")
		t.check(name .. "the panel fits the screen", r.panel.w <= dev.w and r.panel.h <= dev.h)
		t.check(name .. "the panel fits the screen with a margin", r.panel.h <= dev.h * 0.97 and r.panel.w <= dev.w * 0.97)

		-- the rail
		t.check(name .. "rail buttons are at least 44 px tall", r.rail.buttonH >= Config.UIKit.MinTap)
		t.check(name .. "rail buttons are 44 px or more wide", r.rail.w >= Config.UIKit.MinTap)
		t.check(name .. "rail gaps are 8 px or more (4 only on a very short screen)", r.rail.gap >= 8 or r.rail.gap == 4)
		t.equal(name .. "the rail height is five buttons and four gaps", r.rail.h, 5 * r.rail.buttonH + 4 * r.rail.gap)
		t.check(name .. "the rail fits the body", r.rail.h <= r.body.h)
		t.check(name .. "the rail ends within 3 px of the body's bottom (" .. r.body.h - r.rail.h .. ")", r.body.h - r.rail.h < 3 or r.rail.gap == 4)
		t.check(
			name .. "the rail leaves under 20 px unused when the buttons can still grow",
			r.body.h - r.rail.h < 20 or r.rail.buttonH >= L.ButtonMax or r.rail.buttonH >= L.ButtonMaxCompact
		)

		-- regions in the body tile it: rail, chips, grid do not overlap, 8 px between the columns
		local rail, chips, grid = rect(r.rail), rect(r.chips), rect(r.grid)
		t.check(name .. "rail and chips do not overlap", not overlap(rail, chips))
		t.check(name .. "rail and grid do not overlap", not overlap(rail, grid))
		t.check(name .. "chips and grid do not overlap", not overlap(chips, grid))
		t.equal(name .. "8 px between the rail and the column", chips.x - (rail.x + rail.w), 8)
		t.equal(name .. "8 px between the chips and the grid", grid.y - (chips.y + chips.h), 8)
		t.check(name .. "the grid ends inside the body", grid.y + grid.h <= r.body.h)
		t.check(name .. "the column ends inside the body", chips.x + chips.w <= r.body.w)

		-- chips
		t.check(name .. "chips fit in " .. rows .. " row(s)", rows >= 1 and rows <= 3)
		if compact then
			t.equal(name .. "the chips are one row on a phone held sideways", rows, 1)
		end
		t.equal(name .. "chips are 44 px tall", r.chips.h, rows * 44 + (rows - 1) * 8)

		-- the grid shows at least a whole row of tiles, and its columns fit
		t.check(name .. "the grid is at least one tile row tall (" .. r.grid.h .. ")", r.grid.h >= TILE_H)
		t.check(name .. "2 to 6 columns", r.columns >= 2 and r.columns <= 6)
		t.check(name .. "tiles are at least " .. L.TileMin .. " px wide (" .. r.cellW .. ")", r.cellW >= L.TileMin)
		t.check(name .. "the columns fit the grid", r.columns * r.cellW + (r.columns - 1) * 8 <= r.grid.w - L.ScrollBar)

		-- the title: on a short screen the tab sits over the right column, clear of the rail
		if compact then
			t.equal(name .. "the title tab starts where the column does", r.titleInset, r.chips.x)
			t.equal(name .. "the body is the whole content", r.bodyTop, 0)
			t.equal(name .. "the chips start under the tab row", r.chips.y, L.TabRow + L.Gap)
		else
			t.equal(name .. "no title shift on a tall screen", r.titleInset, 0)
			t.equal(name .. "the body starts under the title row", r.bodyTop, 52)
			t.equal(name .. "the chips start at the body's top", r.chips.y, 0)
		end
	end

	-- one grid column count per device that has been designed
	t.equal("phone landscape: 5 columns", L.resolve(750, 323, 1).columns, 5)
	t.equal("phone portrait: 2 columns", L.resolve(401, 720, 3).columns, 2)

	-- chipRows
	t.equal("chips that fit are one row", L.chipRows({ 100, 100 }, 208, 8), 1)
	t.equal("chips that do not fit wrap", L.chipRows({ 100, 100 }, 207, 8), 2)
	t.equal("no chips is one row", L.chipRows({}, 100, 8), 1)
	t.equal("a chip wider than the row still gets a row", L.chipRows({ 300 }, 100, 8), 1)
	t.equal("chipsHeight, 1 row", L.chipsHeight(1), 44)
	t.equal("chipsHeight, 3 rows", L.chipsHeight(3), 148)
end
