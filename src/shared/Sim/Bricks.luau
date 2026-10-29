--!strict
-- Ball physics for Brick Buddies, shared by the server (which owns the real
-- balls and bricks) and the client (which predicts bounces between server
-- updates so balls never visibly jump).
--
-- Brick cells: 0 empty, 1 normal, 2 Multi-Ball, 3 Wide Paddle, 4 Boom Ball.

local Config = require(script.Parent.Parent.Config)

local C = Config.BrickBuddies
local PADDLE_HALF_THICK = 1.5
local MAX_ANGLE = math.rad(60)
local BRICK_W = C.Width / C.Columns

local Bricks = {}

Bricks.SUBSTEP = 1 / 240
Bricks.EMPTY, Bricks.NORMAL, Bricks.MULTI, Bricks.WIDE, Bricks.BOOM = 0, 1, 2, 3, 4

export type Ball = { pos: Vector2, vel: Vector2 }
export type World = { bricks: { number }, paddleX: { number }, paddleWidth: number }

-- The brick cell at a point, if it holds a brick.
function Bricks.brickAt(bricks: { number }, x: number, y: number): number?
	if y < C.BrickTop or y >= C.BrickTop + C.Rows * C.BrickHeight or x < 0 or x >= C.Width then
		return nil
	end
	local col = math.floor(x / BRICK_W) + 1
	local row = math.floor((y - C.BrickTop) / C.BrickHeight) + 1
	local i = (row - 1) * C.Columns + col
	return if bricks[i] ~= 0 then i else nil
end

-- Paddle centre limits for a player's half at a given paddle width.
function Bricks.limits(index: number, width: number): (number, number)
	local half = width / 2
	if index == 1 then
		return half, C.Width / 2 - half
	end
	return C.Width / 2 + half, C.Width - half
end

-- Advances one ball by a small dt. Returns "brick", cellIndex if it hit a
-- brick (already bounced), "fell" if it dropped past the paddles, or nil.
function Bricks.substep(ball: Ball, dt: number, world: World): (string?, number?)
	local r = C.BallRadius
	local pos = ball.pos + ball.vel * dt
	local vel = ball.vel

	if pos.X - r < 0 then
		pos = Vector2.new(r, pos.Y)
		vel = Vector2.new(math.abs(vel.X), vel.Y)
	elseif pos.X + r > C.Width then
		pos = Vector2.new(C.Width - r, pos.Y)
		vel = Vector2.new(-math.abs(vel.X), vel.Y)
	end
	if pos.Y - r < 0 then
		pos = Vector2.new(pos.X, r)
		vel = Vector2.new(vel.X, math.abs(vel.Y))
	end

	-- Bricks: test the ball's four edge points; vertical hits flip Y.
	local hit = Bricks.brickAt(world.bricks, pos.X, pos.Y - r) or Bricks.brickAt(world.bricks, pos.X, pos.Y + r)
	local flipY = hit ~= nil
	if not hit then
		hit = Bricks.brickAt(world.bricks, pos.X - r, pos.Y) or Bricks.brickAt(world.bricks, pos.X + r, pos.Y)
	end
	if hit then
		ball.vel = if flipY then Vector2.new(vel.X, -vel.Y) else Vector2.new(-vel.X, vel.Y)
		-- Stay at the previous position, outside the brick.
		return "brick", hit
	end

	if vel.Y > 0 and pos.Y + r >= C.PaddleY - PADDLE_HALF_THICK and pos.Y <= C.PaddleY + PADDLE_HALF_THICK then
		local halfW = world.paddleWidth / 2
		for i = 1, 2 do
			if math.abs(pos.X - world.paddleX[i]) <= halfW + r then
				local offset = math.clamp((pos.X - world.paddleX[i]) / halfW, -1, 1)
				local angle = offset * MAX_ANGLE
				local speed = vel.Magnitude
				vel = Vector2.new(math.sin(angle), -math.cos(angle)) * speed
				pos = Vector2.new(pos.X, C.PaddleY - PADDLE_HALF_THICK - r)
				break
			end
		end
	end

	ball.pos = pos
	ball.vel = vel

	if pos.Y - r > C.Height then
		return "fell", nil
	end
	return nil, nil
end

return Bricks
