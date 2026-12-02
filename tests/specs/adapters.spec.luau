-- The L3 adapter files (tests/adapters): the contract, the budgets, the console allowlist and the rehearsal's
-- expectations must stay in step with the game's own data, or a rehearsal would pass against a stale
-- promise. Nothing here needs Studio.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Audit = require("../../tools/rbxtest/studio/audit")
local Console = require("../../tools/rbxtest/studio/console")
local Rehearsal = require("../adapters/rehearsal")

local ADAPTERS = "tests/adapters"

local function readJson(name: string): any
	return serde.decode("json", fs.readFile(ADAPTERS .. "/" .. name))
end

return function(t)
	t.tag("meta", "L3")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Regulars = t.load("src/shared/Regulars.luau")

	-- contract.json against VenueLayout ---------------------------------------------------------------------------
	t.test("contract.json matches the redesign layout", function()
		local contract = readJson("contract.json")
		local layout = VenueLayout.get("redesign")
		local entry = contract.layouts[tostring(layout.version)]
		t.check("the contract has an entry for the layout's version", entry ~= nil)
		if not entry then
			return
		end
		t.equal("the root", entry.root, "Venue")
		t.equal("the version attribute", entry.attributes.LayoutVersion, layout.version)
		t.equal("the version attribute name is the one the game writes", contract.versionAttribute, "LayoutVersion")

		local groups = {}
		for _, slot in layout.stations do
			groups[slot.gameType] = (groups[slot.gameType] or 0) + 1
		end
		local tag = entry.tags[Config.Venue.StationTag]
		t.check("the station tag is listed", tag ~= nil)
		-- R-0073: the venue puts a cabinet in each reserved slot of these games (a slot of ShuffleSlide holds the Snack Tray table).
		local builtReserved = { MoleMallet = "MoleMallet", BottleSplash = "BottleSplash", TowerStack = "TowerStack", ShuffleSlide = "SnackTray" }
		local built = 0
		for _, slot in layout.reserved or {} do
			local built_type = builtReserved[slot.gameType]
			if built_type and layout.version >= 3 then
				groups[built_type] = (groups[built_type] or 0) + 1
				built += 1
			end
		end
		t.equal("the station count is the layout's stations plus the built reserved slots", tag.count, #layout.stations + built)
		t.equal("grouped by game type", tag.groupBy, "GameType")
		t.deepEqual("stations per game type are the layout's", tag.groups, groups)
		for gameType in tag.groups do
			t.check(gameType .. " is a game with a seat count", Config.SeatsRequired[gameType] ~= nil)
		end
		t.equal("one wheel", entry.tags[Config.Venue.WheelTag].count, 1)
		t.equal("one challenge pad", entry.tags[Config.Venue.ChallengePadTag].count, 1)

		-- Every required name, once, in the layout's own order (zones, stations, reserved slots, arena hooks, spawn).
		local required = VenueBlockout.requiredPaths(layout, false)
		t.deepEqual("the paths are the blockout's required names", entry.paths, required)
		local seen = {}
		for _, path in entry.paths do
			t.check("path listed once: " .. path, not seen[path])
			seen[path] = true
		end
		t.check("the spawn is a required name", seen["Lobby/Spawn"])
		t.check(
			"the arena hooks are required names",
			seen["Arcade/MogArena/Stage"] and seen["Arcade/MogArena/ChallengePad"] and seen["Arcade/MogArena/CameraSpots"]
		)
		for _, slot in layout.stations do
			t.check("station listed: " .. slot.name, seen[VenueBlockout.slotFolder(slot) .. "/" .. slot.name])
		end

		-- The doors and alcove ends the reachability audit walks to: the layout's `doors` then `roomEnds`,
		-- named by their position, standing height = the floor of the room they are in + the root height.
		local ROOT_HEIGHT = 3
		local walkTargets = entry.walkTargets or {}
		t.equal("one walk target per door and alcove end", #walkTargets, #layout.doors + #layout.roomEnds)
		local function floorAt(x, z)
			local floor = 0
			for zone, shape in layout.zones do
				if zone ~= "Arcade" and VenueLayout.insideShape(shape, x, z) then
					floor = math.max(floor, VenueLayout.floorY(layout, zone))
				end
			end
			return floor
		end
		local function expectTarget(index, kind, point)
			local w = walkTargets[index]
			t.check(("%s %d is listed"):format(kind, index), w ~= nil)
			if not w then
				return
			end
			t.equal(kind .. " name", w.name, ("%s@%s,%s"):format(kind, point[1], point[2]))
			t.equal(w.name .. " x", w.x, point[1])
			t.equal(w.name .. " z", w.z, point[2])
			t.equal(w.name .. " standing height", w.y, floorAt(point[1], point[2]) + ROOT_HEIGHT)
			t.check(w.name .. " has a reach radius under the narrowest doorway", type(w.radius) == "number" and w.radius > 0 and w.radius <= 6)
		end
		for i, door in layout.doors do
			expectTarget(i, "door", door)
		end
		for i, spot in layout.roomEnds do
			expectTarget(#layout.doors + i, "roomEnd", spot)
		end

		-- VR7, R-0026: the extra targets stand where the plan says, on the floor they name: the annex's middle and the annex side of the Sky door
		-- (remove-west-wing-annex, AC2; the DJ stage went with the lounge), the Back Hall (behind the Sky door, open since bumper-cars P3) and the
		-- bumper rink's boarding deck
		local extra = entry.extraWalkTargets or {}
		t.equal(
			"four extra walk targets (the perch is not one: the pathfinder cannot plan a jumping climb, so a scripted character climbed it; that script went with the tower, R-0026 W4)",
			#extra,
			4
		)
		local expected = {
			{ "annex@-96,-40", -96, -40, ROOT_HEIGHT, "WestAnnex" },
			{ "skyDoorSide@-95,-84", -95, -84, ROOT_HEIGHT, "WestAnnex" },
			{ "backHall@-132,-150", -132, -150, ROOT_HEIGHT, "BackHall" },
			{ "bumperDeck@-70,-126", -70, -126, ROOT_HEIGHT, "SkyClimb" },
		}
		for i, e in expected do
			local w = extra[i]
			t.check(e[1] .. " is listed", w ~= nil)
			if w then
				t.equal(e[1] .. " name", w.name, e[1])
				t.check(e[1] .. " is where the plan puts it", w.x == e[2] and w.z == e[3] and w.y == e[4])
				t.check(e[1] .. " is inside " .. e[5], VenueLayout.insideShape(layout.zones[e[5]], w.x, w.z))
				t.check(e[1] .. " has a reach radius", type(w.radius) == "number" and w.radius > 0 and w.radius <= 6)
			end
		end

		-- A door sits in a wall on purpose (the gate cuts the opening); an alcove end must not touch a wall.
		-- A target inside a wall would fail the audit for the wrong reason, or pass it through a ring point.
		local function wallDistance(point)
			local best = math.huge
			for _, wall in layout.walls do
				for i = 1, #wall.points - 1 do
					best = math.min(best, VenueLayout.distanceToBoundary({ wall.points[i], wall.points[i + 1] }, point[1], point[2]))
				end
			end
			return best
		end
		for _, door in layout.doors do
			local gate
			for name, g in layout.gates do
				if math.abs(g.x - door[1]) < 1 and math.abs(g.z - door[2]) < 1 then
					gate = name
				end
			end
			t.check(("door %d,%d is the centre of a gate"):format(door[1], door[2]), gate ~= nil)
		end
		for _, spot in layout.roomEnds do
			t.check(("alcove end %d,%d is at least 6 studs from every wall"):format(spot[1], spot[2]), wallDistance(spot) >= 6)
		end
	end)

	-- budgets.json -------------------------------------------------------------------------------------------------------
	t.test("budgets.json carries the redesign's budgets", function()
		local budgets = readJson("budgets.json")
		t.equal("format", budgets.format, "rbxtest-budgets-1")
		local byId = {}
		for _, b in budgets.budgets do
			t.check("budget id is unique: " .. b.id, byId[b.id] == nil)
			byId[b.id] = b
			t.check(
				b.id .. " has a known metric",
				b.metric == "parts" or b.metric == "lights" or b.metric == "guis" or b.metric == "triangles" or b.metric == "meshTriangles"
			)
			t.check(b.id .. " has a limit", type(b.max) == "number" and b.max > 0)
			t.check(b.id .. " has a path", type(b.path) == "string")
		end
		-- The numbers of docs/arcade-redesign.md section 5.
		t.equal("Arcade parts without the arena (R-0063 raised it for the room props, R-0074 slice C for the claws)", byId.arcade_parts.max, 2540)
		t.deepEqual(
			"...the arena, the pad insets and the west annex (its own row) are excluded",
			byId.arcade_parts.exclude,
			{ "Arcade/MogArena", "Arcade/PadInsets", "Arcade/WestAnnex" }
		)
		t.equal("the west annex has its own parts row", byId.westannex_parts.path, "Arcade/WestAnnex")
		t.equal("...capped at 220", byId.westannex_parts.max, 220)
		local WestAnnexPlan = t.load("src/shared/WestAnnexPlan.luau")
		t.check(
			"...whose baseline holds at least the planned props (the folder holds props as well as stations)",
			byId.westannex_parts.baseline >= #WestAnnexPlan.Props and byId.westannex_parts.baseline <= byId.westannex_parts.max
		)
		t.check("...and the folder name is the plan's", byId.westannex_parts.path == "Arcade/" .. WestAnnexPlan.Folder)
		t.equal("...and its own lights row", byId.westannex_lights.path, "Arcade/WestAnnex")
		t.equal("...capped at 2", byId.westannex_lights.max, 2)
		t.equal("the 28 reserved pads' lit insets have their own row", byId.padinsets_parts.path, "Arcade/PadInsets")
		t.equal("...capped at 30", byId.padinsets_parts.max, 30)
		t.equal("Arcade lights (R-0063: 12 in two rooms; R-0073: 11 co-op cabinets)", byId.arcade_lights.max, 40)
		t.equal("SurfaceGuis venue-wide (R-0073 cabinets)", byId.venue_guis.max, 125)
		t.equal("venue parts (R-0063 raised it for the board pieces and props)", byId.venue_parts.max, 5908)
		t.equal("arena parts", byId.arena_parts.max, 500)
		t.equal("arena lights", byId.arena_lights.max, 12)
		t.equal("the crowd is its own budget, as in Config", byId.crowd_parts.max, Config.ArenaCrowd.Budget)
		t.deepEqual("the arena budget leaves the crowd out", byId.arena_parts.exclude, { "Arcade/MogArena/Fans" })
		-- The triangle rows of the mesh plan (docs/mesh-replacement-plan.md 4a): the streamed-in cap is 250,000, and a row that
		-- misses its target says so in its limit; a view row has a point and a radius.
		for _, id in { "streamed_spawn_r96", "streamed_spawn_r160", "streamed_plaza_r96", "streamed_arenamouth_r96" } do
			local b = byId[id]
			t.check(id .. " is a view row", b ~= nil and #b.around == 3 and b.radius > 0 and b.metric == "meshTriangles")
			t.check(id .. " never allows more than 300,000", b ~= nil and b.max <= 300000)
		end
		t.equal("the spawn view meets the cap", byId.streamed_spawn_r160.max, 250000)
		t.equal("the plaza view meets the cap", byId.streamed_plaza_r96.max, 250000)
		t.check(
			"the placed total stays under a ratchet (1,100,000 since the floor pass: 13 pockets added about 65,000 on 1,035,000, which VR7's 15 batch 3 templates had set)",
			byId.venue_triangles.max <= 1100000
		)
		for _, id in { "streamed_showlounge_r160", "streamed_jamroom_r160", "streamed_skyfloor_r160", "streamed_backhall_r160" } do
			local b = byId[id]
			t.check(
				id .. " is a view row that meets the cap",
				b ~= nil and #b.around == 3 and b.radius == 160 and b.metric == "meshTriangles" and b.max == 250000
			)
			t.check(id .. " is inside its baseline", b ~= nil and b.baseline <= b.max)
		end
		t.check("the tolerance is a fraction", budgets.tolerance >= 0 and budgets.tolerance < 1)
		t.check("so is the baseline tolerance", budgets.baselineTolerance >= 0 and budgets.baselineTolerance < 1)
		for _, b in budgets.budgets do
			t.check(b.id .. " has a baseline within its limit", b.baseline ~= nil and b.baseline <= b.max)
		end
	end)

	t.test("the rehearsal drops the arena budget rows while the arena is off", function()
		local budgets = readJson("budgets.json")
		local function ids(spec: any): { string }
			local out = {}
			for _, b in spec.budgets do
				table.insert(out, b.id)
			end
			return out
		end
		local all = ids(budgets)
		local kept = {}
		for _, id in all do
			if id ~= "arena_parts" and id ~= "arena_lights" and id ~= "crowd_parts" then
				table.insert(kept, id)
			end
		end
		t.equal("three rows are rooted in the arena", #all - #kept, 3)
		t.deepEqual("arena off: only those rows go", ids(Rehearsal.budgetsWithoutArena(budgets, true)), kept)
		t.deepEqual("...and the file's own list stays whole", ids(budgets), all)
		t.deepEqual("arena on: every row is measured", ids(Rehearsal.budgetsWithoutArena(budgets, false)), all)
	end)

	-- console-allowlist.json -------------------------------------------------------------------------------------------------
	t.test("the console allowlist documents every entry", function()
		local allow = readJson("console-allowlist.json")
		t.deepEqual("no rule is without a pattern or a reason", Console.validate(allow), {})
		local byPattern = {}
		for _, rule in allow do
			byPattern[rule.pattern] = rule
		end
		t.check("the Rojo plugin's asset noise is listed", byPattern["203785492"] ~= nil)
		t.check("the missing asset is listed", byPattern["81504106"] ~= nil)
		local layoutWarning = byPattern["the saved venue is layout 1 but this build expects layout 2"]
		local cutOff = byPattern["aisle corners are cut off and were dropped"]
		t.check(
			"the layout warning is allowed before the cutover only",
			layoutWarning ~= nil and table.find(layoutWarning.phases, "boot") ~= nil and #layoutWarning.phases == 1
		)
		t.check("the cut-off warning is allowed before the cutover only", cutOff ~= nil and table.find(cutOff.phases, "boot") ~= nil and #cutOff.phases == 1)
		-- The warning texts are the game's own: a reworded warning would silently stop being matched.
		local venue = fs.readFile("src/server/Venue.luau")
		t.check("Venue still warns with the allowlisted words", venue:find("is layout %s but this build expects layout", 1, true) ~= nil)
		local regular = fs.readFile("src/server/RegularService.luau")
		t.check("RegularService still warns with the allowlisted words", regular:find("aisle corners are cut off and were dropped", 1, true) ~= nil)
		-- The CandyUfo texture warning of a first load (batch 322 finding 4) is allowed, and only that asset's, only as a Warning.
		local line = "ContentId: rbxassetid://128534018977593 failed due to: Asset content representation is being generated"
		local ufo = Console.classify({ { kind = "Warning", phase = "run", message = line } }, allow)
		t.equal("the CandyUfo first-load warning is allowed", #ufo.unlisted, 0)
		local other = Console.classify({ { kind = "Warning", phase = "run", message = line:gsub("128534018977593", "1") } }, allow)
		t.equal("another asset's warning is not", #other.unlisted, 1)
		local asError = Console.classify({ { kind = "Error", phase = "run", message = line } }, allow)
		t.equal("the same text as an Error is not", #asError.unlisted, 1)
		-- The Studio assistant's camera-type warning (fix-wave-verify finding 5) is allowed as a Warning only, and only that wording.
		local cam = "[Roblox][sabuiltin_Assistant.ExecuteLuauActions] The execute_luau changed camera type. Resetting from Custom back to Scriptable"
		local camWarn = Console.classify({ { kind = "Warning", phase = "run", message = cam } }, allow)
		t.equal("the Studio assistant's camera-type warning is allowed", #camWarn.unlisted, 0)
		local camError = Console.classify({ { kind = "Error", phase = "run", message = cam } }, allow)
		t.equal("the same text as an Error is not", #camError.unlisted, 1)
		local camOther = Console.classify({ { kind = "Warning", phase = "run", message = "The camera type changed to Fixed" } }, allow)
		t.equal("a different camera warning is not", #camOther.unlisted, 1)
	end)

	-- rehearsal.luau -------------------------------------------------------------------------------------------------------------
	t.test("the rehearsal's phases and expectations", function()
		local datamodels = { Edit = true, Server = true, Client = true }
		local count = 0
		for id, phase in Rehearsal.phases do
			count += 1
			t.check(id .. " runs in a known datamodel", datamodels[phase.datamodel] == true)
			t.check(id .. " has a function", type(phase.run) == "function")
		end
		t.check("the rehearsal has its phases", count >= 13)

		local expect = Rehearsal.expect
		t.equal("the number of regulars is the data's: the named ones and the extras", expect.regulars, #Regulars.List + #Regulars.Extras)
		t.equal("...of which the named ones", expect.regularsNamed, #Regulars.List)
		local wheelIds = {}
		for _, wheel in Config.Wheels do
			table.insert(wheelIds, wheel.id)
		end
		t.deepEqual("the wheels spun are the configured wheels", expect.wheelIds, wheelIds)
		local solo = {}
		for gameType, seats in Config.SeatsRequired do
			if seats == 1 then
				solo[gameType] = true
			end
		end
		t.deepEqual("the solo game types are the configured one-seat games", expect.soloTypes, solo)
		t.check("the first hint is a game the first steps guide to", table.find(Config.FirstSteps.Games, expect.firstHintType) ~= nil)
		local hallTint = Config.ArcadeLook.RoomTints.PrizeHall
		t.check("the arcade look is inside the loop limit", Config.ArcadeLook.Brightness <= expect.loopBrightnessMax)
		t.check("the Prize Hall is dark too: inside the same limit", hallTint.Brightness <= expect.loopBrightnessMax)
		t.check(
			"the Prize Hall's brightness matches the arcade's within the rehearsal's tolerance",
			math.abs(hallTint.Brightness - Config.ArcadeLook.Brightness) <= expect.hallBrightnessTolerance
		)
		local function redMinusBlue(c)
			return c.R - c.B
		end
		t.check(
			"the Prize Hall's tint is warmer than the arcade's by what the rehearsal expects",
			redMinusBlue(hallTint.Ambient) - redMinusBlue(Config.ArcadeLook.Ambient) >= expect.hallWarmerBy
		)
		t.check(
			"the Prize Hall's ambient is dark",
			0.2126 * hallTint.Ambient.R + 0.7152 * hallTint.Ambient.G + 0.0722 * hallTint.Ambient.B <= expect.hallAmbientMaxLuminance
		)
		t.equal("the claw prompt text is the venue's (R-0074)", expect.wheelPrompt, "Play / Prize Claws")
	end)

	-- A phase document as a real run posted it ----------------------------------------------------------------------
	t.test("fixtures/world-phase.json is a real phase document and still adds up", function()
		local doc = readJson("fixtures/world-phase.json")
		t.equal("format", doc.format, "rbxtest-phase-1")
		t.deepEqual("meta", { doc.phase, doc.datamodel }, { "world", "Server" })
		local summary = Audit.summarize(doc.results)
		t.deepEqual(
			"the summary is the rows'",
			{ summary.total, summary.passed, summary.failed },
			{ doc.summary.total, doc.summary.passed, doc.summary.failed }
		)
		for _, row in doc.results do
			t.check(
				row.id .. " has the row fields",
				type(row.id) == "string" and type(row.ok) == "boolean" and type(row.detail) == "string" and type(row.numbers) == "table"
			)
		end
		local expectedPhase = Rehearsal.phases[doc.phase]
		t.check("its phase exists in the rehearsal", expectedPhase ~= nil and expectedPhase.datamodel == doc.datamodel)
	end)

	-- The skills name every phase ---------------------------------------------------------------------------------------------------
	t.test("the agent skill names every phase and the receiver line", function()
		local skill = fs.readFile(".claude/skills/studio-rehearsal/SKILL.md")
		for id in Rehearsal.phases do
			t.check("the project skill mentions the phase " .. id, skill:find(id, 1, true) ~= nil)
		end
		t.check("the project skill takes the Studio lock", skill:find("studio-lock.py acquire", 1, true) ~= nil)
		t.check("the project skill restores the Config", skill:find("restore", 1, true) ~= nil and skill:find("Layout", 1, true) ~= nil)
		t.check("the project skill starts the receiver", skill:find("report-receiver.py", 1, true) ~= nil)
		t.check("the kit skill exists", fs.isFile("tools/rbxtest/skills/studio-rehearsal/SKILL.md"))
		local kitSkill = fs.readFile("tools/rbxtest/skills/studio-rehearsal/SKILL.md")
		t.check("the kit skill names the hazards", kitSkill:find("never require", 1, true) ~= nil and kitSkill:find("Studio user at a time", 1, true) ~= nil)
		local frontmatter = skill:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-") or ""
		t.check("the project skill has a name", frontmatter:find("name: studio%-rehearsal") ~= nil)
		t.check("the project skill has a description", frontmatter:find("description:", 1, true) ~= nil)
	end)

	-- The reports folder ---------------------------------------------------------------------------------------------------------------
	t.test("reports/ is kept and its contents are ignored", function()
		t.check("reports/.gitkeep exists", fs.isFile("reports/.gitkeep"))
		local ignore = fs.readFile(".gitignore")
		t.check("run reports are git-ignored", ignore:find("reports/*", 1, true) ~= nil and ignore:find("!reports/.gitkeep", 1, true) ~= nil)
	end)
end
