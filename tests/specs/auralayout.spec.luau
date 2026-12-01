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

	-- R-0069: the HUD has no resting pill. The +N pulse rests at chipPos, ChipGap under the earned-today bar.
	do
		local DoorLayout = t.load("src/shared/DoorLayout.luau")
		local V2 = t.Vector2
		t.check("AuraLayout has no restPill", AuraLayout.restPill == nil)
		t.check("ChipGap is at least 8", Config.Doors.ChipGap >= 8)
		for _, size in { V2.new(750, 323), V2.new(750, 381), V2.new(401, 720), V2.new(1375, 974) } do
			local readout = DoorLayout.readout(size)
			t.equal("the pulse rests ChipGap under the bar", readout.chipPos.Y, readout.poolBottom + Config.Doors.ChipGap)
			t.equal("the pulse is flush with the readout's left edge", readout.chipPos.X, readout.pos.X)
			t.check("the readout has no pillBottom", readout.pillBottom == nil)
		end
	end
end
