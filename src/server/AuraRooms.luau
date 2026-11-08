--!nonstrict
-- The private aura rings and the stand-ins (docs/cards/aura-private-arena.md). MogService stays the rules owner;
-- this module only
--   * builds a ring from AuraRoomPlan the first time its index is claimed, and keeps the pool (a casual battle
--     claims one, a rematch keeps it, the end releases it);
--   * makes and removes the idle stand-in of a player who is away in a ring, and the still copy of their pet;
--   * clones a regular's rig into the ring (the real rig stays in the arcade, idling);
--   * runs the sweep that makes sure nobody is trapped: a player in a ring with no live battle is sent back,
--     a battle past MaxSessionSeconds is ended, a stand-in nothing holds is removed.
-- Rings live in Workspace.AuraRooms, far from the venue (never in Workspace.Venue, never in a venue backup);
-- stand-ins in Workspace.AuraStandIns. Nothing here pays tickets or touches saved data.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local AuraRoomPlan = require(Shared.AuraRoomPlan)
local AuraStandIn = require(Shared.AuraStandIn)
local Config = require(Shared.Config)
local VenuePalette = require(Shared.VenuePalette)

local AuraRooms = {}

local cfg = Config.AuraRooms
local scfg = Config.AuraStandIn

local pool = AuraRoomPlan.newPool(cfg.MaxRooms)
local book = AuraStandIn.newBook(scfg.MaxActive)
local built: { [number]: Model } = {}
local sessions: { [number]: { startedAt: number, claimedAt: number, onTimeout: ((number) -> ())?, timedOut: boolean, timedOutAt: number } } = {}
local rigs: { [number]: { Model } } = {}
local strandedSince: { [Player]: number } = {}
local strandTries: { [Player]: number } = {}
local plan: any = nil
-- MogService: is this player held by a ring battle, and is a respawn going to put them back? (inBattle, pendingReturn)
local probe: (Player) -> (boolean, boolean) = function(_player: Player)
	return false, false
end

local function folder(name: string): Folder
	local found = workspace:FindFirstChild(name)
	if found then
		return found
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	return f
end

-- The rings -------------------------------------------------------------------------------------------

local function buildRoom(index: number): Model
	local existing = built[index]
	if existing and existing.Parent then
		return existing
	end
	plan = plan or AuraRoomPlan.build(cfg)
	local origin = AuraRoomPlan.origin(index, cfg)
	local model = Instance.new("Model")
	model.Name = "AuraRoom" .. index
	model:SetAttribute("AuraRoom", index)
	local byName = {}
	for _, spec in plan.parts do
		local p = Instance.new("Part")
		p.Name = spec.name
		p.Anchored = true
		p.CastShadow = false
		p.Material = Enum.Material[spec.material]
		p.Color = VenuePalette.color(spec.token) or Color3.new(1, 0, 1)
		p.Size = spec.size
		local cf = CFrame.new(origin + spec.pos) * CFrame.Angles(0, math.rad(spec.yaw), 0)
		if spec.shape == "Disc" then
			p.Shape = Enum.PartType.Cylinder
			cf = cf * CFrame.Angles(0, 0, math.rad(90)) -- lay the cylinder flat: its axis is Y
		end
		p.CFrame = cf
		-- Floor, walls and roof are solid and can be raycast (the camera pulls in off the wall); the neon and the truss are looks.
		local solid = spec.name == "Floor" or spec.name == "Roof" or string.sub(spec.name, 1, 4) == "Wall"
		p.CanCollide = solid
		p.CanQuery = solid
		p.CanTouch = false
		if spec.mark then
			p:SetAttribute("Contestant", spec.mark)
		end
		p.Parent = model
		byName[spec.name] = p
	end
	for _, spec in plan.lights do
		local host = byName[spec.on]
		if host then
			local light = Instance.new("PointLight")
			light.Name = spec.name
			light.Color = VenuePalette.color(spec.token) or Color3.new(1, 1, 1)
			light.Brightness = spec.brightness
			light.Range = spec.range
			light.Shadows = false
			light.Parent = host
		end
	end
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the ring arrives whole
	end)
	model.Parent = folder(cfg.FolderName)
	built[index] = model
	return model
end

function AuraRooms.enabled(): boolean
	return cfg.Enabled == true
end

function AuraRooms.full(): boolean
	return pool:full()
end

-- Claims the lowest free ring and builds it on first use. Returns the ring's index and its two floor marks, or
-- nil when rings are switched off, all are busy or the build failed (nobody is moved then).
-- `onTimeout(index)` runs once if the battle outlives MaxSessionSeconds.
function AuraRooms.claim(owner: any, onTimeout: ((number) -> ())?): (number?, { Vector3 }?)
	if not cfg.Enabled then
		return nil, nil
	end
	local index = pool:claim(owner)
	if not index then
		return nil, nil
	end
	local ok, err = pcall(buildRoom, index)
	if not ok then
		warn("[AuraRooms] could not build ring", index, err)
		pool:release(index)
		return nil, nil
	end
	sessions[index] = { startedAt = os.clock(), claimedAt = os.clock(), onTimeout = onTimeout, timedOut = false, timedOutAt = 0 }
	return index, AuraRoomPlan.marks(index, cfg)
end

-- A rematch starts the session clock again.
function AuraRooms.renew(index: number)
	local s = sessions[index]
	if s then
		s.startedAt = os.clock()
		s.timedOut = false
	end
end

function AuraRooms.release(index: number)
	sessions[index] = nil
	local list = rigs[index]
	rigs[index] = nil
	if list then
		for _, rig in list do
			pcall(function()
				rig:Destroy()
			end)
		end
	end
	pool:release(index)
end

function AuraRooms.marksOf(index: number): { Vector3 }
	return AuraRoomPlan.marks(index, cfg)
end

function AuraRooms.roomModel(index: number): Model?
	return built[index]
end

-- Cloning --------------------------------------------------------------------------------------------

-- `anchorAll`: anchor every part (a pet copy); otherwise only the root is anchored so the idle animation can play.
local function stripped(source: Model, anchorAll: boolean?): Model?
	local wasArchivable = source.Archivable
	source.Archivable = true
	local ok, clone = pcall(function()
		return source:Clone()
	end)
	source.Archivable = wasArchivable
	if not ok or not clone then
		return nil
	end
	for _, d in clone:GetDescendants() do
		if AuraStandIn.shouldStrip(d.ClassName) then
			d:Destroy()
		end
	end
	for _, d in clone:GetDescendants() do
		for _, tag in CollectionService:GetTags(d) do
			CollectionService:RemoveTag(d, tag)
		end
		for key in d:GetAttributes() do
			d:SetAttribute(key, nil)
		end
		if d:IsA("BasePart") then
			for prop, value in AuraStandIn.PartProps do
				d[prop] = value
			end
			d.Anchored = anchorAll == true or d.Name == AuraStandIn.AnchorOnly
		end
	end
	for _, tag in CollectionService:GetTags(clone) do
		CollectionService:RemoveTag(clone, tag)
	end
	for key in clone:GetAttributes() do
		clone:SetAttribute(key, nil)
	end
	pcall(function()
		clone.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- a distant client never sees half a stand-in
	end)
	return clone
end

-- The avatar's own idle animation id (cosmetics may swap it), else the default R15 idle.
local function idleIdOf(model: Model): string
	local animate = model:FindFirstChild("Animate")
	local idle = animate and animate:FindFirstChild("idle")
	local first = idle and idle:FindFirstChild("Animation1")
	if first and first:IsA("Animation") and first.AnimationId ~= "" then
		return first.AnimationId
	end
	return scfg.IdleAnimation
end

local function playIdle(clone: Model, animationId: string)
	pcall(function()
		local humanoid = clone:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator") -- without one the stand-in would stand in a T-pose, which gives the battle away
			animator.Parent = humanoid
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId
		local track = animator:LoadAnimation(animation)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Idle
		track:Play(0)
	end)
end

-- The floor under a flat spot, for a seated avatar that steps out: the root stands `lift` above it.
local function dropToFloor(spot: CFrame, character: Model): CFrame
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local lift = (if humanoid then humanoid.HipHeight else 2) + (if root then root.Size.Y / 2 else 1)
	local ok, hit = pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, folder(scfg.FolderName) }
		return workspace:Raycast(spot.Position + Vector3.new(0, 4, 0), Vector3.new(0, -24, 0), params)
	end)
	if ok and hit then
		return spot - spot.Position + Vector3.new(spot.Position.X, hit.Position.Y + lift, spot.Position.Z)
	end
	return spot - Vector3.new(0, 1, 0)
end

local function petOf(player: Player): Instance?
	local pets = workspace:FindFirstChild("Pets")
	return pets and pets:FindFirstChild(player.Name .. "_Pet")
end

local function stillPetCopy(player: Player): Instance?
	local pet = petOf(player)
	if pet and pet:IsA("Model") then
		return stripped(pet, true)
	elseif pet and pet:IsA("BasePart") then
		-- A primitive pet is one Part: wrap it so it is cloned and stripped like a model.
		local holder = Instance.new("Model")
		local wasArchivable = pet.Archivable
		pet.Archivable = true
		local ok, part = pcall(function()
			return pet:Clone()
		end)
		pet.Archivable = wasArchivable
		if not ok or not part then
			holder:Destroy()
			return nil
		end
		part.Parent = holder
		local copy = stripped(holder, true)
		holder:Destroy()
		return copy
	end
	return nil
end

-- Keeps a pet from streaking across the hall: after the avatar moves, the pet is placed beside it at once.
function AuraRooms.followPet(player: Player, cf: CFrame)
	local pet = petOf(player)
	if not pet then
		return
	end
	pcall(function()
		local home = if Config.PetMotion then Config.PetMotion.Home else Vector3.new(2, 1, 2)
		-- The pet body is client-owned and follows the avatar by a constraint: take the server's word for its place for a
		-- moment (no owner), put it beside the avatar, and give it back, so it never streaks across the hall or snaps back.
		local bodies = {}
		for _, d in if pet:IsA("BasePart") then { pet } else pet:GetDescendants() do
			if d:IsA("BasePart") and not d.Anchored then
				table.insert(bodies, d)
				pcall(function()
					d:SetNetworkOwner(nil)
				end)
			end
		end
		pet:PivotTo(cf * CFrame.new(home))
		for _, d in bodies do
			d.AssemblyLinearVelocity = Vector3.zero
			d.AssemblyAngularVelocity = Vector3.zero
		end
		task.delay(0.25, function()
			for _, d in bodies do
				if d.Parent and player.Parent then
					pcall(function()
						d:SetNetworkOwner(player)
					end)
				end
			end
		end)
	end)
end

-- The stand-in ---------------------------------------------------------------------------------------

local function destroyStandIn(userId: number)
	local entry = book:remove(userId)
	if not entry then
		return
	end
	for _, inst in { entry.model, entry.pet } do
		if inst then
			pcall(function()
				inst:Destroy()
			end)
		end
	end
end

-- Takes a player out of their seat before a long move: the seat's weld would otherwise pull them back, or leave the
-- avatar in the Seated state in the ring.
function AuraRooms.standUp(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	pcall(function()
		local seat = humanoid.SeatPart
		humanoid.Sit = false
		if seat then
			local weld = seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
		end
	end)
end

-- Waits (at most ReturnStreamSeconds) for the surroundings of `spot` to stream in around a player who is about to be moved
-- there, so the way home is not a fall into nothing. Yields; a no-op when streaming is off.
function AuraRooms.streamHome(player: Player, spot: CFrame?)
	if not spot or not workspace.StreamingEnabled or not player.Parent then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(spot.Position, cfg.ReturnStreamSeconds)
	end)
end

-- Called just before an avatar is moved to a ring: makes the stand-in at the spot the player leaves from and
-- returns that spot (where they come back to). With no stand-in made (off, a cabinet, a cap, a failed clone)
-- the spot is still returned and the battle goes on.
function AuraRooms.depart(player: Player, character: Model): CFrame
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local seated = humanoid ~= nil and (humanoid.Sit or humanoid.SeatPart ~= nil)
	local spot = AuraStandIn.standSpot(character:GetPivot(), seated, scfg.SeatStepOutStuds)
	if seated then
		spot = dropToFloor(spot, character)
	end
	local ok = AuraStandIn.eligible({
		enabled = scfg.Enabled and cfg.Enabled,
		inGame = player:GetAttribute("InGame") == true,
		entrant = false, -- MogService refuses a tournament entrant before it gets here
		hasStandIn = book:has(player.UserId),
		bodyReady = root ~= nil and humanoid ~= nil and humanoid.Health > 0,
		active = book:count(),
		max = scfg.MaxActive,
	})
	if not ok then
		return spot
	end
	local clone = stripped(character)
	if not clone then
		return spot
	end
	local idleId = idleIdOf(character)
	local cloneHumanoid = clone:FindFirstChildOfClass("Humanoid")
	if cloneHumanoid then
		cloneHumanoid.DisplayName = player.DisplayName -- the name tag, and nothing else about the battle
		cloneHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		cloneHumanoid.Sit = false
		-- Without this the Humanoid's state machine turns CanCollide back on for the limbs, and a player could bump into the
		-- stand-in (found by the Studio rehearsal, row standin_present). The Animator still plays the idle animation.
		cloneHumanoid.EvaluateStateMachine = false
	end
	clone.Name = "StandIn" .. player.UserId
	local aura = AuraStandIn.frozenAura(player:GetAttribute("Aura"))
	if aura then
		clone:SetAttribute(AuraStandIn.AuraAttribute, aura)
		-- the title row over the player's head stays too (frozen with the number, so a rung reached in the battle shows nothing)
		clone:SetAttribute("AuraRung", player:GetAttribute("AuraRung"))
	end
	clone:PivotTo(spot)
	local pet = stillPetCopy(player)
	local parent = folder(scfg.FolderName)
	clone.Parent = parent
	-- The Humanoid turns the torso's collision on once more as the clone enters the world: put it off again, now that the
	-- state machine is off it stays off.
	for _, d in clone:GetDescendants() do
		if d:IsA("BasePart") then
			for prop, value in AuraStandIn.PartProps do
				d[prop] = value
			end
		end
	end
	if pet then
		pet.Parent = parent
	end
	playIdle(clone, idleId)
	book:add(player.UserId, { model = clone, pet = pet, spot = spot, player = player, at = os.clock(), idleSince = nil })
	return spot
end

-- Called when the avatar is back: the stand-in goes in the same step.
function AuraRooms.arrive(player: Player)
	destroyStandIn(player.UserId)
	strandedSince[player] = nil
	strandTries[player] = nil
end

-- Called when nothing will return the player to the spot any more (they left the server).
function AuraRooms.remove(userId: number)
	destroyStandIn(userId)
end

function AuraRooms.standInOf(userId: number): Model?
	local entry = book:get(userId)
	return entry and entry.model
end

-- Where a player's stand-in stands (a regular faces it), or nil.
function AuraRooms.standInPosition(userId: number): Vector3?
	local entry = book:get(userId)
	return entry and entry.spot.Position
end

-- A regular's rig for the ring: a still clone placed on its mark, facing the other mark. The real rig stays in
-- the arcade. The clone is destroyed with the ring's release.
function AuraRooms.cloneRig(index: number, source: Model, mark: Vector3, facing: Vector3): Model?
	local clone = stripped(source)
	if not clone then
		return nil
	end
	local root = clone:FindFirstChild("HumanoidRootPart")
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	local lift = (if humanoid then humanoid.HipHeight else 2) + (if root then root.Size.Y / 2 else 1)
	local at = Vector3.new(mark.X, mark.Y + lift, mark.Z)
	clone:PivotTo(CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z)))
	clone.Name = source.Name .. "_Ring"
	clone.Parent = built[index] or folder(cfg.FolderName)
	rigs[index] = rigs[index] or {}
	table.insert(rigs[index], clone)
	return clone
end

-- Starts moving the return spot's surroundings in for a player who is about to go home.
function AuraRooms.prefetch(player: Player, spot: CFrame?)
	if not spot or not workspace.StreamingEnabled or not player.Parent then
		return
	end
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(spot.Position, cfg.ReturnStreamSeconds)
		end)
	end)
end

-- The sweep: nobody is trapped ------------------------------------------------------------------------

local function spawnCFrame(): CFrame?
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return spawn and CFrame.new(spawn.Position + Vector3.new(0, 5, 0))
end

local function respawn(player: Player)
	task.spawn(function()
		pcall(function()
			(player :: any):LoadCharacter()
		end)
	end)
end

-- Sends a player who is in a ring with no battle home: to the spot the stand-in holds, else the spawn; a second
-- failure respawns them.
local function returnStranded(player: Player)
	local tries = (strandTries[player] or 0) + 1
	strandTries[player] = tries
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root then
		return
	end
	if tries >= 2 then
		respawn(player)
		destroyStandIn(player.UserId)
		return
	end
	local entry = book:get(player.UserId)
	local target = if entry then entry.spot else spawnCFrame()
	if not target then
		respawn(player)
		destroyStandIn(player.UserId)
		return
	end
	AuraRooms.standUp(character)
	AuraRooms.streamHome(player, target)
	if not player.Parent or player.Character ~= character then
		return -- they left or respawned while the surroundings streamed in
	end
	local moved = pcall(function()
		character:PivotTo(target)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)
	if not moved then
		respawn(player) -- the avatar cannot be moved: a fresh one spawns at the normal spawn
		destroyStandIn(player.UserId)
		return
	end
	AuraRooms.followPet(player, target)
	destroyStandIn(player.UserId)
end

function AuraRooms.sweep(now: number)
	-- A battle that ran too long ends (MogService decides how).
	for index, s in sessions do
		-- Too long since the last rematch, or too long since the ring was claimed at all (rematches cannot hold a ring
		-- for ever); a handler that did not end the battle is asked again every TimeoutRetrySeconds.
		local expired = now - s.startedAt > cfg.MaxSessionSeconds or now - s.claimedAt > cfg.MaxRingSeconds
		if expired and (not s.timedOut or now - s.timedOutAt > cfg.TimeoutRetrySeconds) then
			s.timedOut = true
			s.timedOutAt = now
			if s.onTimeout then
				task.spawn(function()
					local ok, err = pcall(s.onTimeout, index)
					if not ok then
						warn("[AuraRooms] timeout handler failed:", err)
					end
				end)
			end
		end
	end
	-- Stand-ins nothing holds.
	local grace = scfg.OrphanGraceSeconds
	for _, id in book:ids() do
		local entry = book:get(id)
		local player = entry.player
		local present = player.Parent ~= nil
		local inBattle, pending = probe(player)
		if inBattle then
			entry.idleSince = nil
		elseif entry.idleSince == nil then
			entry.idleSince = now
		end
		local remove = AuraStandIn.shouldRemove({
			ownerPresent = present,
			inBattle = inBattle,
			pendingReturn = pending,
			idleFor = if entry.idleSince then now - entry.idleSince else 0,
			grace = grace,
			pendingMax = Config.MogCutscene.ReturnPendingSeconds + grace,
		})
		if remove then
			destroyStandIn(id)
		end
	end
	-- Anyone standing in a ring without a battle.
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local index = if root then AuraRoomPlan.indexAt(root.Position, cfg) else nil
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local dead = humanoid ~= nil and humanoid.Health <= 0
		if index then
			local inBattle, pending = probe(player)
			if inBattle or pending or dead then
				-- Held by a battle, waiting to be put back on respawn, or dead and about to respawn: not stranded.
				strandedSince[player] = nil
			else
				strandedSince[player] = strandedSince[player] or now
				if now - strandedSince[player] >= cfg.StrandGraceSeconds then
					strandedSince[player] = now
					-- Off the sweep's thread: a return waits for streaming and a respawn yields, and neither may hold up the others.
					task.spawn(returnStranded, player)
				end
			end
		else
			strandedSince[player] = nil
			strandTries[player] = nil
		end
	end
end

-- MogService tells the sweep how to ask "is this player held by a ring battle?".
function AuraRooms.setProbe(fn: (Player) -> (boolean, boolean))
	probe = fn
end

function AuraRooms.stats(): { built: number, used: number, standIns: number }
	local n = 0
	for _, m in built do
		if m.Parent then
			n += 1
		end
	end
	return { built = n, used = pool:used(), standIns = book:count() }
end

local started = false

function AuraRooms.start()
	if started then
		return
	end
	started = true
	Players.PlayerRemoving:Connect(function(player)
		destroyStandIn(player.UserId)
		strandedSince[player] = nil
		strandTries[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(cfg.SweepSeconds)
			local ok, err = pcall(AuraRooms.sweep, os.clock())
			if not ok then
				warn("[AuraRooms] sweep failed:", err)
			end
		end
	end)
end

return AuraRooms
