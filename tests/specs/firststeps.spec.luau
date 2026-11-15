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
	t.equal("a finished match moves to the arena", FirstSteps.stage({ seen = { FirstMatchFinished = 120 }, inventory = {} }), "arena")
	t.equal("a prize in the inventory ends the hint", FirstSteps.stage({ seen = {}, inventory = { SnackBarCap = true } }), nil)
	t.equal("a prize ends the arena stage too", FirstSteps.stage({ seen = { FirstMatchFinished = 120 }, inventory = { SnackBarCap = true } }), nil)
	t.equal("a first mog ends the hint", FirstSteps.stage({ seen = { FirstMatchFinished = 120, FirstMogFinished = 200 }, inventory = {} }), nil)
	t.equal("a mog before any cabinet match ends it too", FirstSteps.stage({ seen = { FirstMogFinished = 90 }, inventory = {} }), nil)

	local offered = { FirstMatchFinished = 120, [FirstSteps.OFFERED_KEY] = 125 }
	t.equal("the arena stage stays on in the session it was offered", FirstSteps.stage({ seen = offered, inventory = {}, offeredThisSession = true }), "arena")
	t.equal("a later session doesn't offer the arena again", FirstSteps.stage({ seen = offered, inventory = {} }), nil)
	t.equal(
		"the offered session still stops at a first mog",
		FirstSteps.stage({ seen = { FirstMatchFinished = 120, FirstMogFinished = 130, ArenaOffered = 125 }, inventory = {}, offeredThisSession = true }),
		nil
	)

	t.check("a new player is guided", FirstSteps.shouldGuide({ seen = {}, inventory = {} }))
	t.check("a player on the arena stage is guided", FirstSteps.shouldGuide({ seen = { FirstMatchFinished = 120 }, inventory = {} }))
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
		return { key = key, name = def.name, tell = def.tell, clashTell = def.clashTell, x = x, y = 0, z = 0, free = free }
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
	t.equal("the arena line shows the habit", FirstSteps.arenaLine(pete), "Pixel Pete always opens with Disrespect. Tap for an aura battle!")
	t.equal("with nobody free the line says to find someone, and never names the arena or a mog", FirstSteps.arenaLine(nil), "Find someone to battle")
	t.check(
		"no hint line says mog or arena any more",
		FirstSteps.arenaLine(pete):lower():find("mog", 1, true) == nil and FirstSteps.arenaLine(nil):lower():find("arena", 1, true) == nil
	)
	t.check("the arena line stays short enough for two lines", #FirstSteps.arenaLine(pete) <= 70)
	-- with the Timing Clash on the tutorial line is the regular's clashTell, not the rock-paper-scissors habit
	local wasEnabled = Config.AuraClash.Enabled
	Config.AuraClash.Enabled = true
	t.equal("with the clash on the arena line is the clash tell", FirstSteps.arenaLine(pete), "Pixel Pete takes his time. Tap for an aura battle!")
	for _, key in Config.FirstSteps.TutorialRegulars do
		local def = Regulars.byName(key)
		t.check(key .. " has a clash tell for the tutorial", def ~= nil and type(def.clashTell) == "string" and def.clashTell ~= "")
		t.check(key .. "'s clash line stays short enough for two lines", def ~= nil and #FirstSteps.arenaLine(regular(key, 1, true)) <= 70)
	end
	t.check("the clash line names no move or habit", FirstSteps.arenaLine(pete):find("Disrespect", 1, true) == nil)
	Config.AuraClash.Enabled = wasEnabled

	for _, key in Config.FirstSteps.TutorialRegulars do
		local def = Regulars.byName(key)
		t.check(key .. " is a real regular", def ~= nil)
		t.check(key .. " has a tell to show", def ~= nil and def.tell ~= "")
		t.check(key .. " has a habit that can be read from the first move", def ~= nil and def.habit.kind == "opener")
		t.check(key .. " opens with a real move", def ~= nil and MogMoves.isMove(def.habit.first))
	end

	-- A new player can mog at once: no equipped emote needed, every move has a free animation.
	for _, move in MogMoves.Order do
		t.check(move .. " has a free default for a new player", MogMoves.animationFor(move, nil) == MogMoves.Moves[move].defaultAnimation)
	end
	t.equal("a new player has a free signature", MogMoves.signatureAnimation(nil), MogMoves.DefaultSignatureAnimation)
end
