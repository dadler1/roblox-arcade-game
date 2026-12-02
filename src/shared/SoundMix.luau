--!nonstrict
-- The maths of client/Sfx (R-0080), pure so Lune can test it: pitch variation on repeats, the "rise" of a quick run of sounds, and
-- the volume of a SoundGroup. No Instances here.

local Config = require(script.Parent.Config)

local SoundMix = {}

SoundMix.Groups = { "Music", "Sfx", "Ambience" }

-- The pitch of one play. A caller pitch is exact (BumperBump keeps 0.6); with none, the sound varies by up to PitchJitter either way.
-- `roll` is a number in 0..1 (math.random() by default); a test passes its own.
function SoundMix.pitch(callerPitch: number?, roll: number?): number
	if callerPitch then
		return callerPitch
	end
	local jitter = Config.Sound.PitchJitter
	local r = roll or math.random()
	return 1 + (r * 2 - 1) * jitter
end

-- The rise of a quick run (the Results count-up ticks): each repeat is RiseStep higher, up to RiseMaxSteps steps, and a pause of
-- RiseResetSeconds starts again at 1. `state` is nil for the first sound. Returns the pitch and the state to pass back next time.
function SoundMix.rise(state: { steps: number, at: number }?, now: number): (number, { steps: number, at: number })
	local C = Config.Sound
	local steps = 0
	if state and now - state.at <= C.RiseResetSeconds then
		steps = math.min(state.steps + 1, C.RiseMaxSteps)
	end
	return 1 + steps * C.RiseStep, { steps = steps, at = now }
end

-- A group volume from the player: a number in 0..1 (anything else becomes the default 1).
function SoundMix.clampVolume(value: any): number
	if type(value) ~= "number" or value ~= value then
		return 1
	end
	return math.clamp(value, 0, 1)
end

function SoundMix.isGroup(name: any): boolean
	return table.find(SoundMix.Groups, name) ~= nil
end

return SoundMix
