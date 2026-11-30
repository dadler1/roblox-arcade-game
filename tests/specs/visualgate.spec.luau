--!nonstrict
-- The visual release gate, page half (R-0055, VG3): scripts/visual-gate.py files captures and writes docs/releases/<label>/review.html.
-- It tests itself (`python scripts/visual-gate.py selftest`: a baseline and a second set with one moved button, the page's look list,
-- the embedded pictures, the contact sheet); this spec runs that and checks the docs carry the "run the gate before a publish" line.

local fs = require("@lune/fs")
local process = require("@lune/process")

local serde = require("@lune/serde")

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

-- Shot codes (R-0057): the table of docs/cards/gate-g1-shot-codes.md. Ids and codes never change; a new shot
-- gets the next free number in its group.
local GROUPS = { HUD = "H", Panels = "P", Games = "G", Venue = "V" }
local CODES = {
	H = { "hud-land", "hud-port", "hud-tab" },
	P = {
		"results-land",
		"results-tab",
		"wheel-menu-land",
		"wheel-reveal-land",
		"wheel-reveal-tab",
		"shop-land",
		"shop-port",
		"shop-tab",
		"goals-land",
	},
	G = { "board-land", "arcade-land", "arcade-port", "clash-land" },
	V = {
		"venue-lobby",
		"venue-arcade",
		"venue-raceway",
		"venue-prizehall",
		"venue-boardcafe",
		"venue-foodcourt",
		"venue-partyroom",
		"venue-videoalley",
	},
}

-- Every problem with the codes of a shot list; empty when each shot has its own code in its group.
local function codeProblems(shots): { string }
	local problems, holder = {}, {}
	for _, shot in shots do
		local letter = GROUPS[shot.group]
		if not letter then
			table.insert(problems, `{shot.id}: missing or unknown group`)
		end
		if type(shot.code) ~= "string" then
			table.insert(problems, `{shot.id}: missing code`)
			continue
		end
		if letter and not string.match(shot.code, `^{letter}[1-9]%d*$`) then
			table.insert(problems, `{shot.id}: code {shot.code} is not {letter} and a number`)
		end
		if holder[shot.code] then
			table.insert(problems, `{shot.id}: double code {shot.code}, also on {holder[shot.code]}`)
		end
		holder[shot.code] = shot.id
	end
	return problems
end

return function(t)
	t.tag("docs", "process")

	local doc = serde.decode("json", fs.readFile("tests/golden-shots.json"))

	t.test("each golden shot has a unique code and a group", function()
		t.check(table.concat(codeProblems(doc.shots), "; "), #codeProblems(doc.shots) == 0)
		local listed = {}
		for _, group in doc.groups do
			table.insert(listed, `{group.letter}={group.name}`)
		end
		t.check("the groups are listed in page order", table.concat(listed, " ") == "H=HUD P=Panels G=Games V=Venue")
	end)

	t.test("ids and codes match the card table", function()
		local byId = {}
		for _, shot in doc.shots do
			byId[shot.id] = shot.code
		end
		for letter, ids in CODES do
			for n, id in ids do
				t.check(`{id} keeps its id and has the code {letter}{n}`, byId[id] == letter .. n)
			end
		end
	end)

	t.test("the code check fails on a missing or double code", function()
		local good = { id = "a", code = "H1", group = "HUD" }
		t.check("a good list passes", #codeProblems({ good }) == 0)
		t.check("a missing code fails", #codeProblems({ good, { id = "b", group = "HUD" } }) == 1)
		t.check("a double code fails", #codeProblems({ good, { id = "b", code = "H1", group = "HUD" } }) == 1)
		t.check("a missing group fails", #codeProblems({ { id = "b", code = "H2" } }) == 1)
		t.check("a wrong letter fails", #codeProblems({ { id = "b", code = "P2", group = "HUD" } }) == 1)
	end)

	-- Venue cameras (R-0058): a fixed anchor in the shot's own room and a written reason (the zone hero and a prop that shows what to do).
	t.test("each venue camera has an anchor inside its zone and a reason", function()
		local VenueLayout = t.load("src/shared/VenueLayout.luau")
		local Layout = VenueLayout.get("redesign")
		local count = 0
		for _, shot in doc.shots do
			if shot.kind ~= "venue" then
				continue
			end
			count += 1
			local zone = Layout.zones[shot.zone]
			t.check(`{shot.id}: its zone is in the layout`, zone ~= nil)
			t.check(`{shot.id}: has a base, an eye and a look`, shot.base ~= nil and shot.eye ~= nil and shot.look ~= nil)
			if zone and shot.base then
				local x, z = shot.base[1] + shot.eye[1], shot.base[3] + shot.eye[3]
				t.check(`{shot.id}: the eye stands inside the zone`, VenueLayout.inPolygon(VenueLayout.toPolygon(zone), x, z))
				t.check(`{shot.id}: the base is on the zone's floor`, math.abs(shot.base[2] - VenueLayout.floorY(Layout, shot.zone)) < 0.01)
				for _, slot in Layout.stations do
					t.check(`{shot.id}: the eye is outside the station {slot.name}`, not VenueLayout.inPolygon(VenueLayout.slotCorners(Layout, slot), x, z))
				end
			end
			t.check(`{shot.id}: names its hero`, type(shot.hero) == "string" and #shot.hero > 0)
			t.check(`{shot.id}: names the prop that shows what to do`, type(shot.cue) == "string" and #shot.cue > 0)
		end
		t.check("there are 8 venue cameras", count == 8)
	end)

	t.check("scripts/visual-gate.py exists", fs.isFile("scripts/visual-gate.py"))
	t.test("visual-gate selftest passes", function()
		local ok, res = pcall(process.exec, "python", { "scripts/visual-gate.py", "selftest" })
		t.check("python ran the selftest", ok)
		if ok then
			t.check(
				"visual-gate selftest: " .. string.sub(res.stdout .. res.stderr, 1, 400),
				res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil
			)
		end
	end)
	for _, doc in { "docs/launch-checklist.md", "docs/workflow.md" } do
		t.check(
			doc .. " says to run the visual release gate before a publish",
			string.find(read(doc), "run the visual release gate and open the page", 1, true) ~= nil
		)
	end
	t.check("docs/releases/README.md exists", fs.isFile("docs/releases/README.md"))
end
