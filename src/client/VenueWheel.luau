--!nonstrict
-- The lobby prize wheel. It turns when anyone in the server spins (the server
-- throttles this and sends no player or prize), flashes gold with the winner's
-- name after a Legendary win, and its prompt opens Prize Wheels.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Palette = require(Shared.VenuePalette)
local VenueWheelRules = require(Shared.VenueWheelRules)
local WheelShowcase = require(Shared.WheelShowcase)
local Menus = require(script.Parent.Menus)

local player = Players.LocalPlayer

local VenueWheel = {}

local GOLD = Palette.Gold

local function signLabels(sign: Instance): { TextLabel }
	local labels = {}
	for _, d in sign:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(labels, d)
		end
	end
	return labels
end

-- The wheel is found by the Config.Venue.WheelTag tag on its PrizeCorner model, not by a path,
-- so it works wherever the venue puts it and when it streams in and out: each time it arrives
-- it is set up again, and when it leaves every connection made for it is dropped.
-- The prizes on the pedestals beside the wheel (built by server/WheelShowcaseService, tagged "WheelShowcaseModel") turn
-- slowly for a player within Config.WheelShowcase.TurnRadius, and stand still beyond it and under reduced motion. The
-- turning is local: nothing is sent and the server never moves them.
local function startShowcase()
	local cfg = Config.WheelShowcase
	-- per prize: its pose when first seen (the model's own rotation is kept) and its turn so far; weak, so a swapped-out prize is let go
	local seen: { [Instance]: { base: CFrame, yaw: number } } = setmetatable({}, { __mode = "k" }) :: any
	local models: { [Instance]: boolean } = {}
	for _, m in CollectionService:GetTagged("WheelShowcaseModel") do
		models[m] = true
	end
	CollectionService:GetInstanceAddedSignal("WheelShowcaseModel"):Connect(function(m)
		models[m] = true
	end)
	CollectionService:GetInstanceRemovedSignal("WheelShowcaseModel"):Connect(function(m)
		models[m] = nil
	end)
	RunService.Heartbeat:Connect(function(dt)
		if GuiService.ReducedMotionEnabled then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		for model in models do
			if model:IsA("Model") and model.Parent then
				local state = seen[model]
				if not state then
					state = { base = model:GetPivot(), yaw = 0 }
					seen[model] = state
				end
				if (state.base.Position - camera.CFrame.Position).Magnitude <= cfg.TurnRadius then
					state.yaw = WheelShowcase.turn(state.yaw, dt, cfg.TurnDegreesPerSecond)
					model:PivotTo(state.base * CFrame.Angles(0, math.rad(state.yaw), 0))
				end
			end
		end
	end)
end

function VenueWheel.start()
	startShowcase()
	local setupId = 0 -- bumped whenever a corner arrives or leaves, so a stale setup stops itself
	local connections: { RBXScriptConnection } = {}
	local current: Instance? = nil

	local function teardown()
		setupId += 1
		for _, c in connections do
			c:Disconnect()
		end
		table.clear(connections)
		current = nil
	end

	local function setup(corner: Instance)
		teardown()
		current = corner
		local mine = setupId
		local function keep(c: RBXScriptConnection)
			table.insert(connections, c)
		end
		-- The pieces can arrive a moment after the tag does.
		local model = corner:WaitForChild("Wheel", 30)
		local promptPart = corner:WaitForChild("WheelPromptPart", 30)
		local prompt = promptPart and promptPart:WaitForChild("WheelPrompt", 30)
		if mine ~= setupId or not model or not model.PrimaryPart then
			return
		end

		-- The prompt opens the same menu as the HUD button, and hides while seated.
		if prompt then
			keep(prompt.Triggered:Connect(function()
				Menus.openWheels()
			end))
			local function track(character: Model)
				local humanoid = character:WaitForChild("Humanoid", 10)
				if not humanoid or mine ~= setupId then
					return
				end
				local function update()
					prompt.Enabled = humanoid.SeatPart == nil
				end
				keep(humanoid:GetPropertyChangedSignal("SeatPart"):Connect(update))
				update()
			end
			if player.Character then
				task.spawn(track, player.Character)
			end
			keep(player.CharacterAdded:Connect(track))
		end

		-- Turning: eases out over SpinSeconds to a random stop. Reduced motion
		-- jumps straight to it.
		local pivot = model:GetPivot()
		local angle = 0
		local turning: { from: number, to: number, start: number }? = nil
		keep(Net.event("VenueWheelSpin").OnClientEvent:Connect(function()
			local to = VenueWheelRules.endAngle(angle, Config.VenueWheel.Turns, math.random())
			if GuiService.ReducedMotionEnabled then
				turning = nil
				angle = to
				model:PivotTo(pivot * CFrame.Angles(math.rad(angle), 0, 0))
				return
			end
			turning = { from = angle, to = to, start = os.clock() }
		end))
		keep(RunService.RenderStepped:Connect(function()
			if not turning then
				return
			end
			local t = math.clamp((os.clock() - turning.start) / Config.VenueWheel.SpinSeconds, 0, 1)
			local eased = 1 - (1 - t) ^ 4
			angle = turning.from + (turning.to - turning.from) * eased
			-- The hub is a cylinder whose axis is its local X.
			model:PivotTo(pivot * CFrame.Angles(math.rad(angle), 0, 0))
			if t >= 1 then
				turning = nil
			end
		end))

		-- A Legendary win: the rim flashes gold and the sign shows the winner.
		local rim = model:FindFirstChild("Rim")
		local rimColor = rim and rim.Color
		local normalText = {} -- each sign label's own text, noted the first time it is changed
		local celebrations = 0
		keep(Net.event("VenueWheelWin").OnClientEvent:Connect(function(text)
			if type(text) ~= "string" then
				return
			end
			celebrations += 1
			local thisWin = celebrations
			if rim then
				rim.Color = GOLD
				rim.Material = Enum.Material.Neon
			end
			-- Looked up now: the sign can arrive after the wheel does.
			local sign = corner:FindFirstChild("Sign")
			local labels = if sign then signLabels(sign) else {}
			for _, label in labels do
				if normalText[label] == nil then
					normalText[label] = label.Text
				end
				label.Text = text
			end
			task.delay(Config.VenueWheel.CelebrateSeconds, function()
				if celebrations ~= thisWin then
					return
				end
				if rim then
					rim.Color = rimColor
					rim.Material = Enum.Material.Metal
				end
				for label, original in normalText do
					label.Text = original
				end
			end)
		end))
	end

	local tag = Config.Venue.WheelTag
	for _, corner in CollectionService:GetTagged(tag) do
		task.spawn(setup, corner)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(corner)
		task.spawn(setup, corner)
	end)
	-- Streamed out (or removed): drop everything made for it.
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(corner)
		if corner == current then
			teardown()
		end
	end)
end

return VenueWheel
