--!nonstrict
-- 7 columns x 6 rows. cells[(row - 1) * 7 + col], row 1 at the bottom.
-- 0 empty, 1 player 1 (red), 2 player 2 (blue).

local FourInRow = {}

FourInRow.Columns = 7
FourInRow.Rows = 6

export type State = { cells: { number }, turn: number, last: number?, line: { number }? }
export type Outcome = { winner: number?, draw: boolean? }

local COLS, ROWS = 7, 6

local function at(state: State, r: number, c: number): number
	if r < 1 or r > ROWS or c < 1 or c > COLS then
		return -1
	end
	return state.cells[(r - 1) * COLS + c]
end

function FourInRow.new(): State
	return { cells = table.create(COLS * ROWS, 0), turn = 1, last = nil, line = nil }
end

function FourInRow.legal(state: State): { number }
	local out = {}
	for c = 1, COLS do
		if at(state, ROWS, c) == 0 then
			table.insert(out, c)
		end
	end
	return out
end

function FourInRow.apply(state: State, col: any): (boolean, Outcome?)
	if type(col) ~= "number" or col % 1 ~= 0 or col < 1 or col > COLS then
		return false, nil
	end
	local row = nil
	for r = 1, ROWS do
		if at(state, r, col) == 0 then
			row = r
			break
		end
	end
	if not row then
		return false, nil
	end
	local me = state.turn
	local i = (row - 1) * COLS + col
	state.cells[i] = me
	state.last = i

	for _, d in { { 0, 1 }, { 1, 0 }, { 1, 1 }, { 1, -1 } } do
		local line = { i }
		for _, sign in { 1, -1 } do
			local r, c = row + d[1] * sign, col + d[2] * sign
			while at(state, r, c) == me do
				table.insert(line, (r - 1) * COLS + c)
				r += d[1] * sign
				c += d[2] * sign
			end
		end
		if #line >= 4 then
			state.line = line
			return true, { winner = me }
		end
	end

	if #FourInRow.legal(state) == 0 then
		return true, { draw = true }
	end
	state.turn = 3 - me
	return true, nil
end

function FourInRow.randomMove(state: State): number
	local moves = FourInRow.legal(state)
	return moves[math.random(1, #moves)]
end

return FourInRow
