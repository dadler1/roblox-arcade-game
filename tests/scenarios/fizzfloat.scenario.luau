--!nonstrict
-- Scenario: Fizz Float through the real StationService, TicketService, DataService and BoardService (R-0027, FF-1): the server replays the
-- client's { tick, bits } reports from the seed it issued and pays for the score it computes itself, up to the game's own daily cap.
-- A bot (tests/lib/fizzbot) plays the client; a made-up score, malformed events and an idle round change nothing.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Bot = require("../lib/fizzbot")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("fizzfloat")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc, Game.config(w), w:require("src/shared/Sim/FizzFloat.luau")
	end

	-- Plays a run for `ann` at `station`: sits, builds the bot's reports for the match's seed and sends them as the clock runs
	-- (each chunk no further ahead than the server accepts), then reports done. Returns the result the client got.
	local function play(w, ann, station, targets, Sim, C, futureJunk)
		Game.sit(w, ann, station, 1)
		if futureJunk then
			Game.move(w, ann, { inputs = { { 100000, 1 } } }) -- a far-future report: dropped, so it cannot shut out the real ones
		end
		local match = Game.lastMatch(w, ann)
		local startAt = w:lastEvent(ann, "MatchState").args[2].startAt
		local bot = Bot.new(Sim, C)
		local run = bot.run(match.seed, targets)
		local nextEvent = 1
		local sentDone = false
		for _ = 1, 4000 do
			local elapsed = math.floor((w.scheduler:unixNow() - startAt) * C.TickRate)
			local chunk = {}
			while nextEvent <= #run.events and run.events[nextEvent][1] <= elapsed + C.TickRate // 2 do
				table.insert(chunk, run.events[nextEvent])
				nextEvent += 1
			end
			local payload = { inputs = chunk }
			if elapsed >= run.ticks and nextEvent > #run.events and not sentDone then
				payload.done = true
				sentDone = true
			end
			if #chunk > 0 or payload.done then
				Game.move(w, ann, payload)
			end
			if sentDone then
				break
			end
			w:advance(0.25)
		end
		w:advance(0)
		return Game.lastResult(w, ann), run
	end

	scenario(t, "a perfect run is replayed from the seed and pays 13 tickets", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.FizzFloat
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local result, run = play(w, ann, station, { 6, 5, 4 }, Sim, C)
		w:expect("a result arrived", result ~= nil)
		w:expectEqual("the bot scored the ceiling", run.score, Sim.MaxScore)
		w:expectEqual("tickets are the server's replayed score over 8: 110 is 13", result.tickets, Sim.MaxScore // Config.Payouts.FizzFloat.pointsPerTicket)
		w:expectEqual("the balance moved by exactly that", Game.tickets(w, ann), before + 13)
		w:expectEqual("the shared arcade pool counts it", Game.profile(w, ann).arcadePool.earned, 13)
		w:expectEqual("the card says it was a full table", result.title, "Full table!")
		w:expect("the score reached the board (a best record came back)", result.best ~= nil)
		w:expect("Play Again is offered", result.replay == true)
		w:expect("the player stood up", not Game.seated(w, ann))
	end)

	scenario(t, "a report from the far future is dropped and does not shut out the real ones", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local result = play(w, ann, station, { 6, 5, 4 }, Sim, Config.FizzFloat, true)
		w:expectEqual("the run is still paid in full", result.tickets, 13)
	end)

	scenario(t, "a score sent by the client changes nothing", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		Game.sit(w, ann, station, 1)
		Game.move(w, ann, { score = 100000, points = 100000, tickets = 100000, plates = { 50, 50, 50 }, done = true })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the run ended", result ~= nil)
		w:expectEqual("a made-up score earns nothing", result.tickets, 0)
		w:expectEqual("the balance did not move", Game.tickets(w, ann), before)
		w:expectEqual("and the arcade pool is untouched", Game.profile(w, ann).arcadePool.earned, 0)
		w:expect("the shown score is not the claimed one", result.detail ~= nil and string.find(result.detail, "100000", 1, true) == nil)
	end)

	scenario(t, "an idle round pays 0 and does not count for quests or the gift", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local QuestRules = w:require("src/shared/QuestRules.luau")
		local seen = {}
		local original = svc.QuestService.onMatch
		svc.QuestService.onMatch = function(player, ev)
			table.insert(seen, ev)
			return original(player, ev)
		end
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.sit(w, ann, station, 1)
		-- nobody touches the cabinet: the server ends the round by itself
		w:advance(Config.FizzFloat.IntroSeconds + 55)
		local result = Game.lastResult(w, ann)
		w:expect("the round ended on its own", result ~= nil)
		w:expectEqual("and paid 0", result.tickets, 0)
		w:expectEqual("with the quiet title", result.title, "Run ended")
		w:expectEqual("one match event reached the quest board", #seen, 1)
		w:expectEqual("as an idle round", seen[1].outcome, "idle")
		w:expect(
			"which neither a goal nor the gift counts",
			QuestRules.counts({ kind = "match", outcome = seen[1].outcome, seconds = seen[1].seconds }) == false
		)
		w:expect("while a finished one would have", QuestRules.counts({ kind = "match", outcome = "done", seconds = seen[1].seconds }) == true)
		w:expectEqual("the arcade pool is untouched", Game.profile(w, ann).arcadePool.earned, 0)
	end)

	scenario(t, "malformed, out-of-order, future and over-limit events raise no error and change no balance", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local C = Config.FizzFloat
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		Game.sit(w, ann, station, 1)
		w:advance(C.IntroSeconds + 1)
		local junk = {
			{ inputs = "x" },
			{ inputs = { "x", 5, {}, { "a", "b" }, { 1 }, { 1, 2, 3 }, { 0 / 0, 1 }, { math.huge, 1 }, { 1, 0 / 0 }, { -5, 1 }, { 3, 99 } } },
			{ inputs = { { 30, 1 }, { 10, 0 }, { 30, 1 }, { 31, 1 } } }, -- out of order, repeated tick
			{ inputs = { { 100000, 1 } } }, -- from the future
			{ inputs = { { 1.5, 1 } } },
			{ done = "yes" },
			{ forfeit = 1 },
			nil,
			42,
			"text",
		}
		for _, payload in junk do
			Game.move(w, ann, payload)
		end
		local flood = {}
		for i = 1, 5000 do
			flood[i] = { 31 + i, i % 8 }
		end
		Game.move(w, ann, { inputs = flood })
		w:advance(0.5)
		w:expect("nothing raised", #w:errors() == 0)
		w:expectEqual("no tickets moved so far", Game.tickets(w, ann), before)
		Game.move(w, ann, { done = true })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the run ended", result ~= nil)
		w:expect("what the replay found is a real score, never above the ceiling", result.tickets <= 13)
		w:expect("and still nothing raised", #w:errors() == 0)
	end)

	scenario(t, "leaving mid-run pays only what has landed", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.FizzFloat
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.sit(w, ann, station, 1)
		local match = Game.lastMatch(w, ann)
		local startAt = w:lastEvent(ann, "MatchState").args[2].startAt
		local bot = Bot.new(Sim, C)
		local run = bot.run(match.seed, { 6, 5, 4 })
		-- send the first two launches' reports, then leave during the third
		local cut = 0
		for i, e in run.events do
			if e[1] <= 2 * (C.ShakeSeconds + 4) * C.TickRate then
				cut = i
			end
		end
		w:advance(startAt - w.scheduler:unixNow() + 14)
		local sent = {}
		for i = 1, cut do
			table.insert(sent, run.events[i])
		end
		Game.move(w, ann, { inputs = sent })
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("a result arrived", result ~= nil)
		w:expect("it paid less than the full run", result.tickets < 13)
		w:expect("and the full-table bonus was not paid", result.title ~= "Full table!")
	end)

	scenario(t, "past its full-rate share of 20 a run pays half, never nothing, and says so", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.FizzFloat
		local station = Game.station(w, "FizzFloat")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local first = play(w, ann, station, { 6, 5, 4 }, Sim, C)
		w:expectEqual("the first run pays 13", first.tickets, 13)
		local second = play(w, ann, station, { 6, 5, 4 }, Sim, C)
		w:expectEqual("the second pays the rest of the 20 at full rate (7) and half of the other 6: 10", second.tickets, 10)
		w:expect("with the limit note naming the game", second.note ~= nil and string.find(second.note, "Fizz Float", 1, true) ~= nil)
		w:expectEqual("the balance is the 23", Game.tickets(w, ann), before + 23)
		local pool = Game.profile(w, ann).arcadePool
		w:expectEqual("its own full-rate share used is 20", pool.games.FizzFloat, Config.Payouts.ArcadePool.Share.FizzFloat)
		w:expect("Basket Toss's share was never touched", (pool.games.BasketToss or 0) == 0)
		local third = play(w, ann, station, { 6, 5, 4 }, Sim, C)
		w:expectEqual("then half rate, never nothing: 6", third.tickets, 6)
	end)
end
