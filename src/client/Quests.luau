--!nonstrict
-- The quest board's client side (card X2b; docs/ui/x2-quest-board.md): a Goals
-- button in the HUD row with three pips, a panel with the three daily goals, the
-- weekly "goal days" card and the free swap, and toasts for progress, a finished
-- goal, the weekly goal and "All done today". Everything shown comes from the
-- server (QuestState); the client only asks to see its goals and to swap one.
-- No timers, no streaks, nothing that expires: unfinished goals just wait.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local CornerMarks = require(Shared.CornerMarks)
local Net = require(Shared.Net)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Doors = require(script.Parent.Doors)
local Gift = require(script.Parent.Gift)
local Modal = require(script.Parent.Modal)
local Pointer = require(script.Parent.Pointer)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)
local WindowLayout = require(Shared.WindowLayout)

local Quests = {}

local player = Players.LocalPlayer
local Q = Config.Quests

local view: any = nil -- the latest goals from the server
local goalsButton: any = nil -- the Goals door (client/Doors)
local panelGui: ScreenGui
local toastGui: ScreenGui
local panel: Frame? = nil
local panelBody: Frame? = nil
local panelOpen = false
local swapMode = false
local swapping: number? = nil -- the slot whose swap is waiting for the server
local swapToken = 0 -- tells one swap attempt's timeout from the next
local loadToken = 0
local isBusy: () -> boolean = function()
	return false
end
local lastAllDone = false

local REFUSALS = {
	used = "Your swap is used for today.",
	done = "That goal is already done.",
	locked = "Play 1 game to unlock goals.",
	none = "There is no other goal to swap to.",
}

-- Small parts -------------------------------------------------------------------------

local function tween(object: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?)
	if UI.reducedMotion() then
		for k, v in props do
			object[k] = v
		end
		return
	end
	TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- A reward readout: the drawn ticket and the number ("3"), or once it is paid a drawn tick and "+3" (no emoji, no text glyph). It takes
-- the rectangle a label would (AnchorPoint, Position, Size) and puts the icon and the number side by side against its right edge (or
-- its left with `alignLeft`). Returns the holder and the number label.
local function rewardLabel(parent: Instance, props: { [string]: any }, reward: number, done: boolean, textSize: number, alignLeft: boolean?)
	local holder = UI.make("Frame", {
		Name = "Reward",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = if alignLeft then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local color = if done then UI.Colors.Good else UI.Colors.Accent
	local icon
	if done then
		icon = DrawnIcons.draw(nil, "tick", textSize, color, { outline = UI.Colors.Outline })
	else
		icon = DrawnIcons.draw(nil, "ticket", textSize, color)
	end
	icon.LayoutOrder = if done then 2 else 1
	icon.Parent = holder
	local number = UI.make("TextLabel", {
		Name = "Number",
		LayoutOrder = if done then 1 else 2,
		Size = UDim2.fromOffset(0, textSize + 4),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = if done then ("+%d"):format(reward) else tostring(reward),
		TextSize = math.max(textSize, Config.UIKit.MinText),
		TextColor3 = color,
		Parent = holder,
	})
	return holder, number
end

-- A row of round pips; `set(n)` fills the first n.
local function makePips(parent: Instance, count: number, size: number, gap: number): { frame: Frame, set: (number) -> () }
	local frame = UI.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(count * size + (count - 1) * gap, size), Parent = parent })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap), Parent = frame })
	local dots = {}
	for i = 1, count do
		local dot = UI.make("Frame", {
			LayoutOrder = i,
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = UI.Colors.Panel,
			Parent = frame,
		}, { UI.corner(999), UI.stroke(UI.Colors.Muted, 2) })
		if size >= 16 then
			-- a drawn tick (not a typed one), shown on a filled pip
			local tick = DrawnIcons.draw(dot, "tick", math.floor(size * 0.6 + 0.5), UI.Colors.OnGood)
			tick.Name = "Tick"
			tick.AnchorPoint = Vector2.new(0.5, 0.5)
			tick.Position = UDim2.fromScale(0.5, 0.5)
			tick.Visible = false
		end
		dots[i] = dot
	end
	local function set(filled: number)
		for i, dot in dots do
			local on = i <= filled
			dot.BackgroundColor3 = if on then UI.Colors.Good else UI.Colors.Panel
			local tick = dot:FindFirstChild("Tick")
			if tick then
				tick.Visible = on
			end
			dot:FindFirstChildOfClass("UIStroke").Color = if on then UI.Colors.Good else UI.Colors.Muted
		end
	end
	return { frame = frame, set = set }
end

-- A thin progress bar; `set(fraction, animate)`.
local function makeBar(parent: Instance, height: number): { track: Frame, set: (number, boolean?) -> () }
	local track = UI.make("Frame", { BackgroundColor3 = UI.Colors.Panel, Size = UDim2.new(1, 0, 0, height), Parent = parent }, { UI.corner(999) })
	local fill = UI.make("Frame", { BackgroundColor3 = UI.Colors.Accent, Size = UDim2.fromScale(0, 1), Parent = track }, { UI.corner(999) })
	local function set(fraction: number, animate: boolean?)
		fraction = math.clamp(fraction, 0, 1)
		fill.BackgroundColor3 = if fraction >= 1 then UI.Colors.Good else UI.Colors.Accent
		if animate then
			tween(fill, 0.4, { Size = UDim2.fromScale(fraction, 1) })
		else
			fill.Size = UDim2.fromScale(fraction, 1)
		end
	end
	return { track = track, set = set }
end

local function doneToday(): number
	local n = 0
	if view then
		for _, slot in view.slots do
			if slot.doneToday then
				n += 1
			end
		end
	end
	return n
end

-- The Goals button -----------------------------------------------------------------------

local viewedThisSession = false -- the panel has been opened once since joining
local prizeWaiting = false -- a goal finished (its prize paid) since the panel was last opened

local function refreshButton()
	if not goalsButton then
		return
	end
	Doors.setPresent("goals", view ~= nil and view.unlocked == true)
	if view then
		goalsButton.setTicks(doneToday())
	end
	-- The corner mark (R-0052, shared/CornerMarks): a tick for a goal finished since the panel was last opened, else a "!" until
	-- it has been opened once this play session. Session-local; nothing is saved.
	goalsButton.setBadge(CornerMarks.goals({
		unlocked = view ~= nil and view.unlocked == true,
		viewedThisSession = viewedThisSession,
		prizeWaiting = prizeWaiting,
	}))
end

-- Toasts -----------------------------------------------------------------------------------

local queue: { { build: () -> number, at: number, soft: boolean } }
queue = {}
local playing = false
local currentToast: Frame? = nil
local STALE_SECONDS = 20 -- a progress toast that waited this long (a long game) is dropped: the panel has it

-- A busy check that fails open: a broken check must never stop toasts for good.
local function busy(): boolean
	local ok, result = pcall(isBusy)
	return ok and result == true
end

-- A window (the Goals panel, the gift, Style, Wheels, the Mog menu) is open: the toast spot lies over it, so a card waits to be drawn and a
-- card already up is hidden until the window closes (R-0049, ticket ui-wave-cheap-fixes: a "Gift ready" card covered the Goals header).
local function windowOpen(): boolean
	local ok, result = pcall(Modal.isOpen)
	return ok and result == true
end

-- Holds a card for `seconds` of time the player can see it: the clock stops while a window is open.
local function holdCard(seconds: number)
	local shown = 0
	while shown < seconds do
		local dt = task.wait(0.1)
		if not windowOpen() then
			shown += dt
		end
	end
end

local function removeToast()
	local frame = currentToast
	currentToast = nil
	if frame and frame.Parent then
		tween(frame, 0.15, { BackgroundTransparency = 1 })
		task.delay(0.15, function()
			frame:Destroy()
		end)
	end
end

-- Each queued item builds its card and returns how long to hold it; the card is then removed.
local function pump()
	if playing then
		return
	end
	playing = true
	task.spawn(function()
		while #queue > 0 do
			while busy() or windowOpen() do
				task.wait(0.25)
			end
			local item = table.remove(queue, 1)
			if item and not (item.soft and os.clock() - item.at > STALE_SECONDS) then
				local ok, seconds = pcall(item.build)
				if not ok then
					warn("[Quests] a toast failed to build:", seconds)
				elseif type(seconds) == "number" then
					holdCard(seconds)
				end
				removeToast()
				task.wait(0.2)
			end
		end
		playing = false
	end)
end

-- `soft` toasts (progress) may be dropped if they waited too long.
local function enqueue(build: () -> number, soft: boolean?)
	table.insert(queue, { build = build, at = os.clock(), soft = soft == true })
	pump()
end

-- One toast at a time at one spot (R-0050): a card takes the spot from whatever toast is on it, whichever kit drew it (a notice, an
-- aura ribbon or an older card), and the other kits take it from a card through Quests.dropToast.
local TOAST_NAMES = { "Toast", "QuestToast", "AuraToast" }
local function clearSpot()
	for _, name in TOAST_NAMES do
		local old = toastGui:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local function card(height: number, width: number?, accent: boolean?): Frame
	clearSpot()
	local frame = UI.make("Frame", {
		Name = "QuestToast",
		ZIndex = 5,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = toastGui,
	}, { UI.corner(12), UI.stroke(if accent then UI.Colors.Accent else UI.Colors.PanelLight, 2), UI.padding(8) })
	Doors.placeToast(frame, width or 440, height) -- under the doors and the banner, clear of the bottom-left column
	if not UI.reducedMotion() then
		local slide = UI.make("UIScale", { Scale = 0.94, Parent = frame })
		tween(slide, 0.15, { Scale = 1 })
	end
	currentToast = frame
	return frame
end

local function iconTile(parent: Instance, name: string, size: number, check: boolean?): Frame
	local tile = UI.make("Frame", { BackgroundColor3 = UI.Colors.Panel, Size = UDim2.fromOffset(size, size), Parent = parent }, { UI.corner(8) })
	local icon = UI.icon(name, size - 12)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = tile
	if check then
		local badge = UI.make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -6),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = UI.Colors.Good,
			ZIndex = 3,
			Parent = tile,
		})
		local mark = DrawnIcons.draw(badge, "tick", 14, UI.Colors.OnGood)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		badge:SetAttribute("IntendedOverlap", "done check badge on the corner of the icon tile, over the edge of its glyph")
	end
	return tile
end

local function closeOnTap(frame: Frame)
	local hit = UI.make("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 0, Parent = frame })
	hit.Activated:Connect(function()
		if currentToast == frame then
			removeToast()
		else
			frame:Destroy()
		end
	end)
end

local function showProgress(slot: any)
	enqueue(function()
		local frame = card(68)
		iconTile(frame, slot.icon, 36)
		UI.label({
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.new(1, -112, 0, 38),
			Text = slot.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 20,
			Parent = frame,
		})
		local barHolder = UI.make("Frame", { Position = UDim2.new(0, 44, 0, 44), Size = UDim2.new(0, 80, 0, 10), BackgroundTransparency = 1, Parent = frame })
		local bar = makeBar(barHolder, 10)
		bar.set(slot.progress / slot.target, true)
		UI.label({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(70, 24),
			Text = ("%d / %d"):format(slot.progress, slot.target),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = UI.Colors.Muted,
			MinTextSize = 16,
			MaxTextSize = 16,
			Parent = frame,
		})
		closeOnTap(frame)
		Sfx.play("Point", 0.4)
		return Q.ProgressToastSeconds
	end, true)
end

local function showDone(slot: any, reward: number)
	enqueue(function()
		local frame = card(64, nil, true)
		iconTile(frame, slot.icon, 44, true)
		UI.label({
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -150, 0.5, 0),
			Text = "Goal done!",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			Parent = frame,
		})
		UI.label({
			Position = UDim2.new(0, 54, 0.5, 0),
			Size = UDim2.new(1, -150, 0.45, 0),
			Text = slot.text,
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 16,
			Parent = frame,
		})
		local gain = UI.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(86, 34),
			Text = "+0",
			TextColor3 = UI.Colors.Accent,
			TextXAlignment = Enum.TextXAlignment.Right,
			MaxTextSize = 34,
			Parent = frame,
		})
		local pipsHolder = UI.make(
			"Frame",
			{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(86, 14), BackgroundTransparency = 1, Parent = frame }
		)
		local pips = makePips(pipsHolder, #(view and view.slots or { 1, 2, 3 }), 10, 4)
		pips.frame.AnchorPoint = Vector2.new(1, 0)
		pips.frame.Position = UDim2.fromScale(1, 0)
		pips.set(doneToday())
		closeOnTap(frame)
		Sfx.play("Collect", 0.6)
		task.spawn(function()
			local steps = if UI.reducedMotion() then 1 else math.max(1, reward)
			for k = 1, steps do
				if not gain:IsDescendantOf(game) then
					return
				end
				if steps > 1 then
					task.wait(0.13)
				end
				gain.Text = ("+%d"):format(math.floor(reward * k / steps))
			end
			if reward > 0 then
				Sfx.play("Point", 0.5, 1.1)
			end
		end)
		return Q.DoneToastSeconds
	end)
end

local function showWeekly(reward: number)
	enqueue(function()
		local frame = card(96, nil, true)
		local pips = makePips(frame, Q.Weekly.target, 32, 8)
		pips.frame.Position = UDim2.fromOffset(0, 0)
		pips.set(Q.Weekly.target)
		UI.label({
			Position = UDim2.fromOffset(0, 40),
			Size = UDim2.new(1, -110, 0, 32),
			Text = ("%d goal days!"):format(Q.Weekly.target),
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 26,
			Parent = frame,
		})
		UI.label({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(100, 48),
			Text = ("+%d"):format(reward),
			TextColor3 = UI.Colors.Accent,
			TextXAlignment = Enum.TextXAlignment.Right,
			MaxTextSize = 48,
			Parent = frame,
		})
		closeOnTap(frame)
		Sfx.play("LevelUp", 0.7)
		return Q.WeeklyToastSeconds
	end)
end

local function showAllDone()
	enqueue(function()
		local frame = card(150, 440, true)
		local pips = makePips(frame, #view.slots, 40, 10)
		pips.frame.AnchorPoint = Vector2.new(0.5, 0)
		pips.frame.Position = UDim2.new(0.5, 0, 0, 0)
		pips.set(#view.slots)
		UI.label({
			Position = UDim2.fromOffset(0, 46),
			Size = UDim2.new(1, 0, 0, 38),
			Text = "All done today!",
			TextColor3 = UI.Colors.Accent,
			MaxTextSize = 34,
			Parent = frame,
		})
		local total = 0
		for _, slot in view.slots do
			total += slot.reward
		end
		local fromGoals = rewardLabel(frame, { Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 24) }, total, false, 20, true)
		fromGoals.Name = "FromGoals"
		UI.make("TextLabel", {
			LayoutOrder = 3,
			Size = UDim2.fromOffset(0, 24),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = "from goals",
			TextSize = 20,
			TextColor3 = UI.Colors.Text,
			Parent = fromGoals,
		})
		UI.label({
			Position = UDim2.fromOffset(0, 112),
			Size = UDim2.new(1, 0, 0, 20),
			Text = "New goals tomorrow",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			Parent = frame,
		})
		UI.chunkyButton(frame, {
			role = "primary",
			text = "Done",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.fromScale(1, 0),
			size = UDim2.fromOffset(96, 44),
			maxTextSize = 20,
			onClick = function()
				frame:Destroy()
			end,
		})
		Sfx.play("LevelUp", 0.7)
		-- Confetti in the four neons, for about a second, inside the card only (not with reduced motion).
		if not UI.reducedMotion() then
			frame.ClipsDescendants = true
			local neon = { UI.Colors.Pink, UI.Colors.Cyan, UI.Colors.Green, UI.Colors.Orange }
			for i = 1, 16 do
				local bit = UI.make("Frame", {
					Size = UDim2.fromOffset(8, 8),
					Position = UDim2.new(math.random(), 0, 0, -12),
					BackgroundColor3 = neon[i % 4 + 1],
					BorderSizePixel = 0,
					ZIndex = 6,
					Parent = frame,
				})
				tween(bit, 0.8 + math.random() * 0.4, { Position = UDim2.new(bit.Position.X.Scale, 0, 1, 12), BackgroundTransparency = 1 })
			end
		end
		return Q.AllDoneSeconds
	end)
end

local function showNote(text: string, iconName: string)
	enqueue(function()
		local frame = card(52)
		iconTile(frame, iconName, 36)
		UI.label({
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.new(1, -44, 1, 0),
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 20,
			Parent = frame,
		})
		closeOnTap(frame)
		Sfx.play("Collect", 0.4)
		return Q.ProgressToastSeconds
	end)
end

-- The panel ------------------------------------------------------------------------------------

local renderPanel: () -> ()
local openPanel: () -> ()

local function closePanel()
	panelOpen = false
	swapMode = false
	swapping = nil
	if panel then
		panel:Destroy()
		panel = nil
		panelBody = nil
	end
end

-- Show me ----------------------------------------------------------------------------------------

local function nearestSeat(accept: (string) -> boolean): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, model in CollectionService:GetTagged("GameStation") do
		local gameType = model:GetAttribute("GameType")
		local seat = model:FindFirstChild("Seat1")
		if type(gameType) == "string" and accept(gameType) and seat and seat:IsA("BasePart") then
			local prompt = seat:FindFirstChild("SitPrompt")
			local distance = (seat.Position - root.Position).Magnitude
			if prompt and prompt.Enabled and distance < bestDistance then
				best, bestDistance = seat, distance
			end
		end
	end
	return best
end

-- The nearest free regular's body, else nothing (casual aura battles are played in private rings: no arena spot).
local function mogTarget(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local folder = workspace:FindFirstChild("Regulars")
	local best, bestDistance = nil, math.huge
	if root and root:IsA("BasePart") and folder then
		for _, model in folder:GetChildren() do
			local body = model:FindFirstChild("HumanoidRootPart")
			local prompt = body and body:FindFirstChild("MogPrompt")
			if body and body:IsA("BasePart") and prompt and prompt.Enabled then
				local distance = (body.Position - root.Position).Magnitude
				if distance < bestDistance then
					best, bestDistance = body, distance
				end
			end
		end
	end
	return best
end

local function inList(list: { string }, value: string): boolean
	return table.find(list, value) ~= nil
end

-- Where a goal is played: the nearest free cabinet or table for it, or a regular for a mog.
local function showMeTarget(goal: any): BasePart?
	if goal.kind == "mog" then
		return mogTarget()
	elseif goal.kind == "scoreTotal" then
		return nearestSeat(function(gameType)
			return gameType == goal.game
		end)
	elseif goal.kind == "boardGame" then
		return nearestSeat(function(gameType)
			return inList(Q.BoardGames, gameType)
		end)
	elseif goal.kind == "withPlayer" then
		return nearestSeat(function(gameType)
			return inList(Q.BoardGames, gameType) or gameType == "SpellVolley" or gameType == "BrickBuddies"
		end)
	elseif goal.kind == "levelTogether" then
		return nearestSeat(function(gameType)
			return gameType == "BrickBuddies"
		end)
	end
	return nearestSeat(function(gameType)
		return inList(Q.Arcade, gameType)
	end)
end

-- Points at a place to play and says what happened. `isMog` picks the note when no regular is free.
local function pointAt(target: BasePart?, isMog: boolean)
	local result = if target then Pointer.show(target, Q.ShowMeSeconds) else nil
	if result == "ok" then
		Sfx.play("Point", 0.5)
	elseif result == "here" then
		showNote("You're right here!", "flag")
	elseif isMog then
		showNote("Try an aura battle", "help") -- no regular is free to point at
	else
		showNote("Nothing free to show right now", "help")
	end
end

-- The locked panel's Go: closes the panel and points at the nearest free cabinet a player can play alone, because one game
-- unlocks the goals (R-0061). It never moves or seats the player.
local function goPlay()
	closePanel()
	pointAt(
		nearestSeat(function(gameType)
			return inList(Q.Arcade, gameType) and Config.SeatsRequired[gameType] == 1
		end),
		false
	)
end

-- The row's Show me button: closes the panel and points at where to play.
local function showMe(slot: any)
	local goal
	for _, entry in Q.Pool do
		if entry.id == slot.id then
			goal = entry
		end
	end
	closePanel()
	pointAt(if goal then showMeTarget(goal) else nil, goal ~= nil and goal.kind == "mog")
end

local function dailyRow(parent: Instance, slot: any, rowHeight: number, big: boolean)
	local row = UI.make("Frame", { LayoutOrder = slot.index, Size = UDim2.new(1, 0, 0, rowHeight), BackgroundColor3 = UI.Colors.PanelLight, Parent = parent }, {
		UI.corner(8),
		UI.padding(8),
	})
	if slot.done then
		UI.stroke(UI.Colors.Good, 2).Parent = row
	end
	local tileSize = if big then 64 else 48
	local tile = iconTile(row, slot.icon, tileSize, slot.done)
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.fromScale(0, 0.5)

	local swapAvailable = swapMode and not slot.done
	local showAvailable = not swapMode and not slot.done
	local hasAction = swapAvailable or showAvailable
	local actionWidth = if swapAvailable then 72 elseif showAvailable then Config.MenuLayout.QuestGoWidth else 0
	local rewardWidth = Config.MenuLayout.QuestRewardColumn -- the reward and the status ("Done!", "1 / 2") are separate columns with a gap between
	local statusGap = Config.MenuLayout.QuestStatusGap
	local textLeft = tileSize + 8
	local tagged = slot.tag ~= nil and not slot.done and big
	local parts = WindowLayout.goalRow(rowHeight - 16, tagged) -- 16: the row's padding
	local textBlock = UI.make("Frame", {
		Position = UDim2.fromOffset(textLeft, 0),
		Size = UDim2.new(1, -(textLeft + rewardWidth + statusGap + actionWidth + (if hasAction then 8 else 0)), 1, 0),
		BackgroundTransparency = 1,
		Parent = row,
	})
	UI.label({
		Size = UDim2.new(1, 0, 0, parts.title.h),
		Text = slot.text,
		TextColor3 = if slot.done then UI.Colors.Muted else UI.Colors.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		MaxTextSize = if big then 26 else 20,
		MinTextSize = 16,
		Parent = textBlock,
	})
	local barRow = UI.make(
		"Frame",
		{ Position = UDim2.fromOffset(0, parts.bar.y), Size = UDim2.new(1, 0, 0, parts.bar.h), BackgroundTransparency = 1, Parent = textBlock }
	)
	local barHolder = UI.make(
		"Frame",
		{ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, -72, 0, 10), BackgroundTransparency = 1, Parent = barRow }
	)
	local bar = makeBar(barHolder, 10)
	bar.set(slot.progress / slot.target, false)
	UI.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(Config.MenuLayout.QuestStatusWidth, 22),
		Text = if slot.done then "Done!" else ("%d / %d"):format(slot.progress, slot.target),
		TextColor3 = if slot.done then UI.Colors.Good else UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		MinTextSize = 16,
		MaxTextSize = 16,
		Parent = barRow,
	})
	if tagged then
		UI.label({
			Position = UDim2.fromOffset(0, parts.tag.y),
			Size = UDim2.new(1, 0, 0, parts.tag.h),
			Text = slot.tag,
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			Parent = textBlock,
		})
	end
	rewardLabel(row, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(actionWidth + (if hasAction then 8 else 0)), 0.5, 0),
		Size = UDim2.fromOffset(rewardWidth, 30),
	}, slot.reward, slot.done, 20)
	if swapMode and slot.done then
		row.BackgroundTransparency = 0.5
	end
	if showAvailable then
		UI.chunkyButton(row, {
			role = "secondary",
			icon = "play", -- the drawn pointer and the word: "Go" (a labelled button, not a bare triangle)
			text = "Go",
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.fromScale(1, 0.5),
			size = UDim2.fromOffset(Config.MenuLayout.QuestGoWidth, 44),
			maxTextSize = 20,
			onClick = function()
				showMe(slot)
			end,
		}).Name =
			"ShowMe"
	end
	if swapAvailable then
		local button = UI.chunkyButton(row, {
			role = "secondary",
			text = "Swap",
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.fromScale(1, 0.5),
			size = UDim2.fromOffset(72, 44),
			maxTextSize = 20,
			onClick = function()
				if swapping then
					return
				end
				swapping = slot.index
				swapToken += 1
				local token = swapToken
				Net.event("QuestSwap"):FireServer(slot.index)
				renderPanel()
				-- No answer in 3 seconds: leave swap mode, as a refusal does.
				task.delay(3, function()
					if swapping == slot.index and swapToken == token then
						swapping = nil
						swapMode = false
						if panelOpen then
							renderPanel()
						end
					end
				end)
			end,
		})
		if swapping == slot.index then
			UI.setButtonState(button, "loading")
		elseif swapping then
			UI.setButtonState(button, "disabled")
		end
	end
end

local function weeklyCard(parent: Instance, height: number)
	local weekly = view.weekly
	local cardFrame = UI.make("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = UI.Colors.PanelLight, Parent = parent }, {
		UI.corner(12),
		UI.padding(12),
	})
	if weekly.paidThisWeek then
		UI.stroke(UI.Colors.Good, 2).Parent = cardFrame
	end
	local paid = weekly.paidThisWeek
	-- the title, 8, the pips and the reward, then (once paid) 8 and one line: centred up and down in the card
	local stack = UI.make("Frame", {
		Name = "Stack",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, if paid then 86 else 60),
		BackgroundTransparency = 1,
		Parent = cardFrame,
	})
	UI.label({
		Size = UDim2.new(1, 0, 0, 24),
		Text = ("%d goal days"):format(weekly.target),
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 20,
		Parent = stack,
	})
	local pips = makePips(stack, weekly.target, 28, 8) -- 8 apart, so the reward is clear of the third circle in the 196 px column
	pips.frame.Position = UDim2.fromOffset(0, 32)
	pips.set(if paid then weekly.target else weekly.days)
	rewardLabel(stack, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 30), Size = UDim2.fromOffset(80, 32) }, weekly.reward, paid, 26)
	if paid then
		UI.label({
			Position = UDim2.fromOffset(0, 68),
			Size = UDim2.new(1, 0, 0, 18),
			Text = "New one next week",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			Parent = stack,
		})
	end
end

local function swapFooter(parent: Instance, compact: boolean)
	local button = UI.chunkyButton(parent, {
		role = "secondary",
		icon = if swapMode then "cross" else "swap",
		text = if swapMode then "Cancel" else if view.swapUsed then "Swap used" else "Swap",
		size = UDim2.new(1, 0, 0, 44),
		maxTextSize = 20,
		onClick = function()
			swapMode = not swapMode
			swapping = nil
			if not UI.reducedMotion() then
				Sfx.play("BrickPop", 0.3)
			end
			renderPanel()
		end,
	})
	button.LayoutOrder = 10
	if view.swapUsed and not swapMode then
		UI.setButtonState(button, "disabled")
	end
	-- The first-time line shows until the player has finished a goal on any day (a goal day counts).
	local firstTimer = view.slots[1] and doneToday() == 0 and view.weekly.days == 0 and not view.weekly.paidThisWeek
	local captionText = if swapMode then "Pick a goal" elseif view.swapUsed then "Back tomorrow" elseif firstTimer then "No rush!" else "1 free swap"
	local caption = UI.label({
		LayoutOrder = 11,
		Size = UDim2.new(1, 0, 0, if compact then 18 else 22),
		Text = captionText,
		Font = UI.BodyFont,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 16,
		Parent = parent,
	})
	caption.Name = "Caption"
end

-- The lobby board -----------------------------------------------------------------------------------

local boards: { [Instance]: SurfaceGui } = {}
local pendingBoards: { [Instance]: boolean } = {} -- boards waiting for their face to arrive

-- Draws this player's goals on one board: 800 x 600 px, read from where players stand.
local function drawBoard(gui: SurfaceGui)
	for _, child in gui:GetChildren() do
		child:Destroy()
	end
	local back = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.Panel, BorderSizePixel = 0, Parent = gui })
	local boardStar = UI.icon("star", 56)
	boardStar.Position = UDim2.fromOffset(20, 28)
	boardStar.Parent = back
	UI.label({
		Position = UDim2.fromOffset(88, 20),
		Size = UDim2.fromOffset(372, 72),
		Text = "YOUR GOALS",
		TextColor3 = UI.Colors.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 60,
		Parent = back,
	})
	local unlocked = view ~= nil and view.unlocked == true
	if view and view.allDone then
		UI.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(780, 28),
			Size = UDim2.fromOffset(300, 56),
			Text = "All done today!",
			TextColor3 = UI.Colors.Good,
			TextXAlignment = Enum.TextXAlignment.Right,
			MaxTextSize = 40,
			Parent = back,
		})
	end
	for i = 1, #Q.Slots do
		local y = 104 + (i - 1) * 124
		local slot = if unlocked then view.slots[i] else nil
		local row = UI.make("Frame", {
			Position = UDim2.fromOffset(20, y),
			Size = UDim2.fromOffset(760, 112),
			BackgroundColor3 = UI.Colors.PanelLight,
			BackgroundTransparency = if slot then 0 else 0.6,
			BorderSizePixel = 0,
			Parent = back,
		}, { UI.corner(12) })
		if slot then
			if slot.done then
				UI.stroke(UI.Colors.Good, 4).Parent = row
			end
			local tile = UI.make(
				"Frame",
				{ Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(88, 88), BackgroundColor3 = UI.Colors.Panel, Parent = row },
				{ UI.corner(12) }
			)
			local icon = UI.icon(slot.icon, 60)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Parent = tile
			UI.label({
				Position = UDim2.fromOffset(116, 8),
				Size = UDim2.fromOffset(470, 50),
				Text = slot.text,
				TextColor3 = if slot.done then UI.Colors.Muted else UI.Colors.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 44,
				Parent = row,
			})
			local track = UI.make(
				"Frame",
				{ Position = UDim2.fromOffset(116, 72), Size = UDim2.fromOffset(330, 20), BackgroundColor3 = UI.Colors.Panel, Parent = row },
				{ UI.corner(999) }
			)
			UI.make("Frame", {
				Size = UDim2.fromScale(math.clamp(slot.progress / slot.target, 0, 1), 1),
				BackgroundColor3 = if slot.done then UI.Colors.Good else UI.Colors.Accent,
				Parent = track,
			}, { UI.corner(999) })
			UI.label({
				Position = UDim2.fromOffset(460, 60),
				Size = UDim2.fromOffset(150, 44),
				Text = if slot.done then "Done!" else ("%d / %d"):format(slot.progress, slot.target),
				TextColor3 = if slot.done then UI.Colors.Good else UI.Colors.Muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 40,
				Parent = row,
			})
			rewardLabel(
				row,
				{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(150, 64) },
				slot.reward,
				slot.done,
				48
			)
		end
	end
	if not unlocked then
		-- the lock is drawn beside the words (card d656dd): a padlock in the text colour, never an emoji in the string
		local lockRow = UI.make("Frame", {
			Name = "LockedNote",
			Position = UDim2.fromOffset(40, 220),
			Size = UDim2.fromOffset(720, 150),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = back,
		})
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = lockRow,
		})
		if view then
			local lockIcon = UI.icon("lock", 64)
			lockIcon.LayoutOrder = 1
			lockIcon.Parent = lockRow
		end
		UI.label({
			LayoutOrder = 2,
			Size = if view then UDim2.fromOffset(620, 150) else UDim2.fromScale(1, 1),
			Text = if view then "Play 1 game to unlock" else "Loading goals…",
			TextColor3 = UI.Colors.Text,
			MaxTextSize = 56,
			ZIndex = 3,
			Parent = lockRow,
		})
	else
		UI.label({
			Position = UDim2.fromOffset(20, 496),
			Size = UDim2.fromOffset(240, 60),
			Text = "Goal days",
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 40,
			Parent = back,
		})
		local pips = makePips(back, view.weekly.target, 48, 12)
		pips.frame.Position = UDim2.fromOffset(270, 502)
		pips.set(if view.weekly.paidThisWeek then view.weekly.target else view.weekly.days)
		rewardLabel(
			back,
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(780, 492), Size = UDim2.fromOffset(190, 64) },
			view.weekly.reward,
			view.weekly.paidThisWeek,
			48
		)
	end
end

local function refreshBoards()
	for _, gui in boards do
		drawBoard(gui)
	end
end

local function addBoard(model: Instance)
	if boards[model] or pendingBoards[model] then
		return
	end
	-- The model's tag can arrive before its parts do: wait for the face.
	pendingBoards[model] = true
	local face = model:WaitForChild("Face", 15)
	pendingBoards[model] = nil
	if not (face and face:IsA("BasePart")) or boards[model] or not model:IsDescendantOf(workspace) then
		return -- gone while we waited, or already drawn
	end
	local gui = UI.make("SurfaceGui", {
		Name = "Board_Quests",
		Adornee = face,
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(800, 600),
		LightInfluence = 0,
		MaxDistance = Q.Board.MaxDistance,
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	boards[model] = gui
	drawBoard(gui)
	task.spawn(function()
		local prompt = face:WaitForChild("QuestPrompt", 10)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function()
				openPanel()
			end)
		end
	end)
end

local function watchBoards()
	for _, model in CollectionService:GetTagged(Q.Board.Tag) do
		addBoard(model)
	end
	CollectionService:GetInstanceAddedSignal(Q.Board.Tag):Connect(addBoard)
	CollectionService:GetInstanceRemovedSignal(Q.Board.Tag):Connect(function(model)
		local gui = boards[model]
		boards[model] = nil
		if gui then
			gui:Destroy()
		end
	end)
end

-- The locked, loading and error states are one block (R-0061, WindowLayout.goals): the lock, one line and the one thing to do
-- about it. Without a button (loading) the block is centred in the body.
local function emptyBody(body: Frame, fit: any, line: string, action: any?)
	local top = if action then 0 else math.floor((16 + 52) / 2)
	local lockIcon = UI.icon("lock", fit.icon)
	lockIcon.Name = "Lock"
	lockIcon.AnchorPoint = Vector2.new(0.5, 0)
	lockIcon.Position = UDim2.new(0.5, 0, 0, top)
	lockIcon.Parent = body
	UI.label({
		Name = "Line",
		Position = UDim2.fromOffset(0, top + fit.icon + 12),
		Size = UDim2.new(1, 0, 0, fit.line),
		Text = line,
		MaxTextSize = if fit.wide then 26 else 20,
		MinTextSize = Config.UIKit.MinText,
		Parent = body,
	})
	if action then
		local button = UI.chunkyButton(body, {
			role = "primary",
			icon = action.icon,
			text = action.text,
			anchorPoint = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, fit.icon + 12 + fit.line + 16),
			size = UDim2.fromOffset(160, 52),
			maxTextSize = 26,
			onClick = action.onClick,
		})
		button.Name = action.name
		local drawn = button:FindFirstChild("Icon")
		if drawn then
			UI.tintIcon(drawn, UI.Colors.White) -- white like the word beside it, not the dark role tint
		end
	end
end

renderPanel = function()
	if not panel or not panelBody then
		return
	end
	local body = panelBody
	-- The window is as high as this state's content (the cap changes; the window itself stays the screen less its margins).
	local screen = panelGui.AbsoluteSize
	local unlocked = view ~= nil and view.unlocked == true
	local fit = WindowLayout.goals(screen.X, screen.Y, if unlocked then "unlocked" else "locked", if unlocked then #view.slots else 0)
	local constraint = panel:FindFirstChildOfClass("UISizeConstraint")
	if constraint then
		constraint.MaxSize = Vector2.new(fit.w, fit.h)
	end
	-- Clear after the resize: a render that the resize starts at once is cleared here too, so the rows exist once.
	for _, child in body:GetChildren() do
		child:Destroy()
	end
	local title = panel:FindFirstChild("Title", true)
	if title then
		title.Text = if unlocked and view.allDone then "All done today!" else "Daily goals"
	end
	if not view then
		local errored = os.clock() - loadToken > Q.LoadTimeoutSeconds
		emptyBody(
			body,
			fit,
			if errored then "Couldn't load goals." else "Loading goals…",
			if errored
				then {
					name = "TryAgain",
					text = "Try again",
					onClick = function()
						loadToken = os.clock()
						Net.event("QuestRequest"):FireServer()
						renderPanel()
						task.delay(Q.LoadTimeoutSeconds + 0.2, function()
							if panelOpen and not view then
								renderPanel()
							end
						end)
					end,
				}
				else nil
		)
		return
	end
	if not view.unlocked then
		emptyBody(body, fit, "Play 1 game to unlock goals", { name = "Go", text = "Go", icon = "play", onClick = goPlay })
		return
	end
	local compact, big, rowHeight = fit.compact, fit.big, fit.rowH
	if compact then
		local left = UI.make("Frame", { Size = UDim2.new(1, -208, 1, 0), BackgroundTransparency = 1, Parent = body })
		UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = left })
		for _, slot in view.slots do
			dailyRow(left, slot, rowHeight, false)
		end
		local right = UI.make(
			"Frame",
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 196, 1, 0), BackgroundTransparency = 1, Parent = body }
		)
		UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = right })
		weeklyCard(right, fit.weeklyH)
		swapFooter(right, true)
	else
		local column = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
		UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = column })
		for _, slot in view.slots do
			dailyRow(column, slot, rowHeight, big)
		end
		local cardHolder = UI.make("Frame", { LayoutOrder = 8, Size = UDim2.new(1, 0, 0, fit.weeklyH), BackgroundTransparency = 1, Parent = column })
		weeklyCard(cardHolder, fit.weeklyH)
		swapFooter(column, false)
	end
end

openPanel = function()
	if panelOpen then
		return
	end
	Gift.closePanel() -- one panel at a time
	panelOpen = true
	swapMode = false
	swapping = nil
	loadToken = os.clock()
	viewedThisSession = true
	prizeWaiting = false
	refreshButton() -- the corner mark clears
	-- The one window (UI.window): the tilted title tab in gold, the red Close, the body 52 px under the top.
	local frame, bodyFrame, title = UI.window(panelGui, "QuestPanel", Q.PanelMax, { color = UI.windowColor("Quests"), onClose = closePanel })
	title.Text = "Daily goals"
	panel = frame
	panelBody = bodyFrame
	Sfx.play("BrickPop", 0.4)
	Net.event("QuestRequest"):FireServer() -- today's goals, even if a new day began while the server was up
	renderPanel()
	bodyFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if panelOpen then
			renderPanel()
		end
	end)
	task.delay(Q.LoadTimeoutSeconds + 0.2, function()
		if panelOpen and not view then
			renderPanel()
		end
	end)
end

-- What the server sends ----------------------------------------------------------------------------

local function onState(msg: any)
	if type(msg) ~= "table" or type(msg.view) ~= "table" then
		return
	end
	local wasUnlocked = view ~= nil and view.unlocked
	view = msg.view
	refreshButton()
	refreshBoards()

	-- Swap results first, so the panel redraws once.
	if msg.swap then
		local was = swapping
		swapping = nil
		swapMode = false
		if not msg.swap.ok then
			Sfx.play("Denied", 0.5)
			showNote(REFUSALS[msg.swap.reason] or "Couldn't swap that goal.", "heart")
		elseif was then
			Sfx.play("Collect", 0.4)
		end
	end

	local progressShown = 0
	local doneSlots = {}
	for _, payment in msg.payments or {} do
		if payment.kind == "daily" and payment.slot then
			doneSlots[payment.slot] = true
		end
	end
	for _, change in msg.changes or {} do
		local slot = if change.slot then view.slots[change.slot] else nil
		if change.kind == "unlocked" and not wasUnlocked then
			showNote("Goals unlocked!", "star")
			Doors.setPresent("goals", true)
			Doors.attention({ "goals" })
		elseif change.kind == "progress" and slot and not doneSlots[change.slot] and progressShown < Q.MaxProgressToasts then
			progressShown += 1
			showProgress(slot)
		elseif change.kind == "newGoal" and slot then
			if change.swapped and not msg.swap then
				showNote("New goal: " .. slot.text, slot.icon)
			end
			if not panelOpen and not change.swapped and wasUnlocked then
				Doors.attention({ "goals" })
			end
		end
	end
	for _, payment in msg.payments or {} do
		if not panelOpen and (payment.kind == "daily" or payment.kind == "weekly") then
			prizeWaiting = true -- paid already; the tick says "see what you got" until the panel is opened
		end
		if payment.kind == "daily" and payment.slot then
			local slot = view.slots[payment.slot]
			if slot then
				showDone(slot, payment.reward)
			end
		elseif payment.kind == "weekly" then
			showWeekly(payment.reward)
		end
	end
	if view.allDone and not lastAllDone and #(msg.payments or {}) > 0 then
		showAllDone()
	end
	lastAllDone = view.allDone == true
	if prizeWaiting then
		refreshButton()
	end

	if panelOpen then
		renderPanel()
	end
end

-- Setup ----------------------------------------------------------------------------------------------

-- Adds the Goals button to `hud` and starts listening. `busy()` says whether a game, a seat panel or
-- a results card is up, when toasts should wait. `toastParent` is Main's Toasts gui.
function Quests.start(hud: ScreenGui, busyCheck: (() -> boolean)?, toastParent: ScreenGui?)
	if goalsButton then
		return
	end
	isBusy = busyCheck or isBusy
	local playerGui = player:WaitForChild("PlayerGui")
	panelGui = UI.make("ScreenGui", { Name = "Quests", ResetOnSpawn = false, DisplayOrder = 5, Parent = playerGui })
	-- Quest cards live in the shared toast gui (above its notices) so the first-steps line waits for them too.
	toastGui = toastParent
		or UI.make("ScreenGui", { Name = "Toasts", ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })

	-- A window opening over a card that is up hides the card; it comes back when the last window closes (a replacing window closes and
	-- opens in one frame, so the change is looked at next frame).
	Modal.changed:Connect(function(open)
		local frame = currentToast
		if frame and frame.Parent then
			frame.Visible = not open
		end
		if not open then
			task.defer(function()
				local now = currentToast
				if now and now.Parent then
					now.Visible = not windowOpen()
				end
			end)
		end
	end)

	-- The Goals door (docs/ui/hud-doors.md): a clipboard sticker with a word, a tick for each goal done
	-- today and a "!" badge for a new day's goals. It waits for the board to unlock.
	goalsButton = Doors.add("goals", { name = "GoalsButton", icon = "door_goals", present = false, onClick = openPanel })

	-- The daily gift (B1b) shares the panel gui and the toast queue; its door is added by Gift.start.
	Gift.start(hud, panelGui, {
		enqueue = enqueue,
		card = card,
		closeOnTap = closeOnTap,
		iconTile = iconTile,
		makePips = makePips,
		tween = tween,
		removeToast = removeToast,
		closeOtherPanels = closePanel,
	})

	Net.event("QuestState").OnClientEvent:Connect(onState)
	watchBoards()
	-- Ask once the profile has had time to load; the server also waits for it.
	task.delay(3, function()
		Net.event("QuestRequest"):FireServer()
	end)
end

-- Opens the goals panel. Studio only caller: DevCommands("menu", "goals") through Main.client (visual release gate, R-0055).
function Quests.open()
	openPanel()
end

-- Closes the goals panel (Modal: one panel at a time).
function Quests.closePanel()
	closePanel()
end

-- True while a quest or gift card is up or waiting in the queue. FirstHint waits on this, so its line
-- doesn't flash in the 0.05 s gap between two queued cards.
-- Takes the toast spot from the card on it, at once (an aura ribbon or a notice is newer and wins): the card is gone this frame, not
-- fading under the newer one.
function Quests.dropToast()
	local frame = currentToast
	currentToast = nil
	if frame then
		frame:Destroy()
	end
end

function Quests.pending(): boolean
	return playing or #queue > 0 or currentToast ~= nil
end

-- The HUD hides during a game; the Goals button also stays hidden until the board is unlocked.
function Quests.setHudVisible(visible: boolean)
	Gift.setHudVisible(visible)
	refreshButton()
	if not visible then
		closePanel()
	end
end

return Quests
