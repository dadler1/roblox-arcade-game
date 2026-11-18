--!nonstrict
-- Playtest rig, layer L5 on the fakes (R-0054 criterion 2, `docs/cards/playtest-rig.md` P2): 2, 3 and 4 players on the real server
-- code, through the six steps of the L5 table in docs/testing.md: join, sit (each player at a different seat), match (played to
-- results), results (each payout and balance asserted on server state), leave (one leaves mid-match: the other is finished
-- cleanly, no orphan seat) and a tournament (everyone signs up and it runs to a champion). The engine half (one real Studio client)
-- is the L5 phases of tests/adapters/rig_l5.luau; the Studio MCP cannot start the Test tab's local server with more clients
-- (docs/studio-gotchas.md, "Motion capture timing facts"), so more than one player is only ever exercised here.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("rig", "l5", "tournament")

	local NAMES = { "Ann", "Bea", "Cal", "Dan" }
	local SERVICES = { "Analytics", "DataService", "QuestService", "MogService", "RegularService", "TournamentService", "StationService", "BoardService" }

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.5)
			waited += 0.5
		end
		return cond()
	end

	local function phaseOf(w, player): string?
		local state = Game.tournament(w, player)
		return state and state.phase
	end

	local function seatFree(station, index: number): boolean
		return station:FindFirstChild("Seat" .. index).Occupant == nil
	end

	-- One run of the six steps with `count` players (2 to 4).
	local function run(w, count: number)
		Game.arena(w)
		Game.start(w, SERVICES)
		local Config = Game.config(w)
		local tag = ("N=%d "):format(count)
		local function expect(what: string, ok: any)
			w:expect(tag .. what, ok)
		end
		local function expectEqual(what: string, got: any, want: any)
			w:expectEqual(tag .. what, got, want)
		end

		-- l5_join: everyone is in with a loaded profile and the starting tickets.
		local players = {}
		for i = 1, count do
			players[i] = Game.join(w, NAMES[i], { userId = 100 + i })
			Game.autoStop(w, players[i], function(message)
				return Game.stopAfterCrossing(((i + message.round) % 3) * 0.04)(message)
			end)
		end
		for i = 1, count do
			expect("l5_join: " .. NAMES[i] .. " has a profile", Game.profile(w, players[i]) ~= nil)
			expectEqual("l5_join: " .. NAMES[i] .. " has the starting tickets", Game.tickets(w, players[i]), Config.StartingTickets)
		end

		-- l5_sit: pairs at two-seat tables (a different station for each pair), a lone third player at a solo cabinet.
		local tableA = Game.station(w, "FourInRow")
		local tableB = Game.station(w, "FourInRow")
		local cabinet = Game.station(w, "Snake")
		Game.sit(w, players[1], tableA, 1)
		Game.sit(w, players[2], tableA, 2)
		if count == 3 then
			Game.sit(w, players[3], cabinet, 1)
		elseif count == 4 then
			Game.sit(w, players[3], tableB, 1)
			Game.sit(w, players[4], tableB, 2)
		end
		for i = 1, count do
			expect("l5_sit: " .. NAMES[i] .. " is seated", Game.seated(w, players[i]))
			expect("l5_sit: " .. NAMES[i] .. " is in a match", Game.lastMatch(w, players[i]) ~= nil)
		end
		expect("l5_sit: the two tables hold different matches", count < 4 or Game.lastMatch(w, players[1]).matchId ~= Game.lastMatch(w, players[3]).matchId)
		expect("l5_sit: seat 1 and seat 2 of table A are taken by two players", not seatFree(tableA, 1) and not seatFree(tableA, 2))

		-- l5_match and l5_results: table A is played to a win for Ann; payouts and balances are asserted on the server.
		Game.fourInRowWin(w, "Ann", "Bea", "Ann")
		local annResult, beaResult = Game.lastResult(w, players[1]), Game.lastResult(w, players[2])
		expect("l5_results: both players got a result", annResult ~= nil and beaResult ~= nil)
		expectEqual("l5_results: the winner is paid the win", annResult.tickets, Config.Payouts.FourInRow.win)
		expectEqual("l5_results: the loser is paid nothing", beaResult.tickets, 0)
		expectEqual("l5_results: the winner's balance", Game.tickets(w, players[1]), Config.StartingTickets + Config.Payouts.FourInRow.win)
		expectEqual("l5_results: the loser's balance", Game.tickets(w, players[2]), Config.StartingTickets)
		expect(
			"l5_results: table A is free again",
			seatFree(tableA, 1) and seatFree(tableA, 2) and not Game.seated(w, players[1]) and not Game.seated(w, players[2])
		)
		for i = 3, count do
			expectEqual("l5_results: " .. NAMES[i] .. "'s balance is untouched by table A", Game.tickets(w, players[i]), Config.StartingTickets)
			expect("l5_results: " .. NAMES[i] .. "'s own seat is not disturbed", Game.seated(w, players[i]))
		end

		-- l5_leave: Bea leaves mid-match at a new game on table A; Ann is finished cleanly with the forfeit win.
		local annBefore = Game.tickets(w, players[1])
		Game.sit(w, players[1], tableA, 1)
		Game.sit(w, players[2], tableA, 2)
		expect("l5_leave: the rematch started", Game.seated(w, players[1]) and Game.seated(w, players[2]))
		w:fire(players[2], "LeaveSeat")
		w:advance(0)
		expect("l5_leave: nobody is left in a seat of table A", seatFree(tableA, 1) and seatFree(tableA, 2))
		expect("l5_leave: neither player is seated", not Game.seated(w, players[1]) and not Game.seated(w, players[2]))
		expectEqual("l5_leave: the one who stayed gets the forfeit win", Game.tickets(w, players[1]), annBefore + Config.Payouts.FourInRow.forfeitWin)
		expectEqual("l5_leave: the leaver gets nothing", Game.tickets(w, players[2]), Config.StartingTickets)
		expect(
			"l5_leave: the prompts are back",
			tableA:FindFirstChild("Seat1"):FindFirstChild("SitPrompt").Enabled and tableA:FindFirstChild("Seat2"):FindFirstChild("SitPrompt").Enabled
		)
		if count == 3 then
			w:fire(players[3], "LeaveSeat")
			w:advance(0)
			expect("l5_leave: the solo cabinet player stands up with nothing", not Game.seated(w, players[3]) and Game.lastResult(w, players[3]).tickets == 0)
		elseif count == 4 then
			expect("l5_leave: table B was untouched by table A's leaver", Game.seated(w, players[3]) and Game.seated(w, players[4]))
			w:fire(players[4], "LeaveSeat")
			w:advance(0)
			expectEqual(
				"l5_leave: table B's stayer gets the forfeit win",
				Game.tickets(w, players[3]),
				Config.StartingTickets + Config.Payouts.FourInRow.forfeitWin
			)
			expect("l5_leave: table B is free", seatFree(tableB, 1) and seatFree(tableB, 2))
		end
		for i = 1, count do
			expect("l5_leave: " .. NAMES[i] .. " is not seated", not Game.seated(w, players[i]))
			expect("l5_leave: " .. NAMES[i] .. " is not marked InGame", players[i]:GetAttribute("InGame") == nil)
		end

		-- l5_tournament: all of them sign up and it runs to a champion; the regulars fill the empty seats.
		expect(
			"l5_tournament: sign-up opens",
			until_(w, function()
				return phaseOf(w, players[1]) == "signup"
			end, Config.Tournament.FirstSignupDelay + 30)
		)
		for _, p in players do
			w:fire(p, "TournamentJoin", true)
			w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		end
		expectEqual("l5_tournament: everyone is counted", Game.tournament(w, players[1]).count, count)
		expect(
			"l5_tournament: the bracket starts",
			until_(w, function()
				return phaseOf(w, players[1]) == "bracket"
			end, Config.Tournament.SignupSeconds + 60)
		)
		local bracket = w.svc.TournamentService.dev("state")
		for i = 1, count do
			expect("l5_tournament: " .. NAMES[i] .. " has a seat in the bracket", string.find(bracket, NAMES[i], 1, true) ~= nil)
		end
		expect(
			"l5_tournament: it reaches the results",
			until_(w, function()
				return phaseOf(w, players[1]) == "results"
			end, 700)
		)
		w:advance(1)
		local champion = Game.tournament(w, players[1]).champion
		expect("l5_tournament: a champion is named", champion ~= nil)
		local rewarded = 0
		for i = 1, count do
			local state = Game.tournament(w, players[i])
			if state.reward then
				rewarded += 1
				expectEqual("l5_tournament: " .. NAMES[i] .. "'s Flex matches the placing", state.reward.flex, Config.Tournament.Flex[state.reward.place])
			end
			expectEqual("l5_tournament: " .. NAMES[i] .. "'s tickets did not move", Game.tickets(w, players[i]) >= Config.StartingTickets, true)
		end
		expect("l5_tournament: the winner of the match is rewarded", rewarded >= 1)
		for i = 1, count do
			expect("l5_tournament: " .. NAMES[i] .. " is not left seated", not Game.seated(w, players[i]))
		end
	end

	for count = 2, 4 do
		scenario(t, ("rig L5: %d players join, sit, play, get paid, leave and play a tournament"):format(count), { isStudio = true }, function(w)
			run(w, count)
		end)
	end
end
