-- VR5, the Prize Hall, the photo corner and the ticket mascot: the placement plan (Shared/PrizeHallPlan) stays inside
-- the Arcade's budgets, keeps every freestanding piece on clear floor inside its room, leaves the six claw slots as
-- a claw cabinet each (R-0074, slice C), keeps the hero claw under the ceiling and the spawn's sightline open; the
-- dresser (server/PrizeHallDress) builds exactly the planned parts from a template lookup, with ClawHallBuild's hero claw
-- (same tag-by-cutover contract, same Sign and prompt names the client finds). Fake templates stand in for the
-- generated meshes (they live in the place, not in git).

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local ArcadeDressPlan = t.load("src/shared/ArcadeDressPlan.luau")
	local Upgrade = t.load("src/server/ArcadeUpgrade.luau")
	local Plan = t.load("src/shared/PrizeHallPlan.luau")
	local Dress = t.load("src/server/PrizeHallDress.luau")
	local ClawHallPlan = t.load("src/shared/ClawHallPlan.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout
	local plan = Plan.build(layout)
	local polys = B.zonePolygons(layout)

	t.equal("the Prize Hall's dressing is off until the kit is ready", Config.Venue.DressPrizeHall, false)

	-- Budgets ------------------------------------------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local function countParts(inst: any): number
		local n = 0
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") and not d:FindFirstAncestor("MogArena_Staged") then
				n += 1
			end
		end
		return n
	end
	-- The west annex (R-0026) has its own budget rows (westannex_parts, westannex_lights); the Arcade's 1,900 excludes it, as it excludes the arena.
	local annexFolder = root.Arcade:FindFirstChild("WestAnnex")
	local blockout = countParts(root.Arcade) - (if annexFolder then countParts(annexFolder) else 0)
	local arcadePlan = ArcadeDressPlan.build(layout, Upgrade.ledDashes, Config.ArcadeSigns.Disabled)
	local mine = Plan.partCount(plan)
	-- The neon restyle of 2026-11-02 added a known set of parts (the Arcade measured 1,765 -> 1,781 in Studio: +16 for the hall, the rest of
	-- the gap to the old 1,757 baseline came from earlier work). Pin them by name so the delta is checkable.
	local restyle = {
		"Wheel_PlinthGlow",
		"Wheel_SignGlow1",
		"Wheel_SignGlow2",
		"PrizeCounter_1_FloorGlow",
		"PrizeCounter_2_FloorGlow",
		"PrizeCounter_3_FloorGlow",
		"Shelf1_Edge1",
		"Shelf1_Edge2",
		"Shelf2_Edge1",
		"Shelf2_Edge2",
		"Shelf3_Edge1",
		"Shelf3_Edge2",
		"Gate_Post1",
		"Gate_Post2",
		"Gate_Lintel",
		"Gate_FloorStrip",
	}
	local planNames = {}
	for _, p in plan.parts do
		planNames[p.name] = true
	end
	local missingRestyle = 0
	for _, name in restyle do
		missingRestyle += if planNames[name] then 0 else 1
	end
	t.equal("the 16 restyle parts of the hall are in the plan (the +16 measured in Studio)", missingRestyle, 0)
	t.equal(
		"and the photo corner's restyle adds the door line and the sign edges",
		(planNames.Photo_DoorGlow and 1 or 0) + (planNames["Photo_SignEdge1"] and 1 or 0) + (planNames["Photo_SignEdge2"] and 1 or 0),
		3
	)
	local stations = 0
	for _, slot in layout.stations do
		stations += if slot.zone == "WestAnnex" then 0 else 1
	end
	t.check(("the plan has %d parts (budget %d)"):format(mine, Plan.PartBudget), mine <= Plan.PartBudget)
	-- The Arcade's part budget is the rehearsal's arcade_parts row (tests/adapters/budgets.json: 2,326 since R-0063; the design's 1,900 was
	-- the redesign's first cap). Claws (R-0074, slice C) add 104 parts net: the cabinets and the hero replace the wheel and six benches.
	local arcadeMax = 0
	for _, b in serde.decode("json", fs.readFile("tests/adapters/budgets.json")).budgets do
		if b.id == "arcade_parts" then
			arcadeMax = b.max
		end
	end
	t.check(
		("the blockout (%d), the Arcade's dressing (%d), 7 parts a station shell (6 mesh parts and its sign plate; the Studio count is below it) and this plan (%d) fit the Arcade's %d"):format(
			blockout,
			ArcadeDressPlan.partCount(arcadePlan),
			mine,
			arcadeMax
		),
		blockout + ArcadeDressPlan.partCount(arcadePlan) + stations * 7 + mine <= arcadeMax
	)
	t.check(("the plan has %d lights (budget %d)"):format(Plan.lightCount(plan), Plan.LightBudget), Plan.lightCount(plan) <= Plan.LightBudget)
	t.check("the Arcade's 8 lights plus these stay at 18 or fewer", 8 + Plan.lightCount(plan) <= ArcadeDressPlan.LightBudget)
	t.check(
		("%d SurfaceGuis (budget %d), and the venue's 62 plus these stay at 90"):format(Plan.guiCount(plan), Plan.GuiBudget),
		Plan.guiCount(plan) <= Plan.GuiBudget and 62 + Plan.guiCount(plan) <= 90
	)

	-- Every part is a number and has a style the dresser knows --------------------------------------------------------------------------
	for _, p in plan.parts do
		for _, k in { "x", "y", "z", "sx", "sy", "sz", "yaw" } do
			t.check(p.name .. " has a number for " .. k, type(p[k]) == "number" and p[k] == p[k])
		end
		t.check(p.name .. " has a style the dresser knows", Dress.Styles[p.style] ~= nil)
		t.check(
			p.name .. " is no bigger than the room's ceiling lets it be",
			p.y + p.sy / 2 <= layout.ceilingY.PrizeHall + 1e-6 or p.group == "Photo" or p.group == "Mascot"
		)
	end
	local ids = {}
	for _, p in plan.parts do
		t.check(p.name .. " has a unique name", ids[p.name] == nil)
		ids[p.name] = true
	end
	for _, l in plan.lights do
		t.check(l.id .. " has a host part", ids[l.host] == true)
	end
	for _, tx in plan.texts do
		t.check("the text " .. tx.text .. " has a host part", ids[tx.part] == true)
	end

	-- The claw reserve: six slots, a claw cabinet on each (R-0074, slice C) ------------------------------------------------------------------
	local reserved = 0
	for _, slot in layout.reserved do
		if slot.gameType == "Claw" then
			reserved += 1
		end
	end
	t.equal("the layout reserves six claw slots", reserved, 6)
	t.equal("the plan covers all six", #plan.claws, 6)
	local allowed = { PrizeCounter = true, TicketMascot = true, TicketMuncher = true, PhotoBooth = true, VendingMachine = true, Bench = true }
	for _, m in plan.meshes do
		t.check(m.id .. " is a template the Prize Hall may use (the claw cabinets are plain parts, not kit meshes)", allowed[m.template] == true)
		t.check(m.id .. " is not a claw bench (the six benches are gone)", string.sub(m.id, 1, 9) ~= "ClawBench")
	end
	local tiers = {}
	for _, c in plan.claws do
		local slot
		for _, s2 in layout.reserved do
			if s2.name == c.name then
				slot = s2
			end
		end
		t.check(c.name .. " is a layout slot", slot ~= nil)
		tiers[c.tier] = (tiers[c.tier] or 0) + 1
		local foot
		for _, f in plan.footprints do
			if f.id == "ClawCabinet_" .. c.name then
				foot = f
			end
		end
		t.check(c.name .. " holds a cabinet footprint", foot ~= nil)
		if foot and slot then
			local slotPoly = VenueLayout.slotCorners(layout, slot)
			for _, v in foot.poly do
				t.check(c.name .. "'s cabinet stands inside its own slot", B.contains(slotPoly, v[1], v[2]))
			end
			-- its front faces the dais
			local face = math.deg(math.atan2(plan.wheel.x - c.x, plan.wheel.z - c.z))
			t.check(c.name .. "'s cabinet faces the dais", math.abs(((face - c.yaw + 180) % 360) - 180) < 0.5)
			-- the slot's clearances hold (4 in front, 4 behind, 8 wide): the cabinet is inside them
			t.check(c.name .. "'s cabinet keeps the slot's clearances (4 in front, 4 behind)", c.d <= 4 + 4 and c.w <= 8)
		end
	end
	t.check("two Basic, two Epic, two Super Epic", tiers.Basic == 2 and tiers.Epic == 2 and tiers.SuperEpic == 2)
	local forbidden = { "soon", "jackpot", "coming" }
	for _, tx in plan.texts do
		for _, word in forbidden do
			t.check(("the text %q has no %q"):format(tx.text, word), not string.find(string.lower(tx.text), word, 1, true))
		end
		t.check(("the text %q is upper case"):format(tx.text), tx.text == string.upper(tx.text))
	end
	for _, p in plan.panels do
		for _, word in forbidden do
			t.check(("the panel %q has no %q"):format(p.text, word), not string.find(string.lower(p.text), word, 1, true))
		end
	end
	for _, tx in plan.texts do
		t.check(
			("the text %q is short enough to read from 30 studs (12 characters or fewer), or is the odds plaque"):format(tx.text),
			#tx.text <= 12 or tx.text == "ODDS SHOWN BEFORE EVERY PLAY"
		)
	end
	for _, p in plan.panels do
		t.check(("the panel %q is 12 characters or fewer"):format(p.text), #p.text <= 12)
	end

	-- Floor: every freestanding piece is inside its room, off the aisles and stations, and clear of its neighbours ----------------------------
	local clawSlots = {}
	for _, s in layout.reserved do
		if s.gameType == "Claw" then
			clawSlots[#clawSlots + 1] = VenueLayout.slotCorners(layout, s)
		end
	end
	local function isClawPlate(poly: any): boolean
		for _, c in clawSlots do
			if c == poly then
				return true
			end
		end
		return false
	end
	for _, f in plan.footprints do
		local zone = polys[f.zone]
		for _, v in f.poly do
			t.check(f.id .. " is inside the " .. f.zone, B.contains(zone, v[1], v[2]))
			if f.kind == "solid" or f.kind == "bench" then
				t.check(f.id .. " keeps clear of the walls (about 1 from the boundary)", VenueLayout.distanceToBoundary(zone, v[1], v[2]) >= 0.99)
			end
		end
		for _, o in plan.obstacles do
			local skip = f.kind == "bench" and string.sub(f.id, 1, 11) == "ClawCabinet" -- a claw cabinet stands on its own slot by design
			if not skip then
				t.check(f.id .. " is off every aisle, station, slot, column and landmark", not B.convexOverlap(f.poly, o))
			end
		end
		for _, t2 in plan.taken do
			t.check(f.id .. " is off the Arcade's benches and bins", not B.convexOverlap(f.poly, t2))
		end
	end
	-- a claw cabinet may overlap only its own slot, not another one
	for _, f in plan.footprints do
		if string.sub(f.id, 1, 11) == "ClawCabinet" then
			local n = 0
			for _, c in clawSlots do
				if B.convexOverlap(f.poly, c) then
					n += 1
				end
			end
			t.equal(f.id .. " touches exactly one slot", n, 1)
		end
	end
	for i = 1, #plan.footprints do
		for j = i + 1, #plan.footprints do
			local a, b = plan.footprints[i], plan.footprints[j]
			local wheelPair = (a.id == "WheelDais" or a.id == "HeroClaw") and (b.id == "WheelDais" or b.id == "HeroClaw")
			if not wheelPair then
				t.check(a.id .. " and " .. b.id .. " do not overlap", not B.convexOverlap(a.poly, b.poly))
			end
		end
	end
	t.equal("every photo bench found a place", #plan.unplaced, 0)

	-- The wheel -------------------------------------------------------------------------------------------------------------------------
	local wm = layout.landmarks.PrizeWheels
	t.equal("the wheel stands at the layout's landmark (x)", plan.wheel.x, wm.x)
	t.equal("and (z)", plan.wheel.z, wm.z)
	t.check(
		"the hero claw clears the Prize Hall's ceiling by at least 0.5",
		plan.wheel.floorY + 0.66 + ClawHallPlan.HeroSize.h <= layout.ceilingY.PrizeHall - 0.5
	)
	t.check("it stands inside the dais (a 20 wide disc)", math.max(ClawHallPlan.HeroSize.w, ClawHallPlan.HeroSize.d) <= 20)
	t.check("the dais ends before the PrizeWalk band (z 88)", plan.wheel.z + plan.wheel.radius <= 88)
	t.check(
		"the wheel's prompt part stands on the dais edge, in reach of the PrizeWalk",
		plan.wheel.promptZ <= wm.z + plan.wheel.radius and 94 - plan.wheel.promptZ <= 12
	)
	local sign, odds = 0, 0
	for _, tx in plan.texts do
		if tx.part == "Sign" then
			sign += 1
			t.equal("the sign says PRIZE CLAWS", tx.text, "PRIZE CLAWS")
		elseif tx.text == "ODDS SHOWN BEFORE EVERY PLAY" then
			odds += 1
		end
	end
	t.equal("the sign has a label on both faces", sign, 2)
	t.equal("and the odds are in words on the plinth", odds, 1)

	-- The spawn's sightline to the main screen stays open (x 100, from eye height at the spawn to the screen's centre) -----------------------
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
		reach(p.x, p.z, math.sqrt((p.sx / 2) ^ 2 + (p.sz / 2) ^ 2) + 0.3, p.y - p.sy / 2, p.y + p.sy / 2)
	end
	for _, m in plan.meshes do
		reach(m.x, m.z, 6, m.y, m.y + m.height)
	end
	t.equal("no part of the plan is on the spawn's line to the main screen", blocking, 0)

	-- Pendants hang from the ceiling ------------------------------------------------------------------------------------------------------
	local byName = {}
	for _, p in plan.parts do
		byName[p.name] = p
	end
	for _, p in Plan.Pendants do
		local c = byName[p[1] .. "_Cable"]
		t.check(p[1] .. "'s cable reaches the Prize Hall's ceiling", c ~= nil and math.abs(c.y + c.sy / 2 - layout.ceilingY.PrizeHall) < 1e-6)
		t.check(p[1] .. " hangs inside the hall", B.contains(polys.PrizeHall, p[2], p[3]))
	end
	local sign = byName["Photo_Sign"]
	t.check(
		"the PHOTOS sign hangs inside the photo corner, above head height",
		sign ~= nil and sign.y - sign.sy / 2 >= 8 and B.contains(polys.PhotoRest, sign.x - 9, sign.z) and B.contains(polys.PhotoRest, sign.x + 9, sign.z)
	)
	for side = 1, 2 do
		local c = byName["Photo_SignCable" .. side]
		t.check("the PHOTOS sign's cable " .. side .. " reaches the ceiling", c ~= nil and math.abs(c.y + c.sy / 2 - layout.ceilingY.PhotoRest) < 1e-6)
	end
	local lamp, lampCable = byName["PhotoLamp_Disc"], byName["PhotoLamp_Cable"]
	t.check(
		"the photo lamp hangs from the photo corner's ceiling",
		lampCable ~= nil and math.abs(lampCable.y + lampCable.sy / 2 - layout.ceilingY.PhotoRest) < 1e-6
	)
	t.check("and stays above head height", lamp ~= nil and lamp.y - lamp.sy / 2 >= 9)

	-- Counter: a gentle arc along the west wall --------------------------------------------------------------------------------------------
	t.equal("three counter modules", #plan.counter.modules, 3)
	local yaws = {}
	for i, m in plan.counter.modules do
		yaws[i] = m.yaw
	end
	t.check(
		"the modules fan out round the middle one (yaw 90 faces east, into the hall)",
		yaws[2] == 90 and yaws[1] == 90 - Plan.Counter.stepDeg and yaws[3] == 90 + Plan.Counter.stepDeg
	)
	t.check("the counter's ceiling clearance: 13.2 tall under 22", Plan.Counter.height + layout.floorY.PrizeHall <= layout.ceilingY.PrizeHall)
	t.equal("each module has a sign panel", #plan.panels, 3 + 2)

	-- The dresser, with fake templates in place of the generated meshes -------------------------------------------------------------------------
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
		PrizeCounter = fakeTemplate("PrizeCounter", { "a", "b", "c", "d", "e", "f", "g" }, { 8, 11, 6.7 }),
		TicketMascot = fakeTemplate("TicketMascot", { "a", "b", "c", "d", "e" }, { 7, 7.2, 5.3 }),
		TicketMuncher = fakeTemplate("TicketMuncher", { "a", "b", "c", "d", "e", "f" }, { 4.9, 8, 4.9 }),
		PhotoBooth = fakeTemplate("PhotoBooth", { "a", "b", "c", "d", "e", "f" }, { 7.7, 11, 7.3 }),
		VendingMachine = fakeTemplate("VendingMachine", { "a", "b", "c", "d", "e" }, { 5, 8, 3.8 }),
		Bench = fakeTemplate("Bench", { "cushion_geom", "frame_geom", "glow strip_geom" }, { 3.6, 2.4, 1.7 }),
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
	local ctx = { off = OFFSET, layout = layout, staged = true }
	local bare = Dress.dress(root, ctx, function()
		return nil
	end)
	t.equal("without the kit six templates are named as missing", #bare.missing, 6)
	local result = Dress.dress(root, ctx, lookup)
	t.equal("no template is missing", #result.missing, 0)
	t.equal("the dresser builds exactly the planned parts (the wheel's included)", result.parts, Plan.partCount(plan))
	t.equal("and the lights (the wheel's Glow included)", result.lights, Plan.lightCount(plan))
	t.equal("and the SurfaceGuis for the plan's texts", result.guis, #plan.texts)
	local dressModel = root.Arcade:FindFirstChild("PrizeHallDress")
	t.check("the dressing is one Model called PrizeHallDress in the Arcade folder", dressModel ~= nil and dressModel.ClassName == "Model")
	local count = 0
	for _, c in root.Arcade:GetChildren() do
		if c.Name == "PrizeHallDress" then
			count += 1
		end
	end
	t.equal("a second dress replaces the first", count, 1)
	local corners = 0
	for _, c in root.Arcade.PrizeHall:GetChildren() do
		if c.Name == "PrizeCorner" then
			corners += 1
		end
	end
	t.equal("and so does the wheel's corner", corners, 1)
	t.equal("the Arcade is still inside 1,900 parts", countParts(root.Arcade) <= ArcadeDressPlan.PartBudget, true)

	-- The wheel keeps the names and the prompt the client and the cutover look for
	local corner = root.Arcade.PrizeHall:FindFirstChild("PrizeCorner")
	t.check("the PrizeCorner model is in the Prize Hall folder", corner ~= nil and corner.ClassName == "Model")
	t.equal("the staged wheel waits for its tag until the cutover", corner:GetAttribute("CutoverTag"), Config.Venue.WheelTag)
	t.check(
		"it has the HeroClaw model with a PrimaryPart (the client dips it)",
		corner:FindFirstChild("HeroClaw") ~= nil and corner.HeroClaw.PrimaryPart ~= nil
	)
	t.check("it has no wheel disc or pointer any more", corner:FindFirstChild("Wheel") == nil and corner:FindFirstChild("Pointer") == nil)
	local flashing = 0
	for _, d in corner.HeroClaw:GetChildren() do
		flashing += if d:GetAttribute("ClawFlash") then 1 else 0
	end
	t.check("its neon (flash parts) turns gold on a Legendary win", flashing >= 2)
	local promptPart = corner:FindFirstChild("WheelPromptPart")
	t.check("it has the WheelPromptPart with the WheelPrompt that opens Prize Claws", promptPart ~= nil and promptPart:FindFirstChild("WheelPrompt") ~= nil)
	t.equal("the prompt says Play", promptPart.WheelPrompt.ActionText, "Play")
	t.equal("and Prize Claws", promptPart.WheelPrompt.ObjectText, "Prize Claws")
	t.check("and it has a Sign the client writes the winner on", corner:FindFirstChild("Sign") ~= nil)
	local labels = 0
	for _, d in corner.Sign:GetDescendants() do
		if d:IsA("TextLabel") then
			labels += 1
		end
	end
	t.equal("with a Text label and a Shadow label on each face (a neon plate; VenueWheel writes the winner into every label)", labels, 4)
	local base = corner.HeroClaw.Base
	t.check(
		"the hero claw stands on the dais at the plan's place",
		math.abs(base.CFrame.Position.X - (plan.wheel.x + OFFSET)) < 0.01
			and math.abs(base.CFrame.Position.Z - plan.wheel.z) < 0.01
			and base.CFrame.Position.Y > plan.wheel.floorY + 0.66
	)
	t.equal("the corner is at claw version 1", corner:GetAttribute("ClawVersion"), Config.VenueClaw.Version)
	for _, d in corner:GetDescendants() do
		if d:IsA("BasePart") then
			t.check(d.Name .. " in the hero's corner is anchored", d.Anchored)
		end
	end

	-- decor: only the colliders collide, nothing is queried or loose
	local solid, moving = {}, 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("BasePart") then
			if d.CanCollide then
				table.insert(solid, d.Name)
			end
			if d.CanQuery or not d.Anchored then
				moving += 1
			end
		end
	end
	t.equal("only the counter's colliders, the muncher's collider and the shelf bases collide in the dressing (3 + 1 + 3)", #solid, 7)
	t.equal("nothing is queried or unanchored", moving, 0)
	for _, d in dressModel:GetDescendants() do
		if d:IsA("TextLabel") then
			t.check("every label's text is upper case", d.Text == string.upper(d.Text))
			for _, word in forbidden do
				t.check("no built label says " .. word, not string.find(string.lower(d.Text), word, 1, true))
			end
		end
	end
	for _, d in dressModel:GetDescendants() do
		t.check(d.Name .. " in the dressing leaves claws to ClawHallBuild", not string.find(string.lower(d.Name), "claw", 1, true))
	end

	-- Signs (docs/quality-lessons.md): every text and panel names a real look; plates are children of their boards, so the client's
	-- VenueWheel finds the wheel sign's labels; nothing is a flat black rectangle
	local SignStyle = t.load("src/shared/SignStyle.luau")
	for _, tx in plan.texts do
		t.check(("the text %q names a board look the style knows"):format(tx.text), SignStyle.Boards[tx.board] ~= nil)
	end
	for _, p in plan.panels do
		t.check(("the panel %q names an accent the style knows"):format(p.text), SignStyle.Accents[p.accent] ~= nil)
	end
	-- The theme follows the zone the sign stands in. Since Daniel's decision of 2026-11-02 no zone is cream: every sign in the
	-- Prize Hall is neon like the arcade's (the cream theme is reserved), and the photo corner's are neon too
	local partAt = {}
	for _, p in plan.parts do
		partAt[p.name] = p
	end
	local meshAt = {}
	for _, m in plan.meshes do
		meshAt[m.id] = m
	end
	local function inZone(zone: string, x: number, z: number): boolean
		return B.contains(polys[zone], x, z) or VenueLayout.distanceToBoundary(polys[zone], x, z) <= 1.5
	end
	local families = { cream = 0, neon = 0 }
	for _, tx in plan.texts do
		local board = SignStyle.Boards[tx.board]
		local host = partAt[tx.part]
		local theme = SignStyle.themeFor(board.zone)
		families[theme] += 1
		t.check(("the text %q stands in its zone %s"):format(tx.text, board.zone), inZone(board.zone, host.x, host.z))
		t.equal(("the text %q (%s) is neon"):format(tx.text, board.zone), theme, "neon")
		t.equal(("the text %q's plate is the neon navy"):format(tx.text), board.area, SignStyle.NeonBase)
	end
	for _, p in plan.panels do
		local m = meshAt[p.host]
		local theme = SignStyle.themeFor(p.zone)
		families[theme] += 1
		t.check(("the panel %q (%s) stands in its zone"):format(p.text, p.host), inZone(p.zone, m.x, m.z))
		t.equal(("the panel %q (%s) is neon: no zone is cream"):format(p.text, p.zone), theme, "neon")
	end
	t.check("every sign in the plan is neon (the counter, banner, board, wheel, odds and the photo corner)", families.cream == 0 and families.neon >= 10)
	t.equal("the counter's PRIZES panels are neon", SignStyle.themeFor(plan.panels[1].zone), "neon")
	t.equal("the photo booths' PHOTOS panels are neon", SignStyle.themeFor(plan.panels[4].zone), "neon")
	local hallSigns = 0
	for _, tx in plan.texts do
		if SignStyle.Boards[tx.board].zone == "PrizeHall" then
			hallSigns += 1
		end
	end
	for _, p in plan.panels do
		if p.zone == "PrizeHall" then
			hallSigns += 1
		end
	end
	t.check("the Prize Hall has its signs (PRIZES x3, PRIZE HALL, TICKETS, PRIZE WHEELS x2, odds), all neon", hallSigns >= 8)
	for _, tx in plan.texts do
		if tx.text == "PHOTOS" or tx.text == "SMILE!" then
			t.equal(("%q (photo corner) is neon"):format(tx.text), SignStyle.themeFor(SignStyle.Boards[tx.board].zone), "neon")
		end
	end

	local wheelSign = result.corner:FindFirstChild("Sign")
	local signLabels = 0
	for _, d in if wheelSign then wheelSign:GetDescendants() else {} do
		if d:IsA("TextLabel") then
			signLabels += 1
		end
	end
	t.equal(
		"the wheel's Sign keeps its TextLabels on both faces under it, shadow and text (VenueWheel writes a Legendary winner into all of them)",
		signLabels,
		4
	)
	local plates = 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("Part") and string.sub(d.Name, 1, 10) == "SignPlate_" then
			plates += 1
			t.check(d.Name .. " is an invisible, inert plate laid on its board", d.Transparency == 1 and d.Anchored and not d.CanCollide and not d.CanQuery)
		end
	end
	t.equal("one plate part for every text in the plan", plates, #plan.texts - 2) -- (the two wheel-sign plates live in the PrizeCorner model)
	for _, d in dressModel:GetDescendants() do
		if d:IsA("Part") and d.Name == "Banner_Board" then
			-- the board is the deep navy of a neon plate and the plate FILLS it (the old rule was a coral frame round a cream plate)
			t.equal("the banner board is the neon navy", d.Color, SignStyle.NeonBase)
			local plate = d:FindFirstChild("SignPlate_Back")
			t.check(
				"and its plate fills it (at least 90 percent of its width and 80 percent of its height)",
				plate ~= nil and plate.Size.X >= d.Size.X * 0.9 and plate.Size.Y >= d.Size.Y * 0.8
			)
			local frameTop = dressModel:FindFirstChild("Banner_FrameTop", true)
			t.check(
				"and is framed by a coral neon tube, so it is not a bare dark rectangle",
				frameTop ~= nil and frameTop.Material == roblox.Enum.Material.Neon and frameTop.Color.R > 0.9
			)
		end
	end

	-- the panels wait for the venue to be in the world
	local waiting = 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("PanelText") ~= nil then
			waiting += 1
		end
	end
	t.equal("every generated sign panel waits for a ray (3 counters, 2 booths)", waiting, 5)
	t.equal("and none is placed outside a world", Dress.finish(root), 0)

	-- claw slots, blockout boxes, floors
	for i = 1, 6 do
		local plate = root.Arcade.PrizeHall:FindFirstChild("Reserved_Claw_" .. i)
		t.check(
			"Reserved_Claw_" .. i .. " is still there with its attributes",
			plate ~= nil and plate:GetAttribute("Reserved") == true and plate:GetAttribute("GameType") == "Claw"
		)
		t.check("and is a plain dark platform (the hall is dim like the arcade)", plate ~= nil and plate.Transparency == 0 and plate.Color.R < 0.5)
	end
	for i = 1, 6 do
		t.check("the lit inset of Reserved_Claw_" .. i .. " is gone", root.Arcade.PadInsets:FindFirstChild("Lit_Reserved_Claw_" .. i) == nil)
	end
	t.equal("and no other inset is built either (the reserved slots are invisible markers since the floor pass)", #root.Arcade.PadInsets:GetChildren(), 0)
	local wheelBox = root.Zones.BO_PrizeHall:FindFirstChild("Landmark_PrizeWheels")
	t.check("the blockout's wheel box goes invisible and stops colliding", wheelBox ~= nil and wheelBox.Transparency == 1 and not wheelBox.CanCollide)
	for _, name in { "Landmark_PhotoBooth1", "Landmark_PhotoBooth2" } do
		local box = root.Zones.BO_PhotoRest:FindFirstChild(name)
		t.check(name .. " goes invisible but keeps its collision", box ~= nil and box.Transparency == 1 and box.CanCollide)
	end
	local mascotBox = root.Zones.BO_EntrancePlaza:FindFirstChild("Landmark_TicketMascot")
	t.check("the blockout's mascot box goes invisible but keeps its collision", mascotBox ~= nil and mascotBox.Transparency == 1 and mascotBox.CanCollide)
	local warm = 0
	for _, d in root.Zones.BO_PrizeHall:GetChildren() do
		if d:IsA("BasePart") and (d.Name == "Floor" or d.Name == "FloorPiece") and d.Color == Dress.FloorColors.PrizeHall then
			warm += 1
		end
	end
	t.check(
		"the Prize Hall's floor is dark plum (dimmed to match the arcade)",
		warm >= 1 and Dress.FloorColors.PrizeHall.R < 0.3 and Dress.FloorColors.PrizeHall.G < 0.2
	)
	-- the photo corner is dimmed into the neon family too (Daniel, 2026-11-02): a dark violet floor, a deep violet backdrop, hot-pink neon
	local pf = Dress.FloorColors.PhotoRest
	t.check("the photo corner's floor is dark violet, not a pastel pink wash", pf.R < 0.3 and pf.G < 0.2 and pf.B < 0.35)
	local backdrop = dressModel:FindFirstChild("Backdrop_Panel", true)
	t.check("the selfie backdrop is a deep violet panel", backdrop ~= nil and backdrop.Color.R < 0.4 and backdrop.Color.G < 0.2)
	local frameTop = dressModel:FindFirstChild("Backdrop_FrameTop", true)
	t.check(
		"in a hot-pink neon frame",
		frameTop ~= nil and frameTop.Material == roblox.Enum.Material.Neon and frameTop.Color.R > 0.9 and frameTop.Color.B > 0.5
	)
	local warmWalls, otherWalls = 0, 0
	for _, d in root.Shell:GetChildren() do
		local wall = string.match(d.Name, "^Wall_(%a+)_%d+$")
		if wall and Dress.WarmWalls[wall] then
			warmWalls += if d.Color == Dress.WallColor then 1 else 0
			otherWalls += if d.Color ~= Dress.WallColor then 1 else 0
		end
	end
	t.check("the hall's own walls (north, west, plaza side) are dark plum", warmWalls >= 3 and otherWalls == 0 and Dress.WallColor.R < 0.3)
	t.equal("every hook of the layout is still there", table.concat(VenueV2.missing(root), ", "), "")
end
