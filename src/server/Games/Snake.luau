--!strict
-- Single-player Snake, simulated on the server. The client only sends
-- direction changes. Cells are packed as (y - 1) * N + x, y = 1 at the top.

local Config = require(game.ReplicatedStorage.Shared.Config)

local N = Config.Snake.GridSize
local DIRS = { U = { 0, -1 }, D = { 0, 1 }, L = { -1, 0 }, R = { 1, 0 } }
local OPPOSITE = { U = "D", D = "U", L = "R", R = "L" }

local Snake = {}
Snake.__index = Snake

function Snake.new(ctx: any)
	local self = setmetatable({}, Snake)
	self.ctx = ctx
	self.alive = true
	local mid = N // 2
	self.body = { (mid - 1) * N + mid, (mid - 1) * N + mid - 1, (mid - 1) * N + mid - 2 }
	self.dir = "R"
	self.queue = {}
	self.fruit = 0
	self.interval = Config.Snake.StartInterval
	self.fruitCell = 0
	self:placeFruit()
	return self
end

function Snake:placeFruit()
	local occupied = {}
	for _, cell in self.body do
		occupied[cell] = true
	end
	local free = {}
	for i = 1, N * N do
		if not occupied[i] then
			table.insert(free, i)
		end
	end
	self.fruitCell = if #free > 0 then free[math.random(1, #free)] else 0
end

function Snake:send()
	self.ctx.send(nil, {
		body = self.body,
		fruitCell = self.fruitCell,
		fruit = self.fruit,
		interval = self.interval,
		grid = N,
	})
end

function Snake:step(): boolean
	local nextDir = table.remove(self.queue, 1)
	if nextDir then
		self.dir = nextDir
	end
	local head = self.body[1]
	local x, y = (head - 1) % N + 1, (head - 1) // N + 1
	local d = DIRS[self.dir]
	x += d[1]
	y += d[2]
	if x < 1 or x > N or y < 1 or y > N then
		return false
	end
	local newHead = (y - 1) * N + x
	local growing = newHead == self.fruitCell
	-- The tail moves out of the way this step unless the snake is growing.
	local last = if growing then #self.body else #self.body - 1
	for i = 1, last do
		if self.body[i] == newHead then
			return false
		end
	end
	table.insert(self.body, 1, newHead)
	if growing then
		self.fruit += 1
		if self.fruit % Config.Snake.SpeedUpEvery == 0 then
			self.interval = math.max(Config.Snake.MinInterval, self.interval * Config.Snake.SpeedUpFactor)
		end
		self:placeFruit()
	else
		table.remove(self.body)
	end
	return true
end

function Snake:start()
	self:send()
	task.spawn(function()
		task.wait(1.5)
		while self.alive do
			if not self:step() then
				self:send()
				self:finish()
				return
			end
			self:send()
			task.wait(self.interval)
		end
	end)
end

function Snake:input(_index: number, payload: any)
	if not self.alive then
		return
	end
	if payload.forfeit == true then
		self:finish()
		return
	end
	local dir = payload.dir
	if type(dir) ~= "string" or not DIRS[dir] then
		return
	end
	local lastDir = self.queue[#self.queue] or self.dir
	if dir ~= lastDir and dir ~= OPPOSITE[lastDir] and #self.queue < 2 then
		table.insert(self.queue, dir)
	end
end

function Snake:finish()
	if not self.alive then
		return
	end
	self.alive = false
	self.ctx.finish({ fruit = self.fruit })
end

function Snake:leave(_index: number)
	self:finish()
end

function Snake:destroy()
	self.alive = false
end

return Snake
