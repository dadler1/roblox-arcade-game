-- VR4, the Arcade floor: the placement plan (Shared/ArcadeDressPlan) stays inside the Arcade's budgets
-- (1,900 parts, 18 lights), puts every blade inside its room under its ceiling, keeps benches and bins on
-- clear floor, hangs the Memphis shapes where nobody can reach them and keeps the spawn's sightline to the
-- main screen open; the dresser (server/ArcadeDress) builds exactly the planned parts and lights from a
-- template lookup. Fake templates stand in for the generated meshes (they live in the place, not in git).

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/ArcadeDressPlan.luau")
	local Floor = t.load("src/shared/ArcadeFloorPlan.luau")
	local SignPlan = t.load("src/shared/ArcadeSignPlan.luau")
	local Upgrade = t.load("src/server/ArcadeUpgrade.luau")
	local Dress = t.load("src/server/ArcadeDress.luau")
	local VenueKit = t.load("src/server/VenueKit.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout
	-- `plan` has every sign (the data checks run on all seven, so a disabled one is still validated); `live` is what the
	-- dresser builds with Config.ArcadeSigns.Disabled (the Sports Court basketball sign is off for now).
	local plan = Plan.build(layout, Upgrade.ledDashes)
	local live = Plan.build(layout, Upgrade.ledDashes, Config.ArcadeSigns.Disabled)

	t.equal("the Arcade floor's dressing is off until the kit is ready", Config.Venue.DressArcade, false)
	t.equal("so are the station shells", Config.Venue.DressStations, false)

	-- The data: room signs have the same shape as a section's sign -----------------------------------------
	t.equal("two room signs: the Raceway and the Sports Court", #layout.roomSigns, 2)
	local entries = Plan.bladeEntries(layout)
	t.equal("a blade for every section and room sign", #entries, #layout.sections + #layout.roomSigns)
	t.equal("seven signs are planned with none disabled", #plan.blades, 7)
	t.equal("the Sports Court sign is the one switched off", Config.ArcadeSigns.Disabled.SportsCourt, true)
	t.equal("so six are built", #live.blades, 6)
	t.equal("and the Sports Court is held back as data", #live.heldBlades, 1)
	t.equal("the held sign is the Sports Court", live.heldBlades[1].name, "Sports Court")
	local liveParts = {}
	for _, p in live.parts do
		liveParts[p.name] = true
	end
	local leaked = 0
	for _, p in live.parts do
		if string.sub(p.name, 1, 17) == "Blade_SportsCourt" then
			leaked += 1
		end
	end
	t.equal("no part of the disabled sign is built", leaked, 0)
	local sixSame = 0
	for _, p in plan.parts do
		if string.sub(p.name, 1, 17) ~= "Blade_SportsCourt" and not liveParts[p.name] then
			sixSame += 1
		end
	end
	t.equal("every other part of the plan is still there", sixSame, 0)
	t.equal("Memphis shapes hang where they did with the sign", #live.memphis, #plan.memphis)
	for i, m in plan.memphis do
		t.check("Memphis shape " .. i .. " has not moved", live.memphis[i].x == m.x and live.memphis[i].z == m.z)
	end
	t.equal("the disabled sign's lights are not built (8 of 9)", Plan.lightCount(live), Plan.lightCount(plan) - 1)
	local back = Plan.build(layout, Upgrade.ledDashes, { SportsCourt = false })
	t.equal("a false entry brings it back", #back.blades, 7)
	local names = {}
	for _, e in entries do
		t.check(e.name .. " has a unique name", not names[e.name])
		names[e.name] = true
		t.check(e.name .. " has an accent from the palette", Plan.Accents[e.accent] == true)
		t.check(e.name .. " names a real zone", layout.zones[e.zone] ~= nil)
		local s = e.sign
		t.check(
			e.name .. " has a sign hook with a position, a height, a width and a yaw",
			type(s.x) == "number" and type(s.y) == "number" and type(s.z) == "number" and s.width >= 12 and s.width <= 30 and type(s.yaw) == "number"
		)
		t.check(e.name .. " hangs inside its room", VenueLayout.inPolygon(layout.zones[e.zone], s.x, s.z))
		local ceiling = layout.ceilingY[e.zone]
		local b
		for _, candidate in plan.blades do
			if candidate.name == e.name then
				b = candidate
			end
		end
		t.check(e.name .. " has a planned sign", b ~= nil)
		if b then
			t.check(e.name .. " hangs under the ceiling with a chain at least 1 long", s.y + b.bodyHeight / 2 + 1 <= ceiling + 1e-6)
			t.check(e.name .. " hangs above head height (lowest edge 8 or more)", s.y + b.lowest - 0.3 >= 8)
			t.check(e.name .. " has a shape of its own", b.shape ~= nil)
		end
		t.check(e.name .. " is a zone sign of 12 characters or fewer", #e.name <= 12)
		-- the whole blade is inside the room (its two ends)
		local ux, uz = math.cos(math.rad(s.yaw)), -math.sin(math.rad(s.yaw))
		for _, side in { -1, 1 } do
			t.check(
				e.name .. " has both ends inside its room",
				VenueLayout.inPolygon(layout.zones[e.zone], s.x + ux * side * s.width / 2, s.z + uz * side * s.width / 2)
			)
		end
	end
	local sectionNames = {}
	for _, sec in layout.sections do
		sectionNames[sec.name] = true
	end
	t.check("the Raceway is not in layout.sections", not sectionNames["Raceway"])
	t.check("the Sports Court is not in layout.sections", not sectionNames["Sports Court"])

	-- Every sign is its own shape and its own icon
	local shapes, icons = {}, {}
	for _, b in plan.blades do
		shapes[b.shape] = (shapes[b.shape] or 0) + 1
	end
	for shape, n in shapes do
		t.equal("the shape " .. shape .. " is used by one sign only", n, 1)
	end
	t.equal("seven different shapes", #SignPlan.Shapes, 7)
	for _, shape in SignPlan.Shapes do
		t.check("the shape " .. shape .. " is used", shapes[shape] == 1)
	end
	for _, p in plan.parts do
		local icon = string.match(p.name, "^(Blade_%w+)_Icon") or string.match(p.name, "^(Blade_%w+)_Flag") or string.match(p.name, "^(Blade_%w+)_Ball")
		if icon then
			icons[icon] = (icons[icon] or 0) + 1
		end
	end
	for _, b in plan.blades do
		t.check(
			b.name .. " has an icon of its own (" .. tostring(icons[b.id]) .. " parts)",
			(icons[b.id] or 0) >= 5 or b.shape == "ball" or b.shape == "checker"
		)
	end

	-- Readability: the letters of each sign, in pixels at 30 studs on a phone in landscape (750 x 381) ----
	local worst = math.huge
	for _, b in plan.blades do
		local px = Plan.pixels(b.letter * Plan.CapRatio, 30) -- capitals, not the line
		worst = math.min(worst, px)
		t.check(("the sign %s reads at 30 studs on a phone in landscape (capitals %.1f px tall, 11.7 or more wanted)"):format(b.name, px), px >= 11.7)
		t.check(b.name .. " has bulbs round it (at least 12)", b.bulbs >= 12)
		t.check(b.name .. " hangs by two or four chains", b.chains == 2 or b.chains == 4)
	end
	t.check(("the smallest sign capital is at least 11.7 px at 30 studs (%.1f)"):format(worst), worst >= 11.7)
	t.check("pixels() is monotone: farther is smaller", Plan.pixels(2, 60) < Plan.pixels(2, 30))
	t.check("pixels() scales with the screen height", math.abs(Plan.pixels(2, 30, 762) - 2 * Plan.pixels(2, 30, 381)) < 1e-6)
	local texts = {}
	for _, tx in plan.texts do
		texts[tx.part] = (texts[tx.part] or 0) + 1
		t.check(tx.text .. " is short (12 characters or fewer, or the facade's name)", #tx.text <= 12)
	end
	for _, b in plan.blades do
		t.equal(b.name .. " has two labels (both faces)", texts[b.id .. "_Plate"], 2)
	end

	-- Budgets -----------------------------------------------------------------------------------------------
	t.check("at most 18 lights", Plan.lightCount(plan) <= Plan.LightBudget)
	t.equal("nine lights: a fill on each of the seven blades, the facade's wash and the joystick's glow", Plan.lightCount(plan), 9)
	local unplaced = {}
	for _, u in plan.unplaced do
		table.insert(unplaced, ("%s in %s near (%d, %d)"):format(u.id, u.zone, u.x, u.z))
	end
	t.equal("no prop is left unplaced", table.concat(unplaced, ", "), "")
	local ids = {}
	for _, p in plan.parts do
		t.check(p.name .. " is a unique part name", ids[p.name] == nil)
		ids[p.name] = true
	end
	for _, m in plan.meshes do
		t.check(m.id .. " is a unique mesh id", ids[m.id] == nil)
		ids[m.id] = true
		t.check(m.template .. " has a known part count", Plan.MeshParts[m.template] ~= nil)
	end
	for _, l in plan.lights do
		t.check(l.id .. " has a host part", ids[l.host] == true)
	end
	for _, p in plan.parts do
		for _, k in { "x", "y", "z", "sx", "sy", "sz" } do
			t.check(p.name .. " has a number for " .. k, type(p[k]) == "number" and p[k] == p[k])
		end
	end
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local function countParts(inst: any, skipArena: boolean?): number
		local n = 0
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") and not (skipArena and d:FindFirstAncestor("MogArena_Staged")) then
				n += 1
			end
		end
		return n
	end
	local blockout = countParts(root.Arcade, true)
	t.check(
		("the blockout's Arcade (%d parts) plus the dressing (%d) fits 1,900"):format(blockout, Plan.partCount(plan)),
		blockout + Plan.partCount(plan) <= Plan.PartBudget
	)
	-- A shell is at most 8 parts (the generated ones are 5 to 8, the racers 6); 59 stations at most.
	local stations = #layout.stations
	t.check(
		("with 8 parts for each of the %d stations the Arcade is still inside 1,900 (%d)"):format(stations, blockout + Plan.partCount(plan) + stations * 8),
		blockout + Plan.partCount(plan) + stations * 8 <= Plan.PartBudget
	)

	-- Blades: the chains reach the ceiling ------------------------------------------------------------------
	local parts = {}
	for _, p in plan.parts do
		parts[p.name] = p
	end
	for _, b in plan.blades do
		for k = 1, b.chains do
			local c = parts[b.id .. "_Chain" .. k]
			t.check(b.name .. " chain " .. k .. " reaches the ceiling", c ~= nil and math.abs(c.y + c.sy / 2 - b.ceiling) < 1e-6)
			t.check(
				b.name .. " chain " .. k .. " ends on the sign (its base is at or under the body's top)",
				c ~= nil and math.abs(c.y - c.sy / 2 - (b.y + c.base)) < 1e-6 and c.base <= b.bodyHeight / 2 + 1e-6
			)
			t.check(b.name .. " chain " .. k .. " is at least 1 long", c ~= nil and c.sy >= 1 - 1e-6)
		end
	end

	local function boxAabbOf(p: any): (any, any)
		local yaw, roll = math.rad(p.yaw), math.rad(p.roll or 0)
		local c, s, cr, sr = math.cos(yaw), math.sin(yaw), math.cos(roll), math.sin(roll)
		-- columns of R = Ry(yaw) * Rz(roll)
		local ax = { cr * c, sr, -cr * s }
		local ay = { -sr * c, cr, sr * s }
		local az = { s, 0, c }
		local hx, hy, hz = p.sx / 2, p.sy / 2, p.sz / 2
		if p.round then
			hx, hy, hz = p.sx / 2, p.sy / 2, p.sz / 2
		end
		local reach = {}
		for i = 1, 3 do
			reach[i] = math.abs(ax[i]) * hx + math.abs(ay[i]) * hy + math.abs(az[i]) * hz
		end
		return { p.x - reach[1], p.y - reach[2], p.z - reach[3] }, { p.x + reach[1], p.y + reach[2], p.z + reach[3] }
	end
	-- A blade hangs clear of every landmark box of the blockout (the Raceway's start gantry, the party sign, ...)
	for _, b in plan.blades do
		local lo3, hi3 = boxAabbOf({ x = b.x, y = b.y, z = b.z, sx = b.width, sy = b.height, sz = 1.2, yaw = b.yaw, roll = 0 })
		for _, lm in B.landmarks(layout) do
			local floor = B.floorOf(layout, lm.zone)
			local half = lm.w / 2
			local halfD = lm.d / 2
			local overlapsX = lo3[1] < lm.x + half + 0.25 and hi3[1] > lm.x - half - 0.25
			local overlapsZ = lo3[3] < lm.z + halfD + 0.25 and hi3[3] > lm.z - halfD - 0.25
			local overlapsY = lo3[2] < floor + lm.y0 + lm.h and hi3[2] > floor + lm.y0
			t.check(b.name .. " hangs clear of the landmark " .. lm.name, not (overlapsX and overlapsZ and overlapsY))
		end
	end

	-- Loop LEDs: dashes on both edges of the loop, none across an aisle that opens into it -----------------------
	local loop
	for _, a in layout.aisles do
		if a.name == "Loop" then
			loop = a
		end
	end
	local leds = {}
	for _, p in plan.parts do
		if p.led then
			table.insert(leds, p)
		end
	end
	t.check("there are LED dashes on the loop", #leds > 100)
	local function distanceToPolyline(points: any, x: number, z: number): number
		local best = math.huge
		for i = 1, #points do
			local p, q = points[i], points[i % #points + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local f = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - p[1] - dx * f) ^ 2 + (z - p[2] - dz * f) ^ 2))
		end
		return best
	end
	local others = {}
	for _, s in B.aisleStrips(layout) do
		if s.aisle ~= "Loop" then
			table.insert(others, B.rectPoly(s.cx, s.cz, s.width, s.len, s.yaw))
		end
	end
	local badEdge, badAisle, outerCount, innerCount = 0, 0, 0, 0
	for _, d in leds do
		local dist = distanceToPolyline(loop.points, d.x, d.z)
		if math.abs(dist - Plan.Led.inset) > 0.9 then
			badEdge += 1 -- (a mitred corner is a little nearer or further than the edge's own offset)
		end
		if string.find(d.name, "outer", 1, true) then
			outerCount += 1
		else
			innerCount += 1
		end
		for _, poly in others do
			if B.contains(poly, d.x, d.z) then
				badAisle += 1
			end
		end
	end
	t.equal("every LED dash sits 7.2 from the loop's centre line (0.9 tolerance at the corners)", badEdge, 0)
	t.equal("no LED dash lies across an aisle that opens into the loop", badAisle, 0)
	t.check("both edges carry dashes (the outer edge is longer)", outerCount > innerCount and innerCount > 50)
	t.check("a dash is inside the loop's 16-wide strip", Plan.Led.inset < loop.width / 2)

	-- The gold path --------------------------------------------------------------------------------------------------
	local gate = layout.gates.PrizeEast
	t.equal("six gold chevrons lead from the plaza to the Prize Hall's gold door", plan.gold.chevrons, 6)
	for _, p in plan.parts do
		if p.group == "Gold" then
			t.check(p.name .. " lies between the plaza's axis and the gold door", p.x > gate.x and p.x < 100 and math.abs(p.z - gate.z) < 2.5)
		end
	end

	-- Props: benches and bins on clear floor ---------------------------------------------------------------------------
	local obstacles = Plan.floorObstacles(layout)
	local polys = B.zonePolygons(layout)
	local benches, bins = 0, 0
	local taken = {}
	for _, m in plan.meshes do
		if (m.template == "Bench" or m.template == "Bin") and not m.pocket then -- the pockets' own bin is checked by arcadefloor.spec
			local kind = if m.template == "Bench" then "bench" else "bin"
			if kind == "bench" then
				benches += 1
			else
				bins += 1
			end
			local foot = Plan.propFootprint(kind, m.x, m.z, m.yaw)
			for _, v in foot do
				t.check(m.id .. " stands inside " .. m.zone, B.contains(polys[m.zone], v[1], v[2]))
			end
			local clear = true
			for _, o in obstacles do
				clear = clear and not B.convexOverlap(foot, o)
			end
			t.check(m.id .. " is off every aisle, station, reserved slot, column and landmark", clear)
			local apart = true
			for _, other in taken do
				apart = apart and not B.convexOverlap(foot, other)
			end
			t.check(m.id .. " does not overlap another prop", apart)
			table.insert(taken, foot)
		end
	end
	local wantBenches, wantBins = 0, 0
	for _, spot in Plan.PropSpots do
		if spot[1] == "bench" then
			wantBenches += 1
		else
			wantBins += 1
		end
	end
	t.equal("every planned bench stands", benches, wantBenches)
	t.equal("every planned bin stands", bins, wantBins)
	-- every room that gets benches has a bin near
	local zoneHas = {}
	for _, m in plan.meshes do
		zoneHas[m.zone] = zoneHas[m.zone] or {}
		zoneHas[m.zone][m.template] = true
	end
	for zone, has in zoneHas do
		if has.Bench then
			t.check(zone .. " has a bin beside its benches", has.Bin == true)
		end
	end

	-- The giant joystick: the mesh, and two colliders that keep players off its base --------------------------------------
	local stick = layout.landmarks.Joystick
	local joystick
	for _, m in plan.meshes do
		if m.id == "Joystick" then
			joystick = m
		end
	end
	t.check("the giant joystick stands on the island at the landmark", joystick ~= nil and joystick.x == stick.x and joystick.z == stick.z)
	t.check("it is 28 tall (twice the mesh)", joystick ~= nil and joystick.height == 28)
	t.check(
		"its base plate collider is round and collides",
		parts.Joystick_BasePlate ~= nil and parts.Joystick_BasePlate.round and parts.Joystick_BasePlate.collide
	)
	t.check("its boot collider is round and collides", parts.Joystick_Boot ~= nil and parts.Joystick_Boot.round and parts.Joystick_Boot.collide)
	-- The base is inside the island: 12 from the stick to the nearest aisle edge
	local nearest = math.huge
	for _, s in B.aisleStrips(layout) do
		if s.aisle == "RaceApron" then
			local foot = B.rectPoly(s.cx, s.cz, s.width, s.len, s.yaw)
			for i = 1, 4 do
				local p, q = foot[i], foot[i % 4 + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local f = math.clamp(((stick.x - p[1]) * dx + (stick.z - p[2]) * dz) / (dx * dx + dz * dz), 0, 1)
				nearest = math.min(nearest, math.sqrt((stick.x - p[1] - dx * f) ^ 2 + (stick.z - p[2] - dz * f) ^ 2))
			end
		end
	end
	t.check(("the joystick's 24-wide base stays off the race apron (the aisle is %.1f from its centre)"):format(nearest), nearest >= Plan.Joystick.base / 2)

	-- Memphis shapes ------------------------------------------------------------------------------------------------------
	local memphisCount = 0
	for _, room in Plan.Memphis.rooms do
		memphisCount += room.count
	end
	t.equal("every planned Memphis shape was placed", #plan.memphis, memphisCount)
	local minSpacing = math.huge
	local columns = {}
	for _, c in layout.columns or {} do
		table.insert(columns, c)
	end
	for _, c in layout.arena.columns or {} do
		table.insert(columns, c)
	end
	for i, m in plan.memphis do
		t.check(m.id .. " hangs inside its room", B.zoneAt(layout, m.x, m.z) == m.zone)
		t.check(m.id .. " is 6 or more from its room's wall", VenueLayout.distanceToBoundary(polys[m.zone], m.x, m.z) >= Plan.Memphis.inset - 1e-6)
		t.check(m.id .. " hangs under the ceiling", m.y + m.size / 2 < m.ceiling)
		t.check(m.id .. " hangs above head and jump height (underside 9.5 or more)", m.y - m.size / 2 >= Plan.Memphis.lowestBottom - 1e-6)
		for j = i + 1, #plan.memphis do
			local o = plan.memphis[j]
			minSpacing = math.min(minSpacing, math.sqrt((o.x - m.x) ^ 2 + (o.z - m.z) ^ 2))
		end
		for _, c in columns do
			t.check(m.id .. " keeps off the column " .. c.name, (c.x - m.x) ^ 2 + (c.z - m.z) ^ 2 >= (Plan.Memphis.fromColumn + c.size / 2) ^ 2 - 1e-6)
		end
		for _, b in plan.blades do
			if b.zone == m.zone then
				t.check(m.id .. " keeps 7 from the blade " .. b.name, (b.x - m.x) ^ 2 + (b.z - m.z) ^ 2 >= Plan.Memphis.fromBlade ^ 2 - 1e-6)
			end
		end
	end
	t.check(("Memphis shapes hang at least 11 apart (closest %.1f)"):format(minSpacing), minSpacing >= Plan.Memphis.spacing - 1e-6)
	local kinds = {}
	for _, m in plan.memphis do
		kinds[m.kind] = (kinds[m.kind] or 0) + 1
	end
	t.check("all three kinds (triangle, squiggle, ring) are used", kinds.triangle and kinds.squiggle and kinds.ring)

	-- The facade: a 60-wide arch that leaves the spawn's view of the main screen open -------------------------------------------
	local lo, hi = math.huge, -math.huge
	for _, p in plan.parts do
		if string.sub(p.name, 1, 4) == "Arch" and not string.find(p.name, "Plinth", 1, true) then
			local a, b = boxAabbOf(p)
			lo, hi = math.min(lo, a[1]), math.max(hi, b[1])
		end
	end
	t.check(("the arch is about 60 wide or a little more (%.1f)"):format(hi - lo), hi - lo >= 60 and hi - lo <= 70)
	t.check("the arch is centred on the tunnel's axis", math.abs((lo + hi) / 2 - layout.gates.Arcade.x) < 0.5)
	t.check("the arch stands on the lobby side of the facade wall", Plan.Facade.z - 0.5 > layout.gates.Arcade.z + 1)
	t.check(
		"the arch's posts clear the lip's 72-wide opening (inside it)",
		lo > layout.gates.Arcade.x - layout.gates.Arcade.width / 2 and hi < layout.gates.Arcade.x + layout.gates.Arcade.width / 2
	)
	t.equal("a sign band reading the venue's name", plan.texts[#plan.texts].text, "AURA ARCADE")
	local band = Plan.Facade
	local bandTop, bandBottom = band.bandY + band.bandHeight / 2 + 0.25, band.bandY - band.bandHeight / 2 - 0.25
	t.check("a lobby player sees the whole name: the band is under the lobby ceiling", bandTop < layout.ceilingY.Lobby)
	t.check("the band is above the tunnel's mouth", bandBottom >= layout.gates.Arcade.top)

	-- Sightline from spawn to the main screen (section 12) against every plan part and mesh ------------------------------------------
	local eye = { layout.spawn.x, 5, layout.spawn.z }
	local target = { layout.hooks.screen.center.x, layout.hooks.screen.center.y, layout.hooks.screen.center.z + 1 }
	local function segmentHitsBox(a: any, b: any, lo3: any, hi3: any): boolean
		local t0, t1 = 0, 1
		for i = 1, 3 do
			local d = b[i] - a[i]
			if math.abs(d) < 1e-9 then
				if a[i] < lo3[i] or a[i] > hi3[i] then
					return false
				end
			else
				local ta, tb = (lo3[i] - a[i]) / d, (hi3[i] - a[i]) / d
				if ta > tb then
					ta, tb = tb, ta
				end
				t0, t1 = math.max(t0, ta), math.min(t1, tb)
				if t0 > t1 then
					return false
				end
			end
		end
		return true
	end
	local blocking = {}
	for _, p in plan.parts do
		local a, b = boxAabbOf(p)
		if segmentHitsBox(eye, target, a, b) then
			table.insert(blocking, p.name)
		end
	end
	t.equal("no planned part crosses the line from spawn to the main screen", table.concat(blocking, ", "), "")
	-- and the joystick (a 24 x 28 box at its landmark) is off it too
	local jl, jh = { stick.x - 12, 0, stick.z - 12 }, { stick.x + 12, 28, stick.z + 12 }
	t.check("the giant joystick is off the spawn's line to the main screen", not segmentHitsBox(eye, target, jl, jh))

	-- The dresser -------------------------------------------------------------------------------------------------------------------------
	local function fakeTemplate(name: string, partNames: { string }, size: any): any
		local model = roblox.Instance.new("Model")
		model.Name = name
		for i, partName in partNames do
			local part = roblox.Instance.new("MeshPart")
			part.Name = partName
			part.TextureID = "rbxassetid://1"
			part.Size = roblox.Vector3.new(size[1], size[2] / #partNames, size[3])
			part.CFrame = roblox.CFrame.new(0, (i - 0.5) * size[2] / #partNames, 0)
			part.Parent = model
		end
		return model
	end
	local kit = {
		Bench = fakeTemplate("Bench", { "cushion_geom", "frame_geom", "glow strip_geom" }, { 3.6, 2.4, 1.7 }),
		Bin = fakeTemplate("Bin", { "barrel_geom", "lid_geom", "stripe_geom" }, { 2, 2.5, 2 }),
		GiantJoystick2 = fakeTemplate("GiantJoystick2", { "ball", "shaft", "boot", "base plate", "buttons", "neon ring" }, { 12, 14, 12 }),
	}
	-- the floor pockets' meshes: as many parts as the plan counts for each
	local floorTemplates = {}
	for name, tpl in Floor.Templates do
		local names = {}
		for i = 1, tpl.parts do
			table.insert(names, "part" .. i)
		end
		kit[name] = fakeTemplate(name, names, { tpl.w, tpl.h, tpl.d })
	end
	for _, m in live.meshes do
		if Floor.Templates[m.template] and m.template ~= "Bin" then -- Bin is one of the three the dresser always knew
			floorTemplates[m.template] = true
		end
	end
	local floorTemplateCount = 0
	for _ in floorTemplates do
		floorTemplateCount += 1
	end
	local function lookup(name: string): any
		return kit[name]
	end
	local ctx = { off = OFFSET, layout = layout, staged = true }
	local bare = Dress.dress(root, ctx, function()
		return nil
	end)
	local madeOfParts = 0
	for _, p in live.parts do
		madeOfParts += if p.tri then 2 else 1 -- a triangle is two wedges
	end
	t.equal("without the kit the part-made pieces still build", bare.parts, madeOfParts)
	t.equal("and the three meshes and the floor pockets' templates are named as missing", #bare.missing, 3 + floorTemplateCount)
	local result = Dress.dress(root, ctx, lookup)
	t.equal("no template is missing", #result.missing, 0)
	t.equal("the dresser builds exactly the planned parts", result.parts, Plan.partCount(live))
	t.equal("and exactly the planned lights", result.lights, Plan.lightCount(live))
	local dressModel = root.Arcade:FindFirstChild("ArcadeDress")
	t.check("the dressing is one Model called ArcadeDress in the Arcade folder", dressModel ~= nil and dressModel.ClassName == "Model")
	local count = 0
	for _, c in root.Arcade:GetChildren() do
		if c.Name == "ArcadeDress" then
			count += 1
		end
	end
	t.equal("a second dress replaces the first", count, 1)
	t.check("the Arcade stays at 1,900 parts or fewer", countParts(root.Arcade, true) <= Plan.PartBudget)
	local lights = 0
	for _, d in root.Arcade:GetDescendants() do
		if d:IsA("Light") and not d:FindFirstAncestor("MogArena_Staged") then
			lights += 1
		end
	end
	t.equal("eight lights in the Arcade outside the arena", lights, 8)
	t.equal("every hook of the layout is still there", table.concat(VenueV2.missing(root), ", "), "")
	local solid, moving = 0, 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("BasePart") then
			if d.CanCollide then
				solid += 1
			end
			if d.CanQuery or not d.Anchored then
				moving += 1
			end
		end
	end
	-- the pockets' big pieces collide too (a collision box; CanQuery stays off, checked below)
	local floorSolid = 0
	for _, m in live.meshes do
		if m.collide then
			floorSolid += Plan.MeshParts[m.template]
		end
	end
	t.equal("only the joystick's two colliders and the pockets' big pieces collide", solid, 2 + floorSolid)
	t.equal("nothing is queried or unanchored", moving, 0)
	local labels = 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("TextLabel") then
			t.check("every label's text is upper case", d.Text == string.upper(d.Text))
			if d.Name == "Text" then
				labels += 1
			end
		end
	end
	t.equal("fourteen sign labels and one facade label (each has a shadow label under it)", labels, #live.blades * 2 + 1)
	-- The bulbs: every one has its index, each sign is a tagged Model (a CutoverTag while staged), and the pattern has room to chase
	local bulbParts, models = 0, 0
	for _, m in dressModel:GetChildren() do
		if string.sub(m.Name, 1, 6) == "Blade_" then
			models += 1
			t.equal(m.Name .. " waits for its tag until the cutover", m:GetAttribute("CutoverTag"), Config.ArcadeSigns.Tag)
			local n = 0
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d:GetAttribute("BulbIdx") then
					n += 1
				end
			end
			t.check(m.Name .. " has at least 12 bulbs with an index", n >= 12)
			bulbParts += n
		end
	end
	t.equal("six sign models", models, 6)
	local planned = 0
	for _, b in live.blades do
		planned += b.bulbs
	end
	t.equal("every planned bulb is built with its index", bulbParts, planned)
	local band = root.Zones.BO_Arcade:FindFirstChild("Landmark_FacadeMarquee")
	t.check("the facade's blockout band is dark", band ~= nil and band.Color.R < 0.2)
	local stickBox = root.Zones.BO_EntrancePlaza:FindFirstChild("Landmark_Joystick")
	t.check("the blockout joystick goes invisible but keeps its collision", stickBox ~= nil and stickBox.Transparency == 1 and stickBox.CanCollide)

	local function stationOf(root2: any, gameType: string): any
		for _, d in root2:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("GameType") == gameType then
				return d
			end
		end
		return nil
	end
	-- Cabinets and racers: one shell for a cabinet, two rigs side by side for the 16-wide racing station ---------------------------------------
	local dressKit = {
		CabinetUpright = fakeTemplate("CabinetUpright", { "body", "marquee", "screen bezel" }, { 4, 7.4, 4.5 }),
		CabinetWide = fakeTemplate("CabinetWide", { "body", "marquee", "screen bezel" }, { 3.9, 8.4, 4.5 }),
		RacingRig = fakeTemplate("RacingRig", { "body", "marquee", "seats" }, { 5.2, 9, 5.6 }),
	}
	local function dressLookup(name: string): any
		return dressKit[name]
	end
	local snake = stationOf(root, "Snake")
	local racer = stationOf(root, "MountainRacers")
	t.check("the blockout has a Snake cabinet and a racing station", snake ~= nil and racer ~= nil)
	if snake and racer then
		local shell = VenueKit.dress(snake, "Snake", roblox.Color3.new(1, 1, 1), 1, 0, dressLookup)
		t.check("a cabinet is dressed", shell ~= nil and shell.Name == "Shell" and shell:GetAttribute("Look") == "CabinetUpright")
		t.check("a cabinet has no second shell", snake:FindFirstChild("Shell2") == nil)
		local body = snake.Body
		local lo, hi = VenueKit.extents(shell, body.CFrame)
		t.check(
			("a cabinet's shell is no wider than its Body by more than 0.5 (%.2f over)"):format(hi.X - lo.X - body.Size.X),
			hi.X - lo.X - body.Size.X <= 0.5 + 1e-6
		)
		local rig = VenueKit.dress(racer, "MountainRacers", roblox.Color3.new(1, 1, 1), 1, 0, dressLookup)
		local second = racer:FindFirstChild("Shell2")
		t.check("a racing station gets two rigs", rig ~= nil and rig.Name == "Shell" and second ~= nil and second:GetAttribute("Look") == "RacingRig")
		local rb = racer.Body
		local a1, b1 = VenueKit.extents(rig, rb.CFrame)
		local a2, b2 = VenueKit.extents(second, rb.CFrame)
		t.check("the two rigs do not overlap", b1.X <= a2.X + 1e-6 or b2.X <= a1.X + 1e-6)
		t.check(
			"together they are inside the Body's width plus 0.5",
			math.max(b1.X, b2.X) - math.min(a1.X, a2.X) <= rb.Size.X + 0.5 + 1e-6 and math.min(a1.X, a2.X) >= -rb.Size.X / 2 - 0.25
		)
		t.check("each rig is on its own side of the Body's centre", (a1.X + b1.X) * (a2.X + b2.X) < 0)
		-- a second dress replaces both rigs, never adds to them
		VenueKit.dress(racer, "MountainRacers", roblox.Color3.new(1, 1, 1), 1, 0, dressLookup)
		local shellsNow = 0
		for _, c in racer:GetChildren() do
			if string.sub(c.Name, 1, 5) == "Shell" then
				shellsNow += 1
			end
		end
		t.equal("dressing again leaves two rigs", shellsNow, 2)
		t.check("a missing template leaves the station alone", VenueKit.dress(snake, "NotAGame", roblox.Color3.new(1, 1, 1), 1, 0, dressLookup) == nil)
	end

	-- Hoop machines and air hockey tables: visual skins that keep the builder's parts -----------------------------------------------------
	local skinKit = {
		HoopMachine = fakeTemplate("HoopMachine", { "body", "marquee", "net cage" }, { 5.3, 10, 6.8 }),
		AirHockey = fakeTemplate("AirHockey", { "table body", "legs", "paddles" }, { 3.9, 4, 5.2 }),
	}
	local function skinLookup(name: string): any
		return skinKit[name]
	end
	for _, gameType in { "BasketToss", "SpellVolley" } do
		local st = stationOf(root, gameType)
		t.check(gameType .. " has a station in the blockout", st ~= nil)
		if st then
			local before = {}
			for _, d in st:GetChildren() do
				if d:IsA("BasePart") then
					table.insert(before, { part = d, size = d.Size, cf = d.CFrame, collide = d.CanCollide })
				end
			end
			local shell = VenueKit.skin(st, gameType, roblox.Color3.new(1, 1, 1), skinLookup)
			t.check(gameType .. " is skinned", shell ~= nil and shell:GetAttribute("Look") ~= nil)
			local same = true
			for _, b in before do
				same = same and b.part.Size == b.size and b.part.CFrame == b.cf and b.part.CanCollide == b.collide
			end
			t.check(gameType .. " keeps every part's size, place and collision", same)
			local shells = 0
			for _, d in st:GetChildren() do
				if d.Name == "Shell" then
					shells += 1
				end
			end
			t.equal(
				gameType .. " has exactly one shell (a second skin replaces the first)",
				shells + (if VenueKit.skin(st, gameType, roblox.Color3.new(1, 1, 1), skinLookup) then 0 else 100),
				1
			)
			t.check(gameType .. " without its template is left alone", VenueKit.skin(st, gameType, roblox.Color3.new(1, 1, 1), function()
				return nil
			end) == nil)
		end
	end
end
