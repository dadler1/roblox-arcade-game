--!nonstrict
-- The Arcade's hanging signs (docs/arcade-redesign.md, stage VR4 follow-up): one themed sign for each entry
-- of layout.sections and layout.roomSigns, as plain data like the rest of Shared/ArcadeDressPlan. A sign
-- is not a text rectangle but a shaped body with a marquee bulb border, a dark text plate with the name,
-- a colour edge light and a big pixel icon, so each section can be told from a distance without reading:
--
--   Snake Square  pill (a rounded end each side), a pixel snake and its apple, lime
--   Drop Corner   ticket with clipped corners and a perforation, falling candy blocks, sun yellow
--   Escape Alley  arrow, a running figure and caution chevrons, purple
--   Buddy Lounge  stepped theatre arch, two figures holding hands, orange
--   Buddy Nook    scalloped awning, two hearts, orange (and magenta)
--   Raceway       checker-edged board, a checkered flag and a speed dial, cyan
--   Sports Court  a ball with a hoop and backboard, red and white
--
-- Everything is built from boxes, rolled bars, round discs and triangles (the dresser turns them into
-- parts). The signs hang by two or four chains from the ceiling and keep the hook the layout gives
-- (position, width, yaw); the height is the room's: the top of a sign hangs at least ChainClear under the
-- ceiling. The bulbs carry a `bulb` index along the outline; the client lights every third one and steps
-- the pattern (client/ArcadeSigns, Shared/SignMotion), so the border chases at 5 steps a second near the camera.
--
-- Local frame of a sign: u along the sign's width (right of a viewer on the +yaw side), v up from the hook's
-- y, w depth (the sign faces (sin yaw, cos yaw)). Text is on a plate on both faces.

local ArcadeSignPlan = {}

ArcadeSignPlan.MaxHeight = 4.6
ArcadeSignPlan.ChainClear = 1.2 -- the top of the body is at least this far under the ceiling
ArcadeSignPlan.BulbPitch = 2.4 -- studs between bulbs along the outline
ArcadeSignPlan.BulbSize = 0.36
ArcadeSignPlan.FontAdvance = 0.6 -- the Arcade font's mean advance as a fraction of its line height (a little more than the measured 0.55)
ArcadeSignPlan.TextFill = 0.84 -- the letters are this much of the text plate's height at most
ArcadeSignPlan.Depth = 0.5 -- body thickness; bulbs and icons stand a little proud of it on both faces
ArcadeSignPlan.Shapes = { "pill", "ticket", "arrow", "arch", "awning", "checker", "ball" }

-- How tall letters can be on a plate `plateW` x `plateH`: by its height, or by the width the word needs.
function ArcadeSignPlan.letterHeight(text: string, plateW: number, plateH: number): number
	return math.min(plateH * ArcadeSignPlan.TextFill, plateW * 0.92 / (math.max(#text, 1) * ArcadeSignPlan.FontAdvance))
end

-- Pixel icons, top row first; every character that is not "." is a lit cell. The style of a character is in the
-- sign's own table (`a` is the accent colour, `w` pale, `m` magenta, `r` red, `p` pole).
local ICONS = {
	snake = { ".#####.", ".#.....", ".#####.", ".....#.", "o####h." },
	drop = { "##.ww", "##.ww", ".mm..", ".mm..", "#####" },
	runner = { "..##..", "..##..", ".####.", "#.##..", "..##..", ".#..#.", "#....#" },
	pair = { "..#...#..", ".###.###.", "#.#www#.#", "..#...#..", ".#.#.#.#." },
	hearts = { ".#.#...m.m.", "#####.mmmmm", ".###...mmm.", "..#.....m.." },
	flag = { "pawawaw", "pwawawa", "pawawaw", "pwawawa" },
}
ArcadeSignPlan.Icons = ICONS

-- Points evenly spaced along a closed polygon of { u, v }.
local function walk(poly: { any }, pitch: number): { any }
	local cum, total = {}, 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		total += math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
		cum[i] = total
	end
	local n = math.max(3, math.floor(total / pitch + 0.5))
	local out = {}
	for k = 0, n - 1 do
		local target = k * total / n
		local e = 1
		while cum[e] < target - 1e-9 do
			e += 1
		end
		local p, q = poly[e], poly[e % #poly + 1]
		local start = if e == 1 then 0 else cum[e - 1]
		local f = (target - start) / math.max(cum[e] - start, 1e-9)
		out[k + 1] = { p[1] + (q[1] - p[1]) * f, p[2] + (q[2] - p[2]) * f }
	end
	return out
end

-- Points of an arc, in degrees (0 = +u, 90 = up), `steps` segments.
local function arc(cu: number, cv: number, r: number, a0: number, a1: number, steps: number): { any }
	local out = {}
	for i = 0, steps do
		local a = math.rad(a0 + (a1 - a0) * i / steps)
		out[#out + 1] = { cu + r * math.cos(a), cv + r * math.sin(a) }
	end
	return out
end

local function slug(name: string): string
	return (string.gsub(name, "[^%w]", ""))
end

-- Adds the sign for `e` (an entry of layout.sections or layout.roomSigns) to the plan.
function ArcadeSignPlan.add(plan: any, layout: any, e: any, accentStyle: (string) -> string)
	local s = e.sign
	local ceiling = layout.ceilingY[e.zone]
	local shape = e.shape or ArcadeSignPlan.ShapeOf[e.name]
	local id = "Blade_" .. slug(e.name)
	local W = s.width
	local H = math.min(e.height or ArcadeSignPlan.MaxHeight, 2 * (ceiling - s.y - ArcadeSignPlan.ChainClear))
	local style = accentStyle(e.accent)
	local c, sn = math.cos(math.rad(s.yaw)), math.sin(math.rad(s.yaw))
	local I = 0.32 -- how far inside the edge the bulbs run

	local function pt(u: number, v: number, w: number): (number, number, number)
		return s.x + c * u + sn * w, s.y + v, s.z - sn * u + c * w
	end
	local function box(name: string, st: string, u: number, v: number, su: number, sv: number, sw: number, extra: any?)
		local x, y, z = pt(u, v, 0)
		local part = { name = id .. "_" .. name, group = id, style = st, x = x, y = y, z = z, sx = su, sy = sv, sz = sw, yaw = s.yaw, roll = 0 }
		for k, val in extra or {} do
			part[k] = val
		end
		table.insert(plan.parts, part)
		return part
	end
	-- a bar in the sign's plane from (u1, v1) to (u2, v2)
	local function bar(name: string, st: string, u1: number, v1: number, u2: number, v2: number, thick: number, depth: number)
		local x, y, z = pt((u1 + u2) / 2, (v1 + v2) / 2, 0)
		table.insert(plan.parts, {
			name = id .. "_" .. name,
			group = id,
			style = st,
			x = x,
			y = y,
			z = z,
			sx = math.sqrt((u2 - u1) ^ 2 + (v2 - v1) ^ 2) + thick * 0.7,
			sy = thick,
			sz = depth,
			yaw = s.yaw,
			roll = math.deg(math.atan2(v2 - v1, u2 - u1)),
		})
	end
	-- a round disc facing along the sign's depth
	local function disc(name: string, st: string, u: number, v: number, diameter: number, thick: number)
		return box(name, st, u, v, diameter, diameter, thick, { round = "z" })
	end
	-- a flat triangle (two wedges) with its corners in the sign's plane
	local function tri(name: string, st: string, a: any, b: any, cc: any, thick: number)
		local function world(p: any): any
			local x, y, z = pt(p[1], p[2], 0)
			return { x, y, z }
		end
		local wa, wb, wc = world(a), world(b), world(cc)
		local size = math.max(math.abs(a[1] - b[1]), math.abs(b[1] - cc[1]), math.abs(a[2] - b[2]), math.abs(b[2] - cc[2]), 0.5)
		table.insert(plan.parts, {
			name = id .. "_" .. name,
			group = id,
			style = st,
			tri = true,
			a = wa,
			b = wb,
			c = wc,
			thick = thick,
			x = (wa[1] + wb[1] + wc[1]) / 3,
			y = (wa[2] + wb[2] + wc[2]) / 3,
			z = (wa[3] + wb[3] + wc[3]) / 3,
			sx = size,
			sy = size,
			sz = size,
			yaw = 0,
			roll = 0,
		})
	end
	-- an icon from a pattern: runs of one character on a row become one box
	local function pixels(prefix: string, rows: { string }, cell: number, u0: number, vc: number, styles: any)
		for r, row in rows do
			local v = vc + ((#rows - 1) / 2 - (r - 1)) * cell
			local col = 1
			while col <= #row do
				local ch = string.sub(row, col, col)
				if ch == "." then
					col += 1
				else
					local last = col
					while last < #row and string.sub(row, last + 1, last + 1) == ch do
						last += 1
					end
					local n = last - col + 1
					box(("%s%d_%d"):format(prefix, r, col), styles[ch] or style, u0 + (col - 1 + n / 2) * cell, v, n * cell - 0.03, cell - 0.03, 0.74)
					col = last + 1
				end
			end
		end
	end
	local bulbCount = 0
	local function bulbs(poly: { any })
		for _, p in walk(poly, ArcadeSignPlan.BulbPitch) do
			bulbCount += 1
			box(("Bulb%02d"):format(bulbCount), style, p[1], p[2], ArcadeSignPlan.BulbSize, ArcadeSignPlan.BulbSize, 0.74, { bulb = bulbCount })
		end
	end

	local D = ArcadeSignPlan.Depth
	local plate -- { u0, u1, vc, h }
	local chainsAt = { -(W / 2 - 2.5), W / 2 - 2.5 } -- where the chains hang
	local chainBase = function(_: number): number
		return H / 2
	end
	local lowest = -H / 2 -- the bottom of the whole sign (the edge light hangs under it)
	local bound = H -- the tallest part of the sign, for clearance checks

	if shape == "pill" then
		local r = H / 2
		local L = W - H
		box("Body", "panel", 0, 0, L, H, D)
		disc("CapLeft", "panel", -L / 2, 0, H, D)
		disc("CapRight", "panel", L / 2, 0, H, D)
		local rb = r - I
		local poly = {}
		for _, p in arc(L / 2, 0, rb, 90, -90, 10) do
			table.insert(poly, p)
		end
		for _, p in arc(-L / 2, 0, rb, 270, 90, 10) do
			table.insert(poly, p)
		end
		bulbs(poly)
		local iconCell = 0.62
		pixels("Icon", ICONS.snake, iconCell, -L / 2 + 0.5, 0, { ["#"] = style, h = "neonWhite", o = "neonRed" })
		plate = { -L / 2 + 0.5 + 7 * iconCell + 0.5, W / 2 - r - 0.6, 0, H - 1.2 }
		chainsAt = { -(L / 2 - 1), L / 2 - 1, -(L / 6), L / 6 }
	elseif shape == "ticket" then
		local cc = 0.8
		box("Body", "panel", 0, 0, W, H - 2 * cc, D)
		box("BodyTop", "panel", 0, H / 2 - cc / 2, W - 2 * cc, cc, D)
		box("BodyBottom", "panel", 0, -H / 2 + cc / 2, W - 2 * cc, cc, D)
		for _, sx in { -1, 1 } do
			for _, sv in { -1, 1 } do
				local u, v = sx * W / 2, sv * H / 2
				tri(("Clip%d%d"):format(sx + 2, sv + 2), "panel", { u - sx * cc, v - sv * cc }, { u, v - sv * cc }, { u - sx * cc, v }, D)
			end
		end
		local hw, hh, ci = W / 2 - I, H / 2 - I, cc - 0.1
		bulbs({ { -hw + ci, hh }, { hw - ci, hh }, { hw, hh - ci }, { hw, -hh + ci }, { hw - ci, -hh }, { -hw + ci, -hh }, { -hw, -hh + ci }, { -hw, hh - ci } })
		local cell = 0.5
		local iconU = -W / 2 + 1.4
		pixels("Icon", ICONS.drop, cell, iconU, 0, { ["#"] = style, m = "neonMagenta", w = "neonWhite" })
		local perf = iconU + #ICONS.drop[1] * cell + 0.45 -- the tear-off line
		for k = 1, 4 do
			box("Perf" .. k, style, perf, (k - 2.5) * 0.62, 0.16, 0.34, 0.74)
		end
		plate = { perf + 0.4, W / 2 - 1.2, 0, H - 1.2 }
	elseif shape == "arrow" then
		local hd = H * 0.6
		local x1 = W / 2 - hd
		box("Body", "panel", (x1 - W / 2) / 2, 0, x1 + W / 2, H, D)
		tri("Head", "panel", { x1, H / 2 }, { x1, -H / 2 }, { W / 2, 0 }, D)
		local hh = H / 2 - I
		bulbs({ { -W / 2 + I, hh }, { x1, hh }, { W / 2 - I, 0 }, { x1, -hh }, { -W / 2 + I, -hh } })
		local cell = 0.4
		pixels("Icon", ICONS.runner, cell, -W / 2 + 1.3, 0, { ["#"] = style })
		for k = 1, 2 do -- caution chevrons between the runner and the name
			local u = -W / 2 + 1.3 + 6 * cell + 0.7 + (k - 1) * 1.1
			bar(("Chevron%da"):format(k), "neonSun", u - 0.45, 0.75, u + 0.35, 0, 0.26, 0.74)
			bar(("Chevron%db"):format(k), "neonSun", u - 0.45, -0.75, u + 0.35, 0, 0.26, 0.74)
		end
		plate = { -W / 2 + 1.3 + 6 * cell + 0.7 + 2.2 + 0.2, x1 - 0.8, 0, H - 1.2 }
		chainsAt = { -(W / 2 - 3), x1 - 1, -(W / 2 - 3) / 3, (x1 - 1) / 3 }
	elseif shape == "arch" then
		local a = 1.4
		local vA, vB = -0.05 * H, 0.4 * H
		box("Tier1", "panel", 0, (vA - H / 2) / 2, W, vA + H / 2, D)
		box("Tier2", "panel", 0, (vB + vA) / 2, W - 2 * a, vB - vA, D)
		box("Tier3", "panel", 0, (H / 2 + vB) / 2, W - 4 * a, H / 2 - vB, D)
		local h = W / 2
		bulbs({
			{ h - I, -H / 2 + I },
			{ h - I, vA - I },
			{ h - a - I, vA - I },
			{ h - a - I, vB - I },
			{ h - 2 * a - I, vB - I },
			{ h - 2 * a - I, H / 2 - I },
			{ -h + 2 * a + I, H / 2 - I },
			{ -h + 2 * a + I, vB - I },
			{ -h + a + I, vB - I },
			{ -h + a + I, vA - I },
			{ -h + I, vA - I },
			{ -h + I, -H / 2 + I },
		})
		local cell = 0.5
		local iconU = -W / 2 + a + 0.9
		pixels("Icon", ICONS.pair, cell, iconU, -0.1, { ["#"] = style, w = "neonWhite" })
		plate = { iconU + #ICONS.pair[1] * cell + 0.6, h - 2 * a - I - 0.5, -0.1, H - 1.9 }
		chainsAt = { -(h - 2 * a - 1.5), h - 2 * a - 1.5, -(h - 2 * a - 1.5) / 3, (h - 2 * a - 1.5) / 3 }
	elseif shape == "awning" then
		H = math.max(H, 5.2)
		H = math.min(H, 2 * (ceiling - s.y - ArcadeSignPlan.ChainClear))
		local n = math.max(4, math.floor(W / 3))
		local d = W / n
		local bodyH = H - d / 2
		local vb = H / 2 - bodyH -- the body's bottom edge, where the scallops hang from
		box("Body", "panel", 0, H / 2 - bodyH / 2, W, bodyH, D)
		for k = 1, n do
			disc("Scallop" .. k, "panel", -W / 2 + d * (k - 0.5), vb, d, D)
		end
		local poly = { { -W / 2 + I, H / 2 - I }, { W / 2 - I, H / 2 - I }, { W / 2 - I, vb } }
		for k = n, 1, -1 do
			for _, p in arc(-W / 2 + d * (k - 0.5), vb, d / 2 - I, 0, -180, 8) do
				table.insert(poly, p)
			end
		end
		table.insert(poly, { -W / 2 + I, vb })
		bulbs(poly)
		local cell = 0.5
		pixels("Icon", ICONS.hearts, cell, -W / 2 + 1.0, 0.6, { ["#"] = style, m = "neonMagenta" })
		plate = { -W / 2 + 1.0 + 11 * cell + 0.6, W / 2 - 1.2, 0.6, 2.8 }
		lowest = vb - d / 2
		bound = H
	elseif shape == "checker" then
		box("Body", "panel", 0, 0, W, H, D)
		local cell = 1.0
		local n = math.floor(W / cell)
		for k = 1, n do
			local u = -W / 2 + (k - 0.5) * cell
			if k % 2 == 1 then -- the top row lights on the odd cells, the bottom row on the even ones: a checker
				bulbCount += 1
				box(("CheckTop%02d"):format(k), if k % 4 == 1 then "neonWhite" else style, u, H / 2 - 0.5, cell - 0.04, cell - 0.04, 0.74, { bulb = bulbCount })
			else
				bulbCount += 1
				box(
					("CheckBottom%02d"):format(k),
					if k % 4 == 2 then "neonWhite" else style,
					u,
					-H / 2 + 0.5,
					cell - 0.04,
					cell - 0.04,
					0.74,
					{ bulb = bulbCount }
				)
			end
		end
		local fc = 0.55
		pixels("Flag", ICONS.flag, fc, -W / 2 + 0.9, 0, { a = style, w = "neonWhite", p = "neonWhite" })
		-- the speed dial: a ring, a dark face and a needle
		local du = W / 2 - 1.9
		disc("DialRing", style, du, 0, 2.5, 0.7)
		disc("DialFace", "panel", du, 0, 2.0, 0.76)
		bar("DialNeedle", "neonRed", du - 0.2, -0.3, du + 0.6, 0.6, 0.18, 0.8)
		plate = { -W / 2 + 0.9 + 7 * fc + 0.6, du - 1.25 - 0.5, 0, H - 2.1 }
	elseif shape == "ball" then
		local bd = H * 1.26 -- the ball is bigger than the board
		local bu = -W / 2 + bd / 2
		box("Body", "panel", (bu + bd / 2 - 0.2 + W / 2) / 2 - 0.0, 0, W / 2 - (bu + bd / 2 - 0.2), H, D)
		disc("Ball", "neonRed", bu, 0, bd, D)
		disc("BallCore", "panel", bu, 0, bd - 0.5, D + 0.04)
		disc("BallFace", "neonRed", bu, 0, bd - 0.9, D + 0.08)
		box("SeamAcross", "panel", bu, 0, bd - 0.5, 0.2, D + 0.14)
		box("SeamDown", "panel", bu, 0, 0.2, bd - 0.5, D + 0.14)
		-- the two curved seams of a basketball: arcs bulging toward the middle from each side
		local face = (bd - 0.9) / 2
		for side, sg in { -1, 1 } do
			local pts = arc(bu + sg * 1.45 * face, 0, face * 1.05, if sg < 0 then -42 else 138, if sg < 0 then 42 else 222, 4)
			for k = 1, #pts - 1 do
				bar(("Seam%d_%d"):format(side, k), "panel", pts[k][1], pts[k][2], pts[k + 1][1], pts[k + 1][2], 0.2, D + 0.14)
			end
		end
		local left = bu + bd / 2 + 0.2
		local hh = H / 2 - I
		bulbs({ { left + I, hh }, { W / 2 - I, hh }, { W / 2 - I, -hh }, { left + I, -hh } })
		-- the hoop: backboard, a red target square, the rim and a net
		local hu = W / 2 - 2.3
		box("Backboard", "neonWhite", hu, 0.55, 2.6, 1.9, 0.74)
		box("Target", "panel", hu, 0.55, 1.2, 0.9, 0.78)
		box("Rim", "neonRed", hu, -0.55, 1.5, 0.18, 0.8)
		for k = -1, 1 do
			bar("Net" .. (k + 2), "neonWhite", hu + k * 0.5, -0.65, hu + k * 0.3, -1.4, 0.1, 0.7)
		end
		plate = { left + 0.6, hu - 1.3 - 0.6, 0, H - 1.2 }
		lowest = -bd / 2
		bound = bd
		chainsAt = { bu * 0.82, W / 2 - 2.5, bu * 0.82 / 3 + 3, (W / 2 - 2.5) / 3 + 2 }
		chainBase = function(u: number): number
			local dx = u - bu
			if math.abs(dx) < bd / 2 then
				return math.sqrt(bd * bd / 4 - dx * dx)
			end
			return H / 2
		end
	else
		error("ArcadeSignPlan: no shape for the sign " .. tostring(e.name))
	end

	-- the text plate (dark, a little proud of the body) and the colour edge light under the sign
	local plateW = plate[2] - plate[1]
	box("Plate", "plate", (plate[1] + plate[2]) / 2, plate[3], plateW, plate[4], D + 0.06)
	local text = string.upper(e.name)
	for _, face in { "Front", "Back" } do
		table.insert(plan.texts, { part = id .. "_Plate", face = face, text = text, accent = e.accent, font = "Arcade" })
	end
	box("Under", style, 0, lowest - 0.14, W * 0.6, 0.14, 0.2)

	-- the chains: from the top of the body (or of the ball) to the ceiling
	local chains = 0
	for _, u in chainsAt do
		chains += 1
		local base = chainBase(u)
		local len = ceiling - (s.y + base)
		local x, y, z = pt(u, base + len / 2, 0)
		table.insert(plan.parts, {
			name = id .. "_Chain" .. chains,
			group = id,
			style = "chain",
			x = x,
			y = y,
			z = z,
			sx = 0.2,
			sy = len,
			sz = 0.2,
			yaw = s.yaw,
			roll = 0,
			base = base,
		})
	end

	table.insert(plan.lights, { id = id .. "_Fill", host = id .. "_Under", role = "Fill", color = e.accent, brightness = 1.1, range = 26 })
	table.insert(plan.blades, {
		id = id,
		name = e.name,
		text = text,
		zone = e.zone,
		accent = e.accent,
		shape = shape,
		x = s.x,
		y = s.y,
		z = s.z,
		width = W,
		height = bound,
		bodyHeight = H,
		yaw = s.yaw,
		ceiling = ceiling,
		plate = { u0 = plate[1], u1 = plate[2], v = plate[3], h = plate[4] },
		letter = ArcadeSignPlan.letterHeight(text, plateW, plate[4]),
		bulbs = bulbCount,
		chains = chains,
		lowest = lowest,
	})
end

-- The shape of each sign, by name (the layout gives the hook and the colour; the look is the plan's).
ArcadeSignPlan.ShapeOf = {
	["Snake Square"] = "pill",
	["Drop Corner"] = "ticket",
	["Escape Alley"] = "arrow",
	["Buddy Lounge"] = "arch",
	["Buddy Nook"] = "awning",
	["Raceway"] = "checker",
	["Sports Court"] = "ball",
}

return ArcadeSignPlan
