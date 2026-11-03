-- VR7, the Sky Climb still climbs: the spiral round the new tower (Shared/SkyClimbPlan) is reachable with the player's real jump. Every link of
-- the climb (the floor, the start pad, 24 steps, the perch) is checked against the jump's reach at that rise with a safety factor of two, no step
-- hangs over another (head room), every step is inside the atrium clear of the shaft, and the perch is where the old climb's was in spirit: a deck on top
-- of the tower with the beacon above it and the 72-high ceiling over that. The engine numbers (JumpHeight 7.2, gravity 196.2) are read back from
-- Studio by scripts/studio/westwing-check.luau, and the climb is walked by a scripted character in a playtest.

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Sky = t.load("src/shared/SkyClimbPlan.luau")
	local Plan = t.load("src/shared/WestWingPlan.luau")

	local layout = VenueLayout.get("redesign")
	local polys = VenueBlockout.zonePolygons(layout)
	local plan = Sky.build()
	local J = Sky.Jump

	-- The numbers ----------------------------------------------------------------------------------------------------------------------------
	t.equal("the player walks at the Config speed", Config.Movement.WalkSpeed, 16)
	t.near("a jump to the same height covers 8.7 studs at a walk", Sky.reach(0), 16 * 2 * math.sqrt(2 * J.Height / J.Gravity), 1e-9)
	t.check("a jump 2 studs up still covers about 8 studs (7.97)", math.abs(Sky.reach(2) - 7.97) < 0.05)
	t.equal("a rise of the whole jump height covers nothing", Sky.reach(J.Height), 0)
	t.check("the tower is where the layout puts its landmark", Sky.Centre.x == layout.landmarks.SkyTower.x and Sky.Centre.z == layout.landmarks.SkyTower.z)
	t.equal("24 steps", #plan.steps, 24)
	t.equal("the perch is one rise above the last step", plan.perch.top, plan.steps[#plan.steps].top + Sky.Rise)
	t.equal("and the old climb's rise of 2 studs", Sky.Rise, 2)

	-- Every link of the climb ----------------------------------------------------------------------------------------------------------------------
	local worstGap, worstRise, worstShare = 0, 0, 0
	local links = Sky.links(plan)
	t.equal("a link for the pad, 24 steps and the perch", #links, 26)
	for _, l in links do
		t.check(
			("%s: rise %.2f is within %d%% of the jump height (%.1f)"):format(l.label, l.rise, Sky.SafeRise * 100, J.Height),
			l.rise <= Sky.SafeRise * J.Height
		)
		t.check(("%s: gap %.2f is within %d%% of the %.2f-stud reach"):format(l.label, l.gap, Sky.SafeGap * 100, l.reach), l.gap <= Sky.SafeGap * l.reach)
		t.check(l.label .. " is a climb (up, never down)", l.rise > 0)
		worstGap, worstRise = math.max(worstGap, l.gap), math.max(worstRise, l.rise)
		if l.reach > 0 then
			worstShare = math.max(worstShare, l.gap / l.reach)
		end
	end
	t.check(
		("the widest gap is %.2f studs, the tallest rise %.2f, the tightest link uses %.0f%% of its reach"):format(worstGap, worstRise, worstShare * 100),
		worstShare <= Sky.SafeGap
	)
	-- the player can also go on to jump while sprinting, but nothing may need it
	for _, l in links do
		t.check(l.label .. " needs no sprint", l.gap <= Sky.reach(l.rise, Config.Movement.WalkSpeed))
	end

	-- Head room: nothing hangs over a step within the room a jump needs ----------------------------------------------------------------------------
	for i = 1, #plan.steps do
		for j = i + 1, #plan.steps do
			local a, b = plan.steps[i], plan.steps[j]
			if Sky.distance(a.corners, b.corners) < 0.01 then
				t.check(
					("step %d is %.0f below step %d, which overlaps it from above (head room %d)"):format(i, b.top - a.top, j, Sky.HeadRoom),
					b.top - a.top >= Sky.HeadRoom + 0.8
				)
			end
		end
		-- the shaft, the tower's flare and the belts stay clear of every step
		local s = plan.steps[i]
		t.check(
			("step %d is clear of the shaft (%.1f studs from it)"):format(i, Sky.distanceToCircle(s.corners, plan.shaft.x, plan.shaft.z, plan.shaft.radius)),
			Sky.distanceToCircle(s.corners, plan.shaft.x, plan.shaft.z, plan.shaft.radius) >= 1
		)
		t.check(
			("step %d does not run under the perch deck"):format(i),
			Sky.distanceToCircle(s.corners, plan.perch.x, plan.perch.z, plan.perch.radius) >= -1e-9
		)
	end
	-- the pad's start: on the floor, on the door's side of the tower
	t.check("the start pad is on the floor and south of the tower (toward the door)", plan.pad.top <= 0.5 and plan.pad.z > Sky.Centre.z + 5)

	-- Inside the atrium ----------------------------------------------------------------------------------------------------------------------------
	local sky = polys.SkyClimb
	local function insideRoom(poly: any, margin: number): boolean
		for _, v in poly do
			if not VenueBlockout.contains(sky, v[1], v[2]) or VenueLayout.distanceToBoundary(sky, v[1], v[2]) < margin then
				return false
			end
		end
		return true
	end
	for _, s in plan.steps do
		t.check(("step %d is inside the Sky Climb, 3 studs from every wall"):format(s.i), insideRoom(s.corners, 3))
	end
	t.check("the start pad is inside the Sky Climb", insideRoom(plan.pad.corners, 3))
	t.check("the perch is a circle inside the room", VenueLayout.distanceToBoundary(sky, plan.perch.x, plan.perch.z) > plan.perch.radius + 3)
	local ceiling = layout.ceilingY.SkyClimb
	t.equal("the atrium is 72 high", ceiling, 72)
	local starTop = Sky.PerchTop + 13 + 6.5
	t.check(("the beacon star's top (%.1f) is under the ceiling"):format(starTop), starTop < ceiling)
	t.check("the perch deck is 50 up", plan.perch.top == 50)

	-- The plan builds the same steps ---------------------------------------------------------------------------------------------------------------
	local wing = Plan.build(layout)
	local byName = {}
	for _, p in wing.parts do
		byName[p.name] = p
	end
	for _, s in plan.steps do
		local p = byName["Step" .. s.i]
		t.check(
			("Step%d is where the climb plan puts it and 0.8 thick"):format(s.i),
			p ~= nil and math.abs(p.x - s.x) < 1e-9 and math.abs(p.z - s.z) < 1e-9 and p.sy == Sky.StepThick
		)
		t.check(("Step%d's top is %d"):format(s.i, s.top), p ~= nil and math.abs(p.y + p.sy / 2 - s.top) < 1e-9)
		t.check(("Step%d collides (the dresser makes it solid)"):format(s.i), p ~= nil and p.collide == true and p.step == s.i)
	end
	t.check(
		"the perch is a solid deck at the climb's top",
		byName.Perch ~= nil and byName.Perch.collide == true and math.abs(byName.Perch.y + byName.Perch.sy / 2 - 50) < 1e-9
	)
	t.check("the shaft and its belts collide", byName.TowerShaft.collide == true and byName.TowerBelt1.collide == true)
end
