-- The HUD doors' slots (docs/ui/hud-doors.md): the top-right row on a phone in landscape,
-- two rows on a phone held upright, a larger row on a tablet; hidden doors close up toward
-- the corner and nothing leaves the screen.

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

	-- Phone landscape 750x323: one row, right edge 738, top 8.
	do
		local r = DoorLayout.slots(V2.new(750, 323), all)
		local want = {
			spin = { 670, 738, 8, 86 },
			style = { 606, 662, 8, 72 },
			emotes = { 542, 598, 8, 72 },
			gift = { 478, 534, 8, 72 },
			goals = { 414, 470, 8, 72 },
			mog = { 350, 406, 8, 72 },
			help = { 286, 342, 8, 72 },
		}
		for id, w in want do
			local s = r.slots[id]
			t.equal("PL " .. id .. " left", s.pos.X, w[1])
			t.equal("PL " .. id .. " right", s.pos.X + s.size.X, w[2])
			t.equal("PL " .. id .. " top", s.pos.Y, w[3])
			t.equal("PL " .. id .. " bottom", s.pos.Y + s.size.Y, w[4])
		end
		t.equal("PL: toasts start under Spin! with a gap", r.bottom, 94)
		t.check("PL: the row clears the ticket readout and the + (x 12-232)", r.slots.help.pos.X >= 240)
	end

	-- Phone portrait 401x720: row 1 Spin! and Style, row 2 the other five.
	do
		local r = DoorLayout.slots(V2.new(401, 720), all)
		local want = {
			spin = { 321, 389, 8, 86 },
			style = { 257, 313, 8, 72 },
			emotes = { 333, 389, 94, 158 },
			gift = { 269, 325, 94, 158 },
			goals = { 205, 261, 94, 158 },
			mog = { 141, 197, 94, 158 },
			help = { 77, 133, 94, 158 },
		}
		for id, w in want do
			local s = r.slots[id]
			t.equal("PP " .. id .. " left", s.pos.X, w[1])
			t.equal("PP " .. id .. " right", s.pos.X + s.size.X, w[2])
			t.equal("PP " .. id .. " top", s.pos.Y, w[3])
			t.equal("PP " .. id .. " bottom", s.pos.Y + s.size.Y, w[4])
		end
		t.equal("PP: toasts start under row 2", r.bottom, 166)
	end

	-- Tablet 1375x974: one row of larger doors, right edge 1363, top 12.
	do
		local r = DoorLayout.slots(V2.new(1375, 974), all)
		local want = {
			spin = { 1267, 1363, 12, 124 },
			style = { 1175, 1255, 12, 104 },
			emotes = { 1083, 1163, 12, 104 },
			gift = { 991, 1071, 12, 104 },
			goals = { 899, 979, 12, 104 },
			mog = { 807, 887, 12, 104 },
			help = { 715, 795, 12, 104 },
		}
		for id, w in want do
			local s = r.slots[id]
			t.equal("T " .. id .. " left", s.pos.X, w[1])
			t.equal("T " .. id .. " right", s.pos.X + s.size.X, w[2])
			t.equal("T " .. id .. " top", s.pos.Y, w[3])
			t.equal("T " .. id .. " bottom", s.pos.Y + s.size.Y, w[4])
		end
	end

	-- A hidden door (Goals before the first game, Gift before its first appearance) is skipped.
	do
		local present = { spin = true, style = true, emotes = true, mog = true, help = true }
		local r = DoorLayout.slots(V2.new(750, 323), present)
		t.check("hidden doors get no slot", r.slots.gift == nil and r.slots.goals == nil)
		t.equal(
			"the rest close up toward the corner (Mog follows Emotes)",
			r.slots.mog.pos.X + r.slots.mog.size.X,
			r.slots.emotes.pos.X - Config.Doors.Phone.gap
		)
	end

	-- Every door is at least a tap target and inside the screen, at every size.
	for _, size in
		{ V2.new(750, 323), V2.new(401, 720), V2.new(1375, 974), V2.new(667, 300), V2.new(640, 300), V2.new(568, 280), V2.new(360, 640), V2.new(320, 560) }
	do
		local r = DoorLayout.slots(size, all)
		for id, s in r.slots do
			local l, rt = span(s)
			t.check(("%s at %dx%d is inside the screen"):format(id, size.X, size.Y), l >= 0 and rt <= size.X and s.pos.Y >= 0 and s.pos.Y + s.size.Y <= size.Y)
			t.check(("%s at %dx%d is a tap target"):format(id, size.X, size.Y), s.size.X >= Config.UIKit.MinTap and s.size.Y >= Config.UIKit.MinTap)
		end
		for id, s in r.slots do
			t.check(
				("%s at %dx%d stays right of the ticket readout and the +"):format(id, size.X, size.Y),
				s.pos.X >= Config.Doors.LeftBound or s.pos.Y >= Config.Doors.ReadoutBottom
			)
		end
		-- No two doors overlap.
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
