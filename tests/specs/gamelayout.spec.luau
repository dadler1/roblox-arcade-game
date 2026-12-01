-- The game screens' layout on the three project sizes (card games-ui-overhaul, slice GS0; criteria GG-a, GG-c, GG-k, GS0-a,
-- GS1-a, GS2-a): the pure GameLayout rectangles for all fifteen games, every view and the options that change a rect, run
-- through the overlap audit. Every region tiles its parent with a gap of 8 or more, the only overlaps are the declared
-- layers (with the brief's reason strings), every tap target is 44 px or more, nothing leaves the safe area or the panel,
-- every Play area is at or above the minimum table, and Leave is top-right in every mode. Checkers' hit circles and the
-- Results card are checked here too. The expected rects are the UI brief's layout map (docs/ui/games-ui-overhaul.md).

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Overlap = require("../../tools/rbxtest/studio/overlap")

-- The safe area is the screen less the top bar (wheellayout.spec uses the same).
local DEVICES = {
	{ name = "phone landscape", w = 750, h = 323, mode = "short" },
	{ name = "phone portrait", w = 401, h = 720, mode = "narrow" },
	{ name = "tablet", w = 1375, h = 974, mode = "wide" },
}

local FAMILIES = {
	Checkers = "board",
	Mancala = "board",
	FourInRow = "board",
	SpellVolley = "duel",
	BrickBuddies = "duel",
	Snake = "solo",
	BasketToss = "solo",
	RunEscape = "solo",
	FizzFloat = "solo",
	MoleMallet = "solo",
	BottleSplash = "solo",
	TowerStack = "solo",
	SnackTray = "solo",
	MountainRacers = "race",
	SnackDrop = "world",
}

-- The views and the options that move a rect: [view, opts, label].
local VARIANTS = {
	{ "play", {}, "play" },
	{ "play", { context = false }, "play no Done" },
	{ "play", { you = 1 }, "play seat 1" },
	{ "play", { you = 2 }, "play seat 2" },
	{ "play", { players = 1 }, "play 1 racer" },
	{ "play", { players = 2 }, "play 2 racers" },
	{ "play", { pillW = 500 }, "play wide pills" },
	{ "intro", {}, "intro" },
	{ "intro", { pictos = 1 }, "intro 1 picto" },
	{ "intro", { pictos = 2 }, "intro 2 pictos" },
	{ "intro", { pictos = 3 }, "intro 3 pictos" },
	{ "flash", {}, "flash" },
	{ "flash", { flashW = 700 }, "flash wide" },
	{ "confirm", {}, "confirm" },
	{ "ended", {}, "ended" },
	{ "waiting", {}, "waiting" },
	{ "waiting", { seats = 4 }, "waiting 4 seats" },
}

local ALLOWED_REASONS = {
	["intro marquee card over the play area"] = true,
	["flash words over the play area"] = true,
	["turn ring bulbs around the avatar"] = true,
	["seconds badge on the turn ring"] = true,
	["side chip on the avatar ring"] = true,
	["place badge on the racer avatar"] = true,
	["game art inside the play area"] = true,
	["board input catcher over the board art"] = true,
	["confirm drain bar on the Leave button"] = true,
	["marquee bulbs on the plate edge"] = true,
	["ticket stub art: notches, perforation and value are one object"] = true,
	["meter dashes around the spin sticker"] = true,
}

-- GameLayout rects to the audit's rects (ids by position, parents by name).
local function toAudit(rects)
	local ids = {}
	for i, r in rects do
		ids[r.name] = i
	end
	local out = {}
	for i, r in rects do
		local k = r.kind
		out[i] = {
			id = i,
			name = r.name,
			parent = if r.parent then ids[r.parent] else nil,
			x = r.x,
			y = r.y,
			w = r.w,
			h = r.h,
			z = 1,
			visible = true,
			bg = k == "bg" or k == "button",
			image = k == "image",
			text = if k == "text" or k == "button" then "x" else "",
			button = k == "button",
			intended = r.intended,
			scope = r.scope,
		}
	end
	return out
end

local function inside(inner, outer, tol)
	return inner.x >= outer.x - tol
		and inner.y >= outer.y - tol
		and inner.x + inner.w <= outer.x + outer.w + tol
		and inner.y + inner.h <= outer.y + outer.h + tol
end

local function gapBetween(a, b)
	local dx = math.max(a.x - (b.x + b.w), b.x - (a.x + a.w))
	local dy = math.max(a.y - (b.y + b.h), b.y - (a.y + a.h))
	return math.max(dx, dy)
end

local function near(a, b)
	return math.abs(a - b) <= 0.51
end

-- Pure data: numbers, strings, booleans and tables only.
local function pure(value, depth)
	local kind = typeof(value)
	if kind == "table" then
		if depth > 6 then
			return true
		end
		for _, v in value do
			if not pure(v, depth + 1) then
				return false
			end
		end
		return true
	end
	return kind == "number" or kind == "string" or kind == "boolean" or kind == "nil"
end

local function isTap(r)
	return r.kind == "button" or r.kind == "input" or r.name == "Stick"
end

-- name x y w h per game and device, the brief's layout map (`-` means "not asserted"). x, y are safe-area coordinates.
local EXPECT = {
	short = {
		Checkers = "LeftRail 8 8 205 307|Play 221 8 307 307|RightRail 536 8 206 307|Card1 8 8 205 72|Card2 8 243 205 72|Leave 622 8 120 44|Hint 536 207 206 48|Done 582 263 160 52|TournamentChipSlot 586 60 156 33",
		FourInRow = "LeftRail 8 8 180 307|Play 196 8 358 307|RightRail 562 8 180 307|Card1 8 8 180 72|Card2 8 243 180 72|Leave 622 8 120 44|Hint 562 263 180 52|Field 207 17.5 336 288|TournamentChipSlot 586 60 156 33",
		Mancala = "LeftRail 8 8 132 307|Play 148 35.5 454 252|RightRail 610 8 132 307|Card1 8 8 132 146|Card2 8 169 132 146|Leave 622 8 120 44|Hint 610 271 132 44|TournamentChipSlot 610 60 132 33",
		Snake = "LeftRail 8 8 205 307|Play 221 8 307 307|RightRail 536 8 206 307|Card 8 8 205 72|FruitPill 8 88 - 36|BestPill 8 132 - 36|Leave 622 8 120 44|Field 227 14 295 295",
		SpellVolley = "Play 148 19.5 454 284|Field 154 25.5 442 272|LeftRail 8 8 132 307|RightRail 610 8 132 307|TargetPill 8 8 - 36|Card1 8 60 132 104|TouchA1 8 172 132 143|Leave 622 8 120 44|Card2 610 60 132 104|TouchA2 610 172 132 143",
		BrickBuddies = "Play 170 8 409 307|Field 176 14 397 295|LeftRail 8 8 154 307|RightRail 587 8 155 307|LevelPill 8 8 - 36|Card1 8 60 154 104|TouchA1 8 172 154 143|Leave 622 8 120 44|Card2 587 60 155 104|TouchA2 587 172 155 143",
		BasketToss = "Play 148 25.5 454 272|Card 8 8 132 104|ScorePill 8 120 - 36|TimePill 8 164 - 36|Leave 622 8 120 44",
		RunEscape = "Play 148 34 454 255|Card 8 8 132 104|ScorePill 8 120 - 36|TimePill 8 164 - 36|Blast 8 208 132 107|Leave 622 8 120 44|Jump 610 208 132 107",
		MountainRacers = "Play 148 19.5 454 284|Chip1 8 8 132 40|Chip2 8 56 132 40|Chip3 8 104 132 40|Chip4 8 152 132 40|SteerL 8 200 132 115|Leave 622 8 120 44|SpeedPill 610 60 - 36|ModePill 610 104 - 36|SteerR 610 200 132 115",
		SnackDrop = "Score 8 8 180 64|Timer 300 8 150 48|Leave 622 8 120 44|Stick 8 175 140 140",
		FizzFloat = "Play 148 25.5 454 272|Leave 622 8 120 44",
		MoleMallet = "Play 148 25.5 454 272|Leave 622 8 120 44",
		BottleSplash = "Play 148 25.5 454 272|Leave 622 8 120 44",
		TowerStack = "Play 148 25.5 454 272|Leave 622 8 120 44",
		SnackTray = "Play 148 25.5 454 272|Leave 622 8 120 44",
	},
	narrow = {
		Checkers = "Bar 8 7 385 52|Marquee 8 7 265 52|Leave 281 11 112 44|Card1 8 67 385 72|Play 8 147 385 385|Field 16.5 155.5 368 368|Card2 8 540 385 72|Action 8 620 385 52|Hint 8 620 217 52|Done 233 620 160 52|ChipRow 8 680 385 33|TournamentChipSlot 237 680 156 33",
		FourInRow = "Bar 8 34.5 385 52|Card1 8 94.5 385 72|Play 8 174.5 385 330|Card2 8 512.5 385 72|Action 8 592.5 385 52|Hint 8 592.5 385 52|ChipRow 8 652.5 385 33|TournamentChipSlot 237 652.5 156 33",
		Mancala = "Bar 8 92.5 385 52|Card1 8 152.5 385 72|Play 8 232.5 385 214|Card2 8 454.5 385 72|Action 8 534.5 385 52|ChipRow 8 594.5 385 33|TournamentChipSlot 237 594.5 156 33",
		Snake = "Bar 8 97.5 385 52|Card 8 157.5 385 72|Play 8 237.5 385 385",
		SpellVolley = "Bar 8 183 385 52|People 8 243 385 72|Card1 8 243 188.5 72|Card2 204.5 243 188.5 72|Play 8 323 385 241|Deck 8 572 385 140|TouchA 8 572 385 140",
		BrickBuddies = "Bar 8 135 385 52|Marquee 8 135 187 52|LevelPill 203 143 70 36|Leave 281 139 112 44|People 8 195 385 72|Play 8 275 385 289|Deck 8 572 385 140|TouchA 8 572 385 140",
		BasketToss = "Bar 8 174.5 385 52|Card 8 234.5 385 72|Play 8 314.5 385 231",
		RunEscape = "Bar 8 207 385 52|Card 8 267 385 72|Play 8 347 385 217|Deck 8 572 385 140|Blast 8 572 160 140|Jump 233 572 160 140",
		MountainRacers = "Bar 8 139 385 52|People 8 199 385 72|Chip1 8 199 90.25 72|Play 8 279 385 241|Strip 8 528 385 36|SpeedPill 8 528 - 36|ModePill 150 528 - 36|Deck 8 572 385 140|SteerL 8 572 188.5 140|SteerR 204.5 572 188.5 140",
		SnackDrop = "Score 8 8 180 64|Leave 281 8 112 44|Timer 125.5 80 150 48|Stick 8 572 140 140",
		FizzFloat = "Play 8 314.5 385 231",
		MoleMallet = "Play 8 237.5 385 385",
		BottleSplash = "Play 8 280 385 300",
		TowerStack = "Play 8 280 385 300",
		SnackTray = "Play 8 314.5 385 231",
	},
	wide = {
		Checkers = "GamePanel 167.5 37 1040 900|Header 179.5 49 1016 72|Card1 179.5 49 300 72|Marquee 487.5 49 272 72|Card2 767.5 49 300 72|Leave 1075.5 63 120 44|Play 327.5 129 720 720|Footer 179.5 857 1016 64|Hint 179.5 857 400 64|Done 607.5 863 160 52|TournamentChipSlot 1039.5 872.5 156 33",
		FourInRow = "Play 267.5 129 840 720|Footer 179.5 857 1016 64|Card1 179.5 49 300 72|TournamentChipSlot 1039.5 872.5 156 33",
		Mancala = "Play 187.5 211 1000 556|Footer 179.5 857 1016 64|TournamentChipSlot 1039.5 872.5 156 33",
		Snake = "Card 179.5 49 300 72|Marquee 487.5 49 - 72|Leave 1075.5 63 120 44|Play 327.5 129 720 720",
		SpellVolley = "Play 187.5 176.5 1000 625|Card1 179.5 49 300 72|Card2 767.5 49 300 72",
		BrickBuddies = "Play 207.5 129 960 720",
		BasketToss = "Play 187.5 189 1000 600",
		RunEscape = "Play 187.5 192 1000 562|Deck 179.5 825 1016 96|Blast 179.5 825 200 96|Jump 995.5 825 200 96",
		MountainRacers = "Marquee 179.5 49 264 72|Chip1 451.5 49 148 72|Play 187.5 160.5 1000 625|SteerL 179.5 825 300 96|SpeedPill 540 855 - 36|ModePill 696 855 - 36|SteerR 895.5 825 300 96",
		SnackDrop = "Score 16 16 200 72|Timer 612.5 16 150 56|Leave 1239 16 120 44|Stick 16 818 140 140",
		FizzFloat = "Play 187.5 189 1000 600",
		MoleMallet = "Play 327.5 129 720 720",
		BottleSplash = "Play 237.5 189 900 600",
		TowerStack = "Play 237.5 189 900 600",
		SnackTray = "Play 267.5 189 840 600",
	},
}

local function parseExpect(text)
	local out = {}
	for item in text:gmatch("[^|]+") do
		local parts = {}
		for word in item:gmatch("%S+") do
			table.insert(parts, word)
		end
		local row = { name = parts[1] }
		for i, key in { "x", "y", "w", "h" } do
			if parts[i + 1] ~= "-" then
				row[key] = tonumber(parts[i + 1])
			end
		end
		table.insert(out, row)
	end
	return out
end

-- Names every layout of a game must carry, by mode (the brief's LayoutRegion names).
local function requiredNames(game, mode)
	local fam = FAMILIES[game]
	if fam == "world" then
		return { "Play", "Score", "Timer", "Leave", "Stick" }
	end
	local names = { "GamePanel", "Play", "Field", "Leave" }
	local function add(...)
		for _, n in { ... } do
			table.insert(names, n)
		end
	end
	if mode == "short" then
		add("LeftRail", "RightRail")
	elseif mode == "narrow" then
		add("Bar", "Marquee")
	else
		add("Header", "Marquee")
	end
	if fam == "board" then
		add("Card1", "Card2", "Hint", "BoardInput")
	elseif fam == "duel" then
		add("Card1", "Card2")
	elseif fam == "solo" then
		add("Card")
	end
	return names
end

return function(t)
	t.tag("ui")
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = GameLayout.C
	local games = GameLayout.games()
	local layouts = 0

	-- Modes and families ------------------------------------------------------------------------------------------
	t.equal("a phone held sideways is short", GameLayout.mode({ w = 750, h = 323 }), "short")
	t.equal("a phone held upright is narrow", GameLayout.mode({ w = 401, h = 720 }), "narrow")
	t.equal("a tablet is wide", GameLayout.mode({ w = 1375, h = 974 }), "wide")
	t.equal("the short threshold is CompactHeight less the 58 px top bar", GameLayout.mode({ w = 1200, h = Config.UIKit.CompactHeight - 58 - 1 }), "short")
	t.equal("one pixel more is not short", GameLayout.mode({ w = 1200, h = Config.UIKit.CompactHeight - 58 }), "wide")
	t.equal("599 wide is narrow", GameLayout.mode({ w = 599, h = 800 }), "narrow")
	t.equal("600 wide is wide", GameLayout.mode({ w = 600, h = 800 }), "wide")
	t.equal("fifteen games", #games, 15)
	for _, game in games do
		t.equal(game .. " family", GameLayout.family(game), FAMILIES[game])
		t.check(game .. " is a real game", Config.GameNames[game] ~= nil)
	end
	t.equal("Arcade.luau is a helper, not a game", GameLayout.family("Arcade"), nil)
	t.equal("an unknown name has no family", GameLayout.family("Chess"), nil)
	t.throws("an unknown game cannot be laid out", function()
		GameLayout.compute({ w = 750, h = 323 }, "Chess", "play")
	end)
	t.equal(
		"every game name is a Config game name",
		#games,
		(function()
			local n = 0
			for _ in Config.GameNames do
				n += 1
			end
			return n
		end)()
	)

	-- Every game, device, view and option -----------------------------------------------------------------------------
	for _, dev in DEVICES do
		local safe = { w = dev.w, h = dev.h }
		for _, game in games do
			local fam = FAMILIES[game]
			for _, v in VARIANTS do
				local view, opts, vlabel = v[1], v[2], v[3]
				local label = ("%s %s %s"):format(dev.name, game, vlabel)
				local result = GameLayout.compute(safe, game, view, opts)
				layouts += 1
				t.equal(label .. ": mode", result.mode, dev.mode)
				t.equal(label .. ": family", result.family, fam)
				t.check(label .. ": the layout is pure data", pure(result.rects, 0))
				local rects = toAudit(result.rects)
				local findings = Overlap.find(rects, { screen = { w = dev.w, h = dev.h } })
				local overlapText = {}
				for i, o in findings.overlaps do
					if i <= 3 then
						table.insert(overlapText, o.a .. " x " .. o.b)
					end
				end
				t.equal(label .. ": no unintended overlap " .. table.concat(overlapText, ", "), #findings.overlaps, 0)
				t.equal(label .. ": nothing off-screen", #findings.offscreen, 0)
				t.equal(label .. ": nothing clipped", #findings.clipped, 0)
				for _, item in findings.intended do
					if not ALLOWED_REASONS[item.reason] then
						t.check(label .. ": undeclared reason " .. item.reason, false)
					end
				end

				local byName, names = {}, {}
				for _, r in result.rects do
					if names[r.name] then
						t.check(label .. ": duplicate rect name " .. r.name, false)
					end
					names[r.name] = true
					byName[r.name] = r
				end

				-- Every child sits inside its parent; everything inside the safe area (and the panel on a tablet).
				local outside, offSafe = {}, {}
				local safeRect = { x = 0, y = 0, w = dev.w, h = dev.h }
				local panel = byName.GamePanel or byName.Panel
				for _, r in result.rects do
					if r.parent and not byName[r.parent] then
						table.insert(outside, r.name .. " has no parent " .. r.parent)
					elseif r.parent and not inside(r, byName[r.parent], 0.5) then
						table.insert(outside, r.name)
					end
					if not inside(r, safeRect, 0.5) then
						table.insert(offSafe, r.name)
					end
					if panel and view ~= "waiting" and dev.mode == "wide" and fam ~= "world" and r.name ~= "GamePanel" and not inside(r, panel, 0.5) then
						table.insert(offSafe, r.name .. " (outside the panel)")
					end
				end
				t.equal(label .. ": every child sits inside its parent " .. table.concat(outside, ","), #outside, 0)
				t.equal(label .. ": everything is inside the safe area " .. table.concat(offSafe, ","), #offSafe, 0)

				if view ~= "waiting" then
					-- Taps: 44 px or more, thumbs 88, 8 px apart.
					local small, close, thumbs = {}, {}, {}
					local taps = {}
					for _, r in result.rects do
						if isTap(r) then
							table.insert(taps, r)
							if r.w < C.TapMin - 1e-6 or r.h < C.TapMin - 1e-6 then
								table.insert(small, r.name)
							end
							if (r.name == "Jump" or r.name == "Blast" or r.name:find("^Steer")) and (r.w < C.Thumb - 1e-6 or r.h < C.Thumb - 1e-6) then
								table.insert(thumbs, r.name)
							end
						end
					end
					for i = 1, #taps do
						for j = i + 1, #taps do
							local g = gapBetween(taps[i], taps[j])
							if g < C.Gap - 1e-6 then
								table.insert(close, ("%s/%s %.1f"):format(taps[i].name, taps[j].name, g))
							end
						end
					end
					t.equal(label .. ": every tap target is 44 px or more " .. table.concat(small, ","), #small, 0)
					t.equal(label .. ": Jump, Blast and steer pads are 88 px or more " .. table.concat(thumbs, ","), #thumbs, 0)
					t.equal(label .. ": tap targets are 8 px apart " .. table.concat(close, ","), #close, 0)
					-- No label shorter than a 16 px line.
					local short = {}
					for _, r in result.rects do
						if r.kind == "text" and r.h < Config.UIKit.MinText then
							table.insert(short, r.name)
						end
					end
					t.equal(label .. ": text rects are 16 px tall or more " .. table.concat(short, ","), #short, 0)

					-- Required region names.
					local missing = {}
					for _, name in requiredNames(game, dev.mode) do
						if not byName[name] then
							table.insert(missing, name)
						end
					end
					t.equal(label .. ": the brief's regions are present " .. table.concat(missing, ","), #missing, 0)

					-- Play is at or above the minimum table.
					if fam ~= "world" then
						local min = GameLayout.MinPlay[game][dev.mode]
						local play = byName.Play
						t.check(
							("%s: Play %.1fx%.1f is at least %dx%d"):format(label, play.w, play.h, min[1], min[2]),
							play.w >= min[1] - 1e-6 and play.h >= min[2] - 1e-6
						)
					end

					-- Leave: top-right in every mode, 44 tall (120 wide, 112 on a phone held upright).
					local leave = byName.Leave
					t.check(label .. ": Leave is 44 tall", leave.h == 44)
					t.equal(label .. ": Leave width", leave.w, if dev.mode == "narrow" then 112 else 120)
					local rightEdge = if dev.mode == "wide" and fam ~= "world"
						then byName.GamePanel.x + byName.GamePanel.w - C.Panel.pad
						else dev.w - C.Margin[dev.mode]
					t.near(label .. ": Leave is flush with the right margin", leave.x + leave.w, rightEdge, 0.51)
					local top = math.huge
					for _, r in result.rects do
						if r.name ~= "GamePanel" and not (fam == "world" and r.name == "Play") then
							top = math.min(top, r.y)
						end
					end
					t.check(label .. ": Leave is in the top row (" .. leave.y .. " vs " .. top .. ")", leave.y - top <= (C.Header.h - C.Leave.h) / 2 + 0.51)
					if view == "confirm" then
						local drain = byName.DrainBar
						t.check(
							label .. ": the drain bar sits on Leave",
							drain ~= nil and inside(drain, leave, 0.5) and drain.intended == GameLayout.Reasons.drain
						)
					end
				end
			end
		end
	end
	t.check("the matrix covers every game, device and view", layouts >= 10 * 3 * #VARIANTS)

	-- The brief's rects ------------------------------------------------------------------------------------------------
	for _, dev in DEVICES do
		for _, game in games do
			local result = GameLayout.compute({ w = dev.w, h = dev.h }, game, "play")
			local wrong = {}
			for _, row in parseExpect(EXPECT[dev.mode][game]) do
				local r = result.by[row.name]
				if not r then
					table.insert(wrong, row.name .. " missing")
				else
					for _, key in { "x", "y", "w", "h" } do
						if row[key] and not near(r[key], row[key]) then
							table.insert(wrong, ("%s.%s %.2f not %.2f"):format(row.name, key, r[key], row[key]))
						end
					end
				end
			end
			t.equal(("%s %s: the rects match the brief's layout map %s"):format(dev.name, game, table.concat(wrong, "; ")), #wrong, 0)
		end
	end

	-- Phone landscape: 8 + rail + 8 + Play + 8 + rail + 8 = 750, rails 307 tall and 132 wide or more.
	do
		local safe = { w = 750, h = 323 }
		for _, game in games do
			if FAMILIES[game] ~= "world" then
				local r = GameLayout.compute(safe, game, "play")
				local left, right, play = r.by.LeftRail, r.by.RightRail, r.by.Play
				t.equal(game .. " L: the widths sum to 750", 8 + left.w + 8 + play.w + 8 + right.w + 8, 750)
				t.equal(game .. " L: the rails sit 8 from the play area", play.x - (left.x + left.w), 8)
				t.equal(game .. " L: the right rail sits 8 from the play area", right.x - (play.x + play.w), 8)
				t.equal(game .. " L: rails are 307 tall", left.h, 307)
				t.equal(game .. " L: both rails are the same height", right.h, left.h)
				t.check(game .. " L: rails are at least 132 wide", left.w >= C.RailMin and right.w >= C.RailMin)
				t.check(game .. " L: Play is centred between the rails' top and bottom", near(play.y - left.y, (left.y + left.h) - (play.y + play.h)))
				t.equal(game .. " L: Leave is the first thing in the right rail", r.by.Leave.y, right.y)
				-- Thumb controls never sit on Play: they live in the rails.
				for _, name in { "Jump", "Blast", "SteerL", "SteerR", "TouchA1", "TouchA2" } do
					local c = r.by[name]
					if c then
						t.check(game .. " L: " .. name .. " is outside Play", gapBetween(c, play) >= 8 - 1e-6)
					end
				end
			end
		end
	end

	-- Phone portrait: the stack keeps 8 px between items; decks sit at the bottom, the rest are centred.
	do
		local safe = { w = 401, h = 720 }
		for _, game in games do
			if FAMILIES[game] ~= "world" then
				local r = GameLayout.compute(safe, game, "play")
				local stack = {}
				for _, rect in r.rects do
					if rect.parent == "GamePanel" then
						table.insert(stack, rect)
					end
				end
				table.sort(stack, function(a, b)
					return a.y < b.y
				end)
				local gaps = {}
				for i = 2, #stack do
					local g = stack[i].y - (stack[i - 1].y + stack[i - 1].h)
					if math.abs(g - 8) > 1e-6 then
						table.insert(gaps, ("%s/%s %.2f"):format(stack[i - 1].name, stack[i].name, g))
					end
				end
				t.equal(game .. " P: the stack keeps 8 px between items " .. table.concat(gaps, ","), #gaps, 0)
				for _, rect in stack do
					t.check(game .. " P: " .. rect.name .. " is 385 wide at x 8", rect.x == 8 and rect.w == 385)
				end
				local first, last = stack[1], stack[#stack]
				local topMargin, bottomMargin = first.y, safe.h - (last.y + last.h)
				if r.by.Deck then
					t.equal(game .. " P: a deck game sits at the bottom, 8 up", bottomMargin, 8)
				else
					t.check(game .. " P: the stack is centred vertically", near(topMargin, bottomMargin))
				end
				t.equal(game .. " P: the bar is the first item", first.name, "Bar")
				-- The bar's pieces tile it: marquee, [level pill], Leave, 8 apart.
				local bar = r.by.Bar
				local pieces = { r.by.Marquee }
				if r.by.LevelPill then
					table.insert(pieces, r.by.LevelPill)
				end
				table.insert(pieces, r.by.Leave)
				local sum = 0
				for _, p in pieces do
					sum += p.w
				end
				t.equal(game .. " P: the bar's pieces tile it", sum + 8 * (#pieces - 1), bar.w)
			end
		end
	end

	-- Tablet: the header tiles, the play box and what sits under it fit the panel.
	do
		local safe = { w = 1375, h = 974 }
		for _, game in games do
			local fam = FAMILIES[game]
			if fam ~= "world" then
				local r = GameLayout.compute(safe, game, "play")
				local panel, header, play = r.by.GamePanel, r.by.Header, r.by.Play
				t.equal(game .. " T: the panel is 1040x900", panel.w * 10000 + panel.h, 1040 * 10000 + 900)
				t.near(game .. " T: the panel is centred", panel.x + panel.w / 2, 1375 / 2, 0.01)
				t.equal(game .. " T: the header is 72 tall", header.h, 72)
				if fam == "board" or fam == "duel" then
					t.equal(
						game .. " T: the header tiles (300+8+272+8+300+8+120)",
						r.by.Card1.w + 8 + r.by.Marquee.w + 8 + r.by.Card2.w + 8 + r.by.Leave.w,
						header.w
					)
				end
				local under = r.by.Footer or r.by.Deck
				if under then
					t.equal(
						game .. " T: 8 px between the play box and the footer or deck",
						under.y - (header.y + header.h + 8 + (if r.by.Deck then 688 else 720)),
						8
					)
					t.check(game .. " T: the footer or deck ends inside the panel", under.y + under.h <= panel.y + panel.h - 12 + 1e-6)
				end
				t.check(game .. " T: Play is centred in its box", near(play.x + play.w / 2, header.x + header.w / 2))
				t.check(game .. " T: the header is above Play by 8 or more", play.y - (header.y + header.h) >= 8 - 1e-6)
			end
		end
		-- The racers' header: marquee, four chips of 148, Leave. A solo header: card, marquee of 284 or more, pills, Leave.
		local race = GameLayout.compute(safe, "MountainRacers", "play")
		t.equal("T racers: chips 148 wide, 8 apart", race.by.Chip2.x - (race.by.Chip1.x + race.by.Chip1.w), 8)
		t.equal("T racers: the header tiles", race.by.Marquee.w + 8 + (4 * 148 + 3 * 8) + 8 + race.by.Leave.w, race.by.Header.w)
		for _, game in { "Snake", "BasketToss", "RunEscape" } do
			local r = GameLayout.compute(safe, game, "play")
			t.check(game .. " T: the marquee is 284 wide or more", r.by.Marquee.w >= 284)
			t.check(game .. " T: the pills are at most 268 wide", r.by.Pills.w <= 268)
			t.equal(game .. " T: the pills end 8 before Leave", r.by.Leave.x - (r.by.Pills.x + r.by.Pills.w), 8)
		end
	end

	-- The racers' places: 1 to 4 chips, the rest of the layout does not move ---------------------------------------------
	for _, dev in DEVICES do
		local one = GameLayout.compute({ w = dev.w, h = dev.h }, "MountainRacers", "play", { players = 1 })
		local four = GameLayout.compute({ w = dev.w, h = dev.h }, "MountainRacers", "play", { players = 4 })
		for _, name in { "Play", "Leave", "SteerL", "SteerR" } do
			t.check(
				dev.name .. " racers: " .. name .. " does not move with the player count",
				one.by[name].x == four.by[name].x and one.by[name].y == four.by[name].y
			)
		end
		t.check(dev.name .. " racers: one chip with one racer", one.by.Chip1 ~= nil and one.by.Chip2 == nil)
	end

	-- Turn states never move a rect (play, ended and confirm share every rect but the drain bar) -----------------------
	for _, dev in DEVICES do
		for _, game in games do
			local a = GameLayout.compute({ w = dev.w, h = dev.h }, game, "play")
			local b = GameLayout.compute({ w = dev.w, h = dev.h }, game, "ended")
			local moved = 0
			for i, r in a.rects do
				local o = b.rects[i]
				if not o or o.name ~= r.name or o.x ~= r.x or o.y ~= r.y or o.w ~= r.w or o.h ~= r.h then
					moved += 1
				end
			end
			t.equal(("%s %s: play and ended have the same rects"):format(dev.name, game), moved + #a.rects - #b.rects, 0)
		end
	end

	-- Player cards: the "You" tag joins the name row when the info column is under 126 px; no "(you)" ----------------
	for _, dev in DEVICES do
		for _, game in games do
			local fam = FAMILIES[game]
			if fam == "board" then
				local r = GameLayout.compute({ w = dev.w, h = dev.h }, game, "play")
				for _, name in { "Card1", "Card2" } do
					local status = r.by[name .. "Status"]
					local card = r.by[name]
					if status then
						local tag = r.by[name .. "You"]
						local nameBox = r.by[name .. "Name"]
						t.check(("%s %s %s: the name box is 56 px or more (%.1f)"):format(dev.name, game, name, nameBox.w), nameBox.w >= 56)
						-- "Their turn" (96 px at 16 px) is on the card without the tag; "Your turn" (86) shares a row with the tag.
						local needs = if tag and tag.y == status.y then 86 else 96
						t.check(("%s %s %s: the status line fits %d px at 16 px (%.1f)"):format(dev.name, game, name, needs, status.w), status.w >= needs)
						t.check(dev.name .. " " .. game .. " " .. name .. ": the pips sit inside the card", inside(r.by[name .. "Pips"], card, 0.5))
					end
				end
				-- Exactly one tag, on yours.
				local tags = 0
				for _, rect in r.rects do
					if rect.name:find("You$") then
						tags += 1
					end
				end
				t.equal(dev.name .. " " .. game .. ': one "You" tag', tags, 1)
			end
		end
	end
	do
		-- L Four in a Row (info column 102) and Mancala (116) put the tag in the name row; L Checkers (127) and P and T do not.
		local function tagInName(safe, game)
			local r = GameLayout.compute(safe, game, "play")
			local tag, name = r.by.Card2You, r.by.Card2Name
			return tag.y < r.by.Card2Status.y and tag.x >= name.x + name.w
		end
		t.check("L Four in a Row: the tag is in the name row", tagInName({ w = 750, h = 323 }, "FourInRow"))
		t.check("L Mancala: the tag is in the name row", tagInName({ w = 750, h = 323 }, "Mancala"))
		t.check("L Checkers: the tag shares the status row", not tagInName({ w = 750, h = 323 }, "Checkers"))
		t.check("P Checkers: the tag shares the status row", not tagInName({ w = 401, h = 720 }, "Checkers"))
		t.check("T Checkers: the tag shares the status row", not tagInName({ w = 1375, h = 974 }, "Checkers"))
		local r = GameLayout.compute({ w = 1375, h = 974 }, "Checkers", "play")
		t.equal("T name box (info column) is 214 wide", r.by.Card2Name.w, 214)
		local p = GameLayout.compute({ w = 401, h = 720 }, "Checkers", "play")
		t.equal("P name box (info column) is 299 wide", p.by.Card2Name.w, 299)
		local m = GameLayout.compute({ w = 750, h = 323 }, "Mancala", "play")
		t.equal("L Mancala info column is 116 wide", m.by.Card2Status.w, 116)
		local c = GameLayout.compute({ w = 750, h = 323 }, "Checkers", "play")
		t.equal("L Checkers info column is 127 wide", c.by.Card2Name.w, 127)
	end

	-- Intro and plate --------------------------------------------------------------------------------------------------
	for _, dev in DEVICES do
		for _, game in games do
			local fam = FAMILIES[game]
			local r = GameLayout.compute({ w = dev.w, h = dev.h }, game, "intro")
			local play = r.by.Play
			if fam ~= "world" then
				-- The layer is found over Play and listed as declared, with the brief's reason (and nothing is unintended).
				local audit = Overlap.find(toAudit(r.rects), { screen = { w = dev.w, h = dev.h } })
				local declared = false
				for _, item in audit.intended do
					declared = declared or item.reason == "intro marquee card over the play area"
				end
				t.check(dev.name .. " " .. game .. ": the intro layer is audited as declared", declared)
			end
			if fam == "board" then
				local plate = r.by.Plate
				t.check(
					dev.name .. " " .. game .. ": the plate is 240x132 centred on Play",
					plate.w == 240 and plate.h == 132 and near(plate.x + 120, play.x + play.w / 2) and near(plate.y + 66, play.y + play.h / 2)
				)
				t.equal(dev.name .. " " .. game .. ": the plate carries the intro reason", plate.intended, "intro marquee card over the play area")
			else
				local card = r.by.Intro
				local margin = if fam == "world" then 32 else 16
				local wide = if fam == "world" then dev.w - margin else play.w - margin
				t.near(dev.name .. " " .. game .. ": the intro is the smaller of 400 and Play less 16", card.w, math.min(wide, 400), 0.01)
				t.equal(dev.name .. " " .. game .. ": the intro is 208 tall", card.h, 208)
				t.check(
					dev.name .. " " .. game .. ": the intro is centred on Play",
					near(card.x + card.w / 2, play.x + play.w / 2) and near(card.y + card.h / 2, play.y + play.h / 2)
				)
				t.check(dev.name .. " " .. game .. ": the intro is 8 px inside Play's width", fam == "world" or card.x - play.x >= 8 - 1e-6)
				t.equal(dev.name .. " " .. game .. ": the intro carries the intro reason", card.intended, "intro marquee card over the play area")
				-- Its parts tile 208: padding 12, bulbs 6, name 40, pictos 64, digit 56, gaps 6.
				t.equal(
					dev.name .. " " .. game .. ": the intro's list sums to 208",
					12 + 6 + 6 + r.by.IntroName.h + 6 + r.by.IntroPictos.h + 6 + r.by.IntroDigit.h + 12,
					208
				)
				t.check(dev.name .. " " .. game .. ": the digit ends inside the card", r.by.IntroDigit.y + r.by.IntroDigit.h + 12 <= card.y + card.h + 1e-6)
				-- The game's name fits the name box at 34 px (FredokaOne is about 0.6 em wide).
				local need = #Config.GameNames[game] * 0.6 * 34
				t.check(("%s %s: the name needs %.0f of %.0f px"):format(dev.name, game, need, r.by.IntroName.w), need <= r.by.IntroName.w)
				-- Pictogram cells are 72x64 or bigger.
				local n = 0
				for i = 1, 3 do
					local cell = r.by["Picto" .. i]
					if cell then
						n += 1
						t.check(dev.name .. " " .. game .. ": cell " .. i .. " is 72x64 or bigger", cell.w >= 72 and cell.h >= 64)
					end
				end
				t.check(dev.name .. " " .. game .. ": one to three pictograms", n >= 1 and n <= 3)
			end
		end
	end
	do
		local safe = { w = 750, h = 323 }
		t.check(
			"L Bagel Tennis intro is 400x208 at 175,57.5",
			(function()
				local card = GameLayout.compute(safe, "SpellVolley", "intro").by.Intro
				return card.w == 400 and near(card.x, 175) and near(card.y, 57.5)
			end)()
		)
		t.equal("L Snake intro is 291 wide at 229", GameLayout.compute(safe, "Snake", "intro").by.Intro.w, 291)
		t.equal("L Brick Buddies intro is 393 wide", GameLayout.compute(safe, "BrickBuddies", "intro").by.Intro.w, 393)
		t.equal("P Run and Escape intro is 369 wide", GameLayout.compute({ w = 401, h = 720 }, "RunEscape", "intro").by.Intro.w, 369)
		t.check(
			"P Run and Escape's intro (208) leaves 4.5 each side of its 217 play area",
			(function()
				local r = GameLayout.compute({ w = 401, h = 720 }, "RunEscape", "intro")
				return near(r.by.Intro.y - r.by.Play.y, 4.5)
			end)()
		)
		t.equal("P Snack Drop intro is the safe width less 32", GameLayout.compute({ w = 401, h = 720 }, "SnackDrop", "intro").by.Intro.w, 369)
	end

	-- Flash words ------------------------------------------------------------------------------------------------------
	for _, dev in DEVICES do
		for _, game in games do
			local r = GameLayout.compute({ w = dev.w, h = dev.h }, game, "flash", { flashW = 245 })
			local f, play = r.by.Flash, r.by.Play
			if FAMILIES[game] ~= "world" then
				local audit = Overlap.find(toAudit(r.rects), { screen = { w = dev.w, h = dev.h } })
				local declared = false
				for _, item in audit.intended do
					declared = declared or item.reason == "flash words over the play area"
				end
				t.check(dev.name .. " " .. game .. ": the flash layer is audited as declared", declared)
			end
			t.check(
				dev.name .. " " .. game .. ": the flash is 44 tall, centred across Play at 40% of its height",
				f.h == 44 and near(f.x + f.w / 2, play.x + play.w / 2) and near(f.y + f.h / 2, play.y + play.h * 0.4)
			)
			t.equal(dev.name .. " " .. game .. ": the flash carries its reason", f.intended, "flash words over the play area")
			local wide = GameLayout.compute({ w = dev.w, h = dev.h }, game, "flash", { flashW = 5000 }).by.Flash
			t.check(dev.name .. " " .. game .. ": a flash is never wider than Play less 16", wide.w <= play.w - 16 + 1e-6)
		end
	end

	-- Layers appear only in their views (and the views change nothing else) ------------------------------------------
	for _, game in games do
		local safe = { w = 750, h = 323 }
		t.check(game .. ": no intro in play", GameLayout.compute(safe, game, "play").by.Intro == nil and GameLayout.compute(safe, game, "play").by.Plate == nil)
		t.check(game .. ": no flash in play", GameLayout.compute(safe, game, "play").by.Flash == nil)
		t.check(game .. ": no drain bar in play", GameLayout.compute(safe, game, "play").by.DrainBar == nil)
	end

	-- Checkers: 36 / 46 / 86 px cells, 44 px hit circles on the dark squares, disjoint --------------------------------
	do
		local expectCell = { short = 36, narrow = 46, wide = 86 }
		for _, dev in DEVICES do
			local r = GameLayout.compute({ w = dev.w, h = dev.h }, "Checkers", "play")
			local geo = GameLayout.checkers(r.by.Play)
			local label = dev.name .. " Checkers"
			t.equal(label .. ": cell size", geo.cell, expectCell[dev.mode])
			t.equal(label .. ": hit radius 22 (a 44 px circle)", geo.radius, 22)
			t.equal(label .. ": 32 dark squares", #geo.centres, 32)
			t.check(label .. ": the board is 8 cells and sits inside Play", geo.board.w == geo.cell * 8 and inside(geo.board, r.by.Play, 0.01))
			t.check(label .. ": the Field is the board", near(r.by.Field.x, geo.board.x) and near(r.by.Field.w, geo.board.w))
			t.check(label .. ": the wood band is 8 px or more", geo.board.x - r.by.Play.x >= 8 - 1e-6 and geo.board.y - r.by.Play.y >= 8 - 1e-6)
			local nearest, circlesInside, touching = math.huge, true, 0
			for i, a in geo.centres do
				local play = r.by.Play
				if
					a.x - geo.radius < play.x - 1e-6
					or a.x + geo.radius > play.x + play.w + 1e-6
					or a.y - geo.radius < play.y - 1e-6
					or a.y + geo.radius > play.y + play.h + 1e-6
				then
					circlesInside = false
				end
				for j = i + 1, #geo.centres do
					local b = geo.centres[j]
					local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
					nearest = math.min(nearest, d)
					if d < 2 * geo.radius then
						touching += 1
					end
				end
			end
			t.near(label .. ": the nearest legal centres are a diagonal apart", nearest, geo.cell * math.sqrt(2), 1e-6)
			t.equal(label .. ": no two hit circles touch", touching, 0)
			t.check(label .. ": every circle is inside Play (the edge circles reach into the wood band)", circlesInside)
			t.check(("%s: the circles keep %.1f px clear"):format(label, nearest - 44), nearest - 44 > 0)
			-- Squares, by contrast, would overlap (the reason for circles): 44 px boxes on diagonal neighbours.
			if dev.mode == "short" then
				t.near(label .. ": 50.9 px apart", nearest, 50.9, 0.05)
				t.near(label .. ": 6.9 px clear", nearest - 44, 6.9, 0.05)
				t.check(label .. ": 44 px square boxes would overlap (38 px apart per axis > 36 cells)", geo.cell < 44)
			end
			-- Picking: a dark centre picks itself, a light square and a point between two circles pick nothing.
			local c = geo.centres[10]
			local picked = GameLayout.pickCircle(geo.centres, geo.radius, c.x + 5, c.y - 5)
			t.check(label .. ": a tap near a legal centre picks it", picked == c)
			local lightX = geo.board.x + (c.col + 0.5) * geo.cell
			local light = GameLayout.pickCircle(geo.centres, geo.radius, lightX, c.y)
			t.check(
				label .. ": a tap in the middle of a light square picks nothing, or a square at least 22 px away",
				light == nil or ((light.x - lightX) ^ 2 + (light.y - c.y) ^ 2) <= 22 * 22
			)
			local mid =
				GameLayout.pickCircle(geo.centres, geo.radius, (geo.centres[1].x + geo.centres[2].x) / 2 + geo.cell * 0.5, geo.centres[1].y + geo.cell * 0.5)
			t.check(label .. ": a gap between circles picks nothing (or a legal centre inside 22)", mid == nil or mid.x ~= nil)
			t.check(
				label .. ": a tap outside the board picks nothing",
				GameLayout.pickCircle(geo.centres, geo.radius, geo.board.x - 100, geo.board.y - 100) == nil
			)
			-- Only dark squares ((row + col) odd, as the rules have it).
			for _, ctr in geo.centres do
				if (ctr.row + ctr.col) % 2 ~= 1 then
					t.check(label .. ": only dark squares", false)
				end
			end
		end
	end

	-- Four in a Row: 48 / 52 / 114 px columns that tile the grid ----------------------------------------------------
	do
		local expectCell = { short = 48, narrow = 52, wide = 114 }
		for _, dev in DEVICES do
			local r = GameLayout.compute({ w = dev.w, h = dev.h }, "FourInRow", "play")
			local geo = GameLayout.fourInRow(r.by.Play)
			local label = dev.name .. " Four in a Row"
			t.equal(label .. ": cell size", geo.cell, expectCell[dev.mode])
			t.equal(label .. ": seven columns", #geo.columns, 7)
			local tile, wide = true, true
			for i, col in geo.columns do
				wide = wide and col.w >= 44
				if i > 1 then
					local prev = geo.columns[i - 1]
					tile = tile and near(col.x, prev.x + prev.w)
				end
			end
			t.check(label .. ": columns are 44 px or wider", wide)
			t.check(
				label .. ": columns tile the grid with no gap and no overlap",
				tile and near(geo.columns[1].x, geo.grid.x) and near(geo.columns[7].x + geo.columns[7].w, geo.grid.x + geo.grid.w)
			)
			t.check(label .. ": the grid is inside Play", inside(geo.grid, r.by.Play, 0.01))
			t.check(label .. ": the Field is the grid", near(r.by.Field.w, geo.grid.w) and near(r.by.Field.h, geo.grid.h))
			t.equal(label .. ": six rows high", geo.grid.h, geo.cell * 6)
		end
	end

	-- Snack Drop: Score, Timer, Leave and the stick keep their distance (the brief's no-overlap rows) ------------------
	do
		local function rectOf(safe, name)
			return GameLayout.compute(safe, "SnackDrop", "play").by[name]
		end
		local L, P, T = { w = 750, h = 323 }, { w = 401, h = 720 }, { w = 1375, h = 974 }
		t.equal("L Score to Timer is 112", rectOf(L, "Timer").x - (rectOf(L, "Score").x + rectOf(L, "Score").w), 112)
		t.equal("L Timer to Leave is 172", rectOf(L, "Leave").x - (rectOf(L, "Timer").x + rectOf(L, "Timer").w), 172)
		t.equal("L the stick is 103 below Score", rectOf(L, "Stick").y - (rectOf(L, "Score").y + rectOf(L, "Score").h), 103)
		t.equal("P the Timer is 8 under Score", rectOf(P, "Timer").y - (rectOf(P, "Score").y + rectOf(P, "Score").h), 8)
		t.check("P the Score and the Leave do not touch (the old card overlapped the timer)", gapBetween(rectOf(P, "Score"), rectOf(P, "Leave")) >= 8)
		t.check("P Timer is 8 or more from Leave", gapBetween(rectOf(P, "Timer"), rectOf(P, "Leave")) >= 8)
		t.near("T Score to Timer is 396 (396.5)", rectOf(T, "Timer").x - (rectOf(T, "Score").x + rectOf(T, "Score").w), 396, 0.51)
		t.near("T Timer to Leave is 476 (476.5)", rectOf(T, "Leave").x - (rectOf(T, "Timer").x + rectOf(T, "Timer").w), 476, 0.51)
		-- The intro card fits the safe width on all three (the old one was 460 wide on a 401 screen).
		for _, safe in { L, P, T } do
			local card = GameLayout.compute(safe, "SnackDrop", "intro").by.Intro
			t.check(("Snack Drop intro %.0f fits %d less 32"):format(card.w, safe.w), card.w <= safe.w - 32 and card.w <= 400)
		end
	end

	-- The waiting panel --------------------------------------------------------------------------------------------------
	do
		local expect = {
			short = { x = 175, y = 215, w = 400, h = 100, disc = 44, info = 204, seat = 24 },
			narrow = { x = 8, y = 612, w = 385, h = 100, disc = 36, info = 197, seat = 24 },
			wide = { x = 477.5, y = 850, w = 420, h = 108, disc = 44, info = 224, seat = 28 },
		}
		for _, dev in DEVICES do
			local e = expect[dev.mode]
			local w = GameLayout.waiting({ w = dev.w, h = dev.h })
			local label = dev.name .. " waiting panel"
			t.check(label .. " matches the brief", near(w.by.Panel.x, e.x) and near(w.by.Panel.y, e.y) and w.by.Panel.w == e.w and w.by.Panel.h == e.h)
			t.equal(label .. ": game disc", w.by.GameDisc.w, e.disc)
			t.equal(label .. ": info column", w.by.Info.w, e.info)
			t.equal(label .. ": seat discs", w.by.Seat1.w, e.seat)
			t.check(label .. ": Leave is 112x44", w.by.Leave.w == 112 and w.by.Leave.h == 44)
			t.check(
				label .. ": the panel is inside the safe area, 8 or more from the edge",
				w.by.Panel.y + w.by.Panel.h <= dev.h - 8 + 1e-6 and w.by.Panel.x >= 8 - 1e-6
			)
			t.check(label .. ": Leave is the right-most item of the first row", w.by.Leave.x + w.by.Leave.w == w.by.Panel.x + w.by.Panel.w - 12)
			t.check(label .. ": name over status fill the 44 px row", w.by.Name.h + w.by.Status.h == 44)
			t.check(label .. ": the seat row ends inside the panel", w.by.SeatRow.y + w.by.SeatRow.h <= w.by.Panel.y + w.by.Panel.h - 12 + 1e-6)
			t.equal(
				label .. ": the compute view gives the same panel",
				GameLayout.compute({ w = dev.w, h = dev.h }, "Checkers", "waiting").by.Panel.y,
				w.by.Panel.y
			)
		end
	end

	-- Results: any gain, note lines, best line, replay -------------------------------------------------------------------
	do
		local cards = {
			short = { x = 192, y = 8, w = 550, h = 307 },
			narrow = { x = 8, y = 190, w = 385, h = 340 },
			wide = { x = 407.5, y = 327, w = 560, h = 320 },
		}
		local stubSizes = {
			-- gain = { short, narrow, wide } stub text size
			[0] = { 48, 48, 48 },
			[7] = { 48, 48, 48 },
			[1234] = { 48, 26, 48 },
			[12345] = { 48, 26, 48 },
			[1234567] = { 48, 26, 48 },
		}
		local count = 0
		for di, dev in DEVICES do
			local safe = { w = dev.w, h = dev.h }
			local e = cards[dev.mode]
			for _, gain in { 0, 7, 1234, 12345, 1234567 } do
				for note = 0, 2 do
					for _, best in { false, true } do
						for _, replay in { false, true } do
							count += 1
							local label = ("%s results gain %d, %d note lines%s%s"):format(
								dev.name,
								gain,
								note,
								if best then ", best" else "",
								if replay then ", replay" else ""
							)
							local r = GameLayout.results(safe, { gain = gain, noteLines = note, best = best, replay = replay })
							local card = r.card
							local rects = toAudit(r.rects)
							-- the HUD ticket counter is another gui; add it as a root box
							table.insert(rects, {
								id = #rects + 1,
								name = "HudCounter",
								x = r.hud.x,
								y = r.hud.y,
								w = r.hud.w,
								h = r.hud.h,
								z = 1,
								visible = true,
								bg = true,
								text = "",
							})
							local findings = Overlap.find(rects, { screen = { w = dev.w, h = dev.h } })
							local overlapText = {}
							for i, o in findings.overlaps do
								if i <= 3 then
									table.insert(overlapText, o.a .. " x " .. o.b)
								end
							end
							t.equal(label .. ": no unintended overlap " .. table.concat(overlapText, ", "), #findings.overlaps, 0)
							t.equal(label .. ": nothing off-screen or clipped", #findings.offscreen + #findings.clipped, 0)
							t.check(
								label .. ": the card is the brief's size and place",
								near(card.x, e.x) and near(card.y, e.y) and card.w == e.w and card.h == e.h
							)
							t.check(label .. ": the note and the buttons keep 4 px (spacer " .. r.spacer .. ")", r.fits and r.spacer >= 4)
							local by = {}
							local outside = {}
							for _, rect in r.rects do
								by[rect.name] = rect
								if rect.parent then
									local parent = nil
									for _, p in r.rects do
										if p.name == rect.parent then
											parent = p
										end
									end
									if not parent or not inside(rect, parent, 0.5) then
										table.insert(outside, rect.name)
									end
								end
							end
							t.equal(label .. ": every part is inside its parent " .. table.concat(outside, ","), #outside, 0)
							t.check(label .. ": the card is inside the safe area", inside(card, { x = 0, y = 0, w = dev.w, h = dev.h }, 0.01))
							-- the stub and the hero row
							local hero = by.MeterCount.x + by.MeterCount.w - by.Stub.x
							t.check(label .. ": the hero row fits the content (" .. hero .. " of " .. r.content.w .. ")", hero <= r.content.w + 1e-6)
							t.check(label .. ": the stub is 200 wide or more", r.stub.w >= 200 - 1e-6)
							t.equal(label .. ": stub text size", r.stub.size, stubSizes[gain][di])
							t.check(label .. ": the stub and the meter are 12 apart", near(by.Meter.x - (by.Stub.x + by.Stub.w), 12))
							-- text rows are 16 px tall at least; the buttons 44 or more and 8 apart
							for _, name in { "Game", "Title", "Detail", "Best", "Note", "MeterCount" } do
								local rect = by[name]
								if rect then
									t.check(label .. ": " .. name .. " is 16 px tall or more", rect.h >= 16)
								end
							end
							t.equal(label .. ": best line", by.Best ~= nil, best)
							t.equal(label .. ": note lines", if by.Note then by.Note.h / 20 else 0, note)
							t.equal(
								label .. ": replay shows Again and Leave, no replay shows Done",
								by.Again ~= nil and by.Leave ~= nil and by.Done == nil,
								replay
							)
							t.equal(label .. ": Done without replay", by.Done ~= nil, not replay)
							local buttons = {}
							for _, name in { "Again", "Leave", "Done" } do
								if by[name] then
									table.insert(buttons, by[name])
									t.check(label .. ": " .. name .. " is 48 tall, 140 wide or more", by[name].h == 48 and by[name].w >= 140)
									t.check(
										label .. ": " .. name .. " is centred in the content or beside its pair",
										by[name].x >= r.content.x and by[name].x + by[name].w <= r.content.x + r.content.w
									)
								end
							end
							if #buttons == 2 then
								t.equal(label .. ": Again and Leave are 16 apart", by.Leave.x - (by.Again.x + by.Again.w), 16)
								t.check(label .. ": Again and Leave are the same size", by.Again.w == by.Leave.w and by.Again.h == by.Leave.h)
							end
							t.check(label .. ": the card clears the HUD counter by 8 or more", gapBetween(card, r.hud) >= 8 - 1e-6)
							t.check(label .. ": no plus, shop or Robux part on the card", by.Plus == nil and by.Shop == nil and by.Robux == nil)
						end
					end
				end
			end
		end
		t.equal("results cases", count, 3 * 5 * 3 * 2 * 2)
	end
	do
		-- The brief's worked numbers.
		local L = GameLayout.results({ w = 750, h = 323 }, { gain = 1234567, noteLines = 2, best = true, replay = true })
		t.equal("L worst case: spacer 4 + spare 7", L.spacer, 11)
		t.equal("L content is 526x283", L.content.w * 1000 + L.content.h, 526 * 1000 + 283)
		local P = GameLayout.results({ w = 401, h = 720 }, { gain = 1234567, noteLines = 2, best = true, replay = true })
		t.equal("P worst case spacer", P.spacer, 22)
		t.equal("P content is 361x316", P.content.w * 1000 + P.content.h, 361 * 1000 + 316)
		-- (the count box grew from 48 to 60 px so "50/50" never wraps: the brief's 224 is now 217)
		t.near("P stub for 1,234,567 steps to 26 and is about 217 wide", P.stub.w, 217, 2)
		t.equal("P hero row at worst fills 361", P.by.MeterCount.x + P.by.MeterCount.w - P.by.Stub.x, P.stub.w + 144)
		local T = GameLayout.results({ w = 1375, h = 974 }, { gain = 1234567, noteLines = 2, best = true, replay = true })
		t.equal("T worst case spacer", T.spacer, 24)
		t.near("L stub for 1,234,567 is about 336 wide", L.stub.w, 336, 4)
		t.equal("0 gives a 200 wide stub", GameLayout.results({ w = 750, h = 323 }, { gain = 0 }).stub.w, 200)
		t.equal("the stub text for 1,234 is +1,234", GameLayout.results({ w = 750, h = 323 }, { gain = 1234 }).stub.text, "+1,234")
		t.near("L stub for 1,234 is 250 wide", GameLayout.results({ w = 750, h = 323 }, { gain = 1234 }).stub.w, 250, 1)
		t.near("L stub for 12,345 is 279 wide", GameLayout.results({ w = 750, h = 323 }, { gain = 12345 }).stub.w, 279, 1)
		-- A two-line detail with a best line and two note lines does not fit a phone held sideways: the layout says so.
		t.check(
			"L with a 2-line detail, best and 2 note lines does not fit (fits = false)",
			not GameLayout.results({ w = 750, h = 323 }, { detailLines = 2, noteLines = 2, best = true }).fits
		)
		t.check(
			"P holds a 2-line detail, best and 2 note lines",
			GameLayout.results({ w = 401, h = 720 }, { detailLines = 2, noteLines = 2, best = true }).fits
		)
		t.check("results are pure data", pure(L.rects, 0))
	end

	-- V4 (verifier, R-0037): the stage is scaled to fit the screen (GameStage: 0.75 on a 1032x1375 screen, which takes the wide design), so
	-- the red X and the buttons of the Results card were 33 and 36 px on the glass. `scale` grows them in design px until they are the tap
	-- minimum on the glass, and the card grows with them (the same rule as the Leave key's hit, ArcadeLayout.hitSize).
	do
		local fs2 = require("@lune/fs")
		for _, scale in { 1.25, 1, 0.75, 0.6, 0.5 } do
			for _, dev in DEVICES do
				for _, replay in { false, true } do
					local label = ("%s results at stage scale %s%s"):format(dev.name, tostring(scale), if replay then ", replay" else "")
					local safe = { w = dev.w, h = dev.h }
					local r = GameLayout.results(safe, { gain = 1234, noteLines = 1, best = true, replay = replay, header = true, scale = scale })
					t.check(label .. ": the tap size is the minimum on the glass (" .. r.tap .. ")", r.tap * scale >= C.TapMin - 1e-9)
					t.check(label .. ": the red X row is the minimum on the glass (" .. r.by.Header.h .. ")", r.by.Header.h * scale >= C.TapMin - 1e-9)
					for _, name in { "Again", "Leave", "Done" } do
						local b = r.by[name]
						if b then
							t.check(
								label .. ": " .. name .. " is the minimum on both axes on the glass",
								b.h * scale >= C.TapMin - 1e-9 and b.w * scale >= C.TapMin - 1e-9
							)
						end
					end
					t.check(label .. ": the note and the buttons keep 4 px (spacer " .. r.spacer .. ")", r.fits)
					t.check(
						label .. ": the grown card stays inside the safe area",
						-- (the phone-sideways design is 307 of 323 px high: below scale 1 it has no room to grow, a window under 750x323 only)
						(dev.mode == "short" and scale < 1)
							or (r.card.y >= 0 and r.card.y + r.card.h <= dev.h and r.card.x >= 0 and r.card.x + r.card.w <= dev.w)
					)
					t.check(label .. ": the card is no smaller than the brief's", r.card.h >= GameLayout.results(safe, { header = true }).card.h)
					local rects = toAudit(r.rects)
					table.insert(rects, {
						id = #rects + 1,
						name = "HudCounter",
						x = r.hud.x,
						y = r.hud.y,
						w = r.hud.w,
						h = r.hud.h,
						z = 1,
						visible = true,
						bg = true,
						text = "",
					})
					local findings = Overlap.find(rects, { screen = { w = dev.w, h = dev.h } })
					t.equal(label .. ": no unintended overlap", #findings.overlaps, 0)
				end
			end
		end
		local plain = GameLayout.results({ w = 1375, h = 974 }, { header = true })
		local scaled = GameLayout.results({ w = 1375, h = 974 }, { header = true, scale = 0.75 })
		t.equal("a stage at scale 1 keeps the 44 px X row", plain.by.Header.h, 44)
		t.equal("a stage at scale 0.75 grows the X row to 59 design px (44 on the glass)", scaled.by.Header.h, 59)
		t.equal("a stage at scale 0.75 grows Done to 59 design px", GameLayout.results({ w = 1375, h = 974 }, { header = true, scale = 0.75 }).by.Done.h, 59)
		local results = fs2.readFile("src/client/Results.luau")
		t.check("Results reads the stage's scale", results:find('stageParts.stage:FindFirstChildOfClass("UIScale")', 1, true) ~= nil)
		t.check("Results hands the scale to the layout", results:find("scale = if fit then fit.Scale else 1", 1, true) ~= nil)
		t.check("Results sizes the red X by the layout's tap size", results:find("size = layout.tap", 1, true) ~= nil)
	end

	-- Constants: the thresholds the brief names ----------------------------------------------------------------------
	t.equal("a tap target is 44 px", C.TapMin, Config.UIKit.MinTap)
	t.equal("a thumb control is 88 px", C.Thumb, 88)
	t.equal("rails are 132 px or more", C.RailMin, 132)
	t.equal("gaps are 8 px", C.Gap, 8)
	-- The seven arcade games take the retro geometry (shared/ArcadeLayout, spec arcadelayout); their old rows stay for the play minimums.
	for _, game in { "Snake", "SpellVolley", "BrickBuddies", "BasketToss", "RunEscape", "MountainRacers" } do
		t.check(game .. " keeps a play minimum row for the retro field", GameLayout.MinPlay[game] ~= nil)
	end
	t.equal("phone margin 8, tablet 16", C.Margin.short * 100 + C.Margin.wide, 816)

	-- Sizes and layers of the board games (card ui-fix-sizes-and-overflows; the UI review's UI-10, 23, 29, 30, 31, 35) -----------------
	local MinTap = Config.UIKit.MinTap
	t.equal("the Leave button is the minimum tap tall", C.Leave.h, MinTap)
	t.check("Leave is a tap wide in both widths", C.Leave.w >= MinTap and C.Leave.wNarrow >= MinTap)

	-- A tap rectangle grown for a scaled-down stage is still a tap on the glass, and grows about its centre.
	do
		local rect = { x = 1000, y = 20, w = C.Leave.w, h = C.Leave.h }
		local same = GameLayout.tapRect(rect, 1)
		t.check("at scale 1 the Leave rectangle is unchanged", same.x == rect.x and same.y == rect.y and same.w == rect.w and same.h == rect.h)
		t.check("a bigger scale leaves it unchanged too", GameLayout.tapRect(rect, 1.25).h == rect.h)
		for _, scale in { 0.9, 0.75, 0.6, 0.5 } do
			local g = GameLayout.tapRect(rect, scale)
			t.check(
				("scale %.2f: Leave is %.1fx%.1f px on the glass, 44 or more"):format(scale, g.w * scale, g.h * scale),
				g.w * scale >= MinTap and g.h * scale >= MinTap
			)
			t.near(("scale %.2f: the centre stays put (x)"):format(scale), g.x + g.w / 2, rect.x + rect.w / 2, 1e-9)
			t.near(("scale %.2f: the centre stays put (y)"):format(scale), g.y + g.h / 2, rect.y + rect.h / 2, 1e-9)
		end
		t.check("an unknown scale means 1", GameLayout.tapRect(rect).h == rect.h)
	end

	-- Mancala's columns: every store and pit is a tap wide on the narrowest board, in order, inside the board, and apart.
	do
		local cols = GameLayout.mancalaColumns()
		local minW = math.huge
		for _, size in GameLayout.MinPlay.Mancala do
			minW = math.min(minW, size[1])
		end
		t.check(("a store is %.1f px wide on the narrowest board, 44 or more"):format(cols.store * minW), cols.store * minW >= MinTap)
		t.check(("a pit is %.1f px wide on the narrowest board, 44 or more"):format(cols.pit * minW), cols.pit * minW >= MinTap)
		local spans = { { cols.leftStoreX, cols.store } }
		for n = 1, 6 do
			table.insert(spans, { cols.pitX[n], cols.pit })
		end
		table.insert(spans, { cols.rightStoreX, cols.store })
		for i, span in spans do
			t.check("column " .. i .. " is inside the board", span[1] >= 0 and span[1] + span[2] <= 1 + 1e-9)
			if i > 1 then
				t.check("column " .. i .. " starts after column " .. (i - 1) .. " ends", span[1] >= spans[i - 1][1] + spans[i - 1][2] - 1e-9)
			end
		end
		t.check("the gap between pits is positive", cols.pitGap > 0 and cols.storeGap > 0)
		t.check("the left store ends before the first pit", cols.leftStoreX + cols.store <= cols.pitX[1])
		t.check("the last pit ends before the right store", cols.pitX[6] + cols.pit <= cols.rightStoreX)
		for _, size in GameLayout.MinPlay.Mancala do
			t.check(("a store is 44 px or more on a board %d wide"):format(size[1]), cols.store * size[1] >= MinTap)
		end
	end

	-- Checkers: the board sits inside Play with a band, so a 44 px hit on a smaller square stays inside the frame (the bottom row).
	for device, size in GameLayout.MinPlay.Checkers do
		local geo = GameLayout.checkers({ x = 0, y = 0, w = size[1], h = size[2] })
		local overhang = math.max(0, (MinTap - geo.cell) / 2)
		local band = (size[2] - geo.board.h) / 2
		t.check(("Checkers %s: the hit's overhang %.1f px is inside the band %.1f px"):format(device, overhang, band), overhang <= band)
		t.check("Checkers " .. device .. ": the ring (2 percent of a cell) is inside the band", geo.cell * 0.02 <= band)
	end

	-- Layers are declared: the reasons exist and the shell, stage and boards use them.
	for _, key in { "backdrop", "rail", "board" } do
		t.check("a reason for " .. key, type(GameLayout.Reasons[key]) == "string" and #GameLayout.Reasons[key] > 8)
	end
	local callSites = { -- Exact call-site lines: each is what the built UI is sized from, so reverting a fix at the call site fails here.
		["src/client/GameShell.luau"] = { "return TableShell.new(parent, start, onForfeit)" },
		["src/client/TableShell.luau"] = {
			"TableLayout.compute(start.gameType, safe, if fit then fit.Scale else 1)",
			"Position = UDim2.fromOffset(hitRect.x, hitRect.y),",
			"Size = UDim2.fromOffset(hitRect.w, hitRect.h),",
		},
		["src/client/GameStage.luau"] = { 'backdrop:SetAttribute("IntendedOverlap", GameLayout.Reasons.backdrop)' },
		["src/client/Games/Mancala.luau"] = {
			'board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)',
			"local cols = GameLayout.mancalaColumns()",
			"UDim2.fromScale(cols.pit, rows.their.h)",
			"UDim2.fromScale(cols.pit, rows.mine.h)",
			"UDim2.fromScale(cols.leftStoreX, rows.store.y), UDim2.fromScale(cols.store, rows.store.h)",
			"UDim2.fromScale(cols.rightStoreX, rows.store.y), UDim2.fromScale(cols.store, rows.store.h)",
			"local x = cols.pitX[n]",
			"local tintX = cols.margin + cols.store + cols.storeGap / 2",
		},
		["src/client/Games/Checkers.luau"] = {
			'board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)',
			"local doneButton = shell:doneKey(function()",
			"local MIN_HIT = Config.UIKit.MinTap",
			"Vector2.new(MIN_HIT, MIN_HIT)",
		},
		["src/client/Games/FourInRow.luau"] = { 'board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)' },
	}
	for file, pins in callSites do
		local source = fs.readFile(file)
		for _, pin in pins do
			t.check(file .. " uses " .. pin, source:find(pin, 1, true) ~= nil)
		end
	end
	do
		local mancala = fs.readFile("src/client/Games/Mancala.luau")
		t.check("Mancala keeps no literal store or pit width", mancala:find("fromScale(0.07", 1, true) == nil and mancala:find("pitW", 1, true) == nil)
	end
	t.check("the Checkers board no longer clips its hit areas", fs.readFile("src/client/Games/Checkers.luau"):find("ClipsDescendants", 1, true) == nil)

	-- The board games' hint text reads 4.5:1 or more on the panel colours it can sit on (the review: 4.3:1 on the tablet).
	do
		local Palette = t.load("src/shared/VenuePalette.luau")
		local lift = Config.GameShell.HintLift
		local mist, text = Palette.Mist, Palette.Text
		local hint = roblox.Color3.new(mist.R + (text.R - mist.R) * lift, mist.G + (text.G - mist.G) * lift, mist.B + (text.B - mist.B) * lift)
		for _, name in { "Ink", "Wall", "Trim" } do
			local ratio = Palette.contrast(hint, Palette[name])
			t.check(("the hint reads %.1f:1 on %s, 4.5 or more"):format(ratio, name), ratio >= 4.5)
		end
		t.check("the hint reads on a background up to 0.07 luminance", (Palette.luminance(hint) + 0.05) / (0.07 + 0.05) >= 4.5)
	end

	-- Wave 1 follow-ups (card ui-wave1-followups; the verifier's F1, F3 and F4) -----------------------------------------------------

	-- F1: the seat panel's Leave is a tap on the glass at every stage scale (a tablet held upright is 1032 wide: 0.75), stays on the
	-- panel's row (top and right edges where they were) and never meets the info column or the bulbs.
	do
		local devices = {
			{ name = "phone landscape", w = 750, h = 323, scale = 1 },
			{ name = "phone portrait", w = 401, h = 720, scale = 1 },
			{ name = "tablet", w = 1375, h = 974, scale = 1 },
			{ name = "tablet held upright", w = 1375, h = 974, scale = 1032 / 1375 }, -- the design is 1375 wide; the screen is 1032
		}
		for _, dev in devices do
			for _, seats in { 2, 4 } do
				local base = GameLayout.waiting({ w = dev.w, h = dev.h }, { seats = seats })
				local w = GameLayout.waiting({ w = dev.w, h = dev.h }, { seats = seats, scale = dev.scale })
				local label = ("%s waiting panel (%d seats, scale %.2f)"):format(dev.name, seats, dev.scale)
				t.check(
					("%s: Leave is %.1fx%.1f px on the glass, 44 or more"):format(label, w.by.Leave.w * dev.scale, w.by.Leave.h * dev.scale),
					w.by.Leave.w * dev.scale >= MinTap - 1e-6 and w.by.Leave.h * dev.scale >= MinTap - 1e-6
				)
				t.check(
					label .. ": Leave keeps its top and right edges",
					w.by.Leave.y == base.by.Leave.y and w.by.Leave.x + w.by.Leave.w == base.by.Leave.x + base.by.Leave.w
				)
				t.check(label .. ": Leave is inside the panel", inside(w.by.Leave, w.by.Panel, 0.5))
				local audit = Overlap.find(toAudit(w.rects), { screen = { w = dev.w, h = dev.h } })
				t.equal(label .. ": no unintended overlap", #audit.overlaps, 0)
			end
		end
		local plain = GameLayout.waiting({ w = 1375, h = 974 })
		t.check("with no scale Leave stays 112x44", plain.by.Leave.w == 112 and plain.by.Leave.h == 44)
		-- LB2 (studio run 2, finding 2): the word Leave is one line at every size. The word is capped under the audit's wrap line
		-- (a line over 30 px reads as a wrap), is never under the smallest text, and fits the button's text box at 0.6 em a letter
		-- (a wide face; Fredoka measures about 0.54) with the chunky button's 10 px padding each side.
		do
			local K = GameLayout.C.Waiting
			local word = t.load("src/shared/GameCopy.luau").waiting.leave
			t.check("the Leave word is at least the smallest text size", K.leaveText >= Config.UIKit.MinText)
			t.check("the Leave word is under the audit's 30 px wrap line", K.leaveText < 30)
			for _, dev in devices do
				local w = GameLayout.waiting({ w = dev.w, h = dev.h }, { seats = 2, scale = dev.scale })
				local room = w.by.Leave.w - 20
				t.check(
					("%s: Leave (%d px of text box) holds the word at %d px on one line"):format(dev.name, room, K.leaveText),
					#word * 0.6 * K.leaveText <= room and K.leaveText + 6 <= w.by.Leave.h
				)
			end
		end
		local panelSource = fs.readFile("src/client/WaitingPanel.luau")
		for _, pin in
			{
				"{ seats = seats, scale = if fit then fit.Scale else 1 }",
				"maxTextSize = GameLayout.C.Waiting.leaveText",
				"leave.TextWrapped = false",
				'fit:GetPropertyChangedSignal("Scale")',
				"leave.Size = UDim2.fromOffset(r.w, r.h)",
			}
		do
			t.check("WaitingPanel uses " .. pin, panelSource:find(pin, 1, true) ~= nil)
		end
	end

	-- F3: every board layout reserves one small corner for the tournament chip (the banner shrinks into it while a board game is
	-- open), clear of the board, Leave, the cards, the hint and Done; the arcade games have their own slot (ArcadeLayout).
	do
		local H = Config.ArcadeHud
		local function meets(a, b)
			return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
		end
		local slots = 0
		for _, dev in DEVICES do
			local safe = { w = dev.w, h = dev.h }
			for _, game in games do
				for _, v in VARIANTS do
					local r = GameLayout.compute(safe, game, v[1], v[2])
					local label = ("%s %s %s: tournament chip slot"):format(dev.name, game, v[3])
					local slot = r.by.TournamentChipSlot
					if FAMILIES[game] ~= "board" or v[1] == "waiting" then
						t.check(label .. " exists only for a board game in play", slot == nil)
					else
						slots += 1
						t.check(label .. " exists", slot ~= nil and r.chip == slot)
						if slot then
							t.check(label .. (" is %d to %d px wide"):format(H.ChipMinW, H.ChipMaxW), slot.w >= H.ChipMinW and slot.w <= H.ChipMaxW)
							t.equal(label .. " is a key tall", slot.h, H.Key)
							t.check(label .. " is inside the safe area", inside(slot, { x = 0, y = 0, w = dev.w, h = dev.h }, 0.5))
							local chain = {}
							local p = slot.parent
							while p do
								chain[p] = true
								p = r.by[p] and r.by[p].parent
							end
							local hits = {}
							for _, other in r.rects do
								if other ~= slot and not chain[other.name] and other.name ~= "GamePanel" and meets(slot, other) then
									table.insert(hits, other.name)
								end
							end
							t.equal(label .. " is clear of everything but its own regions " .. table.concat(hits, ","), #hits, 0)
							for _, name in { "Leave", "Card1", "Card2", "Play", "Hint", "Done", "Marquee" } do
								local other = r.by[name]
								if other then
									t.check(label .. " is " .. C.Gap .. " px or more from " .. name, gapBetween(slot, other) >= C.Gap - 1e-6)
								end
							end
						end
					end
				end
			end
		end
		t.check("the chip slot was checked on every board layout", slots >= 3 * 3 * 10)
		t.equal("the chip is as tall as the arcade's key", C.Chip.h, H.Key)
		t.equal("the chip is as wide as the arcade's widest", C.Chip.w, H.ChipMaxW)
		local shell = fs.readFile("src/client/TableShell.luau")
		t.check(
			"TableShell builds the slot from its layout's chip",
			shell:find("Position = UDim2.fromOffset(if chip then chip.x else 0, if chip then chip.y else 0),", 1, true) ~= nil
		)
	end

	-- F4: Mancala's store count labels are as wide as their store and no wider (the board frame clips what overhangs), tall enough for
	-- 16 px text, and wide enough for two digits at the largest size the label allows.
	do
		local cols = GameLayout.mancalaColumns()
		local count = cols.count
		t.check("the count label is no wider than its store", count.w <= 1 and count.x - count.w / 2 >= 0 and count.x + count.w / 2 <= 1)
		t.check("the count label sits inside the store's height", count.y >= 0 and count.y + count.h <= 1)
		for device, size in GameLayout.MinPlay.Mancala do
			local boardW, boardH = size[1] - 2 * C.Gap, size[2] - 2 * C.Gap -- the field: Mancala's inset is one gap
			local storeW, storeH = cols.store * boardW, cols.rows.store.h * boardH
			local labelW, labelH = count.w * storeW, count.h * storeH
			t.check(
				("Mancala %s: the count label (%.1fx%.1f) is inside its store (%.1fx%.1f)"):format(device, labelW, labelH, storeW, storeH),
				labelW <= storeW + 1e-6 and labelH <= storeH
			)
			t.check(
				("Mancala %s: the count label is %.1f px tall, room for %d px text"):format(device, labelH, Config.UIKit.MinText),
				labelH >= Config.UIKit.MinText
			)
			local textPx = math.min(28, labelH) -- MaxTextSize 28
			t.check(
				("Mancala %s: two digits at %.1f px (about %.1f px wide) fit the %.1f px label"):format(device, textPx, 2 * 0.6 * textPx, labelW),
				2 * 0.6 * textPx <= labelW
			)
		end
		local mancala = fs.readFile("src/client/Games/Mancala.luau")
		for _, pin in { "Position = UDim2.fromScale(cols.count.x, cols.count.y),", "Size = UDim2.fromScale(cols.count.w, cols.count.h)," } do
			t.check("Mancala sizes its store count from the layout: " .. pin, mancala:find(pin, 1, true) ~= nil)
		end
		t.check("Mancala keeps no literal count width", mancala:find("fromScale(1.4", 1, true) == nil)
	end

	-- Cards 33e268 and f8d527: the stage is drawn for a design (401 x 720 upright) and scaled to fit, so on a phone narrower than 401 px
	-- (320, 360, 375 wide) Leave is smaller on the glass than in design px. `scale` grows it until it is MinTap px on the glass; the bar
	-- grows with it (a 52 px bar cannot hold a 59 px Leave) and the tournament chip's slot is placed under Leave's REAL rectangle, not under
	-- a 44 px one. Scales: 320x640 (0.80), 360x640 (0.89), 375x667 (0.93), a tablet at 0.75, and the smallest the stage allows (0.5).
	do
		local SCALES = {
			{ name = "phone 320 wide", w = 320, h = 640, safe = { w = 401, h = 720 } },
			{ name = "phone 360 wide", w = 360, h = 640, safe = { w = 401, h = 720 } },
			{ name = "phone 375 wide", w = 375, h = 667, safe = { w = 401, h = 720 } },
			{ name = "phone sideways 640 wide", w = 640, h = 280, safe = { w = 750, h = 323 } },
			{ name = "tablet upright at 0.75", w = 1032, h = 730, safe = { w = 1375, h = 974 } },
		}
		local function fitScale(dev)
			return math.min(dev.w / dev.safe.w, dev.h / dev.safe.h)
		end
		local TAP = Config.UIKit.MinTap
		local scaled = 0
		for _, dev in SCALES do
			local scale = fitScale(dev)
			for _, game in games do
				for _, view in { "play", "confirm" } do
					local label = ("%s, %s, %s"):format(dev.name, game, view)
					local plain = GameLayout.compute(dev.safe, game, view)
					local r = GameLayout.compute(dev.safe, game, view, { scale = scale })
					local leave = r.by.Leave
					scaled += 1
					t.check(
						("%s: Leave is %d x %d on the glass at scale %.2f"):format(label, leave.w * scale, leave.h * scale, scale),
						leave.w * scale >= TAP - 1e-9 and leave.h * scale >= TAP - 1e-9
					)
					t.check(label .. ": Leave keeps its right edge", near(leave.x + leave.w, plain.by.Leave.x + plain.by.Leave.w))
					t.check(label .. ": Leave is inside the safe area", inside(leave, { x = 0, y = 0, w = dev.safe.w, h = dev.safe.h }, 0.51))
					for _, name in
						{ "Marquee", "Card", "Card1", "Card2", "LevelPill", "Pills", "Hint", "Done", "TournamentChipSlot", "Score", "Timer", "Stick" }
					do
						local other = r.by[name]
						if other then
							t.check(label .. ": Leave is clear of " .. name, gapBetween(leave, other) >= -1e-6)
						end
					end
					if r.mode == "narrow" and r.by.Bar then
						t.check(label .. ": the bar holds Leave", inside(leave, r.by.Bar, 0.51))
					end
					if r.by.TournamentChipSlot and game ~= "SnackDrop" and r.mode == "short" then
						local chip = r.by.TournamentChipSlot
						t.check(label .. ": the chip slot is 8 px under Leave", near(chip.y - (leave.y + leave.h), C.Gap))
						for _, name in { "Hint", "Done" } do
							local other = r.by[name]
							if other then
								t.check(label .. ": the chip slot is clear of " .. name, gapBetween(chip, other) >= -1e-6)
							end
						end
					end
				end
			end
		end
		t.check("the scaled Leave was checked on every game and device", scaled >= #SCALES * 11 * 2)
		-- at the stage's smallest scale (0.5) Leave is 88 design px; the portrait bar grows to hold it and nothing overlaps it
		local half = GameLayout.compute({ w = 401, h = 720 }, "Checkers", "play", { scale = Config.GameShell.MinScale })
		t.equal("at scale 0.5 Leave is 88 design px high", half.by.Leave.h, 88)
		t.check("at scale 0.5 the bar is taller than Leave", half.by.Bar.h >= half.by.Leave.h)
		t.check("at scale 0.5 Leave does not overlap the marquee", gapBetween(half.by.Leave, half.by.Marquee) >= 0)
		t.check("at scale 1 the bar is the designed 52 px", GameLayout.compute({ w = 401, h = 720 }, "Checkers", "play").by.Bar.h == C.Bar.h)
		-- f8d527: the chip slot follows Leave's height (the old slot used C.Leave.h whatever the scale)
		local flat = GameLayout.compute({ w = 750, h = 323 }, "Checkers", "play")
		for _, scale in { 1, 0.9, 0.75, 0.6, 0.5 } do
			local r = GameLayout.compute({ w = 750, h = 323 }, "Checkers", "play", { scale = scale })
			t.check(
				("scale %.2f: the chip slot sits 8 px under the real Leave (%d high)"):format(scale, r.by.Leave.h),
				near(r.by.TournamentChipSlot.y, r.by.Leave.y + r.by.Leave.h + C.Gap)
			)
			t.check(("scale %.2f: the chip slot and Leave do not overlap"):format(scale), gapBetween(r.by.TournamentChipSlot, r.by.Leave) >= C.Gap - 1e-6)
		end
		t.equal("at scale 1 the chip slot is where the brief put it", flat.by.TournamentChipSlot.y, 60)
	end

	-- Card 3252cc: on a stage scaled down to 0.75 (a tablet held upright: 1032 x 1375) the Results card keeps both its lines, a pay note
	-- and the Mastery line, with the best line, and the meter count "20/50" fits its box. The card grows by the shortfall when the screen
	-- has room (the phone held sideways has none), so no line is dropped and none shrinks under 16 px.
	do
		local K = C.Results
		for _, dev in { { "tablet", { w = 1375, h = 974 } }, { "phone upright", { w = 401, h = 720 } } } do
			for _, scale in { 1, 0.9, 0.75 } do
				local label = ("%s at scale %.2f"):format(dev[1], scale)
				local r = GameLayout.results(dev[2], { gain = 1234, noteLines = 2, best = true, replay = true, header = true, scale = scale })
				t.check(label .. ": a pay note, the Mastery line and the best line all fit", r.fits)
				t.check(label .. ": the note box holds two lines of 16 px text", r.by.Note ~= nil and r.by.Note.h >= 2 * Config.UIKit.MinText)
				t.check(label .. ": the best line is shown", r.by.Best ~= nil)
				t.check(label .. ": the card stays on the screen", r.card.y >= 0 and r.card.y + r.card.h <= dev[2].h)
				t.check(label .. ": the buttons are below the note", r.by.Buttons.y >= r.by.Note.y + r.by.Note.h)
				local count = r.by.MeterCount
				t.check(label .. ": the count 20/50 fits its box", 5 * K.meterCountEm * K.meterCountText <= count.w and K.meterCountText * 1.2 <= count.h)
				-- a full meter reads "50/50": five glyphs, each as wide as the widest digit, with 4 px to spare, so the text never wraps
				t.check(label .. ": the count 50/50 fits its box with room", 5 * K.meterCountEm * K.meterCountText + 4 <= count.w)
			end
		end
		t.check("the count's text is at least 16 px", K.meterCountText >= Config.UIKit.MinText)
		-- a card that fits at its base height is not grown, and the phone held sideways (no room) keeps its base height
		local plain = GameLayout.results({ w = 1375, h = 974 }, { gain = 1234, noteLines = 1, replay = true, header = true })
		t.equal("a card that fits keeps the designed height", plain.card.h, K.card.wide.h)
		local sideways = GameLayout.results({ w = 750, h = 323 }, { gain = 1234, noteLines = 2, best = true, replay = true, header = true })
		t.check("the phone held sideways has no room to grow", not sideways.fits)
		local results = fs.readFile("src/client/Results.luau")
		local plainResults = results:gsub("\r\n", "\n")
		t.check("Results never wraps the count", plainResults:find("TextWrapped = false, -- a count that is a hair too wide", 1, true) ~= nil)
		t.check("Results sizes the count from the layout", results:find("MaxTextSize = GameLayout.C.Results.meterCountText,", 1, true) ~= nil)
	end
end
