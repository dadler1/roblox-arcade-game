--!nonstrict
-- Timing Clash rules (R-0043 P1, docs/cards/aura-timing-clash.md AC1, AC3, AC4, AC10, AC13): the triangle-wave meter, the
-- score (points off centre), stop validation (early, late, duplicate, wrong round, bad types, forged extras), latency
-- compensation, round resolve (closer stop wins, exact tie replayed, at most 5 rounds, washes), best of 3 and the speed per
-- round, forfeit, Perfect (a flourish only), the clone cap, and that no cosmetic or perk can change a result.

return function(t)
	t.tag("aura", "clash")
	local ClashRules = t.load("src/shared/ClashRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.AuraClash

	local A, B = 101, 202
	local H1, H2, H3 = C.HalfPeriods[1], C.HalfPeriods[2], C.HalfPeriods[3]

	-- Opens a round whose sweep starts at server time 1000; returns the round number and that start.
	local S = 1000
	local function open(match)
		local round = match:openRound(S)
		return round
	end

	-- A stop that the rules judge `elapsed` seconds after the sweep start (the receive time makes up the compensation).
	local function stopAt(match, id, elapsed, comp)
		comp = comp or 0
		return match:stop(id, match.round, S + elapsed + comp, comp)
	end

	-- Plays one round with each player's stop (an elapsed time, or nil to miss) and resolves it.
	local function play(match, elapsedA, elapsedB)
		open(match)
		if elapsedA then
			stopAt(match, A, elapsedA)
		end
		if elapsedB then
			stopAt(match, B, elapsedB)
		end
		return match:resolve()
	end

	-- A stop at the first centre crossing, `pts` points off to the right (each point is H / 50 seconds at the sweep's speed).
	local function pointsOff(h, pts)
		return h / 2 + pts * h / 100 / 2
	end

	t.test("Config: the numbers the spec names", function()
		t.equal("RoundsToWin", C.RoundsToWin, 2)
		t.equal("MaxRounds", C.MaxRounds, 5)
		t.deepEqual("HalfPeriods", C.HalfPeriods, { 1.0, 0.85, 0.75 })
		t.equal("GetReadySeconds", C.GetReadySeconds, 0.8)
		t.equal("StopWindowSeconds", C.StopWindowSeconds, 3.0)
		t.equal("EarlyCloseSeconds is the cutscene's", C.EarlyCloseSeconds, Config.MogCutscene.EarlyCloseSeconds)
		t.equal("MissedOff", C.MissedOff, 100)
		t.equal("PerfectWindow", C.PerfectWindow, 3)
		t.equal("CentreBand", C.CentreBand, 15)
		t.equal("MaxCompensationSeconds", C.MaxCompensationSeconds, 0.12)
		t.equal("StopGapSeconds", C.StopGapSeconds, 0.1)
		t.equal("SetBonus", C.SetBonus, 0.25)
		t.equal("FlagPerfectRate", C.FlagPerfectRate, 0.8)
		t.equal("FlagRounds", C.FlagRounds, 30)
		t.deepEqual("CrossingWeights", C.CrossingWeights, { 0.7, 0.3 })
		t.deepEqual("Perk.RarityRank", C.Perk.RarityRank, { Common = 0, Rare = 1, Epic = 2, Legendary = 3 })
		t.equal("Perk.PerkCap", C.Perk.PerkCap, 0.05)
		t.deepEqual("Rookie", C.Levels.Rookie, { sd = 0.085, bias = 0.015, miss = 0.04 })
		t.deepEqual("Regular", C.Levels.Regular, { sd = 0.055, bias = 0, miss = 0.02 })
		t.deepEqual("Sharp", C.Levels.Sharp, { sd = 0.038, bias = 0, miss = 0.01 })
		t.deepEqual("Ace", C.Levels.Ace, { sd = 0.026, bias = 0, miss = 0.005 })
		t.deepEqual("TournamentFill", C.TournamentFill, { [1] = { "Regular", "Regular", "Sharp" }, [2] = { "Regular", "Sharp" }, [3] = { "Sharp" } })
		for _, seats in C.TournamentFill do
			for _, level in seats do
				t.check("an Ace never fills a bracket seat", level ~= "Ace" and C.Levels[level] ~= nil)
			end
		end
	end)

	t.test("Config: the perk stays off", function()
		t.equal("PerksLive false until the signed policy section", C.Perk.PerksLive, false)
		t.equal("the perk never scores", C.Perk.ScoresOutcome, false)
		t.equal("the perk is compared on the raw score", C.Perk.DisplayCompare, "raw")
		t.equal("no switch can take the set bonus off the battle cap", C.SetBonusCountsOnBattleCap, nil)
	end)

	t.test("meter: a triangle wave from the left end, constant speed", function()
		for _, h in C.HalfPeriods do
			t.near("starts at the left end", ClashRules.position(0, h), -1, 1e-12)
			t.near("centre at H/2", ClashRules.position(h / 2, h), 0, 1e-12)
			t.near("right end at H", ClashRules.position(h, h), 1, 1e-12)
			t.near("centre again at 1.5 H", ClashRules.position(1.5 * h, h), 0, 1e-12)
			t.near("left end at 2 H", ClashRules.position(2 * h, h), -1, 1e-12)
			t.near("centre at 2.5 H", ClashRules.position(2.5 * h, h), 0, 1e-12)
			t.near("quarter of a pass is a quarter of the bar", ClashRules.position(h / 4, h), -0.5, 1e-12)
			t.near("on the way back", ClashRules.position(1.25 * h, h), 0.5, 1e-12)
			-- constant speed: equal steps move equal distances (before and after a turn)
			local step = h / 40
			for i = 0, 38 do
				local d = math.abs(ClashRules.position((i + 1) * step, h) - ClashRules.position(i * step, h))
				t.near("speed is 2/H half-bars a second", d, 2 * step / h, 1e-9)
			end
		end
		t.near("a pass ends at +1 and the wave turns", ClashRules.position(H1 + 0.1 * H1, H1), 0.8, 1e-12)
		t.near("before the sweep it rests at the left end", ClashRules.position(-0.4, H1), -1, 1e-12)
		t.equal("a NaN time rests at the left end", ClashRules.position(0 / 0, H1), -1)
		t.equal("an infinite time rests at the left end", ClashRules.position(math.huge, H1), -1)
		t.equal("a zero half-period rests at the left end", ClashRules.position(0.3, 0), -1)
		t.near("crossings: first at H/2", ClashRules.crossingAt(H2, 1), H2 / 2, 1e-12)
		t.near("crossings: then one every H", ClashRules.crossingAt(H2, 2), 1.5 * H2, 1e-12)
		t.near("the second crossing is a centre crossing", ClashRules.position(ClashRules.crossingAt(H3, 2), H3), 0, 1e-12)
		t.near("the third too", ClashRules.position(ClashRules.crossingAt(H3, 3), H3), 0, 1e-9)
	end)

	t.test("meter: stays on the bar over the whole window", function()
		for _, h in C.HalfPeriods do
			local onBar = true
			for i = 0, 3000 do
				local x = ClashRules.position(i * 0.001, h)
				onBar = onBar and x >= -1 and x <= 1
			end
			t.check("x stays in [-1, 1] over the 3 s window", onBar)
		end
	end)

	t.test("speed per round", function()
		t.equal("round 1", ClashRules.halfPeriod(1), 1.0)
		t.equal("round 2", ClashRules.halfPeriod(2), 0.85)
		t.equal("round 3", ClashRules.halfPeriod(3), 0.75)
		t.equal("round 4 and later keep round 3's speed", ClashRules.halfPeriod(4), 0.75)
		t.equal("round 9", ClashRules.halfPeriod(9), 0.75)
		t.equal("below 1 is round 1", ClashRules.halfPeriod(0), 1.0)
		t.equal("a bad index is round 1", ClashRules.halfPeriod(0 / 0), 1.0)
	end)

	t.test("score: points off centre, an integer 0 to 100", function()
		t.equal("dead centre", ClashRules.off(0), 0)
		t.equal("left end", ClashRules.off(-1), 100)
		t.equal("right end", ClashRules.off(1), 100)
		t.equal("symmetric", ClashRules.off(-0.2), ClashRules.off(0.2))
		t.equal("0.2 off is 20", ClashRules.off(0.2), 20)
		t.equal("0.034 rounds down to 3", ClashRules.off(0.034), 3)
		t.equal("0.035 rounds half up to 4", ClashRules.off(0.035), 4)
		t.equal("0.0349 is 3", ClashRules.off(0.0349), 3)
		t.equal("beyond the bar clamps", ClashRules.off(1.7), 100)
		t.equal("NaN scores as a miss", ClashRules.off(0 / 0), 100)
		t.equal("infinity scores as a miss", ClashRules.off(math.huge), 100)
		t.equal("MissedOff is the worst score", C.MissedOff, 100)
		-- about 15 ms at round 1 speed is the Perfect window (3 points = 0.03 of the half bar = 15 ms)
		t.equal("15 ms past the crossing at round 1 speed", ClashRules.offAt(H1 / 2 + 0.015, H1), 3)
		t.equal("just over 17 ms is 4 points off", ClashRules.offAt(H1 / 2 + 0.0176, H1), 4)
		t.equal("on the crossing", ClashRules.offAt(H1 / 2, H1), 0)
		t.equal("before the crossing is as far off as after", ClashRules.offAt(H1 / 2 - 0.1, H1), ClashRules.offAt(H1 / 2 + 0.1, H1))
		t.equal("a faster sweep moves further in the same 15 ms", ClashRules.offAt(H3 / 2 + 0.015, H3), 4)
		t.equal("a stop before the sweep scores the left end", ClashRules.offAt(-1, H1), 100)
	end)

	t.test("latency compensation: half the ping, clamped", function()
		t.equal("no ping", ClashRules.compensation(0), 0)
		t.near("100 ms ping is 50 ms", ClashRules.compensation(0.1), 0.05, 1e-12)
		t.near("the fake's 0.05", ClashRules.compensation(0.05), 0.025, 1e-12)
		t.equal("a 400 ms ping clamps to 0.12", ClashRules.compensation(0.4), 0.12)
		t.equal("a huge ping clamps", ClashRules.compensation(1e9), 0.12)
		t.equal("a negative ping is 0", ClashRules.compensation(-3), 0)
		t.equal("NaN is 0", ClashRules.compensation(0 / 0), 0)
		t.equal("infinity is 0", ClashRules.compensation(math.huge), 0)
		t.equal("a string is 0", ClashRules.compensation("0.2"), 0)
		t.equal("nil is 0", ClashRules.compensation(nil), 0)
		-- The reason for compensating: 100 ms round trip lands 50 ms late, 10 points off at round 1 speed.
		local late = ClashRules.offAt(H1 / 2 + 0.05, H1)
		t.equal("an uncompensated 100 ms player is 10 points off", late, 10)
		local match = ClashRules.new(A, B)
		open(match)
		local comp = ClashRules.compensation(0.1)
		t.check("a stop received 50 ms after the crossing", (match:stop(A, 1, S + H1 / 2 + 0.05, comp)))
		t.equal("is scored as dead centre", match:resolve().offs[A], 0)
	end)

	t.test("stop: accepted inside the window", function()
		local match = ClashRules.new(A, B)
		t.equal("the first round opens as round 1", open(match), 1)
		local ok, reason = match:stop(A, 1, S + 0.5, 0)
		t.check("a stop in the window is accepted", ok)
		t.equal("reason", reason, "ok")
		t.check("the lock shows", match:hasStopped(A))
		t.check("the other has not", not match:hasStopped(B))
	end)

	t.test("stop: early is rejected and not spent", function()
		local match = ClashRules.new(A, B)
		open(match)
		local ok, reason = match:stop(A, 1, S - 0.001, 0)
		t.check("before the sweep: rejected", not ok)
		t.equal("TooEarly", reason, "TooEarly")
		t.check("not spent", not match:hasStopped(A))
		t.check("a later stop still counts", (match:stop(A, 1, S + H1 / 2, 0)))
		t.equal("scored on the later stop", match:resolve().offs[A], 0)
		-- compensation moves the stop earlier, so a stop received just after the start can still be early
		local m2 = ClashRules.new(A, B)
		open(m2)
		local ok2, reason2 = m2:stop(A, 1, S + 0.05, 0.1)
		t.check("received 50 ms after the start with 100 ms compensation", not ok2)
		t.equal("is early", reason2, "TooEarly")
		t.check("exactly at the start is allowed", (m2:stop(A, 1, S, 0)))
	end)

	t.test("stop: late scores 100", function()
		local match = ClashRules.new(A, B)
		open(match)
		local close = S + C.StopWindowSeconds
		local ok, reason = match:stop(A, 1, close + 0.001, 0)
		t.check("after the window: rejected", not ok)
		t.equal("TooLate", reason, "TooLate")
		t.check("exactly at the close is allowed", (match:stop(B, 1, close, 0)))
		local m2 = ClashRules.new(A, B)
		open(m2)
		m2:stop(A, 1, close + 5, 0)
		m2:stop(B, 1, S + H1 / 2 + 0.01, 0)
		local result = m2:resolve()
		t.equal("a late stop scores 100", result.offs[A], 100)
		t.check("and counts as missed", result.missed[A])
		t.equal("the other player wins the round", result.winner, B)
		-- compensation counts: received just past the close but compensated back inside
		local m3 = ClashRules.new(A, B)
		open(m3)
		t.check("received 0.05 past the close, compensated by 0.12", (m3:stop(A, 1, close + 0.05, 0.12)))
	end)

	t.test("stop: duplicate keeps the first", function()
		local match = ClashRules.new(A, B)
		open(match)
		t.check("first", (match:stop(A, 1, S + H1 / 2, 0)))
		local ok, reason = match:stop(A, 1, S + 0.1, 0)
		t.check("second is ignored", not ok)
		t.equal("Already", reason, "Already")
		match:stop(B, 1, S + H1 / 2 + 0.2, 0)
		local result = match:resolve()
		t.equal("the first stop stands", result.offs[A], 0)
		t.equal("and wins", result.winner, A)
	end)

	t.test("stop: wrong round, no round, a stranger", function()
		local match = ClashRules.new(A, B)
		local ok, reason = match:stop(A, 1, S + 1, 0)
		t.check("no round open yet", not ok)
		t.equal("NoRound before the first round", reason, "NoRound")
		open(match)
		for _, bad in { 0, 2, 3, -1, 1.5, 1e9, 0 / 0, math.huge, "1", true, {}, false } do
			local ok2, reason2 = match:stop(A, bad, S + 1, 0)
			t.check("a wrong round is rejected", not ok2)
			t.equal("NoRound", reason2, "NoRound")
		end
		local ok3, reason3 = match:stop(A, nil, S + 1, 0)
		t.check("a missing round is rejected", not ok3)
		t.equal("NoRound for nil", reason3, "NoRound")
		t.check("none of those was spent", not match:hasStopped(A))
		local ok4, reason4 = match:stop(999, 1, S + 1, 0)
		t.check("a stranger is rejected", not ok4)
		t.equal("NotPlayer", reason4, "NotPlayer")
		local ok5, reason5 = match:stop(nil, 1, S + 1, 0)
		t.check("no id is rejected", not ok5)
		t.equal("NotPlayer for nil", reason5, "NotPlayer")
		-- a packet from round 1 replayed in round 2 is rejected
		stopAt(match, A, 0.5)
		stopAt(match, B, 0.6)
		match:resolve()
		open(match)
		local ok6, reason6 = match:stop(A, 1, S + 0.5, 0)
		t.check("a replayed round-1 packet in round 2", not ok6)
		t.equal("NoRound for a replay", reason6, "NoRound")
		t.check("round 2 itself is fine", (match:stop(A, 2, S + 0.5, 0)))
		-- between rounds nothing is open
		match:resolve()
		local ok7, reason7 = match:stop(A, 2, S + 0.5, 0)
		t.check("between rounds", not ok7)
		t.equal("NoRound between rounds", reason7, "NoRound")
	end)

	t.test("stop: bad times and compensation are dropped", function()
		local match = ClashRules.new(A, B)
		open(match)
		for _, bad in { 0 / 0, math.huge, -math.huge, "5", {}, true, false } do
			local ok, reason = match:stop(A, 1, bad, 0)
			t.check("a bad time is rejected", not ok)
			t.equal("BadTime", reason, "BadTime")
			local ok2, reason2 = match:stop(A, 1, S + 1, bad)
			t.check("a bad compensation is rejected", not ok2)
			t.equal("BadTime for comp", reason2, "BadTime")
		end
		local ok3, reason3 = match:stop(A, 1, nil, 0)
		t.check("a missing time is rejected", not ok3)
		t.equal("BadTime for nil", reason3, "BadTime")
		t.check("none was spent", not match:hasStopped(A))
	end)

	t.test("stop: the compensation is clamped inside the rules too", function()
		local match = ClashRules.new(A, B)
		open(match)
		-- a caller that passes 5 s of compensation gets 0.12: the stop is at S + 0.8 - 0.12, not before the start
		t.check("accepted", (match:stop(A, 1, S + 0.8, 5)))
		local result = match:resolve()
		-- Hand-worked oracle (not offAt): round 1 at 0.68 s is x = -1 + 2 * 0.68 = 0.36, so 36 points off.
		t.equal("scored at the clamped compensation (0.68 s is 36 points off)", result.offs[A], 36)
		local m2 = ClashRules.new(A, B)
		open(m2)
		m2:stop(A, 1, S + 0.8, -5)
		-- Hand-worked oracle: 0.8 s is x = -1 + 2 * 0.8 = 0.6, so 60 points off.
		t.equal("a negative compensation is 0 (no stop is moved later): 0.8 s is 60 points off", m2:resolve().offs[A], 60)
	end)

	-- Luau drops trailing arguments by construction, so passing forged extras to `stop` proves nothing. This test pins the signature
	-- instead, so it fails if a client-supplied value (a position, a score) ever becomes a parameter. The real guard that a client can
	-- send nothing but the round is clash.scenario (the stop handler reads one number) and its source scan of onStop.
	t.test("stop: the signature takes an id, a round, a server time and a compensation, nothing a client sends", function()
		local match = ClashRules.new(A, B)
		local params, vararg = debug.info(match.stop, "a")
		t.equal("self, id, round, serverNow and comp: five parameters", params, 5)
		t.equal("and no varargs", vararg, false)
		open(match)
		-- The score comes from the server time alone; hand-worked oracle: 0.9 s is x = -1 + 2 * 0.9 = 0.8, so 80 points off.
		match:stop(A, 1, S + 0.9, 0)
		t.equal("the score is the server time's: 0.9 s is 80 points off", match:resolve().offs[A], 80)
	end)

	t.test("the closes-at time: the window, or 0.4 s after the second stop", function()
		local match = ClashRules.new(A, B)
		open(match)
		t.near("window close", match:closesAt(), S + C.StopWindowSeconds, 1e-9)
		match:stop(A, 1, S + 0.5, 0)
		t.near("one stop does not close early", match:closesAt(), S + C.StopWindowSeconds, 1e-9)
		t.check("not both yet", not match:bothStopped())
		match:stop(B, 1, S + 0.9, 0.05)
		t.check("both stopped", match:bothStopped())
		t.near("closes 0.4 s after the second stop (received time)", match:closesAt(), S + 0.9 + C.EarlyCloseSeconds, 1e-9)
		local late = ClashRules.new(A, B)
		open(late)
		late:stop(A, 1, S + 2.9, 0)
		late:stop(B, 1, S + 2.95, 0)
		t.near("never later than the window", late:closesAt(), S + C.StopWindowSeconds, 1e-9)
	end)

	t.test("round: the closer stop wins", function()
		local match = ClashRules.new(A, B)
		local result = play(match, pointsOff(H1, 4), pointsOff(H1, 9))
		t.equal("A is closer", result.winner, A)
		t.equal("B lost", result.loser, B)
		t.equal("reason", result.reason, "closer")
		t.equal("A's score", result.offs[A], 4)
		t.equal("B's score", result.offs[B], 9)
		t.equal("round 1", result.round, 1)
		t.equal("speed 1", result.halfPeriod, H1)
		t.deepEqual("wins", result.wins, { [A] = 1, [B] = 0 })
		t.check("the match is not over", not result.matchOver)
		local flipped = play(ClashRules.new(A, B), pointsOff(H1, 9), pointsOff(H1, 4))
		t.equal("the other way round", flipped.winner, B)
		-- before the crossing counts the same as after
		local early = play(ClashRules.new(A, B), H1 / 2 - 0.05, H1 / 2 + 0.04)
		t.equal("10 points off to the left loses to 8 off to the right", early.winner, B)
		t.near("A's position is left of centre", early.xs[A], -0.1, 1e-9)
		t.near("B's position is right of centre", early.xs[B], 0.08, 1e-9)
	end)

	t.test("round: a missing stop scores 100", function()
		local one = play(ClashRules.new(A, B), nil, 0.1)
		t.equal("a missing stop loses to any stop", one.winner, B)
		t.equal("A scores 100", one.offs[A], 100)
		t.check("A is marked missed", one.missed[A])
		t.check("A has no position", one.xs[A] == nil)
		local worst = play(ClashRules.new(A, B), 0.0, nil)
		t.equal("a stop at the very left end scores 100, the same as a miss: a wash", worst.reason, "wash")
		local ok = play(ClashRules.new(A, B), H1, nil)
		t.equal("a stop at the right end is 100 too", ok.reason, "wash")
		local near = play(ClashRules.new(A, B), H1 / 2 + 0.2, nil)
		t.equal("a poor stop still beats a miss", near.winner, A)
	end)

	t.test("round: an exact tie is a wash, replayed at the same speed", function()
		local match = ClashRules.new(A, B)
		local result = play(match, pointsOff(H1, 5), H1 / 2 - 5 * H1 / 100 / 2)
		t.equal("same integer off", result.offs[A], result.offs[B])
		t.equal("a wash", result.reason, "wash")
		t.check("no winner", result.winner == nil and result.loser == nil)
		t.deepEqual("no point", result.wins, { [A] = 0, [B] = 0 })
		t.check("the match goes on", not result.matchOver)
		t.equal("the next round is round 2", open(match), 2)
		t.equal("replayed at round 1's speed", match.halfPeriod, H1)
		t.equal("speed index", match.speedIndex, 1)
		-- two perfects are still compared by off
		local perfects = play(ClashRules.new(A, B), pointsOff(H1, 1), pointsOff(H1, 2))
		t.check("both perfect", perfects.perfect[A] and perfects.perfect[B])
		t.equal("the lower off still wins", perfects.winner, A)
		-- both centre is a tie
		local centre = play(ClashRules.new(A, B), H1 / 2, H1 / 2)
		t.equal("two dead-centre stops tie", centre.reason, "wash")
	end)

	t.test("round: both missing is a wash", function()
		local match = ClashRules.new(A, B)
		local result = play(match, nil, nil)
		t.equal("wash", result.reason, "wash")
		t.deepEqual("offs", result.offs, { [A] = 100, [B] = 100 })
		t.check("both missed", result.missed[A] and result.missed[B])
		t.check("not over", not result.matchOver)
		t.equal(
			"replayed at the same speed",
			(function()
				open(match)
				return match.speedIndex
			end)(),
			1
		)
	end)

	t.test("match: best of 3, speed follows decided rounds", function()
		local match = ClashRules.new(A, B)
		local r1 = play(match, pointsOff(H1, 2), pointsOff(H1, 20))
		t.equal("round 1 to A", r1.winner, A)
		t.equal("speed 1", r1.halfPeriod, H1)
		t.check("not over at 1-0", not r1.matchOver)
		local r2 = play(match, pointsOff(H2, 20), pointsOff(H2, 2))
		t.equal("round 2 to B", r2.winner, B)
		t.equal("round 2 is faster", r2.halfPeriod, H2)
		t.equal("round 2", r2.round, 2)
		t.check("not over at 1-1", not r2.matchOver)
		local r3 = play(match, pointsOff(H3, 2), pointsOff(H3, 30))
		t.equal("round 3 to A", r3.winner, A)
		t.equal("round 3 is the fastest", r3.halfPeriod, H3)
		t.check("over at 2-1", r3.matchOver)
		t.equal("A takes the match", r3.matchWinner, A)
		t.check("not a draw", not r3.drawn)
		t.equal("the match is over", match.phase, "over")
		t.check("no round can open after", match:openRound(S) == nil)
		t.check("no stop is taken after", not (match:stop(A, 3, S + 1, 0)))
		t.check("no resolve after", match:resolve() == nil)
		t.equal("history", #match.history, 3)
	end)

	t.test("match: two straight wins end it at 2-0", function()
		local match = ClashRules.new(A, B)
		play(match, pointsOff(H1, 1), pointsOff(H1, 20))
		local r2 = play(match, pointsOff(H2, 1), pointsOff(H2, 20))
		t.check("over", r2.matchOver)
		t.equal("A wins", r2.matchWinner, A)
		t.equal("two rounds", match.roundsPlayed, 2)
		local m2 = ClashRules.new(A, B)
		play(m2, pointsOff(H1, 20), pointsOff(H1, 1))
		local b2 = play(m2, pointsOff(H2, 20), pointsOff(H2, 1))
		t.equal("B can win 2-0 too", b2.matchWinner, B)
	end)

	t.test("match: a wash does not speed up the sweep", function()
		local match = ClashRules.new(A, B)
		play(match, pointsOff(H1, 2), pointsOff(H1, 20)) -- A 1-0, the next decided round is round 2's speed
		local wash = play(match, nil, nil)
		t.equal("the wash after one decided round plays at speed 2", wash.halfPeriod, H2)
		t.equal("it is round 2 by count", wash.round, 2)
		local r3 = play(match, pointsOff(H2, 20), pointsOff(H2, 2))
		t.equal("the replay is at speed 2", r3.halfPeriod, H2)
		t.equal("round number counts the wash", r3.round, 3)
		local r4 = play(match, pointsOff(H3, 20), pointsOff(H3, 2))
		t.equal("the next decided round is at speed 3", r4.halfPeriod, H3)
		t.equal("B wins 2-1", r4.matchWinner, B)
		t.equal("round 4 by count", r4.round, 4)
	end)

	t.test("match: at most 5 rounds, washes included; level is a draw", function()
		local match = ClashRules.new(A, B)
		play(match, pointsOff(H1, 2), pointsOff(H1, 20)) -- A
		play(match, pointsOff(H2, 20), pointsOff(H2, 2)) -- B
		for i = 3, 4 do
			local wash = play(match, nil, nil)
			t.equal("a wash at round " .. i, wash.reason, "wash")
			t.check("not over at round " .. i, not wash.matchOver)
		end
		local last = play(match, nil, nil)
		t.equal("round 5", last.round, 5)
		t.check("the fifth round ends it", last.matchOver)
		t.check("level is a draw", last.drawn)
		t.check("no winner", last.matchWinner == nil)
		t.equal("MaxRounds", match.roundsPlayed, C.MaxRounds)
		t.check("no sixth round", match:openRound(S) == nil)
	end)

	t.test("match: at the cap the leader wins", function()
		local match = ClashRules.new(A, B)
		play(match, pointsOff(H1, 2), pointsOff(H1, 20)) -- A leads 1-0
		for _ = 1, 3 do
			t.check("washes do not end it", not play(match, nil, nil).matchOver)
		end
		local last = play(match, nil, nil)
		t.equal("round 5", last.round, 5)
		t.check("over", last.matchOver)
		t.equal("the leader wins on the cap", last.matchWinner, A)
		t.check("not a draw", not last.drawn)
		local m2 = ClashRules.new(A, B)
		play(m2, pointsOff(H1, 20), pointsOff(H1, 2)) -- B leads
		for _ = 1, 3 do
			play(m2, nil, nil)
		end
		t.equal("B can be the leader", play(m2, nil, nil).matchWinner, B)
		-- five washes: nobody leads
		local m3 = ClashRules.new(A, B)
		local final
		for _ = 1, 5 do
			final = play(m3, nil, nil)
		end
		t.check("five washes end 0-0", final.matchOver and final.drawn)
	end)

	t.test("match: never more than MaxRounds, never more wins than RoundsToWin", function()
		t.forSeeds("random matches", 300, function(seed, rng)
			local match = ClashRules.new(A, B)
			local last
			local rounds = 0
			while match.phase ~= "over" do
				rounds += 1
				t.check("the rounds stay under the cap", rounds <= C.MaxRounds)
				local pick = rng:NextInteger(1, 6)
				-- a mix of missing, tied and decided stops
				local a = if pick == 1 then nil else pointsOff(ClashRules.halfPeriod(match.decided + 1), rng:NextInteger(0, 6))
				local b = if pick == 2 then nil else pointsOff(ClashRules.halfPeriod(match.decided + 1), rng:NextInteger(0, 6))
				last = play(match, a, b)
			end
			t.check(("seed %d: over means a winner, or a draw"):format(seed), last.matchOver and (last.matchWinner ~= nil or last.drawn))
			t.check("wins never exceed RoundsToWin", match.wins[A] <= C.RoundsToWin and match.wins[B] <= C.RoundsToWin)
			t.check("a won match has RoundsToWin wins or the lead on the cap", match.wins[last.matchWinner or A] >= (last.drawn and 0 or 1))
			t.check("rounds played within the cap", match.roundsPlayed <= C.MaxRounds)
		end)
	end)

	t.test("forfeit: the other player wins, nothing is scored", function()
		local match = ClashRules.new(A, B)
		play(match, pointsOff(H1, 2), pointsOff(H1, 20))
		open(match)
		stopAt(match, A, 0.5)
		local result = match:forfeit(A)
		t.equal("B wins", result.winner, B)
		t.equal("A lost", result.loser, A)
		t.equal("reason", result.reason, "forfeit")
		t.check("over", result.matchOver and match.phase == "over")
		t.equal("match winner", result.matchWinner, B)
		t.check("not a draw", not result.drawn)
		t.deepEqual("the earlier wins stand", result.wins, { [A] = 1, [B] = 0 })
		t.check("a second forfeit does nothing", match:forfeit(B) == nil)
		t.check("a stranger cannot forfeit", ClashRules.new(A, B):forfeit(77) == nil)
		t.check("nothing opens after", match:openRound(S) == nil)
		-- the leaver can be the player who was winning
		local m2 = ClashRules.new(A, B)
		play(m2, pointsOff(H1, 2), pointsOff(H1, 20))
		t.equal("the leader leaving still loses", m2:forfeit(A).matchWinner, B)
		t.equal("forfeit before any round", ClashRules.new(A, B):forfeit(B).matchWinner, A)
	end)

	t.test("setup: two different players", function()
		t.throws("the same player twice", function()
			ClashRules.new(A, A)
		end)
		t.throws("a nil player", function()
			ClashRules.new(A, nil)
		end)
		local match = ClashRules.new(A, B)
		t.check("no round opens at a bad start time", match:openRound(0 / 0) == nil)
		t.check("nor at infinity", match:openRound(math.huge) == nil)
		t.equal("a good start time opens round 1", match:openRound(S), 1)
		t.check("a round already open cannot be opened again", match:openRound(S) == nil)
		t.check("resolve needs a round", ClashRules.new(A, B):resolve() == nil)
	end)

	t.test("perfect: 3 points or fewer, a flourish only", function()
		t.check("0", ClashRules.isPerfect(0))
		t.check("3", ClashRules.isPerfect(3))
		t.check("4 is not perfect (the threshold is never rounded up)", not ClashRules.isPerfect(4))
		t.check("a miss is not perfect", not ClashRules.isPerfect(100))
		t.check("NaN is not perfect", not ClashRules.isPerfect(0 / 0))
		local result = play(ClashRules.new(A, B), pointsOff(H1, 3), pointsOff(H1, 4))
		t.check("A is perfect", result.perfect[A])
		t.check("B is not", not result.perfect[B])
		t.equal("a perfect gives no extra point", result.wins[A], 1)
		local missed = play(ClashRules.new(A, B), nil, pointsOff(H1, 3))
		t.check("a missing stop is not perfect", not missed.perfect[A])
		local both = play(ClashRules.new(A, B), pointsOff(H1, 3), pointsOff(H1, 1))
		t.check("the loser's perfect shows", both.perfect[A] and both.perfect[B])
		t.equal("and the lower off wins", both.winner, B)
	end)

	t.test("perfect shown: the raw score, widened only by a live, capped perk", function()
		local perk = C.Perk
		local live, cap = perk.PerksLive, perk.PerkCap
		t.near("no widening: 3.5 raw points", ClashRules.perfectShownLimit(0), 3.5, 1e-12)
		t.near("while the perk is off the widening is ignored", ClashRules.perfectShownLimit(0.05), 3.5, 1e-12)
		-- with no widening the shown Perfect is exactly the off <= 3 stops
		for i = 0, 1000 do
			local x = i / 1000
			t.equal("shown equals isPerfect at widen 0", ClashRules.perfectShown(x, 0), ClashRules.isPerfect(ClashRules.off(x)))
		end
		perk.PerksLive = true
		t.near("all-Legendary: 3.5 x 1.05 raw points", ClashRules.perfectShownLimit(0.05), 3.675, 1e-12)
		t.check("a stop 3.6 points off is shown Perfect with a full widening", ClashRules.perfectShown(0.036, 0.05))
		t.check("but its integer score is 4: the result never changes", ClashRules.off(0.036) == 4 and not ClashRules.isPerfect(4))
		t.check("3.7 points off is not shown", not ClashRules.perfectShown(0.037, 0.05))
		t.check("the limit is never rounded up to 4 points", ClashRules.perfectShownLimit(0.05) < 4)
		t.near("a widening over the cap is clamped to it", ClashRules.perfectShownLimit(9), 3.675, 1e-12)
		t.near("a negative widening is 0", ClashRules.perfectShownLimit(-1), 3.5, 1e-12)
		t.near("NaN is 0", ClashRules.perfectShownLimit(0 / 0), 3.5, 1e-12)
		t.near("nil is 0", ClashRules.perfectShownLimit(nil), 3.5, 1e-12)
		t.check("NaN is never shown", not ClashRules.perfectShown(0 / 0, 0.05))
		t.check(
			"the widened window is at most PerfectWindow x (1 + PerkCap) + half a point",
			ClashRules.perfectShownLimit(1) <= (C.PerfectWindow + 0.5) * (1 + cap) + 1e-12
		)
		perk.PerksLive = live
		t.equal("the flag is restored", perk.PerksLive, false)
	end)

	t.test("clone cap", function()
		t.check("none out", ClashRules.canSpawnClone(0))
		t.check("one under the cap", ClashRules.canSpawnClone(Config.Mog.MaxClones - 1))
		t.check("at the cap", not ClashRules.canSpawnClone(Config.Mog.MaxClones))
		t.check("over the cap", not ClashRules.canSpawnClone(Config.Mog.MaxClones + 3))
		t.equal("MaxClones is 6", Config.Mog.MaxClones, 6)
	end)

	-- Replays one scripted match from a list of per-round stops (elapsed seconds or false) and returns a result summary.
	local function replay(script)
		local match = ClashRules.new(A, B)
		local out = {}
		local i = 0
		while match.phase ~= "over" do
			i += 1
			local row = script[i]
			local result = play(match, row[1] or nil, row[2] or nil)
			table.insert(out, ("%s:%s:%s"):format(tostring(result.winner), result.offs[A], result.offs[B]))
		end
		return table.concat(out, ","), match.matchWinner, match.drawn
	end

	t.test("cosmetics and the perk never change a result (1,000-seed outfit fuzz)", function()
		local perk = C.Perk
		local live, cap = perk.PerksLive, perk.PerkCap
		local rarities = { "Common", "Rare", "Epic", "Legendary" }
		local ran = t.forSeeds("outfit fuzz", 1000, function(seed, rng)
			local script = {}
			for i = 1, C.MaxRounds do
				local h = ClashRules.halfPeriod(math.min(i, 3))
				local a = if rng:NextInteger(0, 8) == 0 then false else pointsOff(h, rng:NextInteger(0, 12))
				local b = if rng:NextInteger(0, 8) == 0 then false else pointsOff(h, rng:NextInteger(0, 12))
				script[i] = { a, b }
			end
			local baseline, winner, drawn = replay(script)
			-- the same stops under every outfit and perk setting
			for _, setting in { { true, 0.05 }, { true, 1 }, { false, 0.05 }, { true, 0 } } do
				perk.PerksLive, perk.PerkCap = setting[1], setting[2]
				local outfit = { hat = rarities[rng:NextInteger(1, 4)], back = rarities[rng:NextInteger(1, 4)], pet = rarities[rng:NextInteger(1, 4)] }
				local again, winner2, drawn2 = replay(script)
				t.check(("seed %d: the same stops give the same rounds under %s/%s/%s"):format(seed, outfit.hat, outfit.back, outfit.pet), again == baseline)
				t.check("the same match winner", winner2 == winner and drawn2 == drawn)
			end
			perk.PerksLive, perk.PerkCap = live, cap
		end)
		perk.PerksLive, perk.PerkCap = live, cap
		t.check("the fuzz ran", t.singleSeed or ran == 1000)
		t.equal("the perk flag is restored", perk.PerksLive, false)
		t.equal("the perk cap is restored", perk.PerkCap, 0.05)
	end)

	-- A seeded normal draw (Box-Muller) from the spec's rng.
	local function normal(rng, mean, sd)
		local u1 = math.max(rng:NextNumber(), 1e-12)
		local u2 = rng:NextNumber()
		return mean + sd * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
	end

	-- One human: aims at the first centre crossing and lands `sd` seconds off (and `jitter` more), missing 2 percent of rounds.
	local function humanStop(rng, h, sd, jitter)
		if rng:NextNumber() < 0.02 then
			return nil
		end
		return ClashRules.crossingAt(h, 1) + normal(rng, 0, sd) + (jitter > 0 and normal(rng, 0, jitter) or 0)
	end

	-- Plays `n` matches between a player of timing sd `sdA` and one of `sdB` and returns player A's score in matches (draws count half).
	-- `jitter` is the network jitter sd added to A's stops (and to B's, unless `jitterB` says otherwise).
	local function simulate(rng, n, sdA, sdB, jitter, jitterB)
		jitterB = jitterB or jitter
		local score = 0
		for _ = 1, n do
			local match = ClashRules.new(A, B)
			while match.phase ~= "over" do
				local h = ClashRules.halfPeriod(match.decided + 1)
				play(match, humanStop(rng, h, sdA, jitter), humanStop(rng, h, sdB, jitterB))
			end
			if match.matchWinner == A then
				score += 1
			elseif match.drawn then
				score += 0.5
			end
		end
		return score
	end

	t.test("skill decides: a top player with no cosmetics beats an average one (10,000 seeded matches)", function()
		local wins, matches = 0, 0
		local ran = t.forSeeds("skill sim", 100, function(_, rng)
			wins += simulate(rng, 100, 0.026, 0.055, 0)
			matches += 100
		end)
		local rate = wins / matches
		t.check(("top skill (sd 26 ms) beats average (sd 55 ms) at least 70 percent: %.1f"):format(rate * 100), t.singleSeed or rate >= 0.70)
		t.check("the simulation ran 10,000 matches", t.singleSeed or (ran == 100 and matches == 10000))
		-- the same average player against itself is a coin flip
		local even, evenMatches = 0, 0
		t.forSeeds("even sim", 40, function(_, rng)
			even += simulate(rng, 100, 0.055, 0.055, 0)
			evenMatches += 100
		end)
		t.check(("equal skill is close to even: %.1f"):format(even / evenMatches * 100), t.singleSeed or math.abs(even / evenMatches - 0.5) < 0.04)
		-- skill is worth something at every step: better timing never loses ground
		local order = { 0.026, 0.038, 0.055, 0.085 }
		for i = 1, #order - 1 do
			local s, m = 0, 0
			t.forSeeds("step sim", 30, function(_, rng)
				s += simulate(rng, 100, order[i], order[i + 1], 0)
				m += 100
			end)
			t.check(("sd %d ms beats sd %d ms: %.1f"):format(order[i] * 1000, order[i + 1] * 1000, s / m * 100), t.singleSeed or s / m > 0.5)
		end
	end)

	t.test("skill decides with 20 ms of phone jitter on both players", function()
		local wins, matches = 0, 0
		t.forSeeds("jitter sim", 100, function(_, rng)
			wins += simulate(rng, 100, 0.026, 0.055, 0.02)
			matches += 100
		end)
		local rate = wins / matches
		t.check(("top skill still beats average at least 70 percent with 20 ms jitter: %.1f"):format(rate * 100), t.singleSeed or rate >= 0.70)
	end)

	-- Economy report J1: the 70 percent line is not robust to jitter on both players at 30 ms, so the mildest arrangement is not the only
	-- one pinned. Jitter on the top player alone (top on a phone, average on a wired desktop) is the worst seating for the claim
	-- "skill wins": measured 72.9 percent at 200,000 matches (clashnpc.spec measured 72.5). The 70 line and a 3 point window on the
	-- measured value both hold, so a rules change that lets jitter erase skill fails here.
	t.test("skill decides with 20 ms of phone jitter on the top player only", function()
		local wins, matches = 0, 0
		t.forSeeds("top only jitter sim", 100, function(_, rng)
			wins += simulate(rng, 100, 0.026, 0.055, 0.02, 0)
			matches += 100
		end)
		local rate = wins / matches * 100
		t.check(("top skill with 20 ms jitter on it alone still beats average at least 70 percent: %.1f"):format(rate), t.singleSeed or rate >= 70)
		t.check(("...and stays within 4 points of the economy report's 72.9: %.1f"):format(rate), t.singleSeed or math.abs(rate - 72.9) < 4)
	end)

	t.test("the average human's Perfect rate is about a fifth of rounds", function()
		local perfect, rounds = 0, 0
		t.forSeeds("perfect rate", 100, function(_, rng)
			for _ = 1, 100 do
				local stop = humanStop(rng, H1, 0.055, 0)
				rounds += 1
				if stop and ClashRules.isPerfect(ClashRules.offAt(stop, H1)) then
					perfect += 1
				end
			end
		end)
		local rate = perfect / rounds
		t.check(("between 10 and 35 percent (the card's metric): %.1f"):format(rate * 100), t.singleSeed or (rate >= 0.10 and rate <= 0.35))
	end)
end
