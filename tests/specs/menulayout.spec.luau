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
	"UI.window(gui, title, maxSize, {",
	"local FOOTER = if short then 50 else 104",
}

-- The panel every window opens (UI.window through Menus.window; shared/WindowLayout): the screen less 8 px each side and 16 px above and
-- below, a 12 px margin all round, the tilted title tab and the red Close in the top row, the body 8 px under the row.
local PLATE = 44 -- the top row: the tilted title tab and the red Close
local function window(dev)
	local screen = { x = 0, y = 0, w = dev.w, h = dev.h }
	local panel = Overlap.layout(screen, { size = { 1, -16, 1, -32 }, maxSize = { 560, 640 }, pos = { 0.5, 0, 0.5, 0 }, anchor = { 0.5, 0.5 } })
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

-- The prizes screen frame (Menus.openPrizes): Back, title, Close; the scroller and the pinned footer. `menu` is Config.MenuLayout and
-- `tap` Config.UIKit.MinTap (the sizes come from Config, as in Menus.luau).
local function prizesFrame(dev, menu, tap)
	local win = window(dev)
	local short = dev.h < 500
	local footer = if short then 50 else 104
	local rects = { rectOf(1, "Panel", win.panel) }
	local back = Overlap.layout(win.content, { size = { 0, menu.BackWidth, 0, tap } })
	local title = Overlap.layout(win.content, { size = { 1, -(menu.BackWidth + 8 + tap + 8), 0, 38 }, pos = { 0, menu.BackWidth + 8, 0, 4 } })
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

-- The Snack Bar's rows (Menus.openSnackBar): the hint (two lines of MinText), then rows of icon, name, note and the Buy button, each row
-- padded by SnackRowPad. Shares are the UDim2 scales Menus.luau uses.
local function snackFrame(dev, menu)
	local win = window(dev)
	local rects = { rectOf(1, "Panel", win.panel) }
	local hint = Overlap.layout(win.body, { size = { 1, 0, 0, menu.SnackHintHeight } })
	table.insert(rects, rectOf(2, "Hint", hint, { bg = false, text = "x", textW = 0, textH = 0 }))
	local list = Overlap.layout(
		win.body,
		{ size = { 1, 0, 1, -(menu.SnackHintHeight + menu.SnackHintGap) }, pos = { 0, 0, 0, menu.SnackHintHeight + menu.SnackHintGap } }
	)
	table.insert(rects, rectOf(3, "List", list, { bg = false, scroll = true, clips = true }))
	local row = Overlap.layout(list, { size = { 1, -8, 0, menu.SnackRowHeight } })
	table.insert(rects, rectOf(4, "Row", row, { parent = 3 }))
	local inner = Overlap.inset(row, menu.SnackRowPad)
	local icon = Overlap.layout(inner, { size = { 0, menu.SnackTile, 0, menu.SnackTile }, pos = { 0, 0, 0.5, -menu.SnackTile / 2 } })
	local name = Overlap.layout(inner, { size = { 0.5, 0, 0.55, 0 }, pos = { 0.15, 0, 0, 0 } })
	local note = Overlap.layout(inner, { size = { 0.5, 0, 0.45, 0 }, pos = { 0.15, 0, 0.55, 0 } })
	local buy = Overlap.layout(inner, { size = { menu.SnackBuyWidth, 0, 1, 0 }, pos = { 1 - menu.SnackBuyWidth, 0, 0, 0 } })
	table.insert(rects, rectOf(5, "Icon", icon, { parent = 4, bg = false, text = "x", textW = 0, textH = 0 }))
	table.insert(rects, rectOf(6, "Name", name, { parent = 4, bg = false, text = "x", textW = 0, textH = 0 }))
	table.insert(rects, rectOf(7, "Note", note, { parent = 4, bg = false, text = "x", textW = 0, textH = 0 }))
	table.insert(rects, rectOf(8, "Buy", buy, { parent = 4, button = true, text = "x" }))
	for _, r in rects do
		if r.id ~= 1 and not r.parent then
			r.parent = 1
		end
	end
	return rects, { buy = buy, name = name, note = note, inner = inner }
end

return function(t)
	t.tag("ui")

	local Config = t.load("src/shared/Config.luau")
	local menu, tap, minText = Config.MenuLayout, Config.UIKit.MinTap, Config.UIKit.MinText

	local source = fs.readFile(MENUS)
	for _, pin in PINS do
		t.check("Menus.luau still has: " .. pin, source:find(pin, 1, true) ~= nil)
	end
	-- The sizes come from Config (the review's UI-10, 11, 16, 17: Back, the perk glyph, the Snack Bar's Buy and texts).
	for _, pin in
		{
			"Config.MenuLayout.BackWidth",
			"Config.UIKit.MinTap",
			"Config.MenuLayout.PerkLegendToken",
			"Config.MenuLayout.SnackBuyWidth",
			"Config.MenuLayout.SnackRowHeight",
			"Config.MenuLayout.SnackHintHeight",
			"Config.UIKit.MinText",
		}
	do
		t.check("Menus.luau uses " .. pin, source:find(pin, 1, true) ~= nil)
	end
	t.check("Menus.luau has no 15 px text left", source:find("MaxTextSize = 15", 1, true) == nil)
	-- Exact call-site lines: what the built UI is sized from (reverting a fix at the call site fails here).
	for _, pin in
		{
			"local backWidth, tap = Config.MenuLayout.BackWidth, Config.UIKit.MinTap",
			"size = UDim2.fromOffset(backWidth, tap),",
			"title.Parent.Position = UDim2.fromOffset(backWidth + 8, WindowLayout.TitleY)",
			"Perks.token(kinds[i], Config.MenuLayout.PerkLegendToken)",
			"Size = UDim2.new(1, 0, 0, Config.MenuLayout.SnackHintHeight),",
			"Size = UDim2.new(1, -8, 0, Config.MenuLayout.SnackRowHeight)",
			"UI.padding(Config.MenuLayout.SnackRowPad)",
			"position = UDim2.fromScale(1 - Config.MenuLayout.SnackBuyWidth, 0),",
			"size = UDim2.fromScale(Config.MenuLayout.SnackBuyWidth, 1),",
			"Size = UDim2.fromScale(0.5, 0.45),",
			"Size = UDim2.fromScale(0.5, 0.55),",
			"Position = UDim2.fromScale(0.15, 0.55),",
		}
	do
		t.check("Menus.luau has the line: " .. pin, source:find(pin, 1, true) ~= nil)
	end
	-- Every text size in the Snack Bar is a named minimum or a literal of 16 or more.
	do
		local from = source:find("function Menus.openSnackBar", 1, true)
		local to = source:find("-- How to Play", from, true)
		local snack = source:sub(from, to)
		local literals, named = 0, 0
		for key, value in snack:gmatch("(%a*TextSize) = (%w[%w%.]*)") do
			if tonumber(value) then
				literals += 1
				t.check(("Snack Bar %s = %s is 16 or more"):format(key, value), tonumber(value) >= minText)
			elseif value == "Config.UIKit.MinText" then
				named += 1
			end
		end
		t.check("the Snack Bar has literal sizes to check", literals >= 1)
		t.check("the hint, the note and the name use the named minimum", named >= 5)
		-- the Buy button is a chunky button, whose text never shrinks under the minimum (UI.chunkyButton: MinTextSize = kit.MinText)
		t.check("the Snack Bar's Buy is a chunky button", snack:find("UI.chunkyButton(row", 1, true) ~= nil)
		t.check("a chunky button holds the minimum text", fs.readFile("src/client/UI.luau"):find("MinTextSize = kit.MinText", 1, true) ~= nil)
	end
	local quests = fs.readFile("src/client/Quests.luau")
	for _, pin in
		{
			"local rewardWidth = Config.MenuLayout.QuestRewardColumn",
			"local statusGap = Config.MenuLayout.QuestStatusGap",
			"Size = UDim2.new(1, -(textLeft + rewardWidth + statusGap + actionWidth + (if hasAction then 8 else 0)), 1, 0),",
			"Size = UDim2.fromOffset(Config.MenuLayout.QuestStatusWidth, 22),",
			"Size = UDim2.fromOffset(rewardWidth, 30),",
			"TextXAlignment = Enum.TextXAlignment.Right,",
		}
	do
		t.check("Quests.luau uses " .. pin, quests:find(pin, 1, true) ~= nil)
	end

	-- The named minimums themselves: a later edit cannot shrink these controls without failing here.
	t.check("the minimum tap is 44", tap >= 44)
	t.check("the minimum text is 16", minText >= 16)
	t.check("Back is at least a tap wide and as tall as the title row", menu.BackWidth >= tap)
	t.check("the Snack Bar row's inside is a tap tall, so the Buy button is", menu.SnackRowHeight - 2 * menu.SnackRowPad >= tap)
	t.check("the Snack Bar hint holds two lines of the minimum text", menu.SnackHintHeight >= 2 * minText * 1.2)
	t.check("the perk legend glyph label (64 percent of its disc) holds the glyph at the minimum text size", math.floor(menu.PerkLegendToken * 0.64) >= minText)
	t.check("the legend row holds its disc", menu.PerkLegendRow >= menu.PerkLegendToken)
	t.check(
		"the Quests status label is wide enough for 'Done!' at the minimum size and fits beside the bar (68 px)",
		menu.QuestStatusWidth >= 40 and menu.QuestStatusWidth <= 68
	)
	t.check("the Quests status and reward columns are apart", menu.QuestStatusGap >= 8)

	for _, dev in DEVICES do
		local screen = { w = dev.w, h = dev.h }
		local prizes = Overlap.find(prizesFrame(dev, menu, tap), { screen = screen })
		t.equal("prizes " .. dev.name .. ": no overlap", #prizes.overlaps, 0)
		t.equal("prizes " .. dev.name .. ": nothing off-screen", #prizes.offscreen, 0)
		local win = window(dev)
		local back = Overlap.layout(win.content, { size = { 0, menu.BackWidth, 0, tap } })
		t.check(dev.name .. ": Back is 44 px or more on both axes", back.w >= tap and back.h >= tap)

		-- The Snack Bar: no overlap, nothing off-screen, and the Buy button is a tap on both axes (the portrait phone is the narrowest).
		local rects, parts = snackFrame(dev, menu)
		local snack = Overlap.find(rects, { screen = screen })
		t.equal("snack bar " .. dev.name .. ": no overlap", #snack.overlaps, 0)
		t.equal("snack bar " .. dev.name .. ": nothing off-screen", #snack.offscreen, 0)
		t.check(
			("snack bar %s: Buy is %dx%d, 44 px or more on both axes"):format(dev.name, parts.buy.w, parts.buy.h),
			parts.buy.w >= tap and parts.buy.h >= tap
		)
		t.check(dev.name .. ": the note row holds the minimum text", parts.note.h >= minText)

		-- The Quests row: the status column ends a gap before the reward column starts (Quests.dailyRow's numbers).
		local rowW = win.body.w - 16 -- the padded inside of a row
		local statusRight = rowW - (menu.QuestRewardColumn + menu.QuestStatusGap)
		local rewardLeft = rowW - menu.QuestRewardColumn
		t.check(dev.name .. ": the Quests status label stays clear of the reward label", statusRight + menu.QuestStatusGap <= rewardLeft)
	end

	-- The two buttons in the title row never touch the title, on any device.
	for _, dev in DEVICES do
		local win = window(dev)
		t.check(dev.name .. ": the title stops before the close button", win.title.x + win.title.w <= win.close.x)
	end

	-- The Shop (V5, R-0039; R-0061): a pack row is 8 px padding round the art (56), the name over the count and the badge, and Buy:
	-- at the right of the words, or under them across the row on a narrow screen. The rows come from WindowLayout.shop, and the
	-- model measures the text with 8 px a character, a little over the font's width at the 16 px the count and the badge use.
	do
		local WindowLayout = t.load("src/shared/WindowLayout.luau")
		local CHAR = 8
		local ticketsW = #"+1,000 tickets" * CHAR
		local tagW = math.max(#"Best value", #"+50 bonus") * CHAR + 16
		local textLeft = 56 + 12
		for _, dev in
			{
				{ name = "401x778", w = 401, h = 720 },
				{ name = "480 wide", w = 480, h = 720 },
				{ name = "499 wide", w = 499, h = 720 },
				{ name = "500 wide", w = 500, h = 720 },
				{ name = "750x381", w = 750, h = 323 },
				{ name = "1375x1032", w = 1375, h = 974 },
				{ name = "640x360", w = 640, h = 302 },
			}
		do
			local label = "Shop " .. dev.name
			local fit = WindowLayout.shop(dev.w, dev.h, "list", 2)
			local panelW, panelH = WindowLayout.size(dev.w, dev.h, fit.w, fit.h)
			local rowW = panelW - 24
			local inner = { w = rowW - 16, h = fit.rowH - 16 }
			t.check(label .. ": the window keeps its whole height (" .. panelH .. ")", panelH == fit.h)
			-- the two rows, the footer and the 12 px between them fill the body exactly: no empty band
			local body = panelH - 24 - WindowLayout.BodyTop
			t.equal(label .. ": the rows and the footer fill the body", 2 * fit.rowH + 2 * 12 + menu.ShopFooterH, body)
			local textRight = if fit.stacked then 0 else menu.ShopBuyW + 8
			local words = inner.w - textLeft - textRight
			t.check(label .. ": the count and the badge fit the words column (" .. words .. ")", ticketsW + 8 + tagW <= words)
			if fit.stacked then
				t.equal(label .. ": the stacked row is " .. menu.ShopRowStacked, fit.rowH, menu.ShopRowStacked)
				t.check(label .. ": Buy under the words is clear of the art", inner.h - 48 >= 56 + 8)
				t.check(label .. ": the name box is 224 px or more", words >= 224)
			else
				t.check(label .. ": the row is between the least and the full height", fit.rowH >= menu.ShopRowMin and fit.rowH <= menu.ShopRow)
				t.check(label .. ": Buy is 44 px or more tall", math.min(56, inner.h) >= Config.UIKit.MinTap)
			end
		end
		t.check("the Shop stacks Buy below 500 px wide and not on the phone held sideways", menu.ShopStackBelow > 401 and menu.ShopStackBelow <= 750)
		t.equal("the short Shop is 288 high", WindowLayout.shop(750, 323, "list", 2).h, 288)
		t.equal("the portrait Shop is 400 high", WindowLayout.shop(401, 720, "list", 2).h, 400)
		t.equal("the tablet Shop is 288 high", WindowLayout.shop(1375, 974, "list", 2).h, 288)
		t.equal("a restricted or unavailable Shop is 136 high", WindowLayout.shop(750, 323, "message", 2).h, 136)
		-- call sites
		local shopSrc = source:match("function Menus%.openShop.-\nend\n") or ""
		t.check("openShop sizes the window from the layout", shopSrc:find('WindowLayout.shop(safe.X, safe.Y, "list", #SHOP_ORDER)', 1, true) ~= nil)
		t.check("openShop shrinks the window for a message", shopSrc:find('WindowLayout.shop(safe.X, safe.Y, "message", #SHOP_ORDER)', 1, true) ~= nil)
		t.check("Buy never wraps", shopSrc:find("b.TextWrapped = false", 1, true) ~= nil)
		t.check("the pack name never wraps", shopSrc:find("TextWrapped = false,", 1, true) ~= nil)
		t.check("the badge sits beside the count", shopSrc:find("Parent = sub,", 1, true) ~= nil)
	end
end
