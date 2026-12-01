--!nonstrict
-- THE colour palette of the whole game: the venue (floors, walls, props, neon, signs) and the UI draw from these named
-- tokens and nothing else (docs/venue-palette.md is the authority; tests/specs/venuepalette.spec.luau enforces it).
-- Daniel, 2026-11-02: "use a more consistent color palette ... pick a consistent, good looking color palette and stick
-- to it". Neon 80s arcade at night: deep ink and violet bases, hot magenta and coral neon, a few identity colours.
--
-- Every token has a ROLE, and the role says where it may go:
--   base      large surfaces: floors, walls, ceilings, big platforms (about 60% of what you see)
--   surface   large lighter surfaces and big props: lobby floor, plaster, wood, pale props (about 30%)
--   neon      the primary accent pair and its tints: tubes, trims, bezels, small props (about 10%, never a floor)
--   identity  per-game / per-zone identity colours: cabinet marquees, sign glow, one small accent per zone
--   glow      Cyan: a thin glow line or a light only; never a floor, wall or a prop's body
--   ticket    Gold: tickets and ticket-things only
--   semantic  UI states and fixed meanings: good, bad, rarity, player sides
--   ui        UI-only neutrals (text, muted, panel strokes)
-- A new colour is added HERE and in docs/venue-palette.md first, never typed as a Color3.fromRGB in a dress or UI file.

local VenuePalette = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- name = { color, role, note }. Insertion order is the order of the doc's swatch table (VenuePalette.order).
local TOKENS = {
	-- Base: the dark side (floors, walls, ceilings, platforms) -------------------------------------------------
	{ "Ink", rgb(11, 9, 20), "base", "ceilings, the ground, the deepest boards" },
	{ "Carpet", rgb(18, 14, 34), "base", "the Arcade floor, most floors" },
	{ "Wall", rgb(26, 20, 48), "base", "walls, nested rooms' floors, sign boards" },
	{ "Body", rgb(25, 25, 40), "base", "cabinet shells, machine bodies" },
	{ "Trim", rgb(44, 36, 70), "base", "stage decks, bleachers, kiosk bases, columns" },
	{ "Plum", rgb(54, 34, 66), "base", "warm rooms: the Prize Hall floor, the Retro Corner" },
	{ "Violet", rgb(80, 62, 130), "base", "mid violet: aisle strips, low walls, risers, rugs" },
	-- Surface: light and warm surfaces ---------------------------------------------------------------------------
	{ "Lilac", rgb(218, 210, 238), "surface", "terrazzo-like floors and plaster of the daylight rooms" },
	{ "LilacDeep", rgb(180, 170, 214), "surface", "grout, chips, shaded Lilac, tile checks" },
	{ "Pearl", rgb(244, 240, 250), "surface", "white props, tile, court lines" },
	{ "Blush", rgb(240, 208, 204), "surface", "warm light plaster (cafe, food court)" },
	{ "Rosewood", rgb(124, 84, 90), "surface", "planks and furniture wood, a plum-leaning brown" },
	{ "RosewoodLight", rgb(170, 120, 108), "surface", "table tops, lighter planks" },
	{ "RosewoodDark", rgb(86, 56, 68), "surface", "legs, frames, dark wood" },
	{ "CoralDeep", rgb(200, 72, 76), "surface", "vinyl and paint (the diner's red), a surface tone of Coral" },
	{ "Steel", rgb(190, 196, 222), "surface", "chrome, brushed metal" },
	{ "Chain", rgb(80, 74, 104), "surface", "chains, cables, dark metal" },
	-- Neon: the primary pair (Magenta and Coral) and its tints ------------------------------------------------------
	{ "Magenta", rgb(255, 60, 200), "neon", "primary neon: the arcade, the entrance, the photo corner, edge strips" },
	{ "Coral", rgb(255, 112, 92), "neon", "primary neon pair: the Prize Hall, the UI primary action" },
	{ "Peach", rgb(255, 172, 112), "neon", "the warm tint of Coral: honey and peach trims" },
	{ "Pink", rgb(255, 120, 190), "neon", "the soft tint of Magenta: the photo corner's glow" },
	-- Identity: one per game or zone, small accents ---------------------------------------------------------------
	{ "Lime", rgb(80, 255, 140), "identity", "Snake, Sky Climb" },
	{ "Sun", rgb(255, 210, 60), "identity", "Snack Drop, the Board Cafe lamp, the Retro Corner" },
	{ "Purple", rgb(160, 100, 255), "identity", "Run Escape, ceiling rings, the Show Lounge" },
	{ "Orange", rgb(255, 140, 50), "identity", "Brick Buddies, Basket Toss, the Party Room" },
	-- Glow: cyan, thin lines and lights only ------------------------------------------------------------------------
	{ "Cyan", rgb(60, 230, 255), "glow", "the racers' and Bagel Tennis' identity, thin glow lines, a few lights; never a surface" },
	-- Ticket: gold ------------------------------------------------------------------------------------------------
	{ "Gold", rgb(255, 196, 64), "ticket", "tickets only, in the world and the UI" },
	{ "GoldDeep", rgb(217, 154, 30), "ticket", "the shaded half of a ticket stub" },
	-- UI neutrals (also usable in the world for text) -------------------------------------------------------------
	{ "Text", rgb(244, 240, 250), "ui", "main UI text (Pearl)" },
	{ "Mist", rgb(170, 164, 200), "ui", "muted UI text, panel strokes" },
}

-- Semantic: fixed meanings that stay as they are (documented exceptions: they may sit near a world hue, they never
-- paint a surface). Each is checked for contrast on the UI panel in the spec.
local SEMANTIC = {
	Good = rgb(90, 200, 120), -- success, done
	OnGood = rgb(10, 40, 20), -- text on Good
	Bad = rgb(230, 80, 80), -- failure, destructive
	Badge = rgb(200, 50, 60), -- a count badge (white text 5.3:1)
	SideRed = rgb(225, 55, 55), -- player sides in two-player games
	SideBlue = rgb(50, 120, 235),
	Common = rgb(170, 178, 189), -- rarity colours (Config.RarityColors)
	Rare = rgb(64, 156, 255),
	Epic = rgb(176, 92, 255),
	Legendary = rgb(255, 184, 48),
	HudSky = rgb(77, 184, 255), -- sticker art of the HUD doors (UI.Colors.Sky)
	HudViolet = rgb(154, 123, 255), -- (UI.Colors.Violet)
}

VenuePalette.Roles = { "base", "surface", "neon", "identity", "glow", "ticket", "ui" }
-- The roles that may paint a large surface (a floor, wall, ceiling, rug, platform or big prop).
VenuePalette.SurfaceRoles = { base = true, surface = true }

VenuePalette.order = {}
VenuePalette.roles = {} -- name -> role
VenuePalette.notes = {} -- name -> note
for _, t in TOKENS do
	VenuePalette[t[1]] = t[2]
	VenuePalette.roles[t[1]] = t[3]
	VenuePalette.notes[t[1]] = t[4]
	table.insert(VenuePalette.order, t[1])
end
VenuePalette.Semantic = SEMANTIC

-- The colour of a token name (a palette token only), or nil.
function VenuePalette.color(name: string): Color3?
	if VenuePalette.roles[name] then
		return VenuePalette[name]
	end
	return nil
end

function VenuePalette.roleOf(name: string): string?
	return VenuePalette.roles[name]
end

function VenuePalette.isSurface(name: string): boolean
	return VenuePalette.SurfaceRoles[VenuePalette.roles[name] or ""] == true
end

-- "#RRGGBB" of a colour.
function VenuePalette.hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function channel(v: number): number
	return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
end

function VenuePalette.luminance(c: Color3): number
	return 0.2126 * channel(c.R) + 0.7152 * channel(c.G) + 0.0722 * channel(c.B)
end

-- WCAG contrast ratio of two colours (1 to 21).
function VenuePalette.contrast(a: Color3, b: Color3): number
	local la, lb = VenuePalette.luminance(a), VenuePalette.luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

-- Where each part of the venue gets its colour (token names; VenueV2 and the dress files resolve them). Large
-- surfaces take base or surface tokens only (the spec checks every value here).
VenuePalette.Floors = {
	Lobby = "Lilac",
	Arcade = "Carpet",
	EntranceTunnel = "Wall",
	EntrancePlaza = "Wall",
	Raceway = "Wall",
	PhotoRest = "Wall",
	PrizeHall = "Plum",
	SportsCourt = "Trim",
	RetroCorner = "Plum",
	Backstage = "Carpet",
	PartyRoom = "Wall",
	VideoAlley = "Ink",
	MogArena = "Trim",
	BoardCafe = "Rosewood",
	FoodCourt = "Lilac",
	WestAnnex = "Trim", -- R-0026: the Sports Court's floor
	ShowLounge = "Wall", -- sealed: plain, like the Back Hall
	JamRooms = "Wall",
	BackHall = "Wall",
	SkyClimb = "Carpet",
}
VenuePalette.Surfaces = {
	Ground = "Ink", -- the ground under everything
	Wall = "Wall", -- every solid wall
	LowWall = "Violet", -- planter walls, rails, low edges
	Ceiling = "Ink",
	Aisle = "Violet", -- the aisle strips that show where to walk
	Column = "Trim",
	Riser = "Trim", -- steps, ramps, decks
	Glass = "Violet", -- tinted glass (drawn with transparency)
	Seat = "Trim", -- an undressed station's seats
	Station = "Body", -- an undressed station's shell
	Spawn = "Lilac",
}

-- The zone's identity (landmark and accent) colour token, for the blockout's landmarks and the zone's small accent.
VenuePalette.ZoneAccents = {
	Lobby = "Magenta",
	Arcade = "Magenta",
	EntrancePlaza = "Magenta",
	EntranceTunnel = "Magenta",
	PrizeHall = "Coral",
	PhotoRest = "Pink",
	SportsCourt = "Orange",
	VideoAlley = "Purple",
	RetroCorner = "Sun",
	PartyRoom = "Orange",
	Backstage = "Violet",
	MogArena = "Magenta",
	BoardCafe = "Sun",
	FoodCourt = "CoralDeep",
	WestAnnex = "Orange", -- the Sports Court's accent
	ShowLounge = "Trim", -- sealed: the Back Hall's
	JamRooms = "Trim",
	BackHall = "Trim",
	SkyClimb = "Lime",
	Raceway = "Violet", -- the gantry stand-in (the racers' cyan stays a thin glow on their cabinets)
}

-- Each arcade game's identity colour (token names): its cabinet marquee, sign glow and the UI's bezel. One table for the
-- world and the UI, so a game wears one colour everywhere.
VenuePalette.GameColors = {
	Snake = "Lime",
	SnackDrop = "Sun",
	RunEscape = "Purple",
	BrickBuddies = "Orange",
	BasketToss = "Orange",
	MountainRacers = "Cyan", -- the racers keep cyan: their identity glow, a thin marquee line
	SpellVolley = "Coral",
	MoleMallet = "Orange", -- R-0073: the dirt and the hard hats
	BottleSplash = "Orange", -- R-0073: the Sports Court accent (Basket Toss wears it too)
	TowerStack = "Sun", -- R-0073: the Retro Corner accent (Snack Drop wears it too)
	SnackTray = "Pink", -- R-0073: the Party Room trim (orange for the Sides player, magenta for the Ends player)
	FizzFloat = "Pink", -- decision D6 (R-0027): Magenta is the Arcade and Lobby zone colour, so the bank wears Pink
}

-- The UI's colours, each one a token of this palette (src/client/UI.luau reads this table; docs/venue-palette.md, "UI").
VenuePalette.UI = {
	Panel = "Wall", -- panel and modal background
	PanelLight = "Trim", -- cards, rows, secondary buttons
	Border = "Violet", -- panel and card strokes
	Text = "Text", -- main text
	Muted = "Mist", -- secondary and disabled text
	Primary = "Coral", -- the primary action
	OnPrimary = "Ink", -- text on Primary
	Ticket = "Gold", -- tickets and rewards
	Frame = "Magenta", -- brand frames and highlights
	Ink = "Ink", -- game-screen backdrop, dark outlines
}

return VenuePalette
