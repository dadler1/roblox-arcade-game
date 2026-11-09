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
function GameHud.digits(parent: Instance, x: number, y: number, maxChars: number, tint: Color3?, scale: number?): any
	local k = scale or 1 -- a whole number: the digit sprites stay square pixels
	local holder = UI.make("Frame", {
		Name = "Digits",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(maxChars * DIGIT_W * k, 24 * k),
		Parent = parent,
	})
	local slots = {}
	for i = 1, maxChars do
		local d = GameHud.sprite(holder, SHEET, "d0", { Name = "D" .. i, Position = UDim2.fromOffset((i - 1) * DIGIT_W * k, 0), Visible = false }, k)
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
	if slot.kind == "plaque" then
		return GameHud.plaque(parent, slot.name, slot.x - origin.x, slot.y - origin.y, slot.w, slot.h, {
			word = slot.word,
			lip = P[slot.lip or "Sun"],
			icon = slot.icon,
			digits = slot.digits,
			big = slot.big,
			side = slot.slot,
		})
	end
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
	local x0 = 10 * AP
	if slot.word then
		-- the word sits between the icon and the number, centred in the room the layout keeps for it (WordW a letter, a conservative advance)
		local box = H.WordW * #slot.word
		local label = GameHud.text(frame, slot.word, { x = x0, y = 0, w = box, h = 24 }, P.Paper, "Center")
		label.front.Name, label.shadow.Name = "Word", "WordShadow"
		label.front.ZIndex, label.shadow.ZIndex = 7, 6
		x0 += box + H.WordGap
	end
	local digits = GameHud.digits(frame, x0, 0, slot.digits)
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

-- A plaque: a Void slab with a 3 px lip in the stat's colour, its word in cream over its value (R-0041; Brick Buddies' LEVEL and BRICKS,
-- and the side-column stats of Snake and Brick Buddies, 66 px tall) or, `big`, a scoreboard 120 px tall with a paddle bar and a number
-- at twice the digit size (Bagel Tennis in the deck of an upright screen). opts: word, lip (Color3), icon (a sprite name) or nil,
-- digits (the most characters), big. x, y in px from `parent`'s corner. Returns { frame, digits, set(value) } like a stat.
function GameHud.plaque(parent: Instance, name: string, x: number, y: number, w: number, h: number, opts: any): any
	local frame = UI.make("Frame", {
		Name = name,
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 6,
		Parent = parent,
	})
	frame:SetAttribute("IntendedOverlap", "plaque over the stage: its lip, word and value are layered inside it by design")
	frame:SetAttribute("IntendedScope", "inside") -- only what is inside it; a tab, the chip or Leave over it is still found
	UI.make("Frame", { Name = "Lip", BackgroundColor3 = opts.lip or P.Sun, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Parent = frame })
	local label = GameHud.text(frame, opts.word or "", { x = 0, y = if opts.big then 24 else 9, w = w, h = 24 }, P.Paper, "Center")
	label.front.Name, label.shadow.Name = "Word", "WordShadow"
	label.front.ZIndex, label.shadow.ZIndex = 8, 7
	local k = if opts.big then 2 else 1
	local chars = opts.digits or 2
	local rowY = if opts.big then 60 else 36
	local lead = if opts.icon then 21 + 9 elseif opts.big then 6 + 9 else 0
	local total = lead + chars * DIGIT_W * k
	local x0 = math.floor((w - total) / (2 * AP)) * AP
	if opts.icon then
		GameHud.sprite(frame, SHEET, opts.icon, { Name = "Icon", Position = UDim2.fromOffset(x0, rowY), ZIndex = 8 })
	elseif opts.big then
		UI.make("Frame", {
			Name = "Paddle",
			BackgroundColor3 = opts.lip or P.Cyan,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x0, rowY),
			Size = UDim2.fromOffset(6, 24 * k),
			ZIndex = 8,
			Parent = frame,
		})
	end
	local digits = GameHud.digits(frame, x0 + lead, rowY, chars, nil, k)
	digits.frame.ZIndex = 8
	for _, d in digits.slots do
		d.ZIndex = 8
	end
	local plaque = { frame = frame, digits = digits, value = nil }
	function plaque.set(value: any)
		if plaque.value ~= value then
			plaque.value = value
			GameHud.setDigits(digits, value)
		end
	end
	return plaque
end

-- A how-to cell of an upright screen's marquee or deck (R-0041): a dark slab with a lit top edge, the intro card's picture and its word.
-- `sprites` is { { sheet, name }, ... } (only those up to 27 px tall are drawn, at their own size). x, y in px from `parent`'s corner.
function GameHud.cell(parent: Instance, name: string, x: number, y: number, w: number, h: number, word: string, sprites: { { string } }?): Frame
	local frame = UI.make("Frame", {
		Name = name,
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 6,
		Parent = parent,
	})
	frame:SetAttribute("IntendedOverlap", "how-to cell: its edge, picture and word are layered inside it by design")
	frame:SetAttribute("IntendedScope", "inside")
	UI.make("Frame", { Name = "Edge", BackgroundColor3 = P.Plum, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Parent = frame })
	UI.make("Frame", {
		Name = "Floor",
		BackgroundColor3 = P.Night,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -3),
		Size = UDim2.new(1, 0, 0, 3),
		ZIndex = 7,
		Parent = frame,
	})
	local shown, total = {}, 0
	local list: { { string } } = sprites or {}
	for _, sprite in list do
		local size = GameAssets.spriteSize(sprite[1], sprite[2])
		if size and size.Y <= 27 then
			table.insert(shown, { sprite, size })
			total += size.X + (if #shown > 1 then 6 else 0)
		end
	end
	local px = math.floor((w - total) / (2 * AP)) * AP
	for _, item in shown do
		GameHud.sprite(frame, item[1][1], item[1][2], { Position = UDim2.fromOffset(px, 6 + math.floor((24 - item[2].Y) / (2 * AP)) * AP), ZIndex = 8 })
		px += item[2].X + 6
	end
	local label = GameHud.text(frame, word, { x = 0, y = 33, w = w, h = 24 }, P.Paper, "Center")
	label.front.Name, label.shadow.Name = "Word", "WordShadow"
	label.front.ZIndex, label.shadow.ZIndex = 8, 7
	return frame
end

-- The wide POWER meter of Basket Toss on an upright screen (R-0041): a Void plate with the word and `count` segments of SegW x SegH,
-- 3 px apart. Returns { frame, segs } (the game paints the segments with the colours of its own meter).
function GameHud.meterPlate(parent: Instance, name: string, x: number, y: number, w: number, h: number, word: string, count: number): any
	local frame = UI.make("Frame", {
		Name = name,
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 6,
		Parent = parent,
	})
	frame:SetAttribute("IntendedOverlap", "meter plate: its rim, word and segments are layered inside it by design")
	frame:SetAttribute("IntendedScope", "inside")
	UI.make("Frame", { Name = "Edge", BackgroundColor3 = P.Plum, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Parent = frame })
	local label = GameHud.text(frame, word, { x = 21, y = 9, w = w - 42, h = 24 }, P.Paper, "Left")
	label.front.Name, label.shadow.Name = "Word", "WordShadow"
	label.front.ZIndex, label.shadow.ZIndex = 8, 7
	local band = H.Band
	local segs = {}
	for i = 1, count do
		segs[i] = UI.make("Frame", {
			Name = "Seg" .. i,
			BackgroundColor3 = P.Plum,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(21 + (i - 1) * (band.SegW + AP), 48),
			Size = UDim2.fromOffset(band.SegW, band.SegH),
			ZIndex = 8,
			Parent = frame,
		})
	end
	return { frame = frame, segs = segs }
end

-- The Leave key's own corner tab (R-0041, UI-40): 48 x 48, a lit top edge, the strip's cyan rule along its bottom. The key (a keycap) sits
-- in it with 3 px of margin on every side. `rect` is the layout's KeyTab.
function GameHud.keyTab(parent: Instance, rect: any, origin: any): Frame
	local frame = UI.make("Frame", {
		Name = rect.name,
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(rect.x - origin.x, rect.y - origin.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = 5,
		Parent = parent,
	})
	UI.make("Frame", { Name = "Lit", BackgroundColor3 = P.Plum, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 5, Parent = frame })
	UI.make("Frame", {
		Name = "Rule",
		BackgroundColor3 = P.Cyan,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -3),
		Size = UDim2.new(1, 0, 0, 3),
		ZIndex = 5,
		Parent = frame,
	})
	return frame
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

-- The X of the Leave key: 7 blocks of 6 px stepping 3 px along both diagonals (a 24 x 24 glyph, centred on the 3 px grid in the 42 px key).
local X_CELLS = {}
for i = 0, 6 do
	table.insert(X_CELLS, { i, i })
	if i ~= 3 then
		table.insert(X_CELLS, { 6 - i, i })
	end
end

local function keyColor(spec: { any }): Color3
	return P.mix(spec[1], spec[2], spec[3])
end

-- A keycap drawn from rectangles on the 3 px grid (R-0041, UI-40; the pads and the Leave key are one family): a 3 px Void rim, a lit top
-- and left edge, a shaded bottom and right edge, and a hard 3 px shadow. Up, hover (mouse) and pressed: hover is lighter, pressed is
-- darker with the bevel inverted and the key sunk 3 px onto its shadow (the icon and the word go with it). `kind` is "leave" (a red key
-- with a drawn X) or "pad" (a teal key with its icon over its word, or its word alone where the key is too short for both).
-- Returns { hit, face, icon?, held, hovered, state, show(state) }: connect to `hit` (an invisible button) for Activated and for
-- InputBegan/Ended of a held pad. `hitRect` is the hit area when it is not the key's own rectangle.
function GameHud.keycap(parent: Instance, kind: string, rect: any, origin: any, iconName: string?, hitRect: any?, word: string?): any
	local x, y = rect.x - origin.x, rect.y - origin.y
	local colors = H.KeyColors[if kind == "leave" then "leave" else "pad"]
	local DROP = AP -- the key sinks 1 art pixel onto its shadow
	local shadow = UI.make("Frame", {
		Name = "KeyShadow",
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x + AP, y + AP),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = 7,
		Parent = parent,
	})
	local face = UI.make("Frame", {
		Name = rect.name or "Keycap",
		BackgroundColor3 = keyColor(colors.up),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = 8,
		Parent = parent,
	})
	face:SetAttribute("IntendedOverlap", "keycap: its rim, bevel, icon and word are layered inside the key by design")
	face:SetAttribute("IntendedScope", "inside")
	local function part(name: string, px: number, py: number, pw: number, ph: number, color: Color3, z: number): Frame
		return UI.make("Frame", {
			Name = name,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(pw, ph),
			ZIndex = z,
			Parent = face,
		})
	end
	local w, h = rect.w, rect.h
	local lightT = part("LightTop", AP, AP, w - 2 * AP, AP, keyColor(colors.light), 9)
	local lightL = part("LightLeft", AP, AP, AP, h - 2 * AP, keyColor(colors.light), 9)
	local darkB = part("DarkBottom", AP, h - 2 * AP, w - 2 * AP, AP, keyColor(colors.dark), 9)
	local darkR = part("DarkRight", w - 2 * AP, AP, AP, h - 2 * AP, keyColor(colors.dark), 9)
	for _, rim in
		{
			{ "RimTop", 0, 0, w, AP },
			{ "RimBottom", 0, h - AP, w, AP },
			{ "RimLeft", 0, 0, AP, h },
			{ "RimRight", w - AP, 0, AP, h },
		}
	do
		part(rim[1], rim[2], rim[3], rim[4], rim[5], P.Void, 10)
	end
	local icon
	if kind == "leave" then
		local gx, gy = math.floor((w - 24) / (2 * AP)) * AP, math.floor((h - 24) / (2 * AP)) * AP
		for _, c in X_CELLS do
			part("X", gx + c[1] * AP, gy + c[2] * AP, 6, 6, P.Paper, 11)
		end
	else
		local textH = 24
		local withIcon = iconName ~= nil and h >= 84
		local size = if withIcon then GameAssets.spriteSize(SHEET, iconName :: string) or Vector2.new(48, 48) else Vector2.zero
		local content = (if withIcon then size.Y + AP else 0) + (if word then textH else 0)
		local top = math.floor((h - content) / (2 * AP)) * AP
		if withIcon then
			icon = GameHud.sprite(face, SHEET, iconName :: string, {
				Name = "Icon",
				Position = UDim2.fromOffset(math.floor((w - size.X) / (2 * AP)) * AP, top),
				ZIndex = 11,
			})
			top += size.Y + AP
		end
		if word then
			local label = GameHud.text(face, word, { x = 0, y = top, w = w, h = textH }, P.Paper, "Center")
			label.front.Name, label.shadow.Name = "Word", "WordShadow"
			label.front.ZIndex, label.shadow.ZIndex = 12, 11
		end
	end
	local hr = hitRect or rect
	local hit = UI.make("TextButton", {
		Name = (rect.name or "Keycap") .. "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(hr.x - origin.x, hr.y - origin.y),
		Size = UDim2.fromOffset(hr.w, hr.h),
		ZIndex = 13,
		Parent = parent,
	})
	local cap = { hit = hit, face = face, icon = icon, state = "up", held = false, hovered = false }
	function cap.show(state: string)
		cap.state = state
		local down = state == "down"
		face.BackgroundColor3 = keyColor(colors[if down then "down" elseif state == "hover" then "hover" else "up"])
		-- pressed: the bevel inverts (the lit edges go dark, the shaded ones light) and the key sinks onto its shadow
		lightT.BackgroundColor3, lightL.BackgroundColor3 =
			keyColor(colors[if down then "dark" else "light"]), keyColor(colors[if down then "dark" else "light"])
		darkB.BackgroundColor3, darkR.BackgroundColor3 = keyColor(colors[if down then "light" else "dark"]), keyColor(colors[if down then "light" else "dark"])
		face.Position = UDim2.fromOffset(x + (if down then DROP else 0), y + (if down then DROP else 0))
		shadow.Visible = not down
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
