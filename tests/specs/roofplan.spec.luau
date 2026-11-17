--!nonstrict
-- The roof plan (Shared/RoofPlan, docs/reviews/full-roof-audit.md): a continuous roof over the whole shell in a few big parts.
-- Pure geometry, so the checks run on the plan itself: every point of the footprint is under a slab at the zone's own height,
-- the slabs add up to the polygons they fill, a taller nested zone is cut out of its parent and a lower one is not, every wall
-- meets a roof or a fascia, every step between two roofs is closed, colours are the zones' palette tokens, and the part count
-- stays inside the budget (docs/arcade-redesign.md, section 5b).

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local RoofPlan = t.load("src/shared/RoofPlan.luau")
	local ZoneAesthetics = t.load("src/shared/ZoneAesthetics.luau")
	local VenuePalette = t.load("src/shared/VenuePalette.luau")

	local layout = VenueLayout.get("redesign")
	local plan = RoofPlan.build(layout)
	local P = RoofPlan.Params
	local B = VenueBlockout

	local slabByName = {}
	for _, s in plan.slabs do
		slabByName[s.name] = s
	end

	-- Plan basics ---------------------------------------------------------------------------------------------------
	t.equal("no edge is left without a wall or a roof", #plan.problems, 0)
	t.equal("nothing is left open by design", #RoofPlan.OpenByDesign, 0)
	t.check("one slab per zone plus the Arcade's south flat (20 zones since the west annex, R-0026)", #plan.slabs == 20 + 1)
	t.check("the same plan twice is the same", RoofPlan.build(layout).stats.parts == plan.stats.parts)
	-- 176 old slabs and markers (the markers go: nothing looked them up by name); budget in section 5b
	t.check("the roof is at most 200 parts", plan.stats.parts <= 200)
	t.check("the slabs are few big parts", plan.stats.slabParts <= 125)

	-- Heights ---------------------------------------------------------------------------------------------------------
	t.equal("the plaza's roof is the atrium's 40", slabByName.Ceiling_EntrancePlaza.y, 40)
	t.equal("the rotunda's roof is the dome's 72", slabByName.Ceiling_MogArena.y, 72)
	t.equal("the Arcade is 30", slabByName.Ceiling_Arcade.y, 30)
	t.equal("and 32 over its south flat", slabByName.Ceiling_ArcadeSouth.y, 32)
	t.check("the tunnel slopes from 18 to 16", slabByName.Ceiling_EntranceTunnel.slope ~= nil)
	t.near("the tunnel roof is 18 at the lip", RoofPlan.heightAt(layout, "EntranceTunnel", 100, 130), 18, 1e-6)
	t.near("and 16 at the pinch", RoofPlan.heightAt(layout, "EntranceTunnel", 100, 109), 16, 1e-6)
	for _, s in plan.slabs do
		if s.name ~= "Ceiling_ArcadeSouth" and not s.slope then
			t.equal(s.name .. " is at its zone's ceiling height", s.y, layout.ceilingY[s.zone])
		end
	end

	-- Pieces: areas and shapes ---------------------------------------------------------------------------------------
	local function pieceArea(piece: any): number
		if piece.kind == "box" then
			return (piece.x1 - piece.x0) * (piece.z1 - piece.z0)
		end
		local a, b, c = piece.a, piece.b, piece.c
		if piece.kind == "wedge" then
			a, b, c = piece.r, piece.a, piece.b
		end
		return math.abs((b[1] - a[1]) * (c[2] - a[2]) - (c[1] - a[1]) * (b[2] - a[2])) / 2
	end
	local polys = B.zonePolygons(layout)
	local southArea = 0
	for _, c in B.ceilings(layout) do
		if c.name == "ArcadeSouth" then
			southArea = math.abs(B.area(c.poly))
		end
	end
	for _, s in plan.slabs do
		local sum = 0
		for _, piece in s.pieces do
			sum += pieceArea(piece)
			if piece.kind == "wedge" then
				local r, a, b = piece.r, piece.a, piece.b
				t.check(
					s.name .. " wedge has a right angle with axis-aligned legs",
					math.abs((a[1] - r[1]) * (b[1] - r[1]) + (a[2] - r[2]) * (b[2] - r[2])) < 1e-6
				)
			end
		end
		local want
		if s.name == "Ceiling_ArcadeSouth" then
			want = southArea
		else
			want = math.abs(B.area(polys[s.zone]))
			for _, child in layout.cutouts[s.zone] or {} do
				if layout.ceilingY[child] >= layout.ceilingY[s.zone] - 0.01 then
					want -= math.abs(B.area(polys[child]))
				end
			end
			if s.zone == "Arcade" then
				want -= southArea
			end
		end
		t.near(s.name .. " fills exactly the area it should (" .. string.format("%.1f", want) .. ")", sum, want, 0.05)
	end

	-- Coverage: every point of the footprint is under a slab at the zone's own height --------------------------------
	local function slabsAt(x: number, z: number): { any }
		local found = {}
		for _, s in plan.slabs do
			for _, piece in s.pieces do
				if RoofPlan.pieceContains(piece, x, z) then
					table.insert(found, s)
					break
				end
			end
		end
		return found
	end
	local bounds = layout.bounds
	local cells, uncovered, wrongHeight, badOverlap = 0, 0, 0, 0
	local firstBad
	local x = bounds.x0 + 2.37
	while x < bounds.x1 do
		local z = bounds.z0 + 2.61
		while z < bounds.z1 do
			if B.contains(layout.shell, x, z) then
				cells += 1
				local zone = B.zoneAt(layout, x, z)
				local found = slabsAt(x, z)
				if #found == 0 then
					uncovered += 1
					firstBad = firstBad or string.format("(%.1f, %.1f) %s", x, z, tostring(zone))
				else
					local lowest = math.huge
					for _, s in found do
						lowest = math.min(lowest, if s.slope then RoofPlan.heightAt(layout, s.zone, x, z) else s.y)
					end
					if math.abs(lowest - RoofPlan.heightAt(layout, zone, x, z)) > 0.01 then
						wrongHeight += 1
						firstBad = firstBad or string.format("(%.1f, %.1f) %s lowest %.1f", x, z, tostring(zone), lowest)
					end
					-- two slabs over one point only where the Arcade runs over a lower nested zone
					if #found > 1 then
						local ok = #found == 2
						if ok then
							local a, b = found[1], found[2]
							local parent, child = a, b
							if b.zone == "Arcade" then
								parent, child = b, a
							end
							ok = parent.zone == "Arcade" and child.y < parent.y and plan.covers.Arcade[child.zone] == true
						end
						if not ok then
							badOverlap += 1
							firstBad = firstBad or string.format("(%.1f, %.1f) %d slabs", x, z, #found)
						end
					end
				end
			end
			z += 4
		end
		x += 4
	end
	t.check("the grid has thousands of cells", cells > 5000)
	t.equal("no cell of the footprint is without a roof" .. (firstBad and (" (" .. firstBad .. ")") or ""), uncovered, 0)
	t.equal("every cell's lowest roof is its zone's own height", wrongHeight, 0)
	t.equal("slabs overlap only where the Arcade runs over a lower nested zone", badOverlap, 0)

	-- A taller nested zone is cut out of the Arcade's slab, a lower one is not
	local function covered(zone: string, px: number, pz: number): boolean
		return slabByName["Ceiling_" .. zone] ~= nil
			and (function()
				for _, piece in slabByName["Ceiling_" .. zone].pieces do
					if RoofPlan.pieceContains(piece, px, pz) then
						return true
					end
				end
				return false
			end)()
	end
	t.check("the plaza is cut out of the Arcade's slab", not covered("Arcade", 100, 60))
	t.check("the rotunda is cut out of it", not covered("Arcade", 100, -58))
	t.check("the Sports Court is cut out of it", not covered("Arcade", 0, -50))
	t.check("the Party Room (20) lies under the Arcade's roof (30)", covered("Arcade", 195, -150))
	t.check("the Raceway (24) lies under the Arcade's roof (30)", covered("Arcade", 170, 90))
	t.check("the loop ring is roofed", covered("Arcade", 24, -58))
	t.check("the strip between the loop and the Video Alley is roofed (it was open sky)", covered("Arcade", 188, -50))

	-- Walls and steps are closed ------------------------------------------------------------------------------------
	local function inFascia(f: any, px: number, py: number, pz: number): boolean
		if py < f.y0 - 1e-6 or py > f.y1 + 1e-6 then
			return false
		end
		local dx, dz = px - f.x, pz - f.z
		local along = dx * math.sin(f.yaw) + dz * math.cos(f.yaw)
		local across = dx * math.cos(f.yaw) - dz * math.sin(f.yaw)
		return math.abs(along) <= f.length / 2 + 1e-6 and math.abs(across) <= f.thickness / 2 + 1e-6
	end
	local function closed(px: number, py: number, pz: number): boolean
		for _, f in plan.fascias do
			if inFascia(f, px, py, pz) then
				return true
			end
		end
		return false
	end
	local walls = B.walls(layout)
	local function wallTop(px: number, pz: number): number
		local top = 0
		for _, w in walls do
			if
				(w.kind == "solid" or w.kind == "glass")
				and w.top >= P.MinRoofWall
				and not string.find(w.name, "Rail", 1, true)
				and not string.find(w.name, "MouthWall", 1, true)
			then
				for i = 1, #w.points - 1 do
					local p, q = w.points[i], w.points[i + 1]
					local dx, dz = q[1] - p[1], q[2] - p[2]
					local len2 = math.max(dx * dx + dz * dz, 1e-9)
					local u = math.clamp(((px - p[1]) * dx + (pz - p[2]) * dz) / len2, 0, 1)
					local d = math.sqrt((px - p[1] - dx * u) ^ 2 + (pz - p[2] - dz * u) ^ 2)
					if d <= w.thickness / 2 + P.WallReach and (w.y0 <= top + 0.6) then
						top = math.max(top, w.top)
					end
				end
			end
		end
		return top
	end
	local wallSamples, openWall, firstOpenWall = 0, 0, nil
	for _, w in walls do
		local isRail = string.find(w.name, "Rail", 1, true) or string.find(w.name, "MouthWall", 1, true)
		if (w.kind == "solid" or w.kind == "glass") and w.top >= P.MinRoofWall and not isRail then
			for i = 1, #w.points - 1 do
				local p, q = w.points[i], w.points[i + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local len = math.sqrt(dx * dx + dz * dz)
				local n = math.max(1, math.floor(len / 3))
				for k = 0, n do
					local mx, mz = p[1] + dx * (k / n), p[2] + dz * (k / n)
					local nx, nz = dz / len, -dx / len
					-- the lowest roof beside the wall: a wall must reach it (or a fascia must carry on up to it)
					local low = math.huge
					for _, side in { -1, 1 } do
						local zone = B.zoneAt(layout, mx + nx * 1.2 * side, mz + nz * 1.2 * side)
						if zone then
							low = math.min(low, RoofPlan.heightAt(layout, zone, mx, mz))
						end
					end
					local top = wallTop(mx, mz)
					-- an outer wall of a room under its parent's roof stands to that roof
					local sideZones = {}
					for _, side in { -1, 1 } do
						local zone = B.zoneAt(layout, mx + nx * 1.2 * side, mz + nz * 1.2 * side)
						if zone then
							table.insert(sideZones, zone)
						end
					end
					if #sideZones == 1 then
						for parent, kids in plan.covers do
							if kids[sideZones[1]] then
								low = math.max(low, RoofPlan.heightAt(layout, parent, mx, mz))
							end
						end
					end
					if low < math.huge and top < low - 0.05 and w.y0 <= 0.6 and top == w.top then
						wallSamples += 1
						local ok = true
						local y = top + 0.1
						while y < low - 0.1 do
							ok = ok and closed(mx, y, mz)
							y += 0.5
						end
						if not ok then
							openWall += 1
							firstOpenWall = firstOpenWall or string.format("%s at (%.0f, %.0f) top %.1f roof %.1f", w.name, mx, mz, top, low)
						end
					end
				end
			end
		end
	end
	t.check("walls shorter than their roof were found", wallSamples > 20)
	t.equal("every wall that stops short of its roof has a header up to it" .. (firstOpenWall and (" (" .. firstOpenWall .. ")") or ""), openWall, 0)

	local stepSamples, openStep, firstOpenStep = 0, 0, nil
	local rings = table.clone(polys)
	for _, c in B.ceilings(layout) do
		if c.name == "ArcadeSouth" then
			rings.ArcadeSouth = c.poly -- a step inside one zone
		end
	end
	for name, poly in rings do
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local nx, nz = dz / len, -dx / len
			if B.area(poly) < 0 then
				nx, nz = -nx, -nz
			end
			local n = math.max(1, math.floor(len / 3))
			for k = 0, n do
				local mx, mz = p[1] + dx * (k / n), p[2] + dz * (k / n)
				local inner = B.zoneAt(layout, mx - nx * 1.2, mz - nz * 1.2)
				local outer = B.zoneAt(layout, mx + nx * 1.2, mz + nz * 1.2)
				if inner and outer then
					local hIn = RoofPlan.heightAt(layout, inner, mx - nx * 1.2, mz - nz * 1.2)
					local hOut = RoofPlan.heightAt(layout, outer, mx + nx * 1.2, mz + nz * 1.2)
					local low, high = math.min(hIn, hOut), math.max(hIn, hOut)
					local highZone, lowZone = if hIn > hOut then inner else outer, if hIn > hOut then outer else inner
					local enclosed = plan.covers[highZone] and plan.covers[highZone][lowZone]
					if high - low > 0.5 and not enclosed and not (inner == outer and name ~= "ArcadeSouth") then
						stepSamples += 1
						local top = wallTop(mx, mz)
						local ok = true
						local y = math.max(low, top) + 0.4
						while y < high - 0.1 do
							ok = ok and (closed(mx, y, mz) or top >= y)
							y += 0.5
						end
						if not ok then
							openStep += 1
							firstOpenStep = firstOpenStep or string.format("%s|%s at (%.0f, %.0f) %.0f vs %.0f", inner, outer, mx, mz, hIn, hOut)
						end
					end
				end
			end
		end
	end
	t.check("steps between roofs were found", stepSamples > 50)
	t.equal("every step between two roofs is closed" .. (firstOpenStep and (" (" .. firstOpenStep .. ")") or ""), openStep, 0)

	-- Looks: palette tokens of the zone's own sub-aesthetic ----------------------------------------------------------
	local materials = { SmoothPlastic = true, Fabric = true, Concrete = true }
	for sub, look in RoofPlan.Looks do
		local info = ZoneAesthetics.Subs[sub]
		t.check(sub .. " is a sub-aesthetic", info ~= nil)
		if info then
			t.check(sub .. " roof token is one of its palette tokens", table.find(info.palette, look.token) ~= nil)
		end
		t.check(sub .. " roof token paints large surfaces", VenuePalette.SurfaceRoles[VenuePalette.roles[look.token] or ""] == true)
		t.check(sub .. " material is a known one", materials[look.material] == true)
	end
	for _, zone in ZoneAesthetics.zoneNames() do
		local sub = ZoneAesthetics.subFor(zone)
		t.check(zone .. " has a roof look", RoofPlan.Looks[sub] ~= nil)
	end
	t.check("headers are the wall's colour", VenuePalette.roles[RoofPlan.HeaderToken] == "base")
	for _, s in plan.slabs do
		t.check(s.name .. " colour is a palette token", VenuePalette.roles[s.token] ~= nil)
	end
	for _, f in plan.fascias do
		t.check("fascia colour is a palette token", VenuePalette.roles[f.token] ~= nil)
		t.check("fascia has a height and a length", f.y1 - f.y0 > 0.1 and f.length > 0.1)
	end
end
