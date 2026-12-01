-- The HUD doors' slots (docs/ui/hud-doors.md): Style, Arena and Help top right (no Emotes door since R-0070); Gift and Goals bottom left and
-- Spin! bottom right, just inside the thumbstick and jump zones (above them on a phone held upright), Goals stacked on Gift;
-- hidden doors close up and nothing leaves the screen.

return function(t)
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local V2 = t.Vector2

	local all = {}
	for _, id in Config.Doors.Order do
		all[id] = true
	end

	local function span(slot)
		return slot.pos.X, slot.pos.X + slot.size.X
	end

	local function expect(label, r, want)
		for id, w in want do
			local s = r.slots[id]
			t.equal(label .. " " .. id .. " left", s.pos.X, w[1])
			t.equal(label .. " " .. id .. " right", s.pos.X + s.size.X, w[2])
			t.equal(label .. " " .. id .. " top", s.pos.Y, w[3])
			t.equal(label .. " " .. id .. " bottom", s.pos.Y + s.size.Y, w[4])
		end
	end

	-- Phone landscape 750x323: the top row at right edge 738, top 12 (the readout's); the bottom doors on the line 311 (12 above the bottom),
	-- 200 in from each side.
	do
		local r = DoorLayout.slots(V2.new(750, 323), all)
		expect("PL", r, {
			style = { 682, 738, 12, 76 },
			mog = { 618, 674, 12, 76 },
			help = { 554, 610, 12, 76 },
			gift = { 200, 272, 225, 311 },
			goals = { 200, 272, 131, 217 },
			spin = { 528, 636, 189, 311 },
		})
		t.equal("PL: toasts start under the top row with a gap", r.bottom, 84)
		t.check("PL: the top row clears the ticket readout and the + (x 12-182)", r.slots.help.pos.X >= Config.Doors.LeftBound)
	end

	-- Phone portrait 401x720: the top doors in two rows (Arena and Help, then Style); the bottom doors 190 above the bottom, Gift and Goals at the
	-- left edge, Spin! at the right.
	do
		local r = DoorLayout.slots(V2.new(401, 720), all)
		expect("PP", r, {
			style = { 333, 389, 84, 148 },
			mog = { 333, 389, 12, 76 },
			help = { 269, 325, 12, 76 },
			gift = { 12, 84, 444, 530 },
			goals = { 12, 84, 350, 436 },
			spin = { 281, 389, 408, 530 },
		})
		t.equal("PP: toasts start under row 2", r.bottom, 156)
	end

	-- Tablet 1375x974: larger doors, top right edge 1363 and top 12; the bottom doors on the Jump button's bottom (90 up),
	-- Gift and Goals 245 in (the ticket cluster's right edge) and Spin! centred under Help (under Battle it meets Jump).
	do
		local r = DoorLayout.slots(V2.new(1375, 974), all)
		expect("T", r, {
			style = { 1283, 1363, 12, 104 },
			mog = { 1191, 1271, 12, 104 },
			help = { 1099, 1179, 12, 104 },
			gift = { 245, 349, 760, 884 },
			goals = { 245, 349, 624, 748 },
			spin = { 972, 1122, 720, 884 },
		})
		-- a mouse has no thumb zones: the bottom doors go to the corners
		local m = DoorLayout.slots(V2.new(1375, 974), all, false)
		t.equal("T mouse: Gift is in the bottom-left corner", m.slots.gift.pos.X, Config.Doors.Margin)
		t.equal("T mouse: Spin! is in the bottom-right corner", m.slots.spin.pos.X + m.slots.spin.size.X, 1375 - Config.Doors.Margin)
	end

	-- One baseline: Gift and Spin! share the bottom edge, so their words sit on one line; Goals stands on Gift (one gap above, the
	-- same column); the top doors share one top and height.
	for _, size in { V2.new(750, 323), V2.new(401, 720), V2.new(1375, 974), V2.new(667, 300) } do
		local r = DoorLayout.slots(size, all)
		local d = DoorLayout.spec(size)
		local label = ("%dx%d"):format(size.X, size.Y)
		t.equal(label .. ": Gift and Spin! sit on the shared bottom edge", r.slots.gift.pos.Y + r.slots.gift.size.Y, r.slots.spin.pos.Y + r.slots.spin.size.Y)
		t.equal(label .. ": Goals is in Gift's column", r.slots.goals.pos.X, r.slots.gift.pos.X)
		t.equal(label .. ": Goals stands one gap above Gift", r.slots.goals.pos.Y + r.slots.goals.size.Y + d.gap, r.slots.gift.pos.Y)
		for _, id in { "mog", "help" } do
			t.equal(("%s: %s is as tall as Style"):format(label, id), r.slots[id].size.Y, r.slots.style.size.Y)
		end
		t.check(label .. ": Spin! is the biggest door", r.slots.spin.size.X > r.slots.gift.size.X and r.slots.spin.size.Y > r.slots.gift.size.Y)
	end

	-- The top doors share the ticket readout's top edge.
	do
		local r = DoorLayout.slots(V2.new(750, 323), all)
		t.equal("the top doors start where the ticket readout does", r.slots.style.pos.Y, Config.Doors.TicketPosition.Y)
		t.equal(
			"the shop + sits PlusGap right of the readout",
			Config.Doors.PlusPosition.X,
			Config.Doors.TicketPosition.X + Config.UIKit.Stubs.hud.w + Config.Doors.PlusGap
		)
		t.equal("the shop + is as tall as the readout and level with it", Config.Doors.PlusSize.Y, Config.UIKit.Stubs.hud.h)
		t.check("the shop + ends left of the top doors", Config.Doors.PlusPosition.X + Config.Doors.PlusSize.X <= Config.Doors.LeftBound)
		t.equal("one gap in the ticket cluster: the + gap is the bar's gap", Config.Doors.PlusGap, Config.UIKit.PoolBar.gap)
	end

	-- The drawn + (R-0060): every bar is centred on the button, the white pair inside its outline pair.
	for _, size in { Config.Doors.PlusSize.X, Config.Doors.TabletPlusSize.X } do
		local bars = DoorLayout.plusBars(size)
		t.equal(("+ %d: two outline bars and two white bars"):format(size), #bars, 4)
		for i, bar in bars do
			t.equal(("+ %d: bar %d is centred across"):format(size, i), bar.x + bar.w / 2, size / 2)
			t.equal(("+ %d: bar %d is centred down"):format(size, i), bar.y + bar.h / 2, size / 2)
			t.check(("+ %d: bar %d stays inside the button"):format(size, i), bar.x >= 0 and bar.y >= 0)
			t.equal(("+ %d: bar %d draws over its outline"):format(size, i), bar.z, if bar.white then 3 else 2)
		end
		t.check(("+ %d: the outline is wider than the white bar"):format(size), bars[1].w > bars[3].w and bars[1].h > bars[3].h)
	end

	-- The top doors read Help, Battle, Style left to right, then top to bottom, on every screen (R-0060).
	for _, size in { V2.new(750, 323), V2.new(401, 720), V2.new(1375, 974), V2.new(360, 640), V2.new(568, 280) } do
		for _, present in { all, { help = true, mog = true, style = true, spin = true } } do
			local r = DoorLayout.slots(size, present)
			local seen = {}
			for _, id in Config.Doors.Top do
				if r.slots[id] then
					table.insert(seen, id)
				end
			end
			table.sort(seen, function(a, b)
				local p, q = r.slots[a].pos, r.slots[b].pos
				if p.Y ~= q.Y then
					return p.Y < q.Y
				end
				return p.X < q.X
			end)
			local want = {}
			for _, id in { "help", "mog", "style" } do
				if present[id] then
					table.insert(want, id)
				end
			end
			t.equal(("%dx%d: top doors read in one order"):format(size.X, size.Y), table.concat(seen, " "), table.concat(want, " "))
		end
	end

	-- Spin! keeps one rect whatever doors show, lines up with the other doors and stays clear of the engine's jump button
	-- (R-0060). On a touch screen in landscape or on a tablet it is centred under a top door; held upright it shares the
	-- right edge. 673x800 and 500x320 are not target devices: Spin! moved there when Gift appeared.
	do
		local lone = { spin = true, style = true, mog = true, help = true }
		local jump = Config.ArcadeHud.Jump
		local function jumpClear(size, spin)
			local big = math.min(size.X, size.Y) >= Config.ArcadeHud.Thumb.BigFrom
			local jumpLeft = size.X - (if big then jump.BigRight + jump.BigSize else jump.Right + jump.Size)
			local jumpTop = size.Y - (if big then jump.BigBottom + jump.BigSize else jump.Bottom + jump.Size)
			return jumpLeft - (spin.pos.X + spin.size.X) >= jump.Margin or jumpTop - (spin.pos.Y + spin.size.Y) >= jump.Margin
		end
		local function centre(slot)
			return slot.pos.X + slot.size.X / 2
		end
		-- Spin! sits on the fixed column grid of the top row (third or fourth column from the corner). Since the Emotes door went
		-- (R-0070) Help is the third door, and the fourth column holds no door: Spin! is one column left of Help there.
		local sizes = {
			{ V2.new(750, 323), "help" },
			{ V2.new(844, 390), "help" },
			{ V2.new(1375, 974), "column4" },
			{ V2.new(1920, 1080), "column4" },
			{ V2.new(1032, 1317), "column4" },
			{ V2.new(673, 800), "help" },
			{ V2.new(401, 720), false },
		}
		for _, case in sizes do
			local size, column = case[1], case[2]
			local label = ("%dx%d"):format(size.X, size.Y)
			local with, without = DoorLayout.slots(size, all).slots, DoorLayout.slots(size, lone).slots
			t.equal(label .. ": Spin! does not move when Gift and Goals hide", without.spin.pos, with.spin.pos)
			if column == "column4" then
				local step = with.help.size.X + DoorLayout.spec(size).gap
				t.equal(label .. ": Spin! is centred on the fourth column, one left of Help", centre(with.spin), centre(with.help) - step)
			elseif column then
				t.equal(label .. ": Spin! is centred under " .. column, centre(with.spin), centre(with[column]))
			else
				t.equal(label .. ": Spin! ends on the Style column's right edge", with.spin.pos.X + with.spin.size.X, with.style.pos.X + with.style.size.X)
			end
			t.check(label .. ": Spin! is clear of the jump button", jumpClear(size, with.spin))
		end
		-- every window width, with any set of the bottom doors: one place for Spin!
		local sets = { all, lone, { spin = true, gift = true }, { spin = true } }
		for _, height in { 320, 390, 720, 800, 1080 } do
			for width = 320, 1400 do
				local size = V2.new(width, height)
				local first = DoorLayout.slots(size, sets[1]).slots.spin.pos
				for i = 2, #sets do
					local pos = DoorLayout.slots(size, sets[i]).slots.spin.pos
					if pos ~= first then
						t.equal(("%dx%d, door set %d: Spin! keeps one place"):format(width, height, i), pos, first)
					end
				end
			end
		end
		t.equal(
			"500x320: Spin! does not move when Gift hides",
			DoorLayout.slots(V2.new(500, 320), lone).slots.spin.pos,
			DoorLayout.slots(V2.new(500, 320), all).slots.spin.pos
		)
		local r = DoorLayout.slots(V2.new(1375, 974), all).slots
		t.equal("T: Spin! sits on the Jump button's bottom line", r.spin.pos.Y + r.spin.size.Y, 974 - jump.BigBottom)
		for _, size in { V2.new(750, 323), V2.new(1375, 974) } do
			local slots = DoorLayout.slots(size, all).slots
			t.equal(("%dx%d: Gift starts on the ticket cluster's right edge"):format(size.X, size.Y), slots.gift.pos.X, DoorLayout.readout(size).right)
		end
	end

	-- The Spin! meter says what to earn, never "50/50" (R-0060).
	do
		local cost = 50
		t.equal("nothing earned", DoorLayout.spinTag(0, cost, 0).text, "Earn 50")
		t.equal("some earned", DoorLayout.spinTag(12, cost, 12).text, "Earn 38")
		local ready = DoorLayout.spinTag(50, cost, 50)
		t.check("earned the cost: ready", ready.ready and ready.text == "Ready!")
		t.check("more than the cost is still ready", DoorLayout.spinTag(520, cost, 520).ready)
		t.equal("bought tickets cover the wheel: no tag", DoorLayout.spinTag(10, cost, 60), nil)
		for _, d in { Config.Doors.Phone, Config.Doors.Tablet } do
			local y = DoorLayout.spinTagY(d)
			t.check("the tag sits above the word, inside the art", y >= 0 and y + d.tagH <= d.ph - d.pWordH and y + d.tagH <= d.pArt + 8)
			t.check("the tag's text is at least the smallest text size", d.tagText >= Config.UIKit.MinText and d.tagH >= d.tagText + 4)
			local widest = ("%s"):format(Config.Doors.SpinTag.Earn:format(Config.Wheels[1].cost))
			t.check("the widest tag fits the door", #widest * 0.55 * d.tagText + d.tagIcon + Config.Doors.SpinTag.Gap + 2 * Config.Doors.SpinTag.Pad <= d.pw)
		end
	end

	-- The left column keeps out of the thumbstick zone on a touch screen in landscape (Spin! against the jump button is below).
	for _, size in { V2.new(750, 323), V2.new(844, 390), V2.new(1375, 974), V2.new(1920, 1080) } do
		local r = DoorLayout.slots(size, all)
		local d = DoorLayout.spec(size)
		t.check(("%dx%d: Gift starts right of the thumbstick zone"):format(size.X, size.Y), r.slots.gift.pos.X >= d.inset)
	end
	-- ...and above the bottom 190 px on a phone held upright.
	for _, size in { V2.new(401, 720), V2.new(390, 780), V2.new(360, 640) } do
		local r = DoorLayout.slots(size, all)
		for _, id in { "gift", "goals", "spin" } do
			t.check(
				("%dx%d: %s is above the thumb zone"):format(size.X, size.Y, id),
				r.slots[id].pos.Y + r.slots[id].size.Y <= size.Y - Config.Hud.TouchBottomReserve
			)
		end
	end

	-- A hidden door (Goals before the first game, Gift before its first appearance) is skipped and the rest close up.
	do
		local present = { spin = true, style = true, mog = true, help = true }
		local r = DoorLayout.slots(V2.new(750, 323), present)
		t.check("hidden doors get no slot", r.slots.gift == nil and r.slots.goals == nil)
		t.equal(
			"the rest close up toward the corner (Arena follows Style)",
			r.slots.mog.pos.X + r.slots.mog.size.X,
			r.slots.style.pos.X - Config.Doors.Phone.gap
		)
		t.equal("an unknown door id (the retired Emotes) gets no slot", DoorLayout.slots(V2.new(750, 323), { emotes = true }).slots.emotes, nil)
		local goalsOnly = DoorLayout.slots(V2.new(750, 323), { goals = true })
		t.equal("Goals alone takes Gift's place", goalsOnly.slots.goals.pos.X, Config.Doors.Phone.inset)
	end

	-- Every door is at least a tap target and inside the screen, at every size.
	for _, size in
		{ V2.new(750, 323), V2.new(401, 720), V2.new(1375, 974), V2.new(667, 300), V2.new(640, 300), V2.new(568, 280), V2.new(360, 640), V2.new(320, 560) }
	do
		for _, touch in { true, false } do
			local r = DoorLayout.slots(size, all, touch)
			for id, s in r.slots do
				local l, rt = span(s)
				t.check(
					("%s at %dx%d is inside the screen"):format(id, size.X, size.Y),
					l >= 0 and rt <= size.X and s.pos.Y >= 0 and s.pos.Y + s.size.Y <= size.Y
				)
				t.check(("%s at %dx%d is a tap target"):format(id, size.X, size.Y), s.size.X >= Config.UIKit.MinTap and s.size.Y >= Config.UIKit.MinTap)
			end
			for id, s in r.slots do
				t.check(
					("%s at %dx%d stays right of the ticket readout and the +"):format(id, size.X, size.Y),
					s.pos.X >= Config.Doors.LeftBound or s.pos.Y >= Config.Doors.ReadoutBottom
				)
			end
			-- No two doors are closer than the door gap (so none overlap).
			for a, sa in r.slots do
				for b, sb in r.slots do
					if a < b then
						local apart = sa.pos.X + sa.size.X <= sb.pos.X
							or sb.pos.X + sb.size.X <= sa.pos.X
							or sa.pos.Y + sa.size.Y <= sb.pos.Y
							or sb.pos.Y + sb.size.Y <= sa.pos.Y
						t.check(("%s and %s don't overlap at %dx%d"):format(a, b, size.X, size.Y), apart)
					end
				end
			end
		end
	end
	-- The declared sizes (docs/ui/hud-doors.md, "Declared sizes"): the doc's table and Config agree, the tablet is at least
	-- Config.Doors.TabletOverPhone times the phone each way, and Spin! stays the main door on every class (T5, UI-05, UI-06).
	do
		local fs = require("@lune/fs")
		local doc = fs.readFile("docs/ui/hud-doors.md")
		local declared = doc:sub((doc:find("## Declared sizes", 1, true)))
		local P, T = Config.Doors.Phone, Config.Doors.Tablet
		local function declares(label, text)
			t.check(label .. " is declared in docs/ui/hud-doors.md", declared:find(text, 1, true) ~= nil)
		end
		declares("phone top row", ("%d x %d"):format(P.w, P.h))
		declares("tablet top row", ("%d x %d"):format(T.w, T.h))
		declares("phone Goals and Gift", ("%d x %d"):format(P.bw, P.bh))
		declares("tablet Goals and Gift", ("%d x %d"):format(T.bw, T.bh))
		declares("phone Spin!", ("%d x %d"):format(P.pw, P.ph))
		declares("tablet Spin!", ("%d x %d"):format(T.pw, T.ph))
		local hud, hudT = Config.UIKit.Stubs.hud, Config.UIKit.Stubs.hudTablet
		declares("phone readout", ("%d x %d"):format(hud.w, hud.h))
		declares("tablet readout", ("%d x %d"):format(hudT.w, hudT.h))
		declares("tablet +", ("%d x %d"):format(Config.Doors.TabletPlusSize.X, Config.Doors.TabletPlusSize.Y))

		local k = Config.Doors.TabletOverPhone
		for _, pair in
			{
				{ "top row", P.w, T.w, P.h, T.h },
				{ "Goals and Gift", P.bw, T.bw, P.bh, T.bh },
				{ "Spin!", P.pw, T.pw, P.ph, T.ph },
				{ "readout", hud.w, hudT.w, hud.h, hudT.h },
			}
		do
			t.check(("tablet %s is at least %.2f times the phone's wide (%d to %d)"):format(pair[1], k, pair[2], pair[3]), pair[3] >= pair[2] * k - 0.5)
			t.check(("tablet %s is at least %.2f times the phone's high (%d to %d)"):format(pair[1], k, pair[4], pair[5]), pair[5] >= pair[4] * k - 0.5)
		end
		t.check("tablet + is as tall as the tablet readout", Config.Doors.TabletPlusSize.Y == hudT.h)
		t.check(
			"tablet readout is the phone readout times TabletReadoutScale, rounded",
			hudT.w == math.floor(hud.w * Config.Doors.TabletReadoutScale + 0.5) and hudT.h == math.floor(hud.h * Config.Doors.TabletReadoutScale + 0.5)
		)
		for _, d in { { "phone", P }, { "tablet", T } } do
			t.check(
				d[1] .. ": Spin! is the main door (over Goals and Gift both ways)",
				d[2].pw >= d[2].bw * Config.Doors.SpinOverBig and d[2].ph >= d[2].bh * Config.Doors.SpinOverBig
			)
			t.check(d[1] .. ": Goals and Gift are bigger than the top row", d[2].bw > d[2].w and d[2].bh > d[2].h)
		end
		-- the layout hands the same sizes back on the four project devices
		for _, dev in { { 750, 323, "phone" }, { 401, 720, "phone" }, { 1375, 974, "tablet" }, { 1032, 1375, "tablet" } } do
			local size = V2.new(dev[1], dev[2])
			local want = if dev[3] == "tablet" then T else P
			local r = DoorLayout.slots(size, all)
			local label = ("%dx%d"):format(dev[1], dev[2])
			t.equal(label .. ": device class", DoorLayout.device(size), dev[3])
			t.equal(label .. ": top door wide", r.slots.style.size.X, want.w)
			t.equal(label .. ": Goals wide", r.slots.goals.size.X, want.bw)
			t.equal(label .. ": Spin! high", r.slots.spin.size.Y, want.ph)
			local readout = DoorLayout.readout(size)
			t.equal(label .. ": readout stub", readout.stub, if dev[3] == "tablet" then "hudTablet" else "hud")
			t.equal(label .. ": readout wide", readout.stubSize.X, if dev[3] == "tablet" then hudT.w else hud.w)
			t.equal(label .. ": + level with the readout, PlusGap right of it", readout.plusPos.X, readout.pos.X + readout.stubSize.X + Config.Doors.PlusGap)
			t.equal(label .. ": + as tall as the readout", readout.plusSize.Y, readout.stubSize.Y)
			t.equal(label .. ": earned-today bar as wide as the pill and the +", readout.poolSize.X, readout.plusPos.X + readout.plusSize.X - readout.pos.X)
			t.equal(label .. ": earned-today bar the readout's height", readout.poolSize.Y, readout.stubSize.Y)
			t.equal(
				label .. ": earned-today bar level with the readout, PoolBar.gap under it",
				readout.poolPos,
				readout.pos + V2.new(0, readout.stubSize.Y + Config.UIKit.PoolBar.gap)
			)
			t.equal(label .. ": aura +N slot ChipGap under the earned-today bar", readout.chipPos.Y, readout.poolBottom + Config.Doors.ChipGap)
			t.check(
				label .. ": the bar clears the + (it sits under the readout, the + beside it)",
				readout.poolPos.X + readout.poolSize.X <= readout.plusPos.X + readout.plusSize.X and readout.poolPos.Y >= readout.bottom + 1
			)
			for id, s in r.slots do
				t.check(label .. ": " .. id .. " clear of the readout and the +", s.pos.X >= readout.right + 4 or s.pos.Y >= readout.bottom)
			end
		end
		-- the phone numbers are exactly what they were
		local ph = DoorLayout.readout(V2.new(750, 323))
		t.equal("phone readout is 136 x 44", ph.stubSize, V2.new(136, 44))
		t.equal("phone + keeps its Config position and size", ph.plusPos.X + ph.plusSize.X, Config.Doors.PlusPosition.X + Config.Doors.PlusSize.X)
		t.equal("phone aura slot stays where Config.Aura.Chip says", ph.chipPos, Config.Aura.Chip.Pos)
	end
end
