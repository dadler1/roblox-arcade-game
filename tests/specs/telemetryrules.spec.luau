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

	-- P2: validate (the client report). The shapes the receiver drops, each with its reason word.
	do
		local function drops(report): string
			local ok, reason = Rules.validate(report)
			return if ok then "ok" else reason
		end
		local phone = { touch = true, kb = false, pad = false, tv = false, w = 750, h = 381 }
		local ok, kind, clean = Rules.validate(phone)
		t.check("a device report passes", ok and kind == "device" and clean.w == 750)
		ok, kind, clean = Rules.validate({ fps = 58.6, low = 41, mem = 900.4 })
		t.check("a perf report passes and rounds", ok and kind == "perf" and clean.fps == 59 and clean.low == 41 and clean.mem == 900)
		t.equal("not a table", drops("fps"), "shape")
		t.equal("nil", drops(nil), "shape")
		t.equal("more than MaxKeys keys", drops({ touch = true, kb = true, pad = true, tv = true, w = 1000, h = 1000, fps = 60 }), "keys")
		t.equal("an unknown key", drops({ fps = 60, low = 30, mem = 500, cls = "phone" }), "key")
		t.equal("a number key", drops({ [1] = 60 }), "key")
		t.equal("a string value", drops({ fps = "60", low = 30, mem = 500 }), "type")
		t.equal("a nested table", drops({ fps = { 60 }, low = 30, mem = 500 }), "type")
		t.equal("NaN", drops({ fps = 0 / 0, low = 30, mem = 500 }), "type")
		t.equal("infinity", drops({ fps = math.huge, low = 30, mem = 500 }), "type")
		t.equal("a number where a boolean goes", drops({ touch = 1, w = 750, h = 381 }), "type")
		t.equal("device and perf keys together", drops({ touch = true, w = 750, h = 381, fps = 60 }), "mixed")
		t.equal("a device report with no size", drops({ touch = true, kb = false }), "missing")
		t.equal("a perf report with no memory", drops({ fps = 60, low = 30 }), "missing")
		t.equal("an empty table", drops({}), "missing")
		t.equal("low above fps", drops({ fps = 30, low = 60, mem = 500 }), "low")
		t.equal("a table with a metatable", drops(setmetatable({ fps = 60, low = 30, mem = 500 }, {})), "shape")
		-- Out-of-range numbers are clamped and still pass.
		ok, kind, clean = Rules.validate({ fps = 9000, low = 8000, mem = 999999 })
		t.check("a huge report is clamped", ok and clean.fps == 240 and clean.low == 240 and clean.mem == 16000)
		ok, kind, clean = Rules.validate({ fps = 0, low = 0, mem = 1 })
		t.check("a tiny report is clamped", ok and clean.fps == 1 and clean.low == 1 and clean.mem == 50)
		ok, kind, clean = Rules.validate({ touch = true, w = 10, h = 99999 })
		t.check("sizes are clamped", ok and clean.w == 200 and clean.h == 8000 and clean.kb == false)
	end

	-- P2: the server reclassifies the device from the raw booleans and sizes; a class word from the client is never read.
	do
		local function class(report): string
			local _, _, clean = Rules.validate(report)
			return Rules.deviceClass(clean)
		end
		t.equal("750x381 touch is a phone", class({ touch = true, kb = false, pad = false, tv = false, w = 750, h = 381 }), "phone")
		t.equal("1024x768 touch is a tablet", class({ touch = true, kb = false, pad = false, tv = false, w = 1024, h = 768 }), "tablet")
		t.equal("a keyboard is a desktop", class({ touch = false, kb = true, pad = false, tv = false, w = 1920, h = 1080 }), "desktop")
		t.equal("a touch laptop with a keyboard is a desktop", class({ touch = true, kb = true, pad = false, tv = false, w = 1366, h = 768 }), "desktop")
		t.equal("ten-foot is a console", class({ touch = false, kb = false, pad = true, tv = true, w = 1920, h = 1080 }), "console")
		t.equal("a phone held upright is still a phone", class({ touch = true, kb = false, pad = false, tv = false, w = 401, h = 778 }), "phone")
		local _, _, tv = Rules.validate({ touch = false, kb = false, pad = true, tv = true, w = 1920, h = 1080 })
		t.equal("a console reads as a gamepad", Rules.inputWord(tv), "gamepad")
		local _, _, touch = Rules.validate({ touch = true, kb = false, pad = false, tv = false, w = 750, h = 381 })
		t.equal("a phone reads as touch", Rules.inputWord(touch), "touch")
	end

	-- P2: a client starts with a 1 x 1 view: that is not a device report.
	do
		t.equal("1 x 1 is not ready", Rules.viewportReady(1, 1), false)
		t.equal("no camera (0 x 0) is not ready", Rules.viewportReady(0, 0), false)
		t.equal("NaN is not ready", Rules.viewportReady(0 / 0, 500), false)
		t.equal("a wide strip is not ready", Rules.viewportReady(1000, 100), false)
		t.equal("a phone is ready", Rules.viewportReady(750, 381), true)
	end

	-- P2: the words.
	do
		t.equal("screen 381", Rules.screenWord(381), "under400")
		t.equal("screen 1200", Rules.screenWord(1200), "1100plus")
		t.equal("fps 19", Rules.fpsWord(19), "under20")
		t.equal("fps 60", Rules.fpsWord(60), "45plus")
		t.equal("memory 699", Rules.memWord(699), "under700")
		t.equal("memory 2500", Rules.memWord(2500), "2000plus")
	end

	-- P2: the client's frame counter and the "low" fps.
	do
		local edges = Config.Telemetry.FrameEdgesMs
		t.equal("a 16 ms frame is bucket 1", Rules.frameBucket(16), 1)
		t.equal("a 20 ms frame is bucket 3", Rules.frameBucket(20), 3)
		t.equal("a 500 ms frame is the last bucket", Rules.frameBucket(500), #edges + 1)
		local counts = table.create(#edges + 1, 0)
		t.equal("no frames, no low", Rules.lowFps(counts), nil)
		counts[1] = 100
		t.check("all fast frames: the low is the fast edge", Rules.lowFps(counts) == math.floor(1000 / edges[1]))
		counts[1], counts[#edges + 1] = 90, 10
		t.equal("10 percent of frames at the cap: the low is the cap", Rules.lowFps(counts), math.floor(1000 / Config.Telemetry.FrameCapMs))
		counts[1], counts[#edges + 1] = 99, 1
		t.check("1 percent slow frames do not set the low", Rules.lowFps(counts) == math.floor(1000 / edges[1]))
	end

	-- The rules read no service and no instance, so Lune can run them and nothing can log an id from here.
	do
		local source = fs.readFile("src/shared/TelemetryRules.luau")
		t.check("the rules use no service", not source:find("GetService", 1, true) and not source:find("game.", 1, true))
	end
end
