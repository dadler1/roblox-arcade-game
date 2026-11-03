--!nonstrict
-- The private aura rings (docs/cards/aura-private-arena.md): where each ring is, what it is built from and
-- who holds it, as plain data and pure logic so Lune can test it. src/server/AuraRooms turns the plan into
-- parts and runs the pool; MogService only asks it for a ring.
--
-- A ring is a small miniature of the arena's film set far from the venue (the `mogStage` look: Ink floor,
-- a Magenta floor ring, Wall and Trim low walls, a truss arc with two spot cans). Rings sit on one line of
-- X, `Spacing` apart, starting at `Origin`: farther than the stream radius from each other and from the
-- venue, so only the two contestants ever stream one in. Colours are palette tokens only.
--
-- Budgets (docs/arcade-redesign.md section 5, the Aura rings row): at most `PartCap` parts and `LightCap`
-- lights per ring, 0 SurfaceGuis, no Beams or emitters.

local AuraRoomPlan = {}

-- The numbers live in Config.AuraRooms; the plan takes them as an argument so a spec can vary them.
function AuraRoomPlan.config(): any
	return require(game.ReplicatedStorage.Shared.Config).AuraRooms
end

local TAU = math.pi * 2

-- Ring i's centre on the floor.
function AuraRoomPlan.origin(index: number, cfg: any?): Vector3
	local c = cfg or AuraRoomPlan.config()
	return c.Origin + Vector3.new((index - 1) * c.Spacing, 0, 0)
end

-- The two floor marks (contestant 1 then 2), MarkSpacing apart on the ring's X axis.
function AuraRoomPlan.marks(index: number, cfg: any?): { Vector3 }
	local c = cfg or AuraRoomPlan.config()
	local o = AuraRoomPlan.origin(index, c)
	local half = c.MarkSpacing / 2
	return { o + Vector3.new(-half, c.MarkTopY, 0), o + Vector3.new(half, c.MarkTopY, 0) }
end

-- Which ring a world position is inside (horizontally within the floor and a margin, and not far above or
-- below the floor), or nil. The sweep uses it to find a player who is in a ring with no battle running.
function AuraRoomPlan.indexAt(position: Vector3, cfg: any?): number?
	local c = cfg or AuraRoomPlan.config()
	local reach = c.FloorDiameter / 2 + c.StrandMargin
	for i = 1, c.MaxRooms do
		local o = AuraRoomPlan.origin(i, c)
		local dx, dz = position.X - o.X, position.Z - o.Z
		if dx * dx + dz * dz <= reach * reach and position.Y > c.BelowFloor and position.Y < c.AboveFloor then
			return i
		end
	end
	return nil
end

-- The pool ---------------------------------------------------------------------------------------------

-- Who holds which ring. `claim` hands out the lowest free index (so a quiet server reuses ring 1 and the
-- others are never built), `release` frees it. Pure: the owner is whatever the caller uses (a match id).
function AuraRoomPlan.newPool(max: number)
	local slots: { [number]: any } = {}
	local pool = {}
	function pool:max(): number
		return max
	end
	function pool:claim(owner: any): number?
		for i = 1, max do
			if slots[i] == nil then
				slots[i] = owner
				return i
			end
		end
		return nil
	end
	function pool:release(index: number, owner: any?): boolean
		if slots[index] == nil or (owner ~= nil and slots[index] ~= owner) then
			return false
		end
		slots[index] = nil
		return true
	end
	function pool:ownerOf(index: number): any?
		return slots[index]
	end
	function pool:used(): number
		local n = 0
		for i = 1, max do
			if slots[i] ~= nil then
				n += 1
			end
		end
		return n
	end
	function pool:full(): boolean
		return pool:used() >= max
	end
	return pool
end

-- The parts ------------------------------------------------------------------------------------------

-- A part spec: { name, shape = "Block" | "Disc", size, pos (relative to the ring's centre), yaw (degrees),
-- token (a VenuePalette name), material (an Enum.Material name), neon = bool, mark = contestant number? }.
-- A Disc is flat: size = (thickness, diameter, diameter). A light spec: { name, on (a part name), token,
-- brightness, range }.
local function part(list: { any }, spec: any)
	table.insert(list, spec)
end

-- The whole plan of one ring (the same for every ring: positions are relative to its centre).
function AuraRoomPlan.build(cfg: any?): { parts: { any }, lights: { any } }
	local c = cfg or AuraRoomPlan.config()
	local parts, lights = {}, {}
	local radius = c.FloorDiameter / 2

	-- Floor: black rubber, then a Magenta neon ring (a disc with a smaller dark disc on top) and the marks.
	part(parts, {
		name = "Floor",
		shape = "Disc",
		size = Vector3.new(0.8, c.FloorDiameter, c.FloorDiameter),
		pos = Vector3.new(0, -0.4, 0),
		yaw = 0,
		token = "Ink",
		material = "SmoothPlastic",
	})
	part(parts, {
		name = "RingNeon",
		shape = "Disc",
		size = Vector3.new(0.1, 44, 44),
		pos = Vector3.new(0, 0.05, 0),
		yaw = 0,
		token = "Magenta",
		material = "Neon",
		neon = true,
	})
	part(parts, {
		name = "RingCore",
		shape = "Disc",
		size = Vector3.new(0.12, 42, 42),
		pos = Vector3.new(0, 0.07, 0),
		yaw = 0,
		token = "Carpet",
		material = "SmoothPlastic",
	})
	for i, mark in AuraRoomPlan.marks(1, { Origin = Vector3.zero, Spacing = 0, MarkSpacing = c.MarkSpacing, MarkTopY = 0 }) do
		part(parts, {
			name = "Mark" .. i,
			shape = "Disc",
			size = Vector3.new(0.1, 3, 3),
			pos = Vector3.new(mark.X, 0.12, 0),
			yaw = 0,
			token = if i == 1 then "Cyan" else "Magenta",
			material = "Neon",
			neon = true,
			mark = i,
		})
	end

	-- Wall: segments up to the roof (no sky gap), with a Trim cap and a thin Magenta strip at the rim height, round the floor.
	local segments = c.WallSegments
	local wallRadius = radius - 2
	local wallTop = c.RoofHeight - 0.5 + c.WallRoofOverlap -- up to the roof's underside (the roof disc is 1 stud thick) and a little into it
	local chord = 2 * wallRadius * math.sin(math.pi / segments) + 0.4
	for n = 1, segments do
		local angle = (n - 0.5) / segments * TAU
		local pos = Vector3.new(math.cos(angle) * wallRadius, 0, math.sin(angle) * wallRadius)
		local yaw = -math.deg(angle) + 90 -- the segment's long side runs along the circle
		part(parts, {
			name = "Wall" .. n,
			shape = "Block",
			size = Vector3.new(chord, wallTop, 2),
			pos = pos + Vector3.new(0, wallTop / 2, 0),
			yaw = yaw,
			token = "Wall",
			material = "SmoothPlastic",
		})
		part(parts, {
			name = "Cap" .. n,
			shape = "Block",
			size = Vector3.new(chord, 0.6, 2.6),
			pos = pos + Vector3.new(0, c.WallHeight + 0.3, 0),
			yaw = yaw,
			token = "Trim",
			material = "SmoothPlastic",
		})
		part(parts, {
			name = "Strip" .. n,
			shape = "Block",
			size = Vector3.new(chord - 1, 0.25, 0.25),
			pos = pos + Vector3.new(0, c.WallHeight + 0.75, 0) - Vector3.new(math.cos(angle), 0, math.sin(angle)) * 0.9,
			yaw = yaw,
			token = "Magenta",
			material = "Neon",
			neon = true,
		})
	end

	-- Roof: a black disc, and a truss arc (four beams, two spot cans) over the pair.
	part(parts, {
		name = "Roof",
		shape = "Disc",
		size = Vector3.new(1, c.FloorDiameter, c.FloorDiameter),
		pos = Vector3.new(0, c.RoofHeight, 0),
		yaw = 0,
		token = "Ink",
		material = "SmoothPlastic",
	})
	local trussY = c.RoofHeight - 3
	part(parts, {
		name = "TrussBeam1",
		shape = "Block",
		size = Vector3.new(c.MarkSpacing + 16, 0.8, 0.8),
		pos = Vector3.new(0, trussY, -6),
		yaw = 0,
		token = "Trim",
		material = "Metal",
	})
	part(parts, {
		name = "TrussBeam2",
		shape = "Block",
		size = Vector3.new(c.MarkSpacing + 16, 0.8, 0.8),
		pos = Vector3.new(0, trussY, 6),
		yaw = 0,
		token = "Trim",
		material = "Metal",
	})
	part(parts, {
		name = "TrussHang1",
		shape = "Block",
		size = Vector3.new(0.8, 3, 0.8),
		pos = Vector3.new(-(c.MarkSpacing + 16) / 2, trussY + 1.5, 0),
		yaw = 0,
		token = "Chain",
		material = "Metal",
	})
	part(parts, {
		name = "TrussHang2",
		shape = "Block",
		size = Vector3.new(0.8, 3, 0.8),
		pos = Vector3.new((c.MarkSpacing + 16) / 2, trussY + 1.5, 0),
		yaw = 0,
		token = "Chain",
		material = "Metal",
	})
	for i, x in { -c.MarkSpacing / 2, c.MarkSpacing / 2 } do
		part(parts, {
			name = "SpotCan" .. i,
			shape = "Block",
			size = Vector3.new(2, 2, 3),
			pos = Vector3.new(x, trussY - 1.4, 0),
			yaw = 0,
			token = "Body",
			material = "Metal",
		})
		part(parts, {
			name = "SpotLens" .. i,
			shape = "Disc",
			size = Vector3.new(0.2, 1.6, 1.6),
			pos = Vector3.new(x, trussY - 2.5, 0),
			yaw = 0,
			token = if i == 1 then "Cyan" else "Magenta",
			material = "Neon",
			neon = true,
		})
		part(lights, {
			name = "SpotLight" .. i,
			on = "SpotLens" .. i,
			token = if i == 1 then "Cyan" else "Magenta",
			brightness = c.LightBrightness,
			range = c.LightRange,
		})
	end
	return { parts = parts, lights = lights }
end

-- Every palette token the plan names (a spec checks each exists and no surface uses a glow token).
function AuraRoomPlan.tokens(plan: { parts: { any }, lights: { any } }): { string }
	local seen, out = {}, {}
	for _, p in plan.parts do
		if not seen[p.token] then
			seen[p.token] = true
			table.insert(out, p.token)
		end
	end
	for _, l in plan.lights do
		if not seen[l.token] then
			seen[l.token] = true
			table.insert(out, l.token)
		end
	end
	return out
end

return AuraRoomPlan
