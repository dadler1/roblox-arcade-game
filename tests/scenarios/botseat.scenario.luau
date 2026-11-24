--!nonstrict
-- LB1: the Studio-only bot seat. DevCommands "botseat" fills the empty seat of the Checkers, Four in a Row or Mancala
-- table the player sits at; StationService starts the match as usual and TurnGame plays the bot's turns. Proved here:
-- the bot takes a turn, every move it makes is a legal move of the rules module (checked against the board before
-- the move), whole matches finish without a timeout, the bot is never paid and never touches DataService, and a leave
-- or a forfeit still ends the match cleanly and frees the seat. Outside Studio the seat is refused.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("stations", "devcommands", "botseat")

	local SERVICES = { "Analytics", "DataService", "StationService", "BoardService", "QuestService" }

	local function boot(w)
		Game.start(w, SERVICES)
		-- Every ticket change goes through DataService.addTickets: record who it was for.
		local paid = {}
		local DataService = w.svc.DataService
		local real = DataService.addTickets
		DataService.addTickets = function(player, ...)
			table.insert(paid, player.Name)
			return real(player, ...)
		end
		return Game.config(w), paid
	end

	local function copy(list)
		return table.clone(list)
	end

	local function fingerprint(view)
		return table.concat(view.cells or view.board or view.pits, ",")
	end

	-- Per game: the rules module, the state the rules read from a broadcast, the human's next payload and a check that the
	-- move the broadcast shows (its `last`) is in the legal list of the state before it. `prev` is a copy taken before the bot moved.
	local GAMES = {
		FourInRow = {
			path = "src/shared/Rules/FourInRow.luau",
			state = function(view, turn)
				return { cells = copy(view.cells), turn = turn }
			end,
			human = function(Rules, state)
				local legal = Rules.legal(state)
				return { col = legal[#legal] }
			end,
			isLegal = function(Rules, prev, view)
				local col = (view.last - 1) % Rules.Columns + 1
				local landed = 0
				for i = 1, #view.cells do
					if view.cells[i] ~= prev.cells[i] then
						landed += 1
						if view.cells[i] ~= prev.turn then
							return false
						end
					end
				end
				return landed == 1 and table.find(Rules.legal(prev), col) ~= nil
			end,
			decided = function(view)
				return view.line ~= nil
			end,
		},
		Checkers = {
			path = "src/shared/Rules/Checkers.luau",
			state = function(view, turn)
				return { board = copy(view.board), turn = turn, lock = view.lock }
			end,
			human = function(Rules, state)
				if #Rules.legal(state) == 0 then
					return { endTurn = true }
				end
				local m = Rules.legal(state)[1]
				return { from = m.from, to = m.to }
			end,
			isLegal = function(Rules, prev, view)
				for _, m in Rules.legal(prev) do
					if view.last and m.from == view.last.from and m.to == view.last.to then
						return true
					end
				end
				return false
			end,
			decided = function()
				return false
			end,
		},
		Mancala = {
			path = "src/shared/Rules/Mancala.luau",
			state = function(view, turn)
				return { pits = copy(view.pits), turn = turn }
			end,
			human = function(Rules, state)
				return { pit = Rules.legal(state)[1] }
			end,
			isLegal = function(Rules, prev, view)
				return table.find(Rules.legal(prev), view.last) ~= nil
			end,
			decided = function(view)
				return view.ended == true
			end,
		},
	}

	local function latest(w, ann)
		return w:lastEvent(ann, "MatchState").args[2]
	end

	for _, gameType in { "FourInRow", "Checkers", "Mancala" } do
		local spec = GAMES[gameType]
		scenario(t, ("%s: the bot plays a whole match with legal moves only and is never paid"):format(gameType), { isStudio = true }, function(w)
			local Config, paid = boot(w)
			local Rules = w:require(spec.path)
			local dev = w:require("src/server/DevCommands.luau")
			local station = Game.station(w, gameType)
			local ann = Game.join(w, "Ann", { userId = 101 })
			local before = Game.tickets(w, ann)
			w:expect("Ann sits", Game.sit(w, ann, station, 1))
			w:expect("no match with one player", Game.lastMatch(w, ann) == nil)
			-- The command goes through the real hook.
			local answer = dev.run("botseat", w:player(ann))
			w:expect("the command answers with the seat (" .. tostring(answer) .. ")", string.find(answer, "bot seated at", 1, true) ~= nil)
			local start = Game.lastMatch(w, ann)
			w:expect("the match started through StationService", start ~= nil and start.gameType == gameType)
			w:expectEqual("Ann is match seat 1", start.you, 1)
			w:expectEqual("the bot is named for seat 2", start.names[2], Config.DevBot.Name)
			w:expect("every prompt is off while the match runs", not station.Seat1.SitPrompt.Enabled and not station.Seat2.SitPrompt.Enabled)
			w:expect("the bot has no seat in the world", station.Seat2.Occupant == nil)

			local botMoves, steps = 0, 0
			while Game.lastResult(w, ann) == nil and steps < 1500 do
				steps += 1
				local data = latest(w, ann)
				if spec.decided(data.view) then
					w:advance(4) -- the last move plays out before the result
				elseif data.turn == 1 then
					Game.move(w, ann, spec.human(Rules, spec.state(data.view, 1)))
					w:advance(0.05)
				else
					local prev = spec.state(data.view, data.turn)
					local was = fingerprint(data.view)
					w:advance(Config.DevBot.MoveSeconds + 0.2)
					local after = latest(w, ann)
					if fingerprint(after.view) == was then
						w:expect("the bot moved within its delay (turn " .. steps .. ")", false)
						break
					end
					botMoves += 1
					if not spec.isLegal(Rules, prev, after.view) then
						w:expect("a bot move was legal (move " .. botMoves .. ")", false)
						break
					end
				end
			end
			w:advance(4)
			local result = Game.lastResult(w, ann)
			w:expect("the match finished (" .. steps .. " steps)", result ~= nil)
			w:expect("the bot took turns (" .. botMoves .. ")", botMoves >= 1)
			w:expect(
				"it ended on a result, not a timeout forfeit",
				result ~= nil and result.title ~= "You forfeited" and not string.find(result.detail or "", "forfeit", 1, true)
			)
			w:expect("no timeout was counted for either seat", latest(w, ann).timeouts[1] == 0 and latest(w, ann).timeouts[2] == 0)
			for _, name in paid do
				w:expectEqual("every ticket change was for Ann", name, "Ann")
			end
			w:expect("Ann got the normal board payout or nothing", Game.tickets(w, ann) >= before)
			w:expect("Ann is back on her feet", not Game.seated(w, ann))
			w:expect("the seats are free again", station.Seat1.SitPrompt.Enabled and station.Seat2.SitPrompt.Enabled)
		end)
	end

	scenario(t, "leaving or forfeiting ends the match with the bot cleanly and frees the seat", { isStudio = true }, function(w)
		local Config, paid = boot(w)
		local dev = w:require("src/server/DevCommands.luau")
		local station = Game.station(w, "FourInRow")
		local ann, bea = table.unpack({ Game.join(w, "Ann", { userId = 101 }), Game.join(w, "Bea", { userId = 102 }) })
		local before = Game.tickets(w, ann)
		Game.sit(w, ann, station, 1)
		dev.run("botseat", w:player(ann))
		w:advance(1)
		w:fire(ann, "LeaveSeat")
		w:advance(0)
		w:expect("Ann stands up", not Game.seated(w, ann))
		local result = Game.lastResult(w, ann)
		w:expect("Ann was told the match is over", result ~= nil)
		w:expectEqual("as a forfeit", result.title, "You forfeited")
		w:expectEqual("that pays nothing", Game.tickets(w, ann), before)
		w:expectEqual("and no ticket change happened for anyone", #paid, 0)
		w:expect("both prompts are on", station.Seat1.SitPrompt.Enabled and station.Seat2.SitPrompt.Enabled)
		-- The bot is gone: no stray move after the match, and the next sitter waits for a human as usual.
		w:clearEvents()
		w:advance(Config.DevBot.MoveSeconds * 5)
		w:expectNoEvent(ann, "MatchState", {}, "the bot makes no move after the match")
		w:expect("Bea sits", Game.sit(w, bea, station, 2))
		w:expect("Bea waits for a human (the bot seat was freed)", Game.lastMatch(w, bea) == nil)
		w:expectEqual("she is told to wait", w:lastEvent(bea, "StationState").args[1].state, "waiting")
		Game.leave(w, "Bea")

		-- A forfeit from the match screen ends it the same way.
		local cal = Game.join(w, "Cal", { userId = 103 })
		Game.sit(w, cal, station, 1)
		w:expect("the bot seats beside Cal", string.find(dev.run("botseat", w:player(cal)), "bot seated", 1, true) ~= nil)
		w:advance(0.1)
		Game.move(w, cal, { forfeit = true })
		w:advance(0)
		local calResult = Game.lastResult(w, cal)
		w:expect("Cal was told", calResult ~= nil)
		w:expectEqual("he forfeited", calResult.title, "You forfeited")
		w:expect("Cal is free", not Game.seated(w, cal))
		w:expectEqual("still no ticket change for anyone", #paid, 0)
	end)

	scenario(t, "the bot seat refuses what it cannot do", { isStudio = true }, function(w)
		boot(w)
		local dev = w:require("src/server/DevCommands.luau")
		local ann = Game.join(w, "Ann", { userId = 101 })
		w:expectEqual("not seated", dev.run("botseat", w:player(ann)), "sit at a board game first")
		local snake = Game.station(w, "Snake")
		Game.sit(w, ann, snake, 1)
		w:expectEqual("a one-seat cabinet has no bot", dev.run("botseat", w:player(ann)), "no bot for Snake")
		Game.leave(w, "Ann")

		local bea, cal = Game.join(w, "Bea", { userId = 102 }), Game.join(w, "Cal", { userId = 103 })
		local table1 = Game.station(w, "Checkers")
		Game.seatPair(w, table1, bea, cal)
		w:expectEqual("a running match keeps both humans", dev.run("botseat", w:player(bea)), "a match is already running here")
		w:expectEqual("with no bot name in it", Game.lastMatch(w, bea).names[2], "Cal")
	end)

	scenario(t, "outside Studio the bot seat is refused and no match starts", { isStudio = false }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 101 })
		local station = Game.station(w, "Mancala")
		Game.sit(w, ann, station, 1)
		w:expectEqual("the service refuses", w.svc.StationService.seatBot(w:player(ann)), "bot seats run in Studio only")
		w:advance(2)
		w:expect("no match started", Game.lastMatch(w, ann) == nil)
	end)
end
