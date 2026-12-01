--!nonstrict
-- The 16 colours of the retro arcade screens (docs/ui/arcade-retro-style.md rule 7, decision D1; the same hexes as
-- scripts/art/retrolib.py, which draws every sprite). Names here are Arcade-prefixed on purpose: Plum, Steel and Sun mean
-- different colours in VenuePalette, and the venue keeps its own. Arcade screens take colours only from this table
-- (or a mix of two of its colours); a spec checks that the hexes match the art.

local ArcadePalette = {}

-- Hex strings, for the spec and for tools; the Color3 values below are built from them.
ArcadePalette.Hex = {
	Void = "#07060F",
	Night = "#15123A",
	Plum = "#2B2468",
	Blue = "#2B3BFF",
	Cyan = "#2EE6F5",
	Lime = "#4CF06A",
	Sun = "#FFE23A",
	Orange = "#FF8A1F",
	Red = "#FF2E3E",
	Pink = "#FF5FC8",
	Violet = "#9B5CFF",
	Peach = "#FFC49A",
	Paper = "#FFF4DC",
	Steel = "#8A86A8",
	Brown = "#A8541C",
	Forest = "#1E9A3C",
}

ArcadePalette.Order =
	{ "Void", "Night", "Plum", "Blue", "Cyan", "Lime", "Sun", "Orange", "Red", "Pink", "Violet", "Peach", "Paper", "Steel", "Brown", "Forest" }

-- "#RRGGBB" to a Color3 (pure arithmetic, so Lune can test it with the same code).
function ArcadePalette.fromHex(hex: string): Color3
	local r = tonumber(string.sub(hex, 2, 3), 16)
	local g = tonumber(string.sub(hex, 4, 5), 16)
	local b = tonumber(string.sub(hex, 6, 7), 16)
	return Color3.fromRGB(r, g, b)
end

for name, hex in ArcadePalette.Hex do
	ArcadePalette[name] = ArcadePalette.fromHex(hex)
end

-- The identity colour of each arcade game (the stripe on its station, the tint of its strips' lit lip), as palette names.
ArcadePalette.Identity = {
	Snake = "Lime",
	SnackDrop = "Sun",
	BasketToss = "Orange",
	RunEscape = "Violet",
	MountainRacers = "Cyan",
	BrickBuddies = "Pink",
	SpellVolley = "Red",
	FizzFloat = "Pink",
	MoleMallet = "Orange",
	BottleSplash = "Orange",
	TowerStack = "Sun",
	SnackTray = "Pink",
}

-- A palette colour mixed toward another (t = 0 is `a`): the dim of the stage, the shade of a lip.
function ArcadePalette.mix(a: string, b: string, t: number): Color3
	return ArcadePalette[a]:Lerp(ArcadePalette[b], t)
end

return ArcadePalette
