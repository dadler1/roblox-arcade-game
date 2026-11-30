--!nonstrict
-- The aura pill, pulse and toasts on the HUD (card aura-battles, P3; docs/ui/aura-battles.md; R-0067, docs/ui/pet-aura.md). The aura
-- shows on the plate over every head (Daniel, 2026-11-03); the HUD adds what a plate cannot say:
--  * R-0067: a resting pill under the earned-today bar with the owner's own total (the ticket readout's stub size, cyan outline,
--    flame and number centred). It shows while the HUD shows, also with Hide aura on, and rests (muted) at the daily maximum.
--  * Passive ticks are silent. A "+N" pill under the ticket readout shows the whole aura added since the last one, at most once a
--    minute (AuraLayout.pulseDue) and never while another thing holds that slot. A new title rung shows its name there too.
--  * Battle toasts: "You took N aura", "You kept N aura", "It's a draw"; one "Daily aura max reached"; a title toast on a new rung;
--    the "safe" and "hidden" switch toasts.
-- Everything shown comes from the server (the Profile push and the MogState aura messages); no amount is ever computed here.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local AuraLayout = require(Shared.AuraLayout)
local AuraRules = require(Shared.AuraRules)
local AuraTitles = require(Shared.AuraTitles)
local Config = require(Shared.Config)
local DoorLayout = require(Shared.DoorLayout)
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
local hudGui: ScreenGui? = nil -- the HUD, for the screen class (the slot sits under the readout, which is bigger on a tablet)

-- The slot's resting top-left: ChipGap under the ticket readout, whose size depends on the screen class (DoorLayout.readout).
local function restPos(): Vector2
	if hudGui then
		return DoorLayout.readout(hudGui.AbsoluteSize).chipPos
	end
	return C.Pos
end

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	return UI.make(className, props, children)
end

-- What this module knows about the owner (all from the server).
local view = { aura = nil :: number?, best = 0, rest = false, hidden = false, shield = false, rung = nil :: number?, rungKnown = false }

local deps: any = nil
local slot: CanvasGroup? = nil
local pill: Frame? = nil
local pillStroke: UIStroke? = nil
local pillFlame: Frame? = nil
local pillLabel: TextLabel? = nil
local slotLabel: TextLabel? = nil
local slotFlame: Frame? = nil

local hudVisible = true
local slotToken = 0
local slotBusy = false
local toastUntil = 0
local pulse = AuraLayout.pulseNew()
local pulseTimer = false
local profileQueued = false

-- Layout --------------------------------------------------------------------------------------------------------------------

local function rungOf(best: number): number?
	local r = AuraTitles.forBest(best)
	return if r then r.index else nil
end

-- The resting pill's rect and content sizes for the HUD's size (AuraLayout.restPill).
local function pillLayout()
	return AuraLayout.restPill(if hudGui then hudGui.AbsoluteSize else Vector2.new(750, 323))
end

-- The pill follows the view: hidden until the server's first number (never a "0" while loading), with the HUD, and muted at rest.
local function refreshPill()
	if not pill or not pillLabel or not pillStroke or not pillFlame then
		return
	end
	local L = pillLayout()
	pill.Position = UDim2.fromOffset(L.pos.X, L.pos.Y)
	pill.Size = UDim2.fromOffset(L.size.X, L.size.Y)
	pill.Visible = hudVisible and view.aura ~= nil
	pillLabel.TextSize = L.text
	pillLabel.Size = UDim2.fromOffset(0, L.text + 4)
	pillLabel.Text = AuraRules.format(view.aura or 0)
	pillLabel.TextColor3 = if view.rest then UI.Colors.Muted else UI.Colors.Text
	pillStroke.Color = if view.rest then UI.Colors.Border else UI.Colors.Cyan
	local flame = pillFlame:FindFirstChild("Icon")
	if not flame or pillFlame.Size.X.Offset ~= L.flame then
		pillFlame:ClearAllChildren()
		pillFlame.Size = UDim2.fromOffset(L.flame, L.flame)
		flame = UI.icon("flame", L.flame)
		flame.Name = "Icon"
		flame.Parent = pillFlame
		pillFlame:SetAttribute("Rest", nil)
	end
	-- the flame is tinted only once it rests (a lit flame keeps its own colours); a new day rebuilds it lit
	if view.rest and pillFlame:GetAttribute("Rest") ~= true then
		UI.tintIcon(flame, UI.Colors.Muted)
		pillFlame:SetAttribute("Rest", true)
	elseif not view.rest and pillFlame:GetAttribute("Rest") == true then
		pillFlame:ClearAllChildren()
		local lit = UI.icon("flame", L.flame)
		lit.Name = "Icon"
		lit.Parent = pillFlame
		pillFlame:SetAttribute("Rest", nil)
	end
end

-- The slot hides with the HUD (a game, a results card, a phone menu); the pill follows the view.
local function refresh()
	if slot and not hudVisible then
		slot.Visible = false
	end
	refreshPill()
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
	-- the pulse drops into the resting pill: its 28 px slot is centred on the pill's height
	local rest = restPos()
	local y = rest.Y + math.floor((pillLayout().size.Y - P.SlotHeight) / 2)
	local reduce = UI.reducedMotion()
	-- it starts Rise px lower and drifts up to the resting gap, so it never closes in on the ticket readout
	slot.Position = UDim2.fromOffset(rest.X, if reduce then y else y + P.Rise)
	slot.Visible = hudVisible
	if reduce then
		slot.GroupTransparency = 0
	else
		slot.GroupTransparency = 1
		TweenService:Create(slot, TweenInfo.new(P.FadeIn), { GroupTransparency = 0 }):Play()
		-- it rises a little while it holds, then fades out
		TweenService:Create(slot, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(rest.X, y) }):Play()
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
	local spot = if deps.toastRect then deps.toastRect(K.MaxWidth, K.Height) else nil -- clear of the bottom-left column
	local frame = make("Frame", {
		Name = "AuraToast",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = if spot then UDim2.new(0, spot.cx, 0, spot.top) else UDim2.new(0.5, 0, 0, deps.toastTop()),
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

-- A new title rung: a tilted ribbon in the rung's tier colour and its name in the slot for 3 s.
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

-- The rung check: a new rung (higher than the one already known) once the first profile has set the baseline.
local function checkRung(): number?
	local now = rungOf(view.best)
	local before = view.rung
	view.rung = now
	if view.rungKnown and now and (before == nil or now > before) then
		return now
	end
	return nil
end

-- A finished battle (or a regular's): the toasts. The caller waits for the cutscene to end.
function AuraChip.onBattle(msg: any)
	takeInState(msg)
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

-- A passive tick: silent. The pulse collects the whole aura.
function AuraChip.onTick(msg: any)
	if MogCutscene.isActive() then
		afterCutscene(function()
			AuraChip.onTick(msg)
		end, 0.4)
		return
	end
	takeInState(msg)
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

-- The owner's profile push: the settings switches and the title baseline.
local onProfile
onProfile = function()
	if MogCutscene.isActive() then
		-- the push after a battle already holds the new number: it is taken in when the cutscene ends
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
	hudGui = parent

	-- the resting pill (R-0067): a dark glass capsule like the ticket readout, with a cyan outline (gold is tickets only), the flame and
	-- the number as one centred group. Not a button: the HUD's top left is read-only.
	local L = pillLayout()
	pill = make("Frame", {
		Name = "AuraPill",
		Position = UDim2.fromOffset(L.pos.X, L.pos.Y),
		Size = UDim2.fromOffset(L.size.X, L.size.Y),
		BackgroundColor3 = UI.Colors.White,
		Active = false,
		Visible = false,
		Parent = parent,
	}, {
		UI.corner(999),
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Colors.PanelLight, UI.Colors.Ink) }),
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, L.gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local stroke = UI.stroke(UI.Colors.Cyan, 2)
	stroke.Parent = pill
	pillStroke = stroke
	pillFlame =
		make("Frame", { Name = "Flame", LayoutOrder = 1, Size = UDim2.fromOffset(L.flame, L.flame), BackgroundTransparency = 1, Active = false, Parent = pill })
	pillLabel = make("TextLabel", {
		Name = "Value",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, L.text + 4),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = L.text,
		TextColor3 = UI.Colors.Text,
		Text = "",
		Parent = pill,
	})
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshPill)

	-- the drop slot under the ticket readout: the title popover and the +N pulse, one at a time
	slot = make("CanvasGroup", {
		Name = "AuraSlot",
		Position = UDim2.fromOffset(restPos().X, restPos().Y),
		Size = UDim2.fromOffset(0, P.SlotHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.1,
		GroupTransparency = 1,
		Visible = false,
		ZIndex = 2,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2), make("UISizeConstraint", { MaxSize = Vector2.new(C.MaxWidth, P.SlotHeight) }) })
	if slot then
		slot:SetAttribute("IntendedOverlap", "aura pulse over resting pill")
	end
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

	State.changed:Connect(onProfile)
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		-- the public attribute follows the server's own ticks; the owner's messages and push win, so nothing here
		-- except a late arrival with no push yet
		if view.aura == nil then
			local v = player:GetAttribute("Aura")
			if type(v) == "number" then
				view.aura = v
				refreshPill()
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
	local count = (if slot then 1 + #slot:GetDescendants() else 0) + (if pill then 1 + #pill:GetDescendants() else 0)
	return { instances = count, shownValue = view.aura or 0, rest = view.rest, hidden = view.hidden }
end

return AuraChip
