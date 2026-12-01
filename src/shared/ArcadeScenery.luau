--!nonstrict
-- The STAGE of each retro arcade screen (docs/ui/arcade-hud-juice.md section 1; recipes ported from scripts/art/retro_scenes.py):
-- the dim station interior that fills every part of the screen the field leaves, as a list of drawing operations in px from the
-- screen's top-left. Pure, so Lune checks that nothing is drawn outside the screen or on the field. The client's ArcadeStage turns
-- the list into images (tiles and sprites come from the retro sheets, names as in art/games/retro_manifest.json).
--
--   { op = "rect",   color = "Night" | { "Night", "Void", 0.4 }, x, y, w, h }
--   { op = "tile",   sheet, a, b?, x, y, w, h }      -- tiles of sprite `a` (checkered with `b` when given) over the rectangle
--   { op = "sprite", sheet, name, x, y }             -- one sprite at its own size
--   { op = "bevel",  color = <as rect>, x, y, w, h } -- the field's one-step edge: dark top and left, light bottom and right (outside)
--   { op = "text",   text, color, x, y, w, h }       -- a word in the one arcade text size, centred in the rectangle (a marquee's title)
--   { op = "dim",    color, alpha, x, y, w, h }      -- a veil: `color` at `alpha` opacity over what is already drawn (Brick Buddies' wall, UI-39)
-- The BANDS (card arcade-polish-fieldsize): a screen taller than its field gets a marquee above the field and a deck under it, drawn
-- after the game's own scenery from `bands = { kind, identity, title, marquee?, deck?, pads? }` (rectangles in the screen's px; the art
-- is at 1 art pixel = 3 px like everything else on an arcade screen).
--
-- A narrow field (under 85 percent of the screen width) always gets a stage; the field is the lit window in it.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ArcadeScenery = {}

local AP = 3

-- A tiny deterministic generator so the scenery is the same on every device and every run.
local function rng(seed: number)
	local state = seed
	return function(n: number): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state % n
	end
end

local function snap(v: number): number
	return math.floor(v / AP) * AP
end

type Ops = { { [string]: any } }

local function scatter(ops: Ops, rand, sheet: string, names: { string }, zone, count: number)
	-- zone = { x, y, w, h }; sprites are 24 px: keep them inside the zone and off its edges
	if zone.w < 48 or zone.h < 48 then
		return
	end
	for i = 1, count do
		local name = names[(i - 1) % #names + 1]
		local x = snap(zone.x + 12 + rand(zone.w - 48))
		local y = snap(zone.y + 12 + rand(zone.h - 48))
		table.insert(ops, { op = "sprite", sheet = sheet, name = name, x = x, y = y })
	end
end

local function bevel(ops: Ops, color: string, f)
	table.insert(ops, { op = "bevel", color = color, x = f.x, y = f.y, w = f.w, h = f.h })
end

local BUILD = {}

function BUILD.Snake(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "tile", sheet = "rsnake", a = "grassA", b = "grassB", x = 0, y = 0, w = sw, h = sh })
	local rand = rng(3)
	local names = { "bush", "tree", "mush", "bush", "rock", "tree", "flower", "mush" }
	scatter(ops, rand, "rsnake", names, { x = 0, y = 0, w = f.x - 3, h = sh }, 5)
	scatter(ops, rand, "rsnake", names, { x = f.x + f.w + 3, y = 0, w = sw - f.x - f.w - 3, h = sh }, 5)
	bevel(ops, "Lime", f)
end

function BUILD.SnackDrop(sw, sh, _f, ops: Ops)
	-- full-bleed: the game's own floor and sky cover this; the wall and the floor line are what shows before it draws
	table.insert(ops, { op = "tile", sheet = "rsnacks", a = "wallStripe", x = 0, y = 0, w = sw, h = sh })
	table.insert(ops, { op = "tile", sheet = "rsnacks", a = "floorA", b = "floorB", x = 0, y = sh - 72, w = sw, h = 72 })
end

function BUILD.BasketToss(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "tile", sheet = "rtoss", a = "netTile", x = 0, y = 0, w = sw, h = sh })
	local hz = f.y + f.h - 90 -- the horizon follows the field's floor line
	table.insert(ops, { op = "tile", sheet = "rtoss", a = "woodA", b = "woodB", x = 0, y = hz, w = sw, h = sh - hz })
	table.insert(ops, { op = "rect", color = "Paper", x = 0, y = hz, w = sw, h = AP })
	local x = 6
	while x + 24 <= sw do
		if x + 24 <= f.x - 3 or x >= f.x + f.w + 3 then
			table.insert(ops, { op = "sprite", sheet = "rtoss", name = "crowd", x = snap(x), y = hz - 21 })
		end
		x += 72
	end
	bevel(ops, "Orange", f)
end

function BUILD.RunEscape(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "tile", sheet = "rrunner", a = "stars", x = 0, y = 0, w = sw, h = sh })
	local hz = f.y + f.h - 90 -- the horizon follows the field's floor line
	local x = 0
	while x < sw do
		if x + 168 <= f.x - 3 or x >= f.x + f.w + 3 then
			table.insert(ops, { op = "sprite", sheet = "rrunner", name = "ridge", x = x, y = hz - 45 })
		end
		x += 168
	end
	if f.x > 90 then
		table.insert(ops, { op = "sprite", sheet = "rrunner", name = "planet", x = snap(math.min(f.x - 84, 84)), y = 60 })
	end
	table.insert(ops, { op = "tile", sheet = "rrunner", a = "moonA", b = "moonB", x = 0, y = hz, w = sw, h = sh - hz })
	if f.x > 60 then
		table.insert(ops, { op = "sprite", sheet = "rrunner", name = "crater", x = 12, y = hz + 30 })
	end
	if sw - f.x - f.w > 60 then
		table.insert(ops, { op = "sprite", sheet = "rrunner", name = "crater", x = snap(sw - 60), y = hz + 54 })
	end
	bevel(ops, "Violet", f)
end

-- Fizz Float: the diner round the field, flat rects only (the sheet `rfizz` is drawn in code, so the stage draws no sprite of it): a
-- night wall with a plum jar shelf band, a neon rule, and the wooden counter, all on the grid.
function BUILD.FizzFloat(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "rect", color = "Night", x = 0, y = 0, w = sw, h = sh })
	local hz = snap(f.y + f.h - 3 * 9) -- the counter's top follows the field's floor line
	for i = 0, 2 do
		table.insert(ops, { op = "rect", color = "Plum", x = 0, y = snap(f.y + 12 + i * 39), w = sw, h = AP })
	end
	table.insert(ops, { op = "rect", color = "Pink", x = 0, y = hz - 3 * AP, w = sw, h = AP })
	table.insert(ops, { op = "rect", color = "Brown", x = 0, y = hz, w = sw, h = sh - hz })
	table.insert(ops, { op = "rect", color = "Peach", x = 0, y = hz, w = sw, h = AP })
	bevel(ops, "Pink", f)
end

-- Mole Mallet: the dim shed round the lawn, flat rects only (the sheet `rmole` is drawn in code): a night wall, rows of plum fence slats
-- on the grid and a brown dirt strip under the field.
function BUILD.MoleMallet(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "rect", color = "Night", x = 0, y = 0, w = sw, h = sh })
	for i = 0, 5 do
		table.insert(ops, { op = "rect", color = "Plum", x = 0, y = snap(i * sh / 6), w = sw, h = AP })
	end
	local dirtY = snap(f.y + f.h + 3 * AP)
	if dirtY + AP <= sh then
		table.insert(ops, { op = "rect", color = "Brown", x = 0, y = dirtY, w = sw, h = AP })
	end
	bevel(ops, "Orange", f)
end

-- Bottle Splash Team: the court wall in the dark, with Plum court lines across it and a Cyan strip of water under the field.
function BUILD.BottleSplash(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "rect", color = "Night", x = 0, y = 0, w = sw, h = sh })
	for i = 0, 5 do
		table.insert(ops, { op = "rect", color = "Plum", x = 0, y = snap(i * sh / 6), w = sw, h = AP })
	end
	local waterY = snap(f.y + f.h + 3 * AP)
	if waterY + AP <= sh then
		table.insert(ops, { op = "rect", color = "Cyan", x = 0, y = waterY, w = sw, h = AP })
	end
	bevel(ops, "Orange", f)
end

-- Snack Tray Tilt: the party room wall in the dark, Plum stripes across it and a Pink strip of tablecloth under the field.
function BUILD.SnackTray(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "rect", color = "Night", x = 0, y = 0, w = sw, h = sh })
	for i = 0, 5 do
		table.insert(ops, { op = "rect", color = "Plum", x = 0, y = snap(i * sh / 6), w = sw, h = AP })
	end
	local clothY = snap(f.y + f.h + 3 * AP)
	if clothY + AP <= sh then
		table.insert(ops, { op = "rect", color = "Pink", x = 0, y = clothY, w = sw, h = AP })
	end
	bevel(ops, "Pink", f)
end

-- Tower Stack Together: the arcade wall in the dark, with Plum rows like bricks and a Sun strip under the field.
function BUILD.TowerStack(sw, sh, f, ops: Ops)
	table.insert(ops, { op = "rect", color = "Night", x = 0, y = 0, w = sw, h = sh })
	for i = 0, 5 do
		table.insert(ops, { op = "rect", color = "Plum", x = 0, y = snap(i * sh / 6), w = sw, h = AP })
	end
	local stripY = snap(f.y + f.h + 3 * AP)
	if stripY + AP <= sh then
		table.insert(ops, { op = "rect", color = "Sun", x = 0, y = stripY, w = sw, h = AP })
	end
	bevel(ops, "Sun", f)
end

function BUILD.MountainRacers(sw, sh, f, ops: Ops)
	local hz = 96
	table.insert(ops, { op = "rect", color = { "Night", "Void", 0.55 }, x = 0, y = 0, w = sw, h = hz })
	local x = 0
	while x < sw do
		table.insert(ops, { op = "sprite", sheet = "rracers", name = "hills", x = x, y = hz - 27 })
		x += 102
	end
	table.insert(ops, { op = "tile", sheet = "rracers", a = "grassBandA", b = "grassBandB", x = 0, y = hz, w = sw, h = sh - hz })
	local rand = rng(9)
	local sideW = f.x - 3
	if sideW > 54 then
		for i = 1, 3 do
			table.insert(
				ops,
				{ op = "sprite", sheet = "rracers", name = (i == 2) and "post" or "pineDim", x = snap(6 + rand(sideW - 36)), y = snap(hz + 6 + (i - 1) * 54) }
			)
		end
		for i = 1, 3 do
			table.insert(ops, {
				op = "sprite",
				sheet = "rracers",
				name = (i == 2) and "rock" or "pineDim",
				x = snap(f.x + f.w + 9 + rand(sideW - 36)),
				y = snap(hz + 6 + (i - 1) * 54),
			})
		end
	end
	bevel(ops, "Cyan", f)
end

function BUILD.BrickBuddies(sw, sh, f, ops: Ops)
	local cols = { "wallRed", "wallOrange", "wallYellow", "wallGreen", "wallCyan", "wallViolet" }
	local row = 0
	local y = 0
	while y < sh do
		local off = if row % 2 == 1 then 12 else 0
		table.insert(ops, { op = "tile", sheet = "rbricks", a = cols[row % 6 + 1], x = -off, y = y, w = sw + off, h = math.min(12, sh - y) })
		row += 1
		y += 12
	end
	-- The rainbow wall is the stage, not the show (R-0041, UI-39): a veil of Void over every part of it outside the field, so the field's
	-- bricks are the brightest thing. The plaques, the bulbs and the field's bevel are drawn after it, in full colour.
	for _, r in { { 0, 0, f.x, sh }, { f.x + f.w, 0, sw - f.x - f.w, sh }, { f.x, 0, f.w, f.y }, { f.x, f.y + f.h, f.w, sh - f.y - f.h } } do
		if r[3] > 0 and r[4] > 0 then
			table.insert(ops, { op = "dim", color = "Void", alpha = Config.ArcadeHud.WallDim, x = r[1], y = r[2], w = r[3], h = r[4] })
		end
	end
	bevel(ops, "Blue", f)
end

-- The Bagel Tennis table (card arcade-polish-live, F5): a lit air hockey surface drawn from rectangles, so it does not depend on a tiled
-- sprite (a Tile image ignores its sheet rect and stretched the 8x8 tile over the screen). From the outside in: stepped bands that
-- brighten towards the middle (a pool of light), a dark inner shadow with a lit lip along the top and left, staggered air holes, a
-- face-off ring, the goal mouths in a dim red, then the dashes, goal lines, creases, slots and corner marks.
local TABLE_STEP = 18 -- each band is this far inside the last
local TABLE_BANDS = { 0.84, 0.76, 0.68, 0.60, 0.52, 0.44 } -- how far each band is mixed from Blue towards Night (the last is the brightest)
local TABLE_SHADOW = 9
local TABLE_HOLES = 320 -- about how many air holes a table gets, whatever its size

function BUILD.SpellVolley(sw, sh, _f, ops: Ops)
	local function rect(color, x: number, y: number, w: number, h: number)
		if w > 0 and h > 0 then
			table.insert(ops, { op = "rect", color = color, x = x, y = y, w = w, h = h })
		end
	end
	-- a big table (the tablet) gets wider bands and a deeper shadow, so the depth reads at its size too
	local scale = math.clamp(math.floor(math.min(sw, sh) / 300), 1, 3)
	local step, shadow = TABLE_STEP * scale, TABLE_SHADOW * scale
	for i, t in TABLE_BANDS do
		local inset = (i - 1) * step
		if sw - 2 * inset >= 60 and sh - 2 * inset >= 60 then
			rect({ "Blue", "Night", t }, inset, inset, sw - 2 * inset, sh - 2 * inset)
		end
	end
	local cx, cy = snap(sw / 2), snap(sh / 2)
	-- the inner shadow under the rim, lit along the top and left, dark along the bottom and right
	local dark = { "Void", "Night", 0.35 }
	rect(dark, 0, 0, sw, shadow)
	rect(dark, 0, sh - shadow, sw, shadow)
	rect(dark, 0, 0, shadow, sh)
	rect(dark, sw - shadow, 0, shadow, sh)
	local lip = { "Cyan", "Night", 0.55 }
	rect(lip, shadow, shadow, sw - 2 * shadow, AP)
	rect(lip, shadow, shadow, AP, sh - 2 * shadow)
	rect("Void", shadow, sh - shadow - AP, sw - 2 * shadow, AP)
	rect("Void", sw - shadow - AP, shadow, AP, sh - 2 * shadow)
	-- the face-off ring: blocks round the centre, deduplicated on the grid
	local radius = snap(math.min(sh * 0.17, 54))
	local ring = {}
	for k = 0, 47 do
		local a = k / 48 * math.pi * 2
		local x, y = snap(cx + math.cos(a) * radius), snap(cy + math.sin(a) * radius)
		local key = x * 4096 + y
		if not ring[key] then
			ring[key] = true
			rect({ "Paper", "Night", 0.55 }, x, y, AP, AP)
		end
	end
	rect({ "Paper", "Night", 0.55 }, cx - AP, cy - AP, 2 * AP, 2 * AP)
	-- the goal mouths: a dim red patch in front of each slot
	rect({ "Red", "Night", 0.8 }, 15, cy - 39, 39, 78)
	rect({ "Red", "Night", 0.8 }, sw - 54, cy - 39, 39, 78)
	-- the air holes: staggered rows, a coarser pitch on a bigger table so the count stays about the same
	local x0, y0 = shadow + 15, shadow + 15
	local area = math.max(1, (sw - 2 * x0) * (sh - 2 * y0))
	local pitch = math.max(18, math.ceil(math.sqrt(area / TABLE_HOLES) / 6) * 6)
	local size = if pitch <= 24 then AP else 2 * AP
	local row = 0
	local hy = y0
	while hy + size <= sh - y0 do
		local x = x0 + (if row % 2 == 1 then pitch // 2 else 0)
		while x + size <= sw - x0 do
			local dx, dy = x + size / 2 - cx, hy + size / 2 - cy
			local dist = math.sqrt(dx * dx + dy * dy)
			local nearDash = math.abs(dx) < 12
			local nearRing = math.abs(dist - radius) < 9 or dist < 12
			local inMouth = (x < 60 or x > sw - 60 - size) and math.abs(dy) < 42
			if not (nearDash or nearRing or inMouth) then
				rect({ "Cyan", "Night", 0.6 }, x, hy, size, size)
			end
			x += pitch
		end
		hy += pitch
		row += 1
	end
	local y = 0
	while y < sh do
		table.insert(ops, { op = "sprite", sheet = "rbagel", name = "centerDash", x = snap(sw / 2) - 3, y = y })
		y += 12
	end
	table.insert(ops, { op = "rect", color = "Red", x = 12, y = 0, w = 3, h = sh })
	table.insert(ops, { op = "rect", color = "Red", x = sw - 15, y = 0, w = 3, h = sh })
	table.insert(ops, { op = "sprite", sheet = "rbagel", name = "creaseL", x = 12, y = cy - 36 })
	table.insert(ops, { op = "sprite", sheet = "rbagel", name = "creaseR", x = sw - 48, y = cy - 36 })
	table.insert(ops, { op = "sprite", sheet = "rbagel", name = "goalSlotL", x = 0, y = cy - 24 })
	table.insert(ops, { op = "sprite", sheet = "rbagel", name = "goalSlotR", x = sw - 9, y = cy - 24 })
	for _, p in { { 0, 0 }, { sw - 6, 0 }, { 0, sh - 6 }, { sw - 6, sh - 6 } } do
		table.insert(ops, { op = "sprite", sheet = "rbagel", name = "cornerMark", x = p[1], y = p[2] })
	end
end

-- The sprites each game's marquee shows in its row (names in its own sheet, art/games/retro_manifest.json), 24 px each unless noted.
local HEROES = {
	Snake = { sheet = "rsnake", names = { "headR", "apple", "orange", "cherry", "grape", "starFruit" } },
	BasketToss = { sheet = "rtoss", names = { "ball", "ball", "ball", "ball", "ball", "ball" } },
	RunEscape = { sheet = "rrunner", names = { "run1", "token1", "droneRed", "crusher", "doorOpen", "token2" } },
	MountainRacers = { sheet = "rracers", names = { "carRed", "pine", "carCyan", "pine", "carLime", "pine" } },
	BrickBuddies = { sheet = "rbricks", names = { "brickRed", "brickOrange", "brickYellow", "brickGreen", "brickCyan", "brickViolet" }, h = 12 },
	SpellVolley = { sheet = "rbagel", names = { "bagel", "bagelSesame", "bagel", "bagelSesame", "bagel", "bagelSesame" } },
}

local PLAIN = { BrickBuddies = true }
local TITLE_H = 36 -- the arcade text's line
local BULB = 9

local function bandOps(ops: Ops, gameType: string, bands)
	local kind = bands.kind
	local id = bands.identity or "Cyan"
	local function rect(color, x: number, y: number, w: number, h: number)
		if w > 0 and h > 0 then
			table.insert(ops, { op = "rect", color = color, x = snap(x), y = snap(y), w = snap(w), h = snap(h) })
		end
	end
	local function sprite(sheet: string, name: string, x: number, y: number)
		table.insert(ops, { op = "sprite", sheet = sheet, name = name, x = snap(x), y = snap(y) })
	end

	-- A lit sign plate: the identity colour's border carries bulbs (every other one lit), the title sits in the dark inside.
	local function plate(x: number, y: number, w: number, h: number, title: string)
		rect(id, x, y, w, h)
		rect("Void", x + BULB, y + BULB, w - 2 * BULB, h - 2 * BULB)
		local i = 0
		local bx = x
		while bx + BULB <= x + w do
			local name = if i % 2 == 0 then "bulbOn" else "bulbOff"
			sprite("rhud", name, bx, y)
			sprite("rhud", name, bx, y + h - BULB)
			bx += 18
			i += 1
		end
		table.insert(ops, { op = "text", text = title, color = id, x = x + BULB, y = y + BULB, w = w - 2 * BULB, h = h - 2 * BULB })
	end

	-- A row of the game's own sprites on a shelf, evenly spread across `w`.
	local function heroRow(x: number, y: number, w: number, count: number, shelf: boolean?)
		local hero = HEROES[gameType]
		if not hero then
			return
		end
		local spriteH = hero.h or 24
		local step = math.floor((w - 24) / math.max(1, count - 1) / AP) * AP
		step = math.min(step, if w >= 700 then 84 else 60)
		local total = step * (count - 1) + 24
		local x0 = x + math.floor((w - total) / (2 * AP)) * AP
		for i = 1, count do
			sprite(hero.sheet, hero.names[(i - 1) % #hero.names + 1], x0 + (i - 1) * step, y + 24 - spriteH)
		end
		if shelf ~= false then
			rect({ "Steel", "Night", 0.4 }, x + 12, y + 24, w - 24, AP)
		end
	end

	-- Brick Buddies' LEVEL and BRICKS plaques sit in the middle of these bands (client/Games/BrickBuddies, BrickHud.plaqueAt): the bands
	-- are the wall they hang on (the game's own brick wall shows), trimmed with a row of bulbs, and carry nothing else.
	if PLAIN[gameType] then
		local walls = {}
		table.insert(walls, bands.marquee)
		table.insert(walls, bands.deck)
		for _, r in walls do
			rect("Void", r.x, r.y, r.w, AP)
			rect("Void", r.x, r.y + r.h - AP, r.w, AP)
			local i = 0
			local bx = r.x + 6
			while bx + BULB <= r.x + r.w - 6 do
				local name = if i % 2 == 0 then "bulbOn" else "bulbOff"
				sprite("rhud", name, bx, r.y + 6)
				sprite("rhud", name, bx, r.y + r.h - 6 - BULB)
				bx += 18
				i += 1
			end
		end
		return
	end

	local m = bands.marquee
	if m and bands.plate then
		-- An upright screen's marquee (R-0041, UI-37): the title plate with a 3 px rule in the game's colour above and below, the title in
		-- cream (the one text colour); under it the cells the layout placed, or, for Snake, its row of fruit.
		local pl = bands.plate
		local panel = if kind == "hoop"
			then { "Brown", "Night", 0.55 }
			elseif kind == "rig" then { "Night", "Void", 0.3 }
			elseif kind == "table" then nil
			else { "Night", "Void", 0.45 }
		if panel then
			rect(panel, m.x, m.y, m.w, m.h)
			rect("Void", m.x, m.y, m.w, AP)
			rect(id, m.x, m.y + AP, m.w, AP)
			rect("Void", m.x, m.y + m.h - AP, m.w, AP)
		end
		rect("Void", pl.x, pl.y, pl.w, pl.h)
		rect(id, pl.x, pl.y, pl.w, AP)
		rect(id, pl.x, pl.y + pl.h - AP, pl.w, AP)
		table.insert(ops, { op = "text", text = bands.title, color = "Paper", x = snap(pl.x), y = snap(pl.y + AP), w = snap(pl.w), h = snap(pl.h - 2 * AP) })
		if bands.fruit then
			heroRow(m.x + 12, pl.y + pl.h + 12, m.w - 24, math.max(2, math.min(6, math.floor((m.w - 24) / 60))))
		end
	elseif m then
		if kind == "table" then
			-- on the table itself: the title printed on the surface (a decal) with the bagels it is played with under it
			local tw = math.min(m.w - 24, 330)
			local withRow = m.h >= 110
			local ty = m.y + math.floor((m.h - TITLE_H - (if withRow then 42 else 0)) / (2 * AP)) * AP
			table.insert(ops, { op = "text", text = bands.title, color = id, x = m.x + math.floor((m.w - tw) / (2 * AP)) * AP, y = ty, w = tw, h = TITLE_H })
			if withRow then
				heroRow(m.x + 12, ty + TITLE_H + 12, m.w - 24, math.max(2, math.min(5, math.floor((m.w - 24) / 60))), false)
			end
		else
			local panel = if kind == "hoop" then { "Brown", "Night", 0.55 } elseif kind == "rig" then { "Night", "Void", 0.3 } else { "Night", "Void", 0.45 }
			rect(panel, m.x, m.y, m.w, m.h)
			rect("Void", m.x, m.y, m.w, AP)
			rect(id, m.x, m.y + AP, m.w, AP)
			rect("Void", m.x, m.y + m.h - AP, m.w, AP)
			if kind == "rig" then -- a chequered flag strip along the bottom edge
				local x = m.x
				while x + 72 <= m.x + m.w do
					sprite("rracers", "finishBanner", x, m.y + m.h - AP - 12)
					x += 72
				end
			end
			if m.h >= 200 and m.w >= 700 then -- a big sign: a string of bulbs along its top and bottom edges
				local i = 0
				local bx = m.x + 12
				while bx + BULB <= m.x + m.w - 12 do
					local name = if i % 2 == 0 then "bulbOn" else "bulbOff"
					sprite("rhud", name, bx, m.y + 12)
					sprite("rhud", name, bx, m.y + m.h - 12 - BULB - (if kind == "rig" then 12 else 0))
					bx += 36
					i += 1
				end
			end
			local pw = math.min(snap(m.w - 12), if m.w >= 700 then 480 else 330)
			local ph = math.min(TITLE_H + 2 * BULB, snap(m.h - 18))
			local withRow = m.h >= ph + 12 + 36 + 21
			local content = ph + (if withRow then 12 + 30 else 0)
			local py = m.y + math.floor((m.h - content) / (2 * AP)) * AP
			plate(m.x + math.floor((m.w - pw) / (2 * AP)) * AP, py, pw, ph, bands.title)
			if withRow then
				heroRow(
					m.x + 12,
					py + ph + 12,
					m.w - 24,
					math.max(2, math.min(if m.w >= 700 then 8 else 6, math.floor((m.w - 24) / (if m.w >= 700 then 84 else 60))))
				)
			end
		end
	end

	local d = bands.deck
	if d then
		-- the art above the pad row, or above the panels (keys, meter, cells, scoreboards) an upright screen's deck carries
		local padRow = if bands.deckTop then d.h - (bands.deckTop - d.y) elseif bands.pads and #bands.pads > 0 then 66 else 0
		local free = d.h - padRow
		if kind == "table" then
			-- the paddles racked on the table's near end, a bagel between them
			if free >= 66 then
				local y = d.y + math.floor((free - 48) / (2 * AP)) * AP
				local cx = d.x + math.floor(d.w / (2 * AP)) * AP
				sprite("rbagel", "paddleCyanV", cx - 66, y)
				sprite("rbagel", "bagel", cx - 12, y + 12)
				sprite("rbagel", "paddleRedV", cx + 54, y)
				if free >= 150 and d.w >= 700 then -- spare bagels in a row under them
					for i = 0, 5 do
						sprite("rbagel", if i % 2 == 0 then "bagel" else "bagelSesame", cx - 150 + i * 60, y + 72)
					end
				end
			end
		else
			rect({ "Plum", "Void", 0.35 }, d.x, d.y, d.w, d.h)
			rect({ "Paper", "Steel", 0.5 }, d.x, d.y, d.w, AP) -- the lit front edge
			rect("Void", d.x, d.y + AP, d.w, AP)
			rect("Void", d.x, d.y + d.h - AP, d.w, AP)
			for _, rx in { d.x + 6, d.x + d.w - 12 } do
				sprite("rframes", "rivet", rx, d.y + 9)
				sprite("rframes", "rivet", rx, d.y + d.h - 15)
			end
			local cy = d.y + math.floor((free - 36) / (2 * AP)) * AP
			local cx = d.x + math.floor(d.w / (2 * AP)) * AP
			if free >= 90 and d.w >= 700 and kind == "cab" then
				-- speaker grilles either side of the middle: rows of dark slits in a lit frame
				local gh = math.min(snap(free - 36), 96)
				local gw = math.min(180, snap(cx - 21 - 18 - (d.x + 150)))
				for _, gx in { d.x + 150, d.x + d.w - 150 - gw } do
					rect({ "Steel", "Night", 0.5 }, gx - 3, cy + 18 - math.floor(gh / 2 / AP) * AP - 3, gw + 6, gh + 6)
					rect("Void", gx, cy + 18 - math.floor(gh / 2 / AP) * AP, gw, gh)
					for k = 0, math.floor(gh / 9) - 1 do
						rect({ "Plum", "Void", 0.2 }, gx + 6, cy + 18 - math.floor(gh / 2 / AP) * AP + 6 + k * 9, gw - 12, AP)
					end
				end
			end
			local roomy = free >= 48 -- (with less the pad row is most of the deck: the slab alone)
			if roomy and kind == "hoop" then
				-- the ball rack: a wooden trough with the balls in it
				local rw = math.min(snap(d.w - 24), 300)
				local rx = d.x + math.floor((d.w - rw) / (2 * AP)) * AP
				rect("Brown", rx, cy + 18, rw, 18)
				rect({ "Brown", "Paper", 0.3 }, rx, cy + 18, rw, AP)
				rect({ "Brown", "Void", 0.5 }, rx, cy + 33, rw, AP)
				local n = math.floor((rw - 12) / 36)
				local pad = math.floor((rw - n * 36) / (2 * AP)) * AP
				for i = 1, n do
					sprite("rtoss", "ball", rx + pad + (i - 1) * 36 + 6, cy - 3)
				end
				if free >= 150 and d.w >= 700 then -- a second trough under the first
					rect("Brown", rx, cy + 78, rw, 18)
					rect({ "Brown", "Paper", 0.3 }, rx, cy + 78, rw, AP)
					rect({ "Brown", "Void", 0.5 }, rx, cy + 93, rw, AP)
					for i = 1, n do
						sprite("rtoss", "ball", rx + pad + (i - 1) * 36 + 6, cy + 57)
					end
				end
			elseif roomy and kind == "rig" then
				-- the dash: two lit gauges either side of the key slot
				local gw = math.min(if d.w >= 700 then 216 else 96, math.floor((d.w - 60) / 2 / AP) * AP - 24)
				for _, gx in { cx - 36 - gw, cx + 36 } do
					rect("Void", gx, cy, gw, 36)
					rect({ "Cyan", "Night", 0.5 }, gx + 6, cy + 6, gw - 12, AP)
					for i = 0, math.floor((gw - 12) / 18) - 1 do
						sprite("rframes", if i < 3 then "gaugeTile" else "gaugeTileDim", gx + 6 + i * 18, cy + 15)
					end
					rect({ "Red", "Night", 0.2 }, gx + 6, cy + 27, 12, AP)
				end
				rect("Steel", cx - 6, cy + 6, 12, 24)
				rect("Void", cx - 3, cy + 12, 6, 12)
			elseif roomy then
				-- a cabinet's control deck: the coin door in the middle, a joystick left and two buttons right where the screen has no pads
				sprite("rframes", "coinDoor", cx - 21, cy + 3)
				if padRow == 0 and d.w >= 300 and not bands.deckTop then
					local jx = d.x + 51
					rect("Void", jx - 24, cy + 24, 48, 12) -- the stick's base plate
					rect("Steel", jx - 3, cy + 3, 6, 24)
					rect("Red", jx - 12, cy - 9, 24, 15) -- its cap
					rect("Paper", jx - 9, cy - 6, 6, 3)
					for i, bx in { d.x + d.w - 105, d.x + d.w - 57 } do
						rect("Void", bx, cy + 3, 33, 33)
						rect(if i == 1 then id else "Pink", bx + 3, cy + 3, 27, 27)
						rect("Paper", bx + 6, cy + 6, 9, 3)
					end
				end
			end
		end
	end
end

-- The stage of one game for a screen of sw x sh px with its field `f` ({ x, y, w, h } from the screen's corner). `bands` (optional,
-- see the header) adds the marquee and the deck.
function ArcadeScenery.build(gameType: string, sw: number, sh: number, f, bands): Ops
	local build = BUILD[gameType]
	assert(build, "ArcadeScenery: unknown game " .. tostring(gameType))
	local ops: Ops = {}
	build(sw, sh, f, ops)
	if bands and (bands.marquee or bands.deck) then
		bandOps(ops, gameType, bands)
	end
	return ops
end

-- Games whose field is see-through: the stage under it IS the playing surface (the air hockey table), so nothing is skipped there.
local SEE_THROUGH = { SpellVolley = true }

-- Subtracts the rectangle `cut` from `r`: up to four rectangles (above, below, left, right of it). Both are { x, y, w, h }.
local function without(r, cut)
	if not cut then
		return { r }
	end
	local out = {}
	local function add(x, y, w, h)
		if w > 0 and h > 0 then
			table.insert(out, { x = x, y = y, w = w, h = h })
		end
	end
	add(r.x, r.y, r.w, cut.y - r.y)
	add(r.x, cut.y + cut.h, r.w, r.y + r.h - (cut.y + cut.h))
	add(r.x, cut.y, cut.x - r.x, cut.h)
	add(cut.x + cut.w, cut.y, r.x + r.w - (cut.x + cut.w), cut.h)
	return out
end

-- The drawing plan of one stage: the operations turned into what the client makes (card arcade-hud-juice, review of 9e164b7). A tile
-- region is one clipping frame holding ONE tiled image (`a` tiled over the region) plus, for a checkered pair, only the `b` cells
-- (half the cells). Cells lying wholly under the opaque field are never made: the cut is the largest tile-aligned rectangle inside the
-- field, so every remaining region starts on the tile grid and the tiling keeps its phase. `sizeOf(sheet, name)` gives a sprite's
-- width and height in px. Entries: rect, sprite, bevel (as the ops) and
--   { op = "tile", sheet, a, b?, x, y, w, h, tw, th, cells = { { x, y } } }   (cells: `b` sprites, relative to the region)
function ArcadeScenery.plan(gameType: string, sw: number, sh: number, f, sizeOf, bands): Ops
	local out: Ops = {}
	local hide = not SEE_THROUGH[gameType]
	for _, op in ArcadeScenery.build(gameType, sw, sh, f, bands) do
		if op.op ~= "tile" then
			table.insert(out, op)
		else
			local tw, th = sizeOf(op.sheet, op.a)
			local cut
			if hide then
				-- (where the field covers the region's whole width or height, the cut runs to the region's edge: no partial tile is left)
				local x0 = if f.x <= op.x then op.x else op.x + math.ceil((f.x - op.x) / tw) * tw
				local x1 = if f.x + f.w >= op.x + op.w then op.x + op.w else op.x + math.floor((f.x + f.w - op.x) / tw) * tw
				local y0 = if f.y <= op.y then op.y else op.y + math.ceil((f.y - op.y) / th) * th
				local y1 = if f.y + f.h >= op.y + op.h then op.y + op.h else op.y + math.floor((f.y + f.h - op.y) / th) * th
				-- the cut must lie inside the op's own region too
				x0, y0 = math.max(x0, op.x), math.max(y0, op.y)
				x1, y1 = math.min(x1, op.x + op.w), math.min(y1, op.y + op.h)
				if x1 > x0 and y1 > y0 then
					cut = { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
				end
			end
			for _, r in without({ x = op.x, y = op.y, w = op.w, h = op.h }, cut) do
				local entry = { op = "tile", sheet = op.sheet, a = op.a, b = op.b, x = r.x, y = r.y, w = r.w, h = r.h, tw = tw, th = th, cells = {} }
				if op.b then
					local c0 = math.floor((r.x - op.x) / tw + 0.5)
					local r0 = math.floor((r.y - op.y) / th + 0.5)
					for j = 0, math.ceil(r.h / th) - 1 do
						for i = 0, math.ceil(r.w / tw) - 1 do
							if (c0 + i + r0 + j) % 2 == 1 then
								table.insert(entry.cells, { x = i * tw, y = j * th })
							end
						end
					end
				end
				table.insert(out, entry)
			end
		end
	end
	-- over the budget (a very large screen with small tiles): the checkered pairs lose their `b` cells, the biggest first, until it fits
	local budget = Config.ArcadeHud.StageBudget
	while ArcadeScenery.count(out) > budget do
		local biggest
		for _, e in out do
			if e.op == "tile" and #e.cells > 0 and (not biggest or #e.cells > #biggest.cells) then
				biggest = e
			end
		end
		if not biggest then
			break
		end
		biggest.cells = {}
	end
	return out
end

-- How many instances the client makes for a plan (a bevel is 4 frames, a tile region a clip frame, a tiled image and its `b` cells).
function ArcadeScenery.count(plan: Ops): number
	local n = 0
	for _, e in plan do
		if e.op == "bevel" then
			n += 4
		elseif e.op == "tile" then
			n += 2 + #e.cells
		else
			n += 1
		end
	end
	return n
end

-- Every sprite and sheet the stage names (for the spec that checks they exist).
function ArcadeScenery.games(): { string }
	local out = {}
	for name in BUILD do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

return ArcadeScenery
