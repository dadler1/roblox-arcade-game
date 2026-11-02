-- VR3, the arena film set: the placement plan (Shared/ArenaKitPlan) stays inside the arena's budgets
-- (500 parts, 12 lights), keeps clear of the stage marks and the cutscene's camera rays, and the
-- dresser (server/ArenaDress) builds exactly the planned parts and lights from a template lookup.
-- Fake templates stand in for the generated meshes (they live in the place, not in git).

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/ArenaKitPlan.luau")
	local Dress = t.load("src/server/ArenaDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout
	local plan = Plan.build(layout)

	t.equal("the film set is off until the kit is ready", Config.Venue.DressArena, false)

	-- Budgets ---------------------------------------------------------------------------------------
	t.check("the plan has parts, meshes and lights", #plan.parts > 0 and #plan.meshes > 0 and #plan.lights > 0)
	t.check("at most 12 lights", Plan.lightCount(plan) <= Plan.LightBudget)
	t.equal("12 lights: 6 spots, 4 bowl fills and 2 screen lights", Plan.lightCount(plan), 12)
	local kinds = {}
	for _, l in plan.lights do
		kinds[l.kind] = (kinds[l.kind] or 0) + 1
	end
	t.equal("six spot lights", kinds.Spot, 6)
	t.equal("four bowl fills", kinds.Point, 4)
	t.equal("two surface lights", kinds.Surface, 2)
	t.equal("a key, a fill and a back light for each stage mark", #plan.lights - kinds.Point - kinds.Surface, 3 * #layout.hooks.stageMarks)
	for _, m in plan.meshes do
		t.check(m.id .. " is a template whose part count is known", Plan.MeshParts[m.template] ~= nil)
	end
	local ids = {}
	for _, m in plan.meshes do
		t.check(m.id .. " is unique", ids[m.id] == nil)
		ids[m.id] = true
	end
	for _, l in plan.lights do
		t.check(l.id .. " has a host", l.hostPath ~= nil or ids[l.host] == true)
	end

	-- Cans on one truss do not overlap (a can is 2.6 wide).
	for _, truss in { "A", "B" } do
		local xs = {}
		for _, m in plan.meshes do
			if m.template == "SpotCan" and m.z == plan.truss.zs[truss] then
				table.insert(xs, m.x)
			end
		end
		table.sort(xs)
		for i = 2, #xs do
			t.check(("cans %d and %d on truss %s are 3.2 apart or more"):format(i - 1, i, truss), xs[i] - xs[i - 1] >= 3.2)
		end
	end

	-- The undressed arena plus the dressing stays inside 500 parts.
	local OFFSET = Config.Venue.StagedOffsetX
	-- The crowd (Model "Fans") has its own budget (Config.ArenaCrowd.Budget), so the arena's count leaves it out.
	local function countParts(inst: any, withFans: boolean?): number
		local n = 0
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") and (withFans or not d:FindFirstAncestor("Fans")) then
				n += 1
			end
		end
		return n
	end
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local arena = root.Arcade:FindFirstChild("MogArena_Staged")
	local base = countParts(arena)
	t.check("the planned dressing fits the budget with the blockout's arena parts", base + Plan.partCount(plan) <= Plan.PartBudget)

	-- Fake kit: one model per template, named parts like the generated ones, front -Z (or +Z).
	local function fakeTemplate(name: string, partNames: { string }, size: any, front: string?): any
		local model = roblox.Instance.new("Model")
		model.Name = name
		if front then
			model:SetAttribute("Front", front)
		end
		for i, partName in partNames do
			local part = roblox.Instance.new("MeshPart")
			part.Name = partName
			part.TextureID = "rbxassetid://1"
			part.Size = roblox.Vector3.new(size[1], size[2] / #partNames, size[3])
			part.CFrame = roblox.CFrame.new(0, (i - 0.5) * size[2] / #partNames, 0)
			part.Parent = model
		end
		return model
	end
	local kit = {
		Pilaster = fakeTemplate("Pilaster", { "body" }, { 1.5, 4.6, 1.5 }),
		Truss = fakeTemplate("Truss", { "body" }, { 2.3, 2, 1.6 }),
		RailModule = fakeTemplate("RailModule", { "body" }, { 2.4, 1.7, 0.5 }),
		CrowdBackdrop = fakeTemplate("CrowdBackdrop", { "body" }, { 6.6, 3.8, 1 }, "+Z"),
		SpotCan = fakeTemplate("SpotCan", { "housing", "lens", "yoke bracket" }, { 2, 2.4, 1.5 }, "+Z"),
		Dolly = fakeTemplate("Dolly", { "camera", "dolly platform", "wheels" }, { 2.2, 3.5, 2.4 }, "+Z"),
		Crane = fakeTemplate("Crane", { "base and mast", "boom arm", "camera head" }, { 2.7, 6, 5.6 }, "+Z"),
		CrowdFanA = fakeTemplate("CrowdFanA", { "body_geom" }, { 2.2, 2.6, 0.9 }),
		CrowdFanB = fakeTemplate("CrowdFanB", { "body_geom" }, { 1.8, 2.4, 1.1 }),
		ArenaScoreboard = fakeTemplate("ArenaScoreboard", { "frame_geom", "screen faces_geom", "chains_geom", "underside cap_geom" }, { 6.95, 9, 6.95 }, "-Z"),
	}
	local function lookup(name: string): any
		return kit[name]
	end

	-- Without the kit nothing is dressed but the arena still builds and names the missing templates.
	local bare = Dress.dress(arena, root.Shell, { off = OFFSET, layout = layout, staged = true }, function()
		return nil
	end)
	t.equal("a missing kit still builds the part-made pieces", bare.parts, #plan.parts)
	t.equal("and lists every template that is missing (8 for the arena, 2 for the crowd)", #bare.missing, 10)
	t.equal("no light is placed without its host", bare.lights, 2) -- the two screen lights sit on blockout parts

	local result = Dress.dress(arena, root.Shell, { off = OFFSET, layout = layout, staged = true }, lookup)
	t.equal("no template is missing", #result.missing, 0)
	t.equal("the dresser builds exactly the planned parts", result.parts, Plan.partCount(plan))
	t.equal("and exactly the planned lights", result.lights, Plan.lightCount(plan))
	local dressModel = arena:FindFirstChild("Dress")
	t.check("the dressing is one Model called Dress in the arena group", dressModel ~= nil and dressModel.ClassName == "Model")
	t.equal("a second dress replaces the first", #arena:GetChildren() > 0 and countParts(arena), base + result.parts)
	t.check("the arena stays at 500 parts or fewer", countParts(arena) <= Plan.PartBudget)
	local lightCount = 0
	for _, d in arena:GetDescendants() do
		if d:IsA("Light") then
			lightCount += 1
		end
	end
	t.check("the arena has 12 lights or fewer", lightCount <= Plan.LightBudget)
	t.equal("and 12 lights", lightCount, 12)
	t.equal("every hook of the layout is still there", table.concat(VenueV2.missing(root), ", "), "")

	-- Everything is inert decor.
	local solid = 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or not d.Anchored) then
			solid += 1
		end
	end
	t.equal("no dress part collides, is queried or moves", solid, 0)

	-- Show mode: the bowl fills dim and come back.
	local fills = {}
	for _, d in arena:GetDescendants() do
		if d:IsA("Light") and d:GetAttribute("Role") == "BowlFill" then
			table.insert(fills, d)
		end
	end
	t.equal("four bowl fills", #fills, 4)
	local lit = fills[1].Brightness
	Dress.setShowMode(arena, true)
	t.check("show mode is a flag on the arena", arena:GetAttribute("ShowMode") == true)
	t.check("show mode dims the fills", math.abs(fills[1].Brightness - lit * Dress.ShowDim) < 1e-6)
	Dress.setShowMode(arena, false)
	t.check("and lights them again", math.abs(fills[1].Brightness - lit) < 1e-6 and arena:GetAttribute("ShowMode") == false)
	local spot = nil
	for _, d in arena:GetDescendants() do
		if d:IsA("SpotLight") then
			spot = d
		end
	end
	Dress.setShowMode(arena, true)
	t.check("the stage spots never dim", spot ~= nil and spot.Brightness > 1)
	Dress.setShowMode(arena, false)

	-- Clear of the stage marks and the thrust's edge --------------------------------------------------
	local function lo_hi(part: any): (any, any)
		-- The world box of a part: the half sizes projected on each axis through the rotation.
		local half = part.Size / 2
		local cf = part.CFrame
		local right, up, back = cf.RightVector, cf.UpVector, -cf.LookVector
		local function reach(axis: string): number
			return math.abs(right[axis]) * half.X + math.abs(up[axis]) * half.Y + math.abs(back[axis]) * half.Z
		end
		local c = cf.Position
		local rx, ry, rz = reach("X"), reach("Y"), reach("Z")
		return roblox.Vector3.new(c.X - rx, c.Y - ry, c.Z - rz), roblox.Vector3.new(c.X + rx, c.Y + ry, c.Z + rz)
	end
	local a = layout.arena
	for i, mark in layout.hooks.stageMarks do
		local intruders = {}
		for _, d in dressModel:GetDescendants() do
			if d:IsA("BasePart") then
				local lo, hi = lo_hi(d)
				-- the standing space: from the deck to head height, in the ring the plan keeps clear
				local nx = math.clamp(mark.x + OFFSET, lo.X, hi.X) - (mark.x + OFFSET)
				local nz = math.clamp(mark.z, lo.Z, hi.Z) - mark.z
				local near = nx * nx + nz * nz < (a.markClearRadius - 3) ^ 2
				if near and hi.Y > a.stageY + 0.3 and lo.Y < a.stageY + 6 then
					table.insert(intruders, d.Name)
				end
			end
		end
		t.equal(
			("nothing stands on or over mark %d (within %d studs, deck to head height)"):format(i, a.markClearRadius - 3),
			table.concat(intruders, ", "),
			""
		)
	end

	-- Inside the dome -----------------------------------------------------------------------------------
	local rim = B.bbox(a.rimPoly)
	local outside = {}
	for _, d in dressModel:GetDescendants() do
		if d:IsA("BasePart") then
			local lo, hi = lo_hi(d)
			local x = d.CFrame.Position.X - OFFSET
			-- (the bounding reach of a long rotated part is generous, so test the centre)
			if
				x < rim.x0 - 2
				or x > rim.x1 + 2
				or d.CFrame.Position.Z < rim.z0 - 3
				or d.CFrame.Position.Z > rim.z1 + 2
				or d.CFrame.Position.Y > a.dome.y1
				or d.CFrame.Position.Y < a.pitY - 1
			then
				table.insert(outside, d.Name)
			end
			t.check(d.Name .. " is a real size", lo.X < hi.X and d.Size.X > 0 and d.Size.Y > 0 and d.Size.Z > 0)
		end
	end
	t.equal("every dress part stands inside the rotunda's footprint and under the dome", table.concat(outside, ", "), "")

	-- The cutscene's camera rays ------------------------------------------------------------------------
	-- A ray from every camera spot to both stage marks must clear every rail piece (the balcony spots stand
	-- on the deck behind the rail; its opening and the knee-high rail that closes it have to let the ray by).
	local walls = B.walls(layout)
	local cuts = B.openings(layout, walls)
	local byWall = {}
	for _, c in cuts do
		byWall[c.wall] = byWall[c.wall] or {}
		byWall[c.wall][c.segment] = byWall[c.wall][c.segment] or {}
		table.insert(byWall[c.wall][c.segment], c)
	end
	local function blockedBy(from: any, to: any): string?
		for _, w in walls do
			if
				w.kind ~= "skirt"
				and (
					w.name == "RimRail"
					or w.name == "BalconyRail"
					or string.sub(w.name, 1, 15) == "BalconyRailGap_"
					or string.sub(w.name, 1, 9) == "MouthWall"
				)
			then
				for si = 1, #w.points - 1 do
					local p, q = w.points[si], w.points[si + 1]
					local dx, dz = q[1] - p[1], q[2] - p[2]
					local len = math.sqrt(dx * dx + dz * dz)
					for _, piece in B.segmentPieces(len, w.y0, w.top, (byWall[w.name] and byWall[w.name][si]) or {}) do
						-- Wall piece: points p + (dx, dz) / len * s for s in [from, to], heights y0..y1.
						local rx, rz = to.x - from.x, to.z - from.z
						local denom = rx * dz - rz * dx
						if math.abs(denom) > 1e-9 then
							local ex, ez = p[1] - from.x, p[2] - from.z
							local u = (ex * dz - ez * dx) / denom -- along the ray
							local s = (ex * rz - ez * rx) / denom * len -- along the wall, in studs
							if u >= 0 and u <= 1 and s >= piece.from and s <= piece.to then
								local y = from.y + (to.y - from.y) * u
								if y >= piece.y0 and y <= piece.y1 then
									return w.name
								end
							end
						end
					end
				end
			end
		end
		return nil
	end
	for _, spot in layout.hooks.cameraSpots do
		for i, mark in layout.hooks.stageMarks do
			local by = blockedBy(spot.from, { x = mark.x, y = mark.y + 1, z = mark.z })
			t.check(("CameraSpot_%s sees mark %d past every rail (blocked by %s)"):format(spot.name, i, tostring(by)), by == nil)
		end
	end
	for _, name in { "BalconyWest", "BalconyEast" } do
		local found = false
		for _, w in walls do
			found = found or w.name == "BalconyRailGap_" .. name
		end
		t.check(name .. " has its rail gap", found)
	end
	local rampOpen = 0
	for _, c in cuts do
		if c.wall == "BalconyRail" and c.top >= layout.arena.balconyY + Config.Venue.Heights.BalconyRail then
			rampOpen += 1
		end
	end
	t.equal("the balcony rail is open at both ramps and both camera spots", rampOpen, 4)

	-- The nosing lines are on the tiers and the sectors they belong to ---------------------------------------
	local nosings = 0
	for _, p in plan.parts do
		if string.sub(p.name, 1, 7) == "Nosing_" then
			nosings += 1
			local surfaceY = B.surfaceAt(layout, p.x, p.z)
			t.check(p.name .. " lies on a tier at its own height", surfaceY ~= nil and math.abs(surfaceY - (p.y - 0.1)) < 0.01)
		end
	end
	t.equal("a nosing line on each tier of the four sectors", nosings, 12)
end
