-- Telemetry rules (card live-telemetry P1): the deterministic sample, the run number per game per session, the games and ping words,
-- and the flag-off default. The server wiring is in tests/scenarios/telemetry.scenario.luau.

local fs = require("@lune/fs")

return function(t)
	t.tag("telemetry")
	local Rules = t.load("src/shared/TelemetryRules.luau")
	local Config = t.load("src/shared/Config.luau")

	-- Every flag ships OFF (Daniel turns them on).
	t.equal("Enabled ships off", Config.Telemetry.Enabled, false)
	t.equal("ClientReports ships off", Config.Telemetry.ClientReports, false)

	-- sampled: deterministic, and 1 percent picks 0.5 to 1.5 percent of 100,000 ids.
	do
		t.check("the same id gives the same answer", Rules.sampled(12345, 1) == Rules.sampled(12345, 1))
		local picked = 0
		for id = 1, 100000 do
			if Rules.sampled(id, 1) then
				picked += 1
			end
		end
		t.check(("1 percent selects 0.5 to 1.5 percent of 100,000 ids (%d)"):format(picked), picked >= 500 and picked <= 1500)
		t.equal("0 percent selects nobody", Rules.sampled(100, 0), false)
		t.equal("100 percent selects everybody", Rules.sampled(99, 100), true)
		t.equal("id 101 is outside a 1 percent sample", Rules.sampled(101, 1), false)
		t.equal("id 200 is inside a 1 percent sample", Rules.sampled(200, 1), true)
		t.equal("a bad id is not sampled", Rules.sampled(nil :: any, 50), false)
		t.equal("a negative Studio test id still gives a boolean", type(Rules.sampled(-1, 50)), "boolean")
	end

	-- level: nothing while Enabled is false; 2 for the perf sample; 1 for the device-only sample.
	do
		local off = { Enabled = false, SamplePercent = 100, DevicePercent = 100 }
		t.equal("flag off gives no level", Rules.level(5, off), nil)
		local on = { Enabled = true, SamplePercent = 1, DevicePercent = 5 }
		t.equal("the perf sample gets 2", Rules.level(200, on), 2)
		t.equal("the device-only sample gets 1", Rules.level(203, on), 1)
		t.equal("everybody else gets nothing", Rules.level(250, on), nil)
	end

	-- runWord and newRuns: per game within a session; another game starts at run1; a new counter resets.
	do
		t.equal("run 1", Rules.runWord(1), "run1")
		t.equal("run 2", Rules.runWord(2), "run2")
		t.equal("run 3", Rules.runWord(3), "run3plus")
		t.equal("run 40", Rules.runWord(40), "run3plus")
		local runs = Rules.newRuns()
		t.equal("first Snake", runs.bump("Snake"), "run1")
		t.equal("second Snake", runs.bump("Snake"), "run2")
		t.equal("another game starts at run1", runs.bump("Checkers"), "run1")
		t.equal("third Snake", runs.bump("Snake"), "run3plus")
		t.equal("fourth Snake", runs.bump("Snake"), "run3plus")
		t.equal("games counts every start", runs.games(), 5)
		local fresh = Rules.newRuns()
		t.equal("a new session resets the run", fresh.bump("Snake"), "run1")
		t.equal("a new session resets the count", fresh.games(), 1)
	end

	-- gamesWord (GamesBands 1, 2, 5).
	do
		t.equal("0 games", Rules.gamesWord(0), "g0")
		t.equal("1 game", Rules.gamesWord(1), "g1")
		t.equal("2 games", Rules.gamesWord(2), "g2to4")
		t.equal("4 games", Rules.gamesWord(4), "g2to4")
		t.equal("5 games", Rules.gamesWord(5), "g5plus")
	end

	-- pingMs and pingWord (PingBandsMs 80, 150, 300; clamp 0 to 2000).
	do
		t.equal("50 ms", Rules.pingMs(0.05), 50)
		t.equal("rounds", Rules.pingMs(0.0504), 50)
		t.equal("clamps high", Rules.pingMs(9.5), Config.Telemetry.PingMaxMs)
		t.equal("clamps negative", Rules.pingMs(-1), 0)
		t.equal("NaN counts as 0", Rules.pingMs(0 / 0), 0)
		t.equal("nil counts as 0", Rules.pingMs(nil), 0)
		t.equal("79 ms", Rules.pingWord(79), "under80")
		t.equal("80 ms", Rules.pingWord(80), "under150")
		t.equal("150 ms", Rules.pingWord(150), "under300")
		t.equal("300 ms", Rules.pingWord(300), "300plus")
	end

	-- minutes.
	t.equal("90 seconds", Rules.minutes(90), 1)
	t.equal("a negative time", Rules.minutes(-5), 0)
	t.equal("NaN", Rules.minutes(0 / 0), 0)

	-- The rules read no service and no instance, so Lune can run them and nothing can log an id from here.
	do
		local source = fs.readFile("src/shared/TelemetryRules.luau")
		t.check("the rules use no service", not source:find("GetService", 1, true) and not source:find("game.", 1, true))
	end
end
