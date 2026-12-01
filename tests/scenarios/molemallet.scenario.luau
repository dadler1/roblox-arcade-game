--!nonstrict
-- Scenario: Mole Mallet through the real StationService, TicketService, DataService and BoardService (R-0073): the server replays the
-- client's { t, hole } taps against the schedule of the seed it issued and pays for the score it computes itself: 1 ticket per 5 boops,
-- at most 50 boops count, through the shared arcade pool (a share of 20). A bot plays the client; a made-up score, malformed taps and an
-- idle round change nothing.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("molemallet")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc, Game.config(w), w:require("src/shared/Sim/MoleMallet.luau")
	end

	-- A perfect player: every mole and gold mole is tapped a little after it rises, never a cat. Returns the taps in time order.
	local function perfectTaps(Sim, C, seed)
		local taps = {}
		for _, r in Sim.schedule(seed) do
			if r.kind ~= "cat" then
				table.insert(taps, { r.t + math.min(0.15, r.up / 2), r.hole })
			end
		end
		table.sort(taps, function(a, b)
			return a[1] < b[1]
		end)
		local clean, last = {}, -1
		for _, tap in taps do
			if tap[1] >= last + C.MinTapGap then
				table.insert(clean, tap)
				last = tap[1]
			end
		end
		return clean
	end

	-- Plays a round for `ann` at `station`: sits, sends the taps as the clock runs (each no further ahead than the server accepts), then
	-- reports done. Returns the result the client got and the Sim's count of the same taps.
	local function play(w, ann, station, Sim, C)
		Game.sit(w, ann, station, 1)
		local match = Game.lastMatch(w, ann)
		local startAt = w:lastEvent(ann, "MatchState").args[2].startAt
		local taps = perfectTaps(Sim, C, match.seed)
		local counted = Sim.replay(taps, C.RoundSeconds, match.seed)
		local nextTap, sentDone = 1, false
		for _ = 1, 4000 do
			local elapsed = w.scheduler:unixNow() - startAt
			local chunk = {}
			while nextTap <= #taps and taps[nextTap][1] <= elapsed do
				table.insert(chunk, taps[nextTap])
				nextTap += 1
			end
			local payload = { taps = chunk }
			if elapsed >= C.RoundSeconds and nextTap > #taps and not sentDone then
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
		return Game.lastResult(w, ann), counted
	end

	scenario(t, "a perfect round is replayed from the seed and pays one ticket per five boops, at most 50 boops", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.MoleMallet
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local result, counted = play(w, ann, station, Sim, C)
		w:expect("a result arrived", result ~= nil)
		local boops = math.min(counted.score, Config.Payouts.MoleMallet.maxBoops)
		local want = boops // Config.Payouts.MoleMallet.boopsPerTicket
		w:expect("the bot scored over the 50 that count", counted.score >= 50)
		w:expectEqual("tickets are the server's replayed boops, capped at 50, over 5: 10", result.tickets, want)
		w:expectEqual("the balance moved by exactly that", Game.tickets(w, ann), before + want)
		w:expectEqual("the shared arcade pool counts it", Game.profile(w, ann).arcadePool.earned, want)
		w:expectEqual("the card thanks the player softly", result.title, "Time's up!")
		w:expectEqual("and says how many moles were booped", result.detail, ("You booped %d moles!"):format(counted.score))
		w:expect("Play Again is offered", result.replay == true)
		w:expect("the player stood up", not Game.seated(w, ann))
	end)

	scenario(t, "a score sent by the client changes nothing", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		Game.sit(w, ann, station, 1)
		Game.move(w, ann, { score = 100000, boops = 100000, tickets = 100000, moles = 99, done = true })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the round ended", result ~= nil)
		w:expectEqual("a made-up score earns nothing", result.tickets, 0)
		w:expectEqual("the balance did not move", Game.tickets(w, ann), before)
		w:expectEqual("and the arcade pool is untouched", Game.profile(w, ann).arcadePool.earned, 0)
		w:expect("the shown text is not the claimed score", result.detail == nil or string.find(result.detail, "100000", 1, true) == nil)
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
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.sit(w, ann, station, 1)
		-- nobody touches the cabinet: the server ends the round by itself
		w:advance(Config.MoleMallet.IntroSeconds + Config.MoleMallet.RoundSeconds + 5)
		local result = Game.lastResult(w, ann)
		w:expect("the round ended on its own", result ~= nil)
		w:expectEqual("and paid 0", result.tickets, 0)
		w:expectEqual("with the quiet title", result.title, "Round ended")
		w:expectEqual("one match event reached the quest board", #seen, 1)
		w:expectEqual("as an idle round", seen[1].outcome, "idle")
		w:expect(
			"which neither a goal nor the gift counts",
			QuestRules.counts({ kind = "match", outcome = seen[1].outcome, seconds = seen[1].seconds }) == false
		)
		w:expectEqual("the arcade pool is untouched", Game.profile(w, ann).arcadePool.earned, 0)
	end)

	scenario(t, "malformed, out-of-order, future and over-limit taps raise no error and score only what the schedule allows", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.MoleMallet
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		Game.sit(w, ann, station, 1)
		local match = Game.lastMatch(w, ann)
		w:advance(C.IntroSeconds + 1)
		local junk = {
			{ taps = "x" },
			{ taps = { "x", 5, {}, { "a", "b" }, { 1 }, { 1, 2, 3 }, { 0 / 0, 1 }, { math.huge, 1 }, { 1, 0 / 0 }, { -5, 1 }, { 3, 99 } } },
			{ taps = { { 30, 1 }, { 10, 0 }, { 30, 1 }, { 31, 1 } } }, -- out of order, repeated time
			{ taps = { { 100000, 1 } } }, -- from the future
			{ taps = { { 1.5, 1.5 } } },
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
			flood[i] = { 0.5 + i * 0.001, (i % 9) + 1 }
		end
		Game.move(w, ann, { taps = flood })
		w:advance(0.5)
		w:expect("nothing raised", #w:errors() == 0)
		w:expectEqual("no tickets moved so far", Game.tickets(w, ann), before)
		Game.move(w, ann, { done = true })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the round ended", result ~= nil)
		w:expect(
			"what the replay found is never above the schedule's best",
			result.tickets <= Sim.maxScore(match.seed) // Config.Payouts.MoleMallet.boopsPerTicket
		)
		w:expect("and still nothing raised", #w:errors() == 0)
	end)

	scenario(t, "leaving mid-round pays only what was booped", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.MoleMallet
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.sit(w, ann, station, 1)
		local match = Game.lastMatch(w, ann)
		local startAt = w:lastEvent(ann, "MatchState").args[2].startAt
		local taps = perfectTaps(Sim, C, match.seed)
		w:advance(startAt - w.scheduler:unixNow() + 14)
		local sent = {}
		for _, tap in taps do
			if tap[1] <= 13 then
				table.insert(sent, tap)
			end
		end
		Game.move(w, ann, { taps = sent })
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("a result arrived", result ~= nil)
		w:expect("it paid less than the full round", result.tickets < 10)
	end)

	scenario(t, "past its full-rate share of 20 a round pays half, never nothing, and says so", { isStudio = true }, function(w)
		local _, Config, Sim = boot(w)
		local C = Config.MoleMallet
		local station = Game.station(w, "MoleMallet")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = Game.tickets(w, ann)
		local first = play(w, ann, station, Sim, C)
		w:expectEqual("the first round pays 10", first.tickets, 10)
		local second = play(w, ann, station, Sim, C)
		w:expectEqual("the second pays the rest of the 20 at full rate (10)", second.tickets, 10)
		local third = play(w, ann, station, Sim, C)
		w:expectEqual("then half rate, never nothing: 5", third.tickets, 5)
		w:expect("with the half-rate note naming the game", third.note ~= nil and string.find(third.note, "Mole Mallet", 1, true) ~= nil)
		w:expectEqual("the balance is the 25", Game.tickets(w, ann), before + 25)
		local pool = Game.profile(w, ann).arcadePool
		w:expectEqual("its own full-rate share used is 20", pool.games.MoleMallet, Config.Payouts.ArcadePool.Share.MoleMallet)
		w:expect("Fizz Float's share was never touched", (pool.games.FizzFloat or 0) == 0)
	end)
end
