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
	for _, dev in { { 750, 323 }, { 401, 720 }, { 1375, 974 } } do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = dev[1], h = dev[2] })
			local f = { x = L.field.x - L.screen.x, y = L.field.y - L.screen.y, w = L.field.w, h = L.field.h }
			local plan = Scenery.plan(game, L.screen.w, L.screen.h, f, sizeOf)
			local count = Scenery.count(plan)
			local tag = ("%s %dx%d"):format(game, dev[1], dev[2])
			t.check(tag .. ": the stage makes " .. count .. " instances, at most " .. H.StageBudget, count <= H.StageBudget)
			local hidden = 0
			for _, e in plan do
				if e.op == "tile" and game ~= "SpellVolley" and e.x >= f.x and e.y >= f.y and e.x + e.w <= f.x + f.w and e.y + e.h <= f.y + f.h then
					hidden += 1
				end
			end
			t.equal(tag .. ": no tile region lies wholly under the field", hidden, 0)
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
			wired = { ":score(", ":streak(", ":nearMiss(", ":flash(", ":intro(", "highFive", "showLifeTab" },
			never = {},
		},
	}
	for game, rule in live do
		local source = fs.readFile("src/client/Games/" .. game .. ".luau")
		t.check(game .. " keeps its send payload", string.find(source, rule.send, 1, true) ~= nil)
		t.check(game .. " keeps the 30 Hz send rate", string.find(source, "sendAcc >= 1 / 30", 1, true) ~= nil)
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
	t.check(
		"Brick Buddies shows the heart tab from two balls",
		string.find(fs.readFile("src/client/Games/BrickBuddies.luau"), "showLifeTab(life >= 2)", 1, true) ~= nil
	)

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
end
