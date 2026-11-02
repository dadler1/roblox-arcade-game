--!nonstrict
-- The geometry and input of the pick stage (docs/mog-cutscene.md section 2), kept
-- pure so Lune can measure it: where the three pedestals stand for a camera pose,
-- how large their hitboxes must be to cover 88 px on screen, the ring of 12 neon
-- segments and the 3-2-1 numerals that show the pick timer, and how keys, gamepad
-- buttons and the stick map to a pick, the star, Leave and Skip.
--
-- The camera is described by { cframe, fov, viewport } and projected with the same
-- maths as Roblox's (vertical field of view, -Z forward), so the spec's pixel
-- sizes are what a phone shows.

local Config = require(game.ReplicatedStorage.Shared.Config)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)
local MogShots = require(game.ReplicatedStorage.Shared.MogShots)

local MogPedestals = {}

export type Camera = { cframe: CFrame, fov: number, viewport: Vector2 }

local function stage()
	return Config.MogStage
end

-- Projection -----------------------------------------------------------------------------

local function halfTan(cam: Camera): number
	return math.tan(math.rad(cam.fov) / 2)
end

-- A world point on screen: pixels from the top left and its depth in front of the camera, or nil
-- (and the depth) when it is behind the camera.
function MogPedestals.project(cam: Camera, point: Vector3): (Vector2?, number)
	local rel = cam.cframe:PointToObjectSpace(point)
	local depth = -rel.Z
	if depth < 0.05 then
		return nil, depth
	end
	local h = halfTan(cam)
	local aspect = cam.viewport.X / cam.viewport.Y
	local nx = rel.X / (depth * h * aspect)
	local ny = rel.Y / (depth * h)
	return Vector2.new((nx * 0.5 + 0.5) * cam.viewport.X, (0.5 - ny * 0.5) * cam.viewport.Y), depth
end

-- The ray through a screen fraction (0 to 1 across, 0 to 1 down): origin and unit direction.
function MogPedestals.ray(cam: Camera, fx: number, fy: number): (Vector3, Vector3)
	local h = halfTan(cam)
	local aspect = cam.viewport.X / cam.viewport.Y
	local local_ = Vector3.new((fx * 2 - 1) * h * aspect, (1 - fy * 2) * h, -1)
	return cam.cframe.Position, cam.cframe:VectorToWorldSpace(local_).Unit
end

-- Pixels one stud covers at `depth` studs in front of the camera.
function MogPedestals.pixelsPerStud(cam: Camera, depth: number): number
	return cam.viewport.Y / (2 * depth * halfTan(cam))
end

local function floorHit(origin: Vector3, dir: Vector3, floorY: number): Vector3?
	if dir.Y >= -1e-4 then
		return nil
	end
	local t = (floorY - origin.Y) / dir.Y
	if t <= 0 then
		return nil
	end
	return origin + dir * t
end

-- A rotation that turns a box on the floor square to the camera (its front face toward the lens), so a
-- hitbox is as narrow on screen as it can be. Only the way the camera looks from `point` matters.
function MogPedestals.facing(cam: Camera, point: Vector3): CFrame
	local toCamera = Vector3.new(cam.cframe.Position.X - point.X, 0, cam.cframe.Position.Z - point.Z)
	if toCamera.Magnitude < 0.01 then
		return CFrame.new()
	end
	return CFrame.lookAt(Vector3.zero, toCamera.Unit)
end

-- The pixel rectangle a box covers: { x0, y0, x1, y1, width, height }, or nil if any corner is behind the
-- camera. `rotation` (a CFrame, rotation only) turns the box about its centre.
function MogPedestals.screenRect(cam: Camera, center: Vector3, size: Vector3, rotation: CFrame?): { [string]: number }?
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local turn = rotation or CFrame.new()
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local px = MogPedestals.project(cam, center + turn:VectorToWorldSpace(Vector3.new(sx * size.X, sy * size.Y, sz * size.Z)))
				if not px then
					return nil
				end
				x0, y0, x1, y1 = math.min(x0, px.X), math.min(y0, px.Y), math.max(x1, px.X), math.max(y1, px.Y)
			end
		end
	end
	return { x0 = x0, y0 = y0, x1 = x1, y1 = y1, width = x1 - x0, height = y1 - y0 }
end

-- Layout ------------------------------------------------------------------------------------

export type Layout = {
	positions: { Vector3 }, -- floor points, left to right on screen
	screenY: number, -- the screen fraction the row ended up at
	depth: number, -- studs in front of the camera (flat)
	fallback: boolean, -- no floor in view: a row straight ahead of the camera
	right: Vector3, -- the flat direction from the left pedestal to the right one
}

-- Where a row of pedestals stands for a camera: each screen fraction in `xs` is projected onto the
-- floor (height `floorY`), starting at Config.MogStage.ScreenY. If that lands farther than the
-- opponent (`refs.target`, a point), the row is walked down the screen until it is in front of them,
-- never lower than MaxScreenY. With no floor in view (a camera aimed at the horizon) the row is
-- laid straight ahead of the camera instead.
function MogPedestals.layout(cam: Camera, floorY: number, xs: { number }, refs: { target: Vector3? }?): Layout
	local cfg = stage()
	local origin = cam.cframe.Position
	local look = cam.cframe.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-flat.Z, 0, flat.X) -- flat x up: +X for a camera facing -Z
	local reach = math.huge
	if refs and refs.target then
		reach = (refs.target - origin):Dot(flat) * cfg.ReachFraction
	end
	local middle = math.ceil(#xs / 2)
	local fy = cfg.ScreenY
	local best: { Vector3 }? = nil
	local bestDepth = 0
	local steps = math.ceil((cfg.MaxScreenY - cfg.ScreenY) / cfg.ScreenYStep) + 1
	for _ = 1, steps do
		local points = {}
		local ok = true
		for i, fx in xs do
			local o, d = MogPedestals.ray(cam, fx, fy)
			local hit = floorHit(o, d, floorY)
			if not hit then
				ok = false
				break
			end
			points[i] = hit
		end
		if ok then
			best = points
			bestDepth = (points[middle] - origin):Dot(flat)
			if bestDepth <= reach then
				break
			end
		end
		fy = math.min(cfg.MaxScreenY, fy + cfg.ScreenYStep)
	end
	if best then
		-- The row is level and square to the camera: rebuild it from the middle point so rounding can't skew it.
		return { positions = best, screenY = fy, depth = bestDepth, fallback = false, right = right }
	end
	local ahead = Vector3.new(origin.X, floorY, origin.Z) + flat * cfg.FallbackDepth
	local points = {}
	for i = 1, #xs do
		points[i] = ahead + right * cfg.FallbackSpacing * (i - (#xs + 1) / 2)
	end
	return { positions = points, screenY = fy, depth = cfg.FallbackDepth, fallback = true, right = right }
end

-- The screen columns for a row: "pick" (three pedestals) or "end" (Rematch and Done), spread wider on a
-- screen taller than it is wide.
function MogPedestals.columns(kind: string, viewport: Vector2): { number }
	local cfg = stage()
	local portrait = viewport.Y > viewport.X
	if kind == "end" then
		return if portrait then cfg.EndScreenXPortrait else cfg.EndScreenX
	end
	return if portrait then cfg.PedestalScreenXPortrait else cfg.PedestalScreenX
end

-- Hitboxes ------------------------------------------------------------------------------------

-- The size of an invisible box standing on `base` that covers at least `minPixels` (default
-- Config.MogStage.MinHitPixels, with its margin) each way on screen. Width and depth are equal. If the height
-- given is too short to cover that many pixels it grows too.
function MogPedestals.hitboxSize(cam: Camera, base: Vector3, height: number?, minPixels: number?): Vector3
	local cfg = stage()
	local h = height or cfg.HitboxHeight
	local want = (minPixels or cfg.MinHitPixels) * cfg.HitboxMargin
	local middle = base + Vector3.new(0, h / 2, 0)
	local _, depth = MogPedestals.project(cam, middle)
	if depth < 0.5 then
		return Vector3.new(3, h, 3)
	end
	local turn = MogPedestals.facing(cam, base)
	-- Start narrow and widen until the box covers enough pixels: perspective makes a box look wider than
	-- its width, and a hitbox no bigger than it needs to be keeps its neighbours apart.
	local w = want / MogPedestals.pixelsPerStud(cam, depth) * 0.6
	for _ = 1, 60 do
		local rect = MogPedestals.screenRect(cam, middle, Vector3.new(w, h, w), turn)
		if rect and rect.width >= want and rect.height >= want then
			break
		end
		if not rect or rect.width < want then
			w *= 1.03
		end
		if rect and rect.height < want then
			h *= 1.08
			middle = base + Vector3.new(0, h / 2, 0)
		end
	end
	return Vector3.new(w, h, w)
end

-- The visible plinth's width for a hitbox of width `w`.
function MogPedestals.plinthWidth(w: number): number
	local cfg = stage()
	return math.clamp(w * cfg.PlinthRatio, cfg.PlinthMin, cfg.PlinthMax)
end

-- The whole stage for one camera pose: pedestal floor points, hitbox size for each, the star's
-- centre and hitbox above the middle pedestal, the numerals' point above that, and the ring.
export type Stage = {
	layout: Layout,
	hitboxes: { Vector3 }, -- sizes
	centers: { Vector3 }, -- hitbox centres
	rotations: { CFrame }, -- each hitbox is turned square to the camera
	star: { center: Vector3, size: Vector3, rotation: CFrame },
	numerals: Vector3,
	ring: { { position: Vector3, tangent: Vector3 } },
}

function MogPedestals.plan(cam: Camera, floorY: number, xs: { number }, refs: { target: Vector3?, heads: { Vector3 }? }?, withStar: boolean?): Stage
	local cfg = stage()
	local layout = MogPedestals.layout(cam, floorY, xs, refs)
	local sizes, centers, rotations = {}, {}, {}
	for i, base in layout.positions do
		sizes[i] = MogPedestals.hitboxSize(cam, base)
		centers[i] = base + Vector3.new(0, sizes[i].Y / 2, 0)
		rotations[i] = MogPedestals.facing(cam, base)
	end
	local middle = math.ceil(#xs / 2)
	local mid = layout.positions[middle]
	local starSize, starCenter, numerals = Vector3.zero, mid, mid + Vector3.new(0, sizes[middle].Y + cfg.NumeralLift, 0)
	local starTurn = rotations[middle]
	if withStar then
		-- The star floats above the middle pedestal: clear of its hitbox in the world (so a tap on the icon is
		-- never the star's) and clear of its label stack in pixels (so the "Signature" label never covers the icon).
		local _, depth = MogPedestals.project(cam, mid + Vector3.new(0, cfg.PlinthHeight, 0))
		local studs = 1 / MogPedestals.pixelsPerStud(cam, math.max(depth, 0.5))
		local tall = cfg.MinHitPixels * cfg.HitboxMargin * studs * 1.2
		local byBox = sizes[middle].Y + cfg.StarHitGap + tall / 2
		local byStack = cfg.PlinthHeight + (cfg.StackPixels + cfg.StarGapPixels + cfg.StarBillboard[2] / 2) * studs
		local centerY = math.max(byBox, byStack)
		local base = mid + Vector3.new(0, centerY - tall / 2, 0)
		starSize = MogPedestals.hitboxSize(cam, base, tall)
		starCenter = base + Vector3.new(0, starSize.Y / 2, 0)
		-- `byStack` converts pixels to studs at the plinth's depth and treats up as a full-size vertical. That is
		-- right for a camera level with the row, but a phone held upright looks down steeply: a stud of height is
		-- foreshortened to roughly cos(pitch) of its length, so the star's sign lands about 30 px short of its clear
		-- space and covers the label stack. So measure where the star's centre really lands and lift it by the
		-- missing pixels until the sign's bottom edge (half its height below the centre) clears the stack's top.
		local plinthPx = MogPedestals.project(cam, mid + Vector3.new(0, cfg.PlinthHeight, 0))
		local wantAbove = cfg.StackPixels + cfg.StarGapPixels + cfg.StarBillboard[2] / 2
		if plinthPx then
			for _ = 1, 8 do
				local starPx = MogPedestals.project(cam, starCenter)
				local missing = if starPx then starPx.Y - (plinthPx.Y - wantAbove) else 0
				if missing <= 0.5 then
					break
				end
				base += Vector3.new(0, missing * studs, 0)
				starSize = MogPedestals.hitboxSize(cam, base, tall)
				starCenter = base + Vector3.new(0, starSize.Y / 2, 0)
			end
		end
		starTurn = MogPedestals.facing(cam, base)
		-- The numerals sit beside the star, on the side away from the top-right pills, clear of the lanterns.
		local beside = (cfg.StarBillboard[1] / 2 + cfg.NumeralGapPixels + cfg.NumeralPixels / 2) * studs
		-- Left of the star by default; the right if a lantern row (refs.heads, the heads' tops) is in the way there.
		local half = cfg.NumeralPixels / 2
		local heads: { Vector3 } = if refs and refs.heads then refs.heads else {}
		local function clear(side: number): boolean
			local px = MogPedestals.project(cam, starCenter + layout.right * (beside * side))
			if not px then
				return false
			end
			local box = { x0 = px.X - half, y0 = px.Y - half, x1 = px.X + half, y1 = px.Y + half }
			if box.x0 < 0 or box.x1 > cam.viewport.X then
				return false
			end
			for _, head in heads do
				local row = MogPedestals.signRect(cam, head, 110, 36)
				if row and box.x0 < row.x1 and row.x0 < box.x1 and box.y0 < row.y1 and row.y0 < box.y1 then
					return false
				end
			end
			return true
		end
		local side = if clear(-1) then -1 elseif clear(1) then 1 else -1
		numerals = starCenter + layout.right * (beside * side)
	end
	local first, last = layout.positions[1], layout.positions[#layout.positions]
	local span = (last - first)
	local center = (first + last) / 2
	local rx = span.Magnitude / 2 + cfg.RingMargin
	local axis = if span.Magnitude > 0.01 then span.Unit else layout.right
	-- On a narrow screen the ends of the ring would run off the sides: pull them in until both are in view.
	for _ = 1, 12 do
		local left = MogPedestals.project(cam, center + axis * -rx)
		local right = MogPedestals.project(cam, center + axis * rx)
		local edge = cam.viewport.X * 0.02
		if left and right and left.X >= edge and right.X <= cam.viewport.X - edge then
			break
		end
		rx *= 0.94
	end
	return {
		layout = layout,
		hitboxes = sizes,
		centers = centers,
		rotations = rotations,
		star = { center = starCenter, size = starSize, rotation = starTurn },
		numerals = numerals,
		ring = MogPedestals.ringSegments(center, axis, rx, cfg.RingRadiusZ, cfg.RingSegments),
	}
end

-- Signs --------------------------------------------------------------------------------------------------

-- The pixel rectangle of a sign of `w` x `h` px whose bottom edge is centred on a world point (BillboardGui
-- with SizeOffset (0, 0.5)): { x0, y0, x1, y1 }, and the point's depth. Nil if the point is behind the camera.
function MogPedestals.signRect(cam: Camera, point: Vector3, w: number, h: number): ({ [string]: number }?, number)
	local px, depth = MogPedestals.project(cam, point)
	if not px then
		return nil, depth
	end
	return { x0 = px.X - w / 2, y0 = px.Y - h, x1 = px.X + w / 2, y1 = px.Y }, depth
end

-- The safe area for signs on a viewport: clear of the top bar and the screen edges.
function MogPedestals.safeRect(viewport: Vector2, reservedTop: number?): { [string]: number }
	local cfg = stage()
	return { x0 = cfg.SafeSide, y0 = cfg.SafeTop + (reservedTop or 0), x1 = viewport.X - cfg.SafeSide, y1 = viewport.Y }
end

-- How far to move a sign's anchor, in the camera's right and up directions, so that its rectangle sits inside
-- `safe`. With `pinTop` the rectangle's top edge is put exactly there instead of just kept inside. Returns the
-- world shift and the rectangle after it. The shift keeps the anchor at the same depth, so it moves the sign by
-- exactly that many pixels.
function MogPedestals.fitShift(cam: Camera, point: Vector3, w: number, h: number, safe: { [string]: number }, pinTop: number?): (Vector3, { [string]: number }?)
	local rect, depth = MogPedestals.signRect(cam, point, w, h)
	if not rect then
		return Vector3.zero, nil
	end
	local dx, dy = 0, 0
	if rect.x0 < safe.x0 then
		dx = safe.x0 - rect.x0
	elseif rect.x1 > safe.x1 then
		dx = safe.x1 - rect.x1
	end
	if pinTop then
		dy = pinTop - rect.y0
	elseif rect.y0 < safe.y0 then
		dy = safe.y0 - rect.y0
	elseif rect.y1 > safe.y1 then
		dy = safe.y1 - rect.y1
	end
	local studs = 1 / MogPedestals.pixelsPerStud(cam, depth)
	local shift = cam.cframe.RightVector * (dx * studs) + cam.cframe.UpVector * (-dy * studs)
	return shift, { x0 = rect.x0 + dx, y0 = rect.y0 + dy, x1 = rect.x1 + dx, y1 = rect.y1 + dy }
end

-- What a tap or click hits: a pedestal if its hitbox is in the way, else the star. The pedestals come first,
-- so the star's box can never take a tap meant for a pedestal's icon. Returns "pedestal", i | "star", 0 | nil.
function MogPedestals.pickHit(origin: Vector3, dir: Vector3, plan: any): (string?, number?)
	local boxes = {}
	for i = 1, #plan.centers do
		boxes[i] = { center = plan.centers[i], size = plan.hitboxes[i], rotation = plan.rotations[i] }
	end
	local pedestal = MogPedestals.hitTest(origin, dir, boxes)
	if pedestal then
		return "pedestal", pedestal
	end
	if plan.star and plan.star.size.Magnitude > 0 then
		local star = { { center = plan.star.center, size = plan.star.size, rotation = plan.star.rotation } }
		if MogPedestals.hitTest(origin, dir, star) then
			return "star", 0
		end
	end
	return nil, nil
end

-- The ring --------------------------------------------------------------------------------------------

-- `n` points on an oval on the floor around `center`: `axis` is the long direction, `rx` and `rz` the
-- radii. Each has the direction a segment lies along. Segment 1 is at the far left and they run
-- round the oval in order, so the ring goes out one segment after another round the row.
function MogPedestals.ringSegments(center: Vector3, axis: Vector3, rx: number, rz: number, n: number): { { position: Vector3, tangent: Vector3 } }
	local across = Vector3.new(-axis.Z, 0, axis.X) -- axis rotated a quarter turn on the floor
	local out = {}
	for i = 1, n do
		local a = math.pi + (i - 0.5) / n * 2 * math.pi
		local position = center + axis * (math.cos(a) * rx) + across * (math.sin(a) * rz)
		local tangent = axis * (-math.sin(a) * rx) + across * (math.cos(a) * rz)
		out[i] = { position = position, tangent = tangent.Unit }
	end
	return out
end

-- How many ring segments are still lit at `now` for a window from `opensAt` to `closesAt` (server
-- times): all of them until the window opens, none from the moment it closes, one fewer every
-- (window / n) seconds between.
function MogPedestals.ringLit(now: number, opensAt: number, closesAt: number, n: number): number
	if now <= opensAt then
		return n
	end
	if now >= closesAt then
		return 0
	end
	local remaining = (closesAt - now) / (closesAt - opensAt)
	return math.clamp(math.ceil(remaining * n - 1e-9), 0, n)
end

-- The big numeral for the last seconds of a window: 3, 2, 1 and then nothing.
function MogPedestals.numeral(now: number, closesAt: number): number?
	local left = closesAt - now
	if left <= 0 or left > stage().NumeralFromSeconds then
		return nil
	end
	return math.ceil(left - 1e-9)
end

-- Input ------------------------------------------------------------------------------------------------

export type Action = { kind: string, index: number?, delta: number? }

-- What each key or button does. `pick` takes the pedestal at `index` (the end pedestals are 1 Rematch
-- and 2 Done); `confirm` takes the one the gamepad focus ring is on.
MogPedestals.Keys = {
	One = { kind = "pick", index = 1 },
	Two = { kind = "pick", index = 2 },
	Three = { kind = "pick", index = 3 },
	KeypadOne = { kind = "pick", index = 1 },
	KeypadTwo = { kind = "pick", index = 2 },
	KeypadThree = { kind = "pick", index = 3 },
	E = { kind = "star" },
	ButtonA = { kind = "confirm" },
	ButtonY = { kind = "star" },
	ButtonB = { kind = "leave" },
	ButtonX = { kind = "skip" },
	DPadLeft = { kind = "move", delta = -1 },
	DPadRight = { kind = "move", delta = 1 },
} :: { [string]: Action }

-- The action for a KeyCode name ("One", "ButtonA"...), or nil.
function MogPedestals.actionForKey(keyName: string): Action?
	return MogPedestals.Keys[keyName]
end

-- Every KeyCode name the stage listens to (for ContextActionService).
function MogPedestals.keyNames(): { string }
	local out = {}
	for name in MogPedestals.Keys do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- The focus ring after a step left (-1) or right (+1), kept on the pedestals.
function MogPedestals.stepFocus(index: number, delta: number, count: number): number
	return math.clamp(index + delta, 1, count)
end

-- A stick pushed past the threshold steps once; it has to come back before it steps again.
-- Returns the step (-1, 0 or 1) and the stick's new resting side.
function MogPedestals.stickStep(side: number, x: number): (number, number)
	local t = stage().StickThreshold
	local now = if x >= t then 1 elseif x <= -t then -1 else 0
	if now ~= 0 and now ~= side then
		return now, now
	end
	return 0, now
end

-- "touch" | "keyboard" | "gamepad" for a UserInputType name; decides which control glyphs show.
function MogPedestals.inputKind(inputType: string): string?
	if inputType == "Touch" then
		return "touch"
	elseif inputType == "Keyboard" or string.sub(inputType, 1, 5) == "Mouse" then
		return "keyboard"
	elseif string.sub(inputType, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return nil
end

-- The nearest hitbox a ray passes through: the pure twin of the raycast the client does, for
-- tests. `boxes` = { { center, size, rotation? } } in pedestal order; returns the index or nil.
function MogPedestals.hitTest(origin: Vector3, dir: Vector3, boxes: { { center: Vector3, size: Vector3, rotation: CFrame? } }): number?
	local best, bestT = nil, math.huge
	for i, box in boxes do
		-- Into the box's own frame, where it is axis-aligned around the centre.
		local turn = box.rotation or CFrame.new()
		local localOrigin = turn:VectorToObjectSpace(origin - box.center)
		local localDir = turn:VectorToObjectSpace(dir)
		local lo, hi = -box.size / 2, box.size / 2
		local tMin, tMax = 0, math.huge
		local hit = true
		for _, axis in { "X", "Y", "Z" } do
			local o, d = localOrigin[axis], localDir[axis]
			if math.abs(d) < 1e-9 then
				if o < lo[axis] or o > hi[axis] then
					hit = false
					break
				end
			else
				local t1, t2 = (lo[axis] - o) / d, (hi[axis] - o) / d
				if t1 > t2 then
					t1, t2 = t2, t1
				end
				tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
				if tMin > tMax then
					hit = false
					break
				end
			end
		end
		if hit and tMin < bestT then
			best, bestT = i, tMin
		end
	end
	return best
end

-- The pedestals' camera, hints and state ---------------------------------------------------------------

-- The camera at the end of a beat's shots: the pose the pedestals are laid out against.
-- `shotCtx` is a MogShots context. Returns position, look point and field of view, or nil.
function MogPedestals.endPose(setId: string, beat: string, mode: string, portrait: boolean, shotCtx: any, role: string?): (Vector3?, Vector3?, number?)
	local shots = MogShots.shotsFor(setId, beat, { portrait = portrait, role = role })
	local shot = shots[#shots]
	if not shot then
		return nil, nil, nil
	end
	if mode == "Calm" then
		local calm = MogShots.calmShot(setId, shot)
		if calm then
			shot = calm
		end
	end
	local pose = MogShots.pose(shot, shot.seconds, shotCtx)
	return pose.position, pose.look, pose.fov
end

-- The hint under a pedestal for a player's first mogs: what this move beats.
function MogPedestals.hint(move: string): string
	local entry = MogMoves.Moves[move]
	return MogMoves.Callouts.Hint:format(MogMoves.Moves[entry.beats].name)
end

function MogPedestals.hintsOn(mogsPlayed: number): boolean
	return mogsPlayed < Config.MogStage.HintMogs
end

-- The pick state ------------------------------------------------------------------------------------------

local Pick = {}
Pick.__index = Pick

-- What a contestant can do with the pedestals and the star during one match.
function MogPedestals.newPick()
	return setmetatable({ read = 0, open = false, chosen = nil, charged = false, available = true }, Pick)
end

-- A read opened (the server says whether the signature is still unspent).
function Pick:onRead(read: number, signatureAvailable: boolean)
	self.read, self.open, self.chosen, self.charged = read, true, nil, false
	self.available = signatureAvailable ~= false
end

function Pick:close()
	self.open = false
	self.charged = false
end

-- The star: tap to charge the signature, tap again to cancel. Not once a move is picked, not once spent.
function Pick:toggleStar(): boolean
	if not self.open or self.chosen or not self.available then
		return false
	end
	self.charged = not self.charged
	return true
end

-- Taking pedestal `index`. A pick is final. Returns the payload for MogPick, or nil when it isn't allowed.
function Pick:pick(index: number): { move: string, signature: boolean, read: number }?
	local move = MogMoves.Order[index]
	if not move or not self.open or self.chosen then
		return nil
	end
	local signature = self.charged and self.available
	self.chosen = move
	if signature then
		self.available = false -- spent when it is picked, as the server does
	end
	return { move = move, signature = signature, read = self.read }
end

-- The server turned a pick down.
function Pick:onRejected(reason: string)
	self.chosen = nil
	self.charged = false
	if reason == "SignatureUsed" then
		self.available = false
	elseif reason == "TooLate" or reason == "NoRead" then
		self.open = false
	end
end

local Vote = {}
Vote.__index = Vote

-- The end pedestals: 1 is Rematch, 2 is Done. One vote each.
function MogPedestals.newVote()
	return setmetatable({ open = false, mine = nil, theirs = nil }, Vote)
end

function Vote:openNow()
	self.open, self.mine, self.theirs = true, nil, nil
end

function Vote:close()
	self.open = false
end

-- Returns the yes/no to send, or nil if the vote is closed or already cast.
function Vote:cast(index: number): boolean?
	if not self.open or self.mine ~= nil or (index ~= 1 and index ~= 2) then
		return nil
	end
	self.mine = index == 1
	return self.mine
end

return MogPedestals
