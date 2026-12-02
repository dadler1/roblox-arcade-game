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

-- "Play again together" (R-0082 D1): offered after a finished match of a listed game with two humans still seated at the end. Not
-- after a forfeit or a partner who left (the result names a leaver), not with the Studio bot and not for a practice round.
export type PlayTogetherMatch = {
	gameType: string,
	humans: number, -- players in the roster still seated at the end
	rosterSize: number,
	botMatch: boolean?,
	practice: boolean?,
	forfeit: boolean?,
	leaver: number?,
}
function SeatRules.playTogetherOffered(m: PlayTogetherMatch): boolean
	local cfg = Config.PlayTogether
	if not cfg.Enabled or not cfg.Games[m.gameType] then
		return false
	end
	if m.rosterSize ~= 2 or m.humans ~= 2 then
		return false
	end
	return not m.botMatch and not m.practice and not m.forfeit and m.leaver == nil
end

-- Whether a player may still vote in, or be seated by, an open "Play again together" vote (D4, D6). Fed only from server state:
-- `inVote` (the server opened a vote with this player in it), the clock and the window's end, the distance to the player's old
-- seat (nil when the character is gone), whether the player sits at any station, and whether the old seat is free.
export type PlayTogetherCheck = {
	inVote: boolean,
	now: number,
	closesAt: number,
	distance: number?,
	seated: boolean,
	seatFree: boolean,
}
function SeatRules.playTogetherAllowed(c: PlayTogetherCheck): boolean
	if not c.inVote or c.seated or not c.seatFree or not c.distance then
		return false
	end
	if c.now >= c.closesAt then
		return false
	end
	return c.distance <= Config.PlayTogether.MaxDistance
end

-- A seat's occupant is allowed only if the station put that player there.
function SeatRules.occupantAllowed(tracked: Player?, occupantPlayer: Player?): boolean
	return occupantPlayer ~= nil and occupantPlayer == tracked
end

return SeatRules
