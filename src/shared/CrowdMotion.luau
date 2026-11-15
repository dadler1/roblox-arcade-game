--!nonstrict
-- The arena crowd's motion maths (docs/arcade-redesign.md, stage VR3): pure functions, so Lune can test
-- them and the client's ArenaCrowd only has to apply the numbers. A fan idles with a bob and a sway
-- (each with its own phase), and a cheer (a jump and an arms-up stretch) runs through the stands as a
-- wave that starts at the stage and travels outward. Every function takes the tunables as `cfg`
-- (Config.ArenaCrowd).

local CrowdMotion = {}

local TAU = math.pi * 2

-- A fan's phase offset, 0 up to but not including 1: the golden ratio spreads the first members evenly
-- and never lines two of them up.
function CrowdMotion.phase(index: number, seed: number?): number
	local x = index * 0.6180339887 + (seed or 0)
	return x - math.floor(x)
end

-- Idle bob height above the fan's standing spot: 0 up to cfg.BobHeight.
function CrowdMotion.bobHeight(t: number, phase: number, cfg: any): number
	return cfg.BobHeight * (0.5 + 0.5 * math.sin(TAU * (cfg.BobHz * t + phase)))
end

-- Idle sway (a roll, in degrees), slower than the bob and out of step with it.
function CrowdMotion.swayDegrees(t: number, phase: number, cfg: any): number
	return cfg.SwayDeg * math.sin(TAU * (cfg.BobHz * 0.5 * t + phase * 2))
end

-- How long a cheer's wave takes to reach a fan: `wave` is 0 at the stage and 1 at the far side.
function CrowdMotion.waveDelay(wave: number, cfg: any): number
	return math.clamp(wave, 0, 1) * cfg.WaveSeconds
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- A cheer's strength at time `t` for a fan the wave reaches `delay` seconds after the cheer starts:
-- 0 before it, a rise over cfg.CheerAttack, then the cheer's `strength` held, and a fall to 0 over
-- cfg.CheerRelease at the end of `seconds`.
function CrowdMotion.cheerEnvelope(t: number, startAt: number, seconds: number, strength: number, delay: number, cfg: any): number
	local local_t = t - startAt - delay
	if local_t <= 0 or local_t >= seconds then
		return 0
	end
	local rise = smooth(local_t / cfg.CheerAttack)
	local fall = 1 - smooth((local_t - (seconds - cfg.CheerRelease)) / cfg.CheerRelease)
	return strength * rise * fall
end

-- The strongest of the running cheers at `t` (a list of { startAt, seconds, strength }); the clamp keeps
-- two overlapping cheers from stacking above 1.
function CrowdMotion.cheerLevel(t: number, cheers: { any }, delay: number, cfg: any): number
	local best = 0
	for _, c in cheers do
		best = math.max(best, CrowdMotion.cheerEnvelope(t, c.startAt, c.seconds, c.strength, delay, cfg))
	end
	return math.min(best, 1)
end

-- What one fan does at time `t`: { dy = studs up, roll = degrees, stretch = height factor above 1 }.
-- `level` is the cheer level (0 to 1). At level 0 it is the idle bob; as the cheer rises the idle bob
-- fades out and the fan jumps (up to cfg.CheerJump studs) with its arms stretching up.
function CrowdMotion.pose(t: number, phase: number, level: number, cfg: any): { dy: number, roll: number, stretch: number }
	local idle = CrowdMotion.bobHeight(t, phase, cfg) * (1 - level)
	local hop = math.abs(math.sin(TAU * (cfg.CheerHz * t * 0.5 + phase)))
	local jump = level * cfg.CheerJump * hop
	return {
		dy = idle + jump,
		roll = CrowdMotion.swayDegrees(t, phase, cfg) * (1 + level),
		stretch = level * cfg.CheerStretch * hop,
	}
end

-- One update of the crowd: every member { part, base (CFrame), size (Vector3), phase, wave, moving } within
-- range of `cameraPosition` is posed for time `now` (from the cheers that are running); the rest go back to
-- rest. `animate` is false when the graphics quality is too low: everyone rests. This is the loop body of
-- client/ArenaCrowd, kept here so the Studio preview and Lune run the very same code.
function CrowdMotion.stepMembers(members: { any }, now: number, cameraPosition: Vector3, cheers: { any }, cfg: any, animate: boolean)
	for _, m in members do
		if animate and CrowdMotion.inRange((m.base.Position - cameraPosition).Magnitude, cfg) then
			local level = CrowdMotion.cheerLevel(now, cheers, CrowdMotion.waveDelay(m.wave, cfg), cfg)
			local pose = CrowdMotion.pose(now, m.phase, level, cfg)
			m.part.CFrame = m.base * CFrame.new(0, pose.dy, 0) * CFrame.Angles(0, 0, math.rad(pose.roll))
			m.part.Size = Vector3.new(m.size.X, m.size.Y * (1 + pose.stretch), m.size.Z)
			m.moving = true
		elseif m.moving then
			m.moving = false
			m.part.CFrame = m.base
			m.part.Size = m.size
		end
	end
end

-- The cheer a mog message sets off, or nil. Both streams the client already gets are read: the public
-- MogShow broadcast (its `stage`) and the contestant's MogState (its `kind`); nothing new is sent.
CrowdMotion.Cheers = {
	start = { strength = 0.35, seconds = 1.6 }, -- the challenge is on: a ripple
	roundResult = { strength = 0.75, seconds = 2.2 }, -- a round result lands (spectators, from the public MogShow stage)
	over = { strength = 1, seconds = 4.5 }, -- the winner: the big one
	-- a Timing Clash round win (R-0043 P7, ClashFx.crowdFor): the more kinds of cosmetic the winner wears, the bigger the reaction
	clap = { strength = 0.25, seconds = 1.2 },
	cheer = { strength = 0.6, seconds = 1.8 },
	roar = { strength = 0.95, seconds = 2.4 },
}

function CrowdMotion.cheerFor(event: string?): { strength: number, seconds: number }?
	return if event then CrowdMotion.Cheers[event] else nil
end

-- Graphics quality: nothing animates at level 3 or below. Level 0 is Automatic, which picks for the device.
function CrowdMotion.animates(qualityLevel: number, cfg: any): boolean
	return qualityLevel == 0 or qualityLevel >= cfg.MinQuality
end

function CrowdMotion.inRange(distance: number, cfg: any): boolean
	return distance <= cfg.Range
end

-- Seconds between updates: the one shared loop runs at cfg.UpdateHz, never faster than 10.
function CrowdMotion.interval(cfg: any): number
	return 1 / math.min(cfg.UpdateHz, 10)
end

return CrowdMotion
