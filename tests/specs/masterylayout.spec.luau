-- The Mastery window (R-0048 P4): rows, the pane and the taps at the three devices.

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Layout = t.load("src/shared/MasteryLayout.luau")
	local V2 = t.Vector2

	local rail = Layout.rail()
	t.equal("the rail starts with Trophies", rail[1], "Trophies")
	t.equal("and ends with the Aura track", rail[#rail], "Aura")
	t.equal("every game has a row between them", #rail, #Config.Mastery.Tracks + 2)
	t.check("a tap target is 44 px or more", Layout.RowH >= Config.UIKit.MinTap and Layout.Socket >= Config.UIKit.MinTap and Layout.Chip >= Config.UIKit.MinTap)
	t.check("8 px between taps", Layout.Gap >= 8)

	for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
		local label, size = dev[1], dev[2]
		local w = Layout.window(size)
		t.check(label .. ": the window is inside the safe area", w.w <= size.X - 16 and w.h <= size.Y - 16)
		t.equal(label .. ": the body is what is left inside the padding", w.bodyH, w.h - Layout.TitleBody - 2 * Layout.WindowPad)
		t.check(label .. ": the tallest pane fits (needs " .. Layout.paneNeeds() .. " of " .. w.paneH .. ")", Layout.paneNeeds() <= w.paneH)
		t.check(label .. ": the medal row fits the pane", Layout.socketRowW(#Config.Mastery.Badges) <= w.paneW)
		t.check(label .. ": the trail row fits the pane", Layout.socketRowW(#Config.Mastery.Trails) <= w.paneW)
		if w.mode == "wide" then
			t.check(label .. ": the rail and the pane share the body with a 12 px gap", w.railW + w.paneW + Layout.Margin == w.bodyW)
			t.check(label .. ": at least 3 rail rows show", w.visibleRows >= 3)
			t.check(label .. ": the rows shown fit the body", w.visibleRows * w.step - Layout.Gap <= w.bodyH)
			t.check(label .. ": a rail name fits (12 characters at 16 px)", w.railW >= 12 * 9)
		else
			t.check(label .. ": the rail strip and the pane share the body height", w.railH + Layout.Gap + w.paneH == w.bodyH)
			t.check(label .. ": the strip is tap height with its scroll track", w.railH >= Layout.RowH)
		end
	end
	local phone = Layout.window(V2.new(750, 323))
	t.equal("phone landscape is a wide window", phone.mode, "wide")
	t.equal("phone landscape shows 4 rail rows (the rail scrolls)", phone.visibleRows, 4)
	t.equal("phone portrait is a narrow window", Layout.window(V2.new(401, 720)).mode, "narrow")
	t.equal("a level over 99 reads 99+ on a narrow card", Layout.levelText(120, true), "99+")
	t.equal("and in full in the window", Layout.levelText(120, false), "120")

	-- Every name that must fit one line in a rail row and every title that must fit two lines in a chip, at 16 px (0.55 em a letter).
	do
		local Rules = t.load("src/shared/MasteryRules.luau")
		local function px(text, size)
			return math.ceil(#text * size * 0.55)
		end
		local widest = 0
		for _, track in Config.Mastery.Tracks do
			widest = math.max(widest, px(Config.GameNames[track] or track, 16))
		end
		t.check("the longest game name fits a narrow strip row (" .. widest .. " of " .. Layout.StripRowW - 20 .. ")", widest <= Layout.StripRowW - 20)
		local wideRow = Layout.window(V2.new(1375, 974)).railW - Layout.TrackW - 4 - 20
		t.check("and a wide rail row (" .. widest .. " of " .. wideRow .. ")", widest <= wideRow)
		local narrowChip = (Layout.window(V2.new(401, 720)).paneW - Layout.Gap) / 2 - 20
		for _, track in Config.Mastery.Tracks do
			for _, title in Config.Mastery.Titles do
				local name = Rules.titleName(track, title.level)
				t.check(name .. " fits two lines of a narrow chip", px(name, 16) <= 2 * narrowChip - 16)
			end
		end
		t.check("three digits fit a socket's number box", px("120", 16) <= Layout.NumberBox)
		t.check("the socket holds the medal and the number", 6 + 22 + 2 + Layout.NumberBox <= Layout.SocketW + 2)
	end

	-- Copy: short, kid-friendly, none of the banned words (the same list as the earned-today surfaces).
	local Pool = t.load("src/shared/PoolLayout.luau")
	for key, text in Layout.Copy do
		local lowered = " " .. text:lower():gsub("[^%a']", " ") .. " "
		for _, word in Pool.Banned do
			t.check(("the Mastery copy %s (%q) never says %q"):format(key, text, word), lowered:find(" " .. word .. " ", 1, true) == nil)
		end
		t.check(("the Mastery copy %s is 8 words or fewer"):format(key), select(2, text:gsub("%S+", "")) <= 8)
	end

	-- Card ca56e6: the narrow strip says there is more to the right, and a tall wide window is as tall as its content.
	do
		local fs = require("@lune/fs")
		local narrow = Layout.window(V2.new(401, 720))
		t.check("the 401 px strip shows only a few of the 12 rows (" .. narrow.stripShown .. ")", narrow.stripShown < #rail)
		t.check("so the strip carries a scroll cue", narrow.cue == true)
		t.check("the cue is narrower than a row, so it never hides a whole row", Layout.CueW < Layout.StripRowW)
		t.check("the cue shows at the start of the strip", Layout.cueVisible(0, 12 * (Layout.StripRowW + Layout.Gap), narrow.railW))
		t.check("the cue shows part way along", Layout.cueVisible(300, 12 * (Layout.StripRowW + Layout.Gap), narrow.railW))
		t.check(
			"the cue goes at the end of the strip",
			not Layout.cueVisible(12 * (Layout.StripRowW + Layout.Gap) - narrow.railW, 12 * (Layout.StripRowW + Layout.Gap), narrow.railW)
		)
		t.check("no cue when everything fits", not Layout.cueVisible(0, 300, 344))
		local progress = fs.readFile("src/client/Progress.luau"):gsub("\r\n", "\n")
		t.check(
			"Progress draws the cue from the layout and updates it on scroll",
			progress:find("if narrow and layout.cue then", 1, true) ~= nil and progress:find("MasteryLayout.cueVisible(rail.CanvasPosition.X", 1, true) ~= nil
		)
		t.check("the cue is a marked overlap", progress:find('cue:SetAttribute("IntendedOverlap"', 1, true) ~= nil)
		t.check(
			"the cue's chevron is a drawn icon the icon table knows",
			fs.readFile("src/client/Icons.luau"):find('right = { drawn = "right"', 1, true) ~= nil
		)

		-- the tablet held upright: the window follows its content, not half the screen
		local tall = Layout.window(V2.new(1032, 1317))
		local was = math.min(math.max(284, math.floor(1317 * 0.5)), math.floor(1317 * 0.88)) - Layout.TitleBody - 2 * Layout.WindowPad
		t.check("the tablet's pane is " .. tall.paneH .. " px, down from " .. was, tall.paneH < was)
		t.check(
			"it is not taller than " .. Layout.RailRowsWanted .. " rail rows",
			tall.bodyH <= Layout.RailRowsWanted * tall.step - Layout.Gap or tall.bodyH <= Layout.paneNeeds()
		)
		t.check("it still holds the tallest pane", tall.paneH >= Layout.paneNeeds())
		t.check("and at least 7 of the 12 rail rows (not 2)", tall.visibleRows >= Layout.RailRowsWanted)
		for _, dev in { V2.new(750, 323), V2.new(401, 720), V2.new(1375, 974) } do
			local w = Layout.window(dev)
			t.check(
				("%dx%d: the window is no taller than before the change"):format(dev.X, dev.Y),
				w.h <= math.min(math.max(284, math.floor(dev.Y * 0.5)), math.floor(dev.Y * 0.88))
			)
		end
		t.equal("phone landscape keeps its 284 px window", Layout.window(V2.new(750, 323)).h, 284)
	end
end
