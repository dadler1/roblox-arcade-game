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
		t.equal(dev.name .. ": every chip is the same size", count, 1)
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
		t.check("the ring sits out near the rim (outer edge past 0.4)", ring.chipRadius + ring.chipSize / 2 > 0.4)
		for _, wheel in Config.Wheels do
			for _, w in WheelArt.subWedges(WheelArt.arcs(wheel.odds), Config.WheelSpin.WedgeDegrees) do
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
end
