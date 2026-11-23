-- The arcade intro's run rules (shared/IntroRun, review of 9e164b7): finishing stops the loops and calls onDone once; cancelling (the shell was
-- destroyed in the middle) stops the loops and never calls onDone; nothing runs twice; a cleanup added late runs at once.
-- Also pinned in the source: ArcadeShell.destroy cancels the run and the countdown and the digits-off path go through it.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local IntroRun = t.load("src/shared/IntroRun.luau")

	do
		local done, stopped = 0, 0
		local run = IntroRun.new(function()
			done += 1
		end)
		run:onEnd(function()
			stopped += 1
		end)
		t.check("alive at first", run:alive())
		run:finish()
		t.equal("finish stops the loop", stopped, 1)
		t.equal("finish calls onDone", done, 1)
		run:finish()
		run:cancel()
		t.equal("a second finish or a cancel does nothing more (loop)", stopped, 1)
		t.equal("a second finish does not call onDone again", done, 1)
		t.check("not alive after finishing", not run:alive())
	end
	do
		local done, stopped = 0, 0
		local run = IntroRun.new(function()
			done += 1
		end)
		run:onEnd(function()
			stopped += 1
		end)
		run:onEnd(function()
			stopped += 10
		end)
		run:cancel()
		t.equal("cancel stops every registered loop", stopped, 11)
		t.check("cancel is not alive", not run:alive())
		run:finish()
		t.equal("onDone never fires after a cancel (the dead-shell path)", done, 0)
		t.equal("a finish after a cancel stops nothing twice", stopped, 11)
	end
	do
		local stopped = 0
		local run = IntroRun.new(nil)
		run:cancel()
		run:onEnd(function()
			stopped += 1
		end)
		t.equal("a cleanup added after the end runs at once", stopped, 1)
		local plain = IntroRun.new(nil)
		plain:finish()
		t.check("no onDone is fine", not plain:alive())
	end

	-- the shell wires it: destroy cancels, the countdown asks alive(), digits-off finishes through the run
	local source = fs.readFile("src/client/ArcadeShell.luau")
	local destroyAt = string.find(source, "function ArcadeShell:destroy()", 1, true)
	t.check("destroy cancels the intro run", destroyAt ~= nil and string.find(source, "self.introRun:cancel()", destroyAt, true) ~= nil)
	t.check("the countdown checks the run is alive", string.find(source, "run:alive()", 1, true) ~= nil)
	t.check(
		"the digits-off path finishes through the run",
		string.find(source, "task.delay(opts.hold or Config.GameShell.IntroHoldSeconds, function()", 1, true) ~= nil
	)
	t.check("the chase's stop is registered with the run", string.find(source, "run:onEnd(stopChase)", 1, true) ~= nil)

	-- Card d725f4: Bagel Tennis holds its card for the server's ServeDelay, passed as the intro's `hold`, so the two cannot drift apart.
	local bagel = fs.readFile("src/client/Games/SpellVolley.luau")
	t.check("Bagel Tennis passes ServeDelay as the intro hold", string.find(bagel, "hold = C.ServeDelay", 1, true) ~= nil)
	t.check("Bagel Tennis's intro runs without digits (the hold is the whole card)", string.find(bagel, "digits = false", 1, true) ~= nil)
	t.check(
		"the server's first serve waits ServeDelay",
		string.find(fs.readFile("src/server/Games/SpellVolley.luau"), "self.serveAt = os.clock() + C.ServeDelay", 1, true) ~= nil
	)
	t.check(
		"the shell takes the hold from the game's options",
		string.find(source, "options: { points: number?, device: string?, digits: boolean?, hold: number? }?", 1, true) ~= nil
	)
end
