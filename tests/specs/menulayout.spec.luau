-- The shared menu window and the Prizes & odds screen on the three project sizes (docs/testing.md, "layout
-- specs"): the layout is resolved from the same UDim2 numbers Menus.luau uses and run through the overlap audit.
-- The wheel list, the spin and the reveal moved to WheelMenu/WheelLayout (tests/specs/wheellayout.spec.luau).
--
-- Menus.luau builds these screens inline with offsets, so this spec is a MODEL of the code. A guard keeps it
-- honest: the constants it mirrors are searched for in Menus.luau (a change there fails the spec and sends you here).

local fs = require("@lune/fs")

local Overlap = require("../../tools/rbxtest/studio/overlap")

local MENUS = "src/client/Menus.luau"

-- The Hud/Menus safe area: the screen less the top bar (hudlayout.spec uses the same).
local DEVICES = {
	{ name = "phone landscape", w = 750, h = 323 },
	{ name = "phone portrait", w = 401, h = 720 },
	{ name = "tablet", w = 1375, h = 974 },
}

-- Constants copied from Menus.luau (the source is searched for each).
local PINS = {
	"UI.cabinetPanel(gui, title, maxSize, {",
	"local FOOTER = if short then 50 else 104",
}

-- The panel every window opens (UI.cabinetPanel through Menus.window): a plate with the title and the icon Close, and the body
-- under it, with a 12 px margin all round (client/UIArcade cabinetPanel: plate height Config.UIKit.PlateHeight, Close at the plate's
-- right, the body 8 px below the plate).
local PLATE = 44 -- the top row: the tilted title tab and the red Close
local function window(dev)
	local screen = { x = 0, y = 0, w = dev.w, h = dev.h }
	local panel = Overlap.layout(screen, { size = { 0.92, 0, 0.88, 0 }, maxSize = { 560, 640 }, pos = { 0.5, 0, 0.5, 0 }, anchor = { 0.5, 0.5 } })
	local content = Overlap.inset(panel, 12)
	local plate = Overlap.layout(content, { size = { 1, 0, 0, PLATE } })
	local title = Overlap.layout(plate, { size = { 1, -56, 0, 38 }, pos = { 0, 2, 0, 4 } })
	local close = Overlap.layout(plate, { size = { 0, 44, 0, 44 }, pos = { 1, -44, 0, 0 } })
	local body = Overlap.layout(content, { size = { 1, 0, 1, -(PLATE + 8) }, pos = { 0, 0, 0, PLATE + 8 } })
	return { panel = panel, content = content, title = title, close = close, body = body }
end

-- Everything in a window sits inside its panel (the panel is element 1).
local function inPanel(rects)
	for _, r in rects do
		if r.id ~= 1 and not r.parent then
			r.parent = 1
		end
	end
	return rects
end

local function rectOf(id, name, r, extra)
	local out = { id = id, name = name, x = r.x, y = r.y, w = r.w, h = r.h, z = 1, visible = true, bg = true, text = "" }
	for k, v in extra or {} do
		out[k] = v
	end
	return out
end

-- The prizes screen frame (Menus.openPrizes): Back, title, Close; the scroller and the pinned footer.
local function prizesFrame(dev)
	local win = window(dev)
	local short = dev.h < 500
	local footer = if short then 50 else 104
	local rects = { rectOf(1, "Panel", win.panel) }
	local back = Overlap.layout(win.content, { size = { 0, 80, 0, 36 } })
	local title = Overlap.layout(win.content, { size = { 1, -134, 0, 36 }, pos = { 0, 84, 0, 0 } })
	table.insert(rects, rectOf(2, "Back", back, { button = true, text = "x" }))
	table.insert(rects, rectOf(3, "Title", title, { bg = false, text = "x", textW = 0, textH = 0 }))
	table.insert(rects, rectOf(4, "Close", win.close, { button = true, text = "X" }))
	local list = Overlap.layout(win.body, { size = { 1, 0, 1, -footer } })
	table.insert(rects, rectOf(5, "List", list, { bg = false, scroll = true, clips = true }))
	local foot = Overlap.layout(win.body, { size = { 1, 0, 0, footer }, pos = { 0, 0, 1, 0 }, anchor = { 0, 1 } })
	local spin = Overlap.layout(foot, { size = { 1, 0, 0, 44 }, pos = { 0, 0, 1, 0 }, anchor = { 0, 1 } })
	table.insert(rects, rectOf(6, "Spin", spin, { button = true, text = "x" }))
	if not short then
		table.insert(rects, rectOf(7, "OddsNote", Overlap.layout(foot, { size = { 1, 0, 0, 18 } }), { bg = false, text = "x" }))
		table.insert(rects, rectOf(8, "RefundNote", Overlap.layout(foot, { size = { 1, 0, 0, 34 }, pos = { 0, 0, 0, 20 } }), { bg = false, text = "x" }))
	end
	return inPanel(rects)
end

return function(t)
	t.tag("ui")

	local source = fs.readFile(MENUS)
	for _, pin in PINS do
		t.check("Menus.luau still has: " .. pin, source:find(pin, 1, true) ~= nil)
	end

	for _, dev in DEVICES do
		local screen = { w = dev.w, h = dev.h }
		local prizes = Overlap.find(prizesFrame(dev), { screen = screen })
		t.equal("prizes " .. dev.name .. ": no overlap", #prizes.overlaps, 0)
		t.equal("prizes " .. dev.name .. ": nothing off-screen", #prizes.offscreen, 0)
	end

	-- The two buttons in the title row never touch the title, on any device.
	for _, dev in DEVICES do
		local win = window(dev)
		t.check(dev.name .. ": the title stops before the close button", win.title.x + win.title.w <= win.close.x)
	end
end
