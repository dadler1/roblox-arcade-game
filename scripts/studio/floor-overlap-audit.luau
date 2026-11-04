-- Floor overlap audit of the whole venue (execute_luau, datamodel_type "Edit"; read-only).
-- Takes every flat, visible, box-shaped part lying on a floor (thickness 0.7 or less, top between -0.1 and 1.6 above the floor of its
-- room, not a floor, ceiling, shell, glass or station part) and clips each pair's footprints against each other:
--   COPLANAR  the two tops are within 0.03 studs, the footprints overlap by more than 0.1 square studs and the two parts differ in
--             colour or material: they z-fight (visibly)
--   STACKED   the tops are within 0.35 studs (one slab sits on or inside another), they overlap by more than 1 square stud, both are
--             at least 1.5 studs wide and 6 square studs, and they differ in colour or material: two plates that look like two
--             rectangles. A thin neon line or a small decal on a plate is not a plate.
--   SEAMLESS  an overlap of two parts of the same colour and material (the aisle strips meeting at a junction): invisible, listed only
--   DELIBERATE a pair named in DELIBERATE below (the Show Lounge's dance-floor tiles on their slab)
-- Prints both counts, the pairs grouped by name pattern, and the stray flat parts that are bigger than STRAY_AREA studs and
-- have no other flat part within 1 stud (orphan rectangles; floor art that is deliberate is named below in ALLOW).
-- Usage: loadstring(source)(rootName?) -> a report string. Run 2026-11-03 before and after the arcade-floor pass.

local STRAY_AREA = 40
local ALLOW = { "^Floor", "^Ground", "^Ceiling", "^Wall", "^Aisle", "^TrenchRoof" } -- name patterns that are not floor art (aisles are audited apart; the trench roof IS the floor over the tunnel)
local DELIBERATE = { -- pairs (names with digits as #, in sorted order) that are layered on purpose
	["DancePad_#_#  x  DanceSlab"] = true, -- 16 lit tiles on one slab: a dance floor, read as a grid
	["Aisle_EntranceAxis_#  x  Lip_StripInside"] = true, -- a doorway threshold strip laid just above the aisle mark (docs/venue-aesthetic-map.md section 5, rule 2)
	["Aisle_VideoSpine_#  x  Photo_StripInside"] = true,
}

local rootName = (...) or "Venue" -- "VenueRestored" audits a backup restored beside the live venue (scripts/studio/README.md)
local venue = workspace:FindFirstChild(rootName)
if not venue then
	return "no Workspace." .. rootName
end

local function skip(p: BasePart): boolean
	if p.ClassName ~= "Part" or p.Shape ~= Enum.PartType.Block then
		return true
	end
	if p.Transparency >= 0.95 then
		return true
	end
	for _, pat in ALLOW do
		if p.Name:match(pat) and pat ~= "^Aisle" then
			return true
		end
	end
	local root = p
	while root.Parent ~= venue do
		root = root.Parent
	end
	if root.Name == "Shell" or root.Name == "Zones" or root.Name == "Columns" then
		return true
	end
	return false
end

local items = {}
for _, d in venue:GetDescendants() do
	if d:IsA("BasePart") and not skip(d) then
		local top = d.Position.Y + d.Size.Y / 2
		-- the part's own height is its Y extent only when it is not tilted
		local upright = math.abs(d.CFrame.UpVector.Y) > 0.999
		if upright and d.Size.Y <= 0.7 and top > -0.1 and top < 4.0 then
			local cf, s = d.CFrame, d.Size
			local corners = {}
			for _, sx in { -1, 1 } do
				for _, sz in { 1, -1 } do -- counter-clockwise on the XZ plane
					local w = cf:PointToWorldSpace(Vector3.new(sx * s.X / 2, 0, sz * s.Z / 2))
					table.insert(corners, Vector2.new(w.X, w.Z))
				end
			end
			-- the order above is (-x,+z) (-x,-z) (+x,+z) (+x,-z): re-order to a ring
			corners = { corners[1], corners[2], corners[4], corners[3] }
			items[#items + 1] = {
				part = d,
				top = top,
				poly = corners,
				r = math.sqrt(s.X ^ 2 + s.Z ^ 2) / 2,
				c = Vector2.new(d.Position.X, d.Position.Z),
				area = s.X * s.Z,
				thin = math.min(s.X, s.Z) < 1.5 or s.X * s.Z < 6,
			}
		end
	end
end

local function area(poly)
	local a = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		a += p.X * q.Y - q.X * p.Y
	end
	return a / 2
end

-- Sutherland-Hodgman: poly clipped by the convex clip polygon (both the same orientation, any sign)
local function clip(poly, clipPoly)
	local sign = if area(clipPoly) >= 0 then 1 else -1
	local out = poly
	for i = 1, #clipPoly do
		local a, b = clipPoly[i], clipPoly[i % #clipPoly + 1]
		local input = out
		out = {}
		local function inside(p)
			return sign * ((b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X)) >= -1e-9
		end
		local function cut(p, q)
			local d1 = (b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X)
			local d2 = (b.X - a.X) * (q.Y - a.Y) - (b.Y - a.Y) * (q.X - a.X)
			local t = d1 / (d1 - d2)
			return Vector2.new(p.X + (q.X - p.X) * t, p.Y + (q.Y - p.Y) * t)
		end
		for j = 1, #input do
			local p, q = input[j], input[j % #input + 1]
			if inside(q) then
				if not inside(p) then
					table.insert(out, cut(p, q))
				end
				table.insert(out, q)
			elseif inside(p) then
				table.insert(out, cut(p, q))
			end
		end
		if #out == 0 then
			return out
		end
	end
	return out
end

local function pattern(name: string): string
	return (name:gsub("%d+", "#"))
end

local coplanar, stacked, seamless, deliberate = 0, 0, 0, 0
local groups = { coplanar = {}, stacked = {}, seamless = {} }
for i = 1, #items do
	for j = i + 1, #items do
		local a, b = items[i], items[j]
		if (a.c - b.c).Magnitude < a.r + b.r and math.abs(a.top - b.top) < 0.35 then
			local dy = math.abs(a.top - b.top)
			local overlap = 0
			local same = a.part.Color == b.part.Color and a.part.Material == b.part.Material
			local kind
			if dy < 0.03 or not (a.thin or b.thin) then
				overlap = math.abs(area(clip(a.poly, b.poly)))
			end
			if dy < 0.03 and overlap > 0.1 then
				kind = if same then "seamless" else "coplanar"
			elseif overlap > 1 and not a.thin and not b.thin then
				kind = if same then "seamless" else "stacked"
			end
			if kind then
				local pa, pb = pattern(a.part.Name), pattern(b.part.Name)
				if pa > pb then
					pa, pb = pb, pa
				end
				local key = pa .. "  x  " .. pb
				if kind == "stacked" and DELIBERATE[key] then
					deliberate += 1
				else
					local g = groups[kind][key] or { n = 0, area = 0, ex = a.part:GetFullName():gsub("^Workspace%.Venue%.", "") }
					groups[kind][key] = g
					g.n += 1
					g.area += overlap
					if kind == "coplanar" then
						coplanar += 1
					elseif kind == "stacked" then
						stacked += 1
					else
						seamless += 1
					end
				end
			end
		end
	end
end

-- Orphans: big flat parts with no flat neighbour within 1 stud and not part of a group.
local orphans = {}
for _, a in items do
	if a.area >= STRAY_AREA and not a.part.Name:match("^Aisle") then
		local near = false
		for _, b in items do
			if b ~= a and (a.c - b.c).Magnitude < a.r + b.r + 1 then
				near = true
				break
			end
		end
		if not near then
			table.insert(
				orphans,
				("%s %.0fx%.0f at (%.0f,%.0f)"):format(
					a.part:GetFullName():gsub("^Workspace%.Venue%.", ""),
					a.part.Size.X,
					a.part.Size.Z,
					a.part.Position.X,
					a.part.Position.Z
				)
			)
		end
	end
end

local out = {
	("flat floor parts audited: %d"):format(#items),
	("COPLANAR pairs (z-fight): %d"):format(coplanar),
	("STACKED plate pairs (two rectangles): %d"):format(stacked),
	("seamless same-colour overlaps (not counted): %d; deliberate tile grids (not counted): %d"):format(seamless, deliberate),
}
for _, kind in { "coplanar", "stacked", "seamless" } do
	local keys = {}
	for k in groups[kind] do
		table.insert(keys, k)
	end
	table.sort(keys, function(x, y)
		return groups[kind][x].n > groups[kind][y].n
	end)
	for i = 1, math.min(#keys, 25) do
		local g = groups[kind][keys[i]]
		table.insert(out, ("  %s %3d  %s  (%.0f sq studs; e.g. %s)"):format(kind, g.n, keys[i], g.area, g.ex))
	end
end
table.insert(out, ("ORPHAN flat parts (>= %d sq studs, no flat neighbour): %d"):format(STRAY_AREA, #orphans))
for i = 1, math.min(#orphans, 20) do
	table.insert(out, "  " .. orphans[i])
end
return table.concat(out, "\n")
