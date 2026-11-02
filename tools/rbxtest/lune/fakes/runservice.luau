--!nonstrict
-- FakeRunService: IsStudio / IsServer / IsClient / IsRunning and the frame signals.
--
--   Heartbeat, Stepped, PreSimulation, PostSimulation, PreRender, RenderStepped
--       fire once per frame of virtual time while the scheduler advances (frame = 1/60 s).
--       Stepped handlers get (time, dt); the others get (dt). The frame timer only runs while
--       something is connected, so an idle scenario costs nothing.
--
-- Known differences from the engine:
--  * All frame signals fire together, in the order Stepped, PreSimulation, Heartbeat,
--    PostSimulation (the engine interleaves physics between them).
--  * The step is a fixed 1/60 s, never a variable dt; a test that advances 1 s runs 60 frames.
--  * Client-only signals (RenderStepped) exist but are driven the same way.

local Signal = require("./signal")

local FakeRunService = {}
FakeRunService.__index = FakeRunService

local FRAME_SIGNALS = { "Stepped", "PreSimulation", "Heartbeat", "PostSimulation", "PreRender", "RenderStepped" }

function FakeRunService.new(scheduler, options)
	local opts = options or {}
	local self = setmetatable({
		_scheduler = scheduler,
		_studio = opts.isStudio == true,
		_server = opts.isServer ~= false,
		_running = true,
		_signals = {},
		_stop = nil,
	}, FakeRunService)
	for _, name in FRAME_SIGNALS do
		local signal = Signal.new(scheduler, name)
		signal._onConnect = function()
			self:_arm()
		end
		self._signals[name] = signal
		rawset(self, name, signal)
	end
	return self
end

function FakeRunService:_arm()
	if self._stop then
		return
	end
	self._stop = self._scheduler:onFrame(function(dt)
		local anyConnected = false
		for _, name in FRAME_SIGNALS do
			local signal = self._signals[name]
			if signal:Count() > 0 then
				anyConnected = true
				if name == "Stepped" then
					signal:Fire(self._scheduler:elapsed(), dt)
				else
					signal:Fire(dt)
				end
			end
		end
		if not anyConnected and self._stop then
			self._stop()
			self._stop = nil
		end
	end)
end

function FakeRunService:IsStudio()
	return self._studio
end

function FakeRunService:IsServer()
	return self._server
end

function FakeRunService:IsClient()
	return not self._server
end

function FakeRunService:IsRunning()
	return self._running
end

function FakeRunService:IsRunMode()
	return true
end

function FakeRunService:setStudio(value: boolean)
	self._studio = value
end

return FakeRunService
