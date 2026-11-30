--!nonstrict
-- The "Adds aura" badge on a Customize tile (card aura-battles P4, AC27). Mounted from Menus.openCustomize only (tests/specs/aurahint.spec
-- keeps it there): a tile that holds a Pet, Hat or Back says a worn item adds aura, lit while the item is worn. Items with a perk already use
-- the caption row for the perk line, so their badge is the flame alone at the art's bottom right corner.

local Shared = game.ReplicatedStorage.Shared
local AuraHint = require(Shared.AuraHint)
local Config = require(Shared.Config)
local UI = require(script.Parent.UI)

local AuraHintBadge = {}

local FLAME = 22 -- px: the flame token on a perk tile
local ROW_HEIGHT = 20 -- the caption row, the same height as the perk line

-- Adds the badge to a tile from UI.itemTile. `worn`: the item is worn now (lit: the cyan of the aura plate; otherwise muted). An owned pet
-- that is not worn gets AuraHint.LabelOwned (R-0067: the collection bonus); the words differ, so colour is not the only signal.
-- `hasPerkLine`: the tile already shows a perk line in the caption row (Perks.markTile).
function AuraHintBadge.markTile(tile: Frame, item: any, worn: boolean, hasPerkLine: boolean)
	local label = AuraHint.labelFor(item, worn)
	if not label then
		return
	end
	local color = if worn then UI.Colors.Cyan else UI.Colors.Muted
	if hasPerkLine then
		local token = UI.make("Frame", {
			Name = "AuraHint",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 36 - FLAME / 2 + 2, 0, 4 + 72 - FLAME / 2 + 2), -- the art is 72 wide, centred, from y 4: its bottom right corner
			Size = UDim2.fromOffset(FLAME, FLAME),
			BackgroundColor3 = UI.Colors.Panel,
			BorderSizePixel = 0,
			Active = false,
			Parent = tile,
		}, { UI.corner(FLAME / 2), UI.stroke(color, 2) })
		token:SetAttribute("Label", label)
		local flame = UI.icon("flame", FLAME - 8)
		flame.AnchorPoint = Vector2.new(0.5, 0.5)
		flame.Position = UDim2.fromScale(0.5, 0.5)
		flame.Parent = token
		UI.tintIcon(flame, color)
		return
	end
	local row = UI.make("Frame", {
		Name = "AuraHint",
		Position = UDim2.fromOffset(4, 112), -- the perk line's row (UI.itemTile: the name ends at y 112, the pill starts at y 134)
		Size = UDim2.new(1, -8, 0, ROW_HEIGHT),
		BackgroundTransparency = 1,
		Active = false,
		Parent = tile,
	})
	row:SetAttribute("Label", label)
	local flame = UI.icon("flame", ROW_HEIGHT - 2)
	flame.AnchorPoint = Vector2.new(0, 0.5)
	flame.Position = UDim2.new(0, 0, 0.5, 0)
	flame.Parent = row
	UI.tintIcon(flame, color)
	UI.label({
		Name = "Text",
		Position = UDim2.fromOffset(ROW_HEIGHT + 2, 0),
		Size = UDim2.new(1, -(ROW_HEIGHT + 2), 1, 0),
		Text = label,
		Font = UI.BodyFont,
		TextColor3 = color,
		TextScaled = false,
		TextSize = Config.UIKit.MinText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
end

return AuraHintBadge
