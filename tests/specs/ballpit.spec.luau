-- The Party Room's ball pit (card ball-pit, R-0045): the layout entry and its room, the pit's geometry and wading rules, the part
-- budget and palette, the idempotent build, the visit counter, and "free play" (no tickets, no remote, no prompt); then P2: landings,
-- the splash, the balls' hops and the 24-character, 60-second crowd throttle simulation.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Plan = t.load("src/shared/BallPitPlan.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local VenuePalette = t.load("src/shared/VenuePalette.luau")
	local AnalyticsEvents = t.load("src/server/AnalyticsEvents.luau")
	local Build = t.load("src/server/BallPitBuild.luau")

	Config.BallPit.Enabled = true -- R-0075: the pit ships off; this spec tests it with its switch on (venue-removals.spec tests the off state)
	local cfg = Config.BallPit
	local layout = VenueLayout.get("redesign")
	local entry = layout.ballPit
	local g = Plan.geometry(entry, cfg)

	-- The layout entry and its room ------------------------------------------------------------------------------------------
	t.test("the entry is the approved spot", function()
		t.check("the redesign layout has a ballPit entry", entry ~= nil)
		t.check("the current layout has none", VenueLayout.get("current").ballPit == nil)
		t.equal("centre x", entry.x, 200)
		t.equal("centre z", entry.z, -146)
		t.equal("12 studs square", entry.size, 12)
		t.equal("in the Party Room", entry.zone, "PartyRoom")
		t.equal("the Party Room is partyBay", Zones.subFor(entry.zone), "partyBay")
	end)

	local function corners(margin: number)
		local h = g.half + margin
		return { { g.x - h, g.z - h }, { g.x + h, g.z - h }, { g.x + h, g.z + h }, { g.x - h, g.z + h } }
	end

	t.test("the footprint and its lanes lie inside the Party Room", function()
		local room = layout.zones[entry.zone]
		for i, p in corners(0) do
			t.check(
				("outer corner %d is inside the room"):format(i),
				VenueLayout.inPolygon(room, p[1], p[2]) and VenueLayout.distanceToBoundary(room, p[1], p[2]) > 4
			)
		end
		for i, p in corners(4) do
			t.check(("lane corner %d (4 studs out) is inside the room"):format(i), VenueLayout.inPolygon(room, p[1], p[2]))
		end
		for _, target in entry.walkTargets do
			t.check(target.name .. " stands in the Party Room", VenueLayout.inPolygon(room, target.at[1], target.at[2]))
			t.check(target.name .. " is outside the pit", not Plan.inOuter(g, target.at[1], target.at[2], 1))
		end
		t.equal("four walk targets, one outside each side", #entry.walkTargets, 4)
	end)

	t.test("the footprint overlaps no aisle, station, reserved slot or column", function()
		local outer = corners(0)
		local lanes = corners(4) -- the 4-stud lane the card asks for on every side that is not an aisle
		for _, poly in VenueLayout.aislePolygons(layout) do
			t.check(poly.name .. " does not cross the pit", not VenueLayout.convexOverlap(poly.corners, outer))
		end
		for _, slot in layout.stations do
			t.check(slot.name .. " does not touch the pit", not VenueLayout.slotOverlapsPolygon(layout, slot, outer))
		end
		for _, slot in layout.reserved do
			t.check("reserved " .. tostring(slot.name) .. " does not touch the pit", not VenueLayout.slotOverlapsPolygon(layout, slot, outer))
		end
		for _, column in layout.columns do
			t.check(column.name .. " is not in the pit", not Plan.inOuter(g, column.x, column.z, column.size))
		end
		-- 4 studs of walking room to every station front: the three sides that are not the aisle (north, south, east)
		local sides = {
			North = { { g.x - g.half, g.z - g.half - 4 }, { g.x + g.half, g.z - g.half - 4 }, { g.x + g.half, g.z - g.half }, { g.x - g.half, g.z - g.half } },
			South = { { g.x - g.half, g.z + g.half }, { g.x + g.half, g.z + g.half }, { g.x + g.half, g.z + g.half + 4 }, { g.x - g.half, g.z + g.half + 4 } },
			East = { { g.x + g.half, g.z - g.half }, { g.x + g.half + 4, g.z - g.half }, { g.x + g.half + 4, g.z + g.half }, { g.x + g.half, g.z + g.half } },
		}
		for side, lane in sides do
			for _, slot in layout.stations do
				t.check(("the %s lane has no station (%s)"):format(side, slot.name), not VenueLayout.slotOverlapsPolygon(layout, slot, lane))
			end
		end
		t.equal("lane polygons built", #lanes, 4)
	end)

	-- Geometry and wading ----------------------------------------------------------------------------------------------------
	t.test("the geometry", function()
		t.equal("outer half", g.half, 6)
		t.equal("inner half is a kerb narrower", g.innerHalf, 5)
		t.equal("the deep zone is 7 x 7", g.deepHalf * 2, 7)
		t.check("the centre is inside", Plan.inInner(g, g.x, g.z))
		t.check("the kerb is not inner", not Plan.inInner(g, g.x + 5.5, g.z))
		t.check("the kerb is inside the outer square", Plan.inOuter(g, g.x + 5.5, g.z))
		t.check("beyond the kerb is outside", not Plan.inOuter(g, g.x + 6.5, g.z))
		t.check("a margin grows the outer square", Plan.inOuter(g, g.x + 6.5, g.z, 1))
	end)

	t.test("sink and speed", function()
		t.near("no sink at the inner face", Plan.sinkAt(g, g.x + g.innerHalf, g.z), 0, 1e-9)
		t.near("no sink on the kerb", Plan.sinkAt(g, g.x + 5.5, g.z), 0, 1e-9)
		t.near("full sink from the shallow band in", Plan.sinkAt(g, g.x + g.deepHalf, g.z), cfg.SinkDepth, 1e-9)
		t.near("full sink at the centre", Plan.sinkAt(g, g.x, g.z), cfg.SinkDepth, 1e-9)
		local last = -1
		for i = 0, 30 do
			local x = g.x + g.innerHalf - cfg.ShallowBand * i / 30
			local s = Plan.sinkAt(g, x, g.z)
			t.check(("the sink never shrinks going in (step %d)"):format(i), s >= last - 1e-12 and s <= cfg.SinkDepth + 1e-12)
			t.check(("a step of 0.05 stud never lurches by more than 0.12 stud (step %d)"):format(i), i == 0 or s - last < 0.12)
			last = s
		end
		t.equal("wade speed inside", Plan.speedAt(g, g.x, g.z), cfg.WadeSpeedMultiplier)
		t.equal("normal speed on the kerb", Plan.speedAt(g, g.x + 5.5, g.z), 1)
		t.equal("normal speed outside", Plan.speedAt(g, g.x + 9, g.z), 1)
		t.equal("the wade is 0.75", cfg.WadeSpeedMultiplier, 0.75)
		-- the avatar is never sunk below MinHipHeight, and never raised
		t.equal("a normal R15 hip height of 2 sinks to 0.5 floor at most", Plan.hipFor(2, cfg.SinkDepth), 0.5)
		t.near("a small sink lowers by that much", Plan.hipFor(2, 0.4), 1.6, 1e-9)
		t.equal("an avatar already lower than the floor is not raised", Plan.hipFor(0.2, cfg.SinkDepth), 0.2)
		t.equal("no sink leaves the height alone", Plan.hipFor(2, 0), 2)
	end)

	t.test("restore triggers", function()
		local function wade(extra: any)
			local input = { x = g.x, z = g.z, r15 = true, sitting = false, inGame = false, alive = true, moved = 0 }
			for k, v in extra do
				input[k] = v
			end
			return Plan.wade(g, input, cfg)
		end
		local inside = wade({})
		t.equal("inside the pit an R15 avatar sinks fully", inside.sink, cfg.SinkDepth)
		t.equal("inside the pit it wades", inside.speed, cfg.WadeSpeedMultiplier)
		t.check("walking in does not restore at once", not inside.instant)
		local r6 = wade({ r15 = false })
		t.equal("an R6 avatar does not sink", r6.sink, 0)
		t.equal("an R6 avatar still wades", r6.speed, cfg.WadeSpeedMultiplier)
		for name, extra in
			{ sitting = { sitting = true }, inGame = { inGame = true }, dead = { alive = false }, teleport = { moved = cfg.RestoreTeleportStuds } }
		do
			local w = wade(extra)
			t.check(name .. " restores height and speed at once", w.instant and w.sink == 0 and w.speed == 1)
		end
		local outside = wade({ x = g.x + 9 })
		t.check("walking out targets no sink and normal speed", outside.sink == 0 and outside.speed == 1 and not outside.instant)
		-- and the tween finishes inside the card's 0.3 s
		local sink = cfg.SinkDepth
		for _ = 1, 18 do -- 18 frames of 1/60 s = 0.3 s
			sink = Plan.stepSink(sink, 0, 1 / 60, cfg)
		end
		t.equal("height is back within 0.3 s of leaving", sink, 0)
		local down = 0
		for _ = 1, 15 do -- 0.25 s
			down = Plan.stepSink(down, cfg.SinkDepth, 1 / 60, cfg)
		end
		t.near("the sink takes SinkTweenSeconds to deepen", down, cfg.SinkDepth, 1e-9)
		t.equal("a step never overshoots", Plan.stepSink(1.5, 1.6, 1, cfg), 1.6)
		-- wading out at 0.75 x walk speed must never leave the avatar sunk more than 0.3 stud below its target (the kerb is 0.9
		-- high: a lag of more than that stalls the step out)
		local speed = Config.Movement.WalkSpeed * cfg.WadeSpeedMultiplier
		local x, current, worst = g.x + g.deepHalf, cfg.SinkDepth, 0
		while x < g.x + g.innerHalf + 1 do
			x += speed / 60
			current = Plan.stepSink(current, Plan.sinkAt(g, x, g.z, cfg), 1 / 60, cfg)
			worst = math.max(worst, current - Plan.sinkAt(g, x, g.z, cfg))
		end
		t.check(("walking out never lags the ramp by more than 0.3 stud (%.2f)"):format(worst), worst <= 0.3)
	end)

	-- The balls' homes (the server builds none) ------------------------------------------------------------------------------
	t.test("loose ball homes", function()
		local homes = Plan.ballHomes(g, cfg)
		t.equal("one per LooseBalls", #homes, cfg.LooseBalls)
		local again = Plan.ballHomes(g, cfg)
		for i, h in homes do
			t.check(("home %d is the same on every client"):format(i), h.x == again[i].x and h.z == again[i].z and h.colour == again[i].colour)
			t.check(
				("home %d is inside the kerb"):format(i),
				Plan.inInner(g, h.x, h.z)
					and math.abs(h.x - g.x) < g.innerHalf - cfg.BallDiameter / 2
					and math.abs(h.z - g.z) < g.innerHalf - cfg.BallDiameter / 2
			)
			t.check(("home %d colour %s is a ball colour"):format(i, h.colour), table.find(cfg.Colours, h.colour) ~= nil)
			for j = 1, i - 1 do
				t.check(("balls %d and %d do not overlap"):format(i, j), math.sqrt((h.x - homes[j].x) ^ 2 + (h.z - homes[j].z) ^ 2) >= cfg.BallDiameter)
			end
		end
		local seen = {}
		for _, h in homes do
			seen[h.colour] = (seen[h.colour] or 0) + 1
		end
		for _, colour in cfg.Colours do
			t.check(colour .. " is used", (seen[colour] or 0) >= 6)
		end
	end)

	-- Parts: budget, palette, kerb, overhead --------------------------------------------------------------------------------
	local ceiling = layout.ceilingY[entry.zone]
	local parts = Plan.parts(g, ceiling, cfg)
	local palette = Zones.paletteFor(entry.zone)

	t.test("the part list", function()
		t.check(("at most %d parts (%d, with the balloon bunch +1)"):format(cfg.MaxParts, #parts), #parts + 1 <= cfg.MaxParts)
		local names = {}
		for _, p in parts do
			t.check(p.name .. " has a unique name", not names[p.name])
			names[p.name] = true
			local token = VenuePalette.color(p.colour)
			t.check(("%s is %s, a palette token"):format(p.name, p.colour), token ~= nil)
			t.check(("%s's colour %s belongs to the Party Room's palette"):format(p.name, p.colour), table.find(palette, p.colour) ~= nil)
			t.check(
				p.name .. " is Fabric, SmoothPlastic or the thin top line in Neon",
				p.material == "Fabric" or p.material == "SmoothPlastic" or (p.material == "Neon" and p.sy <= 0.1 + 1e-9)
			)
			t.check(p.name .. " is not cream, Gold or Cyan", p.colour ~= "Cream" and p.colour ~= "Gold" and p.colour ~= "Cyan")
			t.check(p.name .. " is no taller than the kerb", p.name == "Tether" or p.y + Plan.heightOf(p) / 2 <= cfg.KerbHeight + 1e-9)
			t.check(p.name .. " is no light", p.material ~= "Light")
		end
		t.check("every ball colour is in the Party Room's palette (Lime too, D3)", table.find(palette, "Lime") ~= nil)
		for _, colour in cfg.Colours do
			t.check(colour .. " is a palette token of partyBay", table.find(palette, colour) ~= nil)
		end
		t.equal("the kerb colour is Wall", cfg.KerbColour, "Wall")
		t.equal("the kerb line is Orange, the room's accent", cfg.KerbLineColour, Zones.accentFor(entry.zone))
	end)

	t.test("the kerb is steppable and the bed does not collide", function()
		local top = 0
		for _, p in parts do
			if p.collide then
				top = math.max(top, p.y + Plan.heightOf(p) / 2)
			end
		end
		t.check(("the kerb is %s high or lower (%.2f)"):format(cfg.KerbHeight, top), top <= 1.0 + 1e-9)
		for _, p in parts do
			if p.name == "Bed" then
				t.check("the bed does not collide", p.collide == false)
				t.near("the bed's top is SurfaceY", p.y + p.sy / 2, cfg.SurfaceY, 1e-9)
				t.near("the bed is the inside of the kerb", p.sx, g.innerHalf * 2, 1e-9)
			end
		end
		local kerbs = 0
		for _, p in parts do
			if string.sub(p.name, 1, 4) == "Kerb" and string.sub(p.name, 1, 8) ~= "KerbLine" then
				kerbs += 1
			end
		end
		t.equal("four kerb sides, every one open the whole way (no gate to find)", kerbs, 4)
	end)

	t.test("no two pieces share a plane", function()
		local function box(p)
			return {
				p.x - p.sx / 2,
				p.x + p.sx / 2,
				p.z - (if p.shape == "Cylinder" then p.sy else p.sz) / 2,
				p.z + (if p.shape == "Cylinder" then p.sy else p.sz) / 2,
			}
		end
		for i, a in parts do
			for j = i + 1, #parts do
				local b = parts[j]
				local ba, bb = box(a), box(b)
				local overlaps = ba[1] < bb[2] - 1e-6 and bb[1] < ba[2] - 1e-6 and ba[3] < bb[4] - 1e-6 and bb[3] < ba[4] - 1e-6
				if overlaps and a.shape ~= "Cylinder" and b.shape ~= "Cylinder" then
					local sameTop = math.abs(a.y + a.sy / 2 - (b.y + b.sy / 2)) < 1e-6
					local sameBottom = math.abs(a.y - a.sy / 2 - (b.y - b.sy / 2)) < 1e-6
					t.check(("%s and %s do not share a top or bottom plane"):format(a.name, b.name), not sameTop and not sameBottom)
				end
			end
		end
	end)

	t.test("nothing hangs low over the pit", function()
		local balloon = Plan.balloon(ceiling, cfg)
		t.check(("the balloon bunch's bottom (%.1f) is at %d or higher"):format(balloon.bottom, cfg.SignBottomY), balloon.bottom >= cfg.SignBottomY)
		t.check("it hangs below the ceiling, not through it", balloon.top < ceiling)
		t.check("nothing walkable is low: the door clearance is lower than the bunch", balloon.bottom > Config.Venue.DoorClearance)
		for _, p in parts do
			if p.name == "Tether" then
				t.check("the tether reaches the ceiling", math.abs(p.y + p.sy / 2 - ceiling) < 1e-9)
				t.check("the tether ends where the balloons start", math.abs(p.y - p.sy / 2 - balloon.top) < 1e-9)
			end
		end
	end)

	-- The build: idempotent, tagged, removes the hub ------------------------------------------------------------------------
	t.test("Venue/BallPit is built once", function()
		local venue = roblox.Instance.new("Folder")
		local arcade = roblox.Instance.new("Folder")
		arcade.Name = "Arcade"
		arcade.Parent = venue
		local dress = roblox.Instance.new("Model")
		dress.Name = "ArcadeDress"
		dress.Parent = arcade
		local hub = roblox.Instance.new("Model")
		hub.Name = "Floor_partyHub"
		hub.Parent = dress
		local other = roblox.Instance.new("Model")
		other.Name = "Floor_lounge"
		other.Parent = dress
		-- the pocket's rug and Sit seats live in other groups (ArcadeFloorPlan): by name, PR_Hub_*; another pocket's must stay
		local rugs = roblox.Instance.new("Model")
		rugs.Name = "Floor_Rugs"
		rugs.Parent = dress
		local seats = roblox.Instance.new("Model")
		seats.Name = "Floor_Seats"
		seats.Parent = dress
		for _, spec in
			{ { rugs, "PR_Hub_Rug" }, { rugs, "VA_Lounge_Rug" }, { seats, "PR_Hub_01_Seat" }, { seats, "PR_Hub_04_Seat" }, { seats, "VA_Lounge_01_Seat" } }
		do
			local piece = roblox.Instance.new("Part")
			piece.Name = spec[2]
			piece.Parent = spec[1]
		end

		local model = Build.ensure(venue, function()
			return nil -- no ArcadeKit: no balloons, the rest still builds
		end)
		t.check("the pit is built", model ~= nil and model.Name == "BallPit" and model.Parent == venue)
		t.check("the old hub is gone", dress:FindFirstChild("Floor_partyHub") == nil)
		t.check("another floor group stays", dress:FindFirstChild("Floor_lounge") ~= nil)
		t.check("the hub's rug is gone", rugs:FindFirstChild("PR_Hub_Rug") == nil)
		t.check("the hub's four ghost Sit seats are gone", seats:FindFirstChild("PR_Hub_01_Seat") == nil and seats:FindFirstChild("PR_Hub_04_Seat") == nil)
		t.check("another pocket's rug and seat stay", rugs:FindFirstChild("VA_Lounge_Rug") ~= nil and seats:FindFirstChild("VA_Lounge_01_Seat") ~= nil)
		t.equal("the pit streams in whole", model.ModelStreamingMode, roblox.Enum.ModelStreamingMode.Atomic)
		local count, lights = 0, 0
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				count += 1
			elseif d:IsA("Light") then
				lights += 1
			end
		end
		t.equal("the model holds the plan's parts", count, #parts)
		t.check(("Venue/BallPit has at most %d parts (%d)"):format(cfg.MaxParts, count), count <= cfg.MaxParts)
		t.equal("no light", lights, 0)
		t.equal(
			"a second ensure returns the same model",
			Build.ensure(venue, function()
				return nil
			end),
			model
		)
		local again = 0
		for _, d in venue:FindFirstChild("BallPit"):GetDescendants() do
			if d:IsA("BasePart") then
				again += 1
			end
		end
		t.equal("a second ensure adds nothing", again, count)
		local pits = 0
		for _, child in venue:GetChildren() do
			if child.Name == "BallPit" then
				pits += 1
			end
		end
		t.equal("there is one pit", pits, 1)
		-- the parts stand where the plan says, inside the footprint
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Tether" then
				local p = d.CFrame.Position
				t.check(d.Name .. " is inside the footprint", math.abs(p.X - g.x) <= g.half + 0.001 and math.abs(p.Z - g.z) <= g.half + 0.001)
			end
		end
	end)

	t.test("the removal switch builds nothing", function()
		local venue = roblox.Instance.new("Folder")
		cfg.Enabled = false
		local ok, result = pcall(Build.ensure, venue)
		cfg.Enabled = true
		t.check("ensure did not error", ok)
		t.check("no pit when Enabled is false", result == nil and venue:FindFirstChild("BallPit") == nil)
	end)

	-- Visits (the server's only job) -----------------------------------------------------------------------------------------
	t.test("visits count once and total the time", function()
		local visit = Plan.newVisit()
		local firsts = 0
		for _ = 1, 300 do -- 10 minutes of 2-second polls
			if visit.step(true, cfg.VisitPollSeconds) then
				firsts += 1
			end
		end
		t.equal("one first visit in 10 minutes", firsts, 1)
		t.equal("600 seconds in the pit", visit.seconds, 600)
		t.check("time outside adds nothing", not visit.step(false, 2) and visit.seconds == 600)
		t.check("coming back is not a new visit", not visit.step(true, 2))
		local never = Plan.newVisit()
		never.step(false, 2)
		t.check("never in: not visited", not never.visited and never.seconds == 0)
	end)

	t.test("the analytics events are in the plan", function()
		local name, value, fields = AnalyticsEvents.custom("BallPitVisit", 1, "under1h")
		t.equal("visit event name", name, "BallPitVisit")
		t.equal("visit value", value, 1)
		t.equal("visit field", fields.CustomField01, "under1h")
		local _, seconds = AnalyticsEvents.custom("BallPitSeconds", 95, "under20m")
		t.equal("seconds are the value", seconds, 95)
		t.throws("a made-up bucket is refused", function()
			AnalyticsEvents.custom("BallPitVisit", 1, "Daniel")
		end, "unlisted")
	end)

	-- P2: landings, the splash, the balls' hops and the crowd throttle -------------------------------------------------------
	local Sim = t.load("src/shared/BallPitSim.luau")
	local GRAVITY = 196.2

	-- A jump of `height` studs sampled at `fps`, as { y } per frame, from standing on the floor and for `tail` seconds after the
	-- landing. Returns the list of heights and the frame delta.
	local function jumpFrames(height: number, fps: number, tail: number)
		local v0 = math.sqrt(2 * GRAVITY * height)
		local frames, dt = {}, 1 / fps
		local time, landed = 0, nil
		while true do
			local y = math.max(0, v0 * time - GRAVITY / 2 * time * time)
			table.insert(frames, y)
			if time > 0 and y == 0 and not landed then
				landed = time
			end
			if landed and time - landed >= tail then
				break
			end
			time += dt
		end
		return frames, dt
	end

	t.test("a landing is one fall of LandSpeed or more that ends inside the kerb", function()
		for _, fps in { 30, 60, 144 } do
			local frames, dt = jumpFrames(7.2, fps, 0.5)
			local tracker = Sim.newTracker(cfg)
			local landings, speed = 0, 0
			for i, y in frames do
				local s = tracker.step(1, true, y, i * dt)
				if s then
					landings += 1
					speed = s
				end
			end
			t.equal(("one landing for a 7.2 stud jump at %d fps"):format(fps), landings, 1)
			t.check(("it lands at about 53 studs/s (%.1f) at %d fps"):format(speed, fps), speed > 40 and speed < 60)
		end
		-- a jump that lands outside the kerb is nobody's splash
		local frames, dt = jumpFrames(7.2, 60, 0.5)
		local outside = Sim.newTracker(cfg)
		local hits = 0
		for i, y in frames do
			if outside.step(1, false, y, i * dt) then
				hits += 1
			end
		end
		t.equal("no landing outside the kerb", hits, 0)
		-- a small hop (3 studs: about 34 studs/s) still splashes, a step-down and the sink ramp do not
		local hop = Sim.newTracker(cfg)
		local hopFrames, hopDt = jumpFrames(1.2, 60, 0.5) -- 21.7 studs/s: over LandSpeed
		local hopHits = 0
		for i, y in hopFrames do
			if hop.step(1, true, y, i * hopDt) then
				hopHits += 1
			end
		end
		t.equal("a 1.2 stud hop lands (21.7 studs/s is over LandSpeed 16)", hopHits, 1)
		local tiny = Sim.newTracker(cfg)
		local tinyFrames, tinyDt = jumpFrames(0.3, 60, 0.5) -- 10.9 studs/s: a curb hop, not a landing
		local tinyHits = 0
		for i, y in tinyFrames do
			if tiny.step(1, true, y, i * tinyDt) then
				tinyHits += 1
			end
		end
		t.equal("a 0.3 stud hop is not a landing", tinyHits, 0)
		local ramp = Sim.newTracker(cfg)
		local rampHits = 0
		for i = 1, 60 do -- sinking 1.6 studs in 0.25 s is about 6.4 studs/s, then standing
			local y = 3 - math.min(1.6, 6.4 * i / 60)
			if ramp.step(1, true, y, i / 60) then
				rampHits += 1
			end
		end
		t.equal("sinking in is not a landing", rampHits, 0)
		local still = Sim.newTracker(cfg)
		local stillHits = 0
		for i = 1, 120 do
			if still.step(1, true, 3, i / 60) then
				stillHits += 1
			end
		end
		t.equal("standing still is not a landing", stillHits, 0)
		-- a character not seen for a while starts afresh: an old peak never makes a later stop a landing
		local stale = Sim.newTracker(cfg)
		stale.step(1, true, 10, 0)
		stale.step(1, true, 9, 1 / 60) -- falling at 60 studs/s
		t.check("no landing while falling", stale.step(1, true, 8, 2 / 60) == nil)
		t.check("a stop after a long gap is no landing", stale.step(1, true, 8, 5) == nil and stale.step(1, true, 8, 5 + 1 / 60) == nil)
		-- two characters at once, same maths: another player's landing is detected exactly like your own
		local both = Sim.newTracker(cfg)
		local mine, theirs = 0, 0
		for i, y in frames do
			if both.step("me", true, y, i * dt) then
				mine += 1
			end
			if both.step("them", true, y, i * dt) then
				theirs += 1
			end
		end
		t.check("every client sees the same landing for any character", mine == 1 and theirs == 1)
	end)

	t.test("the splash scales with the fall", function()
		local small, full = Sim.splashFor(cfg.LandSpeed, cfg), Sim.splashFor(cfg.FullSplashSpeed, cfg)
		t.equal("a landing at LandSpeed makes MinParticles", small.particles, cfg.MinParticles)
		t.equal("a full splash makes ParticlesPerBurst", full.particles, cfg.ParticlesPerBurst)
		t.equal("beyond the full speed nothing grows", Sim.splashFor(200, cfg).particles, cfg.ParticlesPerBurst)
		t.near("a full splash lifts the balls BounceHeight", full.bounce, cfg.BounceHeight, 1e-9)
		t.check("a small landing hops lower", small.bounce < full.bounce)
		t.check("and is quieter", small.volume < full.volume and full.volume <= cfg.Volume)
		local last = 0
		for speed = cfg.LandSpeed, 70 do
			local p = Sim.splashFor(speed, cfg).particles
			t.check(
				("%d studs/s: %d particles, at least the last and within the cap"):format(speed, p),
				p >= last and p <= cfg.ParticlesPerBurst and p >= cfg.MinParticles
			)
			last = p
		end
	end)

	t.test("every ball near a landing hops, and every ball is home by SettleSeconds + 0.1", function()
		local homes = Plan.ballHomes(g, cfg)
		for _, at in { { g.x, g.z }, { g.x + 4, g.z - 4 }, { g.x - 4.9, g.z + 4.9 } } do
			local balls = Sim.newBalls(homes)
			local near = 0
			for _, h in homes do
				if math.sqrt((h.x - at[1]) ^ 2 + (h.z - at[2]) ^ 2) <= cfg.SplashRadius then
					near += 1
				end
			end
			t.equal("every ball within SplashRadius is moved", Sim.splash(balls, at[1], at[2], cfg.BounceHeight, 10, cfg), near)
			t.check("some balls are near any landing in the pit", near > 0)
			local highest = 0
			local moving = 0
			for step = 0, 120 do -- 2 s at 60 fps
				local now = 10 + step / 60
				moving = Sim.step(balls, now, cfg)
				for i, ball in balls do
					local d = math.sqrt((homes[i].x - at[1]) ^ 2 + (homes[i].z - at[2]) ^ 2)
					t.check("a ball past SplashRadius never moves", d <= cfg.SplashRadius or ball.offset == 0)
					t.check("a hop is never below the bed", ball.offset >= 0)
					highest = math.max(highest, ball.offset)
				end
				if now >= 10 + cfg.SettleSeconds + 0.1 then
					t.equal(("every ball is back home at %.2f s"):format(now - 10), moving, 0)
					for _, ball in balls do
						t.check("at rest, offset 0, no hop pending", ball.offset == 0 and ball.t0 == nil)
					end
				end
			end
			t.check(("no ball rises past BounceHeight (%.2f)"):format(highest), highest <= cfg.BounceHeight + 1e-9)
			t.check("the nearest ball does rise", highest > cfg.BounceHeight * 0.5)
		end
		-- the hop is two damped arcs and is exactly zero at its ends
		t.equal("hop at age 0", Sim.bounceOffset(0, 2, cfg), 0)
		t.equal("hop at SettleSeconds", Sim.bounceOffset(cfg.SettleSeconds, 2, cfg), 0)
		t.near("the first arc peaks at the ball's peak", Sim.bounceOffset(cfg.SettleSeconds * 0.275, 2, cfg), 2, 1e-9)
		-- a second landing on a hopping ball restarts it only if it is higher than what is left
		local balls = Sim.newBalls({ { x = g.x, y = 1, z = g.z, colour = "Orange", index = 1 } })
		Sim.splash(balls, g.x, g.z, cfg.BounceHeight, 0, cfg)
		local before = balls[1].t0
		t.equal("a weaker landing mid-hop leaves it", Sim.splash(balls, g.x, g.z, 0.2, 0.1, cfg), 0)
		t.equal("and does not restart it", balls[1].t0, before)
		t.equal("a stronger one restarts it", Sim.splash(balls, g.x, g.z, cfg.BounceHeight, cfg.SettleSeconds * 0.5 + 0.01, cfg), 1)
	end)

	t.test("one landing, one burst, one sound", function()
		local throttle = Sim.newThrottle(cfg)
		local r = throttle.request("a", 0, 12, true, true)
		t.check("a lone landing bursts once and sounds once", r.burst and r.sound and r.particles == 12)
		t.check("the same character again too soon: no second burst or sound", not throttle.request("a", cfg.CharacterCooldown - 0.01, 12, true, true).burst)
		t.check("after the cooldown it splashes again", throttle.request("a", cfg.CharacterCooldown + 0.01, 12, true, true).burst)
		local other = Sim.newThrottle(cfg)
		local sounds = 0
		local bursts = 0
		for i = 1, 6 do
			local result = other.request("c" .. i, 0, 12, true, true)
			bursts += if result.burst then 1 else 0
			sounds += if result.sound then 1 else 0
		end
		t.equal("six characters in one instant make MaxBurstsPerSecond bursts", bursts, cfg.MaxBurstsPerSecond)
		t.equal("and MaxSoundsPerSecond sounds", sounds, cfg.MaxSoundsPerSecond)
		t.check("a landing out of sight bursts nothing", not Sim.newThrottle(cfg).request("a", 0, 12, false, false).burst)
		local seen = Sim.newThrottle(cfg).request("a", 0, 12, true, false)
		t.check("a landing in sight but out of earshot bursts without a sound", seen.burst and not seen.sound)
		t.equal("the reach of a landing next to you", Sim.reach(0, cfg).gain, 1)
		t.check(
			"past HearRadius it is silent, past FarRadius unseen",
			not Sim.reach(cfg.HearRadius + 1, cfg).audible and not Sim.reach(cfg.FarRadius + 1, cfg).visible
		)
		t.check("the sound fades with distance", Sim.reach(10, cfg).gain > Sim.reach(40, cfg).gain)
		t.equal("beyond FarRadius the balls step at FarUpdateHz", Sim.updateInterval(cfg.FarRadius + 1, cfg), 1 / cfg.FarUpdateHz)
		t.equal("near the pit every frame", Sim.updateInterval(10, cfg), 0)
	end)

	t.test("24 characters landing every second for 60 seconds stay inside the throttle", function()
		local count, seconds, dt = cfg.StormPlayers, 60, 1 / 60
		t.equal("a crowd of 24", count, 24)
		local throttle = Sim.newThrottle(cfg)
		local burstTimes, soundTimes = {}, {}
		local perChar: { [number]: { number } } = {}
		local landings: { [number]: number } = {}
		local maxLive = 0
		local previous = 0
		local steps = seconds * 60
		for step = 1, steps do
			local now = step * dt
			for index = 1, count do
				if Sim.stormDue(index, count, previous, now, 1) then
					landings[index] = (landings[index] or 0) + 1
					local fx = Sim.splashFor(cfg.FullSplashSpeed + 3, cfg)
					local r = throttle.request(index, now, fx.particles, true, true)
					if r.burst then
						table.insert(burstTimes, now)
						perChar[index] = perChar[index] or {}
						table.insert(perChar[index], now)
					end
					if r.sound then
						table.insert(soundTimes, now)
					end
					maxLive = math.max(maxLive, throttle.liveParticles(now))
				end
			end
			previous = now
		end
		for index = 1, count do
			t.check(
				("lander %d landed once a second (%d)"):format(index, landings[index] or 0),
				(landings[index] or 0) >= seconds - 1 and (landings[index] or 0) <= seconds
			)
		end
		local function maxInWindow(times: { number }): number
			local best, low = 0, 1
			for high = 1, #times do
				while times[high] - times[low] >= 1 do
					low += 1
				end
				best = math.max(best, high - low + 1)
			end
			return best
		end
		t.check(
			("at most %d bursts in any second (%d)"):format(cfg.MaxBurstsPerSecond, maxInWindow(burstTimes)),
			maxInWindow(burstTimes) <= cfg.MaxBurstsPerSecond
		)
		t.check(
			("at most %d sounds in any second (%d)"):format(cfg.MaxSoundsPerSecond, maxInWindow(soundTimes)),
			maxInWindow(soundTimes) <= cfg.MaxSoundsPerSecond
		)
		t.check("nothing flashes faster than 3 a second", maxInWindow(burstTimes) <= 3)
		for index, times in perChar do
			for i = 2, #times do
				t.check(
					("lander %d: bursts are %.1f s apart or more"):format(index, cfg.CharacterCooldown),
					times[i] - times[i - 1] >= cfg.CharacterCooldown - 1e-9
				)
			end
		end
		t.check(("never more than 48 live particles (%d)"):format(maxLive), maxLive <= 48 and maxLive <= cfg.MaxLiveParticles)
		t.check(("the storm still looks alive: %d bursts in %d s"):format(#burstTimes, seconds), #burstTimes >= seconds * 2)
		t.check("the sounds keep up with the bursts' limit", #soundTimes >= seconds * 2 and #soundTimes <= #burstTimes)
	end)

	t.test("the effects are plain and the sound already exists", function()
		t.check("a burst never outlives a second", cfg.ParticleLifetime <= 1)
		t.check("three full bursts fit under the live cap", cfg.MaxBurstsPerSecond * cfg.ParticlesPerBurst <= cfg.MaxLiveParticles)
		t.check("MinParticles is under ParticlesPerBurst", cfg.MinParticles < cfg.ParticlesPerBurst)
		local sfx = fs.readFile("src/client/Sfx.luau")
		t.check(("Sfx has the sound %s the pit plays"):format(cfg.SoundName), string.find(sfx, "\n\t" .. cfg.SoundName .. " = ", 1, true) ~= nil)
		t.check("the sound is played through Sfx.play", string.find(fs.readFile("src/client/BallPit.luau"), "Sfx.play(cfg.SoundName", 1, true) ~= nil)
		local client = fs.readFile("src/client/BallPit.luau")
		t.check(
			"no light and no Neon in the effects",
			not string.find(client, 'Instance.new("PointLight")', 1, true)
				and not string.find(client, 'Instance.new("SpotLight")', 1, true)
				and not string.find(client, 'Instance.new("SurfaceLight")', 1, true)
				and not string.find(client, "Material.Neon", 1, true)
				and string.find(client, "LightEmission = 0", 1, true) ~= nil
		)
		t.check("one ParticleEmitter", select(2, string.gsub(client, 'Instance.new%("ParticleEmitter"%)', "")) == 1)
		t.check("no camera shake", not string.find(client, "CameraOffset", 1, true) and not string.find(client, "Shake", 1, true))
		t.check("the storm hook is Studio only", string.find(client, 'RunService:IsStudio() and workspace:GetAttribute("BallPitStorm")', 1, true) ~= nil)
	end)

	-- Free play: no tickets, no remote, no prompt ----------------------------------------------------------------------------
	t.test("free play", function()
		local files = {
			"src/shared/BallPitPlan.luau",
			"src/server/BallPitBuild.luau",
			"src/server/BallPitService.luau",
			"src/client/BallPit.luau",
		}
		for _, path in files do
			local source = fs.readFile(path)
			for _, word in
				{
					"addTickets",
					"DataService",
					"TicketService",
					"ProximityPrompt",
					"FireServer",
					"FireClient",
					"InvokeServer",
					"OnServerEvent",
					"Net.",
					"ProcessReceipt",
					"Robux",
					"QuestService",
					"Catalog",
				}
			do
				t.check(("%s never mentions %s"):format(path, word), not string.find(source, word, 1, true))
			end
		end
		local net = fs.readFile("src/shared/Net.luau")
		t.check("no remote is named for the pit", not string.find(net, "BallPit", 1, true))
		for name in t.load("src/shared/Net.luau").Events do
			t.check(("remote %s is not a pit remote"):format(name), not string.find(string.lower(name), "pit", 1, true))
		end
		t.check(
			"the server's pit parts make no GUI, so venue_guis is unchanged",
			not string.find(fs.readFile("src/server/BallPitBuild.luau"), "SurfaceGui", 1, true)
		)
	end)
end
