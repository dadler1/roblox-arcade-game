--!nonstrict
-- Scenario 4: StationService with real board-game modules: the sit prompts, a match starting when
-- the seats fill, two players competing for one station, leaving mid-match (forfeit), a
-- disconnect, dying while seated, a griefer sitting in an unassigned seat, a lobby countdown,
-- single-player cabinets, Play Again, and the payout of a finished match.

local roblox = require("@lune/roblox")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("stations")

	local NAMES = { "Ann", "Bea", "Cal", "Dan" }

	local function boot(w, names)
		-- These scenarios count balances from a 20-ticket welcome grant; the shipped grant (40, R-0076) is checked in firsthint.scenario.
		w:require("src/shared/Config.luau").StartingTickets = 20
		local svc = Game.start(w, names or { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return svc.DataService, Game.config(w)
	end

	local function joinAll(w, count: number)
		local out = {}
		for i = 1, count do
			out[i] = Game.join(w, NAMES[i], { userId = 100 + i })
		end
		return out
	end

	-- The prompt of a seat.
	local function prompt(station, index: number)
		return station:FindFirstChild("Seat" .. index):FindFirstChild("SitPrompt")
	end

	scenario(t, "stations register from the tag and get a prompt on every seat", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		w:expect("seat 1 got a prompt", prompt(station, 1) ~= nil)
		w:expect("seat 2 got a prompt", prompt(station, 2) ~= nil)
		w:expect("enabled while the seat is free", prompt(station, 1).Enabled and prompt(station, 2).Enabled)
		w:expectEqual("the prompt says Sit", prompt(station, 1).ActionText, "Sit")
		w:expectEqual("the prompt names the game", prompt(station, 1).ObjectText, Game.config(w).GameNames.FourInRow)
		w:expect("the seat cannot be touched into", station.Seat1.CanTouch == false)
		-- A station with an unknown game type is refused, not half registered.
		local bad = w.instances.new("Model")
		bad:SetAttribute("GameType", "NoSuchGame")
		bad.Parent = w.workspace
		w.collection:AddTag(bad, "GameStation")
		w:advance(0)
		w:expect("it was warned about", #w:warnings("Unknown GameType") == 1)
	end)

	scenario(t, "two players sit and the match starts", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		w:expect("Ann sits", Game.sit(w, ann, station, 1))
		w:expect("and is seated", Game.seated(w, ann))
		w:expectEqual("she is told to wait", w:lastEvent(ann, "StationState").args[1].state, "waiting")
		w:expect("her seat's prompt is off", not prompt(station, 1).Enabled)
		w:expect("the other seat's prompt is on", prompt(station, 2).Enabled)
		w:expect("no match yet", Game.lastMatch(w, ann) == nil)
		w:expect("Bea sits", Game.sit(w, bea, station, 2))
		local a, b = Game.lastMatch(w, ann), Game.lastMatch(w, bea)
		w:expect("both got a MatchStart", a ~= nil and b ~= nil)
		w:expectEqual("with the same match id", a.matchId, b.matchId)
		w:expect("as seat 1 and seat 2", a.you == 1 and b.you == 2)
		w:expect("with both names", a.names[1] == "Ann" and a.names[2] == "Bea")
		w:expect("and their user ids", a.userIds[1] == 101 and a.userIds[2] == 102)
		w:expectEqual("the game name", a.gameName, Game.config(w).GameNames.FourInRow)
		w:expectEqual("both are told it is playing", w:lastEvent(bea, "StationState").args[1].state, "playing")
		w:expect("InGame is set", ann:GetAttribute("InGame") == true and bea:GetAttribute("InGame") == true)
		w:expect("every prompt is off while the match runs", not prompt(station, 1).Enabled and not prompt(station, 2).Enabled)
		w:expect("the first state was broadcast", w:lastEvent(ann, "MatchState") ~= nil)
	end)

	scenario(t, "a third player and a taken seat cannot join a running or full station", { isStudio = true }, function(w)
		local _, _ = boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea, cal = table.unpack(joinAll(w, 3))
		Game.sit(w, ann, station, 1)
		w:expect("a taken seat's prompt cannot be used", not Game.sit(w, bea, station, 1))
		w:expect("so Bea is not seated", not Game.seated(w, bea))
		Game.sit(w, bea, station, 2)
		w:expect("the match runs", Game.lastMatch(w, ann) ~= nil)
		w:expect("a late prompt press does nothing", not Game.sit(w, cal, station, 1))
		w:expect("Cal is not seated", not Game.seated(w, cal))
		local StationService = w.svc.StationService
		w:expect("the dev seat command also refuses", string.find(StationService.sitAt(station, 1, cal), "could not sit", 1, true) ~= nil)
		w:expect(
			"a player cannot sit at two stations",
			(function()
				local other = Game.station(w, "Checkers")
				Game.sit(w, ann, other, 1)
				return not Game.seated(w, cal) and other.Seat1.Occupant == nil
			end)()
		)
	end)

	scenario(t, "a player who is still loading cannot sit", { isStudio = true, latency = 4 }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = w:join("Ann")
		Game.sit(w, ann, station, 1)
		w:expect("not seated without a profile", not Game.seated(w, ann))
		w:expect("they were told to try again", w:lastEvent(ann, "Notice") ~= nil)
		w:advance(6)
		Game.sit(w, ann, station, 1)
		w:expect("seated once it loaded", Game.seated(w, ann))
	end)

	scenario(t, "leaving the seat before the match starts frees it", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.sit(w, ann, station, 1)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:expect("Ann stood up", not Game.seated(w, ann))
		w:expect("the seat's prompt is back", prompt(station, 1).Enabled)
		w:expectEqual("she was told", w:lastEvent(ann, "StationState").args[1].state, "none")
		Game.sit(w, bea, station, 1)
		w:expect("another player can take it", Game.seated(w, bea))
		w:expect("no match started", Game.lastMatch(w, bea) == nil)
	end)

	scenario(t, "leaving mid-match is a forfeit that pays the other player the forfeit win", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.seatPair(w, station, ann, bea)
		local Config = Game.config(w)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:expect("both stood up", not Game.seated(w, ann) and not Game.seated(w, bea))
		local annResult, beaResult = Game.lastResult(w, ann), Game.lastResult(w, bea)
		w:expect("both got a result", annResult ~= nil and beaResult ~= nil)
		w:expectEqual("the leaver gets nothing", annResult.tickets, 0)
		w:expectEqual("the other gets the forfeit win", beaResult.tickets, Config.Payouts.FourInRow.forfeitWin)
		w:expectEqual("her balance moved", Game.tickets(w, bea), 20 + Config.Payouts.FourInRow.forfeitWin)
		w:expectEqual("the leaver's did not", Game.tickets(w, ann), 20)
		w:expect("the station is free again", prompt(station, 1).Enabled and prompt(station, 2).Enabled)
		w:expect("InGame is cleared", ann:GetAttribute("InGame") == nil and bea:GetAttribute("InGame") == nil)
		-- Moves for the finished match are ignored.
		local before = #w.net.sent
		w:fire(bea, "MatchInput", Game.lastMatch(w, bea).matchId, { col = 1 })
		w:expectEqual("a stale move does nothing", #w.net.sent, before)
	end)

	scenario(t, "disconnecting mid-match forfeits it and the rest is paid", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.seatPair(w, station, ann, bea)
		Game.move(w, ann, { col = 3 })
		w:leave("Ann")
		w:advance(2)
		w:expectEqual("Bea was paid the forfeit win", Game.tickets(w, bea), 20 + Game.config(w).Payouts.FourInRow.forfeitWin)
		w:expect("she got a result", Game.lastResult(w, bea) ~= nil)
		w:expect("and the station reset", prompt(station, 2).Enabled)
		w:expect("the leaver's seat is not left occupied", station.Seat1.Occupant == nil)
		-- The station works again for two new players.
		local cal = Game.join(w, "Cal", { userId = 103 })
		Game.sit(w, cal, station, 1)
		w:expect("a new player can sit", Game.seated(w, cal))
	end)

	scenario(t, "dying while seated leaves the seat like any other leave", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.seatPair(w, station, ann, bea)
		ann.Character:FindFirstChildOfClass("Humanoid").Health = 0
		w:advance(w.players.respawnSeconds + 1)
		w:expect("the match ended", Game.lastResult(w, bea) ~= nil)
		w:expectEqual("Bea got the forfeit win", Game.tickets(w, bea), 20 + Game.config(w).Payouts.FourInRow.forfeitWin)
		w:expect("Ann got a new character and is not seated", ann.Character ~= nil and not Game.seated(w, ann))
	end)

	scenario(t, "a finished game pays the winner and nobody else", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.seatPair(w, station, ann, bea)
		Game.fourInRowWin(w, "Ann", "Bea", "Ann")
		local Config = Game.config(w)
		local annResult, beaResult = Game.lastResult(w, ann), Game.lastResult(w, bea)
		w:expectEqual("the winner's title", annResult.title, "You win!")
		w:expectEqual("the winner is paid the win", annResult.tickets, Config.Payouts.FourInRow.win)
		w:expectEqual("the loser's title", beaResult.title, "You lose")
		w:expectEqual("the loser is paid nothing", beaResult.tickets, 0)
		w:expectEqual("the winner's balance", Game.tickets(w, ann), 20 + Config.Payouts.FourInRow.win)
		w:expectEqual("the loser's balance", Game.tickets(w, bea), 20)
		w:expect("the seats are free", not Game.seated(w, ann) and not Game.seated(w, bea))
	end)

	scenario(t, "a turn that times out plays a random move, and two timeouts forfeit", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.seatPair(w, station, ann, bea)
		local Config = Game.config(w)
		local moves = #w:events(ann, "MatchState")
		w:advance(Config.BoardGames.TurnSeconds + 1)
		w:expect("the server made a move for the idle player", #w:events(ann, "MatchState") > moves)
		w:expect("the match goes on", Game.lastResult(w, ann) == nil)
		-- Ann is idle again; Bea has moved nothing either: the first player to reach the limit forfeits.
		w:advance((Config.BoardGames.TurnSeconds + 1) * 2)
		w:advance((Config.BoardGames.TurnSeconds + 1) * 2)
		w:expect("someone forfeited on timeouts", Game.lastResult(w, ann) ~= nil and Game.lastResult(w, bea) ~= nil)
	end)

	scenario(t, "a griefer sitting in a seat nobody assigned is thrown out", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann = joinAll(w, 1)[1]
		local humanoid = ann.Character:FindFirstChildOfClass("Humanoid")
		station.Seat1:Sit(humanoid) -- not through the prompt
		w:advance(3)
		w:expect("the seat is empty again", station.Seat1.Occupant == nil)
		w:expect("Ann is not seated", not Game.seated(w, ann))
		w:expect("no match, no result", Game.lastMatch(w, ann) == nil)
	end)

	scenario(t, "a lobby station starts after its countdown and shares it", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "MountainRacers")
		local Config = Game.config(w)
		local ann, bea = table.unpack(joinAll(w, 2))
		Game.sit(w, ann, station, 1)
		local first = w:lastEvent(ann, "StationState").args[1]
		w:expectEqual("waiting with a start time", first.state, "waiting")
		w:expect("the countdown has an end", first.startsAt ~= nil)
		w:advance(Config.LobbySeconds.MountainRacers - 4)
		Game.sit(w, bea, station, 3)
		local second = w:lastEvent(bea, "StationState").args[1]
		w:expectEqual("the second player sees the same end", second.startsAt, first.startsAt)
		w:expect("no match before the countdown ends", Game.lastMatch(w, ann) == nil)
		w:advance(4.5)
		local a, b = Game.lastMatch(w, ann), Game.lastMatch(w, bea)
		w:expect("the match starts for the seated players", a ~= nil and b ~= nil)
		w:expectEqual("with two racers", #a.names, 2)
		w:expectEqual("Bea is racer 2 (empty seats are skipped)", b.you, 2)
	end)

	scenario(t, "everyone leaving a lobby cancels its countdown", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "MountainRacers")
		local ann = joinAll(w, 1)[1]
		Game.sit(w, ann, station, 1)
		w:advance(3)
		w:fire(ann, "LeaveSeat")
		w:advance(20)
		w:expect("no match started for nobody", Game.lastMatch(w, ann) == nil)
		Game.sit(w, ann, station, 2)
		w:advance(5)
		w:expect("a fresh countdown starts from the new sit", Game.lastMatch(w, ann) == nil)
		w:advance(6)
		w:expect("and ends ten seconds after it", Game.lastMatch(w, ann) ~= nil)
	end)

	scenario(t, "a single-player cabinet starts at once and leaving ends it with nothing", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "Snake")
		local ann = joinAll(w, 1)[1]
		Game.sit(w, ann, station, 1)
		w:expect("the match started on sitting", Game.lastMatch(w, ann) ~= nil)
		w:expect("with a seed for the client", w:lastEvent(ann, "MatchState").args[2].seed ~= nil)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("a result arrived", result ~= nil)
		w:expectEqual("no fruit, no tickets", result.tickets, 0)
		w:expect("the player stood up", not Game.seated(w, ann))
	end)

	scenario(t, "Play Again seats the player at the cabinet they just left, if they are still next to it", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "Snake")
		local ann = joinAll(w, 1)[1]
		Game.sit(w, ann, station, 1)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		local before = #w:events(ann, "MatchStart")
		-- Too far away: refused (and forgotten).
		ann.Character.HumanoidRootPart.Position = station.Seat1.Position + roblox.Vector3.new(500, 0, 0)
		w:fire(ann, "PlayAgain")
		w:advance(0)
		w:expectEqual("not seated from far away", #w:events(ann, "MatchStart"), before)
		w:fire(ann, "PlayAgain")
		w:advance(0)
		w:expectEqual("the refusal is final", #w:events(ann, "MatchStart"), before)
		-- Next to the seat, right after a result, it works.
		Game.sit(w, ann, station, 1)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		ann.Character.HumanoidRootPart.Position = station.Seat1.Position + roblox.Vector3.new(2, 0, 0)
		w:fire(ann, "PlayAgain")
		w:advance(0)
		w:expect("seated again", Game.seated(w, ann))
		w:expect("with a new match", #w:events(ann, "MatchStart") > before)
		-- Too late is refused.
		w:fire(ann, "LeaveSeat")
		w:advance(Game.config(w).PlayAgain.Seconds + 1)
		local count = #w:events(ann, "MatchStart")
		w:fire(ann, "PlayAgain")
		w:advance(0)
		w:expectEqual("a stale Play Again is refused", #w:events(ann, "MatchStart"), count)
	end)

	scenario(t, "moves and inputs from outside the match are ignored", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea, cal = table.unpack(joinAll(w, 3))
		Game.seatPair(w, station, ann, bea)
		local id = Game.lastMatch(w, ann).matchId
		local sent = #w.net.sent
		w:fire(cal, "MatchInput", id, { col = 1 }) -- not seated
		w:fire(ann, "MatchInput", "wrong-match", { col = 1 })
		w:fire(ann, "MatchInput", id, "not a table")
		w:fire(bea, "MatchInput", id, { col = 1 }) -- not her turn
		w:fire(ann, "MatchInput", id, { col = 99 }) -- illegal column
		w:fire(ann, "MatchInput", id, { col = "1" })
		w:advance(0)
		w:expectEqual("no state was broadcast", #w.net.sent, sent)
		w:fire(ann, "MatchInput", id, { col = 4 })
		w:expect("a legal move is", #w.net.sent > sent)
		w:expectEqual(
			"the same player cannot move twice",
			(function()
				local n = #w.net.sent
				w:fire(ann, "MatchInput", id, { col = 4 })
				return #w.net.sent - n
			end)(),
			0
		)
	end)

	scenario(t, "a client cannot claim more Snake steps than real time allows", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "Snake")
		local ann = joinAll(w, 1)[1]
		Game.sit(w, ann, station, 1)
		Game.move(w, ann, { done = 100000, progress = 100000 })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the game ended", result ~= nil)
		w:expectEqual("a made-up score earns nothing", result.tickets, 0)
		w:expectEqual("the balance did not move", Game.tickets(w, ann), 20)
	end)
end
