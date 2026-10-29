-- Board game rules: Checkers, Mancala, Four in a Row.

return function(t)
	local Checkers = t.load("src/shared/Rules/Checkers.luau")
	local Mancala = t.load("src/shared/Rules/Mancala.luau")
	local Four = t.load("src/shared/Rules/FourInRow.luau")

	-- Four in a Row
	do
		local s = Four.new()
		for _, c in { 1, 2, 1, 2, 1, 2 } do
			Four.apply(s, c)
		end
		local ok, out = Four.apply(s, 1)
		t.check("vertical four wins", ok and out and out.winner == 1 and #s.line >= 4)

		s = Four.new()
		local result
		for _, c in { 1, 2, 2, 3, 3, 4, 3, 4, 4, 7, 4 } do
			local _, o = Four.apply(s, c)
			result = o
		end
		t.check("diagonal four wins", result and result.winner == 1)

		s = Four.new()
		for _ = 1, 6 do
			Four.apply(s, 1)
		end
		t.equal("full column rejected", (Four.apply(s, 1)), false)
	end

	-- Mancala
	do
		local m = Mancala.new()
		Mancala.apply(m, 3)
		t.check("ending in your store gives another turn", m.turn == 1 and m.pits[7] == 1)

		m = Mancala.new()
		m.pits = { 1, 0, 0, 0, 1, 0, 0, 4, 4, 4, 4, 4, 4, 0 }
		m.turn = 1
		Mancala.apply(m, 5)
		t.check("capture takes the opposite pit", m.pits[7] == 5 and m.pits[8] == 0 and m.pits[6] == 0)

		m = Mancala.new()
		m.pits = { 0, 0, 0, 0, 0, 1, 10, 1, 0, 0, 0, 0, 0, 5 }
		m.turn = 1
		local _, outcome = Mancala.apply(m, 6)
		t.check("empty side ends the game and sweeps", outcome ~= nil and m.pits[7] == 11 and m.pits[14] == 6 and outcome.winner == 1)

		m = Mancala.new()
		t.equal("can't play the opponent's pit", (Mancala.apply(m, 9)), false)
	end

	-- Checkers
	do
		local idx = Checkers.idx
		local c = Checkers.new(40)
		t.equal("7 opening moves", #Checkers.legal(c), 7)

		c = Checkers.new(40)
		c.board = table.create(64, 0)
		c.board[idx(5, 4)] = 1
		c.board[idx(4, 5)] = 2
		c.board[idx(1, 2)] = 2
		local legal = Checkers.legal(c)
		t.check("captures are mandatory", #legal == 1 and legal[1].cap == idx(4, 5))

		c.board[idx(2, 5)] = 2
		c.board[idx(1, 2)] = 0
		c.board[idx(1, 8)] = 2
		local ok1 = Checkers.apply(c, idx(5, 4), idx(3, 6))
		t.check("a piece that can jump again must", ok1 and c.lock == idx(3, 6) and c.turn == 1)
		local ok2 = Checkers.apply(c, idx(3, 6), idx(1, 4))
		t.check("crowning ends the turn", ok2 and c.board[idx(1, 4)] == 3 and c.turn == 2 and c.lock == nil)

		c = Checkers.new(40)
		c.board = table.create(64, 0)
		c.board[idx(3, 4)] = 1
		c.board[idx(2, 5)] = 2
		local _, win = Checkers.apply(c, idx(3, 4), idx(1, 6))
		t.check("taking the last piece wins", win and win.winner == 1)

		c = Checkers.new(2)
		c.board = table.create(64, 0)
		c.board[idx(8, 1)] = 3
		c.board[idx(1, 8)] = 4
		Checkers.apply(c, idx(8, 1), idx(7, 2))
		local _, draw = Checkers.apply(c, idx(1, 8), idx(2, 7))
		t.check("quiet moves end in a draw", draw and draw.draw == true)
	end
end
