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
}

-- Don't replay the same sound faster than this, so bursts don't turn to noise.
local MIN_GAP = 0.05

local Sfx = {}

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
