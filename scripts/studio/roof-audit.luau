-- Roof audit of the saved venue (read-only; execute_luau, datamodel_type "Edit"). Started from backup-receiver.py:
--   local HttpService = game:GetService("HttpService")
--   return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/roof-audit.luau"))("cells,walls,steps,sky")
-- The argument lists the checks to run (default all four); a second argument is the root's name (default "Venue").
--
--   cells   a ray straight up from a CELL-stud grid across the whole shell footprint must hit a roof slab (Ceiling_* or Roof*)
--   walls   along the top of every full-height wall piece, the glass frames and the columns, a roof slab, a roof fascia or a
--           taller part must overlap a probe 0.05 under to 0.2 over the top (low walls, the arena's rails are named, not tested)
--   steps   where two zones with different roof heights meet, every height between the lower roof and the higher one at the
--           boundary must be closed by a part, or lie under a roof of the other side (an enclosed void)
--   sky     rays from head height in 24 directions (20, 40 and 65 degrees up) must hit the shell: one that escapes is open sky
--
-- It switches CanQuery on for the shell's parts while it runs (the slabs are built non-queryable) and puts every value back.
-- Output: counts first, then the failures grouped by zone or wall (at most MAXLIST lines each). Used before and after
-- the full-roof work: docs/reviews/full-roof-audit.md.

local modes, rootName = ...
modes = modes or "cells,walls,steps,sky"
rootName = rootName or "Venue"

local CELL = 4
local SKY_CELL = 8
local MAXLIST = 40
local RS = game:GetService("ReplicatedStorage")

local root = workspace:FindFirstChild(rootName)
local shell = root and root:FindFirstChild("Shell")
if not shell then
	return "no Workspace." .. rootName .. ".Shell"
end
local off = root:GetAttribute("OffsetX") or 0
-- a fresh copy of the layout module: a plugin `require` stays cached until Studio restarts, and the layout has changed since
local layoutCopy = RS.Shared.VenueLayout:Clone()
layoutCopy.Parent = game:GetService("ServerStorage")
local layout = require(layoutCopy).get("redesign")
layoutCopy:Destroy()

-- Geometry (layout coordinates; world x = layout x + off) ---------------------------------------------------------------
local function area(poly)
	local a = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		a += p[1] * q[2] - q[1] * p[2]
	end
	return math.abs(a) / 2
end
local function contains(poly, x, z)
	local inside = false
	local j = #poly
	for i = 1, #poly do
		local p, q = poly[i], poly[j]
		if (p[2] > z) ~= (q[2] > z) and x < (q[1] - p[1]) * (z - p[2]) / (q[2] - p[2]) + p[1] then
			inside = not inside
		end
		j = i
	end
	return inside
end
local zoneList = {}
for name, poly in layout.zones do
	table.insert(zoneList, { name = name, poly = poly, area = area(poly) })
end
table.sort(zoneList, function(a, b)
	return a.area < b.area
end)
local function zoneAt(x, z)
	for _, zn in zoneList do
		if contains(zn.poly, x, z) then
			return zn.name
		end
	end
	return nil
end
local function floorOf(zone)
	return (layout.floorY and layout.floorY[zone]) or 0
end
local shellPoly = layout.shell
local bounds = layout.bounds

-- Parts ---------------------------------------------------------------------------------------------------------------------
local function isRoof(p)
	return (p.Name:match("^Ceiling_") ~= nil or p.Name:match("^Roof") ~= nil) and p.Transparency < 1
end
local roofParts, shellParts, wallParts, columnParts = {}, {}, {}, {}
local toggled = {}
local function collect(folder, into)
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			if not d.CanQuery then
				table.insert(toggled, d)
			end
			table.insert(into, d)
		end
	end
end
collect(shell, shellParts)
for _, p in shellParts do
	if isRoof(p) then
		table.insert(roofParts, p)
	elseif p.Name:match("^Wall_") then
		table.insert(wallParts, p)
	end
end
local columns = root:FindFirstChild("Columns")
if columns then
	collect(columns, columnParts)
end
-- Everything the dome's skirt and the arena's walls are made of lives outside Shell: the arena group's DomeRing.
local arenaWalls = {}
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") and d.Name:match("^Wall_") and not d:IsDescendantOf(shell) then
		if not d.CanQuery then
			table.insert(toggled, d)
		end
		table.insert(arenaWalls, d)
	end
end
for _, p in arenaWalls do
	table.insert(wallParts, p)
end

local out = {}
local function say(fmt, ...)
	table.insert(out, select("#", ...) > 0 and fmt:format(...) or fmt)
end
local function clip(list, label)
	for i, line in list do
		if i > MAXLIST then
			say("  ... %d more %s", #list - MAXLIST, label)
			break
		end
		say("  %s", line)
	end
end

local function run()
	for _, p in toggled do
		p.CanQuery = true
	end
	local roofParams = RaycastParams.new()
	roofParams.FilterType = Enum.RaycastFilterType.Include
	roofParams.FilterDescendantsInstances = roofParts
	local shellInclude = {}
	for _, p in shellParts do
		table.insert(shellInclude, p)
	end
	for _, p in columnParts do
		table.insert(shellInclude, p)
	end
	for _, p in arenaWalls do
		table.insert(shellInclude, p)
	end
	local shellParams = RaycastParams.new()
	shellParams.FilterType = Enum.RaycastFilterType.Include
	shellParams.FilterDescendantsInstances = shellInclude
	local anyParams = RaycastParams.new()
	anyParams.FilterType = Enum.RaycastFilterType.Exclude
	anyParams.FilterDescendantsInstances = {}

	say("roof audit of Workspace.%s: %d roof parts (Ceiling_* and Roof*), %d wall parts, %d column parts", rootName, #roofParts, #wallParts, #columnParts)

	-- cells ---------------------------------------------------------------------------------------------------------------
	if modes:find("cells") then
		local perZone = {}
		local total, uncovered = 0, 0
		local x = bounds.x0 + CELL / 2 + 0.31
		while x < bounds.x1 do
			local z = bounds.z0 + CELL / 2 + 0.47
			while z < bounds.z1 do
				if contains(shellPoly, x, z) then
					local zone = zoneAt(x, z) or "(none)"
					local rec = perZone[zone]
					if not rec then
						rec = { cells = 0, bad = 0, x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge, heights = {}, sample = {}, above = {} }
						perZone[zone] = rec
					end
					rec.cells += 1
					total += 1
					local y0 = floorOf(zone) + 1
					local hit = workspace:Raycast(Vector3.new(x + off, y0, z), Vector3.new(0, 300, 0), roofParams)
					if hit then
						local h = math.floor(hit.Position.Y * 10 + 0.5) / 10
						rec.heights[h] = (rec.heights[h] or 0) + 1
					else
						rec.bad += 1
						uncovered += 1
						rec.x0, rec.x1, rec.z0, rec.z1 = math.min(rec.x0, x), math.max(rec.x1, x), math.min(rec.z0, z), math.max(rec.z1, z)
						if #rec.sample < 6 then
							table.insert(rec.sample, ("(%.0f, %.0f)"):format(x, z))
						end
						local above = workspace:Raycast(Vector3.new(x + off, y0, z), Vector3.new(0, 300, 0), anyParams)
						local label = above and above.Instance.Name or "sky"
						rec.above[label] = (rec.above[label] or 0) + 1
					end
				end
				z += CELL
			end
			x += CELL
		end
		say("")
		say(
			"CELLS (grid %d studs, ray up from the floor): %d cells, %d with no roof above (%.1f%%)",
			CELL,
			total,
			uncovered,
			uncovered / math.max(total, 1) * 100
		)
		local names = {}
		for name in perZone do
			table.insert(names, name)
		end
		table.sort(names)
		local lines = {}
		for _, name in names do
			local r = perZone[name]
			local hs = {}
			for h, n in r.heights do
				table.insert(hs, ("%s x%d"):format(tostring(h), n))
			end
			table.sort(hs)
			local line = ("%-14s %4d cells, %4d uncovered"):format(name, r.cells, r.bad)
			if r.bad > 0 then
				local ab = {}
				for label, n in r.above do
					table.insert(ab, ("%s x%d"):format(label, n))
				end
				table.sort(ab)
				line ..= (" box x %.0f..%.0f z %.0f..%.0f, e.g. %s; above them: %s"):format(
					r.x0,
					r.x1,
					r.z0,
					r.z1,
					table.concat(r.sample, " "),
					table.concat(ab, ", ")
				)
			end
			line ..= " | roof heights: " .. table.concat(hs, ", ")
			table.insert(lines, line)
		end
		clip(lines, "zones")
	end

	-- walls ---------------------------------------------------------------------------------------------------------------
	if modes:find("walls") then
		local lowNames = {}
		for _, w in layout.walls do
			if w.kind == "low" then
				lowNames[w.name] = true
			end
		end
		local function exempt(part)
			local name = part.Name:match("^Wall_(.-)_%d+$") or part.Name
			return lowNames[name]
				or name:find("Rail", 1, true) ~= nil
				or name:find("MouthWall", 1, true) ~= nil
				or name:find("Veneer", 1, true) ~= nil -- cladding on the face of a wall that is tested itself
				or part.Position.Y + part.Size.Y / 2 < 6
		end
		local probe = Instance.new("Part")
		probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch, probe.Transparency = true, false, false, false, 1
		probe.Size = Vector3.new(0.3, 0.25, 0.3)
		probe.Parent = workspace
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		local support = {}
		for _, p in roofParts do
			table.insert(support, p)
		end
		for _, p in wallParts do
			table.insert(support, p)
		end
		for _, p in columnParts do
			table.insert(support, p)
		end
		overlap.FilterDescendantsInstances = support
		local function topOf(p)
			return p.Position.Y + p.Size.Y / 2
		end
		local function supported(self, pos, top)
			probe.CFrame = CFrame.new(pos.X, top + 0.075, pos.Z)
			for _, other in workspace:GetPartsInPart(probe, overlap) do
				if other ~= self then
					-- a roof or fascia, a taller part, or a wall of the same height that meets this one at an angle: the corner
					-- column of two walls (the squared ends of both overlap there) is a joint
					local corner = other.Name:match("^Wall_") ~= nil
						and math.abs(topOf(other) - top) <= 0.06
						and math.abs(other.CFrame.LookVector:Dot(self.CFrame.LookVector)) < 0.9
					if isRoof(other) or corner or topOf(other) > top + 0.06 then
						return true
					end
				end
			end
			return false
		end
		local tested, samples, failed, exempted, parapets = 0, 0, 0, 0, 0
		local byWall, parapet = {}, {}
		-- the highest roof beside a point (layout ceilings; a wall taller than all of them is a parapet, nothing to join)
		local function highestBeside(pos, part)
			local lx, lz = pos.X - off, pos.Z
			local best = 0
			for _, d in { Vector3.new(1.6, 0, 0), Vector3.new(-1.6, 0, 0), Vector3.new(0, 0, 1.6), Vector3.new(0, 0, -1.6) } do
				local zone = zoneAt(lx + d.X, lz + d.Z)
				if zone then
					best = math.max(best, layout.ceilingY[zone] or 0)
				end
			end
			return best
		end
		local function testPart(part, long)
			-- the long axis of a wall piece is its local Z; a column is as wide as it is deep (its centre only)
			local top = topOf(part)
			local length = part.Size.Z
			local width = part.Size.X
			-- the wall proper: the squared ends (half a thickness past each vertex) only fill the corner
			local body = math.max(length - width, 0)
			local n = if long then math.max(2, math.ceil(body / 2) + 1) else 1
			for i = 1, n do
				local t = if n == 1 then 0 else -body / 2 + body * (i - 1) / (n - 1)
				local function at(side)
					local pos = part.CFrame:PointToWorldSpace(Vector3.new(side * math.max(width / 2 - 0.1, 0), 0, t))
					return Vector3.new(pos.X, top, pos.Z)
				end
				local centre = at(0)
				samples += 1
				-- joined: a roof part or taller part meets the centre line AND at least one face of the top
				local joined = supported(part, centre, top) and (not long or supported(part, at(-1), top) or supported(part, at(1), top))
				local name = part.Name:match("^Wall_(.-)_%d+$") or part.Name
				if not joined and top > highestBeside(centre, part) + 0.5 then
					parapets += 1
					parapet[name] = (parapet[name] or 0) + 1
				elseif not joined then
					failed += 1
					local rec = byWall[name]
					if not rec then
						rec = { n = 0, top = top, x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge, sample = {} }
						byWall[name] = rec
					end
					rec.n += 1
					if #rec.sample < 3 then
						table.insert(rec.sample, ("(%.1f, %.1f)"):format(centre.X - off, centre.Z))
					end
					rec.top = math.min(rec.top, top)
					rec.x0, rec.x1 = math.min(rec.x0, centre.X - off), math.max(rec.x1, centre.X - off)
					rec.z0, rec.z1 = math.min(rec.z0, centre.Z), math.max(rec.z1, centre.Z)
				end
			end
		end
		for _, part in wallParts do
			if exempt(part) then
				exempted += 1
			else
				tested += 1
				testPart(part, true)
			end
		end
		for _, part in columnParts do
			if part.Size.Y > 6 then
				tested += 1
				testPart(part, false)
			end
		end
		probe:Destroy()
		say("")
		local parapetList = {}
		for name, n in parapet do
			table.insert(parapetList, ("%s x%d"):format(name, n))
		end
		table.sort(parapetList)
		say(
			"WALL JOINTS: %d wall and column parts tested (%d low walls and rails named in the doc, not tested), %d samples along the top (centre line, plus one face), %d with no roof, fascia or taller part within 0.2 above; %d more are parapets (a wall taller than every roof beside it, nothing to join): %s",
			tested,
			exempted,
			samples,
			failed,
			parapets,
			table.concat(parapetList, ", ")
		)
		local names = {}
		for name in byWall do
			table.insert(names, name)
		end
		table.sort(names)
		local lines = {}
		for _, name in names do
			local r = byWall[name]
			table.insert(
				lines,
				("%-22s %3d open samples, top %.1f, x %.0f..%.0f z %.0f..%.0f, e.g. %s"):format(
					name,
					r.n,
					r.top,
					r.x0,
					r.x1,
					r.z0,
					r.z1,
					table.concat(r.sample, " ")
				)
			)
		end
		clip(lines, "walls")
	end

	-- steps ---------------------------------------------------------------------------------------------------------------
	if modes:find("steps") then
		local probe = Instance.new("Part")
		probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch, probe.Transparency = true, false, false, false, 1
		probe.Size = Vector3.new(0.6, 0.6, 0.6)
		probe.Parent = workspace
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		overlap.FilterDescendantsInstances = shellInclude
		local function roofAt(x, z, fy)
			local hit = workspace:Raycast(Vector3.new(x + off, fy + 1, z), Vector3.new(0, 300, 0), roofParams)
			return hit and hit.Position.Y or nil
		end
		local pairs_, checked, failedN = {}, 0, 0
		for _, zn in zoneList do
			local poly = zn.poly
			for i = 1, #poly do
				local p, q = poly[i], poly[i % #poly + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local len = math.sqrt(dx * dx + dz * dz)
				local ux, uz = dx / len, dz / len
				local nx, nz = uz, -ux
				-- the outward normal: the side where a point is outside this polygon
				if contains(poly, p[1] + dx / 2 + nx * 0.5, p[2] + dz / 2 + nz * 0.5) then
					nx, nz = -nx, -nz
				end
				local steps = math.max(1, math.floor(len / 3))
				for k = 0, steps do
					local t = (k + 0.5) / (steps + 1) * len
					local mx, mz = p[1] + ux * t, p[2] + uz * t
					local outer = zoneAt(mx + nx * 1.6, mz + nz * 1.6)
					local inner = zoneAt(mx - nx * 1.6, mz - nz * 1.6)
					if outer and inner == zn.name and zn.name < outer then
						local fyIn, fyOut = floorOf(inner), floorOf(outer)
						local hIn = roofAt(mx - nx * 1.6, mz - nz * 1.6, fyIn)
						local hOut = roofAt(mx + nx * 1.6, mz + nz * 1.6, fyOut)
						if hIn and hOut and math.abs(hIn - hOut) > 0.5 then
							checked += 1
							local low, high = math.min(hIn, hOut), math.max(hIn, hOut)
							local lowSide = if hIn < hOut then { -1.6 } else { 1.6 }
							local fyLow = if hIn < hOut then fyIn else fyOut
							local miss = nil
							local y = low + 0.8
							while y < high - 0.3 do
								probe.CFrame = CFrame.new(mx + off, y, mz)
								local closed = #workspace:GetPartsInPart(probe, overlap) > 0
								if not closed then
									-- an enclosed void: the lower side lies under a roof of its own at this height
									local o = Vector3.new(mx + nx * lowSide[1] + off, y, mz + nz * lowSide[1])
									local up = workspace:Raycast(o, Vector3.new(0, 300, 0), roofParams)
									closed = up ~= nil
								end
								if not closed then
									miss = y
									break
								end
								y += 1.5
							end
							if miss then
								failedN += 1
								local key = ("%s | %s (%.0f vs %.0f)"):format(inner, outer, hIn, hOut)
								local rec = pairs_[key]
								if not rec then
									rec = { n = 0, x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge, y = miss }
									pairs_[key] = rec
								end
								rec.n += 1
								rec.x0, rec.x1, rec.z0, rec.z1 = math.min(rec.x0, mx), math.max(rec.x1, mx), math.min(rec.z0, mz), math.max(rec.z1, mz)
							end
						end
					end
				end
			end
		end
		probe:Destroy()
		say("")
		say("ROOF STEPS: %d boundary samples between zones whose roofs differ by more than 0.5, %d with an open height between the two roofs", checked, failedN)
		local names = {}
		for key in pairs_ do
			table.insert(names, key)
		end
		table.sort(names)
		local lines = {}
		for _, key in names do
			local r = pairs_[key]
			table.insert(lines, ("%-44s %3d samples open, first open y %.1f, x %.0f..%.0f z %.0f..%.0f"):format(key, r.n, r.y, r.x0, r.x1, r.z0, r.z1))
		end
		clip(lines, "zone pairs")
	end

	-- sky -----------------------------------------------------------------------------------------------------------------
	if modes:find("sky") then
		local dirs = {}
		for _, elev in { 20, 40, 65 } do
			for a = 0, 7 do
				local az, el = math.rad(a * 45 + 11), math.rad(elev)
				table.insert(dirs, Vector3.new(math.cos(el) * math.cos(az), math.sin(el), math.cos(el) * math.sin(az)) * 500)
			end
		end
		local total, bad = 0, 0
		local perZone = {}
		local wallOverlap = OverlapParams.new()
		wallOverlap.FilterType = Enum.RaycastFilterType.Include
		wallOverlap.FilterDescendantsInstances = wallParts
		local x = bounds.x0 + SKY_CELL / 2 + 0.29
		while x < bounds.x1 do
			local z = bounds.z0 + SKY_CELL / 2 + 0.53
			while z < bounds.z1 do
				if contains(shellPoly, x, z) then
					local zone = zoneAt(x, z) or "(none)"
					local o = Vector3.new(x + off, floorOf(zone) + 5, z)
					local escapes = 0
					-- a grid point inside a wall is skipped: a ray from inside a part does not hit it
					if #workspace:GetPartBoundsInRadius(o, 0.2, wallOverlap) > 0 then
						z += SKY_CELL
						continue
					end
					for _, d in dirs do
						if not workspace:Raycast(o, d, shellParams) then
							escapes += 1
						end
					end
					total += 1
					local rec = perZone[zone]
					if not rec then
						rec = { cells = 0, bad = 0, worst = 0, sample = {} }
						perZone[zone] = rec
					end
					rec.cells += 1
					if escapes > 0 then
						bad += 1
						rec.bad += 1
						rec.worst = math.max(rec.worst, escapes)
						if #rec.sample < 4 then
							table.insert(rec.sample, ("(%.0f, %.0f)"):format(x, z))
						end
					end
				end
				z += SKY_CELL
			end
			x += SKY_CELL
		end
		say("")
		say(
			"SKY VIEW (head-height rays, 24 directions, %d-stud grid): %d points, %d see open sky (%.1f%%)",
			SKY_CELL,
			total,
			bad,
			bad / math.max(total, 1) * 100
		)
		local names = {}
		for name in perZone do
			table.insert(names, name)
		end
		table.sort(names)
		local lines = {}
		for _, name in names do
			local r = perZone[name]
			if r.bad > 0 then
				table.insert(
					lines,
					("%-14s %3d of %3d points see sky (worst: %d of 24 rays), e.g. %s"):format(name, r.bad, r.cells, r.worst, table.concat(r.sample, " "))
				)
			end
		end
		clip(lines, "zones")
	end
end

local ok, err = pcall(run)
for _, p in toggled do
	p.CanQuery = false
end
if not ok then
	table.insert(out, "ERROR: " .. tostring(err))
end
return table.concat(out, "\n")
