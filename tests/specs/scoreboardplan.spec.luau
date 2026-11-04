-- The score boards (docs/cards/scoreboards-all.md): which cabinets get a high-score board near the camera, what the
-- air hockey table's live board shows in each state, its layout, and that the client code stays inside its budgets
-- (a gate on graphics quality, one throttled loop, no remote of its own).

local fs = require("@lune/fs")

return function(t)
	local Plan = t.load("src/shared/ScoreboardPlan.luau")
	local VenuePalette = t.load("src/shared/VenuePalette.luau")
	local Config = t.load("src/shared/Config.luau")

	-- pick ------------------------------------------------------------------------------------------------------------
	local items = {
		{ key = "far", x = 200, y = 0, z = 0 },
		{ key = "b", x = 20, y = 0, z = 0 },
		{ key = "a", x = 10, y = 0, z = 0 },
		{ key = "c", x = 30, y = 0, z = 0 },
		{ key = "d", x = 40, y = 0, z = 0 },
	}
	local picked = Plan.pick(items, 0, 0, 0, 50, 3, nil)
	t.equal("the nearest cabinets get boards, nearest first", table.concat(picked, ","), "a,b,c")
	t.equal("nothing out of range gets one", #Plan.pick(items, 0, 0, 0, 5, 3, nil), 0)
	t.equal("a cap of zero makes none", #Plan.pick(items, 0, 0, 0, 500, 0, nil), 0)
	t.equal("fewer items than the cap is fine", #Plan.pick({ items[2] }, 0, 0, 0, 50, 4, nil), 1)
	t.equal("an item just past the range has no board", #Plan.pick({ { key = "e", x = 55, y = 0, z = 0 } }, 0, 0, 0, 50, 4, nil), 0)
	t.equal("a board that exists keeps it a little past the range", #Plan.pick({ { key = "e", x = 55, y = 0, z = 0 } }, 0, 0, 0, 50, 4, { e = true }), 1)
	t.equal("...but not far past it", #Plan.pick({ { key = "e", x = 60, y = 0, z = 0 } }, 0, 0, 0, 50, 4, { e = true }), 0)
	t.equal("height counts in the distance", #Plan.pick({ { key = "up", x = 0, y = 60, z = 0 } }, 0, 0, 0, 50, 4, nil), 0)

	-- enabled ---------------------------------------------------------------------------------------------------------
	t.check("Automatic (0) counts as high", Plan.enabled(0, 4))
	t.check("quality 4 and up is on", Plan.enabled(4, 4) and Plan.enabled(10, 4))
	t.check("quality 3 and below is off", not Plan.enabled(3, 4) and not Plan.enabled(1, 4))

	-- tableView -------------------------------------------------------------------------------------------------------
	local idle = Plan.tableView({}, 0)
	t.equal("an empty table invites a player", idle.status, "SIT AT AN END TO PLAY")
	t.equal("an empty table is idle", idle.tone, "idle")
	t.equal("an empty table shows dashes", idle.left.score .. idle.right.score, "--")
	t.equal("one player seated: waiting", Plan.tableView({}, 1).status, "WAITING FOR A PLAYER")
	t.equal("two seated, not started yet", Plan.tableView({}, 2).status, "STARTING...")

	local serve = Plan.tableView({ Phase = "serve", Score1 = 1, Score2 = 0, Name1 = "Ann", Name2 = "Bo", Goal = 3 }, 2)
	t.equal("a serve says get ready", serve.status, "GET READY")
	t.equal("the live names are capitals", serve.left.name .. "/" .. serve.right.name, "ANN/BO")
	t.equal("the live score", serve.left.score .. ":" .. serve.right.score, "1:0")
	t.equal("a match is live", serve.tone, "live")
	local rally = Plan.tableView({ Phase = "rally", Score1 = 2, Score2 = 2, Goal = 3 }, 2)
	t.equal("a rally says what wins", rally.status, "FIRST TO 3")
	t.equal("a missing name falls back", rally.left.name, "PLAYER 1")
	local over = Plan.tableView({ Phase = "over", Score1 = 3, Score2 = 1, Name1 = "Ann", Name2 = "Bo", Winner = 1 }, 0)
	t.equal("game over names the winner", over.status, "ANN WINS!")
	t.equal("game over keeps the final score", over.left.score .. ":" .. over.right.score, "3:1")
	t.equal("game over is its own tone", over.tone, "over")
	t.equal("the winner's side is marked", over.winner, 1)
	t.equal(
		"a forfeit says so",
		Plan.tableView({ Phase = "over", Score1 = 0, Score2 = 0, Name1 = "Ann", Name2 = "Bo", Winner = 2, Forfeit = true }, 0).status,
		"BO WINS BY FORFEIT"
	)
	t.equal("a game over without a winner still reads", Plan.tableView({ Phase = "over" }, 0).status, "GAME OVER")
	t.equal("a long name is cut", Plan.shortName("ABCDEFGHIJKLMNOP", "X"), "ABCDEFGH.")
	t.check("a name at the limit is kept", #Plan.shortName("ABCDEFGHI", "X") == Plan.NameChars)
	t.equal("a bad name falls back", Plan.shortName(42, "X"), "X")
	t.check("garbage scores read as zero", Plan.tableView({ Phase = "rally", Score1 = "x" }, 2).left.score == "0")

	-- fitSize: tall boxes get big digits, long text in a narrow box shrinks, never below 8 ------------------------------
	t.equal("a big score fills its box", Plan.fitSize("3", 120, 98), 86)
	t.check("long text shrinks to fit the width", Plan.fitSize("WAITING FOR A PLAYER", 287, 33) < Plan.fitSize("GO", 287, 33))
	t.check("the text always fits its box width", Plan.fitSize("WAITING FOR A PLAYER", 287, 33) * 0.6 * 20 <= 287)
	t.equal("a tiny box still gets a legible minimum", Plan.fitSize("ABCDEFGHI", 10, 4), 8)

	-- every colour is a palette token ----------------------------------------------------------------------------------
	for _, view in { idle, serve, rally, over } do
		for _, token in { view.titleColor, view.statusColor, view.left.color, view.right.color } do
			t.check("palette token " .. token, VenuePalette.color(token) ~= nil)
		end
	end

	-- layout: every box inside the face, none overlapping another --------------------------------------------------------
	local boxes = {}
	for name, box in Plan.tableLayout do
		t.check(name .. " is inside the face", box.x >= 0 and box.y >= 0 and box.x + box.w <= 1 and box.y + box.h <= 1)
		table.insert(boxes, { name = name, box = box })
	end
	for i = 1, #boxes do
		for j = i + 1, #boxes do
			local a, b = boxes[i].box, boxes[j].box
			local overlap = a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
			t.check(boxes[i].name .. " and " .. boxes[j].name .. " do not overlap", not overlap)
		end
	end
	local board = Plan.TableBoard
	local canvas = Plan.canvas(board.w, board.h)
	-- Standing 12 studs away at 750x381 the face is about 22 px per stud wide: scores must be 24 px or taller there.
	t.check("the scores are readable from 12 studs on a phone", Plan.tableLayout.Score1.h * board.h * 22 >= 24)
	t.check("the state line is readable from 12 studs on a phone", Plan.tableLayout.Status.h * board.h * 22 >= 9)
	t.check("the canvas is sharp enough", canvas.x >= 256 and canvas.y >= 192)
	t.check("the block clears the players' heads", board.clearance >= 5)

	-- the client code keeps to its budgets -----------------------------------------------------------------------------
	local cfg = Config.Scoreboards
	t.check("the config block exists", cfg ~= nil)
	if cfg then
		t.check("at most 18 client guis in all (6 station boards + 3 tables x 4 faces)", cfg.MaxStationBoards + cfg.MaxTableBoards * 4 <= 18)
		t.check("the loop runs at 2 Hz or less", cfg.UpdateHz <= 2)
		t.check("the boards are off at quality 3 and below", cfg.MinQuality >= 4)
		t.check("the range is short of the 80-stud update range", cfg.Range <= 80 and cfg.TableRange <= 80)
	end
	for _, file in { "src/client/Boards.luau", "src/client/TableBoards.luau" } do
		local source = fs.readFile(file)
		t.check(file .. " gates on the graphics quality", string.find(source, "ScoreboardPlan.enabled", 1, true) ~= nil)
		t.check(file .. " makes no remote of its own", string.find(source, 'Net.event("Scoreboard', 1, true) == nil)
		local _, loops = string.gsub(source, "RunService.Heartbeat:Connect", "")
		t.check(file .. " has one loop at most", loops <= 1)
	end
end
