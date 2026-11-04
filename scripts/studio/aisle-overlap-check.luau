-- Aisle floor overlap check (execute_luau, datamodel_type "Edit"; read-only). Workspace.Venue.Aisles is built from convex pieces
-- (VenueBlockout.aisleBlocks): rectangles are Parts, anything else wedge pairs that carry a "Tri" attribute (the flat triangle they cover).
-- The aisle parts do not answer spatial queries (CanQuery is off), so this rebuilds each piece's footprint from its CFrame and size or its
-- Tri attribute and samples a grid round every corner of the ring path and every junction: no point may lie under two pieces.
-- Prints the points on aisle floor and the points under two or more pieces per spot (0 after the 2026-11-03 floor pass).
-- Usage: loadstring(source)().

local shapes, seen = {}, {}
for _, d in workspace.Venue.Aisles:GetChildren() do
	if d.Name:sub(1, 12) ~= "AisleRaised_" then
		if d:IsA("WedgePart") then
			local tri = d:GetAttribute("Tri")
			if tri then
				seen[tri] = (seen[tri] or 0) + 1
				if seen[tri] % 2 == 1 then -- the two wedges of a triangle share one string
					local v = {}
					for n in tri:gmatch("[-%d%.e]+") do
						table.insert(v, tonumber(n))
					end
					table.insert(shapes, { { v[1], v[2] }, { v[3], v[4] }, { v[5], v[6] } })
				end
			end
		else
			local cf, s = d.CFrame, d.Size
			local pts = {}
			for _, c in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
				local w = cf:PointToWorldSpace(Vector3.new(c[1] * s.X / 2, 0, c[2] * s.Z / 2))
				table.insert(pts, { w.X, w.Z })
			end
			table.insert(shapes, pts)
		end
	end
end
local function inside(poly, x, z)
	local ins = false
	local j = #poly
	for i = 1, #poly do
		local pi, pj = poly[i], poly[j]
		if (pi[2] > z) ~= (pj[2] > z) and x < (pj[1] - pi[1]) * (z - pi[2]) / (pj[2] - pi[2]) + pi[1] then
			ins = not ins
		end
		j = i
	end
	return ins
end
-- the loop's eight corners, then the junctions where an aisle meets the loop or another aisle (layout coordinates)
local spots = {
	{ 68, 18 },
	{ 132, 18 },
	{ 176, -26 },
	{ 176, -90 },
	{ 132, -134 },
	{ 68, -134 },
	{ 24, -90 },
	{ 24, -26 },
	{ 100, 18 },
	{ 24, -58 },
	{ 176, -58 },
	{ 46, -112 },
	{ 149, -117 },
	{ 100, 94 },
	{ 100, 40 },
	{ 146, 40 },
	{ 214, -58 },
}
local over, total, lines = 0, 0, {}
for _, c in spots do
	local o, n = 0, 0
	for dx = -12, 12, 0.75 do
		for dz = -12, 12, 0.75 do
			local x, z = c[1] + dx + 0.013, c[2] + dz + 0.007
			local count = 0
			for _, p in shapes do
				if inside(p, x, z) then
					count += 1
				end
			end
			if count >= 1 then
				n += 1
			end
			if count > 1 then
				o += 1
			end
		end
	end
	over += o
	total += n
	table.insert(lines, ("(%d,%d): %d floor points, %d under 2+ pieces"):format(c[1], c[2], n, o))
end
return ("pieces=%d; points under more than one piece: %d of %d\n%s"):format(#shapes, over, total, table.concat(lines, "\n"))
