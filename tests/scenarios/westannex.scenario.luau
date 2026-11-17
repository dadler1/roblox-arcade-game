--!nonstrict
-- Scenario: the west arcade annex (R-0026, remove-west-wing-annex W2). The five annex stations (BasketToss_4..6, SpellVolley_4..5) are
-- registered like any other station: every seat gets a Sit prompt, firing it seats the player and starts a match (Basket Toss at once,
-- Bagel Tennis when the second seat fills), an annex Basket Toss lane pays exactly what a Sports Court lane pays and the arcade pool stays
-- per player (AC4, AC13), and the retired DJ and dancers never appear (AC9).

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("stations", "westannex", "economy")

	local function boot(w)
		local svc = Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc.DataService, Game.config(w)
	end

	-- The annex's stations, from the layout the venue is built from (the same names WestAnnexBuild gives them).
	local function annexSlots(w)
		local VenueLayout = w:require("src/shared/VenueLayout.luau")
		local Plan = w:require("src/shared/WestAnnexPlan.luau")
		return Plan.stations(VenueLayout.get("redesign"))
	end

	local function prompt(station, index: number)
		return station:FindFirstChild("Seat" .. index):FindFirstChild("SitPrompt")
	end

	scenario(t, "the annex has the five stations and a seat count for each game", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local slots = annexSlots(w)
		w:expectEqual("five stations", #slots, 5)
		local byGame = {}
		for _, s in slots do
			byGame[s.gameType] = (byGame[s.gameType] or 0) + 1
			w:expect(s.name .. " is a game with a seat count", Config.SeatsRequired[s.gameType] ~= nil)
		end
		w:expectEqual("three Basket Toss lanes", byGame.BasketToss, 3)
		w:expectEqual("two Bagel Tennis tables", byGame.SpellVolley, 2)
		w:expectEqual("Basket Toss is a solo game", Config.SeatsRequired.BasketToss, 1)
		w:expectEqual("Bagel Tennis takes two", Config.SeatsRequired.SpellVolley, 2)
	end)

	scenario(t, "every annex station gets a Sit prompt on each seat, and firing it seats the player and starts a match", { isStudio = true }, function(w)
		boot(w)
		local slots = annexSlots(w)
		local n = 0
		for _, slot in slots do
			n += 1
			local station = Game.station(w, slot.gameType, slot.name)
			local seats = Game.config(w).SeatsRequired[slot.gameType]
			for i = 1, seats do
				w:expect(slot.name .. " seat " .. i .. " has a prompt", prompt(station, i) ~= nil and prompt(station, i).Enabled)
				w:expectEqual(slot.name .. " seat " .. i .. " says Sit", prompt(station, i).ActionText, "Sit")
			end
			local ann = Game.join(w, "P" .. n, { userId = 200 + n })
			w:expect(slot.name .. ": the prompt seats the player", Game.sit(w, ann, station, 1) and Game.seated(w, ann))
			if seats == 1 then
				local match = Game.lastMatch(w, ann)
				w:expect(slot.name .. ": the match starts at once", match ~= nil and match.gameType == slot.gameType and match.you == 1)
				w:expect(slot.name .. ": its prompt is off while the match runs", not prompt(station, 1).Enabled)
			else
				w:expect(slot.name .. ": no match until the second seat fills", Game.lastMatch(w, ann) == nil)
				w:expectEqual(slot.name .. ": the player is told to wait", w:lastEvent(ann, "StationState").args[1].state, "waiting")
				w:expect(slot.name .. ": the other seat's prompt is on", prompt(station, 2).Enabled)
				local bea = Game.join(w, "Q" .. n, { userId = 300 + n })
				w:expect(slot.name .. ": the second player sits", Game.sit(w, bea, station, 2) and Game.seated(w, bea))
				local a, b = Game.lastMatch(w, ann), Game.lastMatch(w, bea)
				w:expect(slot.name .. ": both get the match", a ~= nil and b ~= nil and a.matchId == b.matchId and a.gameType == "SpellVolley")
				w:expect(slot.name .. ": as seat 1 and seat 2", a.you == 1 and b.you == 2)
			end
		end
		w:expectEqual("all five were exercised", n, 5)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	-- A made shot at round time `t`, found by trying the angles and powers the client can send, on a fresh game from the seed.
	local function madeShot(Sim, Config, seed: number, game: any)
		for angle = Config.BasketToss.MinAngle, Config.BasketToss.MaxAngle, 1 do
			for power = 0, 100, 2 do
				local trial = Sim.newGame(seed)
				trial.readyAt, trial.spot, trial.score, trial.baskets, trial.streak, trial.onFire =
					game.readyAt, game.spot, game.score, game.baskets, game.streak, game.onFire
				local shot = Sim.shoot(trial, game.readyAt, angle, power / 100)
				if shot and shot.made then
					return { game.readyAt, angle, power / 100 }
				end
			end
		end
		return nil
	end

	-- Plays one Basket Toss match at `station` for `name`: scores `baskets` made shots on the server's own seed, then reports done.
	-- Returns the result the player received.
	local function playBasketToss(w, Config, station, name: string, userId: number, baskets: number)
		local Sim = w:require("src/shared/Sim/BasketToss.luau")
		math.randomseed(77) -- the same seed in both matches of a comparison
		local player = Game.join(w, name, { userId = userId })
		Game.sit(w, player, station, 1)
		local state = w:lastEvent(player, "MatchState")
		w:expect(name .. ": the match sent its seed", state ~= nil and type(state.args[2]) == "table" and type(state.args[2].seed) == "number")
		local seed = state.args[2].seed
		local mirror = Sim.newGame(seed)
		w:advance(Config.BasketToss.IntroSeconds + 0.1) -- the round starts
		for _ = 1, baskets do
			local shot = madeShot(Sim, Config, seed, mirror)
			w:expect(name .. ": a scoring shot exists", shot ~= nil)
			if not shot then
				break
			end
			-- the server will not take a shot from the future (more than a second ahead of its round clock): the clock is past the intro
			-- by the time of the first shot, and each later shot waits for the one before to land (readyAt)
			w:advance(math.max(0, shot[1] - 0.05))
			Sim.shoot(mirror, shot[1], shot[2], shot[3])
			Game.move(w, player, { shot = shot })
			w:advance(0.1)
		end
		Game.move(w, player, { done = true })
		w:advance(0)
		return Game.lastResult(w, player), mirror, player
	end

	scenario(t, "an annex Basket Toss lane pays exactly what a Sports Court lane pays, and the pool stays per player", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local court = Game.station(w, "BasketToss", "BasketToss_1") -- the Sports Court's first lane
		local annex = Game.station(w, "BasketToss", "BasketToss_4") -- the annex's first lane
		local resultAnnex, mirrorAnnex, ann = playBasketToss(w, Config, annex, "Ann", 1, 3)
		local resultCourt, mirrorCourt, bea = playBasketToss(w, Config, court, "Bea", 2, 3)
		w:expect("the annex match paid a result", resultAnnex ~= nil)
		w:expect("the court match paid a result", resultCourt ~= nil)
		if not (resultAnnex and resultCourt) then
			return
		end
		w:expectEqual("the same seed gave the same shots, so the same score", mirrorAnnex.score, mirrorCourt.score)
		w:expect("and a score worth paying for", mirrorAnnex.score >= Config.Payouts.BasketToss.pointsPerTicket)
		w:expectEqual("both were paid the same tickets", resultAnnex.tickets, resultCourt.tickets)
		w:expectEqual(
			"exactly the game's own rate (points per ticket, full rate inside the share)",
			resultAnnex.tickets,
			math.floor(mirrorAnnex.score / Config.Payouts.BasketToss.pointsPerTicket)
		)
		w:expectEqual("Ann's balance moved by that much", Game.tickets(w, ann), Config.StartingTickets + resultAnnex.tickets)
		w:expectEqual("and Bea's by the same", Game.tickets(w, bea), Config.StartingTickets + resultCourt.tickets)
		-- one arcade pool for each player: Ann's annex play counted against Ann, not against Bea
		local annPool, beaPool = Game.profile(w, ann).arcadePool.earned, Game.profile(w, bea).arcadePool.earned
		w:expectEqual("Ann's pool holds her tickets", annPool, resultAnnex.tickets)
		w:expectEqual("Bea's pool holds hers", beaPool, resultCourt.tickets)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "the DJ and dancers are retired: no Dancers in the world once the services are up (AC9)", { isStudio = true }, function(w)
		local _, Config = boot(w)
		w:expectEqual("the switch is off", Config.Venue.WestLounge, false)
		w:advance(5)
		w:expect("no Workspace.Dancers", w.workspace:FindFirstChild("Dancers") == nil)
	end)
end
