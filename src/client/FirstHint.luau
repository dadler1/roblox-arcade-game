--!nonstrict
-- The first-session hint: one line at the top of the screen, a gold beam from
-- the player's feet to the nearest free solo cabinet and a bobbing arrow over
-- its seat. It shows only while the server says `guide` (a new profile), hides
-- while seated, in a menu or under a toast, and is gone for good after the
-- first match result. Nothing here pays tickets. FirstSteps holds the rules.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local FirstSteps = require(Shared.FirstSteps)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FirstHint = {}

local ARROW_HEIGHT = 4 -- studs above the seat

local done = false -- a match result arrived this session
local dismissed = false -- the player tapped the x

local gui: ScreenGui
local textLabel: TextLabel
local beam: Beam? = nil
local pointerEnd: Attachment? = nil -- sits on the target seat
local arrow: BillboardGui? = nil
local targetSeat: BasePart? = nil

local function character(): (Model?, BasePart?)
	local c = player.Character
	return c, c and c:FindFirstChild("HumanoidRootPart")
end

local function wanted(): boolean
	if done or dismissed or not State.profile.guide then
		return false
	end
	if player:GetAttribute("InGame") then
		return false
	end
	local c = character()
	local humanoid = c and c:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.Sit then
		return false
	end
	-- A menu or a toast has the screen: wait for it.
	local menus = playerGui:FindFirstChild("Menus")
	if menus and menus:FindFirstChildWhichIsA("Frame") then
		return false
	end
	local toasts = playerGui:FindFirstChild("Toasts")
	return not (toasts and toasts:FindFirstChild("Toast"))
end

local function buildLine()
	gui = UI.make("ScreenGui", { Name = "FirstHint", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, Parent = playerGui })
	local frame = UI.make("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.new(0.8, 0, 0, 52),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(12), UI.stroke(UI.Colors.Accent, 2) })
	UI.make("UISizeConstraint", { MaxSize = Vector2.new(Config.FirstSteps.MaxWidth, 52), Parent = frame })
	textLabel = UI.label({
		Name = "Text",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -62, 1, 0),
		Text = "",
		TextScaled = false,
		TextSize = if workspace.CurrentCamera.ViewportSize.X >= 600 then 20 else 16,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	-- Quiet x: dismisses the hint for this session.
	local close = UI.button({
		Name = "Dismiss",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(Config.UIKit.MinTap, Config.UIKit.MinTap),
		Text = "×",
		BackgroundTransparency = 1,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 30,
		Parent = frame,
	}, function()
		dismissed = true
	end)
	close.AutoButtonColor = false
end

-- The beam and arrow, made once per character and reused.
local function ensureWorld(): boolean
	local _, root = character()
	if not root then
		return false
	end
	if not (beam and beam.Parent and beam.Attachment0 and beam.Attachment0.Parent == root) then
		if beam then
			beam:Destroy()
		end
		local start = UI.make("Attachment", { Name = "FirstHintStart", Position = Vector3.new(0, -2.5, 0), Parent = root })
		pointerEnd = pointerEnd or UI.make("Attachment", { Name = "FirstHintEnd", Position = Vector3.new(0, 2, 0) })
		beam = UI.make("Beam", {
			Name = "FirstHintBeam",
			Attachment0 = start,
			Attachment1 = pointerEnd,
			Color = ColorSequence.new(UI.Colors.Accent),
			Width0 = Config.FirstSteps.BeamWidth,
			Width1 = Config.FirstSteps.BeamWidth,
			Transparency = NumberSequence.new(0.15),
			LightEmission = 1,
			FaceCamera = true,
			Segments = 1,
			Parent = root,
		})
	end
	if not arrow then
		arrow = UI.make("BillboardGui", {
			Name = "FirstHintArrow",
			AlwaysOnTop = true,
			Size = UDim2.fromOffset(48, 48),
			StudsOffsetWorldSpace = Vector3.new(0, ARROW_HEIGHT, 0),
			ResetOnSpawn = false,
			Enabled = false,
			Parent = playerGui,
		}, {
			UI.label({ Size = UDim2.fromScale(1, 1), Text = "▼", TextColor3 = UI.Colors.Accent, MaxTextSize = 44 }),
		})
	end
	return true
end

local function setTarget(seat: BasePart?)
	targetSeat = seat
	if pointerEnd and not pcall(function()
		pointerEnd.Parent = seat
	end) then
		-- The old seat was destroyed (a venue rebuild) and took the attachment
		-- with it: start again with a fresh one.
		pointerEnd = nil
		if beam then
			beam:Destroy()
			beam = nil
		end
	end
	if arrow then
		local billboard: any = arrow
		billboard.Adornee = seat
		billboard.Enabled = seat ~= nil
	end
	if beam then
		beam.Enabled = seat ~= nil
	end
end

local function retarget()
	local _, root = character()
	if not root then
		return
	end
	local candidates, seats = {}, {}
	for _, model in CollectionService:GetTagged("GameStation") do
		local gameType = model:GetAttribute("GameType")
		local seat = model:FindFirstChild("Seat1")
		if type(gameType) == "string" and seat and seat:IsA("BasePart") then
			local prompt = seat:FindFirstChild("SitPrompt")
			local p = seat.Position
			table.insert(candidates, { name = model.Name, gameType = gameType, x = p.X, y = p.Y, z = p.Z, free = prompt ~= nil and prompt.Enabled })
			seats[model.Name] = seat
		end
	end
	local at = root.Position
	local target = FirstSteps.pickTarget(candidates, { x = at.X, y = at.Y, z = at.Z })
	textLabel.Text = FirstSteps.line(target)
	setTarget(if target then seats[target.name] else nil)
end

local function hide()
	gui.Enabled = false
	setTarget(nil)
end

function FirstHint.start()
	buildLine()
	Net.event("MatchResult").OnClientEvent:Connect(function()
		done = true
		hide()
	end)

	-- The arrow bobs, unless motion is reduced.
	RunService.Heartbeat:Connect(function()
		if arrow and arrow.Enabled and not GuiService.ReducedMotionEnabled then
			arrow.StudsOffsetWorldSpace = Vector3.new(0, ARROW_HEIGHT + math.sin(os.clock() * 4) * Config.FirstSteps.ArrowBob, 0)
		end
	end)

	task.spawn(function()
		local since = 0
		while not done do
			if wanted() and ensureWorld() then
				gui.Enabled = true
				since += 0.25
				if since >= Config.FirstSteps.RetargetSeconds or not targetSeat then
					since = 0
					retarget()
				end
			else
				since = Config.FirstSteps.RetargetSeconds -- retarget at once when it comes back
				if gui.Enabled then
					hide()
				end
			end
			task.wait(0.25)
		end
	end)
end

return FirstHint
