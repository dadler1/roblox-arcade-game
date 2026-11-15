--!nonstrict
-- Builds the image art of the game screens from GameAssets (card games-ui-overhaul, art decision of 2026-11-04). One call makes a
-- sprite, a framed field, a plate or a particle burst, so no game draws its own copy: sprites are ImageLabels cut from the sheets,
-- frames are 9-sliced images tinted with the game's identity colour, and a missing image (not uploaded yet) becomes a plain
-- coloured stand-in of the same size so the screen still plays. Motion goes through GameFx (reduced motion, flash limit).

local DrawnSprites = require(script.Parent.DrawnSprites)
local GameAssets = require(script.Parent.GameAssets)
local GameFx = require(script.Parent.GameFx)
local UI = require(script.Parent.UI)

local GameArt = {}

-- A sprite from a sheet. props: Size, Position, AnchorPoint, Rotation, ZIndex, Name, ImageColor3, Parent, Visible. `fallback` is the
-- stand-in colour (default Violet). Returns the ImageLabel.
function GameArt.sprite(parent: Instance?, sheet: string, name: string, props: { [string]: any }?): ImageLabel
	local label = UI.make("ImageLabel", {
		Name = (props and props.Name) or name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ScaleType = Enum.ScaleType.Stretch,
	})
	for key, value in (props or {} :: { [string]: any }) do
		if key ~= "fallback" then
			label[key] = value
		end
	end
	GameArt.setSprite(label, sheet, name, props and props.fallback)
	label.Parent = parent
	return label
end

-- A sprite of a sheet drawn in code (a `drawn` sheet of GameAssetData, pixels from DrawnSprites): a Frame of crisp rects. props: ap (px
-- per art pixel, default 3), remap (letter -> letter or Color3), Position, AnchorPoint, ZIndex, Name.
function GameArt.drawn(parent: Instance?, sheet: string, name: string, props: { [string]: any }?): Frame
	return DrawnSprites.draw(parent, sheet, name, props)
end

-- Points an existing ImageLabel at another sprite (a piece becoming a king, a runner changing pose).
function GameArt.setSprite(label: ImageLabel, sheet: string, name: string, fallback: Color3?)
	local sprite = GameAssets.sprite(sheet, name)
	if sprite then
		label.Image = sprite.image
		label.ImageRectOffset = sprite.offset
		label.ImageRectSize = sprite.size
		label.BackgroundTransparency = 1
	else
		label.Image = ""
		label.BackgroundTransparency = 0.35
		label.BackgroundColor3 = fallback or UI.Colors.Border -- Violet: the stand-in for an image that is missing
		if not label:FindFirstChildOfClass("UICorner") then
			UI.corner(8).Parent = label
		end
	end
end

-- A 9-sliced picture from the whole-image list (frames, plates, pits). props as for sprite, plus `scale` (SliceScale, default 1) and
-- `tint` (ImageColor3).
function GameArt.nine(parent: Instance?, name: string, props: { [string]: any }?): ImageLabel
	local label = UI.make("ImageLabel", { Name = (props and props.Name) or name, BackgroundTransparency = 1, BorderSizePixel = 0, Active = false })
	for key, value in (props or {} :: { [string]: any }) do
		if key == "tint" then
			label.ImageColor3 = value
		elseif key == "scale" then
			label.SliceScale = value
		elseif key ~= "fallback" then
			label[key] = value
		end
	end
	local picture = GameAssets.image(name)
	if picture then
		label.Image = picture.image
		if picture.slice then
			label.ScaleType = Enum.ScaleType.Slice
			label.SliceCenter = picture.slice
		end
	end
	label.Parent = parent
	return label
end

-- The cabinet round a Play rectangle: dark plastic bezel with its inner shadow, and a neon line in the game's identity colour
-- (arcade games, tint = identity), or a wood band (cafe games, wood = true). The frame is a surround drawn outside `play`, so the
-- Play rectangle stays the window and nothing of the field is covered. Returns the frame (a declared layer: it overlaps the rails'
-- gap on purpose).
function GameArt.cabinet(panel: Frame, play: GuiObject, opts: { tint: Color3?, wood: boolean? }): Frame
	local holder = UI.make("Frame", {
		Name = "CabinetFrame",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = play.ZIndex,
		Parent = panel,
	})
	local inset = 7 -- the surround's thickness at SliceScale 0.5 (14 px of the 96 px art)
	local function place()
		holder.Position = UDim2.fromOffset(play.Position.X.Offset - inset, play.Position.Y.Offset - inset)
		holder.Size = UDim2.fromOffset(play.Size.X.Offset + inset * 2, play.Size.Y.Offset + inset * 2)
	end
	place()
	holder:SetAttribute("IntendedOverlap", "cabinet surround beside the rails")
	if opts.wood then
		GameArt.nine(holder, "woodBand", { Size = UDim2.fromScale(1, 1), scale = 0.5, ZIndex = 1 })
	else
		GameArt.nine(holder, "bezelPlastic", { Size = UDim2.fromScale(1, 1), scale = 0.5, ZIndex = 1 })
		if opts.tint then
			GameArt.nine(holder, "bezelNeon", { Size = UDim2.fromScale(1, 1), scale = 0.5, tint = opts.tint, ZIndex = 2 })
		end
	end
	return holder
end

-- A rail's dark plastic skin behind the cards and buttons (phone landscape). Fills `rail`.
function GameArt.railSkin(rail: GuiObject): ImageLabel
	return GameArt.nine(rail, "railSkin", { Size = UDim2.fromScale(1, 1), scale = 0.6, ZIndex = 1, Name = "RailSkin" })
end

-- A burst of `count` shards from (x, y) in `field` (offsets), flying out and fading in 0.45 s. With reduced motion nothing is made.
-- `sprites` are names from the common sheet (shardWhite, shardCoral, shardSun, shardCyan, spark). Pooled by the caller's count.
function GameArt.burst(field: GuiObject, x: number, y: number, sprites: { string }?, count: number?, size: number?)
	if UI.reducedMotion() then
		return
	end
	local names = sprites or { "shardSun", "shardCoral", "spark" }
	local n = count or 8
	local px = size or 16
	for i = 1, n do
		local angle = (i / n) * math.pi * 2 + math.random() * 0.5
		local dist = px * (2.2 + math.random() * 1.6)
		local shard = GameArt.sprite(field, "common", names[(i - 1) % #names + 1], {
			Size = UDim2.fromOffset(px, px),
			Position = UDim2.fromOffset(x, y),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.random(0, 360),
			ZIndex = 20,
		})
		shard:SetAttribute("IntendedOverlap", "burst particles over the play area")
		GameFx.tween(shard, 0.45, {
			Position = UDim2.fromOffset(x + math.cos(angle) * dist, y + math.sin(angle) * dist),
			ImageTransparency = 1,
			Size = UDim2.fromOffset(px * 0.4, px * 0.4),
			Rotation = shard.Rotation + 120,
		})
		task.delay(0.5, function()
			shard:Destroy()
		end)
	end
end

-- A score pop: "+N" in outlined type rising 24 px and fading in 0.6 s at (x, y) in `field`. With reduced motion it shows for 0.6 s in place.
function GameArt.scorePop(field: GuiObject, text: string, x: number, y: number, color: Color3?, size: number?)
	local label = UI.label({
		Name = "ScorePop",
		Size = UDim2.fromOffset(120, 32),
		Position = UDim2.fromOffset(x, y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = text,
		TextColor3 = color or UI.Colors.White,
		MaxTextSize = size or 26,
		MinTextSize = 16,
		ZIndex = 21,
		Parent = field,
	})
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = UI.Colors.Ink
	label:SetAttribute("IntendedOverlap", "score pop over the play area")
	GameFx.tween(label, 0.6, { Position = UDim2.fromOffset(x, y - 24), TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(0.65, function()
		label:Destroy()
	end)
end

return GameArt
