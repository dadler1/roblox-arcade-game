--!nonstrict
-- The maths of the prize tiles' shimmer in the spin menu (card wheel-prize-shimmer, R-0051), pure so Lune can test it; the
-- client driver (client/PrizeShimmerDriver) draws it. Every prize tile breathes a little and carries a twinkling star (faint on
-- Common and Rare, R-0051); rarer tiers are stronger and add a glint that travels round the ring (Rare up) and a second star (Legendary). Nothing here knows a Roblox type: a sample is plain numbers.
--   sample(rarity, t, phase) -> { ring = 0..peak, glint = 0..glintPeak, sweepAngle = degrees | nil, stars = { alpha, ... } }
-- Flash limit source: WCAG 2.1 SC 2.3.1 (w3.org/TR/WCAG21/#three-flashes-or-below-threshold), at most 3 flashes in any 1 s; no Roblox rule found (docs/cards/wheel-prize-shimmer.md, "Flash safety").
-- Flash safety (the spec asserts each): at most Config.PrizeShimmer.MaxFlashesPerSecond peaks a second per tile, a smooth rise
-- (rest to peak takes at least RampMin of a cycle: the envelope is a raised cosine, half a cycle), ring and stars only.

local Config = require(game.ReplicatedStorage.Shared.Config)

local PrizeShimmer = {}

local TAU = math.pi * 2
local PHI = 0.6180339887498949

local function cfg()
	return Config.PrizeShimmer
end

function PrizeShimmer.maxFlashesPerSecond(): number
	return cfg().MaxFlashesPerSecond
end

-- The tier's numbers (the Common tier's for a name it does not know, so a stray rarity still shimmers gently).
function PrizeShimmer.params(rarity: string)
	local tier = cfg().Tiers[rarity] or cfg().Tiers.Common
	return {
		period = tier.period,
		peak = tier.peak,
		sweep = tier.glint > 0,
		glintPeak = tier.glint,
		width = tier.width,
		stars = #tier.stars,
		starPeak = tier.starPeak,
		starScale = math.clamp(tier.starScale or 1, 1, cfg().StarScaleCap),
		calm = tier.period, -- the cycle the tile rests to its static look in
	}
end

-- A tile's place in the cycle, spread with the golden ratio so neighbours never peak together (the same for a given index).
function PrizeShimmer.phaseOf(index: number, count: number?): number
	if (count or 2) <= 1 then
		return 0
	end
	return ((index - 1) * PHI) % 1
end

-- 0 at rest, 1 at the top, a raised cosine over one cycle (u in cycles): rest to top takes half a cycle.
local function envelope(u: number): number
	return 0.5 - 0.5 * math.cos((u % 1) * TAU)
end

-- The look at time `t` seconds for a tile with `phase` (0..1). Pure and total: any t, any phase, any rarity.
function PrizeShimmer.sample(rarity: string, t: number, phase: number)
	local tier = cfg().Tiers[rarity] or cfg().Tiers.Common
	local u = t / tier.period + phase + (tier.phaseShift or 0) -- the shift moves a whole tier, so tiers' peaks do not line up
	local sample = { ring = tier.peak * envelope(u), glint = 0, sweepAngle = nil, stars = {} }
	if tier.glint > 0 then
		-- the glint rides the ring's own cycle: a bright band crosses the ring, half a turn of the band is one pass
		sample.glint = tier.glint * envelope(u)
		sample.sweepAngle = (u % 1) * 180
	end
	for i, offset in tier.stars do
		-- a star is a quick twinkle: the envelope to the power 1.5, so it is at its top only briefly (it still rises over half a cycle)
		local e = envelope(u + offset)
		sample.stars[i] = tier.starPeak * e ^ 1.5
	end
	return sample
end

-- Peaks a second for one tile: the ring breath, the glint and each star count one each, once a cycle.
function PrizeShimmer.flashesPerSecond(rarity: string): number
	local tier = cfg().Tiers[rarity] or cfg().Tiers.Common
	local events = 1 + (if tier.glint > 0 then 1 else 0) + #tier.stars
	return events / tier.period
end

-- How visible a tier's shimmer is, measured on the same samples the driver draws, at Visible.SampleHz frames a second over a
-- minute (phase 0). The lead twinkle is the first star (the ring if a tier had none). amplitude is its peak minus its rest, share
-- the fraction of frames at or above Visible.MinAlpha, runFrames the longest unbroken run of such frames, maxStep the biggest
-- single-frame move as a share of the amplitude, strength = amplitude * share (rarer must be larger).
function PrizeShimmer.visibility(rarity: string)
	local v = cfg().Visible
	local tier = cfg().Tiers[rarity] or cfg().Tiers.Common
	local frames = math.floor(v.SampleHz * 60)
	local lo, hi = math.huge, -math.huge
	local seen, run, longest = 0, 0, 0
	local alphas = {}
	for i = 0, frames - 1 do
		local s = PrizeShimmer.sample(rarity, i / v.SampleHz, 0)
		local a = if #tier.stars > 0 then s.stars[1] else s.ring
		alphas[i] = a
		lo, hi = math.min(lo, a), math.max(hi, a)
		if a >= v.MinAlpha then
			seen += 1
			run += 1
			longest = math.max(longest, run)
		else
			run = 0
		end
	end
	local amplitude = hi - lo
	local step = 0
	for i = 1, frames - 1 do
		step = math.max(step, math.abs(alphas[i] - alphas[i - 1]))
	end
	local share = seen / frames
	return {
		amplitude = amplitude,
		share = share,
		runFrames = longest,
		maxStep = if amplitude > 0 then step / amplitude else 0,
		strength = amplitude * share,
	}
end

-- The look a driver draws: the animated sample, or with `reduced` the static look (the tier colour ring at rest, no glint, no
-- stars; `t` and `phase` are ignored, so nothing depends on time).
function PrizeShimmer.resolve(rarity: string, reduced: boolean, t: number?, phase: number?)
	if reduced then
		return { ring = 0, glint = 0, sweepAngle = nil, stars = {} }
	end
	return PrizeShimmer.sample(rarity, t or 0, phase or 0)
end

return PrizeShimmer
