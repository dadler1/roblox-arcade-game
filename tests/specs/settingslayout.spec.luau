-- The settings panel's layout numbers (R-0083 A12, docs/ui/settings-panel.md "Numbers that must hold") on the three devices: the
-- window fits with no scroll, every card is inside the body with 8 px gaps, every tap is at least MinTap, text at least MinText,
-- the pips fit the volume card, the camera pictures fit their card, and the panel is centred.

return function(t)
	t.tag("settings", "ui")
	local Config = t.load("src/shared/Config.luau")
	local SettingsLayout = t.load("src/shared/SettingsLayout.luau")
	local S = Config.SettingsUI
	local tap, minText = Config.UIKit.MinTap, Config.UIKit.MinText

	-- the rows
	local rows = SettingsLayout.rows(Config.Settings.ShowMusic)
	local ids = {}
	for _, row in rows do
		table.insert(ids, row.id)
	end
	t.deepEqual("rows with Music hidden", ids, { "sfx", "ambience", "calmMotion", "cameraMode", "hideAura", "haptics" })
	local withMusic = {}
	for _, row in SettingsLayout.rows(true) do
		table.insert(withMusic, row.id)
	end
	t.deepEqual("Music shown drops Vibration (six rows at most)", withMusic, { "music", "sfx", "ambience", "calmMotion", "cameraMode", "hideAura" })
	-- every row and camera picture has an Icons entry that is a drawn kind (a missing name falls back to the help glyph)
	do
		local fs = require("@lune/fs")
		local icons = fs.readFile("src/client/Icons.luau")
		local drawn = fs.readFile("src/client/DrawnIcons.luau")
		local names = {}
		for _, row in SettingsLayout.Rows do
			table.insert(names, row.icon)
		end
		for _, choice in SettingsLayout.Camera do
			table.insert(names, choice.icon)
		end
		table.insert(names, "minus")
		table.insert(names, "add")
		table.insert(names, "gear")
		for _, name in names do
			local kind = icons:match("\n\t" .. name .. ' = { drawn = "(%w+)"')
			t.check("Icons." .. name .. " is a drawn icon", kind ~= nil)
			t.check("its kind " .. tostring(kind) .. " is drawn", kind ~= nil and drawn:find('kind == "' .. kind .. '"', 1, true) ~= nil)
		end
	end
	t.equal("pips: 0 lights none", SettingsLayout.pips(0), 0)
	t.equal("pips: 0.5 lights five", SettingsLayout.pips(0.5), 5)
	t.equal("pips: 1 lights ten", SettingsLayout.pips(1), 10)

	-- words visible at once (the text budget, 20): title, row labels, Mute on each volume plate, Camera plate, four camera words,
	-- and the locked line
	local words = 1
	for _, row in rows do
		local _, n = row.label:gsub("%S+", "")
		words += n
		if row.kind == "volume" then
			words += 1
		elseif row.kind == "camera" then
			words += 4
		end
	end
	t.check("default panel: " .. words .. " words, at most 20", words <= 20)
	t.check("locked panel: " .. (words + 3) .. " words, at most 20", words + 3 <= 20)

	local devices = {
		{ name = "phone landscape", w = 750, h = 323, mode = "short", win = { 690, 284 }, cardW = 329 },
		{ name = "phone portrait", w = 401, h = 720, mode = "narrow", win = { 369, 548 }, cardW = 345 },
		{ name = "tablet", w = 1375, h = 974, mode = "wide", win = { 760, 356 }, cardW = 364 },
	}
	for _, d in devices do
		local L = SettingsLayout.compute(d.w, d.h, #rows)
		local n = d.name .. ": "
		t.equal(n .. "mode", L.mode, d.mode)
		t.deepEqual(n .. "window size", { L.window.w, L.window.h }, d.win)
		t.equal(n .. "card width", L.card.w, d.cardW)
		t.check(n .. "all rows fit, no scroll", L.fits)
		t.check(n .. "window inside the safe area", L.window.x >= 8 and L.window.y >= 16 and L.window.x + L.window.w <= d.w and L.window.y + L.window.h <= d.h)
		t.check(n .. "window centred (1 px)", math.abs(L.window.x * 2 + L.window.w - d.w) <= 1 and math.abs(L.window.y * 2 + L.window.h - d.h) <= 1)
		-- cards inside the body, 8 px apart, no overlap
		local ok, apart = true, true
		for i, a in L.cards do
			if a.x < 0 or a.y < 0 or a.x + a.w > L.body.w or a.y + a.h > L.body.h then
				ok = false
			end
			for j, b in L.cards do
				if i < j then
					local gapX = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
					local gapY = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
					if math.max(gapX, gapY) < S.Gap then
						apart = false
					end
				end
			end
		end
		t.check(n .. "every card inside the body", ok)
		t.check(n .. "cards at least 8 px apart", apart)
		-- volume card
		t.check(n .. "pips fit the volume card (" .. L.volume.flexW .. " >= " .. L.volume.pipsW .. ")", L.volume.flexW >= L.volume.pipsW)
		t.check(n .. "label over pips fits the card height", L.volume.stackH <= L.card.innerH)
		t.check(n .. "the plate fits the card height", S.Plate <= L.card.innerH)
		t.check(n .. "steppers are taps", S.Step >= tap)
		-- switch card
		t.check(n .. "the switch fits the card height", S.Switch.h <= L.card.innerH and S.Switch.h >= tap and S.Switch.w >= tap)
		t.check(n .. "the locked label and line fit", L.switch.lockedStack <= L.card.innerH)
		t.check(n .. "the switch label has room for Calm motion (about 110 px at 20)", L.switch.labelW >= 110)
		-- camera card
		t.check(n .. "camera pictures are taps (" .. L.camera.segmentW .. " wide)", L.camera.segmentW >= tap and L.camera.segmentH >= tap)
		t.check(n .. "picture and word fit a segment", L.camera.pictureStack <= L.camera.segmentH)
		t.check(n .. "the four words fit (Auto about 40 px at 16)", L.camera.segmentW >= 44)
	end
	t.check("caption text is at least MinText", S.CaptionSize >= minText and S.LabelSize >= minText)
	t.check("pips have 4 px gaps and are 10 wide", S.Pips.gap == 4 and S.Pips.w == 10 and S.Pips.count == 10)
end
