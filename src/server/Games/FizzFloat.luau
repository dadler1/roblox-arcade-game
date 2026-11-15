--!nonstrict
-- Fizz Float (single player, R-0027). The client plays the run on its own screen with Shared.Sim.FizzFloat and reports every change
-- to the held buttons as { tick, bits }. At the end the server replays those inputs from the match seed (which it issued) and pays
-- for the score it computes itself. A score, a position or a charge sent by a client is never read: only ticks and button bits.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.FizzFloat)

local C = Config.FizzFloat
local AHEAD_TICKS = C.TickRate -- inputs may arrive this far ahead of the server clock
local GRACE_TICKS = C.TickRate // 2 -- extra ticks replayed for inputs still in flight
local MAX_BITS = 7 -- shake/hold, left, right

local FizzFloat = {}
FizzFloat.__index = FizzFloat

function FizzFloat.new(ctx: any)
	local self = setmetatable({}, FizzFloat)
	self.ctx = ctx
	self.seed = ctx.seed or 1 -- the server's own number for this match; the client builds the same board from it
	self.alive = true
	self.startAt = 0
	self.inputs = {} :: { { number } }
	return self
end

function FizzFloat:elapsedTicks(): number
	return math.floor((workspace:GetServerTimeNow() - self.startAt) * C.TickRate)
end

function FizzFloat:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { startAt = self.startAt })
	task.delay(C.IntroSeconds + Sim.MaxTicks / C.TickRate + 1.5, function()
		self:finish()
	end)
end

-- Accepts { tick, bits } changes in order. Out-of-order, future, fractional or malformed ones are dropped, and so is everything
-- past MaxEvents.
function FizzFloat:addInputs(list: any)
	if type(list) ~= "table" then
		return
	end
	local now = self:elapsedTicks()
	local examined = 0
	for _, e in list do
		examined += 1
		if #self.inputs >= C.MaxEvents or examined > C.MaxEvents then
			return -- a list is read no further than the most a run can use, junk or not
		end
		if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" then
			local tick, bits = e[1], e[2]
			local last = self.inputs[#self.inputs]
			if
				tick % 1 == 0
				and bits % 1 == 0
				and bits >= 0
				and bits <= MAX_BITS
				and tick >= 1
				and tick <= now + AHEAD_TICKS
				and (not last or tick > last[1])
			then
				table.insert(self.inputs, { tick, bits })
			end
		end
	end
end

function FizzFloat:input(_index: number, payload: any)
	if not self.alive or type(payload) ~= "table" then
		return
	end
	if payload.inputs then
		self:addInputs(payload.inputs)
	end
	if payload.forfeit == true or payload.done == true then
		self:finish()
	end
end

function FizzFloat:finish()
	if not self.alive then
		return
	end
	self.alive = false
	local played = Sim.replay(self.inputs, math.max(0, self:elapsedTicks() + GRACE_TICKS), self.seed)
	local result = Sim.result(played)
	result.idle = #self.inputs == 0 -- nothing accepted: the round pays 0 and is not a finished match
	self.ctx.finish(result)
end

function FizzFloat:leave(_index: number)
	self:finish()
end

function FizzFloat:destroy()
	self.alive = false
end

return FizzFloat
