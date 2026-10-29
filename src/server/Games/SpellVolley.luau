--!strict
-- Spell Volley: two wizards return a lightning orb. Player 1 is on the left.
-- The server owns the orb and caps how fast each wizard can move; clients
-- send the position they want their wizard at.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)

local C = Config.SpellVolley
local SEND_INTERVAL = 1 / 20
local SUBSTEP = 1 / 240
local PADDLE_HALF_THICK = 1.5
local MAX_ANGLE = math.rad(55)

local SpellVolley = {}
SpellVolley.__index = SpellVolley

function SpellVolley.new(ctx: any)
	local self = setmetatable({}, SpellVolley)
	self.ctx = ctx
	self.alive = true
	self.scores = { 0, 0 }
	self.paddleY = { C.Height / 2, C.Height / 2 }
	self.target = { C.Height / 2, C.Height / 2 }
	self.paddleX = { C.PaddleInset, C.Width - C.PaddleInset }
	self.server = 1
	self.ball = Vector2.new(C.Width / 2, C.Height / 2)
	self.vel = Vector2.zero
	self.speed = C.StartSpeed
	self.serveAt = 0
	self.sendAcc = 0
	return self
end

function SpellVolley:serve()
	self.ball = Vector2.new(C.Width / 2, C.Height / 2)
	self.vel = Vector2.zero
	self.speed = C.StartSpeed
	self.serveAt = os.clock() + C.ServeDelay
end

function SpellVolley:launch()
	-- The serving player sends the orb toward their opponent.
	local dirX = if self.server == 1 then 1 else -1
	local angle = math.rad(math.random(-30, 30))
	self.vel = Vector2.new(math.cos(angle) * dirX, math.sin(angle)) * self.speed
	self.serveAt = 0
end

function SpellVolley:sendState()
	self.ctx.send(nil, { scores = self.scores, server = self.server })
end

function SpellVolley:point(scorer: number)
	self.scores[scorer] += 1
	self:sendState()
	if self.scores[scorer] >= C.PointsToWin then
		self:finish({ winner = scorer })
		return
	end
	self.server = 3 - self.server
	self:serve()
end

function SpellVolley:substep(dt: number)
	local r = C.BallRadius
	local pos = self.ball + self.vel * dt
	local vel = self.vel

	if pos.Y - r < 0 then
		pos = Vector2.new(pos.X, r)
		vel = Vector2.new(vel.X, math.abs(vel.Y))
	elseif pos.Y + r > C.Height then
		pos = Vector2.new(pos.X, C.Height - r)
		vel = Vector2.new(vel.X, -math.abs(vel.Y))
	end

	for i = 1, 2 do
		local px = self.paddleX[i]
		local movingToward = if i == 1 then vel.X < 0 else vel.X > 0
		local faceX = if i == 1 then px + PADDLE_HALF_THICK else px - PADDLE_HALF_THICK
		local touching = if i == 1 then pos.X - r <= faceX and pos.X >= px - PADDLE_HALF_THICK else pos.X + r >= faceX and pos.X <= px + PADDLE_HALF_THICK
		if movingToward and touching and math.abs(pos.Y - self.paddleY[i]) <= C.PaddleHeight / 2 + r then
			self.speed *= C.SpeedUpPerReturn
			local offset = math.clamp((pos.Y - self.paddleY[i]) / (C.PaddleHeight / 2), -1, 1)
			local angle = offset * MAX_ANGLE
			local dirX = if i == 1 then 1 else -1
			vel = Vector2.new(math.cos(angle) * dirX, math.sin(angle)) * self.speed
			pos = Vector2.new(if i == 1 then faceX + r else faceX - r, pos.Y)
		end
	end

	self.ball = pos
	self.vel = vel

	if pos.X < -r then
		self:point(2)
	elseif pos.X > C.Width + r then
		self:point(1)
	end
end

function SpellVolley:update(dt: number)
	for i = 1, 2 do
		local diff = self.target[i] - self.paddleY[i]
		local maxMove = C.PaddleSpeed * dt
		self.paddleY[i] += math.clamp(diff, -maxMove, maxMove)
	end

	if self.serveAt > 0 then
		if os.clock() >= self.serveAt then
			self:launch()
		end
	else
		local remaining = dt
		while remaining > 0 and self.alive and self.serveAt == 0 do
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
			p1 = self.paddleY[1],
			p2 = self.paddleY[2],
			t = workspace:GetServerTimeNow(),
		})
	end
end

function SpellVolley:start()
	self:sendState()
	self:serve()
	self.conn = RunService.Heartbeat:Connect(function(dt)
		if self.alive then
			self:update(math.min(dt, 0.1))
		end
	end)
end

function SpellVolley:arcadeInput(index: number, payload: any)
	local y = payload.y
	if type(y) == "number" and y == y then
		local half = C.PaddleHeight / 2
		self.target[index] = math.clamp(y, half, C.Height - half)
	end
end

function SpellVolley:input(index: number, payload: any)
	if payload.forfeit == true then
		self:finish({ winner = 3 - index, forfeit = true })
	end
end

function SpellVolley:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
	self.ctx.finish(result)
end

function SpellVolley:leave(index: number)
	self:finish({ winner = 3 - index, forfeit = true })
end

function SpellVolley:destroy()
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
end

return SpellVolley
