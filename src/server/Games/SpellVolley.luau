--!nonstrict
-- Bagel Tennis (internal id SpellVolley): two paddles return a bagel.
-- Player 1 is on the left. The server owns the bagel and caps how fast each
-- paddle can move; clients send the position they want their paddle at.
-- Ball physics live in Shared.Sim.Volley so clients can predict bounces.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Volley = require(Shared.Sim.Volley)

local C = Config.SpellVolley
local SEND_INTERVAL = 1 / 30

local SpellVolley = {}
SpellVolley.__index = SpellVolley

function SpellVolley.new(ctx: any)
	local self = setmetatable({}, SpellVolley)
	self.ctx = ctx
	self.alive = true
	self.scores = { 0, 0 }
	self.paddleY = { C.Height / 2, C.Height / 2 }
	self.target = { C.Height / 2, C.Height / 2 }
	self.server = 1
	self.ball = { pos = Vector2.new(C.Width / 2, C.Height / 2), vel = Vector2.zero, speed = C.StartSpeed } :: Volley.Ball
	self.serveAt = 0
	self.sendAcc = 0
	return self
end

-- Match state for the board above the table (StationService ctx.publish); a fake ctx in tests may not have it.
function SpellVolley:publish(data: { [string]: any })
	if self.ctx.publish then
		self.ctx.publish(data)
	end
end

function SpellVolley:serve()
	self:publish({ Phase = "serve" })
	self.ball = { pos = Vector2.new(C.Width / 2, C.Height / 2), vel = Vector2.zero, speed = C.StartSpeed }
	self.serveAt = os.clock() + C.ServeDelay
end

function SpellVolley:launch()
	-- The serving player sends the bagel toward their opponent.
	local dirX = if self.server == 1 then 1 else -1
	local angle = math.rad(math.random(-30, 30))
	self.ball.vel = Vector2.new(math.cos(angle) * dirX, math.sin(angle)) * self.ball.speed
	self.serveAt = 0
	self:publish({ Phase = "rally" })
end

function SpellVolley:sendState()
	self.ctx.send(nil, { scores = self.scores, server = self.server })
	self:publish({ Score1 = self.scores[1], Score2 = self.scores[2] })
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

function SpellVolley:sendFrame()
	local b = self.ball
	self.ctx.frame({
		bx = b.pos.X,
		by = b.pos.Y,
		vx = b.vel.X,
		vy = b.vel.Y,
		sp = b.speed,
		p1 = self.paddleY[1],
		p2 = self.paddleY[2],
		t = workspace:GetServerTimeNow(),
	})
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
			self:sendFrame() -- tell clients right away so the serve starts smoothly
		end
	else
		local scorer = Volley.advance(self.ball, dt, self.paddleY)
		if scorer then
			self:point(scorer)
			if self.alive then
				self:sendFrame()
			end
		end
	end

	self.sendAcc += dt
	if self.sendAcc >= SEND_INTERVAL and self.alive then
		self.sendAcc = 0
		self:sendFrame()
	end
end

function SpellVolley:start()
	local players = self.ctx.players or {}
	local function nameOf(i: number): string
		local p = players[i]
		return if p and p.DisplayName then p.DisplayName else ""
	end
	self:publish({ Name1 = nameOf(1), Name2 = nameOf(2), Goal = C.PointsToWin, Winner = 0, Forfeit = false })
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
