--!nonstrict
-- Bottle Splash Team (co-op, R-0073): two players tap the bottles of their own colour on two belts, and gold bottles together. The
-- server owns the round: it makes the bottles from the match seed (Shared.Sim.BottleSplash), judges every tap { id, t } itself and tells
-- both screens what happened. A score or a wave sent by a client is never read: only a bottle id and a round time. The gold window is
-- judged a little wider than the screen shows (Config.BottleSplash.LagSlack), for lag. One player alone plays practice: the pal half of a
-- gold bottle starts lit and no bottle is the pal's colour. A round ends after Waves waves or RoundSeconds; if a player leaves, it ends
-- there and the player who stayed is paid for the waves done (StationService.payout).

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BottleSplash)

local C = Config.BottleSplash

local BottleSplash = {}
BottleSplash.__index = BottleSplash

function BottleSplash.new(ctx: any)
	local self = setmetatable({}, BottleSplash)
	self.ctx = ctx
	self.alive = true
	self.solo = #ctx.players == 1
	self.seed = ctx.seed or 1 -- the server's own number for this match; the client builds the same bottles from it
	self.sim = Sim.new(self.seed, self.solo, C.LagSlack)
	self.startAt = 0
	self.lastT = { -math.huge, -math.huge } -- the round time of each player's last accepted tap
	self.accepted = { 0, 0 }
	return self
end

function BottleSplash:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

function BottleSplash:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { startAt = self.startAt, solo = self.solo })
	task.delay(C.IntroSeconds + C.RoundSeconds + C.GraceSeconds, function()
		self:finish({ waves = self.sim.waves, splashes = self.sim.splashes, doubles = self.sim.doubles })
	end)
end

-- Returns true for a tap that changed the round (StationService counts these as the player's valid inputs: the co-op idle gate).
function BottleSplash:input(index: number, payload: any): boolean
	if not self.alive then
		return false
	end
	if payload.forfeit == true then
		self:leave(index)
		return false
	end
	local id, t = payload.id, payload.t
	if type(id) ~= "number" or type(t) ~= "number" or t ~= t or id % 1 ~= 0 then
		return false
	end
	local now = self:roundTime()
	if
		(index ~= 1 and index ~= 2)
		or t < 0
		or t > C.RoundSeconds
		or t > now + C.TimeSlack
		or t < now - C.PastSlack
		or t < self.lastT[index] + C.MinTapGap
		or self.accepted[index] >= C.MaxTaps
	then
		return false
	end
	local e = Sim.tap(self.sim, index, id, t)
	if e.kind == "none" or e.kind == "theirs" then
		return false -- the pal's colour or nothing there: not a move, and nothing to tell the other screen
	end
	self.lastT[index] = t
	self.accepted[index] += 1
	self.ctx.send(nil, { ev = e })
	if self.sim.done then
		self:finish({ waves = self.sim.waves, splashes = self.sim.splashes, doubles = self.sim.doubles })
	end
	return e.kind == "splash" or e.kind == "double" -- a lit half alone is not a move for the idle gate
end

function BottleSplash:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	self.ctx.finish(result)
end

-- A player leaving ends the round; the one who stayed is paid for the waves done.
function BottleSplash:leave(index: number)
	self:finish({ waves = self.sim.waves, splashes = self.sim.splashes, doubles = self.sim.doubles, leaver = index })
end

function BottleSplash:destroy()
	self.alive = false
end

return BottleSplash
