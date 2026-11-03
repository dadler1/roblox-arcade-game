-- Mesh and material audit of the staged venue (docs/mesh-replacement-plan.md, section 4 step 1 and the quality lesson of
-- 2026-11-03). Paste into execute_luau (Edit datamodel) after scripts/studio/venue-v2.luau built Workspace.VenueV2.
-- Returns ONE string:
--   * parts, lights, guis, MeshParts and the PLACED triangle total (a mesh's triangles are measured once per MeshId with
--     AssetService:CreateEditableMeshAsync(...):GetFaces(), cached in an attribute of ServerStorage so a rerun is quick)
--   * the biggest triangle lines (by mesh name, count and share)
--   * the STREAMED-IN triangles at three viewpoints (every MeshPart within RADIUS studs): the spawn, the arena mouth and
--     the plaza (the 250,000 cap of docs/arcade-redesign.md section 5 is compared with these)
--   * the plain-colour offenders per zone: FloorPiece / GroundPiece / Wall_* parts that are SmoothPlastic with no
--     MaterialVariant, visible Landmark_* blockout boxes, and box seats
-- Set STEP = "measure" first if the cache is empty (it measures in chunks and returns "more" until done), then "report".

local STEP, TOP = ...
STEP = STEP or "report"
TOP = TOP or 14 -- how many families the "biggest lines" row lists (pass 80 for all)
local RADIUS = 384
local CHUNK = 40

local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local root = workspace:FindFirstChild("VenueV2")
if not root then
	return "no Workspace.VenueV2"
end
local off = root:GetAttribute("OffsetX") or 1000

local cache = {}
do
	local raw = ServerStorage:GetAttribute("MeshAuditCache")
	if type(raw) == "string" then
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok then
			cache = decoded
		end
	end
end

if STEP == "measure" then
	local todo = {}
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") and d.MeshId ~= "" and cache[d.MeshId] == nil and not todo[d.MeshId] then
			todo[d.MeshId] = true
		end
	end
	local done, left = 0, 0
	for id in todo do
		if done < CHUNK then
			local ok, count = pcall(function()
				local em = AssetService:CreateEditableMeshAsync(Content.fromUri(id))
				local c = #em:GetFaces()
				em:Destroy()
				return c
			end)
			cache[id] = if ok then count else -1
			done += 1
		else
			left += 1
		end
	end
	ServerStorage:SetAttribute("MeshAuditCache", HttpService:JSONEncode(cache))
	return ("measured %d, %d left"):format(done, left)
end

-- STEP "stamp": writes the measured triangle count into a numeric `Tris` attribute of every MeshPart in ServerStorage.ArcadeKit
-- (so every copy a builder stamps carries it) and of every MeshPart in Workspace.VenueV2. The rehearsal's budgets audit
-- (tools/rbxtest/studio/budgets.luau) sums these instead of its 500 per mesh estimate. Run "measure" first until nothing is left.
if STEP == "stamp" then
	local stamped, missing = 0, 0
	local kit = ServerStorage:FindFirstChild("ArcadeKit")
	for _, container in { kit, root } do
		for _, d in if container then container:GetDescendants() else {} do
			if d:IsA("MeshPart") and d.MeshId ~= "" then
				local t = cache[d.MeshId]
				if t and t > 0 then
					d:SetAttribute("Tris", t)
					stamped += 1
				else
					missing += 1
				end
			end
		end
	end
	return ("stamped %d MeshParts with Tris, %d without a measurement"):format(stamped, missing)
end

local out = {}
local parts, lights, guis, meshParts, placed, unmeasured = 0, 0, 0, 0, 0, 0
local lines = {} -- name -> { n, tris }
local meshes = {} -- { part, tris }
-- The family of a mesh: the Look or Template of the nearest model that has one (cabinet shells, trusses, spot cans,
-- stools...), the fans by their model, otherwise the name of the grandparent model with its digits taken off.
local function nameOf(p: Instance): string
	local a = p.Parent
	local hops = 0
	while a and a ~= root and hops < 8 do
		local look = a:GetAttribute("Look") or a:GetAttribute("Template")
		if look then
			return tostring(look)
		end
		if a.Name == "Fans" then
			return "Fans"
		end
		a = a.Parent
		hops += 1
	end
	local g = p.Parent and p.Parent.Parent
	local name = if g and g ~= root then g.Name else p.Name
	return (name:gsub("[_%d]+$", ""))
end
for _, d in root:GetDescendants() do
	if d:IsA("Light") then
		lights += 1
	elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
		guis += 1
	elseif d:IsA("BasePart") then
		parts += 1
		if d:IsA("MeshPart") and d.MeshId ~= "" then
			meshParts += 1
			local t = cache[d.MeshId]
			if t == nil or t < 0 then
				unmeasured += 1
				t = 0
			end
			placed += t
			table.insert(meshes, { d, t })
			local key = nameOf(d)
			lines[key] = lines[key] or { 0, 0 }
			lines[key][1] += 1
			lines[key][2] += t
		end
	end
end
table.insert(
	out,
	("parts %d, lights %d, guis %d, MeshParts %d, placed triangles %d (%d MeshParts unmeasured)"):format(parts, lights, guis, meshParts, placed, unmeasured)
)

local sorted = {}
for k, v in lines do
	table.insert(sorted, { k, v[1], v[2] })
end
table.sort(sorted, function(a, b)
	return a[3] > b[3]
end)
local top = {}
for i = 1, math.min(TOP, #sorted) do
	table.insert(top, ("%s x%d=%d"):format(sorted[i][1], sorted[i][2], sorted[i][3]))
end
table.insert(out, "biggest lines: " .. table.concat(top, ", "))

local views = {
	spawn = Vector3.new(100 + off, 5, 170),
	arenaMouth = Vector3.new(100 + off, 5, -2),
	plaza = Vector3.new(100 + off, 5, 50),
	-- the west wing's rooms (VR7): the Show Lounge's dance floor, a Jam Room, the Sky Climb atrium's floor and the Back Hall
	showLounge = Vector3.new(-166 + off, 5, -28),
	jamRoom = Vector3.new(-214 + off, 5, -143),
	skyFloor = Vector3.new(-78 + off, 3, -125),
	backHall = Vector3.new(-134 + off, 5, -160),
}
-- The venue is about 480 x 370 studs, so every MeshPart is inside 384 studs of any viewpoint (a default StreamingTargetRadius
-- of 1024 streams all of it in); the smaller radii say what a device with a short streaming radius keeps.
local order = { "spawn", "arenaMouth", "plaza", "showLounge", "jamRoom", "skyFloor", "backHall" }
for _, name in order do
	local at = views[name]
	local cells = {}
	for _, radius in { 96, 160, 256, RADIUS } do
		local sum, count = 0, 0
		for _, m in meshes do
			if (m[1].Position - at).Magnitude <= radius then
				sum += m[2]
				count += 1
			end
		end
		table.insert(cells, ("r%d: %d tris / %d parts"):format(radius, sum, count))
	end
	table.insert(out, ("streamed in at %s: %s"):format(name, table.concat(cells, "; ")))
end

-- The biggest families inside the 96 stud radius of each viewpoint (the cap of 250,000 is compared with r96 and r160).
for _, name in order do
	local at = views[name]
	for _, radius in { 96, 160 } do
		local by = {}
		for _, m in meshes do
			if (m[1].Position - at).Magnitude <= radius then
				local key = nameOf(m[1])
				by[key] = by[key] or { 0, 0 }
				by[key][1] += 1
				by[key][2] += m[2]
			end
		end
		local list = {}
		for k, v in by do
			table.insert(list, { k, v[1], v[2] })
		end
		table.sort(list, function(a, b)
			return a[3] > b[3]
		end)
		local cells = {}
		for i = 1, math.min(12, #list) do
			table.insert(cells, ("%s %dx=%d"):format(list[i][1], list[i][2], list[i][3]))
		end
		table.insert(out, ("families at %s r%d: %s"):format(name, radius, table.concat(cells, ", ")))
	end
end

-- Plain-colour offenders: large surfaces with no material variant, blockout boxes, box seats.
local zonesFolder = root:FindFirstChild("Zones")
local plain = { floor = 0, ground = 0, wall = 0 }
local floorArea, wallArea = 0, 0
local variants = {}
local function count(d: BasePart)
	local v = d.MaterialVariant
	if v ~= "" then
		variants[v] = (variants[v] or 0) + 1
	end
	return v == ""
end
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		if d.Name == "FloorPiece" or d.Name == "Floor" then
			if count(d) and d.Material == Enum.Material.SmoothPlastic then
				plain.floor += 1
				floorArea += if d:IsA("WedgePart") then d.Size.Y * d.Size.Z / 2 else d.Size.X * d.Size.Z
			end
		elseif d.Name == "GroundPiece" or d.Name == "Ground" then
			if count(d) and d.Material == Enum.Material.SmoothPlastic then
				plain.ground += 1
			end
		elseif string.sub(d.Name, 1, 5) == "Wall_" then
			if count(d) and d.Material == Enum.Material.SmoothPlastic and d.Transparency < 0.5 then
				plain.wall += 1
				wallArea += math.max(d.Size.X, d.Size.Z) * d.Size.Y
			end
		end
	end
end
table.insert(
	out,
	("plain SmoothPlastic with no MaterialVariant: %d floor pieces (%d sq studs), %d ground pieces, %d wall slabs (%d sq studs)"):format(
		plain.floor,
		floorArea,
		plain.ground,
		plain.wall,
		wallArea
	)
)
local vs = {}
for k, v in variants do
	table.insert(vs, k .. "=" .. v)
end
table.sort(vs)
table.insert(out, "MaterialVariant use: " .. (if #vs == 0 then "none" else table.concat(vs, " ")))

local landmarks, boxSeats = {}, 0
for _, d in root:GetDescendants() do
	if
		d:IsA("BasePart")
		and string.sub(d.Name, 1, 9) == "Landmark_"
		and d.Transparency < 0.9
		and not d:IsA("MeshPart")
		and d:GetAttribute("DressedBy") == nil
	then
		table.insert(landmarks, d.Name)
	elseif d:IsA("Seat") and d.Transparency < 0.9 and not d:IsA("MeshPart") then
		boxSeats += 1
	end
end
table.sort(landmarks)
table.insert(out, ("visible blockout landmarks (%d): %s"):format(#landmarks, table.concat(landmarks, " ")))
table.insert(out, ("visible box seats: %d"):format(boxSeats))
return table.concat(out, "\n")
