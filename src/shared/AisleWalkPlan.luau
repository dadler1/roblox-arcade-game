--!nonstrict
-- Where the aisle walkers may stop and what they do there (card arcade-life-crowd, docs/cards/arcade-life-crowd.md). Pure
-- data and lookups from the active layout, no instances, so Lune can test it and RegularService only has to ask:
--   Tuning        every number of the crowd (counts, caps, trip weights, stay times, yield, chat), like the other *Plan files
--   keepOut       the shapes where a walker never stops: the arena bowl, its mouth, the podium, the camera line, doors, the
--                 tunnel and the wheel's sight corridor (walking through the aisle across them is allowed)
--   places        the fixed places a trip can end at: watch spots (facing the arena screen), wheel spots, bench sit points
-- Cabinet spots (the play trips) come from the world, beside each cabinet, as before.

local ArcadeDressPlan = require(script.Parent.ArcadeDressPlan)
local VenueLayout = require(script.Parent.VenueLayout)

local AisleWalkPlan = {}

AisleWalkPlan.Tuning = {
	ExtraCount = 18, -- scenery walkers on top of the six named regulars
	MaxWalking = 8, -- rigs that walk (unanchored, a physics assembly) at once
	MaxAnimated = 16, -- rigs with tracks playing at once (near and mid together); the rest are far (no tracks, but still on their way)
	-- Tiers by distance from the nearest player (card walker-clock). Distance never stops a walker: it only chooses how its place is made.
	-- near: Humanoid physics steered along the plan, full animation; mid: placed from the plan at the tick rate, walk cycle only, the client
	-- glides it every frame (CrowdGlide); far: placed from the plan once a second, no tracks, glided the same way. A walker leaves a tier
	-- only past the Leave distance, so it does not flicker at the edge.
	NearRange = 40,
	NearLeave = 48,
	MidRange = 85,
	MidLeave = 95,
	PlanLead = 0.5, -- a new trip starts this many seconds after it is planned, so the clients have the plan before the walker moves
	GlideRate = 7, -- per second: how fast a drawn walker eases onto a new plan or a changed tier (CrowdGlide)
	GlideMax = 12, -- studs: a bigger gap than this is a teleport (a stream-in), not a blend
	FarSyncSeconds = 1, -- how often the server places a far walker (a mid walker is placed every tick)
	Lookahead = 4, -- studs ahead on the plan that a near rig steers for, never past the next corner
	CornerSlack = 1.6, -- a near rig counts a corner reached this close to it, so it reaches each corner instead of cutting it (more than a humanoid's MoveTo finishes at: below that it stood still short of the corner)
	OffLine = 8, -- a near rig further than this from its plan's line is put back on it
	StuckSeconds = 2.5, -- a near rig that makes no headway this long is moved along its plan (replaces the 12 s stall and snap)
	StuckHeadway = 0.5, -- studs of headway along the plan that count as moving
	PartBudget = 480, -- BaseParts in Workspace.Regulars
	-- The share of trips by kind; a kind with no free place is left out. Watch trips triple while a tournament is live.
	TripWeights = { play = 0.40, wander = 0.20, watch = 0.15, hangout = 0.15, wheel = 0.10 },
	LiveWatchBoost = 3,
	-- Seconds spent at a place, by kind (play keeps Config.Regulars.PlayMin and PlayMax).
	Stay = { watch = { 6, 14 }, hangout = { 10, 25 }, wheel = { 6, 12 } },
	WatchOffsets = { 22, 30 }, -- watch spots at x = arena focus +- these, on the loop's south edge
	WatchEdge = 6, -- studs south of the loop's south leg centre line
	ShoulderBack = 2.5, -- "over the shoulder": behind and beside a walker who is playing
	ShoulderSide = 1.5,
	WheelSpotOffset = 10,
	WheelSpotZ = 94,
	BenchSitOffset = 1.25, -- two sit points per bench, this far either side of its middle
	MaxAtKind = { wheel = 2 }, -- at most this many walkers at once at places of a kind
	WheelCorridor = 6, -- the width kept clear in front of the wheel
	-- Meetings: two walkers stopped close together at an aisle corner stop to wave.
	ChatDistance = 6,
	ChatChance = 0.35,
	ChatMin = 4,
	ChatMax = 7,
	ChatCooldown = 45,
	MaxChats = 2,
	ChatGap = 3, -- studs between the two
	-- Yielding: a walker at a cabinet leaves when a player sits at it or comes this close.
	YieldDistance = 6,
	YieldStationSeconds = 30, -- the station is left out of that walker's next trips for this long
	SeatClearance = 4,
	DoorClearance = 8,
	PodiumClearance = 6,
	-- Crowding: walkers stopped in or heading to a zone, at most (the default or the zone's own cap).
	-- The plaza's cap is 3 (decision h, option A, taken in advance): the plaza already streams 239,340 of the 250,000 triangles at r96
	-- and a rig's body triangles cannot be measured from Studio (accessories add 500 to 1,000 each).
	ZoneCap = { default = 6, EntrancePlaza = 3, PrizeHall = 3 },
	CellSize = 40, -- elsewhere the crowding zone is a square this wide
	-- Quality 3 or below on a client (CrowdLod): hide extras beyond Radius and show at most MaxVisibleExtras.
	CrowdLod = { UpdateHz = 2, MaxLowQuality = 3, Radius = 40, MaxVisibleExtras = 6 },
	SeatTop = 1.7, -- the bench cushion's top above the floor (measured in Studio)
	SitRootAbove = 1.2, -- a seated rig's root above the cushion (tuned in Studio)
	SitAnimation = "rbxassetid://2506281703", -- the stock R15 sit
	CollisionGroup = "Regulars", -- rigs never push players or each other
}

-- Shapes -----------------------------------------------------------------------------------------------------

-- { name, kind = "circle", x, z, r } | { name, kind = "box", x0, x1, z0, z1 } | { name, kind = "poly", points }
function AisleWalkPlan.keepOut(layout: any): { any }
	local T = AisleWalkPlan.Tuning
	local out = {}
	local arena = layout.arena
	if not arena then
		return out -- the hand-placed "current" layout has no arena, gates or landmarks: nothing to keep out of
	end
	table.insert(out, { name = "ArenaBowl", kind = "poly", points = arena.rimPoly })
	local m = arena.mouth
	table.insert(out, { name = "ArenaMouth", kind = "box", x0 = m.x0 - 2, x1 = m.x1 + 2, z0 = m.z - 2, z1 = m.z + 14 })
	local pod = layout.hooks.podium.promptAnchor
	table.insert(out, { name = "Podium", kind = "circle", x = pod.x or pod[1], z = pod.z or pod[3], r = T.PodiumClearance })
	table.insert(out, { name = "CameraLine", kind = "box", x0 = arena.focus.x - 6, x1 = arena.focus.x + 6, z0 = m.z - 2, z1 = 30 })
	for name, g in layout.gates do
		table.insert(out, { name = "Gate_" .. name, kind = "circle", x = g.x, z = g.z, r = math.max(g.width / 2 + 4, T.DoorClearance) })
	end
	-- The tunnel and the spawn axis are pass-through only.
	table.insert(out, { name = "EntranceAxis", kind = "box", x0 = 90, x1 = 110, z0 = 94, z1 = 130 })
	-- The wheel's sight corridor and its spin prompt.
	local wheel = layout.landmarks.PrizeWheels
	local half = T.WheelCorridor / 2
	table.insert(out, { name = "WheelCorridor", kind = "box", x0 = wheel.x + 2.7 - half, x1 = wheel.x + 2.7 + half, z0 = wheel.z, z1 = T.WheelSpotZ })
	table.insert(out, { name = "WheelPrompt", kind = "circle", x = wheel.x, z = wheel.z, r = 6 })
	return out
end

-- The name of the first keep-out shape holding the point, or nil.
function AisleWalkPlan.inKeepOut(shapes: { any }, x: number, z: number, margin: number?): string?
	local pad = margin or 0
	for _, s in shapes do
		if s.kind == "circle" then
			local dx, dz = x - s.x, z - s.z
			if math.sqrt(dx * dx + dz * dz) <= s.r + pad then
				return s.name
			end
		elseif s.kind == "box" then
			if x >= s.x0 - pad and x <= s.x1 + pad and z >= s.z0 - pad and z <= s.z1 + pad then
				return s.name
			end
		elseif s.kind == "poly" then
			if VenueLayout.inPolygon(s.points, x, z) then
				return s.name
			end
		end
	end
	return nil
end

-- The crowding zone of a point: a named room with its own cap (Tuning.ZoneCap: the plaza, the Prize Hall), else a square of
-- Tuning.CellSize studs ("cell_x_z"), so one cluster of cabinets cannot swallow the whole Arcade's allowance.
function AisleWalkPlan.zoneOf(layout: any, x: number, z: number): string
	local best, bestArea = nil, math.huge
	for name in AisleWalkPlan.Tuning.ZoneCap do
		local shape = if layout.zones then layout.zones[name] else nil
		if name ~= "default" and shape and VenueLayout.insideShape(shape, x, z) then
			local area = VenueLayout.polygonArea(VenueLayout.toPolygon(shape))
			if area < bestArea then
				best, bestArea = name, area
			end
		end
	end
	if best then
		return best
	end
	local size = AisleWalkPlan.Tuning.CellSize
	return ("cell_%d_%d"):format(math.floor(x / size), math.floor(z / size))
end

function AisleWalkPlan.capOf(zone: string): number
	return AisleWalkPlan.Tuning.ZoneCap[zone] or AisleWalkPlan.Tuning.ZoneCap.default
end

-- Places ------------------------------------------------------------------------------------------------------------

-- { id, kind = "watch" | "wheel" | "hangout", x, z, face = { x, z }, zone, pose = "stand" | "sit" }
function AisleWalkPlan.places(layout: any): { any }
	local T = AisleWalkPlan.Tuning
	local out = {}
	if not layout.arena then
		return out
	end
	local focus = layout.arena.focus
	local southLoop = layout.aisles[1].points[1][2] -- the loop's south leg (z 18)
	local n = 0
	for _, offset in T.WatchOffsets do
		for _, side in { -1, 1 } do
			n += 1
			local x, z = focus.x + side * offset, southLoop + T.WatchEdge
			table.insert(
				out,
				{ id = "Watch_" .. n, kind = "watch", x = x, z = z, face = { focus.x, focus.z }, zone = AisleWalkPlan.zoneOf(layout, x, z), pose = "stand" }
			)
		end
	end
	local wheel = layout.landmarks.PrizeWheels
	for k, side in { -1, 1 } do
		local x = wheel.x + side * T.WheelSpotOffset
		table.insert(out, {
			id = "Wheel_" .. k,
			kind = "wheel",
			x = x,
			z = T.WheelSpotZ,
			face = { wheel.x, wheel.z },
			zone = AisleWalkPlan.zoneOf(layout, x, T.WheelSpotZ),
			pose = "stand",
		})
	end
	-- Two sit points per bench, along the bench's width (across its facing).
	for _, spot in ArcadeDressPlan.PropSpots do
		if spot[1] == "bench" and spot[5] then
			local cx, cz, fx, fz = spot[3], spot[4], spot[5][1], spot[5][2]
			local dx, dz = fx - cx, fz - cz
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0 then
				local lx, lz = -dz / len, dx / len -- along the bench
				for k, side in { -1, 1 } do
					table.insert(out, {
						id = ("Bench_%d_%d_%d"):format(cx, cz, k),
						kind = "hangout",
						x = cx + lx * side * T.BenchSitOffset,
						z = cz + lz * side * T.BenchSitOffset,
						face = { fx, fz },
						zone = spot[2],
						pose = "sit",
					})
				end
			end
		end
	end
	return out
end

-- Low graphics (CrowdLod, a client) --------------------------------------------------------------------------------------

-- Which extras show on a client at this graphics quality. `list` = { { id, distance } } (extras only, distance from the camera).
-- Quality 0 (Automatic) and 4 or more change nothing (returns nil: show all). At 1 to 3 an extra shows only within Radius and
-- only the nearest MaxVisibleExtras do. Returns { [id] = true } for the ones that show.
function AisleWalkPlan.lodVisible(list: { any }, quality: number): { [any]: boolean }?
	local lod = AisleWalkPlan.Tuning.CrowdLod
	if quality == 0 or quality > lod.MaxLowQuality then
		return nil
	end
	local near = {}
	for _, e in list do
		if e.distance <= lod.Radius then
			table.insert(near, e)
		end
	end
	table.sort(near, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return tostring(a.id) < tostring(b.id)
	end)
	local out = {}
	for i = 1, math.min(#near, lod.MaxVisibleExtras) do
		out[near[i].id] = true
	end
	return out
end

return AisleWalkPlan
