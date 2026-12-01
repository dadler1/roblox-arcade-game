--!nonstrict
-- When the venue's hero claw dips for a play. Several plays close together
-- make one dip, so the claw reads as ambient activity rather than a
-- counter of how often people play.

local VenueWheelRules = {}

-- `last` is when the claw last dipped (nil if never), `now` the current time.
function VenueWheelRules.shouldTurn(last: number?, now: number, minSeconds: number): boolean
	return last == nil or now - last >= minSeconds
end

return VenueWheelRules
