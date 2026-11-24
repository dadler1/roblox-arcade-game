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
		-- The client sends a few samples every 0.25 s; the server reads at most 100 entries of one message.
		for i = 1, #samples, 100 do
			g:addSamples(table.move(samples, i, math.min(i + 99, #samples), 1, {}))
		end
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

	-- Forged samples (card 0562b6): the server keeps only samples it can trust. Every stored
	-- point must be a finite spot on the floor, and every stored time must rise and not be in
	-- the future. A session is built by hand so the test can read what was kept.
	local function session(playedSeconds)
		local g = Game.new({ send = function() end, finish = function() end })
		g.seed = seed
		g.schedule = Sim.schedule(seed)
		g.startAt = t.clock.now - playedSeconds
		return g
	end
	-- The 1.0 below is TIME_SLACK in the server file.
	local function onFloor(g)
		local ok = #g.times == #g.points
		for i, p in g.points do
			local x, z = p.X, p.Y
			if not (x == x and z == z and math.abs(x) <= C.HalfWidth and math.abs(z) <= C.HalfDepth) then
				ok = false
			end
			if i > 1 and not (g.times[i] > g.times[i - 1] and g.times[i] <= g:roundTime() + 1.0) then
				ok = false
			end
		end
		return ok
	end
	local nan, inf = 0 / 0, math.huge

	local g = session(20)
	g:addSamples({ { 1, nan, 0 }, { 2, 0, nan }, { 3, nan, nan } })
	t.equal("NaN positions are dropped", #g.times, 1)

	g = session(20)
	g:addSamples({ { nan, 1, 1 }, { inf, 1, 1 }, { -inf, 1, 1 }, { 1e300, 1, 1 } })
	t.equal("NaN, infinite and huge times are dropped", #g.times, 1)

	g = session(20)
	g:addSamples({ { 1, inf, -inf }, { 2, 1e300, -1e300 }, { 3, -inf, inf } })
	t.check("infinite and huge positions are kept on the floor", #g.times > 1 and onFloor(g))

	g = session(20)
	g:addSamples({ "x", 7, true, {}, { 1 }, { 1, 2 }, { "1", 2, 3 }, { 1, "2", 3 }, { 1, 2, "3" }, { 1, nil, 3 }, { x = 1, y = 2, z = 3 } })
	t.equal("samples that are not three numbers are dropped", #g.times, 1)

	for _, bad in { "text", 5, true, nan } do
		g = session(20)
		g:addSamples(bad)
		t.equal("a samples value of type " .. type(bad) .. " (" .. tostring(bad) .. ") is ignored", #g.times, 1)
	end
	g = session(20)
	g:addSamples(nil)
	t.equal("a nil samples value is ignored", #g.times, 1)

	g = session(20)
	g:addSamples({ { 5, 0, 0 }, { 4, 1, 1 }, { 5, 2, 2 }, { 3, 3, 3 }, { 6, 0, 0 } })
	t.deepEqual("out-of-order and repeated times are dropped", g.times, { 0, 5, 6 })

	g = session(10)
	g:addSamples({ { 5, 0, 0 }, { 11.5, 1, 1 }, { 30, 2, 2 }, { 54, 3, 3 } })
	t.deepEqual("a time ahead of the server clock is dropped", g.times, { 0, 5 })

	g = session(100)
	g:addSamples({ { C.RoundSeconds + 5, 0, 0 }, { 400, 0, 0 } })
	t.equal("a time past the end of the round is dropped", #g.times, 1)

	g = session(20)
	g:addSamples({ { 1, 100, 100 }, { 2, -100, -100 } })
	t.check("off-floor positions are clamped to the floor", #g.times == 3 and onFloor(g))
	t.check("and the run speed still limits the move", (g.points[2] - g.points[1]).Magnitude <= C.PlayerSpeed * 1.1 * 1 + 0.31)

	-- Many samples a hair apart cannot move the player: the slack for a sample shrinks with the gap (review of card 0562b6).
	local tiny = {}
	for i = 1, 1450 do
		tiny[i] = { i * 1e-6, 18, -11 }
	end
	g = session(20)
	g:addSamples(tiny)
	t.check("1450 samples 1e-6 s apart move the player under 1 stud", (g.points[#g.points] - g.points[1]).Magnitude < 1)
	-- ...and the same samples at the client's own gap (0.1 s) still get the full slack each.
	g = session(20)
	g:addSamples({ { 0.1, 18, -11 } })
	t.near("a sample 0.1 s on may move run speed plus the full slack", (g.points[2] - g.points[1]).Magnitude, C.PlayerSpeed * 1.1 * 0.1 + 0.3, 1e-6)

	-- More samples than the cap: the extra ones are ignored, the cap is exact.
	local flood = {}
	for i = 1, 5000 do
		flood[i] = { i * 0.01, 0, 0 }
	end
	g = session(55)
	for i = 1, #flood, 100 do
		g:addSamples(table.move(flood, i, math.min(i + 99, #flood), 1, {}))
	end
	t.equal("a flood sent in batches stops at the sample cap", #g.times, 2000)
	g:addSamples({ { 54, 1, 1 } })
	t.equal("and later batches add nothing", #g.times, 2000)

	-- One message reads at most 100 entries (card 6af5dc6c): a table of junk or of samples cannot cost a full scan.
	g = session(55)
	g:addSamples(table.move(flood, 1, 5000, 1, {}))
	t.equal("one message of 5000 samples keeps at most 100", #g.times, 101)
	local junk = {}
	for i = 1, 500 do
		junk[i] = "junk"
	end
	junk[501] = { 1, 2, 3 }
	g = session(20)
	g:addSamples(junk)
	t.equal("a valid sample after 500 junk entries is not read", #g.times, 1)
	g = session(20)
	g:addSamples(table.move(junk, 402, 501, 1, {}))
	t.equal("a valid sample as the 100th entry is read", #g.times, 2)
	-- A forfeit carries its samples like any batch, so it has the same cap.
	g = session(55)
	g:input(1, { forfeit = true, samples = table.move(flood, 1, 5000, 1, {}) })
	t.equal("a forfeit message is held to the same cap", #g.times, 101)
	t.equal("and the forfeit still ends the run", g.alive, false)

	-- A forger cannot beat the honest score by any of these tricks.
	local forged = { { 1, nan, nan }, { 2, inf, inf }, { 1e300, 0, 0 } }
	for _, s in schedule.snacks do
		table.insert(forged, { Sim.landTime(s.t, s.speed) - 0.01, s.x * 1e6, s.z * 1e6 })
	end
	local forgedResult = serverScore(forged, C.RoundSeconds + 1)
	t.check("forged samples never score more than the honest run", forgedResult.score <= server.score)
	t.check("forged samples give a finite score", forgedResult.score == forgedResult.score and forgedResult.score < inf)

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
