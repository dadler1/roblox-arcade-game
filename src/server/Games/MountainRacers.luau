--!nonstrict
-- Mountain Racers (1-4 players). Each client drives its own car with
-- Shared.Sim.Racer and reports every steering change as { tick, bits },
-- plus `upTo`: the tick it has driven to. Cars never touch each other, so
-- the server steps each car exactly as its client did, broadcasts where
-- everyone is for the other racers' ghost cars, and decides the order.
--
-- A racer who leaves is out (ranked last); the race goes on for the rest.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RacerTrackGen)
local Sim = require(Shared.Sim.Racer)

local C = Config.MountainRacers
local AHEAD_TICKS = C.TickRate -- inputs may arrive this far ahead of the server clock
local FRAME_SECONDS = 0.1

local MountainRacers = {}
MountainRacers.__index = MountainRacers

function MountainRacers.new(ctx: any)
	local self = setmetatable({}, MountainRacers)
	self.ctx = ctx
	self.alive = true
	self.startAt = 0
	self.count = #ctx.players
	self.track = Gen.generate(ctx.seed or 1) -- every racer's client builds the same track from the same seed
	self.cars, self.inputs, self.cursor, self.bits, self.out = {}, {}, {}, {}, {}
	for i = 1, self.count do
		self.cars[i] = Sim.new(self.track)
		self.inputs[i] = {}
		self.cursor[i] = 1
		self.bits[i] = 0
		self.out[i] = false
	end
	return self
end

function MountainRacers:elapsedTicks(): number
	return math.floor((workspace:GetServerTimeNow() - self.startAt) * C.TickRate)
end

function MountainRacers:start()
	self.startAt = workspace:GetServerTimeNow() + C.IntroSeconds
	self.ctx.send(nil, { startAt = self.startAt, count = self.count, checksum = Gen.checksum(self.track) })
	task.spawn(function()
		while self.alive do
			task.wait(FRAME_SECONDS)
			self:tick()
		end
	end)
end

-- Steps car i up to `target` ticks with the inputs received so far.
function MountainRacers:advance(i: number, target: number)
	self.cursor[i], self.bits[i] = Sim.advance(self.cars[i], self.inputs[i], self.cursor[i], self.bits[i], target)
end

function MountainRacers:input(i: number, payload: any)
	if not self.alive or self.out[i] then
		return
	end
	if payload.forfeit == true then
		self:leave(i)
		return
	end
	local now = self:elapsedTicks()
	local list = self.inputs[i]
	if type(payload.inputs) == "table" then
		for _, e in payload.inputs do
			if #list >= C.MaxEvents then
				break
			end
			if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" then
				local tick, bits = e[1], e[2]
				local last = list[#list]
				if tick % 1 == 0 and bits % 1 == 0 and bits >= 0 and bits <= 3 and tick >= 1 and tick <= now + AHEAD_TICKS and (not last or tick > last[1]) then
					table.insert(list, { tick, bits })
				end
			end
		end
	end
	if type(payload.upTo) == "number" and payload.upTo == payload.upTo then
		self:advance(i, math.min(payload.upTo, now + AHEAD_TICKS))
	end
end

-- Sends everyone's position for the ghost cars, and ends the race once
-- every racer still in it has finished, or time is up.
function MountainRacers:tick()
	if not self.alive then
		return
	end
	local cars = {}
	local racing = false
	for i, car in self.cars do
		cars[i] = { car.d, car.x, Sim.crashed(car), Sim.airPhase(car), Sim.boosting(car), car.finishedAt ~= nil, self.out[i] }
		if not self.out[i] and not car.finishedAt then
			racing = true
		end
	end
	self.ctx.frame({ cars = cars })
	if not racing or self:elapsedTicks() >= Sim.LimitTicks then
		self:finish()
	end
end

function MountainRacers:finish()
	if not self.alive then
		return
	end
	self.alive = false
	-- Anyone still driving is stepped to now with the steering last reported.
	local now = math.min(self:elapsedTicks(), Sim.LimitTicks)
	local ranking = {}
	local result = { count = self.count, places = {}, times = {}, crashes = {}, boosts = {}, finished = {}, out = {} }
	for i, car in self.cars do
		if not self.out[i] and not car.finishedAt then
			self:advance(i, now)
		end
		ranking[i] = { car = car, out = self.out[i] }
		result.times[i] = car.finishedAt
		result.crashes[i] = car.crashes
		result.boosts[i] = car.boosts
		result.finished[i] = car.finishedAt ~= nil and not self.out[i]
		result.out[i] = self.out[i]
	end
	result.places = Sim.rank(ranking)
	self.ctx.finish(result)
end

-- Leaving takes a racer out; the race carries on for everyone else.
-- Returns true to tell the station not to end the match.
function MountainRacers:leave(i: number): boolean
	self.out[i] = true
	local anyone = false
	for j = 1, self.count do
		anyone = anyone or not self.out[j]
	end
	if not anyone then
		self:finish()
	end
	return true
end

function MountainRacers:destroy()
	self.alive = false
end

return MountainRacers
