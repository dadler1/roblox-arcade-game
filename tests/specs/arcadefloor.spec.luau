-- The Arcade floor pass (2026-11-03): the pockets that fill the empty floor (Shared/ArcadeFloorPlan) stay inside their rooms and
-- off everything that must stay clear (aisles, stations with their fronts, reserved slots, columns, landmarks, benches, bins, each
-- other), stay inside the parts and triangles the pass was given, and every one of them is reachable from an aisle; the reserved
-- slots are invisible markers, not two stacked plates; the floor builder replaces only its own groups.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/ArcadeDressPlan.luau")
	local Floor = t.load("src/shared/ArcadeFloorPlan.luau")
	local Upgrade = t.load("src/server/ArcadeUpgrade.luau")
	local Dress = t.load("src/server/ArcadeDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local plan = Plan.build(layout, Upgrade.ledDashes, Config.ArcadeSigns.Disabled)
	local polys = VenueBlockout.zonePolygons(layout)

	-- The plan ------------------------------------------------------------------------------------------------------
	local unplaced = {}
	for _, u in plan.unplaced do
		table.insert(unplaced, u.id)
	end
	t.equal("every pocket finds a spot (none unplaced)", table.concat(unplaced, ", "), "")
	t.equal("every pocket of the list is placed", #plan.pockets, #Floor.Pockets)
	for _, pocket in Floor.Pockets do
		t.check(pocket[1] .. " is not a Party Room pocket (the ball pit stands there; R-0045, D2)", pocket[3] ~= "PartyRoom")
	end
	local parts, tris = Floor.cost(plan)
	t.check(("the pockets add at most %d parts (%d)"):format(Floor.PartCap, parts), parts <= Floor.PartCap)
	t.check(("the pockets add at most %d triangles (%d)"):format(Floor.TriCap, tris), tris <= Floor.TriCap)
	t.check("the Arcade dressing stays inside its part budget with the pockets in it", Plan.partCount(plan) < Plan.PartBudget)
	t.equal("the pockets add no light (the dressing has its eight)", Plan.lightCount(plan), 8)

	-- Every piece ------------------------------------------------------------------------------------------------------
	local obstacles = Plan.floorObstacles(layout)
	local feet = {} -- { id, poly } of every piece, for the pairwise check
	local function piecePoly(m: any): any
		local tpl = Floor.Templates[m.template]
		local scale = m.height / tpl.h
		local pad = Floor.Margin * 2 -- the clear floor round every piece
		return VenueBlockout.rectPoly(m.x, m.z, tpl.w * scale + pad, tpl.d * scale + pad, m.yaw)
	end
	-- every wall segment, a stud thicker than it is (inner walls are not in any zone polygon)
	local wallFeet = {}
	for _, wall in VenueBlockout.walls(layout) do
		for i = 1, #wall.points - 1 do
			local p, q = wall.points[i], wall.points[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0 then
				table.insert(
					wallFeet,
					VenueBlockout.rectPoly((p[1] + q[1]) / 2, (p[2] + q[2]) / 2, (wall.thickness or 1) + 1, len, math.deg(math.atan2(dx, dz)))
				)
			end
		end
	end
	for _, m in plan.meshes do
		if m.pocket then
			local tpl = Floor.Templates[m.template]
			t.check(m.id .. " uses a known template", tpl ~= nil)
			t.check(m.id .. " is scaled between 1x and 2x its template", m.height >= tpl.h * 0.9 and m.height <= tpl.h * 2)
			local poly = piecePoly(m)
			table.insert(feet, { id = m.id, poly = poly, pocket = m.pocket })
			for _, v in poly do
				t.check(
					m.id .. " stays inside " .. m.zone .. " itself, not in a room cut out of it",
					VenueBlockout.contains(polys[m.zone], v[1], v[2])
						and VenueLayout.distanceToBoundary(polys[m.zone], v[1], v[2]) >= 0.4
						and VenueBlockout.zoneAt(layout, v[1], v[2]) == m.zone
				)
			end
			local wallHits = 0
			for _, w in wallFeet do
				if VenueBlockout.convexOverlap(poly, w) then
					wallHits += 1
				end
			end
			t.equal(m.id .. " touches no wall", wallHits, 0)
			local hit = 0
			for _, o in obstacles do
				if VenueBlockout.convexOverlap(poly, o) then
					hit += 1
				end
			end
			t.equal(m.id .. " stands on no aisle, station, reserved slot, column or landmark", hit, 0)
		end
	end
	for _, p in plan.parts do
		if p.group == "Floor_Rugs" then
			local pocketYaw = 0
			for _, pk in plan.pockets do
				if pk.id .. "_Rug" == p.name then
					pocketYaw = pk.yaw
				end
			end
			local poly = VenueBlockout.rectPoly(p.x, p.z, p.sx, p.sz, pocketYaw)
			table.insert(feet, { id = p.name, poly = poly, pocket = string.match(p.name, "^(.-)_Rug$"), rug = true })
			local hit = 0
			for _, o in obstacles do
				if VenueBlockout.convexOverlap(poly, o) then
					hit += 1
				end
			end
			t.equal(p.name .. " lies on no aisle, station, reserved slot, column or landmark", hit, 0)
			t.check(p.name .. " is a thin round rug", p.round == true and p.sy <= 0.15 and p.sx == p.sz)
			t.check(p.name .. " is a rug style the dresser knows", p.style == "rugTrim" or p.style == "rugViolet" or p.style == "rugPlum")
			t.check(p.name .. " is above its room's floor (tops 0.1) and below the LED dashes (0.28)", p.y - p.sy / 2 >= 0.099 and p.y + p.sy / 2 <= 0.25)
		end
	end
	local pairs = 0
	for i = 1, #feet do
		for j = i + 1, #feet do
			local a, b = feet[i], feet[j]
			if a.pocket ~= b.pocket and VenueBlockout.convexOverlap(a.poly, b.poly) then
				pairs += 1
			end
		end
	end
	t.equal("no two pockets overlap", pairs, 0)
	-- Everything that looks like a seat is one (Daniel, 2026-11-03): couches, poufs and benches each have a Seat part inside them, and every
	-- Seat belongs to one of them; nothing is a "cloud" or a pile of cases (the templates the pockets may use are listed in Templates).
	local seatingTemplates = { LoungeCouch = true, LoungePouf = true, BenchB = true }
	-- a seat belongs to a piece when it is within the piece's half width (plus a stud) of its centre
	local function reach(m: any): number
		local tpl = Floor.Templates[m.template]
		return tpl.w * (m.height / tpl.h) / 2 + 1
	end
	local seats = {}
	for _, p in plan.parts do
		if p.group == "Floor_Seats" then
			table.insert(seats, p)
			t.check(p.name .. " is a seat part", p.seat == true and p.style == "hidden")
		end
	end
	local sittable, unseated = 0, 0
	for _, m in plan.meshes do
		if m.pocket and seatingTemplates[m.template] then
			sittable += 1
			local near = 0
			for _, sp in seats do
				if math.sqrt((sp.x - m.x) ^ 2 + (sp.z - m.z) ^ 2) <= reach(m) and string.sub(sp.name, 1, #m.pocket + 1) == m.pocket .. "_" then
					near += 1
				end
			end
			if near == 0 then
				unseated += 1
			end
			t.check(m.id .. " has a seat inside it", near >= 1)
		end
	end
	t.check("there are couches, poufs and benches to sit on", sittable >= 10)
	t.equal("no couch, pouf or bench is without a seat", unseated, 0)
	local orphanSeats = 0
	for _, sp in seats do
		local owned = false
		for _, m in plan.meshes do
			if
				m.pocket
				and seatingTemplates[m.template]
				and math.sqrt((sp.x - m.x) ^ 2 + (sp.z - m.z) ^ 2) <= reach(m)
				and string.sub(sp.name, 1, #m.pocket + 1) == m.pocket .. "_"
			then
				owned = true
			end
		end
		if not owned then
			orphanSeats += 1
		end
	end
	t.equal("every seat is inside a couch, a pouf or a bench", orphanSeats, 0)
	for _, m in plan.meshes do
		t.check(
			m.id .. " is not a cloud, a rack or a pile of crates",
			m.template ~= "CloudPuff" and m.template ~= "BallRack" and m.template ~= "CrateStack" and m.template ~= "Beanbag"
		)
	end
	-- no clusters of the same thing: at most one lounge per room, and two pockets of one recipe are 20 studs apart or more
	local lounges = {}
	for _, p in plan.pockets do
		if p.recipe == "lounge" then
			lounges[p.zone] = (lounges[p.zone] or 0) + 1
		end
	end
	for zone, n in lounges do
		t.equal(zone .. " has one lounge", n, 1)
	end
	for i, a in plan.pockets do
		for j = i + 1, #plan.pockets do
			local b = plan.pockets[j]
			if a.recipe == b.recipe then
				t.check(a.id .. " and " .. b.id .. " (" .. a.recipe .. ") are 20 studs apart or more", math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) >= 20)
			end
		end
	end
	-- a walkable gap between a lounge's couches (a character is 2 studs wide: 4 or more clear between the two couches)
	for _, a in plan.meshes do
		if a.template == "LoungeCouch" then
			for _, b in plan.meshes do
				if b.template == "LoungeCouch" and a.id < b.id and a.pocket == b.pocket then
					local gap = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
						- 2 * (Floor.Templates.LoungeCouch.d * (a.height / Floor.Templates.LoungeCouch.h)) / 2
					t.check(a.pocket .. "'s couches have 4 clear studs between them (" .. string.format("%.1f", gap) .. ")", gap >= 4)
				end
			end
		end
	end

	-- the benches and bins keep their own spots
	local clash = 0
	for _, m in plan.meshes do
		if not m.pocket and (m.group == "Benches" or m.group == "Bins") then
			local foot = Plan.propFootprint(if m.group == "Benches" then "bench" else "bin", m.x, m.z, m.yaw)
			for _, f in feet do
				if VenueBlockout.convexOverlap(foot, f.poly) then
					clash += 1
				end
			end
		end
	end
	t.equal("no pocket piece sits on a bench or a bin", clash, 0)

	-- Reachable and out in the open -------------------------------------------------------------------------------------
	local aisles = VenueLayout.aislePolygons(layout)
	local function distanceToAisle(x: number, z: number): number
		local best = math.huge
		for _, a in aisles do
			local poly = a.corners
			if VenueBlockout.contains(poly, x, z) then
				return 0
			end
			best = math.min(best, VenueLayout.distanceToBoundary(poly, x, z))
		end
		return best
	end
	for _, p in plan.pockets do
		t.check(("%s is %.0f studs from an aisle (62 or less)"):format(p.id, distanceToAisle(p.x, p.z)), distanceToAisle(p.x, p.z) <= 62)
		local stations = 0
		for _, s in layout.stations do
			if s.zone == p.zone and math.sqrt((s.cf.x - p.x) ^ 2 + (s.cf.z - p.z) ^ 2) < 6 then
				stations += 1
			end
		end
		t.equal(p.id .. " does not crowd a cabinet (none within 6 studs)", stations, 0)
	end
	-- every room that holds stations and is bigger than 2,500 square studs gets a pocket (a playground, not a maze: a few, not a forest)
	local perRoom = {}
	for _, p in plan.pockets do
		perRoom[p.zone] = (perRoom[p.zone] or 0) + 1
	end
	for zone, n in perRoom do
		local area = math.abs(VenueLayout.polygonArea(polys[zone]))
		t.check(("%s has %d pockets on %d square studs (one per 450 or more)"):format(zone, n, area), area / n >= 450)
	end
	t.check("the Sports Court, the biggest empty room, got the most", (perRoom.SportsCourt or 0) >= 4)

	-- The reserved slots are markers ------------------------------------------------------------------------------------------
	local root = VenueV2.build(roblox.Instance.new("Folder"), Config.Venue.StagedOffsetX, true)
	local reserved, visible, lit = 0, 0, 0
	for _, d in root.Arcade:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Reserved") == true then
			reserved += 1
			if d.Transparency < 1 then
				visible += 1
			end
		end
		if d:IsA("BasePart") and string.sub(d.Name, 1, 4) == "Lit_" then
			lit += 1
		end
	end
	t.equal("all 28 reserved slots are still there", reserved, 28)
	t.equal("and invisible (no plate, no inset: two stacked rectangles)", visible, 0)
	t.equal("no lit inset is built", lit, 0)
	t.check("the PadInsets folder stays (the Prize Hall dressing and the budget row read it)", root.Arcade:FindFirstChild("PadInsets") ~= nil)

	-- The floor builder -----------------------------------------------------------------------------------------------------
	local function fakeTemplate(name: string, count: number, size: any): any
		local model = roblox.Instance.new("Model")
		model.Name = name
		for i = 1, count do
			local part = roblox.Instance.new("MeshPart")
			part.Name = "p" .. i
			part.TextureID = "rbxassetid://1"
			part.Size = roblox.Vector3.new(size[1], size[2] / count, size[3])
			part.CFrame = roblox.CFrame.new(0, (i - 0.5) * size[2] / count, 0)
			part.Parent = model
		end
		return model
	end
	local kit = {}
	for name, tpl in Floor.Templates do
		kit[name] = fakeTemplate(name, tpl.parts, { tpl.w, tpl.h, tpl.d })
	end
	local function lookup(name: string): any
		return kit[name]
	end
	local ctx = { off = Config.Venue.StagedOffsetX, layout = layout, staged = true }
	Dress.dress(root, ctx, lookup)
	local dressModel = root.Arcade.ArcadeDress
	local function inFloorGroup(d: any): boolean
		local node = d
		while node and node ~= dressModel do
			if string.sub(node.Name, 1, 6) == "Floor_" or node.Name == "Led" or node.Name == "Gold" then
				return true
			end
			node = node.Parent
		end
		return false
	end
	local function snapshot(): string
		local lines = {}
		for _, d in dressModel:GetDescendants() do
			if d:IsA("BasePart") and not inFloorGroup(d) then
				table.insert(lines, d:GetFullName() .. "|" .. tostring(d.CFrame.Position))
			end
		end
		table.sort(lines)
		return table.concat(lines, "\n")
	end
	local before = snapshot()
	local floorGroups = 0
	for _, g in dressModel:GetChildren() do
		if string.sub(g.Name, 1, 6) == "Floor_" or g.Name == "Led" or g.Name == "Gold" then
			floorGroups += 1
		end
	end
	t.check("the full dress builds the floor groups (pockets, LED dashes, gold chevrons)", floorGroups >= 5)
	local ownParts = 0 -- the part-made pieces of those groups, plus the pockets' mesh parts
	for _, p in plan.parts do
		if string.sub(p.group, 1, 6) == "Floor_" or p.group == "Led" or p.group == "Gold" then
			ownParts += 1
		end
	end
	for _, m in plan.meshes do
		if m.pocket then
			ownParts += Plan.MeshParts[m.template]
		end
	end
	local result = Dress.dressFloor(root, ctx, lookup)
	t.equal("the floor builder builds every planned part of its groups", result.built, ownParts)
	t.equal("and misses no template", #result.missing, 0)
	t.equal("and leaves no pocket unplaced", #result.unplaced, 0)
	local again = 0
	for _, g in dressModel:GetChildren() do
		if string.sub(g.Name, 1, 6) == "Floor_" or g.Name == "Led" or g.Name == "Gold" then
			again += 1
		end
	end
	t.equal("running it again replaces the floor groups, not adds to them", again, floorGroups)
	t.equal("and touches nothing else in the dressing", snapshot(), before)
	local solid, queried = 0, 0
	for _, g in dressModel:GetChildren() do
		if string.sub(g.Name, 1, 6) == "Floor_" then
			for _, d in g:GetDescendants() do
				if d:IsA("BasePart") then
					if d.CanCollide then
						solid += 1
					end
					if d.CanQuery then
						queried += 1
					end
				end
			end
		end
	end
	t.check("the big pieces collide", solid > 20)
	local goldY = {}
	for _, bar in dressModel.Gold:GetChildren() do
		goldY[string.format("%.2f", bar.CFrame.Position.Y)] = true
	end
	t.check("the two bars of a gold chevron sit at different heights (0.28 and 0.32)", goldY["0.28"] == true and goldY["0.32"] == true)
	local dashes = 0
	for _, d in dressModel.Led:GetChildren() do
		dashes += 1
	end
	t.check(("the loop has %d LED dashes (111 after the pass; 147 before it, at pitch 6)"):format(dashes), dashes < 125 and Plan.Led.pitch == 8)
	t.equal("but no floor part is queried (the regulars' leg checks and the camera ignore them)", queried, 0)
end
