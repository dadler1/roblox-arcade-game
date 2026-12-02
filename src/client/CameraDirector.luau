--!nonstrict
-- The camera for the mog cutscene (docs/mog-cutscene.md section 3). It plays the
-- shots in MogShots against server time, so both contestants cut at the same
-- moment, and it hands the camera back whatever happens.
--
--   CameraDirector.play(setId, beat, ctx, startAt, options) -> seconds queued
--   CameraDirector.stop(reason)      -- instant, idempotent, always restores the camera
--   CameraDirector.release()         -- the graceful end: blend behind the player, then stop
--   CameraDirector.isActive()
--
-- Modes (CameraDirector.setMode): "Full" plays the shots; "Calm" hard-cuts to a
-- still framing for each shot (no punch-ins, shakes or orbits); "Off" leaves the
-- player's own camera alone. Reduced Motion picks Calm unless a mode was chosen.
-- In every mode the movement controls are locked while a session runs (Leave
-- is the way out), and one idempotent stop() puts everything back: CameraType
-- Custom, the CameraSubject, the field of view, the controls, and anything a
-- caller registered with addCleanup. Each step is in its own pcall so one
-- failure can't strand the camera. stop() runs on: the caller's `over`/`closed`/
-- Leave/Report, the avatar dying, being removed or respawning, the InGame
-- attribute turning on, and a watchdog when the server goes quiet.
--
-- Comfort, on top of what MogShots checks: the look direction never turns faster
-- than Config.MogCutscene.MaxTurnDegPerSec (a cut resets it), there is never any
-- roll, shake is translation only and Full mode only, and a wall between the
-- camera and its subject pulls the camera in.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MogScript = require(Shared.MogScript)
local MogShots = require(Shared.MogShots)
local UI = require(script.Parent.UI)

local CameraDirector = {}

local cfg = Config.MogCutscene
local player = Players.LocalPlayer
local BIND = "MogCameraDirector"

type Entry = {
	setId: string,
	shot: any,
	ctx: any,
	startsAt: number, -- server time
	endsAt: number,
}

local session: any = nil
local chosenMode: string? = nil
local stopListeners: { (string) -> () } = {}
local watchdogListeners: { () -> () } = {}

-- Modes -------------------------------------------------------------------------------

local function validMode(mode: any): boolean
	return mode == "Full" or mode == "Calm" or mode == "Off"
end

-- True when calm motion is on: the settings panel's switch or Roblox's Reduced Motion setting (UI.reducedMotion, R-0083).
function CameraDirector.reducedMotion(): boolean
	local ok, reduced = pcall(UI.reducedMotion)
	return ok and reduced == true
end

-- The mode in force: the player's choice, else Calm when calm motion is on, else the default
-- (MogScript.resolveMode, which the spec covers).
function CameraDirector.getMode(): string
	return MogScript.resolveMode(chosenMode, CameraDirector.reducedMotion(), cfg.DefaultMode)
end

-- The player's own choice ("Full", "Calm" or "Off"), or nil while it follows Reduced Motion.
function CameraDirector.getChosenMode(): string?
	return chosenMode
end

-- `mode` is "Full", "Calm" or "Off"; nil goes back to the automatic choice.
function CameraDirector.setMode(mode: string?)
	if mode == nil or validMode(mode) then
		chosenMode = mode
	end
end

function CameraDirector.isActive(): boolean
	return session ~= nil
end

-- Callbacks ---------------------------------------------------------------------------------

-- Called with the reason after every stop (the stage and HUD put themselves back here).
function CameraDirector.onStop(fn: (string) -> ())
	table.insert(stopListeners, fn)
end

-- Called when the watchdog ended a session (the caller then tells the server to leave).
function CameraDirector.onWatchdog(fn: () -> ())
	table.insert(watchdogListeners, fn)
end

-- Registers something to undo when the session stops. False if there is no session.
function CameraDirector.addCleanup(fn: () -> ()): boolean
	if not session then
		return false
	end
	table.insert(session.cleanups, fn)
	return true
end

-- Say that the server was just heard from and the next message is due within
-- `expected` seconds; the watchdog fires `WatchdogSeconds` after that.
function CameraDirector.touch(expected: number?)
	if session then
		session.deadline = math.max(session.deadline, os.clock() + (expected or 0) + cfg.WatchdogSeconds)
	end
end

-- Controls and camera state -----------------------------------------------------------------

local function setControls(enabled: boolean): boolean
	local ok = pcall(function()
		local scripts = player:FindFirstChild("PlayerScripts")
		local moduleScript = scripts and scripts:FindFirstChild("PlayerModule")
		if not moduleScript then
			error("no PlayerModule")
		end
		local controls = require(moduleScript):GetControls()
		if enabled then
			controls:Enable()
		else
			controls:Disable()
		end
	end)
	return ok
end

local function humanoidOf(character: Model?): Humanoid?
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Everything the camera ray must pass through: the people (avatars and NPCs) and the stunt doubles.
local function ignoreList(): { Instance }
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, name in { "MogClones", "Regulars" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(list, folder)
		end
	end
	return list
end

-- Stopping --------------------------------------------------------------------------------------

-- The one way out. Safe to call at any time, any number of times.
function CameraDirector.stop(reason: string?): boolean
	local s = session
	if not s then
		return false
	end
	session = nil -- first, so nothing below can re-enter
	local why = reason or "stop"
	for i = #s.cleanups, 1, -1 do
		pcall(s.cleanups[i])
	end
	pcall(function()
		RunService:UnbindFromRenderStep(BIND)
	end)
	local camera = workspace.CurrentCamera
	if camera then
		pcall(function()
			camera.CameraType = Enum.CameraType.Custom
		end)
		pcall(function()
			-- The humanoid of whoever we are now (we may have respawned), else what it was before.
			local humanoid = humanoidOf(player.Character)
			if humanoid then
				camera.CameraSubject = humanoid
			elseif s.saved.subject and s.saved.subject.Parent then
				camera.CameraSubject = s.saved.subject
			end
		end)
		pcall(function()
			local fov = s.saved.fov
			camera.FieldOfView = if type(fov) == "number" and fov >= cfg.FovMin and fov <= 120 then fov else cfg.DefaultFov
		end)
	end
	if s.controlsOff then
		pcall(setControls, true)
	end
	for _, fn in table.clone(stopListeners) do
		pcall(fn, why)
	end
	return true
end

-- Starting a session ---------------------------------------------------------------------------------

local function begin(): any
	local camera = workspace.CurrentCamera
	local mode = CameraDirector.getMode()
	local s = {
		mode = mode,
		queue = {} :: { Entry },
		cleanups = {} :: { () -> () },
		saved = {
			cameraType = if camera then camera.CameraType else nil,
			subject = if camera then camera.CameraSubject else nil,
			fov = if camera then camera.FieldOfView else cfg.DefaultFov,
		},
		active = nil :: Entry?,
		dir = nil :: Vector3?, -- the look direction on screen last frame
		position = nil :: Vector3?,
		fov = if camera then camera.FieldOfView else cfg.DefaultFov,
		blendFrom = nil :: { position: Vector3, dir: Vector3, fov: number }?,
		blendStart = 0,
		blendLength = 0,
		cutNow = false, -- the first frame turns from the live camera, not a jump
		first = nil :: boolean?,
		started = os.clock(),
		deadline = os.clock() + cfg.WatchdogSeconds,
		ignore = ignoreList(),
		ignoreAt = os.clock(),
		releasing = nil :: { startedAt: number, from: any }?,
		seed = math.random() * 100,
		controlsOff = false,
	}
	session = s

	s.controlsOff = setControls(false)

	-- Interrupts: each ends the cutscene and hands everything back.
	local function link(connection: RBXScriptConnection)
		table.insert(s.cleanups, function()
			connection:Disconnect()
		end)
	end
	link(player.CharacterRemoving:Connect(function()
		CameraDirector.stop("removing")
	end))
	link(player.CharacterAdded:Connect(function()
		CameraDirector.stop("respawn")
	end))
	local humanoid = humanoidOf(player.Character)
	if humanoid then
		link(humanoid.Died:Connect(function()
			CameraDirector.stop("died")
		end))
	end
	link(player:GetAttributeChangedSignal("InGame"):Connect(function()
		if player:GetAttribute("InGame") then
			CameraDirector.stop("ingame")
		end
	end))
	-- The watchdog: the server went quiet well past the next expected beat.
	link(RunService.Heartbeat:Connect(function()
		local current = session
		if current == s and os.clock() > s.deadline then
			CameraDirector.stop("watchdog")
			for _, fn in table.clone(watchdogListeners) do
				pcall(fn)
			end
		end
	end))

	if mode ~= "Off" and camera then
		-- Seed the display from the live camera, so the first shot blends in rather than jumping.
		s.position = camera.CFrame.Position
		s.dir = camera.CFrame.LookVector
		camera.CameraType = Enum.CameraType.Scriptable
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + cfg.RenderStepOffset, function(dt)
			if session == s then
				local ok, err = pcall(CameraDirector._step, s, dt)
				if not ok then
					warn("[CameraDirector] step failed, handing the camera back:", err)
					CameraDirector.stop("error")
				end
			end
		end)
	end
	return s
end

-- Starts a session now (locking the controls) without queueing a shot. Idempotent.
function CameraDirector.open()
	if not session then
		begin()
	end
end

-- Queues the shots for a beat. `beatOrShot` is a beat name (all its shots, in
-- order) or, failing that, one shot's id. `ctx` is a MogShots context. `startAt`
-- is a server time (nil: now). `options` = { portrait = bool, role = "winner" |
-- "other" }. Returns the seconds the beat takes (0 if there is no such beat).
function CameraDirector.play(setId: string, beatOrShot: string, ctx: any, startAt: number?, options: any?): number
	local shots = MogShots.shotsFor(setId, beatOrShot, options)
	if #shots == 0 then
		local one = MogShots.get(setId, beatOrShot)
		if one then
			shots = { one }
		end
	end
	if #shots == 0 then
		return 0
	end
	local s = session or begin()
	local at = startAt or workspace:GetServerTimeNow()
	local total = 0
	for _, shot in shots do
		table.insert(s.queue, { setId = setId, shot = shot, ctx = ctx, startsAt = at, endsAt = at + shot.seconds })
		at += shot.seconds
		total += shot.seconds
	end
	CameraDirector.touch(math.max(0, at - workspace:GetServerTimeNow()))
	return total
end

-- The graceful end: blend to a pose behind the player over BlendOutSeconds, then stop().
-- In Calm and Off there is nothing to blend, so it stops at once.
function CameraDirector.release()
	local s = session
	if not s then
		return
	end
	if s.mode ~= "Full" or not s.position or s.releasing then
		if not s.releasing then
			CameraDirector.stop("released")
		end
		return
	end
	s.releasing = { startedAt = os.clock(), from = { position = s.position, dir = s.dir, fov = s.fov } }
	s.deadline = os.clock() + cfg.BlendOutSeconds + 2
end

-- Context from a server message ---------------------------------------------------------------------

local function positionOf(value: any): Vector3
	if typeof(value) == "CFrame" then
		return value.Position
	end
	return value
end

-- The arena's CameraSpot_* parts, keyed by name, as the frame each one looks along.
local function findSpots(): { [string]: CFrame }
	local spots = {}
	local arena = workspace:FindFirstChild("MogArena", true)
	local group = arena and arena:FindFirstChild("CameraSpots")
	if group then
		for _, part in group:GetChildren() do
			local name = string.match(part.Name, "^CameraSpot_(.+)$")
			if name and part:IsA("BasePart") then
				spots[name] = part.CFrame
			end
		end
	end
	return spots
end

-- The screen's width over height, so every two-shot is pulled back far enough for THIS screen (a tablet's 4:3 and a phone held
-- upright need far more room than 16:9). Nil without a camera.
local function viewportAspect(): number?
	local camera = workspace.CurrentCamera
	if camera and camera.ViewportSize.Y > 0 then
		return camera.ViewportSize.X / camera.ViewportSize.Y
	end
	return nil
end

-- Builds a MogShots context from a server message: { marks = { CFrame | Vector3, ... },
-- seat = 1 | 2, winnerSeat = 1 | 2 | nil, double = Vector3? }.
function CameraDirector.contextFrom(msg: any): any
	return MogShots.context({ positionOf(msg.marks[1]), positionOf(msg.marks[2]) }, {
		seat = msg.seat or 1,
		winnerSeat = msg.winnerSeat,
		spots = findSpots(),
		double = msg.double,
		aspect = viewportAspect(),
		margin = msg.margin,
		pet = msg.pet,
		maxDistance = msg.maxDistance,
	})
end

-- True on a tall, narrow screen (a phone held upright), where the portrait pick shot is used.
function CameraDirector.isPortrait(): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and camera.ViewportSize.Y > camera.ViewportSize.X
end

-- Studio's dev command: plays a set's beats (or one beat, or one shot) back to back
-- on a pair of marks. `msg` = { set, beat, marks, seat, winnerSeat }; the beat "all"
-- plays the whole set in order. Returns the seconds queued.
function CameraDirector.playDev(msg: any): number
	local ctx = CameraDirector.contextFrom(msg)
	local options = { portrait = CameraDirector.isPortrait(), role = if msg.seat == msg.winnerSeat or msg.winnerSeat == nil then "winner" else "other" }
	local beats = if msg.beat == "all" then MogShots.beats(msg.set) else { msg.beat }
	local at = workspace:GetServerTimeNow() + 0.1
	local total = 0
	for _, beat in beats do
		local seconds = CameraDirector.play(msg.set, beat, ctx, at, options)
		at += seconds
		total += seconds
	end
	return total
end

-- The frame ------------------------------------------------------------------------------------------------

local function activeEntry(s: any, now: number): Entry?
	local queue = s.queue
	local found = nil
	for i = #queue, 1, -1 do
		if queue[i].startsAt <= now then
			found = queue[i]
			-- Entries before the one in force are finished with.
			for _ = 1, i - 1 do
				table.remove(queue, 1)
			end
			break
		end
	end
	return found
end

-- Turns a pose into the camera, with the blend, the shake, the wall pull-in and the turn limit.
function CameraDirector._step(s: any, dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()

	local position, lookPoint, fov, shake
	local blendFrom = nil

	if s.releasing then
		-- Out to a pose behind the player.
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local a = math.clamp((clock - s.releasing.startedAt) / cfg.BlendOutSeconds, 0, 1)
		if not root or a >= 1 then
			CameraDirector.stop("released")
			return
		end
		local from = s.releasing.from
		local look = root.CFrame.LookVector
		local target = root.Position - Vector3.new(look.X, 0, look.Z).Unit * (cfg.BehindDistance * 0.9) + Vector3.new(0, 5, 0)
		local k = MogShots.ease("Quad", "InOut", a)
		position = from.position:Lerp(target, k)
		lookPoint = root.Position + Vector3.new(0, 1.5, 0)
		fov = from.fov + (s.saved.fov - from.fov) * k
		shake = 0
	else
		local entry = activeEntry(s, now)
		if not entry then
			return -- the first shot has not started: the player's own camera until then
		end
		local shot = entry.shot
		if entry ~= s.active then
			s.active = entry
			local cut = s.mode == "Calm" or shot.cut == true
			if cut then
				s.cutNow = true
				s.blendFrom = nil
			else
				s.blendFrom = if s.position then { position = s.position, dir = s.dir, fov = s.fov } else nil
				s.blendStart = clock
				s.blendLength = if s.first == nil then cfg.BlendInSeconds else cfg.ShotBlendSeconds
			end
			s.first = true
		end
		local useShot, t = shot, math.clamp(now - entry.startsAt, 0, shot.seconds)
		if s.mode == "Calm" then
			local calm = MogShots.calmShot(entry.setId, shot)
			if not calm then
				return -- "hold": the previous framing stays
			end
			useShot, t = calm, 0
		end
		local pose = MogShots.pose(useShot, t, entry.ctx)
		position, lookPoint, fov = pose.position, pose.look, pose.fov
		shake = if s.mode == "Full" then pose.shake * (1 - t / math.max(0.01, shot.seconds)) else 0
		blendFrom = s.blendFrom
	end

	-- Blend from where the camera was.
	if blendFrom and not s.releasing then
		local a = math.clamp((clock - s.blendStart) / math.max(0.01, s.blendLength), 0, 1)
		if a >= 1 then
			s.blendFrom = nil
		else
			local k = MogShots.ease("Quad", "InOut", a)
			position = blendFrom.position:Lerp(position, k)
			fov = blendFrom.fov + (fov - blendFrom.fov) * k
		end
	end

	-- A wall between the camera and its subject pulls the camera in.
	if clock - s.ignoreAt > 1 then
		s.ignore = ignoreList()
		s.ignoreAt = clock
	end
	local toCamera = position - lookPoint
	local distance = toCamera.Magnitude
	if distance > cfg.MinCameraDistance then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = s.ignore
		params.RespectCanCollide = true
		local hit = workspace:Raycast(lookPoint, toCamera, params)
		if hit then
			local pulled = math.max(cfg.MinCameraDistance, hit.Distance - cfg.OcclusionPadding)
			position = lookPoint + toCamera.Unit * pulled
		end
	end

	-- Shake: translation only, never roll.
	if shake and shake > 0 then
		local t = clock * 24
		local right, up = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0)
		if s.dir then
			right = s.dir:Cross(up)
			right = if right.Magnitude > 0.01 then right.Unit else Vector3.new(1, 0, 0)
		end
		position += (right * math.noise(t, s.seed, 0) + up * math.noise(t, s.seed, 7)) * shake * cfg.ShakeAmplitude
	end

	-- The look direction, turned at no more than the comfort limit; a cut resets it.
	local wanted = lookPoint - position
	if wanted.Magnitude < 0.01 then
		return
	end
	wanted = wanted.Unit
	local dir = wanted
	if s.dir and not s.cutNow then
		dir = MogShots.limitTurn(s.dir, wanted, math.rad(cfg.MaxTurnDegPerSec) * math.min(dt, 0.1))
	end
	s.cutNow = false
	s.dir = dir
	s.position = position
	s.fov = fov
	camera.CFrame = CFrame.lookAt(position, position + dir)
	camera.FieldOfView = fov
end

return CameraDirector
