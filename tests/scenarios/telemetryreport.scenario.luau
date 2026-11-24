--!nonstrict
-- Scenario: live telemetry P2 on the server (card 14d2cf, docs/cards/live-telemetry.md): the TelemetryReport remote with the real
-- Analytics and Telemetry. With ClientReports false (the shipped default) every report is dropped and nothing is logged or set;
-- with it on, a sampled client's device and perf reports are checked, clamped and logged as fixed words, and everything else is
-- dropped and counted.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("telemetry")

	local function boot(w, clientReports: boolean)
		local svc = Game.start(w, { "Analytics", "Telemetry", "DataService", "StationService", "BoardService", "QuestService" })
		local Config = Game.config(w)
		Config.Telemetry.Enabled = true
		Config.Telemetry.ClientReports = clientReports
		Config.Telemetry.DevicePercent = 2 -- ids ending in 00 and 01 send the device report; 00 also sends perf
		return svc, Config
	end

	local function logged(svc, userId: number, name: string)
		local out = {}
		for _, e in svc.Analytics.recent() do
			if e.kind == "custom" and e.player == userId and e.args.name == name then
				table.insert(out, e.args)
			end
		end
		return out
	end

	local PHONE = { touch = true, kb = false, pad = false, tv = false, w = 750, h = 381 }
	local PERF = { fps = 58, low = 41, mem = 900 }

	scenario(t, "flag_off: with ClientReports false every report is dropped and no attribute is set", { isStudio = true }, function(w)
		local svc = boot(w, false)
		local ann = Game.join(w, "Ann", { userId = 100 })
		w:expectEqual("no Telemetry attribute", ann:GetAttribute("Telemetry"), nil)
		w:fire(ann, "TelemetryReport", PHONE)
		w:fire(ann, "TelemetryReport", PERF)
		w:expectEqual("no DeviceInfo", #logged(svc, 100, "DeviceInfo"), 0)
		w:expectEqual("no PerfFps", #logged(svc, 100, "PerfFps"), 0)
		w:expectEqual("both were counted as off", svc.Telemetry.drops().off, 2)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "attribute: the server marks sampled players only", { isStudio = true }, function(w)
		boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		local bea = Game.join(w, "Bea", { userId = 101 })
		local cat = Game.join(w, "Cat", { userId = 150 })
		w:expectEqual("sample percent: device and perf", ann:GetAttribute("Telemetry"), 2)
		w:expectEqual("device percent: device only", bea:GetAttribute("Telemetry"), 1)
		w:expectEqual("not sampled: nothing", cat:GetAttribute("Telemetry"), nil)
	end)

	scenario(t, "device: one device report is logged with a reclassified class; a second is dropped", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		-- A class word from the client is an unknown key: the report is dropped, not trusted.
		w:fire(ann, "TelemetryReport", { touch = true, w = 750, h = 381, class = "console" })
		w:expectEqual("a class word from the client is dropped", svc.Telemetry.drops().key, 1)
		w:fire(ann, "TelemetryReport", PHONE)
		local info = logged(svc, 100, "DeviceInfo")
		w:expectEqual("one DeviceInfo", #info, 1)
		w:expectEqual("the short side is the value", info[1].value, 381)
		w:expectEqual("class from the booleans and sizes", info[1].fields.CustomField01, "phone")
		w:expectEqual("input", info[1].fields.CustomField02, "touch")
		w:expectEqual("screen word", info[1].fields.CustomField03, "under400")
		w:fire(ann, "TelemetryReport", PHONE)
		w:expectEqual("a second device report is dropped", svc.Telemetry.drops().secondDevice, 1)
		w:expectEqual("still one DeviceInfo", #logged(svc, 100, "DeviceInfo"), 1)
		w:expectEqual("the server remembers the class", svc.Telemetry.deviceOf(ann), "phone")
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "perf: PerfFps and PerfMemory carry the server context and the reported device; MinGapSeconds spaces them", { isStudio = true }, function(w)
		local svc, Config = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		w:fire(ann, "TelemetryReport", PHONE)
		w:fire(ann, "TelemetryReport", PERF)
		local fps, mem = logged(svc, 100, "PerfFps"), logged(svc, 100, "PerfMemory")
		w:expectEqual("one PerfFps", #fps, 1)
		w:expectEqual("fps is the value", fps[1].value, 58)
		w:expectEqual("the context is the server's", fps[1].fields.CustomField01, "lobby")
		w:expectEqual("the device is the reported class", fps[1].fields.CustomField02, "phone")
		w:expectEqual("the low word", fps[1].fields.CustomField03, "under45")
		w:expectEqual("one PerfMemory", #mem, 1)
		w:expectEqual("memory word", mem[1].fields.CustomField03, "under1200")
		w:fire(ann, "TelemetryReport", PERF)
		w:expectEqual("a report inside MinGapSeconds is dropped", svc.Telemetry.drops().tooSoon, 1)
		w:advance(Config.Telemetry.MinGapSeconds + 1)
		w:fire(ann, "TelemetryReport", PERF)
		w:expectEqual("after the gap it is logged", #logged(svc, 100, "PerfFps"), 2)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "unsampled_and_device_only: an unsampled client and a device-only client cannot log perf", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local bea = Game.join(w, "Bea", { userId = 101 })
		local cat = Game.join(w, "Cat", { userId = 150 })
		w:fire(cat, "TelemetryReport", PHONE)
		w:fire(cat, "TelemetryReport", PERF)
		w:expectEqual("an unsampled client is dropped twice", svc.Telemetry.drops().unsampled, 2)
		w:expectEqual("nothing logged for Cat", #logged(svc, 150, "DeviceInfo") + #logged(svc, 150, "PerfFps"), 0)
		w:fire(bea, "TelemetryReport", PHONE)
		w:fire(bea, "TelemetryReport", PERF)
		w:expectEqual("the device report of Bea is logged", #logged(svc, 101, "DeviceInfo"), 1)
		w:expectEqual("her perf report is dropped", svc.Telemetry.drops().deviceOnly, 1)
		w:expectEqual("no PerfFps for Bea", #logged(svc, 101, "PerfFps"), 0)
	end)

	scenario(t, "junk: bad shapes are dropped and counted, numbers are clamped and still logged", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		w:fire(ann, "TelemetryReport", "fps=60")
		w:fire(ann, "TelemetryReport", nil)
		w:fire(ann, "TelemetryReport", { fps = "60", low = 30, mem = 500 })
		w:fire(ann, "TelemetryReport", { fps = 0 / 0, low = 30, mem = 500 })
		w:advance(60) -- the bucket holds 4: let it refill so no junk case is dropped as a flood
		w:fire(ann, "TelemetryReport", { fps = { 60 }, low = 30, mem = 500 })
		w:expectEqual("shapes", svc.Telemetry.drops().shape, 2)
		w:expectEqual("types", svc.Telemetry.drops().type, 3)
		w:expectEqual("none was a flood", svc.Telemetry.drops().flood, nil)
		w:expectEqual("nothing logged", #logged(svc, 100, "PerfFps"), 0)
		-- The burst above spent the bucket: wait for it to refill.
		w:advance(60)
		w:fire(ann, "TelemetryReport", { fps = 9000, low = 8000, mem = 999999 })
		local fps = logged(svc, 100, "PerfFps")
		w:expectEqual("a huge report is clamped and logged", fps[1] and fps[1].value, 240)
		w:expectEqual("memory is clamped", logged(svc, 100, "PerfMemory")[1].value, 16000)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "flood_and_cap: a flood hits the bucket, and a session accepts at most MaxReportsPerSession", { isStudio = true }, function(w)
		local svc, Config = boot(w, true)
		Config.Telemetry.MaxReportsPerSession = 3
		Config.Telemetry.MinGapSeconds = 0
		local ann = Game.join(w, "Ann", { userId = 100 })
		for _ = 1, 20 do
			w:fire(ann, "TelemetryReport", PERF)
		end
		w:expect("most of a burst is refused by the bucket", (svc.Telemetry.drops().flood or 0) >= 15)
		for _ = 1, 3 do
			w:advance(60)
			w:fire(ann, "TelemetryReport", PERF)
		end
		w:expectEqual("accepted reports stop at the cap", svc.Telemetry.acceptedCounts().perf, 3)
		w:expect("the rest is dropped as cap", (svc.Telemetry.drops().cap or 0) >= 1)
	end)

	scenario(t, "economy_unchanged: reports change no ticket", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		local before = svc.DataService.get(ann).tickets
		w:fire(ann, "TelemetryReport", PHONE)
		w:fire(ann, "TelemetryReport", PERF)
		w:expectEqual("tickets are the same", svc.DataService.get(ann).tickets, before)
	end)
end
