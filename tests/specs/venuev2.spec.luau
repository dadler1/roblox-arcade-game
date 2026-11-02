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

	-- TODO(VR1 polygon pass): VenueBlockout/VenueV2 still build the first rectangular redesign. Switch this
	-- back to "redesign" (and delete "redesignRects" from VenueLayout) when they are adapted to layout v2.
	local layout = VenueLayout.get("redesignRects")
	local B = VenueBlockout

	local function polygonArea(triangles: { any }): number
		local sum = 0
		for _, tri in triangles do
			sum += math.abs(B.area(tri))
		end
		return sum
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
	t.check("an L is 300 square in triangles", math.abs(polygonArea(B.triangulate(lShape)) - 300) < 1e-6)
	local octagon = {}
	for i = 0, 7 do
		table.insert(octagon, { 50 + 40 * math.cos(math.rad(22.5 + i * 45)), 50 + 40 * math.sin(math.rad(22.5 + i * 45)) })
	end
	t.check("an octagon is triangulated whole", math.abs(polygonArea(B.triangulate(octagon)) - math.abs(B.area(octagon))) < 1e-6)
	local hole = B.polygon(B.rect(40, 60, 40, 60))
	local triangles, skipped = B.triangulate(octagon, { hole })
	t.equal("a hole inside an octagon is joined", #skipped, 0)
	t.check("an octagon with a square hole loses exactly the hole", math.abs(polygonArea(triangles) - (math.abs(B.area(octagon)) - 400)) < 1e-4)
	local cornerCut = { { 0, 0 }, { 100, 0 }, { 100, 80 }, { 80, 100 }, { 0, 100 } }
	local twoHoles = B.triangulate(cornerCut, { B.polygon(B.rect(10, 30, 10, 30)), B.polygon(B.rect(50, 70, 50, 70)) })
	t.check("a chamfered room with two holes loses both", math.abs(polygonArea(twoHoles) - (math.abs(B.area(cornerCut)) - 800)) < 1e-4)
	local _, outside = B.triangulate(square, { B.polygon(B.rect(50, 60, 50, 60)) })
	t.equal("a hole outside the shape is left out", #outside, 1)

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

	local walls = B.walls(layout)
	t.check("the layout has walls", #walls > 10)
	local cuts = B.openings(layout, walls)
	local gateNames = {}
	for _, c in cuts do
		gateNames[c.gate] = true
	end
	for _, g in B.gates(layout) do
		t.check("the gate " .. g.name .. " opens a wall", gateNames[g.name] == true)
	end
	for _, w in walls do
		t.check(w.name .. " has a polyline", #w.points >= 2 and w.h > 0)
	end
	local grand
	for _, c in cuts do
		if c.gate == "Arcade" then
			grand = c
		end
	end
	t.check("the Arcade's grand entrance is 24 high", grand ~= nil and grand.top == Config.Venue.Heights.GrandDoor)
	t.check("and as wide as its gate", grand ~= nil and math.abs((grand.to - grand.from) - layout.gates.Arcade.width) < 1e-6)

	-- A layout of its own walls and doors: diagonal walls are cut like any other.
	local diagonal = { zones = {}, gates = { Slant = { x = 5, z = 5, width = 4 } }, walls = { { name = "Diag", points = { { 0, 0 }, { 10, 10 } }, h = 12 } } }
	local diagonalCuts = B.openings(diagonal)
	t.equal("a gate on a diagonal wall cuts it", #diagonalCuts, 1)
	t.check("at the right place along it", math.abs(diagonalCuts[1].from - (math.sqrt(50) - 2)) < 1e-6)

	-- Landmarks, aisles, stations -----------------------------------------------------------
	local polys = B.zonePolygons(layout)
	local obstacles = B.floorObstacles(layout)
	local seen = {}
	for _, lm in B.landmarks(layout) do
		seen[lm.zone] = true
		if not lm.overhead then
			t.check(lm.name .. " is in the " .. lm.zone .. " zone", B.contains(polys[lm.zone], lm.x, lm.z) or lm.name == "ChampionsWall")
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
	for _, zone in B.zoneNames(layout) do
		t.check(zone .. " has a landmark", seen[zone] == true)
	end
	local strips = B.aisleStrips(layout)
	t.equal("every aisle leg is a strip", #strips >= #layout.aisles, true)
	for _, slot in layout.stations do
		t.check(slot.name .. " is in a zone", B.zoneAt(layout, slot.cf.x, slot.cf.z) ~= nil)
	end

	-- The arena --------------------------------------------------------------------------------
	local arena = B.arena(layout)
	local function topAt(x: number, z: number): number?
		local best
		for _, b in arena.boxes do
			if b.kind ~= "glass" and b.kind ~= "post" and b.group ~= "Balcony" and x >= b.x0 and x <= b.x1 and z >= b.z0 and z <= b.z1 then
				best = math.max(best or -math.huge, b.y1)
			end
		end
		return best
	end
	for _, spot in layout.hooks.crowdSpots do
		local top = topAt(spot.x, spot.z)
		t.check(spot.name .. " stands on a tier", top ~= nil and math.abs(top - spot.y) < 1e-2)
	end
	for i, m in layout.hooks.stageMarks do
		local top = topAt(m.x, m.z)
		t.check("stage mark " .. i .. " is on the stage", top ~= nil and math.abs(top - m.y) < 1e-6)
	end
	for i, m in layout.hooks.challengePad.marks do
		local top = topAt(m.x, m.z)
		t.check("pad mark " .. i .. " is on the pit floor", top ~= nil and math.abs(top - m.y) < 1e-6)
	end
	t.check("the podium anchor stands outside the bowl, on the floor", topAt(layout.hooks.podium.promptAnchor.x, layout.hooks.podium.promptAnchor.z) == nil)
	for _, r in arena.ramps do
		local rise = math.abs(r.to.y - r.from.y)
		local run = math.sqrt((r.to.x - r.from.x) ^ 2 + (r.to.z - r.from.z) ^ 2)
		if r.kind == "floor" then
			t.check(r.name .. " can be walked up (slope under 0.3)", rise / run < 0.3)
		end
	end
	-- 8 studs around each mark stay clear of anything solid that stands at head height.
	for i, m in layout.hooks.stageMarks do
		local clear = true
		for _, b in arena.boxes do
			local solidBox = b.kind == "post" or b.kind == "glass" or b.kind == "tier"
			local near = b.x1 > m.x - layout.arena.markClearRadius
				and b.x0 < m.x + layout.arena.markClearRadius
				and b.z1 > m.z - layout.arena.markClearRadius
				and b.z0 < m.z + layout.arena.markClearRadius
			if solidBox and near and b.y1 > m.y + 0.5 and b.y0 < m.y + 8 then
				clear = false
			end
		end
		t.check("the stage mark " .. i .. " has 8 studs clear around it", clear)
	end

	-- The names -----------------------------------------------------------------------------------
	local paths = B.requiredPaths(layout, true)
	local pathSet = {}
	for _, p in paths do
		pathSet[p] = true
	end
	t.equal(
		"no path is listed twice",
		#paths,
		(function()
			local n = 0
			for _ in pathSet do
				n += 1
			end
			return n
		end)()
	)
	t.check("the staged arena is MogArena_Staged", pathSet["Arcade/MogArena_Staged/Podium/PromptAnchor"] == true)
	t.check("the live arena is MogArena", B.requiredPaths(layout, false)[1] ~= nil and (function()
		for _, p in B.requiredPaths(layout, false) do
			if p == "Arcade/MogArena/Podium/PromptAnchor" then
				return true
			end
		end
		return false
	end)())
	for _, slot in layout.stations do
		t.check(slot.name .. " has a path", pathSet[B.slotFolder(slot) .. "/" .. slot.name] == true)
	end
	t.equal("29 stations", #layout.stations, 29)

	-- The build ---------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local world = roblox.Instance.new("Folder")
	local root = VenueV2.build(world, OFFSET, true, layout)
	t.equal("the staged venue is called VenueV2", root.Name, Config.Venue.StagedFolder)
	t.check("and marked staged", root:GetAttribute("Staged") == true and root:GetAttribute("OffsetX") == OFFSET)
	t.equal("it has no LayoutVersion yet", root:GetAttribute("LayoutVersion"), nil)
	t.equal("nothing the plan names is missing", table.concat(VenueV2.missing(root, layout), ", "), "")

	local summary = VenueV2.summary(root, layout)
	t.equal("29 stations are built", summary.stations, 29)
	t.equal("none carries the GameStation tag", summary.tagged, 0)
	t.equal("there are no lights", summary.lights, 0)
	t.equal("every reserved slot is a grey base", summary.reserved, #layout.reserved)
	t.check("the part count stays well inside the venue budget (5,000)", summary.total < 2000)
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

	-- The cutover -------------------------------------------------------------------------------------------
	local lookBefore = wide:GetAttribute("Look")
	local message = VenueV2.cutover(root)
	t.check("the cutover says what it did", string.find(message, "cutover", 1, true) ~= nil)
	t.equal("the folder is now Venue", root.Name, "Venue")
	t.equal("it is no longer staged", root:GetAttribute("Staged"), nil)
	t.equal("and has LayoutVersion 2", root:GetAttribute("LayoutVersion"), layout.version)
	t.check("the arena has its real name", findPath(root, "Arcade/MogArena/Podium/PromptAnchor") ~= nil and findPath(root, "Arcade/MogArena_Staged") == nil)
	t.equal("nothing is missing after the cutover either", table.concat(VenueV2.missing(root, layout), ", "), "")
	t.check("the spawn is on and at the layout's spawn", spawn.Enabled == true and math.abs(spawn.CFrame.Position.X - layout.spawn.x) < 1e-6)
	t.check("a camera spot's Look moved with it", math.abs(wide:GetAttribute("Look").X - (lookBefore.X - OFFSET)) < 1e-6)
	local tagged = 0
	for _, slot in layout.stations do
		if hasTag(findPath(root, B.slotFolder(slot) .. "/" .. slot.name), Config.Venue.StationTag) then
			tagged += 1
		end
	end
	t.equal("every station is tagged", tagged, 29)
	t.check("the challenge pad is tagged", hasTag(pad, Config.Venue.ChallengePadTag))
	local ok = pcall(VenueV2.cutover, root)
	t.check("a venue that is already cut over cannot be cut over again", not ok)
	VenueV2.untag(root)
	t.check(
		"untag takes the tags off",
		not hasTag(pad, Config.Venue.ChallengePadTag)
			and not hasTag(findPath(root, B.slotFolder(layout.stations[1]) .. "/" .. layout.stations[1].name), Config.Venue.StationTag)
	)
	VenueV2.tagStations(root)
	t.check(
		"tagStations puts the station tag back",
		hasTag(findPath(root, B.slotFolder(layout.stations[1]) .. "/" .. layout.stations[1].name), Config.Venue.StationTag)
	)

	-- A finished (unstaged) build ----------------------------------------------------------------------------
	local finished = VenueV2.build(roblox.Instance.new("Folder"), 0, false, layout)
	t.equal("an unstaged build is called Venue", finished.Name, "Venue")
	t.equal("it has LayoutVersion 2 from the start", finished:GetAttribute("LayoutVersion"), layout.version)
	t.equal("and its stations are tagged by the builder", VenueV2.summary(finished, layout).tagged, 29)
	t.check(
		"its arena has the real name",
		findPath(finished, "Arcade/MogArena/ChallengePad") ~= nil and hasTag(findPath(finished, "Arcade/MogArena/ChallengePad"), Config.Venue.ChallengePadTag)
	)

	-- The aisles can be walked: no wall, landmark or station stands on an aisle's centre line.
	local solids = {}
	for _, d in finished:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.Transparency < 1 then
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
					local local_ = d.CFrame:PointToObjectSpace(roblox.Vector3.new(x, d.CFrame.Position.Y, z))
					if math.abs(local_.X) < d.Size.X / 2 - 0.01 and math.abs(local_.Z) < d.Size.Z / 2 - 0.01 then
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
	t.equal("no aisle centre line runs into anything solid", table.concat(blockedList, "; "), "")

	-- A reshaped venue: the Arcade with chamfered corners and a diagonal wall across one of them.
	-- The same generator builds it, floor and ceiling from triangles, with the arena cut out.
	local variant = table.clone(layout)
	variant.zones = table.clone(layout.zones)
	local a = layout.zones.Arcade
	variant.zones.Arcade = { points = { { a.x0, a.z0 + 30 }, { a.x0 + 30, a.z0 }, { a.x1, a.z0 }, { a.x1, a.z1 }, { a.x0, a.z1 } } }
	variant.walls = B.derivedWalls(layout)
	table.insert(variant.walls, { name = "Chamfer", points = { { a.x0, a.z0 + 30 }, { a.x0 + 30, a.z0 } }, h = 56 })
	variant.gates = {}
	for _, g in B.gates(layout) do
		variant.gates[g.name] = g
	end
	local reshaped = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true, variant)
	t.equal("the reshaped venue is missing nothing", table.concat(VenueV2.missing(reshaped, variant), ", "), "")
	local wedges = 0
	for _, d in reshaped:GetDescendants() do
		if d:IsA("WedgePart") then
			wedges += 1
		end
	end
	t.check("its chamfered floor is made of wedges", wedges > 6)
	t.equal("it still has 29 untagged stations", VenueV2.summary(reshaped, variant).stations - VenueV2.summary(reshaped, variant).tagged, 29)
	t.check("and a Floor in the Arcade model", reshaped.Zones.BO_Arcade:FindFirstChild("Floor") ~= nil)
end
