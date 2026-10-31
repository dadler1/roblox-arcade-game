-- Mountain Racers: steering, barriers, crashes and recovery, boosts, bumps
-- and ramps, finishing order, a bot that drives the real track cleanly,
-- and the server stepping each car from its reported inputs.

return function(t)
	local Sim = t.load("src/shared/Sim/Racer.luau")
	local TrackGen = t.load("src/shared/Sim/RacerTrackGen.luau")
	local SEED = 4321
	local Track = TrackGen.generate(SEED) -- the real game builds each race from a seed
	local Game = t.load("src/server/Games/MountainRacers.luau")
	local C = t.load("src/shared/Config.luau").MountainRacers

	local L, R = Sim.LEFT, Sim.RIGHT
	local function track(obstacles)
		return { length = 1000, halfWidth = 12, obstacles = obstacles }
	end
	local function drive(car, ticks, bits)
		for _ = 1, ticks do
			Sim.step(car, bits or 0)
		end
	end

	-- Steering has inertia, and barriers keep the car on the road
	local car = Sim.new(track({}))
	drive(car, 1, R)
	t.check("steering builds up, not instantly", car.vx > 0 and car.vx < C.SteerSpeed)
	drive(car, 30, R)
	t.equal("then reaches full steering speed", car.vx, C.SteerSpeed)
	drive(car, 120, R)
	t.equal("the barrier stops the car at the edge", car.x, 12 - C.CarHalfWidth)

	-- Rocks crash you; you recover in place and are briefly protected
	car = Sim.new(track({ { "rock", 50, 0, 2 }, { "rock", 56, 0, 2 } }))
	drive(car, 90)
	t.equal("hitting a rock crashes", car.crashes, 1)
	local crashedAt = car.d
	drive(car, math.floor(C.CrashSeconds * C.TickRate) - 60)
	t.check("a crashed car stops in place", math.abs(car.d - crashedAt) < 0.01 and Sim.crashed(car))
	drive(car, 90)
	t.check("then drives on without crashing again straight away", not Sim.crashed(car) and car.crashes == 1 and car.speed > 0)

	-- Steering through a gap in a log avoids it
	car = Sim.new(track({ { "log", 60, -12, 4 } }))
	drive(car, 40, R)
	drive(car, 120)
	t.equal("a gap in the log gets you through", car.crashes, 0)
	car = Sim.new(track({ { "log", 60, -12, 4 } }))
	drive(car, 160)
	t.equal("driving into the log crashes", car.crashes, 1)

	-- Boosts speed you up and don't stack
	car = Sim.new(track({ { "boost", 20, -3, 3, 20 }, { "boost", 45, -3, 3, 20 } }))
	local plain = Sim.new(track({}))
	drive(car, 90)
	drive(plain, 90)
	t.check("a boost strip speeds you up", car.speed > plain.speed + 5)
	t.equal("a second strip while boosting isn't a new boost", car.boosts, 1)

	-- Bumps cost speed; a ramp jumps a log across the whole road
	car = Sim.new(track({ { "bump", 30, -12, 12 } }))
	plain = Sim.new(track({}))
	drive(car, 60)
	drive(plain, 60)
	t.check("a bump costs some speed", car.speed < plain.speed)
	car = Sim.new(track({ { "ramp", 100, -6, 6 }, { "log", 130, -12, 12 } }))
	drive(car, 300)
	t.equal("the ramp jumps the log", car.crashes, 0)

	-- Finishing order: finishers by time, then by distance; leavers last
	local a, b, c, d = Sim.new(track({})), Sim.new(track({})), Sim.new(track({})), Sim.new(track({}))
	a.finishedAt, b.finishedAt = 900, 800
	c.d, d.d = 700, 950
	local places = Sim.rank({ { car = a }, { car = b }, { car = c }, { car = d, out = true } })
	t.check("finishing order", places[2] == 1 and places[1] == 2 and places[3] == 3 and places[4] == 4)

	-- A lookahead bot drives the real track without crashing
	local ACTIONS = { 0, L, R }
	local inputs = {}
	local bot = Sim.new(Track)
	while not bot.finishedAt and bot.tick < Sim.LimitTicks do
		local best, bestScore = 0, -math.huge
		for _, first in ACTIONS do
			for _, second in ACTIONS do
				local probe = Sim.clone(bot)
				for i = 1, 36 do
					Sim.step(probe, if i <= 6 then first else second)
				end
				local score = probe.d - 1000 * (probe.crashes - bot.crashes) - math.abs(probe.x) * 0.01
				if score > bestScore then
					best, bestScore = first, score
				end
			end
		end
		for _ = 1, 6 do
			if #inputs == 0 or inputs[#inputs][2] ~= best then
				table.insert(inputs, { bot.tick + 1, best })
			end
			Sim.step(bot, best)
		end
	end
	t.check("the track can be driven cleanly", bot.finishedAt ~= nil and bot.crashes == 0)
	t.check("in a sensible time", bot.finishedAt and bot.finishedAt / C.TickRate < C.TimeLimitSeconds - 10)

	-- The server steps each car from its inputs and ranks them
	local result
	local frames = 0
	local server = Game.new({
		seed = SEED,
		players = { 1, 2, 3 },
		send = function() end,
		frame = function()
			frames += 1
		end,
		finish = function(r)
			result = r
		end,
	})
	server:start()
	server.startAt = t.clock.now - C.TimeLimitSeconds -- the whole race has been played
	-- Racer 1 drives the bot's line; racer 2 drives straight (and crashes); racer 3 leaves
	server:input(1, { inputs = inputs, upTo = bot.finishedAt })
	server:input(2, { inputs = {}, upTo = Sim.LimitTicks })
	server:leave(3)
	server:tick()
	t.check("the race ends once everyone still racing is done", result ~= nil)
	t.equal("the clean driver wins", result.places[1], 1)
	t.equal("the crasher is second", result.places[2], 2)
	t.check("the leaver is last and marked out", result.places[3] == 3 and result.out[3])
	t.equal("the server's finish time matches the client's", result.times[1], bot.finishedAt)
	t.check("crashes are counted", result.crashes[2] > 0 and result.crashes[1] == 0)

	-- Inputs from the future are ignored
	local early = Game.new({ players = { 1 }, send = function() end, frame = function() end, finish = function() end })
	early:start()
	early.startAt = t.clock.now - 1
	early:input(1, { inputs = { { 3000, R } }, upTo = 3000 })
	t.check("future inputs and progress are ignored", #early.inputs[1] == 0 and early.cars[1].tick < 3000)
end
