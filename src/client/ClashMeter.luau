--!nonstrict
-- The Timing Clash overlay (R-0043 P6; docs/ui/aura-timing-clash-overlay.md and the approved mockup
-- docs/ui/aura-timing-clash-overlay.html). The battle itself is a world scene (the real avatars, the camera panning round them,
-- MogCutscene); this is the light overlay on top of it: Leave and Report in the top corners, the round pill at the top centre,
-- and one slim translucent block at the bottom with the clock, the sweeping meter, two lock lamps and ONE big control that is
-- Stop, Locked, the two result plates or Rematch / Done. No bezel, no console, no drawn stand-in figures.
--
-- Everything is laid out in design pixels by ClashLayout (pure, tested); a tablet draws the whole overlay in a UIScale of 1.25.
-- The model (`self.s`) says what to show and `render` draws it; the live messages (round, stopped, opponentStopped, roundResult,
-- over, aura) and a preview (`showState`, for the Studio checks) both just set the model.
--
-- Rules kept here:
--  * The meter is drawn from the SAME function the server scores (ClashRules.position) against server time; a tap sends only the
--    round number (MogPick). The pin of your own stop is drawn where your needle was; where they stopped is shown only in the
--    result, together with yours.
--  * The lock lamp rule: the opponent's lamp lights only after your own lock or when the round has closed.
--  * One decision per state, text 16 px or more, every tap target 44 px or more, nothing red for a loss ("Missed" is violet,
--    "Good match" is violet with a shield).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local ClashLayout = require(Shared.ClashLayout)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Palette = require(Shared.VenuePalette)
local WindowLayout = require(Shared.WindowLayout)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local ClashMeter = {}
ClashMeter.__index = ClashMeter

local COPY = ClashLayout.Copy
local K = UI.Colors
local GOLD, CORAL, CYAN, MAGENTA, GREEN, PEACH = K.Accent, K.Primary, K.Cyan, K.Pink, K.Good, Palette.Peach
local OFF_BULB = K.Panel
local QUIET = K.PanelLight -- Leave, Report and Skip: a quieter violet than the live buttons

-- Small builders ------------------------------------------------------------------------------------------------------------

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	return UI.make(className, props, children)
end

local function frame(parent: Instance, name: string, props: { [string]: any }?): Frame
	local p: { [string]: any } = { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = parent }
	if props then
		for k, v in props do
			p[k] = v
		end
	end
	return make("Frame", p)
end

-- A plain text label in the game font (outlined so it reads on a gold or violet face).
local function text(parent: Instance, name: string, props: { [string]: any }): TextLabel
	local p: { [string]: any } = { Name = name, TextColor3 = K.White, Parent = parent }
	for k, v in props do
		p[k] = v
	end
	p.MinTextSize = p.MinTextSize or Config.UIKit.MinText
	local label = UI.label(p)
	local stroke = make("UIStroke", { Color = K.Outline, Thickness = 2, Parent = label })
	stroke.Name = "Outline"
	return label
end

local function drawn(parent: Instance, kind: string, px: number, color: Color3, name: string?): Frame
	local icon = DrawnIcons.draw(parent, kind, px, color)
	icon.Name = name or ("Icon_" .. kind)
	return icon
end

local function setIconColor(icon: GuiObject, color: Color3)
	UI.tintIcon(icon, color)
end

-- Construction ----------------------------------------------------------------------------------------------------------------

-- deps = { serverNow = () -> number, seat = 1|2, names = { string }, canReport = bool, tweens = bool, preview = bool?,
--          onLeave = () -> (), onReport = () -> (), onSkip = () -> (), widen = number?, parent = Instance? }
function ClashMeter.new(deps: any)
	local self = setmetatable({ deps = deps, conns = {}, s = {}, pops = {} }, ClashMeter)
	local gui = make("ScreenGui", {
		Name = "MogHud",
		ResetOnSpawn = false,
		DisplayOrder = 11,
		Parent = deps.parent or Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	self.gui = gui
	self.root = frame(gui, "Root", { Size = UDim2.fromScale(1, 1) })
	self.scale = make("UIScale", { Parent = self.root })
	self:_build()
	self.s = {
		phase = "intro",
		round = 1,
		speedIndex = 1,
		wins = { 0, 0 },
		roundsToWin = Config.AuraClash.RoundsToWin,
	}
	table.insert(
		self.conns,
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			self:layout()
		end)
	)
	if not deps.preview then
		table.insert(
			self.conns,
			RunService.RenderStepped:Connect(function()
				self:_step()
			end)
		)
	end
	self:_watchIcons()
	self:layout()
	self:render()
	return self
end

function ClashMeter:_build()
	local deps = self.deps
	local root = self.root
	local e = {}
	self.e = e
	local function side(name: string, label: string, icon: string, onClick: () -> ())
		local b =
			UI.chunkyButton(root, { role = "secondary", text = label, icon = icon, size = UDim2.fromOffset(112, 44), maxTextSize = 20, onClick = onClick })
		b.Name = name
		b.BackgroundColor3 = QUIET
		return b
	end
	e.leave = side("Leave", COPY.Leave, "exitDoor", function()
		deps.onLeave()
	end)
	e.report = side("Report", COPY.Report, "reportFlag", function()
		deps.onReport()
	end)
	e.skip = side("Skip", COPY.Skip, "play", function()
		deps.onSkip()
	end)
	e.skip.Visible = false
	e.report.Visible = deps.canReport == true

	-- the round pill: your two sockets, "Round N" with the speed chevrons, their two sockets
	local pill = frame(root, "ScorePill", {
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(314, 44),
		BackgroundColor3 = K.Ink,
		BackgroundTransparency = 0.14,
		Visible = false,
	})
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = pill })
	make("UIStroke", { Color = K.Frame, Thickness = 2, Parent = pill })
	e.pill = pill
	local function sockets(name: string, color: Color3, x: number)
		local list = {}
		local holder = frame(pill, name, { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(2 * 28 + 4, 28) })
		for i = 1, Config.AuraClash.RoundsToWin do
			local sock = frame(holder, "Socket" .. i, {
				Position = UDim2.fromOffset((i - 1) * 32, 0),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = K.Ink,
				BackgroundTransparency = 0,
			})
			make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = sock })
			make("UIStroke", { Color = color, Thickness = 2, Parent = sock })
			local star = drawn(sock, "star", 20, color, "Star")
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			star.Position = UDim2.fromScale(0.5, 0.5)
			star.Visible = false
			list[i] = { sock = sock, star = star }
		end
		return list
	end
	e.youSockets = sockets("YouSockets", CYAN, 12)
	e.oppSockets = sockets("OppSockets", MAGENTA, 314 - 12 - 60)
	e.round = text(pill, "RoundLabel", {
		Position = UDim2.fromOffset(86, 0),
		Size = UDim2.fromOffset(86, 44),
		Text = COPY.Round:format(1),
		MaxTextSize = 20,
	})
	e.chevs = {}
	for i = 1, 3 do
		local chev = drawn(pill, "right", 14, GOLD, "Chev" .. i)
		chev.Position = UDim2.fromOffset(176 + (i - 1) * 9, 15)
		e.chevs[i] = chev
	end

	-- the block: clock, glass track with its two lamps, and the one big control
	local block = frame(root, "Block", {})
	e.block = block
	e.clock = frame(block, "Clock", {})
	e.bulbs = {}
	for i = 1, Config.AuraClash.UI.Bulbs do
		local bulb = frame(e.clock, "Bulb" .. i, { BackgroundTransparency = 0, BackgroundColor3 = OFF_BULB })
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = bulb })
		make("UIStroke", { Color = K.Outline, Thickness = 1, Parent = bulb })
		e.bulbs[i] = bulb
	end
	e.ready = {}
	for i = 1, Config.AuraClash.UI.ReadyLamps do
		local bulb = frame(e.clock, "Start" .. i, { BackgroundTransparency = 0, BackgroundColor3 = OFF_BULB, Visible = false })
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = bulb })
		make("UIStroke", { Color = K.Outline, Thickness = 1, Parent = bulb })
		e.ready[i] = bulb
	end

	local track = frame(block, "Track", { BackgroundColor3 = K.Ink, BackgroundTransparency = 0.3 })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })
	make("UIStroke", { Color = CYAN, Thickness = 2, Parent = track })
	e.track = track
	local inner = frame(track, "Inner", { Position = UDim2.fromOffset(2, 2), ClipsDescendants = true })
	e.inner = inner
	e.band = frame(inner, "Band", { BackgroundColor3 = GOLD, BackgroundTransparency = 0.4, Size = UDim2.fromScale(0, 1) })
	e.core = frame(inner, "Core", { BackgroundColor3 = GOLD, BackgroundTransparency = 0, Size = UDim2.fromScale(0, 1) })
	e.ticks = {}
	for i, v in { -75, -50, -25, 25, 50, 75 } do
		local top = frame(inner, "TickTop" .. i, { BackgroundColor3 = K.White, BackgroundTransparency = 0.75, Size = UDim2.fromOffset(2, 6) })
		local bottom = frame(inner, "TickBottom" .. i, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			BackgroundColor3 = K.White,
			BackgroundTransparency = 0.75,
			Size = UDim2.fromOffset(2, 6),
		})
		e.ticks[i] = { top = top, bottom = bottom, v = v }
	end
	e.centreLine = frame(inner, "CentreLine", { BackgroundColor3 = K.White, BackgroundTransparency = 0.4, Size = UDim2.fromOffset(2, 1) })
	e.youPin = frame(inner, "YouPin", { BackgroundColor3 = CYAN, BackgroundTransparency = 0, Visible = false })
	make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = e.youPin })
	make("UIStroke", { Color = K.Outline, Thickness = 2, Parent = e.youPin })
	e.oppPin = frame(inner, "OppPin", { BackgroundColor3 = MAGENTA, BackgroundTransparency = 0, Visible = false })
	make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = e.oppPin })
	make("UIStroke", { Color = K.Outline, Thickness = 2, Parent = e.oppPin })
	e.needle = frame(inner, "Needle", { BackgroundColor3 = K.Text, BackgroundTransparency = 0, Size = UDim2.new(0, 10, 1, 0) })
	make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = e.needle })
	make("UIStroke", { Color = K.Outline, Thickness = 2, Parent = e.needle })

	local function lamp(name: string, color: Color3)
		local l = frame(block, name, { BackgroundColor3 = K.Ink, BackgroundTransparency = 0 })
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = l })
		local ring = make("UIStroke", { Color = color, Thickness = 2, Parent = l })
		local icon = drawn(l, "lock", 16, K.Muted, "Lock")
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		return { frame = l, ring = ring, icon = icon, color = color }
	end
	e.lampYou = lamp("LampYou", CYAN)
	e.lampOpp = lamp("LampOpp", MAGENTA)

	-- the big control: three faces of the same button in the same box
	local function face(name: string, role: string, label: string, icon: string, color: Color3?)
		local b = UI.chunkyButton(block, { role = role, text = label, icon = icon, size = UDim2.fromOffset(380, 44), maxTextSize = 34 })
		b.Name = name
		if color then
			b.BackgroundColor3 = color
		end
		return b
	end
	e.waitFace = face("StopWait", "secondary", COPY.Stop, "padlock", nil)
	e.waitFace.Active = false
	e.goFace = face("Stop", "primary", COPY.Stop, "stopSign", nil)
	-- the sign's bar in the button's own colour, so the octagon reads as a stop sign and not as a dot
	local stopIcon = e.goFace:FindFirstChild("Icon")
	local stopBar = stopIcon and stopIcon:FindFirstChild("Bar")
	if stopBar then
		stopBar.BackgroundColor3 = CORAL
	end
	e.lockedFace = face("Locked", "secondary", COPY.Locked, "check", GREEN)
	e.lockedFace.Active = false
	e.goFace.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			self:_tapStop()
		end
	end)

	-- the two result plates
	e.plates = frame(block, "Plates", {})
	local function plate(name: string, icon: string, color: Color3)
		local p = frame(e.plates, name, { BackgroundColor3 = K.Secondary, BackgroundTransparency = 0 })
		make("UICorner", { CornerRadius = UDim.new(0, 14), Parent = p })
		local stroke = make("UIStroke", { Color = K.Outline, Thickness = 3, Parent = p })
		local list = make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = p,
		})
		local mark = drawn(p, icon, 26, color, "Mark")
		mark.LayoutOrder = 1
		local label = text(p, "Number", { Size = UDim2.fromOffset(58, 30), Text = "0", MaxTextSize = 26, LayoutOrder = 2 })
		-- "off": the number is how far from the middle the stop was, so the lower one wins (shown beside every number, 16 px)
		local unit = text(p, "Unit", { Size = UDim2.fromOffset(34, 22), Text = COPY.Off, MaxTextSize = 16, LayoutOrder = 3 })
		local star = drawn(p, "star", 24, K.Ink, "Winner") -- dark on the gold winner face
		star.LayoutOrder = 4
		star.Visible = false
		return { frame = p, stroke = stroke, mark = mark, label = label, unit = unit, star = star, list = list }
	end
	e.plateYou = plate("PlateYou", "diamond", CYAN)
	e.plateOpp = plate("PlateOpp", "disc", MAGENTA)

	-- the finished match: the aura strip (in the meter's place) and Rematch / Done (in Stop's)
	e.strip = frame(block, "AuraStrip", { BackgroundColor3 = K.Ink, BackgroundTransparency = 0.14, Visible = false })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = e.strip })
	make("UIStroke", { Color = GOLD, Thickness = 2, Parent = e.strip })
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = e.strip,
	})
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = e.strip })
	e.stripIcon = drawn(e.strip, "aura", 22, GOLD, "AuraIcon")
	e.stripIcon.LayoutOrder = 1
	e.stripNumber = text(e.strip, "AuraNumber", { Size = UDim2.fromOffset(74, 30), Text = "+0", MaxTextSize = 26, LayoutOrder = 2 })
	e.stripChip =
		frame(e.strip, "SetChip", { BackgroundColor3 = K.Panel, BackgroundTransparency = 0, Size = UDim2.fromOffset(70, 22), LayoutOrder = 3, Visible = false })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = e.stripChip })
	make("UIStroke", { Color = GOLD, Thickness = 2, Parent = e.stripChip })
	e.stripChipLabel = text(e.stripChip, "ChipLabel", { Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0), Text = "+0", MaxTextSize = 16 })
	local bar = frame(e.strip, "GoalBar", { BackgroundColor3 = K.Ink, BackgroundTransparency = 0, Size = UDim2.fromOffset(40, 10), LayoutOrder = 4 })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = bar })
	make("UIStroke", { Color = K.Outline, Thickness = 2, Parent = bar })
	make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = bar })
	e.goalFill = frame(bar, "Fill", { BackgroundColor3 = GOLD, BackgroundTransparency = 0, Size = UDim2.fromScale(0, 1) })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = e.goalFill })
	e.goalLabel = text(e.strip, "ToGo", { Size = UDim2.fromOffset(80, 22), Text = "", MaxTextSize = 16, LayoutOrder = 5 })

	e.choice = frame(block, "Choice", {})
	e.rematch = UI.chunkyButton(e.choice, {
		role = "primary",
		text = COPY.Rematch,
		icon = "play",
		size = UDim2.fromOffset(186, 44),
		maxTextSize = 34,
		onClick = function()
			self:_rematch()
		end,
	})
	e.rematch.Name = "Rematch"
	e.done = UI.chunkyButton(e.choice, {
		role = "secondary",
		text = COPY.Done,
		icon = "check",
		size = UDim2.fromOffset(186, 44),
		maxTextSize = 34,
		onClick = function()
			self:_done()
		end,
	})
	e.done.Name = "Done"

	-- ribbons: Perfect over the meter, the verdict over the finished match
	local function ribbon(name: string)
		local r = frame(root, name, { BackgroundColor3 = GOLD, BackgroundTransparency = 0, Rotation = -3, Visible = false })
		make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = r })
		make("UIStroke", { Color = K.Outline, Thickness = 3, Parent = r })
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = r,
		})
		local scale = make("UIScale", { Parent = r })
		local left = drawn(r, "star", 26, K.White, "Left")
		left.LayoutOrder = 1
		local trophy = drawn(r, "trophy", 28, K.White, "Trophy")
		trophy.LayoutOrder = 1
		trophy.Visible = false
		local shield = drawn(r, "shield", 28, CYAN, "Shield")
		shield.LayoutOrder = 1
		shield.Visible = false
		local label = text(r, "Label", { Size = UDim2.fromOffset(120, 32), Text = "", MaxTextSize = 26, LayoutOrder = 2 })
		local right = drawn(r, "star", 26, K.White, "Right")
		right.LayoutOrder = 3
		return { frame = r, scale = scale, left = left, trophy = trophy, shield = shield, label = label, right = right }
	end
	e.perfect = ribbon("PerfectRibbon")
	e.perfect.label.Text = COPY.Perfect
	e.verdict = ribbon("VerdictRibbon")
	e.verdict.left.Visible = false -- the verdict wears a trophy or a shield, not a star
	e.verdict.right.Visible = false
	-- the disclosure sits on a dark chip so it reads on any scene
	e.setLine = frame(
		root,
		"SetBonusLine",
		{ AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(380, 28), BackgroundColor3 = K.Ink, BackgroundTransparency = 0.12, Visible = false }
	)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = e.setLine })
	make("UIStroke", { Color = GOLD, Thickness = 2, Parent = e.setLine })
	e.setLineText = text(e.setLine, "Text", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		Text = ClashLayout.setBonusLine(),
		Font = UI.BodyFont,
		TextColor3 = K.Text,
		MaxTextSize = 16,
	})
end

-- The icon of a chunky button sits at the left end of the icon-and-words group. UI.chunkyButton places it from the button's
-- AbsoluteSize and TextBounds, which are SCREEN pixels, against design-pixel offsets: right at scale 1, wrong inside this overlay's
-- UIScale on a tablet (the icon lands on the words). So it is placed again here from design pixels, after the button's own placing.
function ClashMeter:_placeIcon(button: TextButton)
	local icon = button:FindFirstChild("Icon")
	local pad = button:FindFirstChildOfClass("UIPadding")
	local scale = if self.m then self.m.scale else 1
	if not icon or not pad or button.Text == "" or button.TextBounds.X <= 0 or button.AbsoluteSize.X <= 0 then
		return
	end
	icon.Position =
		UDim2.new(0, WindowLayout.iconLeft(button.AbsoluteSize.X / scale, pad.PaddingLeft.Offset, icon.Size.X.Offset, button.TextBounds.X / scale), 0.5, 0)
end

function ClashMeter:_watchIcons()
	local e = self.e
	for _, button in { e.leave, e.report, e.skip, e.waitFace, e.goFace, e.lockedFace, e.rematch, e.done } do
		local function place()
			-- deferred: runs after UI.chunkyButton's own handlers for the same change, whatever order Roblox fires them in
			task.defer(function()
				if not self.destroyed then
					self:_placeIcon(button)
				end
			end)
		end
		table.insert(self.conns, button:GetPropertyChangedSignal("TextBounds"):Connect(place))
		table.insert(self.conns, button:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	end
end

-- Layout ----------------------------------------------------------------------------------------------------------------------

function ClashMeter:layout()
	local size = self.gui.AbsoluteSize
	if size.X < 2 or size.Y < 2 then
		return
	end
	local m = ClashLayout.metrics(size)
	self.m = m
	local e = self.e
	self.scale.Scale = m.scale
	self.root.Size = UDim2.fromOffset(m.W, m.H)
	local u = Config.AuraClash.UI

	e.leave.Position = UDim2.fromOffset(u.SideMargin, u.TopRow)
	e.report.AnchorPoint = Vector2.new(1, 0)
	e.report.Position = UDim2.fromOffset(m.W - u.SideMargin, u.TopRow)
	e.skip.AnchorPoint = Vector2.new(1, 0)
	local skipRight = m.W - u.SideMargin - (if self.deps.canReport then m.sideW + 8 else 0)
	e.skip.Position = UDim2.fromOffset(skipRight, u.TopRow)
	e.pill.Position = UDim2.fromOffset(m.W / 2, m.scoreY)

	e.block.Position = UDim2.fromOffset(m.blockX, m.blockY)
	e.block.Size = UDim2.fromOffset(m.BW, m.blockH)
	e.clock.Position = UDim2.fromOffset(m.trackX, 0)
	e.clock.Size = UDim2.fromOffset(m.trackW, m.bulb)
	local bulbs = #e.bulbs
	for i, bulb in e.bulbs do
		bulb.Size = UDim2.fromOffset(m.bulb, m.bulb)
		bulb.Position = UDim2.fromOffset(2 + (m.trackW - 4 - m.bulb) * ((i - 1) / (bulbs - 1)), 0)
	end
	for i, bulb in e.ready do
		bulb.Size = UDim2.fromOffset(m.bulb, m.bulb)
		bulb.Position = UDim2.fromOffset(m.trackW / 2 - m.bulb / 2 + (i - 2) * 28, 0)
	end
	e.track.Position = UDim2.fromOffset(m.trackX, m.trackY)
	e.track.Size = UDim2.fromOffset(m.trackW, m.track)
	e.inner.Size = UDim2.fromOffset(m.innerW, m.track - 4)
	local innerH = m.track - 4
	local band, core = ClashLayout.band(m), ClashLayout.core(m)
	e.band.Position, e.band.Size = UDim2.fromOffset(band.left, 0), UDim2.fromOffset(band.width, innerH)
	e.core.Position, e.core.Size = UDim2.fromOffset(core.left, 0), UDim2.fromOffset(core.width, innerH)
	for _, t in e.ticks do
		local x = ClashLayout.needleCentre(m, t.v / 100) - 1
		t.top.Position = UDim2.fromOffset(x, 0)
		t.bottom.Position = UDim2.new(0, x, 1, 0)
	end
	e.centreLine.Position = UDim2.fromOffset(ClashLayout.needleCentre(m, 0) - 1, 0)
	e.centreLine.Size = UDim2.fromOffset(2, innerH)
	e.needle.Size = UDim2.fromOffset(u.NeedleWidth, innerH)
	for _, pin in { e.youPin, e.oppPin } do
		pin.Size = UDim2.fromOffset(u.NeedleWidth, math.floor(innerH / 2))
	end
	e.oppPin.AnchorPoint = Vector2.new(0, 1)
	for _, l in { { e.lampYou, 0 }, { e.lampOpp, m.BW - m.lamp } } do
		local lamp, x = l[1], l[2]
		lamp.frame.Position = UDim2.fromOffset(x, m.trackY + m.track / 2 - m.lamp / 2)
		lamp.frame.Size = UDim2.fromOffset(m.lamp, m.lamp)
		lamp.icon.Size = UDim2.fromOffset(m.lamp - 8, m.lamp - 8)
	end
	for _, f in { e.waitFace, e.goFace, e.lockedFace } do
		f.Position = UDim2.fromOffset(0, m.stopY)
		f.Size = UDim2.fromOffset(m.BW, m.stop)
		local limit = f:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit.MaxTextSize = if m.compact then 26 else 34
		end
	end
	e.plates.Position = UDim2.fromOffset(0, m.stopY)
	e.plates.Size = UDim2.fromOffset(m.BW, m.stop)
	local half = (m.BW - 8) / 2
	e.plateYou.frame.Position, e.plateYou.frame.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(half, m.stop)
	e.plateOpp.frame.Position, e.plateOpp.frame.Size = UDim2.fromOffset(half + 8, 0), UDim2.fromOffset(half, m.stop)
	e.strip.Position = UDim2.fromOffset(0, 0)
	e.strip.Size = UDim2.fromOffset(m.BW, m.grp)
	e.choice.Position = UDim2.fromOffset(0, m.stopY)
	e.choice.Size = UDim2.fromOffset(m.BW, m.stop)
	e.rematch.Position, e.rematch.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(half, m.stop)
	e.done.Position, e.done.Size = UDim2.fromOffset(half + 8, 0), UDim2.fromOffset(half, m.stop)
	local rw = u.PerfectRibbonWidth
	e.perfect.frame.AnchorPoint = Vector2.new(0.5, 0)
	e.perfect.frame.Size = UDim2.fromOffset(rw, m.ribbonH)
	e.perfect.frame.Position = UDim2.fromOffset(m.W / 2, m.ribbonY)
	local vw = u.VerdictRibbonWidth
	e.verdict.frame.AnchorPoint = Vector2.new(0.5, 0)
	e.verdict.frame.Size = UDim2.fromOffset(vw, m.ribbonH)
	e.verdict.frame.Position = UDim2.fromOffset(m.W / 2, m.ribbonY)
	-- above the ribbon with room for its tilt (it is turned 3 degrees, so a corner lifts about 6 px)
	e.setLine.Position = UDim2.fromOffset(m.W / 2, m.ribbonY - 14 - 28)
	e.setLine.Size = UDim2.fromOffset(math.min(m.BW, m.W - 24), 28)
	self:render()
end

-- Rendering ---------------------------------------------------------------------------------------------------------------------

local function setLamp(lamp: any, lit: boolean)
	lamp.frame.BackgroundColor3 = if lit then lamp.color else K.Ink
	setIconColor(lamp.icon, if lit then K.White else K.Muted)
end

local function pop(self: any, ribbon: any)
	if not self.deps.tweens or UI.reducedMotion() then
		ribbon.scale.Scale = 1
		return
	end
	ribbon.scale.Scale = 0.6
	TweenService:Create(ribbon.scale, TweenInfo.new(Config.AuraClash.UI.PlateSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Draws the model. Safe to call at any time.
function ClashMeter:render()
	local m, e, s = self.m, self.e, self.s
	if not m then
		return
	end
	local phase = s.phase
	local inMatch = phase ~= "intro"
	local result = phase == "round"
	local finished = phase == "match"
	e.pill.Visible = inMatch
	e.block.Visible = inMatch
	local faceKind = ClashLayout.faceFor(phase)

	-- top row: Leave is hidden in the finished match (Done is the way out), Report stays; Skip is MogCutscene's (it shows while it counts)
	e.leave.Visible = not finished
	e.report.Visible = self.deps.canReport == true

	-- the score pill
	for i, sock in e.youSockets do
		local on = (s.wins[1] or 0) >= i
		sock.star.Visible = on
		sock.sock.BackgroundColor3 = if on then K.PanelLight else K.Ink
	end
	for i, sock in e.oppSockets do
		local on = (s.wins[2] or 0) >= i
		sock.star.Visible = on
		sock.sock.BackgroundColor3 = if on then K.PanelLight else K.Ink
	end
	-- once the match is over the pill says Final (it would still read the last round number), and the speed chevrons go
	e.round.Text = if finished then COPY.Final else COPY.Round:format(s.round or 1)
	for i, chev in e.chevs do
		UI.fadeIcon(chev, if finished then 1 elseif i <= math.min(s.speedIndex or 1, 3) then 0 else 0.75)
	end

	-- the clock and the meter group: hidden when the match is finished (the aura strip takes its place)
	e.clock.Visible = not finished
	e.track.Visible = not finished
	e.lampYou.frame.Visible = not finished
	e.lampOpp.frame.Visible = not finished
	local readyMode = phase == "waiting" or phase == "ready"
	for _, bulb in e.bulbs do
		bulb.Visible = not readyMode
	end
	for i, bulb in e.ready do
		bulb.Visible = readyMode
		bulb.BackgroundColor3 = if i <= (s.readyLit or 0) then PEACH else OFF_BULB
	end
	local lit = s.bulbsLit or 0
	for i, bulb in e.bulbs do
		local on = i <= lit
		bulb.BackgroundColor3 = if on then (if ClashLayout.bulbHot(lit) and i <= lit then CORAL else CYAN) else OFF_BULB
		bulb.BackgroundTransparency = if on and s.youLocked then Config.AuraClash.UI.LockedDim else 0
	end
	e.track.BackgroundTransparency = if s.youLocked and phase == "locked" then 0.5 else 0.3

	-- needle: it sweeps in the sweep, rests at the left end otherwise and is gone in the result (the pins say where)
	e.needle.Visible = not result and not finished
	e.needle.Position = UDim2.fromOffset(ClashLayout.needleLeft(m, s.needleX or -1), 0)
	e.youPin.Visible = (phase == "locked" or result) and s.youPin ~= nil
	e.oppPin.Visible = result and s.oppPin ~= nil
	if s.youPin ~= nil then
		e.youPin.Position = UDim2.fromOffset(ClashLayout.needleLeft(m, s.youPin), 0)
	end
	if s.oppPin ~= nil then
		e.oppPin.Position = UDim2.fromOffset(ClashLayout.needleLeft(m, s.oppPin), m.track - 4)
	end

	-- the lamps: yours when you lock, theirs only after your own lock or the close (ClashLayout.lampsFor)
	local lamps = ClashLayout.lampsFor(s.youLocked == true, s.oppStopped == true, result or phase == "closed")
	setLamp(e.lampYou, lamps.you)
	setLamp(e.lampOpp, lamps.opp)

	-- the one big control
	e.waitFace.Visible = faceKind == "wait"
	e.goFace.Visible = faceKind == "go"
	e.lockedFace.Visible = faceKind == "locked"
	e.plates.Visible = faceKind == "plates"
	e.strip.Visible = finished and s.strip ~= nil
	e.choice.Visible = finished and s.canRematch == true
	if result and s.plates then
		for _, pair in { { e.plateYou, s.plates.you }, { e.plateOpp, s.plates.opp } } do
			local p, d = pair[1], pair[2]
			p.label.Text = d.text
			p.unit.Visible = not d.missed
			p.frame.BackgroundColor3 = if d.win then GOLD else K.Secondary
			p.label.TextColor3 = K.White
			p.star.Visible = d.win == true
			p.stroke.Color = if d.win then GOLD else K.Outline
		end
	end
	if finished and s.strip then
		local strip = s.strip
		e.stripNumber.Text = (if strip.kept then COPY.Kept .. " " else "") .. strip.primary
		e.stripNumber.Size = UDim2.fromOffset(if strip.kept then 108 else 74, 30)
		e.stripChip.Visible = strip.setBonus ~= nil
		e.stripChipLabel.Text = strip.setBonus or ""
		e.goalFill.Size = UDim2.fromScale(strip.goal or 0, 1)
		e.goalLabel.Text = strip.toGo or ""
		e.goalLabel.Visible = strip.toGo ~= nil
	end
	e.rematch.Active = not s.rematchSent
	e.rematch.Text = if s.rematchSent then COPY.Waiting else COPY.Rematch

	-- ribbons
	e.perfect.frame.Visible = result and s.perfect == true
	local v = s.verdict
	e.verdict.frame.Visible = finished and v ~= nil
	if v then
		local win = v.tone == "win"
		e.verdict.frame.BackgroundColor3 = if win then GOLD else K.Secondary
		e.verdict.label.Text = v.text
		e.verdict.trophy.Visible = win
		e.verdict.shield.Visible = not win
	end
	e.setLine.Visible = finished and s.setLine == true
end

-- Model setters ----------------------------------------------------------------------------------------------------------------

function ClashMeter:set(patch: { [string]: any })
	for k, v in patch do
		self.s[k] = v
	end
	self:render()
end

function ClashMeter:setIntro()
	self:set({ phase = "intro" })
end

-- The intro is over: the block appears with Stop as a wait state.
function ClashMeter:setWaiting()
	self:set({
		phase = "waiting",
		readyLit = 0,
		bulbsLit = 0,
		needleX = -1,
		youLocked = false,
		oppStopped = false,
		youPin = nil,
		oppPin = nil,
		perfect = false,
		plates = nil,
	})
end

-- A fresh match on the same overlay (a rematch): back to the intro, nothing carried over.
function ClashMeter:resetMatch()
	if self.matchThread then
		pcall(task.cancel, self.matchThread)
		self.matchThread = nil
	end
	if self.resultThread then
		pcall(task.cancel, self.resultThread)
		self.resultThread = nil
	end
	self.aura = nil
	self.s = { phase = "intro", round = 1, speedIndex = 1, wins = { 0, 0 }, roundsToWin = Config.AuraClash.RoundsToWin }
	self:render()
end

-- A `round` message.
function ClashMeter:onRound(msg: any)
	self:set({
		phase = "ready",
		round = msg.round,
		speedIndex = msg.speedIndex,
		halfPeriod = msg.halfPeriod,
		opensAt = msg.opensAt,
		sweepAt = msg.sweepAt,
		closesAt = msg.closesAt,
		wins = { msg.mine or 0, msg.theirs or 0 },
		roundsToWin = msg.roundsToWin,
		readyLit = 0,
		bulbsLit = 0,
		needleX = -1,
		youLocked = false,
		oppStopped = false,
		youPin = nil,
		oppPin = nil,
		plates = nil,
		perfect = false,
		sent = false,
	})
end

-- The server confirmed our lock (it never says where). Normally the tap already showed it.
function ClashMeter:onStopped(msg: any)
	local s = self.s
	if msg.round == s.round and not s.youLocked and s.phase == "sweep" then
		self:_lock()
	end
end

-- The opponent has locked: the lamp lights per the lamp rule (render decides), and the round may close early.
function ClashMeter:onOpponentStopped(msg: any)
	if msg.round == self.s.round then
		self:set({ oppStopped = true, closesAt = if type(msg.closesAt) == "number" then msg.closesAt else self.s.closesAt })
	end
end

-- The tap on Stop: only in the sweep, once.
function ClashMeter:_tapStop()
	local s = self.s
	if s.phase ~= "sweep" or s.youLocked or s.sent then
		return
	end
	s.sent = true
	if not self.deps.preview then
		Net.event("MogPick"):FireServer(s.round) -- the round number only: the server judges from its own clock
	end
	self:_lock()
end

function ClashMeter:_lock()
	local s = self.s
	local now = self.deps.serverNow()
	local x = ClashLayout.positionAt(now, s.sweepAt or now, s.halfPeriod or 1)
	Sfx.play("BrickPop", 0.5, 1.2)
	self:set({ phase = "locked", youLocked = true, youPin = x, needleX = x })
end

-- A `roundResult`: shown at its showAt (the server withholds it until every client has the plan).
function ClashMeter:onRoundResult(msg: any)
	local deps = self.deps
	local seat = deps.seat
	local delay = math.max(0, (msg.showAt or 0) - deps.serverNow())
	local round = msg.round
	local function show()
		if self.destroyed or self.s.round ~= round then
			return
		end
		local plates = ClashLayout.plates(msg, seat)
		local you, opp = plates.you, plates.opp
		self:set({
			phase = "round",
			plates = plates,
			youPin = you.x or nil,
			oppPin = opp.x or nil,
			youLocked = not you.missed,
			oppStopped = not opp.missed,
			wins = { msg.wins[seat] or 0, msg.wins[3 - seat] or 0 },
			perfect = ClashLayout.perfectRibbon(msg, seat, deps.widen),
		})
		if self.s.perfect then
			pop(self, self.e.perfect)
			Sfx.play("LevelUp", 0.35, 1.3)
		end
		Sfx.play(if msg.winnerSeat == seat then "Point" else "Collect", 0.5, 1)
	end
	if self.deps.preview or delay <= 0 then
		show()
	else
		self.resultThread = task.delay(delay, show)
	end
end

-- The finished match: the verdict, the aura strip once the server says what was earned, Rematch and Done.
function ClashMeter:showMatch(winnerSeat: number?, isDraw: boolean?, canRematch: boolean?)
	local aura = self.aura
	local verdict = ClashLayout.verdict(winnerSeat, self.deps.seat, isDraw)
	local s = self.s
	self:set({
		phase = "match",
		verdict = verdict,
		canRematch = if canRematch ~= nil then canRematch else s.canRematch,
		winnerSeat = winnerSeat,
		strip = if aura then ClashLayout.auraStrip(aura, verdict.tone == "win") else nil,
		setLine = self:_wearsSet() or (aura ~= nil and aura.setBonus ~= nil),
	})
	pop(self, self.e.verdict)
end

-- Schedules the finished-match panel for server time `at`.
function ClashMeter:scheduleMatch(at: number, winnerSeat: number?, isDraw: boolean?, canRematch: boolean?)
	local delay = math.max(0, at - self.deps.serverNow())
	if self.matchThread then
		pcall(task.cancel, self.matchThread)
	end
	self.matchThread = task.delay(delay, function()
		if not self.destroyed then
			self:showMatch(winnerSeat, isDraw, canRematch)
		end
	end)
end

function ClashMeter:setCanRematch(can: boolean)
	self:set({ canRematch = can })
end

-- The `aura` message for this player: what the battle earned, and the set bonus line with it.
function ClashMeter:onAura(msg: any)
	self.aura = msg
	if self.s.phase == "match" then
		local win = self.s.verdict and self.s.verdict.tone == "win"
		self:set({ strip = ClashLayout.auraStrip(msg, win), setLine = self:_wearsSet() or msg.setBonus ~= nil })
	end
end

function ClashMeter:_wearsSet(): boolean
	local get = self.deps.wornSet
	return get ~= nil and get() == true
end

function ClashMeter:_rematch()
	if self.s.rematchSent or self.s.phase ~= "match" then
		return
	end
	self:set({ rematchSent = true })
	if not self.deps.preview then
		Net.event("MogRematchVote"):FireServer(true)
	end
end

function ClashMeter:_done()
	if self.s.phase ~= "match" then
		return
	end
	if not self.deps.preview then
		Net.event("MogRematchVote"):FireServer(false)
	end
end

-- Frame step --------------------------------------------------------------------------------------------------------------------

-- Drives the clock, the needle and the start lamps from server time while a round is live.
function ClashMeter:_step()
	local s = self.s
	local phase = s.phase
	if phase ~= "ready" and phase ~= "sweep" and phase ~= "locked" and phase ~= "closed" then
		return
	end
	local now = self.deps.serverNow()
	if phase == "ready" then
		local lit = ClashLayout.readyLamps(now - (s.opensAt or now))
		if now >= (s.sweepAt or math.huge) then
			self:set({ phase = "sweep", readyLit = 3 })
			Sfx.play("Collect", 0.3, 1.6)
		elseif lit ~= s.readyLit then
			self:set({ readyLit = lit })
		end
		return
	end
	local remaining = ClashLayout.remaining(now, s.sweepAt or now)
	if phase == "sweep" then
		local x = ClashLayout.positionAt(now, s.sweepAt, s.halfPeriod)
		local lit = ClashLayout.bulbsLit(remaining)
		s.needleX = x
		if lit ~= s.bulbsLit then
			s.bulbsLit = lit
			self:render()
		else
			self.e.needle.Position = UDim2.fromOffset(ClashLayout.needleLeft(self.m, x), 0)
		end
		if now >= (s.sweepAt or 0) + Config.AuraClash.StopWindowSeconds then
			-- the window is shut: no Stop. A miss is not declared before the server's result.
			self:set({ phase = "closed", bulbsLit = 0 })
		end
	end
	-- locked: the clock and the needle are frozen where you stopped (nothing to step)
end

function ClashMeter:destroy()
	self.destroyed = true
	if self.resultThread then
		pcall(task.cancel, self.resultThread)
	end
	if self.matchThread then
		pcall(task.cancel, self.matchThread)
	end
	for _, c in self.conns do
		c:Disconnect()
	end
	self.conns = {}
	self.gui:Destroy()
end

-- Preview (the Studio checks) ---------------------------------------------------------------------------------------------------

-- The nine battle states of the approved mockup, with its numbers, for the layout and overlap audits.
ClashMeter.PreviewStates = { "waiting", "ready", "sweep", "locked", "round", "missed", "perfect", "match-win", "match-keep" }

function ClashMeter:showState(name: string)
	local seat = self.deps.seat
	local base = { perfect = false, verdict = nil, strip = nil, plates = nil, rematchSent = false, setLine = false, canRematch = false }
	self:set(base)
	if name == "waiting" then
		self:set({
			phase = "waiting",
			round = 1,
			wins = { 0, 0 },
			speedIndex = 1,
			readyLit = 0,
			bulbsLit = 0,
			needleX = -1,
			youLocked = false,
			oppStopped = false,
		})
	elseif name == "ready" then
		self:set({
			phase = "ready",
			round = 2,
			wins = { 1, 0 },
			speedIndex = 2,
			readyLit = 2,
			bulbsLit = 0,
			needleX = -1,
			youLocked = false,
			oppStopped = false,
		})
	elseif name == "sweep" then
		self:set({
			phase = "sweep",
			round = 2,
			wins = { 1, 0 },
			speedIndex = 2,
			bulbsLit = 14,
			needleX = -0.38,
			youLocked = false,
			oppStopped = false,
			youPin = nil,
		})
	elseif name == "locked" then
		self:set({
			phase = "locked",
			round = 2,
			wins = { 1, 0 },
			speedIndex = 2,
			bulbsLit = 11,
			needleX = 0.06,
			youLocked = true,
			oppStopped = true,
			youPin = 0.06,
		})
	elseif name == "round" or name == "missed" or name == "perfect" then
		local result = {
			round = 2,
			offs = { 9, 4 },
			positions = { 0.09, -0.04 },
			missed = { false, false },
			perfect = { false, false },
			winnerSeat = 2,
			wins = { 1, 1 },
		}
		if name == "missed" then
			result.offs, result.positions, result.missed = { 100, 7 }, { false, 0.07 }, { true, false }
		elseif name == "perfect" then
			result.offs, result.positions, result.perfect, result.winnerSeat, result.wins = { 2, 11 }, { 0.02, -0.11 }, { true, false }, 1, { 2, 1 }
		end
		if seat == 2 then
			-- seats follow the player: swap so the preview reads the same from either seat
			result.offs = { result.offs[2], result.offs[1] }
			result.positions = { result.positions[2], result.positions[1] }
			result.missed = { result.missed[2], result.missed[1] }
			result.perfect = { result.perfect[2], result.perfect[1] }
			result.winnerSeat = 3 - result.winnerSeat
			result.wins = { result.wins[2], result.wins[1] }
		end
		local plates = ClashLayout.plates(result, seat)
		self:set({
			phase = "round",
			round = if name == "perfect" then 3 else 2,
			speedIndex = if name == "perfect" then 3 else 2,
			wins = { result.wins[seat], result.wins[3 - seat] },
			plates = plates,
			youPin = plates.you.x or nil,
			oppPin = plates.opp.x or nil,
			youLocked = not plates.you.missed,
			oppStopped = true,
			perfect = ClashLayout.perfectRibbon(result, seat, 0),
			bulbsLit = 0,
			needleX = -1,
		})
	elseif name == "match-win" or name == "match-keep" then
		local win = name == "match-win"
		local aura = if win then { gained = 5, setBonus = 1.2, shown = 17, best = 108 } else { gained = 0, shown = 120, best = 120 }
		self.aura = aura
		self:set({ round = 3, speedIndex = 3, wins = if win then { 2, 1 } else { 1, 2 }, bulbsLit = 0 })
		self:showMatch(if win then seat else 3 - seat, false, true)
	end
end

return ClashMeter
