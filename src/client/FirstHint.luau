--!nonstrict
-- The first-session hint: one line at the top of the screen, a gold beam from
-- the player's feet to a target and a bobbing arrow over it. The server's
-- `guide` is the stage (FirstSteps.stage):
--   "cabinet"  the nearest free solo cabinet; a new player's first seconds show
--              the pitch on the line
--   "arena"    after the first match: a tutorial regular (its habit as the
--              line) or, if none is free, the arena's challenge pad. Offered in
--              one session only and gives up after a while. Only while aura
--              battles are live.
--   "claw"     after the first match (R-0076): the Basic Claw's price and the
--              balance on the line; the arrow on the nearest Basic claw cabinet
--              once the player can pay, else on a guide cabinet. One session
--              only; the server ends it at the first claw play (FirstSpin).
-- It hides while seated, in a menu or under a toast, can be skipped with the x,
-- and is gone for good once a mog starts. Nothing here forces a mog or pays
-- tickets, and it never points at the shop. FirstSteps holds the rules.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local ClawHallPlan = require(Shared.ClawHallPlan)
local CloseLayout = require(Shared.CloseLayout)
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
local line: Frame -- the panel
local maxWidth = Config.FirstSteps.MaxWidth -- px: its width when no banner shows (while one does, it takes the banner's)
local beam: Beam? = nil
local pointerEnd: Attachment? = nil -- sits on the target part
local arrow: BillboardGui? = nil
local targetSeat: BasePart? = nil
-- What is in the world right now, kept up to date by tag signals so it stays right when parts of
-- the venue stream in and out (a one-time scan at start would miss anything that arrives later).
local stations: { [Instance]: boolean } = {} -- every GameStation model that is loaded
local claws: { [Instance]: boolean } = {} -- every claw cabinet (Config.Venue.ClawTag) that is loaded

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
	if stage == "arena" and Config.AuraBattles.Live ~= true then
		return nil -- R-0066: the arena hint points at a regular to battle; there is none while battles are hidden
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

-- Puts the line under the doors and the banner: on the banner's axis and width while it shows, else centred; cut to the room above the
-- bottom-left column, and hidden when that is too little (R-0049 findings 2 and 4). The beam and arrow are not the line's.
local function placeLine()
	if not (line and line.Parent) then
		return
	end
	local r = Doors.hintRect(maxWidth, 52)
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.new(0, r.cx, 0, r.top)
	line.Size = UDim2.fromOffset(r.w, r.h)
	line.Visible = r.fits
end

local function buildLine()
	gui = UI.make("ScreenGui", { Name = "FirstHint", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, Parent = playerGui })
	local frame = UI.make("Frame", {
		Name = "Line",
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(12), UI.stroke(UI.Colors.Frame, 2) })
	line = frame
	placeLine()
	Doors.onChanged(placeLine) -- stay under the doors and the banner when one appears or the screen turns
	textLabel = UI.label({
		Name = "Text",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -(12 + CloseLayout.reserve()), 1, 0), -- clear of the X
		Text = "",
		TextScaled = false,
		TextSize = if workspace.CurrentCamera.ViewportSize.X >= 600 then 20 else 16,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	-- The X: skips the hint for this session.
	UI.closeButton(frame, {
		name = "Dismiss",
		onClick = function()
			dismissed = true
		end,
	})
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

-- The nearest free solo cabinet (FirstSteps.pickTarget) and its seat.
local function nearestCabinet(from): (any, BasePart?)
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
	return target, if target then seats[target.name] else nil
end

-- The nearest free solo cabinet's seat; also writes the line (the pitch first).
local function cabinetTarget(from): BasePart?
	local target, seat = nearestCabinet(from)
	local pitch = FirstSteps.showPitch("cabinet", pitchShown)
	textLabel.Text = if pitch then FirstSteps.pitchLine() else FirstSteps.line(target)
	maxWidth = if pitch then Config.FirstSteps.PitchMaxWidth else Config.FirstSteps.MaxWidth
	placeLine()
	return seat
end

-- The claw stage: the line shows the claw's price and the balance. Once the player can pay, the arrow sits on the
-- nearest claw cabinet's PromptPart (none loaded: no beam, the line still shows); until then on a guide cabinet.
local function clawTarget(from): BasePart?
	local p = State.profile
	local restricted = player:GetAttribute("ShopRestricted") ~= false
	local text, canPay = FirstSteps.clawLine(p.tickets, p.paidTickets, restricted)
	textLabel.Text = text
	maxWidth = Config.FirstSteps.MaxWidth
	placeLine()
	if not canPay then
		local _, seat = nearestCabinet(from)
		return seat
	end
	-- Keyed by the Instance, so two cabinets with the same name never overwrite each other; `name` is only the tie-break.
	local candidates, parts = {}, {}
	for model in claws do
		local promptPart = model:FindFirstChild("PromptPart")
		local prompt = promptPart and promptPart:FindFirstChild("ClawPrompt")
		if promptPart and promptPart:IsA("BasePart") and prompt and prompt:IsA("ProximityPrompt") then
			local at = promptPart.Position
			local tier = model:GetAttribute(ClawHallPlan.TagAttribute)
			local candidate = {
				name = model:GetFullName(),
				tier = if type(tier) == "string" then tier else nil,
				x = at.X,
				y = at.Y,
				z = at.Z,
				enabled = prompt.Enabled,
			}
			table.insert(candidates, candidate)
			parts[candidate] = promptPart
		end
	end
	local pick = FirstSteps.pickClaw(candidates, from)
	return if pick then parts[pick] else nil
end

-- Keeps `set` current from the tag's signals, so it stays right while parts of the venue stream in and out.
local function track(tag: string, set: { [Instance]: boolean })
	for _, model in CollectionService:GetTagged(tag) do
		set[model] = true
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(model)
		set[model] = true
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
		set[model] = nil
	end)
end

-- Keeps `stations` and `claws` current. (The arena's challenge pad is a prop now: casual aura battles are
-- played in private rings, so the hint never points at the arena.)
local function watchWorld()
	track("GameStation", stations)
	track(Config.Venue.ClawTag, claws)
end

-- The nearest free tutorial regular's body (else the nearest free regular, else none); also writes the line.
local function regularTarget(from): BasePart?
	local candidates, roots = {}, {}
	local folder = workspace:FindFirstChild("Regulars")
	for _, model in if folder then folder:GetChildren() else {} do
		local def = Regulars.get(model:GetAttribute("RegularId"))
		local root = model:FindFirstChild("HumanoidRootPart")
		if def and root and root:IsA("BasePart") then
			local prompt = root:FindFirstChild("MogPrompt")
			local p = root.Position
			table.insert(candidates, {
				key = def.key,
				name = def.name,
				clashTell = def.clashTell,
				x = p.X,
				y = p.Y,
				z = p.Z,
				free = prompt ~= nil and prompt.Enabled,
			})
			roots[def.key] = root
		end
	end
	local pick = FirstSteps.pickRegular(candidates, from)
	textLabel.Text = FirstSteps.arenaLine(pick)
	maxWidth = Config.FirstSteps.MaxWidth
	placeLine()
	return if pick then roots[pick.key] else nil
end

local function retarget(stage: string)
	local _, root = character()
	if not root then
		return
	end
	local at = root.Position
	local from = { x = at.X, y = at.Y, z = at.Z }
	if stage == "arena" then
		setTarget(regularTarget(from))
	elseif stage == "claw" then
		setTarget(clawTarget(from))
	else
		setTarget(cabinetTarget(from))
	end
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
			if shownStage ~= nil and State.profile.guide == nil then
				break -- the server ended the hint (a claw play, a prize, a mog): it never comes back this session
			end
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
				-- With no target, try again each tick; but in the claw stage with no claw streamed in, only every
				-- RetargetSeconds (the tag signal fills `claws`, and the next timed retarget picks it up).
				local eager = not targetSeat and not (stage == "claw" and next(claws) == nil)
				if since >= Config.FirstSteps.RetargetSeconds or eager then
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
