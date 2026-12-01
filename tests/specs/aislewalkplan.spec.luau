-- AisleWalkPlan (card arcade-life-crowd): the keep-out shapes and the fixed places come out of the redesign layout, no place a walker
-- stops at is inside a keep-out shape, and every aisle corner a walker may stop at is known.

return function(t)
	t.tag("regulars", "venue")
	local AisleWalkPlan = t.load("src/shared/AisleWalkPlan.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local layout = VenueLayout.get("redesign")
	local T = AisleWalkPlan.Tuning

	local shapes = AisleWalkPlan.keepOut(layout)
	local names = {}
	for _, s in shapes do
		names[s.name] = true
	end
	t.check("the arena bowl is a keep-out", names.ArenaBowl)
	t.check("the arena mouth and the podium are keep-outs", names.ArenaMouth and names.Podium)
	t.check("the camera line and the spawn axis are keep-outs", names.CameraLine and names.EntranceAxis)
	t.check("the wheel's sight corridor is a keep-out", names.WheelCorridor and names.WheelPrompt)
	for gate in layout.gates do
		t.check("the gate " .. gate .. " is a keep-out", names["Gate_" .. gate])
	end
	t.equal("the middle of the arena is inside", AisleWalkPlan.inKeepOut(shapes, 100, -58), "ArenaBowl")
	t.equal("the podium's prompt anchor is inside", AisleWalkPlan.inKeepOut(shapes, 118, 6), "Podium")
	t.equal("the door of the Prize Hall is inside", AisleWalkPlan.inKeepOut(shapes, 12, 130) ~= nil, true)
	t.equal("open floor in the plaza is not", AisleWalkPlan.inKeepOut(shapes, 70, 60), nil)
	t.equal("a margin widens a shape", AisleWalkPlan.inKeepOut(shapes, 118, 13, 0), nil)
	t.check("...a margin of four catches it", AisleWalkPlan.inKeepOut(shapes, 118, 13, 4) ~= nil)

	local places = AisleWalkPlan.places(layout)
	local byKind, ids = { watch = 0, wheel = 0, hangout = 0 }, {}
	for _, p in places do
		byKind[p.kind] += 1
		t.check("place id " .. p.id .. " is unique", not ids[p.id])
		ids[p.id] = true
		t.equal(p.id .. " is not in a keep-out shape", AisleWalkPlan.inKeepOut(shapes, p.x, p.z), nil)
		t.check(p.id .. " has a zone and a focus point", type(p.zone) == "string" and type(p.face[1]) == "number")
		t.check(p.id .. " is inside the arcade's walls", VenueLayout.insideShape(layout.zones.Arcade, p.x, p.z) or p.zone ~= "Arcade")
	end
	t.equal("four watch spots", byKind.watch, 4)
	t.equal("two wheel spots", byKind.wheel, 2)
	t.check("benches give sit points, two each", byKind.hangout >= 20 and byKind.hangout % 2 == 0)

	local focus = layout.arena.focus
	for _, p in places do
		if p.kind == "watch" then
			t.check(p.id .. " faces the arena", p.face[1] == focus.x and p.face[2] == focus.z)
		end
	end
	local wheelAt = layout.landmarks.PrizeWheels
	for _, p in places do
		if p.kind == "wheel" then
			t.check(p.id .. " faces the wheel", p.face[1] == wheelAt.x and p.face[2] == wheelAt.z)
			t.equal(p.id .. " is in the Prize Hall", p.zone, "PrizeHall")
		end
	end

	-- C8 (R-0074, slice C): a regular at the claws looks at the dais and never stands in front of a claw cabinet (the cabinet and its 4 studs of front)
	local PrizeHallPlan = t.load("src/shared/PrizeHallPlan.luau")
	local hallPlan = PrizeHallPlan.build(layout)
	for _, p in places do
		if p.kind == "wheel" then
			for _, claw in hallPlan.claws do
				local s, c = math.sin(math.rad(claw.yaw)), math.cos(math.rad(claw.yaw))
				-- the rect's centre is 2 studs in front of the cabinet's middle (the cabinet plus its front clearance)
				local cx, cz = claw.x + s * 2, claw.z + c * 2
				local dx, dz = p.x - cx, p.z - cz
				local across, along = dx * c - dz * s, dx * s + dz * c
				t.check(p.id .. " is not in front of " .. claw.name, math.abs(across) > claw.w / 2 + 0.5 or math.abs(along) > (claw.d + 4) / 2 + 0.5)
			end
		end
	end

	t.equal("the zone of the plaza", AisleWalkPlan.zoneOf(layout, 70, 60), "EntrancePlaza")
	t.equal("the zone of the wheel", AisleWalkPlan.zoneOf(layout, 4, 74), "PrizeHall")
	t.equal("a zone with its own cap", AisleWalkPlan.capOf("PrizeHall"), 3)
	t.equal("the plaza is capped at three (its triangles are near the cap)", AisleWalkPlan.capOf("EntrancePlaza"), 3)
	t.equal("the default cap", AisleWalkPlan.capOf("cell_1_1"), T.ZoneCap.default)
	t.equal("elsewhere a square of the cell size", AisleWalkPlan.zoneOf(layout, 170, -60), "cell_4_-2")

	-- The numbers hold together.
	t.check(
		"trip weights add to one",
		math.abs(T.TripWeights.play + T.TripWeights.wander + T.TripWeights.watch + T.TripWeights.hangout + T.TripWeights.wheel - 1) < 1e-9
	)
	t.check("walking is a subset of animated", T.MaxWalking <= T.MaxAnimated)
	t.check("the crowd fits the part budget", (T.ExtraCount + 6) * 19 <= T.PartBudget + 30)
	t.check("the low quality loop is slow and bounded", T.CrowdLod.UpdateHz <= 10 and T.CrowdLod.MaxLowQuality == 3)

	-- Stops: a share of the aisle corners are fine to stop at (not a door, not in a keep-out).
	local nodes = VenueLayout.aisleNodes(layout, 52)
	local fine = 0
	for _, node in nodes do
		if not AisleWalkPlan.inKeepOut(shapes, node[1], node[2]) then
			fine += 1
		end
	end
	t.check("most corners are fine to stop at, so wandering has somewhere to go", fine >= 20)

	-- Low graphics: CrowdLod.
	local extras = {}
	for k = 1, 18 do
		table.insert(extras, { id = "e" .. k, distance = k * 4 })
	end
	t.equal("Automatic (0) changes nothing", AisleWalkPlan.lodVisible(extras, 0), nil)
	t.equal("quality 4 and up change nothing", AisleWalkPlan.lodVisible(extras, 4), nil)
	t.equal("quality 10 changes nothing", AisleWalkPlan.lodVisible(extras, 10), nil)
	for q = 1, 3 do
		local shown = AisleWalkPlan.lodVisible(extras, q)
		local n = 0
		for id in shown do
			n += 1
			t.check("quality " .. q .. ": " .. id .. " is within the radius", (tonumber(id:sub(2)) :: number) * 4 <= T.CrowdLod.Radius)
		end
		t.equal("quality " .. q .. " shows at most the cap", n, T.CrowdLod.MaxVisibleExtras)
		t.check("...the nearest ones", shown.e1 and shown.e6 and not shown.e7)
	end
	t.equal("nobody close, nobody shows", next(AisleWalkPlan.lodVisible({ { id = "far", distance = 300 } }, 2)), nil)

	-- The client loop: one Heartbeat, slow, quality gated, redesign only, no wait loops.
	local fs = require("@lune/fs")
	local source = fs.readFile("src/client/CrowdLod.luau")
	local _, loops = string.gsub(source, "Heartbeat:Connect", "")
	t.equal("CrowdLod has one update loop", loops, 1)
	t.check("...no while-true or task.wait", string.find(source, "while true", 1, true) == nil and string.find(source, "task.wait", 1, true) == nil)
	t.check("...it reads the graphics quality", string.find(source, "QualityLevel", 1, true) ~= nil)
	t.check("...it waits for the redesigned layout", string.find(source, 'Config.Venue.Layout ~= "redesign"', 1, true) ~= nil)
	t.check("...it runs at 10 Hz or less", T.CrowdLod.UpdateHz <= 10 and string.find(source, "lod.UpdateHz", 1, true) ~= nil)
	local main = fs.readFile("src/client/Main.client.luau")
	t.check("...Main.client starts it", string.find(main, "CrowdLod).start()", 1, true) ~= nil)
	t.check("...and only touches extras", string.find(source, 'GetAttribute("Extra")', 1, true) ~= nil)
end
