--!nonstrict
-- Mountain Racers: one car's run, shared by client and server. Cars drive
-- downhill on their own; the only input is steering (LEFT / RIGHT bits).
-- Cars never touch each other, so each racer's run is decided by its own
-- inputs and the server can step every car exactly as its client did.

local Config = require(script.Parent.Parent.Config)
local DefaultTrack = require(script.Parent.RacerTrack)

local C = Config.MountainRacers
local DT = 1 / C.TickRate
local LOG_DEPTH = 1

local Sim = {}

Sim.LEFT = 1
Sim.RIGHT = 2
Sim.DT = DT
Sim.LimitTicks = C.TimeLimitSeconds * C.TickRate

export type Car = {
	track: any,
	tick: number,
	d: number,
	x: number,
	vx: number,
	speed: number,
	crashedUntil: number,
	safeUntil: number,
	boostUntil: number,
	airUntil: number,
	airStart: number,
	next: number, -- first obstacle not yet behind the car
	used: { [number]: boolean }, -- bumps, ramps and boosts already triggered
	crashes: number,
	boosts: number,
	finishedAt: number?,
}

function Sim.new(track: any?): Car
	return {
		track = track or DefaultTrack,
		tick = 0,
		d = 0,
		x = 0,
		vx = 0,
		speed = C.BaseSpeed,
		crashedUntil = 0,
		safeUntil = 0,
		boostUntil = 0,
		airUntil = 0,
		airStart = 0,
		next = 1,
		used = {},
		crashes = 0,
		boosts = 0,
		finishedAt = nil,
	}
end

function Sim.clone(car: Car): Car
	local c = table.clone(car)
	c.used = table.clone(car.used)
	return c
end

function Sim.crashed(car: Car): boolean
	return car.tick < car.crashedUntil
end

function Sim.airborne(car: Car): boolean
	return car.tick < car.airUntil
end

function Sim.boosting(car: Car): boolean
	return car.tick < car.boostUntil
end

-- 0..1 through the current hop or jump, or nil on the ground.
function Sim.airPhase(car: Car): number?
	if not Sim.airborne(car) then
		return nil
	end
	return (car.tick - car.airStart) / math.max(car.airUntil - car.airStart, 1)
end

local function crash(car: Car, events: { any })
	car.crashedUntil = car.tick + math.floor(C.CrashSeconds * C.TickRate)
	car.safeUntil = car.crashedUntil + math.floor(C.CrashSafeSeconds * C.TickRate)
	car.speed = 0
	car.vx = 0
	car.boostUntil = 0
	car.crashes += 1
	table.insert(events, { kind = "crash" })
end

local function inX(car: Car, x0: number, x1: number): boolean
	return car.x + C.CarHalfWidth > x0 and car.x - C.CarHalfWidth < x1
end

-- Advances one tick. `bits` is the steering held this tick.
function Sim.step(car: Car, bits: number): { any }
	local events = {}
	if car.finishedAt then
		return events
	end
	car.tick += 1
	local track = car.track
	local crashed = Sim.crashed(car)
	if car.tick == car.crashedUntil then
		car.speed = C.BaseSpeed * C.RecoverSpeedShare
		table.insert(events, { kind = "recover" })
	end

	-- Steering with a little inertia
	local steer = 0
	if not crashed then
		if bit32.band(bits, Sim.LEFT) ~= 0 then
			steer -= 1
		end
		if bit32.band(bits, Sim.RIGHT) ~= 0 then
			steer += 1
		end
	end
	local share = if Sim.airborne(car) then C.AirSteer else 1
	local want = steer * C.SteerSpeed * share
	local maxChange = C.SteerAccel * DT
	car.vx += math.clamp(want - car.vx, -maxChange, maxChange)

	-- Speed: rises down the mountain, eases toward its target
	if not crashed then
		local base = C.BaseSpeed + (C.MaxSpeed - C.BaseSpeed) * math.clamp(car.d / C.RampDistance, 0, 1)
		local target = if Sim.boosting(car) then base * C.BoostMultiplier else base
		local ease = C.SpeedEase * DT
		car.speed += math.clamp(target - car.speed, -ease, ease)
	end

	local prevD = car.d
	car.d += car.speed * DT
	car.x += car.vx * DT
	local edge = track.halfWidth - C.CarHalfWidth
	if math.abs(car.x) > edge then
		car.x = math.clamp(car.x, -edge, edge)
		car.vx = 0
	end

	-- Obstacles near the car
	local front, back = car.d + C.CarHalfLength, car.d - C.CarHalfLength
	local obstacles = track.obstacles
	while car.next <= #obstacles and obstacles[car.next][2] + 6 < back do
		car.next += 1
	end
	local i = car.next
	while i <= #obstacles and obstacles[i][2] - 6 <= front do
		local o = obstacles[i]
		local kind = o[1]
		if kind == "rock" or kind == "log" then
			local hit = false
			if kind == "rock" then
				local dz = math.clamp(o[2], back, front) - o[2]
				local dx = math.clamp(o[3], car.x - C.CarHalfWidth, car.x + C.CarHalfWidth) - o[3]
				hit = dx * dx + dz * dz < o[4] * o[4]
			else
				hit = front > o[2] and back < o[2] + LOG_DEPTH * 2 and inX(car, o[3], o[4])
			end
			if hit and not crashed and not Sim.airborne(car) and car.tick >= car.safeUntil then
				crash(car, events)
				crashed = true
			end
		elseif not car.used[i] and not crashed then
			-- Strips trigger when the car's centre crosses their start line
			local crossed = prevD < o[2] and car.d >= o[2]
			if kind == "boost" then
				crossed = car.d >= o[2] and car.d <= o[2] + o[5]
			end
			if crossed and car.x >= o[3] and car.x <= o[4] then
				if kind == "boost" then
					car.used[i] = true
					if not Sim.boosting(car) then
						car.boosts += 1
					end
					car.boostUntil = car.tick + math.floor(C.BoostSeconds * C.TickRate)
					table.insert(events, { kind = "boost" })
				elseif not Sim.airborne(car) then
					car.used[i] = true
					car.airStart = car.tick
					if kind == "bump" then
						car.airUntil = car.tick + math.floor(C.BumpHopSeconds * C.TickRate)
						car.speed *= C.BumpSpeedShare
						table.insert(events, { kind = "bump" })
					else
						car.airUntil = car.tick + math.floor(C.RampAirSeconds * C.TickRate)
						table.insert(events, { kind = "jump" })
					end
				end
			end
		end
		i += 1
	end

	if car.d >= track.length then
		car.finishedAt = car.tick
		table.insert(events, { kind = "finish" })
	end
	return events
end

-- Steps a car to `target` ticks from input changes { { tick, bits } },
-- starting from `cursor` (index of the next change). Returns the new cursor
-- and the bits now held.
function Sim.advance(car: Car, inputs: { { number } }, cursor: number, bits: number, target: number): (number, number)
	local last = math.min(target, Sim.LimitTicks)
	while car.tick < last and not car.finishedAt do
		while cursor <= #inputs and inputs[cursor][1] <= car.tick + 1 do
			bits = inputs[cursor][2]
			cursor += 1
		end
		Sim.step(car, bits)
	end
	return cursor, bits
end

-- Finishing order: finishers by time, then everyone else by distance.
-- `cars` is a list of { car, out } where out marks a racer who left.
function Sim.rank(cars: { { any } }): { number }
	local order = {}
	for i in cars do
		table.insert(order, i)
	end
	table.sort(order, function(a, b)
		local ca, cb = cars[a], cars[b]
		if ca.out ~= cb.out then
			return not ca.out
		end
		local fa, fb = ca.car.finishedAt, cb.car.finishedAt
		if fa and fb then
			return if fa ~= fb then fa < fb else a < b
		elseif fa or fb then
			return fa ~= nil
		end
		return if ca.car.d ~= cb.car.d then ca.car.d > cb.car.d else a < b
	end)
	local places = {}
	for place, i in order do
		places[i] = place
	end
	return places
end

return Sim
