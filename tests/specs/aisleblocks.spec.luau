-- The aisle network as non-overlapping mitred pieces (VenueBlockout.aisleBlocks, the Arcade floor pass, 2026-11-03): the corners of the
-- ring path round the arena are clean (one surface, no square caps poking past a mitre), no two pieces share floor, every aisle is still
-- covered along its whole centre line, and nothing sticks out past its aisle's width.

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local B = t.load("src/shared/VenueBlockout.luau")
	local layout = VenueLayout.get("redesign")
	local blocks = B.aisleBlocks(layout)

	t.check("there are pieces", #blocks >= 22)
	local pairsOverlapping = 0
	for i = 1, #blocks do
		local poly = blocks[i].poly
		t.check(
			blocks[i].name .. " piece " .. i .. " is a real polygon of 3 to 8 corners and more than 0.02 square studs",
			#poly >= 3 and #poly <= 8 and math.abs(B.area(poly)) > 0.02
		)
		for j = i + 1, #blocks do
			if B.convexOverlap(poly, blocks[j].poly) then
				pairsOverlapping += 1
			end
		end
	end
	t.equal("no two pieces overlap", pairsOverlapping, 0)

	-- the ring: the eight Loop legs are one quad each (nothing else is cut from them), tiling the band exactly
	local ring = 0
	local ringArea = 0
	for _, b in blocks do
		if b.aisle == "Loop" then
			ring += 1
			ringArea += math.abs(B.area(b.poly))
		end
	end
	t.equal("the loop is eight mitred legs, none cut by anything", ring, 8)
	-- an octagon band 16 wide: compare with a direct ring: the outer octagon (apothem 84) minus the inner one (apothem 68).
	local function octagonArea(apothem: number): number
		return 8 * apothem * apothem * math.tan(math.rad(22.5))
	end
	local expected = octagonArea(84) - octagonArea(68)
	t.check(
		("the ring covers exactly the band between the octagons of apothem 84 and 68 (%.1f of %.1f)"):format(ringArea, expected),
		math.abs(ringArea - expected) < 30
	) -- the loop's flats and diagonals are 76 and 76.4 from the focus: regular-ish

	-- coverage and reach: every aisle's centre line is covered, no piece corner is farther from it than a mitre allows
	local function inAnyPiece(x: number, z: number): boolean
		for _, b in blocks do
			if B.contains(b.poly, x, z) then
				return true
			end
		end
		return false
	end
	local function distanceToAisle(aisle: any, x: number, z: number): number
		local pts = aisle.points
		local best = math.huge
		local count = if aisle.closed then #pts else #pts - 1
		for i = 1, count do
			local a, b = pts[i], pts[i % #pts + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local k = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - a[1] - dx * k) ^ 2 + (z - a[2] - dz * k) ^ 2))
		end
		return best
	end
	local byName = {}
	for _, a in layout.aisles do
		byName[a.name] = a
		local pts = a.points
		local count = if a.closed then #pts else #pts - 1
		local missed = 0
		for i = 1, count do
			local p, q = pts[i], pts[i % #pts + 1]
			for k = 1, 19 do -- the two ends can sit exactly on a door or the wall
				local f = k / 20
				if not inAnyPiece(p[1] + (q[1] - p[1]) * f + 0.001, p[2] + (q[2] - p[2]) * f + 0.001) then
					missed += 1
				end
			end
		end
		t.equal(a.name .. "'s centre line is covered all along", missed, 0)
	end
	for _, b in blocks do
		local aisle = byName[b.aisle]
		for _, v in b.poly do
			-- a mitre reaches half / cos(half the turn): 1.09 half at 45 degrees, 1.42 at 90; a square end 1.42 half; cut pieces stay inside
			t.check(b.name .. " has no corner farther than 1.5 half-widths from its aisle", distanceToAisle(aisle, v[1], v[2]) <= aisle.width / 2 * 1.5 + 0.01)
		end
	end

	-- the spokes that end on the loop stop at its centre line (no stub inside the ring's hole)
	local inner = { { 68, 18 - 8 }, { 132, 18 - 8 } } -- the S flat's inner edge is z 10
	local stub = 0
	for _, b in blocks do
		if b.aisle == "EntranceAxis" then
			for _, v in b.poly do
				if v[2] < 10 - 0.01 then
					stub += 1
				end
			end
		end
	end
	t.equal("the entrance axis does not poke into the ring's hole", stub, 0)
	t.check("and that note is about the S flat", inner[1][2] == 10)
end
