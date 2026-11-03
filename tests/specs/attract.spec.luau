-- Attract mode of the cabinet screens (Shared/AttractPlan, run by client/ArcadeAttract) and the arena's scoreboard mirrors
-- (Shared/MirrorPlan, client/ScreenMirrors): every scene is a few palette-token rects that move, in range and in budget;
-- the pool goes to the nearest idle screens; the loops are one each, at 10 Hz or less (2 Hz for the mirrors), in range,
-- gated by quality and by the redesigned layout.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/AttractPlan.luau")
	local Mirror = t.load("src/shared/MirrorPlan.luau")
	local P = t.load("src/shared/VenuePalette.luau")
	local cfg = Config.ArcadeAttract
	local mcfg = Config.ScreenMirrors

	-- the configuration
	t.check("the loop is 10 Hz or less", cfg.UpdateHz <= 10)
	t.check("the scene runs 4 to 10 steps a second", cfg.Fps >= 4 and cfg.Fps <= 10)
	t.equal("a setting above 10 is held to 10", Plan.stepsPerSecond({ Fps = 60 }), 10)
	t.equal("and below 4 to 4", Plan.stepsPerSecond({ Fps = 1 }), 4)
	t.check("a screen farther than 80 studs stays dark", cfg.Range <= 80)
	t.check("the pool is small", cfg.MaxScreens >= 1 and cfg.MaxScreens <= 8)
	t.check("nothing runs at quality 3 or below", cfg.MinQuality == 4 and mcfg.MinQuality == 4)
	t.check("the mirrors' loop is slow and in range", mcfg.UpdateHz <= 10 and mcfg.Range <= 80)
	t.equal("the mirror tag", mcfg.Tag, "ScreenMirror")

	-- every game that has a Screen part on its cabinet has a scene
	for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "BrickBuddies", "MountainRacers" } do
		t.check(game .. " has a scene", Plan.hasScene(game))
	end
	t.check("a board game has none", not Plan.hasScene("Checkers") and #Plan.rects("Checkers", 5) == 0)

	for _, game in Plan.Games do
		local seenToken: { [string]: boolean } = {}
		local moved = false
		local first = Plan.rects(game, 0)
		for step = 0, 300 do
			local rects = Plan.rects(game, step)
			t.check(("%s step %d has 1 to %d rects"):format(game, step, Plan.MaxRects), #rects >= 1 and #rects <= Plan.MaxRects)
			for i, rect in rects do
				if step % 25 == 0 then -- every rect of 12 sampled steps, which covers each cycle
					t.check(("%s rect %d is a palette token (%s)"):format(game, i, rect.c), P.color(rect.c) ~= nil)
					t.check(("%s rect %d has a size"):format(game, i), rect.w > 0 and rect.h > 0)
					t.check(
						("%s rect %d is on or near the face"):format(game, i),
						rect.x > -0.3 and rect.y > -0.3 and rect.x < 1.3 and rect.y < 1.3 and rect.w <= 1 and rect.h <= 1
					)
					-- cyan is a thin glow line, never a surface
					t.check(("%s rect %d: cyan is a line"):format(game, i), rect.c ~= "Cyan" or math.min(rect.w, rect.h) <= 0.02)
					-- gold is for tickets
					t.check(("%s rect %d is not gold"):format(game, i), rect.c ~= "Gold" and rect.c ~= "GoldDeep")
				end
				seenToken[rect.c] = true
			end
			if step % 3 == 0 and #rects == #first then
				for i, rect in rects do
					if rect.x ~= first[i].x or rect.y ~= first[i].y then
						moved = true
					end
				end
			elseif #rects ~= #first then
				moved = true
			end
		end
		t.check(game .. " moves", moved)
		t.check(game .. " wears its identity colour", seenToken[P.GameColors[game]] == true)
		t.check(game .. " is deterministic", game and #Plan.rects(game, 77) == #Plan.rects(game, 77))
	end

	-- the cycles repeat and the scene never gets stuck on one frame
	t.check(
		"Brick Buddies loses bricks and gets them back",
		#Plan.rects("BrickBuddies", 59) < #Plan.rects("BrickBuddies", 1) and #Plan.rects("BrickBuddies", 60) == #Plan.rects("BrickBuddies", 0)
	)
	t.check("the snake is seven rects (fruit, head and five body cells)", #Plan.rects("Snake", 10) == 7)

	-- PRESS START blinks under 3 Hz at the configured speed
	local flips = 0
	for step = 1, 120 do
		if Plan.blink(step) ~= Plan.blink(step - 1) then
			flips += 1
		end
	end
	local seconds = 120 / Plan.stepsPerSecond(cfg)
	t.check("PRESS START flashes under 3 times a second", flips / 2 / seconds < 3)
	t.check("and does blink", flips > 10)
	t.equal("its accent is the game's colour", Plan.accent("Snake"), P.GameColors.Snake)
	t.equal("and Magenta for an unknown game", Plan.accent("Nope"), "Magenta")

	-- the pool goes to the nearest idle screens in range
	local V = roblox.Vector3
	local cands = {
		{ pos = V.new(10, 0, 0), idle = true },
		{ pos = V.new(5, 0, 0), idle = true },
		{ pos = V.new(3, 0, 0), idle = false },
		{ pos = V.new(70, 0, 0), idle = true },
		{ pos = V.new(20, 0, 0), idle = true },
	}
	t.deepEqual("the nearest idle screens in range, nearest first", Plan.select(cands, V.new(0, 0, 0), 60, 2), { 2, 1 })
	t.deepEqual("all of them when the pool is big enough, the far one left out", Plan.select(cands, V.new(0, 0, 0), 60, 9), { 2, 1, 5 })
	t.deepEqual("a seated cabinet is never chosen", Plan.select({ { pos = V.new(1, 0, 0), idle = false } }, V.new(0, 0, 0), 60, 3), {})
	t.deepEqual("a screen exactly at the range counts", Plan.select({ { pos = V.new(60, 0, 0), idle = true } }, V.new(0, 0, 0), 60, 3), { 1 })
	t.deepEqual(
		"ties keep their order",
		Plan.select({ { pos = V.new(4, 0, 0), idle = true }, { pos = V.new(0, 4, 0), idle = true } }, V.new(0, 0, 0), 60, 3),
		{ 1, 2 }
	)

	-- a bank of one game does not move in lockstep
	local offsets: { [number]: boolean } = {}
	local count = 0
	for i = 1, 10 do
		local o = Plan.offset("Snake_" .. i)
		if not offsets[o] then
			offsets[o] = true
			count += 1
		end
	end
	t.check("ten Snake cabinets start at 6 or more different offsets", count >= 6)

	-- the scoreboard mirrors
	t.deepEqual("four faces: the vertical ones", Mirror.faces(V.new(24, 14, 24), 4), { "Front", "Back", "Left", "Right" })
	t.deepEqual("a ribbon long on Z carries Left and Right", Mirror.faces(V.new(0.5, 2, 40), 2), { "Left", "Right" })
	t.deepEqual("a ribbon long on X carries Front and Back", Mirror.faces(V.new(40, 2, 0.5), 2), { "Front", "Back" })
	t.equal("the scoreboard face is a board", Mirror.kindOf(V.new(24, 14, 24), "Front"), "board")
	t.equal("a ribbon face is a ribbon", Mirror.kindOf(V.new(0.5, 2, 40), "Left"), "ribbon")
	t.equal("a ribbon's width is its long side", Mirror.faceWidth(V.new(0.5, 2, 40), "Left"), 40)
	t.check("the canvas is 20 px a stud", Mirror.canvas(24, 14).X == 480 and Mirror.canvas(24, 14).Y == 280)
	for kind, names in { board = Mirror.Sources, ribbon = { "Line" } } do
		local layout = Mirror.layout(kind)
		for _, name in names do
			local box = layout[name]
			t.check(kind .. " has a " .. name .. " label", box ~= nil)
			if box then
				t.check(kind .. " " .. name .. " is inside the face", box.x >= 0 and box.y >= 0 and box.x + box.w <= 1 and box.y + box.h <= 1)
				t.check(kind .. " " .. name .. " is a palette token", P.color(box.c) ~= nil)
			end
		end
	end
	-- no two board labels overlap
	local board = Mirror.layout("board")
	for a, boxA in board do
		for b, boxB in board do
			if a < b then
				local overlap = boxA.x < boxB.x + boxB.w and boxB.x < boxA.x + boxA.w and boxA.y < boxB.y + boxB.h and boxB.y < boxA.y + boxA.h
				t.check(("board labels %s and %s do not overlap"):format(a, b), not overlap)
			end
		end
	end
	t.equal(
		"the ribbon's line",
		Mirror.ribbonText({ TimerHeader = "NEXT BATTLE", Timer = "02:15", Bracket1 = "Semi 1: A v B", Bracket2 = "Semi 2: C v D", Bracket3 = "Final: TBD" }),
		"NEXT BATTLE  02:15   |   Semi 1: A v B   |   Semi 2: C v D   |   Final: TBD"
	)
	t.equal("a missing label is left out", Mirror.ribbonText({ Timer = "00:09" }), "00:09")
	t.equal("nothing at all is empty", Mirror.ribbonText({}), "")

	-- the arena marks its mirrors for the cutover and the client modules are inert until it
	local dress = fs.readFile("src/server/ArenaDress.luau")
	t.check("ArenaDress tags the mirrors at the cutover", string.find(dress, 'mirror:SetAttribute("CutoverTag", Config.ScreenMirrors.Tag)', 1, true) ~= nil)

	-- source scan of the two client modules: one Heartbeat loop, no per-item loops, range, quality, layout gate
	for _, path in { "src/client/ArcadeAttract.luau", "src/client/ScreenMirrors.luau" } do
		local source = fs.readFile(path)
		local _, loops = string.gsub(source, "Heartbeat:Connect", "")
		t.equal(path .. " has one update loop", loops, 1)
		t.check(
			path .. " has no while-true or task.wait loops",
			string.find(source, "while true", 1, true) == nil and string.find(source, "task.wait", 1, true) == nil
		)
		t.check(
			path .. " has no RenderStepped or Stepped loop",
			string.find(source, "RenderStepped", 1, true) == nil and string.find(source, "Stepped:", 1, true) == nil
		)
		t.check(
			path .. " checks the graphics quality",
			string.find(source, "QualityLevel", 1, true) ~= nil and string.find(source, "MinQuality", 1, true) ~= nil
		)
		t.check(path .. " waits for the redesigned layout", string.find(source, 'Config.Venue.Layout ~= "redesign"', 1, true) ~= nil)
		t.check(path .. " limits the update rate", string.find(source, "math.min(cfg.UpdateHz, 10)", 1, true) ~= nil)
		t.check(path .. " is range limited", string.find(source, "cfg.Range", 1, true) ~= nil)
	end
	local main = fs.readFile("src/client/Main.client.luau")
	t.check(
		"Main starts attract and the mirrors",
		string.find(main, "ArcadeAttract).start()", 1, true) ~= nil and string.find(main, "ScreenMirrors).start()", 1, true) ~= nil
	)
end
