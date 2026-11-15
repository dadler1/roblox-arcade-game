--!nonstrict
-- Fizz Float (R-0027, FF-1): the rules of the cabinet, shared by the client (which predicts with it) and the server (which replays
-- the player's inputs from the match seed and pays for the score it computes itself). Pure data in, pure data out: no engine calls.
--
-- A run is three launches. Each launch: SHAKE (tap the key; every counted tap adds charge), POP (the can leaves in an arc), FLOAT (a
-- bubble: hold to lift, steer left and right; releasing pops it, a jelly pad gives a small new one) and LAND (a snack plate pays its
-- value once a run, the counter pays 0). Three plates in a row earn the full-table bonus.
--
-- Time is fixed ticks (Config.FizzFloat.TickRate). Inputs are held-button bits (1 = shake/hold, 2 = left, 4 = right); a tap is the
-- rising edge of bit 1. The world (plates and pads) comes from the seed (a few art pixels of jitter), so a seed fixes the board.

local Config = require(game.ReplicatedStorage.Shared.Config)
local SeedMix = require(script.Parent.SeedMix)

local C = Config.FizzFloat
local TICK = C.TickRate
local DT = 1 / TICK

local Sim = {}

Sim.ACTION = 1
Sim.LEFT = 2
Sim.RIGHT = 4
Sim.DT = DT

local SHAKE_TICKS = C.ShakeSeconds * TICK
local GAP_TICKS = math.ceil(C.StopGapSeconds * TICK)
local ARM_TICKS = math.ceil(C.FloatArmSeconds * TICK)
local FLIGHT_TICKS = C.FlightMaxSeconds * TICK
local SCORE_TICKS = math.ceil(C.ScoreSeconds * TICK)
local ANGLE = math.rad(C.LaunchAngle)
local COS, SIN = math.cos(ANGLE), math.sin(ANGLE)

-- The most a run can score: the three best plates and the full-table bonus (derived from Config, never a literal).
local function maxScore(): number
	local values = table.clone(C.PlateValues)
	table.sort(values, function(a, b)
		return a > b
	end)
	local total = C.FullTableBonus
	for i = 1, math.min(C.Launches, #values) do
		total += values[i]
	end
	return total
end
Sim.MaxScore = maxScore()

-- The longest a round can last when every phase runs to its limit, in ticks (the server's deadline) and the longest an idle round takes.
Sim.MaxTicks = C.Launches * (SHAKE_TICKS + FLIGHT_TICKS + SCORE_TICKS)
Sim.IdleTicks = C.Launches * (SHAKE_TICKS + SCORE_TICKS + 60) -- an unpressed can drops at once; one second of slack a launch

-- The plates and pads of a seed: { plates = { { x, y, v } ... left to right }, pads = { { x } ... } }.
function Sim.world(seed: number): any
	local rand = SeedMix.random(seed)
	local plates, pads = {}, {}
	for i, v in C.PlateValues do
		local jitter = rand:NextInteger(-C.JitterPlate // 3, C.JitterPlate // 3) * 3
		local x = C.PlateX[i] + jitter
		for j = 1, i - 1 do
			-- two plates on the same level keep a gap of one art pixel at least: the later one steps right
			if plates[j].y == C.PlateY[i] and x - plates[j].x < C.PlateHalf * 2 + 3 then
				x = plates[j].x + C.PlateHalf * 2 + 3
			end
		end
		plates[i] = { x = x, y = C.PlateY[i], v = v }
	end
	for i, x in C.PadX do
		local jitter = rand:NextInteger(-C.JitterPad // 3, C.JitterPad // 3) * 3
		pads[i] = { x = x + jitter }
	end
	return { plates = plates, pads = pads }
end

export type State = {
	tick: number,
	seed: number,
	world: any,
	phase: string, -- "shake", "flight", "score" or "done"
	launch: number, -- 1..Launches
	phaseTick: number, -- ticks in the phase
	held: number, -- bits held on the last step
	taps: number, -- counted taps this launch
	tapTicks: { number }, -- ticks of the counted taps in the last second (the rate cap)
	lastTap: number?, -- tick of the last press this launch (counted or not)
	power: number, -- 0..1
	x: number,
	y: number,
	vx: number,
	vy: number,
	bubble: boolean, -- a bubble is on
	lifting: boolean, -- the key has been held in this bubble (releasing pops it)
	air: number, -- seconds of air left
	armed: boolean,
	bounces: number,
	eaten: { boolean },
	results: { number }, -- points of each launch so far (0 for the counter)
	points: number,
	allTaps: number, -- counted taps in the whole run
	rejected: number, -- presses the rate cap did not count
	done: boolean,
	events: { any }?, -- filled by step: what just happened, for the screen to answer
}

function Sim.new(seed: number): State
	return {
		tick = 0,
		seed = seed,
		world = Sim.world(seed),
		phase = "shake",
		launch = 1,
		phaseTick = 0,
		held = 0,
		taps = 0,
		tapTicks = {},
		lastTap = nil,
		power = 0,
		x = C.StartX,
		y = C.GroundY,
		vx = 0,
		vy = 0,
		bubble = false,
		lifting = false,
		air = 0,
		armed = false,
		bounces = 0,
		eaten = {},
		results = {},
		points = 0,
		allTaps = 0,
		rejected = 0,
		done = false,
	}
end

function Sim.clone(s: State): State
	local c = table.clone(s)
	c.tapTicks = table.clone(s.tapTicks)
	c.eaten = table.clone(s.eaten)
	c.results = table.clone(s.results)
	return c
end

local function has(bits: number, flag: number): boolean
	return bit32.band(bits, flag) ~= 0
end

-- Charge from the taps counted so far (never above 1).
function Sim.powerOf(taps: number): number
	return math.min(1, taps * C.PowerPerTap)
end

-- A tap: counted unless it would be the 8th in a second. Returns whether it counted.
local function tap(s: State): boolean
	local recent = s.tapTicks
	while #recent > 0 and s.tick - recent[1] >= TICK do
		table.remove(recent, 1)
	end
	s.lastTap = s.tick
	if #recent >= C.MaxTapsPerSecond then
		s.rejected += 1
		return false
	end
	table.insert(recent, s.tick)
	s.taps += 1
	s.allTaps += 1
	s.power = Sim.powerOf(s.taps)
	return true
end

local function startFlight(s: State, events: { any })
	s.phase = "flight"
	s.phaseTick = 0
	local speed = C.SpeedMin + (C.SpeedMax - C.SpeedMin) * s.power
	s.vx = speed * COS
	s.vy = -speed * SIN
	s.bubble = true
	s.lifting = false
	s.air = C.BubbleSeconds
	s.armed = false
	s.bounces = 0
	table.insert(events, { kind = "launch", power = s.power, x = s.x, y = s.y })
end

local function endFlight(s: State, points: number, plate: number?, events: { any })
	s.phase = "score"
	s.phaseTick = 0
	s.bubble = false
	s.lifting = false
	s.results[s.launch] = points
	s.points += points
	if plate then
		table.insert(events, { kind = "plate", plate = plate, value = points, x = s.x, y = s.y })
	else
		table.insert(events, { kind = "fizz", x = s.x, y = s.y })
	end
end

local function nextLaunch(s: State)
	if s.launch >= C.Launches then
		s.phase = "done"
		s.done = true
		return
	end
	s.launch += 1
	s.phase = "shake"
	s.phaseTick = 0
	s.taps = 0
	s.tapTicks = {}
	s.lastTap = nil
	s.power = 0
	s.x = C.StartX
	s.y = C.GroundY
	s.vx, s.vy = 0, 0
	s.bubble, s.lifting, s.armed = false, false, false
end

-- Advances the flight one tick; returns true if it ended.
local function fly(s: State, bits: number, events: { any })
	s.phaseTick += 1
	if not s.armed and s.phaseTick >= ARM_TICKS then
		s.armed = true
	end
	local down = has(bits, Sim.ACTION)
	if s.bubble and s.armed then
		if down and s.air > 0 then
			s.lifting = true
		elseif s.lifting then
			s.bubble, s.lifting = false, false -- released (or out of air): the bubble pops
			table.insert(events, { kind = "pop", x = s.x, y = s.y, air = s.air })
		end
	end
	local steer = 0
	if has(bits, Sim.LEFT) then
		steer -= 1
	end
	if has(bits, Sim.RIGHT) then
		steer += 1
	end
	local prevY = s.y
	if s.bubble and s.lifting then
		s.air = math.max(0, s.air - DT)
		s.vy = math.min(s.vy + C.Gravity * (1 - C.Lift) * DT, C.MaxFallInBubble)
		s.vx += steer * C.Steer * DT - s.vx * C.Drag * DT
		if s.air <= 0 then
			s.bubble, s.lifting = false, false
			table.insert(events, { kind = "pop", x = s.x, y = s.y, air = 0 })
		end
	else
		s.vy += C.Gravity * DT
	end
	s.x += s.vx * DT
	s.y += s.vy * DT
	if s.x < C.WallMargin then
		s.x, s.vx = C.WallMargin, math.abs(s.vx) * 0.3
	elseif s.x > C.WorldW - C.WallMargin then
		s.x, s.vx = C.WorldW - C.WallMargin, -math.abs(s.vx) * 0.3
	end
	if s.y < C.CeilingY then
		s.y, s.vy = C.CeilingY, math.max(0, s.vy)
	end
	if s.vy > 0 then
		-- the first plate whose top the can crosses on the way down
		local hit, hitTop = nil, math.huge
		for i, p in s.world.plates do
			local top = p.y - C.PlateRise
			if not s.eaten[i] and math.abs(s.x - p.x) <= C.PlateHalf and prevY <= top and s.y >= top and top < hitTop then
				hit, hitTop = i, top
			end
		end
		if hit then
			s.eaten[hit] = true
			s.y = hitTop
			local value = s.world.plates[hit].v
			endFlight(s, value, hit, events)
			return true
		end
		if s.bounces < C.MaxBounces then
			local padTop = C.GroundY - C.PadRise
			for i, pad in s.world.pads do
				if math.abs(s.x - pad.x) <= C.PadHalf and prevY <= padTop and s.y >= padTop then
					s.y = padTop
					s.vy = -C.BounceSpeed
					s.bounces += 1
					s.bubble, s.lifting, s.armed, s.air = true, false, true, C.BounceBubbleSeconds
					table.insert(events, { kind = "bounce", pad = i, x = s.x, y = s.y })
					return false
				end
			end
		end
		if s.y >= C.GroundY then
			s.y = C.GroundY
			endFlight(s, 0, nil, events)
			return true
		end
	end
	if s.phaseTick >= FLIGHT_TICKS then
		endFlight(s, 0, nil, events)
		return true
	end
	return false
end

-- Advances one tick with `bits` held. Returns the events of the tick (launch, pop, bounce, plate, fizz, tap, capped, done).
function Sim.step(s: State, bits: number): { any }
	local events = {}
	s.events = events
	if s.done then
		return events
	end
	s.tick += 1
	local pressed = has(bits, Sim.ACTION) and not has(s.held, Sim.ACTION)
	if s.phase == "shake" then
		s.phaseTick += 1
		if pressed then
			local counted = tap(s)
			table.insert(events, { kind = if counted then "tap" else "capped", power = s.power })
		end
		local quiet = s.lastTap ~= nil and s.taps > 0 and s.tick - s.lastTap >= GAP_TICKS
		if quiet or s.phaseTick >= SHAKE_TICKS then
			startFlight(s, events)
		end
	elseif s.phase == "flight" then
		fly(s, bits, events)
	elseif s.phase == "score" then
		s.phaseTick += 1
		if s.phaseTick >= SCORE_TICKS then
			nextLaunch(s)
			if s.done then
				table.insert(events, { kind = "done" })
			end
		end
	end
	s.held = bits
	return events
end

-- The points of the run: plates plus the full-table bonus (every launch landed on a plate).
function Sim.bonus(s: State): number
	local landed = 0
	for _, v in s.results do
		if v > 0 then
			landed += 1
		end
	end
	return if landed >= C.Launches then C.FullTableBonus else 0
end

function Sim.result(s: State): any
	local landed = 0
	for _, v in s.results do
		if v > 0 then
			landed += 1
		end
	end
	local bonus = Sim.bonus(s)
	return {
		score = s.points + bonus,
		points = s.points,
		bonus = bonus,
		plates = table.clone(s.results),
		landed = landed,
		launches = C.Launches,
		taps = s.allTaps,
		done = s.done,
	}
end

-- Replays inputs { { tick, bits }, ... } (ticks ascending; the bits hold until the next change) for `upTo` ticks.
function Sim.replay(events: { { number } }, upTo: number, seed: number): State
	local s = Sim.new(seed)
	local bits, nextEvent = 0, 1
	local last = math.min(upTo, Sim.MaxTicks)
	while s.tick < last and not s.done do
		while nextEvent <= #events and events[nextEvent][1] <= s.tick + 1 do
			bits = events[nextEvent][2]
			nextEvent += 1
		end
		Sim.step(s, bits)
	end
	return s
end

-- The arc a can would fly with this charge and no bubble: `count` dots { x, y } spread evenly along the arc, and the plate (index) it
-- would land on, if any. For the dotted preview on the screen; the real flight can differ once the bubble is used.
function Sim.preview(power: number, seed: number, count: number): ({ { number } }, number?)
	local world = Sim.world(seed)
	local speed = C.SpeedMin + (C.SpeedMax - C.SpeedMin) * math.clamp(power, 0, 1)
	local x, y, vx, vy = C.StartX, C.GroundY, speed * COS, -speed * SIN
	local path, plate = {}, nil
	local ticks = 0
	while ticks < FLIGHT_TICKS and not plate do
		ticks += 1
		local prevY = y
		vy += C.Gravity * DT
		x += vx * DT
		y += vy * DT
		if x < C.WallMargin or x > C.WorldW - C.WallMargin then
			break
		end
		if y < C.CeilingY then
			y, vy = C.CeilingY, math.max(0, vy)
		end
		if vy > 0 then
			for i, p in world.plates do
				local top = p.y - C.PlateRise
				if math.abs(x - p.x) <= C.PlateHalf and prevY <= top and y >= top then
					plate = i
					break
				end
			end
			if y >= C.GroundY then
				break
			end
		end
		table.insert(path, { x, y })
	end
	local dots = {}
	local n = #path
	for i = 1, count do
		local at = math.floor(i * n / (count + 1) + 0.5)
		if at >= 1 and at <= n and (#dots == 0 or dots[#dots] ~= path[at]) then
			table.insert(dots, path[at])
		end
	end
	return dots, plate
end

return Sim
