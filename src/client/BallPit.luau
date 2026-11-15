--!nonstrict
-- The Party Room's ball pit on this client (card ball-pit, R-0045). Free play: no tickets, no prompt, no remote.
--
--  * Wading (P1): inside the kerb the local R15 avatar sinks (HipHeight lowered by up to SinkDepth over the shallow band) and
--    walks at WadeSpeedMultiplier. The speed goes through the player attribute PitWade, which Sprint multiplies in. Everything
--    is put back at once when the avatar sits, joins a game, dies, respawns, jumps more than RestoreTeleportStuds in a frame or
--    the pit streams out, and within SinkTweenSeconds when it simply walks out; a script error restores too.
--  * Splash (P2): this client builds its own LooseBalls (anchored, no collision, one fixed seed so everyone sees the same bed)
--    and one ParticleEmitter, and watches every character over the pit. A landing (Shared/BallPitSim) makes the balls near it
--    hop, one burst of ball-coloured bits and one soft plastic pop (Sfx, an existing sound), all throttled per client so a crowd
--    of 24 never costs more than 3 bursts and 3 sounds a second. Nothing is networked: every client sees the same characters.
--
-- The decisions are Shared/BallPitPlan's and Shared/BallPitSim's (pure, tested in Lune). The model is Workspace.Venue.BallPit
-- (tag Config.BallPit.Tag), built by the server; its parts are the whole server footprint. The local balls hang under it, so
-- they go when the pit streams out. Studio only: set the workspace attribute BallPitStorm to true for StormPlayers fake landers
-- (one landing each per second), to measure the crowd throttle and the phone frame time.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local BallPitPlan = require(Shared.BallPitPlan)
local BallPitSim = require(Shared.BallPitSim)
local Config = require(Shared.Config)
local VenueLayout = require(Shared.VenueLayout)
local VenuePalette = require(Shared.VenuePalette)
local Sfx = require(script.Parent.Sfx)

local BallPit = {}

local cfg = Config.BallPit
local player = Players.LocalPlayer

local started = false
local pits: { [Instance]: boolean? } = {} -- the tagged models that are in the world now
local geometry: any = nil -- BallPitPlan.geometry of the layout's pit, set in start()
local sink = 0 -- the studs the avatar is lowered by right now
local baseHip: number? = nil -- the HipHeight the avatar had before we lowered it (nil while we hold nothing)
local heldHumanoid: Humanoid? = nil
local lastPosition: Vector3? = nil

-- The splash (P2): this client's own balls and emitter, while a pit is in the world.
local visuals: any = nil -- { folder, balls, host, emitter, active }
local tracker = BallPitSim.newTracker(cfg)
local throttle = BallPitSim.newThrottle(cfg)
local rng = Random.new(cfg.Seed)
local lastBallStep = 0
local stormPrevious: number? = nil
local effectsOff = false -- set when the splash step failed: no more balls this session

local function pitIsHere(): boolean
	return next(pits) ~= nil
end

-- Puts the avatar's height and speed back (the one place that does it).
local function restore()
	if baseHip and heldHumanoid and heldHumanoid.Parent then
		heldHumanoid.HipHeight = baseHip
	end
	baseHip = nil
	heldHumanoid = nil
	sink = 0
	if player:GetAttribute("PitWade") ~= nil then
		player:SetAttribute("PitWade", nil)
	end
end

local function wadeStep(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (pitIsHere() and humanoid and root) then
		restore()
		lastPosition = nil
		return
	end
	local position = root.Position
	local moved = if lastPosition then (position - lastPosition).Magnitude else 0
	lastPosition = position
	if heldHumanoid and heldHumanoid ~= humanoid then
		baseHip = nil -- a new character: its HipHeight is its own
		heldHumanoid = nil
		sink = 0
	end
	-- Far from the pit and holding nothing: nothing to do (the common case, one comparison a frame).
	if not baseHip and sink == 0 and not BallPitPlan.inOuter(geometry, position.X, position.Z, 2) then
		if player:GetAttribute("PitWade") ~= nil then
			player:SetAttribute("PitWade", nil) -- an R6 avatar that was wading and then left far at once
		end
		return
	end
	local wade = BallPitPlan.wade(geometry, {
		x = position.X,
		z = position.Z,
		r15 = humanoid.RigType == Enum.HumanoidRigType.R15,
		sitting = humanoid.Sit,
		inGame = player:GetAttribute("InGame") == true,
		alive = humanoid.Health > 0,
		moved = moved,
	}, cfg)
	if wade.instant then
		restore()
		return
	end
	sink = BallPitPlan.stepSink(sink, wade.sink, dt, cfg)
	if sink > 0 then
		local base = baseHip or humanoid.HipHeight
		baseHip = base
		heldHumanoid = humanoid
		humanoid.HipHeight = BallPitPlan.hipFor(base, sink, cfg)
	elseif baseHip then
		humanoid.HipHeight = baseHip
		baseHip = nil
		heldHumanoid = nil
	end
	local speed = if wade.speed < 1 then wade.speed else nil
	if player:GetAttribute("PitWade") ~= speed then
		player:SetAttribute("PitWade", speed)
	end
end

-- The splash ------------------------------------------------------------------------------------------------------------------

local function colourOf(name: string): Color3
	return VenuePalette.color(name) or VenuePalette.Orange
end

-- Builds this client's balls and emitter under the pit model (they go with it when it streams out).
local function buildVisuals(model: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LocalBalls"
	local balls = BallPitSim.newBalls(BallPitPlan.ballHomes(geometry, cfg))
	for _, ball in balls do
		local part = Instance.new("Part")
		part.Name = "Ball"
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * cfg.BallDiameter
		part.Material = Enum.Material.SmoothPlastic
		part.Color = colourOf(ball.home.colour)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Position = Vector3.new(ball.home.x, ball.home.y, ball.home.z)
		part.Parent = folder
		ball.part = part
	end
	-- One emitter on an invisible anchor part, moved to each landing. No light, no Neon: a plain, quick, soft burst.
	local host = Instance.new("Part")
	host.Name = "SplashHost"
	host.Size = Vector3.one * 0.2
	host.Transparency = 1
	host.Anchored = true
	host.CanCollide = false
	host.CanTouch = false
	host.CanQuery = false
	host.CastShadow = false
	host.Position = Vector3.new(geometry.x, cfg.SurfaceY, geometry.z)
	host.Parent = folder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Splash"
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(cfg.ParticleLifetime * 0.7, cfg.ParticleLifetime)
	emitter.Speed = NumberRange.new(9, 15)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.15) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = 0
	emitter.Parent = host
	folder.Parent = model
	visuals = { folder = folder, balls = balls, host = host, emitter = emitter, active = false }
end

local function destroyVisuals()
	if visuals then
		visuals.folder:Destroy()
		visuals = nil
	end
end

-- Keeps the balls in step with whether a pit is in the world (it streams in and out).
local function refreshVisuals()
	if not pitIsHere() then
		destroyVisuals()
	elseif not visuals and not effectsOff then
		local model = next(pits)
		if model then
			buildVisuals(model)
		end
	end
end

-- One landing at (x, z) by character `id`, `fallSpeed` studs/s: the balls hop, and a burst and a pop play if the throttle allows.
local function land(id: any, x: number, z: number, fallSpeed: number, now: number)
	if not visuals then
		return
	end
	local camera = workspace.CurrentCamera
	local at = Vector3.new(x, cfg.SurfaceY, z)
	local distance = if camera then (camera.CFrame.Position - at).Magnitude else 0
	local reach = BallPitSim.reach(distance, cfg)
	local fx = BallPitSim.splashFor(fallSpeed, cfg)
	BallPitSim.splash(visuals.balls, x, z, fx.bounce, now, cfg)
	visuals.active = true
	local result = throttle.request(id, now, fx.particles, reach.visible, reach.audible)
	if result.burst then
		visuals.host.Position = at + Vector3.new(0, 0.3, 0)
		visuals.emitter.Color = ColorSequence.new(colourOf(cfg.Colours[rng:NextInteger(1, #cfg.Colours)]))
		visuals.emitter:Emit(result.particles)
	end
	if result.sound then
		Sfx.play(cfg.SoundName, fx.volume * reach.gain, cfg.SoundPitch * (0.92 + rng:NextNumber() * 0.16))
	end
end

local function splashStep()
	if not visuals then
		return
	end
	local now = os.clock()
	-- Far from the pit and nothing hopping: nothing to watch (no landing there can be seen or heard).
	local camera = workspace.CurrentCamera
	if not visuals.active and camera then
		local gap = camera.CFrame.Position - Vector3.new(geometry.x, cfg.SurfaceY, geometry.z)
		if gap.Magnitude > cfg.FarRadius * 2 then
			return
		end
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character.PrimaryPart
		if root then
			local position = root.Position
			local speed = tracker.step(other.UserId, BallPitPlan.inInner(geometry, position.X, position.Z), position.Y, now)
			if speed then
				land(other.UserId, position.X, position.Z, speed, now)
			end
		end
	end
	-- The Studio storm hook: fake landers, one landing each per second, through the same path as real ones.
	if RunService:IsStudio() and workspace:GetAttribute("BallPitStorm") == true then
		local previous = stormPrevious or now
		stormPrevious = now
		for index = 1, cfg.StormPlayers do
			if BallPitSim.stormDue(index, cfg.StormPlayers, previous, now, 1) then
				local reach = geometry.innerHalf - 1
				land(-index, geometry.x + (rng:NextNumber() * 2 - 1) * reach, geometry.z + (rng:NextNumber() * 2 - 1) * reach, cfg.FullSplashSpeed + 3, now)
			end
		end
	else
		stormPrevious = nil
	end
	-- The balls: every frame near the pit, FarUpdateHz beyond FarRadius (a hop is never skipped, only stepped less often).
	if visuals.active then
		local distance = if camera then (camera.CFrame.Position - Vector3.new(geometry.x, cfg.SurfaceY, geometry.z)).Magnitude else 0
		if now - lastBallStep >= BallPitSim.updateInterval(distance, cfg) then
			lastBallStep = now
			local moving = BallPitSim.step(visuals.balls, now, cfg)
			for _, ball in visuals.balls do
				if ball.dirty then
					ball.dirty = false
					ball.part.Position = Vector3.new(ball.home.x, ball.home.y + ball.offset, ball.home.z)
				end
			end
			if moving == 0 then
				visuals.active = false -- every ball is back home
			end
		end
	end
end

-- Setup -----------------------------------------------------------------------------------------------------------------------

local function onPit(model: Instance)
	pits[model] = true
	refreshVisuals()
	model.AncestryChanged:Connect(function()
		pits[model] = if model:IsDescendantOf(workspace) then true else nil -- streamed out: the next frame restores
		refreshVisuals()
	end)
end

function BallPit.start()
	if started or not cfg.Enabled then
		return
	end
	local entry = VenueLayout.get(Config.Venue.Layout).ballPit
	if not entry then
		return
	end
	started = true
	geometry = BallPitPlan.geometry(entry, cfg)

	for _, model in CollectionService:GetTagged(cfg.Tag) do
		if model:IsDescendantOf(workspace) then
			onPit(model)
		end
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(function(model)
		if model:IsDescendantOf(workspace) then
			onPit(model)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(function(model)
		pits[model] = nil
		refreshVisuals()
	end)
	Players.PlayerRemoving:Connect(function(leaving)
		tracker.forget(leaving.UserId)
		throttle.forget(leaving.UserId)
	end)

	player.CharacterAdded:Connect(function()
		baseHip, heldHumanoid, sink, lastPosition = nil, nil, 0, nil
		restore()
	end)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(wadeStep, dt)
		if not ok then
			restore() -- a script error never leaves the avatar slow or sunk, and never repeats every frame
			connection:Disconnect()
			warn("[BallPit] wade failed, the pit is off for this session:", err)
		end
	end)
	local splashConnection: RBXScriptConnection
	splashConnection = RunService.Heartbeat:Connect(function()
		local ok, err = pcall(splashStep)
		if not ok then
			splashConnection:Disconnect()
			effectsOff = true
			destroyVisuals()
			warn("[BallPit] splash failed, the effects are off for this session:", err)
		end
	end)
end

return BallPit
