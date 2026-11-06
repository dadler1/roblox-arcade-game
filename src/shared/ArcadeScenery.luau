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

-- The stage of one game for a screen of sw x sh px with its field `f` ({ x, y, w, h } from the screen's corner).
function ArcadeScenery.build(gameType: string, sw: number, sh: number, f): Ops
	local build = BUILD[gameType]
	assert(build, "ArcadeScenery: unknown game " .. tostring(gameType))
	local ops: Ops = {}
	build(sw, sh, f, ops)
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
function ArcadeScenery.plan(gameType: string, sw: number, sh: number, f, sizeOf): Ops
	local out: Ops = {}
	local hide = not SEE_THROUGH[gameType]
	for _, op in ArcadeScenery.build(gameType, sw, sh, f) do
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
