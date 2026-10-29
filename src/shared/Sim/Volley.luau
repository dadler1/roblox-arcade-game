--!strict
-- Ball physics for Bagel Tennis, shared by the server (which owns the real
-- ball) and the client (which predicts bounces between server updates so
-- the ball never visibly jumps).

local Config = require(script.Parent.Parent.Config)

local C = Config.SpellVolley
local PADDLE_HALF_THICK = 1.5
local MAX_ANGLE = math.rad(55)

local Volley = {}

Volley.SUBSTEP = 1 / 240

export type Ball = { pos: Vector2, vel: Vector2, speed: number }

export type OnBounce = (kind: string) -> () -- "paddle" or "wall"

-- Advances the ball by dt (keep dt small; see SUBSTEP). Returns the scoring
-- player (1 or 2) if the ball left the court. `onBounce` is told about each
-- bounce (the client uses it for sounds).
function Volley.substep(ball: Ball, dt: number, paddleY: { number }, onBounce: OnBounce?): number?
	local r = C.BallRadius
	local pos = ball.pos + ball.vel * dt
	local vel = ball.vel

	if pos.Y - r < 0 then
		pos = Vector2.new(pos.X, r)
		vel = Vector2.new(vel.X, math.abs(vel.Y))
		if onBounce and ball.vel.Y < 0 then
			onBounce("wall")
		end
	elseif pos.Y + r > C.Height then
		pos = Vector2.new(pos.X, C.Height - r)
		vel = Vector2.new(vel.X, -math.abs(vel.Y))
		if onBounce and ball.vel.Y > 0 then
			onBounce("wall")
		end
	end

	for i = 1, 2 do
		local px = if i == 1 then C.PaddleInset else C.Width - C.PaddleInset
		local movingToward = if i == 1 then vel.X < 0 else vel.X > 0
		local faceX = if i == 1 then px + PADDLE_HALF_THICK else px - PADDLE_HALF_THICK
		local touching = if i == 1
			then pos.X - r <= faceX and pos.X >= px - PADDLE_HALF_THICK
			else pos.X + r >= faceX and pos.X <= px + PADDLE_HALF_THICK
		if movingToward and touching and math.abs(pos.Y - paddleY[i]) <= C.PaddleHeight / 2 + r then
			ball.speed *= C.SpeedUpPerReturn
			local offset = math.clamp((pos.Y - paddleY[i]) / (C.PaddleHeight / 2), -1, 1)
			local angle = offset * MAX_ANGLE
			local dirX = if i == 1 then 1 else -1
			vel = Vector2.new(math.cos(angle) * dirX, math.sin(angle)) * ball.speed
			pos = Vector2.new(if i == 1 then faceX + r else faceX - r, pos.Y)
			if onBounce then
				onBounce("paddle")
			end
		end
	end

	ball.pos = pos
	ball.vel = vel

	if pos.X < -r then
		return 2
	elseif pos.X > C.Width + r then
		return 1
	end
	return nil
end

-- Advances the ball by dt in substeps. Stops early if a point is scored.
function Volley.advance(ball: Ball, dt: number, paddleY: { number }, onBounce: OnBounce?): number?
	local remaining = dt
	while remaining > 0 do
		local step = math.min(Volley.SUBSTEP, remaining)
		local scorer = Volley.substep(ball, step, paddleY, onBounce)
		if scorer then
			return scorer
		end
		remaining -= step
	end
	return nil
end

return Volley
