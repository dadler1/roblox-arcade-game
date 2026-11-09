-- The board games' table (shared/TableLayout, card ui-board-games-arcade-family, R-0040): the mockup's numbers on the four devices for
-- Checkers, Four in a Row and Mancala. Every frame is audited the way the mockup audits it (docs/ui/ui-board-games-arcade-family.html):
-- no two elements overlap (a key by its hit area), the least gap is 9 px, a text is 12 px from the board, nothing lies in a notch or an
-- engine zone, no target is under 44 px, no text is wider than its box, no square larger than 150 px is empty of art; plus the board
-- sizes, the field share, the tournament chip's slot and the built shell's call sites (no portrait box, no ring face, the one text size).

return function(t)
	t.tag("ui", "layout")
	local TableLayout = t.load("src/shared/TableLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local fs = require("@lune/fs")
	local H = Config.ArcadeHud
	local T = H.Table

	local DEVICES = {
		{ name = "750x381", safe = { w = 750, h = 323 }, mode = "short" },
		{ name = "401x778", safe = { w = 401, h = 720 }, mode = "narrow" },
		{ name = "1375x1032", safe = { w = 1375, h = 974 }, mode = "wide" },
		{ name = "1032x1375", safe = { w = 1032, h = 1317 }, mode = "tall" },
	}
	-- the sizes of the mockup's "Numbers that must hold" table, which this ticket's pack and the judge v2 log defer to
	local BOARDS = {
		Checkers = { short = { 288, 288 }, narrow = { 384, 384 }, wide = { 912, 912 }, tall = { 888, 888 } },
		FourInRow = { short = { 336, 288 }, narrow = { 378, 324 }, wide = { 903, 774 }, tall = { 882, 756 } },
		Mancala = { short = { 512, 288 }, narrow = { 384, 264 }, wide = { 1176, 588 }, tall = { 1008, 720 } },
	}
	local HINTS = { Checkers = "TAP A PIECE, THEN A SQUARE", FourInRow = "TAP A COLUMN TO DROP", Mancala = "PICK A PIT" }
	local LONG_NAME = "ABCDEFGHIJ" -- ten characters: the longest plain name the table shows

	t.equal("three board games", #TableLayout.games(), 3)
	for _, game in TableLayout.games() do
		for _, dev in DEVICES do
			local tag = game .. " " .. dev.name
			local L = TableLayout.compute(game, dev.safe)
			t.equal(tag .. ": device mode", L.mode, dev.mode)
			local want = BOARDS[game][dev.mode]
			t.equal(tag .. ": board width", L.board.w, want[1])
			t.equal(tag .. ": board height", L.board.h, want[2])
			t.equal(tag .. ": board x is a whole number", L.board.x, math.floor(L.board.x))
			t.equal(tag .. ": board y is on the 3 px grid", L.board.y % 3, 0)
			-- the 3 px lip stays on the felt; on the 401 px phone the board is 8 px from the edge and the Void shadow runs under the rim
			t.check(tag .. ": the board's lip is on the felt", L.board.x - T.Lip >= T.Rim - 1 and L.board.y - T.Lip >= T.Rim - 1)
			t.check(
				tag .. ": the lip is on the felt right and below",
				L.board.x + L.board.w + T.Lip <= dev.safe.w - T.Rim and L.board.y + L.board.h + T.Lip <= dev.safe.h - T.Rim
			)

			for _, yours in { true, false } do
				local ctx = { yours = yours, opponent = LONG_NAME, hint = HINTS[game], chain = game == "Checkers" and yours }
				local a = TableLayout.audit(L, ctx)
				local tagTurn = tag .. (if yours then " your turn" else " their turn")
				t.equal(tagTurn .. ": no overlap " .. table.concat(a.overlaps, " "), #a.overlaps, 0)
				t.check(tagTurn .. ": least gap " .. a.minGap .. " is 9 or more", a.minGap >= H.Gap)
				t.check(tagTurn .. ": text is 12 px from the board, gap " .. a.textGap, a.textGap >= T.TextGap)
				t.equal(tagTurn .. ": nothing in a notch or an engine zone " .. table.concat(a.inNotch, " "), #a.inNotch, 0)
				t.equal(tagTurn .. ": no target under 44 px " .. table.concat(a.small, " "), #a.small, 0)
				t.equal(tagTurn .. ": no text wider than its box " .. table.concat(a.tooWide, " "), #a.tooWide, 0)
				t.equal(tagTurn .. ": nothing outside the screen " .. table.concat(a.clipped, " "), #a.clipped, 0)
				t.check(tagTurn .. ": no empty square above " .. T.ArtMaxEmpty .. " px, found " .. a.bigEmpty, a.bigEmpty <= T.ArtMaxEmpty)
			end

			-- the keys: Leave 33 with a 45 hit, Done the arcade's pad size
			local leave = L.by.Leave
			t.equal(tag .. ": Leave key is 33", leave.w, H.Key)
			t.equal(tag .. ": Leave hit is 45", L.hitOf(leave).w, H.KeyHit)
			t.near(tag .. ": the hit is centred on the key", L.hitOf(leave).x + L.hitOf(leave).w / 2, leave.x + leave.w / 2, 1e-9)
			if game == "Checkers" then
				t.equal(tag .. ": Done is 105 wide", L.by.Done.w, 105)
				t.equal(tag .. ": Done is 60 high", L.by.Done.h, 60)
			else
				t.check(tag .. ": only Checkers has Done", L.by.Done == nil)
			end

			-- the ring and the plaque
			t.equal(tag .. ": the ring is 51", L.by.Ring.w, T.Ring)
			if L.by.Plaque then
				t.equal(tag .. ": the plaque is 60 high", L.by.Plaque.h, T.PlaqueH)
				t.check(tag .. ": the plaque is upright only", L.col)
			end

			-- the field share of the shorter screen side (the board's longer extent over the screen's)
			local floor = if game == "FourInRow" and dev.mode == "wide" then 0.79 elseif game == "Mancala" and dev.mode == "wide" then 0.60 else H.FieldFillMin
			local share
			if dev.safe.w <= dev.safe.h then
				share = L.board.w / dev.safe.w
			else
				share = L.board.h / dev.safe.h
			end
			t.check(tag .. (": field share %.3f at least %.2f"):format(share, floor), share >= floor - 0.0006)

			-- notch clearance: with the tablet's corners notched, the board and the items stay 9 px clear
			if L.notch then
				for _, n in { L.notch.l, L.notch.r } do
					t.check(tag .. ": the board is 9 px clear of a notch", TableLayout.gap(L.board, n) >= H.Gap)
				end
				-- literals, not Config: the engine controls measured from the review shots (219x219 left, 209x270 right)
				t.equal(tag .. ": the left notch is as measured", L.notch.l.w * 1000 + L.notch.l.h, 219 * 1000 + 219)
				t.equal(tag .. ": the right notch is as measured", L.notch.r.w * 1000 + L.notch.r.h, 209 * 1000 + 270)
			end
			if dev.mode == "narrow" then
				for _, e in L.items do
					t.check(tag .. ": " .. e.name .. " stays out of the bottom 150 px band", L.hitOf(e).y + L.hitOf(e).h <= dev.safe.h - T.PhoneBottomBand)
				end
				t.check(tag .. ": the board stays out of the bottom band", L.board.y + L.board.h <= dev.safe.h - T.PhoneBottomBand)
			end

			-- a tournament chip: where there is room it is a 33 px tall corner at least 90 px wide, clear of everything by 9 px
			if L.chip then
				t.equal(tag .. ": the chip is a key tall", L.chip.h, H.Key)
				t.check(tag .. ": the chip is " .. L.chip.w .. " px wide, 90 to 156", L.chip.w >= H.ChipMinW and L.chip.w <= H.ChipMaxW)
				t.check(tag .. ": the chip is 9 px from the board", TableLayout.gap(L.chip, L.board) >= H.Gap)
				for _, e in L.items do
					t.check(tag .. ": the chip is 9 px from " .. e.name, TableLayout.gap(L.chip, L.hitOf(e)) >= H.Gap)
				end
			end

			-- the free art gaps never touch an element or the board
			for i, f in L.free do
				t.check(tag .. ": art gap " .. i .. " is 9 px clear of the board", TableLayout.gap(f, L.board) >= H.Gap)
				for _, e in L.items do
					t.check(tag .. ": art gap " .. i .. " is 9 px clear of " .. e.name, TableLayout.gap(f, L.hitOf(e)) >= H.Gap)
				end
			end
		end
	end

	-- Mancala: every store and pit is a tap wide on the 384 px phone board and on every other table board.
	do
		local GameLayout = t.load("src/shared/GameLayout.luau")
		local cols = GameLayout.mancalaColumns()
		for _, dev in DEVICES do
			local w = BOARDS.Mancala[dev.mode][1]
			t.check(("Mancala %s: a pit is %.1f px wide, 44 or more"):format(dev.name, cols.pit * w), cols.pit * w >= Config.UIKit.MinTap)
			t.check(("Mancala %s: a store is %.1f px wide, 44 or more"):format(dev.name, cols.store * w), cols.store * w >= Config.UIKit.MinTap)
		end
	end

	-- A chip slot exists on at least the landscape tables (the tournament's banner shrinks into it).
	for _, game in TableLayout.games() do
		for _, dev in DEVICES do
			local L = TableLayout.compute(game, dev.safe)
			if dev.mode == "short" or dev.mode == "wide" then
				t.check(game .. " " .. dev.name .. ": a chip slot is reserved", L.chip ~= nil)
			end
		end
	end

	-- The Leave hit grows when the stage is scaled down so it is 44 px on the glass.
	do
		local L = TableLayout.compute("Checkers", { w = 1032, h = 1317 }, 0.75)
		t.check("scale 0.75: the Leave hit is 59 px or more in design px", L.hitOf(L.by.Leave).w >= math.ceil(Config.UIKit.MinTap / 0.75))
		t.check(
			"scale 0.75: the grown hit is still centred",
			math.abs(L.hitOf(L.by.Leave).x + L.hitOf(L.by.Leave).w / 2 - (L.by.Leave.x + L.by.Leave.w / 2)) < 1e-9
		)
	end

	-- A wide desktop window keeps the board's size and the notches in the corners.
	do
		local safe = { w = 1829, h = 973 }
		local L = TableLayout.compute("Checkers", safe)
		t.equal("a 1829x973 window keeps Checkers 912 wide", L.board.w, 912)
		t.near("and centres it", L.board.x + L.board.w / 2, safe.w / 2, 1)
		t.equal("the notch hugs the bottom left corner", L.notch.l.y + L.notch.l.h, safe.h)
	end

	-- Surfaces: the felt, the lip and the rim are the same shape inset by 6, 3 and 0, notched on the tablets.
	for _, dev in DEVICES do
		local L = TableLayout.compute("Mancala", dev.safe)
		local outer, felt = TableLayout.surface(L, 0), TableLayout.surface(L, T.Rim)
		t.equal(dev.name .. ": a notched table has three slices, an unnotched one", #outer, if L.notch then 3 else 1)
		t.equal(dev.name .. ": the felt has as many slices as the rim", #felt, #outer)
		for _, r in felt do
			t.check(dev.name .. ": a felt slice is inside the screen", r.x >= 0 and r.y >= 0 and r.x + r.w <= dev.safe.w and r.y + r.h <= dev.safe.h)
			if L.notch then
				for _, n in { L.notch.l, L.notch.r } do
					t.check(dev.name .. ": no felt in a notch", not TableLayout.intersects(r, n))
				end
			end
		end
	end

	-- Words: wrap, names and the turn words are what the mockup shows.
	t.equal("a long hint wraps in a 207 px box", table.concat(TableLayout.wrap("TAP A PIECE, THEN A SQUARE", 207), "|"), "TAP A PIECE,|THEN A SQUARE")
	t.equal("a Mancala hint wraps in a 95 px box", table.concat(TableLayout.wrap("PICK A PIT", 95), "|"), "PICK A|PIT")
	local L = TableLayout.compute("FourInRow", { w = 750, h = 323 })
	t.equal("sideways the turn words are two lines", TableLayout.textFor(L, "TurnText", { yours = true }), "YOUR\nTURN")
	t.equal("their turn", TableLayout.textFor(L, "TurnText", { yours = false }), "THEIR\nTURN")
	t.equal("the name is plain text", TableLayout.textFor(L, "Vs", { yours = true, opponent = "Sam" }), "SAM")
	t.equal("a solo or waiting table shows no name", TableLayout.textFor(L, "Vs", { yours = true }), "")
	t.equal("PLEASE WAIT on their turn", TableLayout.textFor(L, "Hint", { yours = false, hint = "X" }), "PLEASE WAIT")
	local U = TableLayout.compute("FourInRow", { w = 401, h = 720 })
	t.equal("upright the turn words are one line", TableLayout.textFor(U, "TurnText", { yours = true }), "YOUR TURN")
	t.equal("upright the name has VS", TableLayout.textFor(U, "Vs", { yours = true, opponent = "Sam" }), "VS SAM")
	t.check(
		"upright a long name is cut with dots",
		string.find(TableLayout.textFor(U, "Vs", { yours = true, opponent = "Maximilian12345" }), "...", 1, true) ~= nil
	)

	-- The built shell (call-site pins: reverting a fix at its call site fails here).
	local shell = fs.readFile("src/client/TableShell.luau")
	local function has(pin: string): boolean
		return string.find(shell, pin, 1, true) ~= nil
	end
	t.check("TableShell is sized from TableLayout", has("TableLayout.compute(start.gameType"))
	t.check("TableShell asks the stage's scale for the Leave hit", has("TableLayout.compute(start.gameType, safe, if fit then fit.Scale else 1)"))
	t.check("TableShell builds the turn ring in code", has("TableArt.ring(panel"))
	t.check("TableShell draws its words with GameHud.text (the one text size) and sets no TextSize of its own", has("GameHud.text(") and not has("TextSize ="))
	for _, banned in { "GetUserThumbnailAsync", "Avatar", "PlayerCard", "_card", "UIStroke", "UICorner", "GameShell.you", "emoji" } do
		t.check("TableShell has no " .. banned, not has(banned))
	end
	t.check("TableShell leaves the tournament chip's slot", has('Name = "TournamentChipSlot"'))
	for _, file in { "src/client/Games/Checkers.luau", "src/client/Games/FourInRow.luau", "src/client/Games/Mancala.luau" } do
		local src = fs.readFile(file)
		for _, banned in { "GetUserThumbnailAsync", "Avatar", "PlayerCard", "_card" } do
			t.check(file .. " has no " .. banned, string.find(src, banned, 1, true) == nil)
		end
	end
	local gs = fs.readFile("src/client/GameShell.luau")
	for _, banned in { "GetUserThumbnailAsync", "Avatar", "PlayerCard", "_card", "UI.tableBezel", "GameArt.cabinet", "railSkin" } do
		t.check("GameShell has no " .. banned, string.find(gs, banned, 1, true) == nil)
	end
	t.check("GameShell routes the board games to the table shell", string.find(gs, "TableShell.new(parent, start, onForfeit)", 1, true) ~= nil)
end
