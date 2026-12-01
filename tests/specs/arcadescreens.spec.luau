-- The retro arcade screens' rules besides geometry (card arcade-hud-juice, R-0033, R-0024): the 16 palette hexes are the art's, the stage
-- of every game stays inside its screen and off its field and names sprites that exist, the intro pictograms exist, the arcade
-- parts draw no round shape and use ONE text size (the digit strip for numbers, the Arcade font at Config.ArcadeHud.TextSize for
-- words), the games' own text sizes only fall (a ratchet until their slices G3 to G5 reach one size), the streak rules and the
-- thresholds, and the motion limits (nothing above the flash limit).

local fs = require("@lune/fs")

-- Distinct numeric text sizes in each arcade game screen as they stood when the retro shell landed (2026-11-05). A game's slice (G3 to G5)
-- brings its row down to 0 (every word through GameHud.text); a row may fall, never rise, and a new arcade game gets no row.
local GAME_TEXT_SIZES = {
	BasketToss = 0, -- retired by arcade-replay-2d (every word through GameHud, the digit strip or the shell)
	BrickBuddies = 0, -- retired by arcade-live-finish (every word through GameHud, the digit strip or the shell)
	MountainRacers = 0, -- retired by arcade-replay-3d (every word through GameHud, the digit strip or the shell)
	RunEscape = 0, -- retired by arcade-replay-2d
	SnackDrop = 0, -- retired by arcade-replay-3d
	Snake = 0, -- retired by arcade-replay-2d
	SpellVolley = 0, -- retired by arcade-live-finish
	FizzFloat = 0, -- built on the retro shell from the start (R-0027): every word through GameHud, no literal text size
	MoleMallet = 0, -- the same (R-0073): the words come from the shell and GameCopy, no literal text size
	BottleSplash = 0, -- the same (R-0073)
	TowerStack = 0, -- the same (R-0073)
	SnackTray = 0, -- the same (R-0073)
}

return function(t)
	t.tag("ui")
	local Palette = t.load("src/shared/ArcadePalette.luau")
	local Scenery = t.load("src/shared/ArcadeScenery.luau")
	local Layout = t.load("src/shared/ArcadeLayout.luau")
	local Rules = t.load("src/shared/GameFxRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Data = t.load("src/client/GameAssetData.luau")
	local H = Config.ArcadeHud

	-- The palette is the art's palette (scripts/art/retrolib.py), name for name.
	local py = fs.readFile("scripts/art/retrolib.py")
	local names = {
		K = "Void",
		N = "Night",
		U = "Plum",
		B = "Blue",
		C = "Cyan",
		G = "Lime",
		Y = "Sun",
		O = "Orange",
		R = "Red",
		P = "Pink",
		V = "Violet",
		S = "Peach",
		W = "Paper",
		g = "Steel",
		T = "Brown",
		D = "Forest",
	}
	local found = 0
	for token, hex in string.gmatch(py, '"(%a)": "(#%x+)"') do
		local name = names[token]
		if name then
			found += 1
			t.equal(name .. " matches the art", Palette.Hex[name], string.upper(hex))
		end
	end
	t.equal("all 16 colours are read from the art", found, 16)
	t.equal("the palette has 16 colours", #Palette.Order, 16)
	for _, name in Palette.Order do
		t.check(name .. " is a colour", typeof(Palette[name]) == "Color3")
	end
	for game, colour in Palette.Identity do
		t.check(game .. " has an identity colour from the palette", Palette.Hex[colour] ~= nil)
	end

	-- The stage: inside the screen, off the field (but for the bevel that rims it and the table that is the Bagel Tennis field), real sprites.
	local function sprite(sheet: string, name: string): boolean
		local entry = Data.Sheets[sheet]
		return entry ~= nil and entry.rects[name] ~= nil
	end
	for _, dev in { { 750, 323 }, { 401, 720 }, { 1375, 974 } } do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = dev[1], h = dev[2] })
			local sw, sh = L.screen.w, L.screen.h
			local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
			local ops = Scenery.build(game, sw, sh, f)
			t.check(("%s %dx%d: the stage has operations"):format(game, dev[1], dev[2]), #ops > 0)
			local bad = {}
			for i, op in ops do
				if op.op == "sprite" then
					if not sprite(op.sheet, op.name) then
						table.insert(bad, i .. " unknown sprite " .. op.sheet .. "." .. op.name)
					end
					local r = Data.Sheets[op.sheet] and Data.Sheets[op.sheet].rects[op.name]
					-- a sprite may hang over the screen's edge (the stage frame clips it) but must start inside
					if r and (op.x < 0 or op.y < 0 or op.x >= sw or op.y >= sh) then
						table.insert(bad, i .. " " .. op.name .. " starts outside the screen")
					end
					if r and game ~= "SpellVolley" and game ~= "SnackDrop" then
						local hits = op.x < f.x + f.w and f.x < op.x + r[3] and op.y < f.y + f.h and f.y < op.y + r[4]
						if hits and op.name ~= "hills" and op.name ~= "ridge" and op.name ~= "crowd" then
							table.insert(bad, i .. " " .. op.name .. " lies on the field")
						end
					end
				elseif op.op == "tile" then
					if not sprite(op.sheet, op.a) or (op.b and not sprite(op.sheet, op.b)) then
						table.insert(bad, i .. " unknown tile " .. op.sheet .. "." .. op.a)
					end
					-- a staggered brick row starts up to 12 px left of the screen; the stage frame clips it
					if op.x < -12 or op.y < 0 or op.x + op.w > sw + 12 or op.y + op.h > sh then
						table.insert(bad, i .. " tile region leaves the screen")
					end
				elseif op.op == "rect" and (op.x < 0 or op.y < 0 or op.x + op.w > sw or op.y + op.h > sh) then
					table.insert(bad, i .. " rect leaves the screen")
				end
				if op.x and (op.x % 3 ~= 0 or op.y % 3 ~= 0) and op.op ~= "tile" then
					table.insert(bad, i .. " off the grid")
				end
			end
			t.equal(("%s %dx%d: the stage is clean"):format(game, dev[1], dev[2]), table.concat(bad, "; "), "")
		end
	end

	-- The instance budget (review of 9e164b7): a stage never makes more than Config.ArcadeHud.StageBudget instances on any device, and makes
	-- no tile region wholly under an opaque field (the see-through Bagel Tennis table keeps every tile). Measured in Studio on 750x323.
	local function sizeOf(sheet: string, name: string): (number, number)
		local r = Data.Sheets[sheet].rects[name]
		return r[3], r[4]
	end
	local Billboard = t.load("src/shared/Billboard.luau")
	for _, dev in { { 750, 323 }, { 401, 720 }, { 1375, 974 }, { 1032, 1317 } } do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = dev[1], h = dev[2] })
			local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
			local plan = Scenery.plan(game, L.screen.w, L.screen.h, f, sizeOf)
			local count = Scenery.count(plan)
			local tag = ("%s %dx%d"):format(game, dev[1], dev[2])
			t.check(tag .. ": the stage makes " .. count .. " instances, at most " .. H.StageBudget, count <= H.StageBudget)
			-- Snack Drop's shelves (card 05a4d7) are built outside the scenery plan, under the arena: the plan plus the most they ever make
			-- must stay inside the same budget (60 to 80 instances on a tall screen).
			if game == "SnackDrop" then
				local shelves = Billboard.shelfInstancesMax(L.field.w)
				t.check(("%s: the plan (%d) plus the shelves (%d) is at most %d"):format(tag, count, shelves, H.StageBudget), count + shelves <= H.StageBudget)
			end
			local hidden = 0
			for _, e in plan do
				if e.op == "tile" and game ~= "SpellVolley" and e.x >= f.x and e.y >= f.y and e.x + e.w <= f.x + f.w and e.y + e.h <= f.y + f.h then
					hidden += 1
				end
			end
			t.equal(tag .. ": no tile region lies wholly under the field", hidden, 0)
		end
	end
	-- Card 6af5dc86: the studio count (nice-studio-1) is the whole Game gui, the stage plus the HUD, pads and the game's own parts, over
	-- the first 5 s of a run. StageBudget above bounds the stage's own plan; GuiImageBudget bounds the whole gui. At 1375x1032 Snake
	-- measured 654 (its plan makes 564) and Run and Escape 608 (plan 448): over StageBudget but inside the gui's budget.
	-- Not measured yet: Bagel Tennis, Brick Buddies, Fizz Float.
	local MEASURED = {
		{ dev = "1375x1032", Snake = 654, SnackDrop = 97, BasketToss = 329, RunEscape = 608, MountainRacers = 540 },
		{ dev = "750x381", Snake = 232, SnackDrop = 97, BasketToss = 165, RunEscape = 270, MountainRacers = 195 },
		{ dev = "401x778", Snake = 243, SnackDrop = 103, BasketToss = 284, RunEscape = 444, MountainRacers = 373 },
		{ dev = "1032x1375", Snake = 479, SnackDrop = 151, BasketToss = 144, RunEscape = 201, MountainRacers = 130 },
	}
	t.check("the whole-gui budget is above the stage budget", H.GuiImageBudget > H.StageBudget)
	for _, row in MEASURED do
		for game, count in row do
			if game ~= "dev" then
				t.check(
					("%s %s: studio counted %d images in the Game gui, at most %d"):format(game, row.dev, count, H.GuiImageBudget),
					count <= H.GuiImageBudget
				)
			end
		end
	end
	local bagel = Layout.compute("SpellVolley", { w = 750, h = 323 })
	local bagelPlan = Scenery.plan(
		"SpellVolley",
		bagel.screen.w,
		bagel.screen.h,
		{ x = bagel.field.x - bagel.screen.x, y = bagel.field.y - bagel.screen.y, w = bagel.field.w, h = bagel.field.h },
		sizeOf
	)
	-- The table is drawn from rectangles (a Tile image ignores its sheet rect, so the old tile stretched into a few huge blocks): a base
	-- that covers the whole screen, bands that brighten inward, a shadow, air holes in two or more rows, a face-off ring and goal mouths.
	for _, dev in { { 750, 323 }, { 401, 720 }, { 1375, 974 } } do
		local L = Layout.compute("SpellVolley", { w = dev[1], h = dev[2] })
		local ops = Scenery.build("SpellVolley", L.screen.w, L.screen.h, { x = 0, y = 0, w = 0, h = 0 })
		local base = ops[1]
		local tag = ("Bagel Tennis table %dx%d"):format(dev[1], dev[2])
		t.check(
			tag .. ": the first band covers the whole screen",
			base.op == "rect" and base.x == 0 and base.y == 0 and base.w == L.screen.w and base.h == L.screen.h
		)
		local tiles, colours, holes, rows = 0, {}, 0, {}
		for _, op in ops do
			if op.op == "tile" then
				tiles += 1
			elseif op.op == "rect" and type(op.color) == "table" and op.color[1] == "Cyan" and op.color[3] == 0.6 then
				holes += 1
				rows[op.y] = true
			end
			if op.op == "rect" and type(op.color) == "table" and op.color[1] == "Blue" then
				table.insert(colours, op.color[3])
			end
		end
		t.equal(tag .. ": no tiled image (the Tile scale type does not repeat a sheet rect)", tiles, 0)
		t.check(tag .. ": at least four bands of light (" .. #colours .. ")", #colours >= 4)
		local bright = true
		for i = 2, #colours do
			bright = bright and colours[i] < colours[i - 1]
		end
		t.check(tag .. ": each band is brighter than the one outside it", bright)
		local rowCount = 0
		for _ in rows do
			rowCount += 1
		end
		t.check(tag .. ": air holes in rows (" .. holes .. " holes, " .. rowCount .. " rows)", holes >= 80 and rowCount >= 4)
		local plan = Scenery.plan("SpellVolley", L.screen.w, L.screen.h, { x = 0, y = 0, w = 0, h = 0 }, sizeOf)
		t.check(tag .. ": the table makes " .. Scenery.count(plan) .. " instances", Scenery.count(plan) <= H.StageBudget)
	end

	-- F3 (arcade-polish-fieldsize): the marquee and the deck. Every operation stays inside the screen on the 3 px grid, nothing of the bands
	-- lies on the field, a title fits its plate, only palette colours and real sprites are named, and the stage stays inside its budget on
	-- all four devices (the tablet upright draws the biggest bands).
	for _, dev in { { 401, 720 }, { 1375, 974 }, { 1032, 1317 } } do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = dev[1], h = dev[2] })
			local tag = ("%s %dx%d bands"):format(game, dev[1], dev[2])
			local sw, sh = L.screen.w, L.screen.h
			local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
			local bands = Layout.bands(L, "Title")
			local withBands = Scenery.build(game, sw, sh, f, bands)
			local without = Scenery.build(game, sw, sh, f)
			local bad = {}
			for i = #without + 1, #withBands do
				local op = withBands[i]
				if op.op == "tile" or op.op == "bevel" then
					table.insert(bad, i .. " a band draws a " .. op.op)
				end
				if op.op == "sprite" then
					local r = Data.Sheets[op.sheet] and Data.Sheets[op.sheet].rects[op.name]
					if not r then
						table.insert(bad, i .. " unknown sprite " .. op.sheet .. "." .. op.name)
					else
						if op.x < 0 or op.y < 0 or op.x + r[3] > sw or op.y + r[4] > sh then
							table.insert(bad, i .. " " .. op.name .. " leaves the screen")
						end
						if game ~= "SpellVolley" and op.x < f.x + f.w and f.x < op.x + r[3] and op.y < f.y + f.h and f.y < op.y + r[4] then
							table.insert(bad, i .. " " .. op.name .. " lies on the field")
						end
					end
				elseif op.op == "rect" or op.op == "text" then
					if op.x < 0 or op.y < 0 or op.x + op.w > sw or op.y + op.h > sh then
						table.insert(bad, i .. " " .. op.op .. " leaves the screen")
					end
					if game ~= "SpellVolley" and op.x < f.x + f.w and f.x < op.x + op.w and op.y < f.y + f.h and f.y < op.y + op.h then
						table.insert(bad, i .. " " .. op.op .. " lies on the field")
					end
					if op.op == "text" and #op.text * 18 > op.w then
						table.insert(bad, i .. " the title does not fit its plate")
					end
					if op.op == "rect" and type(op.color) == "string" and not Palette.Hex[op.color] then
						table.insert(bad, i .. " colour " .. op.color .. " is not in the palette")
					end
				end
				if op.x % 3 ~= 0 or op.y % 3 ~= 0 then
					table.insert(bad, i .. " off the grid")
				end
			end
			t.equal(tag .. " are clean", table.concat(bad, "; "), "")
			local plan = Scenery.plan(game, sw, sh, f, sizeOf, bands)
			t.check(tag .. ": the stage makes " .. Scenery.count(plan) .. " instances, at most " .. H.StageBudget, Scenery.count(plan) <= H.StageBudget)
			if L.marquee and game ~= "BrickBuddies" then
				local texts = 0
				for _, op in withBands do
					if op.op == "text" then
						texts += 1
					end
				end
				t.equal(tag .. ": the marquee names the game once", texts, 1)
			end
		end
	end

	-- A narrow field always gets a stage: whenever the field is under 85 percent of the screen's width, the stage draws more than a flat colour.
	for _, game in Layout.games() do
		local L = Layout.compute(game, { w = 750, h = 323 })
		if L.field.w < L.screen.w * 0.85 then
			local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
			t.check(game .. ": a narrow field has a stage with scenery", #Scenery.build(game, L.screen.w, L.screen.h, f) >= 3)
		end
	end

	-- The intro pictograms the shell names exist (parsed from ArcadeShell's PICTOS table).
	local shellSource = fs.readFile("src/client/ArcadeShell.luau")
	local missing = {}
	local count = 0
	for sheet, name in string.gmatch(shellSource, '{ "(r%w+)", "(%w+)" }') do
		count += 1
		if not sprite(sheet, name) then
			table.insert(missing, sheet .. "." .. name)
		end
	end
	t.check("the intro cards name pictogram sprites", count >= 20)
	t.equal("every intro pictogram sprite exists", table.concat(missing, ", "), "")

	-- The arcade parts: no round shape, no stroke, no scaled or literal text size; one size through Config.
	local partFiles = { "src/client/GameHud.luau", "src/client/ArcadeShell.luau", "src/client/ArcadeStage.luau", "src/client/GameFx.luau" }
	for _, path in partFiles do
		local source = fs.readFile(path)
		for _, banned in { "UICorner", "UIStroke", "UI%.corner", "UI%.stroke", "UI%.chunkyButton", "UI%.pill", "UI%.bulbs", "TextScaled", "UI%.label" } do
			t.check(path .. " has no " .. banned, not string.find(source, banned))
		end
		t.check(path .. " has no literal text size", not string.find(source, "TextSize = %d") and not string.find(source, "MaxTextSize"))
		t.check(path .. " has no raw colour", not string.find(source, "Color3%.fromRGB") and not string.find(source, "Color3%.new%(%s*%d"))
		t.check(path .. " has no asset id", not string.find(source, "rbxassetid://", 1, true))
		t.check(
			path .. " has no TweenService (GameFx.tween is the one place, and the retro motion is stepped)",
			path == "src/client/GameFx.luau" or not string.find(source, "TweenService")
		)
	end
	t.check(
		"GameHud's one text size is Config.ArcadeHud.TextSize",
		string.find(fs.readFile("src/client/GameHud.luau"), "TextSize = H.TextSize", 1, true) ~= nil
	)
	t.equal("one text size for every arcade game", H.TextSize, 24)

	-- The games' own text sizes only fall.
	for game, allowed in GAME_TEXT_SIZES do
		local source = fs.readFile("src/client/Games/" .. game .. ".luau")
		local seen, n = {}, 0
		for size in string.gmatch(source, "TextSize = (%d+)") do
			if not seen[size] then
				seen[size] = true
				n += 1
			end
		end
		t.check(("%s uses %d distinct text sizes, at most %d until its slice reaches one"):format(game, n, allowed), n <= allowed)
	end
	for _, name in fs.readDir("src/client/Games") do
		local game = string.gsub(name, "%.luau$", "")
		if Layout.Games[game] then
			t.check(game .. " has a ratchet row", GAME_TEXT_SIZES[game] ~= nil)
		end
	end

	-- The two live games (card arcade-live-finish): on the shell, the send path unchanged, and each game's juice wired as its brief says.
	local live = {
		SpellVolley = {
			send = "ctx.sendArcade({ y = target })",
			wired = { ":score(", ":flash(", ":intro(", ':setStat("mine"', ':setStat("theirs"' },
			never = { ":nearMiss(", ":streak(" },
		},
		BrickBuddies = {
			send = "ctx.sendArcade({ x = target })",
			wired = { ":score(", ":streak(", ":nearMiss(", ":flash(", ":intro(", "highFive", "refreshTab" },
			never = {},
		},
	}
	for game, rule in live do
		local source = fs.readFile("src/client/Games/" .. game .. ".luau")
		t.check(game .. " keeps its send payload", string.find(source, rule.send, 1, true) ~= nil)
		t.check(
			game .. " keeps the 30 Hz send rate",
			string.find(source, "sendAcc >= 1 / 30", 1, true) ~= nil
				or string.find(source, "local SEND_GAP = 1 / Config.GameShell.ArcadeSendHz", 1, true) ~= nil
		)
		t.check(
			game .. " drags over the whole screen (the shell panel is the control's zone)",
			string.find(source, "Arcade%.control%(.-shell%.panel%s*%)") ~= nil
		)
		for _, call in rule.wired do
			t.check(game .. " calls " .. call, string.find(source, call, 1, true) ~= nil)
		end
		for _, call in rule.never do
			t.check(game .. " has no " .. call, string.find(source, call, 1, true) == nil)
		end
		for _, banned in { "UICorner", "UIStroke", "UI%.corner", "UI%.label", "TextScaled", "TextSize", "GameArt", "Color3%.fromRGB", "UI%.Colors" } do
			t.check(game .. " has no " .. banned, not string.find(source, banned))
		end
	end

	-- Every element has a function (card arcade-polish-live, R-0033 criterion 11): Basket Toss draws no bare steel post beside its
	-- backboard, and its power stack carries a word; Brick Buddies' heart tab is shown only from two balls.
	local tossSource = fs.readFile("src/client/Games/BasketToss.luau")
	t.check("Basket Toss draws no bare post", not string.find(tossSource, "local post", 1, true) and not string.find(tossSource, "put(post,", 1, true))
	t.check("Basket Toss labels its power meter", string.find(tossSource, "meterWord", 1, true) ~= nil)
	local brickSource = fs.readFile("src/client/Games/BrickBuddies.luau")
	t.check("Brick Buddies takes its tab parts from BrickHud.tabs", string.find(brickSource, "BrickHud.tabs(", 1, true) ~= nil)
	t.check("Brick Buddies hides the tab picture when it holds nothing", string.find(brickSource, "tabImage.Visible = show.tab", 1, true) ~= nil)
	t.check("Brick Buddies never moves its stats (no Position write on a stat)", not string.find(brickSource, "flameTab", 1, true))
	t.check("the plaques mark only the stage under them", string.find(brickSource, 'SetAttribute("IntendedScope", "inside")', 1, true) ~= nil)
	local volleySource = fs.readFile("src/client/Games/SpellVolley.luau")
	t.check("Bagel Tennis keeps the bagel hidden under the intro card", string.find(volleySource, "not out and not introUp()", 1, true) ~= nil)

	-- The tab's parts (BrickHud.tabs): with one ball and no streak NOTHING shows, not even the tab; the heart never shows alone with
	-- nothing to say, and the tab never has an empty half.
	local BrickHud = t.load("src/shared/BrickHud.luau")
	local from = H.Streak.ShowFrom
	local function parts(balls: number, streak: number): string
		local x = BrickHud.tabs(balls, streak, from)
		return ("%s%s%s"):format(if x.tab then "T" else "-", if x.heart then "H" else "-", if x.flame then "F" else "-")
	end
	t.equal("one ball, no streak: no tab at all", parts(1, 0), "---")
	t.equal("one ball, a streak one short of showing: no tab", parts(1, from - 1), "---")
	t.equal("two balls, no streak: the heart", parts(2, 0), "TH-")
	t.equal("one ball, a streak: the flame and the heart beside it", parts(1, from), "THF")
	t.equal("two balls, a streak: both", parts(3, from + 5), "THF")
	t.equal("no ball counted yet, no streak: no tab", parts(0, 0), "---")

	-- The plaques (BrickHud.plaqueAt) on every device: both exist, sit on the grid inside the screen, and touch no stat, strip, Leave key,
	-- chip or the field; the side columns hold them where there are columns, else the wall above and below the field.
	local function overlaps(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end
	for _, dev in { { 750, 323, "columns" }, { 401, 720, "bands" }, { 1375, 974, "columns" } } do
		local L = Layout.compute("BrickBuddies", { w = dev[1], h = dev[2] })
		local tag = ("Brick Buddies plaques %dx%d"):format(dev[1], dev[2])
		for index = 1, 2 do
			local at = BrickHud.plaqueAt(index, L.screen, L.field, H.Bar)
			t.check(tag .. " #" .. index .. " exists", at ~= nil)
			if at then
				t.check(tag .. " #" .. index .. " is on the screen's 3 px grid", (at.x - L.screen.x) % 3 == 0 and (at.y - L.screen.y) % 3 == 0)
				t.check(
					tag .. " #" .. index .. " is inside the screen",
					at.x >= L.screen.x and at.y >= L.screen.y and at.x + at.w <= L.screen.x + L.screen.w and at.y + at.h <= L.screen.y + L.screen.h
				)
				t.check(tag .. " #" .. index .. " is off the field", not overlaps(at, L.field))
				for _, strip in L.strips do
					t.check(tag .. " #" .. index .. " is off the strip " .. strip.name, not overlaps(at, strip))
				end
				for _, slot in L.slots do
					t.check(tag .. " #" .. index .. " is off the stat " .. slot.slot, not overlaps(at, slot))
				end
				t.check(tag .. " #" .. index .. " is off the Leave key", not overlaps(at, L.leave))
				if L.chip then
					t.check(tag .. " #" .. index .. " is off the tournament chip", not overlaps(at, L.chip))
				end
				local side = at.x + at.w <= L.field.x or at.x >= L.field.x + L.field.w
				t.check(tag .. " #" .. index .. " is in the " .. dev[3], side == (dev[3] == "columns"))
			end
		end
	end
	t.equal("a screen with no wall holds no plaque", BrickHud.plaqueAt(1, { x = 0, y = 0, w = 300, h = 200 }, { x = 0, y = 39, w = 300, h = 122 }, 39), nil)

	-- The three client-replay games on the shell (card arcade-replay-2d): presentation only. Each keeps the line that reports to the
	-- server (the replay contract spec pins the rest), draws no round shape, text size, raw colour or tween of its own, takes input
	-- over the whole screen or through the shell's keycaps, and wires its juice as the brief says.
	local replay = {
		Snake = {
			send = "ctx.send(payload)",
			wired = { ":score(", ":streak(", ":nearMiss(", ":flash(", "wallBlock", "shell.panel.InputBegan", ':setStat("best"' },
		},
		BasketToss = {
			send = "ctx.send({ shot = { t, shot.angle, shot.power } })",
			wired = { ":score(", ":streak(", ":nearMiss(", ":flash(", "shell.panel.InputBegan", ':setStat("time"', "basketToss.power" },
		},
		RunEscape = {
			send = "ctx.send(payload)",
			wired = { ":score(", ":streak(", ":nearMiss(", ":flash(", "shell.pads.L", "shell.pads.R", "shell.panel.InputBegan", ':setStat("time"' },
		},
		-- The two 3D games (card arcade-replay-3d): billboard sprites on the shell. Racers has the near-miss word and no streak; Snack Drop
		-- is full-bleed (its play stays below layout.safeTop and clear of the move keycap) and shows the shell's panel.
		MountainRacers = {
			send = "ctx.send({ inputs = pending, upTo = c.tick })",
			wired = {
				":nearMiss(",
				":flash(",
				'stat("place"',
				'stat("speed"',
				'stat("progress"',
				"shell.pads.L",
				"shell.pads.R",
				"shell.panel.InputBegan",
				"Billboard.project",
				"ArcadeNear.racerPass",
				"showWindow",
				"WindowFocusReleased",
			},
			never = { ":streak(", ":score(" },
		},
		SnackDrop = {
			send = "ctx.send({ samples = pending })",
			wired = {
				":score(",
				":streak(",
				":nearMiss(",
				":flash(",
				"shell.pads.L",
				'stat("time"',
				'stat("best"',
				"safeTop",
				"Billboard.snackRegion",
				"Billboard.fitArena",
				"task.defer",
				"WindowFocusReleased",
				"ArcadeNear.whoosh",
				"shell.leaveButton",
			},
			never = { "shell.panel.Visible", "UI.button(", "ScreenGui" },
		},
	}
	for game, rule in replay do
		local source = fs.readFile("src/client/Games/" .. game .. ".luau")
		t.check(game .. " keeps its send line", string.find(source, rule.send, 1, true) ~= nil)
		for _, call in rule.wired do
			t.check(game .. " calls " .. call, string.find(source, call, 1, true) ~= nil)
		end
		for _, banned in
			{
				"UICorner",
				"UIStroke",
				"UI%.corner",
				"UI%.stroke",
				"UI%.label",
				"UI%.chunkyButton",
				"TextScaled",
				"TextSize",
				"GameArt",
				"Color3%.fromRGB",
				"UI%.Colors",
				"TweenService",
			}
		do
			t.check(game .. " has no " .. banned, not string.find(source, banned))
		end
		t.check(game .. " sends no score of its own", not string.find(source, "ctx.send({ score", 1, true))
		for _, call in rule.never or {} do
			t.check(game .. " has no " .. call, string.find(source, call, 1, true) == nil)
		end
	end

	-- Streaks and combos: only the named games, rising thresholds, ComboUp on a tier, ComboBreak once on a long break.
	local tiers = H.Streak.Tiers
	local rising = true
	for i = 2, #tiers do
		rising = rising and tiers[i] > tiers[i - 1]
	end
	t.check("the streak tiers rise", rising and #tiers >= 3)
	t.check("the flame shows from 2 at the earliest", H.Streak.ShowFrom >= 2)
	for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "BrickBuddies" } do
		t.check(game .. " shows a streak", H.Streak.Games[game] == true)
	end
	for _, game in { "MountainRacers", "SpellVolley" } do
		t.check(game .. " shows no streak", H.Streak.Games[game] == nil)
	end
	t.equal("a tier reached is ComboUp", Rules.streakEvent(tiers[1] - 1, tiers[1], tiers, H.Streak.BreakAt), "up")
	t.equal("inside a tier is quiet", Rules.streakEvent(tiers[1], tiers[1] + 1, tiers, H.Streak.BreakAt), nil)
	t.equal("a long streak that breaks is ComboBreak", Rules.streakEvent(H.Streak.BreakAt, 0, tiers, H.Streak.BreakAt), "break")
	t.equal("a short streak that breaks is quiet", Rules.streakEvent(H.Streak.BreakAt - 1, 0, tiers, H.Streak.BreakAt), nil)
	t.equal("a streak of 1 is not shown", Rules.streakShown(1, H.Streak.ShowFrom), false)
	t.equal("a streak of 2 is shown", Rules.streakShown(2, H.Streak.ShowFrom), true)

	-- Every scoring event has a named sound that exists, and the six new sound names have stand-ins that exist.
	local sfx = fs.readFile("src/client/Sfx.luau")
	for game, events in H.Events do
		t.check(game .. " names a near-miss word", #events.near > 0 and #events.near <= 9)
		t.check(game .. "'s score sound exists", string.find(sfx, events.score .. " =", 1, true) ~= nil)
	end
	for _, name in { "ComboUp", "ComboBreak", "NearMiss", "Swish", "Boost", "Fanfare" } do
		local standIn = H.NewSounds[name]
		t.check(name .. " plays an existing sound until Daniel approves its id", standIn ~= nil and string.find(sfx, standIn .. " =", 1, true) ~= nil)
	end

	-- Motion: the intro's bulbs and every blink stay under the flash limit; the pop is stepped in whole steps.
	t.check("the intro bulbs chase under the flash limit", H.IntroBulbHz <= Config.GameShell.MaxFlashHz)
	t.check("pops step in whole art pixels", H.PopRise % 3 == 0 and H.PopSteps >= 3)
	t.check("a pressed keycap drops 2 art pixels", H.PressDrop == 6)
	t.check("the nudge is small and short", H.NudgePx <= 3 and H.NudgeSeconds <= 0.2)

	-- ===== R-0041 (card ui-arcade-followups) =====

	-- UI-39: Brick Buddies' rainbow wall is dimmed outside the field by Config.ArcadeHud.WallDim of Void, so the brightest stripe is no
	-- brighter than 45 percent of the field's brick colours; the veil never lies on the field, never leaves the screen, and is drawn before
	-- the field's bevel (which stays full colour).
	t.equal("the wall dim is 0.60", H.WallDim, 0.60)
	t.check("a veil of that opacity leaves at most 45 percent of a stripe's brightness", 1 - H.WallDim <= 0.45)
	for _, dev in { { 750, 323 }, { 401, 720 }, { 1375, 974 }, { 1032, 1317 } } do
		local L = Layout.compute("BrickBuddies", { w = dev[1], h = dev[2] })
		local sw, sh = L.screen.w, L.screen.h
		local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
		local ops = Scenery.build("BrickBuddies", sw, sh, f)
		local tag = ("Brick Buddies %dx%d: "):format(dev[1], dev[2])
		local veils, lastTile, firstVeil, bevel = 0, 0, nil, nil
		for i, op in ops do
			if op.op == "tile" then
				lastTile = i
			elseif op.op == "bevel" and not bevel then
				bevel = i
			elseif op.op == "dim" then
				veils += 1
				firstVeil = firstVeil or i
				t.check(tag .. "veil " .. veils .. " is Void at WallDim", op.color == "Void" and op.alpha == H.WallDim)
				t.check(
					tag .. "veil " .. veils .. " is inside the screen and on the grid",
					op.x >= 0 and op.y >= 0 and op.x + op.w <= sw and op.y + op.h <= sh and op.x % 3 == 0 and op.y % 3 == 0
				)
				t.check(tag .. "veil " .. veils .. " is off the field", not (op.x < f.x + f.w and f.x < op.x + op.w and op.y < f.y + f.h and f.y < op.y + op.h))
			end
		end
		t.check(tag .. "the wall is veiled (" .. veils .. " veils)", veils >= 2 and veils <= 4)
		t.check(
			tag .. "the veils come after the wall's tiles and before the field's bevel",
			firstVeil ~= nil and firstVeil > lastTile and bevel ~= nil and bevel > firstVeil
		)
		local plan = Scenery.plan("BrickBuddies", sw, sh, f, function(sheet: string, name: string)
			local r = Data.Sheets[sheet].rects[name]
			return r[3], r[4]
		end, Layout.bands(L, "Brick Buddies"))
		t.check(tag .. "the stage stays under the instance budget with the veils", Scenery.count(plan) <= H.StageBudget)
	end
	-- the other games draw no veil (it is Brick Buddies' wall only)
	for _, game in Layout.games() do
		if game ~= "BrickBuddies" then
			local L = Layout.compute(game, { w = 750, h = 323 })
			local ops = Scenery.build(game, L.screen.w, L.screen.h, { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h })
			local veils = 0
			for _, op in ops do
				if op.op == "dim" then
					veils += 1
				end
			end
			t.equal(game .. " draws no veil", veils, 0)
		end
	end

	-- UI-40 and UI-38 in the client's source: the Leave key is drawn from rectangles (no 33 px sprite scaled up), in its own tab; the pads
	-- carry their words; Basket Toss paints the deck's POWER meter from the same value as its own stack; Snake's words are the layout's.
	do
		local hud = fs.readFile("src/client/GameHud.luau")
		local shell = fs.readFile("src/client/ArcadeShell.luau")
		t.check(
			"GameHud draws the keycap from rectangles (no leaveUp or padUp sprite)",
			not string.find(hud, "leaveUp", 1, true) and not string.find(hud, "padUp", 1, true) and string.find(hud, "X_CELLS", 1, true) ~= nil
		)
		t.check("a pressed key sinks onto its shadow and the shadow goes", string.find(hud, "shadow.Visible = not down", 1, true) ~= nil)
		t.check("the shell draws the Leave tab with GameHud.keyTab", string.find(shell, "GameHud.keyTab(", 1, true) ~= nil)
		t.check("the shell gives every pad its word", string.find(shell, "pad.icon, nil, pad.word", 1, true) ~= nil)
		t.check("the COMBO decal shows and hides with its stat", string.find(shell, "decal.front.Visible, decal.shadow.Visible = shown, shown", 1, true) ~= nil)
		local toss = fs.readFile("src/client/Games/BasketToss.luau")
		t.check(
			"Basket Toss paints the deck meter from the same segment colours",
			string.find(toss, "deckMeter.segs[k]", 1, true) ~= nil and string.find(toss, "seg.BackgroundColor3", 1, true) ~= nil
		)
		t.check("the arcade shell's meter is built from the layout's Meter rect", string.find(shell, "self.layout.by.Meter", 1, true) ~= nil)
		t.check("Basket Toss asks the shell for the deck meter", string.find(toss, "shell:powerMeter(", 1, true) ~= nil)
	end

	-- The deck's POWER meter carries its word (R-0041): the shell's meter is built here for real on a fake panel (client modules load
	-- under Lune once Sfx finds a SoundService instance) and the word must be a drawn label on the plate, on the upright phone.
	do
		local roblox = require("@lune/roblox")
		t.loader.install({
			services = { SoundService = roblox.Instance.new("Folder") },
			game = {},
			env = {
				-- UI.make and GameHud pass a parent to Instance.new; Lune wants a real instance, so the stub services are skipped
				Instance = {
					new = function(class, parent)
						local made = roblox.Instance.new(class)
						if typeof(parent) == "Instance" then
							made.Parent = parent
						end
						return made
					end,
				},
			},
		})
		local ok, err = pcall(function()
			local Shell = t.load("src/client/ArcadeShell.luau")
			local Layout = t.load("src/shared/ArcadeLayout.luau")
			local Copy = t.load("src/shared/GameCopy.luau")
			t.equal("the POWER word is POWER", Copy.arcade.power, "POWER")
			local panel = roblox.Instance.new("Frame")
			local layout = Layout.compute("BasketToss", { w = 401, h = 720 })
			local meter = Shell.powerMeter({ layout = layout, panel = panel }, 10)
			t.check("the deck meter is built on the upright phone", meter ~= nil and #meter.segs == 10)
			local plate = panel:FindFirstChild("PowerMeter")
			local word = plate and plate:FindFirstChild("Word")
			t.check("the meter plate holds a drawn Word label", word ~= nil and word:IsA("TextLabel"))
			t.equal("the word drawn on the deck meter reads POWER", word and word.Text, "POWER")
			t.check("the word is a visible label with a size", word ~= nil and word.Visible and word.TextTransparency < 1 and word.Size.X.Offset > 0)
		end)
		t.loader.uninstall()
		t.check("the deck meter builds without an error" .. (if ok then "" else ": " .. tostring(err)), ok)
	end
	t.equal("a plaque is 120 wide where the column allows", t.load("src/shared/BrickHud.luau").PlaqueWMax, 120)
end
