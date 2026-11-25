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
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local LeaveConfirm = t.load("src/shared/LeaveConfirm.luau")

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
	local HINTS = { Checkers = "Tap piece", FourInRow = "Tap column", Mancala = "Tap pit" }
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
			t.check(tag .. ": the board's lip is on the felt", L.board.x - 3 >= 5 and L.board.y - 3 >= 5)
			t.check(
				tag .. ": the lip is on the felt right and below",
				L.board.x + L.board.w + 3 <= dev.safe.w - 6 and L.board.y + L.board.h + 3 <= dev.safe.h - 6
			)

			for _, yours in { true, false } do
				local ctx = { yours = yours, opponent = LONG_NAME, hint = HINTS[game], chain = game == "Checkers" and yours }
				local a = TableLayout.audit(L, ctx)
				local tagTurn = tag .. (if yours then " your turn" else " their turn")
				t.equal(tagTurn .. ": no overlap " .. table.concat(a.overlaps, " "), #a.overlaps, 0)
				t.check(tagTurn .. ": least gap " .. a.minGap .. " is 9 or more", a.minGap >= 9)
				t.check(tagTurn .. ": text is 12 px from the board, gap " .. a.textGap, a.textGap >= 12)
				t.equal(tagTurn .. ": nothing in a notch or an engine zone " .. table.concat(a.inNotch, " "), #a.inNotch, 0)
				t.equal(tagTurn .. ": no target under 44 px " .. table.concat(a.small, " "), #a.small, 0)
				t.equal(tagTurn .. ": no text wider than its box " .. table.concat(a.tooWide, " "), #a.tooWide, 0)
				t.equal(tagTurn .. ": nothing outside the screen " .. table.concat(a.clipped, " "), #a.clipped, 0)
				t.check(tagTurn .. ": no empty square above 150 px, found " .. a.bigEmpty, a.bigEmpty <= 150)
			end

			-- the keys: Leave 33 with a 45 hit, Done the arcade's pad size
			local leave = L.by.Leave
			t.equal(tag .. ": Leave key is 33", leave.w, 33)
			t.equal(tag .. ": Leave hit is 45", L.hitOf(leave).w, 45)
			t.near(tag .. ": the hit is centred on the key", L.hitOf(leave).x + L.hitOf(leave).w / 2, leave.x + leave.w / 2, 1e-9)
			if game == "Checkers" then
				t.equal(tag .. ": Done is 105 wide", L.by.Done.w, 105)
				t.equal(tag .. ": Done is 60 high", L.by.Done.h, 60)
			else
				t.check(tag .. ": only Checkers has Done", L.by.Done == nil)
			end

			-- the ring and the plaque
			t.equal(tag .. ": the ring is 51", L.by.Ring.w, 51)
			if L.by.Plaque then
				t.equal(tag .. ": the plaque is 60 high", L.by.Plaque.h, 60)
				t.check(tag .. ": the plaque is upright only", L.col)
			end

			-- the field share of the shorter screen side (the board's longer extent over the screen's)
			local floor = if game == "FourInRow" and dev.mode == "wide" then 0.79 elseif game == "Mancala" and dev.mode == "wide" then 0.60 else 0.85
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
					t.check(tag .. ": the board is 9 px clear of a notch", TableLayout.gap(L.board, n) >= 9)
				end
				-- literals, not Config: the engine controls measured from the review shots (219x219 left, 209x270 right)
				t.equal(tag .. ": the left notch is as measured", L.notch.l.w * 1000 + L.notch.l.h, 219 * 1000 + 219)
				t.equal(tag .. ": the right notch is as measured", L.notch.r.w * 1000 + L.notch.r.h, 209 * 1000 + 270)
			end
			if dev.mode == "narrow" then
				for _, e in L.items do
					t.check(tag .. ": " .. e.name .. " stays out of the bottom 150 px band", L.hitOf(e).y + L.hitOf(e).h <= dev.safe.h - 150)
				end
				t.check(tag .. ": the board stays out of the bottom band", L.board.y + L.board.h <= dev.safe.h - 150)
			end

			-- a tournament chip: where there is room it is a 33 px tall corner at least 90 px wide, clear of everything by 9 px
			if L.chip then
				t.equal(tag .. ": the chip is a key tall", L.chip.h, 33)
				t.check(tag .. ": the chip is " .. L.chip.w .. " px wide, 90 to 156", L.chip.w >= 90 and L.chip.w <= 156)
				t.check(tag .. ": the chip is 9 px from the board", TableLayout.gap(L.chip, L.board) >= 9)
				for _, e in L.items do
					t.check(tag .. ": the chip is 9 px from " .. e.name, TableLayout.gap(L.chip, L.hitOf(e)) >= 9)
				end
			end

			-- the free art gaps never touch an element or the board
			for i, f in L.free do
				t.check(tag .. ": art gap " .. i .. " is 9 px clear of the board", TableLayout.gap(f, L.board) >= 9)
				for _, e in L.items do
					t.check(tag .. ": art gap " .. i .. " is 9 px clear of " .. e.name, TableLayout.gap(f, L.hitOf(e)) >= 9)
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

	-- Card 33e268: on a phone narrower than 401 px (320, 360, 375 wide) the 401 px design is scaled down to fit, so the Leave key and the
	-- Done pad must hold 44 px on the glass (their hit areas grow in design px), and still sit inside the design. (A board cell cannot:
	-- eight Checkers cells at 44 px need 352 px of glass plus the table's rim, so the 320 and 360 px phones keep smaller cells.)
	do
		local PHONES = { { w = 320, h = 640 }, { w = 360, h = 640 }, { w = 375, h = 667 } }
		for _, phone in PHONES do
			local safe = { w = 401, h = 720 }
			local scale = math.min(phone.w / safe.w, phone.h / safe.h)
			for _, game in TableLayout.games() do
				local L = TableLayout.compute(game, safe, scale)
				for _, e in L.items do
					if e.kind == "key" or e.kind == "pad" then
						local r = L.hitOf(e)
						local label = ("%s on a %d px phone: %s is %.1f x %.1f on the glass"):format(game, phone.w, e.name, r.w * scale, r.h * scale)
						t.check(label, math.max(r.w, e.w) * scale >= Config.UIKit.MinTap - 1e-9 and math.max(r.h, e.h) * scale >= Config.UIKit.MinTap - 1e-9)
						t.check(label .. " and inside the design", r.x >= -0.51 and r.y >= -6.51 and r.x + r.w <= safe.w + 0.51 and r.y + r.h <= safe.h + 0.51)
					end
				end
			end
		end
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
		local outer, felt = TableLayout.surface(L, 0), TableLayout.surface(L, 6)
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
	t.equal("Please wait on their turn", TableLayout.textFor(L, "Hint", { yours = false, hint = "X" }), "Please wait")
	local U = TableLayout.compute("FourInRow", { w = 401, h = 720 })
	t.equal("upright the turn words are one line", TableLayout.textFor(U, "TurnText", { yours = true }), "YOUR TURN")
	t.equal("upright the name has VS", TableLayout.textFor(U, "Vs", { yours = true, opponent = "Sam" }), "VS SAM")
	t.equal("upright a name that fits only without VS shows in full", TableLayout.textFor(U, "Vs", { yours = true, opponent = "Practice Bot" }), "PRACTICE BOT")
	t.check(
		"upright a long name is cut with dots",
		string.find(TableLayout.textFor(U, "Vs", { yours = true, opponent = "Maximilian12345" }), "...", 1, true) ~= nil
	)

	-- The numbers themselves, as literals from the mockup and the pack (a retune must change this spec on purpose): the rim, the gaps, the
	-- bands, the pads, the keys and the one text size.
	t.equal("rim 6", T.Rim, 6)
	t.equal("board lip 3", T.Lip, 3)
	t.equal("bevels 3 and 6", T.BevelSmall * 100 + T.BevelBig, 306)
	t.equal("text 12 px from the board", T.TextGap, 12)
	t.equal("gap between elements 9", H.Gap, 9)
	t.equal("the Leave key is 33 with a 45 hit", H.Key * 100 + H.KeyHit, 3345)
	t.equal("Done is the 105 x 60 pad", H.PadW * 100 + H.PadH, 105 * 100 + 60)
	t.equal("the one text size is 24", H.TextSize, 24)
	t.equal("the turn ring is 51 with 12 bulbs, the last 3 red", T.Ring * 10000 + H.RingBulbs * 100 + H.RingRedAt, 51 * 10000 + 12 * 100 + 3)
	t.equal("the upright phone keeps its bottom 150 px for the engine", T.PhoneBottomBand, 150)
	t.equal("the tablet keeps its bottom 210 px", T.TabletBottomBand, 210)
	t.equal(
		"side column pads 12, 12, 24, 24",
		T.Pad.short * 1000000 + T.Pad.narrow * 10000 + T.Pad.wide * 100 + T.Pad.tall,
		12 * 1000000 + 12 * 10000 + 24 * 100 + 24
	)
	t.equal("the plaque is 60 high and the strip 39", T.PlaqueH * 100 + T.StripH, 6039)
	t.equal("no square above 150 px is empty", T.ArtMaxEmpty, 150)
	for _, dev in DEVICES do -- the pads as laid out: in a landscape table the ring and Done sit one pad from the edges
		local L = TableLayout.compute("Checkers", dev.safe)
		if not L.col then
			local pad = if dev.mode == "short" then 12 else 24
			t.equal(dev.name .. ": the left column starts at the pad", L.by.Ring.x, pad)
			t.equal(dev.name .. ": the ring is a pad from the top", L.by.Ring.y, pad)
			t.equal(dev.name .. ": Done is a pad from the right edge", dev.safe.w - L.by.Done.x - L.by.Done.w, pad)
		end
	end

	-- The words (the criterion names them): exact strings through GameCopy.table, and the table shows them.
	local W = GameCopy.table
	t.equal("the Done word", W.done, "DONE")
	t.equal("the Leave word", W.leave, "LEAVE")
	t.equal("your turn", W.yourTurn, "YOUR TURN")
	t.equal("their turn", W.theirTurn, "THEIR TURN")
	t.equal("please wait", W.wait, "Please wait")
	t.equal("the opponent's name is introduced by VS", W.vs, "VS")
	t.equal("the seconds carry an s", W.seconds, "s")
	t.equal("the Checkers hint", W.hints.Checkers, "Tap piece")
	t.equal("the Four in a Row hint", W.hints.FourInRow, "Tap column")
	t.equal("the Mancala hint", W.hints.Mancala, "Tap pit")
	t.equal("the Checkers chain hint", W.chain, "Jump again")
	t.equal("the tally's word", W.taken, "TAKEN")
	t.equal("the Leave word on the table", TableLayout.textFor(TableLayout.compute("Mancala", { w = 750, h = 323 }), "LeaveWord", {}), "LEAVE")
	do
		local shellSrc = fs.readFile("src/client/TableShell.luau")
		local artSrc = fs.readFile("src/client/TableArt.luau")
		t.check("TableShell shows the Leave word from GameCopy", string.find(shellSrc, "self.words.LeaveWord.set(GameCopy.table.leave)", 1, true) ~= nil)
		t.check(
			"TableShell puts the Done word on the pad from GameCopy",
			string.find(shellSrc, "TableArt.donePad(self.panel, rect, GameCopy.table.done, Z.art)", 1, true) ~= nil
		)
		t.check("TableArt writes the word it is given on the pad", string.find(artSrc, "Text = word,", 1, true) ~= nil)
		t.check("TableArt writes the seconds with the s", string.find(artSrc, 'tostring(state.seconds) .. "s"', 1, true) ~= nil)
	end

	-- Done: lit only on your own turn while a jump chain is open (a pure rule), inert when dim, sends endTurn when tapped.
	t.equal("Done is lit on your turn in a chain", TableLayout.doneLit(2, 2, 17), true)
	t.equal("Done is dim on your turn outside a chain", TableLayout.doneLit(2, 2, nil), false)
	t.equal("Done is dim on the opponent's turn even in a chain", TableLayout.doneLit(1, 2, 17), false)
	t.equal("Done is dim before the first state", TableLayout.doneLit(nil, 2, nil), false)
	do
		local shellSrc = fs.readFile("src/client/TableShell.luau")
		local checkers = fs.readFile("src/client/Games/Checkers.luau")
		t.check(
			"a tap on the Done pad runs only while it is lit",
			string.find(shellSrc, "hit.Activated:Connect(function()\n\t\tif enabled then\n\t\t\tonTap()\n", 1, true) ~= nil
		)
		t.check("a dim pad is switched off for input", string.find(shellSrc, "enabled = on\n\t\thit.Active = on\n\t\tcap.set(on)", 1, true) ~= nil)
		t.check("the pad starts dim", string.find(shellSrc, "pad.set(false)\n\tself.donePad = pad", 1, true) ~= nil)
		t.check("Checkers lights the pad by the pure rule", string.find(checkers, "local chain = TableLayout.doneLit(turn, you, view.lock)", 1, true) ~= nil)
		t.check("Checkers sends the pad's value to the pad", string.find(checkers, "doneButton.set(chain)", 1, true) ~= nil)
		t.check("a tap on Done sends endTurn = true", string.find(checkers, "ctx.send({ endTurn = true })", 1, true) ~= nil)
		t.equal("only Done sends endTurn", select(2, string.gsub(checkers, "endTurn = ", "")), 1)
	end

	-- Leave: two taps. The first arms (and shows Sure?), only a second tap after the guard forfeits, and only through onForfeit.
	do
		local cfg = Config.GameShell
		t.equal("Leave waits 3 seconds for the second tap", cfg.ConfirmSeconds, 3)
		t.check("a second tap sooner than the guard is ignored", cfg.ConfirmGuard > 0)
		local c = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
		t.equal("the first tap arms", c:press(0), "armed")
		t.check("a double tap is not a confirm", c:press(cfg.ConfirmGuard / 2) ~= "fire")
		local c2 = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
		c2:press(0)
		t.equal("a second tap after the guard fires", c2:press(cfg.ConfirmGuard + 0.1), "fire")
		local c3 = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
		c3:press(0)
		t.check("a second tap after the wait only re-arms", c3:press(cfg.ConfirmSeconds + 1) ~= "fire")
		local shellSrc = fs.readFile("src/client/TableShell.luau")
		local a = string.find(shellSrc, "function TableShell:_leave", 1, true)
		local b = string.find(shellSrc, "function TableShell:doneKey", 1, true)
		local body = string.sub(shellSrc, a, b)
		local armedAt = string.find(body, 'result == "armed"', 1, true)
		local fireAt = string.find(body, 'elseif result == "fire" then', 1, true)
		local forfeitAt = string.find(body, "onForfeit()", 1, true)
		t.check("Leave arms on the first tap", armedAt ~= nil)
		t.check("Leave forfeits only in the fire branch", fireAt ~= nil and forfeitAt ~= nil and forfeitAt > fireAt and armedAt < fireAt)
		t.equal("Leave calls onForfeit once", select(2, string.gsub(body, "onForfeit%(%)", "")), 1)
		t.check("Leave asks Sure? when armed", string.find(body, "GameCopy.shell.sure", 1, true) ~= nil)
		t.check("Leave takes no taps after it fires", string.find(body, "hit.Active = false", 1, true) ~= nil)
		t.check("Leave uses the config's confirm times", string.find(body, "LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)", 1, true) ~= nil)
	end

	-- Mancala's end banner lies over the board for a moment: its size and its declaration are pinned.
	do
		local mancala = fs.readFile("src/client/Games/Mancala.luau")
		t.check("the Mancala banner is 0.36 x 0.14 of the board", string.find(mancala, "Size = UDim2.fromScale(0.36, 0.14),", 1, true) ~= nil)
		t.check("the Mancala banner is declared as an intended overlap", string.find(mancala, 'banner:SetAttribute("IntendedOverlap"', 1, true) ~= nil)
		t.check("the banner shows only when it has text", string.find(mancala, 'banner.Visible = banner.Text ~= ""', 1, true) ~= nil)
	end

	-- V1 (verifier, R-0040): the table scenery never covers the board. The gui draws by absolute ZIndex (Global) and the games draw the
	-- board at layers 1 to 9, so a rectangle-only spec could not see a lip layered over the board; this one checks that no scenery piece
	-- shares a pixel with the board's rectangle, that the pieces tile the lip and the shadow exactly (no hole where the board's frame
	-- should be) and, at the call site, that the shell draws every piece from TableLayout.scenery on layers below the board's.
	local function area(r)
		return r.w * r.h
	end
	t.equal("minus: a rect the hole misses comes back whole", #TableLayout.minus({ x = 0, y = 0, w = 10, h = 10 }, { x = 20, y = 20, w = 5, h = 5 }), 1)
	t.equal("minus: a hole in the middle leaves four strips", #TableLayout.minus({ x = 0, y = 0, w = 10, h = 10 }, { x = 3, y = 3, w = 4, h = 4 }), 4)
	t.equal("minus: a hole that swallows the rect leaves nothing", #TableLayout.minus({ x = 2, y = 2, w = 4, h = 4 }, { x = 0, y = 0, w = 10, h = 10 }), 0)
	for _, game in TableLayout.games() do
		for _, dev in DEVICES do
			local tag = game .. " " .. dev.name
			local L = TableLayout.compute(game, dev.safe)
			local S = TableLayout.scenery(L)
			for _, kind in { "rim", "peach", "felt", "shadow", "lip" } do
				for i, r in S[kind] do
					t.check(tag .. ": scenery " .. kind .. " " .. i .. " is not over the board", not TableLayout.intersects(r, L.board))
					t.check(tag .. ": scenery " .. kind .. " " .. i .. " has a size", r.w > 0 and r.h > 0)
				end
			end
			local ringArea = 0
			for _, kind in { "shadow", "lip" } do
				for _, r in S[kind] do
					ringArea += area(r)
				end
			end
			t.equal(tag .. ": lip, shadow and board fill the board's frame exactly", ringArea + area(L.board), area(S.hole))
			t.check(
				tag .. ": the board lies inside its frame",
				L.board.x >= S.hole.x
					and L.board.y >= S.hole.y
					and L.board.x + L.board.w <= S.hole.x + S.hole.w
					and L.board.y + L.board.h <= S.hole.y + S.hole.h
			)
		end
	end
	do
		local src = fs.readFile("src/client/TableShell.luau")
		local function z(pattern: string): number?
			local m = string.match(src, pattern)
			return if m then tonumber(m) else nil
		end
		t.check("the shell draws the scenery from TableLayout.scenery", string.find(src, "TableLayout.scenery(L)", 1, true) ~= nil)
		t.check("the felt stripes sit on the table's odd 48 px columns (one phase for every piece)", string.find(src, "if k % 2 == 1 then", 1, true) ~= nil)
		t.check("the lip is drawn strip by strip", string.find(src, "for _, r in S.lip do", 1, true) ~= nil)
		t.check("the shadow is drawn strip by strip", string.find(src, "for _, r in S.shadow do", 1, true) ~= nil)
		t.check(
			"no scenery box spans the whole lip rect",
			string.find(src, "lip.x, lip.y, lip.w, lip.h", 1, true) == nil and string.find(src, "shadow.x, shadow.y, shadow.w, shadow.h", 1, true) == nil
		)
		local body = z("body = (%d+)")
		t.check("the board's layer is read", body ~= nil)
		for _, pin in { 'P.Void, (%d+), "BoardShadow"', 'P.Peach, (%d+), "BoardLip"', "felt = (%d+)" } do
			local layer = z(pin)
			t.check("scenery layer " .. pin .. " is below the board's layer " .. tostring(body), layer ~= nil and body ~= nil and layer < body)
		end
	end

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
	local art = fs.readFile("src/client/TableArt.luau")
	for _, banned in { "GetUserThumbnailAsync", "Avatar", "PlayerCard", "UIStroke", "UICorner", "UI.corner", "UI.stroke", "ImageLabel", "rbxassetid" } do
		t.check("TableArt has no " .. banned, string.find(art, banned, 1, true) == nil)
	end
	for _, banned in { "UI.corner", "UI.stroke", "rbxassetid" } do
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

	-- The Mancala result banner (review ui-board-games-arcade-family, Minor: widening it to 0.5 passed every spec): it sits in the middle
	-- of the board, 0.36 wide and 0.14 high (5 percent of the board, over the rows of pits for the moment the score shows), hidden while
	-- it has no text, and carries a reason for the overlap audit. The call site cannot run under Lune, so the numbers are read from it.
	do
		local src = (string.gsub(fs.readFile("src/client/Games/Mancala.luau"), "\r", ""))
		local start = string.find(src, "local banner = UI.label({", 1, true)
		local stop = start and string.find(src, "\n\t\t})", start, true)
		t.check("the Mancala banner call is found", start ~= nil and stop ~= nil)
		if start and stop then
			local block = string.sub(src, start, stop)
			local w, h = string.match(block, "Size = UDim2%.fromScale%(([%d%.]+),%s*([%d%.]+)%)")
			t.equal("the banner is 0.36 of the board wide", tonumber(w), 0.36)
			t.equal("the banner is 0.14 of the board high", tonumber(h), 0.14)
			t.check("the banner is under 6 percent of the board", (tonumber(w) or 1) * (tonumber(h) or 1) < 0.06)
			t.check(
				"the banner is centred on the board",
				string.find(block, "Position = UDim2.fromScale(0.5, 0.5)", 1, true) ~= nil
					and string.find(block, "AnchorPoint = Vector2.new(0.5, 0.5)", 1, true) ~= nil
			)
		end
		t.check("the banner shows only while it has text", string.find(src, 'banner%.Visible%s*=%s*banner%.Text%s*~=%s*""') ~= nil)
		t.check("the banner names its overlap for the audit", string.find(src, 'banner:SetAttribute%("IntendedOverlap",%s*"[^"]+"%)') ~= nil)
	end

	-- Help text (R-0062): at most 2 words, in sentence case (never capitals only), at the one size (24 px, so 16 px or more on screen
	-- down to a stage scale of 0.67), and each fits the hint's box on every device.
	do
		local help = { W.wait, W.chain, W.hints.Checkers, W.hints.FourInRow, W.hints.Mancala }
		for _, text in help do
			t.check("help text is at most 2 words: " .. text, GameCopy.words(text) <= 2)
			t.check("help text is not all capitals: " .. text, text ~= string.upper(text))
		end
		for _, game in TableLayout.games() do
			for _, dev in DEVICES do
				local L = TableLayout.compute(game, dev.safe)
				local a = TableLayout.audit(L, { yours = true, hint = HINTS[game] })
				t.check(game .. " " .. dev.name .. ": the hint fits its box", not table.find(a.tooWide, "Hint"))
			end
		end
		local shellSrc = fs.readFile("src/client/TableShell.luau")
		t.check("the help line is drawn in sentence case as given", string.find(shellSrc, "string.upper(GameCopy.table", 1, true) == nil)
	end

	-- The captured tally (R-0062): the old tray of spare pieces read as "6 and 6 taken" at the start of a match, so no board game draws
	-- one, and Checkers counts what each side has lost.
	do
		local Checkers = t.load("src/shared/Rules/Checkers.luau")
		local start = Checkers.new().board
		t.equal("nothing is taken before the first state", TableLayout.taken(nil, 1), 0)
		t.equal("nothing of seat 1 is taken at the start", TableLayout.taken(start, 1), 0)
		t.equal("nothing of seat 2 is taken at the start", TableLayout.taken(start, 2), 0)
		local board = table.clone(start)
		local first, king
		for i = 1, 64 do
			if Checkers.owner(board[i]) == 1 then
				if not first then
					first = i
				else
					king = i
				end
			end
		end
		board[first] = 0
		board[king] = 3 -- a king counts as one piece
		t.equal("one piece of seat 1 taken, a king counting once", TableLayout.taken(board, 1), 1)
		t.equal("seat 2 is untouched", TableLayout.taken(board, 2), 0)
		t.equal("all twelve taken on an empty board", TableLayout.taken(table.create(64, 0), 2), 12)

		for _, dev in DEVICES do
			local L = TableLayout.compute("Checkers", dev.safe)
			local r = TableLayout.tally(L)
			t.check(dev.name .. ": the tally has a place", r ~= nil)
			if r then
				local home = if r.plaque then L.by.Plaque else L.free[r.gap]
				t.near(dev.name .. ": the tally is centred across", r.x + r.w / 2, home.x + home.w / 2, 3)
				t.near(dev.name .. ": the tally is centred down", r.y + r.h / 2, home.y + home.h / 2, 3)
				t.check(dev.name .. ": the tally is inside the screen", r.x >= 0 and r.y >= 0 and r.x + r.w <= dev.safe.w and r.y + r.h <= dev.safe.h)
				t.check(dev.name .. ": the tally is 9 px clear of the board", TableLayout.gap(r, L.board) >= 9)
				for _, e in L.items do
					if e.name ~= "Plaque" then
						t.check(dev.name .. ": the tally is 9 px clear of " .. e.name, TableLayout.gap(r, L.hitOf(e)) >= 9)
					end
				end
				for _, z in { L.zones and L.zones[1], L.zones and L.zones[2] } do
					t.check(dev.name .. ": the tally is outside the touch zones", not TableLayout.intersects(r, z))
				end
			end
		end
		t.check("only Checkers has a tally", TableLayout.tally(TableLayout.compute("Mancala", { w = 750, h = 323 })) == nil)
		local artSrc = fs.readFile("src/client/TableArt.luau")
		local shellSrc = fs.readFile("src/client/TableShell.luau")
		t.check("no tray is drawn", string.find(artSrc, "TableArt.tray", 1, true) == nil and string.find(shellSrc, "TableArt.tray", 1, true) == nil)
		local checkersSrc = fs.readFile("src/client/Games/Checkers.luau")
		t.check(
			"Checkers sends the opponent's losses first and yours second",
			string.find(checkersSrc, "shell:setTaken(TableLayout.taken(view.board, 3 - you), TableLayout.taken(view.board, you))", 1, true) ~= nil
		)
	end

	-- The mockup's device table says the same Mancala board size as the build (its 1032x1375 row said 1008x600 while the build and the
	-- mockup's own size data say 1008x720).
	do
		local html = (string.gsub(fs.readFile("docs/ui/ui-board-games-arcade-family.html"), "\r", ""))
		local row = string.match(html, "<tr><td>1032x1375[^\n]*</tr>")
		t.check("the mockup has a 1032x1375 row", row ~= nil)
		if row then
			local board = BOARDS.Mancala.tall
			t.equal("that board is 1008x720", board[1] * 10000 + board[2], 1008 * 10000 + 720)
			t.check("the 1032x1375 row names the Mancala board the build draws", string.find(row, ("%dx%d (pit"):format(board[1], board[2]), 1, true) ~= nil)
		end
	end
end
