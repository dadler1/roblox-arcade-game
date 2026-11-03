-- Wheel drawing geometry: wedges tile the circle with no overlap and no gap.

return function(t)
	local WheelArt = t.load("src/shared/WheelArt.luau")

	for _, n in { 4, 8, 12 } do
		local wedges = WheelArt.wedges(n)
		t.equal(("%d wedges"):format(n), #wedges, n)
		local total = 0
		local contiguous = true
		for i, w in wedges do
			total += w.to - w.from
			if i > 1 and math.abs(w.from - wedges[i - 1].to) > 1e-9 then
				contiguous = false
			end
		end
		t.check(("%d wedges sum to 360"):format(n), math.abs(total - 360) < 1e-9)
		t.check(("%d wedges touch edge to edge"):format(n), contiguous)
		t.check(("%d wedges are under 180 degrees"):format(n), wedges[1].to - wedges[1].from <= 180)
	end

	do
		local wedge = WheelArt.wedges(8)[2]
		local angles = WheelArt.slivers(wedge, 12)
		t.equal("12 slivers", #angles, 12)
		t.check("slivers stay inside the wedge", angles[1] > wedge.from and angles[12] < wedge.to)
		t.check("slivers are evenly spaced", math.abs((angles[2] - angles[1]) - (wedge.to - wedge.from) / 12) < 1e-9)
	end

	t.equal("wedge 1 is centred on the pointer", WheelArt.wedges(8)[1].center, 0)
	t.equal("landing on wedge 3 after 5 turns", WheelArt.landing(8, 3, 5), 1800 - 90)

	-- The odds pie and the spin wheel (card wheel-engaging, criteria A1, A3, A5, A6).
	local Config = t.load("src/shared/Config.luau")
	local EDGE, PEGS, TARGET = Config.WheelSpin.EdgeDegrees, Config.WheelSpin.Pegs, Config.WheelSpin.WedgeDegrees
	local ORDER = { "Common", "Rare", "Epic", "Legendary" }

	local function wedgeAt(wedges, angle)
		angle = angle % 360
		for _, w in wedges do
			if angle >= w.from and angle < w.to then
				return w
			end
		end
		return wedges[#wedges]
	end

	-- The list's odds pies: one arc per rarity, sized by its odds, Legendary first from the top.
	for _, wheel in Config.Wheels do
		local arcs = WheelArt.arcs(wheel.odds)
		t.equal(wheel.id .. ": one arc per rarity", #arcs, 4)
		local total, touching = 0, true
		for i, arc in arcs do
			total += arc.to - arc.from
			t.check(
				("%s: %s arc is its odds within 1 degree (%.2f)"):format(wheel.id, arc.rarity, arc.to - arc.from),
				math.abs((arc.to - arc.from) - 3.6 * wheel.odds[arc.rarity]) <= 1
			)
			if i > 1 and math.abs(arc.from - arcs[i - 1].to) > 1e-9 then
				touching = false
			end
		end
		t.check(wheel.id .. ": arcs sum to 360", math.abs(total - 360) < 1e-9)
		t.check(wheel.id .. ": arcs touch edge to edge", touching)
		t.equal(wheel.id .. ": Legendary starts at the top", arcs[1].rarity, "Legendary")
		t.equal(wheel.id .. ": Common ends the circle", arcs[#arcs].rarity, "Common")
	end

	-- The spin wheel: the wedges of every rarity are spread round the circle and mixed with the others (Daniel, 2026-11-02),
	-- and each rarity still covers exactly its share.
	for _, wheel in Config.Wheels do
		local wedges = WheelArt.layout(wheel.odds, TARGET)
		local total, touching = 0, true
		local share = {}
		for i, w in wedges do
			total += w.to - w.from
			share[w.rarity] = (share[w.rarity] or 0) + (w.to - w.from)
			if i > 1 and math.abs(w.from - wedges[i - 1].to) > 1e-9 then
				touching = false
			end
		end
		t.check(wheel.id .. ": the wedges cover the circle once (" .. #wedges .. " of them)", math.abs(total - 360) < 1e-6 and touching)
		for _, rarity in ORDER do
			t.check(
				("%s: %s covers its true share (%.2f of %.2f degrees)"):format(wheel.id, rarity, share[rarity] or 0, 3.6 * wheel.odds[rarity]),
				math.abs((share[rarity] or 0) - 3.6 * wheel.odds[rarity]) < 1e-6
			)
		end
		-- Mixed: no rarity sits in one block. No more than three wedges of one rarity in a row (Basic is 11 Common wedges of 17), and the
		-- many Common wedges have at least two different neighbours, so the pointer can come to rest beside different results.
		local run, longest = 1, 1
		local neighbours = {}
		for i, w in wedges do
			local nextW = wedges[i % #wedges + 1]
			if nextW.rarity == w.rarity then
				run += 1
				longest = math.max(longest, run)
			else
				run = 1
				neighbours[w.rarity] = neighbours[w.rarity] or {}
				neighbours[w.rarity][nextW.rarity] = true
				neighbours[nextW.rarity] = neighbours[nextW.rarity] or {}
				neighbours[nextW.rarity][w.rarity] = true
			end
		end
		t.check(wheel.id .. ": no more than three wedges of one rarity in a row (" .. longest .. ")", longest <= 3)
		local counts = {}
		for _, w in wedges do
			counts[w.rarity] = (counts[w.rarity] or 0) + 1
		end
		for _, rarity in ORDER do
			if rarity == "Common" and (counts[rarity] or 0) >= 2 then
				local kinds = 0
				for _ in neighbours[rarity] or {} do
					kinds += 1
				end
				t.check(wheel.id .. ": " .. rarity .. " wedges have at least two different neighbours (" .. kinds .. ")", kinds >= 2)
			end
		end
		-- Landing: 10,000 seeded stops per rarity fall inside a wedge of that rarity, clear of its edges, and spread over the
		-- rarity's whole share of the wheel in proportion to the wedges' sizes.
		for _, rarity in ORDER do
			local rng = t.Random.new(1234)
			local bad = { inside = 0, edge = 0, final = 0 }
			local hits = {}
			for _ = 1, 10000 do
				local s = WheelArt.pickWedgeLanding(wedges, rarity, rng, EDGE)
				local w = wedgeAt(wedges, s)
				if w.rarity ~= rarity then
					bad.inside += 1
				else
					hits[w] = (hits[w] or 0) + 1
					local margin = math.min(EDGE, (w.to - w.from) / 4)
					if s < w.from + margin - 1e-9 or s > w.to - margin + 1e-9 then
						bad.edge += 1
					end
				end
				local r = WheelArt.finalRotation(0, s, Config.WheelArt.Turns)
				local seen = WheelArt.underPointer(r)
				if math.abs(seen - s) > 1e-6 and math.abs(seen - s) < 360 - 1e-6 then
					bad.final += 1
				end
			end
			t.equal(("%s/%s: every stop is inside a wedge of the rolled rarity"):format(wheel.id, rarity), bad.inside, 0)
			t.equal(("%s/%s: never on a wedge edge"):format(wheel.id, rarity), bad.edge, 0)
			t.equal(("%s/%s: the rotation puts that angle under the pointer"):format(wheel.id, rarity), bad.final, 0)
			-- each wedge of the rarity gets its share of the stops (within a quarter of its expected count)
			local want = 3.6 * wheel.odds[rarity]
			local worst = 0
			for _, w in wedges do
				if w.rarity == rarity then
					local expected = 10000 * (w.to - w.from) / want
					worst = math.max(worst, math.abs((hits[w] or 0) - expected) / math.max(expected, 160))
				end
			end
			t.check(("%s/%s: the stops are spread over the rarity's wedges by size (worst %.2f)"):format(wheel.id, rarity, worst), worst < 0.25)
		end
	end

	do
		-- The spin only slows after the wind-up: the angle rises and the step per frame never grows.
		local start, final = 0, WheelArt.finalRotation(0, 100, 5)
		t.check("the final rotation is five turns and more", final >= 360 * 5 and final < 360 * 6)
		local lastAngle, lastStep, ok = start, math.huge, true
		for i = 1, 240 do
			local a = WheelArt.spinAngle(start, final, i / 240)
			local step = a - lastAngle
			if step < -1e-9 or step > lastStep + 1e-9 then
				ok = false
			end
			lastAngle, lastStep = a, step
		end
		t.check("the wheel only turns forward and only slows", ok)
		-- No pause: in any 0.1 s window of the 3.2 s spin the wheel still turns at least half a degree.
		local window = 0.1 / Config.WheelSpin.SpinSeconds
		local still = 0
		for i = 0, 1000 do
			local at = i / 1000 * (1 - window)
			local moved = WheelArt.spinAngle(start, final, at + window) - WheelArt.spinAngle(start, final, at)
			if moved < 0.5 then
				still += 1
			end
		end
		t.equal("no pause of 0.1 s before the stop", still, 0)
		t.equal("the spin ends on the final rotation", WheelArt.spinAngle(start, final, 1), final)
		t.equal("the spin starts at the start rotation", WheelArt.spinAngle(start, final, 0), start)
	end

	do
		-- One tick per peg crossed, none when the wheel is still.
		t.equal("no ticks when still", WheelArt.ticksBetween(100, 100, PEGS), 0)
		t.equal("a full turn crosses every peg once", WheelArt.ticksBetween(0, 360, PEGS), PEGS)
		t.equal("a step of one peg is one tick", WheelArt.ticksBetween(0, 360 / PEGS, PEGS), 1)
		t.check("a rest rotation sits between pegs", WheelArt.ticksBetween(0, 360 / PEGS / 2 - 0.01, PEGS) == 0)
	end

	do
		-- The two-half painter agrees with the wedges at every rotation: paint by the layer rules, compare colours.
		local wedges = WheelArt.layout(Config.Wheels[1].odds, TARGET)
		local rng = t.Random.new(99)
		local wrong = 0
		local most = 0
		for _ = 1, 200 do
			local rotation = rng:NextNumber() * 720
			local layers = WheelArt.halfLayers(wedges, rotation)
			most = math.max(most, #layers.right, #layers.left)
			for _ = 1, 40 do
				local screen = rng:NextNumber() * 360
				local half = if screen < 180 then layers.right else layers.left
				local color = nil
				for _, layer in half do
					if screen >= layer.edge then
						color = layer.rarity
					end
				end
				local want = wedgeAt(wedges, screen - rotation).rarity
				local nearEdge = false
				for _, w in wedges do
					local d = math.abs(((screen - rotation - w.from) + 180) % 360 - 180)
					if d < 1e-6 then
						nearEdge = true
					end
				end
				if color ~= want and not nearEdge then
					wrong += 1
				end
			end
		end
		t.equal("halfLayers paints the wedges at any rotation", wrong, 0)
		t.check("a half needs no more layers than there are wedges (" .. most .. ")", most <= #wedges + 1)
	end
end
