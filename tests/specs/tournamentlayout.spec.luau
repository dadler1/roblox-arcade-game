-- The tournament sign-up banner (shared/TournamentLayout, client/Tournament): compact, at the top under the doors, an X that
-- dismisses it, a Join of at least 44 px, nothing overlapping or off-screen, on the three project sizes.

return function(t)
	local TournamentLayout = t.load("src/shared/TournamentLayout.luau")
	local CloseLayout = t.load("src/shared/CloseLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local tap = Config.UIKit.MinTap

	-- The Hud's safe area: phone landscape 750x323, phone portrait 401x720, tablet 1375x974. `top` is Doors.below() (70 at least).
	local DEVICES = {
		{ name = "phone landscape", w = 750, h = 323, top = 70 },
		{ name = "phone portrait", w = 401, h = 720, top = 70 },
		{ name = "tablet", w = 1375, h = 974, top = 70 },
		{ name = "phone landscape, doors row taller", w = 750, h = 323, top = 96 },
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
						t.equal(label .. ": it sits right under the doors", b.y, dev.top)
						t.check(label .. ": it stays in the top 60% of the screen (thumb zones free)", b.y + b.h <= dev.h * 0.6)
						t.check(label .. ": it is compact (at most 90 px tall)", b.h <= 90)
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

	-- A narrow screen keeps the banner right of the menu column.
	do
		local r = TournamentLayout.compute({ w = 401, h = 720 }, 70, "card", true, true)
		t.check("narrow: the banner clears the menu column", r.banner.x >= TournamentLayout.MenuColumn)
		t.equal("narrow: it ends 8 px from the right edge", r.banner.x + r.banner.w, 401 - TournamentLayout.Margin)
	end
	-- A wide screen centres it and caps its width.
	do
		local r = TournamentLayout.compute({ w = 1375, h = 974 }, 70, "card", true, false)
		t.equal("wide: capped", r.banner.w, TournamentLayout.MaxWidth)
		t.equal("wide: centred", r.banner.x + r.banner.w / 2, 1375 / 2)
	end
end
