-- The quest board's rules (card X2): the pool and config, unlock, counting, pay
-- once, the daily and weekly ceilings (with a fuzz), pause not reset, the
-- weekly goal, the free swap, Duels off and what the client sees.

local fs = require("@lune/fs")

return function(t)
	local QuestRules = t.load("src/shared/QuestRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Q = Config.Quests

	local DAY = 19996 -- a UTC day number to start from, a Monday: (19996 + 3) % 7 == 0
	local function ctx(duelsOff: boolean?, rng: any?)
		return { duelsOff = duelsOff, pick = if rng
			then function(n)
				return rng:NextInteger(1, n)
			end
			else nil }
	end
	local function match(game: string, outcome: string, extra: any?)
		local ev = { kind = "match", game = game, outcome = outcome, humans = 1, seconds = 60 }
		for k, v in extra or {} do
			ev[k] = v
		end
		return ev
	end
	local function total(payments: { any }): number
		local sum = 0
		for _, p in payments do
			sum += p.reward
		end
		return sum
	end
	local function unlocked(firstGame: string?, duelsOff: boolean?)
		local q = QuestRules.new()
		QuestRules.unlock(q, DAY, { firstGame = firstGame, duelsOff = duelsOff })
		return q
	end

	-- Config and pool.
	do
		local sum = 0
		for _, slot in Q.Slots do
			sum += slot.reward
		end
		t.equal("the daily ceiling is the slot rewards", Q.DailyCeiling, sum)
		t.check("the weekly reward fits its ceiling", Q.Weekly.reward <= Q.WeeklyCeiling)
		t.equal("the week starts on Monday", (DAY + 3) % 7, 0)
		t.equal("day 0 (a Thursday) is in week 0", QuestRules.weekOf(0), 0)
		t.equal("the Monday after day 0 starts week 1", QuestRules.weekOf(4), 1)
		t.equal("the Sunday before it ends week 0", QuestRules.weekOf(3), 0)
		t.equal("a Unix time maps to its UTC day", QuestRules.dayOf(86399), 0)
		t.equal("midnight starts the next day", QuestRules.dayOf(86400), 1)

		local ids = {}
		local gameNames = { "Snack Drop", "Basket Toss", "Run and Escape", "Brick Buddies", "Mountain Racers" }
		local banned = { "spend", "spin", "buy", "explor", "earn", "ticket", "claim", "streak", "expire", "hurry", "visit", "robux", "wheel" }
		for _, goal in Q.Pool do
			t.check("goal ids are unique: " .. goal.id, not ids[goal.id])
			ids[goal.id] = true
			local pools = {}
			for _, slot in Q.Slots do
				pools[slot.pool] = true
			end
			t.check(goal.id .. " is in a real pool", pools[goal.pool] == true)
			t.check(goal.id .. " has a target", goal.target >= 1)
			local line = goal.text
			for _, name in gameNames do
				line = line:gsub(name, "Game")
			end
			local words = 0
			for _ in line:gmatch("%S+") do
				words += 1
			end
			t.check(goal.id .. " reads in 4 words or fewer: " .. goal.text, words <= 4)
			for _, word in banned do
				t.check(goal.id .. " never says " .. word, not goal.text:lower():find(word, 1, true) and not (goal.tag or ""):lower():find(word, 1, true))
			end
			t.check(goal.id .. " has an icon", type(goal.icon) == "string")
			if goal.kind == "scoreTotal" then
				t.check(goal.id .. " names a game", type(goal.game) == "string" and Config.GameNames[goal.game] ~= nil)
			end
		end
		for index, id in Q.Starter do
			local goal = QuestRules.goal(id)
			t.check("starter " .. id .. " exists", goal ~= nil)
			t.equal("starter " .. id .. " is in slot " .. index, goal and goal.pool, Q.Slots[index].pool)
		end
		local noDuels = QuestRules.goal(Q.StarterNoDuels)
		t.check("the no-Duels starter exists and needs no mog", noDuels ~= nil and not noDuels.needsDuels)
		local togetherNoMog = 0
		for _, goal in Q.Pool do
			if goal.pool == "together" and not goal.needsDuels then
				togetherNoMog += 1
			end
		end
		t.check("a player with Duels off always has a together goal to be dealt", togetherNoMog >= 2)
		for _, outcome in { "forfeit", "left", "dnf", "forfeitWin" } do
			t.check(outcome .. " never counts", not table.find(Q.CountOutcomes, outcome))
		end
	end

	-- Saved state.
	do
		local clean = QuestRules.sanitize(nil)
		t.equal("a new player is locked", clean.unlocked, false)
		local junk = QuestRules.sanitize({
			unlocked = true,
			swapDay = -4,
			weekly = { days = "x", lastDay = 1e999, doneWeek = 3.7 },
			paid = { day = 5, earned = 99 },
			slots = {
				{ id = "nope", progress = 3 },
				{ id = "playTwoGames", progress = 1 }, -- a play goal in the score slot
				{ id = "finishMog", progress = 0.5, doneDay = "x", games = { a = true, [4] = true } },
			},
		})
		t.check("an unknown goal is replaced, never left as a hole", junk.slots[1] ~= nil and junk.slots[1].id ~= "nope")
		t.equal("a goal from the wrong pool is replaced by one of its pool", QuestRules.goal(junk.slots[2].id).pool, Q.Slots[2].pool)
		t.equal("a replaced goal starts at zero", junk.slots[2].progress, 0)
		t.equal("slots are a gap-free array, so the profile can be saved", #junk.slots, #Q.Slots)
		t.equal("a real goal is kept", junk.slots[3].id, "finishMog")
		t.equal("fractional progress is floored", junk.slots[3].progress, 0)
		t.equal("a junk done day falls back", junk.slots[3].doneDay, 0)
		t.equal("only string game names are kept", junk.slots[3].games[4], nil)
		t.equal("a negative swap day falls back", junk.swapDay, 0)
		t.equal("a junk weekly count falls back", junk.weekly.days, 0)
		t.equal("an infinite day falls back", junk.weekly.lastDay, 0)
		t.equal("paid today is held to the ceiling", junk.paid.earned, Q.DailyCeiling)
		local _, payments = QuestRules.refresh(junk, DAY, ctx())
		t.equal("a refresh pays nothing here", total(payments), 0)
		local hole = QuestRules.sanitize({ unlocked = true, slots = { [3] = { id = "finishMog", progress = 1 } } })
		t.equal("one valid slot among empty ones still gives three", #hole.slots, #Q.Slots)
		t.equal("and keeps the valid one", hole.slots[3].progress, 1)
		t.equal("an unlocked state with no slots gets all three", #QuestRules.sanitize({ unlocked = true }).slots, #Q.Slots)
		t.equal("a locked state keeps no slots", #QuestRules.sanitize({ unlocked = false, slots = { { id = "playTwoGames" } } }).slots, 0)
	end

	-- Unlock and the starter set.
	do
		local q = unlocked("Snake")
		t.equal("unlock deals three goals", #q.slots, 3)
		t.equal("the play goal is the starter", q.slots[1].id, "playTwoGames")
		t.equal("it starts with a head start of one", q.slots[1].progress, 1)
		t.equal("the score goal follows the first match's game", q.slots[2].id, "scoreSnake")
		t.equal("the together goal is a mog", q.slots[3].id, "finishMog")
		t.equal("unlocking again does nothing", #QuestRules.unlock(q, DAY, { firstGame = "Snake" }), 0)
		t.equal("Snack Drop as the first game gives its score goal", unlocked("SnackDrop").slots[2].id, "scoreSnackDrop")
		t.equal("a game with no score goal falls back to Snake", unlocked("Checkers").slots[2].id, "scoreSnake")
		t.equal("Duels off starts with a goal that needs no mog", unlocked("Snake", true).slots[3].id, Q.StarterNoDuels)

		-- The first match is the head start: playing the same game again adds nothing.
		local again = unlocked("Snake")
		QuestRules.record(again, match("Snake", "done", { score = 4 }), DAY, ctx())
		t.equal("the same game again is not a second game", again.slots[1].progress, 1)
		t.equal("but progress on the score goal counts", again.slots[2].progress, 4)
		local _, payments = QuestRules.record(again, match("RunEscape", "done", { score = 10 }), DAY, ctx())
		t.equal("a second game finishes the play goal", total(payments), Q.Slots[1].reward)
		local locked = QuestRules.new()
		local changes = QuestRules.record(locked, match("Snake", "done", { score = 10 }), DAY, ctx())
		t.equal("nothing counts before the unlock", #changes, 0)
	end

	-- What counts.
	do
		local function progressAfter(ev: any, slot: number?): number
			local q = unlocked("Snake")
			QuestRules.record(q, ev, DAY, ctx())
			return q.slots[slot or 2].progress
		end
		t.equal("a win counts", progressAfter(match("Snake", "win", { score = 3 })), 3)
		t.equal("a loss counts", progressAfter(match("Snake", "loss", { score = 3 })), 3)
		t.equal("a draw counts", progressAfter(match("Snake", "draw", { score = 3 })), 3)
		t.equal("a forfeit does not", progressAfter(match("Snake", "forfeit", { score = 3 })), 0)
		t.equal("a leave does not", progressAfter(match("Snake", "left", { score = 3 })), 0)
		t.equal("a dnf does not", progressAfter(match("Snake", "dnf", { score = 3 })), 0)
		t.equal("a forfeit win does not", progressAfter(match("Snake", "forfeitWin", { score = 3 })), 0)
		t.equal("a solo play under the minimum time does not", progressAfter(match("Snake", "done", { score = 3, seconds = Q.MinMatchSeconds - 1 })), 0)
		t.equal("a win under the minimum time does not either", progressAfter(match("Snake", "win", { score = 3, seconds = Q.MinMatchSeconds - 1 })), 0)
		t.equal("counts() agrees: an instant match does not count", QuestRules.counts(match("Checkers", "win", { seconds = 2 })), false)
		t.equal("counts() agrees: a normal match does", QuestRules.counts(match("Checkers", "win", { seconds = 60 })), true)
		t.equal("counts() agrees: a forfeit does not", QuestRules.counts(match("Checkers", "forfeit", { seconds = 60 })), false)
		t.equal("counts() lets a mog through", QuestRules.counts({ kind = "mog", humans = 1 }), true)
		t.equal("a solo play at the minimum time does", progressAfter(match("Snake", "done", { score = 3, seconds = Q.MinMatchSeconds })), 3)
		t.equal("another game's score does not count", progressAfter(match("SnackDrop", "done", { score = 300 })), 0)
		t.equal("a zero score adds nothing", progressAfter(match("Snake", "done", { score = 0 })), 0)
		t.equal(
			"scores add up",
			(function()
				local q = unlocked("Snake")
				QuestRules.record(q, match("Snake", "done", { score = 3 }), DAY, ctx())
				QuestRules.record(q, match("Snake", "done", { score = 4 }), DAY, ctx())
				return q.slots[2].progress
			end)(),
			7
		)

		-- Together goals.
		local function togetherAfter(id: string, ev: any): number
			local q = unlocked("Snake")
			q.slots[3] = { id = id, progress = 0, doneDay = 0, games = {} }
			QuestRules.record(q, ev, DAY, ctx())
			return q.slots[3].progress
		end
		t.equal("a mog counts for the mog goal", togetherAfter("finishMog", { kind = "mog", humans = 1 }), 1)
		t.equal("a match is not a mog", togetherAfter("finishMog", match("Checkers", "win", { humans = 2 })), 0)
		t.equal("a game with another player counts", togetherAfter("playWithPlayer", match("Checkers", "win", { humans = 2 })), 1)
		t.equal("a game alone does not", togetherAfter("playWithPlayer", match("Snake", "done", { humans = 1 })), 0)
		t.equal("a mog against a real player counts as a game together", togetherAfter("playWithPlayer", { kind = "mog", humans = 2 }), 1)
		t.equal("a mog against a regular does not", togetherAfter("playWithPlayer", { kind = "mog", humans = 1 }), 0)
		t.equal("a board game counts", togetherAfter("playBoardGame", match("Mancala", "loss", { humans = 1 })), 1)
		t.equal("an arcade game is not a board game", togetherAfter("playBoardGame", match("Snake", "done")), 0)
		t.equal("a Brick Buddies level together counts", togetherAfter("brickBuddiesLevel", match("BrickBuddies", "done", { humans = 2, levels = 1 })), 1)
		t.equal("no level cleared does not", togetherAfter("brickBuddiesLevel", match("BrickBuddies", "done", { humans = 2, levels = 0 })), 0)
		t.equal("a level alone does not", togetherAfter("brickBuddiesLevel", match("BrickBuddies", "done", { humans = 1, levels = 2 })), 0)

		-- Play goals.
		local function playAfter(id: string, events: { any }): number
			local q = unlocked("Snake")
			q.slots[1] = { id = id, progress = 0, doneDay = 0, games = {} }
			for _, ev in events do
				QuestRules.record(q, ev, DAY, ctx())
			end
			return q.slots[1].progress
		end
		t.equal("arcade plays count each play", playAfter("playArcade", { match("Snake", "done"), match("Snake", "done") }), 2)
		t.equal("a board game is not an arcade play", playAfter("playArcade", { match("Checkers", "win") }), 0)
		-- R-0077 c2: the five newer games count as arcade plays.
		for _, id in { "FizzFloat", "MoleMallet", "BottleSplash", "SnackTray", "TowerStack" } do
			t.check(id .. " is in Quests.Arcade", table.find(Config.Quests.Arcade, id) ~= nil)
			t.equal(id .. " counts as an arcade play", playAfter("playArcade", { match(id, "done") }), 1)
		end
		t.equal("distinct games count each game once", playAfter("playTwoGames", { match("Snake", "done"), match("Snake", "done") }), 1)
		t.equal("two games make two", playAfter("playTwoGames", { match("Snake", "done"), match("Checkers", "win") }), 2)
	end

	-- Paid once, and the day's ceiling.
	do
		local q = unlocked("Snake")
		local _, p1 = QuestRules.record(q, match("RunEscape", "done", { score = 5 }), DAY, ctx())
		t.equal("finishing a goal pays its slot reward", total(p1), Q.Slots[1].reward)
		t.equal("it is a daily payment", p1[1].kind, "daily")
		local _, p2 = QuestRules.record(q, match("Checkers", "win"), DAY, ctx())
		t.equal("a finished goal pays nothing more", total(p2), 0)
		local _, p3 = QuestRules.record(q, match("Snake", "done", { score = 10 }), DAY, ctx())
		t.equal("the score goal pays its reward", total(p3), Q.Slots[2].reward)
		local _, p4 = QuestRules.record(q, { kind = "mog", humans = 1 }, DAY, ctx())
		t.equal("the mog goal pays its reward", total(p4), Q.Slots[3].reward)
		t.equal("the three together are the daily ceiling", q.paid.earned, Q.DailyCeiling)
		local view = QuestRules.view(q, DAY)
		t.equal("all three done is the done-for-today state", view.allDone, true)
		local _, p5 = QuestRules.record(q, { kind = "mog", humans = 1 }, DAY, ctx())
		t.equal("more play the same day pays nothing", total(p5), 0)
		local newGoals = QuestRules.refresh(q, DAY + 1, ctx())
		t.equal("the next day deals new goals to finished slots", #newGoals, 3)
		t.equal("the new goals are not done", QuestRules.view(q, DAY + 1).allDone, false)
		t.equal("and show 0 progress", QuestRules.view(q, DAY + 1).slots[2].progress, 0)
	end

	-- Pause, not reset.
	do
		local q = unlocked("Snake")
		QuestRules.record(q, match("Snake", "done", { score = 6 }), DAY, ctx())
		QuestRules.record(q, match("RunEscape", "done", { score = 5 }), DAY, ctx())
		-- Slot 1 is done; slot 2 is at 6/10; slot 3 is at 0.
		QuestRules.refresh(q, DAY + 5, ctx())
		t.equal("an unfinished goal keeps its id after days away", q.slots[2].id, "scoreSnake")
		t.equal("and its progress", q.slots[2].progress, 6)
		t.equal("a finished slot has a new goal", q.slots[1].progress, 0)
		t.check("the new goal is a different one", q.slots[1].id ~= "playTwoGames")
		QuestRules.record(q, match("Snake", "done", { score = 4 }), DAY + 5, ctx())
		t.equal("the waiting goal finishes later", q.slots[2].doneDay, DAY + 5)
	end

	-- The weekly goal.
	do
		local q = unlocked("Snake")
		local function finishFirst(day: number): any
			-- Finish whichever play goal is dealt: two arcade plays or two games.
			local before = {}
			for i, s in q.slots do
				before[i] = s.doneDay
			end
			local payments = {}
			for _ = 1, 4 do
				for _, g in { "Snake", "Checkers", "RunEscape", "Mancala" } do
					local _, pay = QuestRules.record(q, match(g, "win", { score = 0 }), day, ctx())
					for _, p in pay do
						table.insert(payments, p)
					end
				end
			end
			return payments
		end
		local weeklyPaid = 0
		for offset = 0, 2 do
			local pay = finishFirst(DAY + offset)
			for _, p in pay do
				if p.kind == "weekly" then
					weeklyPaid += p.reward
				end
			end
		end
		t.equal("three distinct goal days pay the weekly goal", weeklyPaid, Q.Weekly.reward)
		t.equal("the count resets on payment", q.weekly.days, 0)
		t.equal("the week is marked paid", QuestRules.view(q, DAY + 2).weekly.paidThisWeek, true)

		-- More goal days in the same week are held and carry to the next week.
		local held = 0
		for offset = 3, 5 do
			for _, p in finishFirst(DAY + offset) do
				if p.kind == "weekly" then
					held += p.reward
				end
			end
		end
		t.equal("a second weekly payment waits for the next week", held, 0)
		t.equal("the days carry over", q.weekly.days, 3)
		local _, carried = QuestRules.refresh(q, DAY + 7, ctx())
		t.equal("the next week pays what was held", total(carried), Q.Weekly.reward)
		t.equal("and resets it", q.weekly.days, 0)

		-- Two goals on one day are one goal day.
		local one = unlocked("Snake")
		QuestRules.record(one, match("RunEscape", "done", { score = 10 }), DAY, ctx())
		QuestRules.record(one, match("Snake", "done", { score = 10 }), DAY, ctx())
		t.equal("goals finished the same day count once", one.weekly.days, 1)
	end

	-- The free swap.
	do
		local q = unlocked("Snake")
		local ok, why = QuestRules.swap(q, 3, DAY, ctx())
		t.equal("a swap works", ok, true)
		t.check("the goal changed", q.slots[3].id ~= "finishMog")
		t.equal("its progress starts again", q.slots[3].progress, 0)
		ok, why = QuestRules.swap(q, 2, DAY, ctx())
		t.equal("a second swap the same day is refused", ok, false)
		t.equal("with the reason", why, "used")
		ok = QuestRules.swap(q, 2, DAY + 1, ctx())
		t.equal("the swap comes back the next UTC day", ok, true)
		QuestRules.record(q, match("RunEscape", "done", { score = 5 }), DAY + 1, ctx())
		local fresh = unlocked("Snake")
		QuestRules.record(fresh, match("RunEscape", "done", { score = 5 }), DAY, ctx())
		ok, why = QuestRules.swap(fresh, 1, DAY, ctx())
		t.equal("a finished goal can't be swapped", why, "done")
		t.equal("a locked player can't swap", select(2, QuestRules.swap(QuestRules.new(), 1, DAY, ctx())), "locked")
		t.equal(
			"a swap pays and costs nothing",
			total((function()
				local _, p = QuestRules.refresh(fresh, DAY, ctx())
				return p
			end)()),
			0
		)
	end

	-- Duels off.
	do
		local q = unlocked("Snake")
		local changes = QuestRules.duelsOff(q, ctx())
		t.equal("turning Duels off swaps the mog goal", #changes, 1)
		t.check("to a goal that needs no mog", not QuestRules.goal(q.slots[3].id).needsDuels)
		t.equal("without using the day's swap", q.swapDay, 0)
		t.equal("it does nothing the second time", #QuestRules.duelsOff(q, ctx()), 0)
		local rng = t.Random.new(11)
		for _ = 1, 40 do
			local p = unlocked("Snake", true)
			QuestRules.swap(p, 3, DAY, ctx(true, rng))
			t.check("a player with Duels off is never dealt a mog goal", not QuestRules.goal(p.slots[3].id).needsDuels)
		end
	end

	-- A refresh keeps every path honest: Duels off, days in the future, a held weekly payment.
	do
		-- A saved mog goal on a player with Duels off (a damaged save) is replaced at the next refresh.
		local q = unlocked("Snake")
		local changes = QuestRules.refresh(q, DAY, ctx(true))
		t.check("a refresh with Duels off replaces an unfinished mog goal", not QuestRules.goal(q.slots[3].id).needsDuels)
		t.equal("and says so", #changes, 1)
		t.equal("without using the day's swap", q.swapDay, 0)
		local done = unlocked("Snake")
		QuestRules.record(done, { kind = "mog", humans = 1 }, DAY, ctx())
		QuestRules.refresh(done, DAY, ctx(true))
		t.equal("a finished mog goal is left alone", done.slots[3].id, "finishMog")

		-- A state saved by a clock that ran ahead (a dev day shift) is pulled back to today.
		local ahead = unlocked("Snake")
		QuestRules.record(ahead, match("RunEscape", "done", { score = 5 }), DAY + 30, ctx())
		QuestRules.refresh(ahead, DAY, ctx())
		t.check("a done day far in the future is pulled back", ahead.slots[1].doneDay <= DAY)
		t.check("so is the weekly day", ahead.weekly.lastDay <= DAY)
		t.equal("and the paid-today window", ahead.paid.day, DAY)
		-- One day ahead is clock skew between servers, and is left alone (no second payout by hopping).
		local skewed = unlocked("Snake")
		QuestRules.record(skewed, match("RunEscape", "done", { score = 5 }), DAY + 1, ctx())
		local before = skewed.slots[1].id
		local _, skewPay = QuestRules.refresh(skewed, DAY, ctx())
		t.equal("a slot finished one day ahead stays finished", skewed.slots[1].id, before)
		t.equal("and pays nothing again", total(skewPay), 0)
		t.equal("the day's paid total is kept", skewed.paid.earned, Q.Slots[1].reward)
		local _, again = QuestRules.record(ahead, match("Snake", "done", { score = 10 }), DAY, ctx())
		t.equal("play still pays after the pull-back", total(again), Q.Slots[2].reward)

		-- A weekly payment made at a refresh says so too.
		local held = unlocked("Snake")
		held.weekly.days = Q.Weekly.target
		held.weekly.doneWeek = QuestRules.weekOf(DAY) - 1
		local weeklyChanges, weeklyPayments = QuestRules.refresh(held, DAY, ctx())
		t.equal("a refresh pays a held weekly goal", total(weeklyPayments), Q.Weekly.reward)
		local said = false
		for _, change in weeklyChanges do
			said = said or change.kind == "weeklyDone"
		end
		t.check("and reports it for the reward moment", said)
		for _, slot in Q.Slots do
			local n = 0
			for _, goal in Q.Pool do
				if goal.pool == slot.pool then
					n += 1
				end
			end
			t.check("the " .. slot.pool .. " pool has a goal", n >= 1)
		end
	end

	-- The view.
	do
		local q = unlocked("Snake")
		local view = QuestRules.view(q, DAY)
		t.equal("the view has three goals", #view.slots, 3)
		t.equal("progress shows the head start", view.slots[1].progress, 1)
		t.equal("with its target", view.slots[1].target, 2)
		t.equal("and the slot reward", view.slots[3].reward, Q.Slots[3].reward)
		t.equal("the weekly goal shows its reward", view.weekly.reward, Q.Weekly.reward)
		t.equal("the swap is unused", view.swapUsed, false)
		t.equal("a locked player has no goals", #QuestRules.view(QuestRules.new(), DAY).slots, 0)
	end

	-- However events are combined, quests never pay more than the daily ceiling in a
	-- UTC day or the weekly ceiling in a UTC week, and nothing pays twice.
	do
		local games = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "BrickBuddies", "MountainRacers", "SpellVolley", "Checkers", "Mancala", "FourInRow" }
		local outcomes = { "win", "loss", "draw", "done", "forfeit", "left", "dnf", "forfeitWin" }
		local worstDay, worstWeek, runs = 0, 0, 0
		t.forSeeds("quest fuzz", 60, function(seed, rng)
			local q = QuestRules.new()
			local day = DAY + rng:NextInteger(0, 6)
			local perDay: { [number]: number } = {}
			local perWeek: { [number]: number } = {}
			local weeklyPays: { [number]: number } = {}
			QuestRules.unlock(q, day, {
				firstGame = games[rng:NextInteger(1, #games)],
				duelsOff = rng:NextInteger(1, 4) == 1,
				pick = function(n)
					return rng:NextInteger(1, n)
				end,
			})
			for _ = 1, 400 do
				if rng:NextInteger(1, 5) == 1 then
					day += rng:NextInteger(0, 9)
				end
				local c = ctx(rng:NextInteger(1, 5) == 1, rng)
				local roll = rng:NextInteger(1, 12)
				local changes, payments
				if roll == 1 then
					changes, payments = QuestRules.record(q, { kind = "mog", humans = rng:NextInteger(1, 2) }, day, c)
				elseif roll == 2 then
					QuestRules.swap(q, rng:NextInteger(1, 3), day, c)
					changes, payments = QuestRules.refresh(q, day, c)
				elseif roll == 3 then
					QuestRules.duelsOff(q, c)
					changes, payments = QuestRules.refresh(q, day, c)
				else
					changes, payments = QuestRules.record(
						q,
						match(games[rng:NextInteger(1, #games)], outcomes[rng:NextInteger(1, #outcomes)], {
							score = rng:NextInteger(0, 400),
							humans = rng:NextInteger(1, 2),
							levels = rng:NextInteger(0, 3),
							seconds = rng:NextInteger(5, 120),
						}),
						day,
						c
					)
				end
				runs += 1
				for _, p in payments do
					if p.kind == "daily" then
						perDay[day] = (perDay[day] or 0) + p.reward
					else
						local week = QuestRules.weekOf(day)
						perWeek[week] = (perWeek[week] or 0) + p.reward
						weeklyPays[week] = (weeklyPays[week] or 0) + 1
					end
				end
				-- Another state from the saved copy behaves the same (nothing hides in memory).
				if runs % 97 == 0 then
					q = QuestRules.sanitize(q)
				end
			end
			for _, earned in perDay do
				worstDay = math.max(worstDay, earned)
			end
			for week, earned in perWeek do
				worstWeek = math.max(worstWeek, earned)
				t.check(("seed %d week %d pays the weekly goal at most once"):format(seed, week), weeklyPays[week] <= 1)
			end
			-- The worst values only grow, so the first seed to break a ceiling is the one reported.
			t.check(("seed %d stays under the day and week ceilings"):format(seed), worstDay <= Q.DailyCeiling and worstWeek <= Q.WeeklyCeiling)
		end)
		t.check(("no day pays more than %d (worst %d)"):format(Q.DailyCeiling, worstDay), worstDay <= Q.DailyCeiling)
		t.check(("no week pays more than %d (worst %d)"):format(Q.WeeklyCeiling, worstWeek), worstWeek <= Q.WeeklyCeiling)
		t.check("the fuzz ran", t.singleSeed or runs > 20000)
	end

	-- The Quests done row (card ui-wave1-followups, F2): the check badge sits on the corner of its icon tile, over the edge of the glyph, by
	-- design; the audit reads 0 on the row only because the badge declares that, with a reason.
	do
		local source = fs.readFile("src/client/Quests.luau")
		local from = source:find("local function iconTile", 1, true)
		local to = from and source:find("\nend\n", from, true)
		local body = if from and to then source:sub(from, to) else ""
		t.check("iconTile is there", body ~= "")
		t.check("the done check badge is a variable that can be marked", body:find('local badge = UI.make("Frame", {', 1, true) ~= nil)
		local reason = body:match('badge:SetAttribute%("IntendedOverlap", "([^"]*)"%)')
		t.check("the done check badge declares IntendedOverlap with a reason", reason ~= nil and #reason > 12)
		t.check("the badge stays above the glyph (ZIndex 3)", body:find("ZIndex = 3,", 1, true) ~= nil)
	end
end
