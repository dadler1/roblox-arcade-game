--!nonstrict
-- Filmstrip: a text trace of one motion beat, sampled at a fixed step, to read next to screenshots.
-- Run with execute_luau, datamodel_type "Client", DURING a playtest. Edit the CONFIG block and paste the file as the code
-- (loadstring is off in a playtest, so there is no loader). MODE "start" begins recording in a background thread and
-- returns at once; MODE "read" returns the finished trace (it waits for the recording to end, at most WAIT seconds).
--
-- Why two calls: execute_luau and screen_capture do not overlap. While a call is running, the capture requests sent
-- with it wait and time out (measured 2026-11-14), so a trace that blocked for its duration would leave no room for
-- the screenshots. The recorder therefore runs in its own thread and the screenshots are taken in between:
--   1. one message: [Server execute_luau that starts the beat is sent AFTER the start call], [this file, MODE "start"],
--      [the beat], then N x screen_capture (each takes 0.4 to 0.7 s, measured)
--   2. this file, MODE "read": the trace text
-- Each screen_capture result is a JPG whose file name ends in its capture time in epoch milliseconds
-- (mcp-Roblox_Studio-blob-<epochMs>-<id>.jpg). The trace header carries `t0` in the same clock, so
-- scripts/studio/filmstrip-sheet.mjs pairs each screenshot with the sample nearest in time. Nothing is read off the screen.
-- Details, the measured rates and the example are in docs/testing.md ("Filmstrips") and docs/studio-gotchas.md.
--
-- A trace line starts with t (seconds since the start). After it come only the fields that changed since the line before
-- (the first line has all): cam=x,y,z yaw= pit= (degrees) fov= type= subj=, and ui: Name@x,y wxh (Name=- when absent or
-- hidden) for the elements named in UI (a ScreenGui name follows its first GuiObject child, such as a window). A sample with nothing new prints no line: the last values hold. After the lines
-- come the events with their time: +gui/-gui (a ScreenGui switched on or off), +snd/-snd (a Sound started or stopped:
-- name, volume, time position), +anim/-anim (a track started or stopped on the avatars near the camera, with its time
-- position).

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "start" -- "start" | "read" | "stop"
local BEAT = "beat" -- a short name, printed in the header
local DURATION = 4.0 -- seconds of trace (start)
local STEP = 0.1 -- seconds between samples; the header prints the achieved step (start)
local UI = {} -- names of GuiObjects to follow, e.g. { "Toast", "GamePanel" }; the first match by Name under PlayerGui (start)
local AVATAR_RADIUS = 80 -- studs from the camera at the start; avatars (Humanoid or AnimationController) within it (start)
local MAX_AVATARS = 4 -- the nearest ones only (start)
local LOG_SOUNDS = true -- Sounds that start playing, with volume and position (start)
local CLOCK = false -- draw the trace time in the top-left corner: a calibration aid, it alters the screenshots (start)
local WAIT = 20 -- read: the longest wait for the recording to end, in seconds
-- ----------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local STORE = "FilmstripTrace" -- a client-only StringValue holding the trace; its attribute Done says the recording ended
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
	local function r1(n: number): string
		return ("%.1f"):format(n)
	end
	local function vec(v: Vector3): string
		return r1(v.X) .. "," .. r1(v.Y) .. "," .. r1(v.Z)
	end

	local cam = workspace.CurrentCamera
	local clock0 = os.clock()
	local t0ms = DateTime.now().UnixTimestampMillis
	local function now(): number
		return os.clock() - clock0
	end

	local lines = {}
	local events = {}
	local function event(text: string)
		events[#events + 1] = ("@%.2f %s"):format(now(), text)
	end

	-- Sounds: the ones already playing, then every one that starts while we watch.
	local connections = {}
	local function watchSound(s: Sound)
		local function report(started: boolean)
			event(("%s%s vol=%.2f at=%.2f"):format(if started then "+snd " else "-snd ", s.Name, s.Volume, s.TimePosition))
		end
		if s.IsPlaying then
			report(true)
		end
		connections[#connections + 1] = s:GetPropertyChangedSignal("IsPlaying"):Connect(function()
			report(s.IsPlaying)
		end)
	end
	if LOG_SOUNDS then
		for _, root in { workspace, SoundService, pg } do
			for _, d in root:GetDescendants() do
				if d:IsA("Sound") then
					watchSound(d)
				end
			end
			connections[#connections + 1] = root.DescendantAdded:Connect(function(d)
				if d:IsA("Sound") then
					watchSound(d)
				end
			end)
		end
	end

	-- Avatars: the nearest models that can animate.
	local avatars = {}
	do
		local found = {}
		local seen = {}
		for _, d in workspace:GetDescendants() do
			if (d:IsA("Humanoid") or d:IsA("AnimationController")) and d.Parent and not seen[d.Parent] then
				local model = d.Parent
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
				local animator = d:FindFirstChildWhichIsA("Animator")
				if root and animator then
					local dist = (root.Position - cam.CFrame.Position).Magnitude
					if dist <= AVATAR_RADIUS then
						seen[model] = true
						found[#found + 1] = { name = model.Name, animator = animator, dist = dist }
					end
				end
			end
		end
		table.sort(found, function(a, b)
			return a.dist < b.dist
		end)
		for i = 1, math.min(MAX_AVATARS, #found) do
			avatars[i] = found[i]
		end
	end

	local function visible(o: GuiObject): boolean
		local p = o :: Instance?
		while p and p ~= pg do
			if p:IsA("GuiObject") and not p.Visible then
				return false
			end
			if p:IsA("LayerCollector") and not p.Enabled then
				return false
			end
			p = p.Parent
		end
		return true
	end

	local function guiSet(): { [string]: boolean }
		local set = {}
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "FilmstripClock" then
				set[g.Name] = true
			end
		end
		return set
	end
	local lastGuis = guiSet()
	local initial = {}
	for name in lastGuis do
		initial[#initial + 1] = name
	end
	table.sort(initial)

	local clockLabel, clockGui
	if CLOCK then
		clockGui = Instance.new("ScreenGui")
		clockGui.Name = "FilmstripClock"
		clockGui.DisplayOrder = 1000
		clockGui.ResetOnSpawn = false
		clockLabel = Instance.new("TextLabel")
		clockLabel.Size = UDim2.fromOffset(190, 34)
		clockLabel.Position = UDim2.fromOffset(300, 4)
		clockLabel.BackgroundColor3 = Color3.new(0, 0, 0)
		clockLabel.TextColor3 = Color3.new(1, 1, 0)
		clockLabel.TextSize = 26
		clockLabel.Font = Enum.Font.Code
		clockLabel.Text = "t=0.000"
		clockLabel.Parent = clockGui
		clockGui.Parent = pg
	end
	local clockConn
	if CLOCK then
		clockConn = RunService.RenderStepped:Connect(function()
			clockLabel.Text = ("t=%.3f"):format(now())
		end)
	end

	local prev = {}
	local playing = {}
	local samples = 0
	local lastStamp = 0
	local worst = 0
	local maxGap = 0
	while true do
		local t = now()
		cam = workspace.CurrentCamera
		if samples > 0 then
			worst = math.max(worst, t - lastStamp - STEP)
			maxGap = math.max(maxGap, t - lastStamp)
		end
		lastStamp = t
		local subject = cam.CameraSubject
		local lv = cam.CFrame.LookVector
		-- a field is printed only when it differs from the line before (the first sample prints all of them)
		local fields = {
			cam = vec(cam.CFrame.Position),
			yaw = ("%d"):format(math.deg(math.atan2(-lv.X, -lv.Z))),
			pit = ("%d"):format(math.deg(math.asin(math.clamp(lv.Y, -1, 1)))),
			fov = r1(cam.FieldOfView),
			type = cam.CameraType.Name,
			subj = if subject then subject.ClassName .. ":" .. (subject.Parent and subject.Parent.Name or subject.Name) else "nil",
		}
		local parts = { ("t=%.2f"):format(t) }
		for _, key in { "cam", "yaw", "pit", "fov", "type", "subj" } do
			if fields[key] ~= prev[key] then
				parts[#parts + 1] = key .. "=" .. fields[key]
				prev[key] = fields[key]
			end
		end
		-- animation tracks: an event when one starts or stops, with its time position
		local nowPlaying = {}
		for _, a in avatars do
			if a.animator.Parent then
				for _, track in a.animator:GetPlayingAnimationTracks() do
					nowPlaying[track] = a.name .. ":" .. track.Name
					if not playing[track] then
						event(("+anim %s@%.2f"):format(nowPlaying[track], track.TimePosition))
					end
				end
			end
		end
		for track, label in playing do
			if not nowPlaying[track] then
				event("-anim " .. label)
			end
		end
		playing = nowPlaying
		if #UI > 0 then
			local ui = {}
			for _, name in UI do
				local el = pg:FindFirstChild(name, true)
				if el and not el:IsA("GuiObject") then
					el = el:FindFirstChildWhichIsA("GuiObject") -- a ScreenGui: follow its first element (a window)
				end
				if el and el:IsA("GuiObject") and visible(el) then
					ui[#ui + 1] = ("%s@%d,%d %dx%d"):format(name, el.AbsolutePosition.X, el.AbsolutePosition.Y, el.AbsoluteSize.X, el.AbsoluteSize.Y)
				else
					ui[#ui + 1] = name .. "=-"
				end
			end
			local text = table.concat(ui, " ")
			if text ~= prev.ui then
				parts[#parts + 1] = "ui: " .. text
				prev.ui = text
			end
		end
		local guis = guiSet()
		for name in guis do
			if not lastGuis[name] then
				event("+gui " .. name)
			end
		end
		for name in lastGuis do
			if not guis[name] then
				event("-gui " .. name)
			end
		end
		lastGuis = guis
		if samples == 0 or #parts > 1 then -- a sample with nothing new prints no line: the last values hold
			lines[#lines + 1] = table.concat(parts, " | ")
		end
		samples += 1
		if t >= DURATION or store:GetAttribute("Stop") then
			break
		end
		task.wait(math.max(0, STEP - (now() - t)))
	end

	for _, c in connections do
		c:Disconnect()
	end
	if clockConn then
		clockConn:Disconnect()
		clockGui:Destroy()
	end
	local avatarNames = {}
	for _, a in avatars do
		avatarNames[#avatarNames + 1] = a.name
	end
	local header = ("# filmstrip %s | t0=%d (epoch ms) | step %.2f asked, %.3f achieved, longest gap %.3f | samples=%d | viewport=%dx%d"):format(
		BEAT,
		t0ms,
		STEP,
		lastStamp / math.max(1, samples - 1),
		maxGap,
		samples,
		cam.ViewportSize.X,
		cam.ViewportSize.Y
	)
	store.Value = table.concat({
		header,
		"# guis at start: " .. table.concat(initial, ","),
		"# avatars traced: " .. (if #avatarNames > 0 then table.concat(avatarNames, ",") else "none"),
		table.concat(lines, "\n"),
		"# events",
		table.concat(events, "\n"),
	}, "\n")
	store:SetAttribute("Done", true)
end

task.spawn(function()
	local ok, err = pcall(record)
	if not ok then
		store.Value = "# filmstrip error: " .. tostring(err)
		store:SetAttribute("Done", true)
	end
end)
return ("recording %s for %.1f s at step %.2f (call MODE read for the trace)"):format(BEAT, DURATION, STEP)
