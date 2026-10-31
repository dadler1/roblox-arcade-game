-- Run and Escape: jumping, pits and checkpoints, crushers, bots and the
-- blaster, tokens, the exit bonus, the server's replay, and a search bot
-- that proves the real level can be finished in time.

return function(t)
	local Sim = t.load("src/shared/Sim/RunEscape.luau")
	local Gen = t.load("src/shared/Sim/RunEscapeGen.luau")
	local SEED = 777
	local Level = Gen.generate(SEED) -- the real game builds each round from a seed
	local Game = t.load("src/server/Games/RunEscape.luau")
	local C = t.load("src/shared/Config.luau").RunEscape

	local J, F, FAST = Sim.JUMP, Sim.FIRE, Sim.FAST

	local function level(over)
		local lv = { door = 1000, checkpoints = { 0 }, ground = { { -10, 1000 } }, platforms = {}, movers = {}, crushers = {}, bots = {}, tokens = {} }
		for k, v in over do
			lv[k] = v
		end
		return lv
	end

	-- Runs until x passes `jumpAt`, then holds `jumpBits` for `holdTicks`.
	local function jumpGap(gapEnd, holdTicks, extraBits)
		local s = Sim.new(level({ ground = { { -10, 10 }, { gapEnd, 100 } } }))
		local held = 0
		for _ = 1, 240 do
			local bits = extraBits or 0
			if s.x >= 9.5 and held < holdTicks then
				bits += J
				held += 1
			end
			Sim.step(s, bits)
		end
		return s
	end
	t.check("a tap clears a 4-block gap", jumpGap(14, 1).falls == 0)
	t.check("a tap doesn't clear an 8-block gap", jumpGap(18, 1).falls > 0)
	t.check("holding jump while running fast does", jumpGap(18, 30, FAST).falls == 0)

	-- Falling into a pit respawns at the last checkpoint
	local s = Sim.new(level({ checkpoints = { 0, 5 }, ground = { { -10, 20 }, { 40, 100 } } }))
	for _ = 1, 300 do
		Sim.step(s, 0)
	end
	t.check("falling respawns at the checkpoint", s.falls >= 1 and s.cp == 2 and s.x < 25)

	-- Crushers only hurt while slamming or down
	local crush = level({ crushers = { { 3, 3, 0 } } })
	local _, upPhase = Sim.crusherAt(crush.crushers[1], 0.1)
	local _, downPhase = Sim.crusherAt(crush.crushers[1], 2.3)
	t.check("crusher cycle goes up then down", upPhase == "up" and downPhase == "down")
	s = Sim.new(crush)
	s.x = 3
	local crushed = false
	for _ = 1, 200 do
		s.x = 3 -- stand still underneath
		for _, e in Sim.step(s, 0) do
			crushed = crushed or e.reason == "crush"
		end
	end
	t.check("standing under a crusher gets you crushed", crushed)

	-- Bots stun on contact; the blaster knocks them out and they drop a token
	s = Sim.new(level({ bots = { { "vac", 6, 6, 0, 0 } } }))
	for _ = 1, 60 do
		Sim.step(s, 0)
	end
	t.check("touching a bot stuns you", s.stuns == 1)
	s = Sim.new(level({ bots = { { "vac", 6, 6, 0, 0 } } }))
	Sim.step(s, F)
	for _ = 1, 90 do
		Sim.step(s, 0)
	end
	t.check("a blaster shot knocks the bot out", s.botDead[1] == true and s.stuns == 0)
	t.equal("and you pick up the silver token it drops", s.counts[2], 1)

	-- Tokens and the exit bonus
	s = Sim.new(level({ door = 12, tokens = { { 4, 0.8, 1 }, { 6, 3.2, 4 } } }))
	local jumped = false
	while not s.done do
		local bits = 0
		if s.x > 4.6 and not jumped then
			bits = J
			jumped = true
		end
		Sim.step(s, bits)
	end
	local r = Sim.result(s)
	t.check("tokens score by tier", r.counts[1] == 1 and r.counts[4] == 1 and r.points == 5)
	t.check("escaping early earns a time bonus", r.escaped and r.bonus == (Sim.RoundTicks - s.finishedAt) // C.TickRate)

	-- The real level can be finished: a lookahead bot plays it
	local ACTIONS = { 0, J, FAST, FAST + J, Sim.SLOW, Sim.SLOW + J }
	local function rollout(state, first, second)
		local c = Sim.clone(state)
		local before = c.falls + c.stuns
		for i = 1, 40 do
			Sim.step(c, if i <= 8 then first else second)
		end
		return c.x - 60 * (c.falls + c.stuns - before) + (if c.done and c.finishedAt then 1000 else 0)
	end
	local inputs = {}
	local bot = Sim.new(Level)
	local fireNext = true
	while not bot.done do
		local best, bestScore = 0, -math.huge
		for _, a in ACTIONS do
			for _, b in ACTIONS do
				local score = rollout(bot, a, b)
				if score > bestScore then
					best, bestScore = a, score
				end
			end
		end
		for i = 1, 8 do
			local bits = best + (if fireNext and i <= 2 then F else 0)
			if #inputs == 0 or inputs[#inputs][2] ~= bits then
				table.insert(inputs, { bot.tick + 1, bits })
			end
			Sim.step(bot, bits)
		end
		fireNext = not fireNext
	end
	local played = Sim.result(bot)
	t.check("a careful player escapes before time runs out", played.escaped)
	t.check("with time to spare", played.bonus >= 5)
	t.check("and scores well", played.points >= 40)

	-- Replaying the recorded inputs gives the same run
	local again = Sim.replay(inputs, Sim.RoundTicks, Level)
	t.check("replay matches the live run", again.tick == bot.tick and again.points == bot.points and again.finishedAt == bot.finishedAt)

	-- The server replays reported inputs and pays the same score
	local result
	local server = Game.new({
		seed = SEED,
		send = function() end,
		finish = function(res)
			result = res
		end,
	})
	server:start()
	server.startAt = t.clock.now - C.RoundSeconds - 1
	for i = 1, #inputs, 50 do
		server:input(1, { inputs = table.move(inputs, i, math.min(i + 49, #inputs), 1, {}) })
	end
	server:input(1, { done = true })
	t.equal("server replay pays the same score", result.score, played.score)
	t.check("server agrees they escaped", result.escaped == true)

	-- Inputs claimed ahead of the server clock are ignored
	local result2
	local early = Game.new({
		send = function() end,
		finish = function(res)
			result2 = res
		end,
	})
	early:start()
	early.startAt = t.clock.now - 2
	early:input(1, { inputs = { { 3000, FAST } } })
	early:input(1, { done = true })
	t.check("future inputs don't count", #early.inputs == 0 and not result2.escaped)
end
