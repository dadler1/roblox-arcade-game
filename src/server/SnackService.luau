--!nonstrict
-- Snack bar: players on a counter stool (a Seat with the SnackStool
-- attribute) can buy snacks with tickets. Each snack is a Tool that can be
-- used `uses` times, then disappears. Snacks aren't saved.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Snacks = require(Shared.Snacks)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)

local SnackService = {}

local USE_COOLDOWN = 1.2
local busy: { [Player]: boolean } = {}

local function seatedAtCounter(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and seat:GetAttribute("SnackStool") == true
end

local function buildTool(snack: Snacks.Snack): Tool
	local tool = Instance.new("Tool")
	tool.Name = ("%s (%d)"):format(snack.name, snack.uses) -- the backpack shows the name and the uses left; a ToolTip would only repeat it (Backlog 331)
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("SnackId", snack.id)
	tool:SetAttribute("Uses", snack.uses)
	tool.GripPos = Vector3.new(0, -0.2, 0)
	local handle: BasePart? = nil
	for i, spec in snack.parts do
		local part = Instance.new("Part")
		part.Name = if i == 1 then "Handle" else "Piece"
		part.Size = spec.size
		part.Color = spec.color
		part.Material = spec.material or Enum.Material.SmoothPlastic
		if spec.shape then
			part.Shape = spec.shape
			part.Size = spec.size
		end
		part.CanCollide = false
		part.Massless = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if i == 1 then
			handle = part
			-- Cylinders lie along X; stand cups and cans upright.
			if spec.shape == Enum.PartType.Cylinder then
				part.CFrame = CFrame.Angles(0, 0, math.rad(90))
			end
		else
			-- Pieces sit at their offset above the handle (built at the origin),
			-- then get welded on.
			local h = handle :: BasePart
			local rotation = if spec.shape == Enum.PartType.Cylinder then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity
			part.CFrame = CFrame.new(spec.offset or Vector3.zero) * rotation
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = h
			weld.Part1 = part
			weld.Parent = part
		end
		part.Parent = tool
	end
	return tool
end

-- Raises the right arm to the mouth and back, as a simple eat/drink motion.
local function eatMotion(character: Model)
	local upper = character:FindFirstChild("RightUpperArm")
	local shoulder = upper and upper:FindFirstChild("RightShoulder")
	if not shoulder or not shoulder:IsA("Motor6D") then
		local torso = character:FindFirstChild("Torso")
		shoulder = torso and torso:FindFirstChild("Right Shoulder")
	end
	if not shoulder or not shoulder:IsA("Motor6D") then
		return
	end
	local motor = shoulder :: Motor6D
	local rest = motor.C0
	local up = rest * CFrame.Angles(math.rad(110), 0, math.rad(-25))
	local tweenUp = TweenService:Create(motor, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = up })
	tweenUp:Play()
	task.delay(0.6, function()
		if motor.Parent then
			TweenService:Create(motor, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { C0 = rest }):Play()
		end
	end)
end

local function onUse(player: Player, tool: Tool, snack: Snacks.Snack)
	if tool:GetAttribute("Cooling") or player:GetAttribute("InGame") then
		return
	end
	local character = player.Character
	if not character or tool.Parent ~= character then
		return
	end
	tool:SetAttribute("Cooling", true)
	eatMotion(character)
	Net.event("SnackUsed"):FireClient(player, snack.kind)
	local uses = (tool:GetAttribute("Uses") :: number) - 1
	tool:SetAttribute("Uses", uses)
	task.delay(USE_COOLDOWN, function()
		if uses <= 0 then
			tool:Destroy()
		else
			tool.Name = ("%s (%d)"):format(snack.name, uses)
			tool:SetAttribute("Cooling", nil)
		end
	end)
end

local function buy(player: Player, snackId: any): (boolean, string?)
	if type(snackId) ~= "string" then
		return false, "Unknown item."
	end
	local snack = Snacks.get(snackId)
	if not snack then
		return false, "Unknown item."
	end
	if busy[player] then
		return false, nil -- ignore double taps
	end
	if not seatedAtCounter(player) then
		return false, "Sit at the snack bar counter to order."
	end
	local p = DataService.get(player)
	if not p then
		return false, "Still loading your profile."
	end
	if p.tickets < snack.price then
		return false, ("You need %d more tickets."):format(snack.price - p.tickets)
	end
	busy[player] = true
	DataService.addTickets(player, -snack.price, AnalyticsEvents.snack(snack.id))
	local tool = buildTool(snack)
	tool.Activated:Connect(function()
		onUse(player, tool, snack)
	end)
	tool.Parent = player:FindFirstChildOfClass("Backpack")
	task.delay(0.4, function()
		busy[player] = nil
	end)
	return true, nil
end

function SnackService.start()
	Net.func("BuySnack").OnServerInvoke = buy
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
	-- Snacks are put away while playing a game.
	local function watch(player: Player)
		player:GetAttributeChangedSignal("InGame"):Connect(function()
			if player:GetAttribute("InGame") then
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid:UnequipTools()
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return SnackService
