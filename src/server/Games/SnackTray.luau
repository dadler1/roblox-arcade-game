--!nonstrict
-- Snack Tray Tilt: co-op tilting (R-0073). Player 1 tilts the tray left and right, player 2 toward and away; each snack must roll into its
-- hole. The pair shares 3 lives (a snack that rolls off the edge costs one) and is paid for each tray served. The server runs the whole
-- round with Shared.Sim.TrayTilt on a fixed step and decides every fit, fall and clear; clients send a tilt (-1, 0 or 1) and nothing else.
-- A lone player plays practice: a gentle helper steers the other axis (Sim.helper), and StationService pays half from the CoopPractice key.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.TrayTilt)

local C = Config.SnackTray

local SnackTray = {}
SnackTray.__index = SnackTray

function SnackTray.new(ctx: any)
	local self = setmetatable({}, SnackTray)
	self.ctx = ctx
	self.alive = true
	self.seed = ctx.seed or 1
	self.sim = Sim.new(self.seed)
	self.practice = #(ctx.players or {}) == 1
	self.startAt = 0
	self.acc = 0
	self.sendAcc = 0
	self.botAcc = 0
	self.lastInput = 0
	return self
end

function SnackTray:sendFrame()
	self.ctx.frame({ s = Sim.pack(self.sim), t = workspace:GetServerTimeNow() })
end

function SnackTray:sendState(extra: { [string]: any }?)
	local data = { tray = self.sim.tray, trays = self.sim.trays, lives = self.sim.lives }
	if extra then
		for k, v in extra do
			data[k] = v
		end
	end
	self.ctx.send(nil, data)
end

function SnackTray:start()
	self.startAt = os.clock() + C.IntroSeconds
	self.lastInput = self.startAt
	self.ctx.send(nil, {
		seed = self.seed,
		startAt = workspace:GetServerTimeNow() + C.IntroSeconds,
		practice = self.practice,
		tray = 0,
		trays = 0,
		lives = self.sim.lives,
	})
	self.conn = RunService.Heartbeat:Connect(function(dt)
		if self.alive then
			self:update(math.min(dt, 0.1))
		end
	end)
end

-- Handles the events of one step: they go to the clients in one message, and an "over" ends the round.
function SnackTray:handle(events: { { any } })
	if #events == 0 then
		return
	end
	local fits, fell, cleared = {}, {}, false
	for _, e in events do
		if e[1] == "fit" then
			table.insert(fits, e[2])
		elseif e[1] == "fell" then
			table.insert(fell, e[2])
		elseif e[1] == "cleared" then
			cleared = true
		end
	end
	self:sendState({ fits = fits, fell = fell, cleared = cleared })
	self:sendFrame()
	if self.sim.over or (cleared and self.sim.trays >= C.MaxTrays) then
		self:finish({ trays = self.sim.trays })
	end
end

function SnackTray:update(dt: number)
	local now = os.clock()
	if now < self.startAt then
		return
	end
	-- practice: the helper moves the partner's axis a few times a second
	if self.practice then
		self.botAcc += dt
		if self.botAcc >= C.Bot.Every then
			self.botAcc = 0
			Sim.setTilt(self.sim, 2, Sim.helper(self.sim, 2))
		end
	end
	self.acc += dt
	while self.acc >= C.Step and self.alive do
		self.acc -= C.Step
		self:handle(Sim.step(self.sim, C.Step))
	end
	if not self.alive then
		return
	end
	self.sendAcc += dt
	if self.sendAcc >= C.SendEvery then
		self.sendAcc = 0
		self:sendFrame()
	end
	-- nobody tilting for a long time ends the round (what has been served is paid), so a parked table does not run for ever
	if now - self.lastInput > C.IdleEndSeconds or now - self.startAt > C.MaxSeconds then
		self:finish({ trays = self.sim.trays })
	end
end

-- A tilt. Returns true when it pressed a direction (a change to -1 or 1): StationService counts these for the co-op idle gate.
-- A release, the same tilt again, or a tilt before the round began changes nothing that counts. Practice: seat 2 is the helper's.
function SnackTray:arcadeInput(index: number, payload: any): boolean
	if not self.alive or type(payload) ~= "table" or os.clock() < self.startAt then
		return false
	end
	if self.practice and index ~= 1 then
		return false
	end
	local dir = payload.dir
	if Sim.setTilt(self.sim, index, dir) then
		self.lastInput = os.clock()
		return dir ~= 0
	end
	return false
end

function SnackTray:input(index: number, payload: any): boolean
	if type(payload) == "table" and payload.forfeit == true then
		self:leave(index)
	end
	return false
end

function SnackTray:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
	self.ctx.finish(result)
end

function SnackTray:leave(index: number)
	self:finish({ trays = self.sim.trays, leaver = index })
end

function SnackTray:destroy()
	self.alive = false
	if self.conn then
		self.conn:Disconnect()
	end
end

return SnackTray
