--!nonstrict
-- Billboard sprites for the two 3D arcade games (card arcade-replay-3d, R-0033, decision D5): a retro sprite is drawn as a flat image at
-- the screen point a world point projects to, at a whole-number scale of its art pixels (a distant sprite is 1x, a near one 2x or 3x, the
-- way the old racing cabinets stepped their sprites), so the 3D parts keep the road and the floor and the sprites keep the look.
-- Pure arithmetic on plain {x, y, z} tables, so Lune tests it (tests/specs/billboard.spec). Presentation only: nothing here is read by a
-- sim, a server module or a payout.

local Billboard = {}

local NEAR = 0.5 -- nearer than this (depth along the look vector) is not drawn

-- A camera: its position and basis (plain {x, y, z} tables), the vertical field of view and the viewport size in px.
function Billboard.camera(pos, right, up, look, fovDeg: number, w: number, h: number)
	return { pos = pos, right = right, up = up, look = look, f = (h / 2) / math.tan(math.rad(fovDeg) / 2), w = w, h = h }
end

-- Where a world point lands in the viewport: x and y in px from its top-left, the depth along the look vector, and px per world unit at
-- that depth (to size a sprite). nil when the point is behind the camera or nearer than NEAR.
function Billboard.project(cam, x: number, y: number, z: number): (number?, number?, number?, number?)
	local p = cam.pos
	local rx, ry, rz = x - p[1], y - p[2], z - p[3]
	local depth = rx * cam.look[1] + ry * cam.look[2] + rz * cam.look[3]
	if depth < NEAR then
		return nil, nil, nil, nil
	end
	local sx = cam.w / 2 + (rx * cam.right[1] + ry * cam.right[2] + rz * cam.right[3]) / depth * cam.f
	local sy = cam.h / 2 - (rx * cam.up[1] + ry * cam.up[2] + rz * cam.up[3]) / depth * cam.f
	return sx, sy, depth, cam.f / depth
end

-- The scale of a sprite: `px` is how wide (or tall) the thing would be at true scale, `native` the sprite's own width (or height) in px.
-- Near things step 1x, 2x, 3x up to `maxScale` (a whole number, so pixel art never smears); a far thing is drawn at half size (the art
-- pixels become 1.5 px) and a speck under a third of the sprite is not drawn at all (0).
function Billboard.scale(px: number, native: number, maxScale: number): number
	local k = px / native
	if k < 0.3 then
		return 0
	elseif k < 0.75 then
		return 0.5
	end
	return math.clamp(math.floor(k + 0.5), 1, maxScale)
end

-- A ZIndex that puts nearer sprites over farther ones (sibling order in one layer). Depth in world units.
function Billboard.zIndex(depth: number): number
	return math.clamp(1000 - math.floor(depth * 4), 1, 999)
end

-- Where Snack Drop's arena may be drawn, in field px: below the shell's top bar (`layout.safeTop`), clear of the move keycap (to its right
-- on a wide field, above it on a tall one) and, on a wide field, above the bottom tab at the right corner. `layout` is an
-- ArcadeLayout result; `tuning` is Config.ArcadeHud.Tuning.SnackDrop (FitMargin, PadGap). Returns { x, y, w, h }. The game and its
-- spec both call this, so the spec checks the game's own region.
function Billboard.snackRegion(layout, tuning)
	local field = layout.field
	local isWide = field.w > field.h
	local top = layout.safeTop - field.y
	local left, right, bottom = tuning.FitMargin, field.w - tuning.FitMargin, field.h - tuning.FitMargin
	local pad = layout.pads and layout.pads[1]
	if isWide then
		if pad then
			left = pad.x - field.x + pad.w + tuning.PadGap
		end
		for _, strip in layout.strips or {} do
			if strip.edge == "bottom" and strip.kind ~= "bar" and strip.x - field.x + strip.w > right - 120 then
				bottom = math.min(bottom, strip.y - field.y - tuning.FitMargin)
			end
		end
	elseif pad then
		bottom = pad.y - field.y - tuning.PadGap
	end
	return { x = left, y = top, w = math.floor((right - left) / 3) * 3, h = math.floor((bottom - top) / 3) * 3 }
end

-- Snack Drop's snack counter (card 05a4d7): wooden shelves of the game's own snacks fill the floor a tall screen leaves under the arena.
-- One row per RowPx of room, MaxRows at most, a shelf and its lip (Parts = 2 instances) and a snack every StepPx across the field less
-- SideMargin at each side. The game builds exactly these (client/Games/SnackDrop), and the stage budget counts them (arcadescreens.spec),
-- so the 60 to 80 instances on a tall screen are no longer outside the budget.
Billboard.Shelf = { MaxRows = 3, RowPx = 60, StepPx = 54, SideMargin = 12, Parts = 2 }

-- The shelves between `top` and `bottom` (field px) on a field `fieldW` wide: { rows, count (snacks a row), x0 (the first snack's x),
-- instances (every frame and sprite they make) }.
function Billboard.shelfPlan(top: number, bottom: number, fieldW: number)
	local S = Billboard.Shelf
	local rows = math.max(0, math.min(S.MaxRows, (bottom - top) // S.RowPx))
	local count = math.max(0, (fieldW - 2 * S.SideMargin) // S.StepPx)
	local x0 = math.floor((fieldW - count * S.StepPx + 30) / 6) * 3
	return { rows = rows, count = count, x0 = x0, instances = rows * (S.Parts + count) }
end

-- The most instances the shelves ever make on a field `fieldW` wide (all MaxRows rows).
function Billboard.shelfInstancesMax(fieldW: number): number
	local S = Billboard.Shelf
	return Billboard.shelfPlan(0, S.MaxRows * S.RowPx, fieldW).instances
end

-- The basis of a camera looking toward -z and down by `pitchDeg` (Snack Drop's fixed view): right, up, look.
function Billboard.downBasis(pitchDeg: number)
	local p = math.rad(pitchDeg)
	return { 1, 0, 0 }, { 0, math.cos(p), -math.sin(p) }, { 0, -math.sin(p), -math.cos(p) }
end

local function bounds(cam, points)
	local minx, miny, maxx, maxy = math.huge, math.huge, -math.huge, -math.huge
	for _, q in points do
		local sx, sy = Billboard.project(cam, q[1], q[2], q[3])
		if not sx then
			return nil
		end
		minx, maxx = math.min(minx, sx), math.max(maxx, sx)
		miny, maxy = math.min(miny, sy), math.max(maxy, sy)
	end
	return minx, miny, maxx, maxy
end

-- The fixed camera for an arena seen from above and in front: looks toward -z, down by `pitchDeg`, aimed at (0, 0, zTarget) from
-- `distance` away. Returns the camera and where it sits.
local function arenaCamera(fovDeg: number, pitchDeg: number, w: number, h: number, distance: number, zTarget: number)
	local right, up, look = Billboard.downBasis(pitchDeg)
	local pos = { -look[1] * distance, -look[2] * distance, -look[3] * distance + zTarget }
	return Billboard.camera(pos, right, up, look, fovDeg, w, h), pos
end

-- Fits `points` (world {x, y, z}: the floor's corners and the counters round it) into a w x h viewport with `margin` px to spare, as big
-- as it will go, and centred up and down by moving the aim along z. Returns { cam, pos, distance, zTarget, minX, minY, maxX, maxY }
-- (the box the points cover, in px), or nil when nothing fits.
function Billboard.fitArena(w: number, h: number, fovDeg: number, pitchDeg: number, points, margin: number)
	local zt = 0
	local distance = 40
	for _ = 1, 5 do
		local lo, hi = 5, 600
		for _ = 1, 30 do
			local mid = (lo + hi) / 2
			local cam = arenaCamera(fovDeg, pitchDeg, w, h, mid, zt)
			local minx, miny, maxx, maxy = bounds(cam, points)
			if minx and maxx - minx <= w - 2 * margin and maxy - miny <= h - 2 * margin then
				hi = mid
			else
				lo = mid
			end
		end
		distance = hi
		-- slide the aim along z until the points sit in the middle (their centre moves about linearly with the aim)
		local function centre(z: number): number?
			local cam = arenaCamera(fovDeg, pitchDeg, w, h, distance, z)
			local _, miny, _, maxy = bounds(cam, points)
			return miny and (miny + maxy) / 2 - h / 2
		end
		local c0, c1 = centre(zt), centre(zt + 1)
		if not c0 or not c1 or math.abs(c1 - c0) < 1e-6 then
			break
		end
		zt -= c0 / (c1 - c0)
	end
	local cam, pos = arenaCamera(fovDeg, pitchDeg, w, h, distance, zt)
	local minx, miny, maxx, maxy = bounds(cam, points)
	if not minx or maxx - minx > w - 2 * margin + 0.5 or maxy - miny > h - 2 * margin + 0.5 then
		return nil
	end
	return { cam = cam, pos = pos, distance = distance, zTarget = zt, minX = minx, minY = miny, maxX = maxx, maxY = maxy }
end

return Billboard
