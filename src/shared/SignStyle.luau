--!nonstrict
-- The look of the venue's world signs on generated meshes (cabinet marquees, the prize counter, the photo booths, the
-- ticket muncher, the wheel's sign and odds plinth, the banners). Pure maths and colour choice: no instances, so Lune
-- can test it; src/server/SignPlate builds the plate from these numbers.
--
-- THEMES (docs/quality-lessons.md): the plate's style follows the theme of the zone the sign stands in. Since Daniel's
-- decision of 2026-11-02 (the Prize Hall is dimmed to match the arcade) every zone is "neon": a deep navy plate, the
-- identity colour as a glowing bezel and as the lettering with a glow stroke and a soft dark shadow, the Prize Hall
-- and the photo corner included. The "cream" theme (a warm cream plate with deep letters, rounded font) is kept in
-- the code but RESERVED: no zone uses it (`SignStyle.Themes` is empty) and a spec keeps it that way. To bring it back
-- for a zone, Daniel decides first and docs/venue-aesthetic-map.md changes with it. Either way the plate fills the
-- mesh's measured sign area.
--
-- The old signs were a flat black panel laid on a mesh whose own sign area is a cream or white lit panel inside a
-- coloured frame, so the panel sat inside that area with a different size, shape and colour. The rules now:
--   * a plate FILLS the mesh's own sign area (measured from the mesh), less a small inset, so none of the mesh's own
--     frame shows beside or behind it, and the plate's rounded corners follow the area's;
--   * the plate and its letters take their colours from the mesh's own sign area and the section's identity colour:
--     a light area gets a light, tinted plate with dark letters; a dark area gets a deep tinted plate with bright
--     letters; never flat black on white;
--   * a thin bezel in the accent colour makes the plate look set into the frame, and a soft top-light gradient makes
--     it look lit;
--   * the names are short enough to read from 30 studs: a long name is set on two lines or swapped for a short one.

local Palette = require(script.Parent.VenuePalette)

local SignStyle = {}

-- Fonts (the same as the approved section blades and the Prize Hall's own type).
SignStyle.Fonts = { arcade = "Arcade", warm = "FredokaOne" }
-- Which zones are NOT neon, by theme name. Empty: no zone is cream (Daniel, 2026-11-02); the cream theme is reserved.
SignStyle.Themes = {}
SignStyle.NeonBase = Palette.Ink -- the deep navy of a neon plate

function SignStyle.themeFor(zone: string?): string
	return SignStyle.Themes[zone or ""] or "neon"
end

SignStyle.Advance = { Arcade = 0.55, FredokaOne = 0.5 } -- a character's width as a fraction of the line height (measured in Studio for the Arcade font)

SignStyle.Inset = 0.04 -- of the area's shorter side: how far the plate stops short of the area's edge on each side
SignStyle.MeshInset = 0.015 -- on a mesh's sign area the plate runs almost to its edge: the plate's own bezel overlaps the mesh's frame
SignStyle.MinPlateSide = 0.4 -- studs: never a plate thinner than this
SignStyle.CornerFrac = 0.28 -- the corner radius as a fraction of the plate's height (a UICorner scale)
SignStyle.BezelFrac = 0.075 -- the bezel's thickness as a fraction of the plate's height
SignStyle.TextFill = 0.7 -- the letters' share of the plate's height inside the bezel
SignStyle.MinLine = 0.7 -- studs: a name's line must be at least this tall or it is shortened (see shorten); capitals reach 8 px at about 15 studs on a phone
SignStyle.MinBezelContrast = 1.6 -- the bezel against the plate (decoration: a ring that reads, not text)
SignStyle.MinContrast = 4.5 -- letters on plate (WCAG ratio); the bezel is decoration and is not held to this

-- The sign area of each generated mesh, measured with scripts/studio/sign-areas.luau and checked against screenshots
-- (2026-11-02): where the mesh's own blank panel is, as fractions of the shell's extents (cx across from its centre,
-- cy up from its bottom, w and h its size), the colour the plate takes (the panel's own colour, or the colour of the
-- wall of the sign: see colors), how round its corners are (a share of the plate's height; 0.5 is a stadium), and the
-- font. A template with no entry gets no plate (the old marquee panel is not used any more).
-- palette-exempt-begin: these colours are MEASURED from the generated meshes (their own sign panels), not chosen
SignStyle.Areas = {
	CabinetUpright = { cx = 0, cy = 0.885, w = 0.80, h = 0.12, color = Color3.fromRGB(122, 60, 160), round = 0.12 },
	CabinetUpright_pastel = { cx = 0, cy = 0.893, w = 0.74, h = 0.125, color = Color3.fromRGB(226, 226, 230), round = 0.12 },
	CabinetB = { cx = 0, cy = 0.895, w = 0.69, h = 0.107, color = Color3.fromRGB(226, 229, 240), round = 0.3 },
	Fighter = { cx = 0, cy = 0.881, w = 0.80, h = 0.125, color = Color3.fromRGB(44, 138, 92), round = 0.08 },
	CabinetWide = { cx = 0, cy = 0.916, w = 0.84, h = 0.09, color = Color3.fromRGB(88, 56, 168), round = 0.12 },
	CabinetWide_pastel = { cx = 0, cy = 0.899, w = 0.84, h = 0.125, color = Color3.fromRGB(205, 208, 216), round = 0.1 },
	RacingRig = { cx = 0, cy = 0.9, w = 0.88, h = 0.14, color = Color3.fromRGB(160, 58, 52), round = 0.08 },
	RacingRig_pastel = { cx = 0, cy = 0.878, w = 0.9, h = 0.17, color = Color3.fromRGB(214, 216, 220), round = 0.08 },
	HoopMachine = { cx = 0, cy = 0.868, w = 0.8, h = 0.105, color = Color3.fromRGB(246, 232, 176), round = 0.3 },
	PhotoBooth = { cx = 0, cy = 0.864, w = 0.68, h = 0.11, color = Color3.fromRGB(226, 228, 242), round = 0.22, tint = 0.3, fill = 0.92 }, -- a small area: deeper plate, bigger letters (8 px capitals at 15 studs were too small)
	PrizeCounter = { cx = 0, cy = 0.909, w = 0.48, h = 0.128, color = Color3.fromRGB(252, 240, 224), round = 0.5 },
}
-- palette-exempt-end

-- The Prize Hall's accent colours (the warm neon of PrizeHallDress: coral, pink, honey, peach, teal) for the plates'
-- bezels and letters; the cabinets use their game's identity colour. `ticket` (gold) is for tickets only.
SignStyle.Accents = {
	coral = Palette.Coral,
	pink = Palette.Pink,
	ticket = Palette.Gold,
	peach = Palette.Peach,
	teal = Palette.Cyan, -- a thin lettering glow only (the palette's one glow colour)
	magenta = Palette.Magenta, -- the photo corner's hot pink
	amber = Palette.Sun, -- the Board Cafe's lamp: a cafe window sign (VR6)
	dinerRed = Palette.Coral, -- the Food Court's neon (the palette's warm neon reads on navy)
	purple = Palette.Purple, -- the Show Lounge's marquee (VR7)
	lime = Palette.Lime, -- the Sky Climb's glow (VR7)
}

-- The Prize Hall's own sign boards (parts the venue builds, a deep navy board with a thin frame round the plate): the
-- plate colour (the board's own navy), the accent, the width of that frame in studs (the plate fills the board inside
-- it), and the corner radius. A board looks like the mesh signs: the same neon plate, the same glowing bezel.
SignStyle.Boards = {
	hall = { zone = "PrizeHall", area = SignStyle.NeonBase, accent = "coral", frame = 0.16, round = 0.3 },
	ticket = { zone = "PrizeHall", area = SignStyle.NeonBase, accent = "ticket", frame = 0.12, round = 0.3 },
	wheel = { zone = "PrizeHall", area = SignStyle.NeonBase, accent = "peach", frame = 0.2, round = 0.3 },
	odds = { zone = "PrizeHall", area = SignStyle.NeonBase, accent = "peach", frame = 0.1, round = 0.3 },
	cafe = { zone = "BoardCafe", area = SignStyle.NeonBase, accent = "amber", frame = 0.14, round = 0.3 }, -- VR6: the cafe's storefront and window signs
	diner = { zone = "FoodCourt", area = SignStyle.NeonBase, accent = "dinerRed", frame = 0.14, round = 0.3 }, -- VR6: the food court's storefront, blade and snack-bar signs
	lounge = { zone = "ShowLounge", area = SignStyle.NeonBase, accent = "purple", frame = 0.14, round = 0.3 }, -- VR7: the proscenium
	jam = { zone = "JamRooms", area = SignStyle.NeonBase, accent = "pink", frame = 0.14, round = 0.3 }, -- VR7: the Jam Rooms' door blade
	sky = { zone = "SkyClimb", area = SignStyle.NeonBase, accent = "lime", frame = 0.14, round = 0.3 }, -- VR7: the Sky Climb's door blade
	photo = { zone = "PhotoRest", area = SignStyle.NeonBase, accent = "magenta", frame = 0.14, round = 0.3, tint = 0.3, fill = 0.9 }, -- the photo corner is the arcade side: neon; a deeper magenta plate and bigger letters so the sign never reads as a black rectangle
}

-- The font of a theme: the arcade's pixel font for neon (as on the section blades), the rounded one for the reserved cream.
function SignStyle.fontFor(theme: string): string
	return if theme == "cream" then SignStyle.Fonts.warm else SignStyle.Fonts.arcade
end

-- The plate's size in studs for a template's area on a shell `shellW` x `shellH` studs (before the inset).
function SignStyle.areaSize(template: string, shellW: number, shellH: number): (number?, number?)
	local a = SignStyle.Areas[template]
	if not a then
		return nil, nil
	end
	return a.w * shellW, a.h * shellH
end

-- Short names for the places the full name does not fit (a cabinet's marquee band is about 3.4 x 1.2 studs). The
-- first entry is the full name; the others are tried in order, then the best fit wins. Config-like data: the
-- dresser uses it for the cabinet marquees only.
SignStyle.ShortNames = {
	["BRICK BUDDIES"] = { "BUDDIES", "BRICKS" },
	["RUN AND ESCAPE"] = { "ESCAPE", "RUN" },
	["MOUNTAIN RACERS"] = { "RACERS", "RACE" },
	["SNACK DROP"] = { "DROP" },
	["BASKET TOSS"] = { "TOSS", "HOOPS" },
	["BAGEL TENNIS"] = { "BAGELS" },
}

-- Colour --------------------------------------------------------------------------------------------------------------
-- palette-exempt-begin: the plate maths mixes colours (white and black endpoints, HSV lifts); its inputs are palette tokens

local function channel(c: number): number
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end

function SignStyle.luminance(c: Color3): number
	return 0.2126 * channel(c.R) + 0.7152 * channel(c.G) + 0.0722 * channel(c.B)
end

-- WCAG contrast ratio, 1 to 21.
function SignStyle.contrast(a: Color3, b: Color3): number
	local la, lb = SignStyle.luminance(a), SignStyle.luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

local function hsv(c: Color3): (number, number, number)
	return c:ToHSV()
end

local function fromHsv(h: number, s: number, v: number): Color3
	return Color3.fromHSV(h, math.clamp(s, 0, 1), math.clamp(v, 0, 1))
end

-- Is the mesh's own sign area light (cream, white, pastel) or dark? `area` is its colour as read off the mesh.
function SignStyle.toneOf(area: Color3): string
	return if SignStyle.luminance(area) >= 0.3 then "light" else "dark"
end

-- The colours of a plate for an accent colour. `theme` is "neon" (every zone) or the reserved "cream" (no zone uses it).
--   cream: the plate IS the mesh's sign-area colour `area`, lifted a little towards the accent; the letters are the
--          accent made deep; the bezel is the accent, darkened until it shows against the plate.
--   neon:  a deep navy plate tinted a little with the accent (the mesh's own panel colour is hidden by it), the
--          letters in the accent (made paler until they pass contrast), the bezel the accent at full brightness.
-- Returns { theme, tone, plate, plateTop, letter, bezel, shade, glow } (plateTop is the lit top of the gradient, shade
-- the shadow under the letters, glow the colour of the stroke round them: the accent for neon). The letters are
-- pushed until they reach MinContrast against both ends of the gradient.
-- `tint` (neon only, default 0.07) is how much of the accent the deep navy plate takes: a sign that would read as a flat black
-- rectangle from afar (the photo corner's door sign) asks for more, and its plate shows as deep magenta instead.
function SignStyle.colors(accent: Color3, area: Color3?, theme: string?, tint: number?): any
	local h, s = hsv(accent)
	if (theme or "cream") == "neon" then
		local t = tint or 0.07
		local plate = SignStyle.NeonBase:Lerp(accent, t)
		local plateTop = SignStyle.NeonBase:Lerp(accent, math.max(0.18, t * 1.3))
		local letter = accent
		local mix = 0
		while SignStyle.contrast(letter, plateTop) < SignStyle.MinContrast and mix < 1 do
			mix += 0.1
			letter = accent:Lerp(Color3.new(1, 1, 1), mix)
		end
		return {
			theme = "neon",
			tone = "dark",
			plate = plate,
			plateTop = plateTop,
			letter = letter,
			bezel = accent,
			shade = Color3.new(0, 0, 0),
			glow = accent,
		}
	end
	local base = area or Color3.new(1, 1, 1)
	local tone = SignStyle.toneOf(base)
	local plate = base:Lerp(accent, 0.1)
	local plateTop = plate:Lerp(Color3.new(1, 1, 1), if tone == "light" then 0.45 else 0.14)
	local letter, shade
	if tone == "light" then
		shade = Color3.new(1, 1, 1)
		local lv, ls = 0.36, math.min(1, s * 0.9 + 0.1)
		letter = fromHsv(h, ls, lv)
		while SignStyle.contrast(letter, plate) < SignStyle.MinContrast and lv > 0.02 do
			lv -= 0.03
			letter = fromHsv(h, ls, lv)
		end
	else
		shade = Color3.new(0, 0, 0)
		local ls = math.min(0.55, math.max(0.05, s * 0.5))
		letter = fromHsv(h, ls, 1)
		while SignStyle.contrast(letter, plateTop) < SignStyle.MinContrast and ls > 0 do
			ls = math.max(0, ls - 0.05)
			letter = fromHsv(h, ls, 1)
		end
	end
	-- the bezel: the accent at full brightness; darkened until it shows if the plate is light and the accent pale
	local bs = math.max(0.55, s)
	local bezel = fromHsv(h, bs, 1)
	local bv = 1
	while SignStyle.contrast(bezel, plate) < SignStyle.MinBezelContrast and bv > 0.2 do
		bv -= 0.05
		bezel = fromHsv(h, bs, bv)
	end
	if SignStyle.contrast(bezel, plate) < SignStyle.MinBezelContrast then
		bezel = Color3.new(1, 1, 1)
	end
	return { theme = "cream", tone = tone, plate = plate, plateTop = plateTop, letter = letter, bezel = bezel, shade = shade, glow = bezel }
end
-- palette-exempt-end

-- Geometry ----------------------------------------------------------------------------------------------------------

-- The plate that fills a sign area `w` x `h` studs: the area less `inset` (a fraction of its shorter side) on each
-- side. Returns the plate's width and height, and the inset in studs.
function SignStyle.fit(w: number, h: number, inset: number?): (number, number, number)
	local d = math.min(w, h) * (inset or SignStyle.Inset)
	return math.max(w - 2 * d, SignStyle.MinPlateSide), math.max(h - 2 * d, SignStyle.MinPlateSide), d
end

-- The room the letters have inside the bezel: { w, h } of the text area, and the bezel's thickness in studs.
-- `fill` (default SignStyle.TextFill) is the letters' share of the height inside the bezel: a small plate can ask for more.
function SignStyle.textArea(plateW: number, plateH: number, fill: number?): (number, number, number)
	local bezel = plateH * SignStyle.BezelFrac
	return plateW - 2 * bezel - plateH * 0.12, (plateH - 2 * bezel) * (fill or SignStyle.TextFill), bezel
end

local function advance(font: string?): number
	return SignStyle.Advance[font or "Arcade"] or 0.55
end

-- How a name is set on a text area `w` x `h` studs: one line, or two lines when splitting at a space gives bigger
-- letters. Returns the text to show (a newline between two lines) and the height of one line in studs.
function SignStyle.fitText(text: string, w: number, h: number, font: string?): (string, number)
	local adv = advance(font)
	local best = math.min(h, w / (math.max(#text, 1) * adv))
	local shown, longest = text, #text
	for i = 1, #text do
		if string.sub(text, i, i) == " " then
			local a, b = string.sub(text, 1, i - 1), string.sub(text, i + 1)
			local width = math.max(#a, #b, 1)
			local line = math.min(h / 2, w / (width * adv))
			-- bigger letters win; at equal size the more even split (the shorter longest line) does
			if line > best * 1.05 or (shown ~= text and math.abs(line - best) < 1e-9 and width < longest) then
				best, shown, longest = line, a .. "\n" .. b, width
			end
		end
	end
	return shown, best
end

-- The name to put on a plate: the full name when its letters are at least `minLine` studs tall, else the first
-- short name that is, else whichever fits best. Returns the text and the line height.
function SignStyle.shorten(text: string, w: number, h: number, minLine: number, font: string?): (string, number)
	local _, line = SignStyle.fitText(text, w, h, font)
	if line >= minLine then
		return text, line
	end
	local bestText, bestLine = text, line
	for _, alt in SignStyle.ShortNames[text] or {} do
		local _, l = SignStyle.fitText(alt, w, h, font)
		if l >= minLine then
			return alt, l
		end
		if l > bestLine then
			bestText, bestLine = alt, l
		end
	end
	return bestText, bestLine
end

-- One name for every cabinet of a game (a bank must not say SNACK DROP on one machine and DROP on the next): the full
-- name if it reaches `minLine` on the smallest plate among the `looks` (template names with a SignStyle.Areas entry), else
-- the first short name that does, else the one with the biggest letters on the smallest plate. `shellW` x `shellH`
-- is a typical shell in studs. Returns the name and its line height on the smallest plate.
function SignStyle.sharedName(text: string, looks: { string }, shellW: number, shellH: number, font: string?): (string, number)
	local plates = {}
	for _, look in looks do
		local aw, ah = SignStyle.areaSize(look, shellW, shellH)
		if aw and ah then
			local pw, ph = SignStyle.fit(aw, ah, SignStyle.MeshInset)
			local tw, th = SignStyle.textArea(pw, ph)
			table.insert(plates, { tw, th })
		end
	end
	local function worst(name: string): number
		local least = math.huge
		for _, p in plates do
			local _, line = SignStyle.fitText(name, p[1], p[2], font)
			least = math.min(least, line)
		end
		return least
	end
	local best, bestLine = text, worst(text)
	if bestLine >= SignStyle.MinLine then
		return best, bestLine
	end
	for _, alt in SignStyle.ShortNames[text] or {} do
		local line = worst(alt)
		if line >= SignStyle.MinLine then
			return alt, line
		end
		-- none reaches MinLine: the biggest letters win, and a short form that is nearly as big beats the long one
		if line > bestLine * 1.05 or (best == text and line >= bestLine * 0.95 and #alt < #text) then
			best, bestLine = alt, line
		end
	end
	return best, bestLine
end

-- The pixel size of a plate's canvas so its text stays crisp but the texture stays small: pixels per stud for a
-- SurfaceGui of `w` x `h` studs, never more than `cap` and never more than 700 px on the longer side.
function SignStyle.pixelsPerStud(w: number, h: number, cap: number?): number
	return math.min(cap or 40, 700 / math.max(w, h, 0.01))
end

-- Pixels a capital letter spans on a phone in landscape (750 x 381, vertical FOV 70) at `distance` studs: the
-- readability measure the section blades are held to (capitals are about 0.65 of the line).
function SignStyle.capitalPixels(lineStuds: number, distance: number): number
	local pxPerStud = 381 / (2 * distance * math.tan(math.rad(35)))
	return lineStuds * 0.65 * pxPerStud
end

return SignStyle
