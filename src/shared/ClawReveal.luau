--!nonstrict
-- The claw reveal's timeline (R-0074, slice A). Pure: no Instances, so a Lune spec checks the order, the lengths and the flashes.
-- client/ClawArt draws whatever `stateAt` returns; the server is not involved (it decided the prize before the claw moved).
--
-- Fairness rules in code: every claw step has one length for every rarity; the claw goes straight down, closes and lifts the capsule
-- it grabbed (no slip, swing back or release step); only the Legendary extra is longer, and it starts after the capsule shows its colour.
-- Times are seconds from the moment the server result arrives. Positions are grid units: the claw box is Config.ClawReveal.Grid wide.

local Config = require(script.Parent.Config)

local ClawReveal = {}

local C = Config.ClawReveal

ClawReveal.StepNames = { "move", "descend", "grab", "lift", "carry", "crack", "pop" }

local function clamp01(x: number): number
	return math.max(0, math.min(1, x))
end

-- p(t, a, b): how far t is from a (0) to b (1), clamped.
local function prog(t: number, a: number, b: number): number
	if b <= a then
		return if t >= b then 1 else 0
	end
	return clamp01((t - a) / (b - a))
end

local function lerp(a: number, b: number, x: number): number
	return a + (b - a) * x
end

local function quadOut(x: number): number
	return 1 - (1 - x) * (1 - x)
end

local function quadIn(x: number): number
	return x * x
end

local function quadInOut(x: number): number
	return if x < 0.5 then 2 * x * x else 1 - (-2 * x + 2) ^ 2 / 2
end

local function sineInOut(x: number): number
	return -(math.cos(math.pi * x) - 1) / 2
end

local function backOut(x: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- The colour of the lit capsule: the server's rarity, from the one table.
function ClawReveal.capsuleColor(rarity: string): Color3
	return Config.RarityColors[rarity]
end

-- The rarity pips on the lit capsule (1 to 4).
function ClawReveal.pips(rarity: string): number
	for i, name in Config.Rarities do
		if name == rarity then
			return i
		end
	end
	return 1
end

-- The pile: PileCapsules capsules, the same drawing each, in rows. Returns { { x, y, row } } in grid units; the top row can be picked.
function ClawReveal.pile(): { { x: number, y: number, row: number } }
	local out = {}
	for row, count in C.PileRows do
		local y = C.PileRowY[row]
		for i = 1, count do
			table.insert(out, { x = C.Grid / 2 + (i - (count + 1) / 2) * C.PileSpacing, y = y, row = row })
		end
	end
	return out
end

-- The capsules the claw can pick (top row), as x positions; the choice is for looks only.
function ClawReveal.pickXs(): { number }
	local xs = {}
	for _, cap in ClawReveal.pile() do
		if cap.row == 1 then
			table.insert(xs, cap.x)
		end
	end
	return xs
end

-- The plan for one play. `factor` is the quicker-reveal perk (1 = none, 0.6 = fastest): it shortens the claw steps only.
-- Returns { steps = { { name, from, to } }, extra = { from, to } or nil, clawEnd, popFrom, cardAt, armedAt, total, factor }.
function ClawReveal.plan(rarity: string, factor: number?): any
	local f = factor or 1
	local lengths = {
		move = C.MoveSeconds,
		descend = C.DropSeconds,
		grab = C.GrabSeconds,
		lift = C.LiftSeconds,
		carry = C.CarrySeconds,
		crack = C.CrackSeconds,
		pop = C.PopSeconds,
	}
	local steps = {}
	local t = 0
	local extra = nil
	local popFrom = 0
	for _, name in ClawReveal.StepNames do
		if name == "pop" and rarity == "Legendary" then
			extra = { from = t, to = t + C.LegendaryExtraSeconds }
			t = extra.to -- the extra is not scaled: it is the build-up, not a claw step
		end
		local len = lengths[name] * f
		if name == "pop" then
			popFrom = t
		end
		table.insert(steps, { name = name, from = t, to = t + len })
		t += len
	end
	local guard = Config.WheelSpin.RevealGuardSeconds
	return {
		rarity = rarity,
		factor = f,
		steps = steps,
		extra = extra,
		popFrom = popFrom,
		cardAt = t,
		armedAt = t + guard,
		total = t + guard,
	}
end

function ClawReveal.step(plan: any, name: string): any
	for _, s in plan.steps do
		if s.name == name then
			return s
		end
	end
	return nil
end

-- The seconds of the claw steps alone (move to crack, and the pop, without the Legendary extra).
function ClawReveal.clawSeconds(plan: any): number
	local sum = 0
	for _, s in plan.steps do
		sum += s.to - s.from
	end
	return sum
end

-- When the capsule starts to show its rarity colour (it lights during the lift).
function ClawReveal.lightFrom(plan: any): number
	return ClawReveal.step(plan, "lift").from + C.LightDelaySeconds * plan.factor
end

-- The flash pulses (times of each peak). Common and Rare flash once at the crack, Epic adds one at the pop, Legendary one more mid extra
-- and one at the pop. Two peaks are never closer than FlashMinGap, so no 1 s window holds more than MaxFlashesPerSecond.
function ClawReveal.flashTimes(plan: any): { number }
	local rarity = plan.rarity
	local crack = ClawReveal.step(plan, "crack")
	local pop = ClawReveal.step(plan, "pop")
	local want = C.FlashPulses[rarity] or 1
	local anticipation = C.AnticipationSeconds * plan.factor
	local times = { crack.from + anticipation }
	if want == 2 then
		table.insert(times, pop.from + 0.22 * plan.factor)
	elseif want >= 3 then
		table.insert(times, plan.extra.from + 0.55)
		table.insert(times, pop.from)
	end
	for i = 2, #times do
		times[i] = math.max(times[i], times[i - 1] + C.FlashMinGap)
	end
	return times
end

-- The flash's alpha at time t: a triangle pulse of FlashSeconds at each peak, never above the rarity's peak.
function ClawReveal.flashAlpha(plan: any, t: number): number
	local peak = C.FlashPeak[plan.rarity] or 0.3
	local alpha = 0
	local half = C.FlashSeconds / 2
	for _, tp in ClawReveal.flashTimes(plan) do
		local d = math.abs(t - tp)
		if d < half then
			alpha = math.max(alpha, peak * (1 - d / half))
		end
	end
	return alpha
end

-- Peaks inside any window of `window` seconds, at most (3 in 1 s).
function ClawReveal.flashPeaks(plan: any, window: number?): number
	local w = window or 1
	local times = ClawReveal.flashTimes(plan)
	local best = 0
	for i = 1, #times do
		local n = 0
		for j = i, #times do
			if times[j] - times[i] < w then
				n += 1
			end
		end
		best = math.max(best, n)
	end
	return best
end

-- Confetti piece i of `count` at `age` seconds after the pop: a pure formula, so the pool never makes an instance per frame.
-- Returns { x, y, rotation, alpha } relative to the pet's centre, in grid units.
function ClawReveal.confetti(i: number, count: number, age: number): { x: number, y: number, rotation: number, alpha: number }
	local a = (i / count) * math.pi * 2 + ((i * 37) % 11) / 11 * 0.4
	local dist = (38 + ((i * 53) % 17) / 17 * 40) * quadOut(clamp01(age / 0.7))
	local fall = 14 * age * age
	return {
		x = math.sin(a) * dist,
		y = -math.cos(a) * dist + fall,
		rotation = ((i * 29) % 90) + 120 * age,
		alpha = clamp01(1 - age / 1.3),
	}
end

-- The state of the claw box at time t. `plan` from `plan()`, `pickX` the capsule the claw takes (any of `pickXs()`).
-- Every field is a number or a boolean; ClawArt applies them. Positions are grid units, angles degrees, scales 1 = normal.
function ClawReveal.stateAt(plan: any, t: number, pickX: number?): any
	local x0 = pickX or C.Grid / 2
	local rest = C.Grid / 2
	local pickY = C.PileRowY[1]
	local grabY = pickY - C.GrabDepth
	local move, descend, grab, lift, carry, crack, pop =
		ClawReveal.step(plan, "move"),
		ClawReveal.step(plan, "descend"),
		ClawReveal.step(plan, "grab"),
		ClawReveal.step(plan, "lift"),
		ClawReveal.step(plan, "carry"),
		ClawReveal.step(plan, "crack"),
		ClawReveal.step(plan, "pop")
	local f = plan.factor
	local s = {
		clawX = lerp(rest, x0, quadInOut(prog(t, move.from, move.to))),
		hubY = C.RestHubY,
		prong = C.ProngRest,
		hubSquashX = 1,
		hubSquashY = 1,
		capsuleShown = true, -- the held capsule (the pile's own copy of it is hidden from the grab)
		capsuleX = x0,
		capsuleY = pickY,
		capsuleScale = 1,
		capsuleSquashX = 1,
		capsuleSquashY = 1,
		light = 0, -- 0 to 1: the dome lit in the rarity colour
		pips = false,
		partSplit = 0, -- 0 to 1: the halves part
		partAlpha = 1,
		core = 0, -- the white core's size, 0 to 1 (1.5 at the Legendary build-up)
		pileDim = 1,
		clawDim = 1,
		pickTaken = false, -- the pile's own copy of the capsule is hidden from the grab
		clawAttached = false, -- the claw holds the capsule (grab to lift end)
		petScale = 0,
		petY = C.PetY + 8,
		rays = 0,
		raysTurn = 0,
		flash = ClawReveal.flashAlpha(plan, t),
		confettiAge = nil,
		bulbsLit = false,
		cardShown = t >= plan.cardAt,
	}
	-- the prongs open while the claw crosses, then stay open until the grab
	s.prong = lerp(C.ProngRest, C.ProngOpen, quadOut(prog(t, move.from + 0.25 * (move.to - move.from), move.to)))
	s.hubY = lerp(C.RestHubY, grabY, quadOut(prog(t, descend.from, descend.to)))
	-- the grab: the prongs close by 0.83 of the step, the hub squashes at contact (half way) and the capsule with it
	if t >= grab.from then
		s.prong = lerp(C.ProngOpen, C.ProngClosed, quadIn(prog(t, grab.from, grab.from + 0.83 * (grab.to - grab.from))))
		local contact = grab.from + 0.5 * (grab.to - grab.from)
		if t >= contact then
			local bump = math.max(0, 1 - (t - contact) / (0.12 * f))
			s.hubSquashY = 1 - 0.1 * bump
			s.hubSquashX = 1 + 0.07 * bump
			s.capsuleSquashY = 1 - 0.08 * bump
		end
		s.clawAttached = true
		s.pickTaken = true
	end
	if t >= lift.from then
		s.hubY = lerp(grabY, C.RestHubY, sineInOut(prog(t, lift.from, lift.to)))
		s.hubSquashY = 1 + 0.06 * math.max(0, 1 - math.abs(t - (lift.from + 0.05 * f)) / (0.1 * f))
	end
	if s.clawAttached then
		s.capsuleX = s.clawX
		s.capsuleY = s.hubY + C.GrabDepth
	end
	-- the light: from LightDelaySeconds after the lift starts, in the rarity colour, for every rarity alike
	local lightFrom = ClawReveal.lightFrom(plan)
	s.light = quadOut(prog(t, lightFrom, lightFrom + C.LightSeconds * f))
	s.pips = s.light > 0
	s.core = s.light
	if t >= carry.from then
		local k = quadInOut(prog(t, carry.from, carry.to))
		s.clawAttached = false
		s.capsuleX = lerp(x0, rest, k)
		s.capsuleY = lerp(C.RestHubY + C.GrabDepth, C.CarryY, k)
		s.capsuleScale = lerp(1, 1.9, k)
		s.pileDim = lerp(1, 0.5, k)
		s.clawDim = lerp(1, 0.6, k)
		s.prong = lerp(C.ProngClosed, C.ProngOpen, prog(t, carry.from + 0.657 * (carry.to - carry.from), carry.to))
		s.clawX = x0
	end
	if t >= crack.from then
		local anticipation = C.AnticipationSeconds * f
		local a = prog(t, crack.from, crack.from + anticipation)
		local open = prog(t, crack.from + anticipation, crack.to)
		s.capsuleSquashX = lerp(1, 1.09, a) -- the squash releases as the halves part
		s.capsuleSquashY = lerp(1, 0.9, a)
		if open > 0 then
			s.capsuleSquashX = lerp(1.09, 1, quadOut(open))
			s.capsuleSquashY = lerp(0.9, 1, quadOut(open))
		end
		s.core = lerp(1, 1.3, a)
		s.partSplit = quadOut(open)
		s.partAlpha = 1 - open
	end
	if plan.extra and t >= plan.extra.from then
		local e = prog(t, plan.extra.from, plan.extra.to)
		s.rays = quadOut(prog(t, plan.extra.from, plan.extra.from + 0.35))
		s.raysTurn = (t - plan.extra.from) * C.RayTurnDegrees
		s.core = lerp(1.3, 1.5, e)
		s.partSplit = 1
		s.partAlpha = 0
	end
	if t >= pop.from then
		local k = prog(t, pop.from, pop.to)
		s.petScale = lerp(0.25, 1, backOut(k))
		s.petY = lerp(C.PetY + 8, C.PetY, quadOut(k))
		s.confettiAge = t - pop.from
		s.capsuleShown = false
		s.core = 0
		s.rays = if plan.extra then s.rays * (1 - k) else 0
		s.bulbsLit = true
	end
	if t >= plan.cardAt then
		s.petScale = 1
		s.petY = C.PetY
		s.confettiAge = nil
		s.bulbsLit = true
		s.rays = 0
		s.cardShown = true
	end
	return s
end

-- Skip: shown from SkipAfterSeconds until the card shows, never with reduced motion (the hold is shorter than the delay).
function ClawReveal.skipState(plan: any, t: number, reduced: boolean?): { visible: boolean, key: string? }
	if reduced then
		return { visible = false }
	end
	return { visible = t >= C.SkipAfterSeconds and t < plan.cardAt }
end

-- Skip is never bound to Space: the jump key. `Config.ClawReveal` has no key and the screen binds none; the spec checks the screen.
ClawReveal.SkipKey = nil

-- The state one tap on Skip shows: the card's moment, with no travel, flash or confetti (the same state as `stateAt(plan.cardAt)`).
function ClawReveal.skippedState(plan: any, pickX: number?): any
	return ClawReveal.stateAt(plan, plan.cardAt, pickX)
end

-- Reduced motion: one still frame (the claw holding the lit capsule, pips shown) for HoldSeconds, then the card.
function ClawReveal.reducedPlan(rarity: string): any
	local plan = ClawReveal.plan(rarity, 1)
	return {
		rarity = rarity,
		holdSeconds = C.HoldSeconds,
		cardAt = C.HoldSeconds,
		still = ClawReveal.stateAt(plan, ClawReveal.step(plan, "lift").to, nil),
		plan = plan,
	}
end

-- The sounds of the card's moment: the pop (Collect) and, for Epic and Legendary, the rarity stinger. Skip and calm motion play exactly these
-- (R-0080): the sounds stay when the motion goes. Returns { { sound, volume } }.
function ClawReveal.finalCues(rarity: string): { { sound: string, volume: number } }
	local out = { { sound = C.Sounds.Pop, volume = C.Volumes.Pop } }
	if rarity == "Epic" then
		table.insert(out, { sound = C.Sounds.Epic, volume = C.Volumes.Epic })
	elseif rarity == "Legendary" then
		table.insert(out, { sound = C.Sounds.Legendary, volume = C.Volumes.Legendary })
	end
	return out
end

-- Sound cues of a plan, in time order: { { t, sound, volume, stopAt? } } for Sfx.play (names from Config.ClawReveal.Sounds). The motor runs
-- from the move to the grab and again from the lift to the end of the carry (`stopAt`: the window fades it out, and Skip or close stops it
-- sooner). Grab when the prongs meet, Crack after the capsule's squash, the Legendary stinger at the extra, Pop at the pop (with the Epic
-- stinger on Epic). Common and Rare get no stinger and no "miss" sound. No cue repeats a name except the two motor runs.
function ClawReveal.cues(plan: any): { { t: number, sound: string, volume: number, stopAt: number?, name: string? } }
	local grab = ClawReveal.step(plan, "grab")
	local lift = ClawReveal.step(plan, "lift")
	local carry = ClawReveal.step(plan, "carry")
	local crack = ClawReveal.step(plan, "crack")
	local pop = ClawReveal.step(plan, "pop")
	local out = {
		{ t = 0, sound = C.Sounds.Motor, volume = C.Volumes.Motor, stopAt = grab.from },
		{ t = grab.from + C.GrabSoundDelay * plan.factor, sound = C.Sounds.Grab, volume = C.Volumes.Grab },
		{ t = lift.from, sound = C.Sounds.Motor, volume = C.Volumes.Motor, stopAt = carry.to },
		{ t = crack.from + C.AnticipationSeconds * plan.factor, sound = C.Sounds.Crack, volume = C.Volumes.Crack, name = "crack" }, -- the one cue the claw punch and the phone tap follow
	}
	if plan.extra then
		table.insert(out, { t = plan.extra.from, sound = C.Sounds.Legendary, volume = C.Volumes.Legendary })
	end
	for _, cue in ClawReveal.finalCues(plan.rarity) do
		if not (cue.sound == C.Sounds.Legendary and plan.extra) then -- the Legendary stinger already played at the extra (if the plan has none, it plays with the pop, as Skip does)
			table.insert(out, { t = pop.from, sound = cue.sound, volume = cue.volume })
		end
	end
	return out
end

return ClawReveal
