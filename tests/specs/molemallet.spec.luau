-- Mole Mallet (R-0073): the rules in Shared.Sim.MoleMallet (determinism, one riser up per hole, the score ceiling, a cat ends the combo and
-- costs nothing, a second tap on a riser is a miss), the server module's input filter and replay (a forged list cannot score more than the
-- Sim allows), the layout numbers on the three devices, the words and the payout numbers. The replay and payout through StationService
-- are in tests/scenarios/molemallet.scenario.

local fs = require("@lune/fs")

return function(t)
	t.tag("molemallet")
	local Config = t.load("src/shared/Config.luau")
	local Sim = t.load("src/shared/Sim/MoleMallet.luau")
	local Game = t.load("src/server/Games/MoleMallet.luau")
	local Layout = t.load("src/shared/MoleMalletLayout.luau")
	local C = Config.MoleMallet
	local SEEDS = 60

	-- The numbers ---------------------------------------------------------------------------------------------------------------
	t.equal("a round is 45 seconds", C.RoundSeconds, 45)
	t.equal("nine holes", C.Holes, 9)
	t.equal("a seat", Config.SeatsRequired.MoleMallet, 1)
	t.equal("the name", Config.GameNames.MoleMallet, "Mole Mallet")
	t.check(
		"the payout rows are the pack's: 1 ticket per 5 boops, 50 boops count, a share of 20 of the pool of 90",
		Config.Payouts.MoleMallet.boopsPerTicket == 5
			and Config.Payouts.MoleMallet.maxBoops == 50
			and Config.Payouts.ArcadePool.Share.MoleMallet == 20
			and Config.Payouts.ArcadePool.Daily == 90
	)
	t.check("a gold mole is 3 boops and a mole 1", C.GoldenPoints == 3 and C.MolePoints == 1)
	t.check("Mole Mallet stays out of the first steps", table.find(Config.FirstSteps.Games, "MoleMallet") == nil)

	-- The schedule ------------------------------------------------------------------------------------------------------------
	local function sorted(list)
		for i = 2, #list do
			if list[i].t < list[i - 1].t then
				return false
			end
		end
		return true
	end
	do
		local a, b = Sim.schedule(424242), Sim.schedule(424242)
		t.check("the schedule is deterministic", #a == #b and a[10].hole == b[10].hole and a[10].kind == b[10].kind and a[10].t == b[10].t)
		t.check("another seed gives another schedule", Sim.schedule(1)[5].t ~= Sim.schedule(2)[5].t or Sim.schedule(1)[5].hole ~= Sim.schedule(2)[5].hole)
		local bad, kinds, minCount, maxCount = {}, { mole = 0, gold = 0, cat = 0 }, math.huge, 0
		local tooHigh, tooLow = 0, 0
		for seed = 1, SEEDS do
			local list = Sim.schedule(seed)
			minCount, maxCount = math.min(minCount, #list), math.max(maxCount, #list)
			if not sorted(list) then
				table.insert(bad, seed)
			end
			-- at most one riser up in a hole at any time, and a rest between two
			local lastEnd = {}
			for _, r in list do
				kinds[r.kind] += 1
				if r.hole < 1 or r.hole > C.Holes or r.hole % 1 ~= 0 or r.t < C.FirstAt or r.t + r.up > C.RoundSeconds + C.StartUp then
					table.insert(bad, seed)
				end
				if lastEnd[r.hole] and r.t < lastEnd[r.hole] + C.RestSeconds - 1e-9 then
					table.insert(bad, seed)
				end
				lastEnd[r.hole] = r.t + r.up
			end
			local best = Sim.maxScore(seed)
			if best > Config.Payouts.MoleMallet.maxBoops + 40 then
				tooHigh += 1
			end
			if best < 45 then
				tooLow += 1
			end
		end
		t.equal("every schedule is in order, in range and has one riser up in a hole at a time", #bad, 0)
		t.check(("a round has 45 to 90 risers (got %d to %d)"):format(minCount, maxCount), minCount >= 45 and maxCount <= 90)
		t.check("moles, gold moles and cats all appear", kinds.mole > 0 and kinds.gold > 0 and kinds.cat > 0)
		t.check("cats are rarer than moles", kinds.cat < kinds.mole)
		t.equal("the most a round can give is at most 40 over the 50 boops that count (a perfect round is rare)", tooHigh, 0)
		t.equal("and never under 45, so a good round can reach the cap", tooLow, 0)
		-- the pace rises: the last quarter has more risers than the first
		local list = Sim.schedule(7)
		local early, late = 0, 0
		for _, r in list do
			if r.t < C.RoundSeconds / 4 then
				early += 1
			elseif r.t >= C.RoundSeconds * 3 / 4 then
				late += 1
			end
		end
		t.check("moles come faster as the round goes on", late > early)
	end

	-- Taps ---------------------------------------------------------------------------------------------------------------------
	do
		local seed = 11
		local list = Sim.schedule(seed)
		local firstMole, firstCat
		for i, r in list do
			if r.kind == "mole" and not firstMole then
				firstMole = i
			end
			if r.kind == "cat" and not firstCat then
				firstCat = i
			end
		end
		local m = list[firstMole]
		local s = Sim.new(seed)
		local e = Sim.tap(s, m.t + 0.01, m.hole)
		t.check("a tap on a mole that is up boops it", e.kind == "boop" and e.points == 1 and s.score == 1 and e.combo == 1)
		e = Sim.tap(s, m.t + 0.05, m.hole)
		t.check("a second tap on the same mole is a miss and costs nothing", e.kind == "miss" and s.score == 1 and s.combo == 1)
		e = Sim.tap(s, m.t + m.up + 0.5, m.hole)
		t.check("a tap on an empty hole is a miss and keeps the combo", e.kind == "miss" and s.combo == 1)
		t.equal("every tap is counted", s.taps, 3)

		local c = list[firstCat]
		s = Sim.new(seed)
		s.combo = 4
		s.score = 4
		e = Sim.tap(s, c.t + 0.01, c.hole)
		t.check("a cat ends the combo and takes no points", e.kind == "cat" and s.combo == 0 and s.score == 4 and s.cats == 1)
		t.equal(
			"a cat tapped twice counts once",
			select(
				1,
				(function()
					Sim.tap(s, c.t + 0.02, c.hole)
					return s.cats
				end)()
			),
			1
		)

		-- a gold mole is 3 boops, and the combo steps up every ComboEvery boops
		local gold
		for _, r in list do
			if r.kind == "gold" then
				gold = r
				break
			end
		end
		s = Sim.new(seed)
		e = Sim.tap(s, gold.t + 0.01, gold.hole)
		t.check("a gold mole is 3 boops", e.kind == "gold" and e.points == 3 and s.score == 3 and s.golds == 1)
		t.check(
			"the combo steps up on every third boop",
			(function()
				local count, ups = 0, 0
				local run = Sim.new(seed)
				for _, r in list do
					if r.kind ~= "cat" then
						local ev = Sim.tap(run, r.t + 0.01, r.hole)
						if ev.comboUp then
							ups += 1
						end
						count += 1
						if count == 7 then
							break
						end
					end
				end
				return ups == 2 and run.combo == 7
			end)()
		)

		-- a tap before the riser appears, or after it has gone, misses
		s = Sim.new(seed)
		t.equal("a tap just before a riser appears is a miss", Sim.tap(s, m.t - 0.01, m.hole).kind, "miss")
	end

	-- The replay is the client's count: a perfect player, a player who taps everything, a sleeper ----------------------------------
	do
		local mismatches, over = {}, 0
		for seed = 1, SEEDS do
			local list = Sim.schedule(seed)
			-- a perfect player taps every riser 0.2 s after it appears (never a cat)
			local taps, client = {}, Sim.new(seed)
			for _, r in list do
				if r.kind ~= "cat" then
					local at = r.t + math.min(0.2, r.up / 2)
					table.insert(taps, { at, r.hole })
				end
			end
			table.sort(taps, function(a, b)
				return a[1] < b[1]
			end)
			local clean = {}
			local lastT = -1
			for _, tap in taps do
				if tap[1] >= lastT + C.MinTapGap then
					table.insert(clean, tap)
					lastT = tap[1]
				end
			end
			for _, tap in clean do
				Sim.tap(client, tap[1], tap[2])
			end
			local replayed = Sim.replay(clean, C.RoundSeconds, seed)
			if replayed.score ~= client.score or replayed.moles ~= client.moles or replayed.golds ~= client.golds then
				table.insert(mismatches, seed)
			end
			if replayed.score > Sim.maxScore(seed) then
				over += 1
			end
		end
		t.equal("the replay counts what the client counted on every seed", #mismatches, 0)
		t.equal("nothing scores over the schedule's maximum", over, 0)
		t.equal("no taps score nothing", Sim.replay({}, C.RoundSeconds, 5).score, 0)
		-- replaying only part of the round counts only that part
		local list = Sim.schedule(9)
		local taps = {}
		for _, r in list do
			if r.kind == "mole" then
				table.insert(taps, { r.t + 0.1, r.hole })
			end
		end
		table.sort(taps, function(a, b)
			return a[1] < b[1]
		end)
		local full, part = Sim.replay(taps, C.RoundSeconds, 9), Sim.replay(taps, 10, 9)
		t.check("leaving at 10 s counts only the first 10 s", part.score < full.score and part.score > 0)
	end

	-- The server module ----------------------------------------------------------------------------------------------------------
	local seed = 31
	local function session(playedSeconds: number)
		local result
		local g = Game.new({
			seed = seed,
			send = function() end,
			finish = function(r)
				result = r
			end,
		})
		g.startAt = t.clock.now - playedSeconds
		return g, function()
			return result
		end
	end
	do
		local list = Sim.schedule(seed)
		local taps = {}
		for _, r in list do
			if r.kind == "mole" then
				table.insert(taps, { r.t + 0.15, r.hole })
			end
		end
		table.sort(taps, function(a, b)
			return a[1] < b[1]
		end)
		local g, get = session(C.RoundSeconds + 1)
		for i = 1, #taps, C.MaxBatch do
			g:addTaps(table.move(taps, i, math.min(i + C.MaxBatch - 1, #taps), 1, {}))
		end
		g:finish()
		local client = Sim.replay(taps, C.RoundSeconds, seed)
		t.equal("the server score matches the client's", get().score, client.score)
		t.check("the result says it is not idle", get().idle == false and get().score > 0)

		-- tapping every hole every 0.07 s all round cannot beat the schedule
		local spam = {}
		local time = 0.8
		while time < C.RoundSeconds do
			for hole = 1, C.Holes do
				table.insert(spam, { time, hole })
				time += C.MinTapGap
			end
		end
		g, get = session(C.RoundSeconds + 1)
		for i = 1, #spam, C.MaxBatch do
			g:addTaps(table.move(spam, i, math.min(i + C.MaxBatch - 1, #spam), 1, {}))
		end
		g:finish()
		t.check("a spam of taps cannot score over the schedule's maximum", get().score <= Sim.maxScore(seed))
		t.check("a spam is cut at the tap cap", #g.taps <= C.MaxTaps)

		-- leaving early counts only the time played
		g, get = session(10)
		g:addTaps({ { 0.5, 1 } })
		for _, tap in taps do
			if tap[1] > 8 then
				break
			end
			g:addTaps({ tap })
		end
		g:finish()
		t.check("an early leave scores no more than the taps in time", get().score <= Sim.replay(taps, 10.5, seed).score)
	end

	-- Forged taps: the server keeps only taps it can trust (rising time, a hole 1 to 9, not in the future, at the cap's pace).
	do
		local nan, inf = 0 / 0, math.huge
		local g = session(20)
		g:addTaps({ { nan, 1 }, { 1, nan }, { inf, 1 }, { -inf, 1 }, { 1e300, 1 }, { 1, inf } })
		t.equal("NaN, infinite and huge values are dropped", #g.taps, 0)
		g = session(20)
		g:addTaps({ { 1, 0 }, { 2, 10 }, { 3, 1.5 }, { 4, -1 }, { 5, 100 } })
		t.equal("a hole outside 1 to 9, or not whole, is dropped", #g.taps, 0)
		g = session(20)
		g:addTaps({ "x", 7, true, {}, { 1 }, { "1", 2 }, { 1, "2" }, { 1, nil }, { t = 1, hole = 2 } })
		t.equal("entries that are not two numbers are dropped", #g.taps, 0)
		for _, bad in { "text", 5, true, nan } do
			g = session(20)
			g:addTaps(bad)
			t.equal("a message that is not a list adds nothing", #g.taps, 0)
		end
		g = session(5)
		g:addTaps({ { 5 + C.TimeSlack + 0.5, 1 }, { 30, 2 }, { -1, 3 } })
		t.equal("a tap stamped in the future or before the round is dropped", #g.taps, 0)
		g = session(30)
		g:addTaps({ { 2, 1 }, { 1.5, 2 }, { 2 + C.MinTapGap / 2, 3 }, { 2 + C.MinTapGap + 0.001, 4 } })
		t.equal("a tap out of order or closer than the tap gap is dropped", #g.taps, 2)
		g = session(40)
		g:addTaps({ { 46, 1 } })
		t.equal("a tap after the round is dropped", #g.taps, 0)
		-- a huge list is read no further than MaxBatch entries
		g = session(40)
		local many = {}
		for i = 1, C.MaxBatch * 5 do
			many[i] = { i * 0.08, (i % 9) + 1 }
		end
		g:addTaps(many)
		t.check("a batch is read at most MaxBatch entries", #g.taps <= C.MaxBatch)
		-- a score sent by the client is never read
		g, _ = session(20)
		g:accept({ score = 999, boops = 999, combo = 50 })
		t.equal("a score in a message adds nothing", #g.taps, 0)
		local g2, get2 = session(20)
		g2:input(1, { score = 999, done = true })
		t.equal("a forged score finishes the run with no taps and an idle result", get2().idle, true)
		t.equal("and a score of 0", get2().score, 0)
	end

	-- The layout ---------------------------------------------------------------------------------------------------------------
	do
		local ArcadeLayout = t.load("src/shared/ArcadeLayout.luau")
		local Hud = Config.ArcadeHud
		for _, dev in { { "750x381", 750, 323 }, { "401x778", 401, 720 }, { "1375x1032", 1375, 974 } } do
			local arcade = ArcadeLayout.compute("MoleMallet", { w = dev[2], h = dev[3] })
			local f = arcade.field
			local L = Layout.compute(f.w, f.h)
			local label = dev[1] .. ": "
			t.check(label .. "a hole is at least 72 px", L.cell >= 72)
			t.check(label .. "the gap between holes is at least 8 px and a whole art pixel", L.gap >= 8 and L.gap % 3 == 0)
			t.equal(label .. "the grid is three cells and two gaps", L.size, L.cell * 3 + L.gap * 2)
			t.check(label .. "the grid is centred across the field within 1 px", math.abs((L.x + L.size / 2) - f.w / 2) <= 1)
			local room = f.h - L.band
			t.check(label .. "the grid is centred in the room under the time bar within 1 px", math.abs((L.y + L.size / 2) - (L.band + room / 2)) <= 1)
			t.check(label .. "the grid is inside the field with its margin", L.x >= L.margin and L.y >= L.band and L.y + L.size <= f.h and L.x + L.size <= f.w)
			t.check(
				label .. "the time bar and the pips fit in the band and do not touch",
				L.bar.x + L.bar.w + L.margin <= L.pips.x and L.pips.x + L.pips.w <= f.w
			)
			t.check(label .. "the pips are the five of a ticket", L.pips.count == Config.Payouts.MoleMallet.boopsPerTicket)
			-- every hole stands inside the field and no two overlap
			local rects = {}
			for h = 1, C.Holes do
				local x, y = Layout.holeAt(L, h)
				t.check(label .. "hole " .. h .. " is inside the field", x >= 0 and y >= L.band and x + L.cell <= f.w and y + L.cell <= f.h)
				for _, o in rects do
					t.check(label .. "hole " .. h .. " overlaps no other", x >= o[1] + L.cell or o[1] >= x + L.cell or y >= o[2] + L.cell or o[2] >= y + L.cell)
				end
				table.insert(rects, { x, y })
			end
			-- the grid is clear of the engine's jump button (keep-out) in screen terms
			local jump = ArcadeLayout.jumpKeepOut({ w = dev[2], h = dev[3] })
			if jump then
				local gx, gy = arcade.field.x + L.x, arcade.field.y + L.y
				local clear = gx + L.size <= jump.x or jump.x + jump.w <= gx or gy + L.size <= jump.y or jump.y + jump.h <= gy
				t.check(label .. "the grid is out of the jump keep-out", clear)
			end
			-- the sprites: a riser is drawn inside its cell
			t.check(label .. "a mole (14 art pixels wide) fits its cell", 14 * L.ap <= L.cell and 22 * L.ap <= L.cell)
		end
		t.equal("the keys follow the grid", table.concat(Layout.KeyNames), "QWEASDZXC")
		t.equal("no segment is lit when time is up", Layout.segmentsLit(0, 45, 15), 0)
		t.equal("all segments are lit at the start", Layout.segmentsLit(45, 45, 15), 15)
		t.equal("a segment is 3 seconds", Layout.segmentsLit(42.5, 45, 15), 15)
		t.equal("a quarter left lights four segments", Layout.segmentsLit(11.25, 45, 15), 4)
		t.equal("no boops, no pips", Layout.pipsLit(0), 0)
		t.equal("three boops, three pips", Layout.pipsLit(3), 3)
		t.equal("five boops fill the pips", Layout.pipsLit(5), 5)
		t.equal("the sixth boop starts them again", Layout.pipsLit(6), 1)
		t.check("the Config sizes the screen is built on are the shell's (text 24, jump 70)", Hud.TextSize == 24 and Hud.Jump.Size == 70)
	end

	-- The words ------------------------------------------------------------------------------------------------------------------
	do
		local GameCopy = t.load("src/shared/GameCopy.luau")
		t.equal("the result card", GameCopy.boops(27), "You booped 27 moles!")
		t.equal("the intro captions", table.concat(GameCopy.pictos("MoleMallet", "touch"), "|"), "Boop|Gold|Shh")
		t.equal("the cells of the upright screen", table.concat(GameCopy.arcade.cells.MoleMallet, "|"), "BOOP|GOLD|SHH")
		for key, text in GameCopy.moleMallet do
			t.check(key .. " has no loss framing", not text:lower():find("lose") and not text:lower():find("lost") and not text:lower():find("miss"))
		end
	end

	-- The payout through the results card is checked in the scenario; the source rules of the client here ---------------------------
	do
		local client = fs.readFile("src/client/Games/MoleMallet.luau")
		t.check("the client sends taps and never a score", client:find("{ taps = pending }", 1, true) ~= nil and client:find("score =", 1, true) == nil)
		t.check("the client plays the round with the shared Sim", client:find("require(Shared.Sim.MoleMallet)", 1, true) ~= nil)
		t.check("the client drops a tap closer than the server's tap gap", client:find("C.MinTapGap", 1, true) ~= nil)
		t.check("a cat never plays the break buzzer", client:find("ComboBreak", 1, true) == nil and client:find('"Denied"', 1, true) == nil)
	end
end
