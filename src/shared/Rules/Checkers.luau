--!nonstrict
-- Checkers on an 8x8 board, American rules except that capturing is
-- optional (a house rule): you may jump or make a normal move, and after a
-- jump you may keep jumping with the same piece or end your turn. Squares are indexed 1..64 as
-- (row - 1) * 8 + col, row 1 at the top. Player 1 starts on rows 6-8 and
-- moves up; player 2 starts on rows 1-3 and moves down.
-- Cell values: 0 empty, 1 / 2 men, 3 / 4 kings (3 = player 1's king).

local Checkers = {}

export type Move = { from: number, to: number, cap: number? }
export type State = {
	board: { number },
	turn: number,
	lock: number?, -- piece mid-chain: it may only keep jumping, or the turn ends
	quiet: number, -- completed turns with no capture or crowning
	turnHadEvent: boolean,
	drawMoves: number,
	last: Move?,
}
export type Outcome = { winner: number?, draw: boolean? }

local function idx(r: number, c: number): number
	return (r - 1) * 8 + c
end

local function rc(i: number): (number, number)
	return (i - 1) // 8 + 1, (i - 1) % 8 + 1
end

local function owner(v: number): number
	if v == 1 or v == 3 then
		return 1
	elseif v == 2 or v == 4 then
		return 2
	end
	return 0
end

function Checkers.new(drawMoves: number): State
	local board = table.create(64, 0)
	for r = 1, 8 do
		for c = 1, 8 do
			if (r + c) % 2 == 1 then
				if r <= 3 then
					board[idx(r, c)] = 2
				elseif r >= 6 then
					board[idx(r, c)] = 1
				end
			end
		end
	end
	return { board = board, turn = 1, lock = nil, quiet = 0, turnHadEvent = false, drawMoves = drawMoves, last = nil }
end

local function directions(v: number): { { number } }
	if v >= 3 then
		return { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }
	elseif v == 1 then
		return { { -1, -1 }, { -1, 1 } }
	else
		return { { 1, -1 }, { 1, 1 } }
	end
end

local function inBounds(r: number, c: number): boolean
	return r >= 1 and r <= 8 and c >= 1 and c <= 8
end

local function pieceMoves(state: State, from: number, out: { Move }, capturesOnly: boolean)
	local v = state.board[from]
	local me = owner(v)
	local r, c = rc(from)
	for _, d in directions(v) do
		local r1, c1 = r + d[1], c + d[2]
		if inBounds(r1, c1) then
			local mid = state.board[idx(r1, c1)]
			if mid == 0 then
				if not capturesOnly then
					table.insert(out, { from = from, to = idx(r1, c1) })
				end
			elseif owner(mid) ~= me then
				local r2, c2 = r1 + d[1], c1 + d[2]
				if inBounds(r2, c2) and state.board[idx(r2, c2)] == 0 then
					table.insert(out, { from = from, to = idx(r2, c2), cap = idx(r1, c1) })
				end
			end
		end
	end
end

-- Legal moves for the player whose turn it is. Mid-chain, only further
-- jumps by the chaining piece; otherwise any jump or normal move.
function Checkers.legal(state: State): { Move }
	local out = {}
	if state.lock then
		pieceMoves(state, state.lock, out, true)
		return out
	end
	for i = 1, 64 do
		if owner(state.board[i]) == state.turn then
			pieceMoves(state, i, out, false)
		end
	end
	return out
end

-- Passes the turn and checks whether the game is over.
local function finishTurn(state: State): Outcome?
	state.lock = nil
	if state.turnHadEvent then
		state.quiet = 0
	else
		state.quiet += 1
	end
	state.turnHadEvent = false
	local mover = state.turn
	state.turn = 3 - mover

	if #Checkers.legal(state) == 0 then
		return { winner = mover }
	end
	if state.quiet >= state.drawMoves then
		return { draw = true }
	end
	return nil
end

-- Applies a move given as { from, to }. Returns ok and, if the game ended,
-- the outcome.
function Checkers.apply(state: State, from: any, to: any): (boolean, Outcome?)
	if type(from) ~= "number" or type(to) ~= "number" then
		return false, nil
	end
	local chosen: Move? = nil
	for _, m in Checkers.legal(state) do
		if m.from == from and m.to == to then
			chosen = m
			break
		end
	end
	if not chosen then
		return false, nil
	end
	local move = chosen :: Move
	local v = state.board[move.from]
	state.board[move.from] = 0
	if move.cap then
		state.board[move.cap] = 0
		state.turnHadEvent = true
	end
	local toRow = rc(move.to)
	local crowned = false
	if v == 1 and toRow == 1 then
		v = 3
		crowned = true
	elseif v == 2 and toRow == 8 then
		v = 4
		crowned = true
	end
	if crowned then
		state.turnHadEvent = true
	end
	state.board[move.to] = v
	state.last = move

	-- A capturing piece may keep jumping unless it was just crowned.
	if move.cap and not crowned then
		local more = {}
		pieceMoves(state, move.to, more, true)
		if #more > 0 then
			state.lock = move.to
			return true, nil
		end
	end
	return true, finishTurn(state)
end

-- Stops a jump chain early. Only allowed mid-chain.
function Checkers.endTurn(state: State): (boolean, Outcome?)
	if not state.lock then
		return false, nil
	end
	return true, finishTurn(state)
end

function Checkers.randomMove(state: State): (number, number)
	local moves = Checkers.legal(state)
	local m = moves[math.random(1, #moves)]
	return m.from, m.to
end

Checkers.rc = rc
Checkers.idx = idx
Checkers.owner = owner

return Checkers
