--!nonstrict
-- Scenario: the shared co-op rules through the real StationService, TicketService and DataService (R-0073), with Brick Buddies as
-- the sample game. C1: a pair keeps full pay for 6 rounds and half for 4 (CoopSteps). C2: a partner with no valid input gets 0.
-- C3: one player alone starts a practice round after the wait (R-0078: or at once with Play with bot), paid half (rounded down) from the CoopPractice pool key, with no
-- pair record and no use of the versus cap. C4: the ceilings stay. C7: the waiting screen gets the soft practice line.
-- The sample game's round is ended by the test with a chosen number of levels cleared.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("coop")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		-- Keep the last Brick Buddies round, so a test can end it with the levels it chooses.
		local module = w:require("src/server/Games/BrickBuddies.luau")
		local state = { round = nil, starts = 0, fails = 0, failNext = false }
		local original = module.new
		module.new = function(ctx)
			if state.failNext then -- a test makes the game's new() raise an error, as a broken module would
				state.fails += 1
				error("test: the round could not be made")
			end
			state.round = original(ctx)
			state.starts += 1
			return state.round
		end
		local Config = Game.config(w)
		Config.CoopPractice.Games.BrickBuddies = true -- the sample game stands in for a co-op game that a lone player can play
		return Config, state
	end

	-- Tickets earned from play: the balance less the welcome grant.
	local function earned(w, Config, player)
		return Game.tickets(w, player) - (Config.StartingTickets or 0)
	end

	-- A paddle move, the way the client streams it (a different x each call).
	local function move(w, player, x)
		for i = 0, 2 do -- the idle gate needs MinInputs (3) moves
			w:fire(player, "ArcadeInput", Game.lastMatch(w, player).matchId, { x = x + i })
		end
	end

	local function endRound(state, levels)
		state.round.levelsCleared = levels
		state.round:finish({ levelsCleared = levels })
	end

	-- Two players sit, both move (unless `idle` names one who does not), the round ends with `levels` cleared.
	local function pairRound(w, state, station, a, b, levels, idle)
		Game.seatPair(w, station, a, b)
		if idle ~= a then
			move(w, a, 100)
		end
		if idle ~= b then
			move(w, b, 130)
		end
		endRound(state, levels)
		w:advance(0.5)
		return Game.lastResult(w, a), Game.lastResult(w, b)
	end

	scenario(t, "a pair is paid 2 tickets a level, and a partner who never moved is paid 0", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		local ra, rb = pairRound(w, state, station, ann, bea, 3)
		w:expectEqual("Ann is paid 6", ra.tickets, 6)
		w:expectEqual("Bea is paid 6", rb.tickets, 6)
		w:expectEqual("Ann's tickets arrive through the profile", earned(w, Config, ann), 6)
		ra, rb = pairRound(w, state, station, ann, bea, 3, bea)
		w:expectEqual("with Bea idle, Ann is still paid 6", ra.tickets, 6)
		w:expectEqual("Bea is paid 0", rb.tickets, 0)
		w:expect("Bea's card says why", rb.note ~= nil and rb.note:find("no moves", 1, true) ~= nil)
		w:expectEqual("Bea's balance did not move", earned(w, Config, bea), 6)
		ra, rb = pairRound(w, state, station, ann, bea, 3, ann)
		w:expectEqual("with Ann idle, Ann is paid 0", ra.tickets, 0)
		w:expectEqual("and Bea is paid 6", rb.tickets, 6)
	end)

	scenario(t, "a paddle that sends its own position again is not a move", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		Game.seatPair(w, station, ann, bea)
		move(w, ann, 100)
		for _ = 1, 5 do -- the paddle's own target again and again: no change, so no valid input
			w:fire(bea, "ArcadeInput", Game.lastMatch(w, bea).matchId, { x = state.round.target[2] })
		end
		endRound(state, 2)
		w:advance(0.5)
		w:expectEqual("Bea sent nothing that moved the paddle: 0", Game.lastResult(w, bea).tickets, 0)
		w:expectEqual("Ann is paid 4", Game.lastResult(w, ann).tickets, 4)
	end)

	scenario(t, "two moves are below the idle gate (MinInputs 3), three are enough", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		Game.seatPair(w, station, ann, bea)
		move(w, ann, 100)
		local matchId = Game.lastMatch(w, bea).matchId
		w:fire(bea, "ArcadeInput", matchId, { x = 131 })
		w:fire(bea, "ArcadeInput", matchId, { x = 132 })
		endRound(state, 1)
		w:advance(0.5)
		w:expectEqual("MinInputs is 3", Config.CoopPractice.MinInputs, 3)
		w:expectEqual("Bea with 2 moves is paid 0", Game.lastResult(w, bea).tickets, 0)
		w:expectEqual("Ann with 3 is paid 2", Game.lastResult(w, ann).tickets, 2)
	end)

	scenario(t, "a co-op game that does not list itself for practice keeps waiting for a partner", { isStudio = true }, function(w)
		local Config, state = boot(w)
		Config.CoopPractice.Games.BrickBuddies = nil
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		local waiting = w:lastEvent(ann, "StationState").args[1]
		w:expect("no practice line and no countdown", waiting.practiceLine == nil and waiting.startsAt == nil)
		w:advance(Config.CoopPractice.WaitSeconds * 3)
		w:expect("nothing started", state.starts == 0)
	end)

	scenario(t, "the same pair keeps full pay for 6 rounds and half for the next 4 (CoopSteps)", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		-- 2 levels a round (4 tickets) would reach the cap of 60 in 15 rounds; 1 level keeps these 11 rounds under it.
		local paid, last = {}, nil
		for round = 1, 11 do
			local ra = pairRound(w, state, station, ann, bea, 1)
			paid[round] = ra.tickets
			last = ra
		end
		for round = 1, 6 do
			w:expectEqual(("round %d pays 2"):format(round), paid[round], 2)
		end
		for round = 7, 10 do
			w:expectEqual(("round %d pays 1 (half)"):format(round), paid[round], 1)
		end
		w:expectEqual("round 11 pays 0", paid[11], 0)
		w:expect("round 11 says it is the same partner", last.note ~= nil and last.note:find("same partner", 1, true) ~= nil)
		w:expectEqual("Ann earned 6 x 2 + 4 x 1", earned(w, Config, ann), 16)
	end)

	scenario(t, "a lone player waits for a partner, then practises for half the tickets from the CoopPractice share", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		local waiting = w:lastEvent(ann, "StationState").args[1]
		w:expectEqual("Ann is waiting", waiting.state, "waiting")
		w:expectEqual("the waiting screen carries the soft practice line", waiting.practiceLine, "Practice: half tickets. Bring a friend for full tickets.")
		w:expect("no match yet", w:lastEvent(ann, "MatchStart") == nil)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		w:expect("the practice round started", w:lastEvent(ann, "MatchStart") ~= nil)
		move(w, ann, 120)
		endRound(state, 3)
		w:advance(0.5)
		w:expectEqual("3 levels are 6 tickets in a pair: practice pays 3", Game.lastResult(w, ann).tickets, 3)
		local profile = Game.profile(w, ann)
		w:expectEqual("Ann's balance rose by 3", earned(w, Config, ann), 3)
		w:expectEqual("the CoopPractice share used 3", profile.arcadePool.games.CoopPractice, 3)
		w:expectEqual("the pool earned 3", profile.arcadePool.earned, 3)
		w:expectEqual("the versus cap record is untouched", profile.versus.earned, 0)
		w:expect("no pair record was written", next(profile.pairs) == nil)
	end)

	scenario(t, "practice pays only for progress, rounds the half down and needs a move", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		local function practice(levels, moves)
			Game.sit(w, ann, station, 1)
			w:advance(Config.CoopPractice.WaitSeconds + 1)
			if moves then
				move(w, ann, 150)
			end
			endRound(state, levels)
			w:advance(0.5)
			return Game.lastResult(w, ann)
		end
		w:expectEqual("0 levels: 0 tickets", practice(0, true).tickets, 0)
		w:expectEqual("1 level (2 tickets in a pair): 1", practice(1, true).tickets, 1)
		w:expectEqual("3 levels without a move: 0", practice(3, false).tickets, 0)
		w:expectEqual("only the 1 ticket was paid", earned(w, Config, ann), 1)
	end)

	scenario(t, "a partner who sits in time makes it a normal round, and the old wait starts nothing more", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		w:advance(Config.CoopPractice.WaitSeconds - 5)
		Game.sit(w, bea, station, 2)
		move(w, ann, 100)
		move(w, bea, 130)
		endRound(state, 3)
		w:advance(Config.CoopPractice.WaitSeconds)
		w:expectEqual("a full pair round pays 6, not the practice 3", Game.lastResult(w, ann).tickets, 6)
		w:expectEqual("one round started in all", state.starts, 1)
	end)

	-- R-0078 "Play with bot": the waiting panel's button fires PlayAgain while the player is seated; the server checks it again.
	scenario(t, "Play with bot starts the practice round at once, through the real station path, at practice pay", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		local waiting = w:lastEvent(ann, "StationState").args[1]
		w:expectEqual("the waiting screen offers the button at once", waiting.botOffer, "Play with bot")
		w:expect("the 20 s countdown still runs beside it", waiting.startsAt ~= nil and waiting.practiceLine ~= nil)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expect("the round started with no wait", w:lastEvent(ann, "MatchStart") ~= nil)
		w:expectEqual("one round started", state.starts, 1)
		w:expectEqual("it is a practice round for Ann alone", #Game.lastMatch(w, ann).names, 1)
		move(w, ann, 120)
		endRound(state, 3)
		w:advance(0.5)
		w:expectEqual("practice pays half: 3 for 3 levels", Game.lastResult(w, ann).tickets, 3)
		local profile = Game.profile(w, ann)
		w:expectEqual("from the CoopPractice share", profile.arcadePool.games.CoopPractice, 3)
		w:expect("no pair record", next(profile.pairs) == nil)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		w:expectEqual("the old timer starts nothing more", state.starts, 1)
	end)

	scenario(t, "Play with bot still needs a move: the idle gate applies", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		endRound(state, 3)
		w:advance(0.5)
		w:expectEqual("no moves: 0 tickets", Game.lastResult(w, ann).tickets, 0)
		w:expectEqual("the balance did not move", earned(w, Config, ann), 0)
	end)

	scenario(t, "a spam of Play with bot starts one round only", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		for _ = 1, 20 do
			w:fire(ann, "PlayAgain", { junk = true })
		end
		w:advance(0)
		w:expectEqual("a request without the fixed argument starts nothing", state.starts, 0)
		for _ = 1, 20 do
			w:fire(ann, "PlayAgain", "practiceNow")
		end
		w:advance(1)
		w:expectEqual("one round started", state.starts, 1)
	end)

	scenario(t, "with no tap the 20 s timer still starts practice, and a partner who sits in time gets a pair round", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		w:advance(Config.CoopPractice.WaitSeconds - 1)
		w:expect("nothing started before the wait ends", state.starts == 0)
		w:advance(2)
		w:expectEqual("the timer started the practice round", state.starts, 1)
		w:expectEqual("for Ann alone", #Game.lastMatch(w, ann).names, 1)
		endRound(state, 0)
		w:advance(0.5)
		Game.sit(w, ann, station, 1)
		w:expectEqual("the offer is back for the next wait", w:lastEvent(ann, "StationState").args[1].botOffer, "Play with bot")
		w:advance(5)
		Game.sit(w, bea, station, 2)
		w:expectEqual("a partner makes it a pair round", #Game.lastMatch(w, bea).names, 2)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("Play with bot during the pair round is refused", state.starts, 2)
		move(w, ann, 100)
		move(w, bea, 130)
		endRound(state, 3)
		w:advance(Config.CoopPractice.WaitSeconds)
		w:expectEqual("the pair round pays the full 6", Game.lastResult(w, ann).tickets, 6)
		w:expectEqual("two rounds in all", state.starts, 2)
	end)

	scenario(t, "Play with bot is refused when the player is not seated or the game has no practice", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, cid = Game.join(w, "Ann"), Game.join(w, "Cid")
		local station = Game.station(w, "BrickBuddies")
		w:fire(cid, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("not seated: nothing starts", state.starts, 0)
		Game.sit(w, ann, station, 1)
		w:fire(cid, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("a player who is not at the station cannot start Ann's round", state.starts, 0)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("after leaving: nothing starts", state.starts, 0)
		Config.CoopPractice.Games.BrickBuddies = nil
		Game.sit(w, ann, station, 1)
		w:expect("no offer at a game without practice", w:lastEvent(ann, "StationState").args[1].botOffer == nil)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(1)
		w:expectEqual("game without practice: nothing starts", state.starts, 0)
	end)

	scenario(t, "an old results card's Play Again, tapped while seated alone at a co-op game, does not start practice", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann = Game.join(w, "Ann")
		local snake = Game.station(w, "Snake")
		Game.sit(w, ann, snake, 1)
		w:fire(ann, "LeaveSeat") -- a Snake result: the card offers Play Again for a few seconds
		w:advance(0)
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		w:fire(ann, "PlayAgain") -- the old card sends no argument
		w:advance(0)
		w:expectEqual("no practice round started", state.starts, 0)
		w:expect("Ann still waits at the co-op station", Game.seated(w, ann))
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("the button's request still starts it", state.starts, 1)
	end)

	scenario(t, "when the round cannot be made, more taps do not try startMatch again in the same wait", { isStudio = true }, function(w)
		local _, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "BrickBuddies")
		Game.sit(w, ann, station, 1)
		state.failNext = true
		for _ = 1, 5 do
			w:fire(ann, "PlayAgain", "practiceNow")
			w:advance(0)
		end
		w:expectError("the round could not be made", "the first tap raised the error")
		w:expectEqual("no more errors: later taps did not run startMatch", #w.scheduler.errors, 0)
		w:expectEqual("startMatch ran once", state.fails, 1)
		w:expectEqual("one MatchStart only", #w:events(ann, "MatchStart"), 1)
		state.failNext = false
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		Game.sit(w, ann, station, 1)
		w:fire(ann, "PlayAgain", "practiceNow")
		w:advance(0)
		w:expectEqual("after leaving, a new wait takes a new request", state.starts, 1)
	end)

	scenario(t, "co-op rounds count against the versus cap of 60, and the pool of 90 stays", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "BrickBuddies")
		local profile = Game.profile(w, ann)
		profile.versus.t = os.time()
		profile.versus.earned = 58
		local ra = pairRound(w, state, station, ann, bea, 3)
		w:expectEqual("2 tickets are left under the cap, so a 6 ticket round pays 2", ra.tickets, 2)
		w:expectEqual("the cap holds", Game.profile(w, ann).versus.earned, Config.Payouts.VersusDailyCap)
		w:expectEqual("the pool is still 90", Config.Payouts.ArcadePool.Daily, 90)
	end)
end
