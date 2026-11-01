-- First-session hint rules: who sees it, which cabinet it points at, and that
-- every guide game really is a solo game that starts at once.

return function(t)
	local FirstSteps = t.load("src/shared/FirstSteps.luau")
	local Config = t.load("src/shared/Config.luau")

	t.check("a new player is guided", FirstSteps.shouldGuide({ seen = {}, inventory = {} }))
	t.check("no onboarding data yet is still new", FirstSteps.shouldGuide({ inventory = {} }))
	t.check("a finished match ends the hint", not FirstSteps.shouldGuide({ seen = { FirstMatchFinished = 120 }, inventory = {} }))
	t.check("a prize in the inventory ends the hint", not FirstSteps.shouldGuide({ seen = {}, inventory = { SnackBarCap = true } }))
	t.check("other steps alone still guide", FirstSteps.shouldGuide({ seen = { FirstSit = 10 }, inventory = {} }))
	t.check("no profile yet shows nothing", not FirstSteps.shouldGuide(nil))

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
end
