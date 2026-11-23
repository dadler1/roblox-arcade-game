-- The HUD menu dock (card HUD1): three layouts for three screen shapes, every
-- button at least a tap target, nothing off the screen or over the HUD row, and
-- nothing scaled. Sizes are the Hud ScreenGui's safe area: phone landscape
-- 750x323 (381 less the 58 px top bar), phone portrait 401x720, tablet 1375x974.

return function(t)
	local HudLayout = t.load("src/shared/HudLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local kit, hud = Config.UIKit, Config.Hud
	local V2 = t.Vector2

	t.equal("a short screen is compact", HudLayout.mode(V2.new(750, 323)), "compact")
	t.equal("a narrow tall screen is narrow", HudLayout.mode(V2.new(401, 720)), "narrow")
	t.equal("a tablet is wide", HudLayout.mode(V2.new(1375, 974)), "wide")
	t.equal("a short wide window (a desktop) is compact too", HudLayout.mode(V2.new(1200, 480)), "compact")
	t.equal("the dock has four entries", #hud.DockOrder, 4)
	local seen = {}
	for _, id in hud.DockOrder do
		t.check("dock id " .. id .. " is unique", not seen[id])
		seen[id] = true
	end

	-- Phone landscape: a 2x2 grid of 46 px cells at x 12-112, y 72-172.
	do
		local size = V2.new(750, 323)
		local d = HudLayout.dock(size, true)
		t.equal("landscape cells are 46 px", d.cell.X, 46)
		t.check("landscape cells are at least a tap target", d.cell.X >= kit.MinTap and d.cell.Y >= kit.MinTap)
		t.equal("landscape has no captions", d.captions, false)
		t.equal("Spin! is first, top left", d.positions[1], V2.new(12, 72))
		t.equal("Customize is second, top right", d.positions[2], V2.new(66, 72))
		t.equal("Emotes is third, bottom left", d.positions[3], V2.new(12, 126))
		t.equal("How to Play is fourth, bottom right", d.positions[4], V2.new(66, 126))
		for i, p in d.positions do
			t.check("landscape button " .. i .. " is on screen below the ticket counter (y 60)", p.Y >= 72 and p.X >= 12)
			t.check("landscape button " .. i .. " stays inside x 12-112, y 72-172", p.X + d.cell.X <= 112 and p.Y + d.cell.Y <= 173)
			t.check("landscape button " .. i .. " is above the bottom thumb zone", p.Y + d.cell.Y <= size.Y - 150)
			for j = i + 1, #d.positions do
				local q = d.positions[j]
				local gap = math.max(math.abs(q.X - p.X) - d.cell.X, math.abs(q.Y - p.Y) - d.cell.Y)
				t.check(("landscape buttons %d and %d are at least 8 px apart"):format(i, j), gap >= 8)
			end
		end
		t.equal("the mouse doesn't move the compact grid", HudLayout.dock(size, false).positions[4], d.positions[4])
	end

	-- Phone portrait: a column of 56 px icon buttons, bottom edge 190 above the bottom.
	do
		local size = V2.new(401, 720)
		local d = HudLayout.dock(size, true)
		t.equal("portrait cells are 56 px", d.cell, V2.new(56, 56))
		t.equal("portrait has no captions", d.captions, false)
		t.equal("portrait column is at x 12", d.positions[1].X, 12)
		local last = d.positions[4]
		t.equal("portrait bottom edge is 190 above the bottom", last.Y + d.cell.Y, size.Y - 190)
		t.check("portrait column starts well below the HUD row", d.positions[1].Y >= 180 + 8)
		t.equal("Spin! is on top", d.positions[1].Y < d.positions[2].Y, true)
		for i = 1, 3 do
			t.check("portrait buttons are 8 px apart", d.positions[i + 1].Y - (d.positions[i].Y + d.cell.Y) >= 8)
		end
		-- The tournament card's left edge is 88 (column 12-68, 20 clear).
		t.check("portrait column leaves the tournament card clear", 12 + d.cell.X + 8 <= 88)
	end

	-- Tablet: 148x52 captioned buttons.
	do
		local size = V2.new(1375, 974)
		local d = HudLayout.dock(size, true)
		t.equal("tablet cells are 148x52", d.cell, V2.new(148, 52))
		t.equal("tablet has captions", d.captions, true)
		t.equal("tablet bottom edge is 190 above the bottom on touch", d.positions[4].Y + d.cell.Y, size.Y - 190)
		t.equal("tablet bottom edge is 12 above the bottom with a mouse", HudLayout.dock(size, false).positions[4].Y + d.cell.Y, size.Y - 12)
		t.check("tablet buttons are at least a tap target", d.cell.X >= kit.MinTap and d.cell.Y >= kit.MinTap)
	end

	-- Every layout, at many sizes: tap targets, inside the screen, never scaled.
	for _, size in { V2.new(640, 360), V2.new(844, 390), V2.new(390, 844), V2.new(768, 1024), V2.new(1920, 1080), V2.new(1024, 600) } do
		for _, touch in { true, false } do
			local d = HudLayout.dock(size, touch)
			for i, p in d.positions do
				t.check(
					("%dx%d touch=%s button %d is a tap target"):format(size.X, size.Y, tostring(touch), i),
					d.cell.X >= kit.MinTap and d.cell.Y >= kit.MinTap
				)
				t.check(
					("%dx%d touch=%s button %d is on screen"):format(size.X, size.Y, tostring(touch), i),
					p.X >= 0 and p.Y >= 0 and p.X + d.cell.X <= size.X and p.Y + d.cell.Y <= size.Y
				)
			end
		end
	end
	-- Screen classes for the doors and the readout (T5, UI-05): both tablets are "wide", so they get the tablet door sizes and the
	-- 170 x 55 readout; no phone shape does (the phone layout is unchanged).
	do
		local DoorLayout = t.load("src/shared/DoorLayout.luau")
		for _, size in { V2.new(1375, 974), V2.new(1375, 1032), V2.new(1032, 1317), V2.new(1032, 1375), V2.new(1920, 1080) } do
			t.equal(("%dx%d is a tablet class"):format(size.X, size.Y), DoorLayout.device(size), "tablet")
		end
		for _, size in { V2.new(750, 323), V2.new(750, 381), V2.new(844, 390), V2.new(401, 720), V2.new(401, 778), V2.new(360, 640) } do
			t.equal(("%dx%d is a phone class"):format(size.X, size.Y), DoorLayout.device(size), "phone")
		end
	end

	-- The Close X on a title plate (UI.cabinetPanel; T5, UI-07): the plate is the X plus Inset above and below, so the X sits Inset from the
	-- plate's top, right and bottom edges (4 px, on the 4/8/12 scale), never 2 px.
	do
		local CloseLayout = t.load("src/shared/CloseLayout.luau")
		local plateH = CloseLayout.plateHeight()
		t.equal("the plate is the X plus an inset above and below", plateH, kit.MinTap + CloseLayout.Inset * 2)
		t.check("the inset is 4 or 8 px", CloseLayout.Inset == 4 or CloseLayout.Inset == 8)
		for _, plateW in { 666, 560, 320 } do
			local r = CloseLayout.rect(plateW)
			t.equal(("plate %d: the X is Inset from the top"):format(plateW), r.y, CloseLayout.Inset)
			t.equal(("plate %d: the X is Inset from the right"):format(plateW), plateW - (r.x + r.w), CloseLayout.Inset)
			t.equal(("plate %d: the X is Inset from the bottom"):format(plateW), plateH - (r.y + r.h), CloseLayout.Inset)
		end
		-- the numbers every plate is built from agree: the arcade kit, the wheels layout, and the code that places the X
		t.equal("Config.UIKit.PlateHeight is the plate height", kit.PlateHeight, plateH)
		local WheelLayout = t.load("src/shared/WheelLayout.luau")
		-- the wheels window is UI.window now (card dc8431): its header row is WindowLayout.BodyTop and its X sits in the content's corner
		local WindowLayout = t.load("src/shared/WindowLayout.luau")
		t.equal("the wheels header is the window's body top", WheelLayout.HeaderH, WindowLayout.BodyTop)
		t.equal("the wheels X sits in the content's corner like UI.window's", WheelLayout.CloseInset, 0)
		local fs = require("@lune/fs")
		local arcade = fs.readFile("src/client/UIArcade.luau")
		t.check("cabinetPanel places the X with the default inset", arcade:find("UI.closeButton(plate, { onClick = close })", 1, true) ~= nil)
		t.check("cabinetPanel has no hard-coded 2 px X", arcade:find("UDim2.new(1, -4, 0, 2)", 1, true) == nil)
		-- the HUD readout follows the screen class at runtime, and the aura +N slot follows the readout
		local main = fs.readFile("src/client/Main.client.luau")
		t.check("Main builds the readout from DoorLayout.readout", main:find("buildReadout(DoorLayout.readout(hud.AbsoluteSize))", 1, true) ~= nil)
		t.check(
			"Main rebuilds it when the screen class changes",
			main:find('hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshReadout)', 1, true) ~= nil
		)
		t.check(
			"Main keeps the plus in the step-aside set",
			main:find("plusAction.Visible = on", 1, true) ~= nil and main:find('name = "ShopPlus"', 1, true) ~= nil
		)
		t.check(
			"AuraChip rests under the readout of the class",
			fs.readFile("src/client/AuraChip.luau"):find("DoorLayout.readout(hudGui.AbsoluteSize).chipPos", 1, true) ~= nil
		)
	end
end
