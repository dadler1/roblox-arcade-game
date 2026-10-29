--!nonstrict
-- Kalah with 6 pits per side and 4 stones per pit. Pits 1-6 and store 7
-- belong to player 1; pits 8-13 and store 14 belong to player 2. Sowing
-- runs 1 -> 14 and skips the opponent's store.
--
-- Ending in your own store gives you another turn. Ending in an empty pit
-- on your side captures it and the opposite pit, if that pit has stones.
-- The game ends when the player who must move has no stones to play; the
-- other player then moves the stones left on their side into their store.

local Mancala = {}

export type State = {
	pits: { number },
	turn: number,
	last: number?, -- pit played last
	captured: number?, -- pit the last move captured from (the opposite pit is also taken)
	ended: boolean?,
}
export type Outcome = { winner: number?, draw: boolean? }

local STORE = { 7, 14 }

function Mancala.new(): State
	local pits = table.create(14, 4)
	pits[7] = 0
	pits[14] = 0
	return { pits = pits, turn = 1, last = nil, captured = nil, ended = false }
end

local function side(player: number): (number, number)
	if player == 1 then
		return 1, 6
	end
	return 8, 13
end

local function sideEmpty(state: State, player: number): boolean
	local a, b = side(player)
	for i = a, b do
		if state.pits[i] > 0 then
			return false
		end
	end
	return true
end

function Mancala.legal(state: State): { number }
	local a, b = side(state.turn)
	local out = {}
	for i = a, b do
		if state.pits[i] > 0 then
			table.insert(out, i)
		end
	end
	return out
end

function Mancala.apply(state: State, pit: any): (boolean, Outcome?)
	if type(pit) ~= "number" or pit % 1 ~= 0 then
		return false, nil
	end
	local me = state.turn
	local a, b = side(me)
	if pit < a or pit > b or state.pits[pit] == 0 then
		return false, nil
	end

	local stones = state.pits[pit]
	state.pits[pit] = 0
	local pos = pit
	local theirStore = STORE[3 - me]
	while stones > 0 do
		pos = pos % 14 + 1
		if pos ~= theirStore then
			state.pits[pos] += 1
			stones -= 1
		end
	end
	state.last = pit
	state.captured = nil

	local extraTurn = pos == STORE[me]
	if not extraTurn and pos >= a and pos <= b and state.pits[pos] == 1 then
		local opposite = 14 - pos
		if state.pits[opposite] > 0 then
			state.pits[STORE[me]] += state.pits[opposite] + 1
			state.pits[opposite] = 0
			state.pits[pos] = 0
			state.captured = pos
		end
	end

	local nextTurn = if extraTurn then me else 3 - me
	if sideEmpty(state, nextTurn) then
		for player = 1, 2 do
			local s, e = side(player)
			for i = s, e do
				state.pits[STORE[player]] += state.pits[i]
				state.pits[i] = 0
			end
		end
		state.ended = true
		local p1, p2 = state.pits[7], state.pits[14]
		if p1 == p2 then
			return true, { draw = true }
		end
		return true, { winner = if p1 > p2 then 1 else 2 }
	end

	state.turn = nextTurn
	return true, nil
end

function Mancala.randomMove(state: State): number
	local moves = Mancala.legal(state)
	return moves[math.random(1, #moves)]
end

return Mancala
