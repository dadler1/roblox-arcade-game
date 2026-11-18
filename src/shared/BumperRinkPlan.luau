--!nonstrict
-- Where the bumper rink is and what it is made of (card bumper-cars, R-0044, placement Option A: the Sky Climb atrium, approved in
-- chat 2026-11-13). Pure data, no instances: BumperCarService reads the bays and exit spots, the venue build of a later phase
-- reads the props, and tests/specs/bumperrink.spec.luau checks the geometry against VenueLayout and WestWingPlan.
--
-- The rink is a 44 x 36 inner floor inside a padded rail (outer 48 x 40). A boarding deck runs along its south edge (towards the
-- Sky door) with six bays at pitch 8: each bay is a post on the deck (the Drive prompt) and a car that parks on the rink floor just
-- inside the rail. Players never walk on the rink: they sit from the deck and get out onto the deck. Every number is studs, y up,
-- floor at FloorY; a rect is { minX, maxX, minZ, maxZ }. A car faces -Z at yaw 0, towards the rink.

local BumperRinkPlan = {}

BumperRinkPlan.Zone = "SkyClimb" -- the VenueLayout zone the rink sits in (the zone id does not change)
BumperRinkPlan.Room = "BumperRink"
BumperRinkPlan.Sub = "bumperRink" -- ZoneAesthetics.Subs / ZoneAesthetics.Rooms
BumperRinkPlan.FloorY = 0

BumperRinkPlan.Outer = { minX = -94, maxX = -46, minZ = -172, maxZ = -132 } -- the outer face of the rail
BumperRinkPlan.Inner = { minX = -92, maxX = -48, minZ = -170, maxZ = -134 } -- the driving floor, inside the rail
BumperRinkPlan.Deck = { minX = -94, maxX = -46, minZ = -132, maxZ = -122 } -- the boarding deck, on the Sky door's side
BumperRinkPlan.Rail = { thickness = 2, height = 2.5, topY = 4.5 }
BumperRinkPlan.Pitch = 8
BumperRinkPlan.CornerSize = 3 -- the quarter-round pad that fills each inside corner of the rail (a car never wedges)
BumperRinkPlan.Truss = { y = 18, depth = 2, width = 1.4, hang = 0.8 } -- the canopy's beams are y .. y + depth; posts stand `hang` outside the rail
BumperRinkPlan.Keys = { Car = "BumperCar", Bay = "BumperBay" } -- documentation only: the live names are Config.BumperCars.CarTag and BayTag
BumperRinkPlan.Folder = "BumperRink" -- Workspace.Venue.BumperRink
BumperRinkPlan.CarTemplate = "BumperCarTemplate" -- ServerStorage: what BumperCarService rebuilds a destroyed car from (no tag, no Bay)
BumperRinkPlan.KitNames = { Car = "BumperCar", Post = "BumperPost", Corner = "BumperCorner" } -- ArcadeKit templates (generated meshes)
BumperRinkPlan.SkyDoorOpenAttribute = "SkyDoorOpen" -- set on Workspace.Venue when the rink opens the Sky door (WestAnnexPlan.SkyOpenAttribute)

-- The car's resting height: the puck is 1.6 high and stands on the floor.
BumperRinkPlan.FloorLift = 0.06 -- the DiamondPlate inset's top stands this far above the zone's floor, so the two never share a plane
BumperRinkPlan.FloorThickness = 0.5
BumperRinkPlan.DeckTop = 0.5 -- the boarding deck's top: one low step up from the lobby floor
local CAR_Y = BumperRinkPlan.FloorY + BumperRinkPlan.FloorLift + 0.8 -- the puck is 1.6 high and stands on the inset
local EXIT_Y = BumperRinkPlan.FloorY + 3.5 -- where an avatar's root sits, standing on the deck
local POST_Z = -129 -- the bay post, on the deck three studs from the rail
local CAR_Z = -137.5 -- a parked car, inside the rail and inside Config.BumperCars.RinkInset
local EXIT_Z = -126
local CAR_EDGE = 3.2 -- a parked car's centre is at least this far from the rail's inner face: the puck is 2.8 in radius (the end cars overlapped the rail and struck on their first ride, P4)

-- One tint per car (VenuePalette tokens; never Cyan, which is a glow only, and never Gold, which is tickets).
BumperRinkPlan.CarTints = { "Lime", "Orange", "Magenta", "Sun", "Purple", "Pink" }

BumperRinkPlan.Bays = {}
for i = 1, 6 do
	local x = -90 + (i - 1) * BumperRinkPlan.Pitch
	BumperRinkPlan.Bays[i] = {
		index = i,
		x = x,
		post = { x = x, y = BumperRinkPlan.FloorY, z = POST_Z }, -- the post that carries the Drive prompt
		car = { x = math.clamp(x, BumperRinkPlan.Inner.minX + CAR_EDGE, BumperRinkPlan.Inner.maxX - CAR_EDGE), y = CAR_Y, z = CAR_Z, yaw = 0 }, -- the car's home (the end bays' cars stand clear of the side rails)
		exit = { x = x, y = EXIT_Y, z = EXIT_Z }, -- where the driver is put when they get out: the deck, outside the rail
		tint = BumperRinkPlan.CarTints[i],
	}
end

-- Corridors of WestWingPlan.Lanes that this plan supersedes: the Sky Climb tower's start lane runs through the rink's spot, and the
-- tower is retired in phase P0 of the card. Every other lane of the Sky Climb stays clear (the spec checks it).
BumperRinkPlan.SupersededLanes = { "SkyToStart" }

-- The walk targets that must stay reachable round the rink (tests/adapters/contract.json, the rehearsal's reachability audit).
BumperRinkPlan.WalkTargets = {
	{ name = "SkyDoor", x = -95, z = -100 },
	{ name = "backHall@-132,-150", x = -108, z = -150 }, -- the Back Hall door's outer side (the target itself is behind the door)
}

-- Every prop, with its function and its room (a prop with no function does not belong). `parts` and `lights` are the budget lines
-- of the card; `rect` is the floor footprint (nil for something hung overhead); `bottomY` is the lowest point of a prop that hangs
-- or spans over walkable floor and must clear Config.Venue.DoorClearance; `color` is a VenuePalette token.
BumperRinkPlan.Props = {
	{
		id = "RinkFloor",
		parts = 1,
		lights = 0,
		rect = BumperRinkPlan.Inner,
		color = "Steel",
		fn = "the driving surface: DiamondPlate, friction 0, so cars slide and bounce",
	},
	{
		id = "RailStraights",
		parts = 4,
		lights = 0,
		rect = BumperRinkPlan.Outer,
		color = "Ink",
		fn = "the padded wall that keeps cars in and gives them something to bounce off",
	},
	{
		id = "RailCorners",
		parts = 4,
		lights = 0,
		rect = BumperRinkPlan.Outer,
		color = "Ink",
		fn = "rounded corners so a car never wedges (generated meshes, 600 triangles or fewer each)",
	},
	{
		id = "RailTop",
		parts = 8,
		lights = 0,
		rect = BumperRinkPlan.Outer,
		color = "Lime",
		fn = "the railing top and its Lime neon strip: the rink's identity and the line avatars read as 'stay out'",
	},
	{
		id = "KeepOutPanels",
		parts = 4,
		lights = 0,
		rect = BumperRinkPlan.Outer,
		color = "Ink",
		fn = "invisible panels to KeepOutHeight that only avatars collide with, so nobody climbs onto the floor",
	},
	{
		id = "DeckSlab",
		parts = 1,
		lights = 0,
		rect = BumperRinkPlan.Deck,
		color = "Wall",
		fn = "the boarding deck: where players wait, get in and are set down",
	},
	{
		id = "BayPosts",
		parts = 12,
		lights = 0,
		rect = { minX = -91, maxX = -49, minZ = -130, maxZ = -128 },
		color = "Lime",
		fn = "six posts with a lamp cap each; each post carries its bay's Drive prompt and shows free or taken",
	},
	{
		id = "Cars",
		parts = 24,
		lights = 0,
		rect = BumperRinkPlan.Inner,
		color = "Lime",
		fn = "six cars of four parts (body, puck collider, VehicleSeat, underglow), tinted per bay",
	},
	{
		id = "Truss",
		parts = 6,
		lights = 2,
		bottomY = 17.4,
		color = "Ink",
		fn = "the canopy at y 18 to 20 (two side beams and two cross beams) that carries the two rink lights (no shadows); it replaces the tower's two lights",
	},
	{
		id = "TrussPosts",
		parts = 4,
		lights = 0,
		rect = BumperRinkPlan.Outer,
		color = "Ink",
		fn = "four steel posts, one outside each rail corner, that stand the canopy up (nothing floats)",
	},
	{
		id = "Pictogram",
		parts = 14,
		lights = 0,
		bottomY = 20,
		color = "Lime",
		fn = "a car drawn in neon tubes (no text, so no SurfaceGui), standing on the canopy's south beam: says what the room is without a word",
	},
	{
		id = "Benches",
		parts = 14,
		lights = 0,
		rect = { minX = -78.5, maxX = -61.5, minZ = -124.4, maxZ = -122 },
		color = "Purple",
		fn = "two benches (plank, back and two legs, then three real Seats each), so friends watch from the deck (CouchSeat Sit prompts)",
	},
	{
		id = "Bin",
		parts = 1,
		lights = 0,
		rect = { minX = -48.2, maxX = -46.4, minZ = -124.4, maxZ = -122.6 },
		color = "Ink",
		fn = "a litter bin at the deck's east end",
	},
}
for _, prop in BumperRinkPlan.Props do
	prop.room = BumperRinkPlan.Room
end

-- The venue budget lines of the card (acceptance criterion AC18). The part and light caps live in Config.BumperCars.
BumperRinkPlan.Budget = {
	surfaceGuis = 0, -- the budget is full at 114 of 114: the Sky blade and the Sky doorway plates are retexted instead
	beams = 0,
	clientEmitters = 1, -- the pooled spark emitter is made on the client; the venue holds about 4 of 8
}

-- The total parts and lights the props add up to.
function BumperRinkPlan.totals(): (number, number)
	local parts, lights = 0, 0
	for _, prop in BumperRinkPlan.Props do
		parts += prop.parts
		lights += prop.lights
	end
	return parts, lights
end

return BumperRinkPlan
