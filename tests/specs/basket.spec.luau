-- Basket Toss: every spot can be scored but the same shot doesn't keep
-- working, scoring and streaks, shot timing, and the server's replay.

return function(t)
	local Sim = t.load("src/shared/Sim/BasketToss.luau")
	local Game = t.load("src/server/Games/BasketToss.luau")
	local C = t.load("src/shared/Config.luau").BasketToss

	local a, b = Sim.spots(99), Sim.spots(99)
	t.check("spots are deterministic", a[5].x == b[5].x and a[5].y == b[5].y and a[5].wind == b[5].wind)

	t.equal("meter starts empty", Sim.meter(0), 0)
	t.equal("meter is full after the rise", Sim.meter(C.MeterRiseSeconds), 1)
	t.equal("then drains back to empty", Sim.meter(C.MeterRiseSeconds * 2), 0)
	t.equal("halfway up is half power", Sim.meter(C.MeterRiseSeconds / 2), 0.5)

	-- Finds a shot that scores from `spot` at time `time`, or nil. A coarse pass (every 4th power
	-- step) finds a shot cheaply; only when it finds none does the full 1% grid run, so "nil"
	-- still means no shot on the whole grid scores.
	local function solve(spot, time)
		for _, step in { 4, 1 } do
			for angle = C.MinAngle, C.MaxAngle do
				for p = 0, 100, step do
					local shot = Sim.fly(time, spot.x, spot.y, angle, p / 100, Sim.windAt(spot, time))
					if shot.made then
						return angle, p / 100
					end
				end
			end
		end
		return nil
	end

	-- Fairness: every spot is makeable early and late in the round
	local spots = Sim.spots(4242)
	local allEarly, allLate = true, true
	for i = 1, 12 do
		allEarly = allEarly and solve(spots[i], 5) ~= nil
		allLate = allLate and solve(spots[i], 40) ~= nil
	end
	t.check("every spot can be scored in stage 1", allEarly)
	t.check("every spot can be scored with the moving hoop and wind", allLate)

	-- Challenge: the shot that scored from one spot rarely scores from the next
	local repeats = 0
	for i = 1, 12 do
		local angle, power = solve(spots[i], 5)
		local next = spots[i + 1]
		if angle and Sim.fly(5, next.x, next.y, angle, power, 0).made then
			repeats += 1
		end
	end
	t.check("repeating the last winning shot mostly misses", repeats <= 3)

	-- Random shots mostly miss
	local made = 0
	for i = 1, 400 do
		local s = spots[i % 12 + 1]
		local angle = C.MinAngle + (i * 37) % (C.MaxAngle - C.MinAngle + 1)
		if Sim.fly(5, s.x, s.y, angle, (i * 53) % 101 / 100, 0).made then
			made += 1
		end
	end
	t.check("random shots score under 15% of the time", made < 60)

	-- Scoring, spots and streaks
	local g = Sim.newGame(4242)
	local time = 1
	local function sink()
		local angle, power = solve(g.spots[g.spot], time)
		local shot = Sim.shoot(g, time, angle, power)
		time = shot.endTime + 0.05
		return shot
	end
	local first = g.spot
	local s1 = sink()
	t.check("a made shot scores and moves to the next spot", s1.made and g.spot == first + 1 and s1.points >= C.Points)
	t.equal("far spots are worth more", s1.points, if g.spots[first].far then C.FarPoints else C.Points)
	sink()
	local s3 = sink()
	t.check("three in a row catches fire", s3.fire and g.onFire)
	local base = if g.spots[g.spot].far then C.FarPoints else C.Points
	local s4 = sink()
	t.equal("baskets on fire count double", s4.points, base * C.FireMultiplier)
	local spotBefore = g.spot
	local miss = Sim.shoot(g, time, C.MinAngle, 0)
	t.check("a miss ends the fire and keeps the spot", miss and not miss.made and not g.onFire and g.spot == spotBefore)

	-- Timing rules
	local g2 = Sim.newGame(1)
	local shot = Sim.shoot(g2, 2, 45, 0.5)
	t.equal("no second shot while the ball is in the air", Sim.shoot(g2, 2.05, 45, 0.5), nil)
	t.check("the next shot is allowed once it lands", Sim.shoot(g2, shot.endTime, 45, 0.5) ~= nil)
	t.equal("no shots after the round", Sim.shoot(Sim.newGame(1), C.RoundSeconds + 0.1, 45, 0.5), nil)
	t.equal("bad values are rejected", Sim.shoot(Sim.newGame(1), 0 / 0, 45, 0.5), nil)

	-- The server replays a bot's round and pays the same score
	local seed
	local result
	local server = Game.new({
		send = function(_, data)
			seed = seed or data.seed
		end,
		finish = function(r)
			result = r
		end,
	})
	server:start()
	server.startAt = t.clock.now - C.RoundSeconds - 5 -- the whole round has been played
	local client = Sim.newGame(seed)
	local clock = 0.5
	while clock < C.RoundSeconds do
		local s = client.spots[client.spot]
		local angle, power = solve(s, clock)
		local taken = Sim.shoot(client, clock, angle or 45, power or 0.5)
		if not taken then
			break
		end
		server:input(1, { shot = { clock, taken.angle, taken.power } })
		clock = taken.endTime + 0.3
	end
	server:input(1, { done = true })
	t.check("bot scores", client.score > 10)
	t.equal("server replay pays the same score", result.score, client.score)
	t.equal("server counts the same baskets", result.baskets, client.baskets)

	-- Shots claimed in the future are ignored
	local result2
	local early = Game.new({
		send = function() end,
		finish = function(r)
			result2 = r
		end,
	})
	early:start()
	early:input(1, { shot = { 30, 45, 0.5 } })
	early:input(1, { done = true })
	t.equal("a shot from the future isn't counted", result2.shots, 0)

	-- Card 6bc424: two client lines of src/client/Games/BasketToss.luau that no other spec pinned (review arcade-polish-live-code). The
	-- release handler must (1) refuse a shot before the round's ready time and (2) send the meter's power once, as Sim.meter gives it
	-- (a doubled power would be clamped by the server, but the on-screen shot and the paid shot would differ). The replay contract's
	-- MARKER_PATTERNS are not touched; these are source pins in this spec.
	do
		local fs = require("@lune/fs")
		local source = fs.readFile("src/client/Games/BasketToss.luau"):gsub("\r\n", "\n")
		local function at(text: string, from: number?): number?
			return (source:find(text, from or 1, true))
		end
		t.check(
			"ready(t) allows a shot only inside the round and after the ready time",
			at("return g ~= nil and t >= 0 and t <= C.RoundSeconds and t >= g.readyAt") ~= nil
		)
		local guard = at("if not ready(t) then\n\t\t\t\treturn\n\t\t\tend\n\t\t\tlocal power = Sim.meter(os.clock() - from)")
		t.check("the release returns before it reads the meter when ready(t) is false", guard ~= nil)
		local shoot = at("local shot = Sim.shoot(g, t, aim, power)", guard)
		t.check("the shot is built from that power, after the guard", guard ~= nil and shoot ~= nil)
		t.check("the sent power is the meter's, unscaled", at("local power = Sim.meter(os.clock() - from)\n") ~= nil)
		t.check("the shot line sends the shot's own angle and power", at("ctx.send({ shot = { t, shot.angle, shot.power } })") ~= nil)
		local uses = 0
		for _ in source:gmatch("Sim%.meter%(") do
			uses += 1
		end
		t.equal("the client reads Sim.meter twice: the shot's power and the meter display", uses, 2)
		t.check("the display lights the segments from the meter alone", at("local lit = math.floor(power * METER_SEGMENTS + 0.5)") ~= nil)
	end
end
