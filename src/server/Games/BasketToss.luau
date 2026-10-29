--!nonstrict
-- Basket Toss (single player). The client plays the round on its own screen
-- and reports each shot as { time, angle, power }. The server replays every
-- shot with Shared.Sim.BasketToss and pays for the score it computes itself.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BasketToss)

local C = Config.BasketToss
local TIME_SLACK = 1.0 -- shots may arrive this far ahead of the server clock

local BasketToss = {}
BasketToss.__index = BasketToss

function BasketToss.new(ctx: any)
	local self = setmetatable({}, BasketToss)
	self.ctx = ctx
	self.alive = true
	self.seed = math.random(1, 2 ^ 30)
	self.game = Sim.newGame(self.seed)
	self.startAt = 0
	return self
end

function BasketToss:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

function BasketToss:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { seed = self.seed, startAt = self.startAt })
	task.delay(C.IntroSeconds + C.RoundSeconds + Sim.MAX_FLIGHT + 1, function()
		self:finish()
	end)
end

-- Shots from the future are dropped; Sim.shoot rejects the rest of the
-- impossible ones (too early, after the round, bad values).
function BasketToss:addShot(shot: any)
	if type(shot) ~= "table" or type(shot[1]) ~= "number" then
		return
	end
	if shot[1] > self:roundTime() + TIME_SLACK then
		return
	end
	Sim.shoot(self.game, shot[1], shot[2], shot[3])
end

function BasketToss:input(_index: number, payload: any)
	if not self.alive then
		return
	end
	if payload.shot then
		self:addShot(payload.shot)
	end
	if payload.forfeit == true or payload.done == true then
		self:finish()
	end
end

function BasketToss:finish()
	if not self.alive then
		return
	end
	self.alive = false
	local g = self.game
	self.ctx.finish({ score = g.score, baskets = g.baskets, shots = #g.shots })
end

function BasketToss:leave(_index: number)
	self:finish()
end

function BasketToss:destroy()
	self.alive = false
end

return BasketToss
