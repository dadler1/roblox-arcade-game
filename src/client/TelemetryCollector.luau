--!nonstrict
-- Live telemetry P2, the client side (card live-telemetry, docs/cards/live-telemetry.md). A client the server picked for the sample
-- (the player attribute Telemetry: 1 = device report only, 2 = device and perf) sends numbers through the one TelemetryReport
-- remote. An unsampled client sends nothing and counts nothing. The server checks, clamps and logs every report as fixed words; the
-- client never says where it is. Nothing here shows on screen and nothing reads a UserId or a name.
--   * Device report, once: { touch, kb, pad, tv, w, h }.
--   * Perf report, every Config.Telemetry.SampleSeconds: { fps, low, mem }. The cost is one Heartbeat counter (a frame goes into one
--     of a few buckets) and one memory read per window.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Net = require(game.ReplicatedStorage.Shared.Net)
local TelemetryRules = require(game.ReplicatedStorage.Shared.TelemetryRules)

local TelemetryCollector = {}

local function screenSize(): (number, number)
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(0, 0)
	return size.X, size.Y
end

local function deviceReport(): { [string]: any }
	local w, h = screenSize()
	return {
		touch = UserInputService.TouchEnabled,
		kb = UserInputService.KeyboardEnabled,
		pad = UserInputService.GamepadEnabled,
		tv = GuiService:IsTenFootInterface(),
		w = w,
		h = h,
	}
end

function TelemetryCollector.start()
	local player = Players.LocalPlayer
	local started = false

	local function begin()
		if started or not Config.Telemetry.Enabled or not Config.Telemetry.ClientReports then
			return
		end
		local level = player:GetAttribute("Telemetry")
		if level ~= 1 and level ~= 2 then
			return
		end
		started = true
		local remote = Net.event("TelemetryReport")
		-- The one device report waits for a real screen size; with none in ViewportWaitSeconds it is not sent at all.
		local waited = 0
		while not TelemetryRules.viewportReady(screenSize()) do
			if waited >= Config.Telemetry.ViewportWaitSeconds then
				break
			end
			task.wait(0.5)
			waited += 0.5
		end
		if TelemetryRules.viewportReady(screenSize()) then
			remote:FireServer(deviceReport())
		end
		if level < 2 then
			return
		end
		-- The frame counter: one Heartbeat handler, one table write a frame.
		local counts = table.create(#Config.Telemetry.FrameEdgesMs + 1, 0)
		local frames, seconds = 0, 0
		RunService.Heartbeat:Connect(function(dt)
			frames += 1
			seconds += dt
			local bucket = TelemetryRules.frameBucket(dt * 1000)
			counts[bucket] += 1
		end)
		task.spawn(function()
			while player.Parent do
				task.wait(Config.Telemetry.SampleSeconds)
				if frames > 0 and seconds > 0 then
					local fps = frames / seconds
					local low = math.min(fps, TelemetryRules.lowFps(counts) or fps)
					remote:FireServer({ fps = fps, low = low, mem = Stats:GetTotalMemoryUsageMb() })
				end
				frames, seconds = 0, 0
				for i = 1, #counts do
					counts[i] = 0
				end
			end
		end)
	end

	begin()
	player:GetAttributeChangedSignal("Telemetry"):Connect(begin)
end

return TelemetryCollector
