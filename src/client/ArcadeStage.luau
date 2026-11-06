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

-- Builds the stage of `gameType` into `parent` (a frame the size of the screen; it should clip). `field` is the field's rectangle in the
-- screen's pixels. Returns the number of instances made (the spec and the audit read it).
function ArcadeStage.build(parent: Frame, gameType: string, field: any): number
	local ops = ArcadeScenery.build(gameType, parent.Size.X.Offset, parent.Size.Y.Offset, field)
	local made = 0
	for _, op in ops do
		if op.op == "rect" then
			block(parent, colorOf(op.color), op.x, op.y, op.w, op.h)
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
			local size = GameAssets.spriteSize(op.sheet, op.a) or Vector2.new(24, 24)
			local cols, rows = math.ceil(op.w / size.X), math.ceil(op.h / size.Y)
			for j = 0, rows - 1 do
				for i = 0, cols - 1 do
					local name = if op.b and (i + j) % 2 == 1 then op.b else op.a
					GameHud.sprite(region, op.sheet, name, { Position = UDim2.fromOffset(i * size.X, j * size.Y), ZIndex = 1 })
					made += 1
				end
			end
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
