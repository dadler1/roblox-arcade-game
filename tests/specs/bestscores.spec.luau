-- Cabinet high-score boards: personal bests, the server's best-of-today list
-- and its daily reset, the write throttle and the number format.

return function(t)
	local BestScores = t.load("src/shared/BestScores.luau")
	local Config = t.load("src/shared/Config.luau")
	local DAY = 24 * 60 * 60

	-- R-0077 c3: the five newer games have a board entry and a unit, and a finish is a personal best.
	for _, id in { "FizzFloat", "MoleMallet", "BottleSplash", "SnackTray", "TowerStack" } do
		t.check(id .. " is in BestScores.Games", table.find(Config.BestScores.Games, id) ~= nil)
		t.check(id .. " has a unit", type(Config.BestScores.Units[id]) == "string")
		t.check(id .. " first score is a best", BestScores.isPersonalBest(nil, 3))
	end
	for _, id in Config.BestScores.Games do
		t.check(id .. " board has a unit", type(Config.BestScores.Units[id]) == "string")
	end
	local now = 10 * DAY + 100

	t.check("a first score is a best", BestScores.isPersonalBest(nil, 12))
	t.check("a higher score is a best", BestScores.isPersonalBest(10, 11))
	t.check("a tie is not a best", not BestScores.isPersonalBest(10, 10))
	t.check("a lower score is not a best", not BestScores.isPersonalBest(10, 9))
	t.check("zero is never a best", not BestScores.isPersonalBest(nil, 0))
	t.check("a corrupt saved value counts as no best", BestScores.isPersonalBest("x", 5))

	do
		local today = BestScores.newToday(now)
		t.check("a first entry lands on the board", BestScores.addToday(today, now, "Snake", 1, "Ann", 20, 3))
		t.check("a second player lands too", BestScores.addToday(today, now, "Snake", 2, "Bob", 35, 3))
		t.equal("the best is first", today.games.Snake[1].name, "Bob")
		t.check("a lower score from the same player changes nothing", not BestScores.addToday(today, now, "Snake", 2, "Bob", 10, 3))
		t.check("a higher one replaces the player's entry", BestScores.addToday(today, now, "Snake", 1, "Ann", 50, 3))
		t.equal("one entry per player", #today.games.Snake, 2)
		t.equal("the new best moves up", today.games.Snake[1].name, "Ann")
		BestScores.addToday(today, now, "Snake", 3, "Cy", 5, 3)
		t.check("a score too low for a full board misses it", not BestScores.addToday(today, now, "Snake", 4, "Di", 1, 3))
		t.equal("the board stays at its limit", #today.games.Snake, 3)
		t.check("a score of zero is ignored", not BestScores.addToday(today, now, "Snake", 5, "Ed", 0, 3))
		BestScores.addToday(today, now, "SnackDrop", 1, "Ann", 400, 3)
		t.equal("each game has its own list", #today.games.SnackDrop, 1)
		t.equal(
			"a tie goes to the lower user id",
			(function()
				local tied = BestScores.newToday(now)
				BestScores.addToday(tied, now, "Snake", 9, "Nine", 7, 3)
				BestScores.addToday(tied, now, "Snake", 4, "Four", 7, 3)
				return tied.games.Snake[1].name
			end)(),
			"Four"
		)
	end

	do
		local today = BestScores.newToday(now)
		BestScores.addToday(today, now, "Snake", 1, "Ann", 20, 10)
		t.equal(
			"the board is empty after the UTC day changes",
			(function()
				BestScores.addToday(today, now + DAY, "Snake", 2, "Bob", 5, 10)
				return #today.games.Snake
			end)(),
			1
		)
		t.equal("only the new day's player remains", today.games.Snake[1].name, "Bob")
		t.equal("the board remembers the new day", today.day, BestScores.dayOf(now + DAY))
		t.equal("the same UTC day keeps the board", BestScores.dayOf(10 * DAY), BestScores.dayOf(10 * DAY + DAY - 1))
	end

	do
		local rows = BestScores.top({ { userId = 1, name = "A", score = 9 }, { userId = 2, name = "B", score = 5 } }, 1)
		t.equal("top keeps n rows", #rows, 1)
		t.equal("a row has a name", rows[1].name, "A")
		t.equal("a row has a score", rows[1].score, 9)
		t.equal("top of nothing is empty", #BestScores.top(nil, 10), 0)
	end

	do
		local throttle = BestScores.newThrottle(6)
		t.check("the first write is ready", BestScores.ready(throttle, "Snake", now))
		BestScores.mark(throttle, "Snake", now)
		t.check("a write inside the gap waits", not BestScores.ready(throttle, "Snake", now + 5))
		t.check("a write after the gap is ready", BestScores.ready(throttle, "Snake", now + 6))
		t.check("another game is not held up", BestScores.ready(throttle, "SnackDrop", now + 1))
	end

	t.equal("small numbers", BestScores.format(12), "12")
	t.equal("a thousand", BestScores.format(1000), "1,000")
	t.equal("four digits", BestScores.format(1240), "1,240")
	t.equal("a million", BestScores.format(1234567), "1,234,567")
	t.equal("exact groups of three", BestScores.format(100000), "100,000")
	t.equal("a new best with a previous one", BestScores.bestLine({ score = 1240, previous = 1050 }), "New best! 1,240 (was 1,050)")
	t.equal("a first best has no 'was'", BestScores.bestLine({ score = 12 }), "New best! 12")
	t.equal("no best, no line", BestScores.bestLine(nil), nil)
	-- The Today board empties at the UTC day change even with no new score.
	do
		local board = BestScores.newToday(now)
		BestScores.addToday(board, now, "Snake", 1, "Ann", 20, 10)
		t.check("the same day does not roll over", not BestScores.rollover(board, now + 60))
		t.equal("and keeps the entries", #board.games.Snake, 1)
		t.check("the next UTC day rolls over", BestScores.rollover(board, now + DAY))
		t.equal("and the board is empty", board.games.Snake, nil)
		t.check("rolling over twice does nothing more", not BestScores.rollover(board, now + DAY + 5))
	end

	-- A corrupt saved `bests` is cleaned.
	do
		local clean = BestScores.sanitize({ Snake = 30, SnackDrop = "x", [1] = 5, Bad = -2, Nan = 0 / 0, Inf = math.huge })
		t.equal("a good entry survives", clean.Snake, 30)
		t.equal("a string value is dropped", clean.SnackDrop, nil)
		t.equal("an array slot is dropped", clean[1], nil)
		t.equal("a negative value is dropped", clean.Bad, nil)
		t.equal("NaN is dropped", clean.Nan, nil)
		t.equal("infinity is dropped", clean.Inf, nil)
		t.equal("an array becomes empty", next(BestScores.sanitize({ 1, 2, 3 })), nil)
		t.equal("a non-table becomes empty", next(BestScores.sanitize("x")), nil)
	end
end
