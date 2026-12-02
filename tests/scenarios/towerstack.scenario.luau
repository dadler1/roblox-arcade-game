--!nonstrict
-- Scenario: Tower Stack Together through the real StationService, TicketService and DataService (R-0073, card game-tower-stack-together).
-- T2: the server makes the swing from its own seed, judges every drop { tick } itself (a tick not in the future, not long past, on that
-- player's turn) and ignores a made-up tick, a floor count or a score from a client. T4: 1 ticket for each 10 floors, at most 6, for both
-- players; the same pair keeps full pay for 6 rounds (CoopSteps). Practice: one player alone has every turn, is paid half from the
-- CoopPractice share for progress, and 0 for none. T7: the card says "You built N floors together!". A pal who leaves ends the round and
-- the player who stayed is paid for the floors built. A turn that waits too long ends the round with the floors built.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("towerstack")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		local module = w:require("src/server/Games/TowerStack.luau")
		local state = { round = nil, starts = 0 }
		local original = module.new
		module.new = function(ctx)
			state.round = original(ctx)
			state.starts += 1
			return state.round
		end
		local Config = Game.config(w)
		return Config, state, w:require("src/shared/Sim/TowerStack.luau")
	end

	local function earned(w, Config, player)
		return Game.tickets(w, player) - (Config.StartingTickets or 0)
	end

	-- Advances the clock to round tick `tick`, then the player drops, stamped `stamp` (the tick by default).
	local function dropAt(w, state, player, tick, stamp)
		local delta = state.round.startAt + tick / 30 - w.workspace:GetServerTimeNow()
		if delta > 0 then
			w:advance(delta + 0.001)
		end
		w:fire(player, "MatchInput", Game.lastMatch(w, player).matchId, { tick = stamp or tick })
	end

	local function nowTick(w, state)
		return math.floor((w.workspace:GetServerTimeNow() - state.round.startAt) * 30)
	end

	-- The first tick after now at which the block is within `limit` units of the top of the tower (or at least `limit` away when `away`).
	local function findTick(w, state, Sim, limit, away)
		local s = state.round.sim
		local from = math.max(s.startTick, nowTick(w, state) + 1)
		for tick = from, from + 900 do
			local x = Sim.blockX(s, tick)
			if x and ((not away and math.abs(x - s.top.x) <= limit) or (away and math.abs(x - s.top.x) >= limit)) then
				return tick
			end
		end
		error("no tick found")
	end

	-- Stacks `floors` perfect floors; `players` maps 1 and 2 to the two players (practice: only 1). Stops early if the round is done.
	local function stack(w, state, Sim, players, floors)
		for _ = 1, floors do
			local s = state.round.sim
			if s.done then
				return
			end
			dropAt(w, state, players[Sim.turn(s)], findTick(w, state, Sim, 4))
		end
	end

	-- The block lands beside the tower: it topples; the card comes ToppleSeconds later.
	local function topple(w, state, Sim, players)
		local s = state.round.sim
		dropAt(w, state, players[Sim.turn(s)], findTick(w, state, Sim, 41, true))
		w:advance(2)
	end

	local function pair(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		return ann, bea, Game.station(w, "TowerStack")
	end

	scenario(t, "a pair that stacks 20 floors is paid 2 tickets each, and the card says how many floors", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		w:expectEqual("one round started", state.starts, 1)
		w:expectEqual("it is a pair round, not practice", state.round.solo, false)
		stack(w, state, Sim, { ann, bea }, 20)
		w:expectEqual("20 floors", state.round.sim.floors, 20)
		topple(w, state, Sim, { ann, bea })
		local ra, rb = Game.lastResult(w, ann), Game.lastResult(w, bea)
		w:expect("the round ended", ra ~= nil and rb ~= nil)
		w:expectEqual("Ann is paid 2", ra.tickets, 2)
		w:expectEqual("Bea is paid 2", rb.tickets, 2)
		w:expectEqual("the title says the floors built together", ra.title, "You built 20 floors together!")
		w:expect("and names no player", not string.find(string.lower(ra.title), "ann") and not string.find(string.lower(rb.title), "bea"))
		w:expectEqual("Ann's balance rose by 2", earned(w, Config, ann), 2)
		w:expect("the pay went through the pair record", next(Game.profile(w, ann).pairs) ~= nil)
	end)

	scenario(t, "9 floors pay nothing and 60 floors end the round at once and pay the most, 6 tickets", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		stack(w, state, Sim, { ann, bea }, 9)
		topple(w, state, Sim, { ann, bea })
		w:expectEqual("9 floors pay 0", Game.lastResult(w, ann).tickets, 0)
		w:advance(1)
		Game.seatPair(w, station, ann, bea)
		stack(w, state, Sim, { ann, bea }, Config.TowerStack.MaxFloors)
		w:expectEqual("the sim stopped at MaxFloors", state.round.sim.floors, Config.TowerStack.MaxFloors)
		w:advance(0.5)
		local ra = Game.lastResult(w, ann)
		w:expectEqual("6 tickets (the maximum)", ra.tickets, Config.Payouts.TowerStack.maxTickets)
	end)

	scenario(
		t,
		"drops the server does not believe change nothing: a made-up tick, the wrong turn, a floor count from a client",
		{ isStudio = true },
		function(w)
			local Config, state, Sim = boot(w)
			local ann, bea, station = pair(w)
			Game.seatPair(w, station, ann, bea)
			local C = Config.TowerStack
			local matchId = Game.lastMatch(w, ann).matchId
			w:advance(C.IntroSeconds + 2)
			local function send(player, payload)
				w:fire(player, "MatchInput", matchId, payload)
			end
			local tick = findTick(w, state, Sim, 6, true)
			send(ann, { tick = 100000 }) -- far ahead of the clock
			send(ann, { tick = -3 })
			send(ann, { tick = 0 / 0 })
			send(ann, { tick = 2.5 })
			send(ann, {})
			send(ann, { floors = 60, score = 99 })
			send(ann, "hello")
			w:expectEqual("nothing counted", state.round.sim.floors, 0)
			dropAt(w, state, bea, tick) -- Bea on Ann's turn
			w:expectEqual("the wrong turn counts for nothing", state.round.sim.floors, 0)
			w:expectEqual("and is not a valid input", state.round.sim.drops[2], 0)
			dropAt(w, state, ann, findTick(w, state, Sim, 4))
			w:expectEqual("a real drop counts", state.round.sim.floors, 1)
			w:expectEqual("and the turn passes", Sim.turn(state.round.sim), 2)
			send(ann, { tick = nowTick(w, state) })
			w:expectEqual("Ann cannot drop on Bea's turn", state.round.sim.floors, 1)
		end
	)

	scenario(t, "the same pair keeps full pay for 6 rounds and half for the next 4 (CoopSteps)", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann, bea, station = pair(w)
		local paid = {}
		for round = 1, 11 do
			Game.seatPair(w, station, ann, bea)
			stack(w, state, Sim, { ann, bea }, 20)
			topple(w, state, Sim, { ann, bea })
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

	scenario(t, "practice: one player waits, then has every turn and is paid half from the CoopPractice share", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "TowerStack")
		Game.sit(w, ann, station, 1)
		w:expect("no match yet", w:lastEvent(ann, "MatchStart") == nil)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		w:expect("the practice round started", w:lastEvent(ann, "MatchStart") ~= nil)
		w:expectEqual("the server knows it is practice", state.round.solo, true)
		stack(w, state, Sim, { ann }, 20)
		w:expectEqual("every turn was Ann's: 20 floors", state.round.sim.floors, 20)
		topple(w, state, Sim, { ann })
		local r = Game.lastResult(w, ann)
		w:expectEqual("2 tickets in a pair, so practice pays 1", r.tickets, 1)
		local profile = Game.profile(w, ann)
		w:expectEqual("the CoopPractice share used 1", profile.arcadePool.games.CoopPractice, 1)
		w:expectEqual("the versus cap record is untouched", profile.versus.earned, 0)
		w:expect("no pair record was written", next(profile.pairs) == nil)
	end)

	scenario(t, "practice with no progress pays nothing", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "TowerStack")
		Game.sit(w, ann, station, 1)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		stack(w, state, Sim, { ann }, 4) -- 4 floors: valid inputs, but under 10 floors
		topple(w, state, Sim, { ann })
		w:expectEqual("0 tickets", Game.lastResult(w, ann).tickets, 0)
		w:expectEqual("the balance did not move", earned(w, Config, ann), 0)
	end)

	scenario(t, "a turn that waits too long ends the round with the floors built", { isStudio = true }, function(w)
		local Config, state, Sim = boot(w)
		local ann, bea, station = pair(w)
		Game.seatPair(w, station, ann, bea)
		stack(w, state, Sim, { ann, bea }, 2)
		w:advance(Config.TowerStack.IdleSeconds + 1)
		local r = Game.lastResult(w, ann)
		w:expect("the round ended by itself", r ~= nil)
		w:expectEqual("2 floors pay 0", r.tickets, 0)
	end)

	scenario(t, "a pal who leaves ends the round; the one who stayed is paid for the floors built", { isStudio = true }, function(w)
		local _, state, Sim = boot(w)
		local ann, bea, station = pair(w)
		local asked = {}
		local boards = w:require("src/server/BoardService.luau")
		local record = boards.record
		boards.record = function(player, ...)
			table.insert(asked, player)
			return record(player, ...)
		end
		Game.seatPair(w, station, ann, bea)
		stack(w, state, Sim, { ann, bea }, 10)
		Game.leave(w, "Bea")
		local ra = Game.lastResult(w, ann)
		w:expect("the round ended", ra ~= nil)
		w:expectEqual("Ann is paid for 10 floors", ra.tickets, 1)
		w:expectEqual("the card says the pal left", ra.title, "Your pal left")
		-- R-0077: the one who stayed keeps the board score; the leaver gets no best and no board row.
		w:expectEqual("Ann keeps a best of 10 floors", Game.profile(w, ann).bests.TowerStack, 10)
		w:expectEqual("the board was asked for one score only", #asked, 1)
		w:expectEqual("and it was for Ann", asked[1], ann)
	end)
end
