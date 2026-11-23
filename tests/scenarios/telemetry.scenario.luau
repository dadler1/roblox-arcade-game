--!nonstrict
-- Scenario: live telemetry P1 on the server (card live-telemetry, docs/cards/live-telemetry.md), with the real Analytics, Telemetry,
-- DataService and StationService on the virtual clock. With Config.Telemetry.Enabled false nothing is logged and no attribute is set;
-- with it on, MatchStarted carries the run number per game per session, and a new session starts again at run1.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("telemetry")

	local function boot(w, enabled: boolean)
		local svc = Game.start(w, { "Analytics", "Telemetry", "DataService", "StationService", "BoardService", "QuestService" })
		local Config = Game.config(w)
		Config.Telemetry.Enabled = enabled
		return svc, Config
	end

	-- The custom events with this name logged for a user, oldest first (each is { name, value, fields }).
	local function logged(svc, userId: number, name: string)
		local out = {}
		for _, e in svc.Analytics.recent() do
			if e.kind == "custom" and e.player == userId and e.args.name == name then
				table.insert(out, e.args)
			end
		end
		return out
	end

	-- Sits at a solo cabinet and stands up again (a leaver's forfeit ends the match with nothing).
	local function play(w, player, station)
		Game.sit(w, player, station, 1)
		w:fire(player, "LeaveSeat")
		w:advance(0)
	end

	scenario(t, "flag_off: no telemetry event and no Telemetry attribute", { isStudio = true }, function(w)
		local svc = boot(w, false)
		local station = Game.station(w, "Snake")
		local ann = Game.join(w, "Ann", { userId = 100 })
		play(w, ann, station)
		local started = logged(svc, 100, "MatchStarted")
		w:expectEqual("the match start was logged", #started, 1)
		w:expectEqual("with no run number", started[1].fields.CustomField02, nil)
		w:expectEqual("no Telemetry attribute", ann:GetAttribute("Telemetry"), nil)
		w:expectEqual("no SessionEnd", #logged(svc, 100, "SessionEnd"), 0)
		w:expectEqual("no PerfPing", #logged(svc, 100, "PerfPing"), 0)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "run_index: run1, run2, run3plus per game; another game starts at run1; a new session resets", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local snake = Game.station(w, "Snake")
		local drop = Game.station(w, "SnackDrop")
		local ann = Game.join(w, "Ann", { userId = 100 })
		local function runs(): string
			local words = {}
			for _, e in logged(svc, 100, "MatchStarted") do
				table.insert(words, e.fields.CustomField01 .. ":" .. tostring(e.fields.CustomField02))
			end
			return table.concat(words, ",")
		end
		play(w, ann, snake)
		play(w, ann, snake)
		play(w, ann, drop)
		play(w, ann, snake)
		play(w, ann, snake)
		w:expectEqual("run words in order", runs(), "Snake:run1,Snake:run2,SnackDrop:run1,Snake:run3plus,Snake:run3plus")

		-- Leaving and joining again is a new session: the counter starts over.
		Game.leave(w, "Ann")
		local again = Game.join(w, "Ann2", { userId = 100 })
		play(w, again, snake)
		local all = logged(svc, 100, "MatchStarted")
		w:expectEqual("the new session starts at run1", all[#all].fields.CustomField02, "run1")
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)
	-- What Player:GetNetworkPing returns (the fake's own method is fixed at 0.05 s): wraps the fake instance metatable's __index.
	-- Returns the table to set: pings[userId] = seconds.
	local function controlPings(player)
		local meta = getmetatable(player)
		local original = meta.__index
		local pings = {}
		meta.__index = function(inst, key)
			if key == "GetNetworkPing" then
				return function(self)
					local ping = pings[original(inst, "UserId")]
					if ping ~= nil then
						return ping
					end
					return original(inst, key)(self)
				end
			end
			return original(inst, key)
		end
		return pings
	end

	scenario(t, "ping_gap: PerfPing only for sampled players, once per SampleSeconds, with the server's context", { isStudio = true }, function(w)
		local svc, Config = boot(w, true)
		local snake = Game.station(w, "Snake")
		local ann = Game.join(w, "Ann", { userId = 100 }) -- 100 % 100 = 0: sampled at 1 percent
		local bea = Game.join(w, "Bea", { userId = 101 }) -- not sampled
		local pings = controlPings(ann)
		local gap = Config.Telemetry.SampleSeconds

		w:advance(gap + 1)
		local first = logged(svc, 100, "PerfPing")
		w:expectEqual("Ann got one ping after SampleSeconds", #first, 1)
		w:expectEqual("in the lobby", first[1].fields.CustomField01, "lobby")
		w:expectEqual("no device report in P1", first[1].fields.CustomField02, "unknown")
		w:expectEqual("50 ms is under80", first[1].fields.CustomField03, "under80")
		w:expectEqual("the value is the ping in ms", first[1].value, 50)
		w:expectEqual("Bea is not sampled: no ping", #logged(svc, 101, "PerfPing"), 0)
		w:expect("the event holds no id", not tostring(first[1].fields.CustomField01):find("100"))

		-- Seated at a cabinet when the next window opens: the context is its game type. A slow line is a higher band.
		-- The first ping was 1 s ago, so the next one comes in gap - 1 seconds: sit down 3 s before it.
		pings[100] = 0.2
		w:advance(gap - 4)
		Game.sit(w, ann, snake, 1)
		w:advance(4)
		local second = logged(svc, 100, "PerfPing")
		w:expectEqual("one more ping a window later", #second, 2)
		w:expectEqual("the game type is the context", second[2].fields.CustomField01, "Snake")
		w:expectEqual("200 ms is under300", second[2].fields.CustomField03, "under300")

		-- Half a window later nothing more; a clamped spike is the top band at the clamp value.
		pings[100] = 30
		w:advance(gap / 2)
		w:expectEqual("not twice in one window", #logged(svc, 100, "PerfPing"), 2)
		w:advance(gap)
		local third = logged(svc, 100, "PerfPing")
		w:expectEqual("the next window pings again", #third, 3)
		w:expectEqual("a spike is clamped", third[3].value, Config.Telemetry.PingMaxMs)
		w:expectEqual("and is the top band", third[3].fields.CustomField03, "300plus")
		w:expectEqual("Bea still none", #logged(svc, 101, "PerfPing"), 0)

		-- The per-player gap holds even if something calls the pass twice in a row.
		svc.Telemetry.pingAll(1e9)
		svc.Telemetry.pingAll(1e9 + 1)
		w:expectEqual("two passes one second apart log one ping", #logged(svc, 100, "PerfPing"), 4)
		w:expect("no handler raised", #w.scheduler.errors == 0)
		w:expect("Bea joined", bea ~= nil)
	end)

	scenario(t, "ping_gap: nothing is pinged while the flag is off", { isStudio = true }, function(w)
		local svc, Config = boot(w, false)
		Game.join(w, "Ann", { userId = 100 })
		w:advance(Config.Telemetry.SampleSeconds * 3)
		w:expectEqual("no PerfPing", #logged(svc, 100, "PerfPing"), 0)
	end)

	scenario(t, "session_end: logged once on leave, with minutes and the games word", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local snake = Game.station(w, "Snake")
		local ann = Game.join(w, "Ann", { userId = 100 })
		local bea = Game.join(w, "Bea", { userId = 101 })
		play(w, ann, snake)
		play(w, ann, snake)
		play(w, ann, snake)
		w:advance(150)
		Game.leave(w, "Ann")
		local ends = logged(svc, 100, "SessionEnd")
		w:expectEqual("one SessionEnd", #ends, 1)
		w:expectEqual("whole minutes of the session", ends[1].value, 2)
		w:expectEqual("device unknown in P1", ends[1].fields.CustomField01, "unknown")
		w:expectEqual("three games is g2to4", ends[1].fields.CustomField02, "g2to4")
		w:expectEqual("a short session is under20m", ends[1].fields.CustomField03, "under20m")

		-- Bea played nothing.
		Game.leave(w, "Bea")
		local beaEnds = logged(svc, 101, "SessionEnd")
		w:expectEqual("Bea has one SessionEnd", #beaEnds, 1)
		w:expectEqual("with g0", beaEnds[1].fields.CustomField02, "g0")
		w:expect("no handler raised", #w.scheduler.errors == 0)
		w:expect("Bea joined", bea ~= nil)
	end)

	scenario(t, "session_end: nothing is logged on leave while the flag is off", { isStudio = true }, function(w)
		local svc = boot(w, false)
		Game.join(w, "Ann", { userId = 100 })
		Game.leave(w, "Ann")
		w:expectEqual("no SessionEnd", #logged(svc, 100, "SessionEnd"), 0)
	end)
	-- Telemetry on or off, the same board game gives the same result and the same tickets (no ticket, payout or match result
	-- changes with telemetry on).
	local function payoutRun(enabled: boolean)
		return function(w)
			boot(w, enabled)
			local station = Game.station(w, "FourInRow")
			local ann = Game.join(w, "Ann", { userId = 100 })
			local bea = Game.join(w, "Bea", { userId = 101 })
			Game.seatPair(w, station, ann, bea)
			Game.fourInRowWin(w, "Ann", "Bea", "Ann")
			w:advance(5)
			local result = Game.lastResult(w, ann)
			return { ann = Game.tickets(w, ann), bea = Game.tickets(w, bea), won = result and result.tickets, outcome = result and result.outcome }
		end
	end

	local baseline = nil
	scenario(t, "economy_unchanged: a won match pays the winner with telemetry off", { isStudio = true }, function(w)
		baseline = payoutRun(false)(w)
		w:expect("a result arrived", baseline.won ~= nil)
		w:expect("the winner was paid more than the loser", baseline.ann > baseline.bea)
	end)

	scenario(t, "economy_unchanged: the same match pays the same with telemetry on", { isStudio = true }, function(w)
		local on = payoutRun(true)(w)
		w:expect("the baseline ran first", baseline ~= nil)
		w:expectEqual("the winner has the same tickets", on.ann, baseline.ann)
		w:expectEqual("the loser has the same tickets", on.bea, baseline.bea)
		w:expectEqual("the result pays the same", on.won, baseline.won)
		w:expectEqual("the outcome is the same", on.outcome, baseline.outcome)
	end)

	scenario(t, "context: a service can say where a player is; a word outside the plan becomes lobby", { isStudio = true }, function(w)
		local svc = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 100 })
		w:expectEqual("lobby by default", svc.Telemetry.contextOf(ann), "lobby")
		svc.Telemetry.addContext(function()
			return "Pixel Pete"
		end)
		w:expectEqual("an unlisted word is the lobby", svc.Telemetry.contextOf(ann), "lobby")
		svc.Telemetry.addContext(function()
			return "mog"
		end)
		w:expectEqual("a listed word is used", svc.Telemetry.contextOf(ann), "mog")
	end)
end
