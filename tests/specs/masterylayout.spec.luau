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

	-- Copy: short, kid-friendly, none of the banned words (the same list as the earned-today surfaces).
	local Pool = t.load("src/shared/PoolLayout.luau")
	for key, text in Layout.Copy do
		local lowered = " " .. text:lower():gsub("[^%a']", " ") .. " "
		for _, word in Pool.Banned do
			t.check(("the Mastery copy %s (%q) never says %q"):format(key, text, word), lowered:find(" " .. word .. " ", 1, true) == nil)
		end
		t.check(("the Mastery copy %s is 8 words or fewer"):format(key), select(2, text:gsub("%S+", "")) <= 8)
	end
end
