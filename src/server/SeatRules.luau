--!nonstrict
-- Pure rules for when a Play Again request may seat a player. Kept free of
-- players and seats so it can be tested on its own; StationService supplies
-- the station, the clock and the distance.

local Config = require(game.ReplicatedStorage.Shared.Config)

local SeatRules = {}

export type PlayAgainEntry = { station: any, at: number }

function SeatRules.remember(station: any, now: number): PlayAgainEntry
	return { station = station, at = now }
end

-- A Play Again counts only just after that cabinet's result, and only while
-- the player is still next to it. `distance` is nil when the character is gone.
function SeatRules.playAgainAllowed(entry: PlayAgainEntry?, now: number, distance: number?): boolean
	if not entry or not distance then
		return false
	end
	if now - entry.at > Config.PlayAgain.Seconds then
		return false
	end
	return distance <= Config.PlayAgain.MaxDistance
end

-- A seat's occupant is allowed only if the station put that player there.
function SeatRules.occupantAllowed(tracked: Player?, occupantPlayer: Player?): boolean
	return occupantPlayer ~= nil and occupantPlayer == tracked
end

return SeatRules
