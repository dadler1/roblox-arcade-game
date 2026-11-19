--!nonstrict
-- The bumper rink's plan (src/shared/BumperRinkPlan.luau, card bumper-cars R-0044, placement Option A): the geometry sits inside the
-- Sky Climb zone of VenueLayout, keeps the west-wing lanes and the Back Hall walk target reachable (AC16), nothing walkable hangs
-- below the door clearance (AC17), the parts, lights and budgets add up (AC18), the colours are VenuePalette tokens (AC15), the
-- keep-out is high enough that avatars stay off the floor (AC5) and every bay has what AC1 needs.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

-- The tower's part count that the card says the rink replaces (docs/cards/bumper-cars.md, budget table): phase P0 removes it.
local TOWER_PARTS = 85
local AVATAR_RADIUS = 1.5
local CELL = 2

local function inRect(x: number, z: number, r): boolean
	return x >= r.minX and x <= r.maxX and z >= r.minZ and z <= r.maxZ
end

local function overlap(a, b): boolean
	return a.minX < b.maxX and a.maxX > b.minX and a.minZ < b.maxZ and a.maxZ > b.minZ
end

local function laneRect(l)
	return { minX = l.cx - l.w / 2, maxX = l.cx + l.w / 2, minZ = l.cz - l.d / 2, maxZ = l.cz + l.d / 2 }
end

-- Even-odd point in polygon; the layout's points are { x, z } pairs.
local function inPolygon(x: number, z: number, poly): boolean
	local inside = false
	local j = #poly
	for i = 1, #poly do
		local xi, zi, xj, zj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
		if (zi > z) ~= (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi then
			inside = not inside
		end
		j = i
	end
	return inside
end

return function(t)
	t.tag("bumper")

	local Plan = t.load("src/shared/BumperRinkPlan.luau")
	local Rules = t.load("src/shared/BumperRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local cfg = Config.BumperCars
	local layout = t.load("src/shared/VenueLayout.luau").get("redesign")
	local WestWing = t.load("src/shared/WestWingPlan.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")

	-- Geometry -----------------------------------------------------------------------------------------------------------------
	local outer, inner, deck = Plan.Outer, Plan.Inner, Plan.Deck
	t.equal("the inner floor is 44 x 36", (inner.maxX - inner.minX) .. "x" .. (inner.maxZ - inner.minZ), "44x36")
	t.equal("the outer rail is 48 x 40", (outer.maxX - outer.minX) .. "x" .. (outer.maxZ - outer.minZ), "48x40")
	t.equal("the deck is 48 x 10", (deck.maxX - deck.minX) .. "x" .. (deck.maxZ - deck.minZ), "48x10")
	t.check(
		"the rail is as thick as the plan says on every side",
		inner.minX - outer.minX == Plan.Rail.thickness
			and outer.maxX - inner.maxX == Plan.Rail.thickness
			and inner.minZ - outer.minZ == Plan.Rail.thickness
			and outer.maxZ - inner.maxZ == Plan.Rail.thickness
	)
	t.check("the deck runs along the rink's south edge, as wide as the rink", deck.minZ == outer.maxZ and deck.minX == outer.minX and deck.maxX == outer.maxX)
	t.check("the rail's top is above the cars and below the keep-out", Plan.Rail.topY > Plan.Rail.height and Plan.Rail.topY < cfg.KeepOutHeight)

	local zone = layout.zones[Plan.Zone]
	t.check("the plan's zone exists in the layout", zone ~= nil)
	for _, corner in
		{
			{ outer.minX, outer.minZ },
			{ outer.maxX, outer.minZ },
			{ outer.minX, deck.maxZ },
			{ outer.maxX, deck.maxZ },
		}
	do
		t.check(("the rink and deck corner (%d, %d) is inside the %s zone"):format(corner[1], corner[2], Plan.Zone), inPolygon(corner[1], corner[2], zone))
	end
	t.check("the east wall of the Sky atrium (x -40) is 6 or more studs from the rail", -40 - outer.maxX >= 6)
	t.check("the rink leaves the 28-stud open strip to the north wall (z -200)", outer.minZ - -200 >= 28)
	t.check("the truss (top y 20) hangs under the zone's ceiling", 20 < layout.ceilingY[Plan.Zone] and layout.floorY[Plan.Zone] == nil)
	t.check(
		"the plan's room is a Room of the aesthetic map in the same zone",
		Zones.Rooms[Plan.Room] ~= nil and Zones.Rooms[Plan.Room].zone == Plan.Zone and Zones.Rooms[Plan.Room].sub == Plan.Sub
	)

	-- Bays (AC1, AC3, AC7) ---------------------------------------------------------------------------------------------------------
	t.equal("six bays, one per car", #Plan.Bays, cfg.Cars)
	local tints, exits = {}, {}
	for i, bay in Plan.Bays do
		t.equal("bay " .. i .. " has its own index", bay.index, i)
		t.near("bay " .. i .. " is one pitch from the last", bay.x - (if i > 1 then Plan.Bays[i - 1].x else bay.x - Plan.Pitch), Plan.Pitch, 1e-9)
		t.check("bay " .. i .. " post is on the deck", inRect(bay.post.x, bay.post.z, deck))
		t.check("bay " .. i .. " car home is inside the rail and inside the bounds check", Rules.inRink(bay.car.x, bay.car.z, inner, cfg.RinkInset))
		t.check("bay " .. i .. " car home is on the floor", bay.car.y > Plan.FloorY and bay.car.y < Plan.FloorY + 2)
		t.equal("bay " .. i .. " car faces the rink (-Z at yaw 0)", bay.car.yaw, 0)
		t.check("bay " .. i .. " exit is on the deck", inRect(bay.exit.x, bay.exit.z, deck))
		t.check("bay " .. i .. " exit is never over the rink", not Rules.avatarOnRink(bay.exit.x, bay.exit.y, bay.exit.z, Plan))
		t.check(
			"bay " .. i .. " exit is within the prompt's reach of its post",
			math.sqrt((bay.exit.x - bay.post.x) ^ 2 + (bay.exit.z - bay.post.z) ^ 2) <= cfg.PromptDistance
		)
		t.check("bay " .. i .. " exit is its own spot", exits[bay.exit.x .. "," .. bay.exit.z] == nil)
		exits[bay.exit.x .. "," .. bay.exit.z] = true
		t.check(
			"bay " .. i .. " tint is a palette token other than Cyan and Gold",
			Palette.color(bay.tint) ~= nil and bay.tint ~= "Cyan" and bay.tint ~= "Gold"
		)
		t.check("bay " .. i .. " tint is its own", tints[bay.tint] == nil)
		tints[bay.tint] = true
		if i > 1 then
			t.check("bays " .. (i - 1) .. " and " .. i .. " cars do not touch (a puck is 5.6 across)", bay.car.x - Plan.Bays[i - 1].car.x >= 5.6)
		end
	end
	t.equal("the first bay is at x -90 and the last at x -50", Plan.Bays[1].x .. "," .. Plan.Bays[#Plan.Bays].x, "-90,-50")

	-- Avatars (AC5) ----------------------------------------------------------------------------------------------------------------
	t.check("the keep-out is 9 studs or more", cfg.KeepOutHeight >= 9)
	t.check("the keep-out is above a default jump (7.2 studs) from the rail's top", cfg.KeepOutHeight - Plan.Rail.topY >= 0 and cfg.KeepOutHeight > 7.2)
	t.equal(
		"four keep-out panels, one per side",
		(function()
			for _, prop in Plan.Props do
				if prop.id == "KeepOutPanels" then
					return prop.parts
				end
			end
			return 0
		end)(),
		4
	)

	-- Props (AC15, AC16, AC17, AC18) -------------------------------------------------------------------------------------------------
	local sub = Zones.Subs[Plan.Sub]
	local banned = { "cabinet", "claw", "cream", "gold", "ticket", "counter", "score", "timer", "logo", "brand" }
	local ids = {}
	for _, prop in Plan.Props do
		t.check("prop id " .. prop.id .. " is unique", ids[prop.id] == nil)
		ids[prop.id] = true
		t.check(prop.id .. " has a function", type(prop.fn) == "string" and #prop.fn >= 20)
		t.equal(prop.id .. " belongs to the rink's room", prop.room, Plan.Room)
		t.check(
			prop.id .. " colour " .. tostring(prop.color) .. " is a token of the rink's palette",
			table.find(sub.palette, prop.color) ~= nil and Palette.color(prop.color) ~= nil
		)
		t.check(prop.id .. " is not Cyan, Gold or cream", prop.color ~= "Cyan" and prop.color ~= "Gold")
		t.check(prop.id .. " has a footprint or hangs overhead", prop.rect ~= nil or prop.bottomY ~= nil)
		t.check(prop.id .. " has a whole, positive part count", prop.parts >= 1 and prop.parts == math.floor(prop.parts) and prop.lights >= 0)
		local text = string.lower(prop.id .. " " .. prop.fn)
		for _, word in banned do
			t.check(prop.id .. " is not on the must-not list (" .. word .. ")", string.find(text, word, 1, true) == nil)
		end
		if prop.bottomY then
			t.check(prop.id .. " hangs above the door clearance (" .. Config.Venue.DoorClearance .. ")", prop.bottomY >= Config.Venue.DoorClearance)
		end
	end
	for _, tint in Plan.CarTints do
		t.check("car tint " .. tint .. " is in the rink's palette", table.find(sub.palette, tint) ~= nil)
	end
	t.check("the rink's palette puts its identity colour (Lime) first", sub.palette[1] == "Lime" and sub.accent == "Lime")
	t.check(
		"the rink's palette has no Cyan, Gold or cream",
		table.find(sub.palette, "Cyan") == nil and table.find(sub.palette, "Gold") == nil and sub.signTheme == "neon"
	)

	local parts, lights = Plan.totals()
	t.equal("the props add up to the card's 87 parts plus the canopy's four posts and the benches' seats (P3 build)", parts, 97)
	t.check("the parts stay under the cap (120)", parts <= cfg.PartCap)
	t.equal("two lights", lights, 2)
	t.check("the lights stay under the cap", lights <= cfg.LightCap)
	t.equal("no new SurfaceGui (the budget is full)", Plan.Budget.surfaceGuis, 0)
	t.equal("no Beams", Plan.Budget.beams, 0)
	t.equal("one client emitter (the venue holds about 4 of 8)", Plan.Budget.clientEmitters, 1)

	local budgets = serde.decode("json", fs.readFile("tests/adapters/budgets.json"))
	local row
	for _, r in budgets.budgets do
		if type(r) == "table" and r.id == "venue_parts" then
			row = r
		end
	end
	t.check("budgets.json has the venue_parts row", row ~= nil)
	if row then
		t.check(
			("venue parts stay under %d once the tower's %d are retired and the rink's %d are built (now %d)"):format(row.max, TOWER_PARTS, parts, row.baseline),
			row.baseline - TOWER_PARTS + parts <= row.max
		)
	end

	-- No floor prop sits in an exit spot, a bay post's footprint or another prop, apart from the surfaces they stand on.
	local surfaces = { RinkFloor = true, DeckSlab = true, Cars = true, RailStraights = true, RailCorners = true, RailTop = true, KeepOutPanels = true }
	for _, bay in Plan.Bays do
		for _, prop in Plan.Props do
			if prop.rect and not surfaces[prop.id] then
				t.check(("bay %d exit spot is not inside %s"):format(bay.index, prop.id), not inRect(bay.exit.x, bay.exit.z, prop.rect))
			end
		end
	end

	-- Lanes (AC16): every west-wing lane stays clear except the ones this plan supersedes (the retired tower's start).
	local superseded = {}
	for _, id in Plan.SupersededLanes do
		superseded[id] = true
	end
	local lanesChecked = 0
	for _, lane in WestWing.Lanes do
		local lr = laneRect(lane)
		if superseded[lane.id] then
			t.check("superseded lane " .. lane.id .. " is a Sky Climb lane (the tower's)", lane.zone == "SkyClimb")
			t.check("superseded lane " .. lane.id .. " really runs through the rink (else it is not superseded)", overlap(lr, outer) or overlap(lr, deck))
		else
			lanesChecked += 1
			for _, prop in Plan.Props do
				if prop.rect and not (prop.bottomY and prop.bottomY >= Config.Venue.DoorClearance) then
					t.check(("lane %s stays clear of %s"):format(lane.id, prop.id), not overlap(lr, prop.rect))
				end
			end
			t.check(("lane %s stays clear of the rail"):format(lane.id), not overlap(lr, outer))
			t.check(("lane %s stays clear of the deck"):format(lane.id), not overlap(lr, deck))
		end
	end
	-- DoorB, SkyDoor, BackHallDoor and BackHallDoorIn: the lounge, Jam and stage lanes left with R-0026 (2026-11-18), SkyToStart is superseded.
	t.equal("the four lanes of the west wing were checked", lanesChecked, 4)
	local backHallLane
	local skyDoorLane
	for _, lane in WestWing.Lanes do
		if lane.id == "BackHallDoor" then
			backHallLane = laneRect(lane)
		elseif lane.id == "SkyDoor" then
			skyDoorLane = laneRect(lane)
		end
	end
	t.check("the Back Hall door's lane is 4 or more studs from the rail", backHallLane ~= nil and outer.minX - backHallLane.maxX >= 4)
	t.check("the Sky door's lane is 12 studs from the deck", skyDoorLane ~= nil and skyDoorLane.minZ - deck.maxZ >= 12)

	-- Reachability (AC16): a flood fill over the Sky Climb zone at 2-stud cells, the rail and the deck's far side kept out by an
	-- avatar's radius. The Sky door must reach every bay's exit spot and the Back Hall door's outer side.
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in zone do
		x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2])
	end
	local blocked = { minX = outer.minX - AVATAR_RADIUS, maxX = outer.maxX + AVATAR_RADIUS, minZ = outer.minZ - AVATAR_RADIUS, maxZ = outer.maxZ }
	local function walkable(x: number, z: number): boolean
		if not inPolygon(x, z, zone) then
			return false
		end
		return not (x > blocked.minX and x < blocked.maxX and z > blocked.minZ and z < blocked.maxZ)
	end
	local function key(ix: number, iz: number): number
		return ix * 100000 + iz
	end
	local function cellOf(x: number, z: number): (number, number)
		return math.floor((x - x0) / CELL + 0.5), math.floor((z - z0) / CELL + 0.5)
	end
	local function snap(x: number, z: number): (number, number)
		local ix, iz = cellOf(x, z)
		return x0 + ix * CELL, z0 + iz * CELL
	end
	local start = Plan.WalkTargets[1]
	local sx, sz = cellOf(start.x, start.z)
	local seen = { [key(sx, sz)] = true }
	local queue, head = { { sx, sz } }, 1
	while head <= #queue do
		local ix, iz = queue[head][1], queue[head][2]
		head += 1
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = ix + d[1], iz + d[2]
			if not seen[key(nx, nz)] and walkable(x0 + nx * CELL, z0 + nz * CELL) then
				seen[key(nx, nz)] = true
				table.insert(queue, { nx, nz })
			end
		end
	end
	local function reached(x: number, z: number): boolean
		local px, pz = snap(x, z)
		local ix, iz = cellOf(px, pz)
		return seen[key(ix, iz)] == true
	end
	t.check("the flood fill found a real area to walk", #queue > 500)
	for _, target in Plan.WalkTargets do
		t.check("walk target " .. target.name .. " stays reachable round the rink", reached(target.x, target.z))
	end
	for _, bay in Plan.Bays do
		t.check(("bay %d's exit spot is reachable on foot"):format(bay.index), reached(bay.exit.x, bay.exit.z))
		t.check(("bay %d's post is reachable on foot"):format(bay.index), reached(bay.post.x, bay.post.z))
	end
	t.check("the rink itself is not walkable (nobody walks onto the floor)", not reached(-70, -152))
end
