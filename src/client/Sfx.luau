--!nonstrict
-- Short sound effects, played only for the local player. Sounds come from
-- Roblox's licensed Pro Sound Effects library and the free, self-made
-- Daily Sounds set on the Creator Store.

local SoundService = game:GetService("SoundService")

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
	-- BumperBump (bumper cars): the id is chosen and verified in Studio (search_asset, Pro Sound Effects or Daily Sounds only); see BUMPER_BUMP below.
}

-- The bumper cars' soft rubbery thud (R-0044, AC9). Left out of IDS until an id is verified as Pro Sound Effects or Daily Sounds.
local BUMPER_BUMP = nil
if BUMPER_BUMP then
	IDS.BumperBump = BUMPER_BUMP
end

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

-- Don't replay the same sound faster than this, so bursts don't turn to noise.
local MIN_GAP = 0.05

local Sfx = {}

Sfx.Beds = BEDS
local lastAny = -math.huge

-- Seconds since any effect last played (client/AmbientAudio ducks the beds under them).
function Sfx.sinceLastPlay(): number
	return os.clock() - lastAny
end

local folder = Instance.new("Folder")
folder.Name = "Sfx"
folder.Parent = SoundService

local templates: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}

for name, id in IDS do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Volume = 0.6
	s.Parent = folder
	templates[name] = s
end

-- Plays a sound by name. `pitch` varies it a little; `volume` defaults to 0.6.
function Sfx.play(name: string, volume: number?, pitch: number?)
	local template = templates[name]
	if not template then
		return
	end
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < MIN_GAP then
		return
	end
	lastPlayed[name] = now
	lastAny = now
	local s = template:Clone()
	s.Volume = volume or 0.6
	s.PlaybackSpeed = pitch or 1
	s.Parent = folder
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

return Sfx
