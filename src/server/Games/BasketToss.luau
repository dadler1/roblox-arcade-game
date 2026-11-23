--!nonstrict
-- Basket Toss (single player). The client plays the round on its own screen
-- and reports each shot as { time, angle, power }. The server replays every
-- shot with Shared.Sim.BasketToss and pays for the score it computes itself.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BasketToss)
local SoloReplay = require(script.Parent.Parent.SoloReplay)

local C = Config.BasketToss
local TIME_SLACK = 1.0 -- shots may arrive this far ahead of the server clock

local BasketToss = SoloReplay.extend()

function BasketToss.new(ctx: any)
	local self = SoloReplay.init(setmetatable({}, BasketToss), ctx)
	self.seed = math.random(1, 2 ^ 30)
	self.game = Sim.newGame(self.seed)
	return self
end

function BasketToss:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

BasketToss.intro = C.IntroSeconds

function BasketToss:plan()
	return { seed = self.seed, startAt = self.startAt }, C.IntroSeconds + C.RoundSeconds + Sim.MAX_FLIGHT + 1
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

function BasketToss:accept(payload: any)
	if payload.shot then
		self:addShot(payload.shot)
	end
end

function BasketToss:result()
	local g = self.game
	return { score = g.score, baskets = g.baskets, shots = #g.shots }
end

return BasketToss
