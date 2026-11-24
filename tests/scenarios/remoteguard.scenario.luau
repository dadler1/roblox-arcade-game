--!nonstrict
-- Scenario: the input remotes are rate limited and size capped (cards 6bf58e and dea276, security audit M1 and M2),
-- with the real StationService and real game modules on the virtual clock. A flood of MatchInput or ArcadeInput from
-- one seat is cut down to the bucket (Config.RemoteGuard), a table with too many values is dropped before any game code
-- reads it, another player is not slowed down, and normal play at the client's own send rate loses no input and still pays.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("stations", "security")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc, Game.config(w)
	end

	-- Counts the calls that reach a game module's method, whatever the payload (the module table is shared with the service).
	local function spy(w, path: string, method: string)
		local module = w:require(path)
		local original = module[method]
		local counter = { calls = 0, last = nil }
		module[method] = function(self, index, payload)
			counter.calls += 1
			counter.last = payload
			return original(self, index, payload)
		end
		return counter
	end

	local function joinPair(w, gameType: string)
		local station = Game.station(w, gameType)
		local ann = Game.join(w, "Ann", { userId = 101 })
		local bea = Game.join(w, "Bea", { userId = 102 })
		Game.seatPair(w, station, ann, bea)
		return ann, bea, Game.lastMatch(w, ann).matchId, Game.lastMatch(w, bea).matchId
	end

	scenario(t, "a flood of ArcadeInput is cut to the bucket, and 30 Hz play loses nothing", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local arcade = spy(w, "src/server/Games/SpellVolley.luau", "arcadeInput")
		local ann, bea, annMatch, beaMatch = joinPair(w, "SpellVolley")
		local limit = Config.RemoteGuard.ArcadeInput

		for i = 1, 10000 do
			w:fire(ann, "ArcadeInput", annMatch, { y = i % 50 })
		end
		w:expectEqual("10,000 calls in one instant: only the burst got through", arcade.calls, limit.Burst)
		w:expect("the flood did not raise anything", #w.scheduler.errors == 0)

		-- A second later the bucket holds PerSecond calls again.
		w:advance(1)
		local before = arcade.calls
		for i = 1, 500 do
			w:fire(ann, "ArcadeInput", annMatch, { y = 10 })
		end
		w:expectEqual("one second later: PerSecond more calls", arcade.calls - before, limit.PerSecond)

		-- The other seat has its own bucket.
		before = arcade.calls
		for i = 1, 20 do
			w:fire(bea, "ArcadeInput", beaMatch, { y = 5 })
		end
		w:expectEqual("Bea's calls are not slowed by Ann's flood", arcade.calls - before, 20)

		-- Honest play: 30 calls a second for 5 seconds, none dropped, even straight after a flood.
		w:advance(2)
		before = arcade.calls
		for i = 1, 150 do
			w:advance(1 / Config.GameShell.ArcadeSendHz)
			w:fire(ann, "ArcadeInput", annMatch, { y = 20 + (i % 10) })
		end
		w:expectEqual("150 calls at 30 Hz all reach the game", arcade.calls - before, 150)
	end)

	-- LB4: honest arcade play for 10 s at 30 Hz (GameShell.ArcadeSendHz) and at 60 Hz loses no input.
	for _, hz in { 30, 60 } do
		scenario(t, ("ArcadeInput at %d Hz for 10 s loses nothing"):format(hz), { isStudio = true }, function(w)
			local _ = boot(w)
			local arcade = spy(w, "src/server/Games/SpellVolley.luau", "arcadeInput")
			local ann, _, annMatch = joinPair(w, "SpellVolley")
			-- The match can end on its own near 10 s (a seed decides): count only the calls sent while it runs.
			local sent = 0
			for i = 1, hz * 10 do
				w:advance(1 / hz)
				if Game.lastResult(w, ann) then
					break
				end
				w:fire(ann, "ArcadeInput", annMatch, { y = 20 + (i % 10) })
				sent += 1
			end
			w:expect(("at least 5 s of calls were sent at %d Hz"):format(hz), sent >= hz * 5)
			w:expectEqual(("%d calls at %d Hz all reach the game"):format(sent, hz), arcade.calls, sent)
		end)
	end

	scenario(t, "a flood of MatchInput is cut to the bucket and a huge table is dropped", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local input = spy(w, "src/server/Games/SpellVolley.luau", "input")
		local ann, bea, annMatch, beaMatch = joinPair(w, "SpellVolley")
		local limit = Config.RemoteGuard.MatchInput

		for i = 1, 10000 do
			w:fire(ann, "MatchInput", annMatch, { note = i })
		end
		w:expectEqual("10,000 calls in one instant: only the burst got through", input.calls, limit.Burst)

		-- Values that are not tables never reach the game, and do not use a token.
		w:advance(1)
		local before = input.calls
		w:fire(ann, "MatchInput", annMatch, 5)
		w:fire(ann, "MatchInput", annMatch, "text")
		w:fire(ann, "MatchInput", annMatch, nil)
		w:expectEqual("a non-table payload is dropped", input.calls, before)

		-- A table past the value limit is dropped whole; one at the limit gets through.
		local big, edge = {}, {}
		for i = 1, 100000 do
			big[i] = i
		end
		for i = 1, Config.RemoteGuard.MaxPayloadValues - 1 do
			edge[i] = i
		end
		w:fire(ann, "MatchInput", annMatch, big)
		w:expectEqual("a 100,000-entry table is dropped", input.calls, before)
		w:fire(ann, "MatchInput", annMatch, edge)
		w:expectEqual("a table at the limit gets through", input.calls, before + 1)
		local deep = { { { { { { 1 } } } } } }
		w:fire(ann, "MatchInput", annMatch, deep)
		w:expectEqual("a table nested too deep is dropped", input.calls, before + 1)

		-- A flood from Ann does not slow Bea.
		before = input.calls
		w:fire(bea, "MatchInput", beaMatch, { note = 1 })
		w:expectEqual("Bea's call still goes through", input.calls - before, 1)
	end)

	scenario(t, "a network stall that delivers 10 s of 10 Hz batches at once loses none", { isStudio = true }, function(w)
		local _, _ = boot(w)
		local input = spy(w, "src/server/Games/SpellVolley.luau", "input")
		local ann, _, annMatch = joinPair(w, "SpellVolley")
		for i = 1, 100 do
			w:fire(ann, "MatchInput", annMatch, { note = i })
		end
		w:expectEqual("all 100 queued batches reach the game", input.calls, 100)
		-- Honest play at 10 Hz for 5 s is never cut.
		w:advance(4.5)
		local before = input.calls
		local sent = 0
		for i = 1, 50 do
			w:advance(0.1)
			if Game.lastResult(w, ann) then
				break -- the match ended on its own (a seed decides): later calls have no match to reach
			end
			w:fire(ann, "MatchInput", annMatch, { note = i })
			sent += 1
		end
		w:expect("at least 2.5 s of batches were sent", sent >= 25)
		w:expectEqual(("%d batches at 10 Hz all reach the game"):format(sent), input.calls - before, sent)
	end)

	scenario(t, "normal play still scores after a flood", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local ann, bea, annMatch = joinPair(w, "FourInRow")
		local startTickets = Game.tickets(w, ann)
		for i = 1, 5000 do
			w:fire(ann, "MatchInput", annMatch, { col = 99 })
		end
		w:advance(1)
		Game.fourInRowWin(w, "Ann", "Bea", "Ann")
		local result = Game.lastResult(w, ann)
		w:expect("Ann got a result", result ~= nil)
		w:expect("she won", result ~= nil and result.tickets > 0)
		w:expectEqual("and was paid the win", Game.tickets(w, ann), startTickets + Config.Payouts.FourInRow.win)
		w:expect("Bea was paid too", Game.lastResult(w, bea) ~= nil)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)
end
