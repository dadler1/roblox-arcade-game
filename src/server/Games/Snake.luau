--!nonstrict
-- Single-player Snake. The player's device runs the game so turns respond
-- instantly; the server hands out the random seed, records every turn the
-- client reports, and replays the game with Shared.Sim.Snake to decide the
-- real score. A client can't report more steps than real time allows.

local Shared = game.ReplicatedStorage.Shared
local Sim = require(Shared.Sim.Snake)

local COUNTDOWN = 1.5
local TIME_TOLERANCE = 1.5 -- seconds of slack for network delay
local IDLE_TIMEOUT = 12 -- seconds without any message ends the game

local Snake = {}
Snake.__index = Snake

function Snake.new(ctx: any)
	local self = setmetatable({}, Snake)
	self.ctx = ctx
	self.alive = true
	self.seed = math.random(1, 2 ^ 30)
	self.sim = Sim.new(self.seed)
	self.turns = {} :: { [number]: string }
	self.simTime = 0 -- game time the replay has used so far
	self.startedAt = 0
	self.lastMessage = os.clock()
	return self
end

-- Replays up to `target` steps, but never further than real time allows.
function Snake:advanceTo(target: number)
	local elapsed = os.clock() - self.startedAt + TIME_TOLERANCE
	while self.sim.step < target and not self.sim.dead do
		if self.simTime + self.sim.interval > elapsed then
			break
		end
		self.simTime += self.sim.interval
		Sim.step(self.sim, self.turns[self.sim.step + 1])
	end
end

function Snake:start()
	self.startedAt = os.clock() + COUNTDOWN
	self.ctx.send(nil, { seed = self.seed, countdown = COUNTDOWN })
	task.spawn(function()
		while self.alive do
			task.wait(1)
			if self.alive and os.clock() - self.lastMessage > IDLE_TIMEOUT then
				self:finish()
			end
		end
	end)
end

function Snake:input(_index: number, payload: any)
	if not self.alive then
		return
	end
	self.lastMessage = os.clock()
	if payload.forfeit == true then
		self:finish()
		return
	end
	local turn = payload.turn
	if type(turn) == "table" and type(turn.step) == "number" and type(turn.dir) == "string" and Sim.DIRS[turn.dir] then
		-- Only steps the replay hasn't reached yet can still be changed.
		if turn.step > self.sim.step and turn.step < self.sim.step + 10000 then
			self.turns[turn.step] = turn.dir
		end
	end
	if type(payload.progress) == "number" then
		self:advanceTo(payload.progress)
		if self.sim.dead then
			self:finish()
		end
	end
	if type(payload.done) == "number" then
		self:advanceTo(payload.done)
		self:finish()
	end
end

function Snake:finish()
	if not self.alive then
		return
	end
	self.alive = false
	-- Pays for the fruit the server's replay counted, whatever the client says.
	self.ctx.finish({ fruit = self.sim.fruit })
end

function Snake:leave(_index: number)
	self:finish()
end

function Snake:destroy()
	self.alive = false
end

return Snake
