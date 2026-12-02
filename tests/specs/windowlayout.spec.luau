-- The one window family (card ui-window-family, requirement R-0037; shared/WindowLayout, UI.window, UI.titleTab, UI.chunkyButton):
-- Menus, Quests, Gift, Aura Battles and the venue Results card share one frame, one tilted title tab and one red Close; Done, Leave,
-- Back and Again are one chunky button family; the lit face of every chunky button is centred on it (UI-27); the Aura Battles camera
-- speaks in Daniel's words. The pure numbers are tested on the three project sizes; the source is searched for the call sites.

local fs = require("@lune/fs")

local DEVICES = {
	{ name = "phone landscape", w = 750, h = 323 },
	{ name = "phone portrait", w = 401, h = 720 },
	{ name = "tablet", w = 1375, h = 974 },
	{ name = "tablet portrait", w = 1032, h = 1317 },
}

local PADS = {
	{ name = "no icon", left = 10, right = 10, top = 3, bottom = 3 },
	{ name = "icon 20", left = 10 + 20 + 8, right = 10, top = 3, bottom = 3 },
	{ name = "icon 22", left = 10 + 22 + 8, right = 10, top = 3, bottom = 3 },
	{ name = "icon 26", left = 10 + 26 + 8, right = 10, top = 3, bottom = 3 },
	{ name = "icon 32", left = 10 + 32 + 8, right = 10, top = 3, bottom = 3 },
}

-- What UI.chunkyButton did before this card: a fixed rim at -6,-2 and 12,4 inside whatever padding there was (the bug UI-27).
local function oldFaceOffset(buttonW: number, buttonH: number, pad)
	local left = pad.left - 6
	local top = pad.top - 2
	local width = buttonW - pad.left - pad.right + 12
	local height = buttonH - pad.top - pad.bottom + 4
	return left + width / 2 - buttonW / 2, top + height / 2 - buttonH / 2
end

local function intersects(a, b)
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function source(path: string): string
	return fs.readFile(path)
end

-- A source with its comment lines and trailing comments removed (a string never holds " -- " in this code base).
local function code(path: string): string
	local out = {}
	for line in string.gmatch(source(path) .. "\n", "(.-)\r?\n") do
		local trimmed = string.match(line, "^%s*(.-)$")
		if string.sub(trimmed, 1, 2) ~= "--" then
			local cut = string.find(line, " -- ", 1, true)
			table.insert(out, if cut then string.sub(line, 1, cut - 1) else line)
		end
	end
	return table.concat(out, "\n")
end

return function(t)
	t.tag("ui")
	local WindowLayout = t.load("src/shared/WindowLayout.luau")
	local CameraModeCopy = t.load("src/shared/CameraModeCopy.luau")
	local Config = t.load("src/shared/Config.luau")
	local kit = Config.UIKit

	-- The window's size: never closer than 8 px to the sides, 16 px above and below, capped at the window's own maximum.
	for _, dev in DEVICES do
		for _, max in { { 640, 600 }, { 480, 560 }, { 560, 640 }, { 520, 620 } } do
			local w, h = WindowLayout.size(dev.w, dev.h, max[1], max[2])
			local label = ("%s, window up to %dx%d"):format(dev.name, max[1], max[2])
			t.check(label .. ": 8 px or more from each side", (dev.w - w) / 2 >= 8)
			t.check(label .. ": inside the usable height with 16 px to spare", (dev.h - h) / 2 >= 16)
			t.check(label .. ": no bigger than its maximum", w <= max[1] and h <= max[2])
		end
	end
	local w, h = WindowLayout.size(750, 323, 640, 600)
	t.equal("750x381: the window is 640 wide", w, 640)
	t.equal("750x381 (323 usable): the window is 291 high", h, 291)
	t.equal("401x778: the window is 385 wide", (WindowLayout.size(401, 720, 640, 600)), 385)

	-- The title row: the tab, the right cluster and the body, on every device and for short and long titles.
	for _, dev in DEVICES do
		local w2, h2 = WindowLayout.size(dev.w, dev.h, 640, 600)
		local contentW, contentH = w2 - 24, h2 - 24
		for _, titleW in { 60, 120, 170, 210, 260 } do
			local size = WindowLayout.titleSize(titleW, contentW, 0, 0)
			local scaled = titleW * size / WindowLayout.TitleSize
			local parts = WindowLayout.parts(contentW, contentH, scaled, 0)
			local label = ("%s, a title %d px wide at %d"):format(dev.name, titleW, WindowLayout.TitleSize)
			t.check(label .. ": the type is 26 or 22, never smaller", size == 26 or size == 22)
			t.check(label .. ": the tab and the Close do not touch", not intersects(parts.tab, parts.close))
			if scaled + 32 + 2 + WindowLayout.ClusterGap <= contentW - kit.MinTap then
				t.check(label .. ": the tab ends 8 px or more before the Close", parts.close.x - (parts.tab.x + parts.tab.w) >= WindowLayout.ClusterGap)
			end
			t.check(label .. ": the Close and the body do not touch", not intersects(parts.close, parts.body))
			t.check(
				label .. ": the tab and the body do not touch",
				not intersects({ x = parts.tab.x, y = parts.tab.y, w = parts.tab.w, h = parts.tab.h }, parts.body)
			)
			t.equal(label .. ": the Close is 44 square", parts.close.w * 1000 + parts.close.h, 44044)
			t.equal(label .. ": the Close is in the top-right corner", parts.close.x + parts.close.w, contentW)
			t.equal(label .. ": the body starts 52 px down", parts.body.y, 52)
		end
	end
	t.equal("a short title keeps 26", WindowLayout.titleSize(100, 361, 0, 0), 26)
	t.equal("a title that would end within 8 px of the Close drops to 22", WindowLayout.titleSize(300, 361, 0, 0), 22)
	t.equal("a ticket pill beside the Close shrinks the room (112 + 8)", WindowLayout.titleSize(190, 361, 0, 120), 22)
	t.equal("the Style window's inset pushes the tab", WindowLayout.titleSize(190, 361, 100, 0), 22)
	t.check("the title tab is 38 px high and the title 26 px", WindowLayout.TitleHeight == 38 and WindowLayout.TitleSize == 26)

	-- The lit face: centred on the button for every padding, with and without an icon, and the old fixed rim was not.
	for _, pad in PADS do
		for _, size in { { 160, 52 }, { 132, 44 }, { 108, 48 }, { 80, 44 }, { 300, 44 } } do
			local label = ("a %dx%d button, %s"):format(size[1], size[2], pad.name)
			local dx, dy = WindowLayout.faceOffset(size[1], size[2], pad)
			t.check(label .. ": the face is centred on x (" .. dx .. ")", math.abs(dx) <= 1)
			t.check(label .. ": the face is centred on y (" .. dy .. ")", math.abs(dy) <= 1)
			local rim = WindowLayout.rim(pad)
			t.equal(label .. ": the rim is 4 px in from the left edge", pad.left + rim.x, WindowLayout.FaceInset)
			t.equal(label .. ": the rim is 4 px in from the right edge", pad.right + (-rim.x - rim.w), WindowLayout.FaceInset)
			local shine = WindowLayout.shine(pad)
			-- the gloss strip is centred on the button, not on the padded box
			local boxCentre = pad.left + (size[1] - pad.left - pad.right) / 2
			t.near(label .. ": the gloss is centred on the button", boxCentre + shine.x, size[1] / 2, 0.01)
			if pad.left ~= pad.right then
				local ox, _ = oldFaceOffset(size[1], size[2], pad)
				t.check(label .. ": the old -6,-2 rim was off centre (so this spec can fail)", math.abs(ox) > 1)
			end
		end
	end
	-- The icon and the words are one group centred on the button.
	for _, iconPx in { 20, 22, 26, 32 } do
		for _, textW in { 28, 60, 90, 140 } do
			local buttonW = 220
			local padLeft = 10 + iconPx + WindowLayout.IconGap
			local left = WindowLayout.iconLeft(buttonW, padLeft, iconPx, textW) + padLeft -- the icon's left edge in the button
			local textCentre = padLeft + (buttonW - padLeft - 10) / 2 -- the words are centred in the padded box
			local textLeft = textCentre - textW / 2
			local label = ("icon %d, words %d px"):format(iconPx, textW)
			t.near(label .. ": the gap between the icon and the words is 8", textLeft - (left + iconPx), WindowLayout.IconGap, 0.01)
			t.near(label .. ": the group is centred on the button", (left + (textLeft + textW)) / 2, buttonW / 2, 0.01)
		end
	end
	local ui = source("src/client/UI.luau")
	t.check("UI.chunkyButton places the rim with WindowLayout.rim", ui:find("WindowLayout.rim(pad)", 1, true) ~= nil)
	t.check("UI.chunkyButton no longer uses the fixed -6,-2 rim", ui:find("UDim2.fromOffset(-6, -2)", 1, true) == nil)
	t.check("UI.candy places the gloss with WindowLayout.shine", ui:find("WindowLayout.shine({", 1, true) ~= nil)
	t.check("UI.chunkyButton places the icon with WindowLayout.iconLeft", ui:find("WindowLayout.iconLeft(", 1, true) ~= nil)

	-- One window: every window is built by UI.window, which builds the family's tab, Close and body; none builds its own.
	t.check(
		"UI.window exists and builds the title tab and the Close",
		ui:find("function UI.window", 1, true) ~= nil and ui:find("UI.titleTab(content", 1, true) ~= nil
	)
	local close = ui:match("function UI%.window%(.-\nend\n") or ""
	t.check("UI.window builds the red Close with UI.closeButton", close:find("UI.closeButton(content", 1, true) ~= nil)
	t.check(
		"UI.window sets the family's size (8 px at the sides, 16 above and below)",
		close:find("WindowLayout.MarginX", 1, true) ~= nil and close:find("WindowLayout.MarginY", 1, true) ~= nil
	)
	local menus = code("src/client/Menus.luau")
	t.check("Menus.window calls UI.window", menus:find("UI.window(gui, title, maxSize, {", 1, true) ~= nil)
	t.check("Menus builds no panel of its own", menus:find("UI.cabinetPanel", 1, true) == nil and menus:find("UI.panel(", 1, true) == nil)
	local surfaces = {
		{
			path = "src/client/Quests.luau",
			call = 'UI.window(panelGui, "QuestPanel", Q.PanelMax, { color = UI.windowColor("Quests")',
			old = '"QuestPanel", Q.PanelMax)',
		},
		{
			path = "src/client/Gift.luau",
			call = 'UI.window(panelGui, "GiftPanel", G.PanelMax, { color = UI.windowColor("Gift")',
			old = '"GiftPanel", G.PanelMax)',
		},
		{ path = "src/client/Mog.luau", call = 'UI.window(gui, "MogMenu", Vector2.new(480, 560), {', old = 'UI.panel(gui, "MogMenu"' },
	}
	for _, surface in surfaces do
		local text = code(surface.path)
		t.check(surface.path .. " opens through UI.window", text:find(surface.call, 1, true) ~= nil)
		t.check(surface.path .. " does not build its own frame with UI.panel", text:find("UI.panel(", 1, true) == nil)
	end
	t.check("Aura Battles takes the purple identity colour", code("src/client/Mog.luau"):find('UI.windowColor("Aura")', 1, true) ~= nil)
	-- The identity colours: gold, magenta, purple, lime; each is a real UI.Colors token.
	t.equal("Quests is gold", WindowLayout.Identity.Quests, "Accent")
	t.equal("Gift is magenta (the palette's Pink)", WindowLayout.Identity.Gift, "Pink")
	t.equal("Aura Battles is purple", WindowLayout.Identity.Aura, "Purple")
	t.equal("the Results tab is lime", WindowLayout.Identity.Results, "Green")
	for surface, token in WindowLayout.Identity do
		t.check(surface .. "'s colour token exists in UI.Colors", ui:find("\n\t" .. token .. " = ", 1, true) ~= nil)
	end

	-- The Results card: the window family's title row (lime tab, red X) and Again beside Leave (or Done) as chunky buttons.
	local results = code("src/client/Results.luau")
	t.check("Results builds the lime title tab", results:find('UI.titleTab(header, msg.game, UI.windowColor("Results")', 1, true) ~= nil)
	t.check("Results builds the red X with UI.closeButton", results:find("UI.closeButton(header", 1, true) ~= nil)
	t.check("Results asks the layout for the header row", results:find("header = true", 1, true) ~= nil)
	t.check(
		"Leave is a secondary chunky button, Again and Done are primary",
		results:find('button(by.Leave, "secondary"', 1, true) ~= nil
			and results:find('button(by.Again, "primary"', 1, true) ~= nil
			and results:find('button(by.Done, "primary"', 1, true) ~= nil
	)
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local K = GameLayout.C.Results
	for _, dev in DEVICES do
		if dev.w == 1032 then
			continue
		end
		local safe = { w = dev.w, h = dev.h }
		for _, gain in { 0, 7, 1234, 1234567 } do
			for note = 0, 1 do -- Results.luau passes one short note at most
				for _, best in { false, true } do
					for _, replay in { false, true } do
						local label = ("%s Results with header, gain %d, %d note, %s, %s"):format(
							dev.name,
							gain,
							note,
							if best then "best" else "no best",
							if replay then "replay" else "done"
						)
						local r = GameLayout.results(safe, { gain = gain, noteLines = note, best = best, replay = replay, header = true })
						t.check(label .. ": fits", r.fits)
						t.check(label .. ": the header row is the 44 px of the X", r.by.Header ~= nil and r.by.Header.h == kit.MinTap and r.by.Game == nil)
						local buttons = if replay then { r.by.Again, r.by.Leave } else { r.by.Done }
						for _, b in buttons do
							t.check(label .. ": " .. b.name .. " is 44 px or taller and wide enough", b.h >= kit.MinTap and b.w >= 100)
							t.equal(label .. ": " .. b.name .. " is 12 px above the card's bottom edge", (r.card.y + r.card.h) - (b.y + b.h), K.pad)
						end
						if replay then
							t.equal(label .. ": Again and Leave are one size", r.by.Again.w * 1000 + r.by.Again.h, r.by.Leave.w * 1000 + r.by.Leave.h)
							local left = r.by.Again.x - r.card.x
							local right = (r.card.x + r.card.w) - (r.by.Leave.x + r.by.Leave.w)
							t.near(label .. ": the pair is centred in the card", left, right, 0.51)
						else
							t.near(label .. ": Done is centred in the card", r.by.Done.x - r.card.x, (r.card.x + r.card.w) - (r.by.Done.x + r.by.Done.w), 0.51)
						end
					end
				end
			end
		end
	end
	-- Card d778fc: every gap of the Results card is on the 4/8/12/16/24 scale, Again and Leave are 16 px apart, and the rows under the header
	-- are K.gap apart in the computed layout (it was 2 px).
	local SCALE = { [4] = true, [8] = true, [12] = true, [16] = true, [24] = true }
	for name, value in { gap = K.gap, heroGap = K.heroGap, stubGap = K.stubGap, meterGap = K.meterGap, buttonGap = K.buttonGap, pad = K.pad } do
		t.check("Results " .. name .. " (" .. value .. ") is on the spacing scale", SCALE[value] == true)
	end
	t.equal("Again and Leave are 16 px apart", K.buttonGap, 16)
	for _, dev in DEVICES do
		if dev.w ~= 1032 then
			local r = GameLayout.results({ w = dev.w, h = dev.h }, { gain = 7, replay = true, header = true })
			t.equal(dev.name .. ": the title is K.gap under the header", r.by.Title.y - (r.by.Header.y + r.by.Header.h), K.gap)
			t.equal(dev.name .. ": the detail is K.gap under the title", r.by.Detail.y - (r.by.Title.y + r.by.Title.h), K.gap)
			t.equal(dev.name .. ": Again and Leave are K.buttonGap apart", r.by.Leave.x - (r.by.Again.x + r.by.Again.w), K.buttonGap)
		end
	end
	-- the loading state of a button is the drawn spinner, never a text glyph (card d778fc)
	local uiSource = code("src/client/UI.luau")
	local setFrom = uiSource:find("function UI.setButtonState", 1, true) or 1
	local setState = uiSource:sub(setFrom, uiSource:find("-- Tints a game panel", setFrom, true) or -1)
	t.check("setButtonState draws the spinner for loading", setState:find('UI.icon("spinner"', 1, true) ~= nil)
	t.check("setButtonState does not type a glyph into the button", setState:find("Icons.spinner", 1, true) == nil and setState:find("⏳", 1, true) == nil)
	t.equal("Done, Again and Leave are one width", K.doneW * 1000000 + K.againW * 1000 + K.leaveW, K.doneW * 1000000 + K.doneW * 1000 + K.doneW)

	-- The button family: Done, Leave, Back, Again, Wheels and Claim are chunky buttons with a face, never the flat "quiet" role.
	for _, path in
		{
			"src/client/Quests.luau",
			"src/client/Gift.luau",
			"src/client/Mog.luau",
			"src/client/Menus.luau",
			"src/client/Results.luau",
			"src/client/WheelMenu.luau",
			"src/client/Tournament.luau",
		}
	do
		t.check(path .. " has no flat (quiet) button", not code(path):find('"quiet"', 1, true))
	end
	t.check("GameLayout's Leave is not quiet", not code("src/shared/GameLayout.luau"):find('role = "quiet"', 1, true))
	for _, pin in { 'text = "Back"', 'icon = "left"' } do
		t.check("Menus' Back buttons use " .. pin, select(2, menus:gsub(pin, "")) >= 2)
	end
	local wheel = code("src/client/WheelMenu.luau")
	t.check(
		"the reveal's Claws button carries the drawn left arrow",
		wheel:find('icon = "left"', 1, true) ~= nil and wheel:find('role = "secondary",\n\t\ttext = "Claws"', 1, true) ~= nil
	)
	t.check("the reveal's Done is the primary button", wheel:find('role = "primary",\n\t\ttext = "Done"', 1, true) ~= nil)

	-- Aura Battles' camera, in Daniel's words (2026-11-08).
	t.equal("the section is Watch the fight", CameraModeCopy.Section, "Watch the fight")
	t.equal("the hint", CameraModeCopy.Hint, "Cinematic swoops the camera. Still shots cut between pictures. My camera: you stay in control.")
	t.equal("Auto is the default", CameraModeCopy.label(nil), "Auto")
	t.equal("Full is Cinematic", CameraModeCopy.label("Full"), "Cinematic")
	t.equal("Calm is Still shots", CameraModeCopy.label("Calm"), "Still shots")
	t.equal("Off is My camera", CameraModeCopy.label("Off"), "My camera")
	t.equal("the button cycles Auto to Cinematic", CameraModeCopy.nextMode(nil), "Full")
	t.equal("Cinematic to Still shots", CameraModeCopy.nextMode("Full"), "Calm")
	t.equal("Still shots to My camera", CameraModeCopy.nextMode("Calm"), "Off")
	t.equal("My camera back to Auto", CameraModeCopy.nextMode("Off"), nil)
	local mog = code("src/client/Mog.luau")
	t.check(
		"the Aura menu uses the copy",
		mog:find("section(list, CameraModeCopy.Section, 4)", 1, true) ~= nil and mog:find("Text = CameraModeCopy.Hint,", 1, true) ~= nil
	)
	t.check(
		"the camera button label and cycle come from the copy",
		mog:find("CameraModeCopy.label(chosenMode)", 1, true) ~= nil
			and mog:find("SettingsRules.cameraSetting(CameraModeCopy.nextMode(chosenMode))", 1, true) ~= nil
	)
	t.check(
		"the old camera words are gone",
		mog:find("Battle camera", 1, true) == nil and mog:find("Auto (", 1, true) == nil and mog:find("Calm cuts", 1, true) == nil
	)

	-- No emoji or text glyph as an icon anywhere in the client's code, nor in the snack list (A11). Comments are left out.
	local GLYPHS =
		{ "🎟", "⭐", "🏆", "▶", "←", "→", "✓", "🍟", "🌽", "🍕", "🥨", "🥤", "🥯", "🍧", "🔄", "🎁", "🔥", "🔒", "⏳" }
	local files = { "src/shared/Snacks.luau" }
	local function walk(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				walk(path)
			elseif string.sub(name, -5) == ".luau" then
				table.insert(files, path)
			end
		end
	end
	walk("src/client")
	for _, path in files do
		local text = code(path)
		local found = nil
		for _, glyph in GLYPHS do
			if text:find(glyph, 1, true) then
				found = glyph
				break
			end
		end
		t.check(path .. " has none of the icon glyphs" .. (if found then " (found " .. found .. ")" else ""), found == nil)
	end

	-- Panels that hug their content (R-0061): the largest empty band is at most 20% of the panel's height.
	do
		local Config = t.load("src/shared/Config.luau")
		local GameLayout = t.load("src/shared/GameLayout.luau")
		local fs = require("@lune/fs")
		local devices = {
			{ name = "750x381", w = 750, h = 323 },
			{ name = "401x778", w = 401, h = 720 },
			{ name = "1375x1032", w = 1375, h = 974 },
		}
		for _, dev in devices do
			for _, best in { false, true } do
				for notes = 0, 2 do
					for _, replay in { false, true } do
						local opts = { gain = 1234, noteLines = notes, best = best, replay = replay, header = true, fit = true }
						local r = GameLayout.results(dev, opts)
						local label = ("%s fitted results, %d notes%s%s"):format(
							dev.name,
							notes,
							if best then ", best" else "",
							if replay then ", replay" else ""
						)
						-- the client drops the best line when the lines do not fit (a phone held sideways, best and two notes)
						local dropped = dev.h == 323 and best and notes == 2
						t.equal(label .. ": fits", r.fits, not dropped)
						if not dropped then
							t.check(label .. ": the band over the buttons is 20% or less", r.spacer <= 0.2 * r.card.h)
							t.check(
								label .. ": the card is inside the screen",
								r.card.y >= 0 and r.card.y + r.card.h <= dev.h and r.card.x >= 0 and r.card.x + r.card.w <= dev.w
							)
							t.near(label .. ": the card is centred up and down", r.card.y, (dev.h - r.card.h) / 2, 0.5)
							local by = r.by
							local left = by.Stub.x - r.card.x
							local right = r.card.x + r.card.w - (by.MeterCount.x + by.MeterCount.w)
							t.near(label .. ": the hero row is centred", left, right, 0.5)
							t.near(label .. ": the ring is centred over its tag", by.Meter.x + by.Meter.w / 2, by.MeterCount.x + by.MeterCount.w / 2, 0.5)
							t.equal(label .. ": the tag sits on the ring's lower edge", by.MeterCount.y + by.MeterCount.h, by.Stub.y + by.Stub.h)
							t.check(label .. ": the stub and the tag are 12 apart", math.abs(by.MeterCount.x - (by.Stub.x + by.Stub.w) - 12) < 0.5)
						end
					end
				end
			end
		end
		t.equal("the short card with no extra line is 278 high", GameLayout.results(devices[1], { header = true, fit = true }).card.h, 278)
		t.equal("the portrait card is 300 high", GameLayout.results(devices[2], { header = true, fit = true }).card.h, 300)
		t.equal("the tablet card is 278 high", GameLayout.results(devices[3], { header = true, fit = true }).card.h, 278)
		local results = fs.readFile("src/client/Results.luau")
		t.check("Results asks for the fitted card", results:find("fit = true,", 1, true) ~= nil)
		t.check("Results uses the HUD meter's words", results:find("DoorLayout.spinTag(earnedAfter, cost, before + msg.tickets)", 1, true) ~= nil)
		t.check("Results shows no x of y count", results:find('("%d/%d")', 1, true) == nil)
		t.check("the tag's drawn ticket is raised over the tag, part by part", results:find("part.ZIndex = 3", 1, true) ~= nil)
		local menus = fs.readFile("src/client/Menus.luau")
		t.check("the Shop is drawn again on a new screen size", menus:find('gui:GetPropertyChangedSignal("AbsoluteSize")', 1, true) ~= nil)
		t.check("the Shop drops its resize connection", menus:find("resized:Disconnect()", 1, true) ~= nil)

		for _, dev in devices do
			local locked = WindowLayout.goals(dev.w, dev.h, "locked", 0)
			local w, h = WindowLayout.size(dev.w, dev.h, locked.w, locked.h)
			-- the lock, 12, the line, 16, the button fill the body: only the padding under them is empty
			t.equal(dev.name .. ": the locked Goals content fills the body", locked.icon + 12 + locked.line + 16 + 52, h - 24 - WindowLayout.BodyTop)
			t.check(dev.name .. ": the locked Goals window is inside the screen", w <= dev.w and h <= dev.h)
			local open = WindowLayout.goals(dev.w, dev.h, "unlocked", 3)
			local _, openH = WindowLayout.size(dev.w, dev.h, open.w, open.h)
			t.equal(dev.name .. ": the unlocked Goals window keeps its whole height", openH, open.h)
		end
		t.equal("short locked Goals", WindowLayout.goals(750, 323, "locked", 0).h, 248)
		t.equal("tablet locked Goals", WindowLayout.goals(1375, 974, "locked", 0).h, 286)
		t.equal("short Goals", WindowLayout.goals(750, 323, "unlocked", 3).h, 284)
		t.equal("portrait Goals", WindowLayout.goals(401, 720, "unlocked", 3).h, 534)
		t.equal("tablet Goals", WindowLayout.goals(1375, 974, "unlocked", 3).h, 558)
		for _, innerH in { 48, 64, 72 } do
			for _, tagged in { false, true } do
				if not tagged or innerH == 72 then -- only the large rows (88 px) carry the note
					local row = WindowLayout.goalRow(innerH, tagged)
					local label = ("goal row %d%s"):format(innerH, if tagged then " with a note" else "")
					t.check(label .. ": the title ends above the bar", row.title.y + row.title.h <= row.bar.y)
					t.check(label .. ": the title holds one line", row.title.h >= 26)
					t.check(label .. ": the bar ends inside the row", row.bar.y + row.bar.h <= innerH)
					if row.tag then
						t.check(label .. ": the note is under the bar", row.bar.y + row.bar.h <= row.tag.y)
						t.check(label .. ": the note ends inside the row", row.tag.y + row.tag.h <= innerH)
					end
				end
			end
		end
		for _, dev in devices do
			-- the weekly card (12 px padding) holds its paid stack of 86 px
			t.check(dev.name .. ": the weekly card holds its content", WindowLayout.goals(dev.w, dev.h, "unlocked", 3).weeklyH - 24 >= 86)
		end
		-- a low or scaled phone keeps one note and the best line: { stage scale, notes, best }
		for _, case in { { 0.8893, 1, true }, { 0.8893, 2, false }, { 0.8533, 1, true }, { 0.8533, 2, false }, { 0.7573, 1, false } } do
			local r = GameLayout.results(devices[1], { gain = 10, noteLines = case[2], best = case[3], header = true, fit = true, scale = case[1] })
			local label = ("fitted results at scale %s, %d notes%s"):format(tostring(case[1]), case[2], if case[3] then ", best" else "")
			t.check(label .. ": fits", r.fits)
			t.check(label .. ": inside the screen", r.card.y >= 0 and r.card.y + r.card.h <= devices[1].h)
		end
		local quests = fs.readFile("src/client/Quests.luau")
		t.check("Goals sizes its window from the layout", quests:find("WindowLayout.goals(screen.X, screen.Y", 1, true) ~= nil)
		t.check("the locked Goals panel has a Go button", quests:find('{ name = "Go", text = "Go", icon = "play", onClick = goPlay }', 1, true) ~= nil)
		local sized = quests:find("constraint.MaxSize = Vector2.new(fit.w, fit.h)", 1, true)
		local cleared = quests:find("for _, child in body:GetChildren() do", 1, true)
		t.check("Goals resizes before it clears the old rows", sized ~= nil and cleared ~= nil and sized < cleared)
		t.check("Go points at a one-player cabinet", quests:find("Config.SeatsRequired[gameType] == 1", 1, true) ~= nil)
		t.check("the Config the specs read has the empty Goals sizes", Config.MenuLayout.GoalsEmpty.w == 420)
	end
end
