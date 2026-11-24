-- Snake: deterministic simulation, and the server's replay of a client game.

return function(t)
	local Sim = t.load("src/shared/Sim/Snake.luau")
	local Game = t.load("src/server/Games/Snake.luau")

	-- Same seed and turns give the same game
	local function run(seed, turns)
		local s = Sim.new(seed)
		while not s.dead and s.step < 400 do
			Sim.step(s, turns[s.step + 1])
		end
		return s
	end
	local turns = {}
	for step = 1, 400, 7 do
		turns[step] = ({ "U", "L", "D", "R" })[(step // 7) % 4 + 1]
	end
	local a, b = run(12345, turns), run(12345, turns)
	t.check("deterministic", a.step == b.step and a.fruit == b.fruit and a.fruitCell == b.fruitCell)

	local s = Sim.new(1)
	Sim.step(s, "L")
	t.equal("reversing is ignored", s.dir, "R")
	Sim.step(s, "U")
	t.equal("a valid turn applies", s.dir, "U")

	-- A bot plays; the server replays its turns and must count the same fruit
	local seed
	local paid
	local game = Game.new({
		send = function(_, data)
			seed = seed or data.seed
		end,
		finish = function(result)
			paid = result.fruit
		end,
	})
	-- A fixed seed keeps the bot's game the same every run
	game.seed = 777
	game.sim = Sim.new(game.seed)
	game:start()
	game.startedAt = t.clock.now - 120 -- plenty of real time has passed
	local client = Sim.new(seed)
	local function toward(state)
		local n = state.n
		local hx, hy = (state.body[1] - 1) % n, (state.body[1] - 1) // n
		local fx, fy = (state.fruitCell - 1) % n, (state.fruitCell - 1) // n
		if fx > hx and Sim.canTurn(state.dir, "R") then
			return "R"
		elseif fx < hx and Sim.canTurn(state.dir, "L") then
			return "L"
		elseif fy > hy and Sim.canTurn(state.dir, "D") then
			return "D"
		elseif fy < hy and Sim.canTurn(state.dir, "U") then
			return "U"
		end
		return nil
	end
	while not client.dead and client.step < 300 do
		local before = client.dir
		Sim.step(client, toward(client))
		if client.dir ~= before then
			game:input(1, { turn = { step = client.step, dir = client.dir } })
		end
	end
	game:input(1, { done = client.step })
	t.check("bot ate some fruit", client.fruit > 0)
	t.equal("server replay pays the same fruit", paid, client.fruit)

	-- Claiming many steps with no time passed pays nothing
	local paid2
	local cheat = Game.new({
		send = function() end,
		finish = function(r)
			paid2 = r.fruit
		end,
	})
	cheat:start()
	cheat:input(1, { done = 300 })
	t.equal("instant 300-step claim pays 0", paid2, 0)

	-- A turn needs a whole step number (security audit M2, card 336): 2.5, NaN and infinity are dropped, 5 is kept.
	local strict = Game.new({ send = function() end, finish = function() end })
	strict:start()
	strict:input(1, { turn = { step = 2.5, dir = "U" } })
	strict:input(1, { turn = { step = 0 / 0, dir = "U" } })
	strict:input(1, { turn = { step = math.huge, dir = "U" } })
	t.equal("a fractional, NaN or infinite turn step is dropped", next(strict.turns), nil)
	strict:input(1, { turn = { step = 5, dir = "U" } })
	t.equal("a whole turn step is kept", strict.turns[5], "U")
end
