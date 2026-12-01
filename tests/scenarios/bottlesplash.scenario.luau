--!nonstrict
-- Scenario: Bottle Splash Team through the real StationService, TicketService and DataService (R-0073, card game-bottle-splash-team).
-- B2: the server makes the bottles from its own seed, judges every tap { id, t } itself (the gold window inside a slack for lag) and
-- ignores a made-up time, a wave count or a score from a client. B4: 1 ticket for each wave of 8 splashes, at most 4, for both players;
-- a partner with no valid input is paid 0; the same pair keeps full pay for 6 rounds (CoopSteps). Practice: one player alone makes a
-- double with one tap, is paid half from the CoopPractice share for progress, and 0 for none. A pal who leaves ends the round and the
-- player who stayed is paid for the waves done.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("bottlesplash")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		local module = w:require("src/server/Games/BottleSplash.luau")
		local state = { round = nil, starts = 0 }
		local original = module.new
		module.new = function(ctx)
			state.round = original(ctx)
			state.starts += 1
			return state.round
		end
		local Config = Game.config(w)
		return Config, state, w:require("src/shared/Sim/BottleSplash.luau")
	end

	local function earned(w, Config, player)
		return Game.tickets(w, player) - (Config.StartingTickets or 0)
	end

	-- Advances the clock to round time `at`, then the player taps bottle `id` stamped `at`.
	local function tapAt(w, state, player, id, at, stamp)
		local delta = state.round.startAt + at - w.workspace:GetServerTimeNow()
		if delta > 0 then
			w:advance(delta)
		end
		w:fire(player, "MatchInput", Game.lastMatch(w, player).matchId, { id = id, t = stamp or at })
	end

	-- The middle of a bottle's trip along its belt (BeltSeconds is 5).
	local function mid(_round, b)
		return b.spawn + 2.5
	end

	-- The players tap single (not gold) bottles in time order: `players[1]` the blue ones, `players[2]` the orange. `who` says which of
	-- them tap (the others stay idle). Stops when `splashes` splashes are in. Returns how many taps were sent.
	local function splash(w, state, players, splashes, who)
		local sent = 0
		for _, b in state.round.sim.schedule do
			if state.round.sim.splashes >= splashes then
				break
			end
			local player = players[b.owner]
			if b.owner ~= 0 and player and (who == nil or who[b.owner]) then
				tapAt(w, state, player, b.id, mid(state.round, b))
				sent += 1
			end
		end
		return sent
	end

	local function finish(w, state)
		w:advance(state.round.startAt + 91 - w.workspace:GetServerTimeNow() + 1)
	end

	local function pair(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		return ann, bea, Game.station(w, "BottleSplash")
	end

	scenario(t, "a pair that makes 2 waves is paid 2 tickets each, and the card says how many waves", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		w:expectEqual("one round started", state.starts, 1)
		w:expectEqual("it is a pair round, not practice", state.round.solo, false)
		splash(w, state, { ann, bea }, 16)
		w:expectEqual("16 splashes make 2 waves", state.round.sim.waves, 2)
		finish(w, state)
		local ra, rb = Game.lastResult(w, ann), Game.lastResult(w, bea)
		w:expectEqual("Ann is paid 2", ra.tickets, 2)
		w:expectEqual("Bea is paid 2", rb.tickets, 2)
		w:expectEqual("the title counts the waves", ra.title, "2 waves!")
		w:expectEqual("Ann's balance rose by 2", earned(w, Config, ann), 2)
		w:expect("the pay went through the pair record", next(Game.profile(w, ann).pairs) ~= nil)
	end)

	scenario(t, "4 waves end the round at once and pay the most, 4 tickets", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		splash(w, state, { ann, bea }, 40)
		w:expectEqual("the sim stopped at 4 waves", state.round.sim.waves, Config.BottleSplash.Waves)
		w:advance(0.5)
		local ra = Game.lastResult(w, ann)
		w:expect("the round ended by itself", ra ~= nil)
		w:expectEqual("4 tickets (the maximum)", ra.tickets, Config.Payouts.BottleSplash.maxTickets)
		w:expectEqual("the title says all waves", ra.title, "All 4 waves!")
	end)

	scenario(t, "a partner who made no valid tap is paid 0 and the other is paid in full", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		-- Ann taps blue bottles; Bea only taps blue ones (not hers): they do nothing
		splash(w, state, { ann, bea }, 8, { [1] = true })
		local blue = nil
		for _, b in state.round.sim.schedule do
			if b.owner == 1 and not state.round.sim.hit[b.id] then
				blue = b
				break
			end
		end
		for i = 0, 3 do
			tapAt(w, state, bea, blue.id, mid(state.round, blue) + i * 0.2)
		end
		w:expectEqual("one wave of Ann's", state.round.sim.waves, 1)
		finish(w, state)
		w:expectEqual("Ann is paid 1", Game.lastResult(w, ann).tickets, 1)
		w:expectEqual("Bea is paid 0", Game.lastResult(w, bea).tickets, 0)
		w:expect("Bea's card says why", Game.lastResult(w, bea).note ~= nil and Game.lastResult(w, bea).note:find("no moves", 1, true) ~= nil)
	end)

	scenario(t, "the server judges the gold window itself: a double inside the slack, none after it", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		local C = Config.BottleSplash
		local golds = {}
		for _, b in state.round.sim.schedule do
			if b.owner == 0 and #golds < 2 then
				table.insert(golds, b)
			end
		end
		local g1, g2 = golds[1], golds[2]
		tapAt(w, state, ann, g1.id, mid(state.round, g1))
		tapAt(w, state, bea, g1.id, mid(state.round, g1) + C.GoldWindow + C.LagSlack / 2)
		w:expectEqual("a tap inside the server's slack is a double", state.round.sim.doubles, 1)
		w:expectEqual("a double is 2 splashes", state.round.sim.splashes, 2)
		tapAt(w, state, ann, g2.id, mid(state.round, g2))
		tapAt(w, state, bea, g2.id, mid(state.round, g2) + C.GoldWindow + C.LagSlack + 0.2)
		w:expectEqual("a tap after the slack is not", state.round.sim.doubles, 1)
		w:expect("and it lit a new half", state.round.sim.gold[g2.id] ~= nil)
	end)

	scenario(t, "taps the server does not believe change nothing: a made-up time, an unknown bottle, a score from a client", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		local first
		for _, b in state.round.sim.schedule do
			if b.owner == 1 then
				first = b
				break
			end
		end
		local C = Config.BottleSplash
		local matchId = Game.lastMatch(w, ann).matchId
		local function send(payload)
			w:fire(ann, "MatchInput", matchId, payload)
		end
		w:advance(C.IntroSeconds + first.spawn + 2.5)
		send({ id = first.id, t = 80 }) -- far ahead of the clock
		send({ id = first.id, t = -3 })
		send({ id = first.id, t = 0 / 0 })
		send({ id = 99999, t = 3 })
		send({ id = 1.5, t = 3 })
		send({ id = first.id })
		send({ score = 99, waves = 4, splashes = 40 })
		send("hello")
		w:expectEqual("nothing counted", state.round.sim.splashes, 0)
		w:expectEqual("not done", state.round.sim.done, false)
		local now = w.workspace:GetServerTimeNow() - state.round.startAt
		send({ id = first.id, t = now })
		w:expectEqual("a real tap counts", state.round.sim.splashes, 1)
		send({ id = first.id, t = now + 0.2 })
		w:expectEqual("the same bottle twice counts once", state.round.sim.splashes, 1)
		w:expect("a duplicate is not a valid input", state.round.accepted[1] == 1)
	end)

	scenario(t, "the same pair keeps full pay for 6 rounds and half for the next 4 (CoopSteps)", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea, station = pair(w)
		local paid = {}
		for round = 1, 11 do
			Game.seatPair(w, station, ann, bea)
			splash(w, state, { ann, bea }, 16) -- 2 waves
			finish(w, state)
			paid[round] = Game.lastResult(w, ann).tickets
			w:advance(1)
		end
		for round = 1, 6 do
			w:expectEqual(("round %d pays 2"):format(round), paid[round], 2)
		end
		for round = 7, 10 do
			w:expectEqual(("round %d pays 1 (half)"):format(round), paid[round], 1)
		end
		w:expectEqual("round 11 pays 0", paid[11], 0)
		w:expectEqual("Ann earned 6 x 2 + 4 x 1", earned(w, Config, ann), 16)
	end)

	scenario(t, "practice: one player waits, then makes doubles with one tap and is paid half from the CoopPractice share", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BottleSplash")
		Game.sit(w, ann, station, 1)
		w:expect("no match yet", w:lastEvent(ann, "MatchStart") == nil)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		w:expect("the practice round started", w:lastEvent(ann, "MatchStart") ~= nil)
		w:expectEqual("the server knows it is practice", state.round.solo, true)
		for _, b in state.round.sim.schedule do
			w:expect("no orange bottle in practice", b.owner ~= 2)
		end
		local gold
		for _, b in state.round.sim.schedule do
			if b.owner == 0 then
				gold = b
				break
			end
		end
		tapAt(w, state, ann, gold.id, mid(state.round, gold))
		w:expectEqual("one tap on a gold bottle is a double", state.round.sim.doubles, 1)
		splash(w, state, { ann }, 40)
		w:expectEqual("4 waves", state.round.sim.waves, Config.BottleSplash.Waves)
		w:advance(0.5)
		local r = Game.lastResult(w, ann)
		w:expectEqual("4 tickets in a pair, so practice pays 2", r.tickets, 2)
		w:expectEqual("the title is soft", r.title, "Nice splashing!")
		local profile = Game.profile(w, ann)
		w:expectEqual("the CoopPractice share used 2", profile.arcadePool.games.CoopPractice, 2)
		w:expectEqual("the versus cap record is untouched", profile.versus.earned, 0)
		w:expect("no pair record was written", next(profile.pairs) == nil)
	end)

	scenario(t, "practice with no wave pays nothing", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BottleSplash")
		Game.sit(w, ann, station, 1)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		splash(w, state, { ann }, 4) -- 4 splashes: valid inputs, but no wave
		w:expectEqual("no wave", state.round.sim.waves, 0)
		finish(w, state)
		local r = Game.lastResult(w, ann)
		w:expectEqual("0 tickets", r.tickets, 0)
		w:expectEqual("the balance did not move", earned(w, Config, ann), 0)
	end)

	scenario(t, "a pal who leaves ends the round; the one who stayed is paid for the waves done", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		splash(w, state, { ann, bea }, 16)
		Game.leave(w, "Bea")
		local ra = Game.lastResult(w, ann)
		w:expect("the round ended", ra ~= nil)
		w:expectEqual("Ann is paid for 2 waves", ra.tickets, 2)
		w:expectEqual("the card says the pal left", ra.title, "Your pal left")
	end)
end
