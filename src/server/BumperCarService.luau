--!nonstrict
-- The bumper cars (card bumper-cars, R-0044): a free ride in the Sky Climb atrium. It pays nothing and touches no profile, shop,
-- quest or aura code (tests/specs/bumpernoreward.spec.luau scans this file for that), and it adds no Net remote: driving is the
-- VehicleSeat's input on the driver's client, getting out is a local Humanoid.Sit = false the server sees as an Occupant change,
-- and the one thing the client must be told (a set-down notice) is an attribute on the Player.
--
-- The venue lives in the place file, so this wires what is there at run time (as SeatDress does): a Model tagged "BumperCar" with
-- attribute Bay (1 to Config.BumperCars.Cars) holding a VehicleSeat "Seat" and a collider "Puck" (the PrimaryPart), and a part tagged
-- "BumperBay" with the same Bay attribute: the post that carries the "Drive" prompt (made here if the venue has none). A car's home
-- is where it stands when wired.
--
--   Drive prompt   a free bay's prompt seats the player in that bay's car; the prompt is off while the car is taken or returning
--   Ownership      on sit the car is unanchored and the driver's client owns its physics; a parked car is anchored and the server's
--   Getting out    Jump, the HUD, death, reset, leaving, or another service unseating the player: the player is put on the deck at
--                  once, ParkDelay later the server takes the car, glides it home ghosted over ReturnSeconds and the prompt returns
--   Server checks  a 5 Hz loop over taken cars (BumperRules.violation): outside the rink, too high, too fast or tipped is a strike
--                  (the car is put back, the server owns it for StrikeHoldSeconds); three strikes in StrikeWindow set the driver down
--                  with the notice "strikes". A car that moves under a stud in IdleSeconds, or never gets IdleCreepStuds
--                  from where an IdleSeconds window began, sets its driver down with "idle". A bay stuck "returning" is parked.
--   Free-bay seat  somebody found in the seat of a bay that is not "taken" (the one-shot unseat in onOccupant did not take, or the car was
--                  sat in some other way) is put out by the 5 Hz check after FreeSitterSeconds, and again until the seat is empty; the car
--                  is then parked if the sit dragged it. Only the seat and the car's position are read.
--   Avatars        cars do not collide with Players or Regulars; an avatar found standing over the rink is put on the deck
--   Rebuild        a destroyed car is cloned from ServerStorage.BumperCarTemplate at its bay (the venue stores one)
--
-- Studio only: DevCommands "bumper" ("audit" as JSON, "drive" n) reads and drives this through BumperCarService.audit / dev.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.BumperRules)
local Plan = require(Shared.BumperRinkPlan)

local BumperCarService = {}

local TEMPLATE_NAME = "BumperCarTemplate"
local GLIDE_STEPS = 10 -- the home glide moves the car this many times (cheap: one ride ends about every few seconds)

local started = false
local bays = {} -- [index] = bay record (see newBay)
local bayByCar = {} -- car Model -> bay index (a car wired once)
local bayBySeat = {} -- VehicleSeat -> bay index
local drivers = {} -- Player -> bay record, one car at a time
local noticeToken = {} -- Player -> counter of the latest set-down notice
local collisionReady = false
local looping = false
local globalConns = {} -- the tag and PlayerRemoving connections of start(), dropped by stop()

local function settings()
	return Config.BumperCars
end

local function newBay(index: number)
	return {
		index = index,
		state = "free", -- Rules.bayState: "free", "taken" or "returning"
		car = nil,
		seat = nil,
		puck = nil,
		post = nil,
		prompt = nil,
		home = nil, -- the CFrame the car returns to
		parent = nil, -- where a rebuilt car is parented
		driver = nil,
		humanoid = nil,
		strikes = {},
		idle = nil,
		token = 0, -- bumped at every sit and every release: a delayed step that finds another token has been overtaken
		hold = 0, -- bumped at every strike: the same idea for the server's short hold of a struck car
		saved = nil, -- the ghosted glide's saved CanCollide and Transparency per part
		conns = {}, -- connections of the current drive
		postConns = {}, -- connections of the post's prompt
		carConns = {}, -- connections of the car (seat, parts, destroying)
		owner = nil, -- who owns the puck's physics (a Player), or nil for the server
		lastStrike = nil, -- the latest strike's reason (BumperRules.violation), for the audit
		lastReads = nil, -- the reads of that strike (x, y, z, speed, upY)
		tints = nil, -- the car's Body and Glow colours when it was wired, so a rebuilt car keeps them
		pendingExit = nil, -- set by setDown so the exit is recorded as idle or strikes
		lastExit = nil, -- why the last drive ended: "exit", "died", "reset", "left", "idle", "strikes" or "destroyed"
		returningAt = nil, -- os.clock() when the bay went "returning": the 5 Hz check parks a bay that stays so too long
		intruderSince = nil, -- os.clock() when the seat of this not-taken bay was first seen occupied (BumperRules.intruderStep)
		parkPending = false, -- the glide ended while somebody sat in the seat: the 5 Hz check parks the car once the seat is empty
		evictions = 0, -- how many times the 5 Hz check put somebody out of this bay's seat (the audit shows it)
		rides = 0,
	}
end

local function bayAt(index: any)
	local i = tonumber(index)
	if not i or i ~= math.floor(i) or i < 1 or i > settings().Cars then
		return nil
	end
	if not bays[i] then
		bays[i] = newBay(i)
	end
	return bays[i]
end

local function disconnectAll(list)
	for key, conn in list do
		conn:Disconnect()
		list[key] = nil
	end
end

-- Collision: cars bump each other and the rail but never push an avatar or a regular. -----------------------------------------------
local function setupCollision()
	if collisionReady then
		return
	end
	collisionReady = true
	local group = settings().CollisionGroup
	local keepOut = settings().KeepOutGroup
	for _, name in { group, keepOut, "Players", "Regulars" } do
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end
	local ok, err = pcall(function()
		PhysicsService:CollisionGroupSetCollidable(group, group, true)
		PhysicsService:CollisionGroupSetCollidable(group, "Players", false)
		PhysicsService:CollisionGroupSetCollidable(group, "Regulars", false)
		-- The keep-out panels over the rail: only avatars collide with them (not cars, not the floor, not the regulars).
		PhysicsService:CollisionGroupSetCollidable(keepOut, "Default", false)
		PhysicsService:CollisionGroupSetCollidable(keepOut, keepOut, false)
		PhysicsService:CollisionGroupSetCollidable(keepOut, group, false)
		PhysicsService:CollisionGroupSetCollidable(keepOut, "Regulars", false)
		PhysicsService:CollisionGroupSetCollidable(keepOut, "Players", true)
	end)
	if not ok then
		warn("BumperCarService: collision groups: " .. tostring(err))
	end
end

local function putInGroup(car: Instance)
	local group = settings().CollisionGroup
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

-- The car's Body and Glow colours, kept on the bay (noted when the car is wired and at each drive) so a rebuilt car, cloned from the one
-- template, gets this car's colours back.
local function noteTints(bay, car: Instance)
	bay.tints = {}
	for _, name in { "Body", "Glow" } do
		local part = car:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			bay.tints[name] = part.Color
		end
	end
end

-- Small helpers over the engine ----------------------------------------------------------------------------------------------------------
local function setOwner(bay, owner: Player?): boolean
	local puck = bay.puck
	if not puck or not puck.Parent then
		return false
	end
	local ok = pcall(function()
		puck:SetNetworkOwner(owner)
	end)
	if ok then
		bay.owner = owner
	end
	return ok
end

local function humanoidOf(player: Player?)
	local character = player and player.Character
	return character and character:FindFirstChildOfClass("Humanoid"), character
end

local function rootOf(character: Model?)
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function putOnDeck(character: Model?, spot)
	if character and character.Parent and spot then
		character:PivotTo(CFrame.new(spot.x, spot.y, spot.z))
	end
end

-- The Drive prompt is on only for a free, wired bay while the ride is switched on.
local function refreshPrompt(bay)
	local prompt = bay.prompt
	if not prompt or not prompt.Parent then
		return
	end
	local ready = bay.car ~= nil and bay.seat ~= nil and bay.puck ~= nil and bay.post ~= nil
	prompt.Enabled = ready and Rules.promptOn(bay.state, settings().Enabled)
	-- The post's lamp cap glows while the bay is free and goes dull while the car is out (a steady change, never a blink).
	local lamp = bay.post and bay.post.Parent and bay.post.Parent:FindFirstChild("Lamp")
	if lamp and lamp:IsA("BasePart") then
		lamp.Material = if prompt.Enabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

-- The notice a player gets when the server sets them down. It is an attribute (no remote) that clears itself.
local function notify(player: Player, kind: string)
	local cfg = settings()
	local token = (noticeToken[player] or 0) + 1
	noticeToken[player] = token
	player:SetAttribute(cfg.NoticeAttribute, kind)
	task.delay(cfg.NoticeSeconds, function()
		if noticeToken[player] == token and player.Parent then
			player:SetAttribute(cfg.NoticeAttribute, nil)
		end
	end)
end

-- Parking ---------------------------------------------------------------------------------------------------------------------------------
local function ghost(bay)
	local cfg = settings()
	bay.saved = {}
	for _, d in bay.car:GetDescendants() do
		if d:IsA("BasePart") then
			bay.saved[d] = { canCollide = d.CanCollide, transparency = d.Transparency }
			d.CanCollide = false
			if d.Transparency < cfg.GhostTransparency then
				d.Transparency = cfg.GhostTransparency
			end
		end
	end
end

local function unghost(bay)
	for part, was in bay.saved or {} do
		if part.Parent then
			part.CanCollide = was.canCollide
			part.Transparency = was.transparency
		end
	end
	bay.saved = nil
end

local function stopMotion(bay)
	if not bay.car then
		return
	end
	for _, d in bay.car:GetDescendants() do
		if d:IsA("LinearVelocity") then
			d.VectorVelocity = Vector3.zero
		elseif d:IsA("AngularVelocity") then
			d.AngularVelocity = Vector3.zero
		end
	end
end

-- A driver whose character was destroyed while seated (a reset, a LoadCharacter) can leave the SeatWeld behind, so the seat reports an Occupant that
-- is no longer in the world and nobody can sit (found by the rehearsal's bumper_prompts row in the saved venue, 2026-11-18). Takes such a weld away.
local function clearStaleWeld(seat): boolean
	local occupant = seat and seat.Occupant
	if occupant == nil or occupant:IsDescendantOf(workspace) then
		return false
	end
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	return true
end

-- Somebody (alive and in the world) is in the bay's seat. A stale weld of a character that is gone does not count: park clears it.
local function seatTaken(bay): boolean
	local occupant = bay.seat and bay.seat.Occupant
	return occupant ~= nil and occupant:IsDescendantOf(workspace)
end

-- The car is home: anchored, upright, on its bay, solid again, and the prompt comes back.
local function park(bay)
	if not bay.car or not bay.puck then
		return
	end
	clearStaleWeld(bay.seat)
	unghost(bay)
	bay.puck.Anchored = true -- an anchored part is the server's
	bay.owner = nil
	bay.puck.AssemblyLinearVelocity = Vector3.zero
	bay.puck.AssemblyAngularVelocity = Vector3.zero
	bay.car:PivotTo(bay.home)
	bay.car:SetAttribute(settings().DriverAttribute, nil)
	bay.returningAt = nil
	bay.parkPending = false
	bay.intruderSince = nil
	bay.strikes = {}
	bay.idle = nil
	bay.state = "free"
	refreshPrompt(bay)
end

-- After the driver is out: wait ParkDelay, take the car, glide it home ghosted over ReturnSeconds, park. Every step checks the token, so
-- a destroyed car, a restart or a new drive overtakes it. The whole thing takes ParkDelay + ReturnSeconds.
local function scheduleHome(bay, token: number)
	local cfg = settings()
	task.delay(cfg.ParkDelay, function()
		if bay.token ~= token or bay.state ~= "returning" or not bay.car then
			return
		end
		stopMotion(bay)
		setOwner(bay, nil)
		bay.puck.Anchored = true
		ghost(bay)
		local start = bay.car:GetPivot()
		for step = 1, GLIDE_STEPS - 1 do
			task.delay(cfg.ReturnSeconds * step / GLIDE_STEPS, function()
				if bay.token == token and bay.state == "returning" and bay.car then
					local k = step / GLIDE_STEPS
					bay.car:PivotTo(start:Lerp(bay.home, k * k * (3 - 2 * k)))
				end
			end)
		end
	end)
	task.delay(cfg.ParkDelay + cfg.ReturnSeconds, function()
		if bay.token == token and bay.state == "returning" then
			if seatTaken(bay) then
				bay.parkPending = true -- never park a car somebody sits in: the 5 Hz check puts them out, then parks it
			else
				park(bay)
			end
		end
	end)
end

-- Getting out ---------------------------------------------------------------------------------------------------------------------------
-- The drive is over, whatever the cause: the player is put on the bay's deck spot (unless they are dead, gone or being reset), the
-- bay is "returning" and the car is on its way home. Safe to call twice.
local function release(bay, reason: string)
	if bay.state ~= "taken" then
		return
	end
	local player, humanoid = bay.driver, bay.humanoid
	bay.state = "returning"
	bay.returningAt = os.clock()
	bay.driver, bay.humanoid = nil, nil
	bay.lastExit = bay.pendingExit or reason
	bay.pendingExit = nil
	bay.token += 1
	bay.parkPending = false
	disconnectAll(bay.conns)
	if player then
		drivers[player] = nil
	end
	if bay.car then
		bay.car:SetAttribute(settings().DriverAttribute, nil)
	end
	if humanoid and humanoid.Parent and humanoid.Health > 0 and player and player.Parent then
		if humanoid.SeatPart == bay.seat or humanoid.Sit then
			humanoid.Sit = false
		end
		putOnDeck(humanoid.Parent, Rules.exitSpotFor(Plan, bay.index))
	end
	stopMotion(bay)
	refreshPrompt(bay)
	scheduleHome(bay, bay.token)
end

-- The server sets a driver down (idle, strikes): the notice first, then the seat is released and the normal exit does the rest.
local function setDown(bay, kind: string)
	local player, humanoid = bay.driver, bay.humanoid
	if bay.state ~= "taken" or not player then
		return
	end
	notify(player, kind)
	bay.pendingExit = kind
	if humanoid and humanoid.Parent then
		humanoid.Sit = false -- the seat lets go on the next physics step, which fires the Occupant handler
	else
		release(bay, kind)
	end
end

-- Somebody sits in a bay that is not "taken": the unseat the Occupant handler tried may not have taken (the engine seats on its next step, and a
-- Seat:Sit from a script drags the car). Sit = false, the SeatWeld taken away (the engine's own way out), the avatar to the nearest deck spot.
local function evictSitter(bay, occupant)
	occupant.Sit = false
	local weld = bay.seat and bay.seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	local character = occupant.Parent
	if character and character.Parent then
		local root = rootOf(character)
		local pos = root and root.Position
		putOnDeck(character, (Rules.nearestExit(Plan, if pos then pos.X else 0, if pos then pos.Z else 0)))
	end
	bay.evictions += 1
end

-- The seat of a bay that is not "taken" must be empty. Returns whether somebody is in it (then the car must not be moved or parked).
local function guardSeat(bay, now: number): boolean
	local seat = bay.seat
	if not seat then
		return false
	end
	if clearStaleWeld(seat) then
		bay.intruderSince = nil -- the occupant was a stale weld of a character that is gone
		return false
	end
	local occupant = seat.Occupant
	local since, evict = Rules.intruderStep(bay.intruderSince, occupant ~= nil, now, settings())
	bay.intruderSince = since
	if evict and occupant then
		evictSitter(bay, occupant)
	end
	return occupant ~= nil
end

-- An empty bay's car that must be parked now: a free car away from its bay (a sit from outside dragged it), or a returning one whose glide ended
-- while somebody sat in the seat.
local function bayNeedsPark(bay): boolean
	if bay.state == "returning" then
		return bay.parkPending
	end
	if bay.state == "free" and bay.puck and bay.puck.Parent and bay.home then
		return Rules.awayFromHome((bay.puck.Position - bay.home.Position).Magnitude, settings())
	end
	return false
end

-- The bay's state read afresh (a closure that runs later must not trust what the type checker narrowed earlier).
local function bayState(bay): string
	return bay.state
end

-- Sitting -------------------------------------------------------------------------------------------------------------------------------
local function onDrive(bay, player: Player)
	local cfg = settings()
	if not cfg.Enabled or bay.state ~= "free" or not bay.car or not bay.seat or not bay.seat.Parent or not bay.post or not bay.puck then
		return false
	end
	clearStaleWeld(bay.seat)
	if drivers[player] or bay.seat.Occupant ~= nil then
		return false
	end
	local humanoid, character = humanoidOf(player)
	local root = rootOf(character)
	if not humanoid or not root or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		return false -- not alive, or already sitting somewhere (a game's seat, a couch)
	end
	-- The prompt only fires within its distance; this is the server's own look in case a stale event arrives late.
	local reach = cfg.PromptDistance * 1.5 + 3
	if (root.Position - bay.post.Position).Magnitude > reach then
		return false
	end

	bay.state = "taken"
	bay.driver, bay.humanoid = player, humanoid
	bay.token += 1
	bay.strikes, bay.idle = {}, nil
	bay.rides += 1
	noteTints(bay, bay.car)
	drivers[player] = bay
	refreshPrompt(bay)

	-- Seat the avatar from the seat, not from the deck: a Seat:Sit from outside the rink drags the whole car to the avatar (found by P4's first
	-- real ride: the car jumped over the rail to the deck, and the 5 Hz check struck it back). The character is put on the seat first.
	if character then
		character:PivotTo(bay.seat.CFrame * CFrame.new(0, cfg.SeatLift, 0))
	end
	bay.puck.Anchored = false
	bay.seat:Sit(humanoid) -- the engine may seat on its next step, so the seat is checked SitCheckSeconds later, not now
	local token = bay.token
	if not setOwner(bay, player) then
		-- Without the physics the driver could not steer: do not leave them in a dead car.
		warn("BumperCarService: bay " .. bay.index .. " could not hand its car to " .. player.Name)
		humanoid.Sit = false
	end
	bay.car:SetAttribute(cfg.DriverAttribute, player.UserId)
	task.delay(cfg.SitCheckSeconds, function()
		if bay.token == token and bayState(bay) == "taken" and bay.seat and bay.seat.Occupant ~= humanoid then
			release(bay, "noseat") -- the seat never took the player: free the bay
		end
	end)
	bay.conns.died = humanoid.Died:Connect(function()
		if bay.token == token then
			release(bay, "died")
		end
	end)
	bay.conns.character = player.CharacterRemoving:Connect(function()
		if bay.token == token then
			release(bay, "reset")
		end
	end)
	return true
end

-- Seat events: the driver getting out (Occupant nil) ends the drive; a stranger in a seat the ride did not give them is put out.
local function onOccupant(bay)
	local seat = bay.seat
	if not seat then
		return
	end
	local occupant = seat.Occupant
	if occupant == nil then
		if bay.state == "taken" then
			release(bay, "exit")
		end
		return
	end
	if bay.state == "taken" and occupant == bay.humanoid then
		return
	end
	-- Someone sat by another route (a touch, another script): the ride gives seats only through its own prompt.
	occupant.Sit = false
	local character = occupant.Parent
	if character and character.Parent then
		local root = rootOf(character)
		local pos = root and root.Position
		local spot = Rules.nearestExit(Plan, if pos then pos.X else 0, if pos then pos.Z else 0)
		putOnDeck(character, spot)
	end
end

-- The 5 Hz check -----------------------------------------------------------------------------------------------------------------------
-- The puck's rotation relative to the Seat: a quarter turn about Z, so the cylinder stands on its end. The two are welded, so it never changes;
-- a car put back by hand is turned to its heading (the Seat's) and then this is applied, never dropped.
local function puckTurn(bay): CFrame
	if not (bay.seat and bay.seat.Parent) then
		return CFrame.new()
	end
	return bay.seat.CFrame.Rotation:Inverse() * bay.puck.CFrame.Rotation
end

local function strike(bay, reason: string, reads, now: number)
	local cfg = settings()
	local history, tripped = Rules.addStrike(bay.strikes, now, cfg)
	bay.strikes = history
	bay.lastStrike = reason
	bay.lastReads = reads -- what the check saw (x, y, z, speed, upY), for the audit
	if tripped then
		setDown(bay, "strikes")
		return
	end
	-- Put the car back at the nearest point inside, upright, still; the server owns it for a moment so the client cannot undo it.
	local x, z = Rules.clampToRink(reads.x, reads.z, Plan.Inner, cfg.RinkInset * 2)
	-- the car's heading is the Seat's (upright, facing the way the car faces); the puck's own rotation is a quarter turn about Z and must be kept
	local look = (if bay.seat and bay.seat.Parent then bay.seat else bay.puck).CFrame.LookVector
	local yaw = if look.X == look.X and look.Z == look.Z then math.atan2(-look.X, -look.Z) else 0
	setOwner(bay, nil)
	bay.car:PivotTo(CFrame.new(x, bay.home.Position.Y, z) * CFrame.Angles(0, yaw, 0) * puckTurn(bay))
	bay.puck.AssemblyLinearVelocity = Vector3.zero
	bay.puck.AssemblyAngularVelocity = Vector3.zero
	stopMotion(bay)
	bay.hold += 1
	local hold, token, driver = bay.hold, bay.token, bay.driver
	task.delay(cfg.StrikeHoldSeconds, function()
		if bay.hold == hold and bay.token == token and bay.state == "taken" and bay.driver == driver and driver and driver.Parent then
			setOwner(bay, driver)
		end
	end)
end

-- How upright the car is: the Seat's UpVector.Y. The Puck is the PrimaryPart but it is an upright cylinder built on its side (rotated a quarter
-- turn about Z, so its axis points up), which makes its own UpVector horizontal: reading it would call every car "tipped".
local function uprightOf(bay): number
	local part = if bay.seat and bay.seat.Parent then bay.seat else bay.puck
	return part.CFrame.UpVector.Y
end

local function checkCar(bay, now: number)
	local puck = bay.puck
	if not puck or not puck.Parent then
		return
	end
	local cfg = settings()
	local cf = puck.CFrame
	local pos, vel = cf.Position, puck.AssemblyLinearVelocity
	local reads = {
		x = pos.X,
		y = pos.Y,
		z = pos.Z,
		speed = math.sqrt(vel.X * vel.X + vel.Z * vel.Z),
		upY = uprightOf(bay),
	}
	local reason = Rules.violation(reads, Plan.Inner, Plan.FloorY, cfg)
	if reason then
		strike(bay, reason, reads, now)
		return
	end
	local idle, released = Rules.idleStep(bay.idle, reads.x, reads.z, now, cfg) -- position only: nothing the client sends can hold a bay
	bay.idle = idle
	if released then
		setDown(bay, "idle")
	end
end

-- An avatar that is not driving and stands over the rink (it got over the rail, or was dropped there) goes to the nearest deck spot.
local function sweepAvatars()
	for _, player in Players:GetPlayers() do
		local humanoid, character = humanoidOf(player)
		local root = rootOf(character)
		if humanoid and root and not bayBySeat[humanoid.SeatPart] then
			local p = root.Position
			if Rules.avatarOnRink(p.X, p.Y, p.Z, Plan) then
				putOnDeck(character, (Rules.nearestExit(Plan, p.X, p.Z)))
			end
		end
	end
end

local function step()
	local now = os.clock()
	local any = false
	for _, bay in bays do
		if bay.car then
			any = true
			if bay.state == "taken" then
				bay.intruderSince = nil
				checkCar(bay, now)
			elseif guardSeat(bay, now) then
				-- Somebody is in the seat of a bay that is not taken: the car is never moved or parked under them (not by the glide's tail, not by
				-- the safety net below, not by the drift rule); guardSeat puts them out after FreeSitterSeconds and the next tick finds the seat empty.
				continue
			elseif bayNeedsPark(bay) then
				-- Empty, and either free but not at its bay (a sit from outside dragged it) or at the end of a glide that waited for the seat to empty.
				park(bay)
			elseif bay.state == "returning" and Rules.returnOverdue(bay.returningAt, now, settings()) then
				-- The delayed steps of release never parked this car (they were overtaken): do it now rather than leave the bay shut. The seat is
				-- known to be empty here (guardSeat above), so the car is never teleported under somebody.
				warn(("BumperCarService: bay %d was still returning %.1f s after its driver left; parking it"):format(bay.index, now - bay.returningAt))
				bay.token += 1 -- any step still waiting is overtaken
				park(bay)
			end
		end
	end
	if any then
		sweepAvatars()
	end
end

-- The 5 Hz loop runs only once a car is wired (a venue without the rink costs nothing).
local function ensureLoop()
	if looping or not started then
		return
	end
	looping = true
	task.spawn(function()
		while started do
			task.wait(1 / settings().TickHz)
			if started then
				local ok, err = pcall(step)
				if not ok then
					warn("BumperCarService: check loop: " .. tostring(err)) -- one bad read must not stop every later check
				end
			end
		end
		looping = false
	end)
end

-- Wiring --------------------------------------------------------------------------------------------------------------------------------
local function wirePost(post: Instance)
	-- Only what stands in the world: a tagged template or a clone in storage is not a bay.
	if not post:IsA("BasePart") or not post:IsDescendantOf(workspace) then
		return
	end
	local bay = bayAt(post:GetAttribute("Bay"))
	if not bay then
		warn("BumperCarService: " .. post:GetFullName() .. " has no valid Bay attribute")
		return
	end
	if bay.post == post then
		return
	end
	local cfg = settings()
	local prompt = post:FindFirstChild("DrivePrompt")
	if not prompt or not prompt:IsA("ProximityPrompt") then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "DrivePrompt"
		prompt.Parent = post
	end
	prompt.ActionText = "Drive"
	prompt.ObjectText = "Bumper car"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = cfg.PromptDistance
	prompt.RequiresLineOfSight = false
	bay.post, bay.prompt = post, prompt
	disconnectAll(bay.postConns)
	table.insert(
		bay.postConns,
		prompt.Triggered:Connect(function(player)
			onDrive(bay, player)
		end)
	)
	refreshPrompt(bay)
end

local function wireCar(car: Instance)
	if not car:IsA("Model") or not car:IsDescendantOf(workspace) or bayByCar[car] then
		return
	end
	local bay = bayAt(car:GetAttribute("Bay"))
	if not bay then
		warn("BumperCarService: " .. car:GetFullName() .. " has no valid Bay attribute")
		return
	end
	local seat = car:FindFirstChild("Seat")
	local puck = car:FindFirstChild("Puck")
	if not seat or not seat:IsA("VehicleSeat") or not puck or not puck:IsA("BasePart") then
		warn("BumperCarService: " .. car:GetFullName() .. ' needs a VehicleSeat "Seat" and a part "Puck"')
		return
	end
	if bay.car and bay.car.Parent then
		warn("BumperCarService: bay " .. bay.index .. " already has a car; ignoring " .. car:GetFullName())
		return
	end
	bayByCar[car] = bay.index
	noteTints(bay, car)
	bayBySeat[seat] = bay.index
	bay.car, bay.seat, bay.puck = car, seat, puck
	bay.parent = car.Parent
	if not bay.home then
		bay.home = car:GetPivot()
	end
	pcall(function()
		car.PrimaryPart = puck
	end)
	seat.CanTouch = false -- sitting on touch would seat anyone who brushed the car; the prompt is the only way in
	bay.state = "free"
	bay.driver, bay.humanoid = nil, nil
	puck.Anchored = true
	car:SetAttribute(settings().DriverAttribute, nil)
	putInGroup(car)
	disconnectAll(bay.carConns)
	table.insert(
		bay.carConns,
		car.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then
				d.CollisionGroup = settings().CollisionGroup
			end
		end)
	)
	table.insert(
		bay.carConns,
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			onOccupant(bay)
		end)
	)
	table.insert(
		bay.carConns,
		car.Destroying:Connect(function()
			BumperCarService._carGone(bay, car, seat)
		end)
	)
	refreshPrompt(bay)
	ensureLoop()
end

-- A car that is destroyed (a script, a void fall) frees its driver and is rebuilt at its bay from the template.
function BumperCarService._carGone(bay, car, seat)
	bayByCar[car] = nil
	bayBySeat[seat] = nil
	local tints = bay.tints or {} -- the destroyed car's colours, noted when it was wired (its children are already gone when Destroying fires)
	local tintAttribute = car:GetAttribute("Tint")
	local wasTaken = bay.state == "taken"
	if wasTaken then
		bay.car = nil -- nothing to glide home
		release(bay, "destroyed")
	end
	bay.car, bay.seat, bay.puck = nil, nil, nil
	bay.state = "free"
	bay.returningAt = nil
	bay.parkPending = false
	bay.token += 1
	bay.saved = nil
	disconnectAll(bay.conns)
	disconnectAll(bay.carConns)
	refreshPrompt(bay)
	task.defer(function()
		if not started or bay.car then
			return
		end
		local template = ServerStorage:FindFirstChild(TEMPLATE_NAME)
		if not template or not bay.home then
			warn(("BumperCarService: bay %d lost its car and there is no %s to rebuild it"):format(bay.index, TEMPLATE_NAME))
			return
		end
		local fresh = template:Clone()
		fresh.Name = car.Name
		fresh:SetAttribute("Bay", bay.index)
		fresh:SetAttribute("Tint", tintAttribute)
		for name, color in tints do
			local part = fresh:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				part.Color = color
			end
		end
		fresh:PivotTo(bay.home)
		fresh.Parent = if bay.parent and bay.parent.Parent then bay.parent else workspace
		pcall(function()
			CollectionService:AddTag(fresh, settings().CarTag)
		end)
		wireCar(fresh) -- a no-op if the tag signal already did
	end)
end

-- Public ------------------------------------------------------------------------------------------------------------------------------------
-- Tests only: a bay's record (the scenario overtakes a bay's delayed steps by changing its token).
function BumperCarService._bay(index: number)
	return bays[index]
end

function BumperCarService.start()
	if started then
		return
	end
	started = true
	local cfg = settings()
	setupCollision()

	for _, post in CollectionService:GetTagged(cfg.BayTag) do
		wirePost(post)
	end
	for _, car in CollectionService:GetTagged(cfg.CarTag) do
		wireCar(car)
	end
	table.insert(globalConns, CollectionService:GetInstanceAddedSignal(cfg.BayTag):Connect(wirePost))
	table.insert(globalConns, CollectionService:GetInstanceAddedSignal(cfg.CarTag):Connect(wireCar))
	table.insert(
		globalConns,
		Players.PlayerRemoving:Connect(function(player)
			local bay = drivers[player]
			if bay then
				release(bay, "left")
			end
			noticeToken[player] = nil
		end)
	)
end

-- Stops the loop (tests, a hot reload); wired cars keep their state.
function BumperCarService.stop()
	started = false
	for key, conn in globalConns do
		conn:Disconnect()
		globalConns[key] = nil
	end
end

-- The current state of every bay and the problems found, as plain data (DevCommands encodes it as JSON for the rehearsal).
function BumperCarService.audit()
	local cfg = settings()
	local problems = {}
	local function problem(text: string)
		table.insert(problems, text)
	end
	local rows = {}
	local wiredCars = 0
	for index = 1, cfg.Cars do
		local bay = bays[index]
		local row = { index = index, wired = bay ~= nil and bay.car ~= nil }
		if bay and bay.car then
			wiredCars += 1
			row.state = bay.state
			row.hasPost = bay.post ~= nil
			row.promptEnabled = bay.prompt ~= nil and bay.prompt.Enabled
			row.anchored = bay.puck.Anchored
			row.driver = bay.driver and bay.driver.Name or nil
			row.owner = if bay.owner then bay.owner.Name else "server"
			row.group = bay.puck.CollisionGroup
			row.rides = bay.rides
			row.evictions = bay.evictions
			row.lastExit = bay.lastExit
			row.lastStrike = bay.lastStrike
			row.lastReads = bay.lastReads
			if not bay.post or not bay.prompt then
				problem(("bay %d has no post or Drive prompt"):format(index))
			end
			if row.group ~= cfg.CollisionGroup then
				problem(("car %d is in collision group %s, not %s"):format(index, tostring(row.group), cfg.CollisionGroup))
			end
			local shouldPrompt = Rules.promptOn(bay.state, cfg.Enabled)
			if bay.prompt and bay.prompt.Enabled ~= shouldPrompt then
				problem(("bay %d prompt is %s while the bay is %s"):format(index, tostring(bay.prompt.Enabled), bay.state))
			end
			if bay.state == "free" then
				if not bay.puck.Anchored then
					problem(("parked car %d is not anchored"):format(index))
				end
				if bay.home and (bay.puck.Position - bay.home.Position).Magnitude > 0.5 then
					problem(("parked car %d is not at its bay"):format(index))
				end
			end
		else
			problem(("bay %d has no car"):format(index))
		end
		table.insert(rows, row)
	end
	return {
		enabled = cfg.Enabled,
		cars = wiredCars,
		expected = cfg.Cars,
		bays = rows,
		problems = problems,
		ok = #problems == 0,
	}
end

-- Studio only (the rehearsal's bumper_bounce row): cars 1 and 2 are stood in the rink's middle facing each other, 10 studs apart, and sent at each
-- other at `speed` studs/s with the server owning both (the driver's LinearVelocity is the client's, P4). The engine's own bounce (the puck's
-- elasticity) is what is measured here: when the velocities along x reverse, whether both cars stay upright and how fast the fastest was. The cars
-- are then parked again. Returns plain data.
local function bounceTest()
	local cfg = settings()
	local a, b = bays[1], bays[2]
	if not (a and b and a.car and b.car and a.state == "free" and b.state == "free") then
		return { error = "bays 1 and 2 are not both wired and free" }
	end
	local speed = cfg.BounceTestSpeed
	local inner = Plan.Inner
	local cx, cz = (inner.minX + inner.maxX) / 2, (inner.minZ + inner.maxZ) / 2
	local half = cfg.BounceTestGap / 2
	for _, bay in { a, b } do
		bay.state = "returning" -- out of the prompt and the 5 Hz loop while the test runs
		bay.token += 1
		refreshPrompt(bay)
	end
	local y = a.home.Position.Y
	local carA, carB = a.car, b.car -- a car destroyed meanwhile is rebuilt as a new Model, which the bay then points at
	local function intact(): boolean
		return a.car == carA and b.car == carB and a.puck ~= nil and a.puck.Parent ~= nil and b.puck ~= nil and b.puck.Parent ~= nil
	end
	-- Start from rest whatever the last ride left behind: a car still ghosted, a stale seat weld, a car still moving.
	for _, bay in { a, b } do
		unghost(bay)
		clearStaleWeld(bay.seat)
		stopMotion(bay)
		bay.puck.AssemblyLinearVelocity = Vector3.zero
		bay.puck.AssemblyAngularVelocity = Vector3.zero
	end
	local gap = cfg.BounceTestGap - cfg.PuckDiameter
	local result: any = { speed = speed, contactAt = gap / (2 * speed), maxSpeed = 0, upA = 1, upB = 1 }
	local startA, startB = 0, 0
	-- Puts the two cars face to face, hands them to the server, WAITS for that to settle and only then sends them at each other. Seen in the engine: the
	-- first bounce after a player had ridden these cars showed two cars still at 12 and -12 studs/s with no contact (the second and later ones were
	-- fine), so a speed set in the same breath as the unanchoring and the hand-over is not trusted. Returns false when a car was destroyed meanwhile.
	local function launch(): boolean
		a.car:PivotTo(CFrame.new(cx - half, y, cz) * a.home.Rotation) -- the home rotation: a bare CFrame.new would lay the cylinder on its side
		b.car:PivotTo(CFrame.new(cx + half, y, cz) * b.home.Rotation)
		a.puck.Anchored, b.puck.Anchored = false, false
		setOwner(a, nil) -- the server drives this test, whoever last drove these cars
		setOwner(b, nil)
		task.wait(cfg.BounceTestSettleSeconds)
		if not intact() then
			return false
		end
		a.puck.AssemblyLinearVelocity = Vector3.new(speed, 0, 0)
		b.puck.AssemblyLinearVelocity = Vector3.new(-speed, 0, 0)
		startA, startB = a.puck.Position.X, b.puck.Position.X
		return true
	end
	local destroyedText = "a car was destroyed during the test" -- the bays are put back below (_carGone has rebuilt or will rebuild the car)
	local samples, relaunches = 0, 0
	if not launch() then
		result.error = destroyedText
	end
	local start = os.clock() -- the speed was set just now (after the settle): reversal times are counted from here
	while not result.error and samples < cfg.BounceTestSamples do
		samples += 1
		task.wait(cfg.BounceTestStep)
		if not intact() then
			result.error = destroyedText
			break
		end
		local va, vb = a.puck.AssemblyLinearVelocity, b.puck.AssemblyLinearVelocity
		result.maxSpeed = math.max(result.maxSpeed, Vector3.new(va.X, 0, va.Z).Magnitude, Vector3.new(vb.X, 0, vb.Z).Magnitude)
		result.upA = math.min(result.upA, uprightOf(a)) -- the Seat's up, not the puck's (an upright cylinder built on its side: see uprightOf)
		result.upB = math.min(result.upB, uprightOf(b))
		result.endA, result.endB = va.X, vb.X -- the last readings, for a failing row to show
		-- how far each car got toward the other at most (a velocity reading is no proof of movement: a car that never moved can still report the speed it was given)
		result.movedA = math.max(result.movedA or 0, a.puck.Position.X - startA)
		result.movedB = math.max(result.movedB or 0, startB - b.puck.Position.X)
		if samples == 1 and relaunches < cfg.BounceTestRelaunches then
			local wanted = speed * cfg.BounceTestStep * cfg.BounceTestMinMove
			if result.movedA < wanted or result.movedB < wanted then
				-- The launch did not take (a car that has not moved is not a car that bounced): do it again and say so.
				relaunches += 1
				result.relaunched = relaunches
				if not launch() then
					result.error = destroyedText
					break
				end
				samples = 0
				start = os.clock()
				result.maxSpeed, result.upA, result.upB, result.movedA, result.movedB = 0, 1, 1, 0, 0
			end
		end
		if not result.reversedAt and va.X < -0.1 and vb.X > 0.1 then
			result.reversedAt = os.clock() - start
		end
	end
	if not result.reversedAt and not result.error then
		-- Two cars that passed through each other: say what could have stopped them touching, so the row names it (seen once, right after a car was rebuilt).
		local why = {}
		for name, bay in { A = a, B = b } do
			if bay.puck and bay.puck.Parent then
				if not bay.puck.CanCollide then
					table.insert(why, name .. " puck CanCollide is off")
				end
				if bay.puck.CollisionGroup ~= cfg.CollisionGroup then
					table.insert(why, name .. " puck is in group " .. tostring(bay.puck.CollisionGroup))
				end
				if bay.puck.Anchored then
					table.insert(why, name .. " puck is anchored")
				end
				local root = bay.puck.AssemblyRootPart
				if root and root.Anchored then
					table.insert(why, name .. " is welded to an anchored part (" .. root:GetFullName() .. ")")
				end
				local okOwner, owner = pcall(function()
					return bay.puck:GetNetworkOwner()
				end)
				if okOwner and owner then
					table.insert(why, name .. " is owned by " .. owner.Name)
				end
				local okJoints, joints = pcall(function()
					return bay.puck:GetConnectedParts(true)
				end)
				if okJoints then
					for _, part in joints do
						if not part:IsDescendantOf(bay.car) then
							table.insert(why, name .. " is joined to " .. part:GetFullName())
							break
						end
					end
				end
				for _, d in bay.car:GetDescendants() do
					if d:IsA("BasePart") and d ~= bay.puck and d.Anchored then
						table.insert(why, name .. " " .. d.Name .. " is anchored")
						break
					end
				end
			end
		end
		result.noContact = if #why > 0 then table.concat(why, ", ") else "no cause found"
	end
	for i, bay in { a, b } do
		if bay.car == (if i == 1 then carA else carB) and bay.puck and bay.puck.Parent then
			bay.puck.AssemblyLinearVelocity = Vector3.zero
			bay.puck.AssemblyAngularVelocity = Vector3.zero
			bay.puck.Anchored = true
			bay.car:PivotTo(bay.home)
		end
		bay.state = "free" -- (a destroyed car's bay was already freed by _carGone; a rebuilt car is already parked)
		bay.token += 1
		refreshPrompt(bay)
	end
	return result
end

-- Studio shortcuts: "drive" seats the player through the same handler the prompt calls (the interaction audit); "bounce" runs the head-on test
-- above; "destroy" removes car n so the rebuild from the template can be seen.
function BumperCarService.dev(action: string, player: Player?, index: any)
	if action == "bounce" then
		return bounceTest()
	elseif action == "destroy" then
		local bay = bayAt(index)
		if not bay or not bay.car then
			return false
		end
		bay.car:Destroy()
		return true
	end
	if action == "drive" then
		local bay = bayAt(index)
		if not bay or not player then
			return false
		end
		return onDrive(bay, player)
	end
	return nil
end

return BumperCarService
