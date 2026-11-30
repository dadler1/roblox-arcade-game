-- The pure side of the aura display (card aura-battles P3, AC19 to AC21): the plate shapes and stack heights, the greedy
-- declutter (a plate never covers another player's name tag or a nearer plate, the own plate is always tried first), the chip
-- width and the "+N" pulse rule (a whole aura only, a minute apart, never while the slot is busy).

return function(t)
	t.layer("L1")
	t.tag("aura", "ui")
	local AuraLayout = t.load("src/shared/AuraLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local T = Config.Aura.Tag

	-- Shapes and stack heights ----------------------------------------------------------------------------------------------
	do
		local full, plain, compact = AuraLayout.shape("full"), AuraLayout.shape("plain"), AuraLayout.shape("compact")
		t.equal("the title plate is 72 px high", full.h, 72)
		t.equal("the plain plate is 40 px high", plain.h, 40)
		t.check("shapes narrow down", full.w > plain.w and plain.w > compact.w)
		t.equal("a player's stack is the plate, a 4 px gap and the name tag's height", AuraLayout.stackHeight(full), 72 + 4 + T.Spacer)
		t.equal("an NPC's stack is the plate and a 4 px foot", AuraLayout.stackHeight(plain, true), 40 + 4)
		t.equal("the plate bottom clears the name tag by the gap", AuraLayout.plateBottom(300), 300 - T.Spacer - T.Gap)
		t.equal("an NPC plate bottom clears its NameTag by the foot", AuraLayout.plateBottom(300, true), 300 - T.Foot)

		local names = function(list)
			local out = {}
			for _, s in list do
				table.insert(out, s.name)
			end
			return table.concat(out, ",")
		end
		t.equal("near with a title: full, plain, compact", names(AuraLayout.shapesFor(10, true, false, 381)), "full,plain,compact")
		t.equal("near without a title: plain, compact", names(AuraLayout.shapesFor(10, false, false, 381)), "plain,compact")
		t.equal("past the title range: plain, compact", names(AuraLayout.shapesFor(30, true, false, 381)), "plain,compact")
		t.equal("far: only compact", names(AuraLayout.shapesFor(60, true, false, 381)), "compact")
		t.equal("your own plate on a short screen drops the title row", names(AuraLayout.shapesFor(12, true, true, 381)), "plain,compact")
		t.equal("your own plate on a tall screen keeps it", names(AuraLayout.shapesFor(12, true, true, 778)), "full,plain,compact")
		t.equal("an NPC or a stand-in never has a title row", names(AuraLayout.shapesFor(10, true, false, 381, true)), "plain,compact")
	end

	-- The word AURA after the score is the smallest text size or more (LB2, studio run 2: 13 px) and the row still fits the plain plate:
	-- the sparkle, a 4 px gap, a score of up to 5 digits (0.55 em a digit, a wide estimate), a 4 px gap and the word (4 capitals at 0.6 em)
	-- stay inside the plate's 136 px, and the word is no taller than the row. The compact plate hides the word.
	do
		local W = T.Word
		t.check("the word AURA is 16 px or more", W.Text >= Config.UIKit.MinText)
		local plain = AuraLayout.shape("plain")
		local row = T.Icon + 4 + 5 * 0.55 * T.NumberText + 4 + 4 * 0.6 * W.Text
		t.check(("the plain plate holds the sparkle, five digits and the word (%d of %d px)"):format(row, plain.w), row <= plain.w)
		t.check("the word fits the score row's height", W.Text + 4 <= T.NumberRow)
	end

	-- Which number a tag shows (AC26) -------------------------------------------------------------------------------------------
	do
		t.equal("a model's AuraValue wins over the player's attribute", AuraLayout.valueFor(120, 999, true), 120)
		t.equal("a stand-in's frozen value shows even with no player", AuraLayout.valueFor(50, nil, false), 50)
		t.equal("a player's character reads the live attribute", AuraLayout.valueFor(nil, 321.7, true), 321)
		t.equal("a hidden player (nil attribute) shows nothing", AuraLayout.valueFor(nil, nil, true), nil)
		t.equal("a model that is not a player never reads a player attribute", AuraLayout.valueFor(nil, 400, false), nil)
		t.equal("a bad value shows nothing", AuraLayout.valueFor("12", "9", true), nil)
		t.equal("NaN shows nothing", AuraLayout.valueFor(0 / 0, 0 / 0, true), nil)
		t.equal("never negative", AuraLayout.valueFor(-5, nil, false), 0)
	end

	-- The declutter (AC19) -----------------------------------------------------------------------------------------------------
	do
		local function candidate(id, x, bottomY, shapes, own)
			return { id = id, own = own, x = x, bottomY = bottomY, shapes = shapes }
		end
		local all = function(distance)
			return AuraLayout.shapesFor(distance, true, false, 381)
		end

		-- two players side by side, far enough apart for full plates
		local rectsOf = function(placed, rects)
			local list = {}
			for id in placed do
				table.insert(list, rects[id])
			end
			return list
		end
		local obstaclesFor = function(list)
			local out = {}
			for _, c in list do
				-- the default name tag sits under the plate: its anchor is the plate bottom plus gap plus spacer
				table.insert(out, { id = c.id, rect = AuraLayout.nameRect(c.x, c.bottomY + T.Gap + T.Spacer, 8) })
			end
			return out
		end
		local list = { candidate("a", 200, 150, all(10)), candidate("b", 500, 150, all(12)) }
		local placed, rects = AuraLayout.place(list, obstaclesFor(list), T.TopMargin)
		t.equal("both plates fit far apart", (placed.a ~= nil) and (placed.b ~= nil), true)
		t.equal("they take the full shape", placed.a, "full")

		-- close neighbours: a full plate would cover the neighbour's name tag, so it narrows or hides
		local close = { candidate("a", 200, 150, all(10)), candidate("b", 290, 150, all(12)) }
		local p2, r2 = AuraLayout.place(close, obstaclesFor(close), T.TopMargin)
		local intersections = 0
		for _, c in close do
			if p2[c.id] then
				for _, o in obstaclesFor(close) do
					if o.id ~= c.id and AuraLayout.intersects(r2[c.id], o.rect) then
						intersections += 1
					end
				end
			end
		end
		t.equal("no plate covers another player's name tag", intersections, 0)
		local ra = rectsOf(p2, r2)
		local plateOverlap = 0
		for i = 1, #ra do
			for j = i + 1, #ra do
				if AuraLayout.intersects(ra[i], ra[j]) then
					plateOverlap += 1
				end
			end
		end
		t.equal("no plate covers a nearer plate", plateOverlap, 0)

		-- the top margin: a plate that would sit under 8 px from the top is refused, then a smaller one is tried
		local high = { candidate("a", 300, T.TopMargin + 45, all(10)) }
		local p3, r3 = AuraLayout.place(high, {}, T.TopMargin)
		t.check("a tall shape that would cross the top margin gives way to a shorter one", p3.a ~= "full" and r3.a ~= nil and r3.a.y0 >= T.TopMargin)
		local none = { candidate("a", 300, T.TopMargin + 30, all(10)) }
		local p4 = AuraLayout.place(none, {}, T.TopMargin)
		t.equal("a plate that cannot fit under the margin at all is hidden", p4.a, nil)

		-- the own plate is placed first and exempt from other players' name tags
		local blocker = { id = "b", rect = AuraLayout.nameRect(300, 150 + T.Gap + T.Spacer, 12) }
		local mine = { candidate("me", 300, 150, AuraLayout.shapesFor(12, false, true, 381), true) }
		local p5 = AuraLayout.place(mine, { blocker }, T.TopMargin)
		t.check("your own plate is exempt from other name tags", p5.me ~= nil)

		-- the pool limit
		local many = {}
		for i = 1, 12 do
			table.insert(many, candidate("p" .. i, 100 * i, 200, AuraLayout.shapesFor(60, false, false, 381)))
		end
		local p6 = AuraLayout.place(many, {}, T.TopMargin, T.Pool)
		local count = 0
		for _ in p6 do
			count += 1
		end
		t.equal("at most the pool size is placed", count, T.Pool)

		-- 7 players side by side at one depth on 750 px (centres 104 apart): all 7 show, as compact plates if they have to
		local row = {}
		for i = 1, 7 do
			table.insert(row, candidate("p" .. i, 52 + (i - 1) * 104, 200, AuraLayout.shapesFor(30, true, false, 381)))
		end
		local p7, r7 = AuraLayout.place(row, obstaclesFor(row), T.TopMargin)
		local shown = 0
		for _ in p7 do
			shown += 1
		end
		t.equal("all 7 plates show in a side-by-side crowd", shown, 7)
		local bad = 0
		for _, c in row do
			if p7[c.id] then
				for _, o in obstaclesFor(row) do
					if o.id ~= c.id and AuraLayout.intersects(r7[c.id], o.rect) then
						bad += 1
					end
				end
			end
		end
		t.equal("and none of them covers a name tag", bad, 0)
	end

	-- The slot under the ticket readout (there is no chip: the plate over the head shows the aura) ----------------------------------
	do
		local C = Config.Aura.Chip
		local stub = Config.UIKit.Stubs.hud
		t.equal("the +N slot's left edge is the readout's", C.Pos.X, Config.Doors.TicketPosition.X)
		-- the earned-today bar (R-0048 P4) sits between the readout and the slot: readout, 8, bar, 8, slot
		t.equal(
			"the +N slot sits one 8 px gap under the earned-today bar under the readout",
			C.Pos.Y,
			Config.Doors.TicketPosition.Y + stub.h + Config.UIKit.PoolBar.gap + stub.h + 8
		)
		t.check("the +N slot starts left of the doors", C.Pos.X + 120 <= Config.Doors.LeftBound)
	end

	-- The +N pulse (AC21) --------------------------------------------------------------------------------------------------------
	do
		local P = Config.Aura.Pulse
		local state = AuraLayout.pulseNew()
		AuraLayout.pulseAdd(state, 0)
		t.equal("no aura added: nothing to show", AuraLayout.pulseDue(state, 1000, false), nil)
		AuraLayout.pulseAdd(state, 3)
		t.equal("a whole aura added shows the sum", AuraLayout.pulseDue(state, 1000, false), 3)
		AuraLayout.pulseAdd(state, 1)
		t.equal("the next one waits a minute", AuraLayout.pulseDue(state, 1000 + P.MinSeconds - 1, false), nil)
		AuraLayout.pulseAdd(state, 2)
		t.equal("and then shows what piled up", AuraLayout.pulseDue(state, 1000 + P.MinSeconds, false), 3)
		AuraLayout.pulseAdd(state, 5)
		t.equal("a busy slot holds it back", AuraLayout.pulseDue(state, 5000, true), nil)
		t.equal("and it shows when the slot frees", AuraLayout.pulseDue(state, 5001, false), 5)

		-- ten minutes of 30 s ticks (one aura each): at most ten pulses
		local s = AuraLayout.pulseNew()
		local pulses = 0
		for tickNo = 1, 20 do
			AuraLayout.pulseAdd(s, 1)
			if AuraLayout.pulseDue(s, tickNo * 30, false) then
				pulses += 1
			end
		end
		t.check("a ten-minute run pulses at most ten times", pulses <= 10)
		t.check("and at least once", pulses >= 1)
		t.equal(
			"a negative amount adds nothing",
			(function()
				local n = AuraLayout.pulseNew()
				AuraLayout.pulseAdd(n, -4)
				return n.pending
			end)(),
			0
		)
	end

	-- Title colours ----------------------------------------------------------------------------------------------------------
	do
		t.equal("rungs 1 and 2 are Lime", AuraLayout.titleTier(2), 3)
		t.equal("rungs 3 to 5 are Purple", AuraLayout.titleTier(5), 4)
		t.equal("rung 6 and up are Magenta", AuraLayout.titleTier(6), 5)
		t.equal("the top rung is Magenta", AuraLayout.titleTier(10), 5)
	end

	-- The resting aura pill (R-0067 AC7, docs/ui/pet-aura.md "Numbers that must hold") on the three safe areas and the 750x381 phone.
	do
		local DoorLayout = t.load("src/shared/DoorLayout.luau")
		local AuraRules = t.load("src/shared/AuraRules.luau")
		local V2 = t.Vector2
		local all = {}
		for _, id in Config.Doors.Order do
			all[id] = true
		end
		local function gapBetween(a, b) -- the larger of the x and y gaps between two rects (negative when they overlap)
			return math.max(b.x0 - a.x1, a.x0 - b.x1, b.y0 - a.y1, a.y0 - b.y1)
		end
		local function rect(pos, size)
			return { x0 = pos.X, y0 = pos.Y, x1 = pos.X + size.X, y1 = pos.Y + size.Y }
		end
		t.check("ChipGap is at least 8", Config.Doors.ChipGap >= 8)
		for _, case in
			{
				{ "phone landscape", V2.new(750, 323) },
				{ "phone 750x381", V2.new(750, 381) },
				{ "phone portrait", V2.new(401, 720) },
				{ "tablet", V2.new(1375, 974) },
			}
		do
			local label, size = case[1], case[2]
			local pill = AuraLayout.restPill(size)
			local readout = DoorLayout.readout(size)
			t.equal(label .. ": the pill is the readout's stub size", pill.size, readout.stubSize)
			t.equal(label .. ": its top-left is chipPos", pill.pos, readout.chipPos)
			t.equal(label .. ": its left edge is the readout's", pill.pos.X, readout.pos.X)
			t.equal(label .. ": its bottom is pillBottom", pill.pos.Y + pill.size.Y, readout.pillBottom)
			local r = rect(pill.pos, pill.size)
			t.check(label .. ": 8 px from the ticket readout", gapBetween(r, rect(readout.pos, readout.stubSize)) >= 8)
			t.check(label .. ": 8 px from the +", gapBetween(r, rect(readout.plusPos, readout.plusSize)) >= 8)
			t.check(label .. ": 8 px from the earned-today bar", gapBetween(r, rect(readout.poolPos, readout.poolSize)) >= 8)
			for _, touch in { true, false } do
				for id, slot in DoorLayout.slots(size, all, touch).slots do
					t.check(("%s: 8 px from the %s door (touch %s)"):format(label, id, tostring(touch)), gapBetween(r, rect(slot.pos, slot.size)) >= 8)
				end
			end
			t.check(label .. ": inside the screen", r.x1 <= size.X and r.y1 <= size.Y)
			-- The flame and the longest number (Config.Aura.Format gives at most 4 characters, "999K") fit with 8 px of edge room on each
			-- side, using a generous 0.7 x text size per character.
			local longest = 0
			for _, n in { 9, 999, 9999, 99999, 999999, 9999999, 99999999 } do
				longest = math.max(longest, #AuraRules.format(n))
			end
			t.check(label .. ": a number is at most 6 characters", longest <= 6)
			local group = pill.flame + pill.gap + longest * pill.text * 0.7
			t.check(label .. ": the flame and number fit with 8 px each side", group + 16 <= pill.size.X)
			t.check(label .. ": the flame fits the height with 8 px room", pill.flame + 16 <= pill.size.Y)
			t.check(label .. ": the number is at least 16 px", pill.text >= 16)
		end
		local phone, tablet = AuraLayout.restPill(V2.new(750, 323)), AuraLayout.restPill(V2.new(1375, 974))
		t.equal("the phone pill is 136 x 44", phone.size, V2.new(136, 44))
		t.equal("the tablet pill is 170 x 55", tablet.size, V2.new(170, 55))
		t.equal("the phone number is 20 px", phone.text, 20)
		-- The pill is beside the bottom-left column, never over it, at 750x381 (the 44 px pill fits: no 28 px fallback is needed).
		local column = DoorLayout.leftColumn(V2.new(750, 381), all, true)
		t.check("the 44 px pill ends left of the Gift and Goals column", phone.pos.X + phone.size.X + 8 <= column.x0)
	end
end
