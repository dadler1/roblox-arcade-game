--!nonstrict
-- The rarity gems of the Pet Book (card pet-book, docs/ui/pet-book.md): a circle (Common), a diamond (Rare), a hexagon (Epic) and a
-- star (Legendary), drawn from plain Frames so the shape says the tier and colour never carries it alone. Few parts, because a card
-- has at most Config.PetBook.InstancesPerCard instances: circle 2, diamond 1, hexagon 3, star 2. The parts of one gem overlap on
-- purpose and are marked. Its own tiny constructor, like DrawnIcons: it must not require UI.

local PetBookGems = {}

-- How many instances a gem of this tier adds (a spec compares it with the budget).
PetBookGems.Parts = { Common = 2, Rare = 1, Epic = 3, Legendary = 2 }

local OVERLAP = "gem parts: the rarity shape's own pieces, on the art's corner"

local function part(parent: Instance, cx: number, cy: number, w: number, h: number, rotation: number, color: Color3, round: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "GemPart"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(cx, cy)
	frame.Size = UDim2.fromOffset(w, h)
	frame.Rotation = rotation
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Active = false
	frame:SetAttribute("IntendedOverlap", OVERLAP)
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- Draws the gem of `rarity` centred on (cx, cy) in `parent`, `size` px across, in `color`. Returns the first part.
function PetBookGems.draw(parent: Instance, rarity: string, cx: number, cy: number, size: number, color: Color3): Frame
	if rarity == "Rare" then
		local side = size * 0.72
		return part(parent, cx, cy, side, side, 45, color)
	elseif rarity == "Epic" then
		local h = size * 0.6
		local first = part(parent, cx, cy, size, h, 0, color)
		part(parent, cx, cy, size, h, 60, color)
		part(parent, cx, cy, size, h, 120, color)
		return first
	elseif rarity == "Legendary" then
		local side = size * 0.66
		local first = part(parent, cx, cy, side, side, 0, color)
		part(parent, cx, cy, side, side, 45, color)
		return first
	end
	return part(parent, cx, cy, size * 0.9, size * 0.9, 0, color, true) -- Common, and anything unknown: a circle
end

return PetBookGems
