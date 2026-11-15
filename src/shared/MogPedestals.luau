--!nonstrict
-- Screen projection for the world signs (docs/mog-cutscene.md): where a sign's anchor lands on a camera's screen, and how far to
-- shift it so it sits inside the safe area. Kept pure so Lune can measure it. (The pick pedestals this module once laid out were
-- retired with rock-paper-scissors in R-0043 P8.)
--
-- The camera is described by { cframe, fov, viewport } and projected with the same maths as Roblox's (vertical field of
-- view, -Z forward), so the spec's pixel sizes are what a phone shows.

local Config = require(game.ReplicatedStorage.Shared.Config)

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

-- Pixels one stud covers at `depth` studs in front of the camera.
function MogPedestals.pixelsPerStud(cam: Camera, depth: number): number
	return cam.viewport.Y / (2 * depth * halfTan(cam))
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

return MogPedestals
