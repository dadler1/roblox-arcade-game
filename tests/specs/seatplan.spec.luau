-- SeatPlan (card show-lounge-couches): couches and poufs sized for the tallest avatar, seats on them, and every couch and pouf the west wing
-- stamps carries its seats.

return function(t)
	t.tag("venue", "seats")
	local SeatPlan = t.load("src/shared/SeatPlan.luau")
	local WestWingPlan = t.load("src/shared/WestWingPlan.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local T = SeatPlan.Tuning

	local want = T.TallestShin + T.Clearance
	t.equal("the cushion sits just above the tallest shin", SeatPlan.seatTop(), want)
	t.check("only couches and poufs seat people", SeatPlan.seats("LoungeCouch") and SeatPlan.seats("LoungePouf") and not SeatPlan.seats("Bench"))
	t.equal("a template that seats nobody has no size", SeatPlan.size("DJBooth"), nil)

	local couch = SeatPlan.size("LoungeCouch")
	t.check("the couch's cushion is the wanted height", math.abs(couch.seatTop - want) < 1e-9)
	t.check("a couch seats three", couch.people == 3)
	t.check(
		"each person has at least the cushion width of the widest avatar",
		(couch.w - 2 * T.Couch.arm * couch.height / T.Couch.at) / couch.people >= T.PerPerson - 1e-9
	)
	t.check("the couch is bigger than the old 3.0 stamp", couch.height > 3.0 and couch.w > 6.6)
	t.check("the back is higher than the cushion", couch.backTop > couch.seatTop + 1)
	local pouf = SeatPlan.size("LoungePouf")
	t.check("a pouf seats one at the same cushion height", pouf.people == 1 and math.abs(pouf.seatTop - want) < 1e-9)
	t.check("a pouf is wide enough to sit on", pouf.w >= 2.4)

	-- Seats of a couch at yaw 0 (front +z) and at yaw -90 (front -x): inside the footprint, in a row along the width, facing the front.
	local seats = SeatPlan.placeSeats("LoungeCouch", 10, 0, 20, 0)
	t.equal("three seats", #seats, 3)
	local spacing = seats[2].x - seats[1].x
	t.check(
		"seats run along x at yaw 0, one person apart",
		math.abs(spacing - (couch.w - 2 * T.Couch.arm * couch.height / T.Couch.at) / 3) < 1e-6 and seats[1].z == seats[2].z
	)
	t.check("the middle seat is in the middle", math.abs(seats[2].x - 10) < 1e-6)
	t.check("the cushion is toward the front (+z) of the couch's middle", seats[1].z > 20)
	t.check(
		"every seat is inside the footprint",
		seats[1].x - seats[1].width / 2 >= 10 - couch.w / 2
			and seats[3].x + seats[3].width / 2 <= 10 + couch.w / 2
			and seats[1].z + seats[1].depth / 2 <= 20 + couch.d / 2 + 1e-6
	)
	t.equal("the seat is at the cushion's top", seats[1].y, want)
	local east = SeatPlan.placeSeats("LoungeCouch", -44.2, 4, -30, -90)
	t.check(
		"at yaw -90 the seats run along z and the cushion is toward -x",
		math.abs(east[1].x - east[2].x) < 1e-6 and east[1].z ~= east[2].z and east[1].x < -44.2
	)
	t.equal("a raised floor lifts the seat", east[1].y, 4 + want)
	local one = SeatPlan.placeSeats("LoungePouf", 1, 0, 2, 33)
	t.check("a pouf has one seat on its centre", #one == 1 and one[1].x == 1 and one[1].z == 2)

	-- The west wing: every couch and pouf has the same height and carries its seats; no two seats overlap.
	local layout = VenueLayout.get("redesign")
	local plan = WestWingPlan.build(layout)
	local couches, poufs, seatCount, mismatched = 0, 0, 0, 0
	local all = {}
	for _, m in plan.meshes do
		if m.template == "LoungeCouch" then
			couches += 1
			if math.abs(m.height - couch.height) > 1e-6 then
				mismatched += 1
			end
		elseif m.template == "LoungePouf" then
			poufs += 1
			if math.abs(m.height - pouf.height) > 1e-6 then
				mismatched += 1
			end
		end
		if SeatPlan.seats(m.template) then
			t.check(m.id .. " carries its seats", m.seats ~= nil and #m.seats == (if m.template == "LoungeCouch" then couch.people else 1))
			for _, s in m.seats or {} do
				seatCount += 1
				table.insert(all, { id = m.id, s = s })
			end
		end
	end
	-- The Show Lounge and Jam Rooms were the only places that stamped couches and poufs; they went in R-0026, so any left would still need seats.
	t.equal("the west wing stamps no couches now", couches, 0)
	t.equal("and no poufs", poufs, 0)
	-- The annex's two benches are the west wing's seating now; this fails if the plan loses them (they seat through SeatDress, not SeatPlan).
	local AnnexPlan = t.load("src/shared/WestAnnexPlan.luau")
	local benches = 0
	for _, prop in AnnexPlan.Props do
		if prop.kind == "bench" then
			benches += 1
		end
	end
	t.equal("the annex plan keeps its two benches", benches, 2)
	t.equal("every couch and pouf has the tall-avatar height", mismatched, 0)
	local clash = nil
	for i = 1, #all do
		for j = i + 1, #all do
			local a, b = all[i].s, all[j].s
			if
				all[i].id ~= all[j].id
				and math.abs(a.x - b.x) < (a.width + b.width) / 2 - 0.1
				and math.abs(a.z - b.z) < (a.depth + b.depth) / 2 - 0.1
				and math.abs(a.y - b.y) < 1
			then
				clash = all[i].id .. " and " .. all[j].id
			end
		end
	end
	t.equal("no two seats of different pieces overlap", clash, nil)
	t.check("the seat count adds up", seatCount == couches * couch.people + poufs)
end
