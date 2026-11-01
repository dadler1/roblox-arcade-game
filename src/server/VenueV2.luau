--!nonstrict
-- The redesigned venue as a GREY BLOCKOUT (docs/arcade-redesign.md, stage VR1), built from the
-- pure layout data in Shared/VenueLayout ("redesign") through Shared/VenueBlockout.
--
-- It is built in the LIVE place, beside the old venue, at +Config.Venue.StagedOffsetX on X
-- (Workspace.VenueV2), and stays inert until VR9's cutover: its stations have the same names,
-- GameType attributes, seats, Body and Screen as the live ones but carry NO tags (not
-- GameStation, not VenueWheel, not MogChallengePad), its spawn is disabled and its arena group
-- is called MogArena_Staged, so nothing the live game finds by tag or name sees a duplicate.
-- `VenueV2.cutover` moves it to its final place and switches all of that on.
--
-- Nothing here assumes rectangles: floors are polygons (one Part for a rectangle, wedge
-- triangles otherwise), walls are polylines with doors cut where the layout's gates cross
-- them, and every zone, station and hook name comes from the layout. The mog arena bowl is
-- the exception: it is built from layout.arena and layout.hooks and needs the fields
-- VenueLayout gives them.
--
-- Tree (under the root folder):
--   Shell/      Ground, Wall_*, Ceiling_* (transparent, no collision), the dome skirt
--   Zones/      BO_<Zone> models: a Floor part and the zone's tinted landmark boxes
--   Aisles/     lightly marked floor strips for the loop and aisles
--   Lobby/      Spawn, gate frames
--   Arcade/     <Zone>/<station> and <Zone>/Reserved_*, and MogArena (MogArena_Staged while staged)
--   BoardCafe/  the nine board tables and party booths
--   FoodCourt/  the snack counter with six SnackStool seats;  ShowLounge/ the stage and ramp
-- No lights: the blockout is lit by the place's own lighting.

local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)
-- A copy of VenueBlockout next to this module wins (the Studio snippet clones fresh copies into a
-- temp folder; the real one lives in ReplicatedStorage.Shared).
local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local Venue = require(script.Parent.Venue)

local VenueV2 = {}

local ARENA, STAGED_ARENA = VenueBlockout.ARENA, VenueBlockout.STAGED_ARENA
local SMOOTH = Enum.Material.SmoothPlastic
local FLOOR_THICKNESS = 0.5
local NESTED_LIFT = 0.1 -- a zone inside a bigger one sits this much above it
local ATTRIBUTE_POSITIONS = { Look = true } -- Vector3 attributes that are positions, so the cutover moves them

local function grey(v: number): Color3
	return Color3.fromRGB(v, v, v)
end
local GROUND, WALL, GLASS, PLANTER, AISLE = grey(70), grey(128), Color3.fromRGB(160, 178, 190), grey(150), grey(165)
local SEAT_GREY, STATION_GREY, RESERVED = grey(95), grey(135), grey(155)

-- Station shells ------------------------------------------------------------------------

-- Parts the live station builders add for looks only; the blockout drops them.
local DETAIL = {
	Square = true,
	Hole = true,
	Pit = true,
	MancalaBoard = true,
	Frame = true,
	Puck = true,
	Mallet = true,
	CenterLine = true,
	Rail = true,
	Label = true,
	Glow = true,
	Wheel = true,
}

-- Makes a station built by the live builders a plain grey shell: no lights, no GUIs, none of the
-- decoration, one grey for the body and one for the seats. Body, Screen, Marquee and the seats stay.
local function greyOut(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("BillboardGui") or (d:IsA("BasePart") and DETAIL[d.Name]) then
			d:Destroy()
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Material = SMOOTH
			d.Color = if d:IsA("Seat") then SEAT_GREY else STATION_GREY
			if d.Name == "Screen" then
				d.Transparency = 0
			end
		end
	end
end

local BOARD_GAMES = { Checkers = true, Mancala = true, FourInRow = true }
local CABINET_GAMES = { Snake = true, SnackDrop = true, RunEscape = true, BrickBuddies = true }

local function buildStation(parent: Instance, slot: any, cf: CFrame): Model
	local gameType = slot.gameType
	local n = tonumber(string.match(slot.name, "(%d+)$"))
	if BOARD_GAMES[gameType] then
		Venue.boardTable(parent, gameType, n, cf)
	elseif CABINET_GAMES[gameType] then
		Venue.cabinet(parent, gameType, n, cf)
	elseif gameType == "SpellVolley" then
		Venue.airHockeyTable(parent, n, cf)
	elseif gameType == "BasketToss" then
		Venue.hoopGame(parent, n, cf, Color3.fromRGB(255, 140, 50))
	elseif gameType == "MountainRacers" then
		Venue.racingRig(parent, n, cf)
	else
		error("VenueV2 has no station shell for " .. tostring(gameType))
	end
	local model = parent:FindFirstChild(slot.name)
	assert(model and model:IsA("Model"), "the station builder made no model called " .. slot.name)
	greyOut(model)
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- a seat and its prompt arrive together
	end)
	return model
end

-- Floors and walls from shapes ----------------------------------------------------------

local function newFolder(name: string, parent: Instance?): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function newModel(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- A flat triangle, `thickness` deep along its normal, from two WedgeParts (the same construction as the
-- live prize wheel's, but solid so it can be walked on).
local function slabTriangle(parent: Instance, name: string, a: Vector3, b: Vector3, c: Vector3, thickness: number, color: Color3, extra: { [string]: any }?)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local made = {}
	local function wedge(size: Vector3, cf: CFrame)
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Anchored = true
		w.Material = SMOOTH
		w.Color = color
		w.Size = size
		w.CFrame = cf
		if extra then
			for k, v in extra do
				(w :: any)[k] = v
			end
		end
		w.Parent = parent
		table.insert(made, w)
	end
	wedge(Vector3.new(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(Vector3.new(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
	return made
end

-- The point of a polygon farthest from its edges (a good place for a marker), searched on a grid.
local function innerPoint(poly: { any }): (number, number)
	local bb = VenueBlockout.bbox(poly)
	local best, bx, bz = -1, (bb.x0 + bb.x1) / 2, (bb.z0 + bb.z1) / 2
	local x = bb.x0
	while x <= bb.x1 do
		local z = bb.z0
		while z <= bb.z1 do
			if VenueBlockout.contains(poly, x, z) then
				local nearest = math.huge
				for i = 1, #poly do
					local p, q = poly[i], poly[i % #poly + 1]
					local dx, dz = q[1] - p[1], q[2] - p[2]
					local t = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / math.max(dx * dx + dz * dz, 1e-9), 0, 1)
					nearest = math.min(nearest, math.sqrt((x - p[1] - dx * t) ^ 2 + (z - p[2] - dz * t) ^ 2))
				end
				if nearest > best then
					best, bx, bz = nearest, x, z
				end
			end
			z += 4
		end
		x += 4
	end
	return bx, bz
end

type Ctx = { off: number, layout: any, staged: boolean }

-- A box from an x0..x1, y0..y1, z0..z1 range (layout coordinates).
local function rangeBox(ctx: Ctx, parent: Instance, name: string, r: any, y0: number, y1: number, color: Color3, extra: { [string]: any }?): Part
	return Venue.box(
		parent,
		name,
		Vector3.new(r.x1 - r.x0, y1 - y0, r.z1 - r.z0),
		CFrame.new((r.x0 + r.x1) / 2 + ctx.off, (y0 + y1) / 2, (r.z0 + r.z1) / 2),
		color,
		SMOOTH,
		extra
	)
end

-- Fills a polygon (minus holes) with a floor or ceiling slab whose top is at `top`. A rectangle
-- (with rectangular holes) is made of Parts; anything else of wedge triangles. The first piece is
-- named `name`; the rest `name .. "Piece"`. Returns the parts.
local function fillPolygon(
	ctx: Ctx,
	parent: Instance,
	name: string,
	poly: { any },
	holes: { any }?,
	top: number,
	thickness: number,
	color: Color3,
	extra: { [string]: any }?
): { any }
	local parts = {}
	local function nameFor(): string
		return if #parts == 0 then name else name .. "Piece"
	end
	local outerRect = VenueBlockout.asRect(poly)
	local holeRects = {}
	local allRects = outerRect ~= nil
	local holeList: { any } = holes or {}
	for _, h in holeList do
		local hr = VenueBlockout.asRect(h)
		if hr then
			table.insert(holeRects, hr)
		else
			allRects = false
		end
	end
	if allRects then
		for _, r in VenueBlockout.rectMinus(outerRect, holeRects) do
			table.insert(parts, rangeBox(ctx, parent, nameFor(), r, top - thickness, top, color, extra))
		end
		return parts
	end
	local triangles = VenueBlockout.triangulate(poly, holes)
	local y = top - thickness / 2
	for _, t in triangles do
		local a, b, c = Vector3.new(t[1][1] + ctx.off, y, t[1][2]), Vector3.new(t[2][1] + ctx.off, y, t[2][2]), Vector3.new(t[3][1] + ctx.off, y, t[3][2])
		for _, w in slabTriangle(parent, name .. "Piece", a, b, c, thickness, color, extra) do
			table.insert(parts, w)
		end
	end
	-- A marker called `name` for anything that looks the floor up by name (DevCommands teleport).
	local mx, mz = innerPoint(poly)
	local marker = Venue.deco(parent, name, Vector3.new(1, 0.2, 1), CFrame.new(mx + ctx.off, top - 0.1, mz), color)
	marker.Transparency = 1
	table.insert(parts, 1, marker)
	return parts
end

-- Walls ----------------------------------------------------------------------------------

local function buildWalls(ctx: Ctx, shell: Instance)
	local layout = ctx.layout
	local walls = VenueBlockout.walls(layout)
	local cuts = VenueBlockout.openings(layout, walls)
	local byWall = {}
	for _, c in cuts do
		byWall[c.wall] = byWall[c.wall] or {}
		byWall[c.wall][c.segment] = byWall[c.wall][c.segment] or {}
		table.insert(byWall[c.wall][c.segment], c)
	end
	local count = 0
	for _, w in walls do
		local t = VenueBlockout.wallThickness(w)
		for si = 1, #w.points - 1 do
			local p, q = w.points[si], w.points[si + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local ux, uz = dx / len, dz / len
			local yaw = math.atan2(dx, dz)
			for _, piece in VenueBlockout.segmentPieces(len, w.y0, w.h, (byWall[w.name] and byWall[w.name][si]) or {}) do
				local from, to = piece.from, piece.to
				if from <= 0 then
					from -= t / 2 -- square the corners
				end
				if to >= len then
					to += t / 2
				end
				local mid = (from + to) / 2
				count += 1
				local part = Venue.box(
					shell,
					("Wall_%s_%d"):format(w.name, count),
					Vector3.new(t, piece.y1 - piece.y0, to - from),
					CFrame.new(p[1] + ux * mid + ctx.off, (piece.y0 + piece.y1) / 2, p[2] + uz * mid) * CFrame.Angles(0, yaw, 0),
					if w.kind == "low" then PLANTER else WALL,
					SMOOTH
				)
				if w.kind == "glass" then
					part.Color, part.Transparency = GLASS, 0.6
				elseif w.kind == "skirt" then
					part.Transparency, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = 0.85, false, false, false, false
				end
			end
		end
	end
	return cuts
end

local function buildCeilings(ctx: Ctx, shell: Instance)
	local extra = { Transparency = 0.85, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	for _, c in VenueBlockout.ceilings(ctx.layout) do
		fillPolygon(ctx, shell, "Ceiling_" .. c.name, c.poly, c.holes, c.y + FLOOR_THICKNESS, FLOOR_THICKNESS, grey(150), extra)
	end
end

-- Zones: a model with a Floor and its landmarks -----------------------------------------------

local function accentOf(zone: string): Color3
	local a = VenueBlockout.Accents[zone] or { 150, 150, 150 }
	return Color3.fromRGB(a[1], a[2], a[3])
end

local function buildZones(ctx: Ctx, parent: Instance, arenaPit: any?)
	local layout = ctx.layout
	local polys = VenueBlockout.zonePolygons(layout)
	local nested = VenueBlockout.nestedZones(layout)
	local cutouts = VenueBlockout.cutouts(layout)
	local landmarks = VenueBlockout.landmarks(layout)
	local models = {}
	for _, name in VenueBlockout.zoneNames(layout) do
		local model = newModel(VenueBlockout.zoneModelName(name), parent)
		model:SetAttribute("Zone", name)
		models[name] = model
		if name == "MogArena" and arenaPit then
			arenaPit.Name = "Floor" -- the pit floor is the arena's floor (built with the bowl)
			arenaPit.Parent = model
		else
			local holes = {}
			for _, hole in cutouts[name] or {} do
				if polys[hole] then
					table.insert(holes, polys[hole])
				end
			end
			local top = if nested[name] then NESTED_LIFT else 0
			local thickness = if nested[name] then NESTED_LIFT else FLOOR_THICKNESS
			local shade = if nested[name] then 118 else (if name == "Arcade" then 82 else 112)
			for _, part in fillPolygon(ctx, model, "Floor", polys[name], holes, top, thickness, grey(shade)) do
				part.Parent = model
			end
		end
	end
	for _, lm in landmarks do
		local model = models[lm.zone]
		if model then
			local color = accentOf(lm.zone)
			local part
			if lm.shape == "cylinder" then
				part = Venue.cylinder(
					model,
					"Landmark_" .. lm.name,
					lm.h,
					lm.w,
					CFrame.new(lm.x + ctx.off, lm.y0 + lm.h / 2, lm.z),
					color,
					SMOOTH,
					not lm.overhead
				)
			else
				part =
					Venue.box(model, "Landmark_" .. lm.name, Vector3.new(lm.w, lm.h, lm.d), CFrame.new(lm.x + ctx.off, lm.y0 + lm.h / 2, lm.z), color, SMOOTH)
				part.CanCollide = not lm.overhead
			end
			part:SetAttribute("Landmark", lm.name)
		end
	end
end

local function buildAisles(ctx: Ctx, parent: Instance)
	for _, s in VenueBlockout.aisleStrips(ctx.layout) do
		local part = Venue.box(
			parent,
			"Aisle_" .. s.name,
			Vector3.new(s.width, 0.1, s.len),
			CFrame.new(s.cx + ctx.off, 0.15, s.cz) * CFrame.Angles(0, math.rad(s.yaw), 0),
			AISLE,
			SMOOTH,
			{ CanCollide = false, CanQuery = false, CanTouch = false }
		)
		part:SetAttribute("Aisle", s.aisle)
	end
end

-- The doors of the lobby's storefronts get a frame: two posts and a tinted header.
local FRAMED = { BoardCafe = true, FoodCourt = true, PrizeHall = true }

local function buildGateFrames(ctx: Ctx, parent: Instance, cuts: { any })
	local seen = {}
	for _, c in cuts do
		if FRAMED[c.gate] and not seen[c.gate] then
			seen[c.gate] = true
			local yaw = math.rad(c.yaw)
			local cf = CFrame.new(c.x + ctx.off, 0, c.z) * CFrame.Angles(0, yaw, 0)
			local color = accentOf(c.gate)
			for i, side in { -1, 1 } do
				Venue.box(parent, ("GatePost_%s_%d"):format(c.gate, i), Vector3.new(2, 16, 2), cf * CFrame.new(side * (c.width / 2 + 1), 8, 0), color, SMOOTH)
			end
			Venue.box(parent, "GateHeader_" .. c.gate, Vector3.new(c.width + 6, 4, 2.5), cf * CFrame.new(0, 18, 0), color, SMOOTH)
		end
	end
end

-- Furniture-sized blocks, ramps and stools placed by the zones ---------------------------------

local function rampCFrame(ctx: Ctx, r: any): (CFrame, Vector3)
	local from = Vector3.new(r.from.x + ctx.off, r.from.y, r.from.z)
	local to = Vector3.new(r.to.x + ctx.off, r.to.y, r.to.z)
	local mid = (from + to) / 2
	local lift = r.lift or -r.thickness / 2 -- a walking surface hangs below its line; a rail stands on it
	return CFrame.lookAt(mid, to) * CFrame.new(0, lift, 0), Vector3.new(r.width, r.thickness, (to - from).Magnitude)
end

local function buildRamp(ctx: Ctx, parent: Instance, r: any)
	local cf, size = rampCFrame(ctx, r)
	if r.kind == "glass" then
		local p = Venue.box(parent, r.name, size, cf, GLASS, SMOOTH)
		p.Transparency = 0.6
		return p
	end
	return Venue.box(parent, r.name, size, cf, grey(100), SMOOTH)
end

local function buildExtras(ctx: Ctx, root: Folder)
	local extras = VenueBlockout.extras(ctx.layout)
	local groups = {}
	local function group(name: string): Folder
		if not groups[name] then
			groups[name] = newFolder(name, root)
		end
		return groups[name]
	end
	for _, b in extras.boxes do
		rangeBox(ctx, group(b.group), b.name, b, b.y0, b.y1, grey(115))
	end
	for _, r in extras.ramps do
		buildRamp(ctx, group(r.group), r)
	end
	for _, s in extras.stools do
		-- A counter stool: ordinary seat, SnackStool attribute (what opens the snack menu once live).
		local g = group(s.group)
		Venue.box(g, s.name .. "Pole", Vector3.new(0.4, 3, 0.4), CFrame.new(s.x + ctx.off, 1.5, s.z), SEAT_GREY, SMOOTH)
		local seat = Instance.new("Seat")
		seat.Name = s.name
		seat.Anchored = true
		seat.Size = Vector3.new(1.8, 0.4, 1.8)
		seat.CFrame = CFrame.new(s.x + ctx.off, 3.2, s.z) * CFrame.Angles(0, math.rad(-90), 0)
		seat.Color = SEAT_GREY
		seat.Material = SMOOTH
		seat:SetAttribute("SnackStool", true)
		seat.Parent = g
	end
end

-- The mog arena -------------------------------------------------------------------------------

-- A small invisible part that marks a place (camera spot, crowd spot, prompt anchor).
local function ghost(parent: Instance, name: string, cf: CFrame, size: Vector3?): Part
	local p = Venue.deco(parent, name, size or Vector3.one, cf, Color3.new())
	p.Transparency = 1
	return p
end

local function persistent(model: Model)
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- the client reads these groups
	end)
end

local TIER_SHADES = { 122, 108 }

local function buildArena(ctx: Ctx, arcade: Instance): (Model, Part)
	local layout = ctx.layout
	local off = ctx.off
	local hooks = layout.hooks
	local arena = newModel(if ctx.staged then STAGED_ARENA else ARENA, arcade)
	local groups = {}
	local function group(name: string, role: string): Model
		if not groups[name] then
			groups[name] = newModel(name, arena)
			groups[name]:SetAttribute("Role", role)
		end
		return groups[name]
	end
	local data = VenueBlockout.arena(layout)
	local pit
	local tierIndex = 0
	for _, b in data.boxes do
		local parent = group(b.group, "Mog" .. b.group)
		local color = if b.kind == "tier"
			then grey(TIER_SHADES[tierIndex % 2 + 1])
			elseif b.kind == "stage" then grey(90)
			elseif b.kind == "glass" then GLASS
			elseif b.kind == "post" then grey(80)
			else grey(105)
		if b.kind == "tier" then
			tierIndex += 1
		end
		local part = rangeBox(ctx, parent, b.name, b, b.y0, b.y1, color)
		if b.kind == "glass" then
			part.Transparency = 0.6
		end
		if b.name == "PitFloor" then
			pit = part
		end
	end
	for _, r in data.ramps do
		buildRamp(ctx, group(r.group, "Mog" .. r.group), r)
	end

	-- Stage marks: Stage children with a Contestant attribute (TournamentService reads them).
	local stage = group("Stage", "MogStage")
	for i, m in hooks.stageMarks do
		local mark =
			Venue.cylinder(stage, "Mark" .. i, 0.1, 4.8, CFrame.new(m.x + off, m.y + 0.05, m.z), if i == 1 then grey(190) else grey(215), SMOOTH, false)
		mark:SetAttribute("Contestant", i)
	end

	-- The main screen: Screen.Display.ScreenGui with the labels TournamentService fills in.
	local screenGroup = group("Screen", "MogScreen")
	local s = hooks.screen
	local displayCf = CFrame.new(s.center.x + off, s.center.y, s.center.z + 0.65) * CFrame.Angles(0, math.rad(s.yaw) + math.pi, 0)
	local display = Venue.box(screenGroup, "Display", Vector3.new(s.width, s.height, 0.3), displayCf, grey(60), SMOOTH)
	Venue.mogScreenGui(display)
	for i, dx in { -(s.width / 2 - 2), s.width / 2 - 2 } do
		Venue.box(
			screenGroup,
			"Leg" .. i,
			Vector3.new(1.5, s.center.y - s.height / 2, 1.5),
			CFrame.new(s.center.x + dx + off, (s.center.y - s.height / 2) / 2, s.center.z),
			grey(80),
			SMOOTH
		)
	end

	-- Scoreboard and ribbons: grey stand-ins for the parts that copy the screen's labels (VR3).
	local mirrors = newModel("ScreenMirrors", arena)
	for _, m in hooks.screenMirrors do
		local alongX = string.find(m.name, "South", 1, true) ~= nil
		local size = if m.faces == 4
			then Vector3.new(m.width, m.height, m.width)
			elseif alongX then Vector3.new(m.width, m.height, 0.5)
			else Vector3.new(0.5, m.height, m.width)
		local part = Venue.deco(mirrors, m.name, size, CFrame.new(m.center.x + off, m.center.y, m.center.z), grey(70), SMOOTH)
		part:SetAttribute("Faces", m.faces)
	end

	-- Sign-up podium: the tournament manager attaches its prompt to PromptAnchor.
	local podium = group("Podium", "SignupPodium")
	local pa = hooks.podium.promptAnchor
	local podiumCf = CFrame.new(pa.x + off, 0, pa.z) * CFrame.Angles(0, math.rad(hooks.podium.yaw), 0)
	Venue.box(podium, "Base", Vector3.new(3.6, 3.6, 2.4), podiumCf * CFrame.new(0, 1.8, -1.4), grey(85), SMOOTH)
	Venue.deco(podium, "Top", Vector3.new(3.8, 0.3, 2.6), podiumCf * CFrame.new(0, 3.9, -1.4) * CFrame.Angles(math.rad(-12), 0, 0), grey(150), SMOOTH)
	ghost(podium, "PromptAnchor", CFrame.new(pa.x + off, pa.y, pa.z))

	-- Challenge pad: two foot marks inside a ring on the pit floor.
	local padData = hooks.challengePad
	local pad = group("ChallengePad", "ChallengePad")
	local surface = padData.center.y
	Venue.cylinder(
		pad,
		"RingOuter",
		0.25,
		padData.ringDiameter,
		CFrame.new(padData.center.x + off, surface + 0.125, padData.center.z),
		grey(190),
		SMOOTH,
		false
	)
	Venue.cylinder(
		pad,
		"RingInner",
		0.3,
		padData.ringDiameter - 1.2,
		CFrame.new(padData.center.x + off, surface + 0.15, padData.center.z),
		grey(70),
		SMOOTH,
		false
	)
	for i, m in padData.marks do
		local mark =
			Venue.cylinder(pad, "Mark" .. i, 0.1, 3, CFrame.new(m.x + off, surface + 0.35, m.z), if i == 1 then grey(190) else grey(215), SMOOTH, false)
		mark:SetAttribute("Contestant", i)
	end
	if ctx.staged then
		pad:SetAttribute("CutoverTag", Config.Venue.ChallengePadTag) -- FirstHint finds the pad by this tag, so it is added at the cutover
	else
		CollectionService:AddTag(pad, Config.Venue.ChallengePadTag)
	end

	-- Crowd spots for the NPC regulars, camera spots for the cutscene.
	local crowd = group("Crowd", "CrowdSpots")
	for _, c in hooks.crowdSpots do
		local target = if c.side == "South"
			then Vector3.new(c.x + off, c.y + 0.1, layout.arena.focus.z)
			else Vector3.new(layout.arena.focus.x + off, c.y + 0.1, c.z)
		local spot = ghost(crowd, c.name, CFrame.lookAt(Vector3.new(c.x + off, c.y + 0.1, c.z), target), Vector3.new(1, 0.2, 1))
		spot:SetAttribute("Side", c.side)
		spot:SetAttribute("Tier", c.tier)
	end
	local cameras = group("CameraSpots", "CameraSpots")
	for _, c in hooks.cameraSpots do
		local from = Vector3.new(c.from.x + off, c.from.y, c.from.z)
		local look = Vector3.new(c.look.x + off, c.look.y, c.look.z)
		local spot = ghost(cameras, "CameraSpot_" .. c.name, CFrame.lookAt(from, look))
		spot:SetAttribute("Look", look)
		if c.proposed then
			spot:SetAttribute("Proposed", true)
		end
	end

	-- Backstage: the walk-on tunnel (markers only for now) and where the next contestants wait.
	local backstage = newModel("Backstage", arena)
	backstage:SetAttribute("Role", "MogBackstage")
	local tunnel = newModel("Tunnel", backstage)
	for i, p in hooks.tunnel do
		ghost(tunnel, "TunnelPoint_" .. i, CFrame.new(p.x + off, p.y, p.z))
	end
	local nextUp = newModel("NextUpMarks", backstage)
	for i, p in hooks.nextUpMarks do
		local mark = ghost(nextUp, "Mark" .. i, CFrame.new(p.x + off, p.y, p.z))
		mark:SetAttribute("Contestant", i)
	end

	for _, name in { "Podium", "ChallengePad", "Screen", "CameraSpots" } do
		persistent(groups[name])
	end
	return arena, pit
end

-- Reserved slots and the spawn --------------------------------------------------------------------

local function folderAt(root: Instance, path: string): Instance
	local node = root
	for name in string.gmatch(path, "[^/]+") do
		node = node:FindFirstChild(name) or newFolder(name, node)
	end
	return node
end

local function buildSlots(ctx: Ctx, root: Folder)
	local layout = ctx.layout
	local shift = CFrame.new(ctx.off, 0, 0)
	for _, slot in layout.stations do
		local model = buildStation(folderAt(root, VenueBlockout.slotFolder(slot)), slot, shift * VenueLayout.toCFrame(slot.cf))
		model:SetAttribute("Zone", slot.zone)
		if ctx.staged then
			model:SetAttribute("CutoverTag", Config.Venue.StationTag)
		end
	end
	for _, slot in layout.reserved or {} do
		local fp = layout.footprints[slot.gameType]
		local base = Venue.deco(
			folderAt(root, VenueBlockout.slotFolder(slot)),
			slot.name,
			Vector3.new(fp.w, 0.2, fp.back + fp.front),
			shift * VenueLayout.toCFrame(slot.cf) * CFrame.new(0, 0.2, (fp.front - fp.back) / 2),
			RESERVED,
			SMOOTH
		)
		base.Transparency = 0.3
		base:SetAttribute("Reserved", true)
		base:SetAttribute("GameType", slot.gameType)
		base:SetAttribute("Wave", slot.wave)
	end
end

local function buildSpawn(ctx: Ctx, lobby: Instance)
	local sp = ctx.layout.spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 0.4, 12)
	spawn.CFrame = CFrame.new(sp.x + ctx.off, 0.3, sp.z) * CFrame.Angles(0, math.rad(sp.yaw), 0)
	spawn.Color = grey(190)
	spawn.Material = SMOOTH
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Enabled = not ctx.staged -- a staged spawn would put live players in the blockout
	spawn.Parent = lobby
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
end

-- Build ---------------------------------------------------------------------------------------------

-- Builds the blockout into `parent`. `offsetX` moves everything along X (default
-- Config.Venue.StagedOffsetX); `staged` (default true) makes it inert: no tags, spawn off, arena
-- named MogArena_Staged. A staged=false build at offset 0 is the finished venue as the cutover would
-- leave it. `layoutOverride` builds from another layout table (tests build reshaped ones).
-- Returns the root folder (Workspace.VenueV2 when staged).
function VenueV2.build(parent: Instance, offsetX: number?, staged: boolean?, layoutOverride: any?): Folder
	local layout = layoutOverride or VenueLayout.get("redesign")
	local ctx: Ctx = { off = if offsetX == nil then Config.Venue.StagedOffsetX else offsetX, layout = layout, staged = staged ~= false }
	local root = Instance.new("Folder")
	root.Name = if ctx.staged then Config.Venue.StagedFolder else "Venue"
	root:SetAttribute("Blockout", true)
	root:SetAttribute("Layout", layout.name)
	root:SetAttribute("OffsetX", ctx.off)
	if ctx.staged then
		root:SetAttribute("Staged", true) -- read by Venue's station builder: no GameStation tag
		root:SetAttribute("StagedLayoutVersion", layout.version)
	else
		root:SetAttribute("LayoutVersion", layout.version)
	end

	local shell = newFolder("Shell", root)
	local polys = VenueBlockout.zonePolygons(layout)
	local bounds = layout.bounds
	if not bounds then
		local all = {}
		for _, poly in polys do
			for _, p in poly do
				table.insert(all, p)
			end
		end
		bounds = VenueBlockout.bbox(all)
	end
	-- Ground under everything, so gaps between zones can be walked; the arena bowl is cut out of it.
	local arenaCut = {}
	if polys.MogArena then
		table.insert(arenaCut, polys.MogArena)
	end
	fillPolygon(ctx, shell, "Ground", VenueBlockout.polygon(bounds), arenaCut, -0.05, 1, GROUND)

	local cuts = buildWalls(ctx, shell)
	buildCeilings(ctx, shell)

	local arcade = folderAt(root, VenueBlockout.ARCADE)
	local _, pit = buildArena(ctx, arcade)
	local zones = newFolder("Zones", root)
	buildZones(ctx, zones, pit)
	buildAisles(ctx, newFolder("Aisles", root))
	local lobby = newFolder("Lobby", root)
	buildGateFrames(ctx, lobby, cuts)
	buildSpawn(ctx, lobby)
	buildSlots(ctx, root)
	buildExtras(ctx, root)

	root.Parent = parent
	return root
end

-- Tags --------------------------------------------------------------------------------------------------

-- Gives every station the GameStation tag (StationService, Boards and FirstHint then register it).
function VenueV2.tagStations(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and type(d:GetAttribute("GameType")) == "string" then
			CollectionService:AddTag(d, Config.Venue.StationTag)
		end
	end
end

-- Gives the other landmarks the tags the live game looks for (the challenge pad now; the prize wheel
-- when VR5 builds it), as listed in their CutoverTag attribute.
function VenueV2.tagLandmarks(root: Instance)
	for _, d in root:GetDescendants() do
		local tag = d:GetAttribute("CutoverTag")
		if type(tag) == "string" and tag ~= Config.Venue.StationTag then
			CollectionService:AddTag(d, tag)
		end
	end
end

function VenueV2.tagAll(root: Instance)
	VenueV2.tagStations(root)
	VenueV2.tagLandmarks(root)
end

-- Takes the tags the live game reacts to off everything under `root` (the staged venue, or the old
-- venue when it is retired at the cutover).
function VenueV2.untag(root: Instance)
	local tags = { Config.Venue.StationTag, Config.Venue.WheelTag, Config.Venue.ChallengePadTag }
	for _, d in root:GetDescendants() do
		for _, tag in tags do
			if CollectionService:HasTag(d, tag) then
				CollectionService:RemoveTag(d, tag)
			end
		end
	end
end

-- Cutover ----------------------------------------------------------------------------------------------------

-- Moves the staged venue to its final place and switches it on: every BasePart and every position
-- attribute shifts by -OffsetX, the stations and landmarks are tagged, the spawn is enabled, the arena
-- gets its real name, LayoutVersion is set and the folder is renamed Venue. Run it in Edit mode (at
-- VR9). If a Workspace.Venue exists it must be retired first: `retireOld` renames it Venue_Retired,
-- takes its tags off and moves it to ServerStorage. Returns a summary string.
function VenueV2.cutover(root: Instance, opts: { retireOld: boolean?, name: string? }?): string
	local options = opts or {}
	assert(root:GetAttribute("Staged") == true, "VenueV2.cutover needs the staged venue")
	local off = root:GetAttribute("OffsetX") or 0
	local old = workspace:FindFirstChild(options.name or "Venue")
	if old and old ~= root and not options.retireOld then
		error("Workspace.Venue exists: pass retireOld = true to retire it, or remove it first")
	end
	if old and old ~= root then
		VenueV2.untag(old)
		old.Name = "Venue_Retired"
		old.Parent = ServerStorage
	end
	local shifted = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = d.CFrame + Vector3.new(-off, 0, 0)
			shifted += 1
		end
		for name, value in d:GetAttributes() do
			if ATTRIBUTE_POSITIONS[name] and typeof(value) == "Vector3" then
				d:SetAttribute(name, value + Vector3.new(-off, 0, 0))
			end
		end
		if d:IsA("SpawnLocation") then
			d.Enabled = true
		end
	end
	local arcade = root:FindFirstChild(VenueBlockout.ARCADE)
	local arena = arcade and arcade:FindFirstChild(STAGED_ARENA)
	if arena then
		arena.Name = ARENA
	end
	VenueV2.tagAll(root)
	root:SetAttribute("Staged", nil)
	root:SetAttribute("OffsetX", 0)
	root:SetAttribute("StagedLayoutVersion", nil)
	root:SetAttribute("LayoutVersion", VenueLayout.get("redesign").version)
	root.Name = options.name or "Venue"
	return ("cutover: %d parts moved by %d, venue is now %s"):format(shifted, -off, root.Name)
end

-- Checks and numbers ----------------------------------------------------------------------------------------------

local function findPath(root: Instance, path: string): Instance?
	local node = root
	for name in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- The required names (VenueBlockout.requiredPaths) that are missing under `root`.
function VenueV2.missing(root: Instance, layoutOverride: any?): { string }
	local layout = layoutOverride or VenueLayout.get("redesign")
	local staged = root:GetAttribute("Staged") == true
	local out = {}
	for _, path in VenueBlockout.requiredPaths(layout, staged) do
		if not findPath(root, path) then
			table.insert(out, path)
		end
	end
	for _, slot in layout.stations do
		local model = findPath(root, VenueBlockout.slotFolder(slot) .. "/" .. slot.name)
		if model then
			for i = 1, Config.SeatsRequired[slot.gameType] do
				if not model:FindFirstChild("Seat" .. i) then
					table.insert(out, slot.name .. "/Seat" .. i)
				end
			end
		end
	end
	return out
end

-- Counts for the Studio snippet: { total, lights, guis, stations, reserved, zones = { [zone] = parts },
-- folders = { [folder] = parts } }. Zones are told by where a part stands (the smallest zone that has it).
function VenueV2.summary(root: Instance, layoutOverride: any?): any
	local layout = layoutOverride or VenueLayout.get("redesign")
	local off = root:GetAttribute("OffsetX") or 0
	local out = { total = 0, lights = 0, guis = 0, stations = 0, reserved = 0, tagged = 0, zones = {}, folders = {} }
	for _, d in root:GetDescendants() do
		if d:IsA("Light") then
			out.lights += 1
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			out.guis += 1
		elseif d:IsA("Model") and type(d:GetAttribute("GameType")) == "string" then
			out.stations += 1
			if CollectionService:HasTag(d, Config.Venue.StationTag) then
				out.tagged += 1
			end
		elseif d:IsA("BasePart") then
			out.total += 1
			if d:GetAttribute("Reserved") then
				out.reserved += 1
			end
			local p = d.CFrame.Position
			local zone = VenueBlockout.zoneAt(layout, p.X - off, p.Z) or "(outside)"
			out.zones[zone] = (out.zones[zone] or 0) + 1
			local top = d
			while top.Parent and top.Parent ~= root do
				top = top.Parent
			end
			out.folders[top.Name] = (out.folders[top.Name] or 0) + 1
		end
	end
	return out
end

return VenueV2
