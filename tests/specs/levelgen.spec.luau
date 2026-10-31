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

	local SEEDS = 500
	local unreachable, badLength, badTokens, fallbacks, rampBroken = 0, 0, 0, 0, 0
	local minPoints, maxPoints, minDoor, maxDoor = math.huge, 0, math.huge, 0
	local checksums = {}
	local distinct = 0
	for seed = 1, SEEDS do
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
	end
	t.equal("every level is reachable", unreachable, 0)
	t.equal("every level has a fair length", badLength, 0)
	t.equal("every level's tokens are worth a fair amount", badTokens, 0)
	t.equal("no seed falls back to the hand-made course", fallbacks, 0)
	t.check(("levels differ across seeds (%d distinct of %d)"):format(distinct, SEEDS), distinct >= SEEDS * 0.9)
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
end
