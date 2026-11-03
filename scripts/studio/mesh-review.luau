-- Review helper for generate_mesh results (docs/mesh-replacement-plan.md section 5: inspect every generated model from the front,
-- back, side and three-quarter view, measure it, store it in ServerStorage.ArcadeKit). Load it from execute_luau (Edit datamodel)
-- through the report receiver, with ONE table argument whose `mode` is:
--   adopt    { tag = "Assistant-...", name = "StoolA" }   moves the generated model (found by its CollectionService tag, or by
--            `from` = an instance name in Workspace) into Workspace.MeshReview as "<name>", flattened to Model > MeshParts, at
--            identity orientation (the generator leaves it turned 45 degrees; its front is -Z), and prints its measures
--   measure  { name = "StoolA" }                         bounds, parts, triangles per part (EditableMesh faces), front vector
--   strip    { names = { "StoolA", "StoolB" } }          lays four copies of each (front, back, side, three-quarter) in a row,
--            one row per name, 8 studs apart, so ONE screenshot shows all four views; prints where to point the camera
--   store    { name = "StoolA", as = "ArcadeStool", stage = "MR1", tris = nil }   puts a copy into ServerStorage.ArcadeKit with
--            attributes Tris, Stage, Front = "-Z" (replacing one of that name)
--   scale    { name = "StoolA", height = 2.0, maxWidth = 2.6 }  scales the review copy uniformly about its bottom centre
--   seattop  { name = "ChairA", frontOffset = 0.2 }       measures where the cushion top is (fraction of the height) and sets SeatTopFrac
--   drop     { names = { ... } }                         deletes review models (and the whole Workspace.MeshReview if none left)
-- The scene sits at (0, 300, -900), far from the venues, and is deleted when done.

local args = ...
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local BASE = Vector3.new(0, 300, -900)

local function scene(): Folder
	local f = workspace:FindFirstChild("MeshReview")
	if not f then
		f = Instance.new("Folder")
		f.Name = "MeshReview"
		f.Parent = workspace
	end
	return f
end

local function triangles(part: MeshPart): number
	local ok, n = pcall(function()
		local em = AssetService:CreateEditableMeshAsync(Content.fromUri(part.MeshId))
		local c = #em:GetFaces()
		em:Destroy()
		return c
	end)
	return if ok then n else -1
end

local function flatten(source: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local c = d:Clone()
			for _, x in c:GetChildren() do
				x:Destroy()
			end
			c.Anchored = true
			c.Parent = m
		end
	end
	return m
end

local function describe(m: Model): string
	local cf, size = m:GetBoundingBox()
	local lines = { ("%s: bounds %.2f x %.2f x %.2f (W x H x D)"):format(m.Name, size.X, size.Y, size.Z) }
	local total = 0
	for _, p in m:GetChildren() do
		if p:IsA("MeshPart") then
			local t = triangles(p)
			total += math.max(t, 0)
			table.insert(
				lines,
				("  part %-22s size %.2f x %.2f x %.2f  tris %d  colour %s"):format(p.Name, p.Size.X, p.Size.Y, p.Size.Z, t, p.Color:ToHex())
			)
		end
	end
	table.insert(lines, ("  triangles %d, parts %d, orientation look %s"):format(total, #m:GetChildren(), tostring(cf.LookVector)))
	return table.concat(lines, "\n")
end

local mode = args.mode
local review = scene()
if mode == "adopt" then
	local src
	if args.tag then
		for _, i in CollectionService:GetTagged(args.tag) do
			src = i
		end
	else
		src = workspace:FindFirstChild(args.from)
	end
	if not src then
		return "no model found for " .. tostring(args.tag or args.from)
	end
	src:PivotTo(CFrame.new(BASE + Vector3.new(0, 10, 0))) -- identity orientation: the mesh's front is then -Z
	local m = flatten(src, args.name)
	local old = review:FindFirstChild(args.name)
	if old then
		old:Destroy()
	end
	m.Parent = review
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, BASE.Y - (cf.Position.Y - size.Y / 2), 0)) -- bottom on the scene's floor line
	src:Destroy()
	return describe(m)
elseif mode == "measure" then
	return describe(review[args.name])
elseif mode == "scale" then
	local m = review[args.name]
	local cf, size = m:GetBoundingBox()
	local factor = args.height / size.Y
	if args.maxWidth then
		factor = math.min(factor, args.maxWidth / math.max(size.X, size.Z))
	end
	local centre = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local off = p.Position - centre
			local rot = p.CFrame.Rotation
			p.Size = p.Size * factor
			p.CFrame = CFrame.new(centre + off * factor) * rot
		end
	end
	return ("scaled by %.3f\n%s"):format(factor, describe(m))
elseif mode == "strip" then
	local out = {}
	for row, name in args.names do
		local m = review[name]
		local cf, size = m:GetBoundingBox()
		local span = math.max(size.X, size.Z) * 1.6
		for i, yaw in { 0, 180, 90, 45 } do
			local c = m:Clone()
			c.Name = name .. "_v" .. i
			c.Parent = review
			local pc, ps = c:GetBoundingBox()
			c:PivotTo(CFrame.new(BASE + Vector3.new((i - 2.5) * span, size.Y / 2 + 4 + (row - 1) * (size.Y * 1.6 + 1), 40)) * CFrame.Angles(0, math.rad(yaw), 0))
		end
		table.insert(out, ("%s row %d: span %.1f"):format(name, row, span))
	end
	table.insert(out, ("camera: from %s looking at %s"):format(tostring(BASE + Vector3.new(0, 14, 40 - 16)), tostring(BASE + Vector3.new(0, 8, 40))))
	return table.concat(out, "\n")
elseif mode == "store" then
	local kit = ServerStorage:FindFirstChild("ArcadeKit")
	local old = kit:FindFirstChild(args.as)
	if old then
		old:Destroy()
	end
	local c = review[args.name]:Clone()
	c.Name = args.as
	local total = 0
	for _, p in c:GetChildren() do
		if p:IsA("MeshPart") then
			total += math.max(triangles(p), 0)
		end
	end
	c:SetAttribute("Tris", args.tris or total)
	c:SetAttribute("Stage", args.stage or "MR1")
	c:SetAttribute("Front", "-Z")
	local cf, size = c:GetBoundingBox()
	c:PivotTo(CFrame.new(0, size.Y / 2, 0))
	c.Parent = kit
	return ("stored ArcadeKit.%s: %d parts, %d tris, %.2f x %.2f x %.2f"):format(args.as, #c:GetChildren(), total, size.X, size.Y, size.Z)
elseif mode == "seattop" then
	-- where a chair's cushion top is, as a fraction of its height: a ray down at a point in front of the backrest (front is -Z).
	-- Stored as the attribute SeatTopFrac on the review model (store copies it); FurnitureDress scales the chair so the cushion meets the Seat.
	local m = review[args.name]
	local cf, size = m:GetBoundingBox()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { m }
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanQuery = true
		end
	end
	local hit = workspace:Raycast(Vector3.new(cf.Position.X, cf.Position.Y + size.Y, cf.Position.Z - size.Z * (args.frontOffset or 0.2)), Vector3.new(0, -size.Y * 2, 0), params)
	if not hit then
		return "no hit"
	end
	local frac = (hit.Position.Y - (cf.Position.Y - size.Y / 2)) / size.Y
	m:SetAttribute("SeatTopFrac", frac)
	return ("seat top at %.3f of the height (%.2f of %.2f)"):format(frac, hit.Position.Y - (cf.Position.Y - size.Y / 2), size.Y)
elseif mode == "drop" then
	for _, name in args.names or {} do
		for _, c in review:GetChildren() do
			if c.Name == name or string.sub(c.Name, 1, #name + 2) == name .. "_v" then
				c:Destroy()
			end
		end
	end
	if #review:GetChildren() == 0 or args.all then
		review:Destroy()
	end
	return "dropped"
end
return "unknown mode " .. tostring(mode)
