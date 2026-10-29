-- Snack Drop: the server's replay must match the client's own count, and
-- impossible movement must not pay.

return function(t)
	local V2 = t.Vector2
	local Sim = t.load("src/shared/Sim/SnackDrop.luau")
	local Game = t.load("src/server/Games/SnackDrop.luau")
	local C = t.load("src/shared/Config.luau").SnackDrop

	local seed = 424242
	local schedule = Sim.schedule(seed)
	local again = Sim.schedule(seed)
	t.check("schedule is deterministic", #again.snacks == #schedule.snacks and again.snacks[10].x == schedule.snacks[10].x)
	t.check("schedule has snacks, balls and mowers", #schedule.snacks > 40 and #schedule.hazards > 3 and #schedule.mowers == 2)

	-- A bot chases the next reachable snack, sampling at 10 Hz like the client
	local times, points = { 0 }, { V2.new(0, C.StartZ) }
	local function rawPos(time)
		if time <= times[1] then
			return points[1]
		end
		for i = 2, #times do
			if time <= times[i] then
				local a = (time - times[i - 1]) / math.max(times[i] - times[i - 1], 1e-6)
				return points[i - 1]:Lerp(points[i], a)
			end
		end
		return points[#points]
	end
	local evaluator = Sim.evaluator(schedule, rawPos)
	local pos = points[1]
	local time = 0
	while time < C.RoundSeconds do
		time += 0.1
		local best, bestLand = nil, math.huge
		for _, s in schedule.snacks do
			local land = Sim.landTime(s.t, s.speed)
			if s.t <= time and land > time and land < bestLand then
				if (V2.new(s.x, s.z) - pos).Magnitude / C.PlayerSpeed <= land - time + 0.05 then
					best, bestLand = s, land
				end
			end
		end
		if best and not evaluator:stunnedAt(time) then
			local d = V2.new(best.x, best.z) - pos
			if d.Magnitude > 0 then
				pos += d.Unit * math.min(d.Magnitude, C.PlayerSpeed * 0.1)
			end
		end
		table.insert(times, time)
		table.insert(points, pos)
		evaluator:advance(time)
	end
	local client = evaluator.result
	t.check("bot catches snacks", client.caught > 10)

	local function serverScore(samples, playedSeconds)
		local result
		local g = Game.new({
			send = function() end,
			finish = function(r)
				result = r
			end,
		})
		g.seed = seed
		g.schedule = Sim.schedule(seed)
		g.startAt = t.clock.now - playedSeconds
		g:addSamples(samples)
		g:finish()
		return result
	end

	local samples = {}
	for i = 2, #times do
		table.insert(samples, { times[i], points[i].X, points[i].Y })
	end
	local server = serverScore(samples, C.RoundSeconds + 1)
	t.equal("server score matches the client", server.score, client.score)
	t.equal("server catches match the client", server.caught, client.caught)
	t.equal("server stuns match the client", server.stuns, client.stuns)

	-- Teleporting onto every snack is held to what running could reach
	local cheat = {}
	for _, s in schedule.snacks do
		table.insert(cheat, { Sim.landTime(s.t, s.speed) - 0.01, s.x, s.z })
	end
	local cheated = serverScore(cheat, C.RoundSeconds + 1)
	t.check("teleport cheat can't catch everything", cheated.caught < #schedule.snacks * 0.75)

	-- Leaving early only counts the time actually played
	local early = serverScore(samples, 10)
	t.check("leaving at 10s counts only the first 10s", early.caught < client.caught)

	-- A missed snack rests on the floor for the grace period and can still be picked up
	local function groundPickup(arriveAfterLanding)
		local snack = { t = 0, x = 10, z = 0, speed = 10, golden = false, kind = 1 }
		local land = Sim.landTime(snack.t, snack.speed)
		local only = { snacks = { snack }, hazards = {}, mowers = {} }
		local e = Sim.evaluator(only, function(time)
			return if time < land + arriveAfterLanding then V2.new(-10, 0) else V2.new(10, 0)
		end)
		local kinds = {}
		for _, h in e:advance(C.RoundSeconds) do
			table.insert(kinds, h.kind)
		end
		return e.result.caught, table.concat(kinds, ",")
	end
	local caught, kinds = groundPickup(C.GroundGraceSeconds * 0.5)
	t.equal("walking onto a landed snack in time collects it", caught, 1)
	t.equal("it lands, then is caught", kinds, "land,catch")
	caught, kinds = groundPickup(C.GroundGraceSeconds + 0.2)
	t.equal("arriving after the grace period is too late", caught, 0)
	t.equal("it lands, then is missed", kinds, "land,miss")
end
