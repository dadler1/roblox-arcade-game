--!nonstrict
-- Short sound effects, played only for the local player. Sounds come from
-- Roblox's licensed Pro Sound Effects library and the free, self-made
-- Daily Sounds set on the Creator Store.

local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local SoundMix = require(game.ReplicatedStorage.Shared.SoundMix)

local IDS = {
	PaddleHit = 9117374026, -- Ping Pong Ball Bouncing On Wood Paddle 9 (Pro Sound Effects)
	WallBounce = 9117374754, -- Ping Pong Ball Bouncing On Wood Table 9 (Pro Sound Effects)
	BrickPop = 106984966606682, -- Cartoon Pop (Daily Sounds)
	Explosion = 94978851787238, -- Deep Impact Boom (Daily Sounds)
	Crunch = 9125467298, -- Creature Bite Crunch (Pro Sound Effects)
	Point = 130378474223829, -- Coin Pickup (Daily Sounds)
	Collect = 138309872562566, -- Retro Coin Collect (Daily Sounds)
	Stun = 96795857757261, -- Power Down (Daily Sounds)
	LevelUp = 133564751966469, -- Platformer Jump (Daily Sounds)
	Denied = 91501650514390, -- Error Buzz (Daily Sounds)
	-- BumperBump (bumper cars, R-0044): a stand-in until the PO picks the soft rubbery thud. It is WallBounce's Pro Sound Effects clip, played
	-- lower and slower by client/BumperDrive (pitch 0.6), so it already sits in the approved library.
	BumperBump = 9117374754, -- Ping Pong Ball Bouncing On Wood Table 9 (Pro Sound Effects)
	-- The sound pack (R-0080). Candidate A of the card pack docs/cards/sound-pack.md; Daniel listens in Studio before a publish and names swaps.
	UiTap = 106623224876186, -- Tiny Click (Daily Sounds), 0.2 s: a light tap on a menu choice
	UiBack = 138409154614452, -- Toggle Click (Daily Sounds), 0.3 s: close, go back, take a pet off
	RewardBig = 9116394545, -- Magic Glows Soft Clusters Of Chiming Hits 1 (Pro Sound Effects), 2.1 s: the Epic stinger
	LegendaryStinger = 9116395089, -- Magic Glows Soft Clusters Of Chiming Hits 4 (Pro Sound Effects), 2.9 s: the Legendary extra
	WinJingle = 9114898840, -- Kazoo Fanfare 9 (Pro Sound Effects), 2.5 s: Results open on a payout (found 2026-12-01, not yet heard)
	LoseSting = 9119198140, -- Slide Whistle 4 (Pro Sound Effects), 1.4 s: Results open on 0 tickets, soft (found 2026-12-01, not yet heard)
	ClawMotor = 9120214801, -- Toy Crane Small Servo Motor Buzzing Bursts 1 (Pro Sound Effects), 5.9 s: the claw moves (cut by a fade)
	ClawGrab = 94604912061149, -- Ratchet Wrench (Daily Sounds), 0.9 s: the prongs close
	CapsuleCrack = 9117459499, -- Plastic Cracking 5 (Pro Sound Effects), 3.9 s: the capsule opens (cut by a fade)
	Equip = 131626394188859, -- Mouth Pop (Daily Sounds), 1.0 s: a pet is put on
}

-- Ambience beds and music layers (VR8; client/AmbientAudio plays them, Shared/AudioBeds says where and how loud). ALL are Pro Sound Effects
-- ("Courtesy of Pro Sound Effects", a licensed library free on the Creator Store, the same source as the effects above); the
-- Creator Store creator is ProSoundEffects. Never a user upload. Chosen from the library's own descriptions and lengths, then
-- auditioned only by Daniel (docs/venue-audio.md): the duration is the loop length.
local BEDS = {
	MallMurmur = 9112787259, -- Glendale Galleria Mall 1 (SFX): mall, distant, reverberant, families and children walla, loop, 36.0 s
	ArcadeHum = 9112813693, -- Las Vegas Casino 2 (SFX): air conditioning, voices, very distant machine blips, loop, 24.9 s
	PrizeChatter = 9112766358, -- Crowd Mumble 2 (SFX): interior chatter, voices, occasional laughter, shuffling, loop, 36.0 s
	FoodCourt = 9112820127, -- Las Vegas Shopping Mall 1 (SFX): mall court, fountain washing down, crowd walla, loop, 36.0 s
	TowerWind = 9119462999, -- Spiraling Wind Data Tunnel Travelling 2 (SFX): swirling air, 31.5 s (not marked as a loop: check the seam)
	UtilityHum = 9125446564, -- Command Room Tone Deep Air Conditioning Hum 2 (SFX): deep hum, light machine whine, 34.6 s
}

local Sfx = {}

Sfx.Beds = BEDS
Sfx.Groups = SoundMix.Groups
local lastAny = -math.huge

-- Seconds since any effect last played (client/AmbientAudio ducks the beds under them).
function Sfx.sinceLastPlay(): number
	return os.clock() - lastAny
end

-- Three SoundGroups in SoundService.Mix (the folder name avoids a clash with the clones' folder): Music, Sfx and Ambience. Each starts at
-- its Config.Sound.Groups default; the player's own setting (R-0083) goes through setGroupVolume.
local mix = Instance.new("Folder")
mix.Name = "Mix"
mix.Parent = SoundService
local groups: { [string]: SoundGroup } = {}
local groupSetting: { [string]: number } = {}
for _, name in SoundMix.Groups do
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Volume = Config.Sound.Groups[name]
	g.Parent = mix
	groups[name] = g
	groupSetting[name] = 1
end

-- The SoundGroup of a name, or nil for an unknown name.
function Sfx.group(name: string): SoundGroup?
	return groups[name]
end

-- The player's volume of a group: 0..1, then multiplied by the group's default. An unknown name does nothing.
function Sfx.setGroupVolume(name: string, value: number)
	local g = groups[name]
	if not g then
		return
	end
	local v = SoundMix.clampVolume(value)
	groupSetting[name] = v
	g.Volume = v * Config.Sound.Groups[name]
end

function Sfx.getGroupVolume(name: string): number?
	return groupSetting[name]
end

local folder = Instance.new("Folder")
folder.Name = "Sfx"
folder.Parent = SoundService

local templates: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}
local riseState: { [string]: { steps: number, at: number } } = {}

for name, id in IDS do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Volume = Config.Sound.BaseVolume
	s.Parent = folder
	templates[name] = s
end

-- Plays a sound by name and returns the playing Sound (for Sfx.stop), or nil when nothing played. `volume` defaults to
-- Config.Sound.BaseVolume. With no `pitch` the sound varies a little (SoundMix.pitch); a caller pitch is exact. `opts.rise` makes a quick
-- run climb (SoundMix.rise), with no variation.
function Sfx.play(name: string, volume: number?, pitch: number?, opts: { rise: boolean? }?): Sound?
	local template = templates[name] or templates[Config.Sound.StandIns[name] or ""]
	if not template then
		return nil
	end
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < Config.Sound.MinGap then
		return nil
	end
	lastPlayed[name] = now
	lastAny = now
	local speed
	if opts and opts.rise then
		local factor, state = SoundMix.rise(riseState[name], now)
		riseState[name] = state
		speed = (pitch or 1) * factor
	else
		speed = SoundMix.pitch(pitch)
	end
	local s = template:Clone()
	s.Volume = volume or Config.Sound.BaseVolume
	s.PlaybackSpeed = speed
	s.SoundGroup = groups.Sfx
	s.Parent = folder
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	Debris:AddItem(s, 15) -- a clip that never loads or is moderated never ends: remove it anyway (the longest clip is 5.9 s)
	return s
end

-- Fades a sound that Sfx.play returned to silence over `fade` seconds (default Config.ClawReveal.MotorFadeSeconds) and removes it.
function Sfx.stop(handle: Sound?, fade: number?)
	if not handle or not handle.Parent then
		return
	end
	local seconds = fade or Config.ClawReveal.MotorFadeSeconds
	TweenService:Create(handle, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
	task.delay(seconds, function()
		if handle.Parent then
			handle:Stop()
			handle:Destroy()
		end
	end)
end

return Sfx
