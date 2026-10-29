--!nonstrict
-- Snack Drop (single player). The client plays the round on its own screen
-- and reports where the player moved. The server checks that path for
-- impossible speed, replays the round with Shared.Sim.SnackDrop, and pays
-- for the score it computes itself.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.SnackDrop)

local C = Config.SnackDrop
local SPEED_SLACK = 1.1 -- allowed speed over PlayerSpeed, for frame timing
local TIME_SLACK = 1.0 -- samples may arrive this far ahead of the server clock
local MAX_SAMPLES = 2000

local SnackDrop = {}
SnackDrop.__index = SnackDrop

function SnackDrop.new(ctx: any)
	local self = setmetatable({}, SnackDrop)
	self.ctx = ctx
	self.alive = true
	self.seed = math.random(1, 2 ^ 30)
	self.schedule = Sim.schedule(self.seed)
	self.startAt = 0
	-- Accepted path: times and positions, starting where the player spawns.
	self.times = { 0 } :: { number }
	self.points = { Vector2.new(0, C.StartZ) } :: { Vector2 }
	return self
end

function SnackDrop:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

-- Position on the accepted path at time t (linear between samples).
function SnackDrop:rawPos(t: number): Vector2
	local times, points = self.times, self.points
	if t <= times[1] then
		return points[1]
	end
	for i = 2, #times do
		if t <= times[i] then
			local a = (t - times[i - 1]) / math.max(times[i] - times[i - 1], 1e-6)
			return points[i - 1]:Lerp(points[i], a)
		end
	end
	return points[#points]
end

-- Accepts a batch of { t, x, z } samples. Out-of-order or future samples are
-- dropped, and moves faster than the run speed are cut short.
function SnackDrop:addSamples(samples: any)
	if type(samples) ~= "table" then
		return
	end
	local now = self:roundTime()
	for _, s in samples do
		if #self.times >= MAX_SAMPLES then
			return
		end
		if type(s) == "table" and type(s[1]) == "number" and type(s[2]) == "number" and type(s[3]) == "number" then
			local t, x, z = s[1], s[2], s[3]
			local lastT = self.times[#self.times]
			if t > lastT and t <= now + TIME_SLACK and t <= C.RoundSeconds + 0.5 and x == x and z == z then
				local last = self.points[#self.points]
				local want = Sim.clampToFloor(Vector2.new(x, z))
				local maxStep = C.PlayerSpeed * SPEED_SLACK * (t - lastT) + 0.3
				local delta = want - last
				if delta.Magnitude > maxStep then
					want = last + delta.Unit * maxStep
				end
				table.insert(self.times, t)
				table.insert(self.points, want)
			end
		end
	end
end

function SnackDrop:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { seed = self.seed, startAt = self.startAt })
	task.delay(C.IntroSeconds + C.RoundSeconds + 1.5, function()
		self:finish()
	end)
end

function SnackDrop:input(_index: number, payload: any)
	if not self.alive then
		return
	end
	if payload.samples then
		self:addSamples(payload.samples)
	end
	if payload.forfeit == true or payload.done == true then
		self:finish()
	end
end

function SnackDrop:finish()
	if not self.alive then
		return
	end
	self.alive = false
	-- Score only the part of the round that has actually been played.
	local upTo = math.clamp(self:roundTime(), 0, C.RoundSeconds)
	local evaluator = Sim.evaluator(self.schedule, function(t)
		return self:rawPos(t)
	end)
	evaluator:advance(upTo)
	local r = evaluator.result
	self.ctx.finish({ score = r.score, caught = r.caught, stuns = r.stuns })
end

function SnackDrop:leave(_index: number)
	self:finish()
end

function SnackDrop:destroy()
	self.alive = false
end

return SnackDrop
