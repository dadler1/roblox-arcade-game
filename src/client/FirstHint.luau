--!nonstrict
-- The first-session hint: one line at the top of the screen, a gold beam from
-- the player's feet to a target and a bobbing arrow over it. The server's
-- `guide` is the stage (FirstSteps.stage):
--   "cabinet"  the nearest free solo cabinet; a new player's first seconds show
--              the pitch on the line
--   "arena"    after the first match: a tutorial regular (its habit as the
--              line) or, if none is free, the arena's challenge pad. Offered in
--              one session only and gives up after a while.
-- It hides while seated, in a menu or under a toast, can be skipped with the x,
-- and is gone for good once a mog starts. Nothing here forces a mog or pays
-- tickets. FirstSteps holds the rules.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local FirstSteps = require(Shared.FirstSteps)
local Net = require(Shared.Net)
local Regulars = require(Shared.Regulars)
local Doors = require(script.Parent.Doors)
local Modal = require(script.Parent.Modal)
local Quests = require(script.Parent.Quests)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FirstHint = {}

local ARROW_HEIGHT = 4 -- studs above the seat

local matchDone = false -- a match result arrived this session (the server sends the arena stage next)
local mogged = false -- a mog started this session
local dismissed = false -- the player tapped the x
local pitchShown = 0 -- seconds the pitch has been on screen
local arenaShown = 0 -- seconds the arena hint has been on screen
local shownStage: string? = nil

local gui: ScreenGui
local textLabel: TextLabel
local widthLimit: UISizeConstraint
local beam: Beam? = nil
local pointerEnd: Attachment? = nil -- sits on the target part
local arrow: BillboardGui? = nil
local targetSeat: BasePart? = nil
-- What is in the world right now, kept up to date by tag signals so it stays right when parts of
-- the venue stream in and out (a one-time scan at start would miss anything that arrives later).
local stations: { [Instance]: boolean } = {} -- every GameStation model that is loaded
local padGroup: Instance? = nil -- the arena's ChallengePad (tagged Config.Venue.ChallengePadTag)
local padPart: BasePart? = nil -- its RingInner, found when needed

local function character(): (Model?, BasePart?)
	local c = player.Character
	return c, c and c:FindFirstChild("HumanoidRootPart")
end

-- The stage to show, or nil. A finished match waits for the server to send the arena stage.
local function currentStage(): string?
	if mogged or dismissed then
		return nil
	end
	local stage = State.profile.guide
	if stage == "cabinet" and matchDone then
		return nil
	end
	return stage
end

local function wanted(): boolean
	if player:GetAttribute("InGame") then
		return false
	end
	local c = character()
	local humanoid = c and c:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.Sit then
		return false
	end
	-- A panel (Modal: Menus, goals, gift or the mog menu) or a toast has the screen: wait for it.
	if Modal.isOpen() then
		return false
	end
	local menus = playerGui:FindFirstChild("Menus")
	if menus and menus:FindFirstChildWhichIsA("Frame") then
		return false
	end
	-- The waiting panel or the results panel (the Seat gui holds only those).
	local seat = playerGui:FindFirstChild("Seat")
	if seat and seat:FindFirstChildWhichIsA("Frame") then
		return false
	end
	local toasts = playerGui:FindFirstChild("Toasts")
	if toasts and (toasts:FindFirstChild("Toast") or toasts:FindFirstChild("QuestToast")) then
		return false
	end
	-- The goals or gift panel is open.
	local quests = playerGui:FindFirstChild("Quests")
	if quests and quests:FindFirstChildWhichIsA("Frame") then
		return false
	end
	-- A quest or gift card still waiting in the queue (the gap between two cards has no toast on screen).
	return not Quests.pending()
end

local function buildLine()
	gui = UI.make("ScreenGui", { Name = "FirstHint", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, Parent = playerGui })
	local frame = UI.make("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Doors.below()), -- under the doors
		Size = UDim2.new(0.8, 0, 0, 52),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(12), UI.stroke(UI.Colors.Accent, 2) })
	widthLimit = UI.make("UISizeConstraint", { MaxSize = Vector2.new(Config.FirstSteps.MaxWidth, 52), Parent = frame })
	Doors.onChanged(function() -- stay under the doors when one appears or the screen turns
		if frame.Parent then
			frame.Position = UDim2.new(0.5, 0, 0, Doors.below())
		end
	end)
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
	-- Quiet x: skips the hint for this session.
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
	if RunService:IsStudio() then
		-- Studio-only beacon for the rehearsal (read in the Client datamodel): what the hint points at now.
		player:SetAttribute("FirstHintTarget", if seat and seat.Parent then seat.Parent.Name else "")
	end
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

-- The nearest free solo cabinet's seat; also writes the line (the pitch first).
local function cabinetTarget(from): BasePart?
	local candidates, seats = {}, {}
	for model in stations do
		local gameType = model:GetAttribute("GameType")
		local seat = model:FindFirstChild("Seat1")
		if type(gameType) == "string" and seat and seat:IsA("BasePart") then
			local prompt = seat:FindFirstChild("SitPrompt")
			local p = seat.Position
			table.insert(candidates, { name = model.Name, gameType = gameType, x = p.X, y = p.Y, z = p.Z, free = prompt ~= nil and prompt.Enabled })
			seats[model.Name] = seat
		end
	end
	local target = FirstSteps.pickTarget(candidates, from)
	local pitch = FirstSteps.showPitch("cabinet", pitchShown)
	textLabel.Text = if pitch then FirstSteps.pitchLine() else FirstSteps.line(target)
	widthLimit.MaxSize = Vector2.new(if pitch then Config.FirstSteps.PitchMaxWidth else Config.FirstSteps.MaxWidth, 52)
	return if target then seats[target.name] else nil
end

-- The arena's challenge pad: where the arrow points when no tutorial regular is free.
local function arenaPad(): BasePart?
	if padPart and padPart:IsDescendantOf(workspace) then
		return padPart
	end
	local ring = padGroup and padGroup:FindFirstChild("RingInner")
	padPart = if ring and ring:IsA("BasePart") then ring else nil
	return padPart
end

-- Keeps `stations` and `padGroup` current from the tag signals.
local function watchWorld()
	for _, model in CollectionService:GetTagged("GameStation") do
		stations[model] = true
	end
	CollectionService:GetInstanceAddedSignal("GameStation"):Connect(function(model)
		stations[model] = true
	end)
	CollectionService:GetInstanceRemovedSignal("GameStation"):Connect(function(model)
		stations[model] = nil
	end)
	local padTag = Config.Venue.ChallengePadTag
	padGroup = CollectionService:GetTagged(padTag)[1]
	CollectionService:GetInstanceAddedSignal(padTag):Connect(function(group)
		padGroup, padPart = group, nil
	end)
	CollectionService:GetInstanceRemovedSignal(padTag):Connect(function(group)
		if group == padGroup then
			padGroup, padPart = nil, nil
		end
	end)
end

-- The nearest free tutorial regular's body; also writes the line (its habit).
local function regularTarget(from): BasePart?
	local candidates, roots = {}, {}
	local folder = workspace:FindFirstChild("Regulars")
	for _, model in if folder then folder:GetChildren() else {} do
		local def = Regulars.get(model:GetAttribute("RegularId"))
		local root = model:FindFirstChild("HumanoidRootPart")
		if def and root and root:IsA("BasePart") then
			local prompt = root:FindFirstChild("MogPrompt")
			local p = root.Position
			table.insert(candidates, { key = def.key, name = def.name, tell = def.tell, x = p.X, y = p.Y, z = p.Z, free = prompt ~= nil and prompt.Enabled })
			roots[def.key] = root
		end
	end
	local pick = FirstSteps.pickRegular(candidates, from)
	textLabel.Text = FirstSteps.arenaLine(pick)
	widthLimit.MaxSize = Vector2.new(Config.FirstSteps.MaxWidth, 52)
	return if pick then roots[pick.key] else arenaPad()
end

local function retarget(stage: string)
	local _, root = character()
	if not root then
		return
	end
	local at = root.Position
	local from = { x = at.X, y = at.Y, z = at.Z }
	setTarget(if stage == "arena" then regularTarget(from) else cabinetTarget(from))
end

local function hide()
	gui.Enabled = false
	setTarget(nil)
end

function FirstHint.start()
	buildLine()
	watchWorld()
	Modal.changed:Connect(function(open)
		if open then
			hide() -- at once, not at the next 0.25 s poll
		end
	end)
	Net.event("MatchResult").OnClientEvent:Connect(function()
		matchDone = true
		hide()
	end)
	-- A mog (any opponent) ends the hint for good.
	Net.event("MogState").OnClientEvent:Connect(function(msg)
		if type(msg) == "table" and msg.kind == "start" then
			mogged = true
			hide()
		end
	end)

	-- The arrow bobs, unless motion is reduced.
	RunService.Heartbeat:Connect(function()
		if arrow and arrow.Enabled and not GuiService.ReducedMotionEnabled then
			arrow.StudsOffsetWorldSpace = Vector3.new(0, ARROW_HEIGHT + math.sin(os.clock() * 4) * Config.FirstSteps.ArrowBob, 0)
		end
	end)

	task.spawn(function()
		local since = 0
		while not (mogged or dismissed or FirstSteps.arenaExpired(arenaShown)) do
			local stage = currentStage()
			if stage and wanted() and ensureWorld() then
				gui.Enabled = true
				if stage ~= shownStage then
					shownStage = stage
					since = Config.FirstSteps.RetargetSeconds -- a new stage: retarget at once
				end
				if stage == "arena" then
					arenaShown += 0.25
				else
					pitchShown += 0.25
				end
				since += 0.25
				if since >= Config.FirstSteps.RetargetSeconds or not targetSeat then
					since = 0
					retarget(stage)
				end
			else
				since = Config.FirstSteps.RetargetSeconds -- retarget at once when it comes back
				if gui.Enabled then
					hide()
				end
			end
			task.wait(0.25)
		end
		hide()
	end)
end

return FirstHint
