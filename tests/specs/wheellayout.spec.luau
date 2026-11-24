-- The prize wheel menu's layout on the three project sizes (card wheel-engaging, criteria A12, A15, A16): the
-- pure WheelLayout rectangles, run through the overlap audit. Every region tiles its parent with a gap of 8 or
-- more, the only overlaps are the declared layers, every tap target is 44 px or more, and nothing leaves the
-- panel or the safe area.

local Overlap = require("../../tools/rbxtest/studio/overlap")

-- The safe area is the screen less the top bar (hudlayout.spec uses the same).
local DEVICES = {
	{ name = "phone landscape", w = 750, h = 323 },
	{ name = "phone portrait", w = 401, h = 720 },
	{ name = "tablet", w = 1375, h = 974 },
}

local VIEWS = {
	{ "list", {} },
	{ "list", { tickets = false } },
	{ "list", { plus = false } },
	{ "spin", {} },
	{ "reveal", {} },
	{ "reveal", { perk = true } },
}

-- WheelLayout rects to the audit's rects (ids by position, parents by name).
local function toAudit(result)
	local ids = {}
	for i, r in result.rects do
		ids[r.name] = i
	end
	local out = {}
	for i, r in result.rects do
		local k = r.kind
		out[i] = {
			id = i,
			name = r.name,
			parent = if r.parent then ids[r.parent] else nil,
			x = r.x,
			y = r.y,
			w = r.w,
			h = r.h,
			z = 1,
			visible = true,
			bg = k == "bg",
			image = k == "image",
			text = if k == "text" or k == "button" then "x" else "",
			button = k == "button",
			intended = r.intended,
		}
		if k == "button" and not r.intended then
			out[i].bg = false -- a chip is a hit area: its disc, pips and label are the painting
		end
	end
	-- A plain button paints itself; only the chips (the ones with children) are bare hit areas.
	for _, r in out do
		if r.button and not r.name:find("^Chip") and not r.name:find("^Strip") then
			r.bg = true
		end
	end
	return out
end

local function inside(inner, outer, tol)
	return inner.x >= outer.x - tol
		and inner.y >= outer.y - tol
		and inner.x + inner.w <= outer.x + outer.w + tol
		and inner.y + inner.h <= outer.y + outer.h + tol
end

local function gapBetween(a, b)
	local dx = math.max(a.x - (b.x + b.w), b.x - (a.x + a.w))
	local dy = math.max(a.y - (b.y + b.h), b.y - (a.y + a.h))
	return math.max(dx, dy)
end

return function(t)
	t.tag("ui")
	local WheelLayout = t.load("src/shared/WheelLayout.luau")

	for _, dev in DEVICES do
		for _, v in VIEWS do
			local view, opts = v[1], v[2]
			local label = ("%s %s%s"):format(dev.name, view, if opts.perk then " +perk" elseif opts.tickets == false then " no stub" else "")
			local result = WheelLayout.compute({ w = dev.w, h = dev.h }, view, opts)
			local rects = toAudit(result)
			local findings = Overlap.find(rects, { screen = { w = dev.w, h = dev.h } })
			t.equal(label .. ": no unintended overlap", #findings.overlaps, 0)
			t.equal(label .. ": nothing off-screen", #findings.offscreen, 0)
			t.equal(label .. ": nothing clipped", #findings.clipped, 0)

			local byName = {}
			for _, r in result.rects do
				byName[r.name] = r
			end
			-- Every child is inside its parent, every rect inside the panel (declared layers may poke out of
			-- their own box only by the pointer's few px, which stay inside the wheel's box here).
			local outside = {}
			for _, r in result.rects do
				if r.parent and not inside(r, byName[r.parent], 0.5) then
					table.insert(outside, r.name)
				end
			end
			t.equal(label .. ": every child sits inside its parent " .. table.concat(outside, ","), #outside, 0)
			local panel = byName.Panel
			t.check(label .. ": the panel sits inside the safe area", inside(panel, { x = 0, y = 0, w = dev.w, h = dev.h }, 0.5))

			-- Taps are 44 px or more.
			for _, r in result.rects do
				if r.kind == "button" then
					t.check(("%s: %s is %dx%d, at least 44"):format(label, r.name, r.w, r.h), r.w >= 44 - 1e-6 and r.h >= 44 - 1e-6)
				end
			end
			-- Neighbours that carry taps keep 8 px apart (siblings sharing a parent).
			local list = result.rects
			for i = 1, #list do
				for j = i + 1, #list do
					local a, b = list[i], list[j]
					if a.parent and a.parent == b.parent and a.kind == "button" and b.kind == "button" then
						t.check(("%s: %s and %s are 8 px apart (%.1f)"):format(label, a.name, b.name, gapBetween(a, b)), gapBetween(a, b) >= 8 - 1e-6)
					end
				end
			end
		end

		-- Each list cabinet: the same size, three of them, none touching (gap 8).
		local list = WheelLayout.compute({ w = dev.w, h = dev.h }, "list")
		local cabs = {}
		for _, r in list.rects do
			if r.name:find("^Cab%d$") then
				table.insert(cabs, r)
			end
		end
		t.equal(dev.name .. ": three cabinets", #cabs, 3)
		t.check(dev.name .. ": the cabinets are the same size", cabs[1].w == cabs[2].w and cabs[2].w == cabs[3].w and cabs[1].h == cabs[3].h)
		t.check(dev.name .. ": the cabinets are 8 px apart", gapBetween(cabs[1], cabs[2]) >= 8 - 1e-6 and gapBetween(cabs[2], cabs[3]) >= 8 - 1e-6)
		-- The chips of one wheel are all the same size.
		local sizes = {}
		for _, r in list.rects do
			if r.name:find("^Chip%d") and not (r.name:find("Disc$") or r.name:find("Pips$") or r.name:find("Pct$")) then
				sizes[r.w .. "x" .. r.h] = true
			end
		end
		local count = 0
		for _ in sizes do
			count += 1
		end
		t.equal(
			dev.name .. ": every chip is the same size (none on a phone held sideways)",
			count,
			if WheelLayout.chipsShown(WheelLayout.mode({ w = dev.w, h = dev.h })) then 1 else 0
		)
		-- the pie: 96 px on the phone held sideways (Daniel, 2026-11-08), 92 upright, 240 wide; it and its cabinet fit
		local pieSize = WheelLayout.Sizes[WheelLayout.mode({ w = dev.w, h = dev.h })].pie
		for _, r in list.rects do
			if r.name:find("^Pie%d$") then
				t.equal(dev.name .. ": " .. r.name .. " is " .. pieSize .. " px square", r.w .. "x" .. r.h, pieSize .. "x" .. pieSize)
			end
		end
		-- The title row: the title stops before the stub and the close button.
		local title, close = nil, nil
		for _, r in list.rects do
			if r.name == "Title" then
				title = r
			elseif r.name == "Close" then
				close = r
			end
		end
		t.check(dev.name .. ": the title stops before the close button", title.x + title.w <= close.x)
	end

	-- The plus beside the ticket balance (Daniel, 2026-11-02): on the list only, a full tap target between the title and the
	-- stub, and gone when the player may not buy (plus = false), when the balance is hidden, and on the spin and reveal.
	for _, dev in DEVICES do
		local function find(result, name)
			for _, r in result.rects do
				if r.name == name then
					return r
				end
			end
			return nil
		end
		local safe = { w = dev.w, h = dev.h }
		local list = WheelLayout.compute(safe, "list")
		local plus, stub, title = find(list, "Plus"), find(list, "Stub"), find(list, "Title")
		t.check(dev.name .. ": the list has a plus", plus ~= nil)
		t.check(dev.name .. ": the plus is a full tap target", plus.w >= WheelLayout.Tap and plus.h >= WheelLayout.Tap)
		t.check(dev.name .. ": the plus sits left of the stub and right of the title", plus.x + plus.w <= stub.x and title.x + title.w <= plus.x)
		t.check(dev.name .. ": the plus is in the header", plus.y >= list.header.y and plus.y + plus.h <= list.header.y + list.header.h)
		t.check(dev.name .. ": no plus when purchases are off", find(WheelLayout.compute(safe, "list", { plus = false }), "Plus") == nil)
		t.check(dev.name .. ": no plus without a balance", find(WheelLayout.compute(safe, "list", { tickets = false }), "Plus") == nil)
		t.check(dev.name .. ": no plus on the spin", find(WheelLayout.compute(safe, "spin"), "Plus") == nil)
		t.check(dev.name .. ": no plus on the reveal", find(WheelLayout.compute(safe, "reveal"), "Plus") == nil)
	end

	-- A reveal's way out is two buttons on any device, and nothing else (no respin, no shop).
	for _, dev in DEVICES do
		local reveal = WheelLayout.compute({ w = dev.w, h = dev.h }, "reveal")
		local buttons = {}
		for _, r in reveal.rects do
			if r.kind == "button" and r.name ~= "Close" then
				table.insert(buttons, r.name)
			end
		end
		table.sort(buttons)
		t.equal(dev.name .. ": the reveal offers Done and Wheels only", table.concat(buttons, ","), "Done,Wheels")
	end

	-- The reveal's shelf line: its count label is the row less the glyph and gap, and the longest line ("Emotes 12/40", 12 characters)
	-- must fit that label at the size WheelMenu sets, on every device (UI-12: "Pets 0/58" was 81 px of text in a 77 px label). The
	-- text size is never under the 16 px minimum, and the call site is pinned to the same numbers so a revert fails here.
	do
		local Config = t.load("src/shared/Config.luau")
		local source = require("@lune/fs").readFile("src/client/WheelMenu.luau")
		t.check("the shelf text is at least the minimum size", WheelLayout.ShelfTextSize >= Config.UIKit.MinText)
		t.check(
			"WheelMenu sizes the count label from the shelf numbers",
			source:find("Size = UDim2.new(1, -(WheelLayout.ShelfGlyph + WheelLayout.ShelfGap), 0, 24)", 1, true) ~= nil
				and source:find("MaxTextSize = countSize", 1, true) ~= nil
				and source:find("TextSize = countSize", 1, true) ~= nil
				and source:find("local countSize = WheelLayout.ShelfTextSize", 1, true) ~= nil
		)
		-- The Count block runs from its Name to the close of the UI.label call. Any AutomaticSize in it brings back the UI-12 cause.
		local flat = source:gsub("\r", "")
		local countStart = flat:find('Name = "Count"', 1, true)
		local countEnd = countStart and flat:find("\n%s*}%)", countStart) -- the close of the call at any indent (a reformat keeps it)
		t.check("the Count label block is found in WheelMenu", countStart ~= nil and countEnd ~= nil)
		if countStart and countEnd then
			local block = flat:sub(countStart, countEnd)
			t.check(
				"the Count block holds its Size and Text lines (the block is the whole call)",
				block:find("Size = UDim2.new(", 1, true) ~= nil and block:find("Text = ", 1, true) ~= nil
			)
			t.check("WheelMenu's count label sets no AutomaticSize of any kind", block:find("AutomaticSize", 1, true) == nil)
		end
		t.equal("the measured line: 'Pets 0/58' is 81 px at 20", WheelLayout.shelfTextWidth("Pets 0/58", 20), 81)
		for _, dev in DEVICES do
			local shelf
			for _, view in { { "reveal", {} }, { "reveal", { perk = true } } } do
				for _, r in WheelLayout.compute({ w = dev.w, h = dev.h }, view[1], view[2]).rects do
					if r.name == "Shelf" then
						shelf = r
					end
				end
				local label = WheelLayout.shelfLabelWidth(shelf.w)
				local need = WheelLayout.shelfTextWidth(WheelLayout.ShelfLongest)
				t.check(("%s: the label (%d px) holds %q (%d px)"):format(dev.name, label, WheelLayout.ShelfLongest, need), label >= need)
				t.check(dev.name .. ": the shelf row is tall enough for the text", shelf.h >= WheelLayout.ShelfTextSize)
			end
		end
	end

	-- Balance (Daniel's polish pass, 2026-11-02): the spin screen is one centred group and the reveal block is centred in
	-- its column, on the spacing scale.
	local Config = t.load("src/shared/Config.luau")
	local WheelArt = t.load("src/shared/WheelArt.luau")
	for _, dev in DEVICES do
		for _, view in { "spin", "reveal" } do
			local r = WheelLayout.compute({ w = dev.w, h = dev.h }, view)
			local by = {}
			for _, rect in r.rects do
				by[rect.name] = rect
			end
			local body, wheel, side = by.Body, by.Wheel, by.SideColumn
			if r.mode ~= "narrow" then
				local left = wheel.x - body.x
				local right = (body.x + body.w) - (side.x + side.w)
				t.check(
					("%s %s: equal margins either side of the wheel and its column (%.1f, %.1f)"):format(dev.name, view, left, right),
					math.abs(left - right) <= 1
				)
				t.equal(dev.name .. " " .. view .. ": the wheel and its column are 16 px apart", side.x - (wheel.x + wheel.w), WheelLayout.Space.wheelGap)
				t.check(dev.name .. " " .. view .. ": the column is no wider than its content needs", side.w <= r.sizes.sideMax + 1e-6)
			else
				t.check(
					dev.name .. " " .. view .. ": the wheel is centred across",
					math.abs((wheel.x - body.x) - ((body.x + body.w) - (wheel.x + wheel.w))) <= 1
				)
			end
			if view == "reveal" then
				local card, buttons = by.Card, (if by.Wheels.y > by.Done.y then by.Done else by.Wheels)
				local lowest = math.max(by.Wheels.y + by.Wheels.h, by.Done.y + by.Done.h)
				local topMargin, bottomMargin = card.y - side.y, (side.y + side.h) - lowest
				t.check(
					("%s: the card and its buttons are centred in the column (%.1f, %.1f)"):format(dev.name, topMargin, bottomMargin),
					math.abs(topMargin - bottomMargin) <= 1
				)
				t.check(
					dev.name .. ": 12 px between the card and the buttons",
					math.abs(buttons.y - (card.y + card.h) - WheelLayout.Space.cardGap) < 1e-6 or r.mode == "narrow"
				)
			end
		end
	end

	-- The prizes ride one ring near the rim: clear of the pegs, the hub and each other (each wheel, each wedge that carries one).
	do
		local ring = WheelLayout.Ring
		t.check("the prize chips stay inside the pegs", ring.chipRadius + ring.chipSize / 2 < ring.pegRadius - 0.03)
		t.check("the prize chips stay clear of the hub (0.08)", ring.chipRadius - ring.chipSize / 2 > 0.16)
		t.check(
			"the ring sits out near the rim (outer edge past 0.38, inside the rim band at 0.43)",
			ring.chipRadius + ring.chipSize / 2 > 0.38 and ring.chipRadius + ring.chipSize / 2 < 0.5 - ring.rimWidth - 0.02
		)
		for _, wheel in Config.Wheels do
			for _, w in WheelArt.layout(wheel.odds, Config.WheelSpin.WedgeDegrees) do
				if w.to - w.from >= Config.WheelSpin.ChipMinDegrees then
					local chord = 2 * ring.chipRadius * math.sin(math.rad((w.to - w.from) / 2))
					t.check(
						("%s %s wedge of %.1f degrees: neighbouring prizes do not touch (chord %.3f, chip %.3f)"):format(
							wheel.id,
							w.rarity,
							w.to - w.from,
							chord,
							ring.chipSize
						),
						chord >= ring.chipSize + 0.01
					)
				end
			end
		end
	end

	-- ticket ui-art-and-content (R-0039, UI-14): the list wheel's finish and the sizes it is drawn at
	t.equal("phone held sideways: pie 96", WheelLayout.Sizes.short.pie, 96)
	t.equal("phone held upright: pie 92", WheelLayout.Sizes.narrow.pie, 92)
	t.equal("wide: pie 240", WheelLayout.Sizes.wide.pie, 240)
	t.check(
		"pegs and prize discs only from 100 px up: 96 is clean, 240 is the full wheel",
		not WheelLayout.fullWheel(96) and WheelLayout.fullWheel(240) and not WheelLayout.fullWheel(92)
	)
	t.check(
		"the prize chips are on every cabinet; only the short one has no percentage under them",
		WheelLayout.chipsShown("short")
			and WheelLayout.chipsShown("narrow")
			and WheelLayout.chipsShown("wide")
			and not WheelLayout.chipPercent("short")
			and WheelLayout.chipPercent("narrow")
			and WheelLayout.chipPercent("wide")
	)
	t.check(
		"the finish has a hub and a sheen smaller than the wheel",
		WheelLayout.Finish.HubSize > 0 and WheelLayout.Finish.HubSize < 0.3 and WheelLayout.Finish.SheenSize < 1
	)
	do
		local list = WheelLayout.compute({ w = 750, h = 323 }, "list")
		local names = {}
		for _, r in list.rects do
			names[r.name] = r
		end
		t.check(
			"short: the cabinet holds the name and cost, the pie, four chips and the buttons",
			names.Cab1 ~= nil
				and names.Pie1 ~= nil
				and names.Name1 ~= nil
				and names.Stub1 ~= nil
				and names.Spin1 ~= nil
				and names.Odds1 ~= nil
				and names.Chip1Common ~= nil
				and names.Chip1Rare ~= nil
				and names.Chip1Epic ~= nil
				and names.Chip1Legendary ~= nil
		)
		t.check("short: the pie is at least 8 px from the buttons", names.Spin1.y - (names.Pie1.y + names.Pie1.h) >= 8 - 1e-6)
		t.check(
			"short: the name and the cost stub share a row at the cabinet's top margin",
			names.Name1.y == names.Stub1.y and names.Name1.y - names.Cab1.y == 8
		)
		t.check(
			"short: the cost stub fits right of the name and inside the cabinet",
			names.Stub1.x >= names.Name1.x + names.Name1.w + 8 - 1e-6 and names.Stub1.x + names.Stub1.w <= names.Cab1.x + names.Cab1.w - 8 + 1e-6
		)
		-- R-0051 (Daniel, 2026-11-18): the prize chips on the phone held sideways, so the shimmer shows at every size
		local order = { "Common", "Rare", "Epic", "Legendary" }
		local grid = {}
		for k, rarity in order do
			local chip = names["Chip1" .. rarity]
			grid[k] = chip
			t.check("short: chip " .. rarity .. " is a tap of 44 x 44 or more", chip.w >= 44 and chip.h >= 44)
			t.check("short: chip " .. rarity .. " carries no percentage", names["Chip1" .. rarity .. "Pct"] == nil)
			t.check(
				"short: chip " .. rarity .. " disc is 40 px and inside its chip",
				names["Chip1" .. rarity .. "Disc"].w == 40 and inside(names["Chip1" .. rarity .. "Disc"], chip, 0.5)
			)
			t.check(
				"short: chip " .. rarity .. " is inside the cabinet's margin (8 px)",
				chip.x >= names.Cab1.x + 8 - 1e-6 and chip.x + chip.w <= names.Cab1.x + names.Cab1.w - 8 + 1e-6
			)
		end
		t.check(
			"short: the chips are a 2 x 2 grid, 8 px apart",
			grid[2].x - (grid[1].x + grid[1].w) == 8
				and grid[3].y - (grid[1].y + grid[1].h) == 8
				and grid[1].x == grid[3].x
				and grid[2].x == grid[4].x
				and grid[1].y == grid[2].y
		)
		t.check(
			"short: the chip grid is as tall as the pie and level with it",
			grid[1].y == names.Pie1.y and grid[3].y + grid[3].h == names.Pie1.y + names.Pie1.h
		)
		t.check("short: the chips are 8 px right of the pie", grid[1].x - (names.Pie1.x + names.Pie1.w) >= 8 - 1e-6)
		local roomL = names.Pie1.x + names.Pie1.w + 8
		local roomR = names.Cab1.x + names.Cab1.w - 8
		t.check(
			"short: the chip grid is centred in the room beside the pie (within 1 px)",
			math.abs((grid[1].x - roomL) - (roomR - (grid[2].x + grid[2].w))) <= 1
		)
		t.check(
			"short: the cabinet's margins are equal: 8 px left, top, right and bottom",
			math.abs(names.Pie1.x - names.Cab1.x - 8) < 1e-6
				and math.abs(names.Cab1.y + names.Cab1.h - (names.Spin1.y + names.Spin1.h) - 8) < 1e-6
				and math.abs(names.Odds1.x + names.Odds1.w - roomR) < 1e-6
		)
		t.check("short: the cabinet fits the body (an 8 px gap above the buttons)", names.Cab1.y + names.Cab1.h <= list.body.y + list.body.h + 1e-6)
		t.check("short: the Odds button is 84 px or more and 44 tall", names.Odds1.w >= 84 and names.Odds1.h >= 44)
	end

	-- WheelMenu draws every list pie through listWheel (rim, hub, sheen; the full wheel from 100 px) and the short cabinet has a 2 x 2 chip grid
	do
		local fs = require("@lune/fs")
		local menu = fs.readFile("src/client/WheelMenu.luau")
		local count = select(2, menu:gsub("listWheel%(", ""))
		t.equal("the list draws its three layouts through listWheel (1 definition and 3 calls)", count, 4)
		t.check("the old flat pie call is gone from the list", menu:find("rimWidth = 0.06 })", 1, true) == nil)
		-- the list wheel's own function (the reveal wheel has a hub too, so the whole file proves nothing)
		local from = menu:find("local function listWheel(", 1, true)
		local to = menu:find("-- The title tab ---", 1, true)
		local listWheel = if from and to then menu:sub(from, to) else ""
		t.check(
			"the list wheel draws a hub, a sheen and the rim in the tier colour",
			listWheel:find('Name = "Hub"', 1, true) ~= nil
				and listWheel:find('Name = "Sheen"', 1, true) ~= nil
				and listWheel:find("rim = TIER_TRIM[tier]", 1, true) ~= nil
		)
		t.check("the wide list is the full reveal wheel", listWheel:find("WheelLayout.fullWheel(size)", 1, true) ~= nil)
		-- the tiers: blue, purple, gold, one each (the mockup's cabinet edge)
		t.check(
			"the tier trims are cyan, purple and gold",
			menu:find("local TIER_TRIM = { basic = UI.Colors.Cyan, epic = UI.Colors.Purple, super = UI.Colors.Accent }", 1, true) ~= nil
		)
		-- the cabinets: the chip row is built on narrow and wide, the 2 x 2 grid on short; every cabinet keeps its Odds button
		local shortFrom = menu:find('if mode == "short" then', 1, true)
		local narrowFrom = menu:find('elseif mode == "narrow" then', shortFrom or 1, true)
		local wideFrom = menu:find("local pieRow", narrowFrom or 1, true)
		local shortBranch = if shortFrom and narrowFrom then menu:sub(shortFrom, narrowFrom) else ""
		local narrowBranch = if narrowFrom and wideFrom then menu:sub(narrowFrom, wideFrom) else ""
		t.check(
			"the short cabinet builds the chip grid, not the percentage row",
			shortBranch ~= "" and shortBranch:find("buildChipGrid(", 1, true) ~= nil and shortBranch:find("buildChips(", 1, true) == nil
		)
		t.check("the narrow cabinet builds the chip row", narrowBranch:find("buildChips(", 1, true) ~= nil)
		t.check("the wide cabinet builds the chip row", wideFrom ~= nil and menu:find("buildChips(cab)", wideFrom, true) ~= nil)
		t.check(
			"every cabinet has an Odds button that opens the odds",
			menu:find('text = "Odds",', 1, true) ~= nil
				and menu:find("host.openPrizes(wheel)", 1, true) ~= nil
				and menu:find('odds.Name = "Odds" .. wheel.id', 1, true) ~= nil
		)
	end

	-- V2 (verifier, R-0037): the Odds button's lit face is centred on the button on every size. WheelMenu's withIcon grows the button's left
	-- padding for the icon after UI.chunkyButton placed the rim for the old padding, which left the face 11 px right of centre. The face
	-- must be placed again from the live padding (UI.fitFace), and the numbers say what happens when it is not.
	do
		local WindowLayout = t.load("src/shared/WindowLayout.luau")
		local fs = require("@lune/fs")
		local ICON = 16 -- WheelMenu's Odds icon, withIcon(odds, "list", ..., 16)
		local built = { left = 10, right = 10, top = 3, bottom = 3 } -- UI.chunkyButton's padding for a button with no icon
		local live = { left = ICON + 8 + 8, right = 10, top = 3, bottom = 3 } -- withIcon's padding
		for _, class in { "short", "narrow", "wide" } do
			local S = WheelLayout.Sizes[class]
			local label = "the " .. class .. " Odds button (" .. S.odds .. "x" .. S.spinH .. ")"
			local dx, dy = WindowLayout.faceOffset(S.odds, S.spinH, live)
			t.check(label .. ": the face is centred on x (" .. dx .. ")", math.abs(dx) <= 1)
			t.check(label .. ": the face is centred on y (" .. dy .. ")", math.abs(dy) <= 1)
			local bx = WindowLayout.faceOffsetAfter(S.odds, S.spinH, built, live)
			t.check(label .. ": a face left at the old padding is off centre by 11 (so this spec can fail), " .. bx, math.abs(bx - 11) < 0.01)
			t.equal(label .. ": a face placed for the live padding is centred", WindowLayout.faceOffsetAfter(S.odds, S.spinH, live, live), 0)
		end
		local menu = fs.readFile("src/client/WheelMenu.luau")
		local fit = menu:match("local function withIcon.-\nend\n") or ""
		t.check(
			"withIcon places the face again right after it grows the padding",
			fit:find("PaddingLeft = UDim.new(0, padLeft)", 1, true) ~= nil and fit:find("UI.fitFace(button)", 1, true) ~= nil
		)
		t.check(
			"withIcon places the face after the padding changes, not before",
			(fit:find("UI.fitFace(button)", 1, true) or 0) > (fit:find("PaddingLeft = UDim.new(0, padLeft)", 1, true) or math.huge)
		)
		local ui = fs.readFile("src/client/UI.luau")
		local fn = ui:match("function UI%.fitFace.-\nend\n") or ""
		t.check(
			"UI.fitFace places the rim and the gloss from the live padding",
			fn:find("WindowLayout.rim(pad)", 1, true) ~= nil
				and fn:find("WindowLayout.shine(pad)", 1, true) ~= nil
				and fn:find("PaddingLeft.Offset", 1, true) ~= nil
		)
	end

	-- The wheels window is UI.window (card dc8431): tab, stub, plus and Close in one header row 52 px high, the body under it, the window
	-- sized by WindowLayout.size, and the source builds it with UI.window, not UI.cabinetPanel.
	do
		local WindowLayout = t.load("src/shared/WindowLayout.luau")
		local fs = require("@lune/fs")
		for _, dev in DEVICES do
			local result = WheelLayout.compute({ w = dev.w, h = dev.h }, "list")
			local byName = {}
			for _, r in result.rects do
				byName[r.name] = r
			end
			local w, h = WindowLayout.size(dev.w, dev.h, WheelLayout.Panel.maxW, WheelLayout.Panel.maxH)
			t.equal(dev.name .. ": the panel is the window family's size", byName.Panel.w .. "x" .. byName.Panel.h, w .. "x" .. h)
			t.equal(dev.name .. ": the header is the body top", byName.Header.h, WindowLayout.BodyTop)
			t.equal(dev.name .. ": the body starts at the header's bottom", byName.Body.y, byName.Header.y + byName.Header.h)
			t.equal(dev.name .. ": the X is in the content's top-right corner", byName.Close.x + byName.Close.w, byName.Header.x + byName.Header.w)
			t.equal(dev.name .. ": the X is at the header's top", byName.Close.y, byName.Header.y)
			t.equal(dev.name .. ": the stub is 8 px left of the plus", byName.Plus.x - (byName.Stub.x + byName.Stub.w) <= -WheelLayout.Gap, true)
			t.equal(dev.name .. ": the stub is 8 px left of the X", byName.Close.x - (byName.Stub.x + byName.Stub.w), WheelLayout.Gap)
			t.equal(dev.name .. ": the tab sits at the window's title position", byName.Title.x - byName.Header.x, WindowLayout.TitleX)
			t.equal(dev.name .. ": the tab is the window's tab height", byName.Title.h, WindowLayout.TitleHeight)
			t.check(dev.name .. ": there is no plate and no marquee", byName.Plate == nil and byName.Marquee == nil)
			-- the width UI.window keeps free is the stub and the plus with their gaps; the tab takes what is left less the cluster gap
			local reserve = WheelLayout.rightReserve(true, true)
			t.equal(dev.name .. ": the reserve is stub + plus + two gaps", reserve, WheelLayout.StubSize.w + WheelLayout.Tap + 2 * WheelLayout.Gap)
			t.equal(dev.name .. ": the tab's room agrees with the layout", WheelLayout.tabMax(byName.Header.w, reserve), byName.Title.w)
		end
		local source = fs.readFile("src/client/WheelMenu.luau")
		t.check("openPanel builds the window with UI.window", source:find("UI.window(host.gui, title,", 1, true) ~= nil)
		t.check("the wheels window no longer uses UI.cabinetPanel", source:find("UI.cabinetPanel", 1, true) == nil)
		-- a refusal in the tab is the longest form that fits beside the stub and the plus, and a short one when little fits
		local long = { "Need more tickets", "Need tickets", "No tickets", "Tickets" }
		t.equal("a wide tab takes the long words", WheelLayout.fitMessage(long, 400), "Need more tickets")
		t.equal("a narrow tab takes a shorter form", WheelLayout.fitMessage(long, 135), "No tickets")
		t.equal("a tab with no room takes the shortest", WheelLayout.fitMessage(long, 10), "Tickets")
		local phone = WheelLayout.compute({ w = 401, h = 720 }, "list")
		local tab = 0
		for _, r in phone.rects do
			if r.name == "Title" then
				tab = r.w
			end
		end
		local fits = WheelLayout.fitMessage(long, tab)
		t.check(
			"on the upright phone with the plus, every refusal fits the tab (" .. fits .. ")",
			WheelLayout.shelfTextWidth(fits, WindowLayout.TitleSizeSmall) + WindowLayout.TitlePadX * 2 <= tab
		)
	end

	-- LB2 (studio run 2, finding 3): in the wheels menu list the Spin word and the goal bar's "N more" fit their slot at every size.
	-- Studio run 2 read 75 x 20 px of text in a 71 x 24 box (the label's automatic width, squeezed by the slot at 750 x 381) and the word
	-- Spin at 32 px in a 44 px button, which the audit reads as a wrap. The pure side: the sizes are capped under 30 px, the label's box
	-- is as wide as its text (at a wide 0.55 em a letter) and the ticket, the gap and the box fit the slot, from "9 more" to "999 more" and the dearest wheel's whole price.
	do
		local MinText = Config.UIKit.MinText
		local G = WheelLayout.Goal
		for _, dev in DEVICES do
			local layout = WheelLayout.compute({ w = dev.w, h = dev.h }, "list")
			local S = layout.sizes
			local slot
			for _, r in layout.rects do
				if r.name == "Spin1" then
					slot = r
				end
			end
			local label = dev.name .. ": "
			t.check(label .. "the Spin word is 16 px or more and under the audit's 30 px wrap line", S.spinText >= MinText and S.spinText < 30)
			t.check(
				label .. "the Spin word fits one line of its button (10 px padding a side, 0.6 em a letter)",
				#"Spin" * 0.6 * S.spinText <= slot.w - 20 and S.spinText + 6 <= S.spinH
			)
			for _, text in { "9 more", "99 more", "999 more", Config.Wheels[3].cost .. " more" } do
				local size, width = WheelLayout.goalLabel(slot.w, text)
				local tag = ('%s"%s" (%d px, box %d, slot %d): '):format(label, text, size, width, slot.w)
				t.check(tag .. "the text is 16 px or more", size >= MinText and size <= G.size)
				t.check(tag .. "the box holds the text", width >= #text * G.em * size)
				t.check(tag .. "the box is as tall as the text needs", G.h >= size + 4)
				t.check(tag .. "the ticket, the gap and the box fit the slot", G.icon + G.gap + width + 2 * G.edge <= slot.w)
			end
		end
	end
end
