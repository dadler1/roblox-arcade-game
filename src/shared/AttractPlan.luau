--!nonstrict
-- The attract mode of the Arcade's cabinet screens (docs/arcade-redesign.md, stage VR8): what an idle cabinet shows
-- while nobody sits at it. Pure, so Lune can test it: client/ArcadeAttract draws it on this client only.
--
--   AttractPlan.rects(gameType, step)   the scene at `step` (an integer, AttractPlan.stepAt(now) steps a second):
--                                        a list of { x, y, w, h, c } in 0..1 of the screen face, `c` a VenuePalette token
--   AttractPlan.blink(step)             is the PRESS START line lit at this step? (about 1.5 times a second)
--   AttractPlan.select(...)             which idle screens in range get a pooled SurfaceGui (the nearest, at most `max`)
--
-- Every scene is a few Frames moving on a simple rule (a snake round the border, snacks falling into a basket, a ball
-- arcing into a hoop, a runner jumping crates, a ball breaking bricks, a road with two cars), at most
-- AttractPlan.MaxRects of them, in the game's own identity colour. Nothing here owns an instance.

local VenuePalette = require(script.Parent.VenuePalette)

local AttractPlan = {}

AttractPlan.MaxRects = 16 -- a pooled screen builds this many Frames and never more
AttractPlan.Background = "Ink"
-- The cabinet shells hide the bottom quarter of the Screen part's face (measured 2026-11-03 in a playtest: about 74% of the
-- face is visible straight on), so the scenes are drawn in the top PlayHeight of it and PRESS START sits in the next band.
AttractPlan.PlayHeight = 0.6
AttractPlan.TextTop = 0.62
AttractPlan.TextHeight = 0.1
local DESIGN_HEIGHT = 0.84 -- the scenes below are laid out on a face of this height and scaled into PlayHeight

-- Steps a second: kept between 4 and 10 (the shared loop runs at 10 Hz at most).
function AttractPlan.stepsPerSecond(cfg: any): number
	return math.clamp(cfg.Fps, 4, 10)
end

function AttractPlan.stepAt(now: number, cfg: any): number
	return math.floor(now * AttractPlan.stepsPerSecond(cfg))
end

-- PRESS START: on for two steps, off for two, so at 6 steps a second it blinks 1.5 times a second (under the 3 Hz limit).
function AttractPlan.blink(step: number): boolean
	return (step // 2) % 2 == 0
end

local function r(x: number, y: number, w: number, h: number, c: string)
	return { x = x, y = y, w = w, h = h, c = c }
end

local function tri(phase: number): number -- 0 -> 1 -> 0 over phase 0..1
	local p = phase % 1
	return if p < 0.5 then p * 2 else (1 - p) * 2
end

local SCENES = {}

-- Snake: a six-cell snake circles an 8 x 5 grid; the fruit moves to a new cell every lap.
local SNAKE_COLS, SNAKE_ROWS = 8, 5
local SNAKE_PATH = {}
for cx = 0, SNAKE_COLS - 1 do
	table.insert(SNAKE_PATH, { cx, 0 })
end
for cy = 1, SNAKE_ROWS - 1 do
	table.insert(SNAKE_PATH, { SNAKE_COLS - 1, cy })
end
for cx = SNAKE_COLS - 2, 0, -1 do
	table.insert(SNAKE_PATH, { cx, SNAKE_ROWS - 1 })
end
for cy = SNAKE_ROWS - 2, 1, -1 do
	table.insert(SNAKE_PATH, { 0, cy })
end
local SNAKE_FRUIT = { { 3, 2 }, { 5, 1 }, { 2, 3 }, { 6, 3 } }
local function cell(cx: number, cy: number, c: string)
	return r(0.1 + cx * 0.1, 0.04 + cy * 0.16, 0.085, 0.14, c)
end
SCENES.Snake = function(step: number)
	local n = #SNAKE_PATH
	local out = {}
	local lap = step // n
	local fruit = SNAKE_FRUIT[lap % #SNAKE_FRUIT + 1]
	table.insert(out, cell(fruit[1], fruit[2], "Magenta"))
	for i = 5, 0, -1 do
		local p = SNAKE_PATH[(step - i) % n + 1]
		table.insert(out, cell(p[1], p[2], if i == 0 then "Pearl" else "Lime"))
	end
	return out
end

-- Snack Drop: five snacks fall in four lanes while the basket slides under them.
local DROP_COLORS = { "Sun", "Coral", "Peach", "Sun", "Magenta" }
SCENES.SnackDrop = function(step: number)
	local out = {}
	for i = 1, 5 do
		local lane = (i * 3) % 4
		local y = ((step * 0.045 + i * 0.21) % 1) * 0.66 + 0.02
		table.insert(out, r(0.14 + lane * 0.21, y, 0.09, 0.1, DROP_COLORS[i]))
	end
	local bx = 0.5 + 0.34 * math.sin(step * 0.21)
	table.insert(out, r(bx - 0.13, 0.74, 0.26, 0.08, "Pearl"))
	return out
end

-- Basket Toss: a ball arcs from the left into the hoop, the rim flashes on a score, then another ball goes up.
SCENES.BasketToss = function(step: number)
	local cycle = 26
	local t = (step % cycle) / cycle
	local out = {}
	local scored = t > 0.9
	table.insert(out, r(0.84, 0.14, 0.04, 0.34, "Pearl")) -- backboard
	table.insert(out, r(0.64, 0.45, 0.2, 0.035, if scored then "Sun" else "Orange")) -- rim
	table.insert(out, r(0, 0.82, 1, 0.02, "Violet")) -- floor
	local bx = 0.08 + t * 0.62
	local by = 0.74 + (0.38 - 0.74) * t - 0.32 * 4 * t * (1 - t)
	table.insert(out, r(bx, by, 0.08, 0.1, "Orange"))
	return out
end

-- Run and Escape: a runner jumps three crates sliding in while a chaser keeps its distance behind.
SCENES.RunEscape = function(step: number)
	local out = {}
	local runnerX = 0.28
	local lift = 0
	local crates = {}
	for i = 1, 3 do
		local x = 1.1 - ((step * 0.03 + i * 0.4) % 1.2)
		table.insert(crates, x)
		local d = (x - runnerX) / 0.16
		if math.abs(d) < 1 then
			lift = math.max(lift, 0.26 * (1 - d * d))
		end
	end
	table.insert(out, r(0, 0.78, 1, 0.04, "Violet")) -- ground
	for _, x in crates do
		table.insert(out, r(x, 0.62, 0.08, 0.16, "Coral"))
	end
	table.insert(out, r(runnerX, 0.58 - lift, 0.09, 0.2, "Purple"))
	table.insert(out, r(0.06 + 0.02 * math.sin(step * 0.5), 0.56, 0.11, 0.22, "Magenta")) -- the chaser
	return out
end

-- Brick Buddies: four columns of three bricks; the ball bounces round and the bricks go one by one, then they return.
local BRICK_ROW_COLORS = { "Orange", "Sun", "Magenta" }
SCENES.BrickBuddies = function(step: number)
	local cycle = 60
	local k = step % cycle
	local out = {}
	for row = 0, 2 do
		for col = 0, 3 do
			local index = row * 4 + col
			if k < 8 + index * 4 then
				table.insert(out, r(0.1 + col * 0.2, 0.06 + row * 0.12, 0.18, 0.1, BRICK_ROW_COLORS[row + 1]))
			end
		end
	end
	local bx = tri(step * 0.047) * 0.88 + 0.02
	local by = tri(step * 0.071) * 0.4 + 0.42
	table.insert(out, r(bx, by, 0.05, 0.07, "Pearl"))
	table.insert(out, r(math.clamp(bx - 0.1, 0, 0.7), 0.76, 0.2, 0.05, "Lime")) -- the paddle follows the ball
	return out
end

-- Mountain Racers: a road with scrolling dashes, your racer weaving and a rival coming down.
SCENES.MountainRacers = function(step: number)
	local out = {}
	table.insert(out, r(0.25, 0, 0.5, DESIGN_HEIGHT, "Trim"))
	table.insert(out, r(0.25, 0, 0.012, DESIGN_HEIGHT, "Cyan"))
	table.insert(out, r(0.738, 0, 0.012, DESIGN_HEIGHT, "Cyan"))
	for i = 0, 3 do
		table.insert(out, r(0.485, ((step * 0.05 + i * 0.25) % 1) * 0.84 - 0.04, 0.03, 0.1, "Pearl"))
	end
	table.insert(out, r(0.36 + 0.1 * math.sin(step * 0.16) + 0.1, 0.62, 0.08, 0.14, "Coral"))
	table.insert(out, r(0.46 + 0.12 * math.sin(step * 0.11 + 2), ((step * 0.03) % 1) * 0.9 - 0.1, 0.08, 0.14, "Purple"))
	return out
end

AttractPlan.Games = {}
for name in SCENES do
	table.insert(AttractPlan.Games, name)
end
table.sort(AttractPlan.Games)

function AttractPlan.hasScene(gameType: string?): boolean
	return SCENES[gameType or ""] ~= nil
end

-- The scene of `gameType` at `step`: its rects, or an empty list for a game without one.
function AttractPlan.rects(gameType: string?, step: number): { any }
	local scene = SCENES[gameType or ""]
	if not scene then
		return {}
	end
	local k = AttractPlan.PlayHeight / DESIGN_HEIGHT
	local out = scene(step)
	for _, rect in out do
		rect.y *= k
		rect.h *= k
	end
	return out
end

-- The colour a game wears on its PRESS START line: its identity colour (VenuePalette.GameColors), Magenta otherwise.
function AttractPlan.accent(gameType: string?): string
	return VenuePalette.GameColors[gameType or ""] or "Magenta"
end

-- Which screens get a pooled SurfaceGui: of `candidates` ({ pos, idle }), the idle ones within `range` of `camera`,
-- nearest first, at most `max`. Returns the chosen candidates' indexes.
function AttractPlan.select(candidates: { any }, camera: any, range: number, max: number): { number }
	local near = {}
	for i, c in candidates do
		if c.idle then
			local d = (c.pos - camera).Magnitude
			if d <= range then
				table.insert(near, { i = i, d = d })
			end
		end
	end
	table.sort(near, function(a, b)
		if a.d ~= b.d then
			return a.d < b.d
		end
		return a.i < b.i
	end)
	local out = {}
	for k = 1, math.min(max, #near) do
		out[k] = near[k].i
	end
	return out
end

-- A bank of one game must not move in lockstep: each cabinet starts its scene at its own offset (from its name).
function AttractPlan.offset(name: string): number
	local h = 0
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 997
	end
	return h % 60
end

return AttractPlan
