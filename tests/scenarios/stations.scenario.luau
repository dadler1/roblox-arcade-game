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

	-- "Play again together" (R-0082, docs/cards/play-with-friends.md criteria 4 to 11) ------------------------------------------

	-- The PlayTogether messages the server sent a player, as a list of states.
	local function voteStates(w, player): { string }
		local out = {}
		for _, event in w:events(player, "PlayTogether") do
			table.insert(out, event.args[1].state)
		end
		return out
	end
	local function lastVote(w, player): string?
		local event = w:lastEvent(player, "PlayTogether")
		return event and event.args[1].state
	end
	local function logged(w, name: string): { any }
		local out = {}
		for _, entry in w:require("src/server/Analytics.luau").recent() do
			if entry.kind == "custom" and entry.args.name == name then
				table.insert(out, entry)
			end
		end
		return out
	end
	-- The fake world does not move a character when it sits or stands: put each player next to the seat they used.
	local function standNear(station, ann, bea)
		ann.Character.HumanoidRootPart.Position = station.Seat1.Position + roblox.Vector3.new(0, 0, 3)
		bea.Character.HumanoidRootPart.Position = station.Seat2.Position + roblox.Vector3.new(0, 0, 3)
	end
	-- Seats Ann and Bea at a Four in a Row table and plays it to a win for Ann. The vote is open when this returns.
	local function finishedPair(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea, cal = table.unpack(joinAll(w, 3))
		standNear(station, ann, bea)
		Game.seatPair(w, station, ann, bea)
		Game.fourInRowWin(w, "Ann", "Bea", "Ann")
		return station, ann, bea, cal
	end

	scenario(t, "a finished two-human match offers Play again together on both cards", { isStudio = true }, function(w)
		boot(w)
		local _, ann, bea = finishedPair(w)
		local a, b = Game.lastResult(w, ann), Game.lastResult(w, bea)
		w:expect("Ann's card offers it with Bea as the partner", a.together ~= nil and a.together.name == "Bea" and a.together.userId == 102)
		w:expect("Bea's card offers it with Ann", b.together ~= nil and b.together.name == "Ann" and b.together.userId == 101)
		w:expect("it is not a solo Play Again", a.replay == nil and b.replay == nil)
		w:expect("nothing was sent before anyone voted", lastVote(w, ann) == nil and lastVote(w, bea) == nil)
	end)

	scenario(t, "Play again together is not offered after a forfeit or a solo cabinet", { isStudio = true }, function(w)
		boot(w)
		local station = Game.station(w, "FourInRow")
		local ann, bea, cal = table.unpack(joinAll(w, 3))
		Game.seatPair(w, station, ann, bea)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:expect("a forfeit: the leaver's card does not offer it", Game.lastResult(w, ann).together == nil)
		w:expect("a forfeit: the winner's card does not offer it", Game.lastResult(w, bea).together == nil)
		w:fire(bea, "PlayTogether", true)
		w:advance(0)
		w:expect("a yes with no vote gets no answer", lastVote(w, bea) == nil)
		local snake = Game.station(w, "Snake")
		Game.sit(w, cal, snake, 1)
		w:fire(cal, "LeaveSeat")
		w:advance(0)
		w:expect("a solo cabinet does not offer it", Game.lastResult(w, cal).together == nil)
	end)

	scenario(t, "both yes seats the pair in the same seats and starts a new match", { isStudio = true }, function(w)
		boot(w)
		local station, ann, bea, cal = finishedPair(w)
		local firstId = Game.lastMatch(w, ann).matchId
		w:fire(bea, "PlayTogether", true)
		w:advance(0)
		w:expectEqual("Bea waits", lastVote(w, bea), "waiting")
		w:expectEqual("Ann sees her partner ready", lastVote(w, ann), "partnerReady")
		w:expect("nobody is seated on one yes", not Game.seated(w, ann) and not Game.seated(w, bea))
		w:fire(ann, "PlayTogether", true)
		w:advance(0)
		w:expect("both are seated", Game.seated(w, ann) and Game.seated(w, bea))
		w:expect("Ann is in seat 1 again", station.Seat1.Occupant == ann.Character:FindFirstChildOfClass("Humanoid"))
		w:expect("Bea is in seat 2 again", station.Seat2.Occupant == bea.Character:FindFirstChildOfClass("Humanoid"))
		local a, b = Game.lastMatch(w, ann), Game.lastMatch(w, bea)
		w:expect("a new match started", a.matchId ~= firstId and a.matchId == b.matchId)
		w:expect("in the same match order", a.you == 1 and b.you == 2)
		w:expectEqual("both cards are told to start", lastVote(w, ann), "start")
		w:expectEqual("Bea's too", lastVote(w, bea), "start")
		w:expect("Cal was never seated", not Game.seated(w, cal))
		w:expectEqual("one accepted log for each player", #logged(w, "PlayTogether"), 2)
		w:expectEqual("logged as accepted", logged(w, "PlayTogether")[1].args.fields.CustomField02, "accepted")
		-- A late yes after the start does nothing.
		local sent = #w.net.sent
		w:fire(ann, "PlayTogether", true)
		w:advance(0)
		w:expectEqual("a yes after the start is ignored", #w.net.sent, sent)
	end)

	scenario(t, "every way out of the vote falls back to Done on both cards and seats nobody", { isStudio = true }, function(w)
		local Config = select(2, boot(w))
		-- one case per end path; each builds its own table and pair
		local cases = {
			{
				"a no",
				function(_, ann)
					w:fire(ann, "PlayTogether", false)
				end,
				"declined",
			},
			{
				"a no after the partner said yes",
				function(_, ann, bea)
					w:fire(bea, "PlayTogether", true)
					w:advance(0)
					w:fire(ann, "PlayTogether", false)
				end,
				"declined",
			},
			{
				"walking past MaxDistance",
				function(station, ann)
					ann.Character.HumanoidRootPart.Position = station.Seat1.Position + roblox.Vector3.new(Config.PlayTogether.MaxDistance + 5, 0, 0)
					w:advance(Config.PlayTogether.CheckSeconds + 0.1)
				end,
				"left",
			},
			{
				"sitting at another station",
				function(_, ann)
					Game.sit(w, ann, Game.station(w, "Checkers"), 1)
				end,
				"taken",
			},
			{
				"a third player taking a seat",
				function(station, _, _, cal)
					Game.sit(w, cal, station, 1)
				end,
				"taken",
			},
			{
				"the window ending after one yes",
				function(_, _, bea)
					w:fire(bea, "PlayTogether", true)
					w:advance(Config.PlayTogether.Seconds + 1)
				end,
				"timeout",
			},
		}
		for n, case in cases do
			local label = case[1]
			local station = Game.station(w, "FourInRow")
			local ann = Game.join(w, "A" .. n, { userId = 1000 + n * 10 })
			local bea = Game.join(w, "B" .. n, { userId = 1001 + n * 10 })
			local cal = Game.join(w, "C" .. n, { userId = 1002 + n * 10 })
			standNear(station, ann, bea)
			Game.seatPair(w, station, ann, bea)
			Game.fourInRowWin(w, "A" .. n, "B" .. n, "A" .. n)
			local before = #logged(w, "PlayTogether")
			case[2](station, ann, bea, cal)
			w:advance(0)
			w:expectEqual(label .. ": Ann's card shows Done", lastVote(w, ann), "ended")
			w:expectEqual(label .. ": Bea's card shows Done", lastVote(w, bea), "ended")
			w:expect(label .. ": Bea is not seated", not Game.seated(w, bea))
			w:expect(label .. ": nobody is at the table but a newcomer", station.Seat2.Occupant == nil)
			local logs = logged(w, "PlayTogether")
			w:expectEqual(label .. ": logged once for each player", #logs - before, 2)
			w:expectEqual(label .. ": logged as " .. case[3], logs[#logs].args.fields.CustomField02, case[3])
			-- A yes after the end does nothing.
			w:fire(ann, "PlayTogether", true)
			w:fire(bea, "PlayTogether", true)
			w:advance(0)
			w:expect(label .. ": a yes after the end seats nobody", not Game.seated(w, bea) and station.Seat2.Occupant == nil)
		end
	end)

	scenario(t, "a player who leaves the game ends the vote for the partner", { isStudio = true }, function(w)
		boot(w)
		local station, ann, bea = finishedPair(w)
		w:fire(bea, "PlayTogether", true)
		w:advance(0)
		Game.leave(w, "Ann", 0)
		w:advance(0)
		w:expectEqual("Bea's card shows Done", lastVote(w, bea), "ended")
		w:expect("Bea is not seated", not Game.seated(w, bea) and station.Seat2.Occupant == nil)
	end)

	scenario(t, "PlayTogether rejects non-boolean, stranger, flood", { isStudio = true }, function(w)
		local Config = select(2, boot(w))
		local _, ann, bea, cal = finishedPair(w)
		for _, bad in { "yes", 1, { true }, nil } do
			w:fire(ann, "PlayTogether", bad)
		end
		w:advance(0)
		w:expect("a non-boolean is ignored", lastVote(w, ann) == nil and lastVote(w, bea) == nil)
		w:fire(cal, "PlayTogether", true)
		w:fire(cal, "PlayTogether", false)
		w:advance(0)
		w:expect("a stranger's vote is ignored (no answer to anyone)", lastVote(w, cal) == nil and lastVote(w, ann) == nil)
		-- A flood of yes from one player: one answer, and nothing past MaxVotes.
		for _ = 1, 50 do
			w:fire(bea, "PlayTogether", true)
		end
		w:advance(0)
		w:expectEqual("a spam of yes answers once", #voteStates(w, bea), 1)
		w:expectEqual("and tells the partner once", #voteStates(w, ann), 1)
		w:expect("a spam of yes seats nobody", not Game.seated(w, ann) and not Game.seated(w, bea))
		w:expect("MaxVotes is a small number", Config.PlayTogether.MaxVotes >= 1 and Config.PlayTogether.MaxVotes <= 10)
		w:fire(ann, "PlayTogether", true)
		w:advance(0)
		w:expect("the partner's yes still starts the match", Game.seated(w, ann) and Game.seated(w, bea))
	end)

	scenario(t, "a no after many yes taps still ends the vote and seats nobody", { isStudio = true }, function(w)
		local Config = select(2, boot(w))
		local station, ann, bea = finishedPair(w)
		for _ = 1, Config.PlayTogether.MaxVotes do
			w:fire(bea, "PlayTogether", true)
		end
		w:advance(0)
		w:fire(bea, "PlayTogether", false) -- Bea closes her card
		w:advance(0)
		w:fire(ann, "PlayTogether", true)
		w:advance(0)
		w:expectEqual("Bea's card shows Done", lastVote(w, bea), "ended")
		w:expectEqual("Ann's card shows Done", lastVote(w, ann), "ended")
		w:expect("nobody is seated", not Game.seated(w, ann) and not Game.seated(w, bea))
		w:expect("the table is empty", station.Seat1.Occupant == nil and station.Seat2.Occupant == nil)
		w:expectEqual("logged as declined", logged(w, "PlayTogether")[1].args.fields.CustomField02, "declined")
	end)

	scenario(t, "if one of the pair cannot sit, the other is stood up and both cards show Done (D6)", { isStudio = true }, function(w)
		boot(w)
		local station, ann, bea = finishedPair(w)
		local firstId = Game.lastMatch(w, ann).matchId
		local starts = #w:events(ann, "MatchStart")
		-- Bea sits on a bench near the table: not a station seat, so the vote still lets her vote, but sit() refuses her.
		local bench = w.instances.new("Seat")
		bench.Name = "Bench"
		bench.Position = station.Seat2.Position + roblox.Vector3.new(0, 0, 4)
		bench.Parent = w.workspace
		bench:Sit(bea.Character:FindFirstChildOfClass("Humanoid"))
		w:advance(0)
		local before = #logged(w, "SeatWaited")
		w:fire(bea, "PlayTogether", true)
		w:fire(ann, "PlayTogether", true)
		w:advance(0)
		w:expect("Ann is not left seated", not Game.seated(w, ann) and station.Seat1.Occupant == nil)
		w:expect("Bea is not seated at the table (she stays on the bench)", station.Seat2.Occupant == nil and bea:GetAttribute("InGame") == nil)
		w:expectEqual("no match started after only the first seat", #w:events(ann, "MatchStart"), starts)
		w:expectEqual("the last match is still the old one", Game.lastMatch(w, ann).matchId, firstId)
		w:expectEqual("Ann's card shows Done", lastVote(w, ann), "ended")
		w:expectEqual("Bea's card shows Done", lastVote(w, bea), "ended")
		local logs = logged(w, "PlayTogether")
		w:expectEqual("logged as taken", logs[#logs].args.fields.CustomField02, "taken")
		w:expectEqual("no SeatWaited gaveUp for the rollback", #logged(w, "SeatWaited") - before, 0)
		w:advance(30)
		w:expectEqual("no match starts later either", #w:events(ann, "MatchStart"), starts)
	end)

	scenario(t, "a bot match and a practice round pass their flags and get no offer", { isStudio = true }, function(w)
		boot(w)
		local SeatRules = w:require("src/server/SeatRules.luau")
		local seen = {}
		local original = SeatRules.playTogetherOffered
		SeatRules.playTogetherOffered = function(m)
			seen[m.gameType] = m
			return original(m)
		end
		local ann, bea = table.unpack(joinAll(w, 2))
		-- the Studio bot fills seat 2 of a Four in a Row table; Ann then leaves
		local board = Game.station(w, "FourInRow")
		Game.sit(w, ann, board, 1)
		local said = w.svc.StationService.seatBot(ann)
		w:expect("the bot sat (" .. said .. ")", string.find(said, "bot seated", 1, true) ~= nil)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:expect("the bot match reached the rule", seen.FourInRow ~= nil and seen.FourInRow.botMatch == true)
		w:expect("Ann's card has no offer", Game.lastResult(w, ann).together == nil)
		-- a lone player at a co-op game starts practice now ("Play with bot"), then leaves
		local tower = Game.station(w, "TowerStack")
		Game.sit(w, bea, tower, 1)
		w:fire(bea, "PlayAgain", w:require("src/shared/Net.luau").PracticeNow)
		w:advance(0)
		w:expect("the practice round started", Game.lastMatch(w, bea) ~= nil)
		w:fire(bea, "LeaveSeat")
		w:advance(0)
		w:expect("the practice round reached the rule", seen.TowerStack ~= nil and seen.TowerStack.practice == true)
		w:expect("Bea's card has no offer", Game.lastResult(w, bea) ~= nil and Game.lastResult(w, bea).together == nil)
		w:expect("and no vote opened", lastVote(w, ann) == nil and lastVote(w, bea) == nil)
	end)

	scenario(t, "a rematch together pays through recordPair: three full, then half", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local _, ann, bea = finishedPair(w)
		local win = Config.Payouts.FourInRow.win
		local paid = { Game.lastResult(w, ann).tickets }
		for _ = 1, 3 do
			w:fire(ann, "PlayTogether", true)
			w:fire(bea, "PlayTogether", true)
			w:advance(0)
			w:expect("seated again", Game.seated(w, ann) and Game.seated(w, bea))
			Game.fourInRowWin(w, "Ann", "Bea", "Ann")
			table.insert(paid, Game.lastResult(w, ann).tickets)
		end
		w:expectEqual("match 1 pays the win", paid[1], win)
		w:expectEqual("match 2 pays the win", paid[2], win)
		w:expectEqual("match 3 pays the win", paid[3], win)
		w:expectEqual("match 4 pays half (recordPair)", paid[4], math.floor(win * 0.5))
		w:expectEqual("the balance is the sum, nothing extra", Game.tickets(w, ann), 20 + paid[1] + paid[2] + paid[3] + paid[4])
		w:expectEqual("the loser got nothing for voting", Game.tickets(w, bea), 20)
	end)

	scenario(t, "a join with the invite tag logs JoinedFromInvite", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local ann = joinAll(w, 1)[1]
		w:expect("a plain join logs nothing", #logged(w, "JoinedFromInvite") == 0)
		w:expect("the join data read raised nothing", #w.scheduler.errors == 0)
		local StationService = w.svc.StationService
		StationService.noteJoin(ann, { LaunchData = Config.Invite.LaunchData })
		StationService.noteJoin(ann, { LaunchData = "something else" })
		StationService.noteJoin(ann, nil)
		local logs = logged(w, "JoinedFromInvite")
		w:expectEqual("one JoinedFromInvite", #logs, 1)
		local fields = logs[1].args.fields
		local text = ""
		for _, v in fields do
			text ..= tostring(v) .. " "
		end
		w:expect("no user id in its fields", not text:find(tostring(ann.UserId), 1, true))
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
