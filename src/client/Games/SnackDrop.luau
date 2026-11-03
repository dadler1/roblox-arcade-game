--!nonstrict
-- Snack Drop: catch falling snacks, dodge bowling balls and runaway mowers.
--
-- The play area is built on this player's screen only, high above the
-- venue, and viewed through a fixed angled camera. The round is decided by
-- the server's seed (Shared.Sim.SnackDrop); this client reports where the
-- player moved and the server replays it to compute the real score.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.SnackDrop)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.SnackDrop
local ORIGIN = Vector3.new(0, 900, 0) -- play area centre, far above the venue
local SAMPLE_EVERY = 0.1
local SEND_EVERY = 0.25
local KEYS = {
	[Enum.KeyCode.W] = Vector2.new(0, -1),
	[Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.S] = Vector2.new(0, 1),
	[Enum.KeyCode.Down] = Vector2.new(0, 1),
	[Enum.KeyCode.A] = Vector2.new(-1, 0),
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
}

local function worldAt(p: Vector2, y: number): Vector3
	return ORIGIN + Vector3.new(p.X, y, p.Y)
end

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Builds a small model whose parts are positioned relative to its root.
local function model(parent: Instance, name: string, pieces: { { any } }): Model
	local m = Instance.new("Model")
	m.Name = name
	local root: Part? = nil
	for _, spec in pieces do
		local p = part(m, { Size = spec[1], Color = spec[3], Material = spec[4] or Enum.Material.SmoothPlastic, Shape = spec[5] or Enum.PartType.Block })
		p.Size = spec[1]
		p.CFrame = CFrame.new(spec[2]) * (spec[6] or CFrame.identity)
		if not root then
			root = p
		end
	end
	m.PrimaryPart = root
	m.Parent = parent
	return m
end

local SNACK_SHAPES = {
	-- donut
	{
		{ Vector3.new(0.6, 1.6, 1.6), Vector3.zero, Color3.fromRGB(255, 140, 190), nil, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
		{ Vector3.new(0.62, 0.6, 0.6), Vector3.zero, Color3.fromRGB(150, 90, 50), nil, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
	},
	-- apple
	{
		{ Vector3.new(1.4, 1.4, 1.4), Vector3.zero, Color3.fromRGB(220, 40, 40), nil, Enum.PartType.Ball },
		{ Vector3.new(0.15, 0.5, 0.15), Vector3.new(0, 0.8, 0), Color3.fromRGB(90, 60, 30) },
	},
	-- burger
	{
		{ Vector3.new(0.5, 1.5, 1.5), Vector3.new(0, 0.35, 0), Color3.fromRGB(220, 160, 70), nil, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
		{ Vector3.new(0.3, 1.5, 1.5), Vector3.new(0, 0, 0), Color3.fromRGB(110, 60, 30), nil, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
		{ Vector3.new(0.3, 1.4, 1.4), Vector3.new(0, -0.3, 0), Color3.fromRGB(220, 160, 70), nil, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
	},
	-- popcorn
	{
		{ Vector3.new(1, 1.2, 1), Vector3.zero, Color3.fromRGB(220, 40, 40) },
		{ Vector3.new(1.1, 0.5, 1.1), Vector3.new(0, 0.75, 0), Color3.fromRGB(255, 245, 210), Enum.Material.Sand, Enum.PartType.Ball },
	},
	-- ice cream
	{
		{ Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 0.4, 0), Color3.fromRGB(180, 230, 255), nil, Enum.PartType.Ball },
		{ Vector3.new(0.6, 1, 0.6), Vector3.new(0, -0.4, 0), Color3.fromRGB(220, 170, 100), Enum.Material.Sand },
	},
}

local function buildArena(folder: Folder)
	-- Checkered snack-bar floor
	local tile = 4
	for ix = -C.HalfWidth, C.HalfWidth - tile, tile do
		for iz = -C.HalfDepth - 1, C.HalfDepth, tile do
			local even = ((ix + iz) // tile) % 2 == 0
			part(folder, {
				Size = Vector3.new(tile, 1, tile),
				CFrame = CFrame.new(ORIGIN + Vector3.new(ix + tile / 2, -0.5, iz + tile / 2)),
				Color = if even then Color3.fromRGB(240, 236, 228) else Color3.fromRGB(220, 60, 70),
			})
		end
	end
	-- Low counters around the edge
	local edge = Color3.fromRGB(70, 50, 90)
	part(folder, { Size = Vector3.new(C.HalfWidth * 2 + 4, 3, 2), CFrame = CFrame.new(ORIGIN + Vector3.new(0, 1.5, -C.HalfDepth - 2)), Color = edge })
	part(folder, { Size = Vector3.new(2, 3, C.HalfDepth * 2 + 6), CFrame = CFrame.new(ORIGIN + Vector3.new(-C.HalfWidth - 2, 1.5, 0)), Color = edge })
	part(folder, { Size = Vector3.new(2, 3, C.HalfDepth * 2 + 6), CFrame = CFrame.new(ORIGIN + Vector3.new(C.HalfWidth + 2, 1.5, 0)), Color = edge })
	part(folder, {
		Size = Vector3.new(C.HalfWidth * 2 + 4, 0.6, 1),
		CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0.3, C.HalfDepth + 2.5)),
		Color = Color3.fromRGB(255, 210, 60),
		Material = Enum.Material.Neon,
	})
	-- Snack conveyors overhead, with rollers that the client animates
	local rollers = {}
	for z = -C.HalfDepth + 2, C.HalfDepth - 2, 6 do
		part(folder, {
			Size = Vector3.new(C.HalfWidth * 2 + 4, 0.4, 2.2),
			CFrame = CFrame.new(ORIGIN + Vector3.new(0, C.DropHeight + 0.8, z)),
			Color = Color3.fromRGB(50, 50, 60),
			Transparency = 0.35,
		})
		for x = -C.HalfWidth, C.HalfWidth, 4 do
			table.insert(
				rollers,
				part(folder, {
					Name = "Roller",
					Size = Vector3.new(0.3, 0.45, 2.3),
					CFrame = CFrame.new(ORIGIN + Vector3.new(x, C.DropHeight + 0.85, z)),
					Color = Color3.fromRGB(255, 210, 60),
					Material = Enum.Material.Neon,
				})
			)
		end
	end
	-- Back wall with a sign
	local back = part(folder, {
		Size = Vector3.new(C.HalfWidth * 2 + 6, 10, 1),
		CFrame = CFrame.new(ORIGIN + Vector3.new(0, 5, -C.HalfDepth - 4)),
		Color = Color3.fromRGB(40, 30, 60),
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = back
	UI.label({
		Position = UDim2.fromScale(0, 0.1),
		Size = UDim2.fromScale(1, 0.8),
		Text = "SNACK DROP",
		TextColor3 = Color3.fromRGB(255, 210, 60),
		MaxTextSize = 200,
		Parent = gui,
	})
	return rollers
end

local function buildAvatar(folder: Folder): (Model, Humanoid?, Part)
	local character = Players.LocalPlayer.Character
	local avatar: Model? = nil
	if character then
		local ok = pcall(function()
			character.Archivable = true
			avatar = character:Clone()
		end)
		if not ok then
			avatar = nil
		end
	end
	local humanoid: Humanoid? = nil
	if avatar then
		local a = avatar :: Model
		for _, d in a:GetDescendants() do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Tool") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		humanoid = a:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.PlatformStand = true
		end
		local root = a:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.Anchored = true
			a.PrimaryPart = root
		end
		a.Name = "Catcher"
		a.Parent = folder
	end
	if not avatar or not (avatar :: Model).PrimaryPart then
		avatar = model(folder, "Catcher", { { Vector3.new(2, 4, 1.2), Vector3.new(0, 3, 0), Color3.fromRGB(255, 200, 120) } });
		((avatar :: Model).PrimaryPart :: BasePart).Anchored = true
	end
	local a = avatar :: Model
	-- The basket, held out in front
	local basket = part(folder, {
		Name = "Basket",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 2.2, 2.2),
		Color = Color3.fromRGB(170, 110, 60),
		Material = Enum.Material.Wood,
	})
	part(
		basket,
		{ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.4, 2.4), Color = Color3.fromRGB(120, 70, 30), Material = Enum.Material.Wood }
	)
	return a, humanoid, basket
end

return {
	mount = function(shell: any, ctx: any)
		shell.panel.Visible = false
		local player = Players.LocalPlayer
		local camera = workspace.CurrentCamera
		local folder = Instance.new("Folder")
		folder.Name = "SnackDropArena"
		folder.Parent = workspace
		local rollers = buildArena(folder)
		local avatar, avatarHumanoid, basket = buildAvatar(folder)

		-- Walking animation for the catcher
		local walkTrack: AnimationTrack? = nil
		if avatarHumanoid then
			local animator = avatarHumanoid:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = avatarHumanoid
			end
			local real = player.Character and player.Character:FindFirstChild("Animate")
			local walkAnim = real and real:FindFirstChild("walk") and real.walk:FindFirstChildOfClass("Animation")
			if walkAnim then
				pcall(function()
					walkTrack = (animator :: Animator):LoadAnimation(walkAnim :: Animation)
				end)
			end
		end

		-- Camera: fixed, looking down at the floor at an angle
		local oldCameraType = camera.CameraType
		local oldFov = camera.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 48
		camera.CFrame = CFrame.lookAt(ORIGIN + Vector3.new(0, 31, 33), ORIGIN + Vector3.new(0, 0, 1.5))

		-- HUD --------------------------------------------------------------------
		local gui: ScreenGui =
			UI.make("ScreenGui", { Name = "SnackDropHud", ResetOnSpawn = false, DisplayOrder = 12, Parent = player:WaitForChild("PlayerGui") })
		-- The timer sits in its own pill so it reads cleanly over the arena sign.
		local timerLabel = UI.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			Size = UDim2.fromOffset(150, 56),
			Text = tostring(C.RoundSeconds),
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.2,
			BackgroundTransparency = 0.1,
			BackgroundColor3 = UI.Colors.Panel,
			MaxTextSize = 44,
			Parent = gui,
		})
		UI.corner(999).Parent = timerLabel
		UI.stroke(UI.Colors.Border, 3).Parent = timerLabel
		local scorePanel = UI.make("Frame", {
			Position = UDim2.fromOffset(12, 12),
			Size = UDim2.fromOffset(190, 80),
			BackgroundColor3 = UI.Colors.Panel,
			BackgroundTransparency = 0.1,
			Parent = gui,
		}, { UI.corner(14), UI.padding(8), UI.stroke(UI.Colors.Border, 2) })
		local scoreLabel =
			UI.label({ Size = UDim2.fromScale(1, 0.55), Text = "Score 0", TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 28, Parent = scorePanel })
		local caughtLabel = UI.label({
			Position = UDim2.fromScale(0, 0.55),
			Size = UDim2.fromScale(1, 0.45),
			Text = "Snacks 0",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = 20,
			Parent = scorePanel,
		})
		local stunLabel = UI.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 76),
			Size = UDim2.fromOffset(240, 40),
			Text = "💫 Stunned!",
			TextColor3 = Color3.fromRGB(255, 220, 90),
			TextStrokeTransparency = 0.2,
			Visible = false,
			MaxTextSize = 32,
			Parent = gui,
		})
		UI.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 12),
			Size = UDim2.fromOffset(110, 44),
			Text = "Exit",
			BackgroundColor3 = UI.Colors.Bad,
			TextColor3 = Color3.new(1, 1, 1),
			Parent = gui,
		}, function()
			ctx.send({ forfeit = true })
		end)
		local intro = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(460, 210),
			BackgroundColor3 = UI.Colors.Panel,
			Parent = gui,
		}, { UI.corner(16), UI.stroke(Color3.fromRGB(255, 210, 60), 3), UI.padding(14) })
		UI.make("UISizeConstraint", { MaxSize = Vector2.new(460, 210), Parent = intro })
		UI.label({ Size = UDim2.fromScale(1, 0.25), Text = "SNACK DROP", TextColor3 = Color3.fromRGB(255, 210, 60), MaxTextSize = 34, Parent = intro })
		UI.label({
			Position = UDim2.fromScale(0, 0.27),
			Size = UDim2.fromScale(1, 0.38),
			Text = "Catch the falling snacks! Dodge the bowling balls and the runaway mowers!",
			TextWrapped = true,
			Font = UI.BodyFont,
			MaxTextSize = 20,
			Parent = intro,
		})
		local countdown = UI.label({
			Position = UDim2.fromScale(0, 0.68),
			Size = UDim2.fromScale(1, 0.32),
			Text = "",
			TextColor3 = UI.Colors.Accent,
			MaxTextSize = 40,
			Parent = intro,
		})
		local controlsHint = if UserInputService.TouchEnabled then "Use the joystick to move." else "Move with WASD or the arrow keys."
		local hint = UI.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -14),
			Size = UDim2.fromOffset(380, 36),
			Text = controlsHint,
			Font = UI.BodyFont,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.2,
			BackgroundColor3 = UI.Colors.Panel,
			MaxTextSize = 20,
			Parent = gui,
		})
		UI.corner(999).Parent = hint

		-- Touch joystick
		local stickInput = Vector2.zero
		local stickBase: Frame? = nil
		local stickTouch: InputObject? = nil
		if UserInputService.TouchEnabled then
			local base = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 110, 1, -120),
				Size = UDim2.fromOffset(150, 150),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.75,
				Parent = gui,
			}, { UI.corner(999) })
			UI.make("Frame", {
				Name = "Knob",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(60, 60),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.3,
				Parent = base,
			}, { UI.corner(999) })
			stickBase = base
		end

		-- Input -----------------------------------------------------------------
		local held: { [Enum.KeyCode]: boolean } = {}
		local keyList = {}
		for k in KEYS do
			table.insert(keyList, k)
		end
		ContextActionService:BindActionAtPriority("SnackDropMove", function(_, state, input)
			held[input.KeyCode] = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))
		local padInput = Vector2.zero
		local conns: { RBXScriptConnection } = {}
		table.insert(
			conns,
			UserInputService.InputChanged:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.Thumbstick1 then
					local v = Vector2.new(input.Position.X, -input.Position.Y)
					padInput = if v.Magnitude > 0.2 then v else Vector2.zero
				elseif stickBase and input == stickTouch then
					local base = stickBase :: Frame
					local center = base.AbsolutePosition + base.AbsoluteSize / 2
					local delta = Vector2.new(input.Position.X, input.Position.Y) - center
					local radius = base.AbsoluteSize.X / 2
					if delta.Magnitude > radius then
						delta = delta.Unit * radius
					end
					stickInput = if delta.Magnitude > radius * 0.15 then delta / radius else Vector2.zero
					local knob = base:FindFirstChild("Knob") :: Frame
					knob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
				end
			end)
		)
		table.insert(
			conns,
			UserInputService.InputBegan:Connect(function(input)
				if stickBase and input.UserInputType == Enum.UserInputType.Touch then
					local base = stickBase :: Frame
					local p = Vector2.new(input.Position.X, input.Position.Y)
					local center = base.AbsolutePosition + base.AbsoluteSize / 2
					if (p - center).Magnitude <= base.AbsoluteSize.X then
						stickTouch = input
					end
				end
			end)
		)
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				if input == stickTouch then
					stickTouch = nil
					stickInput = Vector2.zero
					if stickBase then
						((stickBase :: Frame):FindFirstChild("Knob") :: Frame).Position = UDim2.fromScale(0.5, 0.5)
					end
				end
			end)
		)

		-- Round state ---------------------------------------------------------------
		local schedule: Sim.Schedule? = nil
		local startAt = math.huge
		local pos = Vector2.new(0, C.StartZ)
		local times: { number } = { 0 }
		local points: { Vector2 } = { pos }
		local pending: { { number } } = {}
		local sampleAcc, sendAcc = 0, 0
		local evaluator: any = nil
		local stunUntil = -1
		local finished = false
		local facing = 0

		local function rawPos(t: number): Vector2
			if t <= times[1] then
				return points[1]
			end
			for i = #times, 2, -1 do
				if t >= times[i - 1] then
					if t >= times[i] then
						return points[i]
					end
					local a = (t - times[i - 1]) / math.max(times[i] - times[i - 1], 1e-6)
					return points[i - 1]:Lerp(points[i], a)
				end
			end
			return points[#points]
		end

		local snackModels: { [number]: Model } = {}
		local groundedModels: { [number]: Model } = {}
		local shadows: { [number]: Part } = {}
		local hazardModels: { [number]: Model } = {}
		local warnings: { [number]: Part } = {}
		local mowerModels: { [number]: Model } = {}

		local function popup(text: string, color: Color3, at: Vector2)
			local anchor = part(folder, { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(worldAt(at, 5)) })
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 50)
			bb.AlwaysOnTop = true
			bb.Parent = anchor
			local label = UI.label({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color, TextStrokeTransparency = 0, MaxTextSize = 40, Parent = bb })
			TweenService:Create(bb, TweenInfo.new(0.8), { StudsOffset = Vector3.new(0, 3, 0) }):Play()
			TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 })
				:Play()
			task.delay(0.85, function()
				anchor:Destroy()
			end)
		end

		local function shadow(at: Vector2, size: number, color: Color3): Part
			return part(folder, {
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.1, size, size),
				CFrame = CFrame.new(worldAt(at, 0.06)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = color,
				Transparency = 0.5,
			})
		end

		local function makeMower(): Model
			local m = model(folder, "Mower", {
				{ Vector3.new(3, 1.4, 2.4), Vector3.new(0, 1.1, 0), Color3.fromRGB(220, 50, 50) },
				{ Vector3.new(0.5, 0.9, 0.9), Vector3.new(1, 0.45, 1.25), Color3.fromRGB(30, 30, 30), nil, Enum.PartType.Cylinder },
				{ Vector3.new(0.5, 0.9, 0.9), Vector3.new(-1, 0.45, 1.25), Color3.fromRGB(30, 30, 30), nil, Enum.PartType.Cylinder },
				{ Vector3.new(0.5, 0.9, 0.9), Vector3.new(1, 0.45, -1.25), Color3.fromRGB(30, 30, 30), nil, Enum.PartType.Cylinder },
				{ Vector3.new(0.5, 0.9, 0.9), Vector3.new(-1, 0.45, -1.25), Color3.fromRGB(30, 30, 30), nil, Enum.PartType.Cylinder },
				{ Vector3.new(0.5, 0.5, 0.5), Vector3.new(1.2, 1.9, 0.5), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball },
				{ Vector3.new(0.5, 0.5, 0.5), Vector3.new(1.2, 1.9, -0.5), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball },
				{ Vector3.new(0.3, 2, 0.3), Vector3.new(-1.4, 2.4, 0), Color3.fromRGB(80, 80, 90), Enum.Material.Metal },
				{ Vector3.new(0.3, 0.3, 2.2), Vector3.new(-1.6, 3.4, 0), Color3.fromRGB(80, 80, 90), Enum.Material.Metal },
			})
			return m
		end

		local function setModelCFrame(m: Model, cf: CFrame)
			m:PivotTo(cf)
		end

		-- Effects for what the evaluator reports.
		local streak = 0 -- catches in a row, for the call-outs only (scoring is unchanged)
		local function onHappened(e: any)
			local s = schedule :: Sim.Schedule
			if e.kind == "catch" then
				local snack = s.snacks[e.index]
				popup(if snack.golden then "+50" else "+10", if snack.golden then Color3.fromRGB(255, 215, 60) else Color3.new(1, 1, 1), pos)
				streak += 1
				if streak % 5 == 0 then
					popup(("%d in a row!"):format(streak), Color3.fromRGB(120, 255, 160), pos + Vector2.new(0, -2))
					Sfx.play("LevelUp", 0.5, 1.2)
				end
				Sfx.play("Collect", 0.6, if snack.golden then 1.3 else 1)
				local m = snackModels[e.index] or groundedModels[e.index]
				if m then
					m:Destroy()
					snackModels[e.index] = nil
					groundedModels[e.index] = nil
				end
			elseif e.kind == "land" then
				-- Rests on the floor for the grace period and blinks until it goes.
				local m = snackModels[e.index]
				if m then
					local root = m.PrimaryPart :: BasePart
					local landed = root.Position
					m:PivotTo(CFrame.new(Vector3.new(landed.X, ORIGIN.Y + 0.5, landed.Z)))
					snackModels[e.index] = nil
					groundedModels[e.index] = m
				end
			elseif e.kind == "miss" then
				streak = 0
				local m = groundedModels[e.index]
				if m then
					m:Destroy()
					groundedModels[e.index] = nil
				end
			elseif e.kind == "stun" then
				stunUntil = e.time + C.StunSeconds
				Sfx.play("Stun", 0.6)
				popup(if e.by == "mower" then "Bonk!" else "Thud!", Color3.fromRGB(255, 120, 120), pos)
			end
			if shadows[e.index] and e.kind ~= "stun" then
				shadows[e.index]:Destroy()
				shadows[e.index] = nil
			end
		end

		local spawnedSnacks, spawnedHazards = 0, 0

		local conn = RunService.RenderStepped:Connect(function(dt)
			if not schedule then
				return
			end
			local s = schedule :: Sim.Schedule
			local now = workspace:GetServerTimeNow()
			local t = now - startAt

			-- Intro card and countdown
			if t < 0 then
				intro.Visible = true
				countdown.Text = if t > -3 then tostring(math.ceil(-t)) else "Get ready…"
				return
			end
			intro.Visible = false

			-- Conveyor rollers spin
			for _, r in rollers do
				r.CFrame *= CFrame.Angles(dt * 6, 0, 0)
			end

			local roundOver = t >= C.RoundSeconds
			local stunned = t < stunUntil
			stunLabel.Visible = stunned and not roundOver

			-- Movement
			if not roundOver and not finished then
				local dir = Vector2.zero
				for key, v in KEYS do
					if held[key] then
						dir += v
					end
				end
				dir += padInput + stickInput
				if dir.Magnitude > 1 then
					dir = dir.Unit
				end
				if not stunned and dir.Magnitude > 0.05 then
					pos = Sim.clampToFloor(pos + dir * C.PlayerSpeed * dt)
					facing = math.atan2(-dir.Y, dir.X) -- turn toward movement
				end
				if walkTrack then
					local moving = not stunned and dir.Magnitude > 0.05
					if moving and not walkTrack.IsPlaying then
						walkTrack:Play(0.1)
					elseif not moving and walkTrack.IsPlaying then
						walkTrack:Stop(0.15)
					end
				end
				sampleAcc += dt
				if sampleAcc >= SAMPLE_EVERY then
					sampleAcc = 0
					table.insert(times, t)
					table.insert(points, pos)
					table.insert(pending, { t, pos.X, pos.Y })
				end
				sendAcc += dt
				if sendAcc >= SEND_EVERY and #pending > 0 then
					sendAcc = 0
					ctx.send({ samples = pending })
					pending = {}
				end
			end

			-- Avatar and basket
			local avatarCF = CFrame.new(worldAt(pos, 3)) * CFrame.Angles(0, facing - math.pi / 2, 0)
			avatar:PivotTo(avatarCF * (if stunned then CFrame.Angles(0, (t * 12) % (math.pi * 2), 0) else CFrame.identity))
			-- Basket held out in front of the catcher, opening up
			local front = Vector3.new(math.cos(facing), 0, -math.sin(facing)) * 1.6
			basket.CFrame = CFrame.new(worldAt(pos, 2.4) + front) * CFrame.Angles(0, 0, math.rad(90))
			basket:FindFirstChild("Rim").CFrame = basket.CFrame * CFrame.new(0.5, 0, 0)

			-- Snacks
			while spawnedSnacks < #s.snacks and s.snacks[spawnedSnacks + 1].t <= t do
				spawnedSnacks += 1
				local snack = s.snacks[spawnedSnacks]
				local shape = SNACK_SHAPES[snack.kind]
				if snack.golden then
					local golden = model(
						folder,
						"GoldenSnack",
						{ { Vector3.new(1.6, 1.6, 1.6), Vector3.zero, Color3.fromRGB(255, 210, 60), Enum.Material.Neon, Enum.PartType.Ball } }
					)
					local sparkles = Instance.new("Sparkles")
					sparkles.SparkleColor = Color3.fromRGB(255, 230, 120)
					sparkles.Parent = golden.PrimaryPart
					local glow = Instance.new("PointLight")
					glow.Color = Color3.fromRGB(255, 210, 60)
					glow.Range = 8
					glow.Parent = golden.PrimaryPart
					snackModels[spawnedSnacks] = golden
				else
					snackModels[spawnedSnacks] = model(folder, "Snack", shape)
				end
				shadows[spawnedSnacks] = shadow(Vector2.new(snack.x, snack.z), 0.5, Color3.fromRGB(20, 20, 30))
			end
			for _, m in groundedModels do
				local blink = if math.sin(t * 30) > 0 then 0 else 0.7
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = blink
					end
				end
			end
			for i, m in snackModels do
				local snack = s.snacks[i]
				local fallen = (t - snack.t) * snack.speed
				local y = math.max(C.CatchHeight, C.DropHeight - fallen)
				m:PivotTo(CFrame.new(worldAt(Vector2.new(snack.x, snack.z), y)) * CFrame.Angles(0, t * 2 + i, 0.3))
				local sh = shadows[i]
				if sh then
					local progress = math.clamp(fallen / (C.DropHeight - C.CatchHeight), 0, 1)
					local d = 0.6 + progress * 2.2
					sh.Size = Vector3.new(0.1, d, d)
				end
			end

			-- Bowling balls: a red warning ring grows, then the ball lands
			while evaluator and spawnedHazards < #s.hazards and s.hazards[spawnedHazards + 1].t <= t do
				spawnedHazards += 1
				local target = evaluator:hazardTarget(spawnedHazards)
				hazardModels[spawnedHazards] = model(folder, "BowlingBall", {
					{ Vector3.new(2.4, 2.4, 2.4), Vector3.zero, Color3.fromRGB(60, 30, 110), Enum.Material.Glass, Enum.PartType.Ball },
					{ Vector3.new(0.4, 0.4, 0.4), Vector3.new(0.5, 0.9, 0.6), Color3.fromRGB(10, 10, 10), nil, Enum.PartType.Ball },
					{ Vector3.new(0.4, 0.4, 0.4), Vector3.new(-0.2, 1, 0.7), Color3.fromRGB(10, 10, 10), nil, Enum.PartType.Ball },
				})
				warnings[spawnedHazards] = shadow(target, 0.5, Color3.fromRGB(255, 50, 50))
			end
			for i, m in hazardModels do
				local h = s.hazards[i]
				local target = evaluator:hazardTarget(i)
				local fallen = (t - h.t) * h.speed
				local total = C.DropHeight - C.CatchHeight
				local y = math.max(1.2, C.DropHeight - fallen)
				m:PivotTo(CFrame.new(worldAt(target, y)))
				local w = warnings[i]
				if w then
					local d = 1 + math.clamp(fallen / total, 0, 1) * 3.4
					w.Size = Vector3.new(0.1, d, d)
					w.Transparency = 0.25 + 0.25 * math.sin(t * 20)
				end
				if fallen >= total + 4 then
					m:Destroy()
					hazardModels[i] = nil
					if w then
						w:Destroy()
						warnings[i] = nil
					end
				elseif fallen >= total and not m:GetAttribute("Landed") then
					m:SetAttribute("Landed", true)
					Sfx.play("WallBounce", 0.5, 0.5)
				end
			end

			-- Mowers
			for i, mower in s.mowers do
				local mp = Sim.mowerPos(mower, math.min(t, C.RoundSeconds))
				if mp then
					local m = mowerModels[i]
					if not m then
						m = makeMower()
						mowerModels[i] = m
					end
					setModelCFrame(m, CFrame.new(worldAt(mp, 0)) * CFrame.Angles(0, Sim.mowerHeading(mower, t), 0))
				end
			end

			-- Score: the same rules the server uses
			if evaluator then
				for _, e in evaluator:advance(t) do
					onHappened(e)
				end
				scoreLabel.Text = ("Score %d"):format(evaluator.result.score)
				caughtLabel.Text = ("Snacks %d · Stunned %d"):format(evaluator.result.caught, evaluator.result.stuns)
			end

			timerLabel.Text = tostring(math.max(0, math.ceil(C.RoundSeconds - t)))
			timerLabel.TextColor3 = if C.RoundSeconds - t <= 10 then Color3.fromRGB(255, 120, 120) else Color3.new(1, 1, 1)

			if roundOver and not finished then
				finished = true
				if #pending > 0 then
					ctx.send({ samples = pending })
					pending = {}
				end
				ctx.send({ done = true })
				timerLabel.Text = "Time's up!"
				Sfx.play("LevelUp", 0.7)
				if walkTrack then
					walkTrack:Stop()
				end
			end
		end)

		return {
			onState = function(data: any)
				if data.seed and not schedule then
					local sched = Sim.schedule(data.seed)
					schedule = sched
					startAt = data.startAt
					evaluator = Sim.evaluator(sched, rawPos)
				end
			end,
			destroy = function()
				conn:Disconnect()
				for _, c in conns do
					c:Disconnect()
				end
				ContextActionService:UnbindAction("SnackDropMove")
				gui:Destroy()
				folder:Destroy()
				camera.CameraType = oldCameraType
				camera.FieldOfView = oldFov
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					camera.CameraSubject = humanoid
				end
				camera.CameraType = Enum.CameraType.Custom
			end,
		}
	end,
}
