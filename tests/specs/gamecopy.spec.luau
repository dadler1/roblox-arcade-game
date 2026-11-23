-- The game screens' copy (card games-ui-overhaul, slice GS0; criteria GG-e, GG-f, GS1-d, decision D6a): every string in
-- GameCopy is within the word budget (at most 8 words a sentence, buttons one word, captions and flashes three), sentence
-- case, no emoji, text arrows or symbols, no "connect four", and "(you)" is never appended to a name. Every server
-- Results note maps to 5 words or fewer and keeps its meaning, and the worst server title, detail and mapped note
-- (the largest values) fit the Results card in the lines the layout allows.

local fs = require("@lune/fs")

local STATION = "src/server/StationService.luau"
local PAYOUTS = "src/server/GamePayouts.luau" -- the solo cabinets' results cards moved here from StationService (AR1)
local TICKETS = "src/server/TicketService.luau"

-- Characters a game string may hold: printable ASCII, the middle dot and the ellipsis (the project's rule).
local MIDDLE_DOT, ELLIPSIS = 0xB7, 0x2026

local function badCodepoints(text)
	local bad = {}
	for _, code in utf8.codes(text) do
		local ok = (code >= 32 and code <= 126) or code == MIDDLE_DOT or code == ELLIPSIS
		if not ok or code >= 0x2190 then
			table.insert(bad, ("U+%04X"):format(code))
		end
	end
	return bad
end

-- Sentences: split on . ! ? and count each on its own.
local function longestSentence(text, words)
	local longest = 0
	for sentence in (text .. "."):gmatch("([^%.!%?]+)[%.!%?]") do
		longest = math.max(longest, words(sentence))
	end
	return longest
end

-- Lines a text needs at `px` per character in a box `width` wide (greedy wrap on spaces).
local function lines(text, perChar, width)
	local count, used = 1, 0
	for word in text:gmatch("%S+") do
		local need = (utf8.len(word) or #word) * perChar
		local space = if used == 0 then 0 else perChar
		if used + space + need > width and used > 0 then
			count += 1
			used = need
		else
			used += space + need
		end
	end
	return count
end

-- A server format string with its placeholders filled: "%%" stays a percent sign, "%d" a number, "%s" a word.
local function fill(format, number, word)
	local out = format:gsub("%%%%", "\1"):gsub("%%d", tostring(number)):gsub("%%s", word):gsub("\1", "%%")
	return out
end

return function(t)
	t.tag("ui")
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local ArcadeKit = t.load("src/shared/ArcadeKit.luau")
	local Config = t.load("src/shared/Config.luau")
	local words = GameCopy.words

	local names = {}
	for _, name in Config.GameNames do
		table.insert(names, name)
	end

	-- The copy table, exactly -----------------------------------------------------------------------------------------
	t.equal("You", GameCopy.shell.you, "You")
	t.equal("Your turn", GameCopy.shell.yourTurn, "Your turn")
	t.equal("Their turn", GameCopy.shell.theirTurn, "Their turn")
	t.equal("Leave", GameCopy.shell.leave, "Leave")
	t.equal("Leave, armed", GameCopy.shell.sure, "Sure?")
	t.deepEqual("the countdown", GameCopy.countdown, { "3", "2", "1", "Go!" })
	t.equal("waiting", GameCopy.waiting.wait, "Waiting for a player")
	t.equal("lobby", GameCopy.waiting.starts, "Starts in")
	t.equal("Checkers hint", GameCopy.checkers.hint, "Tap a piece, then a square")
	t.equal("Checkers mid-chain", GameCopy.checkers.chain, "Jump again or tap Done")
	t.equal("Checkers Done", GameCopy.checkers.done, "Done")
	t.equal("Mancala hint", GameCopy.mancala.hint, "Tap a pit to sow")
	t.equal("Mancala go again", GameCopy.mancala.goAgain, "Go again!")
	t.equal("Mancala capture", GameCopy.mancala.capture, "Capture!")
	t.equal("Four in a Row hint", GameCopy.fourInRow.hint, "Tap a column to drop")
	t.equal("Snake on touch", GameCopy.snake.pictoTouch, "Swipe")
	t.equal("Snake on keys", GameCopy.snake.pictoKeys, "Arrows")
	t.equal("Snake flashes", table.concat({ GameCopy.snake.faster, GameCopy.snake.crashed, GameCopy.snake.newBest }, "|"), "Faster!|Crashed!|New best!")
	t.equal("Bagel Tennis intro", GameCopy.firstTo(Config.SpellVolley.PointsToWin), "First to 3")
	t.equal("Bagel Tennis flashes", GameCopy.spellVolley.point .. "|" .. GameCopy.spellVolley.theirPoint, "Point!|Their point")
	t.equal("Brick Buddies intro pictograms", table.concat(GameCopy.pictos("BrickBuddies", "touch"), "|"), "Catch|Don't drop|Break bricks")
	t.equal("Bagel Tennis intro pictograms", table.concat(GameCopy.pictos("SpellVolley", "touch", 3), "|"), "Hit|First to 3|You're cyan")
	t.equal("Brick Buddies level", GameCopy.level(2), "Level 2!")
	t.equal("Basket Toss pictograms", table.concat({ GameCopy.basketToss.aim, GameCopy.basketToss.hold, GameCopy.basketToss.shoot }, "|"), "Aim|Hold|Shoot")
	local b = GameCopy.basketToss
	t.equal(
		"Basket Toss flashes",
		table.concat({ b.shootFlash, b.wind, b.movingHoop, b.swish, b.onFire, b.two, b.three, b.timeUp }, "|"),
		"Shoot!|Wind!|Moving hoop!|Swish!|On fire!|+2|+3|Time's up!"
	)
	local r = GameCopy.runEscape
	t.equal("Run and Escape pictograms and buttons", table.concat({ r.jump, r.blast, r.exit }, "|"), "Jump|Blast|Exit")
	t.equal(
		"Run and Escape flashes",
		table.concat({ r.run, r.bonk, r.oops, r.squashed, r.checkpoint, GameCopy.escaped(40), r.lockedIn }, "|"),
		"Run!|Bonk!|Oops!|Squashed!|Checkpoint!|Escaped! +40|Locked in!"
	)
	local m = GameCopy.mountainRacers
	t.equal(
		"Racers",
		table.concat({ m.steer, m.practice, m.crash, m.boost, m.finish, GameCopy.place(2, 4), GameCopy.speed(88) }, "|"),
		"Steer|Practice|Crash!|Boost!|Finish!|2nd / 4|88 mph"
	)
	local s = GameCopy.snackDrop
	t.equal(
		"Snack Drop",
		table.concat({ s.catch, s.dodge, s.stunned, s.ten, s.fifty, GameCopy.streak(5), s.bonk, s.thud, s.timeUp }, "|"),
		"Catch|Dodge|Stunned!|+10|+50|5 in a row!|Bonk!|Thud!|Time's up!"
	)
	t.equal("Results buttons", table.concat({ GameCopy.results.again, GameCopy.results.leave, GameCopy.results.done }, "|"), "Again|Leave|Done")
	t.equal("ordinals", GameCopy.ordinal(1) .. GameCopy.ordinal(2) .. GameCopy.ordinal(3) .. GameCopy.ordinal(4), "1st2nd3rd4th")

	-- Every string: budget, case, characters -----------------------------------------------------------------------------
	local entries = GameCopy.entries()
	t.check("there are strings to check (" .. #entries .. ")", #entries >= 70)
	local seen = {}
	for _, e in entries do
		local key, text = e.key, e.text
		t.check(key .. " is unique", not seen[key])
		seen[key] = true
		t.check(key .. " is not empty", text ~= "")
		local w = words(text, names)
		if e.kind == "button" then
			t.check(("%s is a button of one word (%q, %d)"):format(key, text, w), w <= 1)
		elseif e.kind == "sentence" then
			t.check(("%s is %d words (at most 8 a sentence)"):format(key, w), longestSentence(text, function(x)
				return words(x, names)
			end) <= 8)
		else
			t.check(("%s is a caption or flash of 3 words or fewer (%q, %d)"):format(key, text, w), w <= 3)
		end
		t.check(("%s agrees with ArcadeKit.wordCount"):format(key), w == ArcadeKit.wordCount(text, names))
		local bad = badCodepoints(text)
		t.equal(key .. " has no emoji, arrow or symbol " .. table.concat(bad, ","), #bad, 0)
		t.check(
			key .. " has no ASCII arrow",
			not text:find("->", 1, true)
				and not text:find("<-", 1, true)
				and not text:find("=>", 1, true)
				and not text:find(">>", 1, true)
				and not text:find("<<", 1, true)
				and not text:find("[<>^~|\\]")
		)
		-- Sentence case: it starts with a capital, a digit or a plus sign; no word of two letters or more is all capitals.
		t.check(key .. " starts with a capital, a digit or a plus sign", text:find("^[A-Z0-9%+]") ~= nil)
		local shouting = {}
		for word in text:gmatch("%a+") do
			if #word >= 2 and word == word:upper() then
				table.insert(shouting, word)
			end
		end
		t.equal(key .. " has no all-caps word " .. table.concat(shouting, ","), #shouting, 0)
		t.check(key .. ' has no "connect" wording', not text:lower():find("connect", 1, true))
		t.check(key .. " never says (you)", not text:lower():find("(you)", 1, true))
		t.check(key .. " has no keyboard word on a touch screen", e.key == "snake.pictoKeys" or not text:lower():find("arrow", 1, true))
	end
	t.deepEqual(
		"the buttons are Leave, Sure?, Done, Jump, Blast and Again",
		(function()
			local found = {}
			for _, e in entries do
				if e.kind == "button" then
					found[e.text] = true
				end
			end
			local list = {}
			for text in found do
				table.insert(list, text)
			end
			table.sort(list)
			return list
		end)(),
		{ "Again", "Blast", "Done", "Jump", "Leave", "Sure?" }
	)
	t.equal("a sentence is split at its full stops", longestSentence("One two. Three four five!", words), 3)

	-- No "(you)" on a name, ever ------------------------------------------------------------------------------------------
	t.equal("a name stays as it is", GameCopy.cardName("Dan"), "Dan")
	t.equal("a long name is not extended", GameCopy.cardName("ABCDEFGHIJKLMNOPQRST"), "ABCDEFGHIJKLMNOPQRST")
	t.check("the tag is its own word, not a suffix", GameCopy.shell.you == "You" and not GameCopy.cardName("Dan"):find("%(", 1))

	-- Pictograms: touch screens never read keyboard words -----------------------------------------------------------------
	for _, game in GameLayout.games() do
		local touch = GameCopy.pictos(game, "touch", 3)
		local keys = GameCopy.pictos(game, "keys", 3)
		t.check(game .. ": up to three pictograms", #touch <= 3 and #keys <= 3)
		for _, caption in touch do
			local lower = caption:lower()
			t.check(
				game .. ": touch caption " .. caption .. " has no keyboard word",
				not (lower:find("arrow") or lower:find("wasd") or lower:find("space") or lower:find("press") or lower:find("click") or lower:find("key"))
			)
		end
	end
	t.equal("Snake on touch shows Swipe", GameCopy.pictos("Snake", "touch")[1], "Swipe")
	t.equal("Snake with a keyboard shows Arrows", GameCopy.pictos("Snake", "keys")[1], "Arrows")
	t.equal("Bagel Tennis shows the target", GameCopy.pictos("SpellVolley", "touch", 3)[2], "First to 3")
	t.equal("a board has its hint", GameCopy.boardHint("Mancala"), "Tap a pit to sow")
	t.equal("a solo game has no board hint", GameCopy.boardHint("Snake"), nil)

	-- The text budget of each surface (words visible at once; the brief's table) ---------------------------------------------
	local function total(...)
		local n = 0
		for _, text in { ... } do
			n += words(text, names)
		end
		return n
	end
	local sh = GameCopy.shell
	t.equal("a board, your turn: You, Your turn, Leave", total(sh.you, sh.yourTurn, sh.leave), 4)
	t.equal("Checkers, first turn", total(sh.you, sh.yourTurn, sh.leave, GameCopy.checkers.hint), 10)
	t.equal("Mancala, first turn", total(sh.you, sh.yourTurn, sh.leave, GameCopy.mancala.hint), 9)
	t.equal("Four in a Row, first turn", total(sh.you, sh.yourTurn, sh.leave, GameCopy.fourInRow.hint), 9)
	t.equal("Checkers mid-jump, first time", total(sh.you, sh.yourTurn, sh.leave, GameCopy.checkers.chain, GameCopy.checkers.done), 10)
	t.equal("Snake intro", total(sh.you, sh.leave, GameCopy.snake.pictoTouch, "Go!"), 4)
	t.equal("Brick Buddies intro", total(sh.you, sh.leave, table.concat(GameCopy.pictos("BrickBuddies", "touch"), " "), "Go!"), 8)
	t.equal("Bagel Tennis intro", total(sh.you, sh.leave, table.concat(GameCopy.pictos("SpellVolley", "touch", 3), " "), "Go!"), 8)
	t.equal("Basket Toss intro", total(sh.you, sh.leave, "Aim", "Hold", "Shoot", "Go!"), 6)
	t.equal("Run and Escape play", total(sh.you, sh.leave, GameCopy.runEscape.jump, GameCopy.runEscape.blast, GameCopy.runEscape.exit), 5)
	t.equal("the waiting panel", total(GameCopy.waiting.wait, GameCopy.waiting.leave), 5)
	t.equal("the lobby", total(GameCopy.waiting.starts, GameCopy.waiting.leave), 3)
	t.equal("the longest flash", total(GameCopy.streak(5)), 3)
	t.check("the waiting panel is at most 6 words", total(GameCopy.waiting.wait, GameCopy.waiting.leave) <= 6)
	t.check("a flash is at most 6 words", total(GameCopy.streak(5)) <= 6)

	-- Results notes: the server's strings, mapped ----------------------------------------------------------------------------
	local ticketSource = fs.readFile(TICKETS)
	local stationSource = fs.readFile(STATION) .. "\n" .. fs.readFile(PAYOUTS)
	local formats = {
		versusCap = "Daily limit reached: %d tickets a day from matches with other players.",
		none = "No tickets: you've played this opponent a lot today.",
		reduced = "Reduced to %d%%: you've played this opponent a lot today.",
		half = "Half rate for %s today.",
		done = "Today's play tickets are done.",
	}
	for id, format in formats do
		t.check("TicketService still says (" .. id .. "): " .. format, ticketSource:find(format, 1, true) ~= nil)
	end
	local function noteShort(note)
		return GameCopy.shortNote(note)
	end
	do
		local cap = ("Daily limit reached: %d tickets a day from matches with other players."):format(Config.Payouts.VersusDailyCap)
		t.equal("the versus cap note", noteShort(cap), "Daily limit reached")
		t.equal("the repeat-opponent note", noteShort("No tickets: you've played this opponent a lot today."), "No tickets: same opponent today")
		for _, pct in { 1, 25, 50, 75, 99 } do
			local out = noteShort(("Reduced to %d%%: you've played this opponent a lot today."):format(pct))
			t.equal("the reduced note at " .. pct, out, ("Reduced to %d%%: same opponent today"):format(pct))
			t.check("the reduced note at " .. pct .. " is 5 words or fewer", words(out, names) <= 5)
			t.check("the reduced note keeps its percentage", out:find(pct .. "%", 1, true) ~= nil)
		end
		local gameNames = { "Snake", "Snack Drop", "Basket Toss", "Run and Escape", "Mountain Racers practice" }
		for _, name in gameNames do
			t.equal("the half-rate note for " .. name, noteShort(("Half rate for %s today."):format(name)), "Half rate today")
		end
		t.equal("the pool-spent note stays as written", noteShort("Today's play tickets are done."), "Today's play tickets are done.")
		t.check("the pool-spent note is 5 words or fewer", words("Today's play tickets are done.", names) <= 5)
		t.check("the half-rate note is 3 words", words(noteShort("Half rate for Snake today."), nil) == 3)
		t.equal("no note, no text", noteShort(nil), nil)
		t.equal("an empty note, no text", noteShort(""), nil)
		t.equal("an unknown short note stays", noteShort("Nice one."), "Nice one.")
		t.equal("an unknown long note keeps its first 5 words", noteShort("One two three four five six seven eight."), "One two three four five…")
		t.check("the fallback is 5 words", words(noteShort("One two three four five six seven eight."), nil) == 5)
		-- Meaning kept.
		t.check("the cap note still says limit", noteShort(cap):lower():find("limit", 1, true) ~= nil)
		t.check(
			"the no-tickets note still says no tickets and opponent",
			noteShort("No tickets: you've played this opponent a lot today."):find("No tickets", 1, true) ~= nil
				and noteShort("No tickets: you've played this opponent a lot today."):find("opponent", 1, true) ~= nil
		)
	end
	-- Every note literal in the server maps to a short form (a new server note fails here until it is mapped).
	do
		local known, checked = 0, 0
		for _, source in { ticketSource, stationSource } do
			for literal in source:gmatch('note = %(?"([^"]+)"') do
				checked += 1
				local note = fill(literal, 20, "Snake")
				local out = noteShort(note)
				local isFallback = (out == note and words(note, names) > 5) or out:sub(-#"…") == "…" -- a note already within 5 words needs no mapping
				t.check(("the server note %q maps to a known short form (%q)"):format(literal, out), not isFallback)
				t.check(("the short form of %q is 5 words or fewer"):format(literal), words(out, names) <= 5)
				known += 1
			end
		end
		t.check("the scan found the server notes (" .. checked .. ")", checked >= 4)
	end

	-- The worst server title, detail and mapped note fit the Results card --------------------------------------------------------
	do
		local MIDDLE, TIMES = "\u{B7}", "\u{D7}"
		local details = {
			{ "Score %d " .. MIDDLE .. " %d snacks caught " .. MIDDLE .. " stunned %d" .. TIMES, 99999, 999, 99 },
			{ "Score %d " .. MIDDLE .. " %d baskets from %d shots", 99999, 99, 99 },
			{ "Tokens %d/%d/%d/%d = %d " .. MIDDLE .. " time bonus %d " .. MIDDLE .. " score %d", 99, 99, 99, 99, 9999, 999, 99999 },
			{ "You ate %d fruit.", 9999 },
			{ "Levels cleared: %d", 999 },
			{ "Time %s " .. MIDDLE .. " %d crashes " .. MIDDLE .. " %d boosts", "120.5s", 99, 99 },
			{ "%s of %d " .. MIDDLE .. " time %s " .. MIDDLE .. " %d crashes " .. MIDDLE .. " %d boosts", "4th", 4, "120.5s", 99, 99 },
			{ "You beat %s.", "ABCDEFGHIJKLMNOPQRST" },
		}
		for _, d in details do
			t.check("StationService still builds the detail " .. d[1], stationSource:find(d[1], 1, true) ~= nil)
		end
		for _, literal in { "Nobody wins this one.", "Forfeits pay nothing.", " forfeited.", " wins." } do
			t.check("StationService still says " .. literal, stationSource:find(literal, 1, true) ~= nil)
		end
		for _, title in GameCopy.serverTitles do
			t.check("StationService still sends the title " .. title, stationSource:find(title, 1, true) ~= nil or title:find("place!", 1, true) ~= nil)
		end
		local cases = {}
		for _, d in details do
			local text = d[1]:format(table.unpack(d, 2))
			table.insert(cases, text)
		end
		table.insert(cases, "ABCDEFGHIJKLMNOPQRST forfeited.")
		table.insert(cases, "ABCDEFGHIJKLMNOPQRST wins.")
		local notes = {
			"Daily limit reached",
			"No tickets: same opponent today",
			"Reduced to 99%: same opponent today",
			"Half rate today",
			"Today's play tickets are done.",
		}
		local devices =
			{ { name = "phone landscape", w = 750, h = 323 }, { name = "phone portrait", w = 401, h = 720 }, { name = "tablet", w = 1375, h = 974 } }
		for _, dev in devices do
			local safe = { w = dev.w, h = dev.h }
			local base = GameLayout.results(safe, {})
			local width = base.content.w
			local detailAllowed = GameLayout.C.Results.detailLines[base.mode]
			local worstDetail, worstNote = 1, 1
			for _, text in cases do
				local n = lines(text, 8.8, width)
				worstDetail = math.max(worstDetail, n)
				t.check(("%s: detail %q fits %d line(s) (needs %d)"):format(dev.name, text, detailAllowed, n), n <= detailAllowed)
			end
			for _, note in notes do
				local n = lines(note, 8.8, width)
				worstNote = math.max(worstNote, n)
				t.check(("%s: note %q fits 2 lines (needs %d)"):format(dev.name, note, n), n <= 2)
			end
			for _, title in GameCopy.serverTitles do
				t.check(("%s: title %q fits one line at 26 px"):format(dev.name, title), #title * 0.6 * 26 <= width)
			end
			local worst = GameLayout.results(safe, { gain = 1234567, detailLines = worstDetail, noteLines = worstNote, best = true, replay = true })
			t.check(dev.name .. ": the worst title, detail, best and mapped note fit the card (spacer " .. worst.spacer .. ")", worst.fits)
		end
		-- The verbatim notes would not fit the word budget: the longest is over 8 words in one sentence.
		local verbatim = "Daily limit reached: 60 tickets a day from matches with other players."
		t.check("the verbatim cap note is over 8 words (why it is mapped)", words(verbatim, names) > 8)
		-- The whole card's words: title, detail, best, mapped note and two buttons stay within 20.
		local worstWords = 0
		for _, title in GameCopy.serverTitles do
			for _, detail in cases do
				for _, note in notes do
					worstWords = math.max(worstWords, words(title, names) + words(detail, names) + 3 + words(note, names) + 2)
				end
			end
		end
		t.check("a Results card reads at most 20 words, with the mapped notes (" .. worstWords .. ")", worstWords <= 20)
	end

	-- The source of the module itself holds nothing outside the allowed characters ---------------------------------------------
	do
		local source = fs.readFile("src/shared/GameCopy.luau")
		local bad = {}
		for _, code in utf8.codes(source) do
			if code >= 0x2190 and code ~= ELLIPSIS then
				table.insert(bad, ("U+%04X"):format(code))
			end
		end
		t.equal("GameCopy.luau has no arrow, symbol or emoji " .. table.concat(bad, ","), #bad, 0)
		t.check("GameCopy.luau never says connect", not source:lower():find("connect", 1, true))
	end
end
