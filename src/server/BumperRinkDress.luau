--!nonstrict
-- The bumper rink in the world (card bumper-cars, R-0044, phase P3): builds Shared/BumperRinkPlan into Workspace.Venue.BumperRink, the
-- Sky Climb atrium's new life. The pieces, each part carrying an attribute `Prop` with its plan id so the audits can count them:
--   RinkFloor     the DiamondPlate driving surface, friction 0, a hair above the zone's floor
--   RailStraights / RailCorners / RailTop   the padded rail (Ink fabric), its quarter-round corner pads, its caps and Lime neon strips
--   KeepOutPanels invisible panels to KeepOutHeight in the collision group Config.BumperCars.KeepOutGroup: avatars collide, cars do not
--   DeckSlab, BayPosts   the boarding deck and the six posts (a model Bay_n holding Post, the Drive prompt's host, and Lamp)
--   Cars          Car1..Car6: Model tagged BumperCar, attribute Bay, PrimaryPart Puck, VehicleSeat Seat, Body (generated mesh), Glow
--   Truss, TrussPosts, Pictogram, Benches, Bin   the canopy with the rink's two lights, its posts, the neon-tube car, the deck's benches
-- BumperCarService wires the cars and posts at run time (tags and attributes), so this module only builds. Meshes (the car body, the post
-- and the corner pad) come from the ArcadeKit templates BumperCar, BumperPost and BumperCorner in ServerStorage when they exist; without
-- them the rink builds with plain shapes in their place, so a venue made without the kit still works. ensure() is idempotent and also
-- opens the Sky door: it sets the venue attribute SkyDoorOpen (WestAnnexBuild then never puts the panel back) and takes the panel away.
-- No Net remote, no reward code, no GUI (the budget is full): the pictogram is neon tubes, the doorway plates are DoorwayDress's.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Plan = require(Shared.BumperRinkPlan)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or Shared.VenuePalette)

local BumperRinkDress = {}

local SMOOTH, NEON, FABRIC, PLATE = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Fabric, Enum.Material.DiamondPlate
local SEAT_TAG = "CouchSeat" -- SeatDress wires every seat with this tag and its "Sit" prompt at run time
local CORNER_YAW = { NW = 0, NE = -90, SE = 180, SW = 90 } -- the generated corner pad's fillet faces the inside of the rink at these yaws

-- Parts --------------------------------------------------------------------------------------------------------------------------------

-- A part of the rink. `o`: class, material, collide, anchored, transparency, shape, physics (PhysicalProperties), shadow.
local function make(parent: Instance, prop: string, name: string, size: Vector3, cf: CFrame, token: string, o: any?): any
	local opts = o or {}
	local part = Instance.new(opts.class or "Part")
	part.Name = name
	part.Anchored = opts.anchored ~= false
	part.Material = opts.material or SMOOTH
	part.Color = Palette[token]
	if opts.shape then
		part.Shape = opts.shape
	end
	part.Size = size
	part.CFrame = cf
	part.CanCollide = opts.collide == true
	part.CanQuery = if opts.query ~= nil then opts.query else part.CanCollide
	part.CanTouch = false
	part.CastShadow = opts.shadow == true
	part.Transparency = opts.transparency or 0
	if opts.physics then
		part.CustomPhysicalProperties = opts.physics
	end
	part:SetAttribute("Prop", prop)
	part.Parent = parent
	return part
end

local function newModel(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- The MeshPart of an ArcadeKit template (a Model that generate_mesh made), or nil.
local function kitMesh(find: ((string) -> Instance?)?, name: string): any
	local template = if find then find(name) else nil
	if not template then
		local kit = ServerStorage:FindFirstChild("ArcadeKit")
		template = kit and kit:FindFirstChild(name)
	end
	if not template then
		return nil
	end
	if template:IsA("MeshPart") then
		return template
	end
	return template:FindFirstChildWhichIsA("MeshPart", true)
end

-- A clone of the kit mesh, scaled by one factor so its footprint (the larger of X and Z) or its height is `fit`, standing with its
-- bottom at `bottomY` and its middle over (x, z), turned `yaw` degrees. Returns nil without the template.
local function placeMesh(
	parent: Instance,
	prop: string,
	find: any,
	kitName: string,
	name: string,
	fit: any,
	at: Vector3,
	yaw: number,
	token: string,
	o: any?
): any
	local source = kitMesh(find, kitName)
	if not source then
		return nil
	end
	local part = source:Clone()
	for _, child in part:GetChildren() do
		child:Destroy() -- the template's own attachments and scripts do not come along
	end
	local size = source.Size
	local scale = if fit.height then fit.height / size.Y else fit.footprint / math.max(size.X, size.Z)
	part.Name = name
	part.Size = size * scale
	part.CFrame = CFrame.new(at.X, at.Y + part.Size.Y / 2, at.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	part.Color = Palette[token]
	local opts = o or {}
	if opts.untextured then
		part.TextureID = "" -- a MeshPart ignores its Color while a texture is set: the car body is one plastic colour, tinted per car
	end
	part.Anchored = opts.anchored ~= false
	part.CanCollide = opts.collide == true
	part.CanQuery = part.CanCollide
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = opts.massless == true
	if opts.physics then
		part.CustomPhysicalProperties = opts.physics
	end
	part:SetAttribute("Prop", prop)
	part.Parent = parent
	return part
end

local function pad(): any
	return PhysicalProperties.new(1, 0, Config.BumperCars.Elasticity, 100, 100)
end

-- Rink, rail, keep-out ---------------------------------------------------------------------------------------------------------------

local function registerKeepOutGroup()
	local name = Config.BumperCars.KeepOutGroup
	pcall(function()
		PhysicsService:RegisterCollisionGroup(name)
	end)
	return name
end

local function buildRink(rink: Instance, find: any)
	local O, I = Plan.Outer, Plan.Inner
	local cx, cz = (O.minX + O.maxX) / 2, (O.minZ + O.maxZ) / 2
	local t, h = Plan.Rail.thickness, Plan.Rail.height
	local lift = Plan.FloorY + Plan.FloorLift

	-- The driving floor: a DiamondPlate slab whose top stands a hair above the zone's floor. Friction 0 with a heavy weight, so the cars slide.
	make(
		rink,
		"RinkFloor",
		"RinkFloor",
		Vector3.new(I.maxX - I.minX, Plan.FloorThickness, I.maxZ - I.minZ),
		CFrame.new(cx, lift - Plan.FloorThickness / 2, cz),
		"Steel",
		{ material = PLATE, collide = true, physics = PhysicalProperties.new(0.7, 0, 0, 100, 1) }
	)

	-- The padded rail: four straights (north, south, west, east), the long sides full length and the short sides between them.
	local length, width = O.maxX - O.minX, O.maxZ - O.minZ
	local straights = {
		{ "RailN", Vector3.new(length, h, t), CFrame.new(cx, h / 2, O.minZ + t / 2) },
		{ "RailS", Vector3.new(length, h, t), CFrame.new(cx, h / 2, O.maxZ - t / 2) },
		{ "RailW", Vector3.new(t, h, width - 2 * t), CFrame.new(O.minX + t / 2, h / 2, cz) },
		{ "RailE", Vector3.new(t, h, width - 2 * t), CFrame.new(O.maxX - t / 2, h / 2, cz) },
	}
	for _, s in straights do
		make(rink, "RailStraights", s[1], s[2], s[3], "Ink", { material = FABRIC, collide = true, physics = pad() })
	end

	-- The corner pads: a quarter-round of padding in each inside corner so a car never wedges. The generated mesh when the kit has it;
	-- otherwise a chamfer block on the diagonal (the same collider the mesh's hull gives).
	local r = Plan.CornerSize
	local corners = {
		{ "NW", -1, -1, I.minX, I.minZ },
		{ "NE", 1, -1, I.maxX, I.minZ },
		{ "SE", 1, 1, I.maxX, I.maxZ },
		{ "SW", -1, 1, I.minX, I.maxZ },
	}
	for _, c in corners do
		local key, sx, sz, px, pz = c[1], c[2], c[3], c[4], c[5]
		local mid = Vector3.new(px - sx * r / 2, 0, pz - sz * r / 2)
		local mesh = placeMesh(
			rink,
			"RailCorners",
			find,
			Plan.KitNames.Corner,
			"Corner" .. key,
			{ footprint = r },
			mid,
			CORNER_YAW[key],
			"Ink",
			{ collide = true, physics = pad() }
		)
		if mesh then
			mesh.CFrame = CFrame.new(mid.X, h / 2, mid.Z) * CFrame.Angles(0, math.rad(CORNER_YAW[key]), 0)
			mesh.Size = Vector3.new(r, h, r)
			mesh.CollisionFidelity = Enum.CollisionFidelity.Hull
		else
			local yaw = math.atan2(sz, sx)
			make(
				rink,
				"RailCorners",
				"Corner" .. key,
				Vector3.new(r * math.sqrt(2), h, 1),
				CFrame.new(mid.X, h / 2, mid.Z) * CFrame.Angles(0, yaw, 0),
				"Ink",
				{ material = FABRIC, collide = true, physics = pad() }
			)
		end
	end

	-- The railing top: a steel cap along each straight (the sides abut the north and south caps) and, on the face the deck sees, a Lime
	-- neon strip set into the pad.
	local capW, capH = t + 0.4, 0.3
	local caps = {
		{ "CapN", Vector3.new(length + 0.4, capH, capW), CFrame.new(cx, h + capH / 2, O.minZ + t / 2) },
		{ "CapS", Vector3.new(length + 0.4, capH, capW), CFrame.new(cx, h + capH / 2, O.maxZ - t / 2) },
		{ "CapW", Vector3.new(capW, capH, width - 2 * t - 0.4), CFrame.new(O.minX + t / 2, h + capH / 2, cz) },
		{ "CapE", Vector3.new(capW, capH, width - 2 * t - 0.4), CFrame.new(O.maxX - t / 2, h + capH / 2, cz) },
	}
	for _, c in caps do
		make(rink, "RailTop", c[1], c[2], c[3], "Steel", { material = SMOOTH })
	end
	local stripY, stripT = h * 0.62, 0.16
	local strips = {
		{ "GlowN", Vector3.new(length, 0.3, stripT), CFrame.new(cx, stripY, O.minZ + stripT / 2 - 0.08) },
		{ "GlowS", Vector3.new(length, 0.3, stripT), CFrame.new(cx, stripY, O.maxZ - stripT / 2 + 0.08) },
		{ "GlowW", Vector3.new(stripT, 0.3, width - 2 * t), CFrame.new(O.minX + stripT / 2 - 0.08, stripY, cz) },
		{ "GlowE", Vector3.new(stripT, 0.3, width - 2 * t), CFrame.new(O.maxX - stripT / 2 + 0.08, stripY, cz) },
	}
	for _, s in strips do
		make(rink, "RailTop", s[1], s[2], s[3], "Lime", { material = NEON })
	end

	-- The keep-out: one invisible wall over each straight, to KeepOutHeight, that only avatars collide with, so nobody climbs the rail. It is
	-- queryable (the rehearsal's rays see it) and still invisible: the camera and prompts pass through a fully transparent part.
	local group = registerKeepOutGroup()
	local keepH = Config.BumperCars.KeepOutHeight
	local panels = {
		{ "KeepOutN", Vector3.new(length, keepH, 0.4), CFrame.new(cx, keepH / 2, O.minZ + t / 2) },
		{ "KeepOutS", Vector3.new(length, keepH, 0.4), CFrame.new(cx, keepH / 2, O.maxZ - t / 2) },
		{ "KeepOutW", Vector3.new(0.4, keepH, width - 2 * t), CFrame.new(O.minX + t / 2, keepH / 2, cz) },
		{ "KeepOutE", Vector3.new(0.4, keepH, width - 2 * t), CFrame.new(O.maxX - t / 2, keepH / 2, cz) },
	}
	for _, p in panels do
		local panel = make(rink, "KeepOutPanels", p[1], p[2], p[3], "Ink", { collide = true, query = true, transparency = 1 })
		pcall(function()
			panel.CollisionGroup = group
		end)
	end
end

-- The deck, the bay posts, the benches and the bin ---------------------------------------------------------------------------------------

local function buildDeck(rink: Instance, find: any)
	local D = Plan.Deck
	local top, thick = Plan.DeckTop, Plan.DeckTop + 0.02 -- a hair into the floor, so its underside shares no plane
	make(
		rink,
		"DeckSlab",
		"DeckSlab",
		Vector3.new(D.maxX - D.minX, thick, D.maxZ - D.minZ),
		CFrame.new((D.minX + D.maxX) / 2, top - thick / 2, (D.minZ + D.maxZ) / 2),
		"Wall",
		{ collide = true }
	)

	-- A post per bay: the Drive prompt's host (tagged and numbered, BumperCarService adds the prompt) and a lamp cap that glows while the bay is free.
	local H = 3.4
	for _, bay in Plan.Bays do
		local model = newModel(rink, "Bay_" .. bay.index)
		local base = Vector3.new(bay.post.x, top, bay.post.z)
		local post = placeMesh(model, "BayPosts", find, Plan.KitNames.Post, "Post", { height = H }, base, 0, "Ink", { collide = true })
		if not post then
			post = make(
				model,
				"BayPosts",
				"Post",
				Vector3.new(H, 1.6, 1.6),
				CFrame.new(base.X, base.Y + H / 2, base.Z) * CFrame.Angles(0, 0, math.pi / 2),
				"Ink",
				{ shape = Enum.PartType.Cylinder, collide = true }
			)
		end
		post.CanQuery = true -- the Drive prompt does not need it, but a click on the post should hit it
		post:SetAttribute("Bay", bay.index)
		CollectionService:AddTag(post, Config.BumperCars.BayTag)
		local lamp = make(
			model,
			"BayPosts",
			"Lamp",
			Vector3.new(1.3, 1.3, 1.3),
			CFrame.new(base.X, base.Y + H + 0.45, base.Z),
			bay.tint,
			{ shape = Enum.PartType.Ball, material = NEON }
		)
		lamp:SetAttribute("Bay", bay.index)
	end
end

-- A bench like the venue's others: a plank, a back and two legs, and three real Seats (invisible, CouchSeat: SeatDress wires the "Sit" prompt).
local function buildBench(rink: Instance, index: number, spot: any)
	local model = newModel(rink, "Bench" .. index)
	local cf = CFrame.new(spot.x, Plan.DeckTop, spot.z) * CFrame.Angles(0, math.pi, 0) -- the sitters face the rink (-z)
	make(model, "Benches", "Plank", Vector3.new(5, 0.5, 2.4), cf * CFrame.new(0, 1.65, 0), "Purple", { collide = true })
	make(model, "Benches", "LegL", Vector3.new(0.6, 1.4, 2), cf * CFrame.new(-2, 0.7, 0), "Ink", { collide = true })
	make(model, "Benches", "LegR", Vector3.new(0.6, 1.4, 2), cf * CFrame.new(2, 0.7, 0), "Ink", { collide = true })
	make(model, "Benches", "Back", Vector3.new(5, 1.5, 0.4), cf * CFrame.new(0, 2.65, -1), "Purple", { collide = true })
	for n, dx in { -1.6, 0, 1.6 } do
		local seat = Instance.new("Seat")
		seat.Name = "Seat" .. n
		seat.Size = Vector3.new(1.5, 0.4, 1.8)
		seat.CFrame = cf * CFrame.new(dx, 2.1, 0) * CFrame.Angles(0, math.pi, 0) -- a seat's front is its -Z face
		seat.Anchored = true
		seat.Transparency = 1
		seat.Color = Palette.Purple
		seat.CanCollide = false
		seat.CanTouch = false
		seat.CanQuery = false
		seat.CastShadow = false
		seat:SetAttribute("Prop", "Benches")
		seat:SetAttribute("DecorSeat", true)
		seat:SetAttribute("CouchSeat", true)
		seat:SetAttribute("Zone", Plan.Zone)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SitPrompt"
		prompt.ActionText = "Sit"
		prompt.ObjectText = "Bench"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.Parent = seat
		seat.Parent = model
		CollectionService:AddTag(seat, SEAT_TAG)
	end
end

-- The cars ------------------------------------------------------------------------------------------------------------------------------

-- One car at its bay's home: Puck (the collider and PrimaryPart, an upright cylinder), Seat (a VehicleSeat used for input and seating),
-- Body (the generated mesh, tinted) and Glow (the underglow). Everything but the Puck is welded to it, weightless and out of collisions.
local function buildCar(rink: Instance, find: any, bay: any): Model
	local cfg = Config.BumperCars
	local home = CFrame.new(bay.car.x, bay.car.y, bay.car.z) * CFrame.Angles(0, math.rad(bay.car.yaw), 0)
	local car = newModel(rink, "Car" .. bay.index)
	local diameter, height = cfg.PuckDiameter, cfg.PuckHeight
	local floorTop = Plan.FloorY + Plan.FloorLift

	local puck = make(car, "Cars", "Puck", Vector3.new(height, diameter, diameter), home * CFrame.Angles(0, 0, math.pi / 2), "Ink", {
		shape = Enum.PartType.Cylinder,
		collide = true,
		query = true,
		transparency = 1,
		physics = PhysicalProperties.new(cfg.PuckDensity, 0, cfg.Elasticity, 100, 100),
	})
	car.PrimaryPart = puck

	local seat = make(car, "Cars", "Seat", Vector3.new(2.2, 0.5, 2.2), home * CFrame.new(0, 0.95, 0), "Ink", {
		class = "VehicleSeat",
		anchored = false,
		transparency = 1,
	})
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false

	local bodyAt = Vector3.new(home.X, floorTop, home.Z)
	local body = placeMesh(
		car,
		"Cars",
		find,
		Plan.KitNames.Car,
		"Body",
		{ footprint = diameter - 0.2 },
		bodyAt,
		bay.car.yaw,
		bay.tint,
		{ anchored = false, massless = true, untextured = true }
	)
	if not body then
		-- No generated mesh in the kit: a plain chunky disc stands in for the body.
		body = make(
			car,
			"Cars",
			"Body",
			Vector3.new(1.4, diameter - 0.4, diameter - 0.4),
			CFrame.new(home.X, floorTop + 0.9, home.Z) * CFrame.Angles(0, 0, math.pi / 2),
			bay.tint,
			{ shape = Enum.PartType.Cylinder, anchored = false }
		)
	end

	local glow = make(
		car,
		"Cars",
		"Glow",
		Vector3.new(0.12, diameter + 0.4, diameter + 0.4),
		CFrame.new(home.X, floorTop + 0.1, home.Z) * CFrame.Angles(0, 0, math.pi / 2),
		bay.tint,
		{ shape = Enum.PartType.Cylinder, material = NEON, anchored = false }
	)

	for _, part in { seat, body, glow } do
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		-- An explicit Weld, not a WeldConstraint: the constraint re-captured its offset when a seated driver joined the assembly, and the seat, the
		-- body and the underglow collapsed onto the puck's height (found in the saved venue, 2026-11-18). A Weld keeps its C0.
		local weld = Instance.new("Weld")
		weld.Name = "CarWeld"
		weld.Part0 = puck
		weld.Part1 = part
		weld.C0 = puck.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
	end
	return car
end

-- Canopy, posts, lights, pictogram ----------------------------------------------------------------------------------------------------------

local function buildCanopy(rink: Instance)
	local O = Plan.Outer
	local T = Plan.Truss
	local cx, cz = (O.minX + O.maxX) / 2, (O.minZ + O.maxZ) / 2
	local x0, x1 = O.minX - T.hang, O.maxX + T.hang
	local z0, z1 = O.minZ - T.hang, O.maxZ + T.hang
	local beamY = T.y + T.depth / 2

	-- Four posts, one outside each rail corner: the canopy stands on them.
	for _, c in { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 } } do
		make(rink, "TrussPosts", "Post", Vector3.new(T.width, T.y, T.width), CFrame.new(c[1], T.y / 2, c[2]), "Ink", { collide = true })
	end
	-- The two cross beams sit on the posts, the two side beams join them over the rink.
	for side, x in { x0, x1 } do
		make(rink, "Truss", "Cross" .. side, Vector3.new(T.width, T.depth, z1 - z0 + T.width), CFrame.new(x, beamY, cz), "Ink", { material = SMOOTH })
	end
	local sideZ = { cz - 9, cz + 9 }
	for side, z in sideZ do
		make(rink, "Truss", "Side" .. side, Vector3.new(x1 - x0 - T.width, T.depth, T.width), CFrame.new(cx, beamY, z), "Ink", { material = SMOOTH })
	end
	-- The two rink lights, one under each side beam, on opposite sides: a soft downward cone (no shadows).
	for side, spot in { { x = cx - 11, z = sideZ[1] }, { x = cx + 11, z = sideZ[2] } } do
		local housing = make(rink, "Truss", "Light" .. side, Vector3.new(3, 0.8, 3), CFrame.new(spot.x, T.y - 0.2 + 0.0, spot.z), "Ink", { material = SMOOTH })
		local light = Instance.new("SurfaceLight")
		light.Name = "RinkLight"
		light.Face = Enum.NormalId.Bottom
		light.Angle = 150
		light.Range = 45
		light.Brightness = 1.4
		light.Color = Palette.Pearl
		light.Shadows = false
		light.Parent = housing
	end
end

-- A car in Lime neon tubes, standing on the south side beam and facing +x: eight outline tubes, two tyres, two bumpers, a trolley pole and its spark.
local PICTO_TUBES = {
	{ -6, 1.2, 6, 1.2 }, -- floor of the body
	{ 6, 1.2, 6, 3.4 }, -- front
	{ -6, 1.2, -6, 3.4 }, -- rear
	{ 6, 3.4, 2.5, 3.4 }, -- hood
	{ -6, 3.4, -2.5, 3.4 }, -- boot
	{ 2.5, 3.4, 1, 5.4 }, -- windscreen
	{ 1, 5.4, -1, 5.4 }, -- roof
	{ -1, 5.4, -2.5, 3.4 }, -- rear window
	{ 6.7, 2.0, 6.7, 2.9 }, -- front bumper
	{ -6.7, 2.0, -6.7, 2.9 }, -- rear bumper
	{ -1.8, 5.4, -3.2, 7.0 }, -- the pole
}
local PICTO_DISCS = { { 3.8, 0.95, 1.9 }, { -3.8, 0.95, 1.9 }, { -3.2, 7.0, 0.9 } } -- front tyre, rear tyre, the spark at the pole's tip

local function buildPictogram(rink: Instance)
	local O = Plan.Outer
	local T = Plan.Truss
	local cx, cz = (O.minX + O.maxX) / 2, (O.minZ + O.maxZ) / 2 + 9
	local base = CFrame.new(cx, T.y + T.depth, cz + T.width / 2 + 0.05)
	local tube = 0.45
	for n, s in PICTO_TUBES do
		local dx, dy = s[3] - s[1], s[4] - s[2]
		local len = math.sqrt(dx * dx + dy * dy) + tube * 0.8
		make(
			rink,
			"Pictogram",
			"Tube" .. n,
			Vector3.new(len, tube, tube),
			base * CFrame.new((s[1] + s[3]) / 2, (s[2] + s[4]) / 2, 0) * CFrame.Angles(0, 0, math.atan2(dy, dx)),
			"Lime",
			{ material = NEON }
		)
	end
	for n, d in PICTO_DISCS do
		make(
			rink,
			"Pictogram",
			if n == 3 then "Spark" else "Tyre" .. n,
			Vector3.new(tube, d[3], d[3]),
			base * CFrame.new(d[1], d[2], 0) * CFrame.Angles(0, math.pi / 2, 0),
			"Lime",
			{ shape = Enum.PartType.Cylinder, material = NEON }
		)
	end
end

-- Public --------------------------------------------------------------------------------------------------------------------------------

-- Builds the whole rink into `parent` (the venue folder) and returns the model. `find(name)` is the kit lookup tests pass; by default the
-- templates come from ServerStorage.ArcadeKit.
function BumperRinkDress.build(parent: Instance, find: ((string) -> Instance?)?): Model
	local rink = Instance.new("Model")
	rink.Name = Plan.Folder
	buildRink(rink, find)
	buildDeck(rink, find)
	for i, spot in Config.BumperCars.BenchSpots do
		buildBench(rink, i, spot)
	end
	local bin = Config.BumperCars.BinSpot
	make(rink, "Bin", "Bin", Vector3.new(1.8, 2.8, 1.8), CFrame.new(bin.x, Plan.DeckTop + 1.4, bin.z), "Ink", { collide = true })
	for _, bay in Plan.Bays do
		local car = buildCar(rink, find, bay)
		car:SetAttribute("Bay", bay.index)
		car:SetAttribute("Tint", bay.tint)
	end
	buildCanopy(rink)
	buildPictogram(rink)
	rink.Parent = parent
	-- Tag the cars once they stand in the world, so BumperCarService wires them through the tag signal and the scan at start.
	for _, bay in Plan.Bays do
		local car = rink:FindFirstChild("Car" .. bay.index)
		if car then
			CollectionService:AddTag(car, Config.BumperCars.CarTag)
		end
	end
	return rink
end

-- ServerStorage.BumperCarTemplate: a copy of car 1 with no tag and no Bay, which BumperCarService clones when a car is destroyed.
function BumperRinkDress.ensureTemplate(rink: Instance, storage: Instance?): Instance?
	local home = storage or ServerStorage
	local existing = home:FindFirstChild(Plan.CarTemplate)
	if existing then
		return existing
	end
	local source = rink:FindFirstChild("Car1")
	if not source then
		return nil
	end
	local template = source:Clone()
	template.Name = Plan.CarTemplate
	template:SetAttribute("Bay", nil)
	for _, tag in CollectionService:GetTags(template) do
		CollectionService:RemoveTag(template, tag)
	end
	template.Parent = home
	return template
end

-- Opens the Sky door: the venue attribute keeps WestAnnexBuild from putting its panel back, and the panel in the Shell goes. Returns
-- whether a panel was taken away.
function BumperRinkDress.openSkyDoor(venue: Instance): boolean
	venue:SetAttribute(Plan.SkyDoorOpenAttribute, true)
	local shell = venue:FindFirstChild("Shell")
	local panel = shell and shell:FindFirstChild("SkyDoorPanel")
	if panel then
		panel:Destroy()
		return true
	end
	return false
end

-- The switched-off ride: no way in and no sign that names it. Clears the open-door attribute (WestAnnexBuild then panels the Sky
-- door) and removes the door's frame and plates. Runs on each server's copy of the venue, so the saved place keeps them.
function BumperRinkDress.closeSkyDoor(venue: Instance)
	venue:SetAttribute(Plan.SkyDoorOpenAttribute, nil)
	local doorways = venue:FindFirstChild("Doorways")
	for _, child in if doorways then doorways:GetChildren() else {} do
		if string.find(child.Name, "LoungeSkyWall_opening1", 1, true) then
			child:Destroy()
		end
	end
end

-- Adds the rink to `venue` when it is missing (and opens the Sky door). Returns the model, or nil when the ride is switched off (the
-- Sky door is then closed) or the venue has no Sky Climb zone to put it in.
function BumperRinkDress.ensure(venue: Instance, find: ((string) -> Instance?)?, storage: Instance?): Model?
	if not Config.BumperCars.Enabled then
		BumperRinkDress.closeSkyDoor(venue)
		return nil
	end
	local existing = venue:FindFirstChild(Plan.Folder)
	local rink = if existing then existing :: Model else BumperRinkDress.build(venue, find)
	BumperRinkDress.ensureTemplate(rink, storage)
	BumperRinkDress.openSkyDoor(venue)
	return rink
end

return BumperRinkDress
