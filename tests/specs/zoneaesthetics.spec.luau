--!nonstrict
-- The venue's zone aesthetic map (docs/venue-aesthetic-map.md, src/shared/ZoneAesthetics.luau): every zone of the
-- redesign layout has exactly one sub-aesthetic, no unknown zones, every sign theme is one SignStyle knows, no zone is
-- cream (the cream theme is reserved; the Prize Hall is neon since Daniel's decision of 2026-11-02), the grade hints
-- agree with the layout, the palette tokens exist, and the doc's tables
-- agree with the data. Also checks that the agents and CLAUDE.md point at the map and at the design review lens.

local fs = require("@lune/fs")

local DOC = "docs/venue-aesthetic-map.md"
local LENS = "docs/design-review-lens.md"
local AGENT_DIR = ".claude/agents"

-- The rows of the first table after the heading that starts with `heading`: each row is a list of its cells (trimmed).
-- The header row is returned separately.
local function tableAfter(text: string, heading: string)
	local header, rows = nil, {}
	local inSection, started = false, false
	for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
		if string.sub(line, 1, 3) == "## " then
			if inSection and started then
				break
			end
			inSection = string.sub(line, 1, #heading) == heading
		elseif inSection and string.sub(line, 1, 1) == "|" then
			started = true
			local cells = {}
			for cell in string.gmatch(string.sub(line, 2), "([^|]*)|") do
				table.insert(cells, (string.gsub(cell, "^%s*(.-)%s*$", "%1")))
			end
			if not header then
				header = cells
			elseif not string.match(cells[1] or "", "^%-+$") then
				table.insert(rows, cells)
			end
		elseif inSection and started and line ~= "" then
			break
		end
	end
	return header, rows
end

local function unquote(cell: string): string
	return (string.gsub(cell, "`", ""))
end

return function(t)
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local layout = t.load("src/shared/VenueLayout.luau").get("redesign")
	local SignStyle = t.load("src/shared/SignStyle.luau")
	local VenuePalette = t.load("src/shared/VenuePalette.luau")

	local known = {}
	for _, theme in Zones.SignThemes do
		known[theme] = true
	end
	t.check("the known sign themes are neon and the reserved cream (SignStyle's names)", known.neon and known.cream and #Zones.SignThemes == 2)

	-- Zones ----------------------------------------------------------------------------------------------------------------
	local layoutZones = 0
	for name in layout.zones do
		layoutZones += 1
		t.check("zone " .. name .. " has a sub-aesthetic", Zones.Zones[name] ~= nil)
	end
	t.equal("the layout has 20 zones (the west annex made it 20)", layoutZones, 20)
	for name in Zones.Zones do
		t.check("the map has no unknown zone: " .. name, layout.zones[name] ~= nil)
	end

	-- The private aura rings wear the arena's look but are not a layout zone (docs/cards/aura-private-arena.md).
	t.check(
		"the aura rings are an off-venue look, not a layout zone",
		Zones.OffVenue.AuraRings ~= nil and layout.zones.AuraRings == nil and Zones.Zones.AuraRings == nil
	)
	t.equal("...in the arena's mogStage look", Zones.OffVenue.AuraRings.sub, "mogStage")
	t.check("...whose sub-aesthetic is defined", Zones.Subs[Zones.OffVenue.AuraRings.sub] ~= nil)

	local used = {}
	for name, z in Zones.Zones do
		local sub = Zones.Subs[z.sub]
		t.check(name .. " names a defined sub-aesthetic (" .. tostring(z.sub) .. ")", sub ~= nil)
		if sub then
			used[z.sub] = true
			t.check(name .. " has a sign theme that exists", known[sub.signTheme] == true)
			t.equal(name .. " signThemeFor agrees with its sub-aesthetic", Zones.signThemeFor(name), sub.signTheme)
		end
	end
	-- A room inside a zone (the bumper rink) has a look of its own but no zone of its own: its zone exists, its sub is defined
	-- and it grades like the zone it sits in.
	for name, room in Zones.Rooms do
		t.check("room " .. name .. " sits in a zone of the map", Zones.Zones[room.zone] ~= nil and layout.zones[room.zone] ~= nil)
		t.check("room " .. name .. " names a defined sub-aesthetic (" .. tostring(room.sub) .. ")", Zones.Subs[room.sub] ~= nil)
		t.check("room " .. name .. " is not also a zone", Zones.Zones[name] == nil and layout.zones[name] == nil)
		t.equal("room " .. name .. " wears its zone's grade", room.grade, Zones.gradeFor(room.zone))
		t.equal("subForRoom(" .. name .. ") agrees with the data", Zones.subForRoom(name), room.sub)
		used[room.sub] = true
	end
	t.equal("an unknown room has no sub-aesthetic", Zones.subForRoom("NoSuchRoom"), nil)
	t.equal(
		"the bumper rink is a Lime room in the Sky Climb zone",
		Zones.Rooms.BumperRink.zone .. "/" .. Zones.accentFor("SkyClimb") .. "/" .. Zones.Subs.bumperRink.accent,
		"SkyClimb/Lime/Lime"
	)
	t.equal("the bumper rink is neon and in the night family", Zones.Subs.bumperRink.signTheme .. "/" .. Zones.Subs.bumperRink.family, "neon/night")
	t.check(
		"the bumper rink never lists Cyan (a glow line only), cream or Gold",
		table.find(Zones.Subs.bumperRink.palette, "Cyan") == nil and table.find(Zones.Subs.bumperRink.palette, "Gold") == nil
	)
	for id in Zones.Subs do
		t.check("sub-aesthetic " .. id .. " is used by at least one zone or room", used[id] == true)
	end

	-- No zone is cream: the cream theme is reserved (docs/venue-aesthetic-map.md section 8, Daniel 2026-11-02).
	for name in Zones.Zones do
		t.equal(name .. " sign theme is neon (no zone is cream)", Zones.signThemeFor(name), "neon")
	end
	local creamSubs = 0
	for _, sub in Zones.Subs do
		if sub.signTheme == "cream" then
			creamSubs += 1
		end
	end
	t.equal("no sub-aesthetic is cream; the cream theme is reserved", creamSubs, 0)
	t.check("the reserved themes list names cream", table.find(Zones.ReservedThemes, "cream") ~= nil)
	t.equal("the Prize Hall is neon like the arcade", Zones.signThemeFor("PrizeHall"), "neon")
	t.equal("the Prize Hall is in the night family (dimmed to match the arcade)", Zones.infoFor("PrizeHall").family, "night")
	t.equal("the Prize Hall's grade is the dark-warm one", Zones.gradeFor("PrizeHall"), "darkWarm")
	t.check("the Prize Hall's identity is a warm neon (coral)", Zones.accentFor("PrizeHall") == "Coral" and Zones.infoFor("PrizeHall").warmth == "warm")
	t.equal("an unknown zone gets the arcade default, neon", Zones.signThemeFor("NoSuchZone"), "neon")

	-- The west annex (R-0026, AC6): the old lounge's east half is the Sports Court's look; the sealed west part and the Jam Rooms are plain.
	t.equal("AC6 WestAnnex wears the Sports Court's sub-aesthetic", Zones.subFor("WestAnnex"), "sportsCourt")
	t.equal("AC6 ...and its grade (cyan, the Sports Court's)", Zones.gradeFor("WestAnnex"), Zones.gradeFor("SportsCourt"))
	t.equal("AC6 ...so its identity colour is the Sports Court's Orange", Zones.accentFor("WestAnnex"), "Orange")
	t.equal("AC6 the sealed ShowLounge is a backHall", Zones.subFor("ShowLounge"), "backHall")
	t.equal("AC6 the sealed JamRooms is a backHall", Zones.subFor("JamRooms"), "backHall")
	t.check("AC6 showJam is retired: no sub-aesthetic and no zone uses it", Zones.Subs.showJam == nil and (function()
		for _, z in Zones.Zones do
			if z.sub == "showJam" then
				return false
			end
		end
		return true
	end)())
	t.equal(
		"fifteen sub-aesthetics are left",
		(function()
			local n = 0
			for _ in Zones.Subs do
				n += 1
			end
			return n
		end)(),
		15
	)

	-- SignStyle agrees (read only): its zone themes are the same names.
	for name in Zones.Zones do
		t.equal("SignStyle.themeFor(" .. name .. ") agrees with the map", SignStyle.themeFor(name), Zones.signThemeFor(name))
	end

	-- Grade hints agree with VenueLayout's grade list; the plaza has none of its own and stays like the Arcade.
	local grades = {}
	for _, g in layout.grades do
		grades[g.name] = g.grade
	end
	for name, z in Zones.Zones do
		local expected = grades[name] or grades.Arcade
		t.equal(name .. " grade hint matches VenueLayout", z.grade, expected)
	end

	-- Palette tokens ---------------------------------------------------------------------------------------------------------
	local tokens = {}
	for group, names in Zones.Tokens do
		for _, n in names do
			tokens[n] = true
			t.check(group .. " token " .. n .. " is a VenuePalette token", VenuePalette.color(n) ~= nil)
		end
	end
	for id, sub in Zones.Subs do
		t.check(id .. " has a name and a mood", sub.name ~= nil and sub.mood ~= nil)
		t.check(id .. " has a palette", #sub.palette >= 3)
		local inPalette = false
		for _, n in sub.palette do
			t.check(id .. " palette token " .. n .. " is known", tokens[n] == true)
			if n == sub.accent then
				inPalette = true
			end
		end
		t.check(id .. " identity colour " .. tostring(sub.accent) .. " is in its palette", inPalette)
		t.check(id .. " has a family", sub.family == "night" or sub.family == "daylight")
		t.check(id .. " has a warmth hint", sub.warmth == "warm" or sub.warmth == "neutral" or sub.warmth == "cool")
	end
	t.check(
		"the Gold token is never in a palette (tickets only)",
		(function()
			for _, sub in Zones.Subs do
				if table.find(sub.palette, "Gold") then
					return false
				end
			end
			return true
		end)()
	)

	-- The doc ----------------------------------------------------------------------------------------------------------------
	t.check(DOC .. " exists", fs.isFile(DOC))
	if fs.isFile(DOC) then
		local doc = fs.readFile(DOC)

		-- Section 4: the zone map table.
		local _, rows = tableAfter(doc, "## 4.")
		local docZones = {}
		local docCount = 0
		for _, cells in rows do
			local zone, sub = unquote(cells[1] or ""), unquote(cells[2] or "")
			if zone ~= "" then
				docCount += 1
				t.check("doc zone " .. zone .. " is in the data", Zones.Zones[zone] ~= nil)
				t.check("doc lists zone " .. zone .. " once", docZones[zone] == nil)
				docZones[zone] = sub
				if Zones.Zones[zone] then
					t.equal("doc sub-aesthetic for " .. zone .. " matches the data", sub, Zones.Zones[zone].sub)
				end
			end
		end
		t.equal("the doc's zone map has 20 rows", docCount, 20)
		for name in Zones.Zones do
			t.check("the doc maps zone " .. name, docZones[name] ~= nil)
		end

		-- Section 3: the sub-aesthetics table (id and sign theme).
		local header, subRows = tableAfter(doc, "## 3.")
		local idCol, themeCol
		for i, h in header or {} do
			if h == "Id" then
				idCol = i
			elseif h == "Sign theme" then
				themeCol = i
			end
		end
		t.check("the doc's sub-aesthetic table has Id and Sign theme columns", idCol ~= nil and themeCol ~= nil)
		if idCol and themeCol then
			local docSubs = 0
			for _, cells in subRows do
				local id = unquote(cells[idCol] or "")
				if id ~= "" then
					docSubs += 1
					local sub = Zones.Subs[id]
					t.check("doc sub-aesthetic " .. id .. " is in the data", sub ~= nil)
					if sub then
						t.equal("doc sign theme for " .. id, unquote(cells[themeCol] or ""):match("^%a+"), sub.signTheme)
					end
				end
			end
			local dataSubs = 0
			for _ in Zones.Subs do
				dataSubs += 1
			end
			t.equal("the doc and the data list the same number of sub-aesthetics", docSubs, dataSubs)
		end

		for _, word in { "ZoneAesthetics.luau", "## 5. Thresholds", "## 6. Do and don't", "## 7. Review checklist", "## 8. Open questions" } do
			t.check(DOC .. " has " .. word, doc:find(word, 1, true) ~= nil)
		end
		-- Daniel's answers of 2026-11-02 are recorded, the lobby question is marked unanswered, and no stale rule remains.
		t.check(DOC .. " records that the Prize Hall was dimmed to match the arcade", doc:find("dim the prize hall to match the arcade", 1, true) ~= nil)
		t.check(DOC .. " records that no other room gets cream", doc:find("no other room gets cream", 1, true) ~= nil)
		t.check(DOC .. " records the lobby answer (a bright mall at dusk)", doc:find("a bright mall at dusk, neon only on storefront frames", 1, true) ~= nil)
		t.check(DOC .. " records the photo corner answer (dimmed into the neon family)", doc:find("dim it into the same neon family", 1, true) ~= nil)
		t.check(DOC .. " has no unanswered question left", doc:find("Still unanswered", 1, true) == nil)
		for _, stale in { "`cream` only in the Prize Hall", "the only warm cream room", "outside the Prize Hall.", "Cream is a room, not a leak" } do
			t.check(DOC .. " no longer says " .. stale, doc:find(stale, 1, true) == nil)
		end
	end

	-- Pointers --------------------------------------------------------------------------------------------------------------
	local claude = fs.readFile("CLAUDE.md")
	t.check("CLAUDE.md points at the aesthetic map", claude:find("docs/venue-aesthetic-map.md", 1, true) ~= nil)
	t.check("CLAUDE.md points at the design review lens", claude:find(LENS, 1, true) ~= nil)
	t.check(LENS .. " exists", fs.isFile(LENS))
	t.check(LENS .. " points at the aesthetic map", fs.isFile(LENS) and fs.readFile(LENS):find("docs/venue-aesthetic-map.md", 1, true) ~= nil)
	for _, name in { "game-designer", "ui-designer", "ui-reviewer", "playtester", "code-reviewer" } do
		local text = fs.readFile(AGENT_DIR .. "/" .. name .. ".md")
		t.check(name .. " mentions the aesthetic map", text:find("docs/venue-aesthetic-map.md", 1, true) ~= nil)
	end
	for _, name in { "card-pipeline", "code-reviewer", "game-designer", "playtester", "ui-designer", "ui-reviewer" } do
		local text = fs.readFile(AGENT_DIR .. "/" .. name .. ".md")
		t.check(name .. " mentions the design review lens", text:find(LENS, 1, true) ~= nil)
	end
	local lessons = fs.readFile("docs/quality-lessons.md")
	t.check("quality-lessons.md has the zone aesthetic row", lessons:find("venue-aesthetic-map.md", 1, true) ~= nil)
end
