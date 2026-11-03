-- VR6 (docs/arcade-redesign.md): the numbers of the lobby promenade, the food court and the board cafe, read off the staged
-- Workspace.VenueV2 (built by venue-v2.luau with DRESS_LOBBY on). Paste into execute_luau (Edit datamodel), read-only except
-- that the path checks ask PathfindingService (nothing is changed).
-- Prints: parts, lights and SurfaceGuis per zone dress and per zone folder (against the plan's budgets), the templates the
-- dressing used (and any missing), the six SnackStool seats (name, attribute, place, facing) and the nine board tables (seats
-- and their places), the mesh sizes as placed, and whether a character can walk from the spawn to each stool, the cone, the
-- counter's front, each board table seat, each gate and the new props' front doors.

local root = workspace:FindFirstChild("VenueV2")
if not root then
	return "no Workspace.VenueV2: build it with venue-v2.luau first"
end
local off = root:GetAttribute("OffsetX") or 0
local out = {}
local function say(...)
	table.insert(out, string.format(...))
end

local budgets = { Lobby = { 500, 8 }, FoodCourt = { 250, 4 }, BoardCafe = { 300, 5 } }
local totalGuis = 0
for _, zone in { "Lobby", "FoodCourt", "BoardCafe" } do
	local dress = root[zone]:FindFirstChild(zone .. "Dress")
	local parts, lights, guis, mesh, collide, queried = 0, 0, 0, 0, 0, 0
	for _, d in if dress then dress:GetDescendants() else {} do
		if d:IsA("BasePart") then
			parts += 1
			if d:IsA("MeshPart") then
				mesh += 1
			end
			if d.CanCollide then
				collide += 1
			end
			if d.CanQuery or not d.Anchored then
				queried += 1
			end
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			guis += 1
		end
	end
	totalGuis += guis
	local folderParts = 0
	for _, f in root:GetChildren() do
		if f.Name == zone then
			for _, d in f:GetDescendants() do
				folderParts += if d:IsA("BasePart") then 1 else 0
			end
		end
	end
	say(
		"%-9s dress: %d parts (%d meshparts, %d collide, %d queried-or-loose), %d lights, %d guis; whole %s folder(s): %d parts; budget %d parts / %d lights",
		zone,
		parts,
		mesh,
		collide,
		queried,
		lights,
		guis,
		zone,
		folderParts,
		budgets[zone][1],
		budgets[zone][2]
	)
end
local allGuis, allLights, allParts = 0, 0, 0
for _, d in root:GetDescendants() do
	if d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
		allGuis += 1
	elseif d:IsA("Light") then
		allLights += 1
	elseif d:IsA("BasePart") then
		allParts += 1
	end
end
say("venue: %d parts, %d lights, %d SurfaceGui/BillboardGui (budgets 5000 / 64 / 90); the dressing's own guis: %d", allParts, allLights, allGuis, totalGuis)

-- templates and sizes as placed
local seen = {}
for _, zone in { "Lobby", "FoodCourt", "BoardCafe" } do
	local dress = root[zone]:FindFirstChild(zone .. "Dress")
	for _, d in if dress then dress:GetDescendants() else {} do
		local tpl = d:IsA("Model") and d:GetAttribute("Template")
		if tpl then
			local s = d:GetExtentsSize()
			local e = seen[tpl] or { n = 0, w = 0, h = 0, dp = 0 }
			e.n += 1
			e.w, e.h, e.dp = math.max(e.w, s.X), math.max(e.h, s.Y), math.max(e.dp, s.Z)
			seen[tpl] = e
		end
	end
end
local names = {}
for name in seen do
	table.insert(names, name)
end
table.sort(names)
for _, name in names do
	local e = seen[name]
	say("template %-14s x%-2d  largest placed extents %.1f x %.1f x %.1f", name, e.n, e.w, e.h, e.dp)
end

-- the six stools
local stools = {}
for _, d in root.FoodCourt:GetChildren() do
	if d:IsA("Seat") then
		table.insert(stools, d)
	end
end
table.sort(stools, function(a, b)
	return a.Name < b.Name
end)
for _, s in stools do
	local p = s.CFrame.Position
	say("%s: Seat, SnackStool=%s, at (%.2f, %.2f, %.2f) layout x, faces %.2f, transparency %.1f, collide %s", s.Name, tostring(s:GetAttribute("SnackStool")), p.X - off, p.Y, p.Z, s.CFrame.LookVector.X, s.Transparency, tostring(s.CanCollide))
end
-- the board tables
local tables = 0
for _, m in root.BoardCafe:GetChildren() do
	if m:IsA("Model") and m:GetAttribute("GameType") then
		tables += 1
		local s1, s2 = m:FindFirstChild("Seat1"), m:FindFirstChild("Seat2")
		say("%s %s: TableTop=%s Seat1 (%.2f, %.2f) Seat2 (%.2f, %.2f)", m.Name, tostring(m:GetAttribute("GameType")), tostring(m:FindFirstChild("TableTop") ~= nil), s1.Position.X - off, s1.Position.Z, s2.Position.X - off, s2.Position.Z)
	end
end
say("%d board tables", tables)

-- can a character walk there? (the rehearsal's nav audit does the same on the cut-over venue)
local PathfindingService = game:GetService("PathfindingService")
local spawn = root.Lobby:FindFirstChild("Spawn")
local start = spawn.Position + Vector3.new(0, 3, 0)
local targets = {}
for _, s in stools do
	table.insert(targets, { s.Name, s.Position + Vector3.new(-2.5, 0, 0) }) -- the floor in front of the stool
end
table.insert(targets, { "cone", Vector3.new(-100 + off, 3, 70) })
table.insert(targets, { "counterFront", Vector3.new(-56 + off, 3, 58) })
for _, m in root.BoardCafe:GetChildren() do
	if m:IsA("Model") and m:GetAttribute("GameType") then
		for _, n in { "Seat1", "Seat2" } do
			local seat = m:FindFirstChild(n)
			table.insert(targets, { m.Name .. "." .. n, seat.Position + Vector3.new(0, 1, 0) })
		end
	end
end
for name, x in { cafeGate = -185, foodGate = -85, prizeGate = 12, photoGate = 214, tunnel = 100 } do
	table.insert(targets, { name, Vector3.new(x + off, 3, 128) })
end
table.insert(targets, { "partyBooth1", Vector3.new(-228 + off, 3, 64) })
table.insert(targets, { "dicePlaza", Vector3.new(-222 + off, 3, 48) })
local ok, bad = 0, {}
for _, t in targets do
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false })
	local good = pcall(function()
		path:ComputeAsync(start, t[2])
	end) and path.Status == Enum.PathStatus.Success
	if good then
		ok += 1
	else
		table.insert(bad, t[1])
	end
end
say("walkable from the spawn: %d of %d%s", ok, #targets, if #bad > 0 then " (not: " .. table.concat(bad, ", ") .. ")" else "")
return table.concat(out, "\n")
