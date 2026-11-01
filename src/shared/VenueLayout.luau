--!nonstrict
-- The venue's layout as pure data (docs/arcade-redesign.md, stage VR0): the zone
-- rectangles, the main loop and aisles, the aisle nodes the NPC regulars walk,
-- where every station and reserved game slot goes, the arena hooks and the
-- zone-grade rectangles. No instances, no services, no Config, so Lune can test
-- it and the VR1 blockout builder can read the same numbers.
--
-- Two layouts live here:
--   "current"   TODAY's live venue (400 x 320). Only what the code reads from it:
--               the regulars' aisle corners and the Arcade's dark-look bounds.
--               This is what Config.Venue.Layout selects until the VR9 cutover.
--   "redesign"  the 480 x 390 venue with the 280 x 330 Arcade (plan section 1).
--
-- Conventions: north is -z, floor y 0. A rectangle is { x0, x1, z0, z1 }. A
-- station's `cf` is { x, y, z, yaw } with yaw in degrees about Y, exactly as
-- CFrame.Angles(0, yaw, 0): the cabinet's front (the +Z side, where the screen
-- faces and the player sits) points along (sin yaw, cos yaw) in (x, z). Yaw 0
-- faces south (+z), yaw -90 faces west, yaw 90 faces east. VenueLayout.toCFrame
-- makes the CFrame.

local VenueLayout = {}

local EPS = 1e-6
local LEG_MARGIN = 0.1 -- aisle legs are cut a little under the limit so rounding never tips one over

local function rect(x0: number, x1: number, z0: number, z1: number)
	return { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
end

local function r3(n: number): number
	return math.floor(n * 1000 + 0.5) / 1000
end

-- A yaw in degrees brought into -180..180, rounded to a thousandth.
local function yawOf(degrees: number): number
	return r3((degrees + 180) % 360 - 180)
end

local function distance(a: any, b: any): number
	local dx, dz = a[1] - b[1], a[2] - b[2]
	return math.sqrt(dx * dx + dz * dz)
end

-- Shapes and tests ---------------------------------------------------------------------

-- Does an axis-aligned rectangle contain the point?
function VenueLayout.inRect(r: any, x: number, z: number): boolean
	return x >= r.x0 - EPS and x <= r.x1 + EPS and z >= r.z0 - EPS and z <= r.z1 + EPS
end

local function rectPolygon(r: any)
	return { { r.x0, r.z0 }, { r.x1, r.z0 }, { r.x1, r.z1 }, { r.x0, r.z1 } }
end

-- Do two convex polygons ({ {x, z}, ... }) overlap by more than a hair? Touching edges don't count.
local function polygonsOverlap(a: { any }, b: { any }): boolean
	for _, poly in { a, b } do
		for i = 1, #poly do
			local p, q = poly[i], poly[i % #poly + 1]
			local nx, nz = -(q[2] - p[2]), q[1] - p[1] -- an edge normal
			local aMin, aMax, bMin, bMax = math.huge, -math.huge, math.huge, -math.huge
			for _, v in a do
				local d = v[1] * nx + v[2] * nz
				aMin, aMax = math.min(aMin, d), math.max(aMax, d)
			end
			for _, v in b do
				local d = v[1] * nx + v[2] * nz
				bMin, bMax = math.min(bMin, d), math.max(bMax, d)
			end
			local len = math.sqrt(nx * nx + nz * nz)
			if aMax - bMin <= 0.001 * len or bMax - aMin <= 0.001 * len then
				return false -- a gap, or only touching, along this axis
			end
		end
	end
	return true
end

-- The floor rectangle a slot needs, as four { x, z } corners: its width across, and how far it
-- reaches behind and in front of its origin (the front is where the player stands or sits).
function VenueLayout.slotCorners(layout: any, slot: any): { any }
	local fp = layout.footprints[slot.gameType]
	local yaw = math.rad(slot.cf.yaw)
	local s, c = math.sin(yaw), math.cos(yaw)
	local out = {}
	for _, corner in { { -fp.w / 2, -fp.back }, { fp.w / 2, -fp.back }, { fp.w / 2, fp.front }, { -fp.w / 2, fp.front } } do
		local lx, lz = corner[1], corner[2]
		table.insert(out, { slot.cf.x + lx * c + lz * s, slot.cf.z - lx * s + lz * c })
	end
	return out
end

function VenueLayout.slotOverlapsRect(layout: any, slot: any, r: any): boolean
	return polygonsOverlap(VenueLayout.slotCorners(layout, slot), rectPolygon(r))
end

function VenueLayout.slotsOverlap(layout: any, a: any, b: any): boolean
	return polygonsOverlap(VenueLayout.slotCorners(layout, a), VenueLayout.slotCorners(layout, b))
end

-- Is the whole slot inside a rectangle?
function VenueLayout.slotInside(layout: any, slot: any, r: any): boolean
	for _, v in VenueLayout.slotCorners(layout, slot) do
		if not VenueLayout.inRect(r, v[1], v[2]) then
			return false
		end
	end
	return true
end

-- Where Seat1 sits (x, z): `seat` studs in front of the origin.
function VenueLayout.seatPoint(layout: any, slot: any): { number }
	local fp = layout.footprints[slot.gameType]
	local yaw = math.rad(slot.cf.yaw)
	local d = fp.seat or fp.front
	return { slot.cf.x + math.sin(yaw) * d, slot.cf.z + math.cos(yaw) * d }
end

function VenueLayout.toCFrame(cf: any): CFrame
	return CFrame.new(cf.x, cf.y, cf.z) * CFrame.Angles(0, math.rad(cf.yaw), 0)
end

-- Total length of a walk through points ({ x, z } pairs).
function VenueLayout.pathLength(points: { any }): number
	local total = 0
	for i = 2, #points do
		total += distance(points[i - 1], points[i])
	end
	return total
end

-- Version check for Venue.ensure: a saved venue with no LayoutVersion is the old layout (1).
-- "ok", "older" (the venue predates the code) or "newer" (the venue is ahead of the code).
function VenueLayout.versionStatus(stored: any, expected: number): string
	local version = if type(stored) == "number" then stored else 1
	if version == expected then
		return "ok"
	end
	return if version < expected then "older" else "newer"
end

function VenueLayout.gradeAt(layout: any, x: number, z: number): string
	local found = "neutral"
	for _, g in layout.grades do
		if VenueLayout.inRect(g.rect, x, z) then
			found = g.grade -- later entries sit inside earlier ones, so the last match wins
		end
	end
	return found
end

-- Aisles ---------------------------------------------------------------------------------

-- The floor rectangle of each aisle leg, with square ends so corners and junctions are covered:
-- { name, aisle, x0, x1, z0, z1 }.
function VenueLayout.aisleRects(layout: any): { any }
	local out = {}
	for _, aisle in layout.aisles or {} do
		local pts = table.clone(aisle.points)
		if aisle.closed then
			table.insert(pts, pts[1])
		end
		local half = aisle.width / 2
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			table.insert(out, {
				name = aisle.name,
				aisle = aisle.name,
				x0 = math.min(p[1], q[1]) - half,
				x1 = math.max(p[1], q[1]) + half,
				z0 = math.min(p[2], q[2]) - half,
				z1 = math.max(p[2], q[2]) + half,
			})
		end
	end
	return out
end

-- The aisle corners the regulars walk, as { { x, z }, ... } (the Config.Regulars.Aisles format),
-- and the legs between neighbours as { { i, j }, ... }. Every leg is cut into pieces no longer
-- than `maxLeg` (Config.Regulars.LinkDistance), and a junction where one aisle meets another's
-- interior becomes a node on both. "current" is a fixed hand-placed list and returns no legs.
function VenueLayout.aisleNodes(layout: any, maxLeg: number): ({ any }, { any }?)
	if not layout.aisles then
		return layout.nodes, nil
	end
	local waypoints = {}
	for _, aisle in layout.aisles do
		for _, p in aisle.points do
			table.insert(waypoints, p)
		end
	end
	local nodes, index, legs, legSeen = {}, {}, {}, {}
	local function nodeAt(p: any): number
		local x, z = tonumber(("%.2f"):format(p[1])) :: number, tonumber(("%.2f"):format(p[2])) :: number
		local key = x .. "," .. z
		if not index[key] then
			table.insert(nodes, { x, z })
			index[key] = #nodes
		end
		return index[key]
	end
	local function addLeg(a: any, b: any)
		local i, j = nodeAt(a), nodeAt(b)
		if i == j then
			return
		end
		local lo, hi = math.min(i, j), math.max(i, j)
		local key = lo .. "," .. hi
		if not legSeen[key] then
			legSeen[key] = true
			table.insert(legs, { lo, hi })
		end
	end
	for _, aisle in layout.aisles do
		local pts = table.clone(aisle.points)
		if aisle.closed then
			table.insert(pts, pts[1])
		end
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			assert(p[1] == q[1] or p[2] == q[2], "aisle legs must run along x or z: " .. aisle.name)
			local stops = { p, q }
			for _, w in waypoints do
				local between = if p[1] == q[1]
					then w[1] == p[1] and w[2] > math.min(p[2], q[2]) + EPS and w[2] < math.max(p[2], q[2]) - EPS
					else w[2] == p[2] and w[1] > math.min(p[1], q[1]) + EPS and w[1] < math.max(p[1], q[1]) - EPS
				if between then
					table.insert(stops, w)
				end
			end
			table.sort(stops, function(a, b)
				return distance(p, a) < distance(p, b)
			end)
			for s = 1, #stops - 1 do
				local u, v = stops[s], stops[s + 1]
				local d = distance(u, v)
				if d > EPS then
					local pieces = math.max(1, math.ceil(d / (maxLeg - LEG_MARGIN)))
					local prev = u
					for step = 1, pieces do
						local at = if step == pieces then v else { u[1] + (v[1] - u[1]) * step / pieces, u[2] + (v[2] - u[2]) * step / pieces }
						addLeg(prev, at)
						prev = at
					end
				end
			end
		end
	end
	return nodes, legs
end

-- The layouts -----------------------------------------------------------------------------

local layouts: { [string]: any } = {}

-- Today's live venue. The corners are the hand-placed list RegularService has always used.
layouts.current = {
	name = "current",
	version = 1,
	nodes = {
		{ 72, 84 },
		{ 72, 44 },
		{ 72, 6 },
		{ 72, -40 },
		{ 72, -84 },
		{ 72, -120 },
		{ 100, -120 },
		{ 130, -120 },
		{ 160, -120 },
		{ 168, -90 },
		{ 168, -50 },
		{ 168, -10 },
		{ 168, 28 },
		{ 168, 60 },
		{ 168, 90 },
		{ 132, 84 },
		{ 100, 84 },
		{ 130, 52 },
		{ 100, 28 },
		{ 130, 28 },
		{ 160, 28 },
		{ 100, -62 },
		{ 140, -72 },
		{ 96, -30 },
	},
	arcadeBounds = rect(60, 200, -160, 100),
	arcadeExclude = {},
}

local function buildRedesign()
	local zones = {
		Lobby = rect(-240, 240, 130, 190),
		Arcade = rect(-40, 240, -200, 130),
		EntrancePlaza = rect(40, 160, 33, 130),
		PrizeHall = rect(-40, 40, 50, 130),
		PhotoRest = rect(160, 240, 50, 130),
		SportsCourt = rect(-40, 10, -138, 50),
		VideoAlley = rect(190, 240, -138, 50),
		RetroCorner = rect(-40, 60, -200, -138),
		PartyRoom = rect(150, 240, -200, -138),
		Backstage = rect(60, 150, -200, -138),
		MogArena = rect(40, 160, -112, 6),
		BoardCafe = rect(-240, -130, 30, 130),
		FoodCourt = rect(-130, -40, 10, 130),
		ShowLounge = rect(-240, -40, -90, 10),
		JamRooms = rect(-240, -150, -200, -90),
		BackHall = rect(-150, -115, -200, -120),
		SkyClimb = rect(-115, -40, -200, -90),
	}

	-- Loop and aisles (plan 1c). Widths: loop 16, the entrance axis 30, secondary aisles 10.
	-- Every junction is a point shared by both aisles' lines.
	local aisles = {
		{
			name = "Loop",
			width = 16,
			closed = true,
			points = { { 18, 25 }, { 182, 25 }, { 182, -130 }, { 18, -130 } },
		},
		{ name = "EntranceAxis", width = 30, points = { { 100, 130 }, { 100, 25 } } },
		{ name = "PrizePath", width = 10, points = { { 40, 57 }, { 100, 57 } } },
		{ name = "PhotoWest", width = 10, points = { { 100, 86 }, { 182, 86 } } },
		{ name = "PhotoLink", width = 10, points = { { 182, 25 }, { 182, 86 } } },
		{ name = "VideoSouth", width = 10, points = { { 182, 41 }, { 230, 41 } } },
		{ name = "VideoEast", width = 10, points = { { 230, 41 }, { 230, -130 } } },
		{ name = "VideoNorth", width = 10, points = { { 230, -130 }, { 182, -130 } } },
		{ name = "SportsSpine", width = 10, points = { { -15, -130 }, { -15, 0 } } },
		{ name = "SportsNorth", width = 10, points = { { -15, -130 }, { 18, -130 } } },
		{ name = "DoorB", width = 10, points = { { -40, 0 }, { 18, 0 } } },
	}

	-- Footprints: width across, reach behind and in front of the origin, and where Seat1 sits.
	local cabinet = { w = 5, back = 2, front = 7, seat = 5.2 }
	local footprints = {
		Snake = cabinet,
		SnackDrop = cabinet,
		RunEscape = cabinet,
		BrickBuddies = { w = 7, back = 2, front = 7, seat = 5.2 },
		MountainRacers = { w = 16, back = 2, front = 7.5, seat = 5.4 },
		SpellVolley = { w = 6, back = 8.2, front = 8.2, seat = 6.8 },
		BasketToss = { w = 6, back = 7.5, front = 10.5, seat = 9.2 },
		Checkers = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		Mancala = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		FourInRow = { w = 6, back = 5.6, front = 5.6, seat = 4.4 },
		-- Reserved game slots (never dummy cabinets, plan 1c)
		RampRoll = { w = 6, back = 18, front = 18 },
		MoleMallet = cabinet,
		TargetGallery = cabinet,
		TowerStack = cabinet,
		BottleSplash = cabinet,
		ShuffleSlide = { w = 6, back = 8, front = 8 },
		Claw = { w = 8, back = 4, front = 4 },
	}

	local stations, reserved = {}, {}
	local function station(gameType: string, n: number, zone: string, x: number, z: number, yaw: number)
		table.insert(
			stations,
			{ name = ("%s_%d"):format(gameType, n), gameType = gameType, zone = zone, cf = { x = r3(x), y = 0, z = r3(z), yaw = yawOf(yaw) } }
		)
	end
	local function hold(gameType: string, n: number, wave: string, zone: string, x: number, z: number, yaw: number)
		table.insert(reserved, {
			name = ("Reserved_%s_%d"):format(gameType, n),
			gameType = gameType,
			wave = wave,
			zone = zone,
			cf = { x = r3(x), y = 0, z = r3(z), yaw = yawOf(yaw) },
		})
	end

	-- Board Café: three rugs of three tables around a lamp, each table facing the lamp.
	for _, rug in { { "Checkers", -208, 98 }, { "Mancala", -162, 98 }, { "FourInRow", -185, 55 } } do
		for n = 1, 3 do
			local theta = math.rad(90 + (n - 1) * 120)
			local x, z = rug[2] + math.cos(theta) * 11, rug[3] + math.sin(theta) * 11
			-- Seat1 is on the +Z side, away from the lamp, as in Venue.boardTable.
			station(rug[1], n, "BoardCafe", x, z, math.deg(math.atan2(rug[2] - x, rug[3] - z)) + 180)
		end
	end

	-- Entrance Plaza: the Snake arc west of the axis, its screens facing the doors; Mountain
	-- Racers east of the axis with their screens facing west.
	local arc = { x = 64, z = 90 }
	for n = 1, 3 do
		local theta = math.rad(-60 + (n - 1) * 60)
		local x, z = arc.x + math.sin(theta) * 18, arc.z - math.cos(theta) * 18
		station("Snake", n, "EntrancePlaza", x, z, math.deg(math.atan2(arc.x - x, arc.z - z)))
	end
	for n, z in { 121, 104 } do
		station("MountainRacers", n, "EntrancePlaza", 155, z, -90)
		hold("MountainRacers", n + 2, "racer", "EntrancePlaza", 140, z, -90)
	end

	-- Retro Corner: a wall row facing the loop.
	for n, x in { 12, 26, 40 } do
		station("SnackDrop", n, "RetroCorner", x, -190, 0)
	end
	for n, x in { -30, -16, -2 } do
		hold("TowerStack", n, "1b", "RetroCorner", x, -190, 0)
	end

	-- Party Room: Brick Buddies in a row; shuffle tables in front of them.
	for n, x in { 165, 187, 209 } do
		station("BrickBuddies", n, "PartyRoom", x, -192, 0)
	end
	for n, x in { 170, 195, 220 } do
		hold("ShuffleSlide", n, "1b", "PartyRoom", x, -160, 0)
	end

	-- Video Alley: two columns back to back at x 213; the west one faces the loop.
	for n, z in { -100, -85, -70 } do
		station("RunEscape", n, "VideoAlley", 211, z, -90)
	end
	for n, z in { -105, -90, -75 } do
		hold("MoleMallet", n, "1", "VideoAlley", 215, z, 90)
	end
	for n, z in { -60, -45, -30 } do
		hold("TargetGallery", n, "1", "VideoAlley", 215, z, 90)
	end

	-- Sports Court: hoops against the west wall facing east, air hockey either side of the spine,
	-- six Ramp Roll lanes along the south end.
	for n, z in { -108, -88, -68 } do
		station("BasketToss", n, "SportsCourt", -32, z, 90)
		station("SpellVolley", n, "SportsCourt", -1, z, 0)
	end
	for n, z in { -45, -30 } do
		hold("BottleSplash", n, "1b", "SportsCourt", -37, z, 90)
	end
	for n = 1, 6 do
		hold("RampRoll", n, "1", "SportsCourt", -35 + (n - 1) * 8, 31, 0)
	end

	-- Prize Hall: six empty 8 x 8 claw slots on the north wall (CLAW1). Benches and plants until then.
	for n = 1, 6 do
		hold("Claw", n, "claw", "PrizeHall", -20 + (n - 1) * 8, 54, 0)
	end

	-- The mog arena (plan 1d) ----------------------------------------------------------------
	local arena = {
		rim = rect(40, 160, -112, -8),
		pit = rect(64, 136, -86, -24),
		pitY = -4,
		rimY = 0,
		tierCount = 3,
		tierRise = 4 / 3,
		stageDeck = rect(70, 130, -112, -86),
		stageY = 2,
		thrust = rect(90, 110, -86, -66),
		mouth = { x0 = 84, x1 = 116, z = -8, rampRun = 24 },
		balconyY = 16,
		bridge = rect(40, 160, -8, 6),
		balconyRamps = { rect(28, 38, -72, -8), rect(162, 172, -72, -8) },
		markClearRadius = 8,
		focus = { x = 100, y = -4, z = -55 },
		-- West and East tiers run along the pit; South tiers flank the mouth.
		tierBands = {
			West = rect(40, 64, -86, -24),
			East = rect(136, 160, -86, -24),
			SouthWest = rect(40, 84, -24, -8),
			SouthEast = rect(116, 160, -24, -8),
		},
	}

	local crowd = {}
	local function spot(side: string, tier: number, x: number, z: number)
		local y = arena.rimY - (arena.tierCount - tier) * arena.tierRise
		table.insert(crowd, { name = ("CrowdSpot_%02d"):format(#crowd + 1), side = side, tier = tier, x = r3(x), y = r3(y), z = r3(z) })
	end
	for _, side in { "West", "East" } do
		for tier = 1, 3 do
			local xWest = 64 - (tier - 0.5) * 8
			for _, z in { -78, -62, -46, -30 } do
				spot(side, tier, if side == "West" then xWest else 200 - xWest, z)
			end
		end
	end
	for tier = 1, 3 do
		local z = -24 + (tier - 0.5) * 16 / 3
		for _, x in { 56, 70, 130, 144 } do
			spot("South", tier, x, z)
		end
	end

	local function point(x: number, y: number, z: number)
		return { x = x, y = y, z = z }
	end
	local hooks = {
		-- Podium.PromptAnchor, at the mouth on the south loop, facing the plaza (+z).
		podium = { promptAnchor = point(100, 3.2, 12), yaw = 0 },
		-- Stage children with Contestant 1 and 2, on the thrust.
		stageMarks = { point(93, 2, -74), point(107, 2, -74) },
		-- Screen.Display, 44 x 24, facing +z. ScreenMirror parts copy its labels on the client.
		screen = { center = point(100, 34, -114), width = 44, height = 24, yaw = 0 },
		screenMirrors = {
			{ name = "Scoreboard", center = point(100, 53, -55), width = 24, height = 14, faces = 4 },
			{ name = "RibbonWest", center = point(44, 14, -55), width = 60, height = 2, faces = 2 },
			{ name = "RibbonEast", center = point(156, 14, -55), width = 60, height = 2, faces = 2 },
			{ name = "RibbonSouth", center = point(100, 14, -1), width = 60, height = 2, faces = 2 },
		},
		-- ChallengePad with its Contestant marks, on the pit floor.
		challengePad = { center = point(100, -4, -46), ringDiameter = 14, marks = { point(97, -4, -46), point(103, -4, -46) } },
		crowdSpots = crowd,
		-- Camera spots: `from` is where the camera sits, `look` where it aims. The first four keep
		-- today's names; the rest are proposed, and docs/mog-cutscene.md owns the final list.
		cameraSpots = {
			{ name = "Wide", from = point(100, 22, -1), look = point(100, 2, -62) },
			{ name = "StageFront", from = point(100, 5, -56), look = point(100, 4, -74) },
			{ name = "PadSide", from = point(86, 1, -38), look = point(100, -3, -46) },
			{ name = "Reverse", from = point(100, 10, -92), look = point(100, 5, -60) },
			{ name = "Crane", from = point(100, 30, -50), look = point(100, 0, -74), proposed = true },
			{ name = "BalconyWest", from = point(44, 20, -60), look = point(100, 2, -70), proposed = true },
			{ name = "BalconyEast", from = point(156, 20, -60), look = point(100, 2, -70), proposed = true },
			{ name = "AisleSouth", from = point(100, 5, 28), look = point(100, 2, -70), proposed = true },
			{ name = "Shoulder1", from = point(91, -1.5, -41), look = point(104, -2.5, -47), proposed = true },
			{ name = "Shoulder2", from = point(109, -1.5, -41), look = point(96, -2.5, -47), proposed = true },
			{ name = "Overhead", from = point(100, 40, -44), look = point(100, -4, -50), proposed = true },
		},
		-- Backstage.Tunnel: the walk-on to the stage. It has to cross the north loop (z -138..-122),
		-- so it runs under it. NextUpMarks are where contestants wait on the deck's front edge.
		tunnel = { point(100, 0, -150), point(100, -3, -130), point(100, 2, -104) },
		nextUpMarks = { point(93, 2, -100), point(107, 2, -100) },
	}

	local grades = {
		{ name = "Lobby", rect = zones.Lobby, grade = "neutral" },
		{ name = "BoardCafe", rect = zones.BoardCafe, grade = "warm" },
		{ name = "FoodCourt", rect = zones.FoodCourt, grade = "warm" },
		{ name = "ShowLounge", rect = zones.ShowLounge, grade = "dimPurple" },
		{ name = "JamRooms", rect = zones.JamRooms, grade = "pinkCyan" },
		{ name = "BackHall", rect = zones.BackHall, grade = "none" },
		{ name = "SkyClimb", rect = zones.SkyClimb, grade = "coolGreen" },
		{ name = "Arcade", rect = zones.Arcade, grade = "dark" },
		{ name = "PrizeHall", rect = zones.PrizeHall, grade = "warm" },
		{ name = "PhotoRest", rect = zones.PhotoRest, grade = "softPink" },
		{ name = "SportsCourt", rect = zones.SportsCourt, grade = "cyan" },
		{ name = "VideoAlley", rect = zones.VideoAlley, grade = "purple" },
		{ name = "RetroCorner", rect = zones.RetroCorner, grade = "sunYellow" },
		{ name = "PartyRoom", rect = zones.PartyRoom, grade = "orange" },
		{ name = "Backstage", rect = zones.Backstage, grade = "dim" },
		{ name = "MogArena", rect = zones.MogArena, grade = "keySpots" },
	}

	-- Lobby storefront gates and inner doors (x, z of the door centre; width across).
	local gates = {
		Arcade = { x = 100, z = 130, width = 60 },
		PrizeHall = { x = 0, z = 130, width = 40 },
		FoodCourt = { x = -85, z = 130, width = 40 },
		BoardCafe = { x = -185, z = 130, width = 40 },
		DoorA = { x = -40, z = 90, width = 12 }, -- Food Court <-> Prize Hall
		DoorB = { x = -40, z = 0, width = 12 }, -- Show Lounge <-> Sports Court
		PrizeEast = { x = 40, z = 57, width = 10 }, -- Prize Hall <-> Entrance Plaza (the gold path)
		JamRooms = { x = -170, z = -90, width = 12 },
		ShowLounge = { x = -85, z = 10, width = 24 },
	}

	-- Walk times from spawn at Config.Movement.WalkSpeed (plan 1e). `via` are gate names, `to` is a
	-- point or the nearest seat of a game type. `seconds` is the plan's number.
	local walk = {
		tolerance = 1,
		targets = {
			{ name = "Snake", gameType = "Snake", via = { "Arcade" }, seconds = 6 },
			{ name = "ArenaMouth", at = { 100, 12 }, via = { "Arcade" }, seconds = 10 },
			{ name = "BoardCafe", at = { -185, 130 }, via = {}, seconds = 18 },
			{ name = "ShowLounge", at = { -85, 10 }, via = { "FoodCourt" }, seconds = 19 },
			{ name = "JamRooms", at = { -170, -90 }, via = { "FoodCourt", "ShowLounge" }, seconds = 27, sprintSeconds = 17 },
		},
	}

	return {
		name = "redesign",
		version = 2,
		bounds = rect(-240, 240, -200, 190),
		spawn = { x = 100, y = 3, z = 170, yaw = 0 }, -- facing -z, at the Arcade's grand entrance
		zones = zones,
		aisles = aisles,
		doors = { { 100, 130 }, { 40, 57 }, { -40, 0 } }, -- aisle ends that open into a doorway, not a dead end
		footprints = footprints,
		stations = stations,
		reserved = reserved,
		arena = arena,
		hooks = hooks,
		grades = grades,
		gates = gates,
		walk = walk,
		-- What closes each loop leg and the axis (plan 1c) and the landmarks with fixed coordinates.
		focalPoints = {
			RetroSign = { x = 18, y = 30, z = -150 },
			PartyGlass = { x = 182, y = 12, z = -150 },
			ChampionsWall = { x = 105, y = 12, z = -139 },
			ArenaScreen = { x = 100, y = 34, z = -114 },
		},
		landmarks = {
			Joystick = { x = 145, z = 70 },
			TicketMascot = { x = 55, z = 70 },
			PrizeWheels = { x = 0, z = 100 },
			SkyTower = { x = -78, z = -150 },
		},
		arcadeBounds = zones.Arcade,
		arcadeExclude = { zones.PrizeHall }, -- bright and warm, outside the dark tint
	}
end

-- The layout called `name` ("current" or "redesign"). The redesign is built on first use.
function VenueLayout.get(name: string)
	if name == "redesign" and not layouts.redesign then
		layouts.redesign = buildRedesign()
	end
	local layout = layouts[name]
	assert(layout, "unknown venue layout " .. tostring(name))
	return layout
end

return VenueLayout
