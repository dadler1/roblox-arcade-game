--!nonstrict
-- When the venue's prize wheel turns for a spin. Several spins close together
-- make one animation, so the wheel reads as ambient activity rather than a
-- counter of how often people spin.

local VenueWheelRules = {}

-- `last` is when the wheel last turned (nil if never), `now` the current time.
function VenueWheelRules.shouldTurn(last: number?, now: number, minSeconds: number): boolean
	return last == nil or now - last >= minSeconds
end

-- The wheel's final angle in degrees: the current angle plus whole turns plus
-- a random stop (`fraction` in 0..1). It carries no prize information.
function VenueWheelRules.endAngle(current: number, turns: number, fraction: number): number
	return current + 360 * turns + 360 * fraction
end

return VenueWheelRules
