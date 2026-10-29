--!nonstrict
-- Deterministic Snake simulation shared by client and server. The client
-- plays it live; the server replays the same seed and turns to confirm the
-- score. Cells are packed as (y - 1) * N + x, y = 1 at the top.

local Config = require(script.Parent.Parent.Config)

local Snake = {}

Snake.DIRS = { U = { 0, -1 }, D = { 0, 1 }, L = { -1, 0 }, R = { 1, 0 } }
Snake.OPPOSITE = { U = "D", D = "U", L = "R", R = "L" }

export type State = {
	n: number,
	body: { number },
	dir: string,
	fruit: number,
	fruitCell: number,
	interval: number,
	step: number,
	dead: boolean,
	rng: Random,
}

function Snake.placeFruit(state: State)
	local occupied = {}
	for _, cell in state.body do
		occupied[cell] = true
	end
	local free = {}
	for i = 1, state.n * state.n do
		if not occupied[i] then
			table.insert(free, i)
		end
	end
	state.fruitCell = if #free > 0 then free[state.rng:NextInteger(1, #free)] else 0
end

function Snake.new(seed: number): State
	local n = Config.Snake.GridSize
	local mid = n // 2
	-- Start near the left wall heading right, so a new player has a couple of
	-- seconds to find the controls before reaching the far wall.
	local startX = 4
	local state: State = {
		n = n,
		body = { (mid - 1) * n + startX, (mid - 1) * n + startX - 1, (mid - 1) * n + startX - 2 },
		dir = "R",
		fruit = 0,
		fruitCell = 0,
		interval = Config.Snake.StartInterval,
		step = 0,
		dead = false,
		rng = Random.new(seed),
	}
	Snake.placeFruit(state)
	return state
end

-- A turn is allowed if it changes direction and isn't a reverse.
function Snake.canTurn(fromDir: string, dir: string): boolean
	return Snake.DIRS[dir] ~= nil and dir ~= fromDir and dir ~= Snake.OPPOSITE[fromDir]
end

-- Advances one step, turning first if `turn` is a valid turn. Returns true
-- if fruit was eaten. On a crash, sets `dead` and leaves the body unchanged.
function Snake.step(state: State, turn: string?): boolean
	if state.dead then
		return false
	end
	if turn and Snake.canTurn(state.dir, turn) then
		state.dir = turn
	end
	state.step += 1
	local n = state.n
	local head = state.body[1]
	local x, y = (head - 1) % n + 1, (head - 1) // n + 1
	local d = Snake.DIRS[state.dir]
	x += d[1]
	y += d[2]
	if x < 1 or x > n or y < 1 or y > n then
		state.dead = true
		return false
	end
	local newHead = (y - 1) * n + x
	local growing = newHead == state.fruitCell
	-- The tail moves out of the way this step unless the snake is growing.
	local last = if growing then #state.body else #state.body - 1
	for i = 1, last do
		if state.body[i] == newHead then
			state.dead = true
			return false
		end
	end
	table.insert(state.body, 1, newHead)
	if growing then
		state.fruit += 1
		if state.fruit % Config.Snake.SpeedUpEvery == 0 then
			state.interval = math.max(Config.Snake.MinInterval, state.interval * Config.Snake.SpeedUpFactor)
		end
		Snake.placeFruit(state)
	else
		table.remove(state.body)
	end
	return growing
end

return Snake
