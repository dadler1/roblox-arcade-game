--!nonstrict
-- The Arcade's palette (docs/arcade-overhaul.md section 1), shared by the venue
-- builder and the client's attract-mode code. Dark surfaces, a few neon accents;
-- Gold is for tickets only, never decoration.

local VenueStyle = {
	Carpet = Color3.fromRGB(18, 14, 34), -- arcade floor base
	Wall = Color3.fromRGB(26, 20, 48), -- walls, ceiling, sign boards
	Body = Color3.fromRGB(25, 25, 40), -- cabinet shells, machine bodies
	Trim = Color3.fromRGB(44, 36, 70), -- stage decks, bleachers, kiosk bases
	Magenta = Color3.fromRGB(255, 60, 200), -- arena and entrance identity, edge strips
	Cyan = Color3.fromRGB(60, 230, 255), -- main-loop floor LEDs, arena second colour
	Purple = Color3.fromRGB(160, 100, 255), -- ceiling rings, ambient wash
	Orange = Color3.fromRGB(255, 140, 50), -- Brick Buddies
	Lime = Color3.fromRGB(80, 255, 140), -- Snake
	Sun = Color3.fromRGB(255, 210, 60), -- Snack Drop
	Gold = Color3.fromRGB(255, 196, 64), -- tickets only
}

return VenueStyle
