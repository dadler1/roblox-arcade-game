--!nonstrict
-- How big a worn hat or back item should be (the wear scale). Pure, so Lune
-- can test it; CosmeticService measures the wearer and scales the accessory.
--
-- Two things multiply:
--   fit    makes the item readable: hats are brought up to about
--          Config.Wear.HatFootprint head widths wide (never taller than
--          HatHeight head heights), back items up to BackLongest studs on
--          their longest side, and down to Config.Wear.BackMaxLongest (the
--          audit limit is 1.49 torso heights). Items in between are left alone.
--   body   how big this wearer's head or torso is, at scale 1, compared with
--          the default R15 avatar. A big-head or Rthro avatar has a bigger
--          Head part than a default one even with HeadScale = 1.
-- Roblox already scales a worn accessory by the humanoid's scale values
-- (HeadScale for hats, BodyHeight/Width/Depth for back items), so those are
-- divided out of the measurement here and not applied twice.

local Config = require(game.ReplicatedStorage.Shared.Config)

local WearScale = {}

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

local function valid(v: any): boolean
	return type(v) == "number" and v == v and v > 0 and v < math.huge
end

-- A scale-value that is missing (no NumberValue) counts as 1.
local function unit(v: any): number
	return if valid(v) then v else 1
end

-- How much bigger than the default R15 avatar this wearer's head (hats) or
-- torso (back items) is at scale 1.
--   measure.headWidth    Head part width (max of X and Z), studs
--   measure.headScale    Humanoid.HeadScale value, or nil
--   measure.torsoHeight  UpperTorso height, studs
--   measure.heightScale  Humanoid.BodyHeightScale value, or nil
function WearScale.body(kind: string, measure: any): number
	local W = Config.Wear
	if kind == "Hat" then
		if not valid(measure.headWidth) then
			return 1
		end
		local ratio = measure.headWidth / unit(measure.headScale) / W.DefaultHeadWidth
		return clamp(ratio, W.BodyMin, W.BodyMax)
	end
	if not valid(measure.torsoHeight) then
		return 1
	end
	local ratio = measure.torsoHeight / unit(measure.heightScale) / W.DefaultTorsoHeight
	return clamp(ratio, W.BodyMin, W.BodyMax)
end

-- The readability boost for an item whose model is `size` (x, y, z studs) at
-- default scale, for a default-sized wearer.
function WearScale.fit(kind: string, size: any, scenery: boolean?): number
	local W = Config.Wear
	if not (valid(size.x) and valid(size.y) and valid(size.z)) then
		return 1
	end
	if kind == "Hat" then
		local footprint = math.max(size.x, size.z)
		local toWidth = (if scenery then WearScale.SceneryHatFootprint else W.HatFootprint) * W.DefaultHeadWidth / footprint
		local toHeight = (if scenery then WearScale.SceneryHatHeight else W.HatHeight) * W.DefaultHeadWidth / size.y
		return clamp(math.min(toWidth, toHeight), W.HatFitMin, W.HatFitMax)
	end
	local longest = math.max(size.x, size.y, size.z)
	if longest > W.BackSaneLongest then
		return 1 -- not a believable back item (a stray part, a mesh at the wrong scale): do not shrink it to a speck; the audit names it
	end
	if longest > W.BackMaxLongest then
		return math.max(W.BackMaxLongest / longest, W.BackFitMin)
	end
	return clamp(W.BackLongest / longest, 1, W.BackFitMax)
end

-- The uniform scale to apply on top of what Roblox does already.
function WearScale.factor(kind: string, size: any, measure: any, scenery: boolean?): number
	return WearScale.fit(kind, size, scenery) * WearScale.body(kind, measure)
end

-- Scenery wearers (the walkers, dancers and DJ: NpcRig) wear hats at their modelled size or smaller, not at the players' readability boost:
-- Config.Wear.HatFootprint (1.4 head widths) makes a hat look oversized on a small non-player head. Daniel, playtest 2026-11-03.
WearScale.SceneryHatFootprint = 1.15 -- head widths a scenery hat is brought to (up or down)
WearScale.SceneryHatHeight = 1.2 -- ...and never taller than this many
WearScale.HatMargin = 0.25 -- head widths of brim or propeller allowed beyond the footprint

-- The widest a worn hat may be against its wearer's head, as a multiple of the head's width: the fitted footprint plus a margin for
-- a brim or a propeller. NpcRig.hatRatios measures worn hats against it (the dev command "npchats", the rehearsal).
function WearScale.maxHatRatio(): number
	return WearScale.SceneryHatFootprint + WearScale.HatMargin
end

return WearScale
