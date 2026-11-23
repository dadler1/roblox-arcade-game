--!nonstrict
-- Fizz Float (single player, R-0027). The client plays the run on its own screen with Shared.Sim.FizzFloat and reports every change
-- to the held buttons as { tick, bits }. At the end the server replays those inputs from the match seed (which it issued) and pays
-- for the score it computes itself. A score, a position or a charge sent by a client is never read: only ticks and button bits.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.FizzFloat)
local SoloReplay = require(script.Parent.Parent.SoloReplay)

local C = Config.FizzFloat
local AHEAD_TICKS = C.TickRate -- inputs may arrive this far ahead of the server clock
local GRACE_TICKS = C.TickRate // 2 -- extra ticks replayed for inputs still in flight
local MAX_BITS = 7 -- shake/hold, left, right

local FizzFloat = SoloReplay.extend()

function FizzFloat.new(ctx: any)
	local self = SoloReplay.init(setmetatable({}, FizzFloat), ctx)
	self.seed = ctx.seed or 1 -- the server's own number for this match; the client builds the same board from it
	self.inputs = {} :: { { number } }
	return self
end

function FizzFloat:elapsedTicks(): number
	return math.floor((workspace:GetServerTimeNow() - self.startAt) * C.TickRate)
end

FizzFloat.intro = C.IntroSeconds

function FizzFloat:plan()
	return { startAt = self.startAt }, C.IntroSeconds + Sim.MaxTicks / C.TickRate + 1.5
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

function FizzFloat:accept(payload: any)
	if payload.inputs then
		self:addInputs(payload.inputs)
	end
end

function FizzFloat:result()
	local played = Sim.replay(self.inputs, math.max(0, self:elapsedTicks() + GRACE_TICKS), self.seed)
	local result = Sim.result(played)
	result.idle = #self.inputs == 0 -- nothing accepted: the round pays 0 and is not a finished match
	return result
end

return FizzFloat
