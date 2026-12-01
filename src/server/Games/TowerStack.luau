--!nonstrict
-- Tower Stack Together (co-op, R-0073): two players take turns to drop a swinging block on one tower. The server owns the round: it makes
-- the swing from the match seed (Shared.Sim.TowerStack), and judges every drop { tick } itself. The tick is the round time in 1/30 s that
-- the player's block was dropped at; the server accepts it when it is not in the future and not long past (Config.TowerStack
-- SlackTicks and PastTicks, for lag), and the sim accepts it only on that player's turn. A floor count or a position sent by a client is
-- never read. One player alone plays practice: every turn is theirs. The round ends when the tower topples, at MaxFloors, when a turn
-- waits IdleSeconds with no drop, or at MaxRoundSeconds; if a player leaves, it ends there and the player who stayed is paid for the
-- floors built (StationService.payout).

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.TowerStack)

local C = Config.TowerStack

local TowerStack = {}
TowerStack.__index = TowerStack

function TowerStack.new(ctx: any)
	local self = setmetatable({}, TowerStack)
	self.ctx = ctx
	self.alive = true
	self.solo = #ctx.players == 1
	self.seed = ctx.seed or 1 -- the server's own number for this match; the client builds the same swing from it
	self.sim = Sim.new(self.seed, self.solo)
	self.startAt = 0
	self.idleToken = 0
	return self
end

function TowerStack:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

function TowerStack:result(extra: any?): any
	local r = { floors = self.sim.floors, perfects = self.sim.perfects, toppled = self.sim.toppled }
	if extra then
		r.leaver = extra.leaver
	end
	return r
end

-- A turn that waits IdleSeconds with no drop ends the round with the floors built: nobody is blamed, and a round never hangs.
function TowerStack:watch()
	self.idleToken += 1
	local token = self.idleToken
	task.delay(C.IdleSeconds, function()
		if self.alive and token == self.idleToken then
			self:finish(self:result())
		end
	end)
end

function TowerStack:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { startAt = self.startAt, solo = self.solo })
	task.delay(C.IntroSeconds + C.MaxRoundSeconds, function()
		self:finish(self:result())
	end)
	self:watch()
end

-- Returns true for a drop that changed the round (StationService counts these as the player's valid inputs: the co-op idle gate).
function TowerStack:input(index: number, payload: any): boolean
	if not self.alive or self.over then
		return false
	end
	if payload.forfeit == true then
		self:leave(index)
		return false
	end
	local tick = payload.tick
	if type(tick) ~= "number" or tick ~= tick or tick % 1 ~= 0 then
		return false
	end
	local now = math.floor(self:roundTime() * C.TickRate)
	if (index ~= 1 and index ~= 2) or tick < 0 or tick > now + C.SlackTicks or tick < now - C.PastTicks or self.sim.drops[index] >= C.MaxDrops then
		return false
	end
	local e = Sim.drop(self.sim, index, tick)
	if e.kind == "none" then
		return false -- not this player's turn, or the block had not entered: not a move, and nothing to tell the other screen
	end
	self.ctx.send(nil, { ev = e })
	if self.sim.done then
		-- a topple shows for ToppleSeconds before the card; no more drops count meanwhile
		self.idleToken += 1
		self.over = true
		task.delay(if self.sim.toppled then C.ToppleSeconds else 0, function()
			self:finish(self:result())
		end)
	else
		self:watch()
	end
	return true
end

function TowerStack:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	self.ctx.finish(result)
end

-- A player leaving ends the round; the one who stayed is paid for the floors built.
function TowerStack:leave(index: number)
	self:finish(self:result({ leaver = index }))
end

function TowerStack:destroy()
	self.alive = false
end

return TowerStack
