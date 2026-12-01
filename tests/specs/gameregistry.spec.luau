-- The game registry and the SoloReplay base (card AR1): every game has one registry row that agrees with Config, every solo cabinet
-- has a payout entry and a server module on the shared base, and the base keeps the life cycle the five modules used to repeat.

local fs = require("@lune/fs")

local KINDS = { turn = true, solo = true, race = true, coop = true }
local PAYOUTS = { match = true, pooled = true, places = true, levels = true, waves = true, floors = true, trays = true }
local SOLO_MODULES = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "FizzFloat", "MoleMallet" }

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Registry = t.load("src/shared/GameRegistry.luau")
	local GamePayouts = t.load("src/server/GamePayouts.luau")
	local SoloReplay = t.load("src/server/SoloReplay.luau")

	t.test("the registry and Config.GameNames list the same games", function()
		local seen = {}
		for _, row in Registry.games do
			t.check(row.id .. ": listed once", not seen[row.id])
			seen[row.id] = true
			t.check(row.id .. ": has a name in Config.GameNames", Config.GameNames[row.id] ~= nil)
			t.equal(row.id .. ": the accessor returns the Config name", Registry.name(row.id), Config.GameNames[row.id])
			t.check(row.id .. ": has a known kind", KINDS[row.kind] == true)
			t.check(row.id .. ": has a known payout kind", PAYOUTS[row.payout] == true)
			t.equal(row.id .. ": get returns the row", Registry.get(row.id), row)
		end
		for id in Config.GameNames do
			t.check(id .. ": has a registry row", seen[id] == true)
		end
		t.equal("an id that is not a game has no row", Registry.get("NotAGame"), nil)
	end)

	t.test("each row agrees with the seats and the payout rows in Config", function()
		for _, row in Registry.games do
			local seats = Registry.seats(row.id)
			t.equal(row.id .. ": seats come from Config.SeatsRequired", seats, Config.SeatsRequired[row.id])
			if row.kind == "solo" then
				t.equal(row.id .. ": a solo cabinet seats 1", seats, 1)
			elseif row.kind == "turn" or row.kind == "coop" then
				t.equal(row.id .. ": a two-player game seats 2", seats, 2)
			else
				t.check(row.id .. ": a race seats 2 to 4 or a solo practice", seats >= 1 and seats <= 4)
			end
			local pay = Config.Payouts[row.id]
			t.check(row.id .. ": has a Config.Payouts row", type(pay) == "table")
			if row.payout == "match" then
				t.check(row.id .. ": a win pays", type(pay.win) == "number" and pay.win > 0)
				t.check(row.id .. ": a forfeit win is set", type(pay.forfeitWin) == "number")
			elseif row.payout == "pooled" then
				t.check(row.id .. ": has a share of the arcade pool", Config.Payouts.ArcadePool.Share[row.id] ~= nil)
			elseif row.payout == "places" then
				t.check(row.id .. ": pays by place", type(pay.places) == "table")
			elseif row.payout == "levels" then
				t.check(row.id .. ": pays by level", type(pay.perLevel) == "number")
			elseif row.payout == "trays" then
				t.check(row.id .. ": pays by tray", type(pay.perTray) == "number")
			elseif row.payout == "waves" then
				t.check(row.id .. ": pays by wave", type(pay.perWave) == "number" and type(pay.maxTickets) == "number")
			end
			-- The kind and the payout agree: only solo cabinets draw from the pool.
			t.equal(row.id .. ": pooled means solo", row.payout == "pooled", row.kind == "solo")
		end
	end)

	t.test("every pooled game has a payout entry that calls a real TicketService method", function()
		local ticketSource = fs.readFile("src/server/TicketService.luau")
		for _, row in Registry.games do
			t.equal(row.id .. ": a payout entry exists exactly for the pooled games", GamePayouts.solo[row.id] ~= nil, row.payout == "pooled")
		end
		for id in GamePayouts.solo do
			t.check(id .. ": the entry belongs to a registered game", Registry.get(id) ~= nil)
		end
		local calls = {}
		local tickets = setmetatable({}, {
			__index = function(_, method)
				return function(_, score)
					table.insert(calls, { method = method, score = score })
					return { tickets = 7, note = "n", done = true, half = false }
				end
			end,
		})
		local results = {
			Snake = { fruit = 12 },
			SnackDrop = { score = 30, caught = 9, stuns = 1 },
			BasketToss = { score = 14, baskets = 7, shots = 12 },
			RunEscape = { score = 55, counts = { 1, 2, 3, 4 }, points = 40, bonus = 15, escaped = true },
			FizzFloat = { score = 21, landed = 3, launches = 6, idle = false },
			MoleMallet = { score = 31, moles = 28, golds = 1, cats = 2, taps = 40, bestCombo = 9, idle = false },
		}
		local scoreOf = { Snake = 12, SnackDrop = 30, BasketToss = 14, RunEscape = 55, FizzFloat = 21, MoleMallet = 31 }
		for id, result in results do
			calls = {}
			local outcome, score, message = GamePayouts.solo[id]({}, result, tickets)
			t.equal(id .. ": the outcome is done", outcome, "done")
			t.equal(id .. ": the board records the server's score", score, scoreOf[id])
			t.equal(id .. ": one payout call", #calls, 1)
			t.equal(id .. ": the payout is for the server's score", calls[1].score, scoreOf[id])
			t.check(id .. ": the method exists in TicketService", ticketSource:find("TicketService." .. calls[1].method, 1, true) ~= nil)
			t.equal(id .. ": the card shows the tickets", message.tickets, 7)
			t.check(id .. ": the card has a title and a detail", type(message.title) == "string" and type(message.detail) == "string")
			t.equal(id .. ": Play Again is offered", message.replay, true)
			-- The Fizz Float card never carried the pool flags (its results card has no "done" or "half" line).
			t.equal(id .. ": the pool flags are passed on", message.done, if id == "FizzFloat" then nil else true)
			t.equal(id .. ": the half-rate flag is passed on", message.half, if id == "FizzFloat" then nil else false)
		end
		-- A Fizz Float round with no accepted input pays nothing and is no finished match.
		calls = {}
		local outcome, score, message = GamePayouts.solo.FizzFloat({}, { score = 0, landed = 0, launches = 6, idle = true }, tickets)
		t.equal("an idle Fizz Float round pays nothing", #calls, 0)
		t.equal("an idle round is not done", outcome, "idle")
		t.equal("an idle round records no score", score, nil)
		t.equal("an idle round shows 0 tickets", message.tickets, 0)
	end)

	t.test("StationService pays through the registry, not through a branch for each solo game", function()
		local source = fs.readFile("src/server/StationService.luau")
		t.check("it reads the registry", source:find("GameRegistry.get(gameType)", 1, true) ~= nil)
		t.check("it calls the payout entries", source:find("GamePayouts.solo[gameType]", 1, true) ~= nil)
		for _, id in SOLO_MODULES do
			t.check(id .. ": no payout branch by name", source:find('gameType == "' .. id .. '" then', 1, true) == nil)
		end
	end)

	t.test("the five solo server modules extend the SoloReplay base", function()
		for _, id in SOLO_MODULES do
			local source = fs.readFile("src/server/Games/" .. id .. ".luau")
			t.check(id .. ": extends the base", source:find("SoloReplay.extend()", 1, true) ~= nil)
			t.check(id .. ": starts from the base's init", source:find("SoloReplay.init(", 1, true) ~= nil)
			t.check(id .. ": reports its result through result()", source:find(id .. ":result()", 1, true) ~= nil)
			t.check(id .. ": no longer repeats finish", source:find(id .. ":finish()", 1, true) == nil)
			t.check(id .. ": no longer repeats leave", source:find(id .. ":leave(", 1, true) == nil)
			local module = t.load("src/server/Games/" .. id .. ".luau")
			-- Each game says what to send and how long to wait before the base ends a run the client never closes.
			if id ~= "Snake" then
				local game = module.new({ seed = 3, send = function() end, finish = function() end })
				game.startAt = t.clock.now
				local message, backstop = game:plan()
				t.check(id .. ": plan sends a table", type(message) == "table" and message.startAt == game.startAt)
				t.check(id .. ": plan sets a backstop longer than the round", type(backstop) == "number" and backstop > 20)
			end
			for _, method in { "new", "start", "input", "leave", "destroy", "finish" } do
				t.check(id .. ": has " .. method, type(module[method]) == "function")
			end
		end
	end)

	t.test("the base runs one life cycle for every game on it", function()
		local Game = SoloReplay.extend()
		Game.intro = 4
		function Game.new(ctx: any)
			local self = SoloReplay.init(setmetatable({}, Game), ctx)
			self.accepted = {}
			return self
		end
		function Game:plan()
			return { startAt = self.startAt }, 30
		end
		function Game:accept(payload: any)
			table.insert(self.accepted, payload.value)
		end
		function Game:result()
			return { accepted = #self.accepted }
		end
		local function make()
			local sent, finished = {}, {}
			local game = Game.new({
				send = function(to, message)
					table.insert(sent, { to = to, message = message })
				end,
				finish = function(result)
					table.insert(finished, result)
				end,
			})
			return game, sent, finished
		end

		local game, sent, finished = make()
		t.equal("a new game is alive", game.alive, true)
		game:start()
		t.equal("start sends one message to the seat", #sent, 1)
		t.equal("the message goes to the player's seat", sent[1].to, nil)
		t.equal("startAt is the server time plus the intro", sent[1].message.startAt, t.clock.now + 4)
		game:input(1, { value = 1 })
		game:input(1, "junk")
		game:input(1, { value = 2 })
		t.equal("input is read while the run is alive, and junk is dropped", #game.accepted, 2)
		t.equal("nothing finished yet", #finished, 0)
		game:input(1, { done = true })
		t.equal("done finishes the run once", #finished, 1)
		t.equal("the result is the game's own", finished[1].accepted, 2)
		game:input(1, { value = 3 })
		game:finish()
		game:leave(1)
		t.equal("a late message, finish and leave change nothing", #finished, 1)
		t.equal("a closed run does not read input", #game.accepted, 2)

		local forfeit, _, forfeited = make()
		forfeit:input(1, { forfeit = true })
		t.equal("a forfeit finishes the run", #forfeited, 1)

		local left, _, leftResults = make()
		left:leave(1)
		t.equal("leave finishes the run", #leftResults, 1)

		local destroyed, _, destroyedResults = make()
		destroyed:destroy()
		destroyed:finish()
		destroyed:input(1, { done = true })
		t.equal("a destroyed game never finishes", #destroyedResults, 0)
	end)
end
