-- Doorway wayfinding and glass legibility (Daniel, 2026-11-03: the redesigned venue is so dark that players cannot tell where one room ends
-- and the next begins, and the glass panes are so clear that players walk into them). The plan (Shared/DoorwayPlan) gives every doorway a
-- lit neon frame in the colour of the room it opens into (where it had none) and a neon sign above it on each face naming the room beyond,
-- inside the part, light and SurfaceGui allowances; the dresser (server/DoorwayDress) builds exactly the plan. The glass dresser
-- (server/GlassDress) gives every pane a frosted tint on the Glass material, a lit edge, and the tall ones a band and mullions.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local SignStyle = t.load("src/shared/SignStyle.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local Plan = t.load("src/shared/DoorwayPlan.luau")
	local Dress = t.load("src/server/DoorwayDress.luau")
	local Glass = t.load("src/server/GlassDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local plan = Plan.build(layout)

	t.equal("the doorway wayfinding is off until the venue is rebuilt or the saved one is dressed", Config.Venue.DressDoorways, false)
	t.equal("the glass trim is off until the venue is rebuilt or the saved one is dressed", Config.Venue.DressGlass, false)

	-- Colour: the doors that used to share a colour are told apart ---------------------------------------------------------------
	for zone, token in Plan.Accents do
		t.check(zone .. "'s own palette holds " .. token, table.find(Zones.paletteFor(zone), token) ~= nil)
	end
	t.check(
		"the Video Alley and the west annex doors are different colours (the annex wears the Sports Court's Orange, R-0026)",
		Plan.accentFor("VideoAlley") ~= Plan.accentFor("WestAnnex") and Plan.accentFor("WestAnnex") == "Orange"
	)
	t.check("the Jam Rooms have no door colour of their own any more", Plan.Accents.JamRooms == nil)

	-- Names ----------------------------------------------------------------------------------------------------------------------
	for zone, text in Plan.Names do
		t.check(zone .. " is a zone of the layout", Zones.Zones[zone] ~= nil)
		t.check(("the sign %q is upper case and 12 characters or fewer"):format(text), #text <= 12 and text == string.upper(text))
	end
	for zone in Zones.Zones do
		-- the sealed Show Lounge and Jam Rooms (R-0026) have no door, so no name
		if zone ~= "Raceway" and zone ~= "Backstage" and zone ~= "MogArena" and zone ~= "BackHall" and zone ~= "ShowLounge" and zone ~= "JamRooms" then
			t.check(zone .. " has a sign name", Plan.Names[zone] ~= nil)
		end
	end

	-- The plan -----------------------------------------------------------------------------------------------------------------------
	local cuts = {}
	for _, c in VenueBlockout.openings(layout) do
		cuts[c.gate] = true
	end
	local frames, signsByGate = {}, {}
	for _, f in plan.frames do
		frames[f.gate] = f
	end
	for _, s in plan.signs do
		signsByGate[s.gate] = (signsByGate[s.gate] or 0) + 1
	end
	for _, entry in Plan.Doorways do
		t.check(entry.gate .. " is a gate or opening of the layout", cuts[entry.gate] == true)
		t.check(entry.gate .. " gets its signs", (signsByGate[entry.gate] or 0) == #entry.signsIn)
		t.equal(entry.gate .. " gets a frame only when it asks for one", frames[entry.gate] ~= nil, entry.frame ~= nil)
	end
	t.equal(
		"seven gates that had no frame on the wall get one (the Jam door's went with R-0026; the Sky door's came back with the bumper rink)",
		#plan.frames,
		7
	)
	t.check(("%d signs"):format(#plan.signs), #plan.signs >= 20)

	local T = Plan.FrameTube
	for _, f in plan.frames do
		local role = Palette.roleOf(f.accent)
		t.check(f.gate .. "'s frame is the identity colour of " .. f.zone .. " (" .. f.accent .. ")", f.accent == Plan.accentFor(f.zone))
		t.check(f.gate .. "'s frame colour is a neon, identity or glow token", role == "neon" or role == "identity" or role == "glow")
		t.check(f.gate .. "'s frame stands clear of the floor and under its wall", f.top > f.floorY + 8)
	end

	local seenIds = {}
	for _, s in plan.signs do
		t.check(s.id .. " is unique", not seenIds[s.id])
		seenIds[s.id] = true
		t.equal(s.id .. " says the name of the room beyond", s.text, Plan.Names[s.beyond])
		local role = Palette.roleOf(s.accent)
		t.check(
			s.id .. " is lit in a neon or identity colour (not gold, which is for tickets)",
			(role == "neon" or role == "identity" or role == "glow") and s.accent ~= "Gold"
		)
		t.equal(s.id .. " is lit in the colour of the room beyond", s.accent, Plan.accentFor(s.beyond))
		-- it stands in the room it is for and faces into it, and names the other one
		local ax, az = s.x + s.dx * 3, s.z + s.dz * 3
		t.equal(s.id .. " faces into " .. s.standsIn, VenueBlockout.zoneAt(layout, ax, az), s.standsIn)
		t.equal(s.id .. " names the room on the other side", VenueBlockout.zoneAt(layout, s.x - s.dx * 3, s.z - s.dz * 3), s.beyond)
		-- readable from a distance: the letters (the line) as tall as the plan promises on a phone in landscape
		t.check(("%s: the line is %.2f studs (at least %.1f)"):format(s.id, s.line, Plan.MinLine), s.line >= Plan.MinLine - 1e-6)
		t.check(
			("%s: capitals span %.1f px at 30 studs on a phone (at least 8)"):format(s.id, SignStyle.capitalPixels(s.line, 30)),
			SignStyle.capitalPixels(s.line, 30) >= 8
		)
		local textW, textH = SignStyle.textArea(s.w, s.h)
		local shown, line = SignStyle.fitText(s.text, textW, textH, "Arcade")
		t.check(
			("%s: the sign's own fit keeps the letters in one line of %.2f studs"):format(s.id, line),
			line >= s.line * 0.95 and not string.find(shown, "\n", 1, true)
		)
	end

	-- Height: a wall sign stands over the door's top and under its wall's top; a header hangs inside the opening ------------------------
	local walls = {}
	for _, w in VenueBlockout.walls(layout) do
		walls[w.name] = w
	end
	local topOfGate = {}
	local wallTopOfGate = {}
	for _, c in VenueBlockout.openings(layout) do
		if walls[c.wall] and walls[c.wall].kind ~= "skirt" then
			topOfGate[c.gate] = c.top
			wallTopOfGate[c.gate] = math.max(wallTopOfGate[c.gate] or 0, walls[c.wall].top)
		end
	end
	for _, s in plan.signs do
		local doorTop = topOfGate[s.gate]
		if s.mount == "wall" then
			t.check(s.id .. " stands above the door", s.y - s.h / 2 >= doorTop + Plan.WallGap - 1e-6)
			t.check(s.id .. " stays under the top of its wall", s.y + s.h / 2 <= wallTopOfGate[s.gate] - 0.3)
		else
			t.check(s.id .. " hangs inside the opening and leaves 7 studs of head room", s.y + s.h / 2 <= doorTop and s.y - s.h / 2 >= 7)
		end
	end
	for _, h in plan.headers do
		t.check(h.id .. " leaves 7 studs of head room", h.y - h.h / 2 >= 7)
	end

	-- Clearance: the tallest avatars walk through without contact (Daniel, 2026-11-03: signs hung so low that heads hit them) ------------------
	local clear = Config.Venue.DoorClearance
	t.check(
		"the clearance is a named Config value of at least 8 studs (a 5.5 stud avatar with tall accessories, plus a margin)",
		type(clear) == "number" and clear >= 8
	)
	t.equal("the plan reads the clearance from Config", Plan.clearance(), clear)
	for _, c in VenueBlockout.openings(layout) do
		t.check(("%s's opening is %.1f studs high, over the clearance"):format(c.gate, c.top), c.top >= clear + 0.5)
		t.check(("%s is %.1f studs wide, room for the widest avatar"):format(c.gate, c.width), c.width >= 8)
	end
	for _, s in plan.signs do
		t.check(("%s's lowest edge is %.2f studs up (clearance %.1f)"):format(s.id, s.y - s.h / 2, clear), s.y - s.h / 2 >= clear - 1e-6)
	end
	for _, h in plan.headers do
		t.check(("%s's lowest edge is %.2f studs up (clearance %.1f)"):format(h.id, h.y - h.h / 2, clear), h.y - h.h / 2 >= clear - 1e-6)
	end
	for _, f in plan.frames do
		t.check(("%s's lintel hangs no lower than %.2f (clearance %.1f)"):format(f.id, f.top - Plan.FrameTube, clear), f.top - Plan.FrameTube >= clear)
		t.check(("%s's posts leave %.1f studs of width"):format(f.id, f.width - 2 * Plan.FrameTube), f.width - 2 * Plan.FrameTube >= 8)
	end

	-- Budgets ----------------------------------------------------------------------------------------------------------------------
	t.check(("the doorways add %d parts (allowance %d)"):format(Plan.partCount(plan), Plan.Budget.parts), Plan.partCount(plan) <= Plan.Budget.parts)
	t.check(("the doorways add %d SurfaceGuis (allowance %d)"):format(Plan.guiCount(plan), Plan.Budget.guis), Plan.guiCount(plan) <= Plan.Budget.guis)

	-- The dresser ------------------------------------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	t.check("a build without the flag has no Doorways folder", root:FindFirstChild("Doorways") == nil)
	t.check("a build without the flag has no GlassTrim folder", root:FindFirstChild("GlassTrim") == nil)
	local ctx = { off = OFFSET, layout = layout, staged = true }
	local folder, result = Dress.dress(root, ctx)
	t.equal("the dresser builds exactly the planned parts", result.parts, Plan.partCount(plan))
	t.equal("and the signs", result.signs, #plan.signs)
	t.equal("and the SurfaceGuis", result.guis, Plan.guiCount(plan))
	local guis, lights, solid = 0, 0, 0
	for _, d in folder:GetDescendants() do
		if d:IsA("SurfaceGui") then
			guis += 1
			t.equal("a doorway plate's gui is not drawn past " .. Dress.SignDistance, d.MaxDistance, Dress.SignDistance)
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch) then
			solid += 1
		end
	end
	t.equal("the plates carry one SurfaceGui each", guis, #plan.signs)
	t.equal("the doorways add no lights (the venue is at its caps; neon glows by itself)", lights, 0)
	t.equal("nothing in the doorways collides, is queried or is touched", solid, 0)
	Dress.dress(root, ctx)
	local folders = 0
	for _, c in root:GetChildren() do
		if c.Name == "Doorways" then
			folders += 1
		end
	end
	t.equal("dressing again replaces the folder", folders, 1)
	folder = root:FindFirstChild("Doorways")
	for _, f in plan.frames do
		local model = folder:FindFirstChild(f.id)
		t.check(f.id .. " is built", model ~= nil)
		if model then
			local tubes = 0
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") and p.Material == roblox.Enum.Material.Neon then
					tubes += 1
					t.check(f.id .. "'s " .. p.Name .. " is its colour", p.Color == Palette[f.accent])
				end
			end
			t.equal(f.id .. " has two posts, a lintel and a threshold line", tubes, 4)
		end
	end

	-- Glass ------------------------------------------------------------------------------------------------------------------------
	local glassCfg = Config.Venue.Glass
	t.check("the glass tint is a palette token", Palette.color(glassCfg.Tint) ~= nil)
	t.check(
		"a pane is between a third and two thirds see-through (it vanished at 0.6 in the dark)",
		glassCfg.Transparency >= 0.33 and glassCfg.Transparency <= 0.67
	)
	t.check("so is a rail", glassCfg.RailTransparency >= 0.33 and glassCfg.RailTransparency <= 0.67)
	t.equal("a pane is on the Glass material", glassCfg.Material, "Glass")
	local panes = {}
	for _, d in root:GetDescendants() do
		if Glass.isPane(d) then
			table.insert(panes, d)
		end
	end
	t.check(("the build has glass panes (%d)"):format(#panes), #panes >= 40)
	for _, p in panes do
		t.check(p.Name .. " is built frosted on the Glass material", p.Material == roblox.Enum.Material.Glass and p.Color == Palette[glassCfg.Tint])
	end
	local walkInto = 0
	for _, p in panes do
		if p.CanCollide then
			walkInto += 1
		end
	end
	t.check("the panes players walk into still collide", walkInto >= 30)
	local counts = Glass.dress(root)
	t.equal("every pane is dressed", counts.panes, #panes)
	t.check(("the trim adds %d parts (allowance %d)"):format(counts.parts, Glass.Budget.parts), counts.parts <= Glass.Budget.parts)
	t.check("some panes are tall", counts.tall >= 6)
	local trim = root:FindFirstChild("GlassTrim")
	t.check("the trim has its folder", trim ~= nil)
	local edges, bands, mullions, loose = 0, 0, 0, 0
	for _, p in trim:GetChildren() do
		if p.Name == "Edge" then
			edges += 1
			t.check("an edge is a lit Neon tube in the glow colour", p.Material == roblox.Enum.Material.Neon and p.Color == Palette.Cyan)
		elseif p.Name == "Band" then
			bands += 1
		elseif p.Name == "Mullion" then
			mullions += 1
		end
		if p.CanCollide or p.CanQuery or p.CanTouch then
			loose += 1
		end
	end
	t.equal("every pane has its lit edge", edges, #panes)
	t.equal("every tall pane has its frosted band", bands, counts.tall)
	t.check(("and mullions (%d)"):format(mullions), mullions >= counts.tall * 2)
	t.equal("none of the trim collides, is queried or touched", loose, 0)
	local again2 = Glass.dress(root)
	t.equal("dressing again does not stack the trim", again2.parts, counts.parts)
	local offsets = Glass.mullionOffsets(20, 8)
	t.equal("a 20 stud pane gets 4 mullions, both ends included", #offsets, 4)
	t.check("and they run from one end to the other", math.abs(offsets[1] + 10) < 1e-6 and math.abs(offsets[#offsets] - 10) < 1e-6)
	t.equal("a short pane still gets both ends", #Glass.mullionOffsets(3, 8), 2)

	-- The west annex's doorways (R-0026, AC7): the Food Court gate and DoorB carry the annex's Orange frame and plates; no plate says an old name ------
	do
		local f = frames.WestAnnex
		t.check("AC7 the Food Court gate (-96, 6) has a tube frame in the annex's colour", f ~= nil and f.zone == "WestAnnex" and f.accent == "Orange")
		t.equal("AC7 the Food Court gate has a plate on both faces", signsByGate.WestAnnex, 2)
		t.check("AC7 DoorB's frame is the annex's too", frames.DoorB ~= nil and frames.DoorB.zone == "WestAnnex")
		local namesAnnex, namesCourt = false, false
		for _, s in plan.signs do
			if s.gate == "DoorB" and s.beyond == "WestAnnex" then
				namesAnnex = namesAnnex or s.text == Plan.Names.WestAnnex
			end
			if s.gate == "DoorB" and s.beyond == "SportsCourt" then
				namesCourt = namesCourt or s.text == Plan.Names.SportsCourt
			end
		end
		t.check("AC7 the DoorB plate on the Sports Court side names the annex", namesAnnex)
		t.check("AC7 ...and the annex's plate names the Sports Court", namesCourt)
		local old = { ["SHOW LOUNGE"] = true, ["JAM ROOMS"] = true, ["SKY CLIMB"] = true }
		for _, s in plan.signs do
			t.check(s.id .. " does not read an old name", not old[s.text])
		end
		for _, h in plan.headers do
			for _, p in h.plates or {} do
				t.check(h.id .. " does not read an old name", not old[p.text])
			end
		end
		-- bumper-cars P3 (R-0044): the Sky door is open and named. Lime frame (the rink's identity colour), BUMPER CARS on the annex side.
		local sky = frames.LoungeSkyWall_opening1
		t.check("P3 the Sky door has a Lime frame into the rink", sky ~= nil and sky.zone == "SkyClimb" and sky.accent == "Lime")
		t.equal("P3 the Sky door has a plate on both faces", signsByGate.LoungeSkyWall_opening1, 2)
		local namesRink, namesAnnexBack = false, false
		for _, s in plan.signs do
			if s.gate == "LoungeSkyWall_opening1" and s.beyond == "SkyClimb" then
				namesRink = namesRink or s.text == "BUMPER CARS"
			end
			if s.gate == "LoungeSkyWall_opening1" and s.beyond == "WestAnnex" then
				namesAnnexBack = namesAnnexBack or s.text == Plan.Names.WestAnnex
			end
		end
		t.check("P3 the annex-side plate reads BUMPER CARS", namesRink)
		t.check("P3 ...and the rink-side plate reads SPORTS ANNEX", namesAnnexBack)
		t.check("AC7 the Jam gate and the old Show Lounge gate are gone from the plan", signsByGate.JamRooms == nil and signsByGate.ShowLounge == nil)
	end

	-- A rebuilt venue with the flags on matches the dresser run by hand ----------------------------------------------------------
	Config.Venue.DressDoorways, Config.Venue.DressGlass = true, true
	local built = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	Config.Venue.DressDoorways, Config.Venue.DressGlass = false, false
	local bdoor, bglass = built:FindFirstChild("Doorways"), built:FindFirstChild("GlassTrim")
	t.check("a build with the flags on has the Doorways folder", bdoor ~= nil and #bdoor:GetDescendants() > 0)
	t.equal("and the same trim", if bglass then #bglass:GetChildren() else -1, counts.parts)
end
