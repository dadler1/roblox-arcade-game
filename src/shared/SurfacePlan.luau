--!nonstrict
-- Which real material every floor, wall and column of the staged venue gets (docs/mesh-replacement-plan.md, batch 1,
-- S1 to S10; quality lesson 2026-11-03: no large surface is left in the default grey). Plain data and pure functions, so
-- Lune can test it; src/server/SurfaceDress applies it to the parts of Workspace.VenueV2.
--
-- A MaterialVariant is generated in Studio (generate_material) and lives in MaterialService, so it is in the place, not in
-- git; `SurfacePlan.Variants` names each one with the Roblox base material a part must carry for the variant to show.
-- The part's Color tints the variant's colour map, so one neutral variant serves several rooms; every tint is a
-- VenuePalette token (docs/venue-palette.md), never a raw colour. A variant's StudsPerTile is a property of the variant
-- itself, so a different tile size means a different variant: there are at most 10 (docs/arcade-redesign.md section 5).
--
-- The looks by zone (docs/venue-aesthetic-map.md): the dark Arcade family walks on carpet (tinted by the zone's own floor
-- token), the lobby on terrazzo, the diner on tile, the cafe on planks, the arena pit and the Video Alley on black rubber,
-- stage decks on stage gloss; every solid wall is one WallPanel variant tinted by the colour its builder gave it; columns
-- and pilasters are brushed metal.

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)

local SurfacePlan = {}

-- Variant name -> the base material a part carries so the variant shows, and a note. (LaneWood and StadiumTier: batch 2, VR8.)
SurfacePlan.Variants = {
	ArcadeCarpet = { base = "Carpet", note = "floors of the Arcade family, tinted per zone (exists since VR0)" },
	Terrazzo = { base = "Marble", note = "the lobby promenade" },
	DinerTile = { base = "CeramicTiles", note = "the food court" },
	CafePlanks = { base = "WoodPlanks", note = "the board cafe" },
	StageGloss = { base = "SmoothPlastic", note = "stage decks and the thrust" },
	BlackRubber = { base = "Rubber", note = "the arena pit and ramps, the Video Alley" },
	WallPanel = { base = "Plaster", note = "every solid wall, tinted by its own colour" },
	BrushedMetal = { base = "Metal", note = "columns, pilasters, the tunnel pylon" },
	LaneWood = { base = "WoodPlanks", note = "the Sports Court's floor (VR8: generated 2026-11-03)" },
	StadiumTier = { base = "Concrete", note = "the arena's seating tiers (VR8: generated 2026-11-03)" },
}
SurfacePlan.Reserved = {} -- batch 2 arrived: LaneWood and StadiumTier are variants now, and share the cap of ten
SurfacePlan.MaxVariants = 10

-- The tint of a floor: the zone's own floor token (Palette.Floors) unless listed here. A tint multiplies the variant's
-- colour map, so a light variant takes a light tint to keep its chips and tiles.
SurfacePlan.FloorVariant = {
	Lobby = "Terrazzo",
	FoodCourt = "DinerTile",
	BoardCafe = "CafePlanks",
	VideoAlley = "BlackRubber",
	MogArena = "BlackRubber",
	SportsCourt = "LaneWood",
	WestAnnex = "LaneWood", -- the annex plays like the Sports Court next door (R-0026): the same maple lanes, so a rebuilt venue matches the saved one
}
SurfacePlan.FloorTint = {
	Lobby = "Pearl",
	FoodCourt = "Lilac",
	BoardCafe = "Rosewood",
	VideoAlley = "Chain",
	MogArena = "Trim",
	SportsCourt = "RosewoodLight", -- maple under the dark look: a warm wood that still reads as a court
	WestAnnex = "RosewoodLight", -- the same tint as the Sports Court
}
SurfacePlan.GroundVariant, SurfacePlan.GroundTint = "ArcadeCarpet", "Ink"
SurfacePlan.ColumnVariant, SurfacePlan.ColumnTint = "BrushedMetal", "Chain"
SurfacePlan.StageVariant, SurfacePlan.StageTint = "StageGloss", "Pearl"
SurfacePlan.RampVariant, SurfacePlan.RampTint = "BlackRubber", "Chain"
SurfacePlan.TierVariant, SurfacePlan.TierTint = "StadiumTier", "Violet" -- a mid violet-grey: the bowl's seating tiers

-- A wall keeps the colour its builder gave it, except that the dark Wall token is lifted one step to Trim: plaster draws darker than the
-- old smooth plastic (no sheen), so Wall navy would read black; one step up keeps the violet-navy look.
SurfacePlan.WallRetint = { Wall = "Trim" }

-- The token a wall slab is tinted with, from the colour it already has (nil keeps the colour).
function SurfacePlan.wallTint(color: Color3): string?
	for from, to in SurfacePlan.WallRetint do
		if color == Palette[from] then
			return to
		end
	end
	return nil
end

-- Walls that stay as they are: low rails (metal looks), glass and the dome's translucent ring.
local function keepsLook(name: string): boolean
	return string.find(name, "Rail", 1, true) ~= nil or string.find(name, "Glass", 1, true) ~= nil or string.find(name, "DomeRing", 1, true) ~= nil
end

-- Parts the real material makes redundant, destroyed when their variant is applied: [variant] = name patterns. The lobby's hairline grout
-- parts (23) are the terrazzo's seams, and the food court's 24 checker squares are the tile's pattern.
SurfacePlan.Replaced = {
	Terrazzo = { "^Grout%d+$" },
	DinerTile = { "^Checker_%d+_%d+$" },
}

-- Does this part name belong to a plan part a variant replaces? Returns the variant, or nil.
function SurfacePlan.replacedBy(name: string): string?
	for variant, patterns in SurfacePlan.Replaced do
		for _, pattern in patterns do
			if string.match(name, pattern) then
				return variant
			end
		end
	end
	return nil
end

-- Individual parts outside the floor / wall / column families that wear a variant: [parent name][part name] = { variant, tint }.
SurfacePlan.Named = {
	Stage = { DeckPiece = { "StageGloss", "Pearl" }, Thrust = { "StageGloss", "Pearl" } }, -- the arena stage
	Bowl = { MouthRamp = { "BlackRubber", "Chain" } },
	TunnelTrench = { TrenchDown = { "BlackRubber", "Chain" }, TrenchUp = { "BlackRubber", "Chain" } },
}

local function zoneOfFloor(parentName: string): string?
	return string.match(parentName or "", "^BO_(%a+)$")
end

-- What a part gets: { variant, tint (a token name, or nil to keep the part's own colour), kind } or nil to leave it alone.
-- `name` is the part's name, `parentName` its parent's.
function SurfacePlan.classify(name: string, parentName: string?): { variant: string, tint: string?, kind: string }?
	local zone = zoneOfFloor(parentName or "")
	if zone and (name == "Floor" or name == "FloorPiece") then
		local variant = SurfacePlan.FloorVariant[zone] or "ArcadeCarpet"
		local tint = SurfacePlan.FloorTint[zone] or Palette.Floors[zone] or "Carpet"
		return { variant = variant, tint = tint, kind = "floor" }
	end
	if parentName == "Shell" and (name == "Ground" or name == "GroundPiece") then
		return { variant = SurfacePlan.GroundVariant, tint = SurfacePlan.GroundTint, kind = "ground" }
	end
	if string.sub(name, 1, 5) == "Wall_" and not keepsLook(name) then
		return { variant = "WallPanel", tint = nil, kind = "wall" }
	end
	if parentName == "Bowl" and string.match(name, "Tier%d+Piece$") then
		return { variant = SurfacePlan.TierVariant, tint = SurfacePlan.TierTint, kind = "tier" }
	end
	if parentName == "Columns" then
		return { variant = SurfacePlan.ColumnVariant, tint = SurfacePlan.ColumnTint, kind = "column" }
	end
	local named = SurfacePlan.Named[parentName or ""]
	local hit = named and named[name]
	if hit then
		return { variant = hit[1], tint = hit[2], kind = "named" }
	end
	return nil
end

-- Every variant the plan can ask for.
function SurfacePlan.variantsUsed(): { string }
	local seen, list = {}, {}
	local function add(v: string?)
		if v and not seen[v] then
			seen[v] = true
			table.insert(list, v)
		end
	end
	for _, v in SurfacePlan.FloorVariant do
		add(v)
	end
	add("ArcadeCarpet")
	add("WallPanel")
	add(SurfacePlan.GroundVariant)
	add(SurfacePlan.ColumnVariant)
	add(SurfacePlan.TierVariant)
	for _, named in SurfacePlan.Named do
		for _, hit in named do
			add(hit[1])
		end
	end
	table.sort(list)
	return list
end

-- The tunnel's pylon and pilasters (F17): parts, as plain data. Positions are layout coordinates plus a height; `at` is the
-- foot centre. Every part is a box or a cylinder standing on the floor, decor only (the original box or column keeps the
-- collision). Styles: "metal" (BrushedMetal tinted Steel), "trim" (a Trim plinth or collar), "neon" (a Magenta tube).
-- The pylon replaces the grey box Landmark_TunnelTotem (3 x 10 x 3): everything stays inside that footprint.
function SurfacePlan.pylon(x: number, z: number, y0: number, height: number): { any }
	local h = height
	local parts = {}
	local function add(name: string, shape: string, style: string, d: number, ph: number, yc: number)
		table.insert(parts, { name = name, shape = shape, style = style, x = x, z = z, y = y0 + yc, d = d, h = ph })
	end
	add("Pylon_Base", "cyl", "trim", 3.0, 0.8, 0.4)
	add("Pylon_CollarLow", "cyl", "trim", 2.5, 0.5, 1.05)
	add("Pylon_Shaft", "cyl", "metal", 2.0, h - 2.4, 1.3 + (h - 2.4) / 2)
	add("Pylon_RingLow", "cyl", "neon", 2.3, 0.3, h * 0.3)
	add("Pylon_RingHigh", "cyl", "neon", 2.3, 0.3, h * 0.65)
	add("Pylon_CollarHigh", "cyl", "trim", 2.5, 0.5, h - 1.05)
	add("Pylon_Cap", "cyl", "trim", 2.8, 0.6, h - 0.5)
	add("Pylon_Crown", "cyl", "neon", 1.6, 0.5, h - 0.25)
	return parts
end

-- A pilaster (a square column `size` wide, `height` tall): a plinth, a capital and a neon band between.
function SurfacePlan.pilaster(name: string, x: number, z: number, y0: number, size: number, height: number): { any }
	local wide = size + 1
	return {
		{ name = name .. "_Plinth", shape = "box", style = "trim", x = x, z = z, y = y0 + 0.5, d = wide, h = 1.0 },
		{ name = name .. "_Band", shape = "box", style = "neon", x = x, z = z, y = y0 + height * 0.55, d = size + 0.3, h = 0.35 },
		{ name = name .. "_Capital", shape = "box", style = "trim", x = x, z = z, y = y0 + height - 0.6, d = wide, h = 1.2 },
	}
end

-- The tunnel pieces of a layout: the totem's footprint and the two pilasters, as parts (the dresser builds them).
-- `totem` = { x, z, y0, h } (the box being replaced), pilasters = { { name, x, z, y0, size, h } }.
function SurfacePlan.tunnelParts(totem: any?, pilasters: { any }): { any }
	local parts = {}
	if totem then
		for _, p in SurfacePlan.pylon(totem.x, totem.z, totem.y0, totem.h) do
			table.insert(parts, p)
		end
	end
	for _, c in pilasters do
		for _, p in SurfacePlan.pilaster(c.name, c.x, c.z, c.y0, c.size, c.h) do
			table.insert(parts, p)
		end
	end
	return parts
end

-- The material a part style gets (for the tunnel parts).
SurfacePlan.PartStyles = {
	metal = { variant = "BrushedMetal", tint = "Chain", neon = false },
	trim = { variant = nil, tint = "Trim", neon = false },
	neon = { variant = nil, tint = "Magenta", neon = true },
}

return SurfacePlan
