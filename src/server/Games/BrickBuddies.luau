--!strict
-- Brick Buddies: co-op brick breaking with one shared ball and one shared
-- life. Player 1's paddle stays on the left half, player 2's on the right.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)

local C = Config.BrickBuddies
local SEND_INTERVAL = 1 / 20
local SUBSTEP = 1 / 240
local PADDLE_HALF_THICK = 1.5
local MAX_ANGLE = math.rad(60)
local BRICK_W = C.Width / C.Columns

local BrickBuddies = {}
BrickBuddies.__index = BrickBuddies

function BrickBuddies.new(ctx: any)
	local self = setmetatable({}, BrickBuddies)
	self.ctx = ctx
	self.alive = true
	self.level = 1
	self.levelsCleared = 0
	self.speed = C.StartSpeed
	self.paddleX = { C.Width * 0.25, C.Width * 0.75 }
	self.target = { C.Width * 0.25, C.Width * 0.75 }
	self.bricks = {}
	self.remaining = 0
	self.ball = Vector2.zero
	self.vel = Vector2.zero
	self.launchAt = 0
	self.sendAcc = 0
	return self
end

local function limits(index: number): (number, number)
	local half = C.PaddleWidth / 2
	if index == 1 then
		return half, C.Width / 2 - half
	end
	return C.Width / 2 + half, C.Width - half
end

function BrickBuddies:newLevel()
	local bricks = table.create(C.Columns * C.Rows, 0)
	local count = 0
	while count < 8 do
		count = 0
		for i = 1, C.Columns * C.Rows do
			bricks[i] = if math.random() < C.BrickFill then 1 else 0
			count += bricks[i]
		end
	end
	self.bricks = bricks
	self.remaining = count
	self:resetBall()
	self:sendState()
end

function BrickBuddies:resetBall()
	self.ball = Vector2.new(C.Width / 2, C.PaddleY - 24)
	self.vel = Vector2.zero
	self.launchAt = os.clock() + C.LaunchDelay
end

function BrickBuddies:launch()
	local angle = math.rad(math.random(-35, 35))
	self.vel = Vector2.new(math.sin(angle), -math.cos(angle)) * self.speed
	self.launchAt = 0
end

function BrickBuddies:sendState()
	self.ctx.send(nil, { bricks = self.bricks, level = self.level, cleared = self.levelsCleared })
end

local function brickAt(self: any, x: number, y: number): number?
	if y < C.BrickTop or y >= C.BrickTop + C.Rows * C.BrickHeight or x < 0 or x >= C.Width then
		return nil
	end
	local col = math.floor(x / BRICK_W) + 1
	local row = math.floor((y - C.BrickTop) / C.BrickHeight) + 1
	local i = (row - 1) * C.Columns + col
	return if self.bricks[i] == 1 then i else nil
end

function BrickBuddies:substep(dt: number)
	local r = C.BallRadius
	local pos = self.ball + self.vel * dt
	local vel = self.vel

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
	local hit = brickAt(self, pos.X, pos.Y - r) or brickAt(self, pos.X, pos.Y + r)
	local flipY = hit ~= nil
	if not hit then
		hit = brickAt(self, pos.X - r, pos.Y) or brickAt(self, pos.X + r, pos.Y)
	end
	if hit then
		self.bricks[hit] = 0
		self.remaining -= 1
		if flipY then
			vel = Vector2.new(vel.X, -vel.Y)
		else
			vel = Vector2.new(-vel.X, vel.Y)
		end
		pos = self.ball -- step back out of the brick
		self.ball = pos
		self.vel = vel
		if self.remaining <= 0 then
			self.levelsCleared += 1
			self.level += 1
			self.speed *= C.LevelSpeedUp
			self:newLevel()
		else
			self:sendState()
		end
		return
	end

	if vel.Y > 0 and pos.Y + r >= C.PaddleY - PADDLE_HALF_THICK and pos.Y <= C.PaddleY + PADDLE_HALF_THICK then
		for i = 1, 2 do
			if math.abs(pos.X - self.paddleX[i]) <= C.PaddleWidth / 2 + r then
				local offset = math.clamp((pos.X - self.paddleX[i]) / (C.PaddleWidth / 2), -1, 1)
				local angle = offset * MAX_ANGLE
				local speed = vel.Magnitude
				vel = Vector2.new(math.sin(angle), -math.cos(angle)) * speed
				pos = Vector2.new(pos.X, C.PaddleY - PADDLE_HALF_THICK - r)
				break
			end
		end
	end

	self.ball = pos
	self.vel = vel

	if pos.Y - r > C.Height then
		self:finish({ levelsCleared = self.levelsCleared })
	end
end

function BrickBuddies:update(dt: number)
	for i = 1, 2 do
		local lo, hi = limits(i)
		local diff = math.clamp(self.target[i], lo, hi) - self.paddleX[i]
		local maxMove = C.PaddleSpeed * dt
		self.paddleX[i] += math.clamp(diff, -maxMove, maxMove)
	end

	if self.launchAt > 0 then
		if os.clock() >= self.launchAt then
			self:launch()
		end
	else
		local remaining = dt
		while remaining > 0 and self.alive and self.launchAt == 0 do
			local step = math.min(SUBSTEP, remaining)
			self:substep(step)
			remaining -= step
		end
	end

	self.sendAcc += dt
	if self.sendAcc >= SEND_INTERVAL and self.alive then
		self.sendAcc = 0
		self.ctx.frame({
			bx = self.ball.X,
			by = self.ball.Y,
			vx = self.vel.X,
			vy = self.vel.Y,
			p1 = self.paddleX[1],
			p2 = self.paddleX[2],
			t = workspace:GetServerTimeNow(),
		})
	end
end

function BrickBuddies:start()
	self:newLevel()
	self.conn = RunService.Heartbeat:Connect(function(dt)
		if self.alive then
			self:update(math.min(dt, 0.1))
		end
	end)
end

function BrickBuddies:arcadeInput(index: number, payload: any)
	local x = payload.x
	if type(x) == "number" and x == x then
		local lo, hi = limits(index)
		self.target[index] = math.clamp(x, lo, hi)
	end
end

function BrickBuddies:input(index: number, payload: any)
	if payload.forfeit == true then
		self:leave(index)
	end
end

function BrickBuddies:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
	self.ctx.finish(result)
end

function BrickBuddies:leave(index: number)
	self:finish({ levelsCleared = self.levelsCleared, leaver = index })
end

function BrickBuddies:destroy()
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
end

return BrickBuddies
