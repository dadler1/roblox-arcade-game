--!nonstrict
-- This game's adapter for the L2 scenario kit (tools/rbxtest/lune): starts the real services in the
-- same order as Main.server, builds the minimum world objects a service looks for (stations, the
-- mog arena, the arcade) out of fake instances, and gives scenarios short names for the things
-- they check all the time (a profile, the stored save, a player's tickets).
--
-- Nothing here builds the venue: Venue.ensure and the dress modules need an engine. A service that
-- looks for a model finds the small fake one a helper made.

local roblox = require("@lune/roblox")

local Game = {}

-- The order of Main.server.luau (Venue.ensure and DevCommands are left out).
Game.ORDER = {
	"Analytics",
	"DataService",
	"StationService",
	"WheelService",
	"CosmeticService",
	"ShopService",
	"SnackService",
	"BoardService",
	"AuraService",
	"MogService",
	"RegularService",
	"TournamentService",
	"QuestService",
	"GiftService",
}

-- Loads Net (which creates the fake remotes) and starts the named services in server order.
-- `names` is a list; nil starts all of them. The modules are kept in w.svc.
function Game.start(w, names)
	w.svc = w.svc or {}
	w:require("src/shared/Net.luau")
	local wanted = {}
	for _, name in names or Game.ORDER do
		wanted[name] = true
	end
	for _, name in Game.ORDER do
		if wanted[name] then
			local module = w:require("src/server/" .. name .. ".luau")
			w.svc[name] = module
			module.start()
		end
	end
	return w.svc
end

function Game.data(w)
	return w.svc.DataService or w:require("src/server/DataService.luau")
end

function Game.config(w)
	return w:require("src/shared/Config.luau")
end

-- The player's in-memory profile.
function Game.profile(w, playerOrName)
	return Game.data(w).get(w:player(playerOrName))
end

function Game.tickets(w, playerOrName): number
	local profile = Game.profile(w, playerOrName)
	return if profile then profile.tickets else -1
end

-- The player's saved value as the data store holds it (a copy), or nil.
function Game.stored(w, playerOrName)
	local player = w:player(playerOrName)
	return w.datastore:peek(Game.data(w).activeStoreName(), "u_" .. player.UserId)
end

function Game.storeKey(player): string
	return "u_" .. player.UserId
end

-- Joins a player and lets their profile load (one virtual second by default).
function Game.join(w, name: string, options)
	local opts = options or {}
	local settle = opts.settle
	if settle == nil then
		settle = 1
	end
	local player = w:join(name, opts)
	if settle > 0 then
		w:advance(settle)
	end
	-- The client reports its Roblox block list as soon as it loads; until it does, the mog treats the
	-- player as blocked (fails closed), so a test client sends an empty list unless told otherwise.
	if w.svc and w.svc.MogService and opts.blocked ~= false then
		w:fire(player, "MogBlocked", opts.blocked or {})
		w:advance(0.25)
	end
	return player
end

function Game.leave(w, name: string, settle: number?)
	w:leave(name)
	w:advance(settle or 1)
end

-- Stations ---------------------------------------------------------------------------------------------

-- Builds a station model the way the venue does (a Model with a GameType attribute and Seat1..SeatN)
-- and tags it GameStation. StationService must be started first for it to register.
function Game.station(w, gameType: string, name: string?)
	local Config = Game.config(w)
	local seats = Config.SeatsRequired[gameType]
	assert(seats, "no seat count for " .. gameType)
	w.stationCount = (w.stationCount or 0) + 1
	local model = w.instances.new("Model")
	model.Name = name or ("%s_%d"):format(gameType, w.stationCount)
	model:SetAttribute("GameType", gameType)
	for i = 1, seats do
		local seat = w.instances.new("Seat")
		seat.Name = "Seat" .. i
		seat.Position = roblox.Vector3.new(w.stationCount * 20 + i * 4, 3, 0)
		seat.Parent = model
	end
	model.Parent = w.workspace
	w.collection:AddTag(model, "GameStation")
	w:advance(0)
	return model
end

-- A player uses the station's sit prompt for a seat, as in the world. Returns whether it fired.
function Game.sit(w, playerOrName, station, index: number?)
	local player = w:player(playerOrName)
	local seat = station:FindFirstChild("Seat" .. (index or 1))
	local prompt = seat and seat:FindFirstChild("SitPrompt")
	assert(prompt, "the station has no SitPrompt (is StationService started, and has it registered the model?)")
	local fired = prompt:_trigger(player)
	w:advance(0)
	return fired
end

-- The player's latest MatchStart payload (matchId, gameType, you, names ...), or nil.
function Game.lastMatch(w, playerOrName)
	local event = w:lastEvent(playerOrName, "MatchStart")
	return event and event.args[1]
end

-- The player's latest MatchResult payload, or nil.
function Game.lastResult(w, playerOrName)
	local event = w:lastEvent(playerOrName, "MatchResult")
	return event and event.args[1]
end

-- A client sends a move for its current match.
function Game.move(w, playerOrName, payload)
	local match = Game.lastMatch(w, playerOrName)
	assert(match, "no MatchStart was sent to " .. tostring(playerOrName))
	return w:fire(playerOrName, "MatchInput", match.matchId, payload)
end

-- Seats two players at a two-seat station (first at Seat1) and returns the station. The match
-- has started when this returns.
function Game.seatPair(w, station, first, second)
	Game.sit(w, first, station, 1)
	Game.sit(w, second, station, 2)
	return station
end

-- Plays a Four in a Row match to a win for `winner` (a player name; `first` moves first). The
-- loser's moves are chosen not to win. Leaves the match finished and paid.
function Game.fourInRowWin(w, first: string, second: string, winner: string)
	if winner == first then
		for i = 1, 4 do
			Game.move(w, first, { col = 1 })
			if i < 4 then
				Game.move(w, second, { col = 2 })
			end
		end
	else
		local others = { 2, 3, 4, 7 }
		for i = 1, 4 do
			Game.move(w, first, { col = others[i] })
			Game.move(w, second, { col = 1 })
		end
	end
	w:advance(0)
end

-- The arcade ----------------------------------------------------------------------------------------

-- Builds the part of the world the mog services look for: Workspace.Venue.Arcade.MogArena with the
-- podium prompt anchor, the stage with its two contestant marks, the challenge pad with its two
-- marks and the big screen's labels. No aisles, cabinets or walls: RegularService builds its aisle
-- graph from the layout data, and a test can add obstacles with w:gridWorld().
function Game.arena(w)
	local I = w.instances
	local function make(className: string, name: string, parent, props)
		local inst = I.new(className)
		inst.Name = name
		for k, v in props or {} do
			inst[k] = v
		end
		inst.Parent = parent
		return inst
	end
	local venue = make("Folder", "Venue", w.workspace)
	local arcade = make("Folder", "Arcade", venue)
	local arena = make("Model", "MogArena", arcade)
	local podium = make("Model", "Podium", arena)
	make("Part", "PromptAnchor", podium, { Position = roblox.Vector3.new(0, 4, -30) })
	local stage = make("Folder", "Stage", arena)
	for n = 1, 2 do
		local mark = make("Part", "Mark" .. n, stage, { Position = roblox.Vector3.new((n == 1 and -6 or 6), 10, 0) })
		mark:SetAttribute("Contestant", n)
	end
	local pad = make("Folder", "ChallengePad", arena)
	for n = 1, 2 do
		local mark = make("Part", "PadMark" .. n, pad, { Position = roblox.Vector3.new((n == 1 and -12 or 12), 1, 20) })
		mark:SetAttribute("Contestant", n)
	end
	local screen = make("Model", "Screen", arena)
	local display = make("Part", "Display", screen)
	local gui = make("ScreenGui", "ScreenGui", display)
	local labels = {}
	for _, name in { "Title", "TimerHeader", "Timer", "Bracket1", "Bracket2", "Bracket3" } do
		labels[name] = make("TextLabel", name, gui, { Text = "" })
	end
	return { venue = venue, arcade = arcade, arena = arena, labels = labels, stage = stage, pad = pad }
end

-- The mog ----------------------------------------------------------------------------------------------

-- Makes a player's client answer every pick window: when a `read` message arrives, the client
-- sends MogPick for it after `delay` seconds. chooser(read) returns the move id and whether to
-- spend the signature (default: Aura, no signature).
function Game.autoPick(w, playerOrName, chooser, delay: number?)
	local player = w:player(playerOrName)
	w.net:onClient(player, "MogState", function(message)
		if message.kind == "read" then
			w.scheduler:delay(delay or 0.3, function()
				if player.Parent then
					local move, signature = "Aura", false
					if chooser then
						move, signature = chooser(message.read)
					end
					w:fire(player, "MogPick", move, signature == true, message.read)
				end
			end)
		end
	end)
end

-- The Timing Clash (Config.AuraClash.Enabled): makes a player's client answer each `round` message with a stop. `chooser(message)`
-- returns the seconds after the sweep start at which the stop should LAND in true time (nil: never stop), or a table
-- { at = seconds, extra = { ... } } to also send extra arguments (forged times, positions, scores). The fake client's packet
-- arrives Game.ClashLatency (half the fake ping of 0.05 s) after the press, which the server's compensation takes off, so a
-- stop "at 0.5" is judged at the 0.5 s mark of the sweep. `message.halfPeriod / 2` is the first centre crossing.
Game.ClashLatency = 0.025
function Game.autoStop(w, playerOrName, chooser)
	local player = w:player(playerOrName)
	w.net:onClient(player, "MogState", function(message)
		if message.kind ~= "round" then
			return
		end
		local plan = chooser(message)
		if plan == nil then
			return
		end
		local at = if type(plan) == "table" then plan.at else plan
		local extra = if type(plan) == "table" and plan.extra then plan.extra else {}
		-- The packet arrives ClashLatency after the moment it was pressed; the server takes that off again.
		local sendIn = message.sweepAt + at + Game.ClashLatency - w.workspace:GetServerTimeNow()
		w.scheduler:delay(math.max(0, sendIn), function()
			if player.Parent then
				w:fire(player, "MogPick", message.round, table.unpack(extra))
			end
		end)
	end)
end

-- The kinds of MogState message a player has been sent, in order.
function Game.mogKinds(w, playerOrName): { string }
	local out = {}
	for _, event in w:events(playerOrName, "MogState") do
		table.insert(out, event.args[1].kind)
	end
	return out
end

-- The tournament state a player was last sent (TournamentState), or nil.
function Game.tournament(w, playerOrName)
	local event = w:lastEvent(playerOrName, "TournamentState")
	return event and event.args[1]
end

-- Whether the player's humanoid is seated.
function Game.seated(w, playerOrName): boolean
	local character = w:player(playerOrName).Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

return Game
