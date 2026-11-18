--!nonstrict
-- Where the bumper cars' ride HUD goes (card bumper-cars R-0044, docs/ui/bumper-cars.md and the approved mockup docs/ui/bumper-cars.html).
-- Pure, so Lune can assert the brief's numbers at every device size; client/BumperDrive draws exactly what this returns. While a player drives
-- the HUD is one labelled Exit button at the top left, a wordless control picture on the first ride of a session (the "hint") and a one-line
-- notice after the server sets a driver down (the "toast"); the hint and the toast share one slot under the doors row.
--
-- `size` is the ride gui's AbsoluteSize (the Roblox top bar already taken off). `kind` is the input in use: "touch", "keyboard" or "gamepad".
-- A rect is { x0, y0, x1, y1 } in the gui's own pixels. Tablets with touch controls draw Exit, hint and toast at Config.BumperCars.TabletScale
-- (their doors are bigger too); everything else at 1.

local Config = require(game.ReplicatedStorage.Shared.Config)
local DoorLayout = require(game.ReplicatedStorage.Shared.DoorLayout)
local HudLayout = require(game.ReplicatedStorage.Shared.HudLayout)

local BumperHudLayout = {}

BumperHudLayout.Kinds = { "touch", "keyboard", "gamepad" }

local function cfg()
	return Config.BumperCars
end

local function rect(x: number, y: number, w: number, h: number)
	return { x0 = x, y0 = y, x1 = x + w, y1 = y + h }
end
BumperHudLayout.rect = rect

-- The doors that may be on screen (the top row), so the slot clears the tallest layout.
local function topDoors(): { [string]: boolean }
	local present = {}
	for _, id in Config.Doors.Top do
		present[id] = true
	end
	return present
end

-- The input kind for an engine input type's name ("Touch", "Keyboard", "MouseButton1", "Gamepad1" ...). Anything unknown reads as keyboard.
function BumperHudLayout.inputKind(typeName: string?): string
	local name = typeName or ""
	if name == "Touch" then
		return "touch"
	elseif string.sub(name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return "keyboard"
end

-- 1, or TabletScale on a tablet-sized screen driven by touch.
function BumperHudLayout.scale(size: Vector2, kind: string): number
	if kind == "touch" and DoorLayout.device(size) == "tablet" then
		return cfg().TabletScale
	end
	return 1
end

-- The Exit button: { pos = top-left, size, scale, glyph } where glyph is "icon" (touch), "key" (keyboard, the X cap) or "disc" (gamepad, B).
-- Left edge Margin from the screen; top = the ticket readout's bottom + SlotGap, or, on a phone held upright, under the doors' two rows.
function BumperHudLayout.exit(size: Vector2, kind: string)
	local c = cfg()
	local s = BumperHudLayout.scale(size, kind)
	local top
	if HudLayout.mode(size) == "narrow" then
		top = DoorLayout.below(size, topDoors())
	else
		top = DoorLayout.readout(size).bottom + c.SlotGap
	end
	return {
		pos = Vector2.new(c.Margin, top),
		size = Vector2.new(c.ExitWidth * s, c.ExitHeight * s),
		scale = s,
		glyph = if kind == "touch" then "icon" elseif kind == "gamepad" then "disc" else "key",
	}
end

-- The top of the shared hint and toast slot: 8 px under the doors row (the Exit button is not in the way: it is at the left), or, on a
-- phone held upright where Exit sits under the doors, HintGap under Exit while it is up (`withExit`).
function BumperHudLayout.slotTop(size: Vector2, kind: string, withExit: boolean): number
	local c = cfg()
	if HudLayout.mode(size) == "narrow" and withExit then
		local e = BumperHudLayout.exit(size, kind)
		return e.pos.Y + e.size.Y + c.HintGap
	end
	return DoorLayout.below(size, topDoors())
end

-- The left edge for a slot box (w x h at `top`) that would be centred: moved right only as far as it takes to clear the bottom-left door
-- column (Gift with Goals above it) when the box would cover it, as the wider keyboard and gamepad hints do on a phone held sideways.
-- Both touch states of the door layout are tried: the doors move in from the edge on touch screens.
local function clearOfDoors(size: Vector2, w: number, h: number, top: number, wanted: number?): number
	local c = cfg()
	local centred = wanted or (size.X - w) / 2
	local present = {}
	for _, id in Config.Doors.Order do
		present[id] = true
	end
	local x = centred
	for _, onTouch in { true, false } do
		local col = DoorLayout.leftColumn(size, present, onTouch)
		if col and top + h > col.top - c.SlotGap and x < col.x1 + c.SlotGap and x + w > col.x0 - c.SlotGap then
			x = col.x1 + c.SlotGap
		end
	end
	if x + w > size.X - c.Margin then
		return centred -- there is no room to move: stay centred
	end
	return x
end

-- Whether a screen is a phone held sideways (the one layout where the Goals and Gift doors stand left of the middle).
function BumperHudLayout.compact(size: Vector2): boolean
	return HudLayout.mode(size) == "compact"
end

-- What the hint draws: { look = the Config.HintLook row, parts = { { name, w, h } ... in order } }. A key grid is 3 caps wide and 2 high.
function BumperHudLayout.hintParts(size: Vector2, kind: string)
	local c = cfg()
	local look = if BumperHudLayout.compact(size) then c.HintLook.compact else c.HintLook.roomy
	local gridW, gridH = 3 * look.cap + 2 * c.CapGap, 2 * look.cap + c.CapGap
	local parts = {}
	if kind == "touch" then
		parts = { { "stick", look.stick, look.stick }, { "car", look.car, look.car } }
	elseif kind == "keyboard" then
		parts = { { "keys", gridW, gridH } }
		if look.arrows then
			table.insert(parts, { "arrows", gridW, gridH })
		end
		table.insert(parts, { "car", look.car, look.car })
	else
		parts = { { "stick", look.stick, look.stick }, { "triggers", look.trigW, 2 * look.trigH + c.CapGap * 2 }, { "car", look.car, look.car } }
	end
	return { look = look, parts = parts }
end

-- The hint card: horizontally centred on the screen, HintHeight high (x scale), as wide as its pieces (hintParts, one gap between them and a
-- pad at each end). On a phone held sideways its pieces are the compact ones, so the card clears the Goals column while centred.
function BumperHudLayout.hint(size: Vector2, kind: string)
	local c = cfg()
	local s = BumperHudLayout.scale(size, kind)
	local spec = BumperHudLayout.hintParts(size, kind)
	local inner = 0
	for _, part in spec.parts do
		inner += part[2]
	end
	local w = (inner + spec.look.gap * (#spec.parts - 1) + 2 * spec.look.pad) * s
	local h = c.HintHeight * s
	local top = BumperHudLayout.slotTop(size, kind, true)
	local x = (size.X - w) / 2
	-- a screen too narrow to keep it centred clear of the doors (not one of the four devices) moves it right, as the toast does
	x = clearOfDoors(size, w, h, top, x)
	return { pos = Vector2.new(x, top), size = Vector2.new(w, h), scale = s, compact = BumperHudLayout.compact(size) }
end

-- The set-down toast: centred in the same slot (clear of the doors the same way); Exit is gone then, so on a phone held upright it takes the slot's first place.
function BumperHudLayout.toast(size: Vector2, kind: string)
	local c = cfg()
	local s = BumperHudLayout.scale(size, kind)
	local w, h = c.ToastWidth * s, c.ToastHeight * s
	local top = BumperHudLayout.slotTop(size, kind, false)
	return { pos = Vector2.new(clearOfDoors(size, w, h, top), top), size = Vector2.new(w, h), scale = s }
end

-- The engine's touch controls (the thumbstick bottom left, the jump button bottom right), which nothing of ours may cover.
function BumperHudLayout.engineControls(size: Vector2, kind: string)
	local c = cfg()
	local s = if kind == "touch" and DoorLayout.device(size) == "tablet" then c.TabletScale else 1
	local m, stick, jump = c.StickMargin * s, c.StickSize * s, c.JumpSize * s
	return {
		thumbstick = rect(m, size.Y - m - stick, stick, stick),
		jump = rect(size.X - m - jump, size.Y - m - jump, jump, jump),
	}
end

-- Pixels between two rects (0 when they touch, negative when they overlap on both axes by that much).
function BumperHudLayout.gap(a, b): number
	local dx = math.max(b.x0 - a.x1, a.x0 - b.x1)
	local dy = math.max(b.y0 - a.y1, a.y0 - b.y1)
	if dx > 0 and dy > 0 then
		return math.sqrt(dx * dx + dy * dy)
	end
	return math.max(dx, dy)
end

-- Every rect the ride HUD draws for a state: "driving" (Exit), "hint" (Exit and hint) or "toast" (the toast alone).
function BumperHudLayout.rects(size: Vector2, kind: string, state: string)
	local out = {}
	if state ~= "toast" then
		local e = BumperHudLayout.exit(size, kind)
		out.exit = rect(e.pos.X, e.pos.Y, e.size.X, e.size.Y)
	end
	if state == "hint" then
		local h = BumperHudLayout.hint(size, kind)
		out.hint = rect(h.pos.X, h.pos.Y, h.size.X, h.size.Y)
	elseif state == "toast" then
		local t = BumperHudLayout.toast(size, kind)
		out.toast = rect(t.pos.X, t.pos.Y, t.size.X, t.size.Y)
	end
	return out
end

return BumperHudLayout
