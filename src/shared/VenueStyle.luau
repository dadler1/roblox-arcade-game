--!nonstrict
-- The Arcade's palette (docs/arcade-overhaul.md section 1), shared by the venue builder and the client's attract-mode
-- code. Since 2026-11-02 the colours live in VenuePalette (the one palette of the venue and the UI; docs/venue-palette.md);
-- these are the old names, kept so every existing use works. Dark surfaces, a few neon accents; Gold is for tickets
-- only; Cyan is a thin glow line or a light, never a surface.

local VenuePalette = require(script.Parent.VenuePalette)

local VenueStyle = {
	Carpet = VenuePalette.Carpet, -- arcade floor base
	Wall = VenuePalette.Wall, -- walls, ceiling, sign boards
	Body = VenuePalette.Body, -- cabinet shells, machine bodies
	Trim = VenuePalette.Trim, -- stage decks, bleachers, kiosk bases
	Magenta = VenuePalette.Magenta, -- arena and entrance identity, edge strips
	Cyan = VenuePalette.Cyan, -- glow only: thin lines and lights, the racers' identity
	Purple = VenuePalette.Purple, -- ceiling rings, ambient wash
	Orange = VenuePalette.Orange, -- Brick Buddies
	Lime = VenuePalette.Lime, -- Snake
	Sun = VenuePalette.Sun, -- Snack Drop
	Gold = VenuePalette.Gold, -- tickets only
}

return VenueStyle
