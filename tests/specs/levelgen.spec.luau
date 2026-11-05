-- Seeded level generators: the same seed gives the same level, every level can
-- be finished, and lengths, token values and difficulty stay in range.

return function(t)
	local Gen = t.load("src/shared/Sim/RunEscapeGen.luau")
	local Default = t.load("src/shared/Sim/RunEscapeLevel.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.RunEscape
	local G = C.Gen

	-- Run and Escape ---------------------------------------------------------
	t.check("the hand-made course passes the reachability check", Gen.reachable(Default))
	do
		local broken = { door = 100, checkpoints = { 0 }, ground = { { -10, 20 }, { 40, 120 } }, platforms = {}, movers = {} }
		t.check("a 20-block gap is not reachable", not Gen.reachable(broken))
		local wall = { door = 100, checkpoints = { 0 }, ground = { { -10, 30 }, { 50, 120 } }, platforms = { { 36, 44, 9 } }, movers = {} }
		t.check("a ledge that is too high does not bridge a gap", not Gen.reachable(wall))
		local steps = { door = 100, checkpoints = { 0 }, ground = { { -10, 30 }, { 50, 120 } }, platforms = { { 33, 38, 2 }, { 41, 46, 3 } }, movers = {} }
		t.check("climbable ledges bridge a gap", Gen.reachable(steps))
	end

	local a, b = Gen.generate(12345), Gen.generate(12345)
	t.equal("the same seed builds the same level", Gen.checksum(a), Gen.checksum(b))
	t.check("a different seed builds a different level", Gen.checksum(Gen.generate(12346)) ~= Gen.checksum(a))

	-- 50 seeds per generator loop (was 500, then 200: the loops took 20-30 s of the suite budget; every
	-- assertion is kept, and the 0.9/0.99 distinct-level ratios scale with the count).
	local SEEDS = 50
	local unreachable, badLength, badTokens, fallbacks, rampBroken = 0, 0, 0, 0, 0
	local minPoints, maxPoints, minDoor, maxDoor = math.huge, 0, math.huge, 0
	local checksums = {}
	local distinct = 0
	t.forSeeds("run and escape levels", SEEDS, function(seed)
		local brokenBefore = unreachable + badLength + badTokens + fallbacks
		local level = Gen.generate((seed * 2654435761) % 2147483647)
		if level == Default then
			fallbacks += 1
		end
		if not Gen.reachable(level) then
			unreachable += 1
		end
		local startToExit = level.checkpoints[#level.checkpoints]
		local points = Gen.tokenPoints(level)
		minPoints, maxPoints = math.min(minPoints, points), math.max(maxPoints, points)
		minDoor, maxDoor = math.min(minDoor, level.door), math.max(maxDoor, level.door)
		if points < G.TokenPointsMin or points > G.TokenPointsMax then
			badTokens += 1
		end
		if level.door < G.DoorMin or level.door > G.DoorMax or startToExit <= 0 then
			badLength += 1
		end
		local sum = Gen.checksum(level)
		if not checksums[sum] then
			checksums[sum] = true
			distinct += 1
		end
		-- The doors are reachable in time at the default run speed
		if level.door / C.RunSpeed > C.RoundSeconds - 15 then
			badLength += 1
		end
		t.equal(("seed %d builds a valid level"):format(seed), unreachable + badLength + badTokens + fallbacks, brokenBefore)
	end)
	t.equal("every level is reachable", unreachable, 0)
	t.equal("every level has a fair length", badLength, 0)
	t.equal("every level's tokens are worth a fair amount", badTokens, 0)
	t.equal("no seed falls back to the hand-made course", fallbacks, 0)
	t.check(("levels differ across seeds (%d distinct of %d)"):format(distinct, SEEDS), t.singleSeed or distinct >= SEEDS * 0.9)
	print(("    run and escape, %d seeds: tokens %d-%d points, door at %d-%d"):format(SEEDS, minPoints, maxPoints, minDoor, maxDoor))

	-- Difficulty never drops from one chunk to the next (by tier)
	local ramp = true
	for i = 2, #G.TierAt do
		ramp = ramp and G.TierAt[i] >= G.TierAt[i - 1]
	end
	t.check("the tier ramp only rises", ramp)
	-- A respawn drops you at a chunk's start, so hazards stay clear of it
	local clear = true
	for _, chunk in Gen.Chunks do
		for _, c in chunk.crushers or {} do
			clear = clear and c[1] >= 8
		end
		for _, b in chunk.bots or {} do
			clear = clear and b[2] >= 8
		end
	end
	t.check("hazards start 8+ blocks into every chunk", clear)
	for _, chunk in Gen.Chunks do
		t.check("chunk " .. chunk.id .. " starts and ends on ground", chunk.ground[1][1] <= 0 and chunk.ground[#chunk.ground][2] >= chunk.length)
	end

	-- Mountain Racers ----------------------------------------------------------
	local RGen = t.load("src/shared/Sim/RacerTrackGen.luau")
	local Racer = t.load("src/shared/Sim/Racer.luau")
	local RDefault = t.load("src/shared/Sim/RacerTrack.luau")
	local R = Config.MountainRacers
	local RG = R.Gen

	t.check("the hand-made track passes passable()", RGen.passable(RDefault) and RGen.inCorridor(RDefault))
	do
		local blocked = { length = 1000, halfWidth = 12, obstacles = { { "log", 100, -12, 12 } } }
		t.check("a log across the whole road is not passable", not RGen.passable(blocked))
		local jumped = { length = 1000, halfWidth = 12, obstacles = { { "ramp", 80, -6, 6 }, { "log", 105, -12, 12 } } }
		t.check("a log behind a ramp is passable", RGen.passable(jumped))
		local tight = { length = 1000, halfWidth = 12, obstacles = { { "rock", 100, -8, 6 }, { "rock", 100, 2.5, 2.5 }, { "rock", 100, 8.5, 3.5 } } }
		t.check("a lane narrower than the car is not passable", not RGen.passable(tight))
	end

	-- The clean-run time formula matches the Sim
	do
		local length = RGen.lengthFor(RG.TargetSeconds)
		local car = Racer.new({ length = length, halfWidth = 12, obstacles = {} })
		while not car.finishedAt do
			Racer.step(car, 0)
		end
		t.check("a clean run takes the target time", math.abs(car.finishedAt / R.TickRate - RG.TargetSeconds) <= RG.TargetSeconds * 0.1)
		t.check("and the formula agrees with the Sim", math.abs(RGen.cleanSeconds(length) - car.finishedAt / R.TickRate) < 0.1)
		t.check("well under the time limit", RG.TargetSeconds * 1.1 < R.TimeLimitSeconds)
	end

	local ra, rb = RGen.generate(4242), RGen.generate(4242)
	t.equal("the same seed builds the same track", RGen.checksum(ra), RGen.checksum(rb))
	t.check("a different seed builds a different track", RGen.checksum(RGen.generate(4243)) ~= RGen.checksum(ra))

	local rBad, rDefaults, rUnsorted, rEasyBroken = 0, 0, 0, 0
	local rSums, rDistinct = {}, 0
	t.forSeeds("mountain tracks", SEEDS, function(seed)
		local brokenBefore = rBad + rDefaults + rUnsorted + rEasyBroken
		local track = RGen.generate((seed * 2654435761) % 2147483647)
		if track == RDefault then
			rDefaults += 1
		end
		if not RGen.passable(track) or not RGen.inCorridor(track) then
			rBad += 1
		end
		local sorted = true
		for i = 2, #track.obstacles do
			sorted = sorted and track.obstacles[i][2] >= track.obstacles[i - 1][2]
		end
		if not sorted then
			rUnsorted += 1
		end
		-- Only the easy kinds before EasyDistance: no ramp, narrow pass or three-log rows
		for _, o in track.obstacles do
			if
				o[2] < RG.EasyDistance
				and (o[1] == "ramp" or (o[1] == "rock" and o[4] >= 4) or (o[1] == "log" and o[3] > -12 and o[4] < 12 and o[3] < 0 and o[4] > 0))
			then
				rEasyBroken += 1
			end
		end
		local sum = RGen.checksum(track)
		if not rSums[sum] then
			rSums[sum] = true
			rDistinct += 1
		end
		t.equal(("seed %d builds a valid track"):format(seed), rBad + rDefaults + rUnsorted + rEasyBroken, brokenBefore)
	end)
	t.equal("every track is passable and inside the road", rBad, 0)
	t.equal("no seed falls back to the hand-made track", rDefaults, 0)
	t.equal("obstacles are sorted by distance", rUnsorted, 0)
	t.equal("the hard kinds wait until EasyDistance", rEasyBroken, 0)
	t.check(("tracks differ across seeds (%d distinct of %d)"):format(rDistinct, SEEDS), t.singleSeed or rDistinct >= SEEDS * 0.99)

	-- A ramp-over-log row is cleared at every speed a ramp can be met at
	for _, ramp in { 600, 1200, 2100 } do
		local track = { length = ramp + 400, halfWidth = 12, obstacles = { { "ramp", ramp, -6, 6 }, { "log", ramp + 25, -12, 12 } } }
		local car = Racer.new(track)
		car.d = ramp - 100
		car.speed = R.BaseSpeed + (R.MaxSpeed - R.BaseSpeed) * math.clamp(car.d / R.RampDistance, 0, 1)
		for _ = 1, 500 do
			Racer.step(car, 0)
		end
		t.equal(("a ramp over a log at d=%d is cleared"):format(ramp), car.crashes, 0)
	end

	-- A lookahead bot drives a few generated tracks without crashing
	local ACTIONS = { 0, Racer.LEFT, Racer.RIGHT }
	for _, seed in { 11, 222, 3333 } do
		local track = RGen.generate(seed)
		local bot = Racer.new(track)
		while not bot.finishedAt and bot.tick < Racer.LimitTicks do
			local best, bestScore = 0, -math.huge
			for _, first in ACTIONS do
				for _, second in ACTIONS do
					local probe = Racer.clone(bot)
					for i = 1, 36 do
						Racer.step(probe, if i <= 6 then first else second)
					end
					local score = probe.d - 1000 * (probe.crashes - bot.crashes) - math.abs(probe.x) * 0.01
					if score > bestScore then
						best, bestScore = first, score
					end
				end
			end
			for _ = 1, 6 do
				Racer.step(bot, best)
			end
		end
		t.check(
			("seed %d can be driven cleanly in a fair time"):format(seed),
			bot.finishedAt ~= nil and bot.crashes == 0 and bot.finishedAt / R.TickRate < RG.TargetSeconds * 1.15
		)
	end
end
