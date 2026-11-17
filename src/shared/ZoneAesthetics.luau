--!nonstrict
-- Which part of the venue gets which look (docs/venue-aesthetic-map.md is the authority; read it first). Pure data
-- plus tiny lookups, no instances, so Lune can test it and a builder, a sign dresser or a zone-grade script can ask
-- "what does this zone look like?" instead of choosing for itself.
--
--   Subs    the 15 sub-aesthetics: name, family, sign theme ("neon", or the reserved "cream": SignStyle's names), identity
--           colour (`accent`), palette token names (identity colour first), warmth hint, and a short mood
--   Rooms   rooms inside a zone with a look of their own (the bumper rink): { zone, sub, grade }
--   Zones   every zone of VenueLayout.get("redesign").zones -> { sub, grade }; `grade` is the VenueLayout grade name
--           (the EntrancePlaza has no grade entry of its own and stays "dark" like the Arcade)
--   Tokens  the palette token names a sub may use: the VenueStyle keys, the redesign's tokens (docs/arcade-redesign.md
--           section 2) and the Prize Hall's warm tokens (PrizeHallDress, SignStyle.Accents). Names only, no colours
--
-- A builder asks ZoneAesthetics.signThemeFor(zoneName) for the plate theme: "neon" in every zone. The "cream" theme
-- is RESERVED: SignStyle keeps the code, no zone uses it (Daniel, 2026-11-02: the Prize Hall is dimmed to match the
-- arcade and no other room gets cream). Keep this file, the tables in the doc and tests/specs/zoneaesthetics.spec.luau
-- in step.

local VenuePalette = require(script.Parent.VenuePalette)

local ZoneAesthetics = {}

-- The sign themes that exist (SignStyle.colors takes "neon" or "cream"). "cream" is reserved: no sub-aesthetic uses it.
ZoneAesthetics.SignThemes = { "neon", "cream" }
ZoneAesthetics.ReservedThemes = { "cream" }

-- The palette token names a sub may use: exactly the names of VenuePalette (docs/venue-palette.md), one palette for the
-- whole venue and the UI. Cyan is a glow only: it may sit in a palette as a thin line or light, never as a surface.
ZoneAesthetics.Tokens = {
	Palette = VenuePalette.order,
}

ZoneAesthetics.Subs = {
	arcadeNeon = {
		name = "Arcade Neon",
		family = "night",
		mood = "electric, busy, night-time energy",
		signTheme = "neon",
		accent = "Magenta",
		palette = { "Magenta", "Purple", "Peach", "Carpet", "Wall", "Body", "Trim", "Ink" },
		warmth = "cool",
	},
	retroCrt = {
		name = "Retro CRT Corner",
		family = "night",
		mood = "cosy, low, nostalgic",
		signTheme = "neon",
		accent = "Sun",
		palette = { "Sun", "Orange", "Plum", "Carpet", "Rosewood" },
		warmth = "warm",
	},
	videoAlley = {
		name = "Video Alley",
		family = "night",
		mood = "dark, cyber, black-light",
		signTheme = "neon",
		accent = "Purple",
		palette = { "Purple", "Lime", "Magenta", "Ink", "Carpet" },
		warmth = "cool",
	},
	partyBay = {
		name = "Party Room",
		family = "night",
		mood = "open, glowing, festive",
		signTheme = "neon",
		accent = "Orange",
		palette = { "Orange", "Sun", "Magenta", "Lime", "Wall" }, -- Lime: the fourth ball colour of the ball pit (R-0045, D3)
		warmth = "warm",
	},
	photoPop = {
		name = "Photo corner",
		family = "night",
		mood = "pop, selfie-ready, hot-pink neon on dark",
		signTheme = "neon",
		accent = "Magenta",
		palette = { "Magenta", "Pink", "Purple", "Carpet", "Wall", "Ink" },
		warmth = "neutral",
	},
	raceway = {
		name = "Raceway",
		family = "night",
		mood = "fast, sharp, competitive",
		signTheme = "neon",
		accent = "Cyan",
		palette = { "Cyan", "Ink", "Pearl", "Magenta", "Wall" },
		warmth = "cool",
	},
	sportsCourt = {
		name = "Sports Court",
		family = "night",
		mood = "clean, bright, athletic",
		signTheme = "neon",
		accent = "Orange",
		palette = { "Orange", "Pearl", "Sun", "Trim", "Wall" },
		warmth = "cool",
	},
	prizeHall = {
		name = "Prize Hall",
		family = "night",
		mood = "warm neon, rewarding, spotlit prizes, a destination",
		signTheme = "neon",
		accent = "Coral",
		palette = { "Coral", "Peach", "Pink", "Plum", "Carpet", "Wall", "Trim", "Ink", "Rosewood" },
		warmth = "warm",
	},
	boardCafe = {
		name = "Board Cafe",
		family = "daylight",
		mood = "cosy, unhurried, lamp-lit",
		signTheme = "neon",
		accent = "Sun",
		palette = { "Sun", "Rosewood", "RosewoodLight", "Blush", "Wall" },
		warmth = "warm",
	},
	diner = {
		name = "Food Court and Snack Bar",
		family = "daylight",
		mood = "retro diner, sweet, bright",
		signTheme = "neon",
		accent = "Coral",
		palette = { "Coral", "CoralDeep", "Pearl", "Lilac", "Violet", "Peach" },
		warmth = "warm",
	},
	skyClimb = {
		name = "Sky Climb",
		family = "night",
		mood = "high, cool, night sky",
		signTheme = "neon",
		accent = "Lime",
		palette = { "Lime", "Purple", "Wall", "Ink", "Pearl" },
		warmth = "cool",
	},
	bumperRink = {
		name = "Bumper Rink",
		family = "night",
		mood = "chunky, bouncy, friendly neon: a toy rink for friends",
		signTheme = "neon",
		accent = "Lime",
		palette = { "Lime", "Steel", "Ink", "Wall", "Purple", "Magenta", "Orange", "Sun", "Pink", "Pearl" },
		warmth = "cool",
	},
	backHall = {
		name = "Back Hall",
		family = "night",
		mood = "utility, dim, plain",
		signTheme = "neon",
		accent = "Trim",
		palette = { "Wall", "Trim", "Ink" },
		warmth = "neutral",
	},
	lobby = {
		name = "Lobby promenade",
		family = "daylight",
		mood = "welcoming, first impression, mall at dusk",
		signTheme = "neon",
		accent = "Magenta",
		palette = { "Magenta", "Lilac", "LilacDeep", "Pearl", "Violet", "Wall" },
		warmth = "neutral",
	},
	mogStage = {
		name = "Aura Arena and Backstage",
		family = "night",
		mood = "film set, spectacle, spotlit",
		signTheme = "neon",
		accent = "Magenta",
		palette = { "Magenta", "Purple", "Ink", "Trim", "Cyan" },
		warmth = "cool",
	},
}

-- Every zone of the redesign layout. `grade` is the zone-grade name in VenueLayout (docs/venue-layout-v2.md section 10).
ZoneAesthetics.Zones = {
	Lobby = { sub = "lobby", grade = "neutral" },
	Arcade = { sub = "arcadeNeon", grade = "dark" },
	EntranceTunnel = { sub = "arcadeNeon", grade = "magenta" },
	EntrancePlaza = { sub = "arcadeNeon", grade = "dark" },
	Raceway = { sub = "raceway", grade = "racingBlue" },
	PhotoRest = { sub = "photoPop", grade = "darkPink" },
	PrizeHall = { sub = "prizeHall", grade = "darkWarm" },
	SportsCourt = { sub = "sportsCourt", grade = "cyan" },
	RetroCorner = { sub = "retroCrt", grade = "sunYellow" },
	Backstage = { sub = "mogStage", grade = "dim" },
	PartyRoom = { sub = "partyBay", grade = "orange" },
	VideoAlley = { sub = "videoAlley", grade = "blackLight" },
	MogArena = { sub = "mogStage", grade = "keySpots" },
	BoardCafe = { sub = "boardCafe", grade = "warm" },
	FoodCourt = { sub = "diner", grade = "warm" },
	-- R-0026: the old lounge's east half is the arcade annex, in the Sports Court's look; the west part and the Jam Rooms are sealed (they
	-- keep their zone names, as SpellVolley and SkyClimb keep theirs) and wear the Back Hall's plain look
	WestAnnex = { sub = "sportsCourt", grade = "cyan" },
	ShowLounge = { sub = "backHall", grade = "none" },
	JamRooms = { sub = "backHall", grade = "none" },
	BackHall = { sub = "backHall", grade = "none" },
	SkyClimb = { sub = "skyClimb", grade = "coolGreen" },
}

-- Places outside the venue's layout that still wear one of its looks (they have no rectangle in VenueLayout, so
-- they are not zones): the private aura rings where casual aura battles are played (docs/cards/aura-private-arena.md).
ZoneAesthetics.OffVenue = {
	AuraRings = { sub = "mogStage", grade = "keySpots" },
}

-- Rooms inside a zone that wear a look of their own (they are not zones: VenueLayout has no rectangle for them and the zone id
-- stays). `zone` is the zone they sit in, `grade` that zone's grade (the client grades by zone). The bumper rink fills the Sky Climb
-- atrium (docs/cards/bumper-cars.md, placement approved 2026-11-13) in its own Lime-and-steel look.
ZoneAesthetics.Rooms = {
	BumperRink = { zone = "SkyClimb", sub = "bumperRink", grade = "coolGreen" },
}

-- The sub-aesthetic id of a zone, or nil for a name the map does not know.
function ZoneAesthetics.subFor(zone: string?): string?
	local z = ZoneAesthetics.Zones[zone or ""]
	return z and z.sub
end

-- The sub-aesthetic of a room inside a zone (see Rooms), or nil.
function ZoneAesthetics.subForRoom(room: string?): string?
	local r = ZoneAesthetics.Rooms[room or ""]
	return r and r.sub
end

-- The sub-aesthetic's data (see Subs), or nil.
function ZoneAesthetics.infoFor(zone: string?)
	local sub = ZoneAesthetics.subFor(zone)
	return sub and ZoneAesthetics.Subs[sub]
end

-- The sign-plate theme for a zone: "neon" everywhere (also for a name the map does not know: the arcade side is the
-- default, as in SignStyle.themeFor).
function ZoneAesthetics.signThemeFor(zone: string?): string
	local info = ZoneAesthetics.infoFor(zone)
	return info and info.signTheme or "neon"
end

-- The zone-grade name (the VenueLayout grade) hinted for a zone, or nil.
function ZoneAesthetics.gradeFor(zone: string?): string?
	local z = ZoneAesthetics.Zones[zone or ""]
	return z and z.grade
end

-- The palette token names of a zone (identity colour first), or an empty list.
function ZoneAesthetics.paletteFor(zone: string?): { string }
	local info = ZoneAesthetics.infoFor(zone)
	return info and info.palette or {}
end

-- The identity colour token name of a zone (its gate frame, floor strip and sign accent), or nil.
function ZoneAesthetics.accentFor(zone: string?): string?
	local info = ZoneAesthetics.infoFor(zone)
	return info and info.accent
end

-- Every zone name in the map, sorted.
function ZoneAesthetics.zoneNames(): { string }
	local names = {}
	for name in ZoneAesthetics.Zones do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return ZoneAesthetics
