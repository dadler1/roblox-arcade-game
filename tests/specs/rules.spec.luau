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

		-- Emptying your own side doesn't end the game while the opponent can still move
		m = Mancala.new()
		m.pits = { 0, 0, 0, 0, 0, 2, 10, 0, 0, 0, 0, 0, 3, 5 }
		m.turn = 1
		local _, early = Mancala.apply(m, 6)
		t.check("game goes on when the next player can move", early == nil and m.turn == 2 and not m.ended)
		t.check("sowing past your store reaches their pits", m.pits[7] == 11 and m.pits[8] == 1)
		-- Player 2's sow doesn't reach player 1's row, so player 1 must move with
		-- nothing to play: the game ends and player 2 keeps their own stones.
		local _, done = Mancala.apply(m, 8)
		t.check("game ends when the player to move has no stones", done ~= nil and m.ended == true and done.winner == 1)
		t.check("the other player sweeps their own row", m.pits[7] == 11 and m.pits[14] == 9)

		-- Landing in an empty pit across from an empty pit captures nothing
		m = Mancala.new()
		m.pits = { 1, 0, 0, 0, 0, 0, 0, 4, 4, 4, 4, 0, 4, 0 }
		m.turn = 1
		Mancala.apply(m, 1)
		t.check("no capture when the opposite pit is empty", m.pits[2] == 1 and m.pits[7] == 0 and m.captured == nil and m.turn == 2)

		m = Mancala.new()
		m.pits = { 1, 0, 0, 0, 1, 0, 0, 4, 4, 4, 4, 4, 4, 0 }
		m.turn = 1
		Mancala.apply(m, 5)
		t.equal("a capture is recorded for the client", m.captured, 6)

		-- Sowing skips the opponent's store
		m = Mancala.new()
		m.pits = { 0, 0, 0, 0, 0, 10, 0, 1, 1, 1, 1, 1, 1, 0 }
		m.turn = 1
		Mancala.apply(m, 6)
		t.check("the opponent's store is skipped", m.pits[14] == 0 and m.pits[1] == 1 and m.pits[2] == 1)

		-- Equal stores is a draw
		m = Mancala.new()
		m.pits = { 0, 0, 0, 0, 0, 1, 23, 0, 0, 0, 0, 0, 0, 24 }
		m.turn = 1
		local _, tie = Mancala.apply(m, 6)
		t.check("equal stores draw", tie ~= nil and tie.draw == true)

		-- The server holds the result back while the final move animates;
		-- leaving in that window can't turn a loss into a forfeit win.
		local MancalaGame = t.load("src/server/Games/Mancala.luau")
		local finished
		local g = MancalaGame.new({
			send = function() end,
			finish = function(r)
				finished = r
			end,
		})
		g:start()
		g.state.pits = { 0, 0, 0, 0, 0, 1, 10, 0, 0, 0, 0, 0, 0, 30 }
		g:input(1, { pit = 6 })
		t.equal("final move doesn't end the match at once", finished, nil)
		g:input(2, { forfeit = true })
		t.equal("no input after the final move", finished, nil)
		g:leave(2)
		t.check("leaving during the delay keeps the real result", finished and finished.winner == 2 and not finished.forfeit)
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
		local hasCap, hasStep = false, false
		for _, m in legal do
			hasCap = hasCap or m.cap == idx(4, 5)
			hasStep = hasStep or (m.cap == nil and m.to == idx(4, 3))
		end
		t.check("captures are optional: jump and step both legal", hasCap and hasStep)
		local before = table.clone(c.board)
		t.check("a normal move is allowed with a capture available", (Checkers.apply(c, idx(5, 4), idx(4, 3))) and c.turn == 2)
		c.board = before
		c.turn = 1
		c.lock = nil

		c.board[idx(2, 5)] = 2
		c.board[idx(1, 2)] = 0
		c.board[idx(1, 8)] = 2
		local ok1 = Checkers.apply(c, idx(5, 4), idx(3, 6))
		t.check("a piece that can jump again may continue", ok1 and c.lock == idx(3, 6) and c.turn == 1)
		t.check("mid-chain, only that piece's jumps are legal", #Checkers.legal(c) == 1 and Checkers.legal(c)[1].from == idx(3, 6))
		local snapshot = { board = table.clone(c.board), lock = c.lock, turn = c.turn }
		local ok2 = Checkers.apply(c, idx(3, 6), idx(1, 4))
		t.check("crowning ends the turn", ok2 and c.board[idx(1, 4)] == 3 and c.turn == 2 and c.lock == nil)

		c.board, c.lock, c.turn = snapshot.board, snapshot.lock, snapshot.turn
		local okEnd = Checkers.endTurn(c)
		t.check("End turn stops a chain early", okEnd and c.turn == 2 and c.lock == nil and c.board[idx(2, 5)] == 2)
		t.equal("End turn is rejected outside a chain", (Checkers.endTurn(c)), false)

		-- Timing out mid-chain ends the turn instead of jumping at random
		local Game = t.load("src/server/Games/Checkers.luau")
		local g = Game.new({ send = function() end, finish = function() end })
		g.state.board, g.state.lock, g.state.turn = table.clone(snapshot.board), snapshot.lock, snapshot.turn
		g.spec.randomMove(g.state)
		t.check("a mid-chain timeout just ends the turn", g.state.turn == 2 and g.state.board[idx(2, 5)] == 2)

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
