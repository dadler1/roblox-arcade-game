--!nonstrict
-- Client entry point: HUD, seat panels, game screens, results, menus,
-- chat announcements and the spinning prize wheel decoration.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local BestScores = require(Shared.BestScores)
local ArcadeLook = require(script.Parent.ArcadeLook)
local Boards = require(script.Parent.Boards)
local FirstHint = require(script.Parent.FirstHint)
local GameShell = require(script.Parent.GameShell)
local HudLayout = require(Shared.HudLayout)
local Icons = require(script.Parent.Icons)
local Menus = require(script.Parent.Menus)
local Mog = require(script.Parent.Mog)
local Quests = require(script.Parent.Quests)
local Tournament = require(script.Parent.Tournament)
local Sfx = require(script.Parent.Sfx)
local Sprint = require(script.Parent.Sprint)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)
local VenueWheel = require(script.Parent.VenueWheel)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Sprint.start()
ArcadeLook.start()

local GameUIs: { [string]: any } = {
	Checkers = require(script.Parent.Games.Checkers),
	Mancala = require(script.Parent.Games.Mancala),
	FourInRow = require(script.Parent.Games.FourInRow),
	Snake = require(script.Parent.Games.Snake),
	SpellVolley = require(script.Parent.Games.SpellVolley),
	BrickBuddies = require(script.Parent.Games.BrickBuddies),
	SnackDrop = require(script.Parent.Games.SnackDrop),
	BasketToss = require(script.Parent.Games.BasketToss),
	RunEscape = require(script.Parent.Games.RunEscape),
	MountainRacers = require(script.Parent.Games.MountainRacers),
}

-- HUD ---------------------------------------------------------------------------

-- The player list isn't used and catches taps meant for the HUD. The
-- backpack stays on for snack bar items.
local StarterGui = game:GetService("StarterGui")
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local hud: ScreenGui = UI.make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, Parent = playerGui })

-- The menu dock (card HUD1): Spin!, Customize, Emotes and How to Play. Where the
-- buttons sit depends on the screen (HudLayout): a 2x2 icon grid under the ticket
-- counter on a phone in landscape, an icon column on a phone held upright, a
-- captioned column on a tablet. Nothing scales. The holder is a transparent
-- full-screen frame, so the buttons use the Hud's own pixels.
local UserInputService = game:GetService("UserInputService")
local menuColumn = UI.make("Frame", { Name = "MenuColumn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = hud })

-- Buttons grow a little under the pointer and dip when pressed.
local function bouncy(b: GuiButton)
	local scale = UI.make("UIScale", { Parent = b })
	local function to(v: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.06)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.06)
	end)
end

local function shopOffered(): boolean
	return player:GetAttribute("ShopRestricted") == false and next(State.profile.inventory) ~= nil
end

local ticketButton = UI.button({
	Name = "TicketButton",
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(168, 48),
	Text = "",
	BackgroundColor3 = Color3.new(1, 1, 1),
	Parent = hud,
}, function()
	-- The shop is offered only after the first spin, and never to players
	-- in places where paid random items are restricted.
	if shopOffered() then
		Menus.openShop()
	else
		Menus.openWheels()
	end
end)
UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Colors.PanelLight, UI.Colors.Panel), Parent = ticketButton })
UI.stroke(UI.Colors.Accent, 2).Parent = ticketButton
UI.corner(999).Parent = ticketButton
bouncy(ticketButton)
local ticketLabel = UI.label({ Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(6, 0), Text = "🎟 0", MaxTextSize = 28, Parent = ticketButton })
-- A "+" chip says the counter is also the way into the shop, when it is.
local plus = UI.label({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(30, 30),
	Text = "+",
	TextColor3 = Color3.fromRGB(30, 24, 10),
	BackgroundTransparency = 0,
	BackgroundColor3 = UI.Colors.Accent,
	MaxTextSize = 24,
	Visible = false,
	Parent = ticketButton,
})
UI.corner(999).Parent = plus
local ticketScale = UI.make("UIScale", { Parent = ticketLabel })
local boostBadge = UI.label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 6, 0, -10),
	Size = UDim2.fromOffset(46, 22),
	BackgroundTransparency = 0,
	BackgroundColor3 = UI.Colors.Good,
	Text = "2×",
	TextColor3 = Color3.fromRGB(10, 40, 20),
	Visible = false,
	MaxTextSize = 16,
	Parent = ticketButton,
})
UI.corner(8).Parent = boostBadge

local DOCK = {
	{ id = "Spin", name = "SpinButton", icon = "wheel", caption = "Spin!", open = Menus.openWheels },
	{ id = "Customize", name = "CustomizeButton", icon = "customize", caption = "Customize", open = Menus.openCustomize },
	{ id = "Emotes", name = "EmotesButton", icon = "emote", caption = "Emotes", open = Menus.openEmotes },
	{ id = "HowToPlay", name = "HowtoPlayButton", icon = "help", caption = "How to Play", open = Menus.openHowToPlay },
}
local dockButtons: { TextButton } = {}
for i, item in DOCK do
	local button = UI.chunkyButton(menuColumn, { role = "secondary", text = "", icon = item.icon, maxTextSize = 28, onClick = item.open })
	button.Name = item.name
	button.LayoutOrder = i
	dockButtons[i] = button
end
local spinButton = dockButtons[1]
-- Spin! keeps its pink identity (never the gold primary).
local spinStroke = spinButton:FindFirstChildOfClass("UIStroke") :: UIStroke
spinStroke.Color = UI.Colors.Pink

-- Sizes and places the dock for the current screen. Runs again when the screen changes shape.
local function layoutDock()
	local layout = HudLayout.dock(hud.AbsoluteSize, UserInputService.TouchEnabled, #dockButtons)
	for i, button in dockButtons do
		local item = DOCK[i]
		local glyph = Icons[item.icon].glyph
		button.Size = UDim2.fromOffset(layout.cell.X, layout.cell.Y)
		button.Position = UDim2.fromOffset(layout.positions[i].X, layout.positions[i].Y)
		button.Text = if layout.captions then glyph .. " " .. item.caption else glyph
		local limit = button:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit.MaxTextSize = if layout.mode == "narrow" then 34 elseif layout.mode == "wide" then 18 else 28
		end
	end
end
layoutDock()
task.defer(layoutDock) -- the safe area is known one frame later
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutDock)

-- Mog sits beside the ticket counter, not in the column: the column is already
-- as tall as a phone in landscape allows.
local mogButton = UI.chunkyButton(hud, {
	role = "secondary",
	text = "Mog",
	icon = "mog",
	position = UDim2.fromOffset(244, 12), -- after the ticket counter (12-180) and the Goals button (188-236)
	size = UDim2.fromOffset(96, 48),
	maxTextSize = 24,
	onClick = Mog.openMenu,
})
mogButton.Name = "MogButton"

local hudButtons = { ticketButton, menuColumn, mogButton }

local function setHudVisible(visible: boolean)
	for _, b in hudButtons do
		b.Visible = visible
	end
	Quests.setHudVisible(visible) -- the Goals button also waits for its board to unlock
end

-- The ticket count pops when it changes, and the Spin! button pulses briefly
-- once there are enough tickets for the cheapest wheel.
local lastTickets: number? = nil
State.changed:Connect(function()
	local tickets = State.profile.tickets
	ticketLabel.Text = "🎟 " .. UI.formatNumber(tickets)
	boostBadge.Visible = State.profile.boostUntil > os.time()
	if lastTickets and tickets ~= lastTickets then
		ticketScale.Scale = 1.25
		TweenService:Create(ticketScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	lastTickets = tickets
	spinButton:SetAttribute("CanSpin", State.spinnable() >= Config.Wheels[1].cost)
	plus.Visible = shopOffered()
end)
player:GetAttributeChangedSignal("ShopRestricted"):Connect(function()
	plus.Visible = shopOffered()
	spinButton:SetAttribute("CanSpin", State.spinnable() >= Config.Wheels[1].cost)
end)
-- A short pulse when a spin first becomes affordable, then it stops: no
-- constant pull toward the wheels. One 2.5 s tween; off with reduced motion.
local spinBase = spinStroke.Thickness
local spinPulse: Tween? = nil
spinButton:GetAttributeChangedSignal("CanSpin"):Connect(function()
	if spinButton:GetAttribute("CanSpin") and not GuiService.ReducedMotionEnabled then
		if spinPulse then
			spinPulse:Cancel()
		end
		spinStroke.Thickness = spinBase
		-- 0.625 s up and back, twice: 2.5 s in all
		local pulse = TweenService:Create(
			spinStroke,
			TweenInfo.new(Config.Hud.SpinPulseSeconds / 4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 1, true),
			{ Thickness = spinBase + Config.Hud.SpinPulseThickness }
		)
		spinPulse = pulse
		pulse:Play()
	end
end)

-- Toasts ------------------------------------------------------------------------

local toastGui: ScreenGui = UI.make("ScreenGui", { Name = "Toasts", ResetOnSpawn = false, DisplayOrder = 20, Parent = playerGui })
local toastToken = 0
local function toast(text: string, seconds: number?)
	toastToken += 1
	local token = toastToken
	local existing = toastGui:FindFirstChild("Toast")
	if existing then
		existing:Destroy()
	end
	local t = UI.label({
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.new(0.8, 0, 0, if #text > 60 then 56 else 40),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = UI.Colors.Panel,
		Text = text,
		TextWrapped = true,
		Font = UI.BodyFont,
		MaxTextSize = 20,
		Parent = toastGui,
	})
	UI.make("UISizeConstraint", { MaxSize = Vector2.new(520, 56), Parent = t })
	UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = t })
	UI.corner(10).Parent = t
	task.delay(seconds or 3, function()
		if token == toastToken then
			t:Destroy()
		end
	end)
end
Menus.setToast(toast)
Mog.start(toast)
Tournament.start()
-- First steps for new arrivals: a line, a beam and an arrow (FirstHint)
FirstHint.start()
Boards.start()
Net.event("Notice").OnClientEvent:Connect(toast)

-- Seats, games and results ----------------------------------------------------------

local seatGui: ScreenGui = UI.make("ScreenGui", { Name = "Seat", ResetOnSpawn = false, DisplayOrder = 8, Parent = playerGui })
local waitingPanel: Frame? = nil

local function clearWaiting()
	if waitingPanel then
		waitingPanel:Destroy()
		waitingPanel = nil
	end
end

local function leaveSeat()
	Net.event("LeaveSeat"):FireServer()
end

Net.event("StationState").OnClientEvent:Connect(function(data)
	clearWaiting()
	if data.state == "waiting" then
		Menus.close()
		local panel = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -24),
			Size = UDim2.fromOffset(340, 110),
			BackgroundColor3 = UI.Colors.Panel,
			Parent = seatGui,
		}, { UI.corner(14), UI.stroke(UI.Colors.Accent, 2), UI.padding(10) })
		UI.label({ Size = UDim2.fromScale(1, 0.32), Text = data.game, TextColor3 = UI.Colors.Accent, MaxTextSize = 22, Parent = panel })
		local waitLabel = UI.label({
			Position = UDim2.fromScale(0, 0.32),
			Size = UDim2.fromScale(1, 0.28),
			Text = "Waiting for more players…",
			Font = UI.BodyFont,
			MaxTextSize = 18,
			Parent = panel,
		})
		-- Lobby games start after a join countdown.
		if data.startsAt then
			task.spawn(function()
				while waitLabel.Parent do
					local left = math.max(0, math.ceil(data.startsAt - workspace:GetServerTimeNow()))
					waitLabel.Text = ("Starting in %ds · more players can join"):format(left)
					task.wait(0.2)
				end
			end)
		end
		UI.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(0.5, 0.34),
			Text = "Leave",
			BackgroundColor3 = UI.Colors.PanelLight,
			TextColor3 = UI.Colors.Text,
			Parent = panel,
		}, leaveSeat)
		waitingPanel = panel
	end
end)

local gameGui: ScreenGui = UI.make("ScreenGui", { Name = "Game", ResetOnSpawn = false, DisplayOrder = 10, Parent = playerGui })
local current: { shell: any, controller: any, matchId: string }? = nil

local function closeGame()
	if current then
		current.controller.destroy()
		current.shell:destroy()
		current = nil
	end
	setHudVisible(true)
end

Net.event("MatchStart").OnClientEvent:Connect(function(start)
	closeGame()
	clearWaiting()
	Menus.close()
	setHudVisible(false)
	local matchId = start.matchId
	local shell = GameShell.new(gameGui, start, function()
		Net.event("MatchInput"):FireServer(matchId, { forfeit = true })
	end)
	local controller = GameUIs[start.gameType].mount(shell, {
		you = start.you,
		names = start.names,
		seed = start.seed,
		send = function(payload)
			Net.event("MatchInput"):FireServer(matchId, payload)
		end,
		sendArcade = function(payload)
			Net.unreliable("ArcadeInput"):FireServer(matchId, payload)
		end,
	})
	current = { shell = shell, controller = controller, matchId = matchId }
end)

Net.event("MatchState").OnClientEvent:Connect(function(matchId, data)
	if current and current.matchId == matchId then
		current.controller.onState(data)
	end
end)

Net.unreliable("ArcadeFrame").OnClientEvent:Connect(function(matchId, frame)
	if current and current.matchId == matchId and current.controller.onFrame then
		current.controller.onFrame(frame)
	end
end)

local resultsPanel: Frame? = nil
-- The quest board: the Goals button, panel and toasts. Toasts wait while a game, a seat panel or a results card is up.
Quests.start(hud, function()
	local mogHud = playerGui:FindFirstChild("MogHud")
	return player:GetAttribute("InGame") == true
		or waitingPanel ~= nil
		or (resultsPanel ~= nil and resultsPanel.Parent ~= nil)
		or Tournament.cardOpen()
		or (mogHud ~= nil and mogHud.Enabled == true)
end, toastGui)
require(script.Parent.UIKitGallery).start() -- Studio only: DevCommands("uikit")
Net.event("MatchResult").OnClientEvent:Connect(function(msg)
	clearWaiting()
	-- Let the final board stay visible for a moment under the results.
	local closing = current
	task.delay(1.5, function()
		if current == closing then
			closeGame()
		end
	end)
	if resultsPanel then
		resultsPanel:Destroy()
	end
	-- A good result glows green, a loss stays gold; the panel springs in and
	-- the ticket count rolls up.
	local won = msg.tickets > 0
	local tone = if won then UI.Colors.Good else UI.Colors.Accent
	local panel = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.9),
		BackgroundColor3 = UI.Colors.White,
		Parent = seatGui,
	}, {
		UI.corner(18),
		UI.stroke(tone, 3),
		UI.padding(16),
		UI.make("UIAspectRatioConstraint", { AspectRatio = 400 / 290 }),
		UI.make("UISizeConstraint", { MaxSize = Vector2.new(400, 290) }),
	})
	UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Colors.PanelLight, UI.Colors.Panel), Parent = panel })
	local pop = UI.make("UIScale", { Scale = if UI.reducedMotion() then 1 else 0.6, Parent = panel })
	if not UI.reducedMotion() then
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	resultsPanel = panel
	UI.label({ Size = UDim2.fromScale(1, 0.12), Text = msg.game, TextColor3 = UI.Colors.Muted, MaxTextSize = 18, Parent = panel })
	UI.label({
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.2),
		Text = msg.title,
		TextColor3 = UI.Colors.Accent,
		MaxTextSize = 36,
		Parent = panel,
	})
	UI.label({ Position = UDim2.fromScale(0, 0.32), Size = UDim2.fromScale(1, 0.12), Text = msg.detail, Font = UI.BodyFont, MaxTextSize = 18, Parent = panel })
	-- The payout: a big number beside the ticket icon.
	local gain = UI.make("Frame", { Position = UDim2.fromScale(0, 0.45), Size = UDim2.fromScale(1, 0.2), BackgroundTransparency = 1, Parent = panel }, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
	})
	UI.icon("ticket", 44).Parent = gain
	local gainLabel = UI.label({
		Size = UDim2.new(0, 150, 1, 0),
		Text = "+0",
		TextColor3 = if won then UI.Colors.Good else UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 48,
		Parent = gain,
	})
	task.spawn(function()
		-- The count rolls up, or just shows the total with reduced motion.
		local steps = if UI.reducedMotion() then 1 else math.min(msg.tickets, 20)
		for k = 1, steps do
			if steps > 1 then
				task.wait(0.04)
			end
			if not gainLabel.Parent then
				return
			end
			gainLabel.Text = ("+%d"):format(math.floor(msg.tickets * k / steps))
		end
		gainLabel.Text = ("+%d"):format(msg.tickets)
		if won then
			Sfx.play("Point", 0.6, 1.2)
		end
	end)
	-- Confetti for a win, falling from the top of the panel (not with reduced motion)
	if won and not UI.reducedMotion() then
		local colours = { UI.Colors.Accent, UI.Colors.Good, UI.Colors.Pink, UI.Colors.Cyan }
		for k = 1, 18 do
			local bit = UI.make("Frame", {
				Position = UDim2.fromScale((k - 0.5) / 18, -0.05),
				Size = UDim2.fromOffset(8, 12),
				Rotation = (k * 47) % 90,
				BackgroundColor3 = colours[k % #colours + 1],
				ZIndex = 3,
				Parent = panel,
			})
			TweenService:Create(bit, TweenInfo.new(0.9 + (k % 5) * 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromScale((k - 0.5) / 18 + ((k % 3) - 1) * 0.05, 1.05),
				Rotation = bit.Rotation + 180,
				BackgroundTransparency = 1,
			}):Play()
			task.delay(1.6, function()
				bit:Destroy()
			end)
		end
	end
	-- Point the way to the wheels once there are enough tickets for a spin
	if not msg.note and State.profile and State.profile.tickets + msg.tickets >= Config.Wheels[1].cost then
		msg.note = "You can spin a prize wheel! Tap Spin!"
	end
	-- A new personal best leads the line (no wording at all for a missed one).
	local bestLine = BestScores.bestLine(msg.best)
	if bestLine then
		local gold = ('<font color="#%s">%s</font>'):format(UI.Colors.Accent:ToHex(), bestLine)
		msg.note = if msg.note then gold .. "\n" .. msg.note else gold
	end
	if msg.note then
		local noteLabel = UI.label({
			Position = UDim2.fromScale(0, 0.64),
			Size = UDim2.fromScale(1, 0.16),
			Text = msg.note,
			TextColor3 = UI.Colors.Muted,
			RichText = bestLine ~= nil,
			Font = UI.BodyFont,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 16,
			Parent = panel,
		})
		if bestLine and not UI.reducedMotion() then
			-- The reward pop for a new best.
			local notePop = UI.make("UIScale", { Scale = 0.8, Parent = noteLabel })
			TweenService:Create(notePop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	if msg.replay then
		-- Single-player games: sit straight back down at the same cabinet.
		UI.chunkyButton(panel, {
			role = "primary",
			text = "Play again",
			anchorPoint = Vector2.new(0, 1),
			position = UDim2.fromScale(0.04, 1),
			size = UDim2.fromScale(0.5, 0.18),
			onClick = function()
				panel:Destroy()
				Net.event("PlayAgain"):FireServer()
			end,
		})
		UI.chunkyButton(panel, {
			role = "quiet",
			text = "Leave",
			anchorPoint = Vector2.new(1, 1),
			position = UDim2.fromScale(0.96, 1),
			size = UDim2.fromScale(0.38, 0.18),
			onClick = function()
				panel:Destroy()
			end,
		})
	else
		UI.chunkyButton(panel, {
			role = "primary",
			text = "OK",
			anchorPoint = Vector2.new(0.5, 1),
			position = UDim2.fromScale(0.5, 1),
			size = UDim2.fromScale(0.4, 0.18),
			onClick = function()
				panel:Destroy()
			end,
		})
	end
	task.delay(8, function()
		if panel.Parent then
			panel:Destroy()
		end
	end)
end)

-- No jumping out of a seat by accident during a game; the Leave and Forfeit
-- buttons are the way out.
local function applyJump()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not player:GetAttribute("InGame"))
	end
end
player:GetAttributeChangedSignal("InGame"):Connect(applyJump)
-- Sitting on a snack bar counter stool opens the snack menu.
local function watchSeat(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local seat = humanoid.SeatPart
		if seat and seat:GetAttribute("SnackStool") then
			Menus.openSnackBar()
		else
			Menus.closeSnackBar()
		end
	end)
end

player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	applyJump()
	closeGame()
	clearWaiting()
	watchSeat(character)
end)
if player.Character then
	task.spawn(watchSeat, player.Character)
end

Net.event("SnackUsed").OnClientEvent:Connect(function(kind)
	if kind == "drink" then
		Sfx.play("BrickPop", 0.6, 0.55)
	else
		Sfx.play("Crunch", 0.7, 0.95 + math.random() * 0.1)
	end
end)

-- Profile, wheel results and announcements ---------------------------------------------

Net.event("Profile").OnClientEvent:Connect(State.set)
Net.event("WheelResult").OnClientEvent:Connect(function(result)
	task.spawn(Menus.showSpin, result)
end)

Net.event("Announce").OnClientEvent:Connect(function(text, rarity, icon)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		local color = Config.RarityColors[rarity] or UI.Colors.Accent
		general:DisplaySystemMessage(('<font color="#%s">%s %s</font>'):format(color:ToHex(), if type(icon) == "string" then icon else "🎡", text))
	end
end)

-- The lobby prize wheel (turns on spins, opens Prize Wheels) -------------------------------

VenueWheel.start()
