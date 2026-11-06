--!nonstrict
-- The parts of the retro arcade screens (card arcade-hud-juice, R-0033; docs/ui/arcade-hud-juice.md): frame images, strips (tabs of the
-- frame), stats (a pixel icon and the pixel digit strip), keycaps with an up, a hover and a pressed state, the square turn ring, the
-- intro card and the ribbon. Every picture comes from the retro sheets through GameAssets (never an asset id here), is shown pixelated,
-- and sits on the 3 px grid. Colours come from ArcadePalette only. Words use the Arcade font at the one size (Config.ArcadeHud.TextSize)
-- with a hard 3 px shadow; numbers use the digit strip. Nothing here is round and nothing is outlined by the engine.
--
-- This module only BUILDS; motion (pops, nudges, bulbs) is client/GameFx, which builds on these.

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local GameAssets = require(script.Parent.GameAssets)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local GameHud = {}

local H = Config.ArcadeHud
local P = ArcadePalette
local AP = H.AP
local SHEET = "rhud"

-- The characters the digit strip has.
local DIGIT_NAMES = {
	["0"] = "d0",
	["1"] = "d1",
	["2"] = "d2",
	["3"] = "d3",
	["4"] = "d4",
	["5"] = "d5",
	["6"] = "d6",
	["7"] = "d7",
	["8"] = "d8",
	["9"] = "d9",
	["+"] = "dPlus",
	["x"] = "dTimes",
	[":"] = "dColon",
	["-"] = "dDash",
	["!"] = "dBang",
}
GameHud.DigitNames = DIGIT_NAMES
local DIGIT_W = 18 -- px advance of one digit (6 AP)

local function pixelated(props: { [string]: any }): { [string]: any }
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	props.ResampleMode = Enum.ResamplerMode.Pixelated
	props.ScaleType = props.ScaleType or Enum.ScaleType.Stretch
	return props
end

-- One sprite at its own size (or `scale` times it, a whole number). A sheet that is not uploaded yet draws a Steel block instead, so
-- the screen still works.
function GameHud.sprite(parent: Instance, sheet: string, name: string, props: { [string]: any }?, scale: number?): ImageLabel
	local p = props or {}
	local sprite = GameAssets.sprite(sheet, name)
	local size = GameAssets.spriteSize(sheet, name) or Vector2.new(21, 21)
	local k = scale or 1
	local img = UI.make("ImageLabel", pixelated({ Name = p.Name or name, Size = UDim2.fromOffset(size.X * k, size.Y * k), Parent = parent }))
	if sprite then
		img.Image = sprite.image
		img.ImageRectOffset = sprite.offset
		img.ImageRectSize = sprite.size
	else
		img.BackgroundTransparency = 0
		img.BackgroundColor3 = P.Steel
	end
	for key, value in p do
		if key ~= "Name" then
			img[key] = value
		end
	end
	return img
end

-- Points an existing sprite label at another sprite of a sheet (a keycap's hover look, a bulb's lit look).
function GameHud.setSprite(img: ImageLabel, sheet: string, name: string)
	local sprite = GameAssets.sprite(sheet, name)
	if sprite then
		img.Image = sprite.image
		img.ImageRectOffset = sprite.offset
		img.ImageRectSize = sprite.size
	end
end

-- A 9-slice picture (frame, strip, tab, card, ribbon) over `rect` ({ x, y, w, h }, px from `parent`'s corner). The art is drawn at
-- 1 art pixel = 3 px, so the slice scale is 1. Without the id it draws a Plum block.
function GameHud.image9(parent: Instance, name: string, rect: any, props: { [string]: any }?): ImageLabel
	local image = GameAssets.image(name)
	local img = UI.make(
		"ImageLabel",
		pixelated({
			Name = (props and props.Name) or name,
			Position = UDim2.fromOffset(rect.x, rect.y),
			Size = UDim2.fromOffset(rect.w, rect.h),
			Parent = parent,
		})
	)
	if image then
		img.Image = image.image
		img.ScaleType = Enum.ScaleType.Slice
		if image.slice then
			img.SliceCenter = image.slice
		end
		img.SliceScale = 1
	else
		img.BackgroundTransparency = 0
		img.BackgroundColor3 = P.Plum
	end
	if props then
		for key, value in props do
			if key ~= "Name" then
				img[key] = value
			end
		end
	end
	return img
end

-- A word in the one arcade text size, Arcade font, with the hard shadow. Returns the front label; `.Shadow` is its attribute-free
-- twin stored in the returned table. `rect` is { x, y, w, h } in px; align is "Left" (default), "Center" or "Right".
function GameHud.text(
	parent: Instance,
	str: string,
	rect: any,
	color: Color3?,
	align: string?,
	wrap: boolean?
): { front: TextLabel, shadow: TextLabel, set: (string) -> () }
	local xAlign = Enum.TextXAlignment[align or "Left"]
	local function make(name: string, x: number, y: number, c: Color3, z: number)
		return UI.make("TextLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(rect.w, rect.h),
			Font = Enum.Font.Arcade,
			TextSize = H.TextSize,
			TextColor3 = c,
			TextWrapped = wrap == true,
			TextXAlignment = xAlign,
			TextYAlignment = Enum.TextYAlignment.Center,
			Text = str,
			ZIndex = z,
			Parent = parent,
		})
	end
	local shadow = make("TextShadow", rect.x + H.TextShadow, rect.y + H.TextShadow, P.Void, 1)
	local front = make("Text", rect.x, rect.y, color or P.Paper, 2)
	local function set(next: string)
		front.Text = next
		shadow.Text = next
	end
	return { front = front, shadow = shadow, set = set }
end

-- The pixel digit strip: `str` as digit sprites (at most Config.ArcadeHud.MaxDigits for a stat; callers cut). `tint` recolours them.
-- The holder keeps the sprite labels in `.slots` so `setDigits` rewrites them without building new ones.
function GameHud.digits(parent: Instance, x: number, y: number, maxChars: number, tint: Color3?): any
	local holder = UI.make(
		"Frame",
		{ Name = "Digits", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(maxChars * DIGIT_W, 24), Parent = parent }
	)
	local slots = {}
	for i = 1, maxChars do
		local d = GameHud.sprite(holder, SHEET, "d0", { Name = "D" .. i, Position = UDim2.fromOffset((i - 1) * DIGIT_W, 0), Visible = false })
		if tint then
			d.ImageColor3 = tint
		end
		slots[i] = d
	end
	holder:SetAttribute("Chars", maxChars)
	return { frame = holder, slots = slots }
end

-- Writes a value into a digit holder: left-aligned, no leading zeros, characters the strip lacks are skipped, extra are cut.
function GameHud.setDigits(digits: any, value: any)
	local str = if value == nil then "" else tostring(value)
	local i = 0
	for ch in string.gmatch(str, ".") do
		local name = DIGIT_NAMES[ch]
		if name and i < #digits.slots then
			i += 1
			local slot = digits.slots[i]
			GameHud.setSprite(slot, SHEET, name)
			slot.Visible = true
		end
	end
	for j = i + 1, #digits.slots do
		digits.slots[j].Visible = false
	end
end

-- The strips of a layout: a full bar or a corner tab (cut corner), in px from `parent`'s corner. `rect.kind` is "bar", "tabL" or "tabR".
function GameHud.strip(parent: Instance, rect: any, origin: any): ImageLabel
	local top = rect.edge == "top"
	local name
	if rect.kind == "bar" then
		name = if top then "barTop" else "barBottom"
	else
		name = (if top then "tabTop" else "tabBottom") .. (if rect.kind == "tabL" then "L" else "R")
	end
	local img = GameHud.image9(parent, name, { x = rect.x - origin.x, y = rect.y - origin.y, w = rect.w, h = rect.h }, { Name = rect.name, ZIndex = 5 })
	return img
end

-- A stat: the icon and the digit strip, sized by the layout (its icon and digit count). Returns { frame, set(value), digits }.
-- `slot` is a layout rect with .icon and .digits; "track" (course progress) has its own build.
function GameHud.stat(parent: Instance, slot: any, origin: any): any
	local frame = UI.make("Frame", {
		Name = slot.name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(slot.x - origin.x, slot.y - origin.y),
		Size = UDim2.fromOffset(slot.w, slot.h),
		ZIndex = 6,
		Parent = parent,
	})
	if slot.icon == "track" then
		return GameHud._track(frame)
	end
	GameHud.sprite(frame, SHEET, slot.icon, { Name = "Icon", Position = UDim2.fromOffset(AP, 0), ZIndex = 6 })
	local digits = GameHud.digits(frame, 10 * AP, 0, slot.digits)
	digits.frame.ZIndex = 6
	for _, d in digits.slots do
		d.ZIndex = 7
	end
	local stat = { frame = frame, digits = digits, value = nil }
	function stat.set(value: any)
		if stat.value ~= value then
			stat.value = value
			GameHud.setDigits(digits, value)
		end
	end
	return stat
end

-- The course progress: a car on a dashed track towards a flag (Mountain Racers). set(0..1) moves the car in whole art pixels.
function GameHud._track(frame: Frame): any
	local dashes = {}
	for i = 1, 9 do
		local dash = UI.make("Frame", {
			Name = "Dash" .. i,
			BackgroundColor3 = P.Steel,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(i * 9 - 6, 3 * AP),
			Size = UDim2.fromOffset(6, AP),
			ZIndex = 6,
			Parent = frame,
		})
		dashes[i] = dash
	end
	local car = GameHud.sprite(frame, SHEET, "iCar", { Name = "Car", Position = UDim2.fromOffset(AP, 0), ZIndex = 8 })
	GameHud.sprite(frame, SHEET, "iFlag", { Name = "Flag", Position = UDim2.fromOffset(frame.Size.X.Offset - 21 - AP, 0), ZIndex = 6 })
	local stat = { frame = frame, value = 0 }
	function stat.set(value: any)
		local share = math.clamp(tonumber(value) or 0, 0, 1)
		stat.value = share
		local travel = frame.Size.X.Offset - 21 - 2 * AP - 21
		car.Position = UDim2.fromOffset(AP + math.floor(share * travel / AP) * AP, 0)
		for i, dash in dashes do
			dash.BackgroundColor3 = if (i * 9 - 6) <= car.Position.X.Offset then P.Sun else P.Steel
		end
	end
	stat.set(0)
	return stat
end

-- A keycap: Leave (33 x 33 with a 45 x 45 invisible hit area) or a pad (105 x 60 with a pixel icon). Up, hover (mouse) and pressed
-- (the face drops 2 AP and the icon with it). Returns { hit, face, icon?, press(), down() }: connect to `hit` (an invisible button)
-- for Activated and for InputBegan/Ended of a held pad.
function GameHud.keycap(parent: Instance, kind: string, rect: any, origin: any, iconName: string?, hitRect: any?): any
	local x, y = rect.x - origin.x, rect.y - origin.y
	local prefix = if kind == "leave" then "leave" else "pad"
	local face = GameHud.sprite(parent, SHEET, prefix .. "Up", { Name = rect.name or "Keycap", Position = UDim2.fromOffset(x, y), ZIndex = 8 })
	local icon
	if iconName then
		icon = GameHud.sprite(parent, SHEET, iconName, { Name = "Icon", ZIndex = 9 })
	end
	local function placeIcon(pressed: boolean)
		if icon then
			local ix = x + math.floor((rect.w - icon.Size.X.Offset) / (2 * AP)) * AP
			local iy = y + 3 * AP + (if pressed then H.PressDrop else 0)
			icon.Position = UDim2.fromOffset(ix, iy)
		end
	end
	placeIcon(false)
	local hr = hitRect or rect
	local hit = UI.make("TextButton", {
		Name = (rect.name or "Keycap") .. "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(hr.x - origin.x, hr.y - origin.y),
		Size = UDim2.fromOffset(hr.w, hr.h),
		ZIndex = 10,
		Parent = parent,
	})
	local cap = { hit = hit, face = face, icon = icon, state = "up", held = false, hovered = false }
	function cap.show(state: string)
		cap.state = state
		GameHud.setSprite(face, SHEET, prefix .. (if state == "down" then "Down" elseif state == "hover" then "Hover" else "Up"))
		placeIcon(state == "down")
	end
	hit.MouseEnter:Connect(function()
		cap.hovered = true
		if not cap.held then
			cap.show("hover")
		end
	end)
	hit.MouseLeave:Connect(function()
		cap.hovered = false
		if not cap.held then
			cap.show("up")
		end
	end)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			cap.held = true
			cap.show("down")
			Sfx.play("BrickPop")
		end
	end)
	hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			cap.held = false
			cap.show(if cap.hovered then "hover" else "up")
		end
	end)
	return cap
end

-- The square turn ring: a square frame of 12 square bulbs round the seconds (no face, no portrait). set(lit, urgent, seconds).
-- The bulbs are at the corners and two along each side; the last RingRedAt turn red and stay steady (no blink).
function GameHud.turnRing(parent: Instance, x: number, y: number): any
	local size = 51
	local holder = UI.make(
		"Frame",
		{ Name = "TurnRing", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), ZIndex = 8, Parent = parent }
	)
	GameHud.image9(holder, "ringFrame", { x = 0, y = 0, w = size, h = size }, { ZIndex = 8 })
	local spots = {}
	for i = 0, 3 do
		table.insert(spots, { 3 + i * 12, 3 }) -- top, left to right
	end
	for i = 1, 3 do
		table.insert(spots, { 39, 3 + i * 12 }) -- right, down
	end
	for i = 1, 3 do
		table.insert(spots, { 39 - i * 12, 39 }) -- bottom, right to left
	end
	for i = 1, 2 do
		table.insert(spots, { 3, 39 - i * 12 }) -- left, up
	end
	local bulbs = {}
	for i, spot in spots do
		bulbs[i] = GameHud.sprite(holder, SHEET, "bulbOff", { Name = "Bulb" .. i, Position = UDim2.fromOffset(spot[1], spot[2]), ZIndex = 9 })
	end
	local seconds = GameHud.digits(holder, 12, 15, 2)
	seconds.frame.ZIndex = 9
	for _, d in seconds.slots do
		d.ZIndex = 10
	end
	local ring = { frame = holder, bulbs = bulbs, lit = -1, urgent = false }
	function ring.set(lit: number, urgent: boolean, secs: number?)
		for i, bulb in bulbs do
			GameHud.setSprite(bulb, SHEET, if i <= lit then "bulbOn" else "bulbOffDim")
			bulb.ImageColor3 = if i <= lit and urgent then P.Red else P.Paper
		end
		ring.lit, ring.urgent = lit, urgent
		GameHud.setDigits(seconds, secs)
	end
	ring.set(0, false, nil)
	return ring
end

-- A pictogram for the intro card: up to two sprites at twice their size, side by side, centred in a 108 x 54 cell.
function GameHud.picto(parent: Instance, cell: any, sprites: { { string } }): Frame
	local holder = UI.make("Frame", {
		Name = "Picto",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(cell.x, cell.y),
		Size = UDim2.fromOffset(cell.w, cell.h),
		ZIndex = 32,
		Parent = parent,
	})
	local widths = {}
	local total = 0
	for i, s in sprites do
		local size = GameAssets.spriteSize(s[1], s[2]) or Vector2.new(24, 24)
		local k = if size.X * 2 + 6 <= cell.w / #sprites then 2 else 1
		widths[i] = { size.X * k, size.Y * k, k }
		total += size.X * k + (if i > 1 then AP * 2 else 0)
	end
	local x = math.floor((cell.w - total) / (2 * AP)) * AP
	for i, s in sprites do
		local w = widths[i]
		GameHud.sprite(holder, s[1], s[2], {
			Position = UDim2.fromOffset(x, math.floor((cell.h - w[2]) / (2 * AP)) * AP),
			ZIndex = 33,
		}, w[3])
		x += w[1] + AP * 2
	end
	return holder
end

-- The intro card's bulbs: 9 x 9 px bulbs round the card's edge, alternately lit; returns the two groups for GameFx.chase.
function GameHud.cardBulbs(parent: Instance, w: number, h: number): { { ImageLabel } }
	local groups = { {}, {} }
	local n = 0
	local function bulb(x: number, y: number)
		n += 1
		local b =
			GameHud.sprite(parent, SHEET, if n % 2 == 0 then "bulbOn" else "bulbOff", { Name = "CardBulb", Position = UDim2.fromOffset(x, y), ZIndex = 34 })
		table.insert(groups[n % 2 + 1], b)
	end
	local step = 5 * AP
	local x = 2 * AP
	while x + 9 <= w - 2 * AP do
		bulb(x, 3)
		x += step
	end
	local y = 3 + step
	while y + 9 <= h - 2 * AP do
		bulb(w - 12, y)
		y += step
	end
	x = w - 12 - step
	while x >= 2 * AP do
		bulb(x, h - 12)
		x -= step
	end
	y = h - 12 - step
	while y > 3 + step - 1 do
		bulb(3, y)
		y -= step
	end
	return groups
end

return GameHud
