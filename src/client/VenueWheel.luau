--!nonstrict
-- The Prize Hall's claws (R-0074, slice C). The hero claw on the dais dips and lifts a capsule when anyone in the server plays (the server
-- throttles this and sends no player or prize: the capsule has no name and no prize), flashes gold with the winner's name after a Legendary
-- win, and its prompt opens Prize Claws. Each of the six claw cabinets has a prompt that opens the same list. Nothing here is sent to the server.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Palette = require(Shared.VenuePalette)
local ClawHallPlan = require(Shared.ClawHallPlan)
local WheelShowcase = require(Shared.WheelShowcase)
local Menus = require(script.Parent.Menus)

local player = Players.LocalPlayer

local VenueWheel = {}

local CLAW = Config.VenueClaw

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

-- The hero claw is found by the Config.Venue.WheelTag tag on its PrizeCorner model, not by a path,
-- so it works wherever the venue puts it and when it streams in and out: each time it arrives
-- it is set up again, and when it leaves every connection made for it is dropped.
-- The prizes on the pedestals beside the claw (built by server/WheelShowcaseService, tagged "WheelShowcaseModel") turn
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

-- Shows a prompt only while the player is not seated, and opens Prize Claws when it is used. `keep` stores each connection for the caller's teardown.
local function wirePrompt(prompt: ProximityPrompt, keep: (RBXScriptConnection) -> (), alive: () -> boolean)
	keep(prompt.Triggered:Connect(function()
		Menus.openWheels()
	end))
	local function track(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not alive() then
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

-- The six cabinets (tag Config.Venue.ClawTag): each one's prompt opens Prize Claws. A cabinet that streams out drops its connections.
local function startCabinets()
	local perCabinet: { [Instance]: { RBXScriptConnection } } = {}
	local function setup(model: Instance)
		if perCabinet[model] then
			return
		end
		local list = {}
		perCabinet[model] = list
		local promptPart = model:WaitForChild("PromptPart", 30)
		local prompt = promptPart and promptPart:WaitForChild("ClawPrompt", 30)
		if not prompt or perCabinet[model] ~= list then
			return
		end
		wirePrompt(prompt, function(c)
			table.insert(list, c)
		end, function()
			return perCabinet[model] == list
		end)
	end
	local tag = Config.Venue.ClawTag
	for _, model in CollectionService:GetTagged(tag) do
		task.spawn(setup, model)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(model)
		task.spawn(setup, model)
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
		local list = perCabinet[model]
		if list then
			for _, c in list do
				c:Disconnect()
			end
		end
		perCabinet[model] = nil
	end)
end

function VenueWheel.start()
	startShowcase()
	startCabinets()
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
		local model = corner:WaitForChild("HeroClaw", 30)
		local promptPart = corner:WaitForChild("WheelPromptPart", 30)
		local prompt = promptPart and promptPart:WaitForChild("WheelPrompt", 30)
		if mine ~= setupId or not model or not model.PrimaryPart then
			return
		end

		-- The prompt opens the same menu as the HUD button, and hides while seated.
		if prompt then
			wirePrompt(prompt, keep, function()
				return mine == setupId
			end)
		end

		-- The dip: the head, cable, prongs and the held capsule go down, close, and lift a capsule. Reduced motion does nothing.
		local moving: { { part: BasePart, base: CFrame, size: Vector3, cable: boolean, capsule: boolean } } = {}
		local flashing: { { part: BasePart, color: Color3, material: Enum.Material } } = {}
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") then
				if d:GetAttribute("ClawMoving") then
					table.insert(
						moving,
						{ part = d, base = d.CFrame, size = d.Size, cable = d.Name == "Cable", capsule = d:GetAttribute("ClawRole") == "capsule" }
					)
				end
				if d:GetAttribute("ClawFlash") then
					table.insert(flashing, { part = d, color = d.Color, material = d.Material })
				end
			end
		end
		local dipStart: number? = nil
		local function pose(offset: number, held: boolean)
			for _, m in moving do
				if m.cable then
					m.part.Size = Vector3.new(m.size.X, m.size.Y + offset, m.size.Z)
					m.part.CFrame = m.base * CFrame.new(0, -offset / 2, 0)
				else
					m.part.CFrame = m.base * CFrame.new(0, -offset, 0)
				end
				if m.capsule then
					m.part.Transparency = if held then 0 else 1
				end
			end
		end
		keep(Net.event("VenueWheelSpin").OnClientEvent:Connect(function()
			if GuiService.ReducedMotionEnabled then
				return
			end
			dipStart = os.clock()
		end))
		keep(RunService.RenderStepped:Connect(function()
			if not dipStart then
				return
			end
			local t = (os.clock() - dipStart) / CLAW.DipSeconds
			if t >= 1 then
				dipStart = nil
				pose(0, false)
				return
			end
			local depth, held = ClawHallPlan.dipAt(t)
			pose(depth * CLAW.DipDepth, held)
		end))

		-- A Legendary win: the claw's neon flashes gold and the sign shows the winner.
		local normalText = {} -- each sign label's own text, noted the first time it is changed
		local celebrations = 0
		local function paint(gold: boolean)
			for _, f in flashing do
				f.part.Color = if gold then GOLD else f.color
				f.part.Material = if gold then Enum.Material.Neon else f.material
			end
		end
		keep(Net.event("VenueWheelWin").OnClientEvent:Connect(function(text)
			if type(text) ~= "string" then
				return
			end
			celebrations += 1
			local thisWin = celebrations
			-- Looked up now: the sign can arrive after the claw does.
			local sign = corner:FindFirstChild("Sign")
			local labels = if sign then signLabels(sign) else {}
			for _, label in labels do
				if normalText[label] == nil then
					normalText[label] = label.Text
				end
				label.Text = text
			end
			-- Pulses: gold for 60 percent of each period, never more than MaxFlashHz a second; reduced motion holds gold, still.
			local period = math.max(Config.VenueWheel.CelebrateSeconds / CLAW.GoldPulses, 1 / CLAW.MaxFlashHz)
			task.spawn(function()
				if GuiService.ReducedMotionEnabled then
					paint(true)
					task.wait(Config.VenueWheel.CelebrateSeconds)
				else
					for _ = 1, CLAW.GoldPulses do
						if celebrations ~= thisWin then
							return
						end
						paint(true)
						task.wait(period * 0.6)
						paint(false)
						task.wait(period * 0.4)
					end
				end
				if celebrations ~= thisWin then
					return
				end
				paint(false)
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
