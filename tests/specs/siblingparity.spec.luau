-- Sibling parity on the HUD (reviewer rubric R1, R2; 2026-11-03). Daniel saw the aura chip far bigger than the ticket readout above it,
-- some doors with a word and some without, Spin!'s word sitting low because its count pushed it, and a thin check mark. The per-element
-- specs each passed. This one holds the elements to each other, from the same numbers the client uses (Config, DoorLayout):
--   chips      the ticket readout and the aura chip under it are the same size within 10%, line up, and the shop + is as tall as the readout
--   labels     every door has one word (none is icon-only), the words of doors that share a row share a baseline (Door.luau puts the word
--              at the bottom of the box, so the bottom edge is the baseline), and the art, the word row and the count badge fit so the
--              count cannot push the word
--   sizes      doors of one kind are exactly equal; a bigger kind is declared and at most 1.4x the one below (Spin!, the main action: 1.5x)
-- Icon weight is `iconweight.spec`; overlap and bounds are `doorlayout.spec`.

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local V2 = t.Vector2
	local K = Config.Doors
	local TOLERANCE = 0.10
	local DECLARED_RATIO = 1.4
	local PRIMARY_RATIO = 1.5 -- Spin! is the main action (Daniel, 2026-11-03 playtest): up to 1.5x a big door

	local function within(a: number, b: number, tolerance: number): boolean
		return math.abs(a - b) <= tolerance * math.max(a, b)
	end

	-- Chips -------------------------------------------------------------------------------------------------------------------
	local stub = Config.UIKit.Stubs.hud
	local chip = Config.Aura.Chip
	-- The aura chip's possible sizes: a fixed `Width`/`Height`, or the range between `MinWidth`/`MaxWidth` and the `Height` and
	-- `HeightLarge` it has on a tablet. A chip that takes the ticket readout's size (`Pos` only) is that size.
	local widths = if chip.Width then { chip.Width } elseif chip.MinWidth then { chip.MinWidth, chip.MaxWidth or chip.MinWidth } else { stub.w }
	local heights = { chip.Height or stub.h, chip.HeightLarge or chip.Height or stub.h }
	for _, w in widths do
		t.check(string.format("aura chip width %d is within 10%% of the ticket readout's %d", w, stub.w), within(w, stub.w, TOLERANCE))
	end
	for _, h in heights do
		t.check(string.format("aura chip height %d is within 10%% of the ticket readout's %d", h, stub.h), within(h, stub.h, TOLERANCE))
	end
	t.check("the ticket readout's position is in Config.Doors.TicketPosition", K.TicketPosition ~= nil)
	local ticket = K.TicketPosition or V2.new(12, 12)
	t.equal("the aura chip's left edge is the ticket readout's", chip.Pos.X, ticket.X)
	-- The earned-today bar (R-0048 P4) sits under the readout, one scale gap below it; the chip sits one scale gap under the bar.
	local gap = chip.Pos.Y - (ticket.Y + stub.h + Config.UIKit.PoolBar.gap + stub.h)
	t.check("one scale gap (4 to 12 px) between the earned-today bar and the chip, not a lump of empty space (" .. gap .. ")", gap >= 4 and gap <= 12)
	t.check("one scale gap (4 to 12 px) between the readout and the earned-today bar", Config.UIKit.PoolBar.gap >= 4 and Config.UIKit.PoolBar.gap <= 12)
	t.equal("the shop + is as tall as the ticket readout", K.PlusSize and K.PlusSize.Y, stub.h)

	-- Labels ------------------------------------------------------------------------------------------------------------------
	local kinds = { normal = "", big = "b", primary = "p" }
	local order = {}
	for _, id in K.Order do
		table.insert(order, id)
	end
	t.check("the HUD has doors", #order >= 5)
	local words = 0
	for _, id in order do
		local word = K.Words[id]
		t.check("door " .. id .. " has a word (no icon-only doors)", type(word) == "string" and #word > 0)
		if type(word) == "string" then
			t.check("door " .. id .. "'s word is one word (" .. word .. ")", string.find(word, "%s") == nil)
			words += 1
		end
	end
	t.equal("every door has exactly one word", words, #order)

	for _, device in { "Phone", "Tablet" } do
		local d = K[device]
		for kind, prefix in kinds do
			local box = DoorLayout.boxOf(({ normal = "style", big = "gift", primary = "spin" })[kind], d)
			local art = d[if prefix == "" then "art" else prefix .. "Art"]
			local wordH = d[if prefix == "" then "wordH" else prefix .. "WordH"]
			if art and wordH then
				local label = device .. " " .. kind .. " door"
				t.check(label .. ": the art (" .. art .. ") and the word row (" .. wordH .. ") fit the box (" .. box.Y .. ")", art + wordH <= box.Y)
				t.check(label .. ": the count badge (" .. d.badge .. ") fits on the art, so it cannot push the word", d.badge <= art)
				t.check(label .. ": the word is at least 16 px", d[if prefix == "" then "font" else prefix .. "Font"] >= 16)
			end
		end
		-- A bigger kind is declared (Config.Doors.Kind) and at most 1.4x the kind below it.
		local normal = DoorLayout.boxOf("style", d)
		local big = DoorLayout.boxOf("gift", d)
		local primary = DoorLayout.boxOf("spin", d)
		t.check(device .. ": big doors are at most 1.4x the top-row doors", big.X <= normal.X * DECLARED_RATIO and big.Y <= normal.Y * DECLARED_RATIO)
		t.check(device .. ": Spin! is at most 1.5x the big doors", primary.X <= big.X * PRIMARY_RATIO and primary.Y <= big.Y * PRIMARY_RATIO)
		t.check(device .. ": Spin! is not smaller than a big door", primary.X >= big.X and primary.Y >= big.Y)
	end
	for id, kind in K.Kind do
		t.check("door " .. id .. " is a declared kind (" .. tostring(kind) .. ")", kind == "big" or kind == "primary")
	end

	-- Geometry at the three device sizes ---------------------------------------------------------------------------------------
	local present = {}
	for _, id in order do
		present[id] = true
	end
	for _, case in
		{
			{ "phone landscape", V2.new(750, 323) },
			{ "phone portrait", V2.new(401, 720) },
			{ "tablet", V2.new(1375, 974) },
		}
	do
		local label, size = case[1], case[2]
		local d = DoorLayout.spec(size)
		local slots = DoorLayout.slots(size, present).slots
		-- Doors that share a row share a baseline: the word is the last line of a door's box, so the bottom edge is the baseline.
		local rows = {}
		for id, slot in slots do
			local key = tostring(slot.pos.Y)
			rows[key] = rows[key] or {}
			table.insert(rows[key], id)
		end
		local bottomBaselines = {}
		-- Gift and Spin! share the bottom edge; Goals is stacked in Gift's column, one gap above it (same left edge)
		for _, id in { "gift", "spin" } do
			if slots[id] then
				table.insert(bottomBaselines, slots[id].pos.Y + slots[id].size.Y)
			end
		end
		for i = 2, #bottomBaselines do
			t.equal(label .. ": Gift and Spin! words share one baseline", bottomBaselines[i], bottomBaselines[1])
		end
		if slots.goals and slots.gift then
			t.equal(label .. ": Goals is in Gift's column", slots.goals.pos.X, slots.gift.pos.X)
			t.equal(label .. ": Goals sits one gap above Gift", slots.gift.pos.Y - (slots.goals.pos.Y + slots.goals.size.Y), d.gap)
		end
		-- the top doors: one baseline per row, equal sizes, equal gaps
		local topRows = {}
		for _, id in K.Top do
			local slot = slots[id]
			if slot then
				local key = tostring(slot.pos.Y)
				topRows[key] = topRows[key] or {}
				table.insert(topRows[key], slot)
			end
		end
		for _, row in topRows do
			table.sort(row, function(a, b)
				return a.pos.X < b.pos.X
			end)
			for i, slot in row do
				t.equal(label .. ": top doors in a row share a baseline", slot.pos.Y + slot.size.Y, row[1].pos.Y + row[1].size.Y)
				t.equal(label .. ": top doors in a row are one size", slot.size, row[1].size)
				if i > 1 then
					t.equal(label .. ": gaps between top doors are equal", slot.pos.X - (row[i - 1].pos.X + row[i - 1].size.X), d.gap)
				end
			end
		end
		t.equal(
			label .. ": every door has a slot",
			(function()
				local n = 0
				for _ in slots do
					n += 1
				end
				return n
			end)(),
			#order
		)
	end
end
