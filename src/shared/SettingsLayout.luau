--!nonstrict
-- The settings panel's layout (R-0083, docs/ui/settings-panel.md): which rows show, the window size, the card grid and the parts of a
-- volume, switch and camera card, for one screen. Pure, so Lune holds the numbers (tests/specs/settingslayout.spec.luau). The window is
-- the UI.window family (WindowLayout margins, the 52 px title row, the 12 px content inset); client/SettingsPanel builds from this.

local Config = require(script.Parent.Config)
local ListSnap = require(script.Parent.ListSnap)
local WindowLayout = require(script.Parent.WindowLayout)

local SettingsLayout = {}

-- Every row in order: id, kind and label.
SettingsLayout.Rows = {
	{ id = "music", kind = "volume", label = "Music", icon = "note" },
	{ id = "sfx", kind = "volume", label = "Effects", icon = "speaker" },
	{ id = "ambience", kind = "volume", label = "Ambience", icon = "wave" },
	{ id = "calmMotion", kind = "switch", label = "Calm motion", icon = "gauge" },
	{ id = "cameraMode", kind = "camera", label = "Camera", icon = "camera" },
	{ id = "hideAura", kind = "switch", label = "Hide aura", icon = "eyeOff" },
	{ id = "haptics", kind = "switch", label = "Vibration", icon = "phone" },
}

-- The camera choices in order: the saved mode, its word and its picture.
SettingsLayout.Camera = {
	{ mode = "Auto", label = "Auto", icon = "cameraAuto" },
	{ mode = "Full", label = "Full", icon = "cameraFull" },
	{ mode = "Calm", label = "Calm", icon = "camera" },
	{ mode = "Off", label = "Off", icon = "cameraOff" },
}

-- The rows shown: Music only with `showMusic`; at most Config.SettingsUI.MaxRows (Vibration, the last, goes first).
function SettingsLayout.rows(showMusic: boolean): { any }
	local out = {}
	for _, row in SettingsLayout.Rows do
		if row.id ~= "music" or showMusic then
			table.insert(out, row)
		end
	end
	while #out > Config.SettingsUI.MaxRows do
		table.remove(out)
	end
	return out
end

-- Lit pips for a volume: round(value x count).
function SettingsLayout.pips(volume: number): number
	local n = Config.SettingsUI.Pips.count
	return math.clamp(math.floor(volume * n + 0.5), 0, n)
end

-- The whole layout for a screen of `screenW` x `usableH` (the safe area) and `count` rows.
function SettingsLayout.compute(screenW: number, usableH: number, count: number)
	local S = Config.SettingsUI
	local mode = ListSnap.mode(screenW, usableH)
	local columns = S.Columns[mode]
	local cardH = S.Card[mode]
	local gridRows = math.ceil(count / columns)
	local gridH = gridRows * cardH + (gridRows - 1) * S.Gap
	local inset = WindowLayout.ContentInset
	local chrome = WindowLayout.BodyTop + 2 * inset
	local capW, capH = S.Window[mode], chrome + gridH
	local w, h = WindowLayout.size(screenW, usableH, capW, capH)
	local bodyW, bodyH = w - 2 * inset, h - chrome
	local cardW = math.floor((bodyW - (columns - 1) * S.Gap) / columns)
	local innerW, innerH = cardW - 2 * S.PadX, cardH - 2 * S.PadY
	local cards = {}
	for i = 1, count do
		local col = (i - 1) % columns
		local row = (i - 1) // columns
		cards[i] = { x = col * (cardW + S.Gap), y = row * (cardH + S.Gap), w = cardW, h = cardH }
	end
	-- volume card: plate, gap, [label over pips], gap, minus, gap, plus
	local pipsW = S.Pips.count * S.Pips.w + (S.Pips.count - 1) * S.Pips.gap
	local fixed = S.Plate + 2 * S.Step + 3 * S.Gap
	local flexW = innerW - fixed
	-- camera card: plate, gap, four pictures 4 px apart
	local segmentW = math.floor((innerW - S.CameraPlate - S.Gap - 3 * S.SegmentGap) / 4)
	-- switch card: icon, gap, label, gap, switch
	local switchLabelW = innerW - S.SwitchIcon - S.Switch.w - 2 * S.Gap
	return {
		mode = mode,
		columns = columns,
		window = { w = w, h = h, x = (screenW - w) / 2, y = (usableH - h) / 2 },
		cap = Vector2.new(capW, capH), -- the UI.window cap
		body = { w = bodyW, h = bodyH },
		grid = { h = gridH, rows = gridRows },
		fits = gridH <= bodyH,
		card = { w = cardW, h = cardH, innerW = innerW, innerH = innerH },
		cards = cards,
		volume = { flexW = flexW, pipsW = pipsW, plate = S.Plate, step = S.Step, labelTop = 0, stackH = S.LabelSize + 4 + S.Pips.h },
		camera = { plateW = S.CameraPlate, segmentW = segmentW, segmentH = math.min(S.Plate, innerH), pictureStack = S.Picture + 2 + S.CaptionSize },
		switch = { labelW = switchLabelW, w = S.Switch.w, h = S.Switch.h, icon = S.SwitchIcon, lockedStack = S.LabelSize + 4 + S.CaptionSize },
	}
end

return SettingsLayout
