-- VR6, the lobby promenade, the food court and the board cafe: the placement plan (Shared/LobbyPlan) stays inside the
-- plan's budgets (lobby 500 parts and 8 lights; the food court and the cafe their own), keeps every freestanding piece on
-- clear floor inside its room, leaves the spawn, the welcome runner and the way into every gate open, gives each
-- storefront its own look in its destination's colour, and keeps the snack stools and the nine board tables as the
-- blockout built them; the dresser (server/LobbyDress) builds exactly the planned parts from a template lookup. Fake
-- templates stand in for the generated meshes (they live in the place, not in git).

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local VenueStyle = t.load("src/shared/VenueStyle.luau")
	local Config = t.load("src/shared/Config.luau")
	local SignStyle = t.load("src/shared/SignStyle.luau")
	local Plan = t.load("src/shared/LobbyPlan.luau")
	local Dress = t.load("src/server/LobbyDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout
	local plan = Plan.build(layout)
	local polys = B.zonePolygons(layout)
	local ceilingOf = layout.ceilingY

	t.equal("the lobby's dressing is off until the kit is ready", Config.Venue.DressLobby, false)

	-- Budgets ------------------------------------------------------------------------------------------------------------------------
	for _, zone in Plan.Zones do
		local b = Plan.Budgets[zone]
		t.check(("%s has %d parts (budget %d)"):format(zone, Plan.partCount(plan, zone), b.parts), Plan.partCount(plan, zone) <= b.parts)
		t.check(("%s has %d lights (budget %d)"):format(zone, Plan.lightCount(plan, zone), b.lights), Plan.lightCount(plan, zone) <= b.lights)
	end
	t.equal("the lobby's budget is the plan's: 500 parts and 8 lights", Plan.Budgets.Lobby.parts * 1000 + Plan.Budgets.Lobby.lights, 500008)
	t.check(
		("%d SurfaceGuis (budget %d), and the venue's 76 plus these stay at 90"):format(Plan.guiCount(plan), Plan.GuiBudget),
		Plan.guiCount(plan) <= Plan.GuiBudget and 76 + Plan.guiCount(plan) <= 90
	)
	t.check("the venue stays under 64 lights: the Arcade's 17, the arena's 12 and these", 17 + 12 + Plan.lightCount(plan) <= 64)
	t.equal(
		"every part, text, mesh and light is counted in exactly one of the three zones",
		Plan.partCount(plan),
		Plan.partCount(plan, "Lobby") + Plan.partCount(plan, "FoodCourt") + Plan.partCount(plan, "BoardCafe")
	)

	-- Every part is a number and has a style the dresser knows ---------------------------------------------------------------------------------
	local byName = {}
	for _, p in plan.parts do
		for _, k in { "x", "y", "z", "sx", "sy", "sz", "yaw" } do
			t.check(p.name .. " has a number for " .. k, type(p[k]) == "number" and p[k] == p[k])
		end
		t.check(p.name .. " has a style the dresser knows", Dress.Styles[p.style] ~= nil)
		t.check(p.name .. " has a unique name", byName[p.name] == nil)
		byName[p.name] = p
		t.check(p.name .. " is a zone of the plan", Plan.Budgets[p.zone] ~= nil)
	end
	for _, l in plan.lights do
		t.check(l.id .. " has a host part", byName[l.host] ~= nil)
		t.check(l.id .. " has a colour the dresser knows", Dress.LightColors[l.color] ~= nil)
	end
	for _, tx in plan.texts do
		t.check("the text " .. tx.text .. " has a host part", byName[tx.part] ~= nil)
	end
	-- Parts stand on the floor or hang under the ceiling of their room, and are inside it (a wall part is at most 1.5 from its edge)
	local function inZone(zone: string, x: number, z: number): boolean
		return B.contains(polys[zone], x, z) or VenueLayout.distanceToBoundary(polys[zone], x, z) <= 1.5
	end
	for _, p in plan.parts do
		t.check(
			p.name .. " is above the floor",
			p.y - math.max(p.sy, p.shape == "box" and 0 or p.sy) / 2 >= -0.01 or p.shape == "cylz" or p.roll ~= 0 or p.pitch ~= 0 or p.sz > p.sy
		)
		t.check(p.name .. " is below its room's ceiling", p.y + p.sy / 2 <= ceilingOf[p.zone] + 0.2 or p.shape == "cylx" or p.shape == "cylz" or p.sz > p.sy)
		if p.group ~= "Thresholds" then
			t.check(p.name .. " is inside its room", inZone(p.zone, p.x, p.z))
		end
	end

	-- Words ----------------------------------------------------------------------------------------------------------------------------------
	local forbidden = { "claw", "soon", "jackpot", "coming", "reserve", "private", "mcdonald", "disney", "lego", "pizza hut" }
	local allowed = {}
	for _, w in Plan.Words do
		allowed[w] = true
	end
	for _, tx in plan.texts do
		t.check(("the text %q is a word of the plan"):format(tx.text), allowed[tx.text] == true)
		t.check(
			("the text %q is upper case and 12 characters or fewer (readable from 30 studs)"):format(tx.text),
			tx.text == string.upper(tx.text) and #tx.text <= 12
		)
		for _, word in forbidden do
			t.check(("the text %q has no %q"):format(tx.text, word), not string.find(string.lower(tx.text), word, 1, true))
		end
		local board = SignStyle.Boards[tx.board]
		t.check(("the text %q names a board look the style knows"):format(tx.text), board ~= nil)
		t.equal(("the text %q is neon (no zone is cream)"):format(tx.text), SignStyle.themeFor(board.zone), "neon")
		t.equal(("the text %q's plate is the neon navy"):format(tx.text), board.area, SignStyle.NeonBase)
		-- the plate is set big enough to read at 30 studs on a phone in landscape: capitals of 8 pixels or more
		local host = byName[tx.part]
		local w, h = SignStyle.fit(host.sx - 2 * board.frame, host.sy - 2 * board.frame, 0.02)
		local tw, th = SignStyle.textArea(w, h, board.fill)
		local _, line = SignStyle.fitText(tx.text, tw, th, SignStyle.fontFor("neon"))
		t.check(("the text %q reads at 30 studs (%.1f px capitals)"):format(tx.text, SignStyle.capitalPixels(line, 30)), SignStyle.capitalPixels(line, 30) >= 8)
	end
	for _, tx in plan.texts do
		local mix =
			SignStyle.colors(SignStyle.Accents[SignStyle.Boards[tx.board].accent], SignStyle.Boards[tx.board].area, "neon", SignStyle.Boards[tx.board].tint)
		t.check(
			("the text %q passes contrast 4.5 (%.1f)"):format(tx.text, SignStyle.contrast(mix.letter, mix.plateTop)),
			SignStyle.contrast(mix.letter, mix.plateTop) >= SignStyle.MinContrast
		)
	end
	-- No cream and no Gold anywhere in the dressing's colours
	for name, style in Dress.Styles do
		local c = style[1]
		t.check(
			name .. " is not the ticket Gold",
			not (math.abs(c.R - VenueStyle.Gold.R) < 0.01 and math.abs(c.G - VenueStyle.Gold.G) < 0.01 and math.abs(c.B - VenueStyle.Gold.B) < 0.01)
		)
	end
	for name, board in SignStyle.Boards do
		t.check("the board " .. name .. " is never cream", board.area ~= nil and SignStyle.luminance(board.area) < 0.05)
	end

	-- Floor: every freestanding piece is inside its room, off the aisles and stations, off the clear lanes and clear of its neighbours ---------------
	for _, f in plan.footprints do
		local zone = polys[f.zone]
		for _, v in f.poly do
			t.check(f.id .. " is inside the " .. f.zone, B.contains(zone, v[1], v[2]))
			t.check(f.id .. " keeps off the walls (about 1 from the boundary: the wall's own face)", VenueLayout.distanceToBoundary(zone, v[1], v[2]) >= 0.99)
		end
		for _, o in plan.obstacles do
			t.check(f.id .. " is off every aisle, station, slot and column", not B.convexOverlap(f.poly, o))
		end
		for _, c in plan.clear do
			t.check(f.id .. " is off " .. c.id, not B.convexOverlap(f.poly, c.poly))
		end
	end
	for i = 1, #plan.footprints do
		for j = i + 1, #plan.footprints do
			local a, b = plan.footprints[i], plan.footprints[j]
			t.check(a.id .. " and " .. b.id .. " do not overlap", not B.convexOverlap(a.poly, b.poly))
		end
	end
	t.equal("every cafe table set found a place", #plan.unplaced, 0)

	-- The spawn's sightline to the main screen stays open (x 100, from eye height at the spawn to the screen's centre) --------------------------------
	local sp = layout.spawn
	local screen = layout.hooks.screen.center
	local function lineHeight(z: number): number
		return 5 + (screen.y - 5) * (sp.z - z) / (sp.z - screen.z)
	end
	local blocking = 0
	local function reach(x: number, z: number, r: number, bottom: number, top: number)
		if math.abs(x - sp.x) <= r and z < sp.z and z > screen.z then
			local h = lineHeight(z)
			if bottom <= h + 0.3 and top >= h - 0.3 then
				blocking += 1
			end
		end
	end
	for _, p in plan.parts do
		if p.y - p.sy / 2 > 0.5 or p.sy > 0.5 then -- floor inlays (a few hundredths thick) are flat on the ground
			reach(p.x, p.z, math.sqrt((p.sx / 2) ^ 2 + (p.sz / 2) ^ 2) + 0.3, p.y - p.sy / 2, p.y + p.sy / 2)
		end
	end
	for _, m in plan.meshes do
		reach(m.x, m.z, 6, m.y, m.y + m.height)
	end
	t.equal("no part of the plan is on the spawn's line to the main screen", blocking, 0)
	t.check(
		"the runner leads from the spawn to the tunnel lip",
		Plan.Runner.z0 <= layout.gates.Arcade.z + 3
			and Plan.Runner.z1 >= layout.spawn.z - 8
			and Plan.Runner.x0 < layout.spawn.x
			and Plan.Runner.x1 > layout.spawn.x
	)

	-- The gates: three storefronts and the photo door, each framed in its destination's identity colour -------------------------------------------
	local tubeOf = { Cafe = "neonAmber", Food = "neonRed", Prize = "neonCoral", Photo = "neonMagenta" }
	local gateByGate = { Cafe = "BoardCafe", Food = "FoodCourt", Prize = "PrizeHall", Photo = "Photo" }
	t.equal("four lobby gates are dressed", #plan.gates, 4)
	for _, g in plan.gates do
		local lg = layout.gates[g.gate]
		t.check(g.id .. " stands on the layout's gate", lg ~= nil and g.x == lg.x and g.width == lg.width)
		t.equal(g.id .. "'s tube frame is its destination's colour", g.tube, tubeOf[g.id])
		t.equal(g.id .. " opens into the layout's room", g.gate, gateByGate[g.id])
		local lintel = byName[g.id .. "_TubeLintel"]
		t.check(
			g.id .. "'s lintel tube is neon and spans the opening",
			lintel ~= nil and Dress.Styles[lintel.style][2] == roblox.Enum.Material.Neon and math.abs(lintel.sx - (g.width - 0.28)) < 1e-6
		)
		for side = 1, 2 do
			local post = byName[g.id .. "_Post" .. side]
			t.check(g.id .. "'s post " .. side .. " stands outside the opening", post ~= nil and math.abs(post.x - g.x) > g.width / 2)
		end
		t.check(g.id .. " has a floor strip across its doorway", byName[g.id .. "_StripLobby"] ~= nil and byName[g.id .. "_Led"] ~= nil)
	end
	t.check(
		"the lobby's frames are painted metal and the neon is only on the frames: no neon part is a lobby floor or a planter",
		(function()
			for _, p in plan.parts do
				if
					p.zone == "Lobby"
					and string.sub(p.style, 1, 4) == "neon"
					and (p.group == "Floor" or p.group == "Skylights" or p.group == "Planters" or p.group == "Furniture")
				then
					return false
				end
			end
			return true
		end)()
	)
	-- each storefront is its own object: a pediment, an awning, tall fins
	t.check("the cafe's gate has a stepped pediment", byName.Cafe_StepA ~= nil and byName.Cafe_Awning1 == nil)
	t.check("the diner's gate has a striped awning with a valance", byName.Food_Awning1 ~= nil and byName.Food_Valance1 ~= nil and byName.Food_StepA == nil)
	t.check("the Prize Hall's gate has fins and dashes", byName.Prize_Fin1 ~= nil and byName.Prize_Dash1 ~= nil and byName.Prize_Awning1 == nil)
	for _, id in { "Cafe", "Food", "Prize" } do
		local body, plate = byName[id .. "_Sign_Body"], byName[id .. "_Sign_Plate"]
		t.check(
			id .. "'s sign is a navy lightbox with a plate inside it, an icon and a frame of tubes",
			body ~= nil
				and plate ~= nil
				and plate.sx < body.sx
				and byName[id .. "_Sign_TubeTop"] ~= nil
				and (function()
					for name in byName do
						if string.sub(name, 1, #id + 10) == id .. "_Sign_Icon" then
							return true
						end
					end
					return false
				end)()
		)
	end
	-- the Prize Hall's door: the strip starts beyond the two risers
	local prizeStrip = byName.Prize_StripLobby
	t.check("the Prize Hall's strip starts beyond its risers (z 133.5)", prizeStrip ~= nil and prizeStrip.z - prizeStrip.sz / 2 >= 133.5)

	-- Blades over the approach to each gate, double-sided ------------------------------------------------------------------------------------------
	t.equal("three wayfinding blades", #plan.blades, 3)
	for _, b in plan.blades do
		t.check(
			b.id .. " hangs inside the lobby, above head height, under the ceiling",
			inZone("Lobby", b.x, b.z) and b.y - b.height / 2 >= 8 and b.y + b.height / 2 < ceilingOf.Lobby
		)
		local c1 = byName[b.id .. "_Chain-1"] or byName[b.id .. "_Chain1"]
		t.check(b.id .. "'s chain reaches the lobby's ceiling", c1 ~= nil and math.abs(c1.y + c1.sy / 2 - ceilingOf.Lobby) < 1e-6)
		local faces = 0
		for _, tx in plan.texts do
			if tx.text == b.text and string.sub(tx.part, 1, #b.id) == b.id then
				faces += 1
			end
		end
		t.equal(b.id .. " says its name on both faces", faces, 2)
	end

	-- The Food Court: the counter, the six stools, the cone, the booths ---------------------------------------------------------------------------
	t.equal("six stools are planned", #plan.stools, 6)
	for i, s in plan.stools do
		t.equal("stool " .. i .. " keeps the blockout's name", s.name, "SnackStool" .. i)
	end
	local counter = byName.Counter_Body
	t.check(
		"the counter stands along the blockout's SnackCounter box, in front of the east wall",
		counter ~= nil and counter.x > -50 and counter.x < -46 and math.abs(counter.sz - (Plan.Counter.z1 - Plan.Counter.z0)) < 1e-6
	)
	for i, s in plan.stools do
		t.check(
			"stool " .. i .. " stands in front of the counter, within its length",
			s.z > Plan.Counter.z0 and s.z < Plan.Counter.z1 and s.x < Plan.Counter.front
		)
	end
	t.check(
		"the counter's ends are closed to the wall (two colliders)",
		byName.Counter_CapNorth ~= nil and byName.Counter_CapSouth ~= nil and byName.Counter_CapNorth.collide == true
	)
	local snack = byName.SnackSign_Body
	t.check(
		"the SNACK BAR sign hangs over the counter on the east wall, above head height",
		snack ~= nil and snack.y - snack.sy / 2 >= 8 and snack.x < -41 and snack.z > Plan.Counter.z0 and snack.z < Plan.Counter.z1
	)
	local gate = layout.gates.FoodCourt
	t.check(
		"the cone stands in sight of the food court's gate (inside its width)",
		plan.cone.x >= gate.x - gate.width / 2 and plan.cone.x <= gate.x + gate.width / 2
	)
	t.check("and is a landmark under the food court's ceiling", Plan.Kit.SoftServeCone.height < ceilingOf.FoodCourt and Plan.Kit.SoftServeCone.height >= 16)
	t.check("the cone's pedestal has a collider", byName.Cone_Collider ~= nil and byName.Cone_Collider.collide == true)
	local doorA = layout.gates.DoorA
	for n = 1, #Plan.Booths do
		local a = byName["BoothLamp" .. n .. "_Cable"]
		t.check("booth lamp " .. n .. " hangs from the food court's ceiling", a ~= nil and math.abs(a.y + a.sy / 2 - ceilingOf.FoodCourt) < 1e-6)
		t.check("booth " .. n .. " leaves the cafe door clear (z 88 to 102)", math.abs(Plan.Booths[n].z - 95) >= 18)
	end
	t.check(
		"Door A has a coral frame on the diner's side and a red floor line",
		byName.DoorA_Lintel ~= nil and byName.DoorA_Lintel.style == "neonCoral" and byName.DoorA_FloorRed ~= nil and doorA.z == 94
	)
	t.check(
		"the cafe door has an amber frame on the cafe side and a red one on the food court side",
		byName.CafeDoor_LintelRed ~= nil and byName.CafeDoor_LintelAmber ~= nil
	)
	local darkTiles = 0
	for _, p in plan.parts do
		if string.sub(p.name, 1, 8) == "Checker_" then
			darkTiles += 1
			t.check(
				p.name .. " lies on the food court's floor",
				B.contains(polys.FoodCourt, p.x - p.sx / 2, p.z - p.sz / 2) and B.contains(polys.FoodCourt, p.x + p.sx / 2, p.z + p.sz / 2)
			)
		end
	end
	t.equal("half the tiles of the 8 x 6 checker patch are dark", darkTiles, 24)

	-- The Board Cafe: the rugs sit under the three rugs of three tables, the dice, the shelves, the booths ----------------------------------------
	t.equal("three rugs", #plan.rugs, 3)
	for _, rug in plan.rugs do
		local n = 0
		for _, s in layout.stations do
			if s.gameType == rug.name then
				n += 1
				local d = math.sqrt((s.cf.x - rug.x) ^ 2 + (s.cf.z - rug.z) ^ 2)
				t.check(("%s is under its rug's tables (%.1f from the middle, rug radius %d)"):format(s.name, d, rug.radius), math.abs(d - 11) < 0.6)
			end
		end
		t.equal(rug.name .. " has three tables", n, 3)
		t.check(
			rug.name .. "'s rug is inside the cafe",
			B.contains(polys.BoardCafe, rug.x, rug.z) and VenueLayout.distanceToBoundary(polys.BoardCafe, rug.x, rug.z) >= rug.radius - 0.5
		)
		local cable = byName["Lamp_" .. rug.name .. "_Cable"]
		t.check(
			rug.name .. "'s lamp hangs from the cafe's ceiling",
			cable ~= nil and math.abs(cable.y + cable.sy / 2 - ceilingOf.BoardCafe) < 1e-6 and cable.x == rug.x
		)
	end
	local pips = 0
	for _, p in plan.parts do
		if string.find(p.name, "_Pip", 1, true) and string.sub(p.name, 1, 3) == "Die" then
			pips += 1
		end
	end
	t.check("the dice carry pips on their visible faces (24 or more)", pips >= 24)
	t.check(
		"three dice are stacked, each above the last",
		byName.Die2.y - byName.Die2.sy / 2 >= byName.Die1.y + byName.Die1.sy / 2 - 1e-6
			and byName.Die3.y - byName.Die3.sy / 2 >= byName.Die2.y + byName.Die2.sy / 2 - 1e-6
	)
	t.equal(
		"four party booths on the west wall",
		(function()
			local n = 0
			for _, m in plan.meshes do
				n += if string.sub(m.id, 1, 5) == "Party" then 1 else 0
			end
			return n
		end)(),
		4
	)
	t.equal("two shelf units of board-game boxes", #Plan.Shelves, 2)

	-- Variety: a promenade is not a row of clones (quality lessons, row 12) -------------------------------------------------------------------------
	local templates, heights, yaws = {}, {}, {}
	for _, m in plan.meshes do
		if m.group == "Planters" then
			templates[m.template] = true
			heights[string.format("%.1f", m.height)] = true
			yaws[string.format("%d", m.yaw)] = true
		end
	end
	t.check("the planters wear two kinds of plant", templates.PalmPlanter and templates.PalmPlanterB)
	t.check(
		"at least 6 different planter heights and 8 different turns",
		(function()
			local h, y = 0, 0
			for _ in heights do
				h += 1
			end
			for _ in yaws do
				y += 1
			end
			return h >= 6 and y >= 8
		end)()
	)

	-- The dresser, with fake templates in place of the generated meshes ---------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local function fakeTemplate(name: string, partNames: { string }, size: any): any
		local model = roblox.Instance.new("Model")
		model.Name = name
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
		PalmPlanter = fakeTemplate("PalmPlanter", { "pot_geom", "trunk_geom", "fronds_geom" }, { 5, 5, 3.8 }),
		PalmPlanterB = fakeTemplate("PalmPlanterB", { "planter_geom", "palm_geom", "shrubs_geom" }, { 6, 6.5, 5.7 }),
		SoftServeCone = fakeTemplate("SoftServeCone", { "pedestal_geom", "cone_geom", "swirl_geom" }, { 7.5, 18, 7.5 }),
		CafeTableSet = fakeTemplate("CafeTableSet", { "table_geom", "chair left_geom", "chair right_geom" }, { 5.1, 3.2, 3 }),
		PartyBooth = fakeTemplate("PartyBooth", { "seat_geom", "backrest_geom", "table_geom", "lamp_geom" }, { 6.5, 5, 5 }),
		DinerBooth = fakeTemplate("DinerBooth", { "body_geom", "counter top_geom", "chrome edge_geom", "footrail_geom" }, { 5.5, 3.7, 4 }),
		Bench = fakeTemplate("Bench", { "cushion_geom", "frame_geom", "glow strip_geom" }, { 3.6, 2.4, 1.7 }),
		Bin = fakeTemplate("Bin", { "body_geom", "lid_geom", "rim_geom" }, { 2, 2.5, 2 }),
	}
	for name, template in kit do
		local n = 0
		for _, d in template:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		t.equal("the fake " .. name .. " has as many parts as the plan counts for it", n, Plan.MeshParts[name])
	end
	local function lookup(name: string): any
		return kit[name]
	end
	-- what must not move: the nine board tables' seats and the six stools' places
	local before = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Seat") then
			before[d:GetFullName()] = d.CFrame.Position
		end
	end
	local ctx = { off = OFFSET, layout = layout, staged = true }
	local bare = Dress.dress(root, ctx, function()
		return nil
	end)
	t.equal("without the kit eight templates are named as missing", #bare.missing, 8)
	local result = Dress.dress(root, ctx, lookup)
	t.equal("no template is missing", #result.missing, 0)
	for _, zone in Plan.Zones do
		t.equal(("the dresser builds exactly the planned parts in %s"):format(zone), result.parts[zone], Plan.partCount(plan, zone))
		t.equal(("and the lights in %s"):format(zone), result.lights[zone], Plan.lightCount(plan, zone))
	end
	t.equal("and the SurfaceGuis for the plan's texts", result.guis, #plan.texts)
	for zone, folder in { Lobby = "Lobby", FoodCourt = "FoodCourt", BoardCafe = "BoardCafe" } do
		local f = root:FindFirstChild(folder)
		local m = f and f:FindFirstChild(zone .. "Dress")
		t.check(("the %s dressing is one Model called %sDress in the %s folder"):format(zone, zone, folder), m ~= nil and m.ClassName == "Model")
		local count = 0
		for _, c in f:GetChildren() do
			count += if c.Name == zone .. "Dress" then 1 else 0
		end
		t.equal("a second dress replaces the first in " .. zone, count, 1)
	end
	t.check(
		"the lobby has no more than 500 BaseParts in its folder (the Spawn included)",
		(function()
			local n = 0
			for _, d in root.Lobby:GetDescendants() do
				n += if d:IsA("BasePart") then 1 else 0
			end
			return n <= 501
		end)()
	)

	-- Nothing the game finds moves: the nine board tables and their seats, and the six stools
	local moved = 0
	for _, d in root:GetDescendants() do
		if d:IsA("Seat") and before[d:GetFullName()] and (d.CFrame.Position - before[d:GetFullName()]).Magnitude > 1e-6 then
			moved += 1
		end
	end
	t.equal("no seat of any station or stool changed place", moved, 0)
	local tables = 0
	for _, game in { "Checkers", "Mancala", "FourInRow" } do
		for n = 1, 3 do
			local model = root.BoardCafe:FindFirstChild(game .. "_" .. n)
			if
				model
				and model:FindFirstChild("TableTop")
				and model:FindFirstChild("Seat1")
				and model:FindFirstChild("Seat2")
				and model:GetAttribute("GameType") == game
			then
				tables += 1
			end
		end
	end
	t.equal("the nine board tables keep their names, TableTop, Seat1, Seat2 and GameType", tables, 9)
	local woodTops = 0
	for _, model in root.BoardCafe:GetChildren() do
		local top = model:IsA("Model") and model:FindFirstChild("TableTop")
		woodTops += if top and top.Color == Dress.TableColors.top[1] then 1 else 0
	end
	t.equal("and their tops are recoloured to warm wood", woodTops, 9)
	for i = 1, 6 do
		local seat = root.FoodCourt:FindFirstChild("SnackStool" .. i)
		t.check(
			("SnackStool%d is still a Seat with its SnackStool attribute (what opens the snack menu)"):format(i),
			seat ~= nil and seat:IsA("Seat") and seat:GetAttribute("SnackStool") == true
		)
		t.check(
			("SnackStool%d is invisible under its cushion and faces the counter (+x)"):format(i),
			seat ~= nil and seat.Transparency == 1 and seat.CFrame.LookVector.X > 0.99
		)
	end
	local lobbySpawn = root.Lobby:FindFirstChild("Spawn")
	t.check(
		"the Spawn is still a SpawnLocation (invisible, so the compass shows)",
		lobbySpawn ~= nil and lobbySpawn:IsA("SpawnLocation") and lobbySpawn.Transparency == 1
	)

	-- decor: only the colliders collide, nothing is queried or loose
	local solid, moving = {}, 0
	for _, zone in Plan.Zones do
		for _, d in root[zone][zone .. "Dress"]:GetDescendants() do
			if d:IsA("BasePart") then
				if d.CanCollide then
					table.insert(solid, d.Name)
				end
				if d.CanQuery or not d.Anchored then
					moving += 1
				end
			end
		end
	end
	local planned = 0
	for _, p in plan.parts do
		planned += if p.collide then 1 else 0
	end
	local solidMesh = 0
	for _, m in plan.meshes do
		for _, prefix in Plan.Collide[m.template] or {} do
			solidMesh += 1 -- (the fake templates' parts are named like the real ones, so every prefix finds one part per stamp, or two for the booth)
			if m.template == "PartyBooth" and prefix == "seat" then
				solidMesh += 0
			end
		end
	end
	t.equal("only the planned colliders and the pots, tables and booths collide", #solid, planned + solidMesh)
	t.equal("nothing is queried or unanchored", moving, 0)
	for _, zone in Plan.Zones do
		for _, d in root[zone][zone .. "Dress"]:GetDescendants() do
			if d:IsA("TextLabel") then
				t.check("every label's text is upper case", d.Text == string.upper(d.Text))
			end
		end
	end

	-- the blockout pieces the dressing takes over
	local palm = root.Zones.BO_Lobby:FindFirstChild("Landmark_PalmPlanter")
	t.check("the blockout's palm box goes invisible and stops colliding", palm ~= nil and palm.Transparency == 1 and not palm.CanCollide)
	local cone = root.Zones.BO_FoodCourt:FindFirstChild("Landmark_SoftServeCone")
	t.check(
		"the blockout's cone box goes invisible and stops colliding (the pedestal has its own collider)",
		cone ~= nil and cone.Transparency == 1 and not cone.CanCollide
	)
	local dice = root.Zones.BO_BoardCafe:FindFirstChild("Landmark_StackedDice")
	t.check("the blockout's dice box goes invisible but keeps its collision", dice ~= nil and dice.Transparency == 1 and dice.CanCollide)
	local counterBox = root.FoodCourt:FindFirstChild("SnackCounter")
	t.check(
		"the blockout's snack counter box goes invisible but keeps its collision",
		counterBox ~= nil and counterBox.Transparency == 1 and counterBox.CanCollide
	)
	local lobbyFloor = root.Zones.BO_Lobby.Floor
	t.check("the lobby's floor is terrazzo", lobbyFloor.Color == Dress.Floors.Lobby[1])
	t.check("the cafe's floor is planks", root.Zones.BO_BoardCafe.Floor.Material == roblox.Enum.Material.Wood)
	t.equal("every hook of the layout is still there", table.concat(VenueV2.missing(root), ", "), "")
end
