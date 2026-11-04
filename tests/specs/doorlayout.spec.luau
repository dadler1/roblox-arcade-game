-- The HUD doors' slots (docs/ui/hud-doors.md): Style, Emotes, Arena and Help top right; Gift and Goals bottom left and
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
			emotes = { 618, 674, 12, 76 },
			mog = { 554, 610, 12, 76 },
			help = { 490, 546, 12, 76 },
			gift = { 200, 272, 225, 311 },
			goals = { 200, 272, 131, 217 },
			spin = { 442, 550, 189, 311 },
		})
		t.equal("PL: toasts start under the top row with a gap", r.bottom, 84)
		t.check("PL: the top row clears the ticket readout and the + (x 12-182)", r.slots.help.pos.X >= Config.Doors.LeftBound)
	end

	-- Phone portrait 401x720: the top doors in two rows of two; the bottom doors 190 above the bottom, Gift and Goals at the
	-- left edge, Spin! at the right.
	do
		local r = DoorLayout.slots(V2.new(401, 720), all)
		expect("PP", r, {
			style = { 333, 389, 12, 76 },
			emotes = { 269, 325, 12, 76 },
			mog = { 333, 389, 84, 148 },
			help = { 269, 325, 84, 148 },
			gift = { 12, 84, 444, 530 },
			goals = { 12, 84, 350, 436 },
			spin = { 281, 389, 408, 530 },
		})
		t.equal("PP: toasts start under row 2", r.bottom, 156)
	end

	-- Tablet 1375x974: larger doors, top right edge 1363 and top 12; the bottom doors 16 above the bottom, 250 in.
	do
		local r = DoorLayout.slots(V2.new(1375, 974), all)
		expect("T", r, {
			style = { 1283, 1363, 12, 104 },
			emotes = { 1191, 1271, 12, 104 },
			mog = { 1099, 1179, 12, 104 },
			help = { 1007, 1087, 12, 104 },
			gift = { 250, 354, 834, 958 },
			goals = { 250, 354, 698, 822 },
			spin = { 975, 1125, 794, 958 },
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
		for _, id in { "emotes", "mog", "help" } do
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
	end

	-- The bottom doors keep out of the thumbstick (left) and jump (right) zones on a touch screen in landscape.
	for _, size in { V2.new(750, 323), V2.new(844, 390), V2.new(1375, 974), V2.new(1920, 1080) } do
		local r = DoorLayout.slots(size, all)
		local d = DoorLayout.spec(size)
		t.check(("%dx%d: Gift starts right of the thumbstick zone"):format(size.X, size.Y), r.slots.gift.pos.X >= d.inset)
		t.check(("%dx%d: Spin! ends left of the jump zone"):format(size.X, size.Y), r.slots.spin.pos.X + r.slots.spin.size.X <= size.X - d.inset)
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
		local present = { spin = true, style = true, emotes = true, mog = true, help = true }
		local r = DoorLayout.slots(V2.new(750, 323), present)
		t.check("hidden doors get no slot", r.slots.gift == nil and r.slots.goals == nil)
		t.equal(
			"the rest close up toward the corner (Arena follows Emotes)",
			r.slots.mog.pos.X + r.slots.mog.size.X,
			r.slots.emotes.pos.X - Config.Doors.Phone.gap
		)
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
end
