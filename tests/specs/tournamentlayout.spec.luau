-- The tournament sign-up banner (shared/TournamentLayout, client/Tournament): compact (60 to 80 px for the card), docked at the top
-- edge between the HUD's clusters on a landscape or wide screen and under the doors' row on a phone held upright, an X that
-- dismisses it, a Join of at least 44 px, nothing overlapping or off-screen, on the project sizes (T5, UI-08).

return function(t)
	local TournamentLayout = t.load("src/shared/TournamentLayout.luau")
	local CloseLayout = t.load("src/shared/CloseLayout.luau")
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local tap = Config.UIKit.MinTap

	-- The Hud's safe area: phone landscape 750x323, phone portrait 401x720, tablet 1375x974. `top` is Doors.below() (70 at least).
	local DEVICES = {
		{ name = "phone landscape", w = 750, h = 323, top = 70, docked = true },
		{ name = "phone portrait", w = 401, h = 720, top = 70, docked = false },
		{ name = "tablet", w = 1375, h = 974, top = 70, docked = true },
		{ name = "tablet portrait", w = 1032, h = 1375, top = 70, docked = true },
		{ name = "phone landscape, doors row taller", w = 750, h = 323, top = 96, docked = true },
	}

	local function disjoint(a, b, gap)
		return a.x + a.w + gap <= b.x or b.x + b.w + gap <= a.x or a.y + a.h + gap <= b.y or b.y + b.h + gap <= a.y
	end
	local function inside(r, outer)
		return r.x >= 0 and r.y >= 0 and r.x + r.w <= outer.w and r.y + r.h <= outer.h
	end

	for _, dev in DEVICES do
		for _, kind in { "card", "pill" } do
			for _, button in { true, false } do
				for _, note in { true, false } do
					if kind == "card" or not note then
						local label = ("%s, %s%s%s"):format(dev.name, kind, if button then ", Join" else "", if note then ", note" else "")
						local r = TournamentLayout.compute({ w = dev.w, h = dev.h }, dev.top, kind, button, note)
						local b = r.banner
						t.check(label .. ": the banner is on the screen", b.x >= 0 and b.x + b.w <= dev.w and b.y + b.h <= dev.h)
						if dev.docked then
							t.check(label .. ": it docks at the top edge, level with the doors", r.docked and b.y == Config.Doors.TicketPosition.Y)
						else
							t.check(label .. ": it is not docked", not r.docked)
							t.equal(label .. ": it sits right under the doors", b.y, dev.top)
						end
						t.check(label .. ": it stays in the top 60% of the screen (thumb zones free)", b.y + b.h <= dev.h * 0.6)
						t.check(label .. ": it is compact (at most 80 px tall)", b.h <= TournamentLayout.MaxHeight)
						if kind == "card" then
							t.check(label .. ": the card is 60 to 80 px tall", b.h >= 60 and b.h <= 80)
						end
						t.check(label .. ": the X is a full tap target", r.close.w >= tap and r.close.h >= tap)
						t.check(label .. ": the X is inside the banner", inside(r.close, b))
						t.equal(label .. ": the X is in the top-right corner", r.close.x + r.close.w, b.w - CloseLayout.Inset)
						t.check(label .. ": the line is inside the banner", inside(r.line, b))
						t.check(label .. ": the line stops before the X", disjoint(r.line, r.close, CloseLayout.Gap))
						t.check(label .. ": the line is wide enough to read (about 130 px at 16 px)", r.line.w >= 128)
						if r.heading then
							t.check(label .. ": the heading is clear of the line", disjoint(r.heading, r.line, 0))
							t.check(label .. ": the heading stops before the X", disjoint(r.heading, r.close, CloseLayout.Gap))
						end
						if r.note then
							t.check(label .. ": the note is inside the banner", inside(r.note, b))
							t.check(label .. ": the note is clear of the line", disjoint(r.note, r.line, 0))
							t.check(label .. ": the note stops before the X", disjoint(r.note, r.close, CloseLayout.Gap))
						end
						if r.join then
							t.check(label .. ": Join is at least 44 px", r.join.w >= tap and r.join.h >= tap)
							t.check(label .. ": Join is inside the banner", inside(r.join, b))
							t.check(label .. ": Join is 8 px or more from the X", disjoint(r.join, r.close, CloseLayout.Gap))
							t.check(label .. ": the text stops 8 px before Join", disjoint(r.line, r.join, CloseLayout.Gap))
							if r.heading then
								t.check(label .. ": the heading stops 8 px before Join", disjoint(r.heading, r.join, CloseLayout.Gap))
							end
							if r.note then
								t.check(label .. ": the note stops 8 px before Join", disjoint(r.note, r.join, CloseLayout.Gap))
							end
						end
					end
				end
			end
		end
	end

	-- A narrow screen (a phone held upright) has no free top strip: the banner sits under the doors' row, centred between equal margins
	-- (the old left menu column is gone, R-0049 finding 3).
	do
		local r = TournamentLayout.compute({ w = 401, h = 720 }, 70, "card", true, true)
		t.equal("narrow: it starts 8 px from the left edge", r.banner.x, TournamentLayout.Margin)
		t.equal("narrow: it ends 8 px from the right edge", r.banner.x + r.banner.w, 401 - TournamentLayout.Margin)
		t.equal("narrow: it is centred on the screen", r.banner.x + r.banner.w / 2, 401 / 2)
		t.equal("narrow: it sits right under the doors", r.banner.y, 70)
	end
	-- A wide screen centres it and caps its width.
	do
		local r = TournamentLayout.compute({ w = 1375, h = 974 }, 70, "card", true, false)
		t.equal("wide: capped", r.banner.w, TournamentLayout.MaxWidth)
		t.equal("wide: centred", r.banner.x + r.banner.w / 2, 1375 / 2)
		t.equal("wide: docked at the top edge", r.banner.y, Config.Doors.TicketPosition.Y)
	end

	-- The unscaled Studio window (626x744, hud 626x686) is wide mode on a narrow screen: no docking strip, and the centred banner used to start
	-- at x = 103, over the earned-today bar under the ticket pill (bot capture bot-5-1, ticket ui-wave-cheap-fixes).
	do
		local size = t.Vector2.new(626, 686)
		local all = {}
		for _, id in Config.Doors.Order do
			all[id] = true
		end
		local belowDoors = math.max(DoorLayout.below(size, all), 70)
		local readout = DoorLayout.readout(size)
		for _, kind in { "card", "pill" } do
			local r = TournamentLayout.compute({ w = size.X, h = size.Y }, belowDoors, kind, true, kind == "card")
			local b = r.banner
			t.check("626x744 " .. kind .. ": not docked", not r.docked)
			t.check(
				"626x744 " .. kind .. ": clear of the earned-today bar",
				b.x >= readout.right + Config.Doors.NoticeGap or b.y >= readout.poolBottom + Config.Doors.NoticeGap
			)
			t.check("626x744 " .. kind .. ": on the screen, centred", b.x >= 0 and b.x + b.w <= size.X and math.abs(b.x + b.w / 2 - size.X / 2) < 0.01)
			t.check("626x744 " .. kind .. ": the toasts drop below it", TournamentLayout.reserve(r, belowDoors) >= b.y + b.h - belowDoors)
		end
	end

	-- Docked: the banner stays out of the readout and "+" (left), the doors' row (right), and every other HUD element, with all the
	-- doors showing; and it is clear of the avatar and the aura tag, which stand in the middle of the screen (it ends in the top 30%).
	for _, dev in { { w = 750, h = 323 }, { w = 750, h = 381 }, { w = 844, h = 390 }, { w = 1375, h = 974 }, { w = 1032, h = 1375 }, { w = 1920, h = 1080 } } do
		local size = t.Vector2.new(dev.w, dev.h)
		local label = ("docked %dx%d"):format(dev.w, dev.h)
		local present = {}
		for _, id in Config.Doors.Order do
			present[id] = true
		end
		local doors = DoorLayout.slots(size, present).slots
		local readout = DoorLayout.readout(size)
		for _, note in { true, false } do
			local r = TournamentLayout.compute({ w = dev.w, h = dev.h }, 70, "card", true, note)
			local b = r.banner
			t.check(label .. ": docked", r.docked == true)
			t.check(label .. ": it clears the readout and the + by 8 px", b.x >= readout.right + TournamentLayout.DockGap)
			for id, slot in doors do
				local apart = b.x + b.w + TournamentLayout.DockGap <= slot.pos.X
					or slot.pos.X + slot.size.X <= b.x
					or b.y + b.h <= slot.pos.Y
					or slot.pos.Y + slot.size.Y <= b.y
				t.check(("%s: it does not touch the %s door"):format(label, id), apart)
			end
			if dev.h <= 500 then
				t.check(label .. ": it ends in the top 30% of a landscape phone (avatar and aura tag stay clear)", b.y + b.h <= dev.h * 0.3)
			end
			-- the toasts under the doors' row are only pushed down by what the banner covers below it
			local below = DoorLayout.below(size, present)
			t.equal(
				label .. ": reserve is what runs past the doors' row plus a margin",
				TournamentLayout.reserve(r, below),
				math.max(0, b.y + b.h + TournamentLayout.Margin - below)
			)
		end
	end
	do
		local present = { style = true, mog = true, help = true }
		local r = TournamentLayout.compute({ w = 750, h = 323 }, 70, "card", true, false)
		t.equal(
			"phone landscape: a 60 px card docked at the top leaves the toasts' slot alone",
			TournamentLayout.reserve(r, DoorLayout.below(t.Vector2.new(750, 323), present)),
			0
		)
		local pr = TournamentLayout.compute({ w = 401, h = 720 }, 156, "card", true, true)
		t.equal(
			"phone portrait: under the doors' row it reserves its height and a margin",
			TournamentLayout.reserve(pr, 156),
			pr.banner.h + TournamentLayout.Margin
		)
	end
	-- The strip is free of the other clusters on every size it docks at, and refuses a size without room.
	do
		local s = TournamentLayout.strip({ w = 750, h = 323 })
		-- three top doors since the Emotes door went (R-0070): the strip is one door (64 px) wider than the old 270
		t.check("phone landscape: the top strip is about 334 px", s ~= nil and s.w >= TournamentLayout.DockMinWidth and s.w <= 340)
		t.check("phone portrait: no strip (the doors wrap to two rows)", TournamentLayout.strip({ w = 401, h = 720 }) == nil)
		t.check("a 568 px phone landscape has no room, so the banner goes under the doors", TournamentLayout.strip({ w = 568, h = 280 }) == nil)
		t.equal("no strip: the banner's top is the doors' bottom", TournamentLayout.top({ w = 401, h = 720 }, 156), 156)
	end
end
