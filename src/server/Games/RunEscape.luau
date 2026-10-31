--!nonstrict
-- Run and Escape (single player). The client runs the level on its own
-- screen and reports every change to the held buttons as { tick, bits }.
-- At the end the server replays those inputs with Shared.Sim.RunEscape and
-- pays for the score it computes itself.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RunEscapeGen)
local Sim = require(Shared.Sim.RunEscape)

local C = Config.RunEscape
local AHEAD_TICKS = C.TickRate -- inputs may arrive this far ahead of the server clock
local GRACE_TICKS = C.TickRate // 2 -- extra ticks replayed for inputs still in flight

local RunEscape = {}
RunEscape.__index = RunEscape

function RunEscape.new(ctx: any)
	local self = setmetatable({}, RunEscape)
	self.ctx = ctx
	self.level = Gen.generate(ctx.seed or 1) -- the client builds the same course from the same seed
	self.alive = true
	self.startAt = 0
	self.inputs = {} :: { { number } }
	return self
end

function RunEscape:elapsedTicks(): number
	return math.floor((workspace:GetServerTimeNow() - self.startAt) * C.TickRate)
end

function RunEscape:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { startAt = self.startAt, checksum = Gen.checksum(self.level) })
	task.delay(C.IntroSeconds + C.RoundSeconds + 1.5, function()
		self:finish()
	end)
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

function RunEscape:input(_index: number, payload: any)
	if not self.alive then
		return
	end
	if payload.inputs then
		self:addInputs(payload.inputs)
	end
	if payload.forfeit == true or payload.done == true then
		self:finish()
	end
end

function RunEscape:finish()
	if not self.alive then
		return
	end
	self.alive = false
	local played = Sim.replay(self.inputs, math.max(0, self:elapsedTicks() + GRACE_TICKS), self.level)
	self.ctx.finish(Sim.result(played))
end

function RunEscape:leave(_index: number)
	self:finish()
end

function RunEscape:destroy()
	self.alive = false
end

return RunEscape
