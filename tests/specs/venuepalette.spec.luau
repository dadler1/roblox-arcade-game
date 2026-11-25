-- The one palette of the venue and the UI (src/shared/VenuePalette.luau, docs/venue-palette.md; Daniel, 2026-11-02:
-- "a more consistent color palette ... the cyan has a really ugly contrast from the rest of the venue"). Checks:
--   (a) the palette's tokens: every one has a role, large-surface tokens are dark or soft and never cyan/teal, text and
--       neon pass contrast on the surfaces they sit on, the Floors/Surfaces/ZoneAccents/GameColors/UI tables name
--       tokens of the right role, and docs/venue-palette.md lists every token with its real hex;
--   (b) the venue plan and dress source files hold no raw colour constructors (the colour is a palette token) except
--       the documented exceptions, and the glow token (Cyan) never meets a surface material;
--   (c) the UI (UI.luau, Config.UIKit and the other client files) is built from palette tokens, with a ratchet for the
--       few raw colours the screens still hold (the UI/UX session retires them), and the zone aesthetic map names
--       palette tokens only.
-- A new colour goes into VenuePalette and the doc first; to allow a raw colour somewhere, mark the line
-- `-- palette-exempt: <reason>` or wrap a block in `-- palette-exempt-begin: <reason>` / `-- palette-exempt-end`.

local fs = require("@lune/fs")

local DOC = "docs/venue-palette.md"

-- Files whose colours are all palette tokens: the venue's plan and dress code and the UI's token file.
local TOKEN_ONLY = {
	"src/shared/VenueBlockout.luau",
	"src/shared/ArcadeDressPlan.luau",
	"src/shared/ArcadeSignPlan.luau",
	"src/shared/ArenaKitPlan.luau",
	"src/shared/LobbyPlan.luau",
	"src/shared/WestWingPlan.luau",
	"src/shared/SkyClimbPlan.luau",
	"src/shared/PrizeHallPlan.luau",
	"src/shared/SurfacePlan.luau",
	"src/shared/FurniturePlan.luau",
	"src/shared/SignStyle.luau", -- (its measured mesh sign-area colours are inside palette-exempt markers)
	"src/shared/ZoneAesthetics.luau",
	"src/shared/VenueStyle.luau",
	"src/server/VenueV2.luau",
	"src/server/VenueKit.luau",
	"src/server/ArcadeDress.luau",
	"src/server/ArenaDress.luau",
	"src/server/LobbyDress.luau",
	"src/server/WestWingDress.luau",
	"src/server/PrizeHallDress.luau",
	"src/server/SurfaceDress.luau",
	"src/server/FurnitureDress.luau",
	"src/server/QuestBoardBuild.luau",
	"src/server/SignPlate.luau",
	"src/shared/AttractPlan.luau",
	"src/shared/MirrorPlan.luau",
	"src/shared/ShaftPlan.luau",
	"src/client/UI.luau",
	"src/shared/Regulars.luau", -- the NPC outfits are tokens (card arcade-life-crowd)
	"src/shared/NpcLooks.luau", -- (its skin tones are inside palette-exempt markers)
}
-- NOT listed, on purpose: src/server/Venue.luau is the LIVE venue's builder (about 200 hand-picked colours of the old
-- venue, retired at the VR9 cutover; the staged venue recolours every part it reuses, and the few pieces it keeps (the
-- wheel, the loop LEDs) already use palette tokens). src/client/Games/*.luau keep their own art colours in a local
-- COLORS table, as hangout-ui-style allows.

-- The raw colour constructors the client screens may still hold (a ratchet: the count may go down, never up). The UI/UX
-- session moved the last ones onto tokens on 2026-11-02, so the table is empty: any client file (not Games/) must have none.
local CLIENT_RATCHET = {}

local function lines(source: string): { string }
	local out = {}
	for line in string.gmatch(source .. "\n", "([^\n]*)\n") do
		table.insert(out, (string.gsub(line, "\r$", "")))
	end
	return out
end

-- A raw colour constructor on a line: Color3.fromRGB(...), Color3.new(a, b, c) or Color3.fromHSV(...). An empty
-- Color3.new() (black, for hidden parts) is not a colour choice.
local function rawColor(line: string): boolean
	local code = string.gsub(line, "%-%-.*$", "")
	if string.find(code, "Color3%.fromRGB%(") or string.find(code, "Color3%.fromHSV%(") or string.find(code, "Color3%.fromHex%(") then
		return true
	end
	local args = string.match(code, "Color3%.new%(([^)]*)%)")
	return args ~= nil and string.match(args, "%S") ~= nil
end

-- The raw-colour lines of a file, leaving out the exempt ones.
local function rawLines(source: string): { number }
	local found = {}
	local exempt = false
	for i, line in lines(source) do
		if string.find(line, "palette-exempt-begin", 1, true) then
			exempt = true
		elseif string.find(line, "palette-exempt-end", 1, true) then
			exempt = false
		elseif not exempt and not string.find(line, "palette-exempt:", 1, true) and rawColor(line) then
			table.insert(found, i)
		end
	end
	return found
end

local function hsv(c: Color3): (number, number, number)
	local r, g, b = c.R, c.G, c.B
	local max, min = math.max(r, g, b), math.min(r, g, b)
	local d = max - min
	local h = 0
	if d > 0 then
		if max == r then
			h = ((g - b) / d) % 6
		elseif max == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
	end
	return h * 60, if max == 0 then 0 else d / max, max
end

return function(t)
	t.tag("venue")
	local P = t.load("src/shared/VenuePalette.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")

	-- (a) The tokens -----------------------------------------------------------------------------------------------------------
	local roleSet = {}
	for _, role in P.Roles do
		roleSet[role] = true
	end
	t.check("the palette is compact (at most 40 tokens)", #P.order <= 40)
	for _, name in P.order do
		local role = P.roleOf(name)
		t.check(name .. " has a known role (" .. tostring(role) .. ")", role ~= nil and roleSet[role] == true)
		t.check(name .. " is a colour", typeof(P[name]) == "Color3")
	end
	local cyanTokens = {}
	for _, name in P.order do
		local h, s, v = hsv(P[name])
		if h >= 160 and h <= 215 and s > 0.35 and v > 0.5 then
			table.insert(cyanTokens, name)
			t.equal(name .. " is cyan or teal, so its role is glow", P.roleOf(name), "glow")
		end
	end
	t.equal("exactly one cyan or teal token exists (Cyan), so two blues never fight", table.concat(cyanTokens, ","), "Cyan")

	-- Large-surface tokens: base darks and soft surfaces, never a saturated cyan/teal, and the dark ones stay dark.
	for _, name in P.order do
		local role = P.roleOf(name)
		local c = P[name]
		if role == "base" then
			t.check(name .. " (base) is dark (luminance " .. string.format("%.3f", P.luminance(c)) .. " <= 0.12)", P.luminance(c) <= 0.12)
		elseif role == "surface" then
			local h, s = hsv(c)
			t.check(name .. " (surface) is not cyan or teal", not (h >= 160 and h <= 215 and s > 0.25))
		end
	end

	-- Contrast: text, neon and the UI on the surfaces they sit on.
	local plate = P.Ink -- the neon sign plate and the world's darkest board
	for _, name in P.order do
		local role = P.roleOf(name)
		if role == "neon" or role == "identity" or role == "glow" or role == "ticket" then
			t.check(name .. " reads as lettering on the sign plate (>= 4.5)", P.contrast(P[name], plate) >= 4.5)
		end
	end
	local panel, panelLight = P[P.UI.Panel], P[P.UI.PanelLight]
	t.check("UI text on the panel passes (>= 4.5)", P.contrast(P[P.UI.Text], panel) >= 4.5)
	t.check("UI text on a card passes (>= 4.5)", P.contrast(P[P.UI.Text], panelLight) >= 4.5)
	t.check("muted UI text on the panel passes (>= 4.5)", P.contrast(P[P.UI.Muted], panel) >= 4.5)
	t.check("muted UI text on a card passes (>= 3)", P.contrast(P[P.UI.Muted], panelLight) >= 3)
	t.check("text on the primary button passes (>= 4.5)", P.contrast(P[P.UI.OnPrimary], P[P.UI.Primary]) >= 4.5)
	t.check("text on a gold button passes (>= 4.5)", P.contrast(P[P.UI.OnPrimary], P.Gold) >= 4.5)
	t.check("the panel border shows against the panel (>= 1.5)", P.contrast(P[P.UI.Border], panel) >= 1.5)
	t.check("the card is distinct from the panel (>= 1.1)", P.contrast(panelLight, panel) >= 1.1)
	t.check("white text on a count badge passes (>= 4.5)", P.contrast(P.Semantic.Badge, P.Pearl) >= 4.5)
	t.check("dark text on a good background passes (>= 4.5)", P.contrast(P.Semantic.OnGood, P.Semantic.Good) >= 4.5)
	for _, name in { "Good", "Bad", "Common", "Rare", "Epic", "Legendary", "SideRed", "SideBlue" } do
		t.check("semantic " .. name .. " shows on the UI panel (>= 3)", P.contrast(P.Semantic[name], panel) >= 3)
	end
	t.check(
		"the semantic group never paints a world surface (no token is also a Semantic key)",
		(function()
			for key in P.Semantic do
				if P.roleOf(key) ~= nil and P.roleOf(key) ~= "ui" then
					return false
				end
			end
			return true
		end)()
	)

	-- Adjacent surfaces: the aisle strip shows on every floor it crosses; walls stand off the floor.
	local aisle = P[P.Surfaces.Aisle]
	t.check("the aisle strip shows against the Arcade floor (>= 2)", P.contrast(aisle, P[P.Floors.Arcade]) >= 2)
	t.check("the aisle strip shows against the entrance and raceway floors (>= 1.7)", P.contrast(aisle, P[P.Floors.EntrancePlaza]) >= 1.7)
	t.check("the Arcade wall is distinct from its floor (>= 1.05)", P.contrast(P[P.Surfaces.Wall], P[P.Floors.Arcade]) >= 1.05)

	-- The tables: floors, surfaces, accents, game colours, the UI.
	local layout = t.load("src/shared/VenueLayout.luau").get("redesign")
	for zone in layout.zones do
		local token = P.Floors[zone]
		t.check(zone .. " has a floor token", token ~= nil)
		if token then
			t.check(zone .. " floor " .. token .. " is a large-surface token (base or surface)", P.isSurface(token))
			t.check(zone .. " floor is not a neon or glow colour", not (P.roleOf(token) == "neon" or P.roleOf(token) == "glow"))
		end
		t.check(zone .. " has an accent token", P.ZoneAccents[zone] ~= nil and P.color(P.ZoneAccents[zone]) ~= nil)
	end
	for zone, token in P.ZoneAccents do
		t.check("the accent of " .. zone .. " (" .. token .. ") is a token", P.color(token) ~= nil)
		t.check("the accent of " .. zone .. " (" .. token .. ") is not Gold (tickets only)", token ~= "Gold")
	end
	for key, token in P.Surfaces do
		t.check("surface " .. key .. " (" .. token .. ") is a large-surface token", P.isSurface(token))
	end
	for gameType, token in P.GameColors do
		local role = P.roleOf(token)
		t.check(gameType .. " identity colour " .. token .. " is a token with an accent role", role == "identity" or role == "neon" or role == "glow")
	end
	t.equal(
		"cyan is the identity of the racers only",
		(function()
			local games = {}
			for gameType, token in P.GameColors do
				if token == "Cyan" then
					table.insert(games, gameType)
				end
			end
			return table.concat(games, ",")
		end)(),
		"MountainRacers"
	)
	for key, token in P.UI do
		t.check("UI." .. key .. " (" .. token .. ") is a token", P.color(token) ~= nil)
	end
	t.equal("the UI's primary action is the palette's warm neon, not the ticket gold", P.UI.Primary, "Coral")
	t.equal("gold is the ticket colour in the UI too", P.UI.Ticket, "Gold")

	-- The doc lists every token with its real hex.
	t.check(DOC .. " exists", fs.isFile(DOC))
	if fs.isFile(DOC) then
		local doc = fs.readFile(DOC)
		local seen = {}
		for _, line in lines(doc) do
			local name, hex, role = string.match(line, "^|%s*`(%w+)`%s*|%s*`(#%x%x%x%x%x%x)`%s*|%s*(%a+)%s*|")
			if name then
				seen[name] = true
				local c = P.color(name)
				t.check("the doc's token " .. name .. " is in the palette", c ~= nil)
				if c then
					t.equal("the doc's hex for " .. name, string.upper(hex), P.hex(c))
					t.equal("the doc's role for " .. name, role, P.roleOf(name))
				end
			end
		end
		for _, name in P.order do
			t.check("the doc lists " .. name, seen[name] == true)
		end
		for _, section in { "UI", "60-30-10", "Allowed pairings" } do
			t.check("the doc has a section about " .. section, string.find(doc, section, 1, true) ~= nil)
		end
	end

	-- (b) The venue's source files -------------------------------------------------------------------------------------------------
	local GLOW_WORDS = { "Cyan", "%.teal", "Teal" }
	local SURFACE_MATERIALS = { "SMOOTH", "WOOD", "METAL", "FABRIC", "SmoothPlastic", "Enum%.Material%.Wood", "Concrete", "Marble" }
	for _, path in TOKEN_ONLY do
		t.check(path .. " exists", fs.isFile(path))
		if fs.isFile(path) then
			local source = fs.readFile(path)
			local raw = rawLines(source)
			t.equal(path .. " has no raw colour constructors outside the exempt blocks (lines " .. table.concat(raw, ",") .. ")", #raw, 0)
			t.check(path .. " has no blockout grey() helper", string.find(source, "local function grey(", 1, true) == nil)
			-- The glow token never meets a surface material on one line, and never names a floor, wall or ceiling (the
			-- zone map and VenueStyle are data lists of token names, not paint).
			local scan = if path == "src/shared/ZoneAesthetics.luau" or path == "src/shared/VenueStyle.luau" then {} else lines(source)
			for i, line in scan do
				local code = string.gsub(line, "%-%-.*$", "")
				local glow = false
				for _, word in GLOW_WORDS do
					if string.find(code, word) then
						glow = true
					end
				end
				if glow and not string.find(code, "NEON") and not string.find(code, "Neon") then
					for _, m in SURFACE_MATERIALS do
						if string.find(code, m) then
							t.check(path .. ":" .. i .. " uses a glow colour (cyan) on a surface material", false)
						end
					end
					if string.find(code, "Floor") or string.find(code, "Wall") or string.find(code, "Ceiling") or string.find(code, "Carpet") then
						t.check(path .. ":" .. i .. " uses a glow colour (cyan) for a floor, wall or ceiling", false)
					end
				end
			end
		end
	end
	-- The venue's colour tables themselves: VenueV2 builds floors, walls and the rest only from P.Floors and P.Surfaces.
	do
		local v2 = fs.readFile("src/server/VenueV2.luau")
		t.check("VenueV2 reads the floors from the palette", string.find(v2, "Palette.Floors[name]", 1, true) ~= nil)
		t.check(
			"VenueV2 reads the ground, walls, aisles and ceilings from the palette",
			string.find(v2, "SURF.Wall", 1, true) ~= nil and string.find(v2, "SURF.Aisle", 1, true) ~= nil
		)
		local dress = fs.readFile("src/server/ArcadeDress.luau")
		t.check("the loop LEDs are not cyan", string.find(fs.readFile("src/shared/ArcadeDressPlan.luau"), '"Led", "neonCyan"', 1, true) == nil)
		t.check("ArcadeDress keeps cyan out of the neon styles it lists as surfaces", string.find(dress, "panel = { Palette.Cyan", 1, true) == nil)
	end

	-- (c) The UI -------------------------------------------------------------------------------------------------------------------
	do
		local config = fs.readFile("src/shared/Config.luau")
		local kit = string.match(config, "Config%.UIKit = (%b{})") or ""
		t.check("Config.UIKit was read", #kit > 200)
		t.equal("Config.UIKit holds no colours", #rawLines(kit), 0)
		t.check("the rarity colours are the palette's semantic group", string.find(config, "Palette.Semantic.Legendary", 1, true) ~= nil)
		local ui = fs.readFile("src/client/UI.luau")
		local block = string.match(ui, "UI%.Colors = (%b{})") or ""
		local tokens = 0
		for ref in string.gmatch(block, "=%s*Palette%.([%w%.]+)") do
			tokens += 1
			local name = ref
			if string.sub(ref, 1, 9) == "Semantic." then
				t.check("UI.Colors names the semantic colour " .. ref, P.Semantic[string.sub(ref, 10)] ~= nil)
			else
				t.check("UI.Colors names the palette token " .. name, P.color(name) ~= nil)
			end
		end
		t.check("UI.Colors is built from palette tokens (" .. tokens .. ")", tokens >= 25)
		t.check("the primary button role uses the Primary token", string.find(ui, "primary = { bg = UI.Colors.Primary", 1, true) ~= nil)
		t.check("the game colours come from the palette's GameColors", string.find(ui, "Palette.GameColors", 1, true) ~= nil)
		-- The client files: Games/ keep their own art colours; every other file may hold no more raw colours than the ratchet.
		for _, name in fs.readDir("src/client") do
			if string.match(name, "%.luau$") and name ~= "UI.luau" then
				local count = #rawLines(fs.readFile("src/client/" .. name))
				local allowed = CLIENT_RATCHET[name] or 0
				t.check(("src/client/%s holds %d raw colours (the ratchet allows %d)"):format(name, count, allowed), count <= allowed)
			end
		end
	end

	-- The season wheel's colour (R-0056): 40 degrees of hue or more from the other wheels, the Spin button and every rarity
	do
		local ui = fs.readFile("src/client/UI.luau")
		local block = string.match(ui, "UI%.Colors = (%b{})") or ""
		local function colour(role: string)
			local ref = string.match(block, "[\r\n]%s*" .. role .. " = Palette%.([%w%.]+)")
			t.check("UI.Colors." .. role .. " is a palette token", ref ~= nil)
			local semantic = ref and string.match(ref, "^Semantic%.(%w+)")
			return if semantic then P.Semantic[semantic] else P.color(ref)
		end
		local function hue(c): number
			local h = c:ToHSV()
			return h * 360
		end
		local season = hue(colour("Season"))
		local others = {}
		-- Not in the list: UI.Colors.Pink, UI.Colors.Frame and UI.PlaceColors.Wheel are the same Palette.Magenta as Season
		-- (the product owner approved it; the window's title tab and frame use it for every wheel). The UI reviewer judges the look.
		for _, role in { "Cyan", "Purple", "Accent", "Coral" } do
			others["UI.Colors." .. role] = colour(role)
		end
		for _, rarity in { "Common", "Rare", "Epic", "Legendary" } do
			others[rarity] = P.Semantic[rarity]
		end
		for name, c in others do
			local gap = math.abs(hue(c) - season)
			gap = math.min(gap, 360 - gap)
			t.check(("the season hue is %.0f degrees from %s (40 or more)"):format(gap, name), gap >= 40)
		end
	end

	-- (d) The zone aesthetic map ------------------------------------------------------------------------------------------------------
	for id, sub in Zones.Subs do
		for _, token in sub.palette do
			t.check(id .. " palette token " .. token .. " is a VenuePalette token", P.color(token) ~= nil)
		end
		t.check(id .. " identity colour " .. sub.accent .. " is a VenuePalette token", P.color(sub.accent) ~= nil)
		t.check(id .. " never uses Gold (tickets only)", sub.accent ~= "Gold" and table.find(sub.palette, "Gold") == nil)
		local cyanSurface = false
		if table.find(sub.palette, "Cyan") then
			-- Cyan may be listed only as a glow line next to at least two base tokens.
			local bases = 0
			for _, token in sub.palette do
				if P.roleOf(token) == "base" then
					bases += 1
				end
			end
			cyanSurface = bases < 2
		end
		t.check(id .. " lists Cyan only as a glow next to base tokens", not cyanSurface)
	end
end
