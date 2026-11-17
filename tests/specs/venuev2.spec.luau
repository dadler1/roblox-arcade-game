-- VR1: the grey blockout of the redesigned venue (VenueV2). The shapes are worked out by
-- Shared/VenueBlockout from the layout data (polygons, wall polylines, gates), so most of this
-- is pure geometry; the rest builds the whole blockout with Lune's Instances and checks the names,
-- tags and the cutover. Nothing here hard-codes a zone's shape, so a reshaped layout keeps passing
-- as long as its stations, hooks and doors still fit together.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout

	local function trianglesArea(triangles: { any }): number
		return B.trianglesArea(triangles)
	end

	-- Shapes ---------------------------------------------------------------------------------
	t.equal("a zone's model is BO_<Zone>", B.zoneModelName("Lobby"), "BO_Lobby")
	local square = B.polygon({ x0 = 0, x1 = 10, z0 = 0, z1 = 10 })
	t.equal("a rect becomes four corners", #square, 4)
	t.check("a rect polygon is a rectangle again", B.asRect(square) ~= nil and B.asRect(square).x1 == 10)
	t.check("a diamond is not a rectangle", B.asRect({ { 0, 5 }, { 5, 0 }, { 10, 5 }, { 5, 10 } }) == nil)
	t.equal("a polygon given as { points = ... } is read", #B.polygon({ points = { { 0, 0 }, { 1, 0 }, { 0, 1 } } }), 3)
	t.check("a point inside a polygon is inside", B.contains(square, 5, 5) and not B.contains(square, 11, 5))
	local lShape = { { 0, 0 }, { 20, 0 }, { 20, 10 }, { 10, 10 }, { 10, 20 }, { 0, 20 } }
	t.check("the notch of an L is outside it", B.contains(lShape, 5, 15) and not B.contains(lShape, 15, 15))
	t.equal("the L is 300 square", math.abs(B.area(lShape)), 300)
	t.check("a rectangle is its own centroid", math.abs(B.centroid(square)[1] - 5) < 1e-6)
	t.check("two crossing rectangles overlap", B.convexOverlap(B.rectPoly(0, 0, 10, 10, 0), B.rectPoly(3, 3, 10, 10, 45)))
	t.check("rectangles that only touch do not", not B.convexOverlap(B.rectPoly(0, 0, 10, 10, 0), B.rectPoly(10, 0, 10, 10, 0)))

	local base = B.rect(0, 100, 0, 100)
	local pieces = B.rectMinus(base, { B.rect(40, 60, 40, 60), B.rect(0, 20, 0, 10) })
	local pieceArea = 0
	for _, r in pieces do
		pieceArea += (r.x1 - r.x0) * (r.z1 - r.z0)
	end
	t.equal("rectMinus keeps the area that is left", pieceArea, 10000 - 400 - 200)

	-- Triangulation: the same area in triangles, for notched shapes and shapes with holes.
	t.equal("a square is two triangles", #B.triangulate(square), 2)
	t.check("an L is 300 square in triangles", math.abs(trianglesArea(B.triangulate(lShape)) - 300) < 1e-6)
	local octagon = {}
	for i = 0, 7 do
		table.insert(octagon, { 50 + 40 * math.cos(math.rad(22.5 + i * 45)), 50 + 40 * math.sin(math.rad(22.5 + i * 45)) })
	end
	t.check("an octagon is triangulated whole", math.abs(trianglesArea(B.triangulate(octagon)) - math.abs(B.area(octagon))) < 1e-6)
	local hole = B.polygon(B.rect(40, 60, 40, 60))
	local triangles, skipped = B.triangulate(octagon, { hole })
	t.equal("a hole inside an octagon is joined", #skipped, 0)
	t.check("an octagon with a square hole loses exactly the hole", math.abs(trianglesArea(triangles) - (math.abs(B.area(octagon)) - 400)) < 1e-4)
	local _, outside = B.triangulate(square, { B.polygon(B.rect(50, 60, 50, 60)) })
	t.equal("a hole outside the shape is left out", #outside, 1)

	-- Clipping and carving.
	local half = B.clipHalfPlane(square, 1, 0, 4)
	t.check("a half-plane keeps the near 4 x 10 of a square", math.abs(math.abs(B.area(half)) - 40) < 1e-9)
	local tri = { { 0, 0 }, { 20, 0 }, { 0, 20 } }
	local carved = B.carve({ tri }, { B.rect(2, 6, 2, 6) })
	t.check("carving a rectangle out of a triangle loses its area", math.abs(trianglesArea(carved) - (200 - 16)) < 1e-6)
	local edge = B.carve({ tri }, { B.rect(-5, 5, -5, 5) })
	t.check("a rectangle over a corner takes only what overlaps", math.abs(trianglesArea(edge) - (200 - 25)) < 1e-6)
	local clipped = B.clipTriangles(B.triangulate(square), -1, 0, -6) -- x >= 6
	t.check("clipping triangles keeps 4 x 10", math.abs(trianglesArea(clipped) - 40) < 1e-6)

	local quad = B.clipConvex(B.rectPoly(0, 0, 10, 10, 0), { { 0, 0 }, { 10, 0 }, { 10, 10 }, { 0, 10 } })
	t.check("a square clipped to a square overlapping its corner keeps 25", math.abs(math.abs(B.area(quad)) - 25) < 1e-6)
	local reversedSquare = { { 0, 10 }, { 10, 10 }, { 10, 0 }, { 0, 0 } }
	t.check(
		"and the same for a clip polygon wound the other way",
		math.abs(math.abs(B.area(B.clipConvex(B.rectPoly(0, 0, 10, 10, 0), reversedSquare))) - 25) < 1e-6
	)
	t.check("convex and concave shapes are told apart", B.isConvex(square) and not B.isConvex(lShape))

	-- Walls and doors ------------------------------------------------------------------------
	local solid = B.segmentPieces(100, 0, 20, { { from = 40, to = 50, top = 14 } })
	local solidLength, lintel = 0, 0
	for _, p in solid do
		if p.y0 == 0 then
			solidLength += p.to - p.from
		else
			lintel += p.to - p.from
		end
	end
	t.equal("a 10 wide door takes 10 off the wall's foot", solidLength, 90)
	t.equal("and leaves a lintel over it", lintel, 10)
	t.equal("a door as tall as the wall leaves no lintel", #B.segmentPieces(100, 0, 20, { { from = 40, to = 50, top = 20 } }), 2)
	local bulkhead = B.segmentPieces(100, 12, 22, { { from = 40, to = 50, top = 14 } })
	t.check("a door under a bulkhead's foot leaves the bulkhead whole above it", bulkhead[2] ~= nil and bulkhead[2].y0 == 14 and bulkhead[2].y1 == 22)

	local walls = B.walls(layout)
	t.check("the layout has walls", #walls > 38)
	local cuts = B.openings(layout, walls)
	local gateNames = {}
	for _, c in cuts do
		gateNames[c.gate] = true
	end
	for _, g in B.gates(layout) do
		t.check("the gate " .. g.name .. " opens a wall", gateNames[g.name] == true)
	end
	for _, w in walls do
		t.check(w.name .. " has a polyline and a height", #w.points >= 2 and w.h > 0)
	end
	local grand
	for _, c in cuts do
		if c.gate == "Arcade" and c.wall == "ArcadeFacade" then
			grand = c
		end
	end
	t.check("the Arcade's tunnel lip is 18 high", grand ~= nil and grand.top == 18)
	t.check("and as wide as its gate (72)", grand ~= nil and math.abs((grand.to - grand.from) - layout.gates.Arcade.width) < 1e-6)
	t.check("the cafe opened onto the food court is cut", gateNames.CafeFoodWall_opening1 == true)
	t.check("so is the Sky Climb opening", gateNames.LoungeSkyWall_opening1 == true)
	t.check("and the walk-on tunnel's mouth in the CHAMPIONS wall", gateNames.TunnelMouth_ChampionsWall == true)

	-- A layout of its own walls and doors: diagonal walls are cut like any other.
	local diagonal = { zones = {}, gates = { Slant = { x = 5, z = 5, width = 4 } }, walls = { { name = "Diag", points = { { 0, 0 }, { 10, 10 } }, h = 12 } } }
	local diagonalCuts = B.openings(diagonal)
	t.equal("a gate on a diagonal wall cuts it", #diagonalCuts, 1)
	t.check("at the right place along it", math.abs(diagonalCuts[1].from - (math.sqrt(50) - 2)) < 1e-6)

	-- Floors: the Prize Hall is a step up at every door.
	t.equal("the Prize Hall floor is 1.2", VenueLayout.floorY(layout, "PrizeHall"), 1.2)
	local risers = B.risers(layout, cuts)
	local riserGates = {}
	for _, r in risers do
		riserGates[string.match(r.name, "^Riser_(.-)_%d+$")] = true
	end
	t.check("the Prize Hall has risers at its lobby door, the gold door and Door A", riserGates.PrizeHall and riserGates.PrizeEast and riserGates.DoorA)
	for _, r in risers do
		t.check(r.name .. " is a step of 0.6 at most", r.top <= 1.2 + 1e-6 and (r.top == 0.6 or math.abs(r.top - 1.2) < 1e-6))
	end
	t.equal("floorAt follows the zone", B.floorAt(layout, 0, 80), 1.2)
	t.equal("and is 0 elsewhere", B.floorAt(layout, 100, 80), 0)

	-- Landmarks, aisles, stations -----------------------------------------------------------
	local polys = B.zonePolygons(layout)
	local obstacles = B.floorObstacles(layout)
	local seen = {}
	for _, lm in B.landmarks(layout) do
		seen[lm.zone] = true
		if not lm.overhead then
			t.check(lm.name .. " is in the " .. lm.zone .. " zone", B.contains(polys[lm.zone], lm.x, lm.z))
			local foot = B.rectPoly(lm.x, lm.z, lm.w, lm.d, 0)
			local clear = true
			for _, o in obstacles do
				if B.convexOverlap(foot, o) then
					clear = false
				end
			end
			t.check(lm.name .. " stands clear of the aisles and stations", clear)
		end
	end
	-- No landmark for the sealed Show Lounge and Jam Rooms (R-0026: no door, nothing to see) and none for the west annex, whose dressing
	-- is real (WestAnnexBuild's stations, benches and bin), not a blockout stand-in.
	local noLandmark = { ShowLounge = true, JamRooms = true, WestAnnex = true }
	for _, zone in B.zoneNames(layout) do
		if not noLandmark[zone] then
			t.check(zone .. " has a landmark", seen[zone] == true)
		end
	end
	t.equal("every zone of the layout (20)", #B.zoneNames(layout), 20)
	t.check("there is a strip for every aisle leg", #B.aisleStrips(layout) >= #layout.aisles)
	for _, slot in layout.stations do
		t.check(slot.name .. " is in a zone", B.zoneAt(layout, slot.cf.x, slot.cf.z) ~= nil)
	end

	-- The ceilings --------------------------------------------------------------------------------
	local ceilings = B.ceilings(layout)
	local ceilingByName = {}
	for _, c in ceilings do
		ceilingByName[c.name] = c
	end
	t.check("the tunnel's ceiling slopes", ceilingByName.EntranceTunnel ~= nil and ceilingByName.EntranceTunnel.slope ~= nil)
	t.check("the Arcade's soffit is a ring round the loop (it has a hole)", ceilingByName.Arcade ~= nil and ceilingByName.Arcade.holes ~= nil)
	t.check("the dome is the top ceiling at 72", ceilingByName.Dome ~= nil and ceilingByName.Dome.y == 72)
	t.equal("the plaza's atrium is 40", ceilingByName.EntrancePlaza.y, 40)

	-- The arena --------------------------------------------------------------------------------
	local arena = B.arena(layout)
	local a = layout.arena
	for _, spot in layout.hooks.crowdSpots do
		local top, kind = B.surfaceAt(layout, spot.x, spot.z)
		t.check(spot.name .. " stands on a tier (" .. tostring(kind) .. ")", top ~= nil and math.abs(top - spot.y) < 1e-2 and string.sub(kind, 1, 5) == "tier:")
	end
	local diagonalTiers = 0
	for _, spot in layout.hooks.crowdSpots do
		local _, kind = B.surfaceAt(layout, spot.x, spot.z)
		if string.find(kind, "South", 1, true) then
			diagonalTiers += 1
		end
	end
	t.equal("12 crowd spots stand on the diagonal tiers", diagonalTiers, 12)
	for i, m in layout.hooks.stageMarks do
		local top = B.surfaceAt(layout, m.x, m.z)
		t.check("stage mark " .. i .. " is on the stage", top ~= nil and math.abs(top - m.y) < 1e-6)
	end
	for i, m in layout.hooks.challengePad.marks do
		local top = B.surfaceAt(layout, m.x, m.z)
		t.check("pad mark " .. i .. " is on the pit floor", top ~= nil and math.abs(top - m.y) < 1e-6)
	end
	t.check("the podium anchor stands outside the bowl", B.surfaceAt(layout, layout.hooks.podium.promptAnchor.x, layout.hooks.podium.promptAnchor.z) == nil)
	t.check(
		"tiers step up 4/3 at a time (West)",
		B.surfaceAt(layout, 64, -60) < B.surfaceAt(layout, 56, -60) and B.surfaceAt(layout, 56, -60) < B.surfaceAt(layout, 48, -60)
	)
	for _, r in arena.ramps do
		if r.kind == "floor" then
			local rise = math.abs(r.to.y - r.from.y)
			local run = math.sqrt((r.to.x - r.from.x) ^ 2 + (r.to.z - r.from.z) ^ 2)
			t.check(r.name .. " can be walked up (slope under 0.3)", rise / run < 0.3)
		end
	end
	-- 8 studs around each mark stay clear of anything solid that stands at head height.
	for i, m in layout.hooks.stageMarks do
		local clear = true
		local function near(x: number, z: number, half: number): boolean
			return math.abs(x - m.x) < a.markClearRadius + half and math.abs(z - m.z) < a.markClearRadius + half
		end
		for _, c in arena.columns do
			if near(c.x, c.z, c.size / 2) then
				clear = false
			end
		end
		for _, b in arena.boxes do
			if b.kind == "post" and near((b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2, 0.75) then
				clear = false
			end
		end
		t.check("the stage mark " .. i .. " has 8 studs clear around it", clear)
	end
	-- The stepped blocks agree with the data: on a grid over the stands, the highest tier block under a point
	-- is the tier surfaceAt reports (so the band clipping built the right steps).
	local disagree, sampled = 0, 0
	local rimBox = B.bbox(a.rimPoly)
	local gx = rimBox.x0
	while gx <= rimBox.x1 do
		local gz = rimBox.z0
		while gz <= rimBox.z1 do
			local expected, kind = B.surfaceAt(layout, gx, gz)
			if expected and string.sub(kind, 1, 5) == "tier:" then
				sampled += 1
				local best
				for _, pr in arena.prisms do
					if pr.tris then
						for _, tri in pr.tris do
							if B.contains(tri, gx, gz) then
								best = math.max(best or -math.huge, pr.y1)
							end
						end
					end
				end
				if best == nil or math.abs(best - expected) > 1e-6 then
					disagree += 1
				end
			end
			gz += 2.5
		end
		gx += 2.5
	end
	t.check("the tier grid covers the stands", sampled > 200)
	t.equal("and the built steps match the tiers everywhere on it", disagree, 0)

	-- The trench under the north loop: the tunnel's floor is physical and walkable.
	local trench = arena.trench
	t.check("the tunnel has a trench", trench ~= nil)
	t.check("the loop passes over it", trench.roof ~= nil and trench.roof.z0 < trench.cut.z1)
	for i = 1, #trench.points - 1 do
		local p, q = trench.points[i], trench.points[i + 1]
		t.check("the trench ramp " .. i .. " can be walked (slope under 0.3)", math.abs(q.y - p.y) / math.abs(q.z - p.z) < 0.3)
	end
	local leadsToDeck = B.contains(a.stageDeckPoly, trench.points[3].x, trench.points[3].z)
	t.check("the trench comes out on the stage deck", leadsToDeck)

	-- The sightline from spawn to the main screen (plan 12) clears each obstacle the layout lists.
	local sl = layout.sightline
	local screen = layout.hooks.screen.center
	local function eyeY(z: number): number
		return sl.eye + (screen.y - sl.eye) * (layout.spawn.z - z) / (layout.spawn.z - screen.z)
	end
	t.check("the line clears the tunnel lip", eyeY(sl.lipZ) < sl.lipY)
	t.check("and the pinch", eyeY(sl.pinchZ) < sl.pinchY)
	t.check("and the soffit over the south loop", eyeY(sl.soffitZ1) < sl.soffitY and eyeY(sl.soffitZ0) < sl.soffitY)
	t.check("and the balcony rail at the bridge", eyeY(sl.bridgeZ1) > sl.railTop and eyeY(sl.bridgeZ0) > sl.railTop)

	-- The names -----------------------------------------------------------------------------------
	local paths = B.requiredPaths(layout, true)
	local pathSet, pathCount = {}, 0
	for _, p in paths do
		pathSet[p] = true
		pathCount += 1
	end
	local unique = 0
	for _ in pathSet do
		unique += 1
	end
	t.equal("no path is listed twice", unique, pathCount)
	t.check("the staged arena is MogArena_Staged", pathSet["Arcade/MogArena_Staged/Podium/PromptAnchor"] == true)
	local livePaths = {}
	for _, p in B.requiredPaths(layout, false) do
		livePaths[p] = true
	end
	t.check("the live arena is MogArena", livePaths["Arcade/MogArena/Podium/PromptAnchor"] == true)
	for _, slot in layout.stations do
		t.check(slot.name .. " has a path", pathSet[B.slotFolder(slot) .. "/" .. slot.name] == true)
	end
	t.equal("64 stations (29, 30 more copies of the cabinet games and the west annex's 5)", #layout.stations, 64)

	-- The build ---------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local world = roblox.Instance.new("Folder")
	local root = VenueV2.build(world, OFFSET, true)
	t.equal("the staged venue is called VenueV2", root.Name, Config.Venue.StagedFolder)
	t.check("and marked staged", root:GetAttribute("Staged") == true and root:GetAttribute("OffsetX") == OFFSET)
	t.equal("it has no LayoutVersion yet", root:GetAttribute("LayoutVersion"), nil)
	t.equal("nothing the plan names is missing", table.concat(VenueV2.missing(root), ", "), "")

	local summary = VenueV2.summary(root)
	t.equal("64 stations are built", summary.stations, 64)
	t.equal("none carries the GameStation tag", summary.tagged, 0)
	t.equal("there are no lights", summary.lights, 0)
	t.equal("every reserved slot is a grey base", summary.reserved, #layout.reserved)
	t.check("the part count stays well inside the venue budget (5,000)", summary.total < 2500)
	for _, name in B.zoneNames(layout) do
		local model = root.Zones:FindFirstChild(B.zoneModelName(name))
		t.check(B.zoneModelName(name) .. " has a Floor", model ~= nil and model:FindFirstChild("Floor") ~= nil)
	end

	local function findPath(from, path)
		local node = from
		for name in string.gmatch(path, "[^/]+") do
			node = node and node:FindFirstChild(name)
		end
		return node
	end
	local function hasTag(instance, tag)
		return string.find("," .. tostring(instance:GetAttribute("__tags") or "") .. ",", "," .. tag .. ",", 1, true) ~= nil
	end
	for _, slot in layout.stations do
		local model = findPath(root, B.slotFolder(slot) .. "/" .. slot.name)
		t.equal(slot.name .. " keeps its GameType", model:GetAttribute("GameType"), slot.gameType)
		t.check(slot.name .. " is not tagged while staged", not hasTag(model, Config.Venue.StationTag))
		for i = 1, Config.SeatsRequired[slot.gameType] do
			t.check(slot.name .. " has Seat" .. i, model:FindFirstChild("Seat" .. i) ~= nil and model:FindFirstChild("Seat" .. i):IsA("Seat"))
		end
		for _, game in Config.Regulars.PlayGames do
			if game == slot.gameType then
				t.check(slot.name .. " keeps Body and Screen for the regulars", model:FindFirstChild("Body") ~= nil and model:FindFirstChild("Screen") ~= nil)
			end
		end
		local lights = 0
		for _, d in model:GetDescendants() do
			if d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
				lights += 1
			end
		end
		t.equal(slot.name .. " is a plain shell (no lights or guis)", lights, 0)
	end
	-- The added copies (layout section 16) are built into their room's folder, section by section.
	local sectioned = 0
	for _, sec in layout.sections do
		for _, bk in sec.banks do
			for _, name in bk.stations do
				sectioned += 1
				local model = findPath(root, "Arcade/" .. sec.zone .. "/" .. name)
				t.check(name .. " of " .. sec.name .. " is built under Arcade/" .. sec.zone, model ~= nil and model:GetAttribute("GameType") == sec.gameType)
				t.equal(name .. " carries its Zone", model and model:GetAttribute("Zone"), sec.zone)
			end
		end
	end
	t.equal("every added copy (30) is built", sectioned, 30)
	-- Slots stand on their zone's floor.
	for _, slot in layout.reserved do
		local base = findPath(root, B.slotFolder(slot) .. "/" .. slot.name)
		t.check(slot.name .. " sits on its zone's floor", base ~= nil and math.abs(base.CFrame.Position.Y - (slot.cf.y + 0.2)) < 1e-3)
	end
	-- Arcade floor pass (2026-11-03): a reserved slot is an invisible marker; the lit inset (two stacked rectangles) is gone. The folder stays,
	-- empty, for the Prize Hall dressing and the `padinsets_parts` budget row.
	local insetFolder = findPath(root, "Arcade/" .. B.PAD_INSETS)
	t.check("the pad insets keep a folder in the Arcade", insetFolder ~= nil)
	t.equal("and it is empty: no lit inset is built", insetFolder and #insetFolder:GetChildren() or -1, 0)
	for _, slot in layout.reserved do
		local marker = findPath(root, B.slotFolder(slot) .. "/" .. slot.name)
		t.check(
			slot.name .. " is an invisible marker, not a plate",
			marker ~= nil and marker.Transparency == 1 and not marker.CanCollide and not marker.CanQuery
		)
	end
	for _, d in findPath(root, "Arcade"):GetDescendants() do
		t.check(d.Name .. " is not a lit inset", string.sub(d.Name, 1, 4) ~= "Lit_")
	end
	local pad = findPath(root, "Arcade/MogArena_Staged/ChallengePad")
	t.check("the challenge pad is not tagged while staged", not hasTag(pad, Config.Venue.ChallengePadTag))
	t.check(
		"the sign-up prompt anchor and both stage marks exist",
		findPath(root, "Arcade/MogArena_Staged/Podium/PromptAnchor") ~= nil and findPath(root, "Arcade/MogArena_Staged/Stage/Mark2") ~= nil
	)
	local marks = 0
	for _, child in findPath(root, "Arcade/MogArena_Staged/Stage"):GetChildren() do
		if child:GetAttribute("Contestant") then
			marks += 1
		end
	end
	t.equal("two Stage children carry a Contestant", marks, 2)
	local labels = findPath(root, "Arcade/MogArena_Staged/Screen/Display/ScreenGui")
	t.check(
		"the screen has the labels TournamentService fills in",
		labels ~= nil and labels:FindFirstChild("Timer") ~= nil and labels:FindFirstChild("Bracket3") ~= nil
	)
	local wide = findPath(root, "Arcade/MogArena_Staged/CameraSpots/CameraSpot_Wide")
	t.check("CameraSpot_Wide aims with a Look attribute", wide ~= nil and wide:GetAttribute("Look") ~= nil)
	local spawn = findPath(root, "Lobby/Spawn")
	t.check("the staged spawn is switched off", spawn.Enabled == false)
	t.check("the spawn sits at the layout's spawn, moved by the offset", math.abs(spawn.CFrame.Position.X - (layout.spawn.x + OFFSET)) < 1e-6)
	t.check(
		"everything is anchored",
		(function()
			for _, d in root:GetDescendants() do
				if d:IsA("BasePart") and not d.Anchored then
					return false
				end
			end
			return true
		end)()
	)
	t.check(
		"the dome's LED ring is a landmark of the arena",
		(function()
			for _, d in root.Zones.BO_MogArena:GetChildren() do
				if d:GetAttribute("Landmark") == "DomeRing" then
					return true
				end
			end
			return false
		end)()
	)

	-- The cutover -------------------------------------------------------------------------------------------
	local lookBefore = wide:GetAttribute("Look")
	local message = VenueV2.cutover(root)
	t.check("the cutover says what it did", string.find(message, "cutover", 1, true) ~= nil)
	t.equal("the folder is now Venue", root.Name, "Venue")
	t.equal("it is no longer staged", root:GetAttribute("Staged"), nil)
	t.equal("and has LayoutVersion 2", root:GetAttribute("LayoutVersion"), layout.version)
	t.check("the arena has its real name", findPath(root, "Arcade/MogArena/Podium/PromptAnchor") ~= nil and findPath(root, "Arcade/MogArena_Staged") == nil)
	t.equal("nothing is missing after the cutover either", table.concat(VenueV2.missing(root), ", "), "")
	t.check("the spawn is on and at the layout's spawn", spawn.Enabled == true and math.abs(spawn.CFrame.Position.X - layout.spawn.x) < 1e-6)
	t.check("a camera spot's Look moved with it", math.abs(wide:GetAttribute("Look").X - (lookBefore.X - OFFSET)) < 1e-6)
	local tagged = 0
	for _, slot in layout.stations do
		if hasTag(findPath(root, B.slotFolder(slot) .. "/" .. slot.name), Config.Venue.StationTag) then
			tagged += 1
		end
	end
	t.equal("every station is tagged", tagged, 64)
	t.check("the challenge pad is tagged", hasTag(pad, Config.Venue.ChallengePadTag))
	local ok = pcall(VenueV2.cutover, root)
	t.check("a venue that is already cut over cannot be cut over again", not ok)
	local first = layout.stations[1]
	VenueV2.untag(root)
	t.check(
		"untag takes the tags off",
		not hasTag(pad, Config.Venue.ChallengePadTag) and not hasTag(findPath(root, B.slotFolder(first) .. "/" .. first.name), Config.Venue.StationTag)
	)
	VenueV2.tagStations(root)
	t.check("tagStations puts the station tag back", hasTag(findPath(root, B.slotFolder(first) .. "/" .. first.name), Config.Venue.StationTag))

	-- A finished (unstaged) build ----------------------------------------------------------------------------
	local finished = VenueV2.build(roblox.Instance.new("Folder"), 0, false)
	t.equal("an unstaged build is called Venue", finished.Name, "Venue")
	t.equal("it has LayoutVersion 2 from the start", finished:GetAttribute("LayoutVersion"), layout.version)
	t.equal("and its stations are tagged by the builder", VenueV2.summary(finished).tagged, 64)
	t.check(
		"its arena has the real name",
		findPath(finished, "Arcade/MogArena/ChallengePad") ~= nil and hasTag(findPath(finished, "Arcade/MogArena/ChallengePad"), Config.Venue.ChallengePadTag)
	)

	-- The aisles can be walked: nothing solid (above the floor's own slab) stands on an aisle's centre line.
	local solids = {}
	for _, d in finished:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("WedgePart") and d.CanCollide then
			local y = d.CFrame.Position.Y
			if y + d.Size.Y / 2 > 1.5 and y - d.Size.Y / 2 < 5 then
				table.insert(solids, d)
			end
		end
	end
	local blocked = {}
	for _, aisle in layout.aisles do
		local pts = table.clone(aisle.points)
		if aisle.closed then
			table.insert(pts, pts[1])
		end
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			local len = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
			local steps = math.ceil(len / 3)
			for k = 0, steps do
				local x, z = p[1] + (q[1] - p[1]) * k / steps, p[2] + (q[2] - p[2]) * k / steps
				for _, d in solids do
					local inside = d.CFrame:PointToObjectSpace(roblox.Vector3.new(x, d.CFrame.Position.Y, z))
					if math.abs(inside.X) < d.Size.X / 2 - 0.01 and math.abs(inside.Z) < d.Size.Z / 2 - 0.01 then
						blocked[aisle.name .. " is blocked by " .. d.Name .. " near " .. math.floor(x) .. "," .. math.floor(z)] = true
					end
				end
			end
		end
	end
	local blockedList = {}
	for why in blocked do
		table.insert(blockedList, why)
	end
	table.sort(blockedList)
	t.equal("no aisle centre line runs into anything solid", table.concat(blockedList, "; "), "")

	-- Nothing collidable stands above 0.5 on an aisle's footprint except walls, columns, stations and
	-- landmarks the layout leaves clear: checked against the floors (slabs) themselves.
	local floorsOnAisles = 0
	for _, d in finished:GetDescendants() do
		if d:IsA("WedgePart") and d.CanCollide and (d.Name == "GroundPiece" or d.Name == "FloorPiece") then
			local top = d.CFrame.Position.Y + d.Size.X / 2 -- a wedge slab's thickness is its X size
			if top > 1.3 then
				floorsOnAisles += 1
			end
		end
	end
	t.equal("no ground or floor slab rises above the Prize Hall's 1.2", floorsOnAisles, 0)

	-- Raycasts straight down through the built venue: the first collidable thing under a point is the
	-- floor that belongs there. (Wedge floors carry the triangle they cover in a "Tri" attribute.)
	local casters = {}
	for _, d in finished:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide then
			table.insert(casters, d)
		end
	end
	local function castDown(x: number, z: number, startY: number): (number?, string?)
		local best, bestName
		for _, d in casters do
			local top
			if d:IsA("WedgePart") then
				local tri = d:GetAttribute("Tri")
				if tri then
					local v = {}
					for n in string.gmatch(tri, "[^,]+") do
						table.insert(v, tonumber(n))
					end
					if B.contains({ { v[1], v[2] }, { v[3], v[4] }, { v[5], v[6] } }, x, z) then
						top = d.CFrame.Position.Y + d.Size.X / 2
					end
				end
			else
				local o = d.CFrame:PointToObjectSpace(roblox.Vector3.new(x, startY, z))
				local dir = d.CFrame:VectorToObjectSpace(roblox.Vector3.new(0, -1, 0))
				local tmin, tmax = -math.huge, math.huge
				local half = d.Size / 2
				for _, axis in { { o.X, dir.X, half.X }, { o.Y, dir.Y, half.Y }, { o.Z, dir.Z, half.Z } } do
					if math.abs(axis[2]) < 1e-9 then
						if math.abs(axis[1]) > axis[3] then
							tmax = -1
						end
					else
						local t1, t2 = (-axis[3] - axis[1]) / axis[2], (axis[3] - axis[1]) / axis[2]
						tmin, tmax = math.max(tmin, math.min(t1, t2)), math.min(tmax, math.max(t1, t2))
					end
				end
				if tmax >= math.max(tmin, 0) then
					top = startY - math.max(tmin, 0)
				end
			end
			if top and top <= startY + 1e-6 and (best == nil or top > best) then
				best, bestName = top, d:GetFullName()
			end
		end
		return best, bestName
	end
	local function expectFloor(label: string, x: number, z: number, expected: number, startY: number?)
		local top, name = castDown(x, z, startY or 12)
		t.check(
			("%s: the first hit is %.2f, wanted %.2f (%s)"):format(label, top or -999, expected, tostring(name)),
			top ~= nil and math.abs(top - expected) <= 0.11
		)
	end
	local focus = a.focus
	expectFloor("the middle of the pit", focus.x, focus.z, a.pitY)
	expectFloor("the pad (its ring is decoration)", layout.hooks.challengePad.center.x + 7, layout.hooks.challengePad.center.z, a.pitY)
	expectFloor("the stage deck", 80, -95, a.stageY)
	expectFloor("the thrust", 100, -78, a.stageY)
	expectFloor("the mouth ramp", (a.mouth.x0 + a.mouth.x1) / 2, a.mouth.z - 12, a.rimY + (a.pitY - a.rimY) * 0.5)
	expectFloor("the apron outside the mouth", (a.mouth.x0 + a.mouth.x1) / 2, a.mouth.z + 6, 0)
	for _, spot in layout.hooks.crowdSpots do
		expectFloor(spot.name, spot.x, spot.z, spot.y)
	end
	-- The tunnel's trench: its floor along the centre line, and the loop's roof over the dip.
	local tr = arena.trench
	local function trenchY(z: number): number
		for i = 1, #tr.points - 1 do
			local p, q = tr.points[i], tr.points[i + 1]
			if z >= p.z - 1e-6 and z <= q.z + 1e-6 then
				return p.y + (q.y - p.y) * (z - p.z) / (q.z - p.z)
			end
		end
		return 0
	end
	for _, z in { -152, -146, -112, -108 } do
		expectFloor("the trench at z " .. z, tr.cx, z, trenchY(z), 10)
	end
	expectFloor("the loop over the dip", tr.cx, (tr.roof.z0 + tr.roof.z1) / 2, 0, 10)
	expectFloor("the Backstage floor beside the trench", tr.cx + 20, -170, B.floorAt(layout, tr.cx + 20, -170) + 0.1, 10)
	-- The middle of every zone: clear of landmarks, columns, extras and stations.
	local blockers = B.floorObstacles(layout)
	for _, lm in B.landmarks(layout) do
		if not lm.overhead then
			table.insert(blockers, B.rectPoly(lm.x, lm.z, lm.w + 2, lm.d + 2, 0))
		end
	end
	for _, c in layout.columns do
		table.insert(blockers, B.rectPoly(c.x, c.z, c.size + 2, c.size + 2, 0))
	end
	for _, box in B.extras(layout).boxes do
		table.insert(blockers, { { box.x0 - 1, box.z0 - 1 }, { box.x1 + 1, box.z0 - 1 }, { box.x1 + 1, box.z1 + 1 }, { box.x0 - 1, box.z1 + 1 } })
	end
	for _, name in B.zoneNames(layout) do
		local px, pz
		if name == "Arcade" then
			px, pz = layout.aisles[1].points[1][1], layout.aisles[1].points[1][2] -- the loop's corner: the Arcade's own floor
		else
			local c = B.centroid(polys[name])
			px, pz = B.clearSpot(polys[name], 2, 2, c[1], c[2], blockers)
		end
		t.equal("the sample point for " .. name .. " is in it", B.zoneAt(layout, px, pz), name)
		local expected = if name == "MogArena"
			then a.pitY
			elseif name == "Arcade" then 0
			else VenueLayout.floorY(layout, name) + (if B.nestedZones(layout)[name] and VenueLayout.floorY(layout, name) == 0 then 0.1 else 0)
		expectFloor("the middle of " .. name, px, pz, expected)
	end
	-- The Prize Hall's gold path is drawn on its raised floor.
	local raised = 0
	for _, d in finished.Aisles:GetChildren() do
		if string.sub(d.Name, 1, 11) == "AisleRaised" then
			raised += 1
		end
	end
	t.check("the aisle strips cross the raised Prize Hall floor and are drawn on it", raised >= 1)
	local raisedTop = castDown(0, 94, 12)
	t.check("the Prize Hall's floor is under the path at (0, 94)", raisedTop ~= nil and math.abs(raisedTop - 1.2) < 0.11)
	local stripY
	for _, d in finished.Aisles:GetChildren() do
		if string.sub(d.Name, 1, 24) == "AisleRaised_PrizeWalk_1P" and d:IsA("WedgePart") then
			stripY = d.CFrame.Position.Y
		end
	end
	t.check("and the raised strip sits just above it (y 1.3 to 1.4)", stripY ~= nil and stripY > 1.25 and stripY < 1.45)
	-- BO_<Zone>.Floor is a marker on the zone's own floor (what DevCommands teleports to), never over a pit.
	for _, name in B.zoneNames(layout) do
		local p = finished.Zones[B.zoneModelName(name)].Floor.CFrame.Position
		t.equal("the Floor marker of " .. name .. " stands in " .. name, B.zoneAt(layout, p.X, p.Z), name)
	end
end
