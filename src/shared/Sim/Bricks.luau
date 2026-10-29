--!nonstrict
-- Ball physics for Brick Buddies, shared by the server (which owns the real
-- balls and bricks) and the client (which predicts bounces between server
-- updates so balls never visibly jump).
--
-- Brick cells: 0 empty, 1 normal, 2 Multi-Ball, 3 Wide Paddle, 4 Boom Ball.
-- The brick grid changes size per level (see Bricks.layoutFor).

local Config = require(script.Parent.Parent.Config)

local C = Config.BrickBuddies
local PADDLE_HALF_THICK = 1.5
local MAX_ANGLE = math.rad(60)

local Bricks = {}

Bricks.SUBSTEP = 1 / 240
Bricks.EMPTY, Bricks.NORMAL, Bricks.MULTI, Bricks.WIDE, Bricks.BOOM = 0, 1, 2, 3, 4

export type Ball = { pos: Vector2, vel: Vector2 }
export type Layout = { cols: number, rows: number, brickH: number }
export type World = { bricks: { number }, layout: Layout, paddleX: { number }, paddleWidth: number }

-- Few big bricks early on, many small ones later. Levels past the end of the
-- ramp use its last entry.
function Bricks.layoutFor(level: number): Layout
	local ramp = C.LevelLayouts
	local entry = ramp[math.clamp(level, 1, #ramp)]
	return { cols = entry[1], rows = entry[2], brickH = entry[3] }
end

-- The brick cell at a point, if it holds a brick.
function Bricks.brickAt(world: World, x: number, y: number): number?
	local L = world.layout
	if y < C.BrickTop or y >= C.BrickTop + L.rows * L.brickH or x < 0 or x >= C.Width then
		return nil
	end
	local col = math.floor(x / (C.Width / L.cols)) + 1
	local row = math.floor((y - C.BrickTop) / L.brickH) + 1
	local i = (row - 1) * L.cols + col
	return if world.bricks[i] and world.bricks[i] ~= 0 then i else nil
end

-- Centre of a brick cell, in field units.
function Bricks.cellCenter(layout: Layout, i: number): Vector2
	local col = (i - 1) % layout.cols
	local row = (i - 1) // layout.cols
	return Vector2.new((col + 0.5) * C.Width / layout.cols, C.BrickTop + (row + 0.5) * layout.brickH)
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
-- brick (already bounced), "paddle" on a paddle bounce, "fell" if it dropped
-- past the paddles, or nil.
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
	local hit = Bricks.brickAt(world, pos.X, pos.Y - r) or Bricks.brickAt(world, pos.X, pos.Y + r)
	local flipY = hit ~= nil
	if not hit then
		hit = Bricks.brickAt(world, pos.X - r, pos.Y) or Bricks.brickAt(world, pos.X + r, pos.Y)
	end
	if hit then
		ball.vel = if flipY then Vector2.new(vel.X, -vel.Y) else Vector2.new(-vel.X, vel.Y)
		-- Stay at the previous position, outside the brick.
		return "brick", hit
	end

	local event: string? = nil
	if vel.Y > 0 and pos.Y + r >= C.PaddleY - PADDLE_HALF_THICK and pos.Y <= C.PaddleY + PADDLE_HALF_THICK then
		local halfW = world.paddleWidth / 2
		for i = 1, 2 do
			if math.abs(pos.X - world.paddleX[i]) <= halfW + r then
				local offset = math.clamp((pos.X - world.paddleX[i]) / halfW, -1, 1)
				local angle = offset * MAX_ANGLE
				local speed = vel.Magnitude
				vel = Vector2.new(math.sin(angle), -math.cos(angle)) * speed
				pos = Vector2.new(pos.X, C.PaddleY - PADDLE_HALF_THICK - r)
				event = "paddle"
				break
			end
		end
	end

	ball.pos = pos
	ball.vel = vel

	if pos.Y - r > C.Height then
		return "fell", nil
	end
	return event, nil
end

return Bricks
