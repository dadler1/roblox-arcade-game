--!nonstrict
-- The ball pit's splash as maths (card ball-pit, R-0045, P2), pure so Lune can test it. client/BallPit runs it on this client
-- only: nothing here is networked, the server builds no ball and there is no remote. Every client sees the same landings because it
-- watches the same characters.
--
--  * Landing: an avatar over the pit falling at LandSpeed or faster that then drops below SettleSpeed (it touched down).
--  * Splash: how many particles, how high the balls hop and how loud, from the fall speed.
--  * Balls: each loose ball within SplashRadius of the landing hops (two damped arcs) and is back home by SettleSeconds.
--  * Throttle: a crowd of landers cannot flood a client: one burst per character per CharacterCooldown, at most
--    MaxBurstsPerSecond bursts and MaxSoundsPerSecond sounds in any second, never more than MaxLiveParticles particles alive.

local Config = require(script.Parent.Config)

local BallPitSim = {}

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

-- Tracks every character's height to spot landings. step() is called once a frame per character and returns the fall speed
-- (studs/s) when that frame is a landing, else nil. `inside` is whether the character stands over the pit's inside; leaving it
-- forgets the character (nothing accumulates for people who walk by).
--   * Falling faster than SettleSpeed: remember the fastest fall so far. (The frame that touches down moves only part of a frame's
--     fall, so its own speed under-reads; the peak is what the landing is judged on.)
--   * Anything else (stopped, or rising): if the character has just stopped (|vy| < SettleSpeed) after a fall of LandSpeed or more,
--     that is the landing; the peak starts again from nothing either way.
function BallPitSim.newTracker(cfg: any?): any
	local c = cfg or Config.BallPit
	local last: { [any]: any } = {}
	local tracker = {}
	function tracker.step(id: any, inside: boolean, y: number, now: number): number?
		if not inside then
			last[id] = nil
			return nil
		end
		local s = last[id]
		if not s or now - s.t > 0.5 then -- new, or not seen for a while (streamed out, or the pit was far away): start afresh
			last[id] = { y = y, t = now, peak = 0 }
			return nil
		end
		local vy = (y - s.y) / math.max(now - s.t, 1 / 240)
		local landing = nil
		if vy < -c.SettleSpeed then
			s.peak = math.max(s.peak, -vy)
		else
			if math.abs(vy) < c.SettleSpeed and s.peak >= c.LandSpeed then
				landing = s.peak
			end
			s.peak = 0
		end
		s.y, s.t = y, now
		return landing
	end
	function tracker.forget(id: any)
		last[id] = nil
	end
	return tracker
end

-- What a landing at `fallSpeed` looks like: { particles, bounce (studs), volume (0..1 of Config.Volume) }. A hop in (about 6.4
-- studs/s) never gets here; a 7.2-stud jump lands at about 53 and is the full splash.
function BallPitSim.splashFor(fallSpeed: number, cfg: any?): any
	local c = cfg or Config.BallPit
	local f = clamp((fallSpeed - c.LandSpeed) / (c.FullSplashSpeed - c.LandSpeed), 0, 1)
	return {
		particles = math.floor(c.MinParticles + (c.ParticlesPerBurst - c.MinParticles) * f + 0.5),
		bounce = c.BounceHeight * (0.5 + 0.5 * f),
		volume = c.Volume * (0.6 + 0.4 * f),
	}
end

-- Whether a landing `distance` studs from the camera is worth drawing (FarRadius) and hearing (HearRadius), and how loud.
function BallPitSim.reach(distance: number, cfg: any?): any
	local c = cfg or Config.BallPit
	return {
		visible = distance <= c.FarRadius,
		audible = distance <= c.HearRadius,
		gain = clamp(1 - distance / c.HearRadius, 0, 1),
	}
end

-- The loose balls: { home = { x, y, z, colour }, t0 = when the hop began (nil: resting), peak, offset (studs above home now), dirty }.
function BallPitSim.newBalls(homes: { any }): { any }
	local balls = {}
	for _, home in homes do
		table.insert(balls, { home = home, t0 = nil, peak = 0, offset = 0, dirty = false })
	end
	return balls
end

-- The height of a hop `age` seconds in: one full arc, then a smaller one, ending exactly at rest by SettleSeconds.
local FIRST_ARC = 0.55 -- the share of SettleSeconds the first arc takes
local SECOND_ARC_SHARE = 0.3 -- the second arc's height as a share of the first
function BallPitSim.bounceOffset(age: number, peak: number, cfg: any?): number
	local c = cfg or Config.BallPit
	local u = age / c.SettleSeconds
	if u <= 0 or u >= 1 then
		return 0
	end
	if u < FIRST_ARC then
		local v = u / FIRST_ARC
		return peak * 4 * v * (1 - v)
	end
	local v = (u - FIRST_ARC) / (1 - FIRST_ARC)
	return peak * SECOND_ARC_SHARE * 4 * v * (1 - v)
end

-- How high a ball `distance` studs from a landing hops: nothing past SplashRadius, most at the middle.
function BallPitSim.peakFor(distance: number, bounce: number, cfg: any?): number
	local c = cfg or Config.BallPit
	if distance > c.SplashRadius then
		return 0
	end
	return math.min(c.BounceHeight, bounce) * (0.35 + 0.65 * (1 - distance / c.SplashRadius))
end

-- A landing at (x, z): every ball within SplashRadius starts (or restarts, if the new hop is higher than what is left of
-- the old one) a hop. Returns how many balls it moved. Balls only move up and down, so they never leave the pit.
function BallPitSim.splash(balls: { any }, x: number, z: number, bounce: number, now: number, cfg: any?): number
	local c = cfg or Config.BallPit
	local moved = 0
	for _, ball in balls do
		local d = math.sqrt((ball.home.x - x) ^ 2 + (ball.home.z - z) ^ 2)
		local peak = BallPitSim.peakFor(d, bounce, c)
		if peak > 0 then
			local left = if ball.t0 then BallPitSim.bounceOffset(now - ball.t0, ball.peak, c) else 0
			if not ball.t0 or peak >= left then
				ball.t0, ball.peak = now, peak
				moved += 1
			end
		end
	end
	return moved
end

-- Advances every hop to `now`: sets ball.offset (and ball.dirty when it changed) and puts finished balls back at rest.
-- Returns how many balls are still moving. A ball is never skipped: a ball far away just gets stepped less often (updateInterval).
function BallPitSim.step(balls: { any }, now: number, cfg: any?): number
	local c = cfg or Config.BallPit
	local moving = 0
	for _, ball in balls do
		local offset = 0
		if ball.t0 then
			local age = now - ball.t0
			if age >= c.SettleSeconds then
				ball.t0 = nil
			else
				offset = BallPitSim.bounceOffset(age, ball.peak, c)
				moving += 1
			end
		end
		if offset ~= ball.offset then
			ball.offset = offset
			ball.dirty = true
		end
	end
	return moving
end

-- Seconds between ball updates: every frame near the pit, FarUpdateHz beyond FarRadius.
function BallPitSim.updateInterval(distance: number, cfg: any?): number
	local c = cfg or Config.BallPit
	return if distance > c.FarRadius then 1 / c.FarUpdateHz else 0
end

-- The crowd throttle of one client. request() is asked once per landing and answers what to draw and play:
-- { burst = bool, sound = bool, particles = n }. `visible` and `audible` come from reach(): a burst is only drawn for a visible
-- landing and a sound only played for an audible one, and only those count against the limits.
function BallPitSim.newThrottle(cfg: any?): any
	local c = cfg or Config.BallPit
	local lastBurst: { [any]: number } = {}
	local bursts: { number } = {}
	local sounds: { number } = {}
	local live: { { t: number, n: number } } = {}
	local throttle = {}

	local function prune(now: number)
		while bursts[1] and bursts[1] <= now - 1 do
			table.remove(bursts, 1)
		end
		while sounds[1] and sounds[1] <= now - 1 do
			table.remove(sounds, 1)
		end
		while live[1] and live[1].t <= now - c.ParticleLifetime do
			table.remove(live, 1)
		end
	end

	-- How many particles are alive at `now`.
	function throttle.liveParticles(now: number): number
		prune(now)
		local total = 0
		for _, burst in live do
			total += burst.n
		end
		return total
	end

	function throttle.request(id: any, now: number, particles: number, visible: boolean, audible: boolean): any
		prune(now)
		local result = { burst = false, sound = false, particles = 0 }
		local cooled = lastBurst[id] == nil or now - lastBurst[id] >= c.CharacterCooldown
		if cooled and visible and #bursts < c.MaxBurstsPerSecond and throttle.liveParticles(now) + particles <= c.MaxLiveParticles then
			result.burst, result.particles = true, particles
			lastBurst[id] = now
			table.insert(bursts, now)
			table.insert(live, { t = now, n = particles })
		end
		-- a landing that is not a burst (cooling down) makes no sound either: one splash, one sound
		if result.burst and audible and #sounds < c.MaxSoundsPerSecond then
			result.sound = true
			table.insert(sounds, now)
		end
		return result
	end

	function throttle.forget(id: any)
		lastBurst[id] = nil
	end
	return throttle
end

-- The Studio storm hook: lander number `index` of `count` lands once every `period` seconds, offset so they spread over the
-- period. True when that lander's landing time fell in (previous, now].
function BallPitSim.stormDue(index: number, count: number, previous: number, now: number, period: number): boolean
	local offset = period * (index - 1) / count
	return math.floor((now - offset) / period) > math.floor((previous - offset) / period)
end

return BallPitSim
