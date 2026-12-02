-- Which sounds the Results card plays (R-0080, shared/ResultSounds): a win jingle for a payout, a soft sting for a real zero, nothing
-- for a spent pool, ticks every third step with a rise, one catch, and calm motion keeping the open sound and the catch.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local ResultSounds = t.load("src/shared/ResultSounds.luau")
	local R = Config.Sound.Results

	local win = ResultSounds.plan({ tickets = 12, done = false, steps = 12, reduced = false })
	t.equal("a payout opens with WinJingle", win.open and win.open.name, "WinJingle")
	t.equal("WinJingle is at the win volume", win.open.volume, R.WinVolume)
	t.deepEqual("ticks on every 3rd step below the last one", win.ticks, { 3, 6, 9 })
	t.equal("the tick is UiTap", win.tick.name, "UiTap")
	t.equal("the tick is quiet", win.tick.volume, R.TickVolume)
	t.equal("one catch when the tickets land", win.catch and win.catch.name, "Collect")

	local big = ResultSounds.plan({ tickets = 80, done = false, steps = 20, reduced = false })
	t.deepEqual("20 steps tick at 3, 6, 9, 12, 15 and 18", big.ticks, { 3, 6, 9, 12, 15, 18 })

	local small = ResultSounds.plan({ tickets = 2, done = false, steps = 2, reduced = false })
	t.deepEqual("a short count has no tick", small.ticks, {})
	t.equal("but it still opens with the jingle", small.open.name, "WinJingle")

	local loss = ResultSounds.plan({ tickets = 0, done = false, steps = 0, reduced = false })
	t.equal("0 tickets with the pool not spent opens with LoseSting", loss.open and loss.open.name, "LoseSting")
	t.equal("LoseSting is softer than the jingle", loss.open.volume, R.LoseVolume)
	t.check("the loss volume is under the win volume", R.LoseVolume < R.WinVolume)
	t.deepEqual("a loss has no ticks", loss.ticks, {})
	t.equal("a loss has no catch", loss.catch, nil)

	local spent = ResultSounds.plan({ tickets = 0, done = true, steps = 0, reduced = false })
	t.equal("a spent pool plays no open sound", spent.open, nil)
	t.equal("a spent pool plays no catch", spent.catch, nil)
	t.deepEqual("a spent pool plays no ticks", spent.ticks, {})

	local calm = ResultSounds.plan({ tickets = 12, done = false, steps = 1, reduced = true })
	t.equal("calm motion keeps the open sound", calm.open and calm.open.name, "WinJingle")
	t.equal("calm motion keeps the catch", calm.catch and calm.catch.name, "Collect")
	t.deepEqual("calm motion drops the ticks", calm.ticks, {})
	local calmLoss = ResultSounds.plan({ tickets = 0, done = false, steps = 1, reduced = true })
	t.equal("calm motion keeps the lose sting", calmLoss.open and calmLoss.open.name, "LoseSting")

	-- Results plays what the plan says: the tick rises, the catch plays once, the old Point is gone
	local source = fs.readFile("src/client/Results.luau")
	t.check("Results asks ResultSounds.plan", source:find("ResultSounds.plan(", 1, true) ~= nil)
	t.check("the tick rises", source:find("{ rise = true }", 1, true) ~= nil)
	t.check("the catch plays once", source:find("if sounds.catch and not caught then", 1, true) ~= nil)
	t.check("the catch plays when the last ticket lands", source:find("if i >= total then\n\t\t\t\t\tplayCatch()", 1, true) ~= nil)
	t.check("the old Point on a win is gone", source:find('Sfx.play("Point"', 1, true) == nil)
end
