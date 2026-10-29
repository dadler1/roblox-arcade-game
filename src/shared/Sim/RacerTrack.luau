--!nonstrict
-- The Mountain Racers track: a downhill mountain pass. d is distance along
-- the road from the start line, x is across it (0 in the middle, barriers
-- at +/- halfWidth). The road only bends on screen; gameplay is straight.
--
-- Sections: 1. starting straight  2. fallen logs  3. rocks and bumps
--           4. boost strips  5. a narrow pass and a jump  6. finish straight
--
-- Obstacles, sorted by d:
--   { "rock", d, x, radius }        crash on contact
--   { "log", d, x0, x1 }            crash on contact (2 units deep)
--   { "bump", d, x0, x1 }           a small hop that costs some speed
--   { "ramp", d, x0, x1 }           a jump; you fly over what's right after it
--   { "boost", d, x0, x1, length }  a speed boost strip

return {
	length = 2600,
	halfWidth = 12,
	obstacles = {
		-- 1. starting straight
		{ "rock", 180, -6, 1.8 },
		{ "rock", 260, 6, 1.8 },
		-- 2. fallen logs: a gap on the right, the middle, the left, then two gaps
		{ "log", 360, -12, 4 },
		{ "log", 470, -12, -4 },
		{ "log", 470, 4, 12 },
		{ "log", 580, -4, 12 },
		{ "log", 690, -12, -1 },
		{ "log", 690, 6, 12 },
		{ "log", 800, -12, -7 },
		{ "log", 800, -2, 2 },
		{ "log", 800, 7, 12 },
		-- 3. rocks and bumps
		{ "rock", 920, 0, 2.5 },
		{ "bump", 1000, -12, 0 },
		{ "rock", 1060, -7, 2 },
		{ "rock", 1080, 7, 2 },
		{ "rock", 1150, 0, 2.2 },
		{ "bump", 1200, 0, 12 },
		{ "rock", 1260, -9, 2 },
		{ "rock", 1290, 3, 2.2 },
		{ "rock", 1330, -3, 2 },
		{ "bump", 1400, -12, 12 },
		{ "rock", 1460, 8, 2.2 },
		-- 4. boost strips: easy ones at the edges, a risky one between rocks
		{ "boost", 1550, -10, -5, 30 },
		{ "rock", 1600, -7, 2.4 },
		{ "boost", 1650, 5, 10, 30 },
		{ "rock", 1720, 6, 2.4 },
		{ "boost", 1760, -10, -5, 30 },
		{ "rock", 1840, -3.5, 1.6 },
		{ "rock", 1840, 3.5, 1.6 },
		{ "boost", 1850, -1.5, 1.5, 30 },
		-- 5. a narrow pass, then a ramp over a log across the whole road
		{ "rock", 1960, -8, 4.5 },
		{ "rock", 1960, 8, 4.5 },
		{ "rock", 2000, -7, 4 },
		{ "rock", 2000, 7, 4 },
		{ "rock", 2040, -8, 4.5 },
		{ "rock", 2040, 8, 4.5 },
		{ "ramp", 2160, -6, 6 },
		{ "log", 2195, -12, 12 },
		-- 6. finish straight
		{ "boost", 2400, -10, -5, 40 },
		{ "boost", 2400, 5, 10, 40 },
		{ "rock", 2480, 0, 2 },
	},
}
