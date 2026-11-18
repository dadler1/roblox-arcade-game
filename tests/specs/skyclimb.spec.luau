-- VR7, the Sky Climb still climbs: the spiral round the new tower (Shared/SkyClimbPlan) is reachable with the player's real jump. Every link of
-- the climb (the floor, the start pad, 24 steps, the perch) is checked against the jump's reach at that rise with a safety factor of two, no step
-- hangs over another (head room), every step is inside the atrium clear of the shaft, and the perch is where the old climb's was in spirit: a deck on top
-- of the tower with the beacon above it and the 72-high ceiling over that. The engine numbers (JumpHeight 7.2, gravity 196.2) are read back from
-- Studio (the check script went in R-0026 W4), and the climb was walked by a scripted character in a playtest.

local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Sky = t.load("src/shared/SkyClimbPlan.luau")
	local Plan = t.load("src/shared/WestWingPlan.luau")
	local Dress = t.load("src/server/WestWingDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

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

	-- The tower is retired (R-0026 slice, bumper-cars P0) ------------------------------------------------------------------------------------------
	-- The plan above is data and stays whole, so the climb maths keeps its rows; Config.Venue.SkyClimbTower (false) keeps the dresser from building
	-- the tower, the climb and the plaza with the fountain, so the atrium is free for the bumper rink.
	t.equal("the Sky Climb tower is retired by default", Config.Venue.SkyClimbTower, false)
	t.equal("the Config switch decides when the context says nothing", Sky.towerOn(nil), false)
	t.equal("a context can switch the tower on", Sky.towerOn(true), true)
	t.equal("and off", Sky.towerOn(false), false)

	local function sky(p: any): any
		local parts, lights, meshes = {}, {}, {}
		for _, x in p.parts do
			if x.zone == "SkyClimb" then
				parts[x.name] = x
			end
		end
		for _, x in p.meshes do
			if x.zone == "SkyClimb" then
				meshes[x.id] = x
			end
		end
		for _, x in p.lights do
			if x.zone == "SkyClimb" then
				lights[x.id] = x
			end
		end
		return { parts = parts, lights = lights, meshes = meshes }
	end
	local whole, retired = sky(wing), sky(Sky.withoutTower(wing))
	local function size(d: any): number
		local n = 0
		for _ in d do
			n += 1
		end
		return n
	end
	t.check(
		"the whole plan still has the tower, the climb and the fountain",
		whole.parts.TowerShaft ~= nil and whole.parts.Perch ~= nil and whole.parts.Step24 ~= nil and whole.meshes.Fountain ~= nil
	)
	for _, name in
		{
			"TowerShaft",
			"TowerFlare",
			"TowerBelt1",
			"TowerRing4",
			"Perch",
			"PerchRing",
			"BeaconPost",
			"BeaconBar1_2",
			"BeaconDiag1_1",
			"BeaconCore",
			"StartPad",
			"Step1",
			"Step24",
			"StepNose24",
			"StartChevron3",
			"TowerPlaza",
			"TowerPlazaRing",
			"FountainBasin",
			"FountainWater",
			"FountainRing",
		}
	do
		t.check(name .. " goes with the tower", whole.parts[name] ~= nil and retired.parts[name] == nil)
	end
	t.check("the fountain mesh goes with it", retired.meshes.Fountain == nil)
	t.equal("both of the atrium's lights hang on the tower and go", size(retired.lights), 0)
	t.equal("...there were two", size(whole.lights), 2)
	t.check("the atrium's walls stay", retired.parts.Wall_AtriumWest ~= nil and retired.parts.Wall_AtriumSouth ~= nil)
	t.check("the clouds and the stars stay", retired.meshes.Cloud1 ~= nil and retired.parts.Star1 ~= nil)
	local storeWord = false
	for name in retired.parts do
		storeWord = storeWord or string.find(name, "StoreDoorSign", 1, true) ~= nil
	end
	t.check("the store door's word stays", storeWord)
	local goneParts = Plan.partCount(wing, "SkyClimb") - Plan.partCount(Sky.withoutTower(wing), "SkyClimb")
	t.check(
		("the retired plan frees the tower's parts (%d of the atrium's %d)"):format(goneParts, Plan.partCount(wing, "SkyClimb")),
		goneParts >= 70 and goneParts < Plan.partCount(wing, "SkyClimb")
	)
	t.equal("no light is left on the atrium", Plan.lightCount(Sky.withoutTower(wing), "SkyClimb"), 0)
	for _, zone in { "ShowLounge", "JamRooms", "BackHall", "Landmarks" } do
		t.equal(zone .. " is untouched", Plan.partCount(Sky.withoutTower(wing), zone), Plan.partCount(wing, zone))
	end
	t.equal("the other rooms keep their lights", Plan.lightCount(Sky.withoutTower(wing)), Plan.lightCount(wing) - 2)
	for _, fp in Sky.withoutTower(wing).footprints do
		t.check("no footprint of the fountain is left (" .. fp.id .. ")", fp.id ~= "FountainBasin")
	end
	t.check("the whole plan is not changed by the filter", size(sky(wing).parts) == size(whole.parts) and sky(wing).parts.TowerShaft ~= nil)

	-- The dresser follows the switch ---------------------------------------------------------------------------------------------------------------
	local function fresh(ctxExtra: any?): any
		local root = VenueV2.build(roblox.Instance.new("Folder"), Config.Venue.StagedOffsetX, true)
		local kit = {}
		for name, k in Plan.Kit do
			local model = roblox.Instance.new("Model")
			model.Name = name
			local part = roblox.Instance.new("MeshPart")
			part.Name = "body_geom"
			part.TextureID = "rbxassetid://1"
			part.Size = roblox.Vector3.new(k.w, k.h, k.d)
			part.CFrame = roblox.CFrame.new(0, k.h / 2, 0)
			part.Parent = model
			kit[name] = model
		end
		local ctx = { off = Config.Venue.StagedOffsetX, layout = layout, staged = true }
		for k, v in ctxExtra or {} do
			ctx[k] = v
		end
		return { root = root, result = Dress.dress(root, ctx, function(name: string): any
			return kit[name]
		end) }
	end
	local off = fresh()
	t.equal("the dresser leaves the tower out by default", off.result.towerOn, false)
	local offDress = off.root.SkyClimb.SkyClimbDress
	t.check(
		"no Perch, StartPad or shaft in the dressed atrium",
		offDress:FindFirstChild("Perch", true) == nil
			and offDress:FindFirstChild("StartPad", true) == nil
			and offDress:FindFirstChild("TowerShaft", true) == nil
	)
	local offSteps = 0
	for _, d in offDress:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Step") then
			offSteps += 1
		end
	end
	t.equal("no step of the climb is built", offSteps, 0)
	t.equal("the dressed atrium holds exactly the retired plan's parts", off.result.parts.SkyClimb, Plan.partCount(Sky.withoutTower(wing), "SkyClimb"))
	t.equal("and no light", off.result.lights.SkyClimb, 0)
	t.check(
		"the blockout's tower boxes still go invisible, so they never show or block the rink",
		off.result.hidden ~= nil and table.find(off.result.hidden, "SkyTower") ~= nil
	)
	local on = fresh({ skyClimbTower = true })
	t.equal("the context switches the tower back on", on.result.towerOn, true)
	t.check(
		"then the climb is there",
		on.root.SkyClimb.SkyClimbDress:FindFirstChild("Perch", true) ~= nil and on.root.SkyClimb.SkyClimbDress:FindFirstChild("Step24", true) ~= nil
	)
	t.equal("and the atrium has its two lights", on.result.lights.SkyClimb, 2)
	t.check("the retired atrium is smaller than the whole one", off.result.parts.SkyClimb < on.result.parts.SkyClimb)
end
