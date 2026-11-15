--!nonstrict
-- The motion of a following pet: a bob, a sway, a lean and trail into the
-- player's movement, a lazy drift for some styles, a springy hop when the
-- player jumps, and a cute idle trick now and then while the player stands
-- still (a wiggle, a twirl, two hops, a nod, a nuzzle toward the player, and for
-- the bolder pets a flip or a lap around its spot). Pure,
-- so Lune can test it; the client's PetAnimator feeds it the player's velocity
-- each frame and writes the result to the pet's anchor.
--
-- Space: x is the player's right, y up, z backwards (a player faces -z), so a
-- pet that trails behind has a positive z. Angles are radians for
-- CFrame.Angles(pitch, yaw, roll): a negative pitch is nose down.

local Config = require(game.ReplicatedStorage.Shared.Config)

local PetMotion = {}

export type State = {
	t: number,
	phase: number, -- desync between pets, in radians
	pitch: number,
	roll: number,
	trailX: number,
	trailZ: number,
	hop: number,
	hopVelocity: number,
	seed: number,
	nextTrickAt: number,
	tricksPlayed: number,
	trick: string?, -- the trick being played
	trickStart: number,
}

export type Input = {
	forward: number, -- speed along the player's facing, studs/s (negative: backing up)
	side: number, -- speed to the player's right, studs/s
	jumped: boolean?, -- true on the frame the player left the ground
	tricks: { string }?, -- the tricks this pet may play; the style's list when nil
}

export type Pose = {
	x: number,
	y: number,
	z: number,
	pitch: number,
	yaw: number,
	roll: number,
}

local TAU = math.pi * 2

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

-- A repeatable number in [0, 1) for a pet's nth choice.
local function rand(seed: number, n: number): number
	local v = math.sin(n * 12.9898 + seed * 78.233) * 43758.5453
	return v - math.floor(v)
end

local function trickDelay(seed: number, n: number): number
	local every = Config.PetMotion.TrickEvery
	return every.min + (every.max - every.min) * rand(seed, n)
end

-- 0 to 1 and back to 0 over a trick, so every trick starts and ends at rest.
local function envelope(u: number): number
	return math.sin(math.pi * u)
end

-- What a trick adds to the pose `u` (0 to 1) of the way through.
local function trickPose(name: string, u: number, t: number): (number, number, number, number, number, number)
	local spec = Config.PetMotion.Tricks[name]
	local env = envelope(u)
	-- returns dx, dy, dz, dPitch, dYaw, dRoll
	if name == "Wiggle" then
		return 0, 0, 0, 0, 0, spec.roll * math.sin(TAU * spec.hz * t) * env
	elseif name == "Twirl" then
		return 0, spec.hop * env, 0, 0, TAU * (u * u * (3 - 2 * u)), 0
	elseif name == "Hop" then
		return 0, spec.height * math.abs(math.sin(math.pi * spec.hops * u)), 0, 0, 0, 0
	elseif name == "Nod" then
		return 0, 0, 0, -spec.pitch * math.sin(TAU * spec.nods * u) * env, 0, 0
	elseif name == "Flip" then
		return 0, spec.hop * env, 0, -TAU * (u * u * (3 - 2 * u)), 0, 0
	elseif name == "Orbit" then
		return spec.radius * (math.cos(TAU * u) - 1), 0, spec.radius * math.sin(TAU * u), 0, 0, 0
	elseif name == "Nuzzle" then
		return -spec.toward * env, spec.bob * math.sin(TAU * 4 * u) * env, -spec.toward * 0.6 * env, 0, 0, 0
	end
	return 0, 0, 0, 0, 0, 0
end

-- The style table for a name; an unknown or missing name gets the default.
function PetMotion.style(name: string?): any
	local styles = Config.PetMotion.Styles
	return (name and styles[name]) or styles[Config.PetMotion.DefaultStyle]
end

-- A fresh state. `seed` (any number, e.g. the player's UserId) gives each pet
-- its own phase so a crowd doesn't bob in step.
function PetMotion.newState(seed: number?): State
	local phase = ((seed or 0) * 2.399963) % TAU -- golden-angle steps spread out well
	local trickSeed = seed or 0
	return {
		t = 0,
		phase = phase,
		pitch = 0,
		roll = 0,
		trailX = 0,
		trailZ = 0,
		hop = 0,
		hopVelocity = 0,
		seed = trickSeed,
		nextTrickAt = trickDelay(trickSeed, 0),
		tricksPlayed = 0,
		trick = nil,
		trickStart = 0,
	}
end

-- Starts a named idle trick now (the Timing Clash's entrance asks a pet for a hop, a twirl or a lap). False for a trick PetMotion does
-- not have. A trick already playing is replaced.
function PetMotion.startTrick(state: State, name: string): boolean
	if Config.PetMotion.Tricks[name] == nil then
		return false
	end
	state.trick = name
	state.trickStart = state.t
	state.tricksPlayed += 1
	return true
end

-- Advances `state` by `dt` seconds and returns the pose to put on the pet.
function PetMotion.step(state: State, styleName: string?, dt: number, input: Input): Pose
	local C = Config.PetMotion
	local s = PetMotion.style(styleName)
	dt = clamp(dt, 0, C.MaxStep)
	state.t += dt
	local forward = if input.forward == input.forward then input.forward else 0 -- NaN guard
	local side = if input.side == input.side then input.side else 0

	-- Lean, roll and trail ease toward what the movement asks for.
	local follow = 1 - math.exp(-C.LeanResponse * dt)
	local targetPitch = clamp(-forward * s.leanPerSpeed, -s.leanMax, s.leanMax)
	local targetRoll = clamp(side * s.rollPerSpeed, -s.rollMax, s.rollMax)
	local targetTrailZ = clamp(forward * s.trailPerSpeed, -s.trailMax, s.trailMax)
	local targetTrailX = clamp(-side * s.trailPerSpeed, -s.trailMax, s.trailMax)
	state.pitch += (targetPitch - state.pitch) * follow
	state.roll += (targetRoll - state.roll) * follow
	state.trailZ += (targetTrailZ - state.trailZ) * follow
	state.trailX += (targetTrailX - state.trailX) * follow

	-- The hop is a damped spring that a jump kicks upward.
	if input.jumped then
		state.hopVelocity = s.hopImpulse
	end
	local hopAccel = -C.Hop.Stiffness * state.hop - C.Hop.Damping * state.hopVelocity
	state.hopVelocity += hopAccel * dt
	state.hop += state.hopVelocity * dt

	local t, phase = state.t, state.phase

	-- An idle trick starts when the player has been still and it is time; one
	-- already playing finishes even if the player moves.
	local idle = math.sqrt(forward * forward + side * side) < C.IdleSpeed
	local list = input.tricks or s.tricks
	if state.trick == nil and idle and t >= state.nextTrickAt and list and #list > 0 then
		local pick = list[1 + math.floor(rand(state.seed, state.tricksPlayed + 100) * #list) % #list]
		if C.Tricks[pick] then
			state.trick = pick
			state.trickStart = t
		else
			state.nextTrickAt = t + trickDelay(state.seed, state.tricksPlayed + 1)
		end
		state.tricksPlayed += 1
	end
	local tx, ty, tz, tPitch, tYaw, tRoll = 0, 0, 0, 0, 0, 0
	if state.trick then
		local spec = C.Tricks[state.trick]
		local u = (t - state.trickStart) / spec.dur
		if u >= 1 then
			state.trick = nil
			state.nextTrickAt = t + trickDelay(state.seed, state.tricksPlayed)
		else
			tx, ty, tz, tPitch, tYaw, tRoll = trickPose(state.trick, u, t - state.trickStart)
		end
	end

	local bob = s.bobAmp * math.sin(TAU * s.bobHz * t + phase)
	local drift = TAU * s.driftHz * t + phase
	return {
		x = state.trailX + s.driftRadius * math.cos(drift) + tx,
		y = bob + state.hop + ty,
		z = state.trailZ + s.driftRadius * math.sin(drift) + tz,
		pitch = state.pitch + tPitch,
		yaw = s.swayYaw * math.sin(TAU * s.swayYawHz * t + phase * 0.5) + tYaw,
		roll = state.roll + s.swayRoll * math.sin(TAU * s.swayRollHz * t + phase * 1.5) + tRoll,
	}
end

return PetMotion
