-- VR7, the Show Lounge, the Jam Rooms, the Sky Climb atrium and the Back Hall (and the last blockout landmarks): the placement plan
-- (Shared/WestWingPlan) stays inside the west wing's budgets (850 of its 1,400 parts and 9 of its 18 lights; the food court and the cafe hold
-- the rest), uses at most 3 more SurfaceGuis, keeps every freestanding piece on clear floor inside its room, leaves every door and corridor
-- open, is made only of palette tokens, lights its neon only in thin lines, and replaces every blockout landmark; the dresser
-- (server/WestWingDress) builds exactly the planned parts from a template lookup. Fake templates stand in for the generated meshes (they live
-- in the place, not in git). The climb's jump maths is in skyclimb.spec.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local SignStyle = t.load("src/shared/SignStyle.luau")
	local Plan = t.load("src/shared/WestWingPlan.luau")
	local Dress = t.load("src/server/WestWingDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local B = VenueBlockout
	local plan = Plan.build(layout)
	local polys = B.zonePolygons(layout)
	local ceilingOf = layout.ceilingY

	t.equal("the west wing's dressing is off until the kit is ready", Config.Venue.DressWestWing, false)

	-- Budgets ------------------------------------------------------------------------------------------------------------------------
	for _, zone in Plan.Zones do
		local b = Plan.Budgets[zone]
		t.check(("%s has %d parts (budget %d)"):format(zone, Plan.partCount(plan, zone), b.parts), Plan.partCount(plan, zone) <= b.parts)
		t.check(("%s has %d lights (budget %d)"):format(zone, Plan.lightCount(plan, zone), b.lights), Plan.lightCount(plan, zone) <= b.lights)
	end
	t.check(
		("the four rooms have %d parts and %d lights (their share of the west wing: %d and %d)"):format(
			Plan.partCount(plan),
			Plan.lightCount(plan),
			Plan.WingBudget.parts,
			Plan.WingBudget.lights
		),
		Plan.partCount(plan) <= Plan.WingBudget.parts and Plan.lightCount(plan) <= Plan.WingBudget.lights
	)
	local LobbyPlan = t.load("src/shared/LobbyPlan.luau")
	t.check(
		"with the food court's and the cafe's budgets the west wing stays at 1,400 parts and 18 lights",
		LobbyPlan.Budgets.FoodCourt.parts + LobbyPlan.Budgets.BoardCafe.parts + Plan.WingBudget.parts <= 1400
			and LobbyPlan.Budgets.FoodCourt.lights + LobbyPlan.Budgets.BoardCafe.lights + Plan.WingBudget.lights <= 18
	)
	t.check(
		("the nine landmark stand-ins have %d parts (budget %d)"):format(Plan.partCount(plan, "Landmarks"), Plan.LandmarkBudget.parts),
		Plan.partCount(plan, "Landmarks") <= Plan.LandmarkBudget.parts
	)
	t.equal("and no lights", Plan.lightCount(plan, "Raceway") + Plan.lightCount(plan, "RetroCorner"), 0)
	t.check(
		("%d SurfaceGuis (the venue was at 87 of 90; at most %d more)"):format(Plan.guiCount(plan), Plan.GuiBudget),
		Plan.guiCount(plan) <= Plan.GuiBudget and 87 + Plan.guiCount(plan) <= 90
	)
	t.check("the venue stays under 64 lights: the Arcade's 17, the arena's 12, the lobby wing's 17 and these", 17 + 12 + 17 + Plan.lightCount(plan) <= 64)

	-- Every part is a number and has a style the dresser knows ---------------------------------------------------------------------------------
	local byName = {}
	for _, p in plan.parts do
		for _, k in { "x", "y", "z", "sx", "sy", "sz", "yaw", "roll", "pitch" } do
			t.check(p.name .. " has a number for " .. k, type(p[k]) == "number" and p[k] == p[k])
		end
		t.check(p.name .. " has a style the dresser knows", Dress.Styles[p.style] ~= nil)
		t.check(p.name .. " has a unique name", byName[p.name] == nil)
		byName[p.name] = p
		t.check(p.name .. " is a zone the plan knows", Plan.Budgets[p.zone] ~= nil or table.find(Plan.LandmarkZones, p.zone) ~= nil)
	end
	for _, l in plan.lights do
		t.check(l.id .. " has a host part", byName[l.host] ~= nil)
		t.check(l.id .. " has a colour the dresser knows", Dress.LightColors[l.color] ~= nil)
	end
	local meshIds = {}
	for _, m in plan.meshes do
		t.check(m.id .. " is a template of the kit table", Plan.Kit[m.template] ~= nil)
		t.check(m.id .. " has a unique id", meshIds[m.id] == nil)
		meshIds[m.id] = true
		t.check(m.id .. " has a sensible height", m.height > 0.5 and m.height < 14)
	end
	for _, tx in plan.texts do
		t.check("the text " .. tx.text .. " has a host part", byName[tx.part] ~= nil)
	end

	-- Parts stand on the floor or hang under the ceiling of their room, and are inside it ---------------------------------------------------------
	local function inZone(zone: string, x: number, z: number): boolean
		return B.contains(polys[zone], x, z) or VenueLayout.distanceToBoundary(polys[zone], x, z) <= 1.5
	end
	local RETIRED_ZONES = { ShowLounge = true, JamRooms = true }
	local bigCeiling = { Raceway = 24, SportsCourt = 36, RetroCorner = 30, PartyRoom = 30, Backstage = 20 } -- the retro and party signs hang from the loop soffit (30)
	for _, p in plan.parts do
		local lowest = p.y - (if p.shape == "ball" then p.sx else p.sy) / 2
		t.check(p.name .. " is above the floor", lowest >= -0.01 or p.shape == "cylz" or p.roll ~= 0 or p.pitch ~= 0 or p.sz > p.sy)
		local ceiling = bigCeiling[p.zone] or ceilingOf[p.zone]
		t.check(p.name .. " is below its room's ceiling", p.y + p.sy / 2 <= ceiling + 0.2 or p.shape == "cylz" or p.sz > p.sy or p.roll ~= 0)
		-- The lounge and Jam kit is retired (R-0026: the Show Lounge shrank to its sealed west part, the Jam Rooms lost their gate); the dead code
		-- is deleted in remove-west-wing-annex W4, so until then its parts are not checked against the shrunken rooms.
		if Plan.Budgets[p.zone] and not RETIRED_ZONES[p.zone] then
			t.check(p.name .. " is inside its room", inZone(p.zone, p.x, p.z))
		end
	end

	-- Footprints: inside the room, clear of each other, the lanes and the floor's own things -------------------------------------------------------
	local function inside(zone: string, poly: any, margin: number): boolean
		for _, v in poly do
			if not B.contains(polys[zone], v[1], v[2]) or VenueLayout.distanceToBoundary(polys[zone], v[1], v[2]) < margin then
				return false
			end
		end
		return true
	end
	local standing = {}
	for _, f in plan.footprints do
		if f.kind == "solid" or f.kind == "low" then
			table.insert(standing, f)
			if not RETIRED_ZONES[f.zone] then
				t.check(("%s stands inside %s (clear of its walls)"):format(f.id, f.zone), inside(f.zone, f.poly, 0.3))
			end
		end
	end
	for i = 1, #standing do
		for j = i + 1, #standing do
			if standing[i].zone == standing[j].zone then
				t.check(("%s and %s do not overlap"):format(standing[i].id, standing[j].id), not B.convexOverlap(standing[i].poly, standing[j].poly))
			end
		end
	end
	for _, lane in Plan.Lanes do
		local poly = B.rectPoly(lane.cx, lane.cz, lane.w, lane.d, lane.yaw)
		for _, f in standing do
			if f.zone == lane.zone then
				t.check(("%s stays out of the %s lane"):format(f.id, lane.id), not B.convexOverlap(f.poly, poly))
			end
		end
	end
	for _, f in standing do
		if table.find(Plan.LandmarkZones, f.zone) then
			for k, ob in plan.obstacles do
				t.check(("%s (%s) is clear of the aisles, stations and columns (%d)"):format(f.id, f.zone, k), not B.convexOverlap(f.poly, ob))
			end
		end
	end
	-- every batch 3 template is used somewhere, in the numbers the plan promises
	local perTemplate = {}
	for _, m in plan.meshes do
		perTemplate[m.template] = (perTemplate[m.template] or 0) + 1
	end
	for name in Plan.Kit do
		t.check(("the template %s is placed at least once (%d)"):format(name, perTemplate[name] or 0), (perTemplate[name] or 0) >= 1)
	end
	t.equal("three ball racks in the Sports Court and two in the Back Hall", perTemplate.BallRack, 5)
	t.equal("three balloon clusters at the Party Room's arch", perTemplate.BalloonCluster, 3)
	t.equal("two beanbags by the Retro Corner's CRT cluster", perTemplate.Beanbag, 2)
	t.equal("four shelving units and six crate stacks in the Back Hall", perTemplate.ShelvingUnit * 10 + perTemplate.CrateStack, 46)
	t.equal("three drum kits, one in each Jam Room", perTemplate.DrumKit, 3)
	t.equal("one DJ booth, a hero", perTemplate.DJBooth, 1)

	-- the stage: the DJ booth, the speakers and the amps stand on the deck (top 4), the PA stacks on the floor beside the arch
	local S = Plan.Stage
	for _, m in plan.meshes do
		if string.sub(m.id, 1, 5) == "Stage" or m.id == "DJBooth" then
			t.check(
				m.id .. " stands on the stage deck's top",
				m.y == Plan.StageTop and m.x - m.w / 2 >= S.x0 and m.x + m.w / 2 <= S.x1 and m.z >= S.z0 and m.z <= S.z1
			)
		end
	end
	local boothFacing = 0
	for _, m in plan.meshes do
		if m.id == "DJBooth" then
			boothFacing = m.yaw
		end
	end
	t.equal("the DJ booth faces the room (east)", boothFacing, 90)
	-- the ramp, the terrace and the dance floor are where the blockout and the plan agree
	t.check("the ramp's end meets the stage's front edge", Plan.Ramp.x0 == Plan.Stage.x1)

	-- Doors: the storeroom has one now, the others are the layout's own -----------------------------------------------------------------------------
	local backWall
	for _, w in layout.walls do
		if w.name == "BackHallWalls" then
			backWall = w
		end
	end
	local door = Plan.Doors.SkyToBackHall
	local opening = backWall and backWall.openings and backWall.openings[1]
	t.check(
		"the Back Hall's wall has the plan's opening, 8 wide and 9 high",
		opening ~= nil and opening.x == door.x and opening.z == door.z and opening.width == door.width and opening.top == door.top
	)
	t.check("the opening is inside the storeroom's wall (z -200 to -120)", door.z - door.width / 2 > -200 and door.z + door.width / 2 < -120)
	t.check("and 9 high is under the 12-high ceiling", door.top < ceilingOf.BackHall)
	-- (R-0026: the Jam gate is gone, and the Food Court gate at (-96, 6) is the annex's: gates.WestAnnex)
	t.check("the Jam gate is gone", layout.gates.JamRooms == nil)
	for name, d in { LoungeFromFood = layout.gates.WestAnnex, DoorB = layout.gates.DoorB } do
		t.check(name .. " is the layout's own gate", Plan.Doors[name].x == d.x and Plan.Doors[name].z == d.z and Plan.Doors[name].width == d.width)
	end
	do
		local skyDoor
		for _, w in layout.walls do
			if w.name == "LoungeSkyWall" then
				skyDoor = w.openings[1]
			end
		end
		t.check(
			"the lounge's door into the Sky Climb is the layout's own opening",
			skyDoor ~= nil and skyDoor.x == Plan.Doors.LoungeToSky.x and skyDoor.width == 16
		)
	end

	-- Palette discipline: tokens only, neon only in thin lines, no cream, no Gold ------------------------------------------------------------------
	local VenueStyle = t.load("src/shared/VenueStyle.luau")
	for name, style in Dress.Styles do
		local c = style[1]
		t.check(
			name .. " is not the ticket Gold",
			not (math.abs(c.R - VenueStyle.Gold.R) < 0.01 and math.abs(c.G - VenueStyle.Gold.G) < 0.01 and math.abs(c.B - VenueStyle.Gold.B) < 0.01)
		)
	end
	for _, p in plan.parts do
		local style = Dress.Styles[p.style]
		if style and style[2] == roblox.Enum.Material.Neon then
			local smallest = if p.shape == "ball" then p.sx else math.min(p.sx, p.sy, p.sz)
			t.check(("%s is neon, so a thin line, bulb or cell (%.2f studs)"):format(p.name, smallest), smallest <= 1.2 or (p.shape == "ball" and p.sx <= 2.5))
			if p.style == "neonCyan" then
				t.check(p.name .. " is cyan, a glow line only (0.35 studs or thinner)", math.min(p.sx, p.sy, p.sz) <= 0.35)
			end
		end
	end
	local neonArea, surfaceArea = 0, 0
	for _, p in plan.parts do
		local style = Dress.Styles[p.style]
		local a = math.max(p.sx * p.sy, p.sy * p.sz, p.sx * p.sz)
		if p.shape == "cyl" then
			a = math.pi * p.sx * p.sy -- a cylinder shows its band, not its end (the rings are rims on a belt)
		end
		if style and style[2] == roblox.Enum.Material.Neon then
			neonArea += a
		elseif p.shape ~= "ball" then
			surfaceArea += a
		end
	end
	t.check(
		("neon is about a tenth of what the plan builds at most (%.1f%% by largest face)"):format(100 * neonArea / (neonArea + surfaceArea)),
		neonArea / (neonArea + surfaceArea) < 0.1
	)

	-- Words and signs ---------------------------------------------------------------------------------------------------------------------------
	local words = { ["SHOW LOUNGE"] = true, ["JAM ROOMS"] = true, ["SKY CLIMB"] = true }
	local forbidden = { "claw", "soon", "jackpot", "coming", "reserve", "private", "mcdonald", "disney", "lego" }
	t.equal("three SurfaceGui plates", #plan.texts, 3)
	for _, tx in plan.texts do
		t.check(("the text %q is one of the three"):format(tx.text), words[tx.text] == true)
		for _, word in forbidden do
			t.check(("the text %q has no %q"):format(tx.text, word), not string.find(string.lower(tx.text), word, 1, true))
		end
		local board = SignStyle.Boards[tx.board]
		t.check(("the text %q names a board look the style knows"):format(tx.text), board ~= nil)
		t.equal(("the text %q is neon (no zone is cream)"):format(tx.text), SignStyle.themeFor(board.zone), "neon")
		t.equal(("the text %q's plate is the neon navy"):format(tx.text), board.area, SignStyle.NeonBase)
		local host = byName[tx.part]
		local w, h = SignStyle.fit(host.sx - 2 * board.frame, host.sy - 2 * board.frame, 0.02)
		local tw, th = SignStyle.textArea(w, h, board.fill)
		local _, line = SignStyle.fitText(tx.text, tw, th, SignStyle.fontFor("neon"))
		t.check(("the text %q reads at 30 studs (%.1f px capitals)"):format(tx.text, SignStyle.capitalPixels(line, 30)), SignStyle.capitalPixels(line, 30) >= 8)
		local mix = SignStyle.colors(SignStyle.Accents[board.accent], board.area, "neon", board.tint)
		t.check(("the text %q passes contrast 4.5"):format(tx.text), SignStyle.contrast(mix.letter, mix.plateTop) >= SignStyle.MinContrast)
		-- the plate sits in its zone's room (the plate's board zone is the room it stands in)
		t.check(("the text %q's board belongs to a zone of this plan"):format(tx.text), Plan.Budgets[board.zone] ~= nil)
	end
	-- tube lettering: every glyph of every word is in the font, and a word is a few dozen strokes at most
	for _, word in { "JAM 1", "JAM 2", "JAM 3", "STORE" } do
		local ok = true
		for i = 1, #word do
			local ch = string.sub(word, i, i)
			ok = ok and (ch == " " or Plan.Glyphs[ch] ~= nil)
		end
		t.check(("the tube word %q only uses glyphs of the font"):format(word), ok)
		t.check(("the tube word %q is %d strokes (at most 20)"):format(word, Plan.wordStrokes(word)), Plan.wordStrokes(word) <= 20)
	end
	local jamSigns = 0
	for _, p in plan.parts do
		if string.sub(p.name, 1, 7) == "JamSign" then
			jamSigns += 1
		end
	end
	t.check(
		("the three JAM signs are %d tube strokes"):format(jamSigns),
		jamSigns == Plan.wordStrokes("JAM 1") + Plan.wordStrokes("JAM 2") + Plan.wordStrokes("JAM 3")
	)
	-- the stencil is the dim, flat one: Violet on Neon, no icon
	local stencils = 0
	for _, p in plan.parts do
		if string.sub(p.name, 1, 12) == "StoreStencil" then
			stencils += 1
			t.equal(p.name .. " is the dim stencil style", p.style, "stencil")
		end
	end
	t.equal("the stencil spells STORE", stencils, Plan.wordStrokes("STORE"))

	-- The 14 blockout landmarks: every box is replaced here, by the dressing of another zone, or (the facade band and the arena's screen frame) is the
	-- backing of the dressed sign ---------------------------------------------------------------------------------------------------------------------
	local others = {
		Joystick = "ArcadeDress",
		PrizeWheels = "PrizeHallDress",
		PhotoBooth1 = "PrizeHallDress",
		PhotoBooth2 = "PrizeHallDress",
		TicketMascot = "PrizeHallDress",
		PalmPlanter = "LobbyDress",
		SoftServeCone = "LobbyDress",
		StackedDice = "LobbyDress",
		TunnelTotem = "SurfaceDress",
		FacadeMarquee = "ArcadeDress (the dark glass behind the lit facade sign)",
		ArenaScreenFrame = "ArenaDress (the screen's frame is built in front of it)",
	}
	local seenLandmarks = 0
	for _, lm in B.landmarks(layout) do
		seenLandmarks += 1
		local mine = Dress.Takeover[lm.zone] and Dress.Takeover[lm.zone][lm.name] ~= nil
		t.check(
			("the landmark %s (%s) has a replacement: %s"):format(lm.name, lm.zone, if mine then "WestWingDress" else tostring(others[lm.name])),
			mine or others[lm.name] ~= nil
		)
	end
	t.equal("the layout has 21 landmark boxes in all (the Proscenium and the GuitarSign went with the rooms, R-0026)", seenLandmarks, 21)
	local mineCount = 0
	for _, names in Dress.Takeover do
		for _ in names do
			mineCount += 1
		end
	end
	t.equal("this dressing replaces 12 of them (the five of the west wing, the other seven are listed)", mineCount, 12)

	-- The dresser, with fake templates in place of the generated meshes ---------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local kit = {}
	for name, k in Plan.Kit do
		local model = roblox.Instance.new("Model")
		model.Name = name
		local part = roblox.Instance.new("MeshPart")
		part.Name = "body_geom"
		part.TextureID = "rbxassetid://1"
		part.Size = roblox.Vector3.new(k.w, k.h, k.d)
		part.CFrame = roblox.CFrame.new(0, k.h / 2, 0)
		part.Parent = model
		kit[name] = model
	end
	local function lookup(name: string): any
		return kit[name]
	end
	local ctx = { off = OFFSET, layout = layout, staged = true, skyClimbTower = true }
	local bare = Dress.dress(root, ctx, function()
		return nil
	end)
	local used = {}
	for _, m in plan.meshes do
		used[m.template] = true
	end
	local usedCount = 0
	for _ in used do
		usedCount += 1
	end
	t.equal("without the kit every template the plan uses is named as missing", #bare.missing, usedCount)
	local result = Dress.dress(root, ctx, lookup)
	t.equal("no template is missing", #result.missing, 0)
	-- The seats of the couches and poufs (SeatPlan, card show-lounge-couches) are parts the dresser adds on top of the plan's own.
	local seatParts = {}
	for _, m in plan.meshes do
		seatParts[m.zone] = (seatParts[m.zone] or 0) + (if m.seats then #m.seats else 0)
	end
	for _, zone in Plan.Zones do
		t.equal(
			("the dresser builds exactly the planned parts (and the seats) in %s"):format(zone),
			result.parts[zone],
			Plan.partCount(plan, zone) + (seatParts[zone] or 0)
		)
		t.equal(("and the lights in %s"):format(zone), result.lights[zone], Plan.lightCount(plan, zone))
	end
	local landmarkParts = 0
	for _, z in Plan.LandmarkZones do
		landmarkParts += result.parts[z]
	end
	t.equal("and the landmark stand-ins", landmarkParts, Plan.partCount(plan, "Landmarks"))
	t.equal("and the SurfaceGuis for the plan's texts", result.guis, #plan.texts)
	for _, zone in Plan.Zones do
		local f = root:FindFirstChild(zone)
		local m = f and f:FindFirstChild(zone .. "Dress")
		t.check(("the %s dressing is one Model called %sDress in the %s folder"):format(zone, zone, zone), m ~= nil and m.ClassName == "Model")
		local count = 0
		for _, c in f:GetChildren() do
			count += if c.Name == zone .. "Dress" then 1 else 0
		end
		t.equal("a second dress replaces the first in " .. zone, count, 1)
	end
	t.check(
		"the landmark stand-ins live in the Landmarks folder, not in the Arcade",
		root:FindFirstChild("Landmarks") ~= nil and root.Landmarks:FindFirstChild("RacewayLandmarks") ~= nil
	)
	-- the blockout boxes the dressing takes over
	local function box(zone: string, name: string): any
		return root.Zones["BO_" .. zone]:FindFirstChild("Landmark_" .. name)
	end
	for zone, names in Dress.Takeover do
		for name, keeps in names do
			local b = box(zone, name)
			-- the retired lounge and Jam landmarks (R-0026) have no blockout box; their Takeover entries go in W4
			if b == nil and RETIRED_ZONES[zone] then
				continue
			end
			t.check(
				("the blockout's %s box goes invisible%s"):format(name, if keeps then " and keeps its collision" else " and stops colliding"),
				b ~= nil and b.Transparency == 1 and (b.CanCollide == keeps)
			)
		end
	end
	t.equal("every hook of the layout is still there", table.concat(VenueV2.missing(root), ", "), "")
	-- decor: only the colliders collide, nothing is loose
	local loose = 0
	for _, zone in Plan.Zones do
		for _, d in root[zone][zone .. "Dress"]:GetDescendants() do
			if d:IsA("BasePart") and not d.Anchored then
				loose += 1
			end
		end
	end
	t.equal("nothing is unanchored", loose, 0)
	for _, zone in Plan.Zones do
		for _, d in root[zone][zone .. "Dress"]:GetDescendants() do
			if d:IsA("TextLabel") then
				t.check("every label's text is upper case", d.Text == string.upper(d.Text))
			end
		end
	end
	-- the climb's steps carry their number, and the old climb's names for the perch and the start pad survive
	local steps = 0
	for _, d in root.SkyClimb.SkyClimbDress:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Step") then
			steps += 1
		end
	end
	t.equal("every step of the climb has a Step attribute", steps, 24)
	t.check(
		"the perch is named Perch and the start pad StartPad",
		root.SkyClimb.SkyClimbDress:FindFirstChild("Perch", true) ~= nil and root.SkyClimb.SkyClimbDress:FindFirstChild("StartPad", true) ~= nil
	)
end
