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

-- Whether the player's humanoid is seated.
function Game.seated(w, playerOrName): boolean
	local character = w:player(playerOrName).Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

return Game
