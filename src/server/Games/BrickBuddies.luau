--!nonstrict
-- Brick Buddies: co-op brick breaking with one shared life. Player 1's
-- paddle stays on the left half, player 2's on the right. Special bricks add
-- balls, widen both paddles, or charge a ball to explode on its next hit.
-- The shared life is lost when the last ball falls.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.Bricks)

local C = Config.BrickBuddies
local SEND_INTERVAL = 1 / 30
local SPECIALS = { Sim.MULTI, Sim.WIDE, Sim.BOOM }

type Ball = { id: number, pos: Vector2, vel: Vector2, charged: boolean }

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
	self.bricks = {} :: { number }
	self.layout = Sim.layoutFor(1)
	self.lastExplosion = nil :: number?
	self.remaining = 0
	self.balls = {} :: { Ball }
	self.nextBallId = 0
	self.wideUntil = 0
	self.launchAt = 0
	self.sendAcc = 0
	return self
end

function BrickBuddies:paddleWidth(): number
	return if os.clock() < self.wideUntil then C.PaddleWidth * C.WideMultiplier else C.PaddleWidth
end

function BrickBuddies:addBall(pos: Vector2, vel: Vector2): Ball
	self.nextBallId += 1
	local ball = { id = self.nextBallId, pos = pos, vel = vel, charged = false }
	table.insert(self.balls, ball)
	return ball
end

function BrickBuddies:newLevel()
	self.layout = Sim.layoutFor(self.level)
	local total = self.layout.cols * self.layout.rows
	local fill = if self.level == 1 then 1 else C.BrickFill
	local bricks = table.create(total, 0)
	local filled = {}
	while #filled < math.min(8, total) do
		filled = {}
		for i = 1, total do
			bricks[i] = if math.random() < fill then Sim.NORMAL else Sim.EMPTY
			if bricks[i] ~= Sim.EMPTY then
				table.insert(filled, i)
			end
		end
	end
	-- Turn 1-2 random bricks into special bricks.
	for _ = 1, math.random(C.SpecialBricksMin, C.SpecialBricksMax) do
		local pick = table.remove(filled, math.random(1, #filled))
		bricks[pick] = SPECIALS[math.random(1, #SPECIALS)]
	end
	self.bricks = bricks
	self.remaining = 0
	for _, v in bricks do
		if v ~= Sim.EMPTY then
			self.remaining += 1
		end
	end
	self.wideUntil = 0
	self.balls = {}
	self:addBall(Vector2.new(C.Width / 2, C.PaddleY - 24), Vector2.zero)
	self.launchAt = os.clock() + C.LaunchDelay
	self:sendState()
end

function BrickBuddies:launch()
	local angle = math.rad(math.random(-35, 35))
	for _, ball in self.balls do
		ball.vel = Vector2.new(math.sin(angle), -math.cos(angle)) * self.speed
	end
	self.launchAt = 0
end

function BrickBuddies:sendState()
	self.ctx.send(nil, {
		bricks = self.bricks,
		layout = self.layout,
		level = self.level,
		cleared = self.levelsCleared,
		explosion = self.lastExplosion,
	})
	self.lastExplosion = nil
end

function BrickBuddies:cellCenter(i: number): Vector2
	return Sim.cellCenter(self.layout, i)
end

-- Breaks one brick and applies its effect. `ball` is the ball that broke
-- it, or nil when an explosion did. Explosions don't chain.
function BrickBuddies:breakBrick(i: number, ball: Ball?)
	local kind = self.bricks[i]
	if kind == Sim.EMPTY then
		return
	end
	self.bricks[i] = Sim.EMPTY
	self.remaining -= 1
	if kind == Sim.MULTI then
		local base = if ball then ball.vel else Vector2.new(0, -self.speed)
		local speed = math.max(base.Magnitude, self.speed)
		local dir = if base.Magnitude > 0 then base.Unit else Vector2.new(0, -1)
		for _, deg in { -30, 30 } do
			local a = math.rad(deg)
			local rotated = Vector2.new(dir.X * math.cos(a) - dir.Y * math.sin(a), dir.X * math.sin(a) + dir.Y * math.cos(a))
			self:addBall(self:cellCenter(i), rotated * speed)
		end
	elseif kind == Sim.WIDE then
		self.wideUntil = math.max(self.wideUntil, os.clock()) + C.WideSeconds
	elseif kind == Sim.BOOM and ball then
		ball.charged = true
	end
end

function BrickBuddies:explode(center: number)
	local L = self.layout
	local col = (center - 1) % L.cols
	local row = (center - 1) // L.cols
	self.lastExplosion = center
	for dr = -1, 1 do
		for dc = -1, 1 do
			local r, c = row + dr, col + dc
			if r >= 0 and r < L.rows and c >= 0 and c < L.cols then
				self:breakBrick(r * L.cols + c + 1, nil)
			end
		end
	end
end

function BrickBuddies:onBrickHit(ball: Ball, i: number)
	if ball.charged then
		ball.charged = false
		self:breakBrick(i, nil)
		self:explode(i)
	else
		self:breakBrick(i, ball)
	end
	if self.remaining <= 0 then
		self.levelsCleared += 1
		self.level += 1
		self.speed *= C.LevelSpeedUp
		self:newLevel()
	else
		self:sendState()
	end
end

function BrickBuddies:simulate(dt: number)
	local remaining = dt
	while remaining > 0 and self.alive and self.launchAt == 0 do
		local step = math.min(Sim.SUBSTEP, remaining)
		remaining -= step
		local world = { bricks = self.bricks, layout = self.layout, paddleX = self.paddleX, paddleWidth = self:paddleWidth() }
		local n = #self.balls
		for k = n, 1, -1 do
			local ball = self.balls[k]
			local event, cell = Sim.substep(ball :: any, step, world)
			if event == "brick" then
				local levelBefore = self.level
				self:onBrickHit(ball, cell :: number)
				if self.level ~= levelBefore then
					return -- new level: balls were reset
				end
			elseif event == "fell" then
				table.remove(self.balls, k)
			end
		end
		if #self.balls == 0 then
			self:finish({ levelsCleared = self.levelsCleared })
			return
		end
	end
end

function BrickBuddies:sendFrame()
	local balls = {}
	for _, b in self.balls do
		table.insert(balls, { b.id, b.pos.X, b.pos.Y, b.vel.X, b.vel.Y, b.charged })
	end
	self.ctx.frame({
		balls = balls,
		p1 = self.paddleX[1],
		p2 = self.paddleX[2],
		w = self:paddleWidth(),
		t = workspace:GetServerTimeNow(),
	})
end

function BrickBuddies:update(dt: number)
	local width = self:paddleWidth()
	for i = 1, 2 do
		local lo, hi = Sim.limits(i, width)
		local diff = math.clamp(self.target[i], lo, hi) - self.paddleX[i]
		local maxMove = C.PaddleSpeed * dt
		self.paddleX[i] = math.clamp(self.paddleX[i] + math.clamp(diff, -maxMove, maxMove), lo, hi)
	end

	if self.launchAt > 0 then
		if os.clock() >= self.launchAt then
			self:launch()
			self:sendFrame()
		end
	else
		self:simulate(dt)
	end

	self.sendAcc += dt
	if self.sendAcc >= SEND_INTERVAL and self.alive then
		self.sendAcc = 0
		self:sendFrame()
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

-- Returns true when the paddle target moved: StationService counts these as the player's valid inputs (the co-op idle gate).
function BrickBuddies:arcadeInput(index: number, payload: any): boolean
	local x = payload.x
	if type(x) == "number" and x == x and self.target[index] ~= nil then
		local target = math.clamp(x, 0, C.Width)
		local moved = target ~= self.target[index]
		self.target[index] = target
		return moved
	end
	return false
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
