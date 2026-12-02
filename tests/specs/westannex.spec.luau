-- The west arcade annex's server side (R-0026, remove-west-wing-annex W2): the plan's numbers, the build (stations, benches, bin, the wall
-- that seals the old lounge, the Jam gap fill, the Sky door's panel), its idempotence, the dead-code check for the DJ and dancers (AC9, AC16), and the
-- rehearsal's pure decisions (sealed probes, old plate names, the panel, the expected-closed target). The stations' seating and payout is
-- tests/scenarios/westannex.scenario.luau; the saved venue is W3's (Studio).

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

return function(t)
	t.tag("venue", "westannex")
	local Config = t.load("src/shared/Config.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Plan = t.load("src/shared/WestAnnexPlan.luau")
	local Build = t.load("src/server/WestAnnexBuild.luau")
	local Rehearsal = require("../adapters/rehearsal")

	local layout = VenueLayout.get("redesign")

	local function readJson(name: string): any
		return serde.decode("json", fs.readFile("tests/adapters/" .. name))
	end

	-- The plan ------------------------------------------------------------------------------------------------------------------
	t.test("the annex's stations are the layout's five", function()
		local slots = Plan.stations(layout)
		t.equal("five", #slots, 5)
		local names = {}
		for _, s in slots do
			table.insert(names, s.name)
			t.equal(s.name .. " is in the annex", s.zone, "WestAnnex")
		end
		t.deepEqual(
			"3 Basket Toss lanes then 2 Bagel Tennis tables",
			names,
			{ "BasketToss_4", "BasketToss_5", "BasketToss_6", "SpellVolley_4", "SpellVolley_5" }
		)
	end)

	t.test("the wall that seals the old lounge is AnnexWest, 34 high, (-128, 6) to (-128, -90)", function()
		local w = Plan.wall(layout)
		t.check("from (-128, 6) to (-128, -90)", w.x0 == -128 and w.z0 == 6 and w.x1 == -128 and w.z1 == -90)
		t.equal("34 high", w.h, 34)
		t.equal("96 long", w.length, 96)
		t.equal("2 thick like every solid wall", w.thickness, 2)
	end)

	t.test("the Jam gap fill closes the retired gate, up to the door height", function()
		local f = Plan.jamFill(layout)
		t.check("at (-170, -90)", f.x == -170 and f.z == -90)
		t.equal("12 wide, the retired gate's width", f.width, 12)
		t.equal("as high as a door", f.height, Config.Venue.Heights.Door)
		-- the gate is gone from the layout, and the wall it was cut in is still there
		t.check("the layout has no JamRooms gate", layout.gates.JamRooms == nil)
		local wall
		for _, w in layout.walls do
			if w.name == Plan.JamWall then
				wall = w
			end
		end
		t.check(
			"the lounge's south wall is in the layout and runs across (-170, -90)",
			wall ~= nil and wall.points[1][1] <= -170 and wall.points[2][1] >= -170 and wall.points[1][2] == -90
		)
	end)

	t.test("the Sky door's panel closes the 16-wide opening", function()
		local p = Plan.skyPanel(layout)
		t.equal("the opening is 16 wide", p.opening, 16)
		t.check("at x -95, z -90", p.x == -95 and p.z == -90)
		t.check("it is a little wider than the opening, into the jambs", p.width >= 16 and p.width <= 17)
		t.equal("as high as a door", p.height, Config.Venue.Heights.Door)
		t.equal("as thick as the wall", p.thickness, 2)
	end)

	t.test("benches and bin stand in the east block, off both lanes and every station", function()
		local problems = Plan.problems(layout)
		t.deepEqual("no problems", problems, {})
		t.equal("two benches and a bin", #Plan.Props, 3)
		local benches = 0
		for _, prop in Plan.Props do
			if prop.kind == "bench" then
				benches += 1
			end
			t.check(prop.id .. " is east of x -84", prop.x - Plan.Sizes[prop.kind].w / 2 >= -84)
		end
		t.equal("two benches", benches, 2)
		t.equal("both lanes are found", #Plan.lanes(layout), 2)
	end)

	t.test("the checks catch a bench in a lane", function()
		local saved = Plan.Props
		Plan.Props = { { id = "Bad", kind = "bench", x = -60, z = -58, yaw = 0 } }
		local problems = Plan.problems(layout)
		Plan.Props = saved
		t.check("it enters the DoorB lane", #problems >= 1)
	end)

	-- The build, with plain Instances ------------------------------------------------------------------------------------------
	-- Stands in for Venue's station builders: a model with the right name, GameType attribute, tag and seats.
	local function fakeBuilders(log: any)
		local function station(parent: any, gameType: string, n: number, seats: number)
			local model = roblox.Instance.new("Model")
			model.Name = ("%s_%d"):format(gameType, n)
			model:SetAttribute("GameType", gameType)
			for i = 1, seats do
				local seat = roblox.Instance.new("Seat")
				seat.Name = "Seat" .. i
				seat.Parent = model
			end
			model.Parent = parent
			table.insert(log, model.Name)
			return model
		end
		return {
			airHockeyTable = function(parent, n, _cf)
				station(parent, "SpellVolley", n, 2)
			end,
			hoopGame = function(parent, n, _cf, _color)
				station(parent, "BasketToss", n, 1)
			end,
		}
	end

	local function venueWith(options: any?)
		local o = options or {}
		local venue = roblox.Instance.new("Folder")
		venue.Name = "Venue"
		local arcade = roblox.Instance.new("Folder")
		arcade.Name = "Arcade"
		arcade.Parent = venue
		local shell = roblox.Instance.new("Folder")
		shell.Name = "Shell"
		shell.Parent = venue
		-- the lounge's south wall as the saved place has it: solid, with the Jam gap cut out of it
		local function piece(name: string, x: number, z: number, sx: number, sy: number, sz: number)
			local p = roblox.Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = true
			p.Size = roblox.Vector3.new(sx, sy, sz)
			p.CFrame = roblox.CFrame.new(x, sy / 2, z)
			p.Parent = shell
		end
		piece("Wall_LoungeSouthOfJam_1", -208, -90, 64, 16, 2) -- x -240 to -176
		piece("Wall_LoungeSouthOfJam_2", -157, -90, 14, 16, 2) -- x -164 to -150, the gap is between
		if o.gapShut then
			piece("Wall_LoungeSouthOfJam_3", -170, -90, 12, 14, 2)
		end
		-- the Sky wall with its opening
		piece("Wall_LoungeSkyWall_1", -126.5, -90, 47, 34, 2) -- x -150 to -103, the opening's west jamb
		piece("Wall_LoungeSkyWall_2", -63.5, -90, 47, 34, 2) -- x -87 to -40
		return venue, arcade, shell
	end

	local function count(root: any, class: string): number
		local n = 0
		for _, d in root:GetDescendants() do
			if d:IsA(class) then
				n += 1
			end
		end
		return n
	end

	t.test("ensure builds the annex into a venue that lacks it, and a second call adds nothing", function()
		local venue, arcade, shell = venueWith()
		local log = {}
		local added = Build.ensure(venue, fakeBuilders(log))
		t.check("it returned the counts", added ~= nil)
		t.equal("five stations", added.stations, 5)
		t.equal("three props", added.props, 3)
		t.check("the wall, the Jam fill and the Sky panel", added.wall and added.jamFill and added.skyPanel)
		t.deepEqual("in the layout's order", log, { "BasketToss_4", "BasketToss_5", "BasketToss_6", "SpellVolley_4", "SpellVolley_5" })
		local folder = arcade:FindFirstChild("WestAnnex")
		t.check("in Arcade/WestAnnex", folder ~= nil and folder:FindFirstChild("BasketToss_4") ~= nil and folder:FindFirstChild("SpellVolley_5") ~= nil)
		t.check(
			"with the benches and the bin",
			folder:FindFirstChild("Bench_1") ~= nil and folder:FindFirstChild("Bench_2") ~= nil and folder:FindFirstChild("Bin_1") ~= nil
		)
		for _, name in { "Wall_AnnexWest_1", "JamGapFill", "SkyDoorPanel" } do
			t.check(name .. " is in the shell", shell:FindFirstChild(name) ~= nil)
		end
		local before = #venue:GetDescendants()
		local again = Build.ensure(venue, fakeBuilders({}))
		t.equal("a second ensure adds no station", again.stations, 0)
		t.equal("...no prop", again.props, 0)
		t.check("...no wall, fill or panel", not again.wall and not again.jamFill and not again.skyPanel)
		t.equal("...and no instance at all", #venue:GetDescendants(), before)
	end)

	t.test("on a venue rebuilt from layout 3 the stations and the props share one Arcade/WestAnnex folder (W2 review M4)", function()
		local VenueV2 = t.load("src/server/VenueV2.luau")
		local root = VenueV2.build(roblox.Instance.new("Folder"), 0, false)
		local arcade = root:FindFirstChild("Arcade")
		local before = arcade:FindFirstChild("WestAnnex")
		t.check(
			"the rebuilt venue already holds the five stations in Arcade/WestAnnex",
			before ~= nil and before:FindFirstChild("BasketToss_4") ~= nil and before:FindFirstChild("SpellVolley_5") ~= nil
		)
		local added = Build.ensure(root, fakeBuilders({}))
		t.equal("it adds no station (they exist)", added.stations, 0)
		t.equal("...and the three props", added.props, 3)
		local folders = 0
		for _, c in arcade:GetChildren() do
			folders += if c.Name == "WestAnnex" then 1 else 0
		end
		t.equal("still one WestAnnex folder, so the budget row counts the stations and the props together", folders, 1)
		local folder = arcade:FindFirstChild("WestAnnex")
		t.check("the props are in it", folder:FindFirstChild("Bench_1") ~= nil and folder:FindFirstChild("Bin_1") ~= nil)
		local parts = 0
		for _, d in folder:GetDescendants() do
			parts += if d:IsA("BasePart") then 1 else 0
		end
		t.check(("its %d parts include the stations' (more than the props' alone)"):format(parts), parts > 14)
	end)

	t.test("AnnexWest is a solid wall that seals x -128 from z 6 to z -90", function()
		local venue, _, shell = venueWith()
		Build.ensure(venue, fakeBuilders({}))
		local wall = shell:FindFirstChild("Wall_AnnexWest_1")
		t.check("it collides", wall.CanCollide and wall.Anchored)
		t.equal("34 high", wall.Size.Y, 34)
		local p = wall.CFrame.Position
		t.check("centred at (-128, 17, -42)", math.abs(p.X + 128) < 1e-6 and math.abs(p.Y - 17) < 1e-6 and math.abs(p.Z + 42) < 1e-6)
		-- runs along z: the long side is 96 plus the squared corners
		t.check(
			"98 long along z, 2 across x",
			math.abs(math.max(wall.Size.X, wall.Size.Z) - 98) < 1e-6 and math.abs(math.min(wall.Size.X, wall.Size.Z) - 2) < 1e-6
		)
		local reach = wall.CFrame:Inverse() * roblox.Vector3.new(-128, 17, 6)
		t.check("its end reaches z 6 (the Food Court wall)", math.abs(reach.Z) <= 49 + 1e-6 and math.abs(reach.X) < 1e-6)
	end)

	t.test("the Jam gap fill fills the gap, only where there is one", function()
		local venue, _, shell = venueWith()
		Build.ensure(venue, fakeBuilders({}))
		local fill = shell:FindFirstChild("JamGapFill")
		t.check(
			"it stands in the gap at (-170, -90)",
			fill ~= nil and math.abs(fill.CFrame.Position.X + 170) < 1e-6 and math.abs(fill.CFrame.Position.Z + 90) < 1e-6
		)
		t.check("12 wide and a door high", fill.Size.X >= 12 and fill.Size.Y == Config.Venue.Heights.Door and fill.CanCollide)
		local venue2, _, shell2 = venueWith({ gapShut = true })
		local added = Build.ensure(venue2, fakeBuilders({}))
		t.check("a wall already there (a rebuilt venue) gets no fill", not added.jamFill and shell2:FindFirstChild("JamGapFill") == nil)
	end)

	t.test("the Sky door panel is plain, solid and 16 wide; the rink takes it away for good", function()
		local venue, _, shell = venueWith()
		Build.ensure(venue, fakeBuilders({}))
		local panel = shell:FindFirstChild("SkyDoorPanel")
		t.check("it collides", panel.CanCollide and panel.Anchored)
		t.check("at the opening (-95, -90)", math.abs(panel.CFrame.Position.X + 95) < 1e-6 and math.abs(panel.CFrame.Position.Z + 90) < 1e-6)
		t.check("16 wide or more, a door high", panel.Size.X >= 16 and panel.Size.Y >= Config.Venue.Heights.Door)
		t.equal("no GUI on it", count(panel, "GuiBase2d") + count(panel, "BillboardGui") + count(panel, "SurfaceGui"), 0)
		t.equal("no light", count(panel, "Light"), 0)
		panel:Destroy()
		venue:SetAttribute("SkyDoorOpen", true) -- what bumper-cars P3 sets when it opens the rink
		local added = Build.ensure(venue, fakeBuilders({}))
		t.check("an open Sky door is not panelled again", not added.skyPanel and shell:FindFirstChild("SkyDoorPanel") == nil)
	end)

	t.test("an annex that already stands is left alone, and a layout-less venue builds nothing", function()
		local venue, arcade = venueWith()
		local log = {}
		local existing = roblox.Instance.new("Model")
		existing.Name = "BasketToss_4"
		existing.Parent = arcade -- a station by that name anywhere in the venue counts
		Build.ensure(venue, fakeBuilders(log))
		t.equal("four stations were built, not five", #log, 4)
		local bare = roblox.Instance.new("Folder")
		t.equal("no Arcade folder: nothing", Build.ensure(bare, fakeBuilders({})), nil)
	end)

	t.test("the props stay inside the budget and carry no GUI or light", function()
		local venue, arcade = venueWith()
		Build.ensure(venue, fakeBuilders({}))
		local folder = arcade:FindFirstChild("WestAnnex")
		local parts = 0
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		t.check("a handful of parts (the five fake stations add none)", parts > 0 and parts <= 40)
		t.equal("no light", count(folder, "Light"), 0)
		t.equal("no SurfaceGui, so venue_guis is unchanged", count(folder, "SurfaceGui"), 0)
		local seats = 0
		for _, d in folder:GetDescendants() do
			if d:IsA("Seat") and d:GetAttribute("CouchSeat") then
				seats += 1
				t.check(d:GetFullName() .. " has a Sit prompt, never sits on touch", d:FindFirstChild("SitPrompt") ~= nil and d.CanTouch == false)
			end
		end
		t.equal("one seat on each bench", seats, 2)
	end)

	-- The removal switch --------------------------------------------------------------------------------------------------------
	t.test("the DJ and dancers are gone, code and switch (AC9, AC16)", function()
		-- W4 deleted DanceService and the client dance loop, so there is nothing to switch: no file in src names them, and no Config key is left
		for _, file in
			{
				"src/server/DanceService.luau",
				"src/client/DanceFloor.luau",
				"src/client/Dance.client.luau",
				"src/shared/DancePlan.luau",
				"src/shared/DanceMotion.luau",
			}
		do
			t.check(file .. " is deleted", not fs.isFile(file))
		end
		t.check("Config.Venue has no WestLounge key", Config.Venue.WestLounge == nil)
		local function walk(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					walk(path)
				elseif string.sub(name, -5) == "luau" then
					local source = fs.readFile(path)
					for _, word in
						{ "DanceService", "DancePlan", "DanceFloor", "DanceMotion", "LoungeMusic", "JamMusic", "WestLounge", "buildSkyClimb", "karaokeRoom" }
					do
						t.check(path .. " does not mention " .. word, string.find(source, word, 1, true) == nil)
					end
				end
			end
		end
		walk("src")
	end)

	t.test("Venue.ensure calls the annex build in the redesign branch, after the ball pit", function()
		local venue = fs.readFile("src/server/Venue.luau")
		local ball = string.find(venue, "BallPitBuild.ensure(venue)", 1, true)
		local annex = string.find(venue, "WestAnnexBuild.ensure(venue, Venue)", 1, true)
		local legacy = annex and string.find(venue, "Venue.replacePrizeWheel(lobby)", annex, true)
		t.check("both calls are there", ball ~= nil and annex ~= nil)
		t.check("the annex follows the ball pit", ball ~= nil and annex ~= nil and annex > ball)
		t.check("both are before the old layout's upgrades", annex ~= nil and legacy ~= nil and annex < legacy)
	end)

	-- The rehearsal's pure decisions -------------------------------------------------------------------------------------------
	t.test("the sealed probes lie west of the annex wall", function()
		t.equal("three probes", #Rehearsal.sealedProbes, 3)
		for _, p in Rehearsal.sealedProbes do
			t.check(p.name .. " is west of x -128", p.x < -128)
			t.check(p.name .. " is inside the venue's west part", p.z <= 34 and p.z >= -200)
		end
	end)

	t.test("old plate names are found whatever the case and spacing", function()
		t.deepEqual("none", Rehearsal.oldNameHits({ "SPORTS ANNEX", "FOOD COURT", "BACK HALL", "ANNEX" }), {})
		t.deepEqual(
			"three old names",
			Rehearsal.oldNameHits({ "SHOW LOUNGE", "jam  rooms", "Sky Climb", "SPORTS ANNEX" }),
			{ "SHOW LOUNGE", "jam  rooms", "Sky Climb" }
		)
		t.deepEqual("an empty venue has none", Rehearsal.oldNameHits({}), {})
	end)

	t.test("the Sky door row says what is wrong now the door is open (bumper-cars P3)", function()
		t.deepEqual("open and said so", Rehearsal.skyDoorProblems({ panel = false, attribute = true }), {})
		t.equal("a panel in the door", #Rehearsal.skyDoorProblems({ panel = true, attribute = true }), 1)
		t.equal("no attribute: a rebuild would panel it again", #Rehearsal.skyDoorProblems({ panel = false, attribute = nil }), 1)
		t.equal("both wrong", #Rehearsal.skyDoorProblems({ panel = true, attribute = false }), 2)
		t.equal("no venue", #Rehearsal.skyDoorProblems(nil), 1)
	end)

	t.test("the bounce row says what is wrong (AC4)", function()
		local good = { speed = 12, contactAt = 0.18, reversedAt = 0.3, maxSpeed = 14, upA = 1, upB = 0.99 }
		t.deepEqual("a clean head-on bounce", Rehearsal.bounceProblems(good, 26), {})
		local function with(k, v)
			local copy = table.clone(good)
			copy[k] = v
			return copy
		end
		t.equal("never reversed", #Rehearsal.bounceProblems(with("reversedAt", nil), 26), 1)
		t.equal("reversed too late", #Rehearsal.bounceProblems(with("reversedAt", 0.9), 26), 1)
		t.equal("tipped", #Rehearsal.bounceProblems(with("upA", 0.6), 26), 1)
		t.equal("too fast", #Rehearsal.bounceProblems(with("maxSpeed", 30), 26), 1)
		local frozen = Rehearsal.bounceProblems({
			speed = 12,
			contactAt = 0.18,
			endA = 12,
			endB = -12,
			movedA = 0,
			movedB = 0,
			relaunched = 1,
			noContact = "no cause found",
			maxSpeed = 12,
			upA = 1,
			upB = 1,
		}, 26)
		t.equal("cars that never moved: one problem", #frozen, 1)
		t.check(
			"...it says how far they got, that the launch was repeated and the cause",
			string.find(frozen[1], "moved 0.0 and 0.0", 1, true) ~= nil
				and string.find(frozen[1], "launch repeated 1x", 1, true) ~= nil
				and string.find(frozen[1], "no cause found", 1, true) ~= nil
		)
		t.equal("a launch that was repeated and then bounced is not a problem", #Rehearsal.bounceProblems(with("relaunched", 1), 26), 0)
		t.equal("the service refused", #Rehearsal.bounceProblems({ error = "bays 1 and 2 are not both wired and free" }, 26), 1)
		t.equal("no reading", #Rehearsal.bounceProblems(nil, 26), 1)
	end)

	t.test("the Sky panel row says what is wrong", function()
		local good = { found = true, collide = true, x = -95, z = -90, width = 16.2, height = 14, guis = 0 }
		t.deepEqual("a good panel", Rehearsal.skyPanelProblems(good), {})
		t.equal("absent", #Rehearsal.skyPanelProblems(nil), 1)
		local function with(k: string, v: any): any
			local c = table.clone(good)
			c[k] = v
			return c
		end
		t.equal("not solid", #Rehearsal.skyPanelProblems(with("collide", false)), 1)
		t.equal("off the opening", #Rehearsal.skyPanelProblems(with("x", -60)), 1)
		t.equal("too narrow", #Rehearsal.skyPanelProblems(with("width", 10)), 1)
		t.equal("too low", #Rehearsal.skyPanelProblems(with("height", 8)), 1)
		t.equal("a plate on it", #Rehearsal.skyPanelProblems(with("guis", 1)), 1)
	end)

	t.test("the contract walks to every extra target now that the rink's door is open (bumper-cars P3)", function()
		local json = readJson("contract.json")
		local entry = json.layouts["3"]
		local open, closed = Rehearsal.splitTargets(entry.extraWalkTargets)
		t.equal("four targets are walked to (the annex, the Sky door, the Back Hall, the rink's deck)", #open, 4)
		t.equal("none is expected shut", #closed, 0)
		local names = {}
		for _, w in open do
			names[w.name] = true
		end
		t.check("the Back Hall is walked to, through the Sky door", names["backHall@-132,-150"] == true)
		t.check("and so is the rink's deck", names["bumperDeck@-70,-126"] == true)
		local tags = entry.tags
		t.equal("six cars are tagged", tags.BumperCar and tags.BumperCar.count, 6)
		t.equal("six bays are tagged", tags.BumperBay and tags.BumperBay.count, 6)
		t.equal("the rink is no GameStation (64 annex-layout stations plus the 11 R-0073 cabinets)", tags.GameStation.count, 75)
		-- the old layout's entry has no such mark (its Back Hall is open)
		local _, shut2 = Rehearsal.splitTargets(json.layouts["2"].extraWalkTargets)
		t.equal("layout 2 expects nothing shut", #shut2, 0)
	end)

	t.test("the budgets keep the annex out of the Arcade's row and give it its own", function()
		local json = readJson("budgets.json")
		local byId = {}
		for _, b in json.budgets do
			byId[b.id] = b
		end
		t.check("arcade_parts excludes Arcade/WestAnnex", table.find(byId.arcade_parts.exclude, "Arcade/WestAnnex") ~= nil)
		t.check(
			"arcade_lights counts it (no exclusion: it has no light)",
			byId.arcade_lights.exclude == nil or table.find(byId.arcade_lights.exclude, "Arcade/WestAnnex") == nil
		)
		t.check("westannex_parts max 220", byId.westannex_parts.max == 220 and byId.westannex_parts.metric == "parts")
		t.check("westannex_lights max 2", byId.westannex_lights.max == 2 and byId.westannex_lights.metric == "lights")
		t.equal("both read Arcade/WestAnnex", byId.westannex_parts.path .. "|" .. byId.westannex_lights.path, "Arcade/WestAnnex|Arcade/WestAnnex")
		t.check(
			"each has a baseline inside its cap (the parts one is the code's count for the grey build until W3 measures)",
			byId.westannex_parts.baseline == 48 and byId.westannex_lights.baseline == 0
		)
	end)
end
