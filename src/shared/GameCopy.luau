--!nonstrict
-- Every player-visible string of the game screens (card games-ui-overhaul, slice GS0), from the UI brief's copy table
-- (docs/ui/games-ui-overhaul.md). Pure, so a Lune spec (tests/specs/gamecopy.spec.luau) can count the words: sentence
-- case, at most 8 words a sentence, a button is one word, no emoji, no text arrows. Names and numbers are exempt from the
-- word count (a token with no letter is not a word). Pictograms are drawn icons; only their captions live here.
--
-- Also here: the client-side mapping of the server's Results notes to 5 words or fewer (decision D6a: the server's
-- strings are not changed; the card shows the short form). The server strings it knows are in src/server/TicketService
-- (payMatch, payCapped); anything else falls back to its first 5 words.

local GameCopy = {}

GameCopy.shell = {
	you = "You", -- the tag on your own card; never appended to a name
	yourTurn = "Your turn",
	theirTurn = "Their turn",
	leave = "Leave",
	sure = "Sure?", -- Leave, armed
}

-- The board games' table (client/TableShell, shared/TableLayout): the arcade font at one text size. Titles of one or two words are in
-- capitals; help text is in sentence case and at most 2 words (card gate-game-screens, R-0062). The opponent's name is plain text;
-- your own is never shown. Hints are what the shell shows (a game's own hint text is ignored except Checkers' chain line, which is
-- `GameCopy.checkers.chain` in this case).
GameCopy.table = {
	yourTurn = "YOUR TURN",
	theirTurn = "THEIR TURN",
	wait = "Please wait",
	done = "DONE",
	leave = "LEAVE",
	vs = "VS",
	seconds = "s", -- "18s"
	chain = "Jump again",
	taken = "TAKEN", -- Checkers' captured tally
	hints = { Checkers = "Tap piece", FourInRow = "Tap column", Mancala = "Tap pit" },
}

-- The arcade screens' words on their status icons, pads and how-to cells (card ui-arcade-followups, R-0041): upper case, the one text
-- size, never an icon alone. Not in `entries` (the sentence rules are for the lower-case copy). `stat` is by stat key.
GameCopy.arcade = {
	stat = {
		score = "SCORE",
		time = "TIME",
		best = "BEST",
		streak = "COMBO",
		life = "LIVES",
		place = "PLACE",
		speed = "SPEED",
		level = "LEVEL",
		bricks = "BRICKS",
		mine = "YOU",
		theirs = "THEM",
	},
	pads = { fire = "BLAST", jump = "JUMP", left = "LEFT", right = "RIGHT", move = "MOVE", steer = "STEER", shake = "SHAKE" },
	cells = {
		RunEscape = { "GET OUT" },
		MountainRacers = { "FINISH FIRST" },
		BasketToss = { "AIM", "HOLD", "SHOOT" },
		SpellVolley = { "FIRST TO 3" },
		Snake = { "SWIPE", "EAT", "AVOID" },
		FizzFloat = { "SHAKE", "FLOAT", "LAND" },
		MoleMallet = { "BOOP", "GOLD", "SHH" },
		BottleSplash = { "TAP YOURS", "GOLD TOGETHER", "SPLASH" },
		TowerStack = { "TAKE TURNS", "DROP", "STACK" },
		SnackTray = { "TILT", "FIT", "TOGETHER" },
	},
	power = "POWER",
}

GameCopy.countdown = { "3", "2", "1", "Go!" }

GameCopy.waiting = {
	wait = "Waiting for a player",
	starts = "Starts in", -- followed by the seconds
	leave = "Leave",
}

GameCopy.checkers = {
	hint = "Tap a piece, then a square",
	chain = "Jump again or tap Done",
	done = "Done",
}

GameCopy.mancala = {
	hint = "Tap a pit to sow",
	goAgain = "Go again!",
	capture = "Capture!",
}

GameCopy.fourInRow = {
	hint = "Tap a column to drop",
}

GameCopy.snake = {
	pictoTouch = "Swipe",
	pictoKeys = "Arrows", -- only where the keyboard is the input
	faster = "Faster!",
	crashed = "Crashed!",
	newBest = "New best!",
}

GameCopy.spellVolley = {
	introFormat = "First to %d", -- Config.SpellVolley.PointsToWin
	pictoHit = "Hit", -- intro card, picture 1: the paddle and the bagel
	pictoMine = "You're cyan", -- intro card, picture 3: the cyan paddle is yours
	point = "Point!",
	theirPoint = "Their point",
}

GameCopy.brickBuddies = {
	pictoCatch = "Catch", -- intro card, picture 1: the ball and the paddle
	pictoKeep = "Don't drop", -- picture 2: the heart (the balls in play are the shared life)
	pictoBreak = "Break bricks", -- picture 3
	level = "Level", -- the plaque in the left wall column (drawn in capitals)
	bricks = "Bricks", -- the plaque in the right wall column: how many bricks are left
	levelFormat = "Level %d!",
	highFive = "High five!", -- both paddles return the same ball in a row
}

GameCopy.basketToss = {
	aim = "Aim",
	hold = "Hold",
	shoot = "Shoot",
	power = "Power", -- the label over the power meter (drawn in capitals like the flash words)
	shootFlash = "Shoot!",
	wind = "Wind!",
	movingHoop = "Moving hoop!",
	swish = "Swish!",
	onFire = "On fire!",
	two = "+2",
	three = "+3",
	timeUp = "Time's up!",
}

-- Fizz Float (R-0027): the words are the verbs; everything else is a picture. Drawn in capitals like the flash words.
GameCopy.fizzFloat = {
	intro = "Shake and float",
	shake = "Shake",
	float = "Float",
	land = "Land",
	pop = "Pop!", -- the flash word when the can leaves
	boing = "Boing!", -- a jelly pad
	puff = "Puff!", -- the can lands on the counter: a soft puff, never a failure
	topSpeed = "Top speed!", -- once a launch, when the taps come faster than the shake can count
	hold = "Hold",
	steer = "Steer",
	fullTable = "Full table!",
	tasty = "Tasty run!",
	goodFizz = "Good fizz!",
	ended = "Run ended",
}

-- Mole Mallet (R-0073): soft words. A moles squeaks and pops back down, a cat sleeps on; nothing is ever lost.
GameCopy.moleMallet = {
	intro = "Boop the moles",
	boop = "Boop",
	gold = "Gold",
	shh = "Shh",
	goldFlash = "Gold!",
	boopsFormat = "You booped %d moles!", -- the result card
	timeUp = "Time's up!",
	ended = "Round ended",
}

-- Co-op games (R-0073): the soft line a lone player reads before a practice round, and the notes on the results card.
-- Bottle Splash Team (R-0073, docs/ui/bottle-splash-team.md): soft words; a bottle is soaked, a miss costs nothing.
GameCopy.bottleSplash = {
	you = "You", -- drawn in capitals by the screen
	pal = "Pal",
	double = "Double!",
	wavesFormat = "%d waves!", -- the result card (team)
	allWaves = "All 4 waves!",
	practiceTitle = "Nice splashing!",
	doublesFormat = "Doubles: %d",
	ended = "Round ended",
	palLeft = "Your pal left",
}

-- Snack Tray Tilt (R-0073, docs/ui/snack-tray-tilt.md): the role words are the screen's own (SIDES, ENDS, UP, DOWN). Soft: a snack that
-- rolls off is a thud, never a fault, and the result says what the pair served together.
GameCopy.snackTray = {
	pal = "Pal", -- the screen draws these in capitals
	bot = "Bot",
	served = "Served!",
	title = "Nice teamwork!",
	palLeft = "Your pal left",
	servedFormat = "You served %d trays together!",
	servedOne = "You served 1 tray together!",
	none = "Nice try together!",
	ended = "Round ended",
}

-- Tower Stack Together (R-0073, docs/ui/tower-stack-together.md): the result says what the pair built; it never names a player.
GameCopy.towerStack = {
	drop = "Drop", -- the pad draws it in capitals
	wait = "Wait",
	perfect = "Perfect!",
	floorsFormat = "You built %d floors together!", -- the result card (team)
	perfectsFormat = "Perfect drops: %d",
	palLeft = "Your pal left",
}

GameCopy.coop = {
	practiceLine = "Practice: half tickets. Bring a friend for full tickets.",
	idleNote = "No tickets: no moves made.",
	repeatNote = "Reduced to %d%%: same partner today.", -- the percent as TicketService.payMatch gives it
	noneNote = "No tickets: same partner today.",
	practiceNoProgress = "Practice needs a cleared step.",
	playWithBot = "Play with bot", -- the waiting panel button that starts practice now, with no wait (R-0078)
}

GameCopy.runEscape = {
	jump = "Jump",
	blast = "Blast",
	exit = "Exit", -- the pictogram caption and the door sign
	run = "Run!",
	bonk = "Bonk!",
	oops = "Oops!",
	squashed = "Squashed!",
	checkpoint = "Checkpoint!",
	escapedFormat = "Escaped! +%d",
	lockedIn = "Locked in!",
}

GameCopy.mountainRacers = {
	steer = "Steer",
	practice = "Practice",
	crash = "Crash!",
	boost = "Boost!",
	finish = "Finish!",
	placeFormat = "%s / %d", -- "2nd / 4"
	speedFormat = "%d mph",
}

GameCopy.snackDrop = {
	catch = "Catch",
	dodge = "Dodge",
	stunned = "Stunned!",
	ten = "+10",
	fifty = "+50",
	streakFormat = "%d in a row!",
	bonk = "Bonk!",
	thud = "Thud!",
	timeUp = "Time's up!",
}

GameCopy.results = {
	again = "Again",
	leave = "Leave",
	done = "Done",
	playTogether = "Play again together", -- R-0082: three words on purpose (Decisions 2026-12-02: clear purpose over one word)
	waitingFormat = "Waiting for %s", -- the partner's name, shortened by InviteRules.shortName
	invite = "Invite",
}

function GameCopy.waitingFor(name: string): string
	return GameCopy.results.waitingFormat:format(name)
end

-- The titles the server sends (StationService.payout), shown as they are. Listed so a spec can check they fit.
GameCopy.serverTitles = {
	"You win!",
	"You lose",
	"Draw",
	"You forfeited",
	"Game over",
	"Time's up!",
	"Practice run done!",
	"Out of time",
	"1st place!",
	"2nd place!",
	"3rd place!",
	"4th place!",
	"Didn't finish",
	"You escaped!",
	"Locked in!",
	"Your partner left",
}

-- Keys whose text is a button (one word), and the ones that are whole sentences (at most 8 words). Everything else is a
-- caption, a pill or a flash word (at most 3 words).
GameCopy.ButtonKeys = {
	["shell.leave"] = true,
	["shell.sure"] = true,
	["waiting.leave"] = true,
	["checkers.done"] = true,
	["runEscape.jump"] = true,
	["runEscape.blast"] = true,
	["results.again"] = true,
	["results.leave"] = true,
	["results.done"] = true,
}
GameCopy.SentenceKeys = {
	["waiting.wait"] = true,
	["checkers.hint"] = true,
	["checkers.chain"] = true,
	["mancala.hint"] = true,
	["fourInRow.hint"] = true,
	["snackTray.servedFormat"] = true, -- the result line: "You served 3 trays together!"
	["snackTray.servedOne"] = true,
	["towerStack.floorsFormat"] = true, -- the result line: "You built 23 floors together!"
}

local ORDINALS = { "1st", "2nd", "3rd", "4th" }

function GameCopy.ordinal(n: number): string
	return ORDINALS[n] or (tostring(n) .. "th")
end

function GameCopy.firstTo(points: number): string
	return GameCopy.spellVolley.introFormat:format(points)
end

function GameCopy.level(n: number): string
	return GameCopy.brickBuddies.levelFormat:format(n)
end

function GameCopy.escaped(tickets: number): string
	return GameCopy.runEscape.escapedFormat:format(tickets)
end

function GameCopy.place(place: number, count: number): string
	return GameCopy.mountainRacers.placeFormat:format(GameCopy.ordinal(place), count)
end

function GameCopy.speed(mph: number): string
	return GameCopy.mountainRacers.speedFormat:format(mph)
end

function GameCopy.traysServed(n: number): string
	if n <= 0 then
		return GameCopy.snackTray.none
	elseif n == 1 then
		return GameCopy.snackTray.servedOne
	end
	return GameCopy.snackTray.servedFormat:format(n)
end

function GameCopy.waves(n: number): string
	return GameCopy.bottleSplash.wavesFormat:format(n)
end

function GameCopy.floors(n: number): string
	return GameCopy.towerStack.floorsFormat:format(n)
end

function GameCopy.boops(n: number): string
	return GameCopy.moleMallet.boopsFormat:format(n)
end

function GameCopy.streak(n: number): string
	return GameCopy.snackDrop.streakFormat:format(n)
end

-- A player's name on a card is the name, nothing appended: "You" is its own tag, never "(you)".
function GameCopy.cardName(displayName: string): string
	return displayName
end

-- A name cut to `chars` characters with "..." (at most `chars` in all), upper case: the opponent's plain-text name on the table.
function GameCopy.tableName(displayName: string, chars: number): string
	local name = string.upper(displayName)
	if #name <= chars then
		return name
	end
	return string.sub(name, 1, math.max(1, chars - 3)) .. "..."
end

-- The board games' one-line hint, or nil.
function GameCopy.boardHint(gameType: string): string?
	local group = ({ Checkers = GameCopy.checkers, Mancala = GameCopy.mancala, FourInRow = GameCopy.fourInRow })[gameType]
	return group and group.hint or nil
end

-- The intro card's pictogram captions (up to 3). `device` is "touch" or "keys"; `points` is the Bagel Tennis target.
function GameCopy.pictos(gameType: string, device: string?, points: number?): { string }
	local keys = device == "keys"
	if gameType == "Snake" then
		return { if keys then GameCopy.snake.pictoKeys else GameCopy.snake.pictoTouch }
	elseif gameType == "SpellVolley" then
		return { GameCopy.spellVolley.pictoHit, GameCopy.firstTo(points or 3), GameCopy.spellVolley.pictoMine }
	elseif gameType == "BrickBuddies" then
		return { GameCopy.brickBuddies.pictoCatch, GameCopy.brickBuddies.pictoKeep, GameCopy.brickBuddies.pictoBreak }
	elseif gameType == "BasketToss" then
		return { GameCopy.basketToss.aim, GameCopy.basketToss.hold, GameCopy.basketToss.shoot }
	elseif gameType == "RunEscape" then
		return { GameCopy.runEscape.jump, GameCopy.runEscape.blast, GameCopy.runEscape.exit }
	elseif gameType == "MountainRacers" then
		return { GameCopy.mountainRacers.steer }
	elseif gameType == "SnackDrop" then
		return { GameCopy.snackDrop.catch, GameCopy.snackDrop.dodge }
	elseif gameType == "FizzFloat" then
		return { GameCopy.fizzFloat.shake, GameCopy.fizzFloat.float, GameCopy.fizzFloat.land }
	elseif gameType == "MoleMallet" then
		return { GameCopy.moleMallet.boop, GameCopy.moleMallet.gold, GameCopy.moleMallet.shh }
	elseif gameType == "BottleSplash" then
		return { "Tap yours", "Gold together", "Splash" }
	elseif gameType == "TowerStack" then
		return { "Take turns", "Drop", "Stack" }
	elseif gameType == "SnackTray" then
		return { "Tilt", "Fit", "Together" }
	end
	return {}
end

-- Words a player reads in `text`: whitespace-separated tokens with a letter in them, after the `names` (game, item and
-- player names) are taken out. The same rule as ArcadeKit.wordCount.
function GameCopy.words(text: string, names: { string }?): number
	local rest = text
	if names then
		local sorted = table.clone(names)
		table.sort(sorted, function(a, b)
			return #a > #b
		end)
		for _, name in sorted do
			if name ~= "" then
				local from = 1
				while true do
					local s, e = string.find(rest, name, from, true)
					if not s then
						break
					end
					rest = string.sub(rest, 1, s - 1) .. " " .. string.sub(rest, e + 1)
					from = s + 1
				end
			end
		end
	end
	local count = 0
	for token in string.gmatch(rest, "%S+") do
		if string.find(token, "%a") then
			count += 1
		end
	end
	return count
end

-- Every string on the game screens as { key, text, kind } (kind: button, sentence or label), with the formats filled
-- by sample values (the worst widths: two digits, "4th"). For the spec.
function GameCopy.entries(): { { key: string, text: string, kind: string } }
	local out = {}
	local function add(key: string, text: string)
		local kind = if GameCopy.ButtonKeys[key] then "button" elseif GameCopy.SentenceKeys[key] then "sentence" else "label"
		table.insert(out, { key = key, text = text, kind = kind })
	end
	local formats = {
		["spellVolley.introFormat"] = GameCopy.firstTo(3),
		["brickBuddies.levelFormat"] = GameCopy.level(10),
		["runEscape.escapedFormat"] = GameCopy.escaped(40),
		["mountainRacers.placeFormat"] = GameCopy.place(4, 4),
		["mountainRacers.speedFormat"] = GameCopy.speed(88),
		["snackDrop.streakFormat"] = GameCopy.streak(5),
		["moleMallet.boopsFormat"] = GameCopy.boops(27),
		["bottleSplash.wavesFormat"] = GameCopy.waves(3),
		["snackTray.servedFormat"] = GameCopy.traysServed(3),
		["bottleSplash.doublesFormat"] = GameCopy.bottleSplash.doublesFormat:format(4),
		["towerStack.floorsFormat"] = GameCopy.floors(23),
		["towerStack.perfectsFormat"] = GameCopy.towerStack.perfectsFormat:format(4),
		["results.waitingFormat"] = GameCopy.waitingFor("Maximili…"),
	}
	for _, group in
		{
			"shell",
			"waiting",
			"checkers",
			"mancala",
			"fourInRow",
			"snake",
			"spellVolley",
			"brickBuddies",
			"basketToss",
			"runEscape",
			"fizzFloat",
			"moleMallet",
			"bottleSplash",
			"towerStack",
			"snackTray",
			"mountainRacers",
			"snackDrop",
			"results",
		}
	do
		for key, text in GameCopy[group] do
			local path = group .. "." .. key
			add(path, formats[path] or text)
		end
	end
	for i, digit in GameCopy.countdown do
		add("countdown." .. i, digit)
	end
	for i, title in GameCopy.serverTitles do
		add("serverTitles." .. i, title)
	end
	table.sort(out, function(a, b)
		return a.key < b.key
	end)
	return out
end

-- Results notes ------------------------------------------------------------------------------------------------------------

local NOTE_WORDS = 5

-- The server's Results notes in 5 words or fewer (decision D6a). Known formats (TicketService.payMatch and payCapped):
--   "Daily limit reached: 60 tickets a day from matches with other players."  to "Daily limit reached"
--   "No tickets: you've played this opponent a lot today."                    to "No tickets: same opponent today"
--   "Reduced to 50%: you've played this opponent a lot today."                to "Reduced to 50%: same opponent today"
--   "Half rate for Snake today."                                              to "Half rate today"
--   "Today's play tickets are done."                                          stays (5 words)
-- Anything else keeps its first 5 words (with an ellipsis when cut). nil and "" give nil.
function GameCopy.shortNote(note: string?): string?
	if type(note) ~= "string" or note == "" then
		return nil
	end
	if note:match("^Daily limit reached: %d+ tickets a day from matches with other players%.$") then
		return "Daily limit reached"
	end
	if note:match("^No tickets: you've played this opponent a lot today%.$") then
		return "No tickets: same opponent today"
	end
	local percent = note:match("^Reduced to (%d+)%%: you've played this opponent a lot today%.$")
	if percent then
		return ("Reduced to %s%%: same opponent today"):format(percent)
	end
	-- The co-op repeat note (GameCopy.coop.repeatNote) is 6 words with its percent; the card shows it as "Reduced to 50%: same partner".
	local coopPercent = note:match("^Reduced to (%d+)%%: same partner today%.$")
	if coopPercent then
		return ("Reduced to %s%%: same partner"):format(coopPercent)
	end
	if note:match("^Half rate for .+ today%.$") then
		return "Half rate today"
	end
	local tokens = {}
	for token in note:gmatch("%S+") do
		table.insert(tokens, token)
	end
	if #tokens <= NOTE_WORDS then
		return note
	end
	return table.concat(tokens, " ", 1, NOTE_WORDS) .. "…"
end

return GameCopy
