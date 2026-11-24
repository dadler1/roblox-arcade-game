-- The Mountain Racers driver bot (scripts/studio/racer-driver.luau): its plan finishes real tracks without a crash, its paced sends
-- (never more than the server accepts ahead of its clock) give the server the same finish as the plan, and the helper stays Studio only.

return function(t)
	local Sim = t.load("src/shared/Sim/Racer.luau")
	local Gen = t.load("src/shared/Sim/RacerTrackGen.luau")
	local Game = t.load("src/server/Games/MountainRacers.luau")
	local C = t.load("src/shared/Config.luau").MountainRacers
	local fs = require("@lune/fs")

	local source = fs.readFile("scripts/studio/racer-driver.luau")
	local globals = _G :: any
	globals.RbxtestRacerDriverAsModule = true
	local Driver = require("../../scripts/studio/racer-driver")
	globals.RbxtestRacerDriverAsModule = nil

	-- The plan drives a seeded track to the finish with no crash
	for _, seed in { 1, 2, 3, 4321 } do
		local plan = Driver.plan(Sim, Gen.generate(seed))
		t.check(("seed %d: the plan finishes"):format(seed), plan.finishedAt ~= nil)
		t.equal(("seed %d: the plan has no crash"):format(seed), plan.crashes, 0)
		t.check(("seed %d: the plan is inside the time limit"):format(seed), plan.finishedAt ~= nil and plan.finishedAt / C.TickRate < C.TimeLimitSeconds - 10)
		t.check(("seed %d: the plan changes steering in order"):format(seed), #plan.inputs > 0 and plan.inputs[1][1] >= 1)
	end

	-- The yield hook runs every N decisions
	local yields = 0
	Driver.plan(Sim, Gen.generate(1), function()
		yields += 1
	end, 50)
	t.check("the plan yields now and then", yields > 3)

	-- due() hands out inputs in order, up to a tick, once each
	local list = { { 1, 1 }, { 10, 0 }, { 20, 2 }, { 35, 0 } }
	local chunk, cursor = Driver.due(list, 1, 10)
	t.equal("due: the first two inputs", #chunk, 2)
	t.equal("due: the cursor moves past them", cursor, 3)
	chunk, cursor = Driver.due(list, cursor, 19)
	t.equal("due: nothing before the next tick", #chunk, 0)
	chunk, cursor = Driver.due(list, cursor, 100)
	t.check("due: the rest at the end", #chunk == 2 and cursor == 5 and chunk[2][1] == 35)

	-- line(): scalars and the length of tables, keys sorted
	t.equal("line: sorted keys, table lengths", Driver.line({ b = 2, a = "x", c = { 1, 2, 3 } }), "a=x b=2 c=#3")

	-- Paced like Studio: a send every 0.1 s, AHEAD ticks in front of the clock (20). The real server takes the same inputs and finishes the run
	-- the plan promised.
	local SEED = 4321
	local plan = Driver.plan(Sim, Gen.generate(SEED))
	local result
	local server = Game.new({
		seed = SEED,
		players = { 1 },
		send = function() end,
		frame = function() end,
		finish = function(r)
			result = r
		end,
	})
	server:start()
	local startAt = t.clock.now + 4
	server.startAt = startAt
	local sendCursor = 1
	local refused = 0
	for k = 1, 1300 do
		t.clock.now = startAt + k * 0.1
		local now = math.floor((t.clock.now - startAt) * C.TickRate)
		local sendChunk
		sendChunk, sendCursor = Driver.due(plan.inputs, sendCursor, now + 20)
		local before = #server.inputs[1]
		server:input(1, { inputs = sendChunk, upTo = now })
		if #server.inputs[1] - before ~= #sendChunk then
			refused += 1
		end
		server:tick()
		if result then
			break
		end
	end
	t.check("the paced run ends the race", result ~= nil)
	t.equal("the server accepted every paced send", refused, 0)
	t.check("the server finishes the driver", result ~= nil and result.finished[1] == true)
	t.equal("the server's finish time is the plan's", result and result.times[1], plan.finishedAt)
	t.equal("the server counts no crash", result and result.crashes[1], 0)
	t.equal("the driver wins a race it drives alone", result and result.places[1], 1)

	-- Studio only: the helper refuses elsewhere, sends only the remote a client sends, and src holds no hook for it
	t.check(
		"the helper refuses outside Studio",
		source:find("RunService:IsStudio()", 1, true) ~= nil and source:find("refused: this driver runs in Studio only", 1, true) ~= nil
	)
	t.check(
		"the helper fires only MatchInput",
		source:find("FireServer(match.id, { inputs = chunk, upTo = now })", 1, true) ~= nil and select(2, source:gsub(":FireServer%(", "")) == 1
	)
	local code = {}
	for line in source:gmatch("[^\n]+") do
		if not line:match("^%s*%-%-") then
			table.insert(code, line)
		end
	end
	t.check("the helper's code does not use a dev command", table.concat(code, "\n"):find("DevCommands", 1, true) == nil)
	local main = fs.readFile("src/server/Main.server.luau")
	t.check("the server does not mention the helper", main:find("racer-driver", 1, true) == nil and main:find("RbxtestRacerDriver", 1, true) == nil)
end
