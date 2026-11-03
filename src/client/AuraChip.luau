--!nonstrict
-- The HUD aura chip, its "+N" pulse and the aura toasts (card aura-battles, P3; docs/ui/aura-battles.md).
--  * The chip sits under the ticket readout: a flame (its size and the stroke follow the tier), the number, a 4 px bar to the next
--    title rung, and a shield / eye-off badge for Battles off / Hide aura. Tapping it shows the title for 3 s.
--  * It RESTS (flame and bar dim to 60%, nothing else changes) once the passive daily maximum is reached; no red, no minus.
--  * Passive ticks are silent. A "+N" pill under the chip shows the whole aura added since the last one, at most once a minute
--    (AuraLayout.pulseDue) and never while another thing holds that slot.
--  * Battle toasts: "You took N aura", "You kept N aura", "It's a draw"; one "Daily aura max reached"; a title toast on a new rung.
-- Everything shown comes from the server (the Profile push and the MogState aura messages); no amount is ever computed here.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local AuraLayout = require(Shared.AuraLayout)
local AuraRules = require(Shared.AuraRules)
local AuraTitles = require(Shared.AuraTitles)
local Config = require(Shared.Config)
local AuraTags = require(script.Parent.AuraTags)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Modal = require(script.Parent.Modal)
local MogCutscene = require(script.Parent.MogCutscene)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local AuraChip = {}

local A = Config.Aura
local C = A.Chip
local P = A.Pulse
local K = A.Toast
local player = Players.LocalPlayer

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	return UI.make(className, props, children)
end

local function viewport(): Vector2
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(800, 600)
end

local function isLarge(): boolean
	local v = viewport()
	return math.min(v.X, v.Y) >= C.LargeMin
end

-- What the chip knows about the owner (all from the server).
local view = { aura = nil :: number?, best = 0, rest = false, hidden = false, shield = false, rung = nil :: number?, rungKnown = false }

local deps: any = nil
local chip: TextButton? = nil
local face: CanvasGroup? = nil
local flameHolder: Frame? = nil
local number: TextLabel? = nil
local badgeRow: Frame? = nil
local caption: TextLabel? = nil
local barFill: Frame? = nil
local stroke: UIStroke? = nil
local slot: CanvasGroup? = nil
local slotLabel: TextLabel? = nil
local slotFlame: Frame? = nil

local shownValue = 0 -- the number on the chip right now (it counts up on a win)
local hudVisible = true
local flameTier: number? = nil
local slotToken = 0
local slotBusy = false
local toastUntil = 0
local pulse = AuraLayout.pulseNew()
local pulseTimer = false
local countToken = 0
local profileQueued = false
local countTarget: number? = nil -- where the number is heading (a profile push must not cut a count-up short)

-- Layout --------------------------------------------------------------------------------------------------------------------

local function rungOf(best: number): number?
	local r = AuraTitles.forBest(best)
	return if r then r.index else nil
end

local function badgeCount(): number
	return (if view.shield then 1 else 0) + (if view.hidden then 1 else 0)
end

local function setBadge(name: string, kind: string, on: boolean)
	local row = badgeRow
	if not row then
		return
	end
	local existing = row:FindFirstChild(name)
	if on and not existing then
		local holder = make("Frame", {
			Name = name,
			Size = UDim2.fromOffset(C.Badge, C.Badge),
			BackgroundTransparency = 1,
			LayoutOrder = if kind == "shield" then 1 else 2,
			Parent = row,
		})
		DrawnIcons.draw(holder, kind, C.Badge, UI.Colors.Muted)
	elseif not on and existing then
		existing:Destroy()
	end
end

-- The look of the chip for the state: flame size and colour, number, bar, badges, dimming.
local function refresh()
	if not chip or not face or not number or not flameHolder or not barFill or not stroke then
		return
	end
	local value = view.aura
	local large = isLarge()
	local tier = if value then select(1, AuraRules.tierFor(value)) else 1
	local color = AuraTags.tierColor(tier)
	stroke.Color = color
	local text = if value then AuraRules.format(shownValue) else "--"
	number.Text = text
	number.TextColor3 = color
	if flameTier ~= tier then
		flameTier = tier
		flameHolder:ClearAllChildren()
		UI.icon("flame", C.Flame).Parent = flameHolder
	end
	setBadge("Shield", "shield", view.shield)
	setBadge("EyeOff", "eyeOff", view.hidden)
	local height = if large then C.HeightLarge else C.Height
	chip.Size = UDim2.fromOffset(AuraLayout.chipWidth(text, badgeCount()), height)
	chip.Position = UDim2.fromOffset(C.Pos.X, C.Pos.Y)
	-- the bar follows the best aura ever, so it never shrinks
	local reached = AuraTitles.forBest(view.best)
	local nextRung = AuraTitles.nextRung(view.best)
	local fraction = 1
	if nextRung then
		local base = if reached then reached.at else 0
		fraction = math.clamp((view.best - base) / math.max(1, nextRung.at - base), 0, 1)
	end
	barFill.Size = UDim2.fromScale(fraction, 1)
	barFill.BackgroundColor3 = color
	if caption then
		caption.Visible = large
		caption.Text = if reached then reached.name else ""
		caption.TextColor3 = if reached then AuraTags.tierColor(AuraLayout.titleTier(reached.index)) else UI.Colors.Muted
	end
	-- resting: the flame and the bar dim to 60%; Hide aura dims the whole chip to half
	local restAlpha = if view.rest then C.RestTransparency else 0
	for _, d in flameHolder:GetChildren() do
		if d:IsA("TextLabel") then
			d.TextTransparency = restAlpha
		end
	end
	barFill.BackgroundTransparency = restAlpha
	face.GroupTransparency = if view.hidden or view.aura == nil then C.HiddenDim else 0
	chip.Visible = hudVisible and not (Modal.isOpen() and not isLarge())
	if slot then
		slot.Position = UDim2.fromOffset(C.Pos.X, C.Pos.Y + height + P.SlotGap)
	end
end

-- The count-up (0.4 s) for a win, or a quick fade-through for a quiet change.
local function showNumber(target: number, countUp: boolean)
	countToken += 1
	countTarget = target
	local token = countToken
	local from = shownValue
	if not countUp or UI.reducedMotion() or target <= from + 1 or not number then
		shownValue = target
		refresh()
		return
	end
	task.spawn(function()
		local steps = 8
		for i = 1, steps do
			if token ~= countToken then
				return
			end
			shownValue = math.floor(from + (target - from) * i / steps)
			refresh()
			task.wait(C.CountSeconds / steps)
		end
		if token == countToken then
			shownValue = target
			refresh()
		end
	end)
end

-- The drop slot (the title popover and the +N pulse take turns) -------------------------------------------------------------

local function showSlot(text: string, color: Color3, seconds: number)
	if not slot or not slotLabel or not slotFlame then
		return
	end
	slotToken += 1
	local token = slotToken
	slotBusy = true
	slotLabel.Text = text
	slotLabel.TextColor3 = color
	slotFlame:ClearAllChildren()
	UI.icon("flame", P.FlameSize).Parent = slotFlame
	local height = if chip then chip.Size.Y.Offset else C.Height
	local y = C.Pos.Y + height + P.SlotGap
	local reduce = UI.reducedMotion()
	-- it starts Rise px lower and drifts up to the resting gap, so it never closes in on the chip
	slot.Position = UDim2.fromOffset(C.Pos.X, if reduce then y else y + P.Rise)
	slot.Visible = true
	if reduce then
		slot.GroupTransparency = 0
	else
		slot.GroupTransparency = 1
		TweenService:Create(slot, TweenInfo.new(P.FadeIn), { GroupTransparency = 0 }):Play()
		-- it rises a little while it holds, then fades out
		TweenService:Create(slot, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(C.Pos.X, y) }):Play()
	end
	task.delay(seconds, function()
		if token ~= slotToken or not slot then
			return
		end
		if reduce then
			slot.Visible = false
		else
			local out = TweenService:Create(slot, TweenInfo.new(P.FadeOut), { GroupTransparency = 1 })
			out:Play()
			out.Completed:Wait()
			if token == slotToken then
				slot.Visible = false
			end
		end
		if token == slotToken then
			slotBusy = false
		end
	end)
end

local function blocked(): boolean
	return slotBusy or MogCutscene.isActive() or Modal.isOpen() or os.clock() < toastUntil
end

local tryPulse
tryPulse = function(fromTimer: boolean?)
	if fromTimer then
		pulseTimer = false
	end
	local amount = AuraLayout.pulseDue(pulse, os.clock(), blocked())
	if amount then
		local tier = select(1, AuraRules.tierFor(view.aura or 0))
		showSlot("+" .. amount, AuraTags.tierColor(tier), P.HoldSeconds + P.FadeIn + P.FadeOut)
	elseif pulse.pending >= P.MinWhole and not pulseTimer then
		pulseTimer = true
		task.delay(math.max(1, pulse.last + P.MinSeconds - os.clock()), function()
			tryPulse(true)
		end)
	end
end

-- Toasts ---------------------------------------------------------------------------------------------------------------------

-- A short ribbon at the top centre: a drawn icon and a few words. Max 340 wide on a phone. A new one replaces the last.
local function toast(text: string, icon: string, color: Color3, sfx: string?, shards: boolean, tilt: number?)
	local parent = deps and deps.toastGui
	if not parent then
		return
	end
	local old = parent:FindFirstChild("AuraToast")
	if old then
		old:Destroy()
	end
	if deps.dismissToast then
		deps.dismissToast() -- the generic toast shares this spot
	end
	toastUntil = os.clock() + K.Seconds
	local frame = make("Frame", {
		Name = "AuraToast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, deps.toastTop()),
		Size = UDim2.fromOffset(0, K.Height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.05,
		Rotation = tilt or 0,
		Parent = parent,
	}, {
		UI.corner(16),
		UI.stroke(color, 2),
		make("UISizeConstraint", { MaxSize = Vector2.new(K.MaxWidth, K.Height) }),
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, K.IconGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	make("UIPadding", { PaddingLeft = UDim.new(0, K.PadX), PaddingRight = UDim.new(0, K.PadX), Parent = frame })
	local holder = make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(K.Icon, K.Icon), BackgroundTransparency = 1, Parent = frame })
	if icon == "flame" then
		UI.icon("flame", K.Icon).Parent = holder
	else
		DrawnIcons.draw(holder, icon, K.Icon, color)
	end
	make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, K.Height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = K.Text,
		TextColor3 = UI.Colors.Text,
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	if sfx then
		Sfx.play(sfx, if sfx == "PaddleHit" then 0.4 else nil)
	end
	if not UI.reducedMotion() then
		-- a pop (0.28 s, Back out) and, for a win or a new title, a burst of shards
		local scale = make("UIScale", { Scale = 0.6, Parent = frame })
		TweenService:Create(scale, TweenInfo.new(K.PopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if shards then
			for i = 1, K.Shards do
				local angle = (i / K.Shards) * math.pi * 2
				-- parented to the icon's holder (no layout there), so the burst never joins the toast's row
				local shard = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					ZIndex = 2,
					Parent = holder,
				}, { UI.corner(3) })
				shard:SetAttribute("IntendedOverlap", "win shards over toast")
				TweenService:Create(shard, TweenInfo.new(K.ShardSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(0.5, math.cos(angle) * K.ShardReach, 0.5, math.sin(angle) * K.ShardReach),
					BackgroundTransparency = 1,
				}):Play()
				task.delay(K.ShardSeconds, function()
					shard:Destroy()
				end)
			end
		end
	end
	task.delay(K.Seconds, function()
		if frame.Parent then
			frame:Destroy()
		end
	end)
end

-- A new title rung: a tilted ribbon in the rung's tier colour and the chip's title for 3 s.
local function titleToast(rung: number)
	local name = AuraTitles.Rungs[rung] and AuraTitles.Rungs[rung].name or ""
	local color = AuraTags.tierColor(AuraLayout.titleTier(rung))
	toast("You are " .. name .. "!", "crown", color, "LevelUp", true, K.Tilt)
	showSlot(name, color, K.Seconds)
end

-- Messages from the server -----------------------------------------------------------------------------------------------------

local function takeInState(msg: any)
	if type(msg.shown) == "number" then
		view.aura = msg.shown
	end
	if type(msg.best) == "number" then
		view.best = msg.best
	end
	if type(msg.rest) == "boolean" then
		view.rest = msg.rest
	end
end

-- The rung check: a new rung (higher than the one the chip already knew) once the first profile has set the baseline.
local function checkRung(): number?
	local now = rungOf(view.best)
	local before = view.rung
	view.rung = now
	if view.rungKnown and now and (before == nil or now > before) then
		return now
	end
	return nil
end

-- A finished battle (or a regular's): the toasts and the chip's count-up. The caller waits for the cutscene to end.
function AuraChip.onBattle(msg: any)
	local before = view.aura or 0
	takeInState(msg)
	showNumber(view.aura or before, true)
	local outcome = msg.outcome
	local gained = msg.gained or 0
	if outcome == "win" then
		if (msg.took or 0) > 0 then
			toast(("You took %d aura"):format(msg.took), "flame", UI.Colors.Green, "Collect", true)
		elseif gained > 0 then
			toast(("You won %d aura"):format(gained), "flame", UI.Colors.Green, "Collect", true)
		else
			toast("You won!", "flame", UI.Colors.Green, "Collect", true) -- at the daily maximum nothing is added
		end
	elseif outcome == "draw" then
		toast("It's a draw", "shield", UI.Colors.Muted, "Point", false)
	elseif type(msg.kept) == "number" and msg.kept > 0 then
		toast(("You kept %d aura"):format(msg.kept), "shield", UI.Colors.Cyan, "PaddleHit", false)
	elseif gained > 0 then
		toast("Good battle!", "flame", UI.Colors.Muted, "PaddleHit", false)
	end
	local rung = checkRung()
	local delay = 0
	if rung or msg.maxed then
		delay = K.Seconds + 0.2
	end
	if rung then
		task.delay(0.2 + (if outcome ~= nil then K.Seconds else 0), function()
			titleToast(rung)
		end)
	end
	if msg.maxed then
		task.delay(delay + (if rung then K.Seconds + 0.2 else 0), function()
			toast("Daily aura max reached", "gauge", UI.Colors.Muted, "PaddleHit", false)
		end)
	end
	refresh()
end

-- A passive tick: silent. The number changes quietly, the pulse collects the whole aura, the chip rests at the daily maximum.
-- Runs `fn` once a battle cutscene is over (at most about 20 s), plus `extra` seconds. Anything that would show a result early
-- (a profile push after the battle, a tick, a title) waits for the same moment the battle's own toasts do.
local function afterCutscene(fn: () -> (), extra: number?)
	task.spawn(function()
		local waited = 0
		while MogCutscene.isActive() and waited < 20 do
			task.wait(0.25)
			waited += 0.25
		end
		if extra then
			task.wait(extra)
		end
		fn()
	end)
end

function AuraChip.onTick(msg: any)
	if MogCutscene.isActive() then
		afterCutscene(function()
			AuraChip.onTick(msg)
		end, 0.4)
		return
	end
	takeInState(msg)
	showNumber(view.aura or 0, false)
	AuraLayout.pulseAdd(pulse, msg.gained or 0)
	local rung = checkRung()
	if rung then
		titleToast(rung)
	end
	if msg.maxed then
		toast("Daily aura max reached", "gauge", UI.Colors.Muted, nil, false)
	end
	refresh()
	tryPulse()
end

-- The owner's profile push: the number, the settings badges and the title baseline.
local onProfile
onProfile = function()
	if MogCutscene.isActive() then
		-- the push after a battle already holds the new number: the chip shows it (and counts up to it) when the cutscene ends
		if not profileQueued then
			profileQueued = true
			afterCutscene(function()
				profileQueued = false
				onProfile()
			end, 0.4)
		end
		return
	end
	local p = State.profile
	if type(p.aura) == "number" then
		view.aura = p.aura
		view.best = p.auraBest or view.best
		view.rest = p.auraRest == true
		local hidden, shield = p.auraHidden == true, p.duelsOff == true
		-- the switch toasts follow the server's answer (a tap the server dropped never says "hidden")
		if view.rungKnown then
			if shield and not view.shield then
				toast("Your aura is safe", "shield", UI.Colors.Cyan, nil, false)
			end
			if hidden and not view.hidden then
				toast("Your aura is hidden", "eyeOff", UI.Colors.Muted, nil, false)
			end
		end
		view.hidden = hidden
		view.shield = shield
		-- a rung reached some other way (a tournament placing arrives only as a push) still gets its toast
		local rung = checkRung()
		view.rungKnown = true
		if rung then
			titleToast(rung)
		end
		-- a push can follow a battle's message by a moment: never let it pull the displayed number backwards mid count-up
		if countTarget ~= view.aura then
			showNumber(view.aura, false)
		end
	end
	refresh()
end

function AuraChip.setVisible(visible: boolean)
	hudVisible = visible
	refresh()
end

-- Build ---------------------------------------------------------------------------------------------------------------------------

-- `parent` is the HUD ScreenGui. `d` = { toastGui, toastTop = () -> number, dismissToast = (() -> ())? }.
function AuraChip.start(parent: ScreenGui, d: any)
	deps = d
	local button = make("TextButton", {
		Name = "AuraChip",
		Position = UDim2.fromOffset(C.Pos.X, C.Pos.Y),
		Size = UDim2.fromOffset(C.MinWidth, C.Height),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		Parent = parent,
	})
	chip = button
	face = make(
		"CanvasGroup",
		{ Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.Panel, BackgroundTransparency = 0.1, Parent = button },
		{ UI.corner(999) }
	)
	local ring = UI.stroke(UI.Colors.Muted, 2)
	ring.Parent = face
	stroke = ring
	make("UIPadding", {
		PaddingTop = UDim.new(0, C.PadY),
		PaddingBottom = UDim.new(0, C.PadY),
		PaddingLeft = UDim.new(0, C.PadX),
		PaddingRight = UDim.new(0, C.PadX),
		Parent = face,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, C.RowGap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = face,
	})
	caption = make("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, C.CaptionHeight),
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = C.CaptionText,
		TextColor3 = UI.Colors.Muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		Parent = face,
	})
	local row = make("Frame", { Name = "Row", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, C.RowHeight), BackgroundTransparency = 1, Parent = face })
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, C.Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	flameHolder = make("Frame", { Name = "Flame", LayoutOrder = 1, Size = UDim2.fromOffset(C.Flame, C.Flame), BackgroundTransparency = 1, Parent = row })
	number = make("TextLabel", {
		Name = "Number",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, C.RowHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = C.NumberText,
		TextColor3 = UI.Colors.Text,
		Parent = row,
	})
	badgeRow = make("Frame", {
		Name = "Badges",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(0, C.Badge),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = row,
	})
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, C.BadgeGap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = badgeRow,
	})
	local track = make("Frame", {
		Name = "Bar",
		LayoutOrder = 3,
		Size = UDim2.new(1, -C.BarInset * 2 + C.PadX * 2, 0, C.BarHeight),
		BackgroundColor3 = UI.Colors.PanelLight,
		BorderSizePixel = 0,
		Parent = face,
	}, { UI.corner(2) })
	barFill = make(
		"Frame",
		{ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Colors.Muted, BorderSizePixel = 0, Parent = track },
		{ UI.corner(2) }
	)

	-- the drop slot under the chip: the title popover and the +N pulse, one at a time
	slot = make("CanvasGroup", {
		Name = "AuraSlot",
		Position = UDim2.fromOffset(C.Pos.X, C.Pos.Y + C.Height + P.SlotGap),
		Size = UDim2.fromOffset(0, P.SlotHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.1,
		GroupTransparency = 1,
		Visible = false,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2) })
	make("UIPadding", { PaddingLeft = UDim.new(0, P.PadX), PaddingRight = UDim.new(0, P.PadX), Parent = slot })
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, P.Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = slot,
	})
	slotFlame = make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(P.FlameSize, P.FlameSize), BackgroundTransparency = 1, Parent = slot })
	slotLabel = make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, P.SlotHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = P.Text,
		TextColor3 = UI.Colors.Text,
		Parent = slot,
	})

	-- tap: the title (or what is next) for 3 s
	button.Activated:Connect(function()
		Sfx.play("BrickPop")
		local reached = AuraTitles.forBest(view.best)
		local nextRung = AuraTitles.nextRung(view.best)
		local text = if reached then reached.name elseif nextRung then ("%s to %s"):format(AuraRules.format(nextRung.at), nextRung.name) else "Aura"
		local color = if reached then AuraTags.tierColor(AuraLayout.titleTier(reached.index)) else UI.Colors.Muted
		showSlot(text, color, K.Seconds)
		if not UI.reducedMotion() then
			local scale = make("UIScale", { Scale = 0.94, Parent = button })
			TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
			task.delay(0.15, function()
				scale:Destroy()
			end)
		end
	end)

	State.changed:Connect(onProfile)
	Modal.changed:Connect(function()
		refresh()
	end)
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		-- the public attribute follows the server's own ticks; the chip prefers the owner's messages and push, so nothing here
		-- except a late arrival with no push yet
		if view.aura == nil then
			local v = player:GetAttribute("Aura")
			if type(v) == "number" then
				view.aura = v
				shownValue = v
				refresh()
			end
		end
	end)
	onProfile()
	refresh()
end

-- The message dispatch Mog calls for the MogState kinds "aura" and "auraTick".
function AuraChip.onMessage(msg: any)
	if msg.kind == "auraTick" then
		AuraChip.onTick(msg)
	elseif msg.kind == "aura" then
		-- a battle's toast waits for its cutscene to end
		task.spawn(function()
			local waited = 0
			while MogCutscene.isActive() and waited < 20 do
				task.wait(0.25)
				waited += 0.25
			end
			AuraChip.onBattle(msg)
		end)
	end
end

-- Numbers for the budget and layout checks.
function AuraChip.stats(): { instances: number, shownValue: number, rest: boolean, hidden: boolean }
	local count = 0
	for _, root in { chip, slot } do
		if root then
			count += 1 + #root:GetDescendants()
		end
	end
	return { instances = count, shownValue = shownValue, rest = view.rest, hidden = view.hidden }
end

return AuraChip
