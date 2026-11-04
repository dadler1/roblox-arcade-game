--!nonstrict
-- The roof of the whole venue as pure data (docs/reviews/full-roof-audit.md): one continuous roof over the shell's footprint,
-- worked out from VenueLayout without making an Instance, so Lune can test it and VenueV2 (and the Studio script that
-- applies it to the saved venue) just builds what it says.
--
--   slabs     one per zone: the zone's polygon (minus any nested zone whose roof is as high or higher: the Arcade's soffit has
--             holes for the plaza, the Sports Court and the rotunda) at the zone's ceiling height, cut into a few big pieces:
--             a box for every rectangle, a one-wedge right triangle for every chamfer, two wedges only where nothing else fits.
--             A nested zone with a LOWER roof is not cut out: the parent's slab runs over it, so that room sits under the
--             Arcade's roof and its sides need no fascia.
--   fascias   vertical panels along zone edges where a roof does not meet a wall or the next roof: HEADERS close a wall's top
--             to the roof it is under (the wall is lower than the roof), STEPS close the face between two roofs of different
--             heights (the face of the taller one, from the lower roof up into the taller slab). Each is tucked a quarter stud
--             into the slab it meets, so there is no sky sliver. Nothing here is a hole: the plan has no skylight, window or
--             open edge (RoofPlan.OpenByDesign is empty; the Lobby's skylights are lit panels UNDER the roof, the Sky Climb is
--             roofed at 72, the arena's glass is see-through but sealed by the dome).
--   problems  edges the plan could not close (an exterior edge with no wall); the spec requires none.
--
-- Heights come from layout.ceilingY (the tunnel slopes 18 to 16, the Arcade is 32 over its south flat); colours and
-- materials from the zone's sub-aesthetic (ZoneAesthetics) through RoofPlan.Looks, palette tokens only.
-- Coordinates are layout coordinates (VenueV2 adds the staged offset).

local VenueBlockout = require(script.Parent.VenueBlockout)
local ZoneAesthetics = require(script.Parent.ZoneAesthetics)
local VenuePalette = require(script.Parent.VenuePalette)

local RoofPlan = {}

RoofPlan.Params = {
	Thickness = 0.5, -- a roof slab: its underside is the ceiling height
	Tuck = 0.25, -- a fascia reaches this far into the slab it meets
	WallTuck = 0.3, -- and this far down into the wall it sits on
	StepThickness = 0.8, -- a fascia where there is no wall under it
	Sample = 2, -- studs between samples along an edge
	Overlap = 0.02, -- boxes of one slab overlap by this much at their seams
	WallReach = 0.6, -- a wall belongs to an edge when its centre line is within half its thickness plus this
	MinHeader = 0.05, -- a wall this close to the roof (or less) needs no header
	MinRoofWall = 6, -- walls lower than this (planters, rails) are not roof-bound
}

-- The look of a roof's underside per sub-aesthetic: a palette token from the sub's own palette (ZoneAesthetics) and a
-- Material name. Dark rooms keep Ink (the Surfaces.Ceiling token); the daylight rooms and the warm ones take a lighter or
-- warmer token of their own palette (docs/venue-aesthetic-map.md, section 4).
RoofPlan.Looks = {
	arcadeNeon = { token = "Ink", material = "SmoothPlastic" },
	retroCrt = { token = "Plum", material = "SmoothPlastic" },
	videoAlley = { token = "Ink", material = "SmoothPlastic" },
	partyBay = { token = "Wall", material = "SmoothPlastic" },
	photoPop = { token = "Ink", material = "SmoothPlastic" },
	raceway = { token = "Ink", material = "SmoothPlastic" },
	sportsCourt = { token = "Trim", material = "SmoothPlastic" },
	prizeHall = { token = "Plum", material = "SmoothPlastic" },
	boardCafe = { token = "Blush", material = "Fabric" }, -- acoustic tile
	diner = { token = "Lilac", material = "SmoothPlastic" },
	showJam = { token = "Plum", material = "Fabric" }, -- acoustic panels
	skyClimb = { token = "Ink", material = "SmoothPlastic" },
	backHall = { token = "Wall", material = "SmoothPlastic" }, -- concrete-look
	lobby = { token = "LilacDeep", material = "SmoothPlastic" },
	mogStage = { token = "Ink", material = "SmoothPlastic" },
}
RoofPlan.HeaderToken = "Wall" -- a header over a wall is the wall's own colour (VenuePalette.Surfaces.Wall)
RoofPlan.OpenByDesign = {} -- nothing is left open; see the header

local EPS = 1e-6

-- Heights ---------------------------------------------------------------------------------------------------------------

local function zoneEntries(layout: any): { [string]: any }
	local out = {}
	for _, c in layout.ceilings or {} do
		out[c.zone] = c
	end
	return out
end

-- The rectangle of the Arcade's south flat (the loop's southernmost run), or nil.
local function southRect(layout: any): any?
	for _, c in VenueBlockout.ceilings(layout) do
		if c.name == "ArcadeSouth" then
			return VenueBlockout.asRect(c.poly), c.y
		end
	end
	return nil
end

-- The ceiling height (a slab's underside) of `zone` at layout point (x, z).
function RoofPlan.heightAt(layout: any, zone: string, x: number, z: number): number
	local base = layout.ceilingY[zone]
	local entry = zoneEntries(layout)[zone]
	if entry and entry.slope then
		local s = entry.slope
		return s.y0 + (s.y1 - s.y0) * math.clamp((z - s.z0) / (s.z1 - s.z0), 0, 1)
	end
	if zone == "Arcade" then
		local r, y = southRect(layout)
		if r and x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
			return y
		end
	end
	return base
end

-- The ceiling height over a layout point (the smallest zone that holds it), or nil outside the shell.
function RoofPlan.roofAt(layout: any, x: number, z: number): (number?, string?)
	local zone = VenueBlockout.zoneAt(layout, x, z)
	if not zone then
		return nil, nil
	end
	return RoofPlan.heightAt(layout, zone, x, z), zone
end

-- Slab pieces -----------------------------------------------------------------------------------------------------------

local function xAt(edge: any, z: number): number
	local p, q = edge.p, edge.q
	local dz = q[2] - p[2]
	if math.abs(dz) < EPS then
		return p[1]
	end
	return p[1] + (z - p[2]) / dz * (q[1] - p[1])
end

-- The cross-section of a ring at height z: { { l = edge, r = edge, a = x, b = x } } sorted by x.
local function intervalsAt(poly: { any }, tag: string, z: number): { any }
	local crossings = {}
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		if (p[2] <= z) ~= (q[2] <= z) then
			local edge = { p = p, q = q, id = tag .. i }
			table.insert(crossings, { x = xAt(edge, z), edge = edge })
		end
	end
	table.sort(crossings, function(a, b)
		return a.x < b.x
	end)
	local out = {}
	for i = 1, #crossings - 1, 2 do
		table.insert(out, { l = crossings[i].edge, r = crossings[i + 1].edge, a = crossings[i].x, b = crossings[i + 1].x })
	end
	return out
end

local function subtract(subject: { any }, cut: { any }): { any }
	local pieces = subject
	for _, c in cut do
		local nextPieces = {}
		for _, piece in pieces do
			if c.b <= piece.a + EPS or c.a >= piece.b - EPS then
				table.insert(nextPieces, piece)
			else
				if c.a > piece.a + EPS then
					table.insert(nextPieces, { l = piece.l, r = c.l, a = piece.a, b = c.a })
				end
				if c.b < piece.b - EPS then
					table.insert(nextPieces, { l = c.r, r = piece.r, a = c.b, b = piece.b })
				end
			end
		end
		pieces = nextPieces
	end
	return pieces
end

-- `outer` minus `cuts` as trapezoids with two horizontal sides: { z0, z1, xl0, xr0, xl1, xr1 } (left and right x at z0 and z1).
-- Neighbouring bands with the same left and right edges are one trapezoid.
function RoofPlan.trapezoids(outer: { any }, cuts: { any }): { any }
	local zs, seen = {}, {}
	local function addZ(poly: { any })
		for _, p in poly do
			local key = math.floor(p[2] * 1000 + 0.5)
			if not seen[key] then
				seen[key] = true
				table.insert(zs, p[2])
			end
		end
	end
	addZ(outer)
	for _, c in cuts do
		addZ(c)
	end
	table.sort(zs)
	local open, done = {}, {}
	for k = 1, #zs - 1 do
		local za, zb = zs[k], zs[k + 1]
		if zb - za > 1e-4 then
			local zm = (za + zb) / 2
			local subject = intervalsAt(outer, "o", zm)
			local cutIntervals = {}
			for i, c in cuts do
				for _, iv in intervalsAt(c, "c" .. i .. "_", zm) do
					table.insert(cutIntervals, iv)
				end
			end
			local nextOpen = {}
			for _, iv in subtract(subject, cutIntervals) do
				local key = iv.l.id .. "|" .. iv.r.id
				local cur = open[key]
				if cur and math.abs(cur.z1 - za) < 1e-4 then
					cur.z1 = zb
				else
					cur = { l = iv.l, r = iv.r, z0 = za, z1 = zb }
					table.insert(done, cur)
				end
				nextOpen[key] = cur
			end
			open = nextOpen
		end
	end
	local out = {}
	for _, t in done do
		local trap = {
			z0 = t.z0,
			z1 = t.z1,
			xl0 = xAt(t.l, t.z0),
			xr0 = xAt(t.r, t.z0),
			xl1 = xAt(t.l, t.z1),
			xr1 = xAt(t.r, t.z1),
		}
		local mid = ((trap.xr0 - trap.xl0) + (trap.xr1 - trap.xl1)) / 2
		if mid * (trap.z1 - trap.z0) > 0.05 then
			table.insert(out, trap)
		end
	end
	return out
end

-- A trapezoid as pieces: box { x0, x1, z0, z1 }, wedge { r, a, b } (a right triangle: the right angle at r, legs to a and b,
-- both along an axis; one part) or tri { a, b, c } (any triangle; two parts). `tris` forces triangles (a sloping slab).
function RoofPlan.pieces(trap: any, tris: boolean?): { any }
	local out: { any } = {}
	local z0, z1 = trap.z0, trap.z1
	local p1, p2, p3, p4 = { trap.xl0, z0 }, { trap.xr0, z0 }, { trap.xr1, z1 }, { trap.xl1, z1 }
	if tris then
		if trap.xr0 - trap.xl0 > EPS then
			table.insert(out, { kind = "tri", a = p1, b = p2, c = p3 })
			if trap.xr1 - trap.xl1 > EPS then
				table.insert(out, { kind = "tri", a = p1, b = p3, c = p4 })
			end
		else
			table.insert(out, { kind = "tri", a = p1, b = p3, c = p4 })
		end
		return out
	end
	local coreL, coreR = math.max(trap.xl0, trap.xl1), math.min(trap.xr0, trap.xr1)
	if coreR - coreL > EPS then
		table.insert(out, { kind = "box", x0 = coreL, x1 = coreR, z0 = z0, z1 = z1 })
		if math.abs(trap.xl0 - trap.xl1) > EPS then
			if trap.xl0 < trap.xl1 then -- the side leans in as it goes up: right angle at (xl1, z0)
				table.insert(out, { kind = "wedge", r = { trap.xl1, z0 }, a = { trap.xl0, z0 }, b = { trap.xl1, z1 } })
			else
				table.insert(out, { kind = "wedge", r = { trap.xl0, z1 }, a = { trap.xl1, z1 }, b = { trap.xl0, z0 } })
			end
		end
		if math.abs(trap.xr0 - trap.xr1) > EPS then
			if trap.xr0 > trap.xr1 then
				table.insert(out, { kind = "wedge", r = { trap.xr1, z0 }, a = { trap.xr0, z0 }, b = { trap.xr1, z1 } })
			else
				table.insert(out, { kind = "wedge", r = { trap.xr0, z1 }, a = { trap.xr1, z1 }, b = { trap.xr0, z0 } })
			end
		end
		return out
	end
	-- no rectangle in it (a triangle, or sides that lean the same way past each other): two triangles
	if trap.xr0 - trap.xl0 > EPS and trap.xr1 - trap.xl1 > EPS then
		table.insert(out, { kind = "tri", a = p1, b = p2, c = p3 })
		table.insert(out, { kind = "tri", a = p1, b = p3, c = p4 })
	elseif trap.xr0 - trap.xl0 > EPS then
		table.insert(out, { kind = "tri", a = p1, b = p2, c = { trap.xl1, z1 } })
	else
		table.insert(out, { kind = "tri", a = p1, b = p3, c = p4 })
	end
	return out
end

-- Parts a piece takes to build.
function RoofPlan.partsOf(piece: any): number
	return if piece.kind == "tri" then 2 else 1
end

-- Is layout point (x, z) inside the piece (the edge counts)?
function RoofPlan.pieceContains(piece: any, x: number, z: number): boolean
	if piece.kind == "box" then
		return x >= piece.x0 - 1e-6 and x <= piece.x1 + 1e-6 and z >= piece.z0 - 1e-6 and z <= piece.z1 + 1e-6
	end
	local pts = if piece.kind == "wedge" then { piece.r, piece.a, piece.b } else { piece.a, piece.b, piece.c }
	local function side(p, q): number
		return (q[1] - p[1]) * (z - p[2]) - (q[2] - p[2]) * (x - p[1])
	end
	local d1, d2, d3 = side(pts[1], pts[2]), side(pts[2], pts[3]), side(pts[3], pts[1])
	local neg = d1 < -1e-6 or d2 < -1e-6 or d3 < -1e-6
	local pos = d1 > 1e-6 or d2 > 1e-6 or d3 > 1e-6
	return not (neg and pos)
end

-- Zones ---------------------------------------------------------------------------------------------------------------

-- The nested zones a parent's slab is cut for: their roof is as high as the parent's or higher.
local function cutsFor(layout: any, parent: string): { any }
	local polys = VenueBlockout.zonePolygons(layout)
	local cuts = {}
	local children = layout.cutouts and layout.cutouts[parent] or {}
	for _, child in children do
		if layout.ceilingY[child] >= layout.ceilingY[parent] - 0.01 then
			table.insert(cuts, polys[child])
		end
	end
	return cuts
end

function RoofPlan.lookOf(zone: string): any
	local sub = ZoneAesthetics.subFor(zone)
	return RoofPlan.Looks[sub or ""] or RoofPlan.Looks.arcadeNeon
end

-- The slab of one zone (or of a rectangle inside it, like the Arcade's south flat).
local function slabFor(name: string, zone: string, poly: { any }, cuts: { any }, y: number, slope: any?): any
	local tris = slope ~= nil
	local pieces = {}
	for _, trap in RoofPlan.trapezoids(poly, cuts) do
		for _, piece in RoofPlan.pieces(trap, tris) do
			table.insert(pieces, piece)
		end
	end
	local look = RoofPlan.lookOf(zone)
	return { name = name, zone = zone, y = y, slope = slope, token = look.token, material = look.material, pieces = pieces }
end

-- Fascias -------------------------------------------------------------------------------------------------------------

-- The walls that bound the roof: solid or glass, at least MinRoofWall high, not a rail or the dome's skirt.
local function roofWalls(layout: any): { any }
	local P = RoofPlan.Params
	local list = {}
	for _, w in VenueBlockout.walls(layout) do
		local rail = string.find(w.name, "Rail", 1, true) or string.find(w.name, "MouthWall", 1, true)
		if (w.kind == "solid" or w.kind == "glass") and w.top >= P.MinRoofWall and not rail then
			local segs = {}
			for i = 1, #w.points - 1 do
				local p, q = w.points[i], w.points[i + 1]
				local len = math.max(math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2), EPS)
				table.insert(segs, {
					p = p,
					q = q,
					ux = (q[1] - p[1]) / len,
					uz = (q[2] - p[2]) / len,
					x0 = math.min(p[1], q[1]),
					x1 = math.max(p[1], q[1]),
					z0 = math.min(p[2], q[2]),
					z1 = math.max(p[2], q[2]),
				})
			end
			table.insert(list, { name = w.name, y0 = w.y0, top = w.top, thickness = w.thickness, segs = segs })
		end
	end
	return list
end

local function distanceToSeg(s: any, x: number, z: number): number
	local dx, dz = s.q[1] - s.p[1], s.q[2] - s.p[2]
	local len2 = math.max(dx * dx + dz * dz, 1e-9)
	local t = math.clamp(((x - s.p[1]) * dx + (z - s.p[2]) * dz) / len2, 0, 1)
	local px, pz = s.p[1] + dx * t, s.p[2] + dz * t
	return math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
end

-- The top of the stack of roof-bound walls standing on (x, z) from the floor (stacked walls count: a glass front with a
-- bulkhead over it), and the thickest of them; 0 if there is none.
local function stackAt(walls: { any }, x: number, z: number, ux: number, uz: number): (number, number, string?)
	local near = {}
	for _, w in walls do
		local reach = w.thickness / 2 + RoofPlan.Params.WallReach
		for _, s in w.segs do
			-- only walls that run along the edge: a wall meeting it at a corner is not the wall under this stretch of it
			if
				x >= s.x0 - reach
				and x <= s.x1 + reach
				and z >= s.z0 - reach
				and z <= s.z1 + reach
				and math.abs(s.ux * ux + s.uz * uz) > 0.9
				and (x - s.p[1]) * s.ux + (z - s.p[2]) * s.uz >= -0.3 -- not past the wall's end (the next wall's own height counts there)
				and (x - s.q[1]) * s.ux + (z - s.q[2]) * s.uz <= 0.3
				and distanceToSeg(s, x, z) <= reach
			then
				table.insert(near, w)
				break
			end
		end
	end
	table.sort(near, function(a, b)
		return a.y0 < b.y0
	end)
	local top, thick, name = 0, 0, nil
	for _, w in near do
		if w.y0 <= top + 0.6 then
			if w.top > top then
				top, name = w.top, w.name
			end
			thick = math.max(thick, w.thickness)
		end
	end
	return top, thick, name
end

local function nearEdge(layout: any, x: number, z: number, within: number): boolean
	for _, poly in VenueBlockout.zonePolygons(layout) do
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			if distanceToSeg({ p = p, q = q }, x, z) <= within then
				return true
			end
		end
	end
	return false
end

-- What one boundary sample needs: nil, or { kind, y0, y1, thickness, token, zin, zout, wall }.
local function bandAt(layout: any, walls: { any }, covers: any, mx: number, mz: number, nx: number, nz: number): (any?, string?)
	local P = RoofPlan.Params
	local inner = VenueBlockout.zoneAt(layout, mx - nx * 1.2, mz - nz * 1.2)
	local outer = VenueBlockout.zoneAt(layout, mx + nx * 1.2, mz + nz * 1.2)
	if not inner then
		return nil, string.format("no zone 1.2 studs inside the edge at %.1f, %.1f", mx, mz)
	end
	local hIn = RoofPlan.heightAt(layout, inner, mx - nx * 1.2, mz - nz * 1.2)
	local hOut = if outer then RoofPlan.heightAt(layout, outer, mx + nx * 1.2, mz + nz * 1.2) else nil
	if inner == outer and math.abs(hIn - (hOut or hIn)) <= P.MinHeader then
		return nil -- one zone, one roof: nothing to close (the Arcade's south flat is a step inside one zone)
	end
	local lowH, lowZone, highH, highZone = hIn, inner, hIn, inner
	if not outer then
		-- an outer wall of a room that lies under its parent's roof (a Party Room under the Arcade's) stands to that roof:
		-- the air over the room's own roof is the parent's, and its slab edge is the building's edge
		for parent, children in covers do
			if children[inner] then
				lowH = math.max(lowH, RoofPlan.heightAt(layout, parent, mx - nx * 1.2, mz - nz * 1.2))
				highH = lowH
			end
		end
	end
	if hOut then
		if hOut < hIn then
			lowH, lowZone = hOut, outer
		else
			highH, highZone = hOut, outer
		end
	end
	local top, thick, wallName = stackAt(walls, mx, mz, -nz, nx)
	local stepNeeded = highH - lowH > P.MinHeader and not (covers[highZone] and covers[highZone][lowZone])
	if top <= 0 then
		if not outer then
			return nil, "exterior edge without a wall at " .. string.format("%.1f, %.1f (%s)", mx, mz, inner)
		end
		if not stepNeeded then
			return nil
		end
		return {
			kind = "step",
			y0 = lowH + P.Tuck,
			y1 = highH + P.Tuck,
			thickness = P.StepThickness,
			token = RoofPlan.lookOf(highZone).token,
			zin = inner,
			zout = outer,
		}
	end
	local needHeader = top < lowH - P.MinHeader
	-- a wall that rises past a lower room's roof under its parent's roof (the stub of the Retro Corner's east wall inside the
	-- Arcade) is carried up to that roof
	local pokesThrough = covers[highZone] ~= nil and covers[highZone][lowZone] == true and top > lowH + P.MinHeader and top < highH - P.MinHeader
	local reachTop = if stepNeeded or pokesThrough then highH else lowH
	if not needHeader and not pokesThrough and not (stepNeeded and top < highH - P.MinHeader) then
		return nil
	end
	return {
		kind = if needHeader or pokesThrough then "header" else "step",
		y0 = top - P.WallTuck,
		y1 = reachTop + P.Tuck,
		thickness = math.max(thick, 0.6),
		token = RoofPlan.HeaderToken,
		zin = inner,
		zout = outer or "Outside",
		wall = wallName,
	}
end

local function sameBand(a: any, b: any): boolean
	return a ~= nil
		and b ~= nil
		and a.kind == b.kind
		and a.zin == b.zin
		and a.zout == b.zout
		and a.token == b.token
		and a.wall == b.wall
		and math.abs(a.y0 - b.y0) < 0.2
		and math.abs(a.y1 - b.y1) < 0.2
		and math.abs(a.thickness - b.thickness) < 0.01
end

-- Free-standing walls (not on a zone edge): the header up to the roof of the room they stand in.
local function standingHeaders(layout: any, walls: { any }, out: { any })
	local P = RoofPlan.Params
	for _, w in walls do
		for _, s in w.segs do
			local dx, dz = s.q[1] - s.p[1], s.q[2] - s.p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			if len < EPS then
				continue
			end
			local ux, uz = dx / len, dz / len
			local n = math.max(1, math.ceil(len / P.Sample))
			local run
			local function flush()
				if run then
					local t0, t1 = run.t0 - 0.1, run.t1 + 0.1
					local mid = (t0 + t1) / 2
					table.insert(out, {
						kind = "header",
						name = w.name,
						zin = run.zone,
						zout = run.zone,
						x = s.p[1] + ux * mid,
						z = s.p[2] + uz * mid,
						yaw = math.atan2(dx, dz),
						length = t1 - t0,
						y0 = run.y0,
						y1 = run.y1,
						thickness = math.max(w.thickness, 0.6),
						token = RoofPlan.HeaderToken,
					})
					run = nil
				end
			end
			for k = 1, n do
				local t = (k - 0.5) * len / n
				local mx, mz = s.p[1] + ux * t, s.p[2] + uz * t
				local zone = VenueBlockout.zoneAt(layout, mx, mz)
				local band
				-- a wall within 0.6 of a zone edge is the edge pass's (it reaches 1.6 from samples at most 1 stud away)
				if zone and not nearEdge(layout, mx, mz, 0.6) then
					local h = RoofPlan.heightAt(layout, zone, mx, mz)
					local top = stackAt(walls, mx, mz, ux, uz)
					-- the top of a stack carries the header; a wall under another one (a glass front below a bulkhead) does not
					if top < h - P.MinHeader and w.top >= top - 0.05 then
						band = { zone = zone, y0 = top - P.WallTuck, y1 = h + P.Tuck }
					end
				end
				if band and run and math.abs(run.y0 - band.y0) < 0.2 and math.abs(run.y1 - band.y1) < 0.2 and run.zone == band.zone then
					run.t1 = (k - 0.5) * len / n + len / n / 2
				else
					flush()
					if band then
						run = { zone = band.zone, y0 = band.y0, y1 = band.y1, t0 = (k - 1) * len / n, t1 = k * len / n }
					end
				end
			end
			flush()
		end
	end
end

local function fasciasFor(layout: any, covers: any): ({ any }, { string })
	local P = RoofPlan.Params
	local walls = roofWalls(layout)
	local out, problems = {}, {}
	local done = {} -- sample points already handled (a shared edge is seen from both of its zones)
	local function claimed(x: number, z: number, ux: number, uz: number): boolean
		local cx, cz = math.floor(x), math.floor(z)
		for ix = cx - 1, cx + 1 do
			for iz = cz - 1, cz + 1 do
				for _, q in done[ix .. "," .. iz] or {} do
					if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < 1.01 ^ 2 and math.abs((q[1] - x) * uz - (q[2] - z) * ux) < 0.3 then -- on the same line
						return true
					end
				end
			end
		end
		return false
	end
	local function claim(x: number, z: number)
		local key = math.floor(x) .. "," .. math.floor(z)
		done[key] = done[key] or {}
		table.insert(done[key], { x, z })
	end
	local polys = VenueBlockout.zonePolygons(layout)
	local rings = {}
	for _, zname in VenueBlockout.zoneNames(layout) do
		table.insert(rings, { name = zname, poly = polys[zname] })
	end
	-- the Arcade's south flat is 2 studs higher than the rest of its zone: its sides are steps inside one zone
	local south = southRect(layout)
	if south then
		table.insert(rings, { name = "ArcadeSouth", poly = VenueBlockout.polygon(south) })
	end
	for _, ring in rings do
		local poly = ring.poly
		local ccw = VenueBlockout.area(poly) > 0
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			if len > EPS then
				local ux, uz = dx / len, dz / len
				-- outward normal: (uz, -ux) for a counter-clockwise ring (x right, z up)
				local nx, nz = uz, -ux
				if not ccw then
					nx, nz = -nx, -nz
				end
				local n = math.max(1, math.ceil(len / P.Sample))
				local run
				local function flush()
					if run then
						local th = run.band.thickness
						-- square the corner at a vertex (past the corner box of the next edge), overlap a stud into the next run elsewhere
						local t0 = run.t0 - (if run.t0 <= 1e-6 then th / 2 + 0.3 else 1.0)
						local t1 = run.t1 + (if run.t1 >= len - 1e-6 then th / 2 + 0.3 else 1.0)
						local mid = (t0 + t1) / 2
						table.insert(out, {
							kind = run.band.kind,
							name = run.band.wall or (run.band.zin .. "_" .. run.band.zout),
							zin = run.band.zin,
							zout = run.band.zout,
							x = p[1] + ux * mid,
							z = p[2] + uz * mid,
							yaw = math.atan2(dx, dz),
							length = t1 - t0,
							y0 = run.band.y0,
							y1 = run.band.y1,
							thickness = th,
							token = run.band.token,
						})
						run = nil
					end
				end
				for k = 1, n do
					local t = (k - 0.5) * len / n
					local mx, mz = p[1] + ux * t, p[2] + uz * t
					local band, problem = nil, nil
					if not claimed(mx, mz, ux, uz) then
						claim(mx, mz)
						band, problem = bandAt(layout, walls, covers, mx, mz, nx, nz)
						if problem then
							table.insert(problems, problem)
						end
					end
					if band and run and sameBand(run.band, band) then
						run.t1 = k * len / n
					else
						flush()
						if band then
							run = { band = band, t0 = (k - 1) * len / n, t1 = k * len / n }
						end
					end
				end
				flush()
			end
		end
	end
	standingHeaders(layout, walls, out)
	return out, problems
end

-- The plan -------------------------------------------------------------------------------------------------------------

-- RoofPlan.build(layout) -> { slabs, fascias, problems, stats = { slabParts, fasciaParts, parts } }
function RoofPlan.build(layout: any): any
	local polys = VenueBlockout.zonePolygons(layout)
	local entries = zoneEntries(layout)
	local slabs = {}
	for _, zone in VenueBlockout.zoneNames(layout) do
		local y = layout.ceilingY[zone]
		if y then
			local cuts = cutsFor(layout, zone)
			local slope = entries[zone] and entries[zone].slope
			if zone == "Arcade" then
				local r, ySouth = southRect(layout)
				if r then
					local poly = VenueBlockout.polygon(r)
					table.insert(cuts, poly)
					table.insert(slabs, slabFor("Ceiling_ArcadeSouth", zone, poly, {}, ySouth, nil))
				end
			end
			table.insert(slabs, slabFor("Ceiling_" .. zone, zone, polys[zone], cuts, y, slope))
		end
	end
	-- the zones a taller zone's slab runs over (a lower nested zone is not cut out of its parent's slab)
	local covers = {}
	for parent, children in layout.cutouts or {} do
		covers[parent] = {}
		for _, child in children do
			if layout.ceilingY[child] < layout.ceilingY[parent] - 0.01 then
				covers[parent][child] = true
			end
		end
	end
	local fascias, problems = fasciasFor(layout, covers)
	local slabParts, fasciaParts = 0, #fascias
	for _, s in slabs do
		for _, piece in s.pieces do
			slabParts += RoofPlan.partsOf(piece)
		end
	end
	return {
		slabs = slabs,
		fascias = fascias,
		problems = problems,
		covers = covers,
		stats = { slabParts = slabParts, fasciaParts = fasciaParts, parts = slabParts + fasciaParts },
	}
end

-- The palette colour of a token this module uses (a base or surface token only).
function RoofPlan.colorOf(token: string): Color3
	assert(VenuePalette.SurfaceRoles[VenuePalette.roles[token] or ""], "RoofPlan: " .. tostring(token) .. " may not paint a roof")
	return VenuePalette[token]
end

return RoofPlan
