--!nonstrict
-- The pure rules of the bumper cars (src/shared/BumperRules.luau, card bumper-cars R-0044): input to motion (AC2), real bumping
-- (AC4), bounds and strikes (AC6), the idle release (AC8), the spark cap (AC9), the bay state (AC1, AC7) and the exit spots (AC3).

return function(t)
	t.tag("bumper")

	local Rules = t.load("src/shared/BumperRules.luau")
	local Plan = t.load("src/shared/BumperRinkPlan.luau")
	local cfg = t.load("src/shared/Config.luau").BumperCars
	local rect = Plan.Inner

	-- Config sanity ---------------------------------------------------------------------------------------------------------------
	t.check("the ride is off for launch", cfg.Enabled == false)
	t.equal("six cars, one bay each", cfg.Cars, #Plan.Bays)
	t.check("a legitimate bump (MaxBumpSpeed) never reads as a speed strike", cfg.MaxBumpSpeed <= cfg.MaxSpeed * cfg.SpeedSlack)
	t.check("the speeds are ordered: reverse under forward under the bump cap", cfg.ReverseSpeed < cfg.MaxSpeed and cfg.MaxSpeed < cfg.MaxBumpSpeed)
	t.check("the exit key is X, never Space (it jumps) or Escape (it opens the Roblox menu)", cfg.ExitKey == "X")

	-- Input to motion (AC2) --------------------------------------------------------------------------------------------------------
	local full = Rules.driveTarget(1, 1, cfg)
	t.equal("full throttle is MaxSpeed", full.speed, cfg.MaxSpeed)
	t.equal("full steer to the right is TurnRate, clockwise from above (negative yaw)", full.turn, -cfg.TurnRate)
	t.equal("full steer to the left is the other way", Rules.driveTarget(0, -1, cfg).turn, cfg.TurnRate)
	t.equal("full reverse is ReverseSpeed", Rules.driveTarget(-1, 0, cfg).speed, -cfg.ReverseSpeed)
	t.equal("no input is a stop", Rules.driveTarget(0, 0, cfg).speed, 0)
	t.near("half throttle is half speed", Rules.driveTarget(0.5, 0, cfg).speed, cfg.MaxSpeed / 2, 1e-9)
	t.equal("a car can spin on the spot: steer with no throttle still turns", Rules.driveTarget(0, 1, cfg).turn, -cfg.TurnRate)
	t.equal("throttle past 1 is clamped", Rules.driveTarget(5, 0, cfg).speed, cfg.MaxSpeed)
	t.equal("steer past 1 is clamped", Rules.driveTarget(0, -9, cfg).turn, cfg.TurnRate)
	for _, bad in { 0 / 0, math.huge, -math.huge, "up", {}, true } do
		local target = Rules.driveTarget(bad, bad, cfg)
		t.check("input " .. tostring(bad) .. " reads as no input", target.speed == 0 and target.turn == 0)
	end

	-- The 80%-in-1.5-s rule: from rest, at full throttle, stepping 60 times a second.
	local speed, seconds = 0, 0
	while speed < 0.8 * cfg.MaxSpeed and seconds < 10 do
		speed = Rules.approach(speed, cfg.MaxSpeed, cfg.Accel, 1 / 60)
		seconds += 1 / 60
	end
	t.check(("a car reaches 80%% of MaxSpeed within 1.5 s (took %.2f s)"):format(seconds), seconds <= 1.5)
	t.equal("approach never overshoots upwards", Rules.approach(19.9, 20, 30, 1), 20)
	t.equal("approach never overshoots downwards", Rules.approach(0.1, 0, 30, 1), 0)
	t.equal("approach slows towards a reverse target", Rules.approach(0, -10, 30, 0.1), -3)

	-- Bounds (AC5, AC6) ------------------------------------------------------------------------------------------------------------
	t.check("the centre is inside", Rules.inRink(-70, -152, rect, cfg.RinkInset))
	t.check("a point on the rail is outside once inset", not Rules.inRink(rect.minX + 1, -152, rect, cfg.RinkInset))
	t.check("the same point is inside without the inset", Rules.inRink(rect.minX + 1, -152, rect))
	t.check("past the rail is outside", not Rules.inRink(-200, -152, rect))
	t.check("NaN is outside", not Rules.inRink(0 / 0, -152, rect))
	t.check("infinity is outside", not Rules.inRink(-70, math.huge, rect))
	local cx, cz = Rules.clampToRink(-300, 500, rect, cfg.RinkInset)
	t.equal("clamp: x to the inset west edge", cx, rect.minX + cfg.RinkInset)
	t.equal("clamp: z to the inset south edge", cz, rect.maxZ - cfg.RinkInset)
	t.check("a clamped point is always inside", Rules.inRink(cx, cz, rect, cfg.RinkInset))
	local nx, nz = Rules.clampToRink(0 / 0, math.huge, rect, cfg.RinkInset)
	t.check("a non-finite point clamps to somewhere inside", Rules.inRink(nx, nz, rect, cfg.RinkInset))
	t.check("a point already inside is not moved", select(1, Rules.clampToRink(-70, -152, rect, cfg.RinkInset)) == -70)

	-- Avatars on the rink are moved to the deck (AC5).
	t.check("an avatar over the rink floor is on the rink", Rules.avatarOnRink(-70, 3.5, -150, Plan))
	t.check("an avatar on the rail's top is on the rink", Rules.avatarOnRink(-93, 6.5, -152, Plan))
	t.check("an avatar on the deck is not", not Rules.avatarOnRink(-70, 3.5, -126, Plan))
	t.check("an avatar in the walkway west of the rail is not", not Rules.avatarOnRink(-100, 3.5, -152, Plan))
	t.check("an avatar on the far side of the Sky atrium is not", not Rules.avatarOnRink(-45, 3.5, -152, Plan))
	t.check("NaN is not on the rink (the server handles it elsewhere)", not Rules.avatarOnRink(0 / 0, 3.5, -150, Plan))

	-- Violations and strikes (AC6) ---------------------------------------------------------------------------------------------------
	local ok = { x = -70, y = 0.8, z = -152, speed = 12, upY = 1 }
	t.equal("a car driving normally has no violation", Rules.violation(ok, rect, Plan.FloorY, cfg), nil)
	t.equal(
		"a car at the bump cap has none either",
		Rules.violation({ x = -70, y = 0.8, z = -152, speed = cfg.MaxBumpSpeed, upY = 1 }, rect, Plan.FloorY, cfg),
		nil
	)
	t.equal("outside the inset bounds", Rules.violation({ x = -91.9, y = 0.8, z = -152, speed = 5, upY = 1 }, rect, Plan.FloorY, cfg), "outside")
	t.equal("above floor + 3", Rules.violation({ x = -70, y = Plan.FloorY + 3.5, z = -152, speed = 5, upY = 1 }, rect, Plan.FloorY, cfg), "height")
	t.equal("exactly floor + 3 is fine", Rules.violation({ x = -70, y = Plan.FloorY + 3, z = -152, speed = 5, upY = 1 }, rect, Plan.FloorY, cfg), nil)
	t.equal(
		"faster than MaxSpeed x SpeedSlack",
		Rules.violation({ x = -70, y = 0.8, z = -152, speed = cfg.MaxSpeed * cfg.SpeedSlack + 1, upY = 1 }, rect, Plan.FloorY, cfg),
		"speed"
	)
	t.equal("tipped over", Rules.violation({ x = -70, y = 0.8, z = -152, speed = 5, upY = 0.79 }, rect, Plan.FloorY, cfg), "tipped")
	t.equal("just upright enough", Rules.violation({ x = -70, y = 0.8, z = -152, speed = 5, upY = 0.8 }, rect, Plan.FloorY, cfg), nil)
	t.equal("NaN anywhere is invalid", Rules.violation({ x = 0 / 0, y = 0.8, z = -152, speed = 5, upY = 1 }, rect, Plan.FloorY, cfg), "invalid")
	t.equal("a missing field is invalid", Rules.violation({ x = -70, y = 0.8, z = -152, speed = 5 }, rect, Plan.FloorY, cfg), "invalid")

	local history, tripped = Rules.addStrike(nil, 100, cfg)
	t.check("one strike does not set the driver down", #history == 1 and not tripped)
	history, tripped = Rules.addStrike(history, 105, cfg)
	t.check("two strikes do not either", #history == 2 and not tripped)
	history, tripped = Rules.addStrike(history, 110, cfg)
	t.check("three strikes in 20 s do", #history == 3 and tripped)
	local old = { 100, 105 }
	local kept, trippedLate = Rules.addStrike(old, 100 + cfg.StrikeWindow, cfg)
	t.check("a strike older than StrikeWindow no longer counts", #kept == 2 and not trippedLate)
	t.equal("addStrike leaves its input alone", #old, 2)
	t.equal("strikesIn counts the window", Rules.strikesIn({ 90, 95, 105 }, 110, cfg), 2)
	t.equal("strikesIn of nothing is 0", Rules.strikesIn(nil, 110, cfg), 0)

	-- Bumping (AC4) ------------------------------------------------------------------------------------------------------------------
	-- Head-on: car A drives +x at 10 and car B -x at 10. A's normal (from B towards A) is -x, B's is +x.
	local a = Rules.bounce(10, 0, -1, 0, cfg, 1)
	local b = Rules.bounce(-10, 0, 1, 0, cfg, -1)
	t.check("head-on: both cars bounce", a.bounced and b.bounced)
	t.check("head-on: car A's velocity along the normal reverses (it now moves away)", a.vx < 0)
	t.check("head-on: car B's velocity along the normal reverses", b.vx > 0)
	t.near("head-on: the bounce is symmetric", a.vx, -b.vx, 1e-9)
	t.near("head-on at 10: reflected, plus the kick", a.vx, -(10 + cfg.BumpKick), 1e-9)
	t.check("head-on at 10: every car stays at or under MaxBumpSpeed", math.abs(a.vx) <= cfg.MaxBumpSpeed and math.abs(b.vx) <= cfg.MaxBumpSpeed)
	t.near("the closing speed is the approach speed", a.closing, 10, 1e-9)
	t.equal("the wobble is BumpSpin over BumpSpinSeconds, signed by the side", a.spin, cfg.BumpSpin / cfg.BumpSpinSeconds)
	t.equal("...and the other way for the other side", b.spin, -cfg.BumpSpin / cfg.BumpSpinSeconds)
	t.equal("the wobble lasts BumpSpinSeconds", a.spinSeconds, cfg.BumpSpinSeconds)

	-- Along the normal the result is exactly the mirrored speed plus the kick (before the cap).
	local slow = Rules.bounce(5, 0, -1, 0, cfg)
	t.near("a nudge at 5 comes back at 5 + the kick", -slow.vx, 5 + cfg.BumpKick, 1e-9)
	local fast = Rules.bounce(25, 0, -1, 0, cfg)
	t.near("a hit at 25 is capped at MaxBumpSpeed", -fast.vx, cfg.MaxBumpSpeed, 1e-9)
	local glancing = Rules.bounce(10, 10, -1, 0, cfg)
	t.check("a glancing hit keeps its sideways speed and reverses only the part along the normal", glancing.vz == 10 and glancing.vx < 0)
	local sep = Rules.bounce(-6, 0, -1, 0, cfg)
	t.check("a car already moving away is not bounced again", not sep.bounced and sep.vx == -6 and sep.spin == 0)
	local still = Rules.bounce(0, 0, -1, 0, cfg)
	t.check("a car at rest is not bounced (the other car's own bounce pushes it)", not still.bounced)
	local zeroNormal = Rules.bounce(10, 0, 0, 0, cfg)
	t.check("a zero normal changes nothing", not zeroNormal.bounced and zeroNormal.vx == 10)
	local nan = Rules.bounce(0 / 0, 0, -1, 0, cfg)
	t.check("a NaN velocity bounces nothing and returns a finite velocity", not nan.bounced and nan.vx == 0 and nan.vz == 0)
	local unnormal = Rules.bounce(10, 0, -5, 0, cfg)
	t.near("the normal is normalised (a long normal changes nothing)", unnormal.vx, a.vx, 1e-9)

	t.equal("clampSpeed leaves a slow car alone", select(1, Rules.clampSpeed(3, 4, 10)), 3)
	local cvx, cvz = Rules.clampSpeed(30, 40, 10)
	t.near("clampSpeed scales a fast car to the cap", math.sqrt(cvx * cvx + cvz * cvz), 10, 1e-9)
	t.near("...keeping its direction", cvx / cvz, 30 / 40, 1e-9)
	local zx, zz = Rules.clampSpeed(0 / 0, 1, 10)
	t.check("clampSpeed of NaN is a stop", zx == 0 and zz == 0)

	-- Property: whatever the velocity and normal, a bounce stays finite and under the cap, and a closing car always ends up moving away.
	t.forSeeds("random bounces keep every car finite, capped and moving away", 40, function(_, rng)
		for _ = 1, 200 do
			local vx, vz = rng:NextNumber(-40, 40), rng:NextNumber(-40, 40)
			local angle = rng:NextNumber(0, 2 * math.pi)
			local nxx, nzz = math.cos(angle), math.sin(angle)
			local r = Rules.bounce(vx, vz, nxx, nzz, cfg, rng:NextNumber(-1, 1))
			local speedAfter = math.sqrt(r.vx * r.vx + r.vz * r.vz)
			t.check("a bounce stays finite", r.vx == r.vx and r.vz == r.vz and speedAfter < math.huge)
			t.check("a bounce is capped at MaxBumpSpeed", speedAfter <= cfg.MaxBumpSpeed + 1e-6)
			if r.bounced then
				t.check("a bounced car moves away from the contact", r.vx * nxx + r.vz * nzz > -1e-6)
			end
		end
	end)

	-- Cooldown, volume and the spark cap (AC9) --------------------------------------------------------------------------------------
	t.check("a pair that never touched may bump", Rules.cooldownReady(nil, 5, cfg))
	t.check("a pair that bumped 0.1 s ago may not", not Rules.cooldownReady(4.9, 5, cfg))
	t.check("a pair that bumped BumpCooldown ago may", Rules.cooldownReady(0, cfg.BumpCooldown, cfg))
	t.check("the volume is never silent", Rules.bumpVolume(0, cfg) > 0.1)
	t.equal("the volume is full at MaxBumpSpeed", Rules.bumpVolume(cfg.MaxBumpSpeed, cfg), 1)
	t.equal("the volume never goes above 1", Rules.bumpVolume(1000, cfg), 1)
	t.check("a harder hit is louder", Rules.bumpVolume(20, cfg) > Rules.bumpVolume(5, cfg))
	t.check("a NaN closing speed is the quiet thud", Rules.bumpVolume(0 / 0, cfg) == Rules.bumpVolume(0, cfg))

	local times, allowed = {}, nil
	local fired = 0
	for i = 0, 99 do
		allowed, times = Rules.sparkGate(times, i * 0.01, cfg) -- 100 bursts asked in one second
		if allowed then
			fired += 1
		end
	end
	t.equal("at most SparkMaxPerSecond bursts in one second", fired, cfg.SparkMaxPerSecond)
	allowed, times = Rules.sparkGate(times, 1.5, cfg)
	t.check("a second later bursts are allowed again", allowed)
	t.check("the kept list holds only the last second", #times == 1)

	-- The idle release (AC8) ---------------------------------------------------------------------------------------------------------
	local idle, released = Rules.idleStep(nil, -70, -152, 0, cfg)
	t.check("a car just taken starts the clock", not released and idle.since == 0)
	idle, released = Rules.idleStep(idle, -70.2, -152.1, cfg.IdleSeconds - 1, cfg)
	t.check("not released before IdleSeconds", not released)
	idle, released = Rules.idleStep(idle, -70.2, -152.1, cfg.IdleSeconds, cfg)
	t.check("released once it has not moved a stud in IdleSeconds", released)
	local moving, movedRelease = Rules.idleStep({ x = -70, z = -152, since = 0 }, -55, -152, cfg.IdleSeconds + 5, cfg)
	t.check(
		"a car that moved well over IdleCreepStuds restarts the clock instead",
		not movedRelease and moving.since == cfg.IdleSeconds + 5 and moving.x == -55
	)
	local crawl = { x = 0, z = 0, since = 0 }
	local crawlRelease
	for i = 1, 100 do
		crawl, crawlRelease = Rules.idleStep(crawl, i * 0.5, 0, i, cfg) -- half a stud a second keeps resetting the anchor every 2 s
	end
	t.check("a car that keeps creeping is never idle", not crawlRelease)
	local bad, badRelease = Rules.idleStep({ x = 0, z = 0, since = 0 }, 0 / 0, 0, 1000, cfg)
	t.check("a non-finite position restarts the clock, never releases", not badRelease and bad.since == 1000)

	-- A car crept one stud a minute resets the old anchor every time, so it keeps its bay forever (verifier card 304): the no-input window ends that.
	local creep, creepReleased, creepAt = nil, false, nil
	for second = 0, cfg.IdleSeconds * 3 do
		local x = -70 + math.floor(second / cfg.IdleSeconds) * cfg.IdleStuds * 1.1 -- 1.1 studs once a minute
		creep, creepReleased = Rules.idleStep(creep, x, -152, second, cfg)
		if creepReleased then
			creepAt = second
			break
		end
	end
	t.check("a car crept a stud a minute is released", creepReleased)
	t.check("...at the end of its second window at the latest", creepAt ~= nil and creepAt <= cfg.IdleSeconds * 2)
	-- A client that sends throttle 0.2 while creeping must not hold the bay: idleStep takes no input at all (card 304, code review).
	t.equal("idleStep reads no input argument: five parameters at most", debug.info(Rules.idleStep, "a"), 5)
	local drove, droveReleased = nil, false
	for second = 0, cfg.IdleSeconds * 3 do
		drove, droveReleased = Rules.idleStep(drove, -70 + second * 0.5, -152, second, cfg)
		if droveReleased then
			break
		end
	end
	t.check("a car really moving (half a stud a second) is not released", not droveReleased)
	local circling, circlingReleased = nil, false
	for second = 0, cfg.IdleSeconds * 3 do
		local angle = second / 6 -- a lap about every 38 s, radius 20: back near the start at times, never within IdleCreepStuds all window
		circling, circlingReleased = Rules.idleStep(circling, -70 + 20 * math.cos(angle), -152 + 20 * math.sin(angle), second, cfg)
		if circlingReleased then
			break
		end
	end
	t.check("a car driven in circles is not released just because it passes its start", not circlingReleased)
	local held, heldReleased = nil, false
	for second = 0, cfg.IdleSeconds + 2 do
		held, heldReleased = Rules.idleStep(held, -70, -152, second, cfg) -- pinned on the rail whatever the pedal does
		if heldReleased then
			break
		end
	end
	t.check("a car pinned against the rail for IdleSeconds is released", heldReleased)
	local oldState: any = { x = 0, z = 0, since = 0 } -- a state from before the window fields existed
	local _, oldReleased = Rules.idleStep(oldState, 0, 0, cfg.IdleSeconds, cfg)
	t.check("a state without the window fields still works", oldReleased and oldState.wsince == 0)

	-- A bay that stays "returning" (verifier card 303) ---------------------------------------------------------------------------------
	local glide = cfg.ParkDelay + cfg.ReturnSeconds
	t.check(
		"returnOverdue: not during the glide or the slack",
		not Rules.returnOverdue(10, 10 + glide, cfg) and not Rules.returnOverdue(10, 10 + glide + cfg.ReturnSlackSeconds, cfg)
	)
	t.check("returnOverdue: once the slack has passed", Rules.returnOverdue(10, 10 + glide + cfg.ReturnSlackSeconds + 0.01, cfg))
	t.check(
		"returnOverdue: never for a bay that was not marked, or a bad clock",
		not Rules.returnOverdue(nil, 1000, cfg) and not Rules.returnOverdue(0 / 0, 1000, cfg) and not Rules.returnOverdue(0, math.huge, cfg)
	)
	t.check("the slack is smaller than the 10 s the verifier saw", glide + cfg.ReturnSlackSeconds < 10)

	-- A sitter in a bay that is not "taken", and a free car left away from its bay (Backlog 316, verifier rerun 1118) ----------------------
	t.check(
		"FreeSitterSeconds is longer than the 5 Hz tick and well under the glide, so a normal exit is never counted",
		cfg.FreeSitterSeconds > 1 / cfg.TickHz and cfg.FreeSitterSeconds < glide
	)
	t.check("HomeTolerance is above the audit's 0.5 stud and below a drag", cfg.HomeTolerance > 0.5 and cfg.HomeTolerance < 5)
	local since, evict = Rules.intruderStep(nil, false, 100, cfg)
	t.check("intruderStep: an empty seat has no clock and nobody to put out", since == nil and evict == false)
	since, evict = Rules.intruderStep(nil, true, 0, cfg)
	t.check("intruderStep: the clock starts when the seat is first seen occupied, nobody is put out yet", since == 0 and evict == false)
	since, evict = Rules.intruderStep(since, true, 0 + cfg.FreeSitterSeconds - 0.01, cfg)
	t.check("intruderStep: still waiting just before FreeSitterSeconds", since == 0 and evict == false)
	since, evict = Rules.intruderStep(since, true, 0 + cfg.FreeSitterSeconds, cfg)
	t.check("intruderStep: put out at FreeSitterSeconds, and the clock restarts", evict == true and since == 0 + cfg.FreeSitterSeconds)
	since, evict = Rules.intruderStep(since, true, 0 + cfg.FreeSitterSeconds + 0.2, cfg)
	t.check("intruderStep: not again at once", evict == false)
	since, evict = Rules.intruderStep(since, false, 200, cfg)
	t.check("intruderStep: the seat emptied, the clock is dropped", since == nil and evict == false)
	since, evict = Rules.intruderStep(0 / 0, true, 5, cfg)
	t.check("intruderStep: a bad clock restarts rather than puts anybody out", since == 5 and evict == false)
	since, evict = Rules.intruderStep(1, true, math.huge, cfg)
	t.check("intruderStep: a bad now does nothing", since == nil and evict == false)
	t.check("awayFromHome: at its bay and within the tolerance is home", not Rules.awayFromHome(0, cfg) and not Rules.awayFromHome(cfg.HomeTolerance, cfg))
	t.check(
		"awayFromHome: a dragged car (the 10 studs the verifier saw) is away",
		Rules.awayFromHome(10, cfg) and Rules.awayFromHome(cfg.HomeTolerance + 0.01, cfg)
	)
	t.check(
		"awayFromHome: a bad distance is not away",
		not Rules.awayFromHome(0 / 0, cfg) and not Rules.awayFromHome(nil, cfg) and not Rules.awayFromHome(math.huge, cfg)
	)

	-- Spectator sparks read from positions (Backlog 315, verifier rerun 1118: a client gets no Touched for cars it does not simulate) -----------
	t.check(
		"the spark check is at most about 30 Hz and keeps well under a second of history",
		cfg.SparkCheckSeconds >= 1 / 60 and cfg.SparkCheckSeconds <= 0.1 and cfg.SparkClosingWindow <= 0.5
	)
	t.check(
		"the pair gap is a little over the rail's (the cars bounce away fast) and well under a car",
		cfg.SparkPairGap >= cfg.BumpRailGap and cfg.SparkPairGap < cfg.PuckDiameter / 2
	)
	do
		local touching, nx, nz, dist = Rules.carPairContact(0, 0, cfg.PuckDiameter, 0, cfg)
		t.check("carPairContact: two cars edge to edge touch, the normal points from b to a", touching and nx == -1 and nz == 0 and dist == cfg.PuckDiameter)
		touching, nx, nz = Rules.carPairContact(6, 8, 0, 0, cfg)
		t.check(
			"carPairContact: far apart is not a contact, the normal is still the unit vector from b to a",
			not touching and math.abs(nx - 0.6) < 1e-9 and math.abs(nz - 0.8) < 1e-9
		)
		touching = Rules.carPairContact(0, 0, cfg.PuckDiameter + cfg.SparkPairGap, 0, cfg)
		t.check("carPairContact: exactly SparkPairGap from touching still counts", touching)
		touching = Rules.carPairContact(0, 0, cfg.PuckDiameter + cfg.SparkPairGap + 0.01, 0, cfg)
		t.check("carPairContact: just past SparkPairGap does not", not touching)
		touching, nx, nz = Rules.carPairContact(2, 2, 2, 2, cfg)
		t.check("carPairContact: two cars on one spot have no direction, so no contact", not touching and nx == 0 and nz == 0)
		for _, bad in { 0 / 0, math.huge, -math.huge } do
			t.check(
				"carPairContact: a non-finite position (" .. tostring(bad) .. ") is no contact",
				not (Rules.carPairContact(bad, 0, 0, 0, cfg)) and not (Rules.carPairContact(0, 0, 0, bad, cfg))
			)
		end
		t.check(
			"touching: a bad distance is not touching",
			not Rules.touching(nil, cfg) and not Rules.touching(0 / 0, cfg) and Rules.touching(cfg.PuckDiameter, cfg)
		)
	end
	do
		local closing, kept, nearest = Rules.pairClosing(nil, 10, 0, cfg)
		t.check("pairClosing: a first sample has nothing to compare", closing == 0 and #kept == 1 and nearest == 10)
		closing, kept, nearest = Rules.pairClosing(kept, 9, 0.1, cfg)
		t.near("pairClosing: ten studs a second of closing is read", closing, 10, 1e-9)
		t.check("pairClosing: the nearest is this sample's", nearest == 9 and #kept == 2)
		closing, kept = Rules.pairClosing(kept, 9.5, 0.2, cfg)
		t.near("pairClosing: the fastest of the window counts, not the last step (the pair already moved apart)", closing, (10 - 9.5) / 0.2, 1e-9)
		closing, kept = Rules.pairClosing(kept, 12, 0.2 + cfg.SparkClosingWindow + 0.01, cfg)
		t.check("pairClosing: samples older than the window are dropped, and a pair moving apart is not closing", closing == 0 and #kept == 1)
		closing = Rules.pairClosing({ { t = 1, d = 5 } }, 8, 1.1, cfg)
		t.check("pairClosing: a pair moving apart reads 0, never a negative speed", closing == 0)
		closing, kept = Rules.pairClosing({ { t = 5, d = 5 } }, 4, 5, cfg)
		t.check("pairClosing: a sample from the same instant is not divided by zero", closing == 0 and #kept == 2)
		closing, kept = Rules.pairClosing({ { t = 1, d = 5 } }, 0 / 0, 1.1, cfg)
		t.check("pairClosing: a bad distance reads nothing and keeps nothing", closing == 0 and #kept == 0)
	end

	-- The whole position-based reading the spectator's client does each check, on a head-on bounce seen only through positions: two cars 10 studs
	-- apart close at 12 studs/s each and rebound at BumpKick; exactly one burst, at the first contact, however the checks fall against the bounce.
	local function spectate(distanceAt, from, to, step)
		local history, wasNear, bursts, lastBurst = {}, false, 0, nil
		local now = from
		while now <= to do
			local dist = distanceAt(now)
			local closing, nearest
			closing, history, nearest = Rules.pairClosing(history, dist, now, cfg)
			local near = Rules.touching(nearest, cfg)
			if near and not wasNear and closing >= cfg.BumpMinClosing and Rules.cooldownReady(lastBurst, now, cfg) then
				bursts += 1
				lastBurst = now
			end
			wasNear = near
			now += step
		end
		return bursts
	end
	local gap = cfg.PuckDiameter
	local function headOn(now: number): number -- 10 studs apart, closing 24 studs/s, contact at 0.1833 s, rebound at BumpKick
		local contact = (10 - gap) / 24
		if now < contact then
			return 10 - 24 * now
		end
		return gap + cfg.BumpKick * (now - contact)
	end
	for _, step in { cfg.SparkCheckSeconds, 1 / 60, 0.05, 0.1 } do
		t.equal(("a head-on bounce sampled every %.3f s makes one burst"):format(step), spectate(headOn, 0, 1.5, step), 1)
	end
	t.equal(
		"two cars resting edge to edge make none",
		spectate(function()
			return gap
		end, 0, 2, cfg.SparkCheckSeconds),
		0
	)
	t.equal(
		"a scrape (closing under BumpMinClosing) makes none",
		spectate(function(now: number)
			return 7 - (cfg.BumpMinClosing - 0.5) * now
		end, 0, 1.2, cfg.SparkCheckSeconds),
		0
	)
	t.equal(
		"cars that never come near make none",
		spectate(function(now: number)
			return 30 - 5 * now
		end, 0, 2, cfg.SparkCheckSeconds),
		0
	)
	t.equal(
		"a pair that bumps again two seconds later makes a second burst",
		spectate(function(now: number)
			return headOn(now % 2)
		end, 0, 4, cfg.SparkCheckSeconds),
		2
	)

	-- The spectator's whole pair check (BumperRules.newPairBook, pairsDue, sweepPairs; BumperDrive.checkCarPairs only feeds it the cars) ----
	local function car(key: string, x: number, z: number, ghosted: boolean?)
		return { key = key, x = x, z = z, ghosted = ghosted == true }
	end
	-- Runs checks every `step` seconds from `from` to `to`; `carsAt(now)` returns the list of cars. Returns the hits and the book.
	local function sweep(carsAt, from: number, to: number, step: number, book)
		book = book or Rules.newPairBook()
		local hits, now = 0, from
		while now <= to do
			local cars = carsAt(now)
			hits += Rules.sweepPairs(book, cars, #cars, now, cfg)
			now += step
		end
		return hits, book
	end
	local function twoCars(distanceAt, ghostedAt)
		return function(now: number)
			return { car("A", 0, 0), car("B", distanceAt(now), 0, ghostedAt ~= nil and ghostedAt(now)) }
		end
	end
	for _, step in { cfg.SparkCheckSeconds, 1 / 60, 0.05, 0.1 } do
		t.equal(("sweepPairs: a head-on bounce checked every %.3f s makes one hit"):format(step), (sweep(twoCars(headOn), 0, 1.5, step)), 1)
	end
	t.equal("sweepPairs: two cars resting edge to edge make none", (sweep(
		twoCars(function()
			return gap
		end),
		0,
		2,
		cfg.SparkCheckSeconds
	)), 0)

	-- A watcher who comes into range part way through an approach (R-0044, sparks-320 run B: the first bump after a watcher entered range made no
	-- burst in the engine). The pair book is empty then (BumperRules.pairsClear ran on every check while out of range). Whenever the first check
	-- falls before the cars touch, with two or more samples of the approach, that bump is read: one hit. Entering at the very frame of contact
	-- gives one sample and no closing speed: no hit, by design (the bump is already over when it is first seen).
	local contactAt = (10 - gap) / 24
	for _, enterAt in { 0, 0.03, 0.06, 0.09, 0.12, contactAt - 0.07 } do
		local book = Rules.newPairBook()
		sweep(twoCars(headOn), 0, enterAt - 0.001, 0.033, book) -- watched earlier
		Rules.pairsClear(book) -- ...then out of range (every check cleared the book)...
		local hits = sweep(twoCars(headOn), enterAt, 1.5, cfg.SparkCheckSeconds, book) -- ...and back in range at enterAt
		t.equal(("sweepPairs: a watcher entering range at %.3f s (contact at %.3f s) still sees the first bump"):format(enterAt, contactAt), hits, 1)
	end
	do
		local _, late = sweep(twoCars(headOn), contactAt + 0.05, contactAt + 0.05, cfg.SparkCheckSeconds)
		t.equal("sweepPairs: a pair first seen after contact has one sample and no hit", late.hits, 0)
	end

	-- Prune: a pair whose car left the list (out of range, destroyed) is dropped, and the book does not grow
	local book = Rules.newPairBook()
	local cars3 = { car("A", 0, 0), car("B", 20, 0), car("C", 40, 0) }
	Rules.sweepPairs(book, cars3, 3, 0, cfg)
	t.equal("sweepPairs: three cars make three pairs", book.count, 3)
	Rules.sweepPairs(book, { car("A", 0, 0), car("B", 20, 0) }, 2, 0.1, cfg)
	t.equal("sweepPairs: a car that left takes its pairs with it", book.count, 1)
	Rules.sweepPairs(book, { car("B", 20, 0), car("A", 0, 0) }, 2, 0.2, cfg)
	t.equal("sweepPairs: the same two cars in the other order are still one pair", book.count, 1)
	Rules.sweepPairs(book, { car("B", 20, 0) }, 1, 0.3, cfg)
	t.equal("sweepPairs: one car alone has no pair", book.count, 0)
	t.check("sweepPairs: and its rows are gone too", next(book.states) == nil)
	Rules.sweepPairs(book, cars3, 3, 0.4, cfg)
	Rules.pairsClear(book)
	t.check("pairsClear: forgets every pair (nobody near enough to see a spark)", book.count == 0 and next(book.states) == nil)
	Rules.pairsClear(book) -- and is safe on an empty book
	-- many checks and many cars coming and going: the history arrays stay about SparkClosingWindow long and the count never exceeds the pairs
	local longBook = Rules.newPairBook()
	local widest = 0
	for i = 0, 2000 do
		local now = i * cfg.SparkCheckSeconds
		local cars = { car("A", 0, 0), car("B", 20, 0) }
		if i % 7 ~= 0 then
			table.insert(cars, car("C" .. (i % 5), 40, 0))
		end
		Rules.sweepPairs(longBook, cars, #cars, now, cfg)
		for _, row in longBook.states do
			for _, state in row do
				widest = math.max(widest, #state.ts)
				assert(#state.ts == state.n and #state.ds == state.n, "history arrays hold only live samples")
			end
		end
	end
	t.check("sweepPairs: a pair's history stays about SparkClosingWindow long", widest <= math.ceil(cfg.SparkClosingWindow / cfg.SparkCheckSeconds) + 2)
	t.check("sweepPairs: pairs never pile up (at most 2 + 1 of the 5 C cars at once)", longBook.count <= 3)
	local hostile = Rules.newPairBook()
	t.equal(
		"sweepPairs: a NaN position makes no hit and no state worth keeping",
		Rules.sweepPairs(hostile, { car("A", 0 / 0, 0), car("B", 1, 0) }, 2, 0, cfg),
		0
	)

	-- Teleport: a car moved by the server (re-parked, snapped) is not a bump, however it lands
	local jump = cfg.SparkTeleportJump
	t.check("SparkTeleportJump is above one check of a real bounce and under the rink", jump > cfg.MaxBumpSpeed * 2 * cfg.SparkCheckSeconds * 3 and jump < 40)
	t.equal("a car re-parked next to a resting neighbour makes no spark", (sweep(
		twoCars(function(now: number)
			return if now < 0.5 then 40 else gap
		end),
		0,
		2,
		cfg.SparkCheckSeconds
	)), 0)
	t.equal(
		"a re-park to touching, then a real bounce a second later, still makes one",
		(
			sweep(
				twoCars(function(now: number)
					if now < 0.5 then
						return 40
					elseif now < 1 then
						return gap
					elseif now < 2 then
						return 30 -- driven apart (and moved again), long enough that the pair is clearly not touching
					end
					return headOn(now - 2)
				end),
				0,
				4,
				cfg.SparkCheckSeconds
			)
		),
		1
	)
	t.equal("a jump just under the limit is still read as a drive (the bounce is not hidden)", (sweep(
		twoCars(function(now: number)
			return if now < 0.5 then gap + jump - 0.5 else gap - 0.1
		end),
		0,
		1,
		cfg.SparkCheckSeconds
	)), 1)

	-- Ghost: a car gliding home passes through its neighbours, it does not bump them
	local function glide(now: number): number -- B sweeps through A at 15 studs/s
		return 15 - 15 * now
	end
	t.equal("a ghosted car gliding through a neighbour makes no spark", (sweep(
		twoCars(glide, function()
			return true
		end),
		0,
		2,
		cfg.SparkCheckSeconds
	)), 0)
	t.equal("the same glide with nobody ghosted would (it is the filter that stops it)", (sweep(twoCars(glide), 0, 0.9, cfg.SparkCheckSeconds)), 1)
	t.equal("a car that is no longer ghosted and bumps a neighbour is a bump again", (sweep(
		twoCars(headOn, function(now: number)
			return now < 0.05
		end),
		0,
		1.5,
		cfg.SparkCheckSeconds
	)), 1)

	-- Throttle (about 30 Hz): a check runs once SparkCheckSeconds have passed since the last one that ran
	local throttled = Rules.newPairBook()
	t.check("pairsDue: the first check runs", Rules.pairsDue(throttled, 5, cfg))
	t.check("pairsDue: one frame later (1/120 s) it does not", not Rules.pairsDue(throttled, 5 + 1 / 120, cfg))
	t.check("pairsDue: a skipped check does not move the clock", Rules.pairsDue(throttled, 5 + cfg.SparkCheckSeconds, cfg))
	local ran = 0
	local clockBook = Rules.newPairBook()
	for frame = 0, 599 do -- ten seconds of 60 Hz frames
		if Rules.pairsDue(clockBook, frame / 60, cfg) then
			ran += 1
		end
	end
	t.check("pairsDue: 60 frames a second run the check 15 to 30 times a second", ran >= 150 and ran <= 300)

	-- The spark cap on a crowd of bumps: ten cars in five pairs all bump on one check, the gate lets SparkMaxPerSecond through
	local crowd, pairs5 = {}, 5
	for i = 1, pairs5 do
		table.insert(crowd, car("L" .. i, 0, i * 30))
		table.insert(crowd, car("R" .. i, 10, i * 30))
	end
	local crowdBook = Rules.newPairBook()
	Rules.sweepPairs(crowdBook, crowd, #crowd, 0, cfg)
	for i = 1, pairs5 do
		crowd[2 * i].x = gap -- all five pairs come together in 0.1 s (the first sweep put them 10 apart)
	end
	-- a jump of 10 is under the teleport limit and closes at about 40 studs/s
	local hitCount = Rules.sweepPairs(crowdBook, crowd, #crowd, 0.25, cfg)
	t.equal("five pairs that bump on one check are five hits", hitCount, pairs5)
	local times, fired = {}, 0
	for _ = 1, hitCount do
		local allowed
		allowed, times = Rules.sparkGate(times, 0.25, cfg)
		if allowed then
			fired += 1
		end
	end
	t.equal("and the spark cap lets SparkMaxPerSecond of them burst", fired, cfg.SparkMaxPerSecond)

	-- Bays (AC1, AC7) ----------------------------------------------------------------------------------------------------------------------
	t.equal("an empty parked bay is free", Rules.bayState(false, false), "free")
	t.equal("a bay with a driver is taken", Rules.bayState(true, false), "taken")
	t.equal("a car on its way home is returning, even with nobody in it", Rules.bayState(false, true), "returning")
	t.equal("returning wins over occupied", Rules.bayState(true, true), "returning")
	t.check("the prompt is on for a free bay", Rules.promptOn("free", true))
	t.check("the prompt is off while taken", not Rules.promptOn("taken", true))
	t.check("the prompt is off while returning", not Rules.promptOn("returning", true))
	t.check("the prompt is off when the ride is switched off", not Rules.promptOn("free", false))

	-- Exit spots (AC3) --------------------------------------------------------------------------------------------------------------------
	for i, bay in Plan.Bays do
		local spot = Rules.exitSpotFor(Plan, i)
		t.check(
			"bay " .. i .. " exit is on the deck",
			spot.x >= Plan.Deck.minX and spot.x <= Plan.Deck.maxX and spot.z >= Plan.Deck.minZ and spot.z <= Plan.Deck.maxZ
		)
		t.check("bay " .. i .. " exit is outside the rail, never on the rink", not Rules.avatarOnRink(spot.x, spot.y, spot.z, Plan))
		t.equal("bay " .. i .. " exit is the plan's", spot.x, bay.exit.x)
	end
	t.equal("an unknown bay falls back to a real one", Rules.exitSpotFor(Plan, 99).x, Plan.Bays[#Plan.Bays].exit.x)
	t.equal("a NaN bay falls back to the first", Rules.exitSpotFor(Plan, 0 / 0).x, Plan.Bays[1].exit.x)

	-- The client's seat changes (P4 follow-up: a direct seat swap between cars starts the new car's ride) -----------------------------------
	do
		local carA, carB = {}, {}
		t.equal("nothing to do with no ride and no car seat", Rules.rideAction(nil, nil), "none")
		t.equal("sitting in a car starts a ride", Rules.rideAction(nil, carA), "start")
		t.equal("getting out stops it", Rules.rideAction(carA, nil), "stop")
		t.equal("the same car changes nothing", Rules.rideAction(carA, carA), "none")
		t.equal("moving from one car's seat to another's swaps the ride", Rules.rideAction(carA, carB), "swap")
	end

	-- The rail's contact normal (P4: the client's rail bump) ----------------------------------------------------------------------------
	do
		local r, reach = Plan.Inner, 3.7
		local function n(x, z)
			local nx, nz = Rules.railNormal(x, z, r, reach)
			return nx, nz
		end
		local nx, nz = n(r.minX + 2.8, -150)
		t.check("the west rail pushes east", nx == 1 and nz == 0)
		nx, nz = n(r.maxX - 2.8, -150)
		t.check("the east rail pushes west", nx == -1 and nz == 0)
		nx, nz = n(-70, r.minZ + 2.8)
		t.check("the north rail pushes south", nx == 0 and nz == 1)
		nx, nz = n(-70, r.maxZ - 2.8)
		t.check("the south rail pushes north", nx == 0 and nz == -1)
		nx, nz = n(-70, -152)
		t.check("the middle of the floor meets no rail", nx == nil and nz == nil)
		nx, nz = n(r.minX + 3, r.minZ + 2)
		t.check("in a corner the nearer side wins", nx == 0 and nz == 1)
		nx, nz = n(r.minX + 2, r.minZ + 2)
		t.check("a tie in a corner goes to the x side", nx == 1 and nz == 0)
		nx, nz = Rules.railNormal(0 / 0, 0, r, reach)
		t.check("a NaN position meets no rail", nx == nil and nz == nil)
	end
	local copy = Rules.exitSpotFor(Plan, 1)
	copy.x = 1e9
	t.check("exitSpotFor returns a copy", Plan.Bays[1].exit.x ~= 1e9)
	local near, nearBay = Rules.nearestExit(Plan, -51, -150)
	t.equal("an avatar found at the east end is put at the east bay's spot", nearBay, 6)
	t.equal("...on the deck", near.z, Plan.Bays[6].exit.z)
	t.equal("nearestExit of a NaN point still answers", select(2, Rules.nearestExit(Plan, 0 / 0, 0 / 0)) ~= nil, true)
end
