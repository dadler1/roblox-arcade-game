--!nonstrict
-- The settings panel (R-0083; docs/ui/settings-panel.md, docs/cards/settings-panel.md): Effects and Ambience volumes (Music too once
-- something plays through the Music group, Config.Settings.ShowMusic), Calm motion, the camera style, Hide aura and Vibration. It
-- opens from the Settings button in the How to Play title row (Menus.openSettings), inside the Menus window family, so Modal closes
-- every other panel and the HUD steps aside. Every change applies at once through client/PlayerSettings (no confirm button); the X,
-- the X key and gamepad B close it (never Space or Esc). All sizes come from shared/SettingsLayout.
--
-- Hide aura is the same switch as the Mog menu's row: it fires MogSetting and shows State.profile.auraHidden, so both always agree.
-- Calm motion is shown on and locked ("Set by Roblox") while Roblox Reduced Motion is on, because the switch cannot turn it off.

local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Net = require(game.ReplicatedStorage.Shared.Net)
local SettingsLayout = require(game.ReplicatedStorage.Shared.SettingsLayout)
local PlayerSettings = require(script.Parent.PlayerSettings)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local SettingsPanel = {}

local S = Config.SettingsUI
local BIND = "SettingsPanelClose"
local lastSample = -math.huge
local remembered: { [string]: number } = {} -- the level a muted row goes back to

local function sample(id: string)
	if id ~= "sfx" then
		return -- Ambience: the beds themselves are the sample; Music: nothing plays through it yet
	end
	local now = os.clock()
	if now - lastSample < Config.Settings.SampleGap then
		return
	end
	lastSample = now
	Sfx.play(Config.Settings.PreviewSfx)
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	props.Parent = parent
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextTruncate = Enum.TextTruncate.AtEnd
	return UI.label(props)
end

local function card(parent: Instance, rect: any, name: string): Frame
	return UI.make("Frame", {
		Name = name,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = parent,
	}, {
		UI.corner(12),
		UI.stroke(UI.Colors.Border, 2),
		UI.make("UIPadding", {
			PaddingLeft = UDim.new(0, S.PadX),
			PaddingRight = UDim.new(0, S.PadX),
			PaddingTop = UDim.new(0, S.PadY),
			PaddingBottom = UDim.new(0, S.PadY),
		}),
	})
end

-- An icon over a word, centred together in `parent` (the Mute plate, the Camera plate, a camera picture).
local function stack(parent: GuiObject, iconName: string, iconPx: number, word: string, color: Color3): (GuiObject, TextLabel)
	local icon = UI.icon(iconName, iconPx)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0.5, -math.floor((iconPx + 2 + S.CaptionSize) / 2))
	icon.Parent = parent
	UI.tintIcon(icon, color)
	local label = UI.label({
		Name = "Word",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, math.floor((iconPx + 2 + S.CaptionSize) / 2) - S.CaptionSize),
		Size = UDim2.new(1, 0, 0, S.CaptionSize),
		Text = word,
		TextColor3 = color,
		MaxTextSize = S.CaptionSize,
		Parent = parent,
	})
	return icon, label
end

local function face(parent: Instance, name: string, props: { [string]: any }): TextButton
	props.Name = name
	props.Text = ""
	props.AutoButtonColor = false
	props.Parent = parent
	local b = UI.make("TextButton", props, { UI.corner(12), UI.stroke(UI.Colors.Outline, 3) })
	UI.candy(b) -- the press pop and its sound
	return b
end

-- A volume card: Mute plate, the label over 10 pips, minus and plus.
local function volumeCard(c: Frame, row: any, L: any): () -> ()
	local innerH = L.card.innerH
	local plate = face(c, "Mute", {
		Position = UDim2.fromOffset(0, math.floor((innerH - S.Plate) / 2)),
		Size = UDim2.fromOffset(S.Plate, S.Plate),
		BackgroundColor3 = UI.Colors.Secondary,
	})
	local plateIcon, plateWord = stack(plate, row.icon, 24, "Mute", UI.Colors.Text)
	local x = S.Plate + S.Gap
	local top = math.floor((innerH - L.volume.stackH) / 2)
	text(c, {
		Name = "Label",
		Position = UDim2.fromOffset(x, top),
		Size = UDim2.fromOffset(L.volume.flexW, S.LabelSize),
		Text = row.label,
		MaxTextSize = S.LabelSize,
	})
	local pips = {}
	for i = 1, S.Pips.count do
		pips[i] = UI.make("Frame", {
			Name = "Pip" .. i,
			Position = UDim2.fromOffset(x + (i - 1) * (S.Pips.w + S.Pips.gap), top + S.LabelSize + 4),
			Size = UDim2.fromOffset(S.Pips.w, S.Pips.h),
			BackgroundColor3 = UI.Colors.Ink,
			Parent = c,
		}, { UI.corner(3) })
	end
	local minus = UI.chunkyButton(c, {
		role = "secondary",
		icon = "minus",
		size = UDim2.fromOffset(S.Step, S.Step),
		position = UDim2.fromOffset(L.card.innerW - 2 * S.Step - S.Gap, math.floor((innerH - S.Step) / 2)),
	})
	minus.Name = "Quieter"
	local plus = UI.chunkyButton(c, {
		role = "secondary",
		icon = "add",
		size = UDim2.fromOffset(S.Step, S.Step),
		position = UDim2.fromOffset(L.card.innerW - S.Step, math.floor((innerH - S.Step) / 2)),
	})
	plus.Name = "Louder"
	local lit = -1
	local function refresh()
		local v = PlayerSettings.get()[row.id]
		local n = SettingsLayout.pips(v)
		local muted = n == 0
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= n then UI.Colors.Purple else UI.Colors.Ink
		end
		if n > lit and lit >= 0 and n > 0 and not UI.reducedMotion() then
			-- the top lit pip pops (0.16 s); none under calm motion
			local scale = pips[n]:FindFirstChildOfClass("UIScale") or UI.make("UIScale", { Parent = pips[n] })
			scale.Scale = 1.25
			TweenService:Create(scale, TweenInfo.new(S.PipPopSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		lit = n
		plate.BackgroundColor3 = if muted then UI.Colors.Muted else UI.Colors.Secondary
		plateWord.Text = if muted then "Muted" else "Mute"
		UI.tintIcon(plateIcon, if muted then UI.Colors.Ink else UI.Colors.Text)
		plateWord.TextColor3 = if muted then UI.Colors.Ink else UI.Colors.Text
		UI.setButtonState(minus, if muted then "disabled" else "default")
		UI.setButtonState(plus, if n >= S.Pips.count then "disabled" else "default")
	end
	local function step(delta: number)
		local v = PlayerSettings.get()[row.id]
		PlayerSettings.set({ [row.id] = math.clamp(v + delta * Config.Settings.VolumeStep, 0, 1) })
		sample(row.id)
	end
	minus.Activated:Connect(function()
		if minus.Active then
			step(-1)
		end
	end)
	plus.Activated:Connect(function()
		if plus.Active then
			step(1)
		end
	end)
	plate.Activated:Connect(function()
		local v = PlayerSettings.get()[row.id]
		if v > 0 then
			remembered[row.id] = v
			PlayerSettings.set({ [row.id] = 0 })
		else
			PlayerSettings.set({ [row.id] = remembered[row.id] or Config.Settings.DefaultVolume })
			sample(row.id)
		end
	end)
	refresh()
	return refresh
end

-- A switch: a 64 x 44 track with a knob that carries a tick, a cross or a lock.
local function switch(parent: Instance, position: UDim2): (TextButton, (boolean, boolean) -> ())
	local sw = S.Switch
	local track = UI.make("TextButton", {
		Name = "Switch",
		Text = "",
		AutoButtonColor = false,
		Position = position,
		Size = UDim2.fromOffset(sw.w, sw.h),
		BackgroundColor3 = UI.Colors.Ink,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 3) })
	UI.candy(track)
	local inset = math.floor((sw.h - sw.knob) / 2)
	local knob = UI.make("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(sw.knob, sw.knob),
		Position = UDim2.fromOffset(inset, inset),
		BackgroundColor3 = UI.Colors.Text,
		Active = false,
		Parent = track,
	}, { UI.corner(999) })
	knob:SetAttribute("IntendedOverlap", "switch knob")
	local mark: GuiObject? = nil
	local shown: string? = nil
	local first = true
	local function set(on: boolean, locked: boolean)
		track.BackgroundColor3 = if on then UI.Colors.Good else UI.Colors.Ink
		local kind = if locked then "padlock" elseif on then "check" else "cross"
		if kind ~= shown then
			if mark then
				mark:Destroy()
			end
			local m = UI.icon(kind, 18)
			m.AnchorPoint = Vector2.new(0.5, 0.5)
			m.Position = UDim2.fromScale(0.5, 0.5)
			UI.tintIcon(m, if on then UI.Colors.OnGood else UI.Colors.Muted)
			m.Parent = knob
			mark, shown = m, kind
		end
		local target = UDim2.fromOffset(if on then sw.w - sw.knob - inset else inset, inset)
		if first or UI.reducedMotion() then
			knob.Position = target
		else
			TweenService:Create(knob, TweenInfo.new(S.KnobSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = target }):Play()
		end
		first = false
	end
	return track, set
end

-- A switch card: picture, label (and the locked line), switch.
local function switchCard(c: Frame, row: any, L: any): (TextButton, (boolean, boolean) -> ())
	local innerH = L.card.innerH
	local icon = UI.icon(row.icon, S.SwitchIcon)
	icon.Position = UDim2.fromOffset(0, math.floor((innerH - S.SwitchIcon) / 2))
	icon.Parent = c
	UI.tintIcon(icon, UI.Colors.Text)
	local x = S.SwitchIcon + S.Gap
	local label = text(c, {
		Name = "Label",
		Position = UDim2.fromOffset(x, math.floor((innerH - S.LabelSize) / 2)),
		Size = UDim2.fromOffset(L.switch.labelW, S.LabelSize),
		Text = row.label,
		MaxTextSize = S.LabelSize,
	})
	local reason = text(c, {
		Name = "Reason",
		Position = UDim2.fromOffset(x, math.floor((innerH - L.switch.lockedStack) / 2) + S.LabelSize + 4),
		Size = UDim2.fromOffset(L.switch.labelW, S.CaptionSize),
		Text = "Set by Roblox",
		Font = UI.BodyFont,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = S.CaptionSize,
		Visible = false,
	})
	local track, setSwitch = switch(c, UDim2.fromOffset(L.card.innerW - S.Switch.w, math.floor((innerH - S.Switch.h) / 2)))
	local function set(on: boolean, locked: boolean)
		setSwitch(on, locked)
		reason.Visible = locked
		label.Position = UDim2.fromOffset(x, if locked then math.floor((innerH - L.switch.lockedStack) / 2) else math.floor((innerH - S.LabelSize) / 2))
	end
	return track, set
end

-- The camera card: a Camera plate and four pictures with a word; the chosen one is coral.
local function cameraCard(c: Frame, L: any): () -> ()
	local innerH = L.card.innerH
	local plate = UI.make("Frame", {
		Name = "CameraPlate",
		Position = UDim2.fromOffset(0, math.floor((innerH - L.camera.segmentH) / 2)),
		Size = UDim2.fromOffset(S.CameraPlate, L.camera.segmentH),
		BackgroundTransparency = 1,
		Parent = c,
	})
	stack(plate, "camera", S.Picture, "Camera", UI.Colors.Text)
	local segments = {}
	for i, choice in SettingsLayout.Camera do
		local b = face(c, "Camera" .. choice.mode, {
			Position = UDim2.fromOffset(S.CameraPlate + S.Gap + (i - 1) * (L.camera.segmentW + S.SegmentGap), math.floor((innerH - L.camera.segmentH) / 2)),
			Size = UDim2.fromOffset(L.camera.segmentW, L.camera.segmentH),
			BackgroundColor3 = UI.Colors.Secondary,
		})
		local icon, word = stack(b, choice.icon, S.Picture, choice.label, UI.Colors.Text)
		segments[choice.mode] = { button = b, icon = icon, word = word }
		b.Activated:Connect(function()
			PlayerSettings.set({ cameraMode = choice.mode })
		end)
	end
	local function refresh()
		local mode = PlayerSettings.get().cameraMode
		for m, seg in segments do
			local on = m == mode
			seg.button.BackgroundColor3 = if on then UI.Colors.Primary else UI.Colors.Secondary
			UI.tintIcon(seg.icon, if on then UI.Colors.OnPrimary else UI.Colors.Text)
			seg.word.TextColor3 = if on then UI.Colors.OnPrimary else UI.Colors.Text
		end
	end
	refresh()
	return refresh
end

-- Builds the panel into `body` (the Body frame of a UI.window made with SettingsPanel.layout(...).cap). `close` closes the window.
function SettingsPanel.build(body: Frame, L: any, rows: { any }, close: () -> ())
	local refreshers: { () -> () } = {}
	for i, row in rows do
		local c = card(body, L.cards[i], "Row_" .. row.id)
		if row.kind == "volume" then
			table.insert(refreshers, volumeCard(c, row, L))
		elseif row.kind == "camera" then
			table.insert(refreshers, cameraCard(c, L))
		elseif row.id == "calmMotion" then
			local track, set = switchCard(c, row, L)
			local function locked(): boolean
				return UI.deviceReducedMotion()
			end
			table.insert(refreshers, function()
				local lock = locked()
				set(lock or PlayerSettings.get().calmMotion, lock)
			end)
			track.Activated:Connect(function()
				if locked() then
					Sfx.play("Denied")
					return
				end
				PlayerSettings.set({ calmMotion = not PlayerSettings.get().calmMotion })
			end)
		elseif row.id == "haptics" then
			local track, set = switchCard(c, row, L)
			table.insert(refreshers, function()
				set(PlayerSettings.get().haptics, false)
			end)
			track.Activated:Connect(function()
				PlayerSettings.set({ haptics = not PlayerSettings.get().haptics })
			end)
		elseif row.id == "hideAura" then
			-- the Mog row's switch: the server answers MogSetting with a profile push, which both rows show
			local track, set = switchCard(c, row, L)
			table.insert(refreshers, function()
				set(State.profile.auraHidden == true, false)
			end)
			track.Activated:Connect(function()
				Net.event("MogSetting"):FireServer({ hideAura = State.profile.auraHidden ~= true })
			end)
		end
	end
	local function refreshAll()
		for _, fn in refreshers do
			fn()
		end
	end
	refreshAll()
	local stopSettings = PlayerSettings.onChanged(refreshAll)
	local stateConn = State.changed:Connect(refreshAll)
	-- The X key and gamepad B close the panel, like the on-screen X (never Space or Esc).
	ContextActionService:BindAction(BIND, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			close()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.X, Enum.KeyCode.ButtonB)
	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		stopSettings()
		stateConn:Disconnect()
		ContextActionService:UnbindAction(BIND)
	end
	body.Destroying:Connect(cleanup)
	body.AncestryChanged:Connect(function()
		if not body:IsDescendantOf(game) then
			cleanup()
		end
	end)
end

return SettingsPanel
