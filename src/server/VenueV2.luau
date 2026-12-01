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
-- Nothing here assumes rectangles (layout v2 is an octagonal loop, a rotunda and chamfered rooms):
-- floors and ceilings are polygons (one Part for a rectangle, wedge triangles otherwise), walls are
-- polylines with doors cut where the layout's gates cross them, aisles are rotated strips, and every
-- zone, station and hook name comes from the layout. The rotunda is built from layout.arena (its
-- polygons and tier sectors) and layout.hooks.
--
-- Tree (under the root folder):
--   Shell/      Ground, Wall_*, the roof (Ceiling_* slabs, RoofHeader_*, RoofStep_*: Shared/RoofPlan; no collision), the doors' risers
--   Zones/      BO_<Zone> models: a Floor part and the zone's tinted landmark boxes
--   Columns/    the raceway colonnade, pilasters and the dome's columns
--   Aisles/     lightly marked floor strips for the loop and aisles
--   Lobby/      Spawn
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
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local ArenaDress = require(script.Parent:FindFirstChild("ArenaDress") or script.Parent.ArenaDress)
local ArcadeDress = require(script.Parent:FindFirstChild("ArcadeDress") or script.Parent.ArcadeDress)
local PrizeHallDress = require(script.Parent:FindFirstChild("PrizeHallDress") or script.Parent.PrizeHallDress)
local LobbyDress = require(script.Parent:FindFirstChild("LobbyDress") or script.Parent.LobbyDress)
local WestWingDress = require(script.Parent:FindFirstChild("WestWingDress") or script.Parent.WestWingDress)
local SurfaceDress = require(script.Parent:FindFirstChild("SurfaceDress") or script.Parent.SurfaceDress)
local FurnitureDress = require(script.Parent:FindFirstChild("FurnitureDress") or script.Parent.FurnitureDress)
local DoorwayDress = require(script.Parent:FindFirstChild("DoorwayDress") or script.Parent.DoorwayDress)
local GlassDress = require(script.Parent:FindFirstChild("GlassDress") or script.Parent.GlassDress)
local ZonePropDress = require(script.Parent:FindFirstChild("ZonePropDress") or script.Parent.ZonePropDress)
local VenueStyle = require(script.Parent:FindFirstChild("VenueStyle") or game.ReplicatedStorage.Shared.VenueStyle)
local RoofPlan = require(script.Parent:FindFirstChild("RoofPlan") or game.ReplicatedStorage.Shared.RoofPlan)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)

local VenueV2 = {}

local ARENA, STAGED_ARENA = VenueBlockout.ARENA, VenueBlockout.STAGED_ARENA
local SMOOTH = Enum.Material.SmoothPlastic
local FLOOR_THICKNESS = 0.5
local NESTED_LIFT = 0.1 -- a zone inside a bigger one sits this much above it
local ATTRIBUTE_POSITIONS = { Look = true } -- Vector3 attributes that are positions, so the cutover moves them

-- Every surface colour is a VenuePalette token (docs/venue-palette.md): the blockout's greys are gone.
local SURF = Palette.Surfaces
local GROUND, WALL, PLANTER, AISLE = Palette[SURF.Ground], Palette[SURF.Wall], Palette[SURF.LowWall], Palette[SURF.Aisle]
local COLUMN, RISER = Palette[SURF.Column], Palette[SURF.Riser]
local SEAT_GREY, STATION_GREY, RESERVED = Palette[SURF.Seat], Palette[SURF.Station], Palette.Violet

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

-- The marquee colour of each cabinet game (the identity colours of docs/arcade-redesign.md section 2).
local STATION_GLOW = {}
for gameType, token in Palette.GameColors do
	STATION_GLOW[gameType] = Palette[token] -- one table for the world and the UI (VenuePalette.GameColors)
end

-- Where each game starts in its look pool, so two games next to each other do not wear the same cabinet.
local KIT_SHIFT = { Snake = 0, SnackDrop = 1, RunEscape = 2, BrickBuddies = 0, MountainRacers = 0 }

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
		Venue.hoopGame(parent, n, cf, VenueStyle.Orange)
	elseif gameType == "MountainRacers" then
		Venue.racingRig(parent, n, cf)
	else
		error("VenueV2 has no station shell for " .. tostring(gameType))
	end
	local model = parent:FindFirstChild(slot.name)
	assert(model and model:IsA("Model"), "the station builder made no model called " .. slot.name)
	greyOut(model)
	if Config.Venue.DressStations then
		-- The generated shells (VR2/VR4); a station without a template stays a grey shell.
		local glow = STATION_GLOW[gameType] or Palette.Magenta
		VenueKit.dress(model, gameType, glow, tonumber(string.match(model.Name, "(%d+)$")), KIT_SHIFT[gameType])
		-- Basket Toss and Bagel Tennis have no Body: their meshes are visual skins over the builders' own parts.
		VenueKit.skin(model, gameType, glow)
	end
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
-- live prize wheel's, but solid so it can be walked on). The three points may be at different heights.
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

-- The point of a polygon farthest from its edges (a good place for a marker), searched on a grid. Points
-- inside `holes` (polygons) or `cuts` (rects) do not count, so the marker never sits over a pit or a trench.
local function innerPoint(poly: { any }, holes: { any }?, cuts: { any }?, accept: any?): (number, number)
	local bb = VenueBlockout.bbox(poly)
	local holeList: { any } = holes or {}
	local cutList: { any } = cuts or {}
	local best, bx, bz = -1, (bb.x0 + bb.x1) / 2, (bb.z0 + bb.z1) / 2
	local x = bb.x0
	while x <= bb.x1 do
		local z = bb.z0
		while z <= bb.z1 do
			local free = VenueBlockout.contains(poly, x, z) and (accept == nil or accept(x, z))
			for _, h in holeList do
				free = free and not VenueBlockout.contains(h, x, z)
			end
			for _, c in cutList do
				free = free and not (x > c.x0 - 1 and x < c.x1 + 1 and z > c.z0 - 1 and z < c.z1 + 1)
			end
			if free then
				local nearest = math.huge
				for _, ring in { poly, table.unpack(holeList) } do
					for i = 1, #ring do
						local p, q = ring[i], ring[i % #ring + 1]
						local dx, dz = q[1] - p[1], q[2] - p[2]
						local t = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / math.max(dx * dx + dz * dz, 1e-9), 0, 1)
						nearest = math.min(nearest, math.sqrt((x - p[1] - dx * t) ^ 2 + (z - p[2] - dz * t) ^ 2))
					end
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

type Ctx = { off: number, layout: any, staged: boolean, markerZone: string?, shell: Instance?, arena: boolean }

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

-- Fills triangles with a slab whose centre plane is at `y` (a number, or a function of x and z for a
-- sloping slab). The first piece is named `name`; the rest `name .. "Piece"`. Returns the parts.
local function fillTriangles(
	ctx: Ctx,
	parent: Instance,
	name: string,
	tris: { any },
	y: any,
	thickness: number,
	color: Color3,
	extra: { [string]: any }?
): { any }
	local parts = {}
	for _, t in tris do
		local pts = {}
		for i = 1, 3 do
			local yy = if type(y) == "function" then y(t[i][1], t[i][2]) else y
			pts[i] = Vector3.new(t[i][1] + ctx.off, yy, t[i][2])
		end
		-- "Tri" records the flat triangle (world x, z) the pair of wedges covers, for the raycast specs.
		local tri = ("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f"):format(pts[1].X, pts[1].Z, pts[2].X, pts[2].Z, pts[3].X, pts[3].Z)
		for _, w in slabTriangle(parent, name .. "Piece", pts[1], pts[2], pts[3], thickness, color, extra) do
			w:SetAttribute("Tri", tri)
			table.insert(parts, w)
		end
	end
	return parts
end

-- Fills a polygon (minus holes, minus rectangular `cuts`) with a floor or ceiling slab whose top is
-- at `top` (or whose top follows `topAt(x, z)`). A plain rectangle is one Part; anything else is
-- made of wedge triangles plus an invisible marker called `name` (for anything that looks the floor
-- up by name, like DevCommands teleport). Returns the parts.
local function fillPolygon(
	ctx: Ctx,
	parent: Instance,
	name: string,
	poly: { any },
	holes: { any }?,
	top: number,
	thickness: number,
	color: Color3,
	extra: { [string]: any }?,
	cuts: { any }?,
	topAt: any?
): { any }
	local holeList: { any } = holes or {}
	local cutList: { any } = cuts or {}
	local outerRect = VenueBlockout.asRect(poly)
	local allRects = outerRect ~= nil and #cutList == 0 and topAt == nil
	local holeRects = {}
	for _, h in holeList do
		local hr = VenueBlockout.asRect(h)
		if hr then
			table.insert(holeRects, hr)
		else
			allRects = false
		end
	end
	local parts = {}
	if allRects then
		for _, r in VenueBlockout.rectMinus(outerRect, holeRects) do
			table.insert(parts, rangeBox(ctx, parent, if #parts == 0 then name else name .. "Piece", r, top - thickness, top, color, extra))
		end
		return parts
	end
	local triangles = VenueBlockout.triangulate(poly, holeList)
	if #cutList > 0 then
		triangles = VenueBlockout.carve(triangles, cutList)
	end
	local y = if topAt
		then function(x: number, z: number): number
			return topAt(x, z) - thickness / 2
		end
		else top - thickness / 2
	parts = fillTriangles(ctx, parent, name, triangles, y, thickness, color, extra)
	local zoneName = ctx.markerZone
	local mx, mz = innerPoint(
		poly,
		holeList,
		cutList,
		if zoneName
			then function(x: number, z: number): boolean
				return VenueBlockout.zoneAt(ctx.layout, x, z) == zoneName -- the marker stands on this zone's own floor
			end
			else nil
	)
	local marker = Venue.deco(parent, name, Vector3.new(1, 0.2, 1), CFrame.new(mx + ctx.off, top - 0.1, mz), color)
	marker.Transparency = 1
	table.insert(parts, 1, marker)
	return parts
end

-- Walls ----------------------------------------------------------------------------------

local function accentOf(zone: string): Color3
	return Palette[Palette.ZoneAccents[zone] or "Trim"] -- landmark stand-ins and zone accents: a token per zone (VenuePalette.ZoneAccents)
end

local function buildWalls(ctx: Ctx, shell: Instance, models: { [string]: Model }): { any }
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
		local t = w.thickness
		local parent = shell
		if w.kind == "skirt" and models.MogArena then
			parent = models.MogArena -- the dome's LED ring belongs to the arena's landmarks
		end
		for si = 1, #w.points - 1 do
			local p, q = w.points[si], w.points[si + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local ux, uz = dx / len, dz / len
			local yaw = math.atan2(dx, dz)
			for _, piece in VenueBlockout.segmentPieces(len, w.y0, w.top, (byWall[w.name] and byWall[w.name][si]) or {}) do
				local from, to = piece.from, piece.to
				if from <= 0 then
					from -= t / 2 -- square the corners
				end
				if to >= len then
					to += t / 2
				end
				local mid = (from + to) / 2
				-- A glass wall stands on a 1-high kick plate.
				local kick = if w.kind == "glass" and w.h >= 6 and piece.y0 <= w.y0 + 1e-6 then 1 else 0
				local function add(y0: number, y1: number, glass: boolean)
					count += 1
					local part = Venue.box(
						parent,
						("Wall_%s_%d"):format(w.name, count),
						Vector3.new(t, y1 - y0, to - from),
						CFrame.new(p[1] + ux * mid + ctx.off, (y0 + y1) / 2, p[2] + uz * mid) * CFrame.Angles(0, yaw, 0),
						if w.kind == "low" then PLANTER else WALL,
						SMOOTH
					)
					if glass then
						-- a frosted tint on the Glass material (Config.Venue.Glass), so a pane still reads as glass in a dark room
						local look = Config.Venue.Glass
						part.Color, part.Material = Palette[look.Tint], Enum.Material[look.Material]
						part.Transparency = if y1 - y0 >= look.TallFrom then look.Transparency else look.RailTransparency
						part:SetAttribute("Glass", true)
					end
					return part
				end
				if kick > 0 then
					add(piece.y0, piece.y0 + kick, false)
				end
				local part = add(piece.y0 + kick, piece.y1, w.kind == "glass")
				if w.kind == "skirt" then
					part.Color = Palette.Violet
					part.Transparency, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = 0.5, false, false, false, false
					part:SetAttribute("Landmark", "DomeRing")
				end
			end
		end
	end
	return cuts
end

-- A right triangle (the right angle at `f`, legs to `a` and `b`, layout points) as ONE WedgePart lying flat with its
-- centre plane at height `y`: slabTriangle's first wedge with the foot of the altitude on the right angle.
local function slabWedge(
	ctx: Ctx,
	parent: Instance,
	name: string,
	f: { number },
	a: { number },
	b: { number },
	y: number,
	thickness: number,
	color: Color3,
	extra: { [string]: any }?
): WedgePart
	local F, A, B = Vector3.new(f[1] + ctx.off, y, f[2]), Vector3.new(a[1] + ctx.off, y, a[2]), Vector3.new(b[1] + ctx.off, y, b[2])
	local ab, ac, bc = B - A, F - A, F - B
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.Material = SMOOTH
	w.Color = color
	w.Size = Vector3.new(thickness, math.abs(ab:Dot(up)), math.abs(ab:Dot(back)))
	w.CFrame = CFrame.fromMatrix((A + B) / 2, right, up, back)
	if extra then
		for k, v in extra do
			(w :: any)[k] = v
		end
	end
	w.Parent = parent
	return w
end

-- The roof (Shared/RoofPlan): a continuous roof over the whole shell, in a few big parts, and the fascias that close it to the
-- walls and to the next roof. Every part is non-colliding, non-queryable and shadowless like the old slabs, so lighting, the camera
-- and the walk are unchanged; the slabs are called Ceiling_<zone>, the fascias RoofHeader_<wall> and RoofStep_<zones>.
local function buildRoof(ctx: Ctx, shell: Instance): any
	local P = RoofPlan.Params
	local plan = RoofPlan.build(ctx.layout)
	local extra = { Transparency = Config.Venue.CeilingTransparency, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	for _, slab in plan.slabs do
		local color, material = RoofPlan.colorOf(slab.token), Enum.Material[slab.material]
		local centre = slab.y + P.Thickness / 2
		local centreAt = if slab.slope
			then function(x: number, z: number): number
				return RoofPlan.heightAt(ctx.layout, slab.zone, x, z) + P.Thickness / 2
			end
			else centre
		for _, piece in slab.pieces do
			if piece.kind == "box" then
				local o = P.Overlap
				local part = Venue.box(
					shell,
					slab.name,
					Vector3.new(piece.x1 - piece.x0 + 2 * o, P.Thickness, piece.z1 - piece.z0 + 2 * o),
					CFrame.new((piece.x0 + piece.x1) / 2 + ctx.off, centre, (piece.z0 + piece.z1) / 2),
					color,
					material,
					extra
				)
				part:SetAttribute("Roof", slab.zone)
			elseif piece.kind == "wedge" then
				slabWedge(ctx, shell, slab.name, piece.r, piece.a, piece.b, centre, P.Thickness, color, extra).Material = material
			else
				for _, w in fillTriangles(ctx, shell, slab.name, { { piece.a, piece.b, piece.c } }, centreAt, P.Thickness, color, extra) do
					w.Name = slab.name
					w.Material = material
				end
			end
		end
	end
	for i, f in plan.fascias do
		local part = Venue.box(
			shell,
			("%s_%s_%d"):format(if f.kind == "header" then "RoofHeader" else "RoofStep", f.name, i),
			Vector3.new(f.thickness, f.y1 - f.y0, f.length),
			CFrame.new(f.x + ctx.off, (f.y0 + f.y1) / 2, f.z) * CFrame.Angles(0, f.yaw, 0),
			RoofPlan.colorOf(f.token),
			SMOOTH,
			extra
		)
		part:SetAttribute("Roof", f.zin)
	end
	return plan
end

-- Replaces the roof of a finished venue in place (the Studio script scripts/studio/roof-apply.luau, for the saved place): every
-- Ceiling_*, RoofHeader_* and RoofStep_* part of root.Shell is deleted and what buildRoof makes today is built. Returns the parts
-- removed and added. `root` is the venue folder (Workspace.Venue); the layout is the redesign's.
function VenueV2.rebuildRoof(root: Instance, layoutOverride: any?): (number, number)
	local shell = root:FindFirstChild("Shell")
	assert(shell, "VenueV2.rebuildRoof: no Shell folder in " .. root:GetFullName())
	-- the new roof is built apart first, so an error half way leaves the old roof where it is
	local staging = Instance.new("Folder")
	buildRoof({ off = root:GetAttribute("OffsetX") or 0, layout = layoutOverride or VenueLayout.get("redesign"), staged = false } :: any, staging)
	local removed = 0
	for _, d in shell:GetChildren() do
		if string.find(d.Name, "^Ceiling_") or string.find(d.Name, "^RoofHeader_") or string.find(d.Name, "^RoofStep_") then
			d:Destroy()
			removed += 1
		end
	end
	local added = #staging:GetChildren()
	for _, d in staging:GetChildren() do
		d.Parent = shell
	end
	staging:Destroy()
	return removed, added
end

-- Zones: a model with a Floor and its landmarks -----------------------------------------------

-- Every floor in the venue is cut where the walk-on tunnel's trench runs.
local function trenchCuts(ctx: Ctx, poly: { any }): { any }
	local trench = if ctx.arena then VenueBlockout.trench(ctx.layout) else nil -- R-0068: no arena, no tunnel trench
	if trench and VenueBlockout.rectTouches(poly, trench.cut) then
		return { trench.cut }
	end
	return {}
end

local function buildZones(ctx: Ctx, parent: Instance): { [string]: Model }
	local layout = ctx.layout
	local polys = VenueBlockout.zonePolygons(layout)
	local nested = VenueBlockout.nestedZones(layout)
	local cutouts = VenueBlockout.cutouts(layout)
	local bowl = if ctx.arena then VenueBlockout.bowlHole(layout) else nil -- R-0068: no arena, no pit hole; the arena zone gets a plain floor
	local models = {}
	for _, name in VenueBlockout.zoneNames(layout) do
		local model = newModel(VenueBlockout.zoneModelName(name), parent)
		model:SetAttribute("Zone", name)
		models[name] = model
		if name ~= "MogArena" or not bowl then -- the rotunda's floor is the pit (built with the bowl)
			local holes = {}
			for _, hole in cutouts[name] or {} do
				if hole == "MogArena" and bowl then
					table.insert(holes, bowl) -- only the bowl is cut out; the other children sit above the slab
				end
			end
			local lift = VenueLayout.floorY(layout, name)
			local top = if lift > 0 then lift elseif nested[name] then NESTED_LIFT else 0
			local thickness = if lift > 0 then lift + 0.05 elseif nested[name] then NESTED_LIFT else FLOOR_THICKNESS
			local floorColor = Palette[Palette.Floors[name] or "Carpet"]
			ctx.markerZone = name
			fillPolygon(ctx, model, "Floor", polys[name], holes, top, thickness, floorColor, nil, trenchCuts(ctx, polys[name]))
			ctx.markerZone = nil
		end
	end
	for _, lm in VenueBlockout.landmarks(layout) do
		local model = models[lm.zone]
		if model then
			-- A stand-in bigger than 8 studs is a large surface: a base token (Violet). Only small ones take the zone accent.
			local color = if math.max(lm.w, lm.h, lm.d) > 8 then Palette.Violet else accentOf(lm.zone)
			local base = VenueLayout.floorY(layout, lm.zone) + lm.y0
			local part
			if lm.shape == "cylinder" then
				part =
					Venue.cylinder(model, "Landmark_" .. lm.name, lm.h, lm.w, CFrame.new(lm.x + ctx.off, base + lm.h / 2, lm.z), color, SMOOTH, not lm.overhead)
			else
				part = Venue.box(model, "Landmark_" .. lm.name, Vector3.new(lm.w, lm.h, lm.d), CFrame.new(lm.x + ctx.off, base + lm.h / 2, lm.z), color, SMOOTH)
				part.CanCollide = not lm.overhead
			end
			part:SetAttribute("Landmark", lm.name)
		end
	end
	return models
end

-- A convex polygon that is exactly a rectangle, as { centre x, centre z, along x, along z, length, width } (the first edge's direction and length,
-- then the second's); nil otherwise.
local function asOrientedRect(poly: { any }): { number }?
	if #poly ~= 4 then
		return nil
	end
	local function edge(i: number): (number, number)
		local p, q = poly[i], poly[i % 4 + 1]
		return q[1] - p[1], q[2] - p[2]
	end
	local e1x, e1z = edge(1)
	local e2x, e2z = edge(2)
	local e3x, e3z = edge(3)
	local l1, l2 = math.sqrt(e1x * e1x + e1z * e1z), math.sqrt(e2x * e2x + e2z * e2z)
	if l1 < 1e-6 or l2 < 1e-6 or math.abs(e1x * e2x + e1z * e2z) > 1e-3 * l1 * l2 or math.abs(e2x * e3x + e2z * e3z) > 1e-3 * l2 * l2 then
		return nil
	end
	return { (poly[1][1] + poly[3][1]) / 2, (poly[1][2] + poly[3][2]) / 2, e1x / l1, e1z / l1, l1, l2 }
end

-- The floor strips for the loop and the aisles: VenueBlockout.aisleBlocks' mitred, non-overlapping pieces (the floor pass, 2026-11-03; the
-- old strips were squares that overlapped at every corner and poked past the ring's mitres). A piece that is a rectangle is one Part; any
-- other is wedge triangles. Where a piece crosses a raised floor (the Prize Hall) it is drawn again on that floor.
local function buildAisles(ctx: Ctx, parent: Instance)
	local layout = ctx.layout
	local polys = VenueBlockout.zonePolygons(layout)
	local flat = { CanCollide = false, CanQuery = false, CanTouch = false }
	for _, block in VenueBlockout.aisleBlocks(layout) do
		local rectInfo = asOrientedRect(block.poly)
		if rectInfo then
			local cx, cz, ux, uz, length, width = rectInfo[1], rectInfo[2], rectInfo[3], rectInfo[4], rectInfo[5], rectInfo[6]
			local part = Venue.box(
				parent,
				"Aisle_" .. block.name,
				Vector3.new(length, 0.1, width),
				CFrame.fromMatrix(Vector3.new(cx + ctx.off, 0.15, cz), Vector3.new(ux, 0, uz), Vector3.yAxis),
				AISLE,
				SMOOTH,
				flat
			)
			part:SetAttribute("Aisle", block.aisle)
		else
			for _, w in fillTriangles(ctx, parent, "Aisle_" .. block.name, VenueBlockout.fan(block.poly), 0.15, 0.1, AISLE, flat) do
				w:SetAttribute("Aisle", block.aisle)
			end
		end
		for zone, poly in polys do
			local lift = VenueLayout.floorY(layout, zone)
			if lift > 0 then
				for _, tri in VenueBlockout.triangulate(poly) do -- a zone may be concave: clip to each of its triangles
					local clipped = VenueBlockout.clipConvex(block.poly, tri)
					if #clipped >= 3 and math.abs(VenueBlockout.area(clipped)) > 0.5 then
						for _, w in fillTriangles(ctx, parent, "AisleRaised_" .. block.name, VenueBlockout.fan(clipped), lift + 0.1, 0.1, AISLE, flat) do
							w:SetAttribute("Aisle", block.aisle)
						end
					end
				end
			end
		end
	end
end

-- Rebuilds the aisle floor of a finished venue in place (the Studio script scripts/studio/arcade-floor.luau, for the saved place): the Aisles
-- folder's children are replaced by what buildAisles makes today. `root` is the venue folder (Workspace.Venue); the layout is the redesign's.
function VenueV2.rebuildAisles(root: Instance, layoutOverride: any?): number
	local folder = root:FindFirstChild("Aisles")
	assert(folder, "VenueV2.rebuildAisles: no Aisles folder in " .. root:GetFullName())
	folder:ClearAllChildren()
	buildAisles({ off = root:GetAttribute("OffsetX") or 0, layout = layoutOverride or VenueLayout.get("redesign"), staged = false } :: any, folder)
	return #folder:GetChildren()
end

-- Steps at the doors between floors of different heights (the Prize Hall's +1.2).
local function buildRisers(ctx: Ctx, parent: Instance, cuts: { any })
	for _, r in VenueBlockout.risers(ctx.layout, cuts) do
		Venue.box(
			parent,
			r.name,
			Vector3.new(r.d, r.top, r.w), -- the step is r.d deep across the wall and r.w wide along it (the part's z runs along the wall, as for the wall pieces)
			CFrame.new(r.x + ctx.off, r.top / 2, r.z) * CFrame.Angles(0, math.rad(r.yaw), 0),
			RISER,
			SMOOTH
		)
	end
end

-- Columns: the layout's (raceway, pilasters) and the dome's.
local function buildColumns(ctx: Ctx, parent: Instance)
	local list = {}
	for _, c in ctx.layout.columns or {} do
		table.insert(list, c)
	end
	for _, c in ctx.layout.arena and ctx.layout.arena.columns or {} do
		table.insert(list, c)
	end
	for _, c in list do
		local y0 = VenueBlockout.floorAt(ctx.layout, c.x, c.z)
		if c.shape == "round" then
			Venue.cylinder(parent, c.name, c.h, c.size, CFrame.new(c.x + ctx.off, y0 + c.h / 2, c.z), COLUMN, SMOOTH, true)
		else
			Venue.box(parent, c.name, Vector3.new(c.size, c.h, c.size), CFrame.new(c.x + ctx.off, y0 + c.h / 2, c.z), COLUMN, SMOOTH)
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
		local p = Venue.box(parent, r.name, size, cf, Palette[Config.Venue.Glass.Tint], (Enum.Material :: any)[Config.Venue.Glass.Material])
		p.Transparency = Config.Venue.Glass.RailTransparency
		p:SetAttribute("Glass", true)
		return p
	end
	return Venue.box(parent, r.name, size, cf, RISER, SMOOTH)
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
		rangeBox(ctx, group(b.group), b.name, b, b.y0, b.y1, COLUMN)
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
		seat.CFrame = CFrame.new(s.x + ctx.off, 3.2, s.z) * CFrame.Angles(0, math.rad(90), 0)
		seat.Color = SEAT_GREY
		seat.Material = SMOOTH
		seat:SetAttribute("SnackStool", true)
		seat.Parent = g
	end
end

-- The walk-on tunnel as a physical trench: a ramp down from Backstage to the dip under the north loop and
-- a ramp up to the stage deck, between two walls, with a roof where the loop passes over it.
local function buildTrench(ctx: Ctx, parent: Instance, trench: any)
	local pts = trench.points
	local w = trench.half * 2
	buildRamp(ctx, parent, { name = "TrenchDown", from = pts[1], to = pts[2], width = w, thickness = 0.5, kind = "floor" })
	buildRamp(ctx, parent, { name = "TrenchUp", from = pts[2], to = pts[3], width = w, thickness = 0.5, kind = "floor" })
	local depth = math.min(pts[1].y, pts[2].y, pts[3].y) - 0.5
	for i, x in { trench.cx - trench.half, trench.cx + trench.half } do
		rangeBox(ctx, parent, "TrenchWall" .. i, VenueBlockout.rect(x - 0.2, x + 0.2, trench.cut.z0, trench.cut.z1), depth, 0, COLUMN)
	end
	if trench.roof then
		rangeBox(ctx, parent, "TrenchRoof", trench.roof, -0.5, 0, COLUMN) -- the north loop passes over the dip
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

local TIER_COLORS = { Palette.Trim, Palette.Wall }
local KIND_COLOR = { floor = Palette.Wall, stage = Palette.Trim, deck = Palette.Trim, post = Palette.Body }

local function buildArena(ctx: Ctx, arcade: Instance, zoneModel: Model?, trench: any?): Model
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
	local a = layout.arena
	for _, pr in data.prisms do
		local parent = group(pr.group, "Mog" .. pr.group)
		local color = if pr.kind == "tier" then TIER_COLORS[pr.tier % 2 + 1] else KIND_COLOR[pr.kind] or Palette.Trim
		if pr.name == "PitFloor" and zoneModel then
			fillPolygon(ctx, zoneModel, "Floor", pr.poly, nil, pr.y1, pr.y1 - pr.y0, color) -- BO_MogArena.Floor
		elseif pr.tris then
			fillTriangles(ctx, parent, pr.name, pr.tris, (pr.y0 + pr.y1) / 2, pr.y1 - pr.y0, color)
		else
			fillPolygon(ctx, parent, pr.name, pr.poly, nil, pr.y1, pr.y1 - pr.y0, color, nil, pr.cuts)
		end
	end
	for _, b in data.boxes do
		rangeBox(ctx, group(b.group, "Mog" .. b.group), b.name, b, b.y0, b.y1, KIND_COLOR[b.kind] or Palette.Trim)
	end
	for _, r in data.ramps do
		buildRamp(ctx, group(r.group, "Mog" .. r.group), r)
	end
	if trench then
		buildTrench(ctx, group("TunnelTrench", "MogTunnelTrench"), trench)
	end

	-- Stage marks: Stage children with a Contestant attribute (TournamentService reads them).
	local stage = group("Stage", "MogStage")
	for i, m in hooks.stageMarks do
		local mark =
			Venue.cylinder(stage, "Mark" .. i, 0.1, 4.8, CFrame.new(m.x + off, m.y + 0.05, m.z), if i == 1 then Palette.Lilac else Palette.Pearl, SMOOTH, false)
		mark:SetAttribute("Contestant", i)
	end

	-- The main screen: Screen.Display.ScreenGui with the labels TournamentService fills in.
	local screenGroup = group("Screen", "MogScreen")
	local s = hooks.screen
	local displayCf = CFrame.new(s.center.x + off, s.center.y, s.center.z + 0.65) * CFrame.Angles(0, math.rad(s.yaw) + math.pi, 0)
	local display = Venue.box(screenGroup, "Display", Vector3.new(s.width, s.height, 0.3), displayCf, Palette.Ink, SMOOTH)
	Venue.mogScreenGui(display)
	for i, dx in { -(s.width / 2 - 2), s.width / 2 - 2 } do
		Venue.box(
			screenGroup,
			"Leg" .. i,
			Vector3.new(1.5, s.center.y - s.height / 2, 1.5),
			CFrame.new(s.center.x + dx + off, (s.center.y - s.height / 2) / 2, s.center.z),
			Palette.Body,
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
		local part = Venue.deco(mirrors, m.name, size, CFrame.new(m.center.x + off, m.center.y, m.center.z), Palette.Ink, SMOOTH)
		part:SetAttribute("Faces", m.faces)
	end

	-- Sign-up podium: the tournament manager attaches its prompt to PromptAnchor.
	local podium = group("Podium", "SignupPodium")
	local pa = hooks.podium.promptAnchor
	local podiumCf = CFrame.new(pa.x + off, 0, pa.z) * CFrame.Angles(0, math.rad(hooks.podium.yaw), 0)
	Venue.box(podium, "Base", Vector3.new(3.6, 3.6, 2.4), podiumCf * CFrame.new(0, 1.8, -1.4), Palette.Trim, SMOOTH)
	Venue.deco(podium, "Top", Vector3.new(3.8, 0.3, 2.6), podiumCf * CFrame.new(0, 3.9, -1.4) * CFrame.Angles(math.rad(-12), 0, 0), Palette.Violet, SMOOTH)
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
		Palette.Lilac,
		SMOOTH,
		false
	)
	Venue.cylinder(
		pad,
		"RingInner",
		0.3,
		padData.ringDiameter - 1.2,
		CFrame.new(padData.center.x + off, surface + 0.15, padData.center.z),
		Palette.Ink,
		SMOOTH,
		false
	)
	for i, m in padData.marks do
		local mark =
			Venue.cylinder(pad, "Mark" .. i, 0.1, 3, CFrame.new(m.x + off, surface + 0.35, m.z), if i == 1 then Palette.Lilac else Palette.Pearl, SMOOTH, false)
		mark:SetAttribute("Contestant", i)
	end
	if ctx.staged then
		pad:SetAttribute("CutoverTag", Config.Venue.ChallengePadTag) -- FirstHint finds the pad by this tag, so it is added at the cutover
	else
		CollectionService:AddTag(pad, Config.Venue.ChallengePadTag)
	end

	-- Crowd spots for the NPC regulars (they face the focus), camera spots for the cutscene.
	local crowd = group("Crowd", "CrowdSpots")
	for _, c in hooks.crowdSpots do
		local spot = ghost(
			crowd,
			c.name,
			CFrame.lookAt(Vector3.new(c.x + off, c.y + 0.1, c.z), Vector3.new(a.focus.x + off, c.y + 0.1, a.focus.z)),
			Vector3.new(1, 0.2, 1)
		)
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

	-- Backstage: the walk-on tunnel (the trench above is its floor) and where the next contestants wait.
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
	if Config.Venue.DressArena then
		-- The film set (VR3): stage fascia, screen frame, scoreboard cage, trusses and lights, backdrop.
		ArenaDress.dress(arena, ctx.shell, ctx)
	end
	return arena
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
		-- Arcade floor pass (2026-11-03): a reserved slot is a marker, not a floor slab. The dark plate with a lit inset on it read as two
		-- overlapping rectangles, six lanes of them across the Sports Court. The part keeps its name, size, position and attributes (the
		-- contract and the future station read them) but is invisible; the floor round it is dressed by ArcadeFloorPlan's pockets, which
		-- keep clear of every reserved footprint. PrizeHallDress turns the claw slots' plates back into plain platforms.
		base.Transparency = 1
		base.CanCollide = false
		base.CanQuery = false
		base.CanTouch = false
		folderAt(root, VenueBlockout.ARCADE .. "/" .. VenueBlockout.PAD_INSETS) -- the folder stays (the budget row and the Prize Hall read it); it holds no inset any more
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
	spawn.Color = Palette.LilacDeep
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
-- `opts.arena = false` (R-0068: the stadium is off for launch, Config.AuraBattles.Live) builds no MogArena, no pit hole and no
-- tunnel trench, and the arena zone gets a plain floor; the default builds the arena.
function VenueV2.build(parent: Instance, offsetX: number?, staged: boolean?, layoutOverride: any?, opts: { arena: boolean? }?): Folder
	local layout = layoutOverride or VenueLayout.get("redesign")
	local ctx: Ctx = {
		off = if offsetX == nil then Config.Venue.StagedOffsetX else offsetX,
		layout = layout,
		staged = staged ~= false,
		arena = not (opts and opts.arena == false),
	}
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
	ctx.shell = shell
	local trench = if ctx.arena then VenueBlockout.trench(layout) else nil
	-- Ground under everything, so gaps between zones can be walked; the arena bowl is cut out of it.
	local outline = VenueBlockout.polygon(layout.shell or layout.bounds)
	local bowl = if ctx.arena then VenueBlockout.bowlHole(layout) else nil
	fillPolygon(ctx, shell, "Ground", outline, if bowl then { bowl } else {}, -0.05, 1, GROUND, nil, trenchCuts(ctx, outline))

	local zones = newFolder("Zones", root)
	local models = buildZones(ctx, zones)
	local cuts = buildWalls(ctx, shell, models)
	buildRoof(ctx, shell)
	buildRisers(ctx, shell, cuts)
	buildColumns(ctx, newFolder("Columns", root))

	local arcade = folderAt(root, VenueBlockout.ARCADE)
	if ctx.arena then
		buildArena(ctx, arcade, models.MogArena, trench)
	end
	buildAisles(ctx, newFolder("Aisles", root))
	buildSpawn(ctx, newFolder("Lobby", root))
	buildSlots(ctx, root)
	buildExtras(ctx, root)
	if Config.Venue.DressArcade then
		-- The Arcade floor (VR4): facade arch, section blades, joystick, Memphis shapes, loop LEDs, gold path, benches and bins.
		ArcadeDress.dress(root, ctx)
	end
	if Config.Venue.DressPrizeHall then
		-- The Prize Hall, photo corner and ticket mascot (VR5): wheel dais, counter, shelves, muncher, claw-slot benches, booths.
		PrizeHallDress.dress(root, ctx)
	end
	if Config.Venue.DressLobby then
		-- The lobby promenade, the food court and the board cafe (VR6): terrazzo, palms, storefront gates, the diner counter and cone, the cafe rugs and dice.
		LobbyDress.dress(root, ctx)
	end
	if Config.Venue.DressWestWing then
		-- The Show Lounge, Jam Rooms, Sky Climb atrium and Back Hall, and the last blockout landmarks (VR7).
		WestWingDress.dress(root, ctx)
	end
	if Config.Venue.SkinSeats or Config.Venue.DinerCounter then
		-- Generated stools on the cabinets' and the snack bar's seats and the lobby's mall bench (batch 1 of the mesh and material plan); the seats keep their names, tags and prompts.
		FurnitureDress.dress(root, ctx, nil, { seats = Config.Venue.SkinSeats, diner = Config.Venue.DinerCounter })
	end
	if Config.Venue.SurfaceMaterials then
		-- Real materials on the floors, walls, columns and stage decks, and the tunnel's pylon (batch 1 of the mesh and material plan); last, because walls keep the colour the dressing gave them.
		SurfaceDress.dress(root, ctx)
	end
	if Config.Venue.DressGlass then
		-- Wayfinding polish (2026-11-03): every glass pane gets a lit edge, the tall ones a frosted band and mullions, so glass reads as glass.
		GlassDress.dress(root)
	end
	if Config.Venue.DressDoorways then
		-- Wayfinding polish (2026-11-03): a neon frame on the gates that had none and a neon sign over each doorway naming the room beyond.
		DoorwayDress.dress(root, ctx)
	end
	-- The zone dress of R-0063: board pieces on the tables, the cafe icon, the food stalls and the party and video props.
	ZonePropDress.dress(root, ctx, { lobby = Config.Venue.DressLobby, arcade = Config.Venue.DressArcade })

	root.Parent = parent
	if Config.Venue.DressStations then
		VenueKit.finishMarquees(root) -- the cabinets' name panels need rays, which only hit what is in the world
	end
	if Config.Venue.DressPrizeHall then
		PrizeHallDress.finish(root) -- the signs on the generated counter and booths need rays too
	end
	return root
end

-- Tags --------------------------------------------------------------------------------------------------

-- Gives every station the GameStation tag (StationService, Boards and FirstHint then register it).
-- R-0068: closes the arena's hole in a venue that was saved with it. A plain Arcade floor slab fills the rim octagon and the
-- walk-on tunnel's cut, so a player crosses where the pit was. Returns the folder it made (nil when it was already there or
-- the layout has no arena). It does nothing else: the caller moves the MogArena model away.
function VenueV2.closeBowl(venue: Instance, layoutOverride: any?): Folder?
	local layout = layoutOverride or VenueLayout.get(Config.Venue.Layout)
	local bowl = VenueBlockout.bowlHole(layout)
	if not bowl or venue:FindFirstChild("ArenaFloorPatch") then
		return nil
	end
	local ctx: Ctx = { off = 0, layout = layout, staged = false, arena = false }
	local folder = newFolder("ArenaFloorPatch", venue)
	local color = Palette[Palette.Floors.Arcade or "Carpet"]
	fillPolygon(ctx, folder, "BowlFloor", bowl, nil, 0, 2, color)
	local trench = VenueBlockout.trench(layout)
	if trench then
		fillPolygon(ctx, folder, "TunnelFloor", VenueBlockout.polygon(trench.cut), nil, 0, 2, color)
	end
	return folder
end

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
	local tags = { Config.Venue.StationTag, Config.Venue.WheelTag, Config.Venue.ClawTag, Config.Venue.ChallengePadTag }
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
