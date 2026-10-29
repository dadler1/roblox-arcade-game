--!nonstrict
-- Basket Toss rules, shared by client and server. A round is decided by its
-- seed plus the shots the player took ({ time, angle, power }), so the
-- server replays the client's shots and computes the score itself.
--
-- The court is side-on: x across, y up, in court units. Each shot is flown
-- on a fixed time step against a rim (two points), a backboard and a hoop
-- that sways from the second stage on, with wind in the last stage.

local Config = require(script.Parent.Parent.Config)

local C = Config.BasketToss
local DT = 1 / 120
local MAX_FLIGHT = 3.5
local SPOTS = 80

local Sim = {}

Sim.DT = DT
Sim.MAX_FLIGHT = MAX_FLIGHT

export type Spot = { x: number, y: number, far: boolean, wind: number }
export type Shot = {
	t: number,
	angle: number,
	power: number,
	spot: number,
	made: boolean,
	madeAt: number?,
	touched: boolean, -- hit the rim or backboard
	endTime: number,
	points: number,
	fire: boolean, -- on fire after this shot
	xs: { number },
	ys: { number },
}
export type Game = {
	spots: { Spot },
	spot: number,
	readyAt: number,
	score: number,
	baskets: number,
	streak: number,
	onFire: boolean,
	shots: { Shot },
}

local function stageAt(t: number): { number }
	local current = C.Stages[1]
	for _, stage in C.Stages do
		if t >= stage[1] then
			current = stage
		end
	end
	return current
end

-- Where the centre of the rim is at time t.
function Sim.hoopX(t: number): number
	local stage = stageAt(t)
	if stage[2] <= 0 then
		return C.HoopX
	end
	return C.HoopX + stage[2] * math.sin((t - stage[1]) * math.pi * 2 / stage[3])
end

-- Sideways push on the ball for a shot from `spot` at time t.
function Sim.windAt(spot: Spot, t: number): number
	return spot.wind * stageAt(t)[4]
end

-- The power meter: fills over MeterRiseSeconds, drains over the same, repeats.
function Sim.meter(heldSeconds: number): number
	local phase = math.max(heldSeconds, 0) / C.MeterRiseSeconds % 2
	return 1 - math.abs(phase - 1)
end

function Sim.speedFor(power: number): number
	return C.MinSpeed + (C.MaxSpeed - C.MinSpeed) * math.clamp(power, 0, 1)
end

-- Every spot the player will throw from, in order, from the seed. The
-- first one is a friendly mid-range spot.
function Sim.spots(seed: number): { Spot }
	local rng = Random.new(seed)
	local out: { Spot } = {}
	for i = 1, SPOTS do
		local d = if i == 1 then 40 else rng:NextNumber(C.SpotMinDistance, C.SpotMaxDistance)
		local h = if i == 1 then 8 else rng:NextNumber(C.SpotMinHeight, C.SpotMaxHeight)
		out[i] = { x = C.HoopX - d, y = h, far = d >= C.FarDistance, wind = rng:NextNumber(-1, 1) }
	end
	return out
end

-- Flies one ball released at time t0 from (x0, y0). Pure: no game state.
function Sim.fly(t0: number, x0: number, y0: number, angle: number, power: number, wind: number): Shot
	local r = C.BallRadius
	local a = math.rad(angle)
	local v = Sim.speedFor(power)
	local x, y = x0, y0
	local vx, vy = v * math.cos(a), v * math.sin(a)
	local xs, ys = { x }, { y }
	local made, madeAt, touched = false, nil, false
	local endTime = t0 + MAX_FLIGHT
	local t = 0
	while t < MAX_FLIGHT do
		t += DT
		local now = t0 + t
		local hx = Sim.hoopX(now)
		local px, py = x, y
		if made then
			-- Caught by the net: drops nearly straight down.
			vx *= 0.9
		else
			vx += wind * DT
		end
		vy -= C.Gravity * DT
		x += vx * DT
		y += vy * DT

		if not made then
			-- Backboard: a vertical wall behind the rim.
			local bx = hx + C.RimRadius + C.BackboardGap
			if px + r <= bx and x + r > bx and y > C.RimY - C.BackboardBelow and y < C.RimY + C.BackboardAbove then
				x = bx - r
				vx = -math.abs(vx) * C.Bounce
				touched = true
			end
			-- Rim: the front and back edges are small solid points.
			for _, rx in { hx - C.RimRadius, hx + C.RimRadius } do
				local dx, dy = x - rx, y - C.RimY
				local dist = math.sqrt(dx * dx + dy * dy)
				local minDist = r + C.RimThickness
				if dist < minDist and dist > 1e-6 then
					local nx, ny = dx / dist, dy / dist
					x, y = rx + nx * minDist, C.RimY + ny * minDist
					local dot = vx * nx + vy * ny
					if dot < 0 then
						vx -= (1 + C.Bounce) * dot * nx
						vy -= (1 + C.Bounce) * dot * ny
					end
					touched = true
				end
			end
			-- Through the hoop: the centre drops past the rim between its edges.
			if py >= C.RimY and y < C.RimY and vy < 0 and math.abs(x - hx) < C.RimRadius - C.RimThickness then
				made = true
				madeAt = now
				endTime = now + 0.4
			elseif (vy < 0 and y < C.RimY - 10) or y < 0 or x < -5 or x > C.CourtWidth + 5 then
				endTime = now
				table.insert(xs, x)
				table.insert(ys, y)
				break
			end
		elseif now >= endTime then
			break
		end
		table.insert(xs, x)
		table.insert(ys, y)
	end
	return {
		t = t0,
		angle = angle,
		power = power,
		spot = 0,
		made = made,
		madeAt = madeAt,
		touched = touched,
		endTime = endTime,
		points = 0,
		fire = false,
		xs = xs,
		ys = ys,
	}
end

function Sim.newGame(seed: number): Game
	return { spots = Sim.spots(seed), spot = 1, readyAt = 0, score = 0, baskets = 0, streak = 0, onFire = false, shots = {} }
end

-- Takes a shot at round time t. Returns nil if a shot isn't allowed then
-- (a ball is still in the air, the round is over, or the values are bad).
function Sim.shoot(game: Game, t: any, angle: any, power: any): Shot?
	if type(t) ~= "number" or type(angle) ~= "number" or type(power) ~= "number" then
		return nil
	end
	if t ~= t or angle ~= angle or power ~= power then
		return nil
	end
	if t < 0 or t < game.readyAt - 1e-6 or t > C.RoundSeconds or #game.shots >= C.MaxShots then
		return nil
	end
	angle = math.clamp(angle, C.MinAngle, C.MaxAngle)
	power = math.clamp(power, 0, 1)
	local spotIndex = game.spot
	local spot = game.spots[spotIndex]
	local shot = Sim.fly(t, spot.x, spot.y, angle, power, Sim.windAt(spot, t))
	shot.spot = spotIndex
	if shot.made then
		local base = if spot.far then C.FarPoints else C.Points
		shot.points = if game.onFire then base * C.FireMultiplier else base
		game.score += shot.points
		game.baskets += 1
		game.streak += 1
		if game.streak >= C.FireStreak then
			game.onFire = true
		end
		game.spot = spotIndex % #game.spots + 1
	else
		game.streak = 0
		game.onFire = false
	end
	shot.fire = game.onFire
	game.readyAt = shot.endTime
	table.insert(game.shots, shot)
	return shot
end

return Sim
