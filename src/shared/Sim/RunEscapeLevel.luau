--!nonstrict
-- The Run and Escape course: the arcade after closing, from the back room
-- to the exit doors. Units are blocks; the floor is y = 0.
--
-- Sections, left to right:
--   1. intro jumps (0-105)      2. timed gaps and bots (105-182)
--   3. crushers (186-232)       4. a long jump, then platforms over a pit (232-280)
--   5. a risky high route with rainbow tokens (280-318)
--   6. the final stretch to the doors (318-410)
--
-- Every surface is one-way: you land on it from above. Tokens are
-- { x, y, tier } with tier 1 bronze .. 4 rainbow.

return {
	door = 410,
	checkpoints = { 0, 105, 186, 238, 280, 351 },
	ground = {
		{ -10, 40 },
		{ 43, 70 },
		{ 74, 100 },
		{ 105, 150 },
		{ 154, 182 },
		{ 186, 232 },
		{ 238, 250 },
		{ 280, 318 },
		{ 322, 346 },
		{ 351, 420 },
	},
	-- { x0, x1, top }
	platforms = {
		{ 252, 257, 1.5 },
		{ 269, 274, 2.5 },
		{ 284, 288, 3 },
		{ 291, 297, 5.5 },
		{ 300, 305, 7.5 },
	},
	-- { x0, x1, top, dx, dy, period }: offset by (dx, dy) * sin(2 pi t / period)
	movers = {
		{ 261, 265, 2, 0, 1.2, 2.4 },
	},
	-- { x, period, phase }
	crushers = {
		{ 196, 3, 0 },
		{ 208, 3, 1 },
		{ 220, 3, 2 },
		{ 330, 3, 0.5 },
		{ 360, 3, 1.5 },
	},
	-- { kind, a, b, y, speed }: patrols between a and b
	bots = {
		{ "vac", 110, 125, 0, 3 },
		{ "vac", 130, 148, 0, 3.5 },
		{ "drone", 135, 145, 2.6, 2 },
		{ "vac", 160, 178, 0, 4 },
		{ "drone", 165, 180, 3, 2.5 },
		{ "vac", 356, 372, 0, 4 },
		{ "drone", 375, 392, 2.6, 3 },
		{ "vac", 380, 398, 0, 4.5 },
	},
	tokens = {
		-- 1. intro
		{ 10, 0.8, 1 },
		{ 12, 0.8, 1 },
		{ 14, 0.8, 1 },
		{ 41.5, 3, 2 },
		{ 50, 0.8, 1 },
		{ 52, 0.8, 1 },
		{ 54, 0.8, 1 },
		{ 72, 3.2, 2 },
		{ 102.5, 4.2, 3 },
		-- 2. bots
		{ 115, 0.8, 1 },
		{ 117, 0.8, 1 },
		{ 119, 0.8, 1 },
		{ 121, 0.8, 1 },
		{ 140, 3.5, 2 },
		{ 152, 3.4, 2 },
		{ 160, 0.8, 1 },
		{ 163, 0.8, 1 },
		{ 166, 0.8, 1 },
		{ 169, 0.8, 1 },
		{ 184, 3.4, 2 },
		-- 3. crushers: gold right underneath
		{ 196, 0.8, 3 },
		{ 208, 0.8, 3 },
		{ 220, 0.8, 3 },
		-- 4. long jump and pit platforms
		{ 235, 4, 2 },
		{ 254.5, 2.3, 2 },
		{ 263, 5, 3 },
		{ 271.5, 3.3, 2 },
		-- 5. high route (rainbow) and low route (bronze)
		{ 286, 4, 3 },
		{ 294, 6.5, 4 },
		{ 302, 8.5, 4 },
		{ 304, 8.5, 4 },
		{ 290, 0.8, 1 },
		{ 294, 0.8, 1 },
		{ 298, 0.8, 1 },
		{ 302, 0.8, 1 },
		{ 306, 0.8, 1 },
		{ 310, 0.8, 1 },
		-- 6. final stretch
		{ 320, 3.2, 2 },
		{ 330, 0.8, 3 },
		{ 348.5, 3.8, 2 },
		{ 355, 0.8, 1 },
		{ 359, 0.8, 1 },
		{ 363, 0.8, 1 },
		{ 367, 0.8, 1 },
		{ 385, 4, 3 },
		{ 395, 5.5, 4 },
	},
}
