--!nonstrict
-- Near-miss rules of the two 3D arcade games (card arcade-replay-3d, R-0033): when the player slips past danger by a hair, the screen
-- says so ("ALMOST!" on Mountain Racers, "WHOOSH!" on Snack Drop). Pure functions of the numbers the sim already holds; a caller reads
-- them AFTER a step and never feeds anything back, so a near miss cannot change a score, a crash or a payout.

local ArcadeNear = {}

-- How far two intervals on a line are apart (0 when they touch or overlap).
local function gap(a0: number, a1: number, b0: number, b1: number): number
	return math.max(0, math.max(b0 - a1, a0 - b1))
end

-- Mountain Racers: a car at lateral position `carX` (half width `half`) has just driven past obstacle `o` (a rock {"rock", d, x, radius}
-- or a log {"log", d, x0, x1}) without hitting it. True when it cleared by less than `margin` track units. Strips, bumps and ramps are
-- not dangers. The caller checks that the car crossed the obstacle's line this tick, was not airborne and did not crash.
function ArcadeNear.racerPass(o: { any }, carX: number, half: number, margin: number): boolean
	local kind = o[1]
	local clearance
	if kind == "rock" then
		clearance = math.abs(carX - o[3]) - o[4] - half
	elseif kind == "log" then
		clearance = gap(carX - half, carX + half, o[3], o[4])
		if carX + half > o[3] and carX - half < o[4] then
			return false -- the car overlaps the log's span: that is a hit (or a jump), not a miss
		end
	else
		return false
	end
	return clearance >= 0 and clearance < margin
end

-- Snack Drop: danger of `radius` landed or passed `distance` from the player. A near miss is outside the radius (it did not stun) and
-- within `margin` more.
function ArcadeNear.whoosh(distance: number, radius: number, margin: number): boolean
	return distance > radius and distance <= radius + margin
end

return ArcadeNear
