-- The aura ledgers on profiles (card aura-battles P2): battle awards with the repeat factors, the take and every bound on
-- it (floor, minimum, 3 per victim, 1 per pair, the winner's cap), the kill switch, tournament placings inside the
-- sub-cap, the passive ledger and its cap, the regulars' pools, and a fuzz that holds the conservation and the ceilings.

return function(t)
	local AuraLedger = t.load("src/server/AuraLedger.luau")
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")
	local Config = t.load("src/shared/Config.luau")
	local AuraRules = t.load("src/shared/AuraRules.luau")
	local A = Config.Aura
	local DAY = A.WindowSeconds
	local gate = A.TakeLive
	t.equal("the take ships live now that the challenge card shows the stake line (P3)", gate, true)
	A.TakeLive = true -- these specs test the take itself; restored at the end

	local function profile(flex: number?, best: number?)
		local p = ProfileSchema.new()
		p.flex = flex or A.StartAura
		p.auraBestBattle = best or p.flex
		p.auraBest = p.auraBestBattle
		return p
	end

	-- Runs `fn` with a Config.Aura value changed, then puts it back whatever happens.
	local function with(key: string, value: any, fn: () -> ())
		local saved = A[key]
		A[key] = value
		local ok, err = pcall(fn)
		A[key] = saved
		if not ok then
			error(err, 0)
		end
	end

	-- Base awards and the repeat factors ---------------------------------------------------------------------------------
	do
		local p = profile(10)
		t.equal("a first win pays the win base", AuraLedger.finishBattle(p, "2", "win", 1000), A.WinBase)
		t.equal("a second win against the same person pays half", AuraLedger.finishBattle(p, "2", "win", 1100), A.WinBase / 2)
		t.equal("a third pays nothing", AuraLedger.finishBattle(p, "2", "win", 1200), 0)
		t.equal("the ledger holds the start plus the awards", p.flex, A.StartAura + 15)
		t.equal("another opponent starts fresh", AuraLedger.finishBattle(p, "3", "draw", 1300), A.DrawBase)
		t.equal("a finished loss pays the loss base", AuraLedger.finishBattle(p, "4", "loss", 1400), A.LossBase)
		t.equal("an unknown outcome pays nothing", AuraLedger.finishBattle(p, "5", "walkover", 1500), 0)
		t.equal("a window that ran out counts the opponent as new", AuraLedger.finishBattle(p, "2", "win", 1000 + DAY + 1), A.WinBase)
		t.check("the best battle aura rose with the ledger", p.auraBestBattle == p.flex and p.auraBest >= p.flex)
		local capped = profile(10)
		capped.flexToday = { t = 5000, earned = A.BattleDailyCap - 4 }
		t.equal("the battle cap clips an award", AuraLedger.finishBattle(capped, "2", "win", 5100), 4)
		t.equal("and then pays nothing more", AuraLedger.finishBattle(capped, "3", "win", 5200), 0)
	end

	-- A casual win and the take --------------------------------------------------------------------------------------------
	do
		local w, l = profile(10), profile(300, 300)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000)
		t.equal("the winner's base", r.aBase, A.WinBase)
		t.equal("the take is 10% of the loser's battle aura", r.taken, 30)
		t.equal("the loser's base", r.bBase, A.LossBase)
		t.equal("the winner holds the start, the base and the take", w.flex, A.StartAura + A.WinBase + 30)
		t.equal("the loser lost the take and got the loss base", l.flex, 300 - 30 + A.LossBase)
		t.equal("the loser's best battle aura is unchanged", l.auraBestBattle, 300)
		t.equal("the loser's takes suffered count", l.auraLost.n, 1)
		local _, took = AuraLedger.pairView(w, "2", 1000)
		t.equal("the winner's take against this loser is recorded", took, 1)
		-- The same pair again today: the base is halved and nothing is taken.
		local r2 = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 2000)
		t.equal("a rematch pays a half base", r2.aBase, A.WinBase / 2)
		t.equal("and takes nothing: one take per pair a day", r2.taken, 0)
		-- A day later the pair can again.
		local r3 = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000 + DAY + 10)
		t.check("a day later the pair can take again", r3.taken > 0)
	end

	-- The rematch notice (policy PA-2.4): could the next battle between the same two still move aura, in either direction?
	do
		local function after(aFlex: number, bFlex: number)
			local a, b = profile(aFlex, aFlex), profile(bFlex, bFlex)
			local r = AuraLedger.settleBattle(a, b, 1, 2, 1, true, nil, 1000)
			return a, b, r
		end
		-- Ann took from Bea, so Ann cannot take from Bea again today; Bea can win the rematch and take from Ann.
		local a, b, r = after(300, 300)
		t.equal("the first battle took", r.taken, 30)
		t.equal("the loser may win the rematch and take back: a take is possible", AuraLedger.rematchTakes(a, b, 1, 2, true, 1100), true)
		-- ...but when the winner holds too little for the loser to take (at the floor), the pair is spent in both directions.
		local a2, b2, r2 = after(A.StartAura, 300)
		t.equal("a small winner took from the loser", r2.taken, 30)
		t.equal("and now sits at the floor", a2.flex, A.StartAura + A.WinBase + 30)
		t.equal("no take today: the winner's pair is spent and the loser has nothing to take", AuraLedger.rematchTakes(a2, b2, 1, 2, true, 1100), false)
		-- Nobody could be taken from in the first battle, but the winner now holds enough for the loser to take in the rematch.
		local a3, b3, r3 = after(200, A.StartAura)
		t.equal("a poor loser lost nothing", r3.taken, 0)
		t.equal("the poor loser could take from the rich winner in the rematch", AuraLedger.rematchTakes(a3, b3, 1, 2, true, 1100), true)
		-- Two small ledgers: nothing to take in either direction.
		local a4, b4 = after(A.StartAura, A.StartAura)
		t.equal("two small ledgers: no take today", AuraLedger.rematchTakes(a4, b4, 1, 2, true, 1100), false)
		-- The caller's verdict (friends, blocks, Battles off) and the winner's cap.
		t.equal("a pair that cannot take has no take today", AuraLedger.rematchTakes(a, b, 1, 2, false, 1100), false)
		local capA, capB = profile(300, 300), profile(300, 300)
		capA.flexToday = { t = 1000, earned = A.BattleDailyCap }
		capB.flexToday = { t = 1000, earned = A.BattleDailyCap }
		t.equal("two players at the daily cap cannot take from each other", AuraLedger.rematchTakes(capA, capB, 1, 2, true, 1100), false)
		-- The win base is paid before a take, so a winner whose base uses up the rest of the cap cannot take either.
		local nearA, nearB = profile(300, 300), profile(300, 300)
		nearA.flexToday = { t = 1000, earned = A.BattleDailyCap - A.WinBase }
		nearB.flexToday = { t = 1000, earned = A.BattleDailyCap - A.WinBase }
		t.equal("two winners whose base would fill the cap cannot take", AuraLedger.rematchTakes(nearA, nearB, 1, 2, true, 1100), false)
		-- One of them with room is enough.
		t.equal("one player with room can take", AuraLedger.rematchTakes(nearA, profile(300, 300), 1, 2, true, 1100), true)
		-- A day later the pair is fresh again.
		t.equal("a day later a take is possible again", AuraLedger.rematchTakes(a2, b2, 1, 2, true, 1000 + DAY + 10), true)
		-- It reads the ledgers and changes none of them.
		local flexA, flexB, lost = a.flex, b.flex, b.auraLost and b.auraLost.n
		AuraLedger.rematchTakes(a, b, 1, 2, true, 1100)
		t.check("asking changes no ledger", a.flex == flexA and b.flex == flexB and (b.auraLost and b.auraLost.n) == lost)
		-- The kill switch: no take, so no notice of one.
		with("TakePercent", 0, function()
			t.equal("with the kill switch no rematch takes", AuraLedger.rematchTakes(a, b, 1, 2, true, 1100), false)
		end)
	end

	-- The most one battle moves is the base plus 50.
	do
		local w, l = profile(10), profile(2000, 2000)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000)
		t.equal("the take is at most 50", r.taken, A.TakeMax)
		t.equal("one battle moves at most 60 to the winner", w.flex - A.StartAura, A.WinBase + A.TakeMax)
	end

	-- The floor and the minimum.
	do
		local w, l = profile(10), profile(160, 300)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000)
		t.equal("a take never leaves the loser under half their best", r.taken, 10)
		t.equal("the loser sits at the floor plus the loss base", l.flex, 150 + A.LossBase)
		local w2, l2 = profile(10), profile(150, 300)
		t.equal("at the floor nothing is taken", AuraLedger.settleBattle(w2, l2, 1, 2, 1, true, nil, 1000).taken, 0)
		local w3, l3 = profile(10), profile(A.TakeMinLoserAura - 1, A.TakeMinLoserAura - 1)
		t.equal("nothing is taken from a loser under the minimum", AuraLedger.settleBattle(w3, l3, 1, 2, 1, true, nil, 1000).taken, 0)
		local w4, l4 = profile(10), profile(A.TakeMinLoserAura, A.TakeMinLoserAura)
		t.equal("a loser at the minimum is already at the floor", AuraLedger.settleBattle(w4, l4, 1, 2, 1, true, nil, 1000).taken, 0)
	end

	-- Three takes a day from one victim; one per pair; the winner's cap.
	do
		local l = profile(1000, 1000)
		local winners = {}
		local takes = {}
		for i = 1, 4 do
			winners[i] = profile(10)
			takes[i] = AuraLedger.settleBattle(winners[i], l, 10 + i, 2, 10 + i, true, nil, 1000 + i).taken
		end
		t.check("the first three winners take", takes[1] > 0 and takes[2] > 0 and takes[3] > 0)
		t.equal("the fourth is refused: three takes a day from one victim", takes[4], 0)
		t.equal("three takes were recorded", l.auraLost.n, 3)
		-- Another day: allowed again.
		t.check("the next window allows it again", AuraLedger.settleBattle(winners[4], l, 14, 2, 14, true, nil, 1000 + DAY + 10).taken > 0)

		local capped, victim = profile(10), profile(1000, 1000)
		capped.flexToday = { t = 1000, earned = A.BattleDailyCap - A.WinBase - 5 }
		local r = AuraLedger.settleBattle(capped, victim, 1, 2, 1, true, nil, 1100)
		t.equal("the winner's cap limits the take", r.taken, 5)
		t.equal("the winner reached the cap and no further", capped.flexToday.earned, A.BattleDailyCap)
		local full, victim2 = profile(10), profile(1000, 1000)
		full.flexToday = { t = 1000, earned = A.BattleDailyCap }
		local r2 = AuraLedger.settleBattle(full, victim2, 1, 2, 1, true, nil, 1100)
		t.equal("a winner at the cap takes nothing", r2.taken, 0)
		t.equal("and the loser keeps it all", victim2.flex, 1000 + A.LossBase)
	end

	-- Draws, leavers, no checks, the kill switch ----------------------------------------------------------------------------
	do
		local a, b = profile(300, 300), profile(300, 300)
		local r = AuraLedger.settleBattle(a, b, 1, 2, nil, true, nil, 1000)
		t.equal("a draw pays both the draw base", r.aBase + r.bBase, A.DrawBase * 2)
		t.equal("a draw never takes", r.taken, 0)
		t.equal("nobody lost anything in a draw", a.flex + b.flex, 600 + A.DrawBase * 2)

		local w, l = profile(10), profile(300, 300)
		t.equal("a verdict of no take means no take", AuraLedger.settleBattle(w, l, 1, 2, 1, false, nil, 1000).taken, 0)
		t.equal("the winner still gets the base", w.flex, A.StartAura + A.WinBase)
		t.equal("the loser still gets the loss base", l.flex, 300 + A.LossBase)

		local lw, ll = profile(10), profile(300, 300)
		local r2 = AuraLedger.settleBattle(lw, ll, 1, 2, 1, true, 2, 1000)
		t.equal("a leaver after the first reveal is paid no base", r2.bBase, 0)
		t.equal("but the winner is paid, and the take stands", r2.aBase, A.WinBase)
		t.check("the take stands", r2.taken > 0)

		with("TakePercent", 0, function()
			local kw, kl = profile(10), profile(2000, 2000)
			local r3 = AuraLedger.settleBattle(kw, kl, 1, 2, 1, true, nil, 1000)
			t.equal("the kill switch stops every take", r3.taken, 0)
			t.equal("the base awards go on working", r3.aBase, A.WinBase)
			t.equal("the loser keeps everything", kl.flex, 2000 + A.LossBase)
			t.equal("the stake line disappears", AuraLedger.stakeText(), nil)
			local rw, pool = profile(10), AuraRules.npcPoolNew(0.5, 1000)
			t.equal("a regular pool pays nothing either", AuraLedger.settleVsRegular(rw, -3, "win", pool, 1000).taken, 0)
		end)
		t.check("the stake line reads the numbers", AuraLedger.stakeText() == "Friends only. The winner takes up to 10% of the loser's battle aura (max 50).")
	end

	-- The passive ledger is never taken and never read by a take ------------------------------------------------------------
	do
		local w, l = profile(10), profile(1000, 1000)
		l.auraPassive = 9000000
		l.auraPassiveToday = { t = 5, earned = 77 }
		local before = { l.auraPassive, l.auraPassiveToday.earned, l.auraPassiveToday.t }
		AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000)
		t.deepEqual("the loser's passive ledger and window are untouched", { l.auraPassive, l.auraPassiveToday.earned, l.auraPassiveToday.t }, before)
		t.equal("the winner's passive ledger is untouched", w.auraPassive, 0)
		local w2, l2 = profile(10), profile(0, 0)
		l2.auraPassive = 9000000
		t.equal("a loser with only passive aura has nothing to take", AuraLedger.settleBattle(w2, l2, 1, 2, 1, true, nil, 1000).taken, 0)
		t.equal("shown aura is battle plus whole passive", AuraLedger.shown(l), l.flex + 9000)
	end

	-- Tournament placings -----------------------------------------------------------------------------------------------------
	do
		local p = profile(10)
		t.equal("the champion", AuraLedger.placing(p, 1, 1000), 25)
		t.equal("a finalist", AuraLedger.placing(p, 2, 1100), 15)
		t.equal("the sub-cap clips the third (60 - 40 = 20, a semi pays 10)", AuraLedger.placing(p, 3, 1200), 10)
		t.equal("sub-cap left is 10", AuraRules.remaining(p.auraTourneyToday, 1300, A.TournamentDailyCap), 10)
		t.equal("the sub-cap clips a champion to what is left", AuraLedger.placing(p, 1, 1300), 10)
		t.equal("then nothing", AuraLedger.placing(p, 1, 1400), 0)
		t.equal("placings count in the battle cap too", p.flexToday.earned, 60)
		t.equal("an unknown placing pays nothing", AuraLedger.placing(p, 4, 1500), 0)
		local q = profile(10)
		q.flexToday = { t = 1000, earned = A.BattleDailyCap - 8 }
		t.equal("the battle cap clips a placing", AuraLedger.placing(q, 1, 1100), 8)
		t.equal("after the window a placing pays again", AuraLedger.placing(p, 1, 1000 + DAY + 1), 25)
	end

	-- The passive ledger ------------------------------------------------------------------------------------------------------
	do
		local p = profile(10)
		t.equal("a tick adds milli-aura", AuraLedger.passive(p, 200, 1000), 200)
		t.equal("the ledger holds it", p.auraPassive, 200)
		t.equal("whole aura only shows once it adds up", AuraLedger.shown(p), A.StartAura)
		for i = 1, 4 do
			AuraLedger.passive(p, 200, 1000 + i)
		end
		t.equal("five ticks of 0.2 make one aura", AuraLedger.shown(p), A.StartAura + 1)
		t.equal("the best aura follows the passive ledger", p.auraBest, A.StartAura + 1)
		local cap = A.Passive.DailyCap * A.Passive.StoreScale
		p.auraPassiveToday = { t = 1000, earned = cap - 100 }
		t.equal("the passive cap clips a tick", AuraLedger.passive(p, 200, 1500), 100)
		t.equal("and then pays nothing", AuraLedger.passive(p, 200, 1600), 0)
		t.equal("the next window pays again", AuraLedger.passive(p, 200, 1000 + DAY + 1), 200)
		local q = profile(10)
		AuraLedger.passive(q, 5000, 10)
		t.equal("the passive part never touches the battle ledger", q.flex, A.StartAura)
	end

	-- The regulars' pools -----------------------------------------------------------------------------------------------------
	do
		local p = profile(10)
		local pool = { aura = 200, max = 200, t = 1000 }
		local r = AuraLedger.settleVsRegular(p, -3, "win", pool, 1000)
		t.equal("a win pays the base", r.base, A.WinBase)
		t.equal("and takes 10% of the pool", r.taken, 20)
		t.equal("the pool lost it", pool.aura, 180)
		t.equal("the player holds it", p.flex, A.StartAura + A.WinBase + 20)
		local small = { aura = A.Regulars.Floor + 3, max = 300, t = 1000 }
		local p2 = profile(10)
		t.equal("a pool never goes under its floor", AuraLedger.settleVsRegular(p2, -4, "win", small, 1000).taken, 3)
		t.equal("it sits on the floor", small.aura, A.Regulars.Floor)
		t.equal("a loss to a regular takes nothing", AuraLedger.settleVsRegular(profile(10), -3, "loss", pool, 1000).taken, 0)
		t.equal("and the regular's pool did not grow", pool.aura, 180)
		-- Three takes a day from regulars together, across ids.
		local p3 = profile(10)
		local big = { aura = 300, max = 300, t = 1000 }
		local got = {}
		for i = 1, 4 do
			got[i] = AuraLedger.settleVsRegular(p3, -i, "win", big, 1000 + i).taken
		end
		t.check("three takes work", got[1] > 0 and got[2] > 0 and got[3] > 0)
		t.equal("the fourth is refused: three a window per player", got[4], 0)
		t.equal("the count is on the profile (rejoining does not reset it)", select(2, AuraLedger.pairView(p3, AuraLedger.NPC_KEY, 1100)), 3)
	end

	-- Records stay bounded and expire --------------------------------------------------------------------------------------------
	do
		local p = profile(10)
		for i = 1, A.MaxPairRecords + 20 do
			AuraLedger.finishBattle(p, tostring(i), "draw", 1000 + i)
		end
		local count = 0
		for _ in p.auraPairs do
			count += 1
		end
		t.equal("records are bounded", count, A.MaxPairRecords)
		AuraLedger.finishBattle(p, "999999", "draw", 1000 + DAY * 3)
		local fresh = 0
		for _ in p.auraPairs do
			fresh += 1
		end
		t.equal("expired records are dropped when a new one is made", fresh, 1)
	end

	-- A fuzz of battles: conservation, floors, ceilings -------------------------------------------------------------------------
	do
		local rng = t.Random.new(7)
		local failures = 0
		local function must(label, ok)
			if not ok then
				failures += 1
				if failures <= 5 then
					t.check(label, false)
				end
			end
		end
		for round = 1, 200 do
			local players = {}
			for i = 1, 5 do
				local flex = rng:NextInteger(0, 600)
				players[i] = profile(flex, flex + rng:NextInteger(0, 600))
				players[i].auraPassive = rng:NextInteger(0, 50000)
			end
			local now = 10000 + round
			for _ = 1, 60 do
				local i, j = rng:NextInteger(1, 5), rng:NextInteger(1, 5)
				if i ~= j then
					local a, b = players[i], players[j]
					local passiveA, passiveB = a.auraPassive, b.auraPassive
					local winner = ({ i, j, false })[rng:NextInteger(1, 3)]
					local before = a.flex + b.flex
					now += rng:NextInteger(0, 9000)
					local r = AuraLedger.settleBattle(a, b, i, j, winner or nil, rng:NextInteger(0, 4) > 0, nil, now)
					if r.taken > 0 then
						local loser, loserBase, loserKey, winnerP =
							if winner == i then b else a,
							if winner == i then r.bBase else r.aBase,
							if winner == i then tostring(j) else tostring(i),
							if winner == i then a else b
						must("a take never leaves the loser under the floor", loser.flex - loserBase >= AuraRules.floorOf(loser.auraBestBattle))
						must("a victim never suffers more than three takes in a window", AuraLedger.lostCount(loser, now) <= A.LoserTakesPerDay)
						must("a pair takes at most once in a window", select(2, AuraLedger.pairView(winnerP, loserKey, now)) <= A.PairTakesPerDay)
					end
					must("conservation: only the bases are new aura", a.flex + b.flex == before + r.aBase + r.bBase)
					must("passive untouched by a battle", a.auraPassive == passiveA and b.auraPassive == passiveB)
					must("a take is at most the take cap", r.taken <= A.TakeMax)
					must("no ledger below 0", a.flex >= 0 and b.flex >= 0)
					must("no take in a draw", winner or r.taken == 0)
				end
			end
			for _, p in players do
				must("battle aura gained in a window stays inside the cap", p.flexToday.earned <= A.BattleDailyCap)
				must("the best battle aura never trails the ledger", p.auraBestBattle >= p.flex)
			end
		end
		t.equal("the fuzz found no violation", failures, 0)
	end

	-- The gate: with it closed there is no stake line and no take, with the base awards still working.
	do
		A.TakeLive = false
		t.equal("a closed gate hides the stake line", AuraLedger.stakeText(), nil)
		local w, l = profile(10), profile(2000, 2000)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000)
		t.equal("a closed gate takes nothing", r.taken, 0)
		t.equal("and still pays the base", r.aBase, A.WinBase)
		A.TakeLive = true
	end

	-- A winner who left takes nothing; a leaver is paid no base.
	do
		local w, l = profile(10), profile(2000, 2000)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, 1, 1000)
		t.equal("a leaving winner takes nothing", r.taken, 0)
		t.equal("a leaving winner is paid no base", r.aBase, 0)
		t.equal("the stayer is paid the loss base", r.bBase, A.LossBase)
	end

	-- The passive tick's clock: one payment per interval, a stall is never repaid.
	do
		local pay, nextAt = AuraLedger.nextDue(100, 99.5, 30)
		t.check("not due yet: no payment, the due time stays", pay == false and nextAt == 100)
		pay, nextAt = AuraLedger.nextDue(100, 100, 30)
		t.check("on time: one payment, due again one interval later", pay == true and nextAt == 130)
		pay, nextAt = AuraLedger.nextDue(100, 112, 30)
		t.check("a little late: one payment, the cadence is kept", pay == true and nextAt == 130)
		pay, nextAt = AuraLedger.nextDue(0, 300, 30)
		t.check("a 300 s stall pays ONE tick and is due again 30 s from now", pay == true and nextAt == 330)
		-- Driven for ten minutes with a stall in the middle, the ticks paid are the intervals that really passed.
		local due, paid, clock = 30, 0, 0
		while clock < 600 do
			clock += if clock >= 100 and clock < 400 then 300 else 1
			local pays
			pays, due = AuraLedger.nextDue(due, clock, 30)
			if pays then
				paid += 1
			end
		end
		t.check("a stalled loop pays far fewer than the 20 intervals of the run", paid <= 12)
	end

	-- Records that hold a take are kept when the list is trimmed.
	do
		local p = profile(10)
		AuraLedger.settleBattle(p, profile(2000, 2000), 1, 7777, 1, true, nil, 1000) -- a take from 7777
		for i = 1, A.MaxPairRecords + 30 do
			AuraLedger.finishBattle(p, tostring(100000 + i), "draw", 1001 + i)
		end
		local _, took = AuraLedger.pairView(p, "7777", 1100)
		t.equal("the record of a take survives a long list of opponents", took, 1)
		local q = profile(10)
		AuraLedger.settleVsRegular(q, -3, "win", { aura = 300, max = 300, t = 1000 }, 1002)
		for i = 1, A.MaxPairRecords + 30 do
			AuraLedger.finishBattle(q, tostring(200000 + i), "draw", 1200 + i)
		end
		t.check("so does the regulars' bucket", select(2, AuraLedger.pairView(q, AuraLedger.NPC_KEY, 1500)) == 1)
	end

	-- An alt ring and a forfeit loop all day stay inside the ceiling (AC11): one winner, six alts, 300 battles, 2,880 ticks.
	do
		local main = profile(10)
		local alts = {}
		for i = 1, 6 do
			alts[i] = profile(5000, 5000)
		end
		local startFlex = main.flex
		for n = 1, 300 do
			local alt = alts[(n % 6) + 1]
			local now = 1000 + n * 20
			AuraLedger.settleBattle(main, alt, 1, 10 + (n % 6), 1, true, if n % 3 == 0 then 10 + (n % 6) else nil, now)
			AuraLedger.placing(main, (n % 3) + 1, now)
		end
		for n = 1, 2880 do
			AuraLedger.passive(main, AuraRules.tickMilli("Legendary", "Legendary", "Legendary"), 1000 + n * 30)
		end
		-- 300 battles span 6,000 s and the ticks 86,400 s: the battle part sits in one window, the passive in at most two.
		t.check("the ring wins at most one battle cap in a window", main.flex - startFlex <= A.BattleDailyCap * 2)
		t.check("the main's passive stays at the passive cap per window", main.auraPassive <= A.Passive.DailyCap * A.Passive.StoreScale * 2)
		t.check(
			"no alt went under its floor",
			(function()
				for _, alt in alts do
					if alt.flex < AuraRules.floorOf(alt.auraBestBattle) then
						return false
					end
				end
				return true
			end)()
		)
		t.check(
			"no alt lost more than three takes in the window",
			(function()
				for _, alt in alts do
					if alt.auraLost.n > A.LoserTakesPerDay then
						return false
					end
				end
				return true
			end)()
		)
	end

	-- The set bonus (R-0043 P5, AC11 and E1) ---------------------------------------------------------------------------------
	-- A complete worn set adds a quarter of the base (after the repeat factor) to the PASSIVE ledger in exact milli-aura, charged
	-- to the battle cap; never taken, never on the hall of fame, never on a forfeit or a placing, always last.
	do
		local function milli(p) -- the bonus held on the battle record
			return p.flexToday.bonus or 0
		end
		local w, l = profile(10), profile(10)
		local r = AuraLedger.settleBattle(w, l, 1, 2, 1, true, nil, 1000, true, false)
		t.equal("a win with a set: 2.5 aura of bonus", r.aBonus, 2500)
		t.equal("the loser has no set and gets none", r.bBonus, 0)
		t.equal("the bonus is in the passive ledger", w.auraPassive, 2500)
		t.equal("and NOT in the battle ledger (the base and the start only)", w.flex, A.StartAura + A.WinBase + r.taken)
		t.equal("the battle record holds it in milli", milli(w), 2500)
		t.equal("the whole aura earned on the record is the base and the take, not the bonus", w.flexToday.earned, A.WinBase + r.taken)
		t.equal("the shown aura counts it (whole)", AuraLedger.shown(w), w.flex + 2)
		t.equal("the hall of fame figure (best battle aura) is the battle ledger, bonus-free", w.auraBestBattle, w.flex)

		local d1, d2 = profile(10), profile(10)
		local dr = AuraLedger.settleBattle(d1, d2, 1, 2, nil, true, nil, 1000, true, true)
		t.equal("a draw's bonus is 0.75 for each wearer", dr.aBonus, 750)
		t.equal("both sides", dr.bBonus, 750)
		local l1, l2 = profile(10), profile(10)
		local lr = AuraLedger.settleBattle(l1, l2, 1, 2, 2, true, nil, 1000, true, true)
		t.equal("a finished loss's bonus is 0.5", lr.aBonus, 500)
		t.equal("and the winner's bonus is 2.5", lr.bBonus, 2500)

		-- The repeat factor comes first: the second win's base is 5, the third's 0.
		local p, q = profile(10), profile(10)
		AuraLedger.settleBattle(p, q, 1, 2, 1, false, nil, 1000, true, false)
		local second = AuraLedger.settleBattle(p, q, 1, 2, 1, false, nil, 1100, true, false)
		local third = AuraLedger.settleBattle(p, q, 1, 2, 1, false, nil, 1200, true, false)
		t.equal("a second win against the same player: 1.25", second.aBonus, 1250)
		t.equal("a third: no base, no bonus", third.aBonus, 0)
		t.equal("the record holds 2.5 + 1.25", milli(p), 3750)

		-- No set, no bonus; a forged flag is no set.
		local n1, n2 = profile(10), profile(10)
		local nr = AuraLedger.settleBattle(n1, n2, 1, 2, 1, true, nil, 1000, false, nil)
		t.equal("no set: nothing", nr.aBonus + nr.bBonus, 0)
		t.equal("no set: the record has no bonus", milli(n1), 0)
		local f1, f2 = profile(10), profile(10)
		local fr = AuraLedger.settleBattle(f1, f2, 1, 2, 1, true, nil, 1000, "yes" :: any, 1 :: any)
		t.equal("a forged flag is no set", fr.aBonus + fr.bBonus, 0)

		-- A forfeit pays no bonus to either side, the leaver no base either.
		local s1, s2 = profile(10), profile(10)
		local sr = AuraLedger.settleBattle(s1, s2, 1, 2, 1, true, 2, 1000, true, true)
		t.equal("a forfeit: the stayer is paid the win base", sr.aBase, A.WinBase)
		t.equal("a forfeit: no bonus for the stayer", sr.aBonus, 0)
		t.equal("a forfeit: no bonus for the leaver", sr.bBonus, 0)
		t.equal("a forfeit: nothing in either passive ledger", s1.auraPassive + s2.auraPassive, 0)
		local s3, s4 = profile(10), profile(10)
		local sr2 = AuraLedger.settleBattle(s3, s4, 1, 2, 1, true, 1, 1000, true, true)
		t.equal("the winner leaving: no bonus either", sr2.aBonus + sr2.bBonus, 0)

		-- Never on a placing.
		local pl = profile(10)
		AuraLedger.placing(pl, 1, 1000)
		t.equal("a placing pays no bonus", milli(pl) + pl.auraPassive, 0)

		-- Against a regular: base, take, then the bonus.
		local g = profile(10)
		local rr = AuraLedger.settleVsRegular(g, 3, "win", { aura = 300, max = 300, t = 1000 }, 1000, true)
		t.equal("a win over a regular: 2.5 bonus", rr.bonus, 2500)
		t.check("and the take still came from the pool", rr.taken > 0)
		t.equal("the bonus is in the passive ledger", g.auraPassive, 2500)
		t.equal("a draw with a regular: 0.75", AuraLedger.settleVsRegular(profile(10), 3, "draw", nil, 1000, true).bonus, 750)
		t.equal("a loss to a regular: 0.5", AuraLedger.settleVsRegular(profile(10), 3, "loss", nil, 1000, true).bonus, 500)
		t.equal("no set: no bonus against a regular", AuraLedger.settleVsRegular(profile(10), 3, "win", nil, 1000, false).bonus, 0)
		t.equal("the default is no set", AuraLedger.settleVsRegular(profile(10), 3, "win", nil, 1000).bonus, 0)

		-- Never taken: a take reads the loser's battle ledger only, so the passive ledger (and the bonus in it) is never touched.
		local rich, taker = profile(300, 300), profile(10)
		rich.auraPassive = 80000
		local before = rich.auraPassive
		local tr = AuraLedger.settleBattle(taker, rich, 1, 2, 1, true, nil, 1000, true, true)
		t.check("the take happened", tr.taken > 0)
		t.equal("a take never touches the loser's passive ledger: only their own 0.5 bonus was added", rich.auraPassive, before + 500)

		-- The bonus holds back room: base, take and placings see ceil(bonus / 1000) aura less.
		local near = profile(10)
		near.flexToday = { t = 1000, earned = 90, bonus = 5500 }
		t.equal("90 earned and 5.5 of bonus leave 4 whole aura of room", AuraLedger.battleRoom(near, 1000), 4)
		t.equal("a win's base is clipped to it", AuraLedger.finishBattle(near, "9", "win", 1000), 4)
		t.equal("and the bonus then gets only what exact milli is left: 0.5", AuraLedger.setBonus(near, 10, true, 1000), 500)
		t.equal("the record is exactly at the cap", near.flexToday.earned * 1000 + near.flexToday.bonus, A.BattleDailyCap * 1000)
		t.equal("no more bonus", AuraLedger.setBonus(near, 10, true, 1000), 0)
		t.equal("a window that ran out clears the bonus", AuraLedger.setBonus(near, 10, true, 1000 + DAY), 2500)

		-- The bonus survives a save and a reload (a relog is not a reset); a damaged one is 0 and never over the cap.
		local saved = profile(10)
		saved.flexToday = { t = 500, earned = 12, bonus = 7250 }
		local loaded = ProfileSchema.reconcile(saved)
		t.equal("the bonus is kept across a reload", loaded.flexToday.bonus, 7250)
		t.equal("with the rest of the record", loaded.flexToday.earned, 12)
		local noBonus = ProfileSchema.reconcile({ flexToday = { t = 500, earned = 12 } })
		t.equal("an old save has no bonus and gets none", noBonus.flexToday.bonus, nil)
		for _, junk in { -5, 0 / 0, math.huge, "x", {} } do
			local hurt = ProfileSchema.reconcile({ flexToday = { t = 500, earned = 12, bonus = junk } })
			t.check("a damaged bonus (" .. tostring(junk) .. ") is 0 or within the cap", (hurt.flexToday.bonus or 0) <= A.BattleDailyCap * 1000)
		end
		local huge = ProfileSchema.reconcile({ flexToday = { t = 500, earned = 12, bonus = 9e9 } })
		t.equal("a huge bonus is held at the cap", huge.flexToday.bonus, A.BattleDailyCap * 1000)
	end

	-- Eight adversarial scripts, a day and a week (E1, E2, AC11). The main player wears a complete set AND a Legendary outfit (the
	-- worst case for both, which no real player can do) and plays a loop that never rests. The caps are checked after every step in
	-- exact milli: battle record (base, takes, placings AND the bonus) at most 100, tournament at most 60, tick record at most 100,
	-- combined at most 200 for each window; the passive ledger may reach 120 (100 ticks plus up to 20 bonus) and a set at the cap
	-- moves 20 aura from the battle ledger to the passive one (findings B2 and B3).
	do
		local LEGENDARY_TICK = AuraRules.tickMilli("Legendary", "Legendary", "Legendary")
		local SCALE = A.Passive.StoreScale
		local BATTLE_MILLI = A.BattleDailyCap * SCALE
		local TICK_MILLI = A.Passive.DailyCap * SCALE

		-- act(main, now, n, ctx): one loop of play. ctx.bonus collects the bonus paid, ctx.fresh() makes a fresh opponent.
		local function simulate(name: string, seconds: number, step: number, act: (any, number, number, any) -> ())
			local main = profile(10)
			local startFlex = main.flex
			local ctx = { bonus = 0, ticks = 0, serial = 100 }
			function ctx.fresh(flex: number?)
				ctx.serial += 1
				return profile(flex or 5000, flex or 5000), ctx.serial
			end
			local flexWindows, passiveWindows, maxSide = {}, {}, 0
			local ok, tourneyOk, tickOk, floorOk = true, true, true, true
			local nextTick = 30
			local t0 = 1000
			local n = 0
			local now = t0
			while now < t0 + seconds do
				n += 1
				act(main, now, n, ctx)
				while nextTick <= now - t0 do
					ctx.ticks += AuraLedger.passive(main, LEGENDARY_TICK, t0 + nextTick)
					nextTick += 30
				end
				local rec = main.flexToday
				local side = rec.earned * SCALE + (rec.bonus or 0)
				flexWindows[rec.t] = true
				passiveWindows[main.auraPassiveToday.t] = true
				maxSide = math.max(maxSide, side)
				ok = ok and side <= BATTLE_MILLI
				tourneyOk = tourneyOk and main.auraTourneyToday.earned <= A.TournamentDailyCap
				tickOk = tickOk and main.auraPassiveToday.earned <= TICK_MILLI
				floorOk = floorOk and main.flex >= 0
				now += step
			end
			local fw, pw = 0, 0
			for _ in flexWindows do
				fw += 1
			end
			for _ in passiveWindows do
				pw += 1
			end
			local flexGain = main.flex - startFlex
			local label = name .. " (" .. (seconds / DAY) .. " d)"
			t.check(label .. ": the battle record (base, takes, placings, bonus) never passed 100 in exact milli", ok)
			t.check(label .. ": the tournament record never passed 60", tourneyOk)
			t.check(label .. ": the tick record never passed 100", tickOk)
			t.check(label .. ": the battle ledger never went negative", floorOk)
			t.check(label .. ": battle ledger plus bonus stayed at 100 a window", flexGain * SCALE + ctx.bonus <= BATTLE_MILLI * fw)
			t.check(label .. ": ticks stayed at 100 a window", ctx.ticks <= TICK_MILLI * pw)
			t.check(
				label .. ": the combined ceiling of 200 a window held",
				flexGain * SCALE + ctx.bonus + ctx.ticks <= (BATTLE_MILLI + TICK_MILLI) * math.max(fw, pw)
			)
			t.equal(label .. ": the passive ledger holds exactly the ticks and the bonus", main.auraPassive, ctx.ticks + ctx.bonus)
			t.check(
				label .. ": the passive ledger gained at most 120 a window (100 ticks plus 20 bonus)",
				main.auraPassive <= (TICK_MILLI + BATTLE_MILLI * 0.2) * math.max(fw, pw) + 1
			)
			t.check(
				label .. ": the best battle aura follows the battle ledger, never the bonus",
				main.auraBestBattle <= startFlex + flexGain + BATTLE_MILLI * fw / SCALE
			)
			return maxSide
		end

		local function bonusOf(ctx, result)
			ctx.bonus += result.aBonus or result.bonus or 0
		end

		local scripts = {
			{
				"grind fresh alts, always win and take",
				function(main, now, _, ctx)
					local alt, id = ctx.fresh(5000)
					bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, 1, true, nil, now, true, false))
				end,
				true,
			},
			{
				"thirty friends trading wins",
				function(main, now, n, ctx)
					ctx.friends = ctx.friends or {}
					local slot = (n % 30) + 1
					ctx.friends[slot] = ctx.friends[slot] or profile(400, 400)
					local friend, id = ctx.friends[slot], 1000 + slot
					local mainWins = (n // 30) % 2 == 0
					bonusOf(ctx, AuraLedger.settleBattle(main, friend, 1, id, if mainWins then 1 else id, true, nil, now, true, false))
				end,
				false,
			},
			{
				"one pair trading wins non-stop",
				function(main, now, n, ctx)
					ctx.friend = ctx.friend or profile(400, 400)
					bonusOf(ctx, AuraLedger.settleBattle(main, ctx.friend, 1, 2, if n % 2 == 0 then 1 else 2, true, nil, now, true, false))
				end,
				false,
			},
			{
				"draw farm, a fresh alt each time",
				function(main, now, _, ctx)
					local alt, id = ctx.fresh(10)
					bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, nil, true, nil, now, true, false))
				end,
				true,
			},
			{
				"finished-loss farm, a fresh alt each time",
				function(main, now, _, ctx)
					local alt, id = ctx.fresh(10)
					bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, id, true, nil, now, true, false))
				end,
				true,
			},
			{
				"six regulars, always win",
				function(main, now, n, ctx)
					ctx.pools = ctx.pools or {}
					local id = (n % 6) + 1
					ctx.pools[id] = ctx.pools[id] or { aura = 300, max = 300, t = now }
					bonusOf(ctx, AuraLedger.settleVsRegular(main, id, "win", ctx.pools[id], now, true))
				end,
				true,
			},
			{
				"tournaments only, a champion placing every loop",
				function(main, now, _, _)
					AuraLedger.placing(main, 1, now)
				end,
				false,
			},
			{
				"everything at once",
				function(main, now, n, ctx)
					ctx.pools = ctx.pools or {}
					local kind = n % 5
					if kind == 0 then
						local alt, id = ctx.fresh(5000)
						bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, 1, true, nil, now, true, false))
					elseif kind == 1 then
						local alt, id = ctx.fresh(10)
						bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, nil, true, nil, now, true, false))
					elseif kind == 2 then
						local alt, id = ctx.fresh(10)
						bonusOf(ctx, AuraLedger.settleBattle(main, alt, 1, id, id, true, nil, now, true, false))
					elseif kind == 3 then
						local id = (n % 6) + 1
						ctx.pools[id] = ctx.pools[id] or { aura = 300, max = 300, t = now }
						bonusOf(ctx, AuraLedger.settleVsRegular(main, id, "win", ctx.pools[id], now, true))
					else
						AuraLedger.placing(main, (n % 3) + 1, now)
					end
				end,
				true,
			},
		}
		for _, script in scripts do
			local name, act, saturates = script[1], script[2], script[3]
			-- A day at a 7 s loop, a week at a 31 s loop (the 30 s tick lands off the loop on purpose).
			local maxDay = simulate(name, DAY, 7, act)
			simulate(name, DAY * 7, 31, act)
			if saturates then
				t.equal(name .. ": the battle record fills to exactly 100.000 and no further", maxDay, BATTLE_MILLI)
			end
		end
	end

	-- R-0067 AC3: the passive cap stays 100 aura a rolling day. At the maximum tick (1,000 milli since gear adds 0, R-0070) tick 100
	-- reaches the cap and tick 101 pays 0.
	do
		t.equal("the passive cap is still 100", A.Passive.DailyCap, 100)
		local many = {}
		for n = 1, 20 do
			many[n] = "Common"
		end
		local maxTick = AuraRules.tickMilli("Legendary", "Legendary", "Legendary", many)
		t.equal("the maximum tick is 1,000 milli", maxTick, 1000)
		local p = profile()
		local now = 5000
		for n = 1, 99 do
			AuraLedger.passive(p, maxTick, now + n * A.Passive.TickSeconds)
		end
		t.equal("99 ticks hold 99,000 milli", p.auraPassive, 99000)
		t.equal("tick 100 pays the part that is left", AuraLedger.passive(p, maxTick, now + 100 * A.Passive.TickSeconds), 1000)
		t.equal("tick 100 reaches the cap", p.auraPassive, A.Passive.DailyCap * A.Passive.StoreScale)
		t.equal("tick 101 pays 0", AuraLedger.passive(p, maxTick, now + 101 * A.Passive.TickSeconds), 0)
		t.equal("the shown aura is the start plus 100", AuraLedger.shown(p), A.StartAura + 100)
	end

	A.TakeLive = gate
end
