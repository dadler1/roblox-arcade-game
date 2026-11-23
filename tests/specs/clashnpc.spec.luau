--!nonstrict
-- Timing Clash NPC regulars (R-0043 P3, docs/cards/aura-timing-clash.md AC5 and AC7, spec section 3): the four levels, a regular's
-- level and bias, the seeded stop plan (the same seed gives the same stop, nothing a player does can change it), the error and
-- miss rates a level promises, the win rate of an average human against each level, the top skill against an average one with
-- server jitter on the top player only, Ace never in a bracket and the clash between two regulars.

return function(t)
	t.tag("aura", "clash", "regulars")
	local ClashRules = t.load("src/shared/ClashRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Regulars = t.load("src/shared/Regulars.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local TournamentRules = t.load("src/server/TournamentRules.luau")
	local C = Config.AuraClash

	local H1 = C.HalfPeriods[1]
	local LEVELS = { "Rookie", "Regular", "Sharp", "Ace" }

	-- A seeded normal draw (Box-Muller), the same as the clash rules spec uses for a human.
	local function normal(rng, mean, sd)
		local u1 = math.max(rng:NextNumber(), 1e-12)
		local u2 = rng:NextNumber()
		return mean + sd * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
	end

	-- The levels ----------------------------------------------------------------------------------------------------------
	t.test("the four levels are the ones the spec promises", function()
		t.deepEqual("Rookie sd, bias, miss", { C.Levels.Rookie.sd, C.Levels.Rookie.bias, C.Levels.Rookie.miss }, { 0.085, 0.015, 0.04 })
		t.deepEqual("Regular sd, bias, miss", { C.Levels.Regular.sd, C.Levels.Regular.bias, C.Levels.Regular.miss }, { 0.055, 0, 0.02 })
		t.deepEqual("Sharp sd, bias, miss", { C.Levels.Sharp.sd, C.Levels.Sharp.bias, C.Levels.Sharp.miss }, { 0.038, 0, 0.01 })
		t.deepEqual("Ace sd, bias, miss", { C.Levels.Ace.sd, C.Levels.Ace.bias, C.Levels.Ace.miss }, { 0.026, 0, 0.005 })
		t.check(
			"the levels get steadily better",
			C.Levels.Rookie.sd > C.Levels.Regular.sd and C.Levels.Regular.sd > C.Levels.Sharp.sd and C.Levels.Sharp.sd > C.Levels.Ace.sd
		)
		t.deepEqual("the crossing weights", C.CrossingWeights, { 0.7, 0.3 })
	end)

	t.test("every regular has a level, and the named ones match the spec's table", function()
		local expected = {
			PixelPete = "Rookie",
			TicketTess = "Rookie",
			JoystickJo = "Regular",
			RetroRae = "Regular",
			BonusBenny = "Sharp",
			ComboCarl = "Ace",
		}
		for key, level in expected do
			local r = Regulars.byName(key)
			t.equal(key .. " level", r.level, level)
			t.check(key .. " level is a real one", C.Levels[r.level] ~= nil)
			t.equal(key .. " levelOf", RegularRules.levelOf(r), level)
			t.check(key .. " has a tell for the clash", type(r.clashTell) == "string" and r.clashTell ~= "")
		end
		t.equal("Jo presses 20 ms early", Regulars.byName("JoystickJo").bias, -0.02)
		t.equal("Carl's tell", Regulars.byName("ComboCarl").clashTell, "The one to beat.")
		for n, e in Regulars.Extras do
			local want = ({ "Rookie", "Regular", "Rookie" })[(n - 1) % 3 + 1]
			t.equal(e.key .. " level by position", e.level, want)
			t.equal(e.key .. " levelOf", RegularRules.levelOf(e), want)
		end
		t.equal("an entry with no level plays Regular", RegularRules.levelOf({}), "Regular")
		t.equal("an unknown level plays Regular", RegularRules.levelOf({ level = "Mythic" }), "Regular")
		t.equal("no entry plays Regular", RegularRules.levelOf(nil), "Regular")
	end)

	-- The stop plan ---------------------------------------------------------------------------------------------------------
	t.test("a stop plan is fixed by the seed, the round and the regular, and by nothing else", function()
		t.forSeeds("plan determinism", 50, function(seed)
			for _, level in LEVELS do
				local a = RegularRules.stopPlan(level, H1, RegularRules.clashRng(seed, 1, -104))
				local b = RegularRules.stopPlan(level, H1, RegularRules.clashRng(seed, 1, -104))
				t.deepEqual(("seed %d %s repeats"):format(seed, level), a, b)
			end
			local r1 = RegularRules.stopPlan("Regular", H1, RegularRules.clashRng(seed, 1, -105))
			local r2 = RegularRules.stopPlan("Regular", H1, RegularRules.clashRng(seed, 2, -105))
			local other = RegularRules.stopPlan("Regular", H1, RegularRules.clashRng(seed, 1, -106))
			t.check(("seed %d: another round draws another stop"):format(seed), r1.at ~= r2.at or r1.miss ~= r2.miss)
			t.check(("seed %d: another regular draws another stop"):format(seed), r1.at ~= other.at or r1.miss ~= other.miss)
		end)
	end)

	t.test("AC5 (L1 part, weak): the NPC plan has no input from a human; clash.scenario is the real evidence", function()
		-- Honest label (P3 review Minor): `stopPlan` takes no player argument, so the loop below cannot fail by itself. The two
		-- arity checks can: a new parameter (a human's stop or position) would break them. The real proof that the server never
		-- lets a human stop change the NPC's stop is the L2 case "a player who never stops loses ... its first stop does not depend
		-- on the player's" in tests/scenarios/clash.scenario.luau.
		t.equal("stopPlan reads level, half period, rng and bias only", debug.info(RegularRules.stopPlan, "a"), 4)
		t.equal("clashRng reads seed, round and NPC id only", debug.info(RegularRules.clashRng, "a"), 3)
		-- A match against an NPC where the human's stop varies (early, late, none) and the NPC's plan is drawn at each round's
		-- open from the seed, the round and its id, as the server does. Its round 1 stop never changes; nor does any later round
		-- played at the same speed.
		t.forSeeds("no peeking", 60, function(seed, rng)
			local HUMAN, NPC = 77, -104
			local reference = nil
			for variant = 1, 5 do
				local match = ClashRules.new(HUMAN, NPC)
				local planned = {}
				local guard = 0
				while match.phase ~= "over" and guard < 6 do
					guard += 1
					local sweep = guard * 10
					local round = match:openRound(sweep)
					local plan = RegularRules.stopPlan("Ace", match.halfPeriod, RegularRules.clashRng(seed, round, NPC))
					planned[round] = plan
					-- The human's stop, before or after the NPC's, or never.
					if variant == 1 then
						match:stop(HUMAN, round, sweep + 0.05)
					elseif variant == 2 then
						match:stop(HUMAN, round, sweep + 1.2)
					elseif variant == 3 then
						match:stop(HUMAN, round, sweep + 2.9)
					elseif variant == 4 then
						match:stop(HUMAN, round, sweep + ClashRules.crossingAt(match.halfPeriod, 1))
					end
					if not plan.miss then
						match:stop(NPC, round, sweep + plan.at, 0)
					end
					match:resolve()
				end
				if variant == 1 then
					reference = planned[1]
				else
					t.deepEqual(("seed %d variant %d: round 1 plan unchanged"):format(seed, variant), planned[1], reference)
				end
			end
			t.check("rng stream is a draw", rng:NextNumber() >= 0)
		end)
	end)

	t.test("a plan stays inside the stop window and never before the sweep", function()
		t.forSeeds("plan bounds", 100, function(seed)
			for _, level in LEVELS do
				for _, h in C.HalfPeriods do
					local plan = RegularRules.stopPlan(level, h, RegularRules.clashRng(seed, 1, -101))
					t.check("crossing is 1 or 2", plan.crossing == 1 or plan.crossing == 2)
					if not plan.miss then
						t.check(("%s at %.3f is inside the window"):format(level, plan.at), plan.at >= 0.01 and plan.at <= C.StopWindowSeconds)
					end
				end
			end
		end)
	end)

	t.test("a level's error, bias, misses and crossing choice are what Config says", function()
		local N = 20000
		for _, level in LEVELS do
			local def = C.Levels[level]
			local sum, sumSq, n, misses, firsts = 0, 0, 0, 0, 0
			local rng = t.Random.new(99)
			for _ = 1, N do
				local plan = RegularRules.stopPlan(level, H1, rng)
				if plan.crossing == 1 then
					firsts += 1
				end
				if plan.miss then
					misses += 1
				else
					n += 1
					sum += plan.error
					sumSq += plan.error * plan.error
				end
			end
			local mean = sum / n
			local sd = math.sqrt(sumSq / n - mean * mean)
			t.check(("%s bias %.1f ms vs %.1f"):format(level, mean * 1000, def.bias * 1000), math.abs(mean - def.bias) < 0.0025)
			t.check(("%s sd %.1f ms vs %.1f"):format(level, sd * 1000, def.sd * 1000), math.abs(sd - def.sd) / def.sd < 0.05)
			t.check(("%s misses %.2f%% vs %.2f%%"):format(level, misses / N * 100, def.miss * 100), math.abs(misses / N - def.miss) < 0.006)
			t.check(("%s aims at the first crossing %.1f%% of the time"):format(level, firsts / N * 100), math.abs(firsts / N - 0.7) < 0.015)
		end
	end)

	t.test("a regular's own bias replaces its level's", function()
		local rng = t.Random.new(5)
		local sum, n = 0, 0
		for _ = 1, 10000 do
			local plan = RegularRules.stopPlan("Regular", H1, rng, -0.02)
			if not plan.miss then
				sum += plan.error
				n += 1
			end
		end
		t.check(("Jo's mean error %.1f ms is about -20"):format(sum / n * 1000), math.abs(sum / n + 0.02) < 0.003)
	end)

	t.test("an NPC miss is a missed round: it scores the worst, a human who stops wins it", function()
		local match = ClashRules.new(1, -101)
		match:openRound(0)
		match:stop(1, match.round, 0.5, 0)
		local result = match:resolve()
		t.equal("the human wins a round the NPC missed", result.winner, 1)
		t.check("the NPC is marked missed", result.missed[-101] == true)
		t.equal("and scores 100", result.offs[-101], C.MissedOff)
	end)

	-- Win rates ----------------------------------------------------------------------------------------------------------------
	-- A human aims at the first centre crossing with Normal(0, sd) and misses 2 percent of rounds; an NPC follows its stop plan.
	local HUMAN, NPC = 1, -1
	local function humanStop(rng, h, sd, jitter)
		if rng:NextNumber() < 0.02 then
			return nil
		end
		return ClashRules.crossingAt(h, 1) + normal(rng, 0, sd) + (jitter > 0 and normal(rng, 0, jitter) or 0)
	end

	-- A human of timing sd `sd` against an NPC of `level`: the human's win rate over `n` matches (a draw counts half).
	local function humanVsNpc(rng, n, sd, level, seedBase)
		local score = 0
		for i = 1, n do
			local match = ClashRules.new(HUMAN, NPC)
			local seed = seedBase + i
			local guard = 0
			while match.phase ~= "over" and guard < 8 do
				guard += 1
				local round = match:openRound(0)
				local at = humanStop(rng, match.halfPeriod, sd, 0)
				if at ~= nil and at > 0 and at <= C.StopWindowSeconds then
					match:stop(HUMAN, round, at, 0)
				end
				local plan = RegularRules.stopPlan(level, match.halfPeriod, RegularRules.clashRng(seed, round, NPC))
				if not plan.miss then
					match:stop(NPC, round, plan.at, 0)
				end
				match:resolve()
			end
			if match.matchWinner == HUMAN then
				score += 1
			elseif match.drawn then
				score += 0.5
			end
		end
		return score
	end

	t.test("an average human (sd 55 ms) against each level, over 10,000 seeded matches each", function()
		-- The economy report measured 71.2 / 49.9 / 31.9 / 17.6 (200,000 matches each, standard error 0.1 to 0.2).
		local expected = { Rookie = 71.2, Regular = 49.9, Sharp = 31.9, Ace = 17.6 }
		local rates = {}
		for _, level in LEVELS do
			local wins, matches = 0, 0
			local ran = t.forSeeds("human vs " .. level, 100, function(seed, rng)
				wins += humanVsNpc(rng, 100, 0.055, level, seed * 1000)
				matches += 100
			end)
			t.check("the sim ran", t.singleSeed or ran == 100)
			rates[level] = wins / math.max(matches, 1) * 100
			t.check(
				("average human beats %s %.1f%% (economy report %.1f)"):format(level, rates[level], expected[level]),
				t.singleSeed or math.abs(rates[level] - expected[level]) < 3
			)
		end
		t.check(
			"every level is harder than the one before",
			t.singleSeed or (rates.Rookie > rates.Regular and rates.Regular > rates.Sharp and rates.Sharp > rates.Ace)
		)
		t.check("Rookie and Regular are beatable by an average human (at least 45 percent)", t.singleSeed or (rates.Rookie >= 45 and rates.Regular >= 45))
		t.check("Ace is still beatable (at least 10 percent)", t.singleSeed or rates.Ace >= 10)
	end)

	-- Plays `n` matches between two humans (A of timing sd `sdA` with `jitterA` more, B of `sdB` with `jitterB`) and returns A's wins.
	local function humans(rng, n, sdA, jitterA, sdB, jitterB)
		local score = 0
		for _ = 1, n do
			local match = ClashRules.new(HUMAN, 2)
			local guard = 0
			while match.phase ~= "over" and guard < 8 do
				guard += 1
				local round = match:openRound(0)
				local a = humanStop(rng, match.halfPeriod, sdA, jitterA)
				local b = humanStop(rng, match.halfPeriod, sdB, jitterB)
				if a ~= nil and a > 0 and a <= C.StopWindowSeconds then
					match:stop(HUMAN, round, a, 0)
				end
				if b ~= nil and b > 0 and b <= C.StopWindowSeconds then
					match:stop(2, round, b, 0)
				end
				match:resolve()
			end
			if match.matchWinner == HUMAN then
				score += 1
			elseif match.drawn then
				score += 0.5
			end
		end
		return score
	end

	t.test("the economy report's extra case: the top player with 20 ms of jitter on them alone still beats an average one", function()
		-- Report J1: jitter on the top player only is the worst seating for "skill wins"; measured 72.9 percent (200,000 matches). The
		-- line is at least 70 percent, the same as the clash rules spec holds for 20 ms on both.
		local wins, matches = 0, 0
		local ran = t.forSeeds("top only jitter", 100, function(_, rng)
			wins += humans(rng, 100, 0.026, 0.02, 0.055, 0)
			matches += 100
		end)
		t.check("the sim ran", t.singleSeed or ran == 100)
		local rate = wins / math.max(matches, 1) * 100
		t.check(("top skill (sd 26 ms plus 20 ms jitter) beats average (sd 55 ms) at least 70 percent: %.1f"):format(rate), t.singleSeed or rate >= 70)
		t.check(("...and the economy report's 72.9 holds within 3 points: %.1f"):format(rate), t.singleSeed or math.abs(rate - 72.9) < 3)
	end)

	-- A large seed keeps its low bits (P3 review Minor): the packed number is exact, so neighbouring regulars still get their own stream.
	do
		local big = 200000000000 -- the tournament passes seed * 31 + n, which can be this large
		local firsts = {}
		local distinct = 0
		for npc = -106, -101 do
			local x = RegularRules.clashRng(big, 1, npc):NextNumber()
			if not firsts[x] then
				firsts[x] = true
				distinct += 1
			end
		end
		t.equal("six regulars, six streams, even from a seed above 2^53 / 100000", distinct, 6)
		t.equal("rounds apart share nothing either", RegularRules.clashRng(big, 1, -101):NextNumber() ~= RegularRules.clashRng(big, 2, -101):NextNumber(), true)
		t.equal("the same inputs give the same stream", RegularRules.clashRng(big, 3, -102):NextNumber(), RegularRules.clashRng(big, 3, -102):NextNumber())
	end

	-- The tournament's own seed is bounded too (efad3a): its products (seed * 31 + n, seed * 17 + n) stay exact whatever seed is passed.
	do
		local now = 1790000000 -- an os.time() value: unchanged by the bound
		t.equal("a real os.time seed is kept as it is", TournamentRules.new(now).seed, now)
		local huge = 2 ^ 60 + 12345
		local bounded = TournamentRules.new(huge)
		t.check("a huge seed is wrapped under 2^31", bounded.seed >= 0 and bounded.seed < 2147483647)
		t.check("so seed * 31 stays exact (an integer under 2^53)", (bounded.seed * 31 + 7 * 7 + 3) % 1 == 0 and bounded.seed * 31 < 2 ^ 53)
		t.equal("the wrap is the same as passing the wrapped number", TournamentRules.new(huge).seed, TournamentRules.new(huge % 2147483647).seed)
		t.check("two huge seeds that differ in their doubles stay different", TournamentRules.new(huge).seed ~= TournamentRules.new(huge + 512).seed)
	end

	-- Brackets ---------------------------------------------------------------------------------------------------------------------
	local function withClash(fn)
		fn()
	end

	local function poolOf(list)
		local pool = {}
		for _, r in list do
			table.insert(pool, { id = r.id, name = r.name, regular = r })
		end
		return pool
	end

	t.test("AC7: an Ace never fills a bracket seat, and the fill follows the table", function()
		withClash(function()
			local pool = poolOf(Regulars.List)
			t.forSeeds("fill", 100, function(seed)
				local rng = t.Random.new(seed)
				local function shuffle(list)
					local out = table.clone(list)
					for i = #out, 2, -1 do
						local j = rng:NextInteger(1, i)
						out[i], out[j] = out[j], out[i]
					end
					return out
				end
				local free = {}
				for _, r in pool do
					if RegularRules.levelOf(r.regular) ~= "Ace" then
						table.insert(free, r)
					end
				end
				for humansIn = 1, 3 do
					local need = 4 - humansIn
					local picked = TournamentRules.fillSeats(free, humansIn, need, shuffle)
					t.check("seats are filled", picked ~= nil and #picked == need)
					local levels = {}
					for _, r in picked do
						table.insert(levels, RegularRules.levelOf(r.regular))
						t.check(("seed %d: no Ace for %d humans"):format(seed, humansIn), RegularRules.levelOf(r.regular) ~= "Ace")
					end
					t.deepEqual(("%d humans: the table's levels"):format(humansIn), levels, C.TournamentFill[humansIn])
				end
			end)
			t.check("too few regulars: nil", TournamentRules.fillSeats({}, 1, 3, function(l)
				return l
			end) == nil)
		end)
	end)

	t.test("a level with nobody free is filled by the nearest one", function()
		withClash(function()
			local free = poolOf({ Regulars.byName("PixelPete"), Regulars.byName("TicketTess"), Regulars.byName("RetroRae") })
			local picked = TournamentRules.fillSeats(free, 3, 1, function(l)
				return l
			end) -- wants Sharp: none free; Regular is nearest
			t.equal("Rae stands in for Sharp", picked[1].regular.key, "RetroRae")
		end)
	end)

	t.test("two regulars settled by simulate play a clash at their levels", function()
		withClash(function()
			local rookie, ace = Regulars.byName("PixelPete"), Regulars.byName("ComboCarl")
			t.equal("a simulation is repeatable", TournamentRules.simulate(rookie, ace, 4), TournamentRules.simulate(rookie, ace, 4))
			local winsOfAce, N = 0, 400
			for seed = 1, N do
				if TournamentRules.simulate(rookie, ace, seed) == ace.id then
					winsOfAce += 1
				end
			end
			t.check(("an Ace beats a Rookie most matches: %d of %d"):format(winsOfAce, N), winsOfAce / N > 0.7)
			local sharp, regular = Regulars.byName("BonusBenny"), Regulars.byName("RetroRae")
			local winsOfSharp = 0
			for seed = 1, N do
				if TournamentRules.simulate(regular, sharp, seed) == sharp.id then
					winsOfSharp += 1
				end
			end
			t.check(("a Sharp beats a Regular more than half the matches: %d of %d"):format(winsOfSharp, N), winsOfSharp / N > 0.5)
			t.check(
				"the winner is always one of the two",
				(function()
					for seed = 1, 50 do
						local w = TournamentRules.simulate(regular, sharp, seed)
						if w ~= regular.id and w ~= sharp.id then
							return false
						end
					end
					return true
				end)()
			)
		end)
	end)
end
