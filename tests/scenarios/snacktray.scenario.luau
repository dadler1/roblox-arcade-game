--!nonstrict
-- Scenario: Snack Tray Tilt through the real StationService, TicketService and DataService (R-0073). A pair is paid 1 ticket a tray; a
-- partner with no valid tilt is paid 0 (the idle gate); a lone player practises for half, with the server helper on the other axis; a
-- forged tilt is refused; the round really moves, loses a life when a snack falls and ends on the third; a partner who leaves does not
-- cost the other the trays served. The Sim rules are in tests/specs/traytilt.spec.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("coop")
	t.tag("traytilt")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		local module = w:require("src/server/Games/SnackTray.luau")
		local state = { round = nil, starts = 0 }
		local original = module.new
		module.new = function(ctx)
			state.round = original(ctx)
			state.starts += 1
			return state.round
		end
		return Game.config(w), state
	end

	local function earned(w, Config, player)
		return Game.tickets(w, player) - (Config.StartingTickets or 0)
	end

	-- A tilt, the way the client sends it: three presses count as the idle gate's MinInputs (each press follows a release).
	local function tilt(w, player, presses)
		local id = Game.lastMatch(w, player).matchId
		for _ = 1, presses or 3 do
			w:fire(player, "ArcadeInput", id, { dir = 1 })
			w:fire(player, "ArcadeInput", id, { dir = 0 })
		end
	end

	local function endRound(state, trays)
		state.round.sim.trays = trays
		state.round:finish({ trays = trays })
	end

	local function pairRound(w, Config, state, station, a, b, trays, idle)
		Game.seatPair(w, station, a, b)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		if idle ~= a then
			tilt(w, a)
		end
		if idle ~= b then
			tilt(w, b)
		end
		endRound(state, trays)
		w:advance(0.5)
		return Game.lastResult(w, a), Game.lastResult(w, b)
	end

	scenario(t, "a pair is paid 1 ticket a tray, and a partner who never tilted is paid 0", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		local ra, rb = pairRound(w, Config, state, station, ann, bea, 3)
		w:expectEqual("Ann is paid 3", ra.tickets, 3)
		w:expectEqual("Bea is paid 3", rb.tickets, 3)
		w:expectEqual("Ann's tickets arrive through the profile", earned(w, Config, ann), 3)
		w:expect(
			"the result says what the pair served, with no name",
			ra.detail ~= nil and ra.detail:find("3 trays together", 1, true) ~= nil and ra.detail:find("Bea", 1, true) == nil
		)
		ra, rb = pairRound(w, Config, state, station, ann, bea, 3, bea)
		w:expectEqual("with Bea idle, Ann is still paid 3", ra.tickets, 3)
		w:expectEqual("Bea is paid 0", rb.tickets, 0)
		w:expectEqual("Bea's balance did not move", earned(w, Config, bea), 3)
	end)

	scenario(t, "a lone player practises with a helper on the other axis, for half the tickets from the CoopPractice share", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "SnackTray")
		Game.sit(w, ann, station, 1)
		w:expect("no match yet: the wait comes first", w:lastEvent(ann, "MatchStart") == nil)
		w:advance(Config.CoopPractice.WaitSeconds + 1)
		w:expect("the practice round started", w:lastEvent(ann, "MatchStart") ~= nil)
		w:expect("the round knows it is practice", state.round.practice == true)
		local startMessage
		for _, e in w:events(ann, "MatchState") do
			if e.args[2] and e.args[2].seed then
				startMessage = e.args[2]
			end
		end
		w:expect("the start message tells the screen it is practice (the BOT plaque)", startMessage ~= nil and startMessage.practice == true)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		-- seat 2 is the helper's: a tilt claiming to be seat 2 cannot come from a human (the index comes from the seat), and the helper moves
		local before = state.round.sim.t
		w:advance(3)
		w:expect("the round runs on the server", state.round.sim.t > before + 2)
		local axis2 = false
		for _ = 1, 40 do
			w:advance(0.25)
			axis2 = axis2 or state.round.sim.tilt[2] ~= 0
		end
		w:expect("the helper tilted the partner axis", axis2)
		w:expectEqual("the helper never touches the player's axis", state.round.sim.tilt[1], 0)
		tilt(w, ann)
		endRound(state, 4)
		w:advance(0.5)
		w:expectEqual("4 trays are 4 tickets in a pair: practice pays 2", Game.lastResult(w, ann).tickets, 2)
		local profile = Game.profile(w, ann)
		w:expectEqual("the CoopPractice share used 2", profile.arcadePool.games.CoopPractice, 2)
		w:expectEqual("the versus cap record is untouched", profile.versus.earned, 0)
		w:expect("no pair record", next(profile.pairs) == nil)
	end)

	scenario(t, "practice pays 0 for no trays and 0 without a tilt", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann = Game.join(w, "Ann")
		local station = Game.station(w, "SnackTray")
		local function practice(trays, tilts)
			Game.sit(w, ann, station, 1)
			w:advance(Config.CoopPractice.WaitSeconds + Config.SnackTray.IntroSeconds + 1)
			if tilts then
				tilt(w, ann)
			end
			endRound(state, trays)
			w:advance(0.5)
			return Game.lastResult(w, ann)
		end
		w:expectEqual("0 trays: 0 tickets", practice(0, true).tickets, 0)
		w:expectEqual("6 trays without a tilt: 0", practice(6, false).tickets, 0)
		w:expectEqual("nothing was paid", earned(w, Config, ann), 0)
	end)

	scenario(t, "only a real press of -1, 0 or 1 is a valid input; a forged tilt, a repeat and an early tilt are not", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		Game.seatPair(w, station, ann, bea)
		local id = Game.lastMatch(w, bea).matchId
		w:fire(bea, "ArcadeInput", id, { dir = 1 })
		w:expectEqual("a tilt before the intro ends is not taken", state.round.sim.tilt[2], 0)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		for _, bad in { 5, -3, 0.5, "1", true, 1 / 0 } do
			w:fire(bea, "ArcadeInput", id, { dir = bad })
		end
		w:fire(bea, "ArcadeInput", id, "dir")
		w:fire(bea, "ArcadeInput", id, { x = 50 })
		w:expectEqual("forged tilts changed nothing", state.round.sim.tilt[2], 0)
		w:fire(bea, "ArcadeInput", id, { dir = -1 })
		w:expectEqual("seat 2 tilts the y axis", state.round.sim.tilt[2], -1)
		w:expectEqual("and never x", state.round.sim.tilt[1], 0)
		for _ = 1, 5 do -- the same tilt again and again is not a new input
			w:fire(bea, "ArcadeInput", id, { dir = -1 })
		end
		endRound(state, 2)
		w:advance(0.5)
		w:expectEqual("Bea made 1 valid input: below the gate, paid 0", Game.lastResult(w, bea).tickets, 0)
	end)

	scenario(t, "a snack that rolls off costs a life, and the third fall ends the round with what was served", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		Game.seatPair(w, station, ann, bea)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		tilt(w, ann)
		tilt(w, bea)
		local sim = state.round.sim
		sim.trays = 2
		for _ = 1, Config.SnackTray.Lives do
			sim.snacks[1].x = Config.SnackTray.Size + 5
			w:advance(0.2)
		end
		w:expect("the round is over after the third", sim.over == true)
		w:advance(0.5)
		local ra = Game.lastResult(w, ann)
		w:expect("a result card came", ra ~= nil)
		w:expectEqual("the 2 trays served are paid", ra.tickets, 2)
		w:expect("it reads as a team result", ra.detail:find("2 trays together", 1, true) ~= nil)
	end)

	scenario(t, "a partner who leaves does not cost the other the trays served", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		Game.seatPair(w, station, ann, bea)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		tilt(w, ann)
		tilt(w, bea)
		state.round.sim.trays = 4
		Game.move(w, bea, { forfeit = true })
		w:advance(0.5)
		w:expectEqual("Ann is paid for 4 trays", Game.lastResult(w, ann).tickets, 4)
		w:expectEqual("Bea, who left, is paid 0", Game.lastResult(w, bea).tickets, 0)
	end)

	scenario(t, "a parked table ends by itself and pays what was served", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		Game.seatPair(w, station, ann, bea)
		w:advance(Config.SnackTray.IntroSeconds + 0.5)
		tilt(w, ann)
		tilt(w, bea)
		state.round.sim.trays = 1
		w:advance(Config.SnackTray.IdleEndSeconds + 3)
		w:expect("the round ended", state.round.alive == false)
		w:expectEqual("1 tray is 1 ticket", Game.lastResult(w, ann).tickets, 1)
	end)

	scenario(t, "the same pair keeps full pay for 6 rounds and half for the next 4 (CoopSteps)", { isStudio = true }, function(w)
		local Config, state = boot(w)
		local ann, bea = Game.join(w, "Ann"), Game.join(w, "Bea")
		local station = Game.station(w, "SnackTray")
		local paid = {}
		for round = 1, 11 do
			paid[round] = (pairRound(w, Config, state, station, ann, bea, 2)).tickets
		end
		for round = 1, 6 do
			w:expectEqual(("round %d pays 2"):format(round), paid[round], 2)
		end
		for round = 7, 10 do
			w:expectEqual(("round %d pays 1 (half)"):format(round), paid[round], 1)
		end
		w:expectEqual("round 11 pays 0", paid[11], 0)
	end)
end
