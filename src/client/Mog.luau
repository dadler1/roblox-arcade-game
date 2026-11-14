--!nonstrict
-- The player's side of a mog (docs/arcade-plan.md section 3d): the Mog menu
-- (Duels on/off, challenge a friend, the emote for each move, the camera), the
-- incoming and outgoing challenge cards and the report sheet. These are the
-- consent and safety screens, so they stay plain UI.
--
-- The mog itself is a directed cutscene (docs/mog-cutscene.md): MogCutscene plays
-- it in the world, with the Leave pill and Report flag as its only screen UI. The
-- old pick panel and end card below are kept ONLY for tournament matches, behind
-- Config.MogCutscene.LegacyPanelForStage, until card MC6 gives the bracket the cutscene;
-- a casual mog never shows them.
--
-- Everything shown comes from the server: move names from MogMoves, lines from
-- MogMoves.Callouts. There is no text entry and no tally of wins or losses.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local AuraRules = require(Shared.AuraRules)
local ClashLayout = require(Shared.ClashLayout)
local CloseLayout = require(Shared.CloseLayout)
local CosmeticSets = require(Shared.CosmeticSets)
local CameraModeCopy = require(Shared.CameraModeCopy)
local ListSnap = require(Shared.ListSnap)
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local Net = require(Shared.Net)
local AuraChip = require(script.Parent.AuraChip)
local CameraDirector = require(script.Parent.CameraDirector)
local DrawnIcons = require(script.Parent.DrawnIcons)
local ListSettle = require(script.Parent.ListSettle)
local MogCutscene = require(script.Parent.MogCutscene)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local Mog = {}

-- When each timed beat actually started on this client, in server time, against the time the server
-- planned it. Two clients' logs for the same beat should differ by well under 0.2 s (the MC2 check).
Mog.beatLog = {} :: { { beat: string, read: number?, at: number, planned: number } }

local function logBeat(beat: string, read: number?, planned: number?)
	if type(planned) ~= "number" then
		return
	end
	task.delay(math.max(0, planned - workspace:GetServerTimeNow()), function()
		local at = workspace:GetServerTimeNow()
		table.insert(Mog.beatLog, { beat = beat, read = read, at = at, planned = planned })
		if #Mog.beatLog > 50 then
			table.remove(Mog.beatLog, 1)
		end
		if RunService:IsStudio() then
			print(("[Mog] %s %s at %.3f (planned %.3f)"):format(beat, tostring(read or "-"), at, planned))
		end
	end)
end

local player = Players.LocalPlayer
local gui: ScreenGui
local toast: ((string, number?) -> ())? = nil

local card: Frame? = nil -- the challenge card or the end card
local panel: Frame? = nil -- the legacy pick panel during a tournament match
local menu: Frame? = nil -- the Mog menu
local match: any = nil -- the mog in progress

-- The messages the cutscene plays once a casual mog has started.
local CUTSCENE_KINDS = {
	read = true,
	picked = true,
	opponentPicked = true,
	pickRejected = true,
	closing = true,
	reveal = true,
	over = true,
	closed = true,
	exit = true,
	skipped = true,
	opponentSkip = true,
	opponentRematch = true,
	rematchTake = true,
	-- the Timing Clash's messages (Config.AuraClash.Enabled)
	round = true,
	stopped = true,
	opponentStopped = true,
	roundResult = true,
}

local SLOT_LABELS = { Aura = "Flex", Disrespect = "Disrespect", Goofy = "Goofy", Signature = "Signature" }
-- With the Timing Clash the four slots are the round-win flourishes and the match finisher (ClashShowcase).
local CLASH_SLOT_LABELS = { Aura = "Round 1 win", Disrespect = "Round 2 win", Goofy = "Round 3 win", Signature = "Finisher" }

-- On a wide, short screen (a phone in landscape) the bottom corners belong to
-- the thumbstick and the jump button, so the bottom panels stay in the middle.
local function bottomWidth(): number
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(800, 600)
	return if size.X > size.Y and size.Y < 500 then 0.56 else 0.96
end

local function clear(frame: Instance?)
	if frame then
		frame:Destroy()
	end
end

local function clearCard()
	clear(card)
	card = nil
end

local function clearPanel()
	clear(panel)
	panel = nil
	match = nil
end

-- A card sitting at the bottom centre: a heading, a line and a row of buttons.
-- `onClose` is what the card's X does: the same as its quiet button (No thanks, Cancel, Done).
local function makeCard(heading: string, line: string, height: number, onClose: (() -> ())?): Frame
	clearCard()
	-- A phone held upright has its thumb corners at the bottom (jump, thumbstick): the card sits in the middle there, never over them.
	local camera = workspace.CurrentCamera
	local portrait = camera ~= nil and camera.ViewportSize.Y > camera.ViewportSize.X
	local frame = UI.make("Frame", {
		Name = "MogCard",
		AnchorPoint = if portrait then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1),
		Position = if portrait then UDim2.fromScale(0.5, 0.42) else UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(bottomWidth(), 0, 0, height),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Colors.Border, 2), UI.padding(8), UI.make("UISizeConstraint", { MaxSize = Vector2.new(460, 400) }) })
	UI.label({
		Name = "Heading",
		Size = UDim2.new(1, -CloseLayout.reserve(0), 0, 30),
		Text = heading,
		TextColor3 = UI.Colors.Text,
		MaxTextSize = 26,
		MinTextSize = Config.UIKit.MinText,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	UI.closeButton(frame, { inset = 0, onClick = onClose or clearCard })
	UI.label({
		Name = "Line",
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, -CloseLayout.reserve(0), 0, 24), -- clear of the X, like the heading
		Text = line,
		Font = UI.BodyFont,
		MaxTextSize = 20,
		TextColor3 = UI.Colors.Text,
		Parent = frame,
	})
	card = frame
	return frame
end

local function buttonRow(parent: Frame, specs: { { [string]: any } }): { TextButton }
	local buttons = {}
	local row = UI.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	for i, spec in specs do
		spec.size = UDim2.new(1 / #specs, -8, 1, 0)
		local button = UI.chunkyButton(row, spec)
		button.LayoutOrder = i
		table.insert(buttons, button)
	end
	return buttons
end

-- Counts down a label while it lives.
local function countdown(label: TextLabel, seconds: number, format: string)
	task.spawn(function()
		local stop = os.clock() + seconds
		while label.Parent do
			local left = math.max(0, math.ceil(stop - os.clock()))
			label.Text = format:format(left)
			if os.clock() >= stop then
				break
			end
			task.wait(0.25)
		end
	end)
end

-- Challenges ------------------------------------------------------------------

local STAKE_HEIGHT = 48 -- two lines of 16 px and the 8 px gap above them, under the card's line

-- The one-sentence stake line on a challenge card, quiet and readable (two lines at most).
local function stakeLine(frame: Frame, text: string, y: number)
	UI.label({
		Name = "Stake",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, STAKE_HEIGHT - 8),
		Text = text,
		Font = UI.BodyFont,
		TextWrapped = true,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 16,
		MinTextSize = 16,
		Parent = frame,
	})
end

local BONUS_HEIGHT = 28 -- one 16 px line of the set bonus disclosure and its gap

-- The set bonus line, only while the Timing Clash is on (it is the only battle that pays the bonus). Shown before a battle: on both
-- challenge cards and in the Aura Battles menu; the result shows it again (ClashMeter).
local function bonusDisclosure(): string?
	if Config.AuraClash.Enabled ~= true then
		return nil
	end
	return ClashLayout.setBonusLine()
end

local function bonusLabel(frame: Frame, line: string, y: number)
	UI.label({
		Name = "SetBonus",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 20),
		Text = line,
		Font = UI.BodyFont,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 16,
		MinTextSize = 16,
		Parent = frame,
	})
end

local function showIncoming(msg: any)
	Mog.closeMenu() -- a challenge card never lies over the open menu
	local warp = Config.MogCutscene.WarpEnabled
	-- The stake line (what a win can move, friends only) is on the card before Accept (policy PA-2.1); the server sends it only while a take is on.
	local stake = if type(msg.stake) == "string" then msg.stake else nil
	local function decline()
		Net.event("MogRespond"):FireServer(msg.from, false)
		clearCard()
	end
	local bonusLine = bonusDisclosure()
	local frame = makeCard(
		msg.name .. " wants an aura battle",
		"",
		(if warp then 168 else 136) + (if stake then STAKE_HEIGHT else 0) + (if bonusLine then BONUS_HEIGHT else 0),
		decline
	)
	local line = frame:FindFirstChild("Line") :: TextLabel
	countdown(line, msg.seconds, "Answer in %ds")
	if warp then
		-- Accepting is consent to be moved to a private aura ring (and back afterwards), so the card says so.
		UI.label({
			Name = "Note",
			Position = UDim2.fromOffset(0, 70),
			Size = UDim2.new(1, 0, 0, 24),
			Text = "You'll go to a private ring.",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 18,
			MinTextSize = 16,
			Parent = frame,
		})
	end
	if stake then
		stakeLine(frame, stake, if warp then 102 else 70)
	end
	if bonusLine then
		bonusLabel(frame, bonusLine, (if warp then 102 else 70) + (if stake then STAKE_HEIGHT else 0))
	end
	buttonRow(frame, {
		{
			role = "primary",
			text = "Accept",
			onClick = function()
				Net.event("MogRespond"):FireServer(msg.from, true)
				clearCard()
			end,
		},
		{
			role = "secondary",
			text = "No thanks",
			onClick = decline,
		},
	})
end

local function showOutgoing(msg: any)
	Mog.closeMenu()
	local stake = if type(msg.stake) == "string" then msg.stake else nil
	local function cancel()
		Net.event("MogLeave"):FireServer()
		clearCard()
	end
	local bonusLine = bonusDisclosure()
	local frame = makeCard("Waiting for " .. msg.name, "", 136 + (if stake then STAKE_HEIGHT else 0) + (if bonusLine then BONUS_HEIGHT else 0), cancel)
	countdown(frame:FindFirstChild("Line") :: TextLabel, msg.seconds, "%ds")
	if stake then
		stakeLine(frame, stake, 70)
	end
	if bonusLine then
		bonusLabel(frame, bonusLine, 70 + (if stake then STAKE_HEIGHT else 0))
	end
	buttonRow(frame, {
		{
			role = "secondary",
			text = "Cancel",
			onClick = cancel,
		},
	})
end

-- The legacy pick panel (tournament matches only, until card MC6) -------------------------

local function scoreText(): string
	return ("Read %d   You %d - %d %s"):format(match.read, match.mine, match.theirs, match.oppName)
end

local function setScore()
	if match and match.scoreLabel.Parent then
		match.scoreLabel.Text = scoreText()
	end
end

local function setPickable(on: boolean)
	for move, button in match.moveButtons do
		UI.setButtonState(button, if on then "default" else "disabled")
		button.BackgroundColor3 = if match.chosen == move then UI.Colors.Primary else UI.Colors.PanelLight
		button.TextColor3 = if match.chosen == move then UI.Colors.OnPrimary else UI.Colors.Text
	end
	local sig = match.signatureButton
	UI.setButtonState(sig, if on and match.signatureAvailable then "default" else "disabled")
	sig.BackgroundColor3 = if match.signatureOn then UI.Colors.Primary else UI.Colors.PanelLight
	sig.TextColor3 = if match.signatureOn then UI.Colors.OnPrimary else UI.Colors.Text
end

local function startBar(seconds: number)
	local fill = match.barFill
	fill.Size = UDim2.fromScale(1, 1)
	if UI.reducedMotion() then
		-- The bar steps down once at the end instead of sliding.
		task.delay(seconds, function()
			if fill.Parent then
				fill.Size = UDim2.fromScale(0, 1)
			end
		end)
		return
	end
	TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play()
end

local function showPanel(msg: any)
	clearCard()
	clearPanel()
	local frame = UI.make("Frame", {
		Name = "MogPanel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(bottomWidth(), 0, 0, 184),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Colors.Border, 2), UI.padding(6), UI.make("UISizeConstraint", { MaxSize = Vector2.new(620, 400) }) })
	panel = frame
	match = {
		you = msg.you,
		oppId = msg.opponent.id,
		oppName = msg.opponent.name,
		read = 1,
		mine = 0,
		theirs = 0,
		chosen = nil,
		signatureOn = false,
		signatureAvailable = true,
		open = false,
		moveButtons = {},
	}
	match.scoreLabel = UI.label({
		Size = UDim2.new(0.5, 0, 0, 44),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 22,
		Parent = frame,
	})
	-- A way out at any time, and a report for the other player.
	UI.chunkyButton(frame, {
		role = "secondary",
		text = "Leave",
		anchorPoint = Vector2.new(1, 0),
		position = UDim2.fromScale(1, 0),
		size = UDim2.new(0.22, 0, 0, 44),
		maxTextSize = 20,
		onClick = function()
			Net.event("MogLeave"):FireServer()
		end,
	})
	if msg.canReport then
		UI.chunkyButton(frame, {
			role = "secondary",
			text = "Report",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.fromScale(0.74, 0),
			size = UDim2.new(0.22, 0, 0, 44),
			maxTextSize = 20,
			onClick = function()
				Mog.openReport(match.oppId)
			end,
		})
	end
	local bar = UI.make(
		"Frame",
		{ Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = UI.Colors.PanelLight, Parent = frame },
		{ UI.corner(3) }
	)
	match.barFill = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.Accent, Parent = bar }, { UI.corner(3) })
	match.reveal = UI.label({
		Position = UDim2.fromOffset(0, 58),
		Size = UDim2.new(1, 0, 0, 52),
		Text = "Get ready…",
		Font = UI.BodyFont,
		TextWrapped = true,
		MinTextSize = 16,
		MaxTextSize = 20,
		Parent = frame,
	})
	local row = UI.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	for i, move in MogMoves.Order do
		local button = UI.chunkyButton(row, {
			role = "secondary",
			text = MogMoves.Moves[move].name,
			size = UDim2.new(0.25, -9, 1, 0),
			maxTextSize = 20,
			onClick = function()
				if not match or not match.open or match.chosen then
					return
				end
				match.chosen = move
				if match.signatureOn then
					match.signatureAvailable = false
				end
				Net.event("MogPick"):FireServer(move, match.signatureOn, match.read)
				setPickable(false)
				match.reveal.Text = "Locked in. Waiting…"
			end,
		})
		button.LayoutOrder = i
		match.moveButtons[move] = button
	end
	match.signatureButton = UI.chunkyButton(row, {
		role = "secondary",
		text = "Signature",
		size = UDim2.new(0.25, -9, 1, 0),
		maxTextSize = 20,
		onClick = function()
			if match and match.open and not match.chosen and match.signatureAvailable then
				match.signatureOn = not match.signatureOn
				setPickable(true)
			end
		end,
	})
	match.signatureButton.LayoutOrder = 4
	setScore()
	setPickable(false)
	match.barFill.Size = UDim2.fromScale(0, 1)
end

local function onRead(msg: any)
	if not match then
		return
	end
	match.read = msg.read
	match.mine = msg.mine
	match.theirs = msg.theirs
	match.chosen = nil
	match.signatureOn = false
	match.signatureAvailable = msg.signatureAvailable
	match.open = true
	setScore()
	match.reveal.Text = "Pick a move!"
	setPickable(true)
	startBar(msg.seconds)
	-- The window shuts for good a little after the bar ends.
	task.delay(msg.seconds + Config.Mog.PickGraceSeconds, function()
		if match and match.read == msg.read then
			match.open = false
			if not match.chosen then
				setPickable(false)
			end
		end
	end)
end

local function onReveal(msg: any)
	if not match then
		return
	end
	match.open = false
	setPickable(false)
	local parts = {}
	for i, pick in msg.picks do
		local who = if pick.userId == match.you then "You" else match.oppName:sub(1, 14)
		table.insert(parts, ("%s: %s"):format(who, pick.line or "…"))
		if pick.userId == match.you then
			match.mine = msg.wins[i]
		else
			match.theirs = msg.wins[i]
		end
	end
	local text = table.concat(parts, "   ")
	if msg.effect then
		text ..= "\n" .. msg.effect
	end
	if msg.won then
		text ..= " " .. msg.won
	end
	match.reveal.Text = text
	setScore()
	Sfx.play(if msg.winner == match.you then "Point" else "Collect", 0.5, 1)
end

-- The legacy end card (tournament matches only) ------------------------------------------

local function showOver(msg: any)
	local opponent = msg.opponent
	clearPanel()
	-- The Rematch below starts a casual challenge, which can move aura between friends: the stake line is on this card too.
	local stake = if msg.canRematch then AuraRules.stakeLine() else nil
	local frame = makeCard(msg.headline, msg.consolation, 144 + (if stake then STAKE_HEIGHT else 0))
	if stake then
		stakeLine(frame, stake, 70)
	end
	local specs = {}
	-- A rematch is another challenge: it needs the other player to accept again.
	if msg.canRematch then
		table.insert(specs, {
			role = "primary",
			text = "Rematch",
			onClick = function()
				Net.event("MogChallenge"):FireServer(opponent.id)
				clearCard()
			end,
		})
	end
	table.insert(specs, { role = if msg.canRematch then "secondary" else "primary", text = "Done", onClick = clearCard })
	if msg.canReport then
		-- in the button row, not in the card's top corner: that corner is the X's
		table.insert(specs, {
			role = "secondary",
			text = "Report",
			onClick = function()
				Mog.openReport(opponent.id)
			end,
		})
	end
	buttonRow(frame, specs)
	task.delay(25, function()
		if card == frame then
			clearCard()
		end
	end)
end

-- Report: preset reasons only ---------------------------------------------------------

function Mog.openReport(userId: number)
	local existing = gui:FindFirstChild("MogReport")
	clear(existing)
	local frame = UI.make("Frame", {
		Name = "MogReport",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0.8, 0, 0, 176),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 5,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Colors.Bad, 2), UI.padding(8), UI.make("UISizeConstraint", { MaxSize = Vector2.new(440, 200) }) })
	UI.label({
		Size = UDim2.new(1, -CloseLayout.reserve(0), 0, 30),
		Text = "Report this player for…",
		MaxTextSize = 24,
		ZIndex = 5,
		Parent = frame,
	})
	local row = UI.make("Frame", {
		Position = UDim2.fromOffset(0, 56), -- under the X, which is 44 px tall
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Parent = frame,
	})
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = row })
	for _, reason in Config.Mog.ReportReasons do
		local b = UI.chunkyButton(row, {
			role = "secondary",
			text = reason,
			size = UDim2.new(1 / #Config.Mog.ReportReasons, -8, 1, 0),
			maxTextSize = 20,
			onClick = function()
				Net.event("MogReport"):FireServer(userId, reason)
				frame:Destroy()
			end,
		})
		b.ZIndex = 5
	end
	UI.closeButton(frame, {
		inset = 0,
		onClick = function()
			frame:Destroy()
		end,
	}).ZIndex = 5
	UI.chunkyButton(frame, {
		role = "secondary",
		text = "Cancel",
		anchorPoint = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, 0),
		size = UDim2.fromOffset(140, 44),
		maxTextSize = 20,
		onClick = function()
			frame:Destroy()
		end,
	}).ZIndex =
		5
end

-- The Mog menu ------------------------------------------------------------------------

local function ownedFor(slot: string): { any }
	local out = {}
	for _, item in Catalog.Items do
		if State.profile.inventory[item.id] and MogMoves.fitsSlot(slot, item) then
			table.insert(out, item)
		end
	end
	return out
end

local buildMenu

local function section(parent: Instance, text: string, order: number)
	UI.label({
		Size = UDim2.new(1, 0, 0, 28),
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UI.Colors.Accent,
		MaxTextSize = 22,
		LayoutOrder = order,
		Parent = parent,
	})
end

local function row(parent: Instance, order: number): Frame
	return UI.make("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
end

-- One switch row: a drawn icon in a round well, the label, and a 64 x 36 toggle. The whole row is the hit box (56 high).
local function settingRow(
	parent: Instance,
	order: number,
	spec: { icon: string, label: string, on: boolean, locked: boolean?, flip: (boolean) -> () },
	compact: boolean?
)
	local on = spec.on
	local color = if spec.locked then UI.Colors.Muted else UI.Colors.Text
	local item = UI.make("TextButton", {
		Name = "Setting_" .. spec.icon,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = UI.Colors.PanelLight,
		Text = "",
		AutoButtonColor = false,
		Active = not spec.locked,
		Parent = parent,
	}, { UI.corner(12), UI.stroke(UI.Colors.Border, 2), UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }) })
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, if compact then 8 else 12), -- two columns on a short screen: the label keeps its room
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = item,
	})
	local well = UI.make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(44, 44), BackgroundColor3 = UI.Colors.Panel, Parent = item }, { UI.corner(999) })
	local holder = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1,
		Parent = well,
	})
	DrawnIcons.draw(holder, spec.icon, 28, if on then UI.Colors.Green else UI.Colors.Muted)
	local label = UI.label({
		LayoutOrder = 2,
		Size = UDim2.new(0, 0, 1, 0),
		Text = spec.label,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		MaxTextSize = 20,
		Parent = item,
	})
	UI.make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = label })
	local track = UI.make("Frame", {
		LayoutOrder = 3,
		Size = UDim2.fromOffset(64, 36),
		BackgroundColor3 = if on then UI.Colors.Good else UI.Colors.Panel,
		Parent = item,
	}, { UI.corner(999), UI.stroke(if on then UI.Colors.Good else UI.Colors.Border, 2) })
	local knob = UI.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = if on then UDim2.new(1, -32, 0.5, 0) else UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = UI.Colors.White,
		Parent = track,
	}, { UI.corner(999) })
	knob:SetAttribute("IntendedOverlap", "toggle knob on track")
	if spec.locked then
		track.BackgroundTransparency = 0.5
	end
	item.Activated:Connect(function()
		if spec.locked then
			return
		end
		Sfx.play("BrickPop")
		local nextOn = not on
		on = nextOn
		-- the knob slides at once; the server's profile push redraws the menu with the confirmed state
		TweenService:Create(
			knob,
			TweenInfo.new(if UI.reducedMotion() then 0 else 0.12),
			{ Position = if nextOn then UDim2.new(1, -32, 0.5, 0) else UDim2.new(0, 4, 0.5, 0) }
		):Play()
		track.BackgroundColor3 = if nextOn then UI.Colors.Good else UI.Colors.Panel
		spec.flip(nextOn)
	end)
end

buildMenu = function()
	clear(menu)
	-- The one window (UI.window): the tilted title tab in purple, the red Close, the body 52 px under the top.
	local frame, body, heading = UI.window(gui, "MogMenu", Vector2.new(480, 560), {
		color = UI.windowColor("Aura"),
		onClose = function()
			Mog.closeMenu()
		end,
	})
	heading.Text = "Aura Battles"
	menu = frame
	local list = UI.make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	-- a released scroll settles on the top of a row (the rows differ in height: the nearest start of any row)
	ListSettle.attach(list, function(offset, maxOffset)
		local starts = {}
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				table.insert(starts, child.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y)
			end
		end
		table.sort(starts)
		return ListSnap.snapToStarts(offset, starts, maxOffset)
	end)

	-- The aura switches: Battles off (nobody can challenge you, so your aura cannot be taken), Hide aura (no number over your head for
	-- others) and, once the hall of fame is built, On board. Each row is one tap target; the server confirms and pushes the profile.
	local profile = State.profile
	local hidden = profile.auraHidden == true
	local rows = {
		{
			icon = "shield",
			label = "Battles off",
			on = profile.duelsOff == true,
			flip = function(on)
				Net.event("MogSetting"):FireServer({ battlesOff = on }) -- the toast "Your aura is safe" comes with the server's answer (AuraChip)
			end,
		},
		{
			icon = "eyeOff",
			label = "Hide aura",
			on = hidden,
			flip = function(on)
				Net.event("MogSetting"):FireServer({ hideAura = on })
			end,
		},
	}
	if Config.Aura.Board.RowLive then
		table.insert(rows, {
			icon = "crown",
			label = "On board",
			on = profile.auraBoardOptIn == true,
			locked = hidden, -- the server refuses an opt-in while Hide aura is on
			flip = function(on)
				Net.event("MogSetting"):FireServer({ boardOptIn = on })
			end,
		})
	end
	-- On a short screen (a phone held sideways) the switches sit in two columns, so the camera button shows without scrolling; one
	-- column on a phone held upright and on wide screens (ticket ui-art-and-content, R-0039, UI-22)
	local twoColumns = gui.AbsoluteSize.Y < Config.UIKit.CompactHeight
	local switchParent = list
	if twoColumns then
		switchParent = UI.make("Frame", {
			Name = "Switches",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Parent = list,
		})
		UI.make("UIGridLayout", {
			CellSize = UDim2.new(0.5, -4, 0, 56),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = switchParent,
		})
	end
	for i, spec in rows do
		settingRow(switchParent, i, spec, twoColumns)
	end

	-- The camera for the cutscene: Auto follows Reduced Motion; this lasts for the session.
	section(list, CameraModeCopy.Section, 4)
	local chosenMode = CameraDirector.getChosenMode()
	local cameraRow = row(list, 5)
	UI.chunkyButton(cameraRow, {
		role = "secondary",
		text = CameraModeCopy.label(chosenMode), -- Auto, Cinematic, Still shots or My camera (the modes are Full, Calm and Off)
		size = UDim2.fromScale(1, 1),
		onClick = function()
			CameraDirector.setMode(CameraModeCopy.nextMode(chosenMode))
			buildMenu()
		end,
	})
	UI.label({
		Size = UDim2.new(1, 0, 0, 56),
		Text = CameraModeCopy.Hint,
		Font = UI.BodyFont,
		TextWrapped = true,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 16,
		MinTextSize = 16,
		LayoutOrder = 6,
		Parent = list,
	})

	-- Challenge: one tap; the other player has to accept.
	section(list, "Challenge a friend", 7)
	if Config.MogCutscene.WarpEnabled then
		UI.label({
			Size = UDim2.new(1, 0, 0, 24),
			Text = "You both go to a private ring.",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			MinTextSize = 16,
			LayoutOrder = 8,
			Parent = list,
		})
	end
	local stakeText = AuraRules.stakeLine()
	if stakeText then
		-- before any Challenge button: what a win can move, friends only (policy PA-2.1)
		UI.label({
			Size = UDim2.new(1, 0, 0, 44),
			Text = stakeText,
			Font = UI.BodyFont,
			TextWrapped = true,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			MinTextSize = 16,
			LayoutOrder = 9,
			Parent = list,
		})
	end
	local bonusText = bonusDisclosure()
	if bonusText then
		-- before any Challenge button: the worn set bonus and that it is never taken (policy PA-3 footnote)
		UI.label({
			Size = UDim2.new(1, 0, 0, 24),
			Text = bonusText,
			Font = UI.BodyFont,
			TextWrapped = true,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			MinTextSize = 16,
			LayoutOrder = 9,
			Parent = list,
		})
	end
	local others = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			others += 1
			local r = row(list, 10 + others)
			UI.label({
				Size = UDim2.new(0.55, 0, 1, 0),
				Text = other.DisplayName,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = UI.BodyFont,
				MaxTextSize = 20,
				Parent = r,
			})
			UI.chunkyButton(r, {
				role = "primary",
				text = "Challenge",
				anchorPoint = Vector2.new(1, 0),
				position = UDim2.fromScale(1, 0),
				size = UDim2.new(0.42, 0, 1, 0),
				maxTextSize = 22,
				onClick = function()
					Net.event("MogChallenge"):FireServer(other.UserId)
					Mog.closeMenu()
				end,
			})
		end
	end
	if others == 0 then
		UI.label({
			Size = UDim2.new(1, 0, 0, 30),
			Text = "No one else is here yet.",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 18,
			LayoutOrder = 10,
			Parent = list,
		})
	end

	-- The emote played for each move. Tap to cycle through the ones you own.
	local clashOn = Config.AuraClash.Enabled == true
	section(list, if clashOn then "Battle gear" else "Your moves", 100)
	UI.label({
		Size = UDim2.new(1, 0, 0, 40),
		Text = if clashOn then "Gear only changes how a stop looks, never who wins." else "Emotes only change how a move looks, never who wins.",
		Font = UI.BodyFont,
		TextWrapped = true,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 16,
		LayoutOrder = 101,
		Parent = list,
	})
	for i, slot in MogMoves.Slots do
		local r = row(list, 110 + i)
		UI.label({
			Size = UDim2.new(0.38, 0, 1, 0),
			Text = (if clashOn then CLASH_SLOT_LABELS else SLOT_LABELS)[slot],
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			Parent = r,
		})
		local current = State.profile.mogSlots and State.profile.mogSlots[slot]
		local item = current and Catalog.get(current)
		UI.chunkyButton(r, {
			role = "secondary",
			text = if item then item.name else "Free default",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.fromScale(1, 0),
			size = UDim2.new(0.6, 0, 1, 0),
			maxTextSize = 20,
			onClick = function()
				local choices = ownedFor(slot)
				local nextId = nil
				if #choices > 0 then
					local at = 0
					for k, c in choices do
						if c.id == current then
							at = k
						end
					end
					-- Past the last one comes the free default again.
					nextId = if at < #choices then choices[at + 1].id else nil
				end
				Net.event("MogSlot"):FireServer(slot, nextId)
			end,
		})
	end

	-- Sets (the Timing Clash only): how many of each set's Hat, Back item and Pet are worn, and the bonus a full set earns. The
	-- disclosure line is here too, next to the thing it is about.
	if clashOn then
		section(list, "Sets", 200)
		UI.label({
			Size = UDim2.new(1, 0, 0, 44),
			Text = ClashLayout.Copy.SetBonusHow .. " " .. ClashLayout.setBonusLine(),
			Font = UI.BodyFont,
			TextWrapped = true,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			MinTextSize = 16,
			LayoutOrder = 201,
			Parent = list,
		})
		for i, set in CosmeticSets.List do
			local worn = ClashLayout.setProgress(set.id, State.profile.equipped, State.profile.inventory)
			local r = row(list, 210 + i)
			UI.label({
				Size = UDim2.new(0.6, 0, 1, 0),
				Text = set.name,
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 20,
				Parent = r,
			})
			UI.label({
				Size = UDim2.new(0.4, 0, 1, 0),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Text = if worn >= 3 then ("Worn +%d%%"):format(ClashLayout.setBonusPercent()) else ClashLayout.Copy.SetProgress:format(worn),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = if worn >= 3 then UI.Colors.Accent else UI.Colors.Muted,
				MaxTextSize = 20,
				Parent = r,
			})
		end
	end
end

function Mog.openMenu()
	if menu then
		Mog.closeMenu()
		return
	end
	buildMenu()
end

function Mog.closeMenu()
	clear(menu)
	menu = nil
end

-- Start ---------------------------------------------------------------------------------

local function sendBlockList()
	local ok, list = pcall(function()
		return StarterGui:GetCore("GetBlockedUserIds")
	end)
	if ok and type(list) == "table" then
		Net.event("MogBlocked"):FireServer(list)
		return true
	end
	return false
end

function Mog.start(toastFn: (string, number?) -> ())
	toast = toastFn
	-- If the server goes quiet mid-cutscene the camera is already back; tell the server we are leaving.
	CameraDirector.onWatchdog(function()
		Net.event("MogLeave"):FireServer()
	end)
	gui = UI.make("ScreenGui", { Name = "Mog", ResetOnSpawn = false, DisplayOrder = 12, Parent = player:WaitForChild("PlayerGui") })

	Net.event("MogState").OnClientEvent:Connect(function(msg)
		if type(msg) ~= "table" then
			return
		end
		local kind = msg.kind
		if kind == "aura" or kind == "auraTick" then
			AuraChip.onMessage(msg) -- the chip, the +N pulse and the aura toasts (client/AuraChip)
			if kind == "aura" and MogCutscene.isActive() then
				MogCutscene.handle(msg) -- a Timing Clash's result shows what the battle earned, the set bonus too
			end
		elseif kind == "devShot" then
			-- Studio's dev command: play a camera shot, beat or whole set over the pad.
			CameraDirector.playDev(msg)
		elseif kind == "incoming" then
			if not match and not MogCutscene.isActive() then
				showIncoming(msg)
			end
		elseif kind == "outgoing" then
			showOutgoing(msg)
		elseif kind == "challengeEnded" then
			if not match and not MogCutscene.isActive() then
				clearCard()
			end
			if msg.message and toast then
				toast(msg.message, 3)
			end
		elseif kind == "start" then
			if not MogCutscene.isActive() then
				CameraDirector.stop("start") -- a dev shot never runs into a real mog
			end
			Mog.closeMenu()
			clearCard()
			if msg.tournament and Config.MogCutscene.LegacyPanelForStage and msg.mode ~= "clash" then
				showPanel(msg)
			else
				clearPanel()
				MogCutscene.start(msg, { toast = toast, openReport = Mog.openReport })
			end
		elseif not match and MogCutscene.isActive() and CUTSCENE_KINDS[kind] then
			-- A casual mog: the cutscene plays it (read, picks, reveal, over, skip, rematch, exit, closed).
			if kind == "read" then
				logBeat("read", msg.read, msg.opensAt)
			elseif kind == "reveal" then
				logBeat("reveal", msg.read, msg.showAt)
			end
			MogCutscene.handle(msg)
		elseif kind == "read" then
			logBeat("read", msg.read, msg.opensAt)
			onRead(msg)
		elseif kind == "picked" then
			if match then
				match.reveal.Text = "Locked in. Waiting…"
			end
		elseif kind == "opponentPicked" then
			if match and not match.chosen and match.open then
				match.reveal.Text = match.oppName .. " is ready"
			end
		elseif kind == "pickRejected" then
			if match then
				match.chosen = nil
				if msg.reason == "SignatureUsed" then
					match.signatureAvailable = false
				elseif msg.reason == "TooLate" or msg.reason == "NoRead" then
					match.open = false
				end
				match.signatureOn = false
				setPickable(match.open)
				if match.open then
					match.reveal.Text = "Pick a move!"
				end
			end
		elseif kind == "reveal" then
			logBeat("reveal", msg.read, msg.showAt)
			onReveal(msg)
		elseif kind == "over" then
			if msg.tournament then
				showOver(msg) -- the legacy end card; a casual mog's end is the cutscene's
			end
		elseif kind == "closed" then
			if MogCutscene.isActive() then
				MogCutscene.handle(msg)
			else
				CameraDirector.stop("closed")
			end
			clearPanel()
		elseif kind == "fx" then
			local camera = workspace.CurrentCamera
			if camera and (camera.CFrame.Position - msg.position).Magnitude < 160 then
				if msg.sound == "boing" then
					Sfx.play("LevelUp", 0.5, 0.6)
				elseif msg.sound == "whoosh" then
					Sfx.play("LevelUp", 0.4, 1.7)
				else
					Sfx.play("BrickPop", 0.7, 1.1)
				end
			end
		end
	end)

	-- The Menu refreshes when the profile or the player list changes.
	State.changed:Connect(function()
		if menu then
			buildMenu()
		end
	end)
	Players.PlayerAdded:Connect(function()
		if menu then
			buildMenu()
		end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if menu then
				buildMenu()
			end
		end)
	end)

	-- Tell the server our Roblox block list, now and when it changes.
	task.spawn(function()
		local sent = false
		for _ = 1, 10 do
			if sendBlockList() then
				sent = true
				break
			end
			task.wait(2)
		end
		if not sent then
			-- No block list available on this client: say so, so we aren't stuck "unknown".
			Net.event("MogBlocked"):FireServer({})
		end
		for _, name in { "PlayerBlockedEvent", "PlayerUnblockedEvent" } do
			local ok, event = pcall(function()
				return StarterGui:GetCore(name)
			end)
			if ok and typeof(event) == "Instance" and event:IsA("BindableEvent") then
				event.Event:Connect(function()
					task.wait(0.5)
					sendBlockList()
				end)
			end
		end
	end)
end

return Mog
