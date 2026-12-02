--!nonstrict
-- The shared co-op rules (R-0073, card coop-shared): which steps a game uses, the idle gate, the practice ticket count, the copy.
-- The pair, practice and idle flows through the real services are in tests/scenarios/coop.scenario.luau.

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local GameRegistry = t.load("src/shared/GameRegistry.luau")
	local PayoutRules = t.load("src/server/PayoutRules.luau")
	local CoopRules = t.load("src/server/CoopRules.luau")

	-- C1: the steps a game uses.
	t.check("Brick Buddies is a co-op game", CoopRules.isCoop("BrickBuddies"))
	t.check("Checkers is not", not CoopRules.isCoop("Checkers"))
	t.check("Mole Mallet is not", not CoopRules.isCoop("MoleMallet"))
	t.check("an unknown id is not", not CoopRules.isCoop("NoSuchGame"))
	t.equal("a co-op game uses CoopSteps", CoopRules.stepsFor("BrickBuddies"), Config.DiminishingReturns.CoopSteps)
	t.equal("a versus game gets nil, so Steps apply", CoopRules.stepsFor("FourInRow"), nil)
	for _, row in GameRegistry.games do
		t.equal(row.id .. " uses CoopSteps exactly when its kind is coop", CoopRules.stepsFor(row.id) ~= nil, row.kind == "coop")
	end
	do
		local pairs = {}
		local seen = {}
		for round = 1, 12 do
			seen[round] = PayoutRules.record(pairs, "BrickBuddies:2", 1000, CoopRules.stepsFor("BrickBuddies"))
		end
		for round = 1, 6 do
			t.equal(("co-op round %d is full"):format(round), seen[round], 1)
		end
		for round = 7, 10 do
			t.equal(("co-op round %d is half"):format(round), seen[round], 0.5)
		end
		t.equal("co-op round 11 pays 0", seen[11], 0)
		local versus = {}
		local counts = {}
		for round = 1, 7 do
			counts[round] = PayoutRules.record(versus, "FourInRow:2", 1000)
		end
		t.check("a versus game still has 3 full, 3 half, then 0", counts[3] == 1 and counts[4] == 0.5 and counts[6] == 0.5 and counts[7] == 0)
	end

	-- C2: the idle gate.
	t.check("a player with an input is paid", CoopRules.hasInput({ 3, 0 }, 1))
	t.check("a player with none is not", not CoopRules.hasInput({ 3, 0 }, 2))
	t.check("a missing seat is not", not CoopRules.hasInput({ 3 }, 2))
	t.check("a missing table is not", not CoopRules.hasInput(nil, 1))

	-- C3: practice is half of the co-op tickets, rounded down, for progress only.
	t.equal("6 pair tickets: 3", CoopRules.practiceTickets(6), 3)
	t.equal("2 pair tickets: 1", CoopRules.practiceTickets(2), 1)
	t.equal("1 pair ticket rounds down to 0", CoopRules.practiceTickets(1), 0)
	t.equal("no progress: 0", CoopRules.practiceTickets(0), 0)
	t.equal("a negative number: 0", CoopRules.practiceTickets(-4), 0)
	t.equal("not a number: 0", CoopRules.practiceTickets("6"), 0)
	t.equal("NaN: 0", CoopRules.practiceTickets(0 / 0), 0)

	-- R-0078: "Play with bot" starts practice now only for a lone, seated player at a practice game with no match and one request a wait.
	do
		local function ask(changes)
			local s = { gameType = "TowerStack", seated = true, occupants = 1, seats = 2, matchRunning = false, botSeat = nil, used = false }
			for k, v in changes do
				s[k] = v
			end
			return CoopRules.practiceNowAllowed(s)
		end
		for _, id in { "TowerStack", "BottleSplash", "SnackTray" } do
			t.check(id .. ": a lone seated player may start practice now", ask({ gameType = id }))
		end
		local refusals = {
			{ "not seated at that station", { seated = false } },
			{ "a second player is seated", { occupants = 2 } },
			{ "nobody is seated", { occupants = 0 } },
			{ "Brick Buddies stays human-only", { gameType = "BrickBuddies" } },
			{ "a versus game", { gameType = "Checkers" } },
			{ "an arcade game", { gameType = "MoleMallet" } },
			{ "an unknown game", { gameType = "NoSuchGame" } },
			{ "a game id that is not a string", { gameType = 5 } },
			{ "a match is running", { matchRunning = true } },
			{ "this wait already took a request", { used = true } },
			{ "a dev bot holds a seat", { botSeat = 2 } },
			{ "a one-seat station", { seats = 1 } },
		}
		for _, row in refusals do
			local ok, reason = ask(row[2])
			t.check("refused: " .. row[1], not ok and type(reason) == "string")
		end
		t.check("refused: no state", not CoopRules.practiceNowAllowed(nil))
		t.equal("the button says what it does", GameCopy.coop.playWithBot, "Play with bot")
		t.equal("the practice wait is still 20 s", Config.CoopPractice.WaitSeconds, 20)
		t.equal("practice still pays half", Config.Payouts.CoopPractice.divisor, 2)
	end

	-- C4: no ceiling rises.
	t.equal("VersusDailyCap stays 60", Config.Payouts.VersusDailyCap, 60)
	t.equal("ArcadePool.Daily stays 90", Config.Payouts.ArcadePool.Daily, 90)
	t.equal("CoopPractice has a pool share of 10", Config.Payouts.ArcadePool.Share.CoopPractice, 10)

	-- C7: the copy before a practice round, soft, no loss words, and the short forms of the notes.
	t.equal("the practice line", GameCopy.coop.practiceLine, "Practice: half tickets. Bring a friend for full tickets.")
	for name, line in GameCopy.coop do
		t.check(
			("coop copy %s has no loss framing"):format(name),
			not line:lower():find("lose") and not line:lower():find("miss") and not line:lower():find("only")
		)
	end
	t.equal("the same-partner note is short", GameCopy.shortNote(GameCopy.coop.repeatNote:format(50)), "Reduced to 50%: same partner")
	t.equal("the no-tickets partner note is within 5 words", GameCopy.shortNote(GameCopy.coop.noneNote), GameCopy.coop.noneNote)
	t.equal("the idle note is within 5 words", GameCopy.shortNote(GameCopy.coop.idleNote), GameCopy.coop.idleNote)
end
