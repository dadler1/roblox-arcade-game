-- DancePlan and DanceMotion (card dance-floor-life): ten dancers and a DJ on the Show Lounge's floor, seeded and loose, every pose
-- inside the R15 joint limits, and the level of detail that keeps the client cheap.

return function(t)
	t.tag("dance", "venue")
	local DancePlan = t.load("src/shared/DancePlan.luau")
	local DanceMotion = t.load("src/shared/DanceMotion.luau")
	local WestWingPlan = t.load("src/shared/WestWingPlan.luau")
	local T = DancePlan.Tuning
	local floor = WestWingPlan.DanceFloor

	local dancers = DancePlan.dancers()
	t.equal("ten dancers", #dancers, T.Dancers)
	t.check("the cap counts the DJ", T.Dancers + 1 <= T.MaxAnimated)

	local inside, apart, ids = true, true, {}
	for i, d in dancers do
		if
			d.x < floor.x0 + T.EdgeMargin - 1e-6
			or d.x > floor.x1 - T.EdgeMargin + 1e-6
			or d.z < floor.z0 + T.EdgeMargin - 1e-6
			or d.z > floor.z1 - T.EdgeMargin + 1e-6
		then
			inside = false
		end
		ids[d.id] = true
		for j = i + 1, #dancers do
			local o = dancers[j]
			if math.sqrt((d.x - o.x) ^ 2 + (d.z - o.z) ^ 2) < T.MinGap - 1e-6 then
				apart = false
			end
		end
	end
	t.check("every dancer stands on the slab, clear of its edge", inside)
	t.check("no two dancers closer than the gap", apart)

	local again = DancePlan.dancers()
	local same = #again == #dancers
	for i, d in dancers do
		local o = again[i]
		same = same and o and d.x == o.x and d.z == o.z and d.style == o.style and d.phase == o.phase
	end
	t.check("the same seed gives the same floor", same)
	local other = table.clone(T)
	other.Seed = T.Seed + 1
	local differs = false
	for i, d in DancePlan.dancers(other) do
		differs = differs or d.x ~= dancers[i].x
	end
	t.check("another seed gives another floor", differs)

	-- Loose, not a grid: no two dancers share a row or a column, groups and singles both occur.
	local gridLike = false
	local groups, singles = {}, 0
	for i, d in dancers do
		for j = i + 1, #dancers do
			if math.abs(d.x - dancers[j].x) < 0.5 or math.abs(d.z - dancers[j].z) < 0.5 then
				gridLike = true
			end
		end
		if d.cluster == 0 then
			singles += 1
		else
			groups[d.cluster] = true
		end
	end
	local groupCount = 0
	for _ in groups do
		groupCount += 1
	end
	t.check("no two dancers share a row or a column", not gridLike)
	t.check("there are groups and at least one single", groupCount >= 2 and singles >= 1)

	-- Dances: all of them are known, at least four kinds are used, neighbours in the list differ, speeds and phases stay in range.
	local used, neighbourSame, speedOk = {}, false, true
	for i, d in dancers do
		t.check(d.id .. " has a known dance", DanceMotion.known(d.style))
		used[d.style] = true
		if i > 1 and dancers[i - 1].style == d.style then
			neighbourSame = true
		end
		speedOk = speedOk and d.speed >= T.SpeedRange[1] and d.speed <= T.SpeedRange[2] and d.phase >= 0 and d.phase < 1
	end
	local kinds = 0
	for _ in used do
		kinds += 1
	end
	t.check("at least four different dances are in use", kinds >= 4)
	t.check("neighbouring dancers do not repeat a dance", not neighbourSame)
	t.check("speeds and phases are in range", speedOk)

	-- Looks: every rig of the floor gets an NpcLooks look from the plan's roster (palette tokens, documented skin tones); neighbours in the list differ.
	local NpcLooks = t.load("src/shared/NpcLooks.luau")
	local roster = DancePlan.roster()
	local looks = NpcLooks.assign(roster, T.Seed)
	local every, ringOk = true, true
	for i, entry in roster do
		every = every and looks[entry.key] ~= nil
		for j = i + 1, math.min(i + NpcLooks.Defaults.NeighbourRing, #roster) do
			if looks[entry.key] and looks[roster[j].key] and NpcLooks.conflict(looks[entry.key], looks[roster[j].key]) then
				ringOk = false
			end
		end
	end
	t.check("every dancer and the DJ get a look", every)
	t.check("neighbours in the roster do not clash", ringOk)
	t.equal("the same seed gives the same looks", NpcLooks.assign(roster, T.Seed)[roster[3].key].top, looks[roster[3].key].top)

	-- The DJ stands on the deck, beside the booth, not inside it.
	local dj = DancePlan.dj()
	t.equal("the DJ stands on the stage deck", dj.y, WestWingPlan.StageTop)
	t.check("the DJ is west of the room's floor", dj.x < floor.x0)
	t.equal("the DJ's dance is the DJ's", dj.style, DanceMotion.DJ)
	t.check("the DJ is further than the booth's half width from its centre", math.abs(dj.z - WestWingPlan.DJBoothAt.z) > 5.4)
	t.equal("the roster lists the DJ and every dancer", #DancePlan.roster(), #dancers + 1)

	-- Poses: every joint inside its limit, the root inside its reach, for every style over two cycles of several speeds and phases.
	local styles = table.clone(DanceMotion.Styles)
	table.insert(styles, DanceMotion.DJ)
	local worst = {}
	local rootMove, unknownJoint = 0, nil
	local known = {}
	for _, j in DanceMotion.Joints do
		known[j] = true
	end
	for _, style in styles do
		for step = 0, 63 do
			for _, speed in { 0.9, 1, 1.15 } do
				local pose = DanceMotion.pose(style, step / 16, speed, (step * 0.37) % 1)
				for name, p in pose do
					if not known[name] then
						unknownJoint = name
					end
					local limit = DanceMotion.Limits[name]
					for _, axis in { "rx", "ry", "rz" } do
						if math.abs(p[axis]) > limit + 1e-9 then
							worst[style .. "." .. name .. "." .. axis] = math.abs(p[axis])
						end
					end
					if name == "Root" then
						rootMove = math.max(rootMove, math.sqrt(p.px ^ 2 + p.py ^ 2 + p.pz ^ 2))
					elseif p.px ~= 0 or p.py ~= 0 or p.pz ~= 0 then
						worst[style .. "." .. name .. ".translates"] = 1
					end
				end
			end
		end
	end
	t.equal("no pose names an unknown joint", unknownJoint, nil)
	t.equal("no joint passes its limit (first offender)", next(worst), nil)
	t.check("the root never moves further than the reach", rootMove <= DanceMotion.MaxRootMove)

	local a = DanceMotion.pose("bounce", 0.3, 1, 0)
	local b = DanceMotion.pose("bounce", 0.3, 1, 0.5)
	t.check("a phase offset changes the pose", a.Root.py ~= b.Root.py or a.LeftShoulder.rx ~= b.LeftShoulder.rx)
	t.check("a dance repeats each cycle", math.abs(DanceMotion.pose("twist", 0.2).Root.ry - DanceMotion.pose("twist", 1.2).Root.ry) < 1e-9)

	-- Level of detail.
	local rigs = {}
	for i = 1, 11 do
		table.insert(rigs, { id = "r" .. i, distance = 8 + i * 7 })
	end
	local lod = DancePlan.lod(rigs, 0)
	local full, slow = 0, 0
	for _, mode in lod do
		if mode == "full" then
			full += 1
		else
			slow += 1
		end
	end
	t.equal("at most four rigs update every frame", full, T.MaxFull)
	t.check("rigs beyond 80 studs hold still", lod.r11 == nil and rigs[11].distance > T.Range)
	t.check("the nearest are the full ones", lod.r1 == "full" and lod.r4 == "full" and lod.r5 == "slow")
	t.check("the rest within range are slow", slow >= 1 and full + slow <= T.MaxAnimated)
	t.equal("nothing animates at quality 3", next(DancePlan.lod(rigs, 3)), nil)
	t.check("quality 4 and Automatic animate", DancePlan.animates(4) and DancePlan.animates(0) and not DancePlan.animates(2))
	local crowd = {}
	for i = 1, 20 do
		table.insert(crowd, { id = ("c%02d"):format(i), distance = i })
	end
	local count = 0
	for _ in DancePlan.lod(crowd, 0) do
		count += 1
	end
	t.equal("the animated cap holds", count, T.MaxAnimated)
end
