-- First-session hint rules: which stage a player is on (cabinet, then a tutorial
-- mog at the arena), when to stop, which cabinet or regular it points at, and
-- that every guide game really is a solo game that starts at once.

return function(t)
	local FirstSteps = t.load("src/shared/FirstSteps.luau")
	local Config = t.load("src/shared/Config.luau")
	local Regulars = t.load("src/shared/Regulars.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")

	-- Stages.
	t.equal("a new player starts on a cabinet", FirstSteps.stage({ seen = {}, inventory = {} }), "cabinet")
	t.equal("no onboarding data yet is still new", FirstSteps.stage({ inventory = {} }), "cabinet")
	t.equal("other steps alone stay on the cabinet", FirstSteps.stage({ seen = { FirstSit = 10 }, inventory = {} }), "cabinet")
	t.equal("no profile yet shows nothing", FirstSteps.stage(nil), nil)
	t.equal(
		"a finished match moves to the arena while battles are live",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120 }, inventory = {}, battlesLive = true }),
		"arena"
	)
	t.equal("a prize in the inventory ends the hint", FirstSteps.stage({ seen = {}, inventory = { SnackBarCap = true } }), nil)
	t.equal("the starter pet alone is still a new player", FirstSteps.stage({ seen = {}, inventory = { DicePup = true } }), "cabinet")
	t.equal("the starter pet plus a prize ends the hint", FirstSteps.stage({ seen = {}, inventory = { DicePup = true, SnackBarCap = true } }), nil)
	t.equal(
		"a prize ends the arena stage too",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120 }, inventory = { SnackBarCap = true }, battlesLive = true }),
		nil
	)
	t.equal(
		"a first mog ends the hint",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, FirstMogFinished = 200 }, inventory = {}, battlesLive = true }),
		nil
	)
	t.equal("a mog before any cabinet match ends it too", FirstSteps.stage({ seen = { FirstMogFinished = 90 }, inventory = {} }), nil)

	local offered = { FirstMatchFinished = 120, [FirstSteps.OFFERED_KEY] = 125, [FirstSteps.CLAW_OFFERED_KEY] = 126 }
	t.equal(
		"the arena stage stays on in the session it was offered",
		FirstSteps.stage({ seen = offered, inventory = {}, offeredThisSession = true, battlesLive = true }),
		"arena"
	)
	t.equal("a later session doesn't offer the arena again", FirstSteps.stage({ seen = offered, inventory = {}, battlesLive = true }), nil)
	t.equal(
		"the offered session still stops at a first mog",
		FirstSteps.stage({
			seen = { FirstMatchFinished = 120, FirstMogFinished = 130, ArenaOffered = 125 },
			inventory = {},
			offeredThisSession = true,
			battlesLive = true,
		}),
		nil
	)

	-- The claw stage (R-0076 criterion 1).
	local matched = { FirstMatchFinished = 120 }
	t.equal("with battles hidden a finished match moves to the claw", FirstSteps.stage({ seen = matched, inventory = {}, battlesLive = false }), "claw")
	t.equal("no battlesLive field reads as hidden", FirstSteps.stage({ seen = matched, inventory = {} }), "claw")
	t.equal("the same view with battles live is the arena", FirstSteps.stage({ seen = matched, inventory = {}, battlesLive = true }), "arena")
	t.equal(
		"with battles live the claw follows a used arena offer",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, ArenaOffered = 125 }, inventory = {}, battlesLive = true }),
		"claw"
	)
	t.equal(
		"an arena offer used up while battles were hidden does not block the claw",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, ArenaOffered = 125 }, inventory = {} }),
		"claw"
	)
	t.equal(
		"the claw stage stays on in the session it was offered",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, ClawOffered = 125 }, inventory = {}, clawThisSession = true }),
		"claw"
	)
	t.equal("a later session doesn't offer the claw again", FirstSteps.stage({ seen = { FirstMatchFinished = 120, ClawOffered = 125 }, inventory = {} }), nil)
	t.equal(
		"a first claw play ends the claw stage",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, ClawOffered = 125, FirstSpin = 300 }, inventory = {}, clawThisSession = true }),
		nil
	)
	t.equal("a first claw play before any match ends the hint", FirstSteps.stage({ seen = { FirstSpin = 300 }, inventory = {} }), nil)
	t.equal("a prize ends the claw stage", FirstSteps.stage({ seen = matched, inventory = { SnackBarCap = true }, clawThisSession = true }), nil)
	t.equal(
		"a first mog ends the claw stage",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, FirstMogFinished = 130 }, inventory = {}, clawThisSession = true }),
		nil
	)
	t.equal("the claw key is ClawOffered", FirstSteps.CLAW_OFFERED_KEY, "ClawOffered")

	t.check("a new player is guided", FirstSteps.shouldGuide({ seen = {}, inventory = {} }))
	t.check("a player on the arena stage is guided", FirstSteps.shouldGuide({ seen = { FirstMatchFinished = 120 }, inventory = {}, battlesLive = true }))
	t.check("a player on the claw stage is guided", FirstSteps.shouldGuide({ seen = { FirstMatchFinished = 120 }, inventory = {} }))
	t.check("no profile yet is not guided", not FirstSteps.shouldGuide(nil))
	t.check("a mogged player is not guided", not FirstSteps.shouldGuide({ seen = { FirstMogFinished = 1 }, inventory = {} }))

	-- When to stop, and the pitch.
	t.check("the arena hint is live at the start", not FirstSteps.arenaExpired(0))
	t.check("the arena hint is live just before its limit", not FirstSteps.arenaExpired(Config.FirstSteps.ArenaHintSeconds - 0.25))
	t.check("the arena hint gives up at its limit", FirstSteps.arenaExpired(Config.FirstSteps.ArenaHintSeconds))
	t.check("the pitch shows at the start of the cabinet stage", FirstSteps.showPitch("cabinet", 0))
	t.check("the pitch is gone after its seconds", not FirstSteps.showPitch("cabinet", Config.FirstSteps.PitchSeconds))
	t.check("the pitch never shows on the arena stage", not FirstSteps.showPitch("arena", 0))
	t.check("the pitch never shows with no stage", not FirstSteps.showPitch(nil, 0))
	t.equal("the pitch line is the short in-game line", FirstSteps.pitchLine(), "Play, win, aura up!")
	t.check("the pitch fits two lines on the widest hint", #FirstSteps.pitchLine() <= 70)

	-- Cabinets.
	local from = { x = 0, y = 0, z = 0 }
	local function station(name, gameType, x, free)
		return { name = name, gameType = gameType, x = x, y = 0, z = 0, free = free }
	end

	local near = station("Snake_1", "Snake", 10, true)
	local far = station("SnackDrop_1", "SnackDrop", 40, true)
	t.equal("nearest free guide cabinet wins", FirstSteps.pickTarget({ far, near }, from), near)
	t.equal("a taken cabinet is skipped", FirstSteps.pickTarget({ station("Snake_1", "Snake", 10, false), far }, from), far)
	t.equal("nothing free gives nil", FirstSteps.pickTarget({ station("Snake_1", "Snake", 10, false) }, from), nil)
	t.equal("no candidates gives nil", FirstSteps.pickTarget({}, from), nil)
	t.equal("two-seat games are never targets", FirstSteps.pickTarget({ station("Checkers_1", "Checkers", 1, true) }, from), nil)
	t.equal("a solo game outside the list is skipped", FirstSteps.pickTarget({ station("MountainRacers_1", "MountainRacers", 1, true) }, from), nil)

	local a, b = station("Snake_2", "Snake", 10, true), station("Snake_1", "Snake", 10, true)
	t.equal("a tie goes to the lower name", FirstSteps.pickTarget({ a, b }, from), b)
	t.equal("a tie goes to the lower name in any order", FirstSteps.pickTarget({ b, a }, from), b)

	t.equal("the line names the game", FirstSteps.line(near), "Try Snake! Follow the arrow.")
	t.equal("the line for no target", FirstSteps.line(nil), "Find a glowing stool and tap Sit")
	t.check("the line uses the display name", FirstSteps.line(station("RunEscape_1", "RunEscape", 1, true)):find("Run and Escape", 1, true) ~= nil)

	for _, gameType in Config.FirstSteps.Games do
		t.check(gameType .. " is a one-seat game", Config.SeatsRequired[gameType] == 1)
		t.check(gameType .. " has no lobby wait", Config.LobbySeconds[gameType] == nil)
		t.check(gameType .. " has a display name", Config.GameNames[gameType] ~= nil)
	end

	-- Tutorial regulars.
	local function regular(key, x, free)
		local def = Regulars.byName(key)
		return { key = key, name = def.name, clashTell = def.clashTell, x = x, y = 0, z = 0, free = free }
	end
	local pete = regular("PixelPete", 30, true)
	t.equal("the tutorial regular is picked", FirstSteps.pickRegular({ regular("ComboCarl", 1, true), pete }, from), pete)
	t.equal("a busy tutorial regular is skipped", FirstSteps.pickRegular({ regular("PixelPete", 30, false) }, from), nil)
	t.equal(
		"with no tutorial regular free, the nearest free regular of any kind is next",
		FirstSteps.pickRegular({ regular("ComboCarl", 1, true) }, from).key,
		"ComboCarl"
	)
	t.equal(
		"a tutorial regular beats a nearer one outside the list",
		FirstSteps.pickRegular({ regular("ComboCarl", 1, true), regular("PixelPete", 9, true) }, from).key,
		"PixelPete"
	)
	t.equal("a busy regular is never pointed at", FirstSteps.pickRegular({ regular("ComboCarl", 1, false) }, from), nil)
	t.equal("no regulars gives nil", FirstSteps.pickRegular({}, from), nil)
	t.equal("the arena line shows the regular's tell", FirstSteps.arenaLine(pete), "Pixel Pete takes his time. Tap for an aura battle!")
	t.equal("with nobody free the line says to find someone, and never names the arena or a mog", FirstSteps.arenaLine(nil), "Find someone to battle")
	t.check(
		"no hint line says mog or arena any more",
		FirstSteps.arenaLine(pete):lower():find("mog", 1, true) == nil and FirstSteps.arenaLine(nil):lower():find("arena", 1, true) == nil
	)
	t.check("the arena line stays short enough for two lines", #FirstSteps.arenaLine(pete) <= 70)
	-- the tutorial line is the regular's clashTell: never a move or a habit
	for _, key in Config.FirstSteps.TutorialRegulars do
		local def = Regulars.byName(key)
		t.check(key .. " has a clash tell for the tutorial", def ~= nil and type(def.clashTell) == "string" and def.clashTell ~= "")
		t.check(key .. "'s clash line stays short enough for two lines", def ~= nil and #FirstSteps.arenaLine(regular(key, 1, true)) <= 70)
	end
	t.check("the line names no move or habit", FirstSteps.arenaLine(pete):find("Disrespect", 1, true) == nil)

	for _, key in Config.FirstSteps.TutorialRegulars do
		local def = Regulars.byName(key)
		t.check(key .. " is a real regular", def ~= nil)
		t.check(key .. " has a level to play at", def ~= nil and Config.AuraClash.Levels[def.level] ~= nil)
	end

	-- The claw line (R-0076): name and cost from Config.Wheels by Config.FirstSteps.ClawWheel.
	t.equal("the claw stage names the Basic Claw", Config.FirstSteps.ClawWheel, "Basic")
	local clawWheel = FirstSteps.clawWheel()
	t.check("the claw wheel is a real wheel", clawWheel ~= nil and clawWheel.id == Config.FirstSteps.ClawWheel)
	t.equal("Basic Claw costs 50", clawWheel.cost, 50)
	local text, canPay = FirstSteps.clawLine(62, 0, true)
	t.equal("the line when the player can pay", text, "Basic Claw: 50 tickets, you have 62. Follow the arrow!")
	t.check("and the arrow goes to a claw", canPay == true)
	text, canPay = FirstSteps.clawLine(31, 0, true)
	t.equal("the line when the player cannot pay", text, "Basic Claw: 50 tickets, you have 31. Play to earn 19 more!")
	t.check("and the arrow stays on a guide cabinet", canPay == false)
	text, canPay = FirstSteps.clawLine(50, 0, true)
	t.check("exactly the cost can pay", canPay == true and text:find("you have 50", 1, true) ~= nil)
	text, canPay = FirstSteps.clawLine(80, 40, true)
	t.equal("a restricted account counts earned tickets only", text, "Basic Claw: 50 tickets, you have 40. Play to earn 10 more!")
	t.check("so it cannot pay with bought tickets", canPay == false)
	text, canPay = FirstSteps.clawLine(80, 40, false)
	t.equal("an unrestricted account counts every ticket", text, "Basic Claw: 50 tickets, you have 80. Follow the arrow!")
	t.check("and can pay", canPay == true)
	t.equal("no balance yet reads as 0", (FirstSteps.clawLine(nil, nil, true)), "Basic Claw: 50 tickets, you have 0. Play to earn 50 more!")
	for _, have in { 0, 31, 49, 50, 99999 } do
		local line = FirstSteps.clawLine(have, 0, true)
		t.check(("the claw line at %d stays short enough for two lines"):format(have), #line <= 70)
		t.check(
			("the claw line at %d names no shop and no key"):format(have),
			line:lower():find("shop", 1, true) == nil and line:lower():find("press", 1, true) == nil
		)
	end
	-- The hint's "have" is the server's spend rule (review finding 3): restricted counts TicketWallet.earned, the same
	-- number WheelService checks against the cost; unrestricted counts every ticket.
	local TicketWallet = t.load("src/server/TicketWallet.luau")
	for _, case in { { 0, 0 }, { 40, 0 }, { 31, 0 }, { 80, 40 }, { 60, 60 }, { 50, 10 }, { 120, 70 }, { 10, 30 } } do
		local tickets, paid = case[1], case[2]
		t.equal(
			("restricted have at %d/%d is TicketWallet.earned"):format(tickets, paid),
			FirstSteps.clawHave(tickets, paid, true),
			TicketWallet.earned(tickets, paid)
		)
		t.equal(("unrestricted have at %d/%d is every ticket"):format(tickets, paid), FirstSteps.clawHave(tickets, paid, false), tickets)
	end

	-- The line follows Config: another claw wheel changes the name and the cost.
	Config.FirstSteps.ClawWheel = "Epic"
	t.equal("the line follows Config.FirstSteps.ClawWheel", (FirstSteps.clawLine(62, 0, true)), "Epic Claw: 100 tickets, you have 62. Play to earn 38 more!")
	Config.FirstSteps.ClawWheel = "Basic"

	-- The claw cabinet the arrow points at.
	local function claw(name, tier, x, enabled)
		return { name = name, tier = tier, x = x, y = 0, z = 0, enabled = enabled }
	end
	local basicFar = claw("ClawCabinet_2", "Basic", 40, true)
	local basicNear = claw("ClawCabinet_1", "Basic", 20, true)
	local epicNearest = claw("ClawCabinet_3", "Epic", 5, true)
	t.equal("the nearest Basic cabinet wins", FirstSteps.pickClaw({ basicFar, epicNearest, basicNear }, from), basicNear)
	t.equal("a nearer cabinet of another tier loses to a Basic one", FirstSteps.pickClaw({ epicNearest, basicFar }, from), basicFar)
	t.equal("a disabled Basic cabinet is skipped", FirstSteps.pickClaw({ claw("ClawCabinet_1", "Basic", 1, false), basicFar }, from), basicFar)
	t.equal("with no Basic cabinet any tier is next", FirstSteps.pickClaw({ claw("ClawCabinet_5", "SuperEpic", 30, true), epicNearest }, from), epicNearest)
	t.equal("a cabinet with no tier is a fallback too", FirstSteps.pickClaw({ claw("ClawCabinet_9", nil, 3, true) }, from).name, "ClawCabinet_9")
	t.equal("nothing enabled gives nil", FirstSteps.pickClaw({ claw("ClawCabinet_1", "Basic", 1, false) }, from), nil)
	t.equal("an empty list gives nil", FirstSteps.pickClaw({}, from), nil)
	local tieA, tieB = claw("ClawCabinet_2", "Basic", 20, true), claw("ClawCabinet_1", "Basic", 20, true)
	t.equal("a tie goes to the lower name", FirstSteps.pickClaw({ tieA, tieB }, from), tieB)

	-- A new player can battle at once: no equipped emote needed, there is a free signature.
	t.equal("a new player has a free signature", MogMoves.signatureAnimation(nil), MogMoves.DefaultSignatureAnimation)
end
