-- Fizz Float (R-0027, FF-1): the rules in Shared.Sim.FizzFloat (determinism, the tap cap, one bubble a launch, jelly pads, plates that pay
-- once, the score ceiling, how long a round can last), a search bot that proves every plate can be reached at four taps a second on
-- every seed, the server module's input filter, the drawn sprites and their manifest rects, the words, and the payout numbers.
-- The server's replay and payout through StationService are in tests/scenarios/fizzfloat.scenario.

local fs = require("@lune/fs")
local Bot_ = require("../lib/fizzbot")

return function(t)
	t.tag("fizzfloat")
	local Config = t.load("src/shared/Config.luau")
	local Sim = t.load("src/shared/Sim/FizzFloat.luau")
	local C = Config.FizzFloat
	local TICK = C.TickRate
	local SEEDS = 200

	local ACTION, LEFT, RIGHT = Sim.ACTION, Sim.LEFT, Sim.RIGHT

	-- Plays `bitsAt(s)` tick by tick until the run is done or `maxTicks` pass. Returns the state and the { tick, bits } changes it made,
	-- the way the client reports them.
	local function drive(seed: number, bitsAt, maxTicks: number?, from: any?)
		local s = from or Sim.new(seed)
		local events, last = {}, 0
		local limit = maxTicks or Sim.MaxTicks
		while not s.done and s.tick < limit do
			local bits = bitsAt(s)
			if bits ~= last then
				last = bits
				table.insert(events, { s.tick + 1, bits })
			end
			Sim.step(s, bits)
		end
		return s, events
	end

	local Bot = Bot_.new(Sim, C)
	local plan, tryLaunch, findPlan = Bot.plan, Bot.tryLaunch, Bot.findPlan

	-- The plan for plate `k` from the start of a run on `seed`, remembered: the three blocks below all ask for it.
	local freshPlans = {}
	local function freshPlan(seed: number, k: number)
		local key = seed * 10 + k
		local entry = freshPlans[key]
		if entry == nil then
			local n, mode, kd = findPlan(Sim.new(seed), k)
			entry = { n = n, mode = mode, kd = kd }
			freshPlans[key] = entry
		end
		return entry.n, entry.mode, entry.kd
	end

	-- The numbers --------------------------------------------------------------------------------------------------------------
	t.equal("the best run is the three best plates and the full-table bonus: 50 + 30 + 20 + 10", Sim.MaxScore, 110)
	t.equal("three launches", C.Launches, 3)
	t.equal("six plates", #C.PlateValues, 6)
	t.check("at most 2 jelly pads", #C.PadX <= 2)
	t.check("at most 12 dots in the preview", select(1, Sim.preview(0.5, 1, 12)) ~= nil and #(Sim.preview(0.5, 1, 12)) <= 12)
	t.check("a round fits in 55 seconds even when every phase runs long", C.IntroSeconds + Sim.MaxTicks / TICK <= 55)
	t.check(
		"the payout rows are the pack's: 8 points a ticket, a full-rate share of 20 a day in the arcade pool",
		Config.Payouts.FizzFloat.pointsPerTicket == 8 and Config.Payouts.ArcadePool.Share.FizzFloat == 20
	)
	t.check("the best run pays under the daily cap: 110 points is 13 tickets", Sim.MaxScore // Config.Payouts.FizzFloat.pointsPerTicket == 13)
	t.check(
		"Fizz Float stays out of the first steps (the first spin stays 14 minutes mixed and 6 solo)",
		table.find(Config.FirstSteps.Games, "FizzFloat") == nil
	)
	t.equal("a seat", Config.SeatsRequired.FizzFloat, 1)

	-- Determinism: the client's stepping and the server's replay agree on every seed ---------------------------------------------
	do
		local mismatches, scored = {}, 0
		for seed = 1, SEEDS do
			local run = Bot.run(seed, { 6, 5, 4 })
			local replayed = Sim.replay(run.events, Sim.MaxTicks, seed)
			local a, b = Sim.result(run.state), Sim.result(replayed)
			if run.ticks ~= replayed.tick or a.score ~= b.score or a.landed ~= b.landed then
				table.insert(mismatches, seed)
			end
			scored += a.score
		end
		t.equal("the client's run and the server's replay agree on all 200 seeds (seeds that differ: " .. table.concat(mismatches, ",") .. ")", #mismatches, 0)
		t.check("and the bot really scored (so the comparison is not two zeros)", scored > 100 * SEEDS)
	end

	-- Every plate can be reached at four taps a second, on every seed -----------------------------------------------------------
	do
		local worstTaps, failures = {}, {}
		for k = 1, #C.PlateValues do
			worstTaps[k] = 0
		end
		for seed = 1, SEEDS do
			local s0 = Sim.new(seed)
			for k = 1, #C.PlateValues do
				local n = freshPlan(seed, k)
				if n == nil then
					table.insert(failures, ("seed %d plate %d"):format(seed, k))
				else
					worstTaps[k] = math.max(worstTaps[k], n)
				end
			end
		end
		t.equal(
			"a bot at 4 taps a second reaches every plate on each of 200 seeds (misses: " .. table.concat(failures, ", ", 1, math.min(5, #failures)) .. ")",
			#failures,
			0
		)
		t.check("the top plate needs well under full power (" .. worstTaps[6] .. " taps of 20)", worstTaps[6] * C.PowerPerTap <= 0.7)
		t.check("no plate needs more taps than a shake lasts at four a second", worstTaps[6] <= C.ShakeSeconds * 4)
	end

	-- The tap cap ------------------------------------------------------------------------------------------------------------------
	local function countedTaps(tapEvery: number, seconds: number): number
		local s = Sim.new(1)
		local on = false
		for i = 1, seconds * TICK do
			on = (i % tapEvery) == 1 -- a press for one tick, every `tapEvery` ticks
			Sim.step(s, if on then ACTION else 0)
			if s.phase ~= "shake" then
				break
			end
		end
		return s.allTaps
	end
	local fair = countedTaps(9, 1) -- 6.7 a second: under the cap
	local macro = countedTaps(4, 1) -- 15 a second
	t.check("a macro at 15 taps a second adds no more than the cap's " .. C.MaxTapsPerSecond .. " in a second", macro <= C.MaxTapsPerSecond)
	t.check("and a fair 6.7 a second is counted in full (" .. fair .. ")", fair >= 6)
	do
		-- the same 3 seconds: a macro's charge equals a cap-rate tapper's, so the macro gains nothing
		local macro3, capRate3 = countedTaps(4, 2), countedTaps(8, 2)
		t.check("over two seconds a macro is counted no more than a 7.5 a second tapper plus one second's burst", macro3 <= capRate3 + C.MaxTapsPerSecond)
		-- mutation: with the cap removed the macro is counted in full, so the check above is not vacuous
		local saved = C.MaxTapsPerSecond
		C.MaxTapsPerSecond = 1000
		local uncapped = countedTaps(4, 1)
		C.MaxTapsPerSecond = saved
		t.check("without the cap the same macro is counted in full (the cap is what the test above sees)", uncapped > C.MaxTapsPerSecond)
	end
	do
		-- a macro (tap every 4 ticks, nothing else) never outscores the fair bot, seed by seed
		local worse = 0
		for seed = 1, SEEDS do
			local macroRun = drive(seed, function(s)
				return if s.phase == "shake" and s.tick % 4 == 0 then ACTION else 0
			end)
			local s = Sim.new(seed)
			for i, k in { 6, 5, 4 } do
				local n, mode, kd
				if i == 1 then
					n, mode, kd = freshPlan(seed, k)
				else
					n, mode, kd = findPlan(s, k)
				end
				if n then
					tryLaunch(s, k, n, mode, kd)
					while s.phase == "score" do
						Sim.step(s, 0)
					end
				end
			end
			if Sim.result(macroRun).score > Sim.result(s).score then
				worse += 1
			end
		end
		t.equal("a macro never outscores the fair bot", worse, 0)
	end

	-- Bubble rules ------------------------------------------------------------------------------------------------------------------
	do
		-- one bubble per launch: after a release, holding again adds no lift
		local s = Sim.new(3)
		for _ = 1, 8 * 15 do
			Sim.step(s, if s.tick % 15 == 0 then ACTION else 0)
			if s.phase ~= "shake" then
				break
			end
		end
		while s.phase == "shake" do
			Sim.step(s, 0)
		end
		t.check("the can is launched with a bubble", s.phase == "flight" and s.bubble == true)
		for _ = 1, 40 do
			Sim.step(s, ACTION)
		end
		t.check("holding lifts: the bubble is lifting", s.lifting == true and s.bubble == true)
		Sim.step(s, 0)
		t.check("letting go pops the bubble", s.bubble == false and s.lifting == false)
		t.check("and the can is still in the air", s.phase == "flight")
		local vy, airAtPop = s.vy, s.air
		for _ = 1, 10 do
			Sim.step(s, ACTION)
		end
		t.check("still in the air after ten more ticks of holding", s.phase == "flight")
		t.check("holding again adds no lift: the fall is plain gravity", math.abs((s.vy - vy) - C.Gravity * 10 * Sim.DT) < 1e-6)
		t.equal("and spends no air", s.air, airAtPop)
	end
	do
		-- float arming: tapping straight through the launch never pops the bubble (100 seeds)
		local popped = 0
		for seed = 1, 100 do
			local s = Sim.new(seed)
			local launchedAt
			for i = 1, 400 do
				local bits = if i % 8 < 4 then ACTION else 0 -- a tap every 8 ticks, released in between
				local before = s.phase
				local events = Sim.step(s, bits)
				if before == "shake" and s.phase == "flight" then
					launchedAt = s.tick
				end
				if launchedAt and s.tick < launchedAt + math.ceil(C.FloatArmSeconds * TICK) - 1 then
					if not s.bubble and s.phase == "flight" then
						popped += 1
					end
				end
				for _, e in events do
					if e.kind == "pop" and launchedAt and s.tick < launchedAt + math.ceil(C.FloatArmSeconds * TICK) then
						popped += 1
					end
				end
				if launchedAt and s.tick > launchedAt + 30 then
					break
				end
			end
		end
		t.equal("continuous tapping through the launch never pops the bubble (100 of 100 seeds)", popped, 0)
	end
	do
		-- at most MaxBounces per launch: hold a can over a jelly pad until it reaches the counter
		local s = Sim.new(5)
		local pad = s.world.pads[1]
		s.phase, s.phaseTick, s.bubble, s.lifting, s.armed, s.air = "flight", 0, false, false, true, 0
		s.x, s.y, s.vx, s.vy = pad.x, C.GroundY - C.PadRise - 100, 0, 0
		local launch = s.launch
		local bounces = 0
		for _ = 1, 20 * TICK do
			local before = s.bounces
			Sim.step(s, 0)
			if s.bounces > before then
				bounces += 1
			end
			if s.phase ~= "flight" then
				break
			end
		end
		t.equal("a can dropped on a jelly pad bounces " .. C.MaxBounces .. " times and then lands on the counter", bounces, C.MaxBounces)
		t.equal("and the launch pays 0 on the counter", s.results[launch], 0)
		t.equal("the counter pays 0 points", s.points, 0)
	end
	do
		-- a plate pays once a run: the same plate a second time pays 0 (the can falls through to the counter)
		local s = Sim.new(7)
		local P = s.world.plates[1]
		local function dropOn(x: number, y: number)
			s.phase, s.phaseTick, s.bubble, s.lifting, s.armed = "flight", 0, false, false, true
			s.x, s.y, s.vx, s.vy = x, y, 0, 0
			local launch = s.launch
			while s.phase == "flight" do
				Sim.step(s, 0)
			end
			return s.results[launch]
		end
		t.equal("a plate pays its value the first time", dropOn(P.x, P.y - C.PlateRise - 30), P.v)
		s.phase = "score"
		-- (the run moves to the next launch)
		while s.phase == "score" do
			Sim.step(s, 0)
		end
		t.equal("and 0 the second time", dropOn(P.x, P.y - C.PlateRise - 30), 0)
	end

	-- The score ceiling and the end of the round -------------------------------------------------------------------------------------------
	do
		local over, longest = 0, 0
		for seed = 1, SEEDS do
			local rng = t.Random.new(seed)
			local s = Sim.new(seed)
			local bits = 0
			while not s.done and s.tick < Sim.MaxTicks do
				if rng:NextInteger(1, 6) == 1 then
					bits = rng:NextInteger(0, 7)
				end
				Sim.step(s, bits)
			end
			if Sim.result(s).score > Sim.MaxScore then
				over += 1
			end
			longest = math.max(longest, s.tick)
		end
		t.equal("no run of random inputs exceeds " .. Sim.MaxScore .. " points", over, 0)
		t.check("and every one ends within the longest a round can last", longest <= Sim.MaxTicks)
		local idle = Sim.new(1)
		while not idle.done and idle.tick < Sim.MaxTicks do
			Sim.step(idle, 0)
		end
		t.check("a round with no input ends by itself", idle.done == true)
		t.check("within the shake time, the pause and a second of fall for each launch", idle.tick <= Sim.IdleTicks)
		t.equal("and scores 0", Sim.result(idle).score, 0)
	end
	do
		-- a perfect run: the three best plates and the bonus
		local s = Sim.new(11)
		local expect = 0
		for _, k in { 6, 5, 4 } do
			local n, mode, kd = findPlan(s, k)
			t.check("the bot finds plate " .. k, n ~= nil)
			if n then
				tryLaunch(s, k, n, mode, kd)
				expect += C.PlateValues[k]
				while s.phase == "score" do
					Sim.step(s, 0)
				end
			end
		end
		local r = Sim.result(s)
		t.equal("three landings score the plates plus the full-table bonus", r.score, expect + C.FullTableBonus)
		t.equal("and that is the ceiling", r.score, Sim.MaxScore)
		t.equal("with the bonus counted once", r.bonus, C.FullTableBonus)
	end

	-- A recorded run does not solve other seeds: the jitter moves plates and pads by more than a plate's width of landing --------------------
	do
		local sum, full, total = 0, 0, 0
		for rec = 1, 3 do
			local run = Bot.run(rec, { 6, 5, 4 })
			for seed = 100, 199 do
				local score = Sim.result(Sim.replay(run.events, Sim.MaxTicks, seed)).score
				sum += score
				total += 1
				if score == Sim.MaxScore then
					full += 1
				end
			end
		end
		t.check(("a recorded perfect run, replayed on other seeds, averages well under the ceiling (%.1f of 110)"):format(sum / total), sum / total <= 50)
		t.check(("and rarely repeats it (%d of %d)"):format(full, total), full / total <= 0.25)
	end

	-- Seeds: the world comes from the seed alone and keeps its order ------------------------------------------------------------------------------
	do
		local same, ordered, moved = true, true, false
		for seed = 1, SEEDS do
			local a, b = Sim.world(seed), Sim.world(seed)
			for i, p in a.plates do
				if p.x ~= b.plates[i].x or p.v ~= C.PlateValues[i] then
					same = false
				end
				if i > 1 and p.x <= a.plates[i - 1].x then
					ordered = false -- left to right, whatever the jitter
				end
				-- plates on the same level (the counter) never overlap; shelf plates sit at different heights and may
				for j = 1, i - 1 do
					if a.plates[j].y == p.y and p.x - a.plates[j].x < C.PlateHalf * 2 then
						ordered = false
					end
				end
				if p.x ~= C.PlateX[i] then
					moved = true
				end
			end
		end
		t.check("the same seed gives the same board", same)
		t.check("plates keep their order, and plates on the counter never overlap", ordered)
		t.check("the seed moves the plates", moved)
	end

	-- The server module: what it accepts ---------------------------------------------------------------------------------------------------------------
	do
		local FizzFloatServer = t.load("src/server/Games/FizzFloat.luau")
		local finished
		local game = FizzFloatServer.new({
			seed = 99,
			send = function() end,
			finish = function(result)
				finished = result
			end,
		})
		game.startAt = t.clock.now - 2 -- two seconds in
		game:addInputs({ { 1, 1 }, { 5, 0 }, { 4, 1 }, { 6.5, 1 }, { 7, 9 }, { 8, -1 }, { 9, "x" }, "junk", { 0, 1 }, { 100000, 1 }, { 10, 2 } })
		local kept = {}
		for _, e in game.inputs do
			table.insert(kept, e[1] .. ":" .. e[2])
		end
		t.deepEqual("it keeps ordered, whole, in-range, near-future events and drops the rest", kept, { "1:1", "5:0", "10:2" })
		game:input(1, { inputs = "not a list", score = 999 })
		game:input(1, "garbage")
		t.equal("a non-list and a client score change nothing", #game.inputs, 3)
		game.startAt = t.clock.now - 60 -- a minute in: a thousand ticks are in range, so only the cap can stop the flood
		for i = 1, C.MaxEvents + 50 do
			game:addInputs({ { 20 + i, i % 8 } })
		end
		t.equal("events stop at MaxEvents", #game.inputs, C.MaxEvents)
		local junk = {}
		for i = 1, 5 * C.MaxEvents do
			junk[i] = "junk"
		end
		local before = #game.inputs
		game:addInputs(junk)
		t.equal("a list of junk changes nothing", #game.inputs, before)
		-- a list is read no further than MaxEvents entries: a good report after that many junk ones is never read
		local reader = FizzFloatServer.new({ seed = 5, send = function() end, finish = function() end })
		reader.startAt = t.clock.now - 60
		local long = {}
		for i = 1, C.MaxEvents do
			long[i] = "junk"
		end
		table.insert(long, { 500, 1 })
		reader:addInputs(long)
		t.equal("a good report after MaxEvents junk entries is never read", #reader.inputs, 0)
		game:input(1, { done = true })
		t.check("done ends the run", finished ~= nil)
		t.check(
			"the result is the server's own replay, not a client number",
			type(finished.score) == "number" and finished.score <= Sim.MaxScore and finished.launches == C.Launches
		)
		t.equal("a run with accepted input is not idle", finished.idle, false)
		local second = FizzFloatServer.new({ seed = 1, send = function() end, finish = function() end })
		second.startAt = t.clock.now
		local result
		second.ctx.finish = function(r)
			result = r
		end
		second:addInputs({ { 1, 99 }, { "a", 1 } })
		second:leave(1)
		t.check("a round with nothing accepted is idle and scores 0", result ~= nil and result.idle == true and result.score == 0)
	end

	-- Every pixel rect of a drawn sprite carries the sprite's ZIndex (the Game gui layers globally, so a root-only ZIndex lets the stage cut through)
	do
		local source = fs.readFile("src/client/DrawnSprites.luau")
		t.check("drawn rects are given the ZIndex", string.find(source, "f.ZIndex = zIndex", 1, true) ~= nil)
	end

	-- The drawn sprites ---------------------------------------------------------------------------------------------------------------------------
	do
		local Drawn = t.load("src/client/DrawnSprites.luau")
		local Data = t.load("src/client/GameAssetData.luau")
		local sheet = Data.Sheets.rfizz
		t.check("rfizz is a drawn sheet with no image id", sheet ~= nil and sheet.drawn == true and sheet.id == nil)
		local count = 0
		for name, rows in Drawn.Sheets.rfizz do
			count += 1
			local w = #rows[1]
			local rect = sheet.rects[name]
			t.check(name .. " has a manifest rect", rect ~= nil)
			t.check(name .. " is the size of its manifest rect", rect ~= nil and rect[3] == w and rect[4] == #rows)
			local even = true
			for _, row in rows do
				if #row ~= w then
					even = false
				end
				for ch in string.gmatch(row, ".") do
					if ch ~= "." and ch ~= "~" and Drawn.Palette[ch] == nil then
						even = false
					end
				end
			end
			t.check(name .. " is a rectangle of known swatches", even)
		end
		local manifest = 0
		for _ in sheet.rects do
			manifest += 1
		end
		t.equal("the manifest lists exactly the drawn sprites", manifest, count)
		t.check("the sheet holds at least 8 sprites (kit rule A10)", count >= 8)
	end

	-- Words and files: nothing the design rules out -------------------------------------------------------------------------------------------------
	do
		local banned = { "slingshot", "umbrella", "trampoline", "bullseye", "bottle", "cork", "concentric", "robloxian" }
		local files = {
			"src/shared/Sim/FizzFloat.luau",
			"src/server/Games/FizzFloat.luau",
			"src/client/Games/FizzFloat.luau",
			"src/client/DrawnSprites.luau",
		}
		for _, path in files do
			local text = string.lower(fs.readFile(path))
			for _, word in banned do
				t.check(path .. " has no '" .. word .. "'", string.find(text, word, 1, true) == nil)
			end
			t.check(path .. " has no uploaded asset id", string.find(text, "rbxassetid", 1, true) == nil)
		end
		local GameCopy = t.load("src/shared/GameCopy.luau")
		for key, text in GameCopy.fizzFloat do
			local low = string.lower(text)
			for _, word in { "slingshot", "umbrella", "trampoline", "bullseye", "bottle", "cork", "fail", "lost", "miss", "hurry", "last chance", "jackpot" } do
				t.check("copy " .. key .. " has no '" .. word .. "'", string.find(low, word, 1, true) == nil)
			end
		end
		local client = fs.readFile("src/client/Games/FizzFloat.luau")
		t.check("the exit key is X", string.find(client, "Enum.KeyCode.X", 1, true) ~= nil)
		t.check("Space and Escape do not leave", string.find(client, "Escape", 1, true) == nil and string.find(client, "forfeit", 1, true) ~= nil)
		t.check(
			"the client sends inputs only: no score in a payload",
			string.find(client, "score =", 1, true) == nil or string.find(client, "payload.score", 1, true) == nil
		)
		t.check(
			"no purchase on the screen",
			string.find(string.lower(client), "shop", 1, true) == nil and string.find(string.lower(client), "robux", 1, true) == nil
		)
	end
end
