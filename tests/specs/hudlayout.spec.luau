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
end
