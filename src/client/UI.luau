--!nonstrict
-- Small helpers for building UI in code, plus the shared look.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Catalog = require(game.ReplicatedStorage.Shared.Catalog)
local CloseLayout = require(game.ReplicatedStorage.Shared.CloseLayout)
local Icons = require(script.Parent.Icons)
local DrawnIcons = require(script.Parent.DrawnIcons)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local SettingsRules = require(game.ReplicatedStorage.Shared.SettingsRules)
local WindowLayout = require(game.ReplicatedStorage.Shared.WindowLayout)
local Palette = require(game.ReplicatedStorage.Shared.VenuePalette)

local UI = {}

-- Every colour is a token of the ONE palette (src/shared/VenuePalette.luau, docs/venue-palette.md, section "UI"). A new
-- colour goes into the palette and its doc first; tests/specs/venuepalette.spec.luau fails on a raw colour here.
UI.Colors = {
	Panel = Palette.Wall, -- panel and modal background
	PanelLight = Palette.Trim, -- cards, rows, secondary buttons
	Border = Palette.Violet, -- panel and card strokes
	Text = Palette.Text,
	Muted = Palette.Mist,
	Accent = Palette.Gold, -- tickets, rewards and the highlight of what matters (the gold of the world's tickets)
	Primary = Palette.Coral, -- the primary action: the palette's warm neon (it was gold: gold is for tickets and rewards)
	OnPrimary = Palette.Ink, -- text on a Primary background
	Frame = Palette.Magenta, -- brand frames and highlights (the palette's primary neon)
	Purple = Palette.Purple,
	Season = Palette.Magenta, -- the season wheel's trim (R-0056): 40 degrees of hue or more from the other wheels and the rarities
	Good = Palette.Semantic.Good,
	OnGood = Palette.Semantic.OnGood, -- text on a Good background
	Bad = Palette.Semantic.Bad,
	Red = Palette.Semantic.SideRed,
	Blue = Palette.Semantic.SideBlue,
	-- Game screens (the kit): the arcade backdrop, dark outlines, and the
	-- neon that only game identity colours and confetti may use.
	Ink = Palette.Ink,
	Outline = Palette.Carpet,
	OnAccent = Palette.Ink, -- text on an Accent background
	Wood = Palette.RosewoodDark, -- the board-game table
	WoodRim = Palette.RosewoodLight,
	White = Color3.new(1, 1, 1), -- palette-exempt: pure white (image tint and gradients): the one raw colour here
	Pink = Palette.Magenta,
	Cyan = Palette.Cyan,
	Green = Palette.Lime,
	Orange = Palette.Orange,
	AccentDeep = Palette.GoldDeep, -- the bottom of a ticket stub's gradient, and its perforation
	Badge = Palette.Semantic.Badge, -- a count or "!" badge (white text on it is 5.3:1; Bad is only about 3.7:1)
	-- Sticker-art hues for the HUD doors only, never for panels or chrome.
	Violet = Palette.Semantic.HudViolet,
	Sky = Palette.Semantic.HudSky,
	Coral = Palette.Coral,
}

-- The secondary action's face: a lit violet, half way from the palette's Purple to its Violet (white text on it is 5.6:1).
UI.Colors.Secondary = Palette.Purple:Lerp(Palette.Violet, 0.5)
UI.Colors.Chrome = UI.Colors.Muted -- the trim of "you" menus (Customize, Emotes) and the shop

-- Neon is for game identity and for places you can walk to (decision D1).
UI.PlaceColors = { Wheel = UI.Colors.Pink, Arena = UI.Colors.Cyan, Snack = UI.Colors.Orange }

-- Each arcade game's identity colour: its bezel and cabinet glow.
-- The same table as the world's cabinet marquees (VenuePalette.GameColors).
UI.GameColors = {}
for gameType, token in Palette.GameColors do
	UI.GameColors[gameType] = Palette[token]
end

UI.Font = Enum.Font.FredokaOne
UI.BodyFont = Enum.Font.GothamMedium

function UI.make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(radius: number?): UICorner
	return UI.make("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UI.stroke(color: Color3?, thickness: number?): UIStroke
	return UI.make("UIStroke", { Color = color or UI.Colors.Border, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function UI.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return UI.make("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function UI.label(props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextColor3 = UI.Colors.Text,
		TextScaled = true,
	}
	for k, v in props do
		if k ~= "MaxTextSize" and k ~= "MinTextSize" then
			base[k] = v
		end
	end
	local label = UI.make("TextLabel", base)
	UI.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 40, MinTextSize = props.MinTextSize or Config.UIKit.MinText, Parent = label })
	return label
end

-- The look that makes a button fun to press (Daniel, 2026-11-02: "none of the buttons look fun to press"): the face is the button's
-- colour, lit from the top, with a darker thick lip along the bottom edge (a hard-edged band in the gradient, clipped by the
-- button's own corners) and a short gloss highlight under the top edge. Pressed, the lip thins as the button sinks; with a mouse it
-- brightens under the pointer; a soft pop plays when it is activated. The face colour is whatever BackgroundColor3 is, so callers
-- that recolour a button (Leave when armed) keep working.
local function candyBand(pressed: boolean): ColorSequence
	local mid = UI.Colors.White:Lerp(UI.Colors.Ink, 0.1)
	local lip = UI.Colors.White:Lerp(UI.Colors.Ink, if pressed then 0.34 else 0.5)
	local edge = if pressed then 0.92 else 0.74
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, UI.Colors.White),
		ColorSequenceKeypoint.new(edge - 0.02, mid),
		ColorSequenceKeypoint.new(edge, lip),
		ColorSequenceKeypoint.new(1, lip),
	})
end

-- Cartoon type: big rounded letters in white with a thick dark outline, so they read on any face and look embossed. A caller that
-- sets a dark text colour (OnPrimary on a coral face) gets white: the outline is what carries the contrast.
function UI.cartoonText(button: TextButton)
	local tall = button.Size.Y.Scale > 0 or button.Size.Y.Offset >= 40
	UI.make("UIStroke", {
		Name = "TextOutline",
		Color = UI.Colors.Outline,
		Thickness = if tall then 3 else 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = button,
	})
	local function whiten()
		local c = button.TextColor3
		if c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722 < 0.3 then
			button.TextColor3 = UI.Colors.White
		end
	end
	whiten()
	button:GetPropertyChangedSignal("TextColor3"):Connect(whiten)
end

-- A chunky button's lit face (the inner rim) and gloss are placed from its padding, so they must be placed again when the padding
-- changes after the button is built (WheelMenu's Odds button adds an icon and grows the left padding: its face sat 11 px right of
-- centre and 30 px narrow; verifier V2, R-0037). Reads the CURRENT padding and applies WindowLayout.rim and WindowLayout.shine.
function UI.fitFace(button: TextButton)
	local p = button:FindFirstChildOfClass("UIPadding")
	if not p then
		return
	end
	local pad = { left = p.PaddingLeft.Offset, right = p.PaddingRight.Offset, top = p.PaddingTop.Offset, bottom = p.PaddingBottom.Offset }
	local rim = button:FindFirstChild("Rim")
	if rim then
		local face = WindowLayout.rim(pad)
		rim.Position = UDim2.fromOffset(face.x, face.y)
		rim.Size = UDim2.new(1, face.w, 1, face.h)
	end
	local shine = button:FindFirstChild("Shine")
	if shine then
		local gloss = WindowLayout.shine(pad)
		shine.Position = UDim2.new(0.5, gloss.x, 0, gloss.y)
		shine.Size = UDim2.new(1, gloss.w, 0, WindowLayout.ShineHeight)
	end
end

function UI.candy(button: TextButton)
	UI.cartoonText(button)
	local gradient = UI.make("UIGradient", { Rotation = 90, Color = candyBand(false), Parent = button })
	-- UIPadding offsets its children: the gloss is placed from the real padding so it is centred on the button, not on the padded box
	-- (an icon beside the words grows the left padding; WindowLayout.shine)
	local pad = button:FindFirstChildOfClass("UIPadding")
	local gloss = WindowLayout.shine({
		left = if pad then pad.PaddingLeft.Offset else 0,
		right = if pad then pad.PaddingRight.Offset else 0,
		top = if pad then pad.PaddingTop.Offset else 0,
		bottom = if pad then pad.PaddingBottom.Offset else 0,
	})
	local shine = UI.make("Frame", {
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, gloss.x, 0, gloss.y),
		Size = UDim2.new(1, gloss.w, 0, WindowLayout.ShineHeight),
		BackgroundColor3 = UI.Colors.White,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Active = false,
		Parent = button,
	}, { UI.corner(2) })
	shine:SetAttribute("IntendedOverlap", "gloss highlight along the button's top edge")
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			gradient.Color = candyBand(true)
		end
	end)
	button.InputEnded:Connect(function()
		gradient.Color = candyBand(false)
	end)
	local resting: Color3? = nil
	button.MouseEnter:Connect(function()
		if button.Active and button.BackgroundTransparency < 1 then
			resting = button.BackgroundColor3
			button.BackgroundColor3 = button.BackgroundColor3:Lerp(UI.Colors.White, 0.14)
		end
	end)
	button.MouseLeave:Connect(function()
		if resting then
			button.BackgroundColor3 = resting
			resting = nil
		end
	end)
	button.Activated:Connect(function()
		if button.Active then
			-- required on first press: the module makes sounds, which the Lune loader has no engine for
			require(script.Parent.Sfx).play("BrickPop", 0.3, 1.2)
		end
	end)
end

function UI.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local base = {
		BackgroundColor3 = UI.Colors.Primary,
		Font = UI.Font,
		TextColor3 = UI.Colors.OnPrimary,
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props do
		if k ~= "MaxTextSize" and k ~= "Candy" then
			base[k] = v
		end
	end
	local button = UI.make("TextButton", base, { UI.corner(10) })
	UI.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 32, Parent = button })
	UI.make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = button }
	)
	if props.Candy ~= false then
		UI.candy(button)
	end
	if onClick then
		button.Activated:Connect(onClick)
	end
	return button
end

-- A centered modal panel that stays usable on phones: it fills most of a
-- small screen and caps its size on large ones.
function UI.panel(parent: Instance, name: string, maxSize: Vector2, aspect: number?): Frame
	local frame = UI.make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.88),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = parent,
	}, { UI.corner(16), UI.stroke(), UI.padding(12) })
	UI.make("UISizeConstraint", { MaxSize = maxSize, Parent = frame })
	if aspect then
		UI.make("UIAspectRatioConstraint", { AspectRatio = aspect, Parent = frame })
	end
	return frame
end

-- An item's icon on a soft rarity glow, or a rarity-coloured placeholder
-- with the kind name while the icon is missing or loading.
function UI.itemArt(item: any, rarityColor: Color3, size: number): Frame
	local art = UI.make("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = rarityColor,
		BackgroundTransparency = 0.7,
	}, { UI.corner(12) })
	local placeholder = UI.label({
		Size = UDim2.fromScale(1, 1),
		Text = Catalog.kindWord(item.kind),
		TextColor3 = UI.Colors.Text,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		MinTextSize = Config.UIKit.MinText,
		Parent = art,
	})
	if item.icon then
		local image = UI.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = item.icon, Visible = false, Parent = art })
		-- The placeholder stays until the icon has loaded, and for good if it fails.
		task.spawn(function()
			ContentProvider:PreloadAsync({ image }, function(_, status)
				if image.Parent then
					local loaded = status == Enum.AssetFetchStatus.Success
					image.Visible = loaded
					placeholder.Visible = not loaded
				end
			end)
		end)
	end
	return art
end

-- A prize tile (UI.TILE_HEIGHT tall): a rarity stroke, the item's art
-- (UI.itemArt), the name on up to 2 lines, and an optional state pill
-- ("Equipped ✓" or "Owned ✓").
UI.TILE_HEIGHT = 158 -- 22 more than it was: a perk tile shows its effect as a line under the name (Perks.markTile)

function UI.itemTile(item: any, rarityColor: Color3, pill: string?, pillGood: boolean?): Frame
	local tile = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelLight }, { UI.corner(8), UI.stroke(rarityColor, 2) })
	local art = UI.itemArt(item, rarityColor, 72)
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.new(0.5, 0, 0, 4)
	art.Parent = tile
	UI.label({
		Position = UDim2.new(0, 4, 0, 78),
		Size = UDim2.new(1, -8, 0, 34),
		Text = item.name,
		TextWrapped = true,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		Parent = tile,
	})
	if pill then
		local p = UI.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -8, 0, 20),
			BackgroundTransparency = 0,
			BackgroundColor3 = if pillGood then UI.Colors.Good else UI.Colors.Panel,
			TextColor3 = if pillGood then UI.Colors.OnGood else UI.Colors.Text,
			Text = pill,
			Font = UI.BodyFont,
			MaxTextSize = 16,
			Parent = tile,
		})
		UI.corner(8).Parent = p
	end
	return tile
end

function UI.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

-- The game UI kit -------------------------------------------------------------
-- Chunky, kid-friendly parts for game screens, shells and results. Every
-- animated helper skips its motion when reduced motion is on.

function UI.reducedMotion(): boolean
	-- Calm motion is one flag (R-0081, R-0083): the settings panel's switch (the CalmMotion attribute, true or nil, set by
	-- client/PlayerSettings) OR the device setting; the switch never turns the Roblox setting off (SettingsRules.calm). The Studio-only
	-- attribute DevReducedMotion stands in for the device setting so a check can run without it. This is the one client reader of
	-- GuiService.ReducedMotionEnabled (tests/specs/settings.spec.luau checks that).
	local player = Players.LocalPlayer
	local choice = player and player:GetAttribute(Config.Settings.CalmAttribute)
	local dev = RunService:IsStudio() and player ~= nil and player:GetAttribute("DevReducedMotion") == true
	return SettingsRules.calm(choice == true, GameFxRules.calmMotion(nil, dev, GuiService.ReducedMotionEnabled))
end

-- The device half of calm motion alone (Roblox Reduced Motion, or the Studio-only DevReducedMotion): the settings panel shows its Calm
-- motion switch on and locked ("Set by Roblox") while this is true, because the switch cannot turn it off.
function UI.deviceReducedMotion(): boolean
	local player = Players.LocalPlayer
	local dev = RunService:IsStudio() and player ~= nil and player:GetAttribute("DevReducedMotion") == true
	return GameFxRules.calmMotion(nil, dev, GuiService.ReducedMotionEnabled)
end

-- An icon from Icons: the drawn kind (DrawnIcons, tinted its colour) if the entry has one, else the uploaded image, else its glyph.
-- A drawn icon is a Frame; colour and fade it with UI.tintIcon and UI.fadeIcon, which also handle images and glyphs.
function UI.icon(name: string, size: number?): GuiObject
	local px = size or 24
	local entry = Icons[name] or Icons.help
	if entry.drawn then
		local style = entry.style
		if entry.accent then
			style = { accent = UI.Colors[entry.accent] } -- the kind's second colour, named by a token
		end
		local drawn = DrawnIcons.draw(nil, entry.drawn, px, UI.Colors[entry.color or "Text"], style)
		drawn.Name = "Icon"
		return drawn
	end
	if entry.id then
		return UI.make("ImageLabel", { Size = UDim2.fromOffset(px, px), BackgroundTransparency = 1, Image = entry.id, ImageColor3 = UI.Colors.White })
	end
	return UI.make("TextLabel", {
		Size = UDim2.fromOffset(px, px),
		BackgroundTransparency = 1,
		Text = entry.glyph,
		TextSize = math.max(px - 4, Config.UIKit.MinText),
		Font = UI.Font,
		TextColor3 = UI.Colors.Text,
	})
end

-- Colours an icon from UI.icon whatever it is made of: a drawn Frame (every bar and ring, not an outline), an image or a glyph.
function UI.tintIcon(icon: GuiObject, color: Color3)
	if icon:IsA("ImageLabel") then
		icon.ImageColor3 = color
	elseif icon:IsA("TextLabel") then
		icon.TextColor3 = color
	else
		for _, part in icon:GetDescendants() do
			if part:IsA("UIStroke") then
				part.Color = color
			elseif part:IsA("Frame") and part.BackgroundTransparency < 1 and not string.find(part.Name, "^Outline") then
				part.BackgroundColor3 = color
			end
		end
	end
end

-- Fades an icon from UI.icon (0 solid, 1 gone) the same way.
function UI.fadeIcon(icon: GuiObject, transparency: number)
	if icon:IsA("ImageLabel") then
		icon.ImageTransparency = transparency
	elseif icon:IsA("TextLabel") then
		icon.TextTransparency = transparency
	else
		for _, part in icon:GetDescendants() do
			if part:IsA("UIStroke") then
				part.Transparency = transparency
			elseif part:IsA("Frame") and part.BackgroundTransparency < 1 then
				part.BackgroundTransparency = transparency
			end
		end
	end
end

-- A key cap: the picture of a key (a letter, "RT", an arrow's triangle) on a raised violet square with a dark outline and a lip, the
-- way the bumper cars' control hint and its Exit button show a key. opts: size (px square, default 34), width (default size, for a
-- wide key), height, lime (a Lime cap with dark type, the right trigger), position, anchorPoint. Returns the cap Frame; its letter is the
-- TextLabel "Letter" (none when `text` is nil, so the caller can put an icon inside).
function UI.keyCap(parent: Instance?, text: string?, opts: { [string]: any }?): Frame
	local o = opts or {}
	local size = o.size or 34
	local w, h = o.width or size, o.height or size
	local lime = o.lime == true
	local cap = UI.make("Frame", {
		Name = "KeyCap",
		AnchorPoint = o.anchorPoint,
		Position = o.position,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = if lime then UI.Colors.Green else UI.Colors.Purple,
		BorderSizePixel = 0,
		Parent = parent,
	}, { UI.corner(math.max(7, math.floor(math.min(w, h) * 0.24))), UI.stroke(UI.Colors.Outline, 3) })
	UI.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(UI.Colors.White, UI.Colors.White:Lerp(UI.Colors.Ink, 0.28)),
		Parent = cap,
	})
	if text then
		UI.make("TextLabel", {
			Name = "Letter",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = UI.Font,
			Text = text,
			TextSize = Config.UIKit.MinText,
			TextColor3 = if lime then UI.Colors.Ink else UI.Colors.Text,
			Parent = cap,
		})
	end
	return cap
end

local ROLES = {
	primary = { bg = UI.Colors.Primary, text = UI.Colors.OnPrimary },
	secondary = { bg = UI.Colors.Secondary, text = UI.Colors.White },
	quiet = { bg = UI.Colors.Panel, text = UI.Colors.Muted, flat = true },
	destructive = { bg = UI.Colors.Badge, text = UI.Colors.White }, -- Badge, not Bad: white on Bad is 3.7:1, on Badge 5.3:1
}

-- A cartoon button: a dark outline, a lighter rim inside it, a top-light
-- gradient and a pop when pressed. opts: role (primary, secondary, quiet,
-- destructive), text, icon (drawn as an image or glyph label inside the button, left of the text, centred when
-- there is no text), size, position, anchorPoint, onClick.
function UI.chunkyButton(parent: Instance?, opts: { [string]: any }): TextButton
	local role = ROLES[opts.role or "secondary"]
	local kit = Config.UIKit
	local iconPx = 0
	if opts.icon then
		local height = if opts.size and opts.size.Y.Scale == 0 then opts.size.Y.Offset else 52
		iconPx = math.clamp(math.floor(height * 0.5 + 0.5), 20, 32)
	end
	local hasText = opts.text ~= nil and opts.text ~= ""
	local button = UI.make("TextButton", {
		AnchorPoint = opts.anchorPoint,
		Position = opts.position,
		Size = opts.size or UDim2.fromOffset(160, 52),
		BackgroundColor3 = role.bg,
		BackgroundTransparency = if role.flat then 1 else 0,
		AutoButtonColor = false,
		Font = UI.Font,
		Text = opts.text or "",
		TextColor3 = role.text,
		TextScaled = true,
		Parent = parent,
	}, { UI.corner(kit.ButtonRadius) })
	UI.make("UITextSizeConstraint", { MinTextSize = kit.MinText, MaxTextSize = opts.maxTextSize or 32, Parent = button })
	UI.make("UISizeConstraint", { MinSize = Vector2.new(kit.MinTap, kit.MinTap), Parent = button })
	local indent = if opts.icon and hasText then iconPx + WindowLayout.IconGap else 0
	local pad = { left = 10 + indent, right = 10, top = 3, bottom = 3 }
	UI.make("UIPadding", {
		PaddingLeft = UDim.new(0, pad.left),
		PaddingRight = UDim.new(0, pad.right),
		PaddingTop = UDim.new(0, pad.top),
		PaddingBottom = UDim.new(0, pad.bottom),
		Parent = button,
	})
	button:SetAttribute("Role", opts.role or "secondary")
	if opts.icon then
		-- UIPadding offsets its children too. With words the icon and the words are ONE group centred on the button: the words sit
		-- centred in the padded box (the indent makes room), and the icon goes to the group's left end (WindowLayout.iconLeft), set
		-- again whenever the words or the button change size. Without words the icon is centred in the content box.
		local icon = UI.icon(opts.icon, iconPx)
		icon.Name = "Icon"
		icon.AnchorPoint = if hasText then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5)
		icon.Position = if hasText then UDim2.new(0, -indent, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
		UI.tintIcon(icon, role.text)
		icon.Active = false
		icon.Parent = button
		if hasText then
			local function place()
				local width = button.AbsoluteSize.X
				if width > 0 and button.TextBounds.X > 0 then
					icon.Position = UDim2.new(0, WindowLayout.iconLeft(width, pad.left, iconPx, button.TextBounds.X), 0.5, 0)
				end
			end
			button:GetPropertyChangedSignal("TextBounds"):Connect(place)
			button:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		end
	end
	if not role.flat then
		UI.stroke(UI.Colors.Outline, 3).Parent = button
		UI.candy(button)
		-- The inner rim: a second, lighter outline on its own frame.
		local face = WindowLayout.rim(pad) -- 4 px inside the button on every side, whatever the padding (the icon grows the left one)
		local rim = UI.make("Frame", {
			Name = "Rim",
			Position = UDim2.fromOffset(face.x, face.y),
			Size = UDim2.new(1, face.w, 1, face.h),
			BackgroundTransparency = 1,
			Active = false,
			Parent = button,
		}, { UI.corner(kit.ButtonRadius - 4) })
		local rimStroke = UI.stroke(UI.Colors.White, 2)
		rimStroke.Transparency = 0.7
		rimStroke.Parent = rim
	else
		UI.cartoonText(button) -- a quiet button has no face, but its words are as bold as the rest
	end
	local scale = UI.make("UIScale", { Parent = button })
	local function pop(to: number, seconds: number)
		if UI.reducedMotion() or not button.Active then
			scale.Scale = 1
			return
		end
		TweenService:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = to }):Play()
	end
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pop(kit.PopScale, kit.PopDownSeconds)
		end
	end)
	button.InputEnded:Connect(function()
		pop(1, kit.PopUpSeconds)
	end)
	if opts.onClick then
		button.Activated:Connect(opts.onClick)
	end
	return button
end

-- Sets a chunky button to "default", "disabled" or "loading".
function UI.setButtonState(button: TextButton, state: string)
	assert(state == "default" or state == "disabled" or state == "loading", "unknown button state " .. tostring(state))
	local original = button:GetAttribute("Label")
	if original == nil then
		original = button.Text
		button:SetAttribute("Label", original)
	end
	local role = ROLES[button:GetAttribute("Role") or "secondary"]
	-- Loading shows the drawn spinner at the button's centre in place of the words (card d656dd; it was a text glyph and dots). The
	-- spinner is a child of the padded box, so its position undoes the padding (WindowLayout.shine does the same for the gloss).
	local spinner = button:FindFirstChild("Spinner")
	if state == "loading" then
		button.Text = ""
		if not spinner then
			local pad = button:FindFirstChildOfClass("UIPadding")
			local left = if pad then pad.PaddingLeft.Offset else 0
			local right = if pad then pad.PaddingRight.Offset else 0
			local top = if pad then pad.PaddingTop.Offset else 0
			local bottom = if pad then pad.PaddingBottom.Offset else 0
			local px = math.clamp(math.floor(button.AbsoluteSize.Y * 0.5 + 0.5), 20, 32)
			spinner = UI.icon("spinner", px)
			spinner.Name = "Spinner"
			spinner.AnchorPoint = Vector2.new(0.5, 0.5)
			spinner.Position = UDim2.new(0.5, (right - left) / 2, 0.5, (bottom - top) / 2)
			UI.tintIcon(spinner, role.text)
			spinner.Parent = button
		end
		spinner.Visible = true
	else
		button.Text = original
		if spinner then
			spinner.Visible = false
		end
	end
	local off = state ~= "default"
	local icon = button:FindFirstChild("Icon")
	if icon then
		UI.fadeIcon(icon, if state == "loading" then 1 elseif off then 0.5 else 0)
	end
	button.Active = not off
	button.TextColor3 = role.text
	button.TextTransparency = if off then 0.5 else 0
	button.BackgroundTransparency = if role.flat then 1 elseif off then 0.5 else 0
end

-- Tints a game panel's frame in the game's identity colour: the dark arcade
-- backdrop and a thick outline. This is where neon is allowed.
function UI.bezel(panel: Frame, gameType: string?): UIStroke
	local color = UI.GameColors[gameType or ""] or UI.Colors.Accent
	panel.BackgroundColor3 = UI.Colors.Ink
	local stroke = panel:FindFirstChildOfClass("UIStroke") or UI.stroke()
	stroke.Parent = panel
	stroke.Color = color
	stroke.Thickness = 4
	return stroke
end

-- The board games' wooden-table frame: warm wood and a lighter rim, in place
-- of the arcade bezel's neon.
function UI.tableBezel(panel: Frame): UIStroke
	panel.BackgroundColor3 = UI.Colors.Wood
	local stroke = panel:FindFirstChildOfClass("UIStroke") or UI.stroke()
	stroke.Parent = panel
	stroke.Color = UI.Colors.WoodRim
	stroke.Thickness = 4
	return stroke
end

-- A rounded readout: an icon and a value, for score, lives and timers.
-- Returns { frame, set(value) }.
function UI.pill(parent: Instance?, iconName: string, value: any): { frame: Frame, set: (any) -> () }
	local frame = UI.make("Frame", {
		Size = UDim2.fromOffset(0, Config.UIKit.PillHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2) })
	UI.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12), Parent = frame })
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = frame,
	})
	local icon = UI.icon(iconName, 24)
	icon.LayoutOrder = 1
	icon.Parent = frame
	local label = UI.make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = 22,
		TextColor3 = UI.Colors.Text,
		Parent = frame,
	})
	local function set(v: any)
		label.Text = if type(v) == "number" then UI.formatNumber(v) else tostring(v)
	end
	set(value)
	return { frame = frame, set = set }
end

-- A big 3-2-1-GO in the middle of `parent`, then `onDone`. Cancel it by
-- destroying the returned label.
function UI.countdown(parent: Instance, from: number, onDone: (() -> ())?): TextLabel
	local label = UI.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.4, 0.3),
		Text = "",
		TextColor3 = UI.Colors.Accent,
		MaxTextSize = 96,
		ZIndex = 20,
		Parent = parent,
	})
	UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 4, Parent = label })
	local scale = UI.make("UIScale", { Parent = label })
	task.spawn(function()
		for n = from, 0, -1 do
			if not label:IsDescendantOf(game) then
				return
			end
			label.Text = if n == 0 then "GO!" else tostring(n)
			scale.Scale = if UI.reducedMotion() then 1 else Config.UIKit.CountdownPop
			if not UI.reducedMotion() then
				TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			task.wait(if n == 0 then Config.UIKit.CountdownGoSeconds else Config.UIKit.CountdownSeconds)
		end
		if not label:IsDescendantOf(game) then
			return
		end
		label:Destroy()
		if onDone then
			onDone()
		end
	end)
	return label
end

-- The arcade kit (card KIT2): ticket stubs, push buttons, bulbs, cabinet panels, Tix.
local arcade = require(script.Parent.UIArcade)(UI)
UI.neonTrim = arcade.neonTrim
UI.bulbs = arcade.bulbs
UI.arcadeButton = arcade.arcadeButton

-- The one Close (X) button of every panel, card and banner a player can dismiss (hangout-ui-style, "Every optional surface has
-- an X"): a red round cap with the `close` icon, 44 px, at `parent`'s top-right corner (shared/CloseLayout holds the numbers), a
-- soft pop on tap like the other buttons. opts: onClick, name (default "Close"), inset (px from the corner, default
-- CloseLayout.Inset), position (overrides the corner, for a title plate). Headers beside it keep CloseLayout.reserve() free.
function UI.closeButton(parent: Instance, opts: { [string]: any }): TextButton
	local inset = opts.inset or CloseLayout.Inset
	local side = math.max(CloseLayout.size(), opts.size or 0) -- a screen that scales the stage down asks for more design px (Results)
	local button = UI.arcadeButton(parent, {
		name = opts.name or "Close",
		icon = "close",
		size = side,
		role = "danger",
		anchorPoint = Vector2.new(1, 0),
		position = opts.position or UDim2.new(1, -inset, 0, inset),
	})
	button:SetAttribute("CloseButton", true)
	button:SetAttribute("AccessibleName", CloseLayout.AccessibleName)
	UI.make("TextLabel", {
		Name = "AccessibleLabel",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = UI.BodyFont,
		Text = CloseLayout.AccessibleName,
		TextSize = Config.UIKit.MinText,
		TextColor3 = UI.Colors.White,
		TextTransparency = CloseLayout.LabelTransparency,
		Active = false,
		Parent = button,
	})
	-- The X is drawn, not typed: two crossed rounded bars centred on the cap (a font glyph centres by its metrics, not the cap's).
	local glyph = button:FindFirstChild("Icon")
	if glyph then
		glyph:Destroy()
	end
	local armLength = math.floor(side * 0.5)
	for i, angle in { 45, -45 } do
		local arm = UI.make("Frame", {
			Name = "Arm" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(armLength, 5),
			Rotation = angle,
			BackgroundColor3 = UI.Colors.White,
			BorderSizePixel = 0,
			Active = false,
			Parent = button,
		}, { UI.corner(3) })
		arm:SetAttribute("IntendedOverlap", "the two bars of the X cross by design")
	end
	button.Activated:Connect(function()
		if button.Active then
			require(script.Parent.Sfx).play("UiBack", Config.Sound.CloseVolume) -- the close sound (R-0080)
			if opts.onClick then
				opts.onClick()
			end
		end
	end)
	return button
end
UI.setArcadeEnabled = arcade.setArcadeEnabled
UI.ticketStub = arcade.ticketStub
UI.cabinetPanel = arcade.cabinetPanel
UI.mascot = arcade.mascot
UI.flyTickets = arcade.flyTickets
UI.rays = arcade.rays
UI.wheelArt = arcade.wheelArt

-- The window colour of a surface in the window family: the UI.Colors token WindowLayout.Identity names for it (Quests gold, Gift
-- magenta, Aura Battles purple, Results lime).
function UI.windowColor(surface: string): Color3
	return UI.Colors[WindowLayout.Identity[surface] or "Chrome"]
end

-- The window family's title tab: a tilted tab in `color` with the name in big outlined type, at the top-left of `parent` (the window's
-- content box, or the Results card's header row). One line, never wrapped: if the tab would end less than 8 px before the right cluster
-- (the Close and anything beside it) the title shrinks from 26 to 22, never below. opts: inset (moves it right), rightReserve (width
-- beside Close, with its gap). Returns the tab and the title label.
function UI.titleTab(parent: GuiObject, text: string, color: Color3, opts: { inset: number?, rightReserve: number? }?): (Frame, TextLabel)
	local inset = opts and opts.inset or 0
	local tab = UI.make("Frame", {
		Name = "TitleTab",
		Position = UDim2.fromOffset(WindowLayout.TitleX + inset, WindowLayout.TitleY),
		Size = UDim2.fromOffset(0, WindowLayout.TitleHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.White,
		Rotation = WindowLayout.TitleTilt,
		Parent = parent,
	}, {
		UI.corner(12),
		UI.stroke(UI.Colors.Outline, 3),
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, WindowLayout.TitlePadX), PaddingRight = UDim.new(0, WindowLayout.TitlePadX) }),
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(UI.Colors.White, 0.2), color:Lerp(UI.Colors.Ink, 0.25)) }),
	})
	local heading = UI.make("TextLabel", {
		Name = "Title",
		Size = UDim2.fromOffset(0, WindowLayout.TitleHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = text,
		TextSize = WindowLayout.TitleSize,
		TextColor3 = UI.Colors.White,
		TextWrapped = false,
		Parent = tab,
	}, { UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3 }) })
	local depth = 0
	local function fit()
		local bounds = heading.TextBounds.X
		if bounds <= 0 or parent.AbsoluteSize.X <= 0 or depth >= 2 then
			return
		end
		local size = WindowLayout.stepTitleSize(heading.TextSize, bounds, parent.AbsoluteSize.X, inset, opts and opts.rightReserve)
		if size ~= heading.TextSize then
			-- setting the size changes TextBounds, which calls fit again: the step has hysteresis so that answer is the same one, and the
			-- depth guard keeps a future change from ever reaching the engine's re-entrancy limit
			depth += 1
			heading.TextSize = size
			depth -= 1
		end
	end
	heading:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return tab, heading
end

-- THE window (card ui-window-family, requirement R-0037): Menus, Quests, Gift, Aura Battles and the Results card are all this one
-- frame: a cabinet panel (dark gradient, 3 px outline, neon trim), a tilted title tab in the window's own colour with the name in big
-- outlined type, the red Close at the top-right corner and the body 52 px under the top. The window's colour shows on the tab only
-- (and on one key button); the frame is the same everywhere. It is the screen less 8 px at each side and 16 px above and below,
-- capped at `maxSize` (WindowLayout.size), centred. opts: color (the tab and trim, default Chrome), titleInset (moves the tab right),
-- bodyTop (where the body starts), rightReserve (width of anything beside Close in the title row, with its gap), onClose (what Close
-- does; default: destroy the window). Returns the panel, the body frame and the title label (its Text can change).
function UI.window(parent: Instance, name: string, maxSize: Vector2, opts: { [string]: any }?): (Frame, Frame, TextLabel)
	local o: { [string]: any } = opts or {}
	local color = o.color or UI.Colors.Chrome
	local panel, content = UI.cabinetPanel(parent, name, maxSize, { trim = color })
	panel.Size = UDim2.new(1, -WindowLayout.MarginX * 2, 1, -WindowLayout.MarginY * 2)
	local _, heading = UI.titleTab(content, name, color, { inset = o.titleInset, rightReserve = o.rightReserve })
	UI.closeButton(content, {
		inset = 0, -- the content already sits 12 px inside the panel
		onClick = function()
			if o.onClose then
				o.onClose()
			else
				panel:Destroy()
			end
		end,
	})
	local bodyTop = o.bodyTop or WindowLayout.BodyTop
	local body = UI.make(
		"Frame",
		{ Name = "Body", Position = UDim2.fromOffset(0, bodyTop), Size = UDim2.new(1, 0, 1, -bodyTop), BackgroundTransparency = 1, Parent = content }
	)
	return panel, body, heading
end

return UI
