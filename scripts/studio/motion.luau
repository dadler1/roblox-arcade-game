--!nonstrict
-- Motion capture: real frames of the Client view at 10 frames a second or more, for a set time (rig phase P1, R-0054).
-- Run with execute_luau, datamodel_type "Client", DURING a playtest. Edit the CONFIG block and paste the file as the code
-- (loadstring is off in a playtest). MODE "start" begins recording in a background thread and returns at once; MODE "read"
-- waits for the end and returns the frame list; MODE "stop" ends it early.
--
-- How a frame is taken (measured 2026-11-17, docs/studio-gotchas.md "Motion capture"): CaptureService:CaptureScreenshot
-- renders the game view (3D scene and every ScreenGui) and hands the callback an "rbxtemp://N" content id. The engine writes
-- the picture as a PNG to %LOCALAPPDATA%\Roblox\tmp-capture-storage\wob-<studio pid>000<N-offset> (a Luau script cannot read
-- an rbxtemp id back: CreateEditableImageAsync refuses it), so nothing is posted: this script records WHEN each frame
-- completed and its id, and the host collector (`python scripts/rig/motion-collect.py`, or the receiver's /motion/finish
-- route) copies the matching files into reports/<date>/<run>/motion/<beat>/. One call at a time finishes a frame every
-- 133 ms (7.5 fps); requests sent without waiting for the one before overlap and finish every 60 to 70 ms (about 15 fps),
-- so the loop asks every STEP seconds and never waits.
--
-- The call that starts the beat goes in the same message after this call (the beat reaches the game about 1.3 s after the
-- recorder, docs/studio-gotchas.md). The header of the answer carries t0 (epoch ms at the start, the same clock as
-- scripts/studio/filmstrip.luau, so a trace from filmstrip.luau pairs with the frames), the achieved frames per second and
-- the first and last content id, which the collector needs.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "start" -- "start" | "read" | "stop"
local BEAT = "beat" -- a short name, printed in the header
local DURATION = 4.0 -- seconds of recording (start)
local STEP = 0.06 -- seconds between capture requests; they overlap, the achieved rate is in the header (start)
local CLOCK = false -- draw the recording time in the top-left corner: a calibration aid, it alters the frames (start)
local WAIT = 25 -- read: the longest wait for the recording to end, in seconds
-- ----------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CaptureService = game:GetService("CaptureService")
local RunService = game:GetService("RunService")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local STORE = "MotionCapture" -- a client-only StringValue holding the frame list; its attribute Done says the recording ended
local store = RS:FindFirstChild(STORE)

if MODE == "stop" then
	if store then
		store:SetAttribute("Stop", true)
	end
	return "stop asked"
end

if MODE == "read" then
	if not store then
		return "no recording: run MODE start first"
	end
	local waited = 0
	while not store:GetAttribute("Done") and waited < WAIT do
		task.wait(0.25)
		waited += 0.25
	end
	return (if store:GetAttribute("Done") then "" else "# NOT FINISHED (still recording)\n") .. store.Value
end

if store and not store:GetAttribute("Done") then
	return "a recording is still running; call MODE stop or wait"
end
if store then
	store:Destroy()
end
store = Instance.new("StringValue")
store.Name = STORE
store.Parent = RS

local function record()
	local clock0 = os.clock()
	local t0ms = DateTime.now().UnixTimestampMillis
	local function now(): number
		return os.clock() - clock0
	end

	local clockGui, clockLabel, clockConn
	if CLOCK then
		clockGui = Instance.new("ScreenGui")
		clockGui.Name = "MotionClock"
		clockGui.DisplayOrder = 1000
		clockGui.ResetOnSpawn = false
		clockLabel = Instance.new("TextLabel")
		clockLabel.Size = UDim2.fromOffset(190, 34)
		clockLabel.Position = UDim2.fromOffset(200, 4)
		clockLabel.BackgroundColor3 = Color3.new(0, 0, 0)
		clockLabel.TextColor3 = Color3.new(1, 1, 0)
		clockLabel.TextSize = 26
		clockLabel.Font = Enum.Font.Code
		clockLabel.Text = "t=0.000"
		clockLabel.Parent = clockGui
		clockGui.Parent = pg
		clockConn = RunService.RenderStepped:Connect(function()
			clockLabel.Text = ("t=%.3f"):format(now())
		end)
	end

	local frames = {} -- { t = seconds since start at the callback, id = number, requested = seconds at the request }
	local requested = 0
	local inflight = 0
	local lastRequest = -1
	while true do
		local t = now()
		if t >= DURATION or store:GetAttribute("Stop") then
			break
		end
		if t - lastRequest >= STEP then
			lastRequest = t
			requested += 1
			inflight += 1
			local asked = t
			local ok = pcall(function()
				CaptureService:CaptureScreenshot(function(contentId)
					inflight -= 1
					local n = tonumber(string.match(tostring(contentId), "(%d+)$"))
					frames[#frames + 1] = { t = now(), id = n or -1, requested = asked }
				end)
			end)
			if not ok then
				inflight -= 1
			end
		end
		task.wait()
	end
	-- let the requests still in flight finish (each takes under 0.3 s)
	local drain = 0
	while inflight > 0 and drain < 3 do
		task.wait(0.05)
		drain += 0.05
	end
	if clockConn then
		clockConn:Disconnect()
		clockGui:Destroy()
	end

	local count = #frames
	local first = frames[1]
	local last = frames[count]
	local span = if count > 1 then last.t - first.t else 0
	local gaps = {}
	local maxGap = 0
	for i = 2, count do
		local g = frames[i].t - frames[i - 1].t
		maxGap = math.max(maxGap, g)
		gaps[#gaps + 1] = g
	end
	local cam = workspace.CurrentCamera
	local lines = {
		("# motion %s | t0=%d (epoch ms) | seconds=%.2f | requested=%d | frames=%d | fps=%.1f | longest gap %.3f | firstId=%d | lastId=%d | viewport=%dx%d"):format(
			BEAT,
			t0ms,
			now(),
			requested,
			count,
			if span > 0 then (count - 1) / span else 0,
			maxGap,
			if first then first.id else -1,
			if last then last.id else -1,
			cam.ViewportSize.X,
			cam.ViewportSize.Y
		),
	}
	for i, f in frames do
		lines[#lines + 1] = ("f %d t=%.3f id=%d"):format(i, f.t, f.id)
	end
	store.Value = table.concat(lines, "\n")
	store:SetAttribute("Done", true)
end

task.spawn(function()
	local ok, err = pcall(record)
	if not ok then
		store.Value = "# motion error: " .. tostring(err)
		store:SetAttribute("Done", true)
	end
end)
return ("recording %s for %.1f s, a capture request every %.2f s (call MODE read for the frame list)"):format(BEAT, DURATION, STEP)
