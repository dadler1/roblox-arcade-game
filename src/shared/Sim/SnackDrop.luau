--!nonstrict
-- Snack Drop rules, shared by client and server. A round is fully decided by
-- its seed plus the player's path, so the server can replay the client's
-- reported movement and compute the score itself.
--
-- Positions are Vector2(x, z) on the play floor. Time is seconds since the
-- round started.

local Config = require(script.Parent.Parent.Config)

local C = Config.SnackDrop
local MOWER_STEP = 0.1 -- mower contact is checked on this time grid

local Sim = {}

export type Snack = { t: number, x: number, z: number, speed: number, golden: boolean, kind: number }
export type Hazard = { t: number, angle: number, dist: number, speed: number }
export type Mower = { start: number, z0: number, speed: number, phase: number, zAmp: number, zPeriod: number }
export type Schedule = { snacks: { Snack }, hazards: { Hazard }, mowers: { Mower } }
export type Result = { score: number, caught: number, stuns: number }

local function stageAt(t: number): { number }
	local current = C.Stages[1]
	for _, stage in C.Stages do
		if t >= stage[1] then
			current = stage
		end
	end
	return current
end

-- Everything that will happen in a round, from its seed.
function Sim.schedule(seed: number): Schedule
	local rng = Random.new(seed)
	local snacks: { Snack } = {}
	local t = 0.6
	while t < C.RoundSeconds - 0.5 do
		local stage = stageAt(t)
		table.insert(snacks, {
			t = t,
			x = rng:NextNumber(-C.HalfWidth + 1.5, C.HalfWidth - 1.5),
			z = rng:NextNumber(-C.HalfDepth + 1.5, C.HalfDepth - 1.5),
			speed = stage[3],
			golden = rng:NextNumber() < C.GoldenChance,
			kind = rng:NextInteger(1, 5),
		})
		t += stage[2] * rng:NextNumber(0.8, 1.2)
	end
	local hazards: { Hazard } = {}
	t = 3
	while t < C.RoundSeconds - 1 do
		local stage = stageAt(t)
		table.insert(hazards, {
			t = t,
			angle = rng:NextNumber(0, math.pi * 2),
			dist = rng:NextNumber(C.HazardMinOffset, C.HazardMaxOffset),
			speed = stage[3] * C.HazardSpeedFactor,
		})
		t += stage[4] * rng:NextNumber(0.8, 1.2)
	end
	-- Mower 1 starts at once; later stages add one more.
	local mowers: { Mower } = {}
	local addedAt = {}
	for _, stage in C.Stages do
		while #mowers < stage[5] do
			table.insert(mowers, {
				start = stage[1] + (if #mowers == 0 then 1.5 else 0.5),
				z0 = rng:NextNumber(-C.HalfDepth + 3, C.HalfDepth - 3),
				speed = stage[6],
				phase = rng:NextNumber(0, 1),
				zAmp = 0,
				zPeriod = rng:NextNumber(5, 8),
			})
			table.insert(addedAt, stage[1])
		end
	end
	-- From stage 2 on, mowers also wander toward and away from the camera.
	for i, m in mowers do
		m.zAmp = if addedAt[i] >= C.Stages[2][1] then 4 else 2.5
	end
	return { snacks = snacks, hazards = hazards, mowers = mowers }
end

function Sim.landTime(fallStart: number, speed: number): number
	return fallStart + (C.DropHeight - C.CatchHeight) / speed
end

-- Where a mower is at time t, or nil before it appears. It sweeps back and
-- forth across the floor while drifting in depth.
function Sim.mowerPos(m: Mower, t: number): Vector2?
	if t < m.start then
		return nil
	end
	local span = (C.HalfWidth - 1) * 2
	local speed = m.speed
	local d = (t - m.start) * speed + m.phase * span * 2
	local cycle = d % (span * 2)
	local x = if cycle < span then -span / 2 + cycle else span / 2 - (cycle - span)
	local z = math.clamp(m.z0 + math.sin((t - m.start) * math.pi * 2 / m.zPeriod) * m.zAmp, -C.HalfDepth + 1.5, C.HalfDepth - 1.5)
	return Vector2.new(x, z)
end

function Sim.mowerHeading(m: Mower, t: number): number
	local a = Sim.mowerPos(m, t)
	local b = Sim.mowerPos(m, t + 0.05)
	if not a or not b or (b - a).Magnitude < 1e-4 then
		return 0
	end
	return math.atan2(-(b - a).Y, (b - a).X)
end

function Sim.clampToFloor(p: Vector2): Vector2
	return Vector2.new(math.clamp(p.X, -C.HalfWidth, C.HalfWidth), math.clamp(p.Y, -C.HalfDepth, C.HalfDepth))
end

-- Where a bowling ball lands: a set distance and direction from where the
-- player stood when it started falling, kept on the floor.
function Sim.hazardTarget(h: Hazard, standingAt: Vector2): Vector2
	local target = standingAt + Vector2.new(math.cos(h.angle), math.sin(h.angle)) * h.dist
	local clamped = Sim.clampToFloor(target)
	-- If the wall pushed it close to the player, aim the other way instead.
	if (clamped - standingAt).Magnitude < C.HazardMinOffset then
		clamped = Sim.clampToFloor(standingAt - Vector2.new(math.cos(h.angle), math.sin(h.angle)) * h.dist)
	end
	return clamped
end

-- Steps through a round's events in time order. `rawPos(t)` gives the
-- player's position at time t from their path. Stuns freeze the player:
-- during a stun the effective position is where the stun began.
local Evaluator = {}
Evaluator.__index = Evaluator

export type Event = { time: number, kind: string, index: number }

function Sim.evaluator(schedule: Schedule, rawPos: (number) -> Vector2)
	local events: { Event } = {}
	for i, s in schedule.snacks do
		local land = Sim.landTime(s.t, s.speed)
		table.insert(events, { time = land, kind = "snack", index = i })
		table.insert(events, { time = land + C.GroundGraceSeconds, kind = "expire", index = i })
	end
	for i, h in schedule.hazards do
		table.insert(events, { time = Sim.landTime(h.t, h.speed), kind = "hazard", index = i })
	end
	local t = 0
	while t <= C.RoundSeconds do
		table.insert(events, { time = t, kind = "mowers", index = 0 })
		t += MOWER_STEP
	end
	table.sort(events, function(a, b)
		return a.time < b.time
	end)
	local self = setmetatable({}, Evaluator)
	self.schedule = schedule
	self.rawPos = rawPos
	self.events = events
	self.next = 1
	self.stuns = {} :: { { number } } -- { start, finish, x, z }
	self.protectUntil = -1
	self.result = { score = 0, caught = 0, stuns = 0 } :: Result
	self.hazardTargets = {} :: { [number]: Vector2 }
	self.caughtSnacks = {} :: { [number]: boolean }
	self.grounded = {} :: { [number]: boolean } -- landed snacks that can still be picked up
	return self
end

function Evaluator.stunnedAt(self: any, t: number): { number }?
	for _, s in self.stuns do
		if t >= s[1] and t < s[2] then
			return s
		end
	end
	return nil
end

function Evaluator.posAt(self: any, t: number): Vector2
	local s = self:stunnedAt(t)
	if s then
		return Vector2.new(s[3], s[4])
	end
	return Sim.clampToFloor(self.rawPos(t))
end

function Evaluator.hazardTarget(self: any, i: number): Vector2
	local cached = self.hazardTargets[i]
	if cached then
		return cached
	end
	local h = self.schedule.hazards[i]
	local target = Sim.hazardTarget(h, self:posAt(h.t))
	self.hazardTargets[i] = target
	return target
end

function Evaluator.stun(self: any, t: number)
	local p = self:posAt(t)
	table.insert(self.stuns, { t, t + C.StunSeconds, p.X, p.Y })
	self.protectUntil = t + C.StunSeconds + C.ProtectSeconds
	self.result.stuns += 1
end

function Evaluator.canReach(self: any, i: number, t: number): boolean
	local s = self.schedule.snacks[i]
	return not self:stunnedAt(t) and (self:posAt(t) - Vector2.new(s.x, s.z)).Magnitude <= C.CatchRadius
end

function Evaluator.collect(self: any, i: number, t: number, happened: { any })
	local s = self.schedule.snacks[i]
	self.result.score += if s.golden then C.GoldenPoints else C.SnackPoints
	self.result.caught += 1
	self.caughtSnacks[i] = true
	table.insert(happened, { kind = "catch", index = i, time = t })
end

-- Processes every event up to time `upTo`. Returns a list of what happened
-- (for the client's effects): { kind = "catch"|"land"|"miss"|"stun", index, time }.
-- A snack that isn't caught in the air lands ("land") and rests on the floor
-- for GroundGraceSeconds; walking into it then still collects it, otherwise
-- it goes ("miss").
function Evaluator.advance(self: any, upTo: number): { any }
	local happened = {}
	local limit = math.min(upTo, C.RoundSeconds)
	while self.next <= #self.events and self.events[self.next].time <= limit do
		local e = self.events[self.next]
		self.next += 1
		if e.kind == "snack" then
			if self:canReach(e.index, e.time) then
				self:collect(e.index, e.time, happened)
			else
				self.grounded[e.index] = true
				table.insert(happened, { kind = "land", index = e.index, time = e.time })
			end
		elseif e.kind == "expire" then
			if self.grounded[e.index] then
				self.grounded[e.index] = nil
				table.insert(happened, { kind = "miss", index = e.index, time = e.time })
			end
		elseif e.kind == "hazard" then
			local target = self:hazardTarget(e.index)
			if e.time >= self.protectUntil and (self:posAt(e.time) - target).Magnitude <= C.HazardRadius then
				self:stun(e.time)
				table.insert(happened, { kind = "stun", index = e.index, time = e.time, by = "ball" })
			end
		else
			for i in self.grounded do
				if self:canReach(i, e.time) then
					self.grounded[i] = nil
					self:collect(i, e.time, happened)
				end
			end
			if e.time >= self.protectUntil then
				local p = self:posAt(e.time)
				for _, m in self.schedule.mowers do
					local mp = Sim.mowerPos(m, e.time)
					if mp and (mp - p).Magnitude <= C.MowerRadius then
						self:stun(e.time)
						table.insert(happened, { kind = "stun", index = 0, time = e.time, by = "mower" })
						break
					end
				end
			end
		end
	end
	return happened
end

Sim.MOWER_STEP = MOWER_STEP

return Sim
