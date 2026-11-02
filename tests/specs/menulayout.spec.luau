-- The prize wheel menus on the three project sizes (docs/testing.md, "layout specs"): the layout is
-- resolved from the same UDim2 numbers Menus.luau uses and run through the overlap audit.
--
-- Menus.luau builds these screens inline with offsets, so there is no pure layout function to call: this
-- spec is a MODEL of the code. Two guards keep it honest: the constants it mirrors are searched for in
-- Menus.luau (a change there fails the spec and sends you here), and the findings below are listed as KNOWN so
-- that fixing one makes the spec ask you to delete the line.
--
-- KNOWN (audit docs/reviews/ui-audit-2026-11-02.md): the reveal card is laid over the lower part of the
-- spun wheel without declaring it as an intended layer. When the wheel redesign lands, delete KNOWN and the
-- model should report zero unintended overlaps (or mark the card IntendedOverlap = "reveal card over the wheel").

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
	"UI.panel(gui, title, maxSize)",
	"Size = UDim2.new(1, -54, 0, 36)",
	"Position = UDim2.new(1, -44, 0, 0)",
	"Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 1, -46)",
	"UI.wheelArt(body, UDim2.fromScale(0.62, 0.62)",
	"wheelFrame.Position = UDim2.fromScale(0.5, 0.02)",
	"local artSize = if short then 48 else 104",
	"rarityY, nameY, nameH, noteY, noteH, cardExtra = 4, 28, 40, 72, 36, 132 + perkExtra",
	"Position = UDim2.new(0.5, 0, 1, -(rowHeight + 8))",
	"Size = UDim2.new(0.9, 0, 0, artSize + cardExtra)",
	"local rowHeight = if stacked then tap * 2 + 8 else tap",
	"local FOOTER = if short then 50 else 104",
	'window("Prize Wheels", Vector2.new(560, 640))',
	"Size = UDim2.new(1, -8, 0, 112)",
	"Size = UDim2.new(0.62, 0, 0, 28)",
	"Position = UDim2.fromScale(0.66, 0)",
}

-- Which (device, perk line) cases still overlap, and how many pairs. Delete a line when its fix lands.
local KNOWN = {
	["phone portrait/perk"] = 2, -- the card and its item art over the wheel's lower edge (5163 px2)
	["tablet/plain"] = 2, -- the same, 13490 px2 (the card hides about the lower fifth of the wheel)
	["tablet/perk"] = 2, -- 24257 px2
}

-- The panel every window opens (UI.panel + Menus.window): rects for the title row and the body.
local function window(dev)
	local screen = { x = 0, y = 0, w = dev.w, h = dev.h }
	local panel = Overlap.layout(screen, { size = { 0.92, 0, 0.88, 0 }, maxSize = { 560, 640 }, pos = { 0.5, 0, 0.5, 0 }, anchor = { 0.5, 0.5 } })
	local content = Overlap.inset(panel, 12)
	local title = Overlap.layout(content, { size = { 1, -54, 0, 36 } })
	local close = Overlap.layout(content, { size = { 0, 44, 0, 44 }, pos = { 1, -44, 0, 0 } })
	local body = Overlap.layout(content, { size = { 1, 0, 1, -46 }, pos = { 0, 0, 0, 46 } })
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

-- The reveal after a spin (Menus.playSpin): wheel, card with its labels, and the way-out buttons.
local function reveal(dev, perk)
	local win = window(dev)
	local body = win.body
	local short = dev.h < 500
	local stacked = dev.w < 600 and not short
	local tap = 44
	local rowHeight = if stacked then tap * 2 + 8 else tap
	local artSize = if short then 48 else 104
	local perkExtra = if perk and not short then 36 else 0
	local rarityY, nameY, nameH, noteY, noteH, cardExtra = 4, 28, 40, 72, 36, 132 + perkExtra
	if short then
		rarityY, nameY, nameH, noteY, noteH, cardExtra = 2, 22, 32, 54, 24, 102 + perkExtra
		artSize = math.clamp(body.h - rowHeight - 8 - cardExtra, 0, artSize)
		if artSize < 32 then
			artSize = 0
		end
	end
	local rects = {
		rectOf(1, "Panel", win.panel),
		rectOf(2, "Title", win.title, { bg = false, text = "Prize Wheels", textW = 0, textH = 0 }),
		rectOf(3, "Close", win.close, { button = true, text = "X" }),
	}
	if not short then -- the wheel is hidden on a short screen
		local frame = Overlap.layout(body, { size = { 0.62, 0, 0.62, 0 }, aspect = 1, pos = { 0.5, 0, 0.02, 0 }, anchor = { 0.5, 0 } })
		local disc = Overlap.layout(frame, { size = { 0.9, 0, 0.9, 0 }, pos = { 0.5, 0, 0.5, 0 }, anchor = { 0.5, 0.5 } })
		table.insert(rects, rectOf(4, "Wheel", disc))
	end
	local card = Overlap.layout(body, { size = { 0.9, 0, 0, artSize + cardExtra }, pos = { 0.5, 0, 1, -(rowHeight + 8) }, anchor = { 0.5, 1 } })
	table.insert(rects, rectOf(5, "Card", card))
	local inner = Overlap.inset(card, 12)
	local function child(id, name, y, h, extra)
		table.insert(rects, rectOf(id, name, { x = inner.x, y = inner.y + y, w = inner.w, h = h }, extra or { bg = false, text = "x" }))
		rects[#rects].parent = 5
	end
	if artSize > 0 then
		table.insert(rects, rectOf(6, "Art", { x = inner.x + (inner.w - artSize) / 2, y = inner.y, w = artSize, h = artSize }))
		rects[#rects].parent = 5
	end
	child(7, "Rarity", artSize + rarityY, if short then 20 else 22)
	child(8, "Name", artSize + nameY, nameH)
	child(9, "Note", artSize + noteY, noteH)
	if perk then
		if short then
			table.insert(rects, rectOf(10, "Perk", { x = inner.x + inner.w - 150, y = inner.y, w = 150, h = 24 }))
		else
			table.insert(rects, rectOf(10, "Perk", { x = inner.x, y = inner.y + artSize + noteY + noteH + 4, w = inner.w, h = 28 }))
		end
		rects[#rects].parent = 5
	end
	local row = Overlap.layout(body, { size = { 0.9, 0, 0, rowHeight }, pos = { 0.5, 0, 1, 0 }, anchor = { 0.5, 1 } })
	if stacked then
		table.insert(rects, rectOf(11, "BackToWheels", { x = row.x, y = row.y, w = row.w, h = tap }, { button = true, text = "x" }))
		table.insert(rects, rectOf(12, "Done", { x = row.x, y = row.y + tap + 8, w = row.w, h = tap }, { button = true, text = "x" }))
	else
		local usable = row.w - 8
		table.insert(rects, rectOf(11, "BackToWheels", { x = row.x + usable * 0.4 + 8, y = row.y, w = usable * 0.6, h = row.h }, { button = true, text = "x" }))
		table.insert(rects, rectOf(12, "Done", { x = row.x, y = row.y, w = usable * 0.4, h = row.h }, { button = true, text = "x" }))
	end
	return inPanel(rects)
end

-- The wheels list (Menus.openWheels): one row per wheel, odds label and Prizes button beside the Spin button.
local function wheelsList(dev)
	local win = window(dev)
	local rects = { rectOf(1, "Panel", win.panel) }
	local rowSize = { size = { 1, -8, 0, 112 } }
	local row = Overlap.layout(win.body, rowSize)
	table.insert(rects, rectOf(2, "Row", row))
	local inner = Overlap.inset(row, 10)
	local function part(id, name, spec, extra)
		local r = Overlap.layout(inner, spec)
		table.insert(rects, rectOf(id, name, r, extra))
		rects[#rects].parent = 2
	end
	part(3, "Name", { size = { 0.62, 0, 0, 28 } }, { bg = false, text = "x" })
	part(4, "Odds", { size = { 0.62, 0, 0, 18 }, pos = { 0, 0, 0, 28 } }, { bg = false, text = "x" })
	part(5, "PrizesButton", { size = { 0.62, 0, 0, 44 }, pos = { 0, 0, 1, -44 } }, { button = true, text = "x" })
	part(6, "SpinButton", { size = { 0.34, 0, 1, 0 }, pos = { 0.66, 0, 0, 0 } }, { button = true, text = "x" })
	return inPanel(rects)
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
		for _, case in { { "plain", false }, { "perk", true } } do
			local key = dev.name .. "/" .. case[1]
			local findings = Overlap.find(reveal(dev, case[2]), { screen = screen })
			t.equal("reveal " .. key .. ": unintended overlaps (KNOWN count)", #findings.overlaps, KNOWN[key] or 0)
			t.equal("reveal " .. key .. ": nothing off-screen", #findings.offscreen, 0)
			t.equal("reveal " .. key .. ": nothing clipped", #findings.clipped, 0)
		end
		local list = Overlap.find(wheelsList(dev), { screen = screen })
		t.equal("wheels list " .. dev.name .. ": no overlap", #list.overlaps, 0)
		t.equal("wheels list " .. dev.name .. ": nothing off-screen", #list.offscreen, 0)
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
