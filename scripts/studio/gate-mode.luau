--!nonstrict
-- Visual release gate (R-0055): the CLIENT half of gate mode. Run with execute_luau, datamodel_type "Client", during a playtest, after
-- the server half: game.ServerStorage.DevCommands:Invoke("gate", "on") in the Server datamodel (fixed avatar, frozen and hidden rigs).
-- It hides toasts (and keeps new ones hidden), hides the turning wheel showcase prizes and the walkers (a client glide moves them),
-- stops particle emitters (shimmer, sparks) and the camera stays where scripts/studio/gate-shots.luau put it (a render step pins it).
-- It also hides the parts that come and go on their own clock: the first hint (line, arrow, beam), the tournament banner and chip and
-- the aura name plates. A render step does it after the game's own scripts and before the frame, so no script can win the race.
-- MODE "restore" gives everything back. Studio only: it changes the playtest copy, never the place.
--
-- Shot states (R-0058). A screen that moves by itself is frozen: a still copy of its ScreenGui takes its place until "thaw".
--   "armclash"  run BEFORE DevCommands "aurapose": a listener waits for the first round, then freezes "MogHud" at a fixed time after
--               the meter starts to sweep, so each run stops the needle at the same place (G4).
--   "armsnake"  run BEFORE DevCommands "snakepose": a thread waits for the first fruit to be eaten, then freezes the game (G2, G3).
--   "thaw"      removes every frozen copy and shows the live screens again.
-- These three modes do nothing else: running "on" again during a battle would turn the aura's particles off.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "on" -- "on" | "restore" | "armclash" | "armsnake" | "thaw"
-- ----------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local on = MODE ~= "restore"

local FROZEN = "_GateFrozen"
local HIDE_STEP = "GateHide" -- the render step that keeps the self-moving parts hidden
local CAMERA_STEP = "GateCamera" -- the render step of gate-shots.luau
local SNAKE_SETTLE = 0.5 -- seconds after the eat: the +1 pop ends; the wall is still more than half a second away
local SNAKE_WAIT = 20 -- seconds the armed thread waits for the game and for the fruit
local CLASH_FREEZE_AFTER = 0.5 -- seconds of sweep before the freeze: the needle is near the middle, well before the window shuts
local CLASH_WAIT = 30 -- seconds the armed listener waits for the first round

local function freeze(name: string): boolean
	local source = playerGui:FindFirstChild(name)
	if not source or not source:IsA("ScreenGui") then
		return false
	end
	local copy = source:Clone() -- the picture only: the scripts' connections stay with the live screen
	copy.Name = name .. FROZEN
	copy.Parent = playerGui
	source.Enabled = false
	return true
end

if MODE == "armclash" then
	local remote = game:GetService("ReplicatedStorage"):FindFirstChild("MogState", true)
	if not remote or not remote:IsA("RemoteEvent") then
		return "gate: no MogState remote"
	end
	local connection
	connection = remote.OnClientEvent:Connect(function(msg)
		if type(msg) ~= "table" or msg.kind ~= "round" then
			return
		end
		connection:Disconnect()
		while workspace:GetServerTimeNow() < msg.sweepAt + CLASH_FREEZE_AFTER do
			task.wait()
		end
		if not freeze("MogHud") then
			warn("[gate-mode] armclash: no MogHud gui to freeze")
		end
	end)
	task.delay(CLASH_WAIT, function()
		if connection.Connected then
			connection:Disconnect()
			warn("[gate-mode] armclash: no clash round started")
		end
	end)
	return "gate: clash freeze armed"
elseif MODE == "thaw" then
	local n = 0
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and string.sub(g.Name, -#FROZEN) == FROZEN then
			local live = playerGui:FindFirstChild(string.sub(g.Name, 1, -#FROZEN - 1))
			if live and live:IsA("ScreenGui") then
				live.Enabled = true
			end
			g:Destroy()
			n += 1
		end
	end
	return "gate: thawed " .. n
elseif MODE == "armsnake" then
	task.spawn(function()
		local deadline = os.clock() + SNAKE_WAIT
		local fruit = nil
		while not fruit and os.clock() < deadline do
			task.wait()
			local game_ = playerGui:FindFirstChild("Game")
			local found = game_ and game_:FindFirstChild("Fruit", true)
			fruit = if found and found:IsA("ImageLabel") and found.Visible then found else nil
		end
		if not fruit then
			warn("[gate-mode] armsnake: no Snake fruit appeared")
			return
		end
		-- the eaten fruit's label shows the next fruit's sprite
		local image, offset = fruit.Image, fruit.ImageRectOffset
		while fruit.Image == image and fruit.ImageRectOffset == offset and os.clock() < deadline do
			task.wait()
		end
		task.wait(SNAKE_SETTLE)
		if not freeze("Game") then
			warn("[gate-mode] armsnake: no Game gui to freeze")
		end
	end)
	return "gate: snake freeze armed"
end

local function toastGuis()
	local list = {}
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and string.find(g.Name, "Toast", 1, true) then
			table.insert(list, g)
		end
	end
	return list
end

local function hideModel(model: Instance, hide: boolean)
	local value = if hide then 1 else 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= value then
			d.LocalTransparencyModifier = value
		end
	end
end

local function setEnabled(instance: any, value: boolean)
	if instance and instance.Enabled ~= value then
		instance.Enabled = value
	end
end

-- The parts a game script shows again by itself.
local function hideSelfShown()
	for _, name in { "FirstHint", "Tournament", "FirstHintArrow" } do
		setEnabled(playerGui:FindFirstChild(name), false)
	end
	local tags = playerGui:FindFirstChild("AuraTags")
	for _, plate in if tags then tags:GetChildren() else {} do
		if plate:IsA("BillboardGui") then
			setEnabled(plate, false)
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	setEnabled(root and root:FindFirstChild("FirstHintBeam"), false)
	-- the client shows the showcase prizes and the walkers again
	for _, model in CollectionService:GetTagged("WheelShowcaseModel") do
		hideModel(model, true)
	end
	local walkers = workspace:FindFirstChild("Regulars")
	if walkers then
		hideModel(walkers, true)
	end
end

local RunService = game:GetService("RunService")
RunService:UnbindFromRenderStep(HIDE_STEP) -- "on" twice binds once
if on then
	-- gate-render.luau sets the level in Edit, but a playtest can start on Automatic
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
	RunService:BindToRenderStep(HIDE_STEP, Enum.RenderPriority.Last.Value + 1, hideSelfShown)
else
	RunService:UnbindFromRenderStep(CAMERA_STEP)
	-- the game sets the other parts again when it next needs them
	setEnabled(playerGui:FindFirstChild("Tournament"), true)
end

local count = { toasts = 0, showcase = 0, walkers = 0, emitters = 0 }
for _, g in toastGuis() do
	g.Enabled = not on
	count.toasts += 1
end
for _, m in CollectionService:GetTagged("WheelShowcaseModel") do
	hideModel(m, on)
	count.showcase += 1
end
local regulars = workspace:FindFirstChild("Regulars")
if regulars then
	hideModel(regulars, on)
	count.walkers = #regulars:GetChildren()
end
for _, d in workspace:GetDescendants() do
	if d:IsA("ParticleEmitter") then
		if on then
			if d:GetAttribute("GateOrigE") == nil then
				d:SetAttribute("GateOrigE", d.Enabled)
			end
			d.Enabled = false
		else
			local orig = d:GetAttribute("GateOrigE")
			if orig ~= nil then
				d.Enabled = orig
				d:SetAttribute("GateOrigE", nil)
			end
		end
		count.emitters += 1
	end
end
-- a toast made later stays hidden too (the Toasts gui is made once, but a quest toast may add a gui)
if on then
	playerGui.ChildAdded:Connect(function(c)
		if c:IsA("ScreenGui") and string.find(c.Name, "Toast", 1, true) then
			c.Enabled = false
		end
	end)
end
if not on then
	cam.CameraType = Enum.CameraType.Custom
end
return ("gate client %s: toasts %d, showcase %d, walkers %d, emitters %d"):format(
	if on then "on" else "restored",
	count.toasts,
	count.showcase,
	count.walkers,
	count.emitters
)
