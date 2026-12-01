-- Snack Tray Tilt (R-0073): the rules in Shared.Sim.TrayTilt (deterministic trays, fits, falls, clears, the tilt filter, the practice
-- helper, the frame codec), the screen's numbers and controls (TrayTiltLayout) and the registrations. The round through StationService
-- (payout, idle gate, practice) is in tests/scenarios/snacktray.scenario.

return function(t)
	t.tag("traytilt")
	local Config = t.load("src/shared/Config.luau")
	local Sim = t.load("src/shared/Sim/TrayTilt.luau")
	local Layout = t.load("src/shared/TrayTiltLayout.luau")
	local Registry = t.load("src/shared/GameRegistry.luau")
	local C = Config.SnackTray
	local SEEDS = 60

	-- The numbers ---------------------------------------------------------------------------------------------------------------
	t.equal("3 snacks a tray", C.Snacks, 3)
	t.equal("the pair shares 3 lives", C.Lives, 3)
	t.equal("two seats", Config.SeatsRequired.SnackTray, 2)
	t.equal("the name", Config.GameNames.SnackTray, "Snack Tray Tilt")
	t.equal("1 ticket a tray", Config.Payouts.SnackTray.perTray, 1)
	t.check("it is a co-op game that a lone player can practise", Registry.get("SnackTray").kind == "coop" and Config.CoopPractice.Games.SnackTray == true)
	t.check("a round is capped, so the ticket total is too", C.MaxTrays * Config.Payouts.SnackTray.perTray <= Config.Payouts.VersusDailyCap)

	-- A tray ---------------------------------------------------------------------------------------------------------------------
	local function dist(a, b)
		return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
	end
	t.test("a tray is the same for one seed and tray number, and differs between trays", function()
		local differs = 0
		for seed = 1, SEEDS do
			local a, b = Sim.new(seed, 3), Sim.new(seed, 3)
			t.deepEqual("seed " .. seed .. ": the same tray twice", Sim.pack(a), Sim.pack(b))
			t.deepEqual("holes too", a.holes, b.holes)
			if a.snacks[1].x ~= Sim.new(seed, 4).snacks[1].x then
				differs += 1
			end
		end
		t.check("the next tray is not the same one", differs >= SEEDS - 2)
	end)

	t.test("snacks and holes keep off the edge and apart, and no snack starts in or by its hole", function()
		for seed = 1, SEEDS do
			for tray = 0, 5 do
				local s = Sim.new(seed, tray)
				local points = {}
				for k = 1, C.Snacks do
					table.insert(points, s.snacks[k])
					table.insert(points, s.holes[k])
				end
				for i, p in points do
					t.check(
						("seed %d tray %d: a point is on the tray, inside the margin"):format(seed, tray),
						p.x >= C.Margin - 1e-9 and p.x <= C.Size - C.Margin + 1e-9 and p.y >= C.Margin - 1e-9 and p.y <= C.Size - C.Margin + 1e-9
					)
					for j = i + 1, #points do
						t.check(("seed %d tray %d: points %d and %d are apart"):format(seed, tray, i, j), dist(p, points[j]) >= C.MinSep - 1e-9)
					end
				end
				for k = 1, C.Snacks do
					t.check("a snack starts away from its hole", dist(s.snacks[k], s.holes[k]) >= C.MinTravel - 1e-9)
				end
			end
		end
	end)

	-- Determinism -----------------------------------------------------------------------------------------------------------------
	t.test("the same seed and the same tilts give the same state, step for step", function()
		for seed = 1, 20 do
			local a, b = Sim.new(seed), Sim.new(seed)
			local evA, evB = 0, 0
			for i = 1, 900 do
				local dx, dy = ((i // 40) % 3) - 1, ((i // 55) % 3) - 1
				Sim.setTilt(a, 1, dx)
				Sim.setTilt(a, 2, dy)
				Sim.setTilt(b, 1, dx)
				Sim.setTilt(b, 2, dy)
				evA += #Sim.step(a, C.Step)
				evB += #Sim.step(b, C.Step)
			end
			t.deepEqual("seed " .. seed .. ": the same state", Sim.pack(a), Sim.pack(b))
			t.equal("the same events", evA, evB)
			t.equal("the same lives", a.lives, b.lives)
		end
	end)

	-- Tilt ----------------------------------------------------------------------------------------------------------------------
	t.test("a tilt is -1, 0 or 1 for player 1 or 2, and nothing else", function()
		local s = Sim.new(1)
		t.check("1 for player 1", Sim.setTilt(s, 1, 1))
		t.check("the same again changes nothing", not Sim.setTilt(s, 1, 1))
		t.check("player 2 -1", Sim.setTilt(s, 2, -1))
		for _, bad in { 2, -2, 0.5, 1 / 0, 0 / 0, "1", true, {}, false } do
			t.check("refused: " .. tostring(bad), not Sim.setTilt(s, 1, bad))
		end
		t.check("player 3 does not exist", not Sim.setTilt(s, 3, 1))
		t.check("player 0 does not exist", not Sim.setTilt(s, 0, 1))
		t.deepEqual("the tilt held", { s.tilt[1], s.tilt[2] }, { 1, -1 })
	end)

	t.test("a tilt rolls a snack that way, and it stops by itself", function()
		local s = Sim.new(7)
		local x0 = s.snacks[1].x
		Sim.setTilt(s, 1, 1)
		for _ = 1, 10 do
			Sim.move(s, C.Step)
		end
		t.check("the snack rolled right", s.snacks[1].x > x0)
		Sim.setTilt(s, 1, 0)
		for _ = 1, 300 do
			Sim.move(s, C.Step)
		end
		t.check("drag stopped it", math.abs(s.snacks[1].vx) < 0.05)
	end)

	-- Fit, fall, clear --------------------------------------------------------------------------------------------------------------
	local function still(s, k, x, y)
		local snack = s.snacks[k]
		snack.x, snack.y, snack.vx, snack.vy = x, y, 0, 0
	end

	t.test("a slow snack over its hole drops in; a fast one rolls on", function()
		local s = Sim.new(3)
		still(s, 1, s.holes[1].x + 0.2, s.holes[1].y)
		local events = Sim.step(s, C.Step)
		t.deepEqual("a fit event", events[1], { "fit", 1 })
		t.check("the snack sits in the hole", s.snacks[1].fit and s.snacks[1].x == s.holes[1].x)
		local f = Sim.new(3)
		f.snacks[1].x, f.snacks[1].y = f.holes[1].x - 0.3, f.holes[1].y
		f.snacks[1].vx, f.snacks[1].vy = C.FitSpeed * 1.6, 0
		t.equal("too fast: no fit", #Sim.step(f, C.Step), 0)
		t.check("and it is not fitted", not f.snacks[1].fit)
	end)

	t.test("a snack that rolls off an edge costs one life and starts again; the third ends the round", function()
		local s = Sim.new(5)
		local sx, sy = s.snacks[1].sx, s.snacks[1].sy
		s.snacks[1].x, s.snacks[1].vx = C.Size + C.EdgeFall + 0.1, 0
		local events = Sim.step(s, C.Step)
		t.deepEqual("fell", events[1], { "fell", 1 })
		t.equal("2 lives", s.lives, C.Lives - 1)
		t.check("it is back at its start", s.snacks[1].x == sx and s.snacks[1].y == sy and s.snacks[1].vx == 0)
		t.check("the round goes on", not s.over)
		for _ = 1, 2 do
			s.snacks[2].y = -C.EdgeFall - 0.1
			events = Sim.step(s, C.Step)
		end
		t.check("0 lives is over", s.over and s.lives == 0)
		t.deepEqual("the last event is over", events[#events], { "over" })
		t.equal("an over round steps no more", #Sim.step(s, C.Step), 0)
	end)

	t.test("all three snacks in serves a tray and builds the next one", function()
		local s = Sim.new(11)
		local first = s.tray
		for k = 1, C.Snacks do
			still(s, k, s.holes[k].x, s.holes[k].y)
		end
		local events = Sim.step(s, C.Step)
		local last = events[#events]
		t.deepEqual("a cleared event", last, { "cleared", 1 })
		t.equal("1 tray served", s.trays, 1)
		t.equal("the next tray", s.tray, first + 1)
		for _, snack in s.snacks do
			t.check("fresh snacks are not fitted", not snack.fit)
		end
		t.equal("the lives are kept", s.lives, C.Lives)
		local again = Sim.new(11, 1)
		t.deepEqual("the next tray is the one the client builds from the seed", s.holes, again.holes)
	end)

	-- The practice helper -------------------------------------------------------------------------------------------------------------
	t.test("the helper rolls the first open snack towards its hole on its axis and brakes before it arrives", function()
		local s = Sim.new(2)
		s.snacks[1].x, s.holes[1].x, s.snacks[1].vx = 2, 6, 0
		t.equal("far to the right and still: push right", Sim.helper(s, 1), 1)
		s.snacks[1].vx = C.Bot.Cruise + 1
		t.equal("rolling too fast: brake", Sim.helper(s, 1), -1)
		s.snacks[1].x = 6
		s.snacks[1].vx = 0
		t.equal("there: no push", Sim.helper(s, 1), 0)
		s.snacks[1].fit = true
		s.snacks[2].x, s.holes[2].x, s.snacks[2].vx = 5, 1, 0
		t.equal("a fitted snack is skipped: the next one, to the left", Sim.helper(s, 1), -1)
	end)

	t.test("a helper on one axis and a patient hand on the other can serve a tray", function()
		local served = 0
		for seed = 1, 20 do
			local s = Sim.new(seed)
			-- the second axis: the helper; the first axis: a hand that does what the helper does on x
			for i = 1, 30 * 40 do
				if i % 9 == 0 then
					Sim.setTilt(s, 2, Sim.helper(s, 2))
					Sim.setTilt(s, 1, Sim.helper(s, 1))
				end
				Sim.step(s, C.Step)
				if s.trays >= 1 then
					served += 1
					break
				end
				if s.over then
					break
				end
			end
		end
		t.check("a tray is not out of reach (served in at least 12 of 20 seeds)", served >= 12)
	end)

	-- The frame codec ---------------------------------------------------------------------------------------------------------------------
	t.test("a frame carries the snacks and the tilts, and a bad frame changes nothing", function()
		local a, b = Sim.new(9), Sim.new(9)
		Sim.setTilt(a, 1, 1)
		Sim.setTilt(a, 2, -1)
		for _ = 1, 20 do
			Sim.step(a, C.Step)
		end
		local packed = Sim.pack(a)
		t.check("applied", Sim.unpack(b, packed))
		t.deepEqual("the same snacks", Sim.pack(b), packed)
		local before = Sim.pack(b)
		t.check("a short frame is refused", not Sim.unpack(b, { 1, 2, 3 }))
		t.check("a NaN is refused", not Sim.unpack(b, { 0 / 0, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1, 0 }))
		t.check("a string is refused", not Sim.unpack(b, "frame"))
		t.deepEqual("nothing moved", Sim.pack(b), before)
	end)

	-- The screen's numbers --------------------------------------------------------------------------------------------------------------
	local FIELDS = { { "phone landscape", 454, 272 }, { "phone portrait", 385, 385 }, { "tablet", 720, 720 } }
	t.test("the tray fits the field on three devices, on whole art pixels, and is centred", function()
		for _, f in FIELDS do
			local L = Layout.compute(f[2], f[3], 3)
			t.check(f[1] .. ": a whole number of art pixels a cell", L.cell % 3 == 0)
			t.equal(f[1] .. ": the tray is 8 cells", L.size, L.cell * C.Size)
			t.check(f[1] .. ": inside the field", L.x >= 0 and L.y >= 0 and L.x + L.size <= f[2] and L.y + L.size <= f[3])
			t.check(f[1] .. ": centred across within 1 px", math.abs(L.x - (f[2] - L.size - L.x)) <= 1)
			t.check(f[1] .. ": centred down within 1 px", math.abs(L.y - (f[3] - L.size - L.y)) <= 1)
		end
		t.equal("phone landscape tray", Layout.compute(454, 272, 3).size, 240)
	end)

	t.test("seat 2 sees the tray turned half a round, and seat 1 as it is", function()
		for _, p in { { 1, 1 }, { 2.5, 6 }, { 7.9, 0.1 } } do
			local x1, y1 = Layout.toScreen(1, p[1], p[2])
			t.deepEqual("seat 1 is unchanged", { x1, y1 }, { p[1], p[2] })
			local x2, y2 = Layout.toScreen(2, p[1], p[2])
			t.deepEqual("seat 2 is mirrored in both", { x2, y2 }, { C.Size - p[1], C.Size - p[2] })
			local bx, by = Layout.toScreen(2, x2, y2)
			t.check("turned twice is the same point", math.abs(bx - p[1]) < 1e-9 and math.abs(by - p[2]) < 1e-9)
		end
	end)

	t.test("each pad means a direction on the player's own screen", function()
		t.equal("seat 1 left pad", Layout.padDir(1, "L"), -1)
		t.equal("seat 1 right pad", Layout.padDir(1, "R"), 1)
		-- player 2: UP on the screen is the way snacks slide towards the top; their screen is turned, so that is +y in the sim
		t.equal("seat 2 UP pad", Layout.padDir(2, "L"), 1)
		t.equal("seat 2 DOWN pad", Layout.padDir(2, "R"), -1)
		-- a snack that the UP pad moves does move up the turned screen
		local s = Sim.new(4)
		Sim.setTilt(s, 2, Layout.padDir(2, "L"))
		local _, y0 = Layout.toScreen(2, s.snacks[1].x, s.snacks[1].y)
		for _ = 1, 10 do
			Sim.move(s, C.Step)
		end
		local _, y1 = Layout.toScreen(2, s.snacks[1].x, s.snacks[1].y)
		t.check("UP moves the snack up seat 2's screen", y1 < y0)
		t.equal("A", Layout.keyDir(1, "A"), -1)
		t.equal("D", Layout.keyDir(1, "D"), 1)
		t.equal("W", Layout.keyDir(2, "W"), 1)
		t.equal("S", Layout.keyDir(2, "S"), -1)
		t.equal("player 1 has no W", Layout.keyDir(1, "W"), nil)
		t.equal("player 2 has no A", Layout.keyDir(2, "A"), nil)
		t.deepEqual("a role word", { Layout.role(1).word, Layout.role(2).word }, { "SIDES", "ENDS" })
		t.deepEqual("each sees only their own axis", { Layout.role(1).axis, Layout.role(2).axis }, { 1, 2 })
	end)

	t.test("the result never names a partner who failed", function()
		local Copy = t.load("src/shared/GameCopy.luau")
		t.equal("one tray", Copy.traysServed(1), "You served 1 tray together!")
		t.equal("three trays", Copy.traysServed(3), "You served 3 trays together!")
		t.equal("none", Copy.traysServed(0), "Nice try together!")
	end)
end
