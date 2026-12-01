-- The arcade-game kit (card arcade-kit, slice K1; requirement R-0029; docs/ui/new-arcade-game-checklist.md): a new arcade game
-- that misses any kit item fails the build. For every game in Config.GameNames that is not a cafe board game, the audit checks the
-- registration list (server and client module, station and screen tables, Config rows, how-to-play guide, GameCopy entry,
-- identity colour, GameLayout family and play minimum, an asset sheet with the four hero roles, every sprite the file names,
-- Sfx names that exist) and the source rules of the client file (no UI.button, no raw colours outside a COLORS table, no
-- TweenService, no emoji, text of 16 px or more, no blink above Config.GameShell.MaxFlashHz).
--
-- The seven games that exist today sat on a RATCHET: ALLOW[game] listed the items each one was still known to miss. The table is now
-- EMPTY (card arcade-replay-3d, slice G5, decision D7): all seven are on the kit, so every game, old or new, must meet every item.
-- A new game never gets a row (the table may not grow, and only the seven could ever be in it).
--
-- The art moved from the sticker sheets to the retro sheets (card arcade-hud-juice, R-0033), so four items read the retro way too:
-- `game-copy` (the intro card's captions come from GameCopy.pictos as well as an `intro` line), `asset-sheet` and `sprites-exist` (the
-- game's own sheet is its retro sheet, RETRO_SHEETS, or a sheet named like it with the four hero roles; sprite calls are GameArt,
-- GameHud and GameAssets calls) and `sfx-names` (the shell plays the sound of a score, a near miss and a streak that the game calls).
--
-- The audit is proved on fixtures at the bottom: a complete fixture game passes, and dropping any single item makes exactly
-- that item fail.

local fs = require("@lune/fs")

local CAFE_GAMES = { Checkers = true, Mancala = true, FourInRow = true } -- board games: GameShell's wood family, not this kit
local NOT_GAMES = { Arcade = true, TurnGame = true } -- helper modules in the Games folders

-- The seven arcade games that were built before the kit. Delete an item the moment it passes; delete the row when it is empty.
local ALLOW: { [string]: { string } } = {} -- empty: every game meets every item

-- The rows as they stood when the kit landed (2026-11-04). ALLOW may only shrink inside this table: an item added to a row, or a
-- new row, fails the spec. Never edit this table to make a spec pass; it is frozen (and its size is checked below).
local BASELINE: { [string]: { string } } = {
	BasketToss = { "game-copy", "asset-sheet", "sprites-exist", "no-tweenservice" },
	BrickBuddies = { "asset-sheet", "sprites-exist" },
	MountainRacers = { "game-copy", "asset-sheet", "sprites-exist", "no-raw-colours", "no-tweenservice", "no-emoji" },
	RunEscape = { "game-copy", "asset-sheet", "sprites-exist", "no-tweenservice" },
	SnackDrop = { "game-copy", "layout-row", "asset-sheet", "sprites-exist", "no-ui-button", "no-raw-colours", "no-tweenservice", "no-emoji" },
	Snake = { "game-copy", "asset-sheet", "sprites-exist", "sfx-names", "no-raw-colours", "no-tweenservice" },
	SpellVolley = { "game-copy", "asset-sheet", "sprites-exist", "no-emoji" },
}
local BASELINE_ITEMS = 34 -- items in BASELINE

-- The retro sheet of each of the seven games (art/games/retro_manifest.json; the sheet a game's `local SHEET` names).
local RETRO_SHEETS: { [string]: string } = {
	Snake = "rsnake",
	SnackDrop = "rsnacks",
	BasketToss = "rtoss",
	RunEscape = "rrunner",
	MountainRacers = "rracers",
	BrickBuddies = "rbricks",
	SpellVolley = "rbagel",
	FizzFloat = "rfizz", -- drawn in code (src/client/DrawnSprites.luau), a `drawn` sheet of GameAssetData
	MoleMallet = "rmole", -- drawn in code as well (R-0073)
	BottleSplash = "rsplash", -- drawn in code as well (R-0073)
	TowerStack = "rtower", -- drawn in code as well (R-0073)
	SnackTray = "rtray", -- drawn in code as well (R-0073)
}
local MIN_RETRO_SPRITES = 8 -- a retro sheet holds at least this many sprites

local EXISTING_SEVEN = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacers", "SpellVolley", "BrickBuddies" }

-- What to do about a missing item, printed with the failure (the rest is in docs/ui/new-arcade-game-checklist.md).
local HINTS: { [string]: string } = {
	["sprites-exist"] = 'every GameArt, GameHud.sprite, GameHud.setSprite and GameAssets call must name a sheet and rect that exist, as literals or through a local SHEET = "<sheet>" constant, and the file must draw from its own sheet (named like the game, first letter lower case): a game copied from _Template.luau renames SHEET, GAME_TYPE and COPY and adds the sheet to art/games/manifest.json',
	["asset-sheet"] = "add a sheet named like the game (first letter lower case) with the rects hero, target, hazard, effect to art/games/manifest.json and GameAssetData",
}

local HERO_ROLES = { "hero", "target", "hazard", "effect" } -- rect names a new game's own sheet must hold
local MIN_SFX = 3 -- distinct Sfx names a new game plays

local function lowerFirst(text: string): string
	return string.lower(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function set(list: { string }): { [string]: boolean }
	local out = {}
	for _, v in list do
		out[v] = true
	end
	return out
end

local function contains(text: string, plain: string): boolean
	return string.find(text, plain, 1, true) ~= nil
end

-- Source with comment text removed (a whole-line comment, or a trailing one), so a rule is not tripped by a note.
local function code(source: string): string
	local lines = {}
	for line in string.gmatch(source .. "\n", "(.-)\r?\n") do
		if not string.match(line, "^%s*%-%-") then
			table.insert(lines, (string.gsub(line, "%s%-%-[^\"']*$", "")))
		end
	end
	return table.concat(lines, "\n")
end

-- The body of `local COLORS = { ... }` is where raw colours may live; cut it out. A table ends at the first line that is just "}".
local function withoutColors(source: string): string
	local out, skipping = {}, false
	for line in string.gmatch(source .. "\n", "(.-)\r?\n") do
		if not skipping and string.match(line, "^local COLORS%s*=%s*{") then
			skipping = not string.match(line, "}%s*$")
		elseif skipping then
			if string.match(line, "^}") then
				skipping = false
			end
		else
			table.insert(out, line)
		end
	end
	return table.concat(out, "\n")
end

-- Every call that names a sprite: GameArt.sprite(parent, "sheet", "rect", ...), GameHud.sprite(parent, SHEET, "rect", ...),
-- GameHud.setSprite(img, "sheet", "rect") (the sheet is a string literal or a `local SHEET = "sheetName"` at the top of the file) and
-- GameAssets.sprite("sheet", "rect"). A name that is neither a literal nor such a constant comes back with sheet = nil, which the audit
-- counts as a miss.
local function spriteCalls(source: string): { { sheet: string?, name: string } }
	local constants = {}
	for name, value in string.gmatch("\n" .. source, '\nlocal ([%w_]+) = "(%w+)"') do
		constants[name] = value
	end
	local calls = {}
	for _, fn in { "GameArt%.%w+", "GameHud%.sprite", "GameHud%.setSprite" } do
		for quote, sheet, name in string.gmatch(source, fn .. '%([^,\n]+,%s*(["]?)([%w_]+)%1%s*,%s*"(%w+)"') do
			table.insert(calls, { sheet = if quote == '"' then sheet else constants[sheet], name = name })
		end
	end
	for quote, sheet, name in string.gmatch(source, 'GameAssets%.%w+%(%s*(["]?)([%w_]+)%1%s*,%s*"(%w+)"') do
		table.insert(calls, { sheet = if quote == '"' then sheet else constants[sheet], name = name })
	end
	return calls
end

local function hasEmoji(text: string): boolean
	for _, cp in utf8.codes(text) do
		local plain = (cp >= 32 and cp <= 126) or cp == 9 or cp == 10 or cp == 13 or cp == 0xB7 or cp == 0x2026
		if not plain then
			return true
		end
	end
	return false
end

-- The items, in the order the checklist lists them. Each returns true when the game meets it. `env` is the data the audit reads
-- (the repo for real games, edited copies for fixtures).
type Env = {
	names: { [string]: string },
	seats: { [string]: number },
	payouts: { [string]: any },
	copy: { [string]: any },
	colors: { [string]: string },
	tokens: { [string]: any },
	family: (string) -> string?,
	minPlay: { [string]: any },
	sheets: { [string]: any },
	sfx: { [string]: boolean },
	hud: any, -- Config.ArcadeHud (the sounds the shell plays for a game's events)
	retro: { [string]: string }, -- RETRO_SHEETS
	guides: { [string]: boolean },
	station: string,
	main: string,
	files: { [string]: string }, -- path -> source, for the two modules a game owns
	flashHz: number,
	minText: number,
}

-- An item returns true when the game meets it; on a miss it may also return a second value, a plain sentence that names what is
-- missing (the sprites-exist item names the game, the sheet and the rect), which the real-game failure message prints.
local ITEMS: { { id: string, check: (g: string, env: Env) -> (boolean, string?) } } = {
	{
		id = "server-module",
		check = function(g, env)
			return env.files["src/server/Games/" .. g .. ".luau"] ~= nil
		end,
	},
	{
		id = "client-module",
		check = function(g, env)
			return env.files["src/client/Games/" .. g .. ".luau"] ~= nil
		end,
	},
	{
		id = "station-table",
		check = function(g, env)
			return contains(env.station, ("\t%s = require(Games.%s),"):format(g, g))
		end,
	},
	{
		id = "screen-table",
		check = function(g, env)
			return contains(env.main, ("\t%s = require(script.Parent.Games.%s),"):format(g, g))
		end,
	},
	{
		id = "config-rows",
		check = function(g, env)
			return type(env.names[g]) == "string" and type(env.seats[g]) == "number" and type(env.payouts[g]) == "table"
		end,
	},
	{
		id = "how-to-play",
		check = function(g, env)
			return env.guides[g] == true
		end,
	},
	{
		id = "game-copy",
		check = function(g, env)
			local entry = env.copy[lowerFirst(g)]
			if type(entry) ~= "table" then
				return false
			end
			-- the intro card's words: an `intro` line, or the pictogram captions the retro intro card shows
			local captions = if type(env.copy.pictos) == "function" then env.copy.pictos(g, "touch", 3) else {}
			if type(entry.intro) ~= "string" and #captions == 0 then
				return false
			end
			local strings = 0
			for _, v in entry do
				if type(v) == "string" then
					strings += 1
				end
			end
			return strings >= 2 -- the intro words and at least one flash word
		end,
	},
	{
		id = "identity-colour",
		check = function(g, env)
			local token = env.colors[g]
			return type(token) == "string" and env.tokens[token] ~= nil
		end,
	},
	{
		id = "layout-row",
		check = function(g, env)
			local family = env.family(g)
			local min = env.minPlay[g]
			return family ~= nil and family ~= "board" and type(min) == "table" and min.short ~= nil and min.narrow ~= nil and min.wide ~= nil
		end,
	},
	{
		id = "asset-sheet",
		check = function(g, env)
			local retro = env.retro[g] and env.sheets[env.retro[g]]
			if type(retro) == "table" then
				local n = 0
				for _ in retro.rects do
					n += 1
				end
				if n >= MIN_RETRO_SPRITES then
					return true -- the game's retro sheet
				end
			end
			local sheet = env.sheets[lowerFirst(g)]
			if type(sheet) ~= "table" then
				return false
			end
			for _, role in HERO_ROLES do
				if sheet.rects[role] == nil then
					return false
				end
			end
			return true
		end,
	},
	{
		id = "sprites-exist",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			if not source then
				return true -- 'client-module' already reports a missing file
			end
			local own = false
			for _, call in spriteCalls(source) do
				local s = call.sheet and env.sheets[call.sheet]
				if not call.sheet then
					-- a sheet name the audit cannot resolve
					return false, ("%s: the call for rect %q names a sheet that is neither a string literal nor a local constant"):format(g, call.name)
				elseif not s then
					return false, ("%s: sheet %q is not in the sheet data (rect %q)"):format(g, call.sheet, call.name)
				elseif not s.rects[call.name] then
					return false, ("%s: sheet %q has no rect %q"):format(g, call.sheet, call.name)
				end
				own = own or call.sheet == lowerFirst(g) or call.sheet == env.retro[g]
			end
			if not own then
				return false, ("%s: no sprite call draws from the game's own sheet %q"):format(g, env.retro[g] or lowerFirst(g))
			end
			return true -- the game draws from its own sheet at least once
		end,
	},
	{
		id = "sfx-names",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			if not source then
				return true -- 'client-module' already reports a missing file
			end
			local seen, count = {}, 0
			local function note(name: string)
				if not seen[name] then
					seen[name] = true
					count += 1
				end
			end
			for name in string.gmatch(source, 'Sfx%.play%("(%w+)"') do
				if not env.sfx[name] then
					return false -- a name Sfx does not have would play nothing
				end
				note(name)
			end
			for name in string.gmatch(source, 'GameFx%.sound%("(%w+)"') do
				if not env.sfx[name] and not (env.hud and env.hud.NewSounds[name]) then
					return false
				end
				note(name)
			end
			-- the sounds the shell plays for the events the game calls (ArcadeShell:score, :nearMiss, :streak)
			local events = env.hud and env.hud.Events[g]
			if events then
				if contains(source, ":score(") and env.sfx[events.score] then
					note(events.score)
				end
				if contains(source, ":nearMiss(") and events.near ~= "" then
					note("NearMiss")
				end
				if contains(source, ":streak(") and env.hud.Streak.Games[g] then
					note("ComboUp")
					note("ComboBreak")
				end
			end
			return count >= MIN_SFX
		end,
	},
	{
		id = "no-ui-button",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			return source == nil or not contains(code(source), "UI.button(")
		end,
	},
	{
		id = "no-raw-colours",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			if not source then
				return true -- 'client-module' already reports a missing file
			end
			local rest = withoutColors(code(source))
			return not contains(rest, "Color3.fromRGB(") and not contains(rest, "Color3.new(") and not contains(rest, "Color3.fromHSV(")
		end,
	},
	{
		id = "no-tweenservice",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			return source == nil or not contains(code(source), "TweenService")
		end,
	},
	{
		id = "no-emoji",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			return source == nil or not hasEmoji(code(source))
		end,
	},
	{
		id = "text-size",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			if not source then
				return true -- 'client-module' already reports a missing file
			end
			local body = code(source)
			for n in string.gmatch(body, "MinTextSize%s*=%s*(%d+)") do
				if tonumber(n) < env.minText then
					return false
				end
			end
			for n in string.gmatch(body, "[^%w]TextSize%s*=%s*(%d+)") do
				if tonumber(n) < env.minText then
					return false
				end
			end
			return true
		end,
	},
	{
		id = "blink-rate",
		check = function(g, env)
			local source = env.files["src/client/Games/" .. g .. ".luau"]
			if not source then
				return true -- 'client-module' already reports a missing file
			end
			for hz in string.gmatch(code(source), "GameFx%.blink%([^\n]*,%s*([%d%.]+)%s*%)") do
				if tonumber(hz) > env.flashHz then
					return false
				end
			end
			return true
		end,
	},
}

-- Returns the ids of the kit items the game misses and, as a second value, the sentence an item gave for each miss (by id).
local function audit(g: string, env: Env): ({ string }, { [string]: string })
	local missing, why = {}, {}
	for _, item in ITEMS do
		local ok, detail = item.check(g, env)
		if not ok then
			table.insert(missing, item.id)
			why[item.id] = detail
		end
	end
	return missing, why
end

-- Item ids that appear in the checklist, so the doc and the spec cannot drift apart.
local function itemIds(): { string }
	local ids = {}
	for _, item in ITEMS do
		table.insert(ids, item.id)
	end
	return ids
end

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local AssetData = t.load("src/client/GameAssetData.luau")

	local function read(path: string): string?
		if fs.isFile(path) then
			return fs.readFile(path)
		end
		return nil
	end

	-- Sfx cannot load in Lune (it builds Sounds); read the names of its effects table from the source.
	local sfxNames = {}
	do
		local source = fs.readFile("src/client/Sfx.luau")
		local effects = string.match(source, "local IDS = {(.-)\n}") or ""
		for name in string.gmatch(effects, "\n\t(%w+) = %d+") do
			sfxNames[name] = true
		end
	end
	local guides = {}
	for gameType in string.gmatch(fs.readFile("src/client/HowToPlay.luau"), 'gameType = "(%w+)"') do
		guides[gameType] = true
	end

	local files = {}
	for _, folder in { "server", "client" } do
		for _, name in fs.readDir("src/" .. folder .. "/Games") do
			local path = "src/" .. folder .. "/Games/" .. name
			files[path] = fs.readFile(path)
		end
	end

	local real: Env = {
		names = Config.GameNames,
		seats = Config.SeatsRequired,
		payouts = Config.Payouts,
		copy = GameCopy,
		colors = Palette.GameColors,
		tokens = Palette,
		family = GameLayout.family,
		minPlay = GameLayout.MinPlay,
		sheets = AssetData.Sheets,
		sfx = sfxNames,
		hud = Config.ArcadeHud,
		retro = RETRO_SHEETS,
		guides = guides,
		station = fs.readFile("src/server/StationService.luau"),
		main = fs.readFile("src/client/Main.client.luau"),
		files = files,
		flashHz = Config.GameShell.MaxFlashHz,
		minText = Config.UIKit.MinText,
	}

	t.test("the ratchet table can only hold the seven games that exist today", function()
		local seven = set(EXISTING_SEVEN)
		for g in ALLOW do
			t.check(g .. " is one of the seven games built before the kit", seven[g] == true)
			t.check(g .. " is in Config.GameNames", real.names[g] ~= nil)
		end
		local ids = set(itemIds())
		for g, items in ALLOW do
			for _, id in items do
				t.check(g .. ": '" .. id .. "' is a kit item", ids[id] == true)
			end
		end
	end)

	t.test("the ratchet may not grow", function()
		local baselineCount, allowCount = 0, 0
		for _, items in BASELINE do
			baselineCount += #items
		end
		t.equal("the frozen baseline still holds its 34 items", baselineCount, BASELINE_ITEMS)
		for g, items in ALLOW do
			local base = set(BASELINE[g] or {})
			for _, id in items do
				allowCount += 1
				t.check(
					("the ratchet may not grow: %s may not be allowed to miss '%s' (it was not in the 2026-11-04 baseline)"):format(g, id),
					base[id] == true
				)
			end
		end
		t.check("the allow-list is no longer than the baseline", allowCount <= BASELINE_ITEMS)
	end)

	t.test("every arcade game is checked against the kit", function()
		local arcade = {}
		for g in real.names do
			if not CAFE_GAMES[g] then
				table.insert(arcade, g)
			end
		end
		table.sort(arcade)
		t.check("there are arcade games to check", #arcade >= 7)
		for _, g in EXISTING_SEVEN do
			t.check(g .. " is still an arcade game in Config.GameNames", real.names[g] ~= nil)
		end

		for _, g in arcade do
			local missing, why = audit(g, real)
			local allowed = set(ALLOW[g] or {})
			local found = set(missing)
			for _, id in missing do
				t.check(
					("%s misses kit item '%s' (%s)%s"):format(
						g,
						id,
						HINTS[id] or "docs/ui/new-arcade-game-checklist.md",
						if why[id] then ": " .. why[id] else ""
					),
					allowed[id] == true
				)
			end
			for id in allowed do
				t.check(("%s now meets '%s': delete it from its ALLOW row (the list only shrinks)"):format(g, id), found[id] == true)
			end
		end
	end)

	t.test("a game file that is not in Config.GameNames fails the build", function()
		for path in files do
			local folder = string.match(path, "^src/(%a+)/Games/")
			local name = string.match(path, "/Games/(%w+)%.luau$")
			if name and not NOT_GAMES[name] then
				t.check(("%s is a game file: add %s to Config.GameNames and the checklist"):format(path, name), real.names[name] ~= nil)
			end
			local underscore = string.match(path, "/(_[%w]+)%.luau$")
			if underscore and folder == "client" then
				t.check("the template stays out of the screen table", not contains(real.main, underscore))
				t.check("the template stays out of the station table", not contains(real.station, underscore))
			end
		end
	end)

	t.test("the checklist names every item the spec checks", function()
		local doc = fs.readFile("docs/ui/new-arcade-game-checklist.md")
		for _, id in itemIds() do
			t.check("the checklist lists '" .. id .. "'", contains(doc, "`" .. id .. "`"))
		end
	end)

	t.test("the template exists and uses only the kit", function()
		local source = read("src/client/Games/_Template.luau")
		t.check("src/client/Games/_Template.luau exists", source ~= nil)
		if source then
			-- It must itself pass every source rule a new game must pass.
			local env = table.clone(real)
			env.files = table.clone(files)
			env.files["src/client/Games/TemplateGame.luau"] = source
			env.sheets = table.clone(real.sheets)
			env.sheets.templateGame = { rects = { hero = {}, target = {}, hazard = {}, effect = {} } } -- the sheet a copy would add
			for _, id in
				{ "no-ui-button", "no-raw-colours", "no-tweenservice", "no-emoji", "text-size", "blink-rate", "sprites-exist", "sfx-names", "asset-sheet" }
			do
				local item
				for _, it in ITEMS do
					if it.id == id then
						item = it
					end
				end
				t.check("the template meets '" .. id .. "'", item.check("TemplateGame", env))
			end
			t.check("the template says which pieces to replace", contains(source, "REPLACE"))
		end
	end)

	-- Fixtures: the audit itself is proved here. ZedBlast is a made-up complete game; each case removes one item.
	local GOOD_CLIENT = [=[
--!nonstrict
local COLORS = {
	body = Color3.fromRGB(10, 20, 30),
	glow = Color3.new(1, 1, 1),
}
-- Color3.fromRGB(1, 2, 3) and UI.button( and TweenService in a comment are fine
local SHEET = "zedBlast"
local function draw(field, GameArt, GameFx, Sfx, UI)
	GameArt.sprite(field, SHEET, "hero")
	GameArt.sprite(field, "common", "star")
	Sfx.play("Point")
	Sfx.play("Collect")
	Sfx.play("Denied")
	UI.label({ MinTextSize = 16 })
	GameFx.blink(field, "Visible", true, false, 2)
end
]=]

	local function fixture(): Env
		local env = table.clone(real)
		for _, key in { "names", "seats", "payouts", "copy", "colors", "files", "sheets", "guides" } do
			env[key] = table.clone(real[key])
		end
		env.names.ZedBlast = "Zed Blast"
		env.seats.ZedBlast = 1
		env.payouts.ZedBlast = { pointsPerTicket = 10 }
		env.copy.zedBlast = { intro = "Blast the zeds", point = "Zap!" }
		env.colors.ZedBlast = "Lime"
		env.guides.ZedBlast = true
		env.minPlay = table.clone(real.minPlay)
		env.minPlay.ZedBlast = { short = { 454, 272 }, narrow = { 385, 231 }, wide = { 1000, 600 } }
		env.family = function(g)
			if g == "ZedBlast" then
				return "solo"
			end
			return real.family(g)
		end
		env.sheets.zedBlast = { rects = { hero = { 0, 0, 1, 1 }, target = { 0, 0, 1, 1 }, hazard = { 0, 0, 1, 1 }, effect = { 0, 0, 1, 1 } } }
		env.station = real.station .. "\n\tZedBlast = require(Games.ZedBlast),"
		env.main = real.main .. "\n\tZedBlast = require(script.Parent.Games.ZedBlast),"
		env.files["src/server/Games/ZedBlast.luau"] = "return {}"
		env.files["src/client/Games/ZedBlast.luau"] = GOOD_CLIENT
		return env
	end

	t.test("a complete fixture game passes every item", function()
		t.deepEqual("nothing is missing", audit("ZedBlast", fixture()), {})
	end)

	t.test("a game with nothing registered misses every registration item", function()
		local env = fixture()
		env.names.Bare = "Bare"
		t.deepEqual("every registration item fails", audit("Bare", env), {
			"server-module",
			"client-module",
			"station-table",
			"screen-table",
			"config-rows",
			"how-to-play",
			"game-copy",
			"identity-colour",
			"layout-row",
			"asset-sheet",
		})
	end)

	local CLIENT_PATH = "src/client/Games/ZedBlast.luau"
	local drops: { [string]: (Env) -> () } = {
		["server-module"] = function(env)
			env.files["src/server/Games/ZedBlast.luau"] = nil
		end,
		["client-module"] = function(env)
			env.files[CLIENT_PATH] = nil
		end,
		["station-table"] = function(env)
			env.station = real.station
		end,
		["screen-table"] = function(env)
			env.main = real.main
		end,
		["config-rows"] = function(env)
			env.payouts.ZedBlast = nil
		end,
		["how-to-play"] = function(env)
			env.guides.ZedBlast = nil
		end,
		["game-copy"] = function(env)
			env.copy.zedBlast = { point = "Zap!" } -- no intro line
		end,
		["identity-colour"] = function(env)
			env.colors.ZedBlast = nil
		end,
		["layout-row"] = function(env)
			env.minPlay.ZedBlast = nil
		end,
		["asset-sheet"] = function(env)
			env.sheets.zedBlast.rects.hazard = nil
		end,
		["sprites-exist"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, "zedBlast", "ghost")\n'
		end,
		["sfx-names"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. '\nSfx.play("NoSuchSound")\n'
		end,
		["no-ui-button"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. "\nlocal b = UI.button({ Text = 'Go' })\n"
		end,
		["no-raw-colours"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. "\nlocal c = Color3.fromRGB(255, 0, 0)\n"
		end,
		["no-tweenservice"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. '\nlocal TweenService = game:GetService("TweenService")\n'
		end,
		["no-emoji"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. '\nlocal s = "' .. utf8.char(0x1F4A5) .. '"\n'
		end,
		["text-size"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. "\nUI.label({ MinTextSize = 12 })\n"
		end,
		["blink-rate"] = function(env)
			env.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameFx.blink(field, "Visible", true, false, 5)\n'
		end,
	}

	t.test("dropping any one kit item makes exactly that item fail", function()
		for _, item in ITEMS do
			local drop = drops[item.id]
			t.check("the fixture suite has a case for '" .. item.id .. "'", drop ~= nil)
			if drop then
				local env = fixture()
				drop(env)
				t.deepEqual("only '" .. item.id .. "' is missing", audit("ZedBlast", env), { item.id })
			end
		end
	end)

	t.test("sprites named through a SHEET constant are checked too", function()
		local typo = fixture()
		typo.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, SHEET, "heroo")\n'
		t.deepEqual("a mistyped rect behind the constant is caught", audit("ZedBlast", typo), { "sprites-exist" })
		local unknown = fixture()
		unknown.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, OTHER_SHEET, "hero")\n'
		t.deepEqual("a sheet name the audit cannot resolve is a miss", audit("ZedBlast", unknown), { "sprites-exist" })
		local good = fixture()
		good.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.setSprite(field, SHEET, "effect")\n'
		t.deepEqual("a good call through the constant passes", audit("ZedBlast", good), {})
		local onlyConstant = fixture()
		onlyConstant.files[CLIENT_PATH] = (string.gsub(GOOD_CLIENT, 'GameArt%.sprite%(field, "common", "star"%)\n', ""))
		t.deepEqual("the constant form alone counts as drawing from the game's own sheet", audit("ZedBlast", onlyConstant), {})
		local noOwn = fixture()
		noOwn.files[CLIENT_PATH] = (string.gsub(GOOD_CLIENT, 'GameArt%.sprite%(field, SHEET, "hero"%)', 'GameArt.sprite(field, "common", "star")'))
		t.deepEqual("drawing only from the shared sheet is a miss", audit("ZedBlast", noOwn), { "sprites-exist" })
	end)

	t.test("a sprites-exist miss names the game, the sheet and the rect", function()
		local function whyOf(env)
			local _, why = audit("ZedBlast", env)
			return why["sprites-exist"] or ""
		end
		local typo = fixture()
		typo.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, "zedBlast", "ghost")\n'
		local rectWhy = whyOf(typo)
		t.check("a missing rect: the message names the game", contains(rectWhy, "ZedBlast"))
		t.check("a missing rect: the message names the sheet", contains(rectWhy, '"zedBlast"'))
		t.check("a missing rect: the message names the rect", contains(rectWhy, '"ghost"'))
		local noSheet = fixture()
		noSheet.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, "noSuchSheet", "hero")\n'
		local sheetWhy = whyOf(noSheet)
		t.check(
			"an unknown sheet: the message names the game, the sheet and the rect",
			contains(sheetWhy, "ZedBlast") and contains(sheetWhy, '"noSuchSheet"') and contains(sheetWhy, '"hero"')
		)
		local unknown = fixture()
		unknown.files[CLIENT_PATH] = GOOD_CLIENT .. '\nGameArt.sprite(field, OTHER_SHEET, "hero")\n'
		local constWhy = whyOf(unknown)
		t.check("an unresolved sheet name: the message names the game and the rect", contains(constWhy, "ZedBlast") and contains(constWhy, '"hero"'))
		local noOwn = fixture()
		noOwn.files[CLIENT_PATH] = (string.gsub(GOOD_CLIENT, 'GameArt%.sprite%(field, SHEET, "hero"%)', 'GameArt.sprite(field, "common", "star")'))
		local ownWhy = whyOf(noOwn)
		t.check("no own sheet: the message names the game and its sheet", contains(ownWhy, "ZedBlast") and contains(ownWhy, '"zedBlast"'))
		t.equal("a game that meets the item gives no message", whyOf(fixture()), "")
	end)

	t.test("the source rules read code, not comments, and allow a COLORS table", function()
		t.check("a raw colour inside COLORS passes", ITEMS[14].check("ZedBlast", fixture()))
		local env = fixture()
		env.files[CLIENT_PATH] = 'local COLORS = { a = Color3.fromRGB(1, 2, 3) }\n-- UI.button(\nlocal x = "TweenService"'
		t.check("a one-line COLORS table is cut out", ITEMS[14].check("ZedBlast", env))
		t.check("a note naming UI.button passes", ITEMS[13].check("ZedBlast", fixture()))
	end)
	-- The retro way of meeting four items (card arcade-replay-3d): the fixture games below prove each path passes and each miss fails.
	t.test("the retro sheet, GameHud calls, shell sounds and pictogram captions meet their items", function()
		local retroClient = [=[
--!nonstrict
local SHEET = "rzed"
local function draw(field, GameHud, GameAssets, shell, Sfx)
	GameHud.sprite(field, SHEET, "hero")
	GameHud.setSprite(field, "rzed", "target")
	GameAssets.spriteSize(SHEET, "hazard")
	shell:score(1)
	shell:nearMiss()
	shell:streak(2)
	Sfx.play("Point")
end
]=]
		local function retroFixture(): Env
			local env = fixture()
			env.retro = table.clone(real.retro)
			env.retro.ZedBlast = "rzed"
			env.sheets.zedBlast = nil
			local rects = {}
			for i = 1, MIN_RETRO_SPRITES do
				rects[if i == 1 then "hero" else if i == 2 then "target" else if i == 3 then "hazard" else "s" .. i] = { 0, 0, 3, 3 }
			end
			env.sheets.rzed = { rects = rects }
			env.hud = { Events = { ZedBlast = { score = "Collect", near = "CLOSE!" } }, Streak = { Games = { ZedBlast = true } }, NewSounds = {} }
			env.files[CLIENT_PATH] = retroClient
			return env
		end
		t.deepEqual("a game on its retro sheet meets the sheet, sprite and sound items", audit("ZedBlast", retroFixture()), {})

		local thin = retroFixture()
		thin.sheets.rzed.rects = { hero = { 0, 0, 3, 3 }, target = { 0, 0, 3, 3 }, hazard = { 0, 0, 3, 3 } }
		t.deepEqual("a retro sheet under the least sprite count is a miss", audit("ZedBlast", thin), { "asset-sheet" })

		local typo = retroFixture()
		typo.files[CLIENT_PATH] = retroClient .. '\nGameHud.sprite(field, SHEET, "ghost")\n'
		t.deepEqual("a GameHud call naming a rect the sheet lacks is a miss", audit("ZedBlast", typo), { "sprites-exist" })

		local other = retroFixture()
		other.files[CLIENT_PATH] = (
			string.gsub(
				string.gsub(
					string.gsub(retroClient, 'GameHud%.sprite%(field, SHEET, "hero"%)', 'GameHud.sprite(field, "rhud", "iStar")'),
					'GameHud%.setSprite%(field, "rzed", "target"%)',
					""
				),
				'GameAssets%.spriteSize%(SHEET, "hazard"%)',
				""
			)
		)
		other.sheets.rhud = { rects = { iStar = { 0, 0, 3, 3 } } }
		t.deepEqual("a game drawing only from the shared HUD sheet draws nothing of its own", audit("ZedBlast", other), { "sprites-exist" })

		local quiet = retroFixture()
		quiet.files[CLIENT_PATH] = (string.gsub(string.gsub(retroClient, "	shell:nearMiss%(%)\n", ""), "	shell:streak%(2%)\n", ""))
		t.deepEqual("without the near-miss and streak calls the shell plays two sounds, not three", audit("ZedBlast", quiet), { "sfx-names" })

		local fx = retroFixture()
		fx.files[CLIENT_PATH] = (string.gsub(retroClient, "	shell:streak%(2%)\n", "")) .. '\nGameFx.sound("ComboUp")\n'
		fx.hud.NewSounds = { ComboUp = "LevelUp" }
		t.deepEqual("a GameFx.sound name from NewSounds counts", audit("ZedBlast", fx), {})
		fx.hud.NewSounds = {}
		t.deepEqual("a GameFx.sound name nobody has is a miss", audit("ZedBlast", fx), { "sfx-names" })

		local copy = retroFixture()
		copy.copy = table.clone(real.copy)
		copy.copy.zedBlast = { point = "Zap!", flash = "Go!" }
		t.deepEqual("a copy entry with no intro line and no captions is a miss", audit("ZedBlast", copy), { "game-copy" })
		copy.copy.pictos = function()
			return { "Blast" }
		end
		t.deepEqual("pictogram captions stand for the intro line", audit("ZedBlast", copy), {})
	end)

	t.test("every game is on the kit: the allow-list is empty", function()
		local rows = 0
		for _ in ALLOW do
			rows += 1
		end
		t.equal("no game is allowed to miss a kit item", rows, 0)
		for _, g in EXISTING_SEVEN do
			t.check(g .. " has a retro sheet in the table", RETRO_SHEETS[g] ~= nil)
		end
	end)
end
