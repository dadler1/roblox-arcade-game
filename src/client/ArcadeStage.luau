--!nonstrict
-- Draws the STAGE of a retro arcade screen (shared/ArcadeScenery gives the operations): the dim station interior behind the field, from
-- the retro sheets. Tiles are placed as whole sprites inside a clipping frame per region (a tile that would hang over the region's edge
-- is cut, never stretched); everything is pixelated and on the 3 px grid. Colours come from ArcadePalette.

local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local ArcadeScenery = require(game.ReplicatedStorage.Shared.ArcadeScenery)
local GameAssets = require(script.Parent.GameAssets)
local GameHud = require(script.Parent.GameHud)
local UI = require(script.Parent.UI)

local ArcadeStage = {}

local function colorOf(spec: any): Color3
	if type(spec) == "table" then
		return ArcadePalette.mix(spec[1], spec[2], spec[3])
	end
	return ArcadePalette[spec]
end

local function block(parent: Instance, color: Color3, x: number, y: number, w: number, h: number)
	return UI.make(
		"Frame",
		{ BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 1, Parent = parent }
	)
end

local function sizeOf(sheet: string, name: string): (number, number)
	local size = GameAssets.spriteSize(sheet, name) or Vector2.new(24, 24)
	return size.X, size.Y
end

-- Builds the stage of `gameType` into `parent` (a frame the size of the screen; it should clip). `field` is the field's rectangle in the
-- screen's pixels; `bands` (optional) is the marquee, deck, title and kind of ArcadeScenery's header, also in the screen's pixels. The plan (shared/ArcadeScenery.plan) skips tiles hidden under the opaque field and tiles each region with one image,
-- so a large screen makes hundreds of instances, not thousands. Returns the number of instances made.
function ArcadeStage.build(parent: Frame, gameType: string, field: any, bands: any?): number
	local plan = ArcadeScenery.plan(gameType, parent.Size.X.Offset, parent.Size.Y.Offset, field, sizeOf, bands)
	local made = 0
	for _, op in plan do
		if op.op == "rect" then
			block(parent, colorOf(op.color), op.x, op.y, op.w, op.h)
			made += 1
		elseif op.op == "text" then
			GameHud.text(parent, op.text, { x = op.x, y = op.y, w = op.w, h = op.h }, colorOf(op.color), "Center")
			made += 2
		elseif op.op == "dim" then
			local veil = block(parent, colorOf(op.color), op.x, op.y, op.w, op.h)
			veil.Name = "Veil"
			veil.BackgroundTransparency = 1 - op.alpha
			made += 1
		elseif op.op == "sprite" then
			GameHud.sprite(parent, op.sheet, op.name, { Position = UDim2.fromOffset(op.x, op.y), ZIndex = 1 })
			made += 1
		elseif op.op == "tile" then
			local region = UI.make("Frame", {
				Name = "Tiles",
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(op.x, op.y),
				Size = UDim2.fromOffset(op.w, op.h),
				ZIndex = 1,
				Parent = parent,
			})
			local tiled = GameHud.sprite(region, op.sheet, op.a, { Name = "Tiled", Position = UDim2.fromOffset(0, 0), ZIndex = 1 })
			tiled.Size = UDim2.fromOffset(op.w, op.h)
			tiled.ScaleType = Enum.ScaleType.Tile
			tiled.TileSize = UDim2.fromOffset(op.tw, op.th)
			for _, cell in op.cells do
				GameHud.sprite(region, op.sheet, op.b, { Name = "Alt", Position = UDim2.fromOffset(cell.x, cell.y), ZIndex = 1 })
			end
			made += 2 + #op.cells
		elseif op.op == "bevel" then
			local dark = ArcadePalette.mix(op.color, "Void", 0.7)
			local light = ArcadePalette.mix(op.color, "Paper", 0.3)
			block(parent, dark, op.x - 3, op.y - 3, op.w + 6, 3)
			block(parent, dark, op.x - 3, op.y, 3, op.h)
			block(parent, light, op.x - 3, op.y + op.h, op.w + 6, 3)
			block(parent, light, op.x + op.w, op.y, 3, op.h)
			made += 4
		end
	end
	return made
end

return ArcadeStage
