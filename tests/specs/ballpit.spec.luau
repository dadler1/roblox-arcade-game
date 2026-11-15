-- The Party Room's ball pit (card ball-pit, R-0045): the layout entry and its room, the pit's geometry and wading rules, the part
-- budget and palette, the idempotent build, the visit counter, and "free play" (no tickets, no remote, no prompt). Each client's
-- balls, splash and crowd throttle are in the P2 half of this file.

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

		local model = Build.ensure(venue, function()
			return nil -- no ArcadeKit: no balloons, the rest still builds
		end)
		t.check("the pit is built", model ~= nil and model.Name == "BallPit" and model.Parent == venue)
		t.check("the old hub is gone", dress:FindFirstChild("Floor_partyHub") == nil)
		t.check("another floor group stays", dress:FindFirstChild("Floor_lounge") ~= nil)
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
