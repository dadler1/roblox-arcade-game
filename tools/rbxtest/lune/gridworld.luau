--!nonstrict
-- A tiny spatial-query fake: axis-aligned obstacles on a flat floor, answering the workspace
-- queries a server script uses to check that a path is clear.
--
--   local world = GridWorld.new(instances)          attaches itself as instances.queries
--   local wall = world:addBox(minX, minZ, maxX, maxZ, { name = "Wall", height = 12 })
--   world:blockcast(cf, size, direction, params)    -> { Instance, Position, Distance } or nil
--   world:raycast(origin, direction, params)        -> same
--   world:partsInBox(cf, size, params)              -> { part, ... }
--
-- A box is a fake Part (CanCollide true, Position, Size) kept in `world.boxes`; `part:Destroy()`
-- or `world:remove(part)` takes it out of the world. `params` is the table game code builds from
-- RaycastParams.new(): FilterType (Exclude / Include) and FilterDescendantsInstances.
--
-- Known differences from the engine:
--  * Obstacles are boxes aligned to the x and z axes; there is no rotation, slope, mesh or
--    terrain, and every obstacle spans y from 0 to `height` (default 20).
--  * A swept box (Blockcast) is tested as a rectangle in x and z, expanded by half the cast size,
--    and must overlap the obstacle's y range; the cast is not rotated by its CFrame.
--  * The reported Position is the first contact along the path, Distance is along the cast,
--    Normal is not provided, and Material is not set.
--  * Starting inside an obstacle reports a hit at distance 0 (the engine ignores it for a ray).
--  * Only parts made by `addBox` are in the world; other instances never block anything.

local roblox = require("@lune/roblox")

local GridWorld = {}
GridWorld.__index = GridWorld

function GridWorld.new(instances)
	local self = setmetatable({ boxes = {}, _instances = instances }, GridWorld)
	instances.queries = self
	return self
end

-- Adds an obstacle. options: name, height, canCollide (default true), parent.
function GridWorld:addBox(minX: number, minZ: number, maxX: number, maxZ: number, options)
	local opts = options or {}
	local height = opts.height or 20
	local part = self._instances.new("Part")
	part.Name = opts.name or "Obstacle"
	part.CanCollide = opts.canCollide ~= false
	part.Size = roblox.Vector3.new(maxX - minX, height, maxZ - minZ)
	part.Position = roblox.Vector3.new((minX + maxX) / 2, height / 2, (minZ + maxZ) / 2)
	part.Anchored = true
	if opts.parent then
		part.Parent = opts.parent
	end
	table.insert(self.boxes, { part = part, minX = minX, minZ = minZ, maxX = maxX, maxZ = maxZ, y0 = 0, y1 = height })
	return part
end

function GridWorld:remove(part)
	for i, box in self.boxes do
		if box.part == part then
			table.remove(self.boxes, i)
			break
		end
	end
end

local function filtered(part, params): boolean
	if not params then
		return false
	end
	local list = params.FilterDescendantsInstances or {}
	local listed = false
	for _, item in list do
		if item == part or (item ~= nil and part:IsDescendantOf(item)) then
			listed = true
			break
		end
	end
	local include = params.FilterType == roblox.Enum.RaycastFilterType.Include
	return if include then not listed else listed
end

-- Slab test of a segment against a rectangle; returns the entry fraction in [0, 1] or nil.
local function segmentHit(x0: number, z0: number, dx: number, dz: number, minX: number, minZ: number, maxX: number, maxZ: number): number?
	local tMin, tMax = 0, 1
	for _, axis in { { x0, dx, minX, maxX }, { z0, dz, minZ, maxZ } } do
		local origin, delta, lo, hi = axis[1], axis[2], axis[3], axis[4]
		if math.abs(delta) < 1e-9 then
			if origin < lo or origin > hi then
				return nil
			end
		else
			local t1, t2 = (lo - origin) / delta, (hi - origin) / delta
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
			if tMin > tMax then
				return nil
			end
		end
	end
	return tMin
end

function GridWorld:_cast(origin, halfX: number, halfY: number, halfZ: number, direction, params)
	local best, bestT = nil, math.huge
	local length = direction.Magnitude
	for _, box in self.boxes do
		if not self._instances.stateOf(box.part).destroyed and not filtered(box.part, params) and origin.Y + halfY >= box.y0 and origin.Y - halfY <= box.y1 then
			local t = segmentHit(origin.X, origin.Z, direction.X, direction.Z, box.minX - halfX, box.minZ - halfZ, box.maxX + halfX, box.maxZ + halfZ)
			if t and t < bestT then
				best, bestT = box, t
			end
		end
	end
	if not best then
		return nil
	end
	local at = roblox.Vector3.new(origin.X + direction.X * bestT, origin.Y, origin.Z + direction.Z * bestT)
	return { Instance = best.part, Position = at, Distance = bestT * length }
end

function GridWorld:raycast(origin, direction, params)
	return self:_cast(origin, 0, 0, 0, direction, params)
end

function GridWorld:blockcast(cf, size, direction, params)
	return self:_cast(cf.Position, size.X / 2, size.Y / 2, size.Z / 2, direction, params)
end

function GridWorld:partsInBox(cf, size, params)
	local out = {}
	local p = cf.Position
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	for _, box in self.boxes do
		if
			not self._instances.stateOf(box.part).destroyed
			and not filtered(box.part, params)
			and p.X + hx >= box.minX
			and p.X - hx <= box.maxX
			and p.Z + hz >= box.minZ
			and p.Z - hz <= box.maxZ
			and p.Y + hy >= box.y0
			and p.Y - hy <= box.y1
		then
			table.insert(out, box.part)
		end
	end
	return out
end

return GridWorld
