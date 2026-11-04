--!nonstrict
-- WalkClock (card walker-clock): a walker's place is a pure function of its plan and the shared clock. Same inputs, same place;
-- continuous in time; never off its line; a plan started long ago is already mid-walk; a trip from a place goes through the
-- place's own corner (the leg nobody checked used to run into walls); the plan round-trips as text.

return function(t)
	local WalkClock = t.load("src/shared/WalkClock.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Config = t.load("src/shared/Config.luau")

	local function pt(x, z)
		return { x = x, y = 3.1, z = z }
	end

	-- An L-shaped line: 30 studs east, then 40 south. Speed 10: 3 s, then 4 s.
	local plan = WalkClock.new({ pt(0, 0), pt(30, 0), pt(30, 40) }, 10, 100)
	t.equal("length is the sum of the legs", plan.length, 70)
	t.equal("it ends 7 s after it starts", WalkClock.endTime(plan), 107)

	-- Before, during and after.
	local x, y, z = WalkClock.at(plan, 50)
	t.check("before t0 it stands at the start", x == 0 and z == 0 and y == 3.1)
	x, y, z = WalkClock.at(plan, 101.5)
	t.check("1.5 s in it is 15 studs along the first leg", math.abs(x - 15) < 1e-9 and math.abs(z) < 1e-9)
	x, y, z = WalkClock.at(plan, 105)
	t.check("5 s in it is 20 studs down the second leg", math.abs(x - 30) < 1e-9 and math.abs(z - 20) < 1e-9)
	x, y, z = WalkClock.at(plan, 500)
	t.check("long after the end it stands at the end", x == 30 and z == 40)
	local _, _, _, hx, hz = WalkClock.at(plan, 101)
	t.check("heading on the first leg is east", hx == 1 and hz == 0)
	_, _, _, hx, hz = WalkClock.at(plan, 105)
	t.check("...and on the second south", hx == 0 and hz == 1)
	t.equal("a corner is reached at its own time", WalkClock.arrivalTime(plan, 2), 103)
	t.check("done only from the end time", not WalkClock.done(plan, 106.9) and WalkClock.done(plan, 107))

	-- Same inputs, same place; continuous: a step of dt moves at most speed * dt.
	local worst, off = 0, 0
	local px, pz
	for step = 0, 1400 do
		local now = 98 + step * 0.01
		local ax, _, az = WalkClock.at(plan, now)
		local bx, _, bz = WalkClock.at(plan, now)
		t.check("the same time gives the same place", ax == bx and az == bz)
		if px then
			worst = math.max(worst, math.sqrt((ax - px) ^ 2 + (az - pz) ^ 2))
		end
		px, pz = ax, az
		-- On the line: either z = 0 with x in 0..30, or x = 30 with z in 0..40.
		local onFirst = math.abs(az) < 1e-9 and ax >= -1e-9 and ax <= 30 + 1e-9
		local onSecond = math.abs(ax - 30) < 1e-9 and az >= -1e-9 and az <= 40 + 1e-9
		if not (onFirst or onSecond) then
			off += 1
		end
	end
	t.check("a 0.01 s step never moves more than speed * dt", worst <= 10 * 0.01 + 1e-9)
	t.equal("no sample is off the line", off, 0)

	-- A plan that started 20 s ago is mid-walk when first looked at.
	local old = WalkClock.new({ pt(0, 0), pt(300, 0) }, 8, 0)
	local ox = WalkClock.at(old, 20)
	t.check("20 s on at speed 8 it is 160 studs along", math.abs(ox - 160) < 1e-9)

	-- Rebasing: a walker held up is put back on the line at the place it reached.
	local held = WalkClock.new({ pt(0, 0), pt(100, 0) }, 10, 0)
	WalkClock.rebase(held, 5, 20) -- 5 s in it should be 50 along; the body is only 20 along
	t.check("after a rebase the clock agrees with the body", math.abs(WalkClock.at(held, 5) - 20) < 1e-9)
	t.check("...and carries on from there", math.abs(WalkClock.at(held, 6) - 30) < 1e-9)

	-- Projection finds the place on the line and how far off it is, also where the line doubles back.
	local s, lateral = WalkClock.project(plan, 30, 12.5)
	t.check("a point beside the second leg projects onto it", math.abs(s - 42.5) < 1e-9 and lateral < 1e-9)
	s, lateral = WalkClock.project(plan, 27, 10)
	t.check("a point 3 studs off the line is 3 off", math.abs(lateral - 3) < 1e-9 and math.abs(s - 40) < 1e-9)
	local back = WalkClock.new({ pt(0, 0), pt(40, 0), pt(40, 4), pt(0, 4) }, 10, 0)
	s = WalkClock.project(back, 20, 2, 70, 15)
	t.check("a window keeps a walker on its own stretch of a doubled-back line", s >= 55 and s <= 85)

	-- The steering point stops at a corner.
	local c = WalkClock.carrot(plan, 20, 4, 0.8)
	t.equal("far from a corner it is lookahead studs on", c, 24)
	c = WalkClock.carrot(plan, 28, 4, 0.8)
	t.equal("near a corner it is the corner, not past it", c, 30)
	c = WalkClock.carrot(plan, 29.5, 4, 0.8)
	t.equal("within the slack of the corner it aims at the next", c, 33.5)
	t.equal("at the end it is the end", WalkClock.carrot(plan, 68, 4, 0.8), 70)

	-- Text round trip.
	local text = WalkClock.encode(plan)
	local back2 = WalkClock.decode(text)
	t.check("a plan decodes from its text", back2 ~= nil and #back2.points == 3 and back2.speed == 10 and back2.t0 == 100)
	local dx, _, dz = WalkClock.at(back2, 105)
	t.check("...to the same place", math.abs(dx - 30) < 0.01 and math.abs(dz - 20) < 0.01)
	t.check("a text of about a hundred characters is enough for a trip", #text < 120)
	t.equal("rubbish decodes to nothing", WalkClock.decode("nonsense"), nil)

	-- Points that repeat are dropped.
	local dup = WalkClock.new({ pt(0, 0), pt(0, 0), pt(10, 0) }, 5, 0)
	t.equal("a repeated point is dropped", #dup.points, 2)

	-- Seeds -------------------------------------------------------------------------------------------------
	t.equal("the same seed and key give the same stream seed", WalkClock.seedFor("a", "PixelPete"), WalkClock.seedFor("a", "PixelPete"))
	t.check("a different walker gets a different one", WalkClock.seedFor("a", "PixelPete") ~= WalkClock.seedFor("a", "BonusBenny"))

	-- Building a trip -----------------------------------------------------------------------------------------
	local nodes = { { 0, 0 }, { 40, 0 }, { 40, 40 } }
	local standing = pt(0.5, 0)
	local p1, m1 = WalkClock.build(standing, { 1, 2, 3 }, nodes, nil, 8, 0)
	t.equal("a walker on its corner starts there: route[1] is the start", m1[1], 1)
	t.equal("...then the corners", #p1.points, 3)
	local atSpot = pt(20, -3) -- standing at a cabinet 3 studs off the corner line, not on corner 1
	local p2, m2 = WalkClock.build(atSpot, { 1, 2, 3 }, nodes, nil, 8, 0)
	t.equal("a walker at a place goes to its own corner first", #p2.points, 4)
	t.check("...which is point 2, then corner 2", m2[1] == 2 and m2[2] == 3 and m2[3] == 4)
	t.check("...so its first leg is place to corner 1", p2.points[2].x == 0 and p2.points[2].z == 0)
	local p3, m3 = WalkClock.build(atSpot, { 2 }, nodes, pt(41, 5), 8, 0)
	t.check("a trip to a spot ends at the spot", m3.spot == #p3.points and p3.points[#p3.points].x == 41)
	local p4, m4 = WalkClock.build(pt(40, 0), { 2 }, nodes, pt(41, 5), 8, 0)
	t.check("a walker already on the corner of a one corner route has no repeated point", #p4.points == 2 and m4[1] == 1 and m4.spot == 2)

	local p5, m5 = WalkClock.build(pt(40, 0), { 2 }, nodes, pt(41, 5), 8, 0, nil, pt(44, 7))
	t.check("a bench's seat is one more point past the place", m5.spot == 2 and m5.extra == 3 and #p5.points == 3 and p5.points[3].x == 44)

	-- On the real graph: every leg of a plan is a leg the graph approved (corner to corner, or a place to its own corner).
	local layout = VenueLayout.get("redesign")
	local aisle = VenueLayout.aisleNodes(layout, Config.Regulars.LinkDistance)
	local graph = RegularRules.buildGraph(aisle, Config.Regulars.LinkDistance, function()
		return true
	end)
	local rng = t.Random.new(21)
	local badLegs, plans, maxJump = 0, 0, 0
	for _ = 1, 300 do
		local from = rng:NextInteger(1, #aisle)
		local to = rng:NextInteger(1, #aisle)
		local route = RegularRules.path(graph, from, to)
		if route then
			-- It stands at a place 3 studs off its corner (or on it).
			local off = if rng:NextNumber() < 0.5 then 0 else 3
			local start = pt(aisle[from][1] + off, aisle[from][2])
			local plan2, marks = WalkClock.build(start, route, aisle, nil, 9, 0)
			plans += 1
			for k = 1, #plan2.points - 1 do
				local a, b = plan2.points[k], plan2.points[k + 1]
				local ai, bi
				for i, n in aisle do
					if math.abs(n[1] - a.x) < 0.02 and math.abs(n[2] - a.z) < 0.02 then
						ai = i
					end
					if math.abs(n[1] - b.x) < 0.02 and math.abs(n[2] - b.z) < 0.02 then
						bi = i
					end
				end
				local linked = false
				if ai and bi then
					for _, j in graph.links[ai] do
						if j == bi then
							linked = true
						end
					end
				end
				-- The first leg is allowed to start at the place, but then it must end at the walker's own corner.
				local fromPlace = k == 1 and ai == nil
				if not (linked or (fromPlace and bi == from)) then
					badLegs += 1
				end
			end
			-- Walk it in 0.25 s ticks: no step is larger than speed * dt.
			local last
			for step = 0, math.ceil(WalkClock.endTime(plan2) / 0.25) do
				local ax, _, az = WalkClock.at(plan2, step * 0.25)
				if last then
					maxJump = math.max(maxJump, math.sqrt((ax - last[1]) ^ 2 + (az - last[2]) ^ 2))
				end
				last = { ax, az }
			end
		end
	end
	t.check("300 trips were planned on the real aisles", plans >= 250)
	t.equal("every leg of every plan is a graph leg, or a place to its own corner", badLegs, 0)
	t.check("walked in quarter second ticks no step exceeds speed * dt", maxJump <= 9 * 0.25 + 1e-6)
end
