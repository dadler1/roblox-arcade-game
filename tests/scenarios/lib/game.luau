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
	"Telemetry",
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
	"PetMilestoneService",
	"BumperCarService",
}

-- Loads Net (which creates the fake remotes) and starts the named services in server order.
-- `names` is a list; nil starts all of them. The modules are kept in w.svc.
-- Aura battles are hidden for launch (R-0066: Config.AuraBattles.Live = false). The battle scenarios run with the switch on, as a
-- post-launch build would; `opts.battlesOff = true` keeps the shipped value, for the scenario that checks the refusals.
function Game.start(w, names, opts)
	w.svc = w.svc or {}
	w:require("src/shared/Net.luau")
	if not (opts and opts.battlesOff) then
		w:require("src/shared/Config.luau").AuraBattles.Live = true
	end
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

-- The Timing Clash: makes a player's client answer each `round` message with a stop. `chooser(message)`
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

-- A chooser for Game.autoStop that stops dead on the first centre crossing (a perfect stop every round).
function Game.crossing(message): number
	return message.halfPeriod / 2
end

-- A chooser for Game.autoStop that stops `late` seconds after the first centre crossing (negative: before it).
function Game.stopAfterCrossing(late: number)
	return function(message): number
		return message.halfPeriod / 2 + late
	end
end

-- `winner` stops dead on the centre every round and `loser` a tenth of a second after it: the winner takes the match 2-0.
function Game.winLose(w, winner, loser)
	Game.autoStop(w, winner, Game.crossing)
	Game.autoStop(w, loser, Game.stopAfterCrossing(0.1))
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

-- The bumper rink (card bumper-cars R-0044) ------------------------------------------------------------------------------------

-- A PhysicsService that keeps the collision groups and which pairs collide (the engine's default is that everything collides).
function Game.physics()
	local physics = { groups = {}, collidable = {} }
	function physics:RegisterCollisionGroup(name: string)
		if self.groups[name] then
			error("the collision group " .. name .. " is already registered")
		end
		self.groups[name] = true
	end
	function physics:CollisionGroupSetCollidable(a: string, b: string, value: boolean)
		assert(self.groups[a] and self.groups[b], "an unregistered collision group")
		self.collidable[a .. "|" .. b] = value
		self.collidable[b .. "|" .. a] = value
	end
	function physics:CollisionGroupsAreCollidable(a: string, b: string): boolean
		local value = self.collidable[a .. "|" .. b]
		return value == nil or value
	end
	return physics
end

-- Builds what the venue holds for the bumper cars out of fake instances, at the plan's places: a Model tagged BumperCar per bay (a
-- VehicleSeat "Seat", a collider "Puck" that is its PrimaryPart, a body, an underglow, a LinearVelocity), a part tagged BumperBay per bay
-- (the service makes the Drive prompt), and the template in ServerStorage that rebuilds a destroyed car. Returns a handle:
--   rink:car(i) / seat(i) / puck(i) / prompt(i)    the current instances of bay i (a rebuilt car is found again by its Bay attribute)
--   rink.template                                   nil when options.template == false
function Game.bumperRink(w, options)
	local I = w.instances
	local opts = options or {}
	local Plan = w:require("src/shared/BumperRinkPlan.luau")
	local folder = I.new("Folder")
	folder.Name = "BumperRink"
	folder.Parent = w.workspace
	local rink = { folder = folder, Plan = Plan }

	local function buildCar(bay)
		local car = I.new("Model")
		car.Name = "BumperCar" .. bay.index
		car:SetAttribute("Bay", bay.index)
		local cf = roblox.CFrame.new(bay.car.x, bay.car.y, bay.car.z)
		local function part(className: string, name: string, size)
			local p = I.new(className)
			p.Name = name
			p.Size = size
			p.CFrame = cf
			p.Position = cf.Position
			p.Parent = car
			return p
		end
		local puck = part("Part", "Puck", roblox.Vector3.new(5.6, 1.6, 5.6))
		puck.CFrame = cf * roblox.CFrame.Angles(0, 0, math.pi / 2) -- built as in the world: the cylinder stands on its end, so its own UpVector is horizontal
		puck.Transparency = 1
		puck.Anchored = true
		part("MeshPart", "Body", roblox.Vector3.new(5, 2, 5))
		part("Part", "Underglow", roblox.Vector3.new(4, 0.2, 4))
		part("VehicleSeat", "Seat", roblox.Vector3.new(2, 1, 2))
		local lv = I.new("LinearVelocity")
		lv.Name = "Drive"
		lv.VectorVelocity = roblox.Vector3.new(0, 0, 0)
		lv.Parent = puck
		car.PrimaryPart = puck
		return car
	end

	for _, bay in Plan.Bays do
		local car = buildCar(bay)
		car.Parent = folder
		w.collection:AddTag(car, "BumperCar")
		local post = I.new("Part")
		post.Name = "BayPost" .. bay.index
		post.Position = roblox.Vector3.new(bay.post.x, bay.post.y + 1, bay.post.z)
		post:SetAttribute("Bay", bay.index)
		post.Parent = folder
		w.collection:AddTag(post, "BumperBay")
	end
	if opts.template ~= false then
		rink.template = buildCar(Plan.Bays[1])
		rink.template.Name = "BumperCarTemplate"
		rink.template.Parent = w.services.ServerStorage
	end

	function rink:car(i: number)
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and child:GetAttribute("Bay") == i and child.Parent == folder then
				return child
			end
		end
		return nil
	end
	function rink:seat(i: number)
		local car = self:car(i)
		return car and car:FindFirstChild("Seat")
	end
	function rink:puck(i: number)
		local car = self:car(i)
		return car and car:FindFirstChild("Puck")
	end
	function rink:prompt(i: number)
		for _, child in folder:GetChildren() do
			if child:GetAttribute("Bay") == i and child.Name:sub(1, 7) == "BayPost" then
				return child:FindFirstChild("DrivePrompt")
			end
		end
		return nil
	end
	return rink
end

-- Puts a car's collider where the owning client's physics would have it: position, upright (or tilted by `tilt` radians about x) and
-- a horizontal velocity. Nothing here simulates; the server only reads these.
function Game.moveCar(rink, i: number, x: number, y: number, z: number, vx: number?, vz: number?, tilt: number?)
	local puck = rink:puck(i)
	local cf = roblox.CFrame.new(x, y, z) * roblox.CFrame.Angles(tilt or 0, 0, 0)
	puck.CFrame = cf * roblox.CFrame.Angles(0, 0, math.pi / 2) -- the puck's built turn (see Game.bumperRink); the Seat carries the car's own up
	puck.Position = cf.Position
	local seat = rink:seat(i)
	if seat then
		seat.CFrame = cf
		seat.Position = cf.Position
	end
	puck.AssemblyLinearVelocity = roblox.Vector3.new(vx or 0, 0, vz or 0)
end

-- Puts a player's avatar at a place.
function Game.standAt(w, playerOrName, x: number, y: number, z: number)
	local player = w:player(playerOrName)
	player.Character:PivotTo(roblox.CFrame.new(x, y, z))
end

function Game.humanoid(w, playerOrName)
	local character = w:player(playerOrName).Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Where a player's avatar is (its root part).
function Game.position(w, playerOrName)
	local character = w:player(playerOrName).Character
	return character.HumanoidRootPart.Position
end

-- The player stands at the bay's deck spot and uses its Drive prompt, as in the world. Returns whether the prompt fired.
function Game.drive(w, rink, playerOrName, i: number): boolean
	local spot = rink.Plan.Bays[i].exit
	Game.standAt(w, playerOrName, spot.x, spot.y, spot.z)
	local prompt = rink:prompt(i)
	assert(prompt, "bay " .. i .. " has no Drive prompt (is BumperCarService started?)")
	local fired = prompt:_trigger(w:player(playerOrName))
	w:advance(0)
	return fired
end

return Game
