--!nonstrict
-- FakePlayers: the Players service, Player instances and their characters.
--
--   local players = FakePlayers.new(instances, scheduler)
--   players.service                       the object game code gets from GetService("Players")
--   players:join("Ann", { userId = 7, displayName = "Annie", character = true, friends = {8} })
--   players:leave(player)                 fires PlayerRemoving, then removes the player and character
--   players.kicks[userId]                 the message a Kick(...) was called with
--
-- A Player has UserId, Name, DisplayName, AccountAge, Character (a Model with a Humanoid,
-- HumanoidRootPart and Head), CharacterAdded / CharacterRemoving signals, Kick, LoadCharacter,
-- IsFriendsWith, attributes, and a `leaderstats` folder helper (`players:leaderstats(player)`).
-- A Humanoid is seated by a Seat's or VehicleSeat's :Sit(humanoid) and unseated by Sit = false.
--
-- Known differences from the engine:
--  * Characters appear instantly (no avatar loading, no spawn point), at (0, 5, 0).
--  * No appearance, animations, health regeneration, falling damage or collisions.
--  * Seating is only what the stations need: Seat:Sit sets Occupant / SeatPart / a SeatWeld, and
--    Humanoid.Sit = false clears them on the next scheduler step (as the engine does on the next
--    physics step), so a test must advance(0) before looking. Jumping out is `humanoid.Sit = false`.
--  * Kick removes the player straight away, as PlayerRemoving then Parent = nil.
--  * Player.Character is set at LoadCharacter; the engine also fires CharacterAppearanceLoaded.
--  * IsFriendsWith and IsFriendsWithAsync answer from the `friends` list given at join (default:
--    nobody); neither yields.
--  * Respawn after death takes `respawnSeconds` of virtual time (default 5).

local roblox = require("@lune/roblox")
local Signal = require("./signal")

local FakePlayers = {}
FakePlayers.__index = FakePlayers

-- Registers the classes on first use.
local function defineClasses(instances, scheduler, players)
	local Enum = roblox.Enum

	instances.define("Humanoid", {
		signals = { "Died", "Seated", "StateChanged", "MoveToFinished" },
		defaults = { Health = 100, MaxHealth = 100, Sit = false, Jump = false, WalkSpeed = 16, JumpPower = 50, HipHeight = 2 },
		setters = {
			Sit = function(self, st, value)
				if value == false and st.props.SeatPart then
					-- Like the engine, the seat is released on the next step, not at once, so code
					-- that reads SeatPart right after setting Sit = false still sees the seat.
					local seat = st.props.SeatPart
					st.props.Sit = false
					scheduler:defer(function()
						if st.props.SeatPart == seat then
							st.props.SeatPart = nil
							local weld = seat:FindFirstChild("SeatWeld")
							if weld then
								weld:Destroy()
							end
							if seat.Occupant == self then
								seat.Occupant = nil
							end
						end
					end)
					return true
				end
				return false
			end,
			Health = function(self, st, value)
				st.props.Health = value
				if value <= 0 and not st.props.__died then
					st.props.__died = true
					instances.signalOf(self, "Died"):Fire()
					local player = players:fromCharacter(self.Parent)
					if player then
						players:_scheduleRespawn(player)
					end
				end
				return true
			end,
		},
		methods = {
			GetState = function(self)
				if self.SeatPart then
					return Enum.HumanoidStateType.Seated
				end
				return Enum.HumanoidStateType.Running
			end,
			TakeDamage = function(self, amount)
				self.Health = self.Health - amount
			end,
			-- Walking is not simulated: the target is only recorded (humanoid.MoveToTarget).
			Move = function(self, direction)
				self.MoveDirection = direction
			end,
			MoveTo = function(self, point)
				self.MoveToTarget = point
			end,
			ChangeState = function(self, state)
				self.ForcedState = state
			end,
			SetStateEnabled = function() end,
			UnequipTools = function() end,
			EquipTool = function() end,
			AddAccessory = function(self, accessory)
				accessory.Parent = self.Parent
			end,
		},
	})

	instances.define("Animator", {
		methods = {
			LoadAnimation = function(self, animation)
				local track = { IsPlaying = false, Looped = false, Length = 1, Speed = 1, Animation = animation, Priority = nil }
				track.Stopped = Signal.new(scheduler, "Stopped")
				track.Ended = track.Stopped
				track.KeyframeReached = Signal.new(scheduler, "KeyframeReached")
				function track:Play()
					self.IsPlaying = true
				end
				function track:Stop()
					self.IsPlaying = false
					self.Stopped:Fire()
				end
				function track:AdjustSpeed(speed)
					self.Speed = speed
				end
				function track:GetMarkerReachedSignal()
					return Signal.new(scheduler, "marker")
				end
				function track:Destroy()
					self.IsPlaying = false
				end
				return track
			end,
		},
	})
	instances.define("HumanoidDescription")

	-- A seat takes its sitter at once, unless it has the attribute FakeSitDelay (seconds): then Occupant, SeatPart and the weld arrive
	-- that much later, as they do on the engine's next physics step, and nothing at all happens if the seat is taken by then.
	local function takeSeat(seat, humanoid)
		if seat.Occupant ~= nil then
			return
		end
		humanoid.SeatPart = seat
		humanoid.Sit = true
		local weld = instances.new("Weld")
		weld.Name = "SeatWeld"
		weld.Parent = seat
		seat.Occupant = humanoid
	end
	local seatMethods = {
		Sit = function(self, humanoid)
			local delay = self:GetAttribute("FakeSitDelay")
			if type(delay) == "number" and delay > 0 then
				scheduler:delay(delay, function()
					takeSeat(self, humanoid)
				end)
				return
			end
			takeSeat(self, humanoid)
		end,
	}
	instances.define("Seat", {
		defaults = { Occupant = nil, Disabled = false },
		methods = seatMethods,
	})
	-- A VehicleSeat seats like a Seat (it is not a Seat in the engine either: IsA("Seat") is false) and carries the driver's input.
	instances.define("VehicleSeat", {
		defaults = {
			Occupant = nil,
			Disabled = false,
			ThrottleFloat = 0,
			SteerFloat = 0,
			Throttle = 0,
			Steer = 0,
			MaxSpeed = 0,
			Torque = 0,
			HeadsUpDisplay = true,
		},
		methods = seatMethods,
	})

	instances.define("Player", {
		signals = { "CharacterAdded", "CharacterRemoving", "CharacterAppearanceLoaded" },
		methods = {
			Kick = function(self, message)
				players.kicks[self.UserId] = message or ""
				players:leave(self, "kick")
			end,
			LoadCharacter = function(self)
				players:_spawnCharacter(self)
			end,
			IsFriendsWith = function(self, userId)
				local friends = players._friends[self.UserId]
				return friends ~= nil and friends[userId] == true
			end,
			IsFriendsWithAsync = function(self, userId)
				local friends = players._friends[self.UserId]
				return friends ~= nil and friends[userId] == true
			end,
			GetNetworkPing = function()
				return 0.05
			end,
		},
	})

	instances.define("Players", {
		signals = { "PlayerAdded", "PlayerRemoving" },
		defaults = { CharacterAutoLoads = true },
		methods = {
			GetPlayers = function(self)
				local list = {}
				for _, child in self:GetChildren() do
					if child.ClassName == "Player" then
						table.insert(list, child)
					end
				end
				return list
			end,
			GetPlayerByUserId = function(self, userId)
				for _, child in self:GetChildren() do
					if child.ClassName == "Player" and child.UserId == userId then
						return child
					end
				end
				return nil
			end,
			GetPlayerFromCharacter = function(self, character)
				return players:fromCharacter(character)
			end,
			-- A rig for NPCs (not parented): Model with Head, HumanoidRootPart and a Humanoid with an Animator.
			CreateHumanoidModelFromDescription = function(self, description, rigType)
				local model = players:_buildRig("Rig")
				local animator = instances.new("Animator")
				animator.Parent = model:FindFirstChildOfClass("Humanoid")
				return model
			end,
		},
	})
end

function FakePlayers.new(instances, scheduler, options)
	local opts = options or {}
	local players = setmetatable({
		kicks = {},
		respawnSeconds = opts.respawnSeconds or 5,
		nextUserId = opts.firstUserId or 1001,
		_byName = {},
		_friends = {},
		_characterOwner = setmetatable({}, { __mode = "k" }),
		_instances = instances,
		_scheduler = scheduler,
		_waitingRespawn = {},
	}, FakePlayers)
	defineClasses(instances, scheduler, players)
	local service = instances.new("Players")
	service.Name = "Players"
	players.service = service
	return players
end

function FakePlayers:fromCharacter(character)
	if character == nil then
		return nil
	end
	return self._characterOwner[character]
end

function FakePlayers:byName(name: string)
	return self._byName[name]
end

function FakePlayers:all()
	return self.service:GetPlayers()
end

-- A model shaped like an avatar: Head, HumanoidRootPart at (0, 5, 0) and a Humanoid.
function FakePlayers:_buildRig(name: string)
	local instances = self._instances
	local character = instances.new("Model")
	character.Name = name
	local root = instances.new("Part")
	root.Name = "HumanoidRootPart"
	root.Position = roblox.Vector3.new(0, 5, 0)
	root.CFrame = roblox.CFrame.new(0, 5, 0)
	root.Parent = character
	local head = instances.new("Part")
	head.Name = "Head"
	head.Parent = character
	local humanoid = instances.new("Humanoid")
	humanoid.Parent = character
	return character
end

function FakePlayers:_spawnCharacter(player)
	local instances = self._instances
	if player.Character then
		local old = player.Character
		player.Character = nil
		instances.signalOf(player, "CharacterRemoving"):Fire(old)
		old:Destroy()
	end
	if player.Parent == nil then
		return
	end
	local character = self:_buildRig(player.Name)
	character.Parent = instances.workspace
	self._characterOwner[character] = player
	player.Character = character
	instances.signalOf(player, "CharacterAdded"):Fire(character)
end

function FakePlayers:_scheduleRespawn(player)
	if self._waitingRespawn[player] then
		return
	end
	self._waitingRespawn[player] = true
	self._scheduler:delay(self.respawnSeconds, function()
		self._waitingRespawn[player] = nil
		if player.Parent ~= nil then
			self:_spawnCharacter(player)
		end
	end)
end

-- Joins a player: creates the Player, parents it to Players, fires PlayerAdded (handlers run in
-- their own threads) and loads a character unless options.character == false.
function FakePlayers:join(name: string, options)
	local opts = options or {}
	assert(not self._byName[name], "a player named " .. name .. " is already in the game")
	local instances = self._instances
	local player = instances.new("Player")
	player.Name = name
	player.UserId = opts.userId or self.nextUserId
	if not opts.userId then
		self.nextUserId += 1
	end
	player.DisplayName = opts.displayName or name
	player.AccountAge = opts.accountAge or 365
	for k, v in opts.attributes or {} do
		player:SetAttribute(k, v)
	end
	if opts.friends then
		local set = {}
		for _, id in opts.friends do
			set[id] = true
		end
		self._friends[player.UserId] = set
	end
	self._byName[name] = player
	player.Parent = self.service
	instances.signalOf(self.service, "PlayerAdded"):Fire(player)
	if opts.character ~= false then
		self:_spawnCharacter(player)
	end
	return player
end

-- Removes a player: PlayerRemoving first (the player is still in the game for its first slice),
-- then the character and the player instance.
function FakePlayers:leave(player, reason)
	if player.Parent == nil then
		return
	end
	local instances = self._instances
	instances.signalOf(self.service, "PlayerRemoving"):Fire(player)
	local character = player.Character
	player.Parent = nil
	if character then
		player.Character = nil
		instances.signalOf(player, "CharacterRemoving"):Fire(character)
		character:Destroy()
	end
	self._byName[player.Name] = nil
end

-- Sets (or returns) the player's leaderstats folder with a value child per entry.
function FakePlayers:leaderstats(player, values)
	local instances = self._instances
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = instances.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	for key, value in values or {} do
		local child = folder:FindFirstChild(key)
		if not child then
			child = instances.new(if type(value) == "number" then "IntValue" else "StringValue")
			child.Name = key
			child.Parent = folder
		end
		child.Value = value
	end
	return folder
end

return FakePlayers
