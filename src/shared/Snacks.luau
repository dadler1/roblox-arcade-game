--!nonstrict
-- Snack bar menu. Prices are in tickets. Each item is a hand-held tool that
-- can be eaten or drunk from `uses` times. Snacks are just for fun and give
-- no gameplay advantage.
--
-- `parts` builds the held model: the first entry is the handle; the rest are
-- welded to it at `offset` (studs, relative to the handle).

export type SnackPart = { size: Vector3, offset: Vector3?, color: Color3, material: Enum.Material?, shape: Enum.PartType? }
export type Snack = {
	id: string,
	name: string,
	icon: string, -- a drawn icon kind (client/DrawnIcons: fries, corn, pizza, bagel, slush, pretzel, cola); one kind per snack; the menu draws it, no emoji
	price: number,
	uses: number,
	kind: string, -- "food" or "drink"
	parts: { SnackPart },
}

local RED = Color3.fromRGB(210, 50, 50)
local GOLD = Color3.fromRGB(240, 190, 60)

local Snacks: { Snack } = {
	{
		id = "CheesyDiceFries",
		name = "Cheesy Dice Fries",
		icon = "fries",
		price = 8,
		uses = 8,
		kind = "food",
		parts = {
			{ size = Vector3.new(0.9, 0.8, 0.6), color = RED },
			{ size = Vector3.new(0.7, 0.5, 0.45), offset = Vector3.new(0, 0.6, 0), color = GOLD, material = Enum.Material.Sand },
			{ size = Vector3.new(0.25, 0.25, 0.25), offset = Vector3.new(0.15, 0.9, 0), color = Color3.fromRGB(255, 220, 90) },
		},
	},
	{
		id = "CheckmateNachos",
		name = "Checkmate Nachos",
		icon = "corn",
		price = 10,
		uses = 10,
		kind = "food",
		parts = {
			{ size = Vector3.new(1.2, 0.25, 1), color = Color3.fromRGB(30, 30, 30) },
			{ size = Vector3.new(1, 0.35, 0.8), offset = Vector3.new(0, 0.25, 0), color = Color3.fromRGB(235, 180, 60), material = Enum.Material.Sand },
			{ size = Vector3.new(0.7, 0.15, 0.5), offset = Vector3.new(0, 0.45, 0), color = Color3.fromRGB(255, 200, 40) },
		},
	},
	{
		id = "PixelPizza",
		name = "Pixel Pizza",
		icon = "pizza",
		price = 12,
		uses = 10,
		kind = "food",
		parts = {
			{ size = Vector3.new(1.2, 0.15, 1.2), color = Color3.fromRGB(230, 170, 90) },
			{ size = Vector3.new(1, 0.08, 1), offset = Vector3.new(0, 0.1, 0), color = Color3.fromRGB(255, 210, 90) },
			{ size = Vector3.new(0.25, 0.08, 0.25), offset = Vector3.new(0.25, 0.16, 0.2), color = RED },
			{ size = Vector3.new(0.25, 0.08, 0.25), offset = Vector3.new(-0.3, 0.16, -0.15), color = RED },
		},
	},
	{
		id = "BagelBites",
		name = "Bagel Bites",
		icon = "bagel",
		price = 6,
		uses = 6,
		kind = "food",
		parts = {
			{ size = Vector3.new(0.35, 0.8, 0.8), color = Color3.fromRGB(214, 150, 74), shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.36, 0.3, 0.3), color = Color3.fromRGB(110, 70, 36), shape = Enum.PartType.Cylinder },
		},
	},
	{
		id = "RainbowSlush",
		name = "Rainbow Slush",
		icon = "slush",
		price = 5,
		uses = 6,
		kind = "drink",
		parts = {
			{ size = Vector3.new(1.1, 0.6, 0.6), color = Color3.fromRGB(240, 240, 255), material = Enum.Material.Glass, shape = Enum.PartType.Cylinder },
			{
				size = Vector3.new(0.3, 0.55, 0.55),
				offset = Vector3.new(0, 0.6, 0),
				color = Color3.fromRGB(255, 90, 150),
				material = Enum.Material.Neon,
				shape = Enum.PartType.Ball,
			},
			{ size = Vector3.new(0.08, 0.6, 0.08), offset = Vector3.new(0.1, 0.8, 0), color = Color3.fromRGB(80, 200, 255) },
		},
	},
	{
		id = "TicketTwisterPretzel",
		name = "Ticket Twister Pretzel",
		icon = "pretzel",
		price = 7,
		uses = 7,
		kind = "food",
		parts = {
			{ size = Vector3.new(0.25, 1, 1), color = Color3.fromRGB(150, 90, 40), shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.27, 0.4, 0.4), color = Color3.fromRGB(80, 50, 25), shape = Enum.PartType.Cylinder },
		},
	},
	{
		id = "FizzyCola",
		name = "Fizzy Cola",
		icon = "cola",
		price = 5,
		uses = 8,
		kind = "drink",
		parts = {
			{ size = Vector3.new(1, 0.55, 0.55), color = RED, shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.1, 0.56, 0.56), offset = Vector3.new(0, 0.5, 0), color = Color3.new(1, 1, 1), shape = Enum.PartType.Cylinder },
			{ size = Vector3.new(0.08, 0.5, 0.08), offset = Vector3.new(0.1, 0.75, 0), color = Color3.new(1, 1, 1) },
		},
	},
}

local byId: { [string]: Snack } = {}
for _, snack in Snacks do
	byId[snack.id] = snack
end

return {
	list = Snacks,
	get = function(id: string): Snack?
		return byId[id]
	end,
}
