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

	-- The odds pie (card wheel-engaging, criteria A1, A3, A4, A5, A6).
	local Config = t.load("src/shared/Config.luau")
	local QUIET, EDGE, PEGS = Config.WheelSpin.QuietDegrees, Config.WheelSpin.EdgeDegrees, Config.WheelSpin.Pegs
	local ORDER = { "Common", "Rare", "Epic", "Legendary" }

	local function arcOfAngle(arcs, angle)
		angle = angle % 360
		for _, arc in arcs do
			if angle >= arc.from and angle < arc.to then
				return arc
			end
		end
		return arcs[#arcs]
	end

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
		-- Legendary first from the top, Common last: the pointer meets Common, Rare, Epic, Legendary.
		t.equal(wheel.id .. ": Legendary starts at the top", arcs[1].rarity, "Legendary")
		t.equal(wheel.id .. ": Common ends the circle", arcs[#arcs].rarity, "Common")

		-- Landing: 10,000 seeded stops per rarity.
		for _, rarity in ORDER do
			local rng = t.Random.new(1234)
			local arc = arcs[1]
			for _, a in arcs do
				if a.rarity == rarity then
					arc = a
				end
			end
			local bad = { inside = 0, edge = 0, quiet = 0, final = 0 }
			local lo, hi = math.huge, -math.huge
			for _ = 1, 10000 do
				local s = WheelArt.pickLanding(arcs, rarity, rng, QUIET, EDGE)
				lo, hi = math.min(lo, s), math.max(hi, s)
				if not (s > arc.from and s < arc.to) then
					bad.inside += 1
				end
				-- Not within EDGE of a higher arc (the neighbours' shared edges).
				for _, other in arcs do
					if other.rank > arc.rank then
						for _, e in { other.from, other.to } do
							local d = math.abs(s - e)
							d = math.min(d, 360 - d)
							if d < EDGE - 1e-9 and (e == arc.from or e == arc.to or e % 360 == arc.from % 360 or e % 360 == arc.to % 360) then
								bad.edge += 1
							end
						end
					end
				end
				-- The last QUIET degrees of travel (the wheel angles s to s + QUIET) cross only this rarity or lower.
				local crossesHigher = false
				for k = 0, 60 do
					local probe = arcOfAngle(arcs, s + QUIET * k / 60)
					if probe.rank > arc.rank then
						crossesHigher = true
					end
				end
				if crossesHigher and (arc.to - arc.from) > QUIET + 2 * EDGE then
					bad.quiet += 1
				end
				-- After the spin the pointer is on that wheel angle again.
				local r = WheelArt.finalRotation(0, s, Config.WheelArt.Turns)
				if math.abs(WheelArt.underPointer(r) - s) > 1e-6 and math.abs(WheelArt.underPointer(r) - s) < 360 - 1e-6 then
					bad.final += 1
				end
			end
			t.equal(("%s/%s: every landing is inside the rolled arc"):format(wheel.id, rarity), bad.inside, 0)
			t.equal(("%s/%s: never within %d degrees of a higher arc"):format(wheel.id, rarity, EDGE), bad.edge, 0)
			t.equal(("%s/%s: the last %d degrees never cross a higher rarity"):format(wheel.id, rarity, QUIET), bad.quiet, 0)
			t.equal(("%s/%s: the rotation puts that angle under the pointer"):format(wheel.id, rarity), bad.final, 0)
			t.check(
				("%s/%s: the stop moves around when the arc allows (%.1f..%.1f)"):format(wheel.id, rarity, lo, hi),
				(arc.to - arc.from) < QUIET + 2 * EDGE + 1 or hi - lo > 1
			)
		end
	end

	do
		-- Super Epic's Common arc is 36 degrees: with a 20 degree quiet margin the window is about 12 degrees wide.
		local arcs = WheelArt.arcs({ Common = 10, Rare = 40, Epic = 38, Legendary = 12 })
		local common = arcs[4]
		t.check("Super Epic Common is 36 degrees", math.abs(common.to - common.from - 36) < 1e-9)
		local rng = t.Random.new(7)
		local lo, hi = math.huge, -math.huge
		for _ = 1, 2000 do
			local s = WheelArt.pickLanding(arcs, "Common", rng, QUIET, EDGE)
			lo, hi = math.min(lo, s), math.max(hi, s)
		end
		t.check(
			("Super Epic Common has a landing window (%.1f to %.1f)"):format(lo, hi),
			hi - lo > 10 and lo > common.from + EDGE - 1e-9 and hi <= common.to - QUIET + 1e-9
		)
		-- An arc too thin for the rules falls back to its middle.
		local thin = WheelArt.arcs({ Common = 99, Rare = 0.5, Epic = 0.3, Legendary = 0.2 })
		local s = WheelArt.pickLanding(thin, "Legendary", t.Random.new(1), QUIET, EDGE)
		t.check("a thin arc lands in its own arc", s > thin[1].from and s < thin[1].to)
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
		-- The two-half painter agrees with the arcs at every rotation: paint by the layer rules, compare colours.
		local arcs = WheelArt.arcs(Config.Wheels[1].odds)
		local rng = t.Random.new(99)
		local wrong = 0
		for _ = 1, 200 do
			local rotation = rng:NextNumber() * 720
			local layers = WheelArt.halfLayers(arcs, rotation)
			for _ = 1, 40 do
				local screen = rng:NextNumber() * 360
				local half = if screen < 180 then layers.right else layers.left
				local color = nil
				for _, layer in half do
					if screen >= layer.edge then
						color = layer.rarity
					end
				end
				local want = arcOfAngle(arcs, screen - rotation).rarity
				-- Edge samples are ambiguous to float noise.
				local nearEdge = false
				for _, arc in arcs do
					local d = math.abs(((screen - rotation - arc.from) + 180) % 360 - 180)
					if d < 1e-6 then
						nearEdge = true
					end
				end
				if color ~= want and not nearEdge then
					wrong += 1
				end
			end
		end
		t.equal("halfLayers paints the arcs at any rotation", wrong, 0)
		local most = 0
		for r = 0, 359, 7 do
			local layers = WheelArt.halfLayers(arcs, r)
			most = math.max(most, #layers.right, #layers.left)
		end
		t.check("a half needs at most 5 layers (" .. most .. ")", most <= 5)
	end

	do
		-- The classic wheel: each arc is cut into wedges that tile it exactly.
		for _, wheel in Config.Wheels do
			local arcs = WheelArt.arcs(wheel.odds)
			local wedges = WheelArt.subWedges(arcs, Config.WheelSpin.WedgeDegrees)
			local total, touching, sizes = 0, true, true
			for i, w in wedges do
				total += w.to - w.from
				if i > 1 and math.abs(w.from - wedges[i - 1].to) > 1e-9 then
					touching = false
				end
				for _, arc in arcs do
					if arc.rarity == w.rarity and arc.to - arc.from >= Config.WheelSpin.WedgeDegrees then
						local size = w.to - w.from
						if size < Config.WheelSpin.WedgeDegrees * 0.66 or size > Config.WheelSpin.WedgeDegrees * 1.5 then
							sizes = false
						end
					end
				end
			end
			t.check(wheel.id .. ": the wedges cover the circle once (" .. #wedges .. " of them)", math.abs(total - 360) < 1e-6 and touching)
			t.check(wheel.id .. ": wedges are about " .. Config.WheelSpin.WedgeDegrees .. " degrees", sizes)
			-- Each rarity keeps exactly its arc, so the classic look is as honest as the pie.
			for _, arc in arcs do
				local sum = 0
				for _, w in wedges do
					if w.rarity == arc.rarity then
						sum += w.to - w.from
					end
				end
				t.check(wheel.id .. ": " .. arc.rarity .. " wedges add up to its arc", math.abs(sum - (arc.to - arc.from)) < 1e-6)
			end
		end
	end

	do
		local arcs = WheelArt.arcs(Config.Wheels[1].odds)
		local chips = WheelArt.chipArcs(arcs, 24)
		t.equal("Basic: only Common and Rare are wide enough for a chip on the face (Epic is 16 degrees, Legendary 1.8)", #chips, 2)
	end
end
