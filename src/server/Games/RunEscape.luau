--!nonstrict
-- Run and Escape (single player). The client runs the level on its own
-- screen and reports every change to the held buttons as { tick, bits }.
-- At the end the server replays those inputs with Shared.Sim.RunEscape and
-- pays for the score it computes itself.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RunEscapeGen)
local Sim = require(Shared.Sim.RunEscape)
local SoloReplay = require(script.Parent.Parent.SoloReplay)

local C = Config.RunEscape
local AHEAD_TICKS = C.TickRate -- inputs may arrive this far ahead of the server clock
local GRACE_TICKS = C.TickRate // 2 -- extra ticks replayed for inputs still in flight

local RunEscape = SoloReplay.extend()

function RunEscape.new(ctx: any)
	local self = SoloReplay.init(setmetatable({}, RunEscape), ctx)
	self.level = Gen.generate(ctx.seed or 1) -- the client builds the same course from the same seed
	self.inputs = {} :: { { number } }
	return self
end

function RunEscape:elapsedTicks(): number
	return math.floor((workspace:GetServerTimeNow() - self.startAt) * C.TickRate)
end

RunEscape.intro = C.IntroSeconds

function RunEscape:plan()
	return { startAt = self.startAt, checksum = Gen.checksum(self.level) }, C.IntroSeconds + C.RoundSeconds + 1.5
end

-- Accepts { tick, bits } changes in order. Out-of-order, future or
-- malformed ones are dropped.
function RunEscape:addInputs(list: any)
	if type(list) ~= "table" then
		return
	end
	local now = self:elapsedTicks()
	for _, e in list do
		if #self.inputs >= C.MaxEvents then
			return
		end
		if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" then
			local tick, bits = e[1], e[2]
			local last = self.inputs[#self.inputs]
			if tick % 1 == 0 and bits % 1 == 0 and bits >= 0 and bits <= 15 and tick >= 1 and tick <= now + AHEAD_TICKS and (not last or tick > last[1]) then
				table.insert(self.inputs, { tick, bits })
			end
		end
	end
end

function RunEscape:accept(payload: any)
	if payload.inputs then
		self:addInputs(payload.inputs)
	end
end

function RunEscape:result()
	local played = Sim.replay(self.inputs, math.max(0, self:elapsedTicks() + GRACE_TICKS), self.level)
	return Sim.result(played)
end

return RunEscape
