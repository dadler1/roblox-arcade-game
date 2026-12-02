--!nonstrict
-- The venue's sound beds (docs/arcade-redesign.md, stage VR8; docs/venue-audio.md): ONE client audio manager that plays a quiet
-- looping ambience for the zone the camera is in, and crossfades to the next room's as the camera nears it. Where each bed
-- plays and how loud it is (in decibels) is Shared/AudioBeds (pure, tested by Lune); the sound ids are Sfx.Beds (Pro Sound
-- Effects only). Local to this client; nothing is sent to the server.
--
--  * At most Config.VenueAudio.MaxBeds Sounds exist (3), routed through the Ambience SoundGroup of client/Sfx (a bed with
--    kind = "music" goes to Music; this module makes no group), in one folder in SoundService; a bed that has been silent for ReleaseSeconds is stopped and destroyed, and a bed is made only when the camera
--    is within FadeDistance of its zone. Nothing else is created.
--  * One shared loop at Config.VenueAudio.UpdateHz (10) or less.
--  * At graphics quality 3 or below only the bed of the zone you stand in plays (no crossfade partner).
--  * Beds start silent and rise over FadeInSeconds: no sudden start, no loud transient.
--  * Beds duck under the game's own sound effects (Sfx.sinceLastPlay) and under a mog show (the MogShow remote the cutscene
--    already receives), with a slow release so they never pump.
--  * The player's Roblox master volume and mute apply on top. Setting the LocalPlayer attribute Config.VenueAudio.OffAttribute
--    to true silences the beds: client/PlayerSettings sets it while the settings panel's Ambience volume is 0 (R-0083).
--  * Waits for the redesigned layout (Config.Venue.Layout == "redesign", set at the VR9 cutover): the live venue has no beds.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local AudioBeds = require(Shared.AudioBeds)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local VenueLayout = require(Shared.VenueLayout)
local Sfx = require(script.Parent.Sfx)

local AmbientAudio = {}

local cfg = Config.VenueAudio

type Bed = { sound: Sound, level: number, silentFor: number }

local beds: { [string]: Bed } = {}
local folder: Folder? = nil
local duckDb = 0
local showUntil = 0
local started = false
local layout: any = nil

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

-- The beds sit in the Ambience SoundGroup that client/Sfx makes (R-0080); this module makes no group of its own.
local function ensureHome(): Folder
	local home = folder
	if not home or not home.Parent then
		home = Instance.new("Folder")
		home.Name = "VenueBeds"
		home.Parent = SoundService
		folder = home
	end
	return home :: Folder
end

local function startBed(id: string): Bed?
	local assetId = Sfx.Beds[id]
	if not assetId then
		return nil
	end
	local home = ensureHome()
	local sound = Instance.new("Sound")
	sound.Name = id
	sound.SoundId = "rbxassetid://" .. assetId
	sound.Looped = true
	sound.Volume = 0
	sound.SoundGroup = Sfx.group(if AudioBeds.Beds[id].kind == "music" then "Music" else "Ambience")
	if AudioBeds.Beds[id].muffled then
		-- heard through a door: the highs and mids cut (one effect on the Sound, the only other instance the manager makes)
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain = -28
		eq.MidGain = -10
		eq.LowGain = 0
		eq.Parent = sound
	end
	sound.Parent = home
	sound:Play()
	local bed = { sound = sound, level = 0, silentFor = 0 }
	beds[id] = bed
	return bed
end

local function stopBed(id: string)
	local bed = beds[id]
	if bed then
		bed.sound:Stop()
		bed.sound:Destroy()
		beds[id] = nil
	end
end

-- One update: `dt` seconds since the last, a listener at `position`, `low` for a low graphics quality, `silent` when the
-- beds are switched off, `sinceSfx` seconds since a sound effect played, `showing` during a mog show. Returns the number of
-- beds that exist.
function AmbientAudio.step(dt: number, position: Vector3, low: boolean, silent: boolean, sinceSfx: number, showing: boolean): number
	local want = if silent then {} else AudioBeds.weights(layout, position.X, position.Z, cfg, low)
	-- the duck: quick down, slow back
	local target = AudioBeds.duckDb(sinceSfx, showing, cfg)
	local attackDb = if cfg.DuckAttackSeconds > 0 then math.abs(cfg.SfxDuckDb + cfg.ShowDuckDb) * dt / cfg.DuckAttackSeconds else 99
	local releaseDb = math.abs(cfg.SfxDuckDb + cfg.ShowDuckDb) * dt / cfg.DuckReleaseSeconds
	duckDb = AudioBeds.approach(duckDb, target, releaseDb, attackDb)
	local duck = AudioBeds.linear(duckDb)
	-- A bed starts only if there is room: at most MaxBeds + 1 Sounds exist (the beds you hear and one still fading out). If the
	-- cap is reached the quietest bed that is no longer wanted is dropped to make room; if none can go the new one waits.
	local function alive(): number
		local n = 0
		for _ in beds do
			n += 1
		end
		return n
	end
	for id in want do
		if not beds[id] then
			while alive() >= cfg.MaxBeds + 1 do
				local quietest, level = nil, math.huge
				for other, bed in beds do
					if not want[other] and bed.level < level then
						quietest, level = other, bed.level
					end
				end
				if not quietest then
					break
				end
				stopBed(quietest)
			end
			if alive() < cfg.MaxBeds + 1 then
				startBed(id)
			end
		end
	end
	local count = 0
	for id, bed in beds do
		local w = want[id] or 0
		bed.level = AudioBeds.approach(bed.level, w, dt / cfg.FadeInSeconds, dt / cfg.FadeOutSeconds)
		bed.silentFor = if bed.level <= 0.001 and w == 0 then bed.silentFor + dt else 0
		bed.sound.Volume = AudioBeds.linear(AudioBeds.Beds[id].gainDb + cfg.GroupDb) * bed.level * duck
		if bed.silentFor >= cfg.ReleaseSeconds then
			stopBed(id)
		else
			count += 1
		end
	end
	return count
end

function AmbientAudio.start()
	if started or not cfg.Enabled or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	layout = VenueLayout.get(Config.Venue.Layout)
	local player = Players.LocalPlayer
	Net.event("MogShow").OnClientEvent:Connect(function(msg)
		if msg.stage == "start" then
			showUntil = time() + cfg.ShowSeconds
		elseif msg.stage == "over" then
			showUntil = 0
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) then
			return
		end
		local step = elapsed
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local level = qualityLevel()
		AmbientAudio.step(
			step,
			camera.CFrame.Position,
			not (level == 0 or level >= cfg.MinQuality),
			player:GetAttribute(cfg.OffAttribute) == true,
			Sfx.sinceLastPlay(),
			time() < showUntil
		)
	end)
end

return AmbientAudio
