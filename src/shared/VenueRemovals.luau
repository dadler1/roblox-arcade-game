--!nonstrict
-- Launch removals (R-0068 stadium, R-0075 ball pit): pure decisions, so Lune can test them. Each removal has one config switch
-- (Config.AuraBattles.Live for the stadium, Config.BallPit.Enabled for the ball pit); the code stays and the switch brings it back.
-- The server side (moving the models away, closing the floor) is server/VenueRemovals.

local VenueRemovals = {}

-- Is the stadium (the MogArena model, its crowd, signs and floor hole) part of the venue?
function VenueRemovals.arenaOn(config: any): boolean
	return config.AuraBattles.Live == true
end

-- Is the ball pit part of the venue?
function VenueRemovals.ballPitOn(config: any): boolean
	return config.BallPit.Enabled == true
end

-- What the server does at start, as a list of { name, parent } models to move to ServerStorage. `names` is the list of
-- child names found (Arcade's MogArena, Venue's BallPit) so the caller can pass what exists.
function VenueRemovals.modelsToMove(config: any): { string }
	local out = {}
	if not VenueRemovals.arenaOn(config) then
		table.insert(out, "MogArena")
	end
	if not VenueRemovals.ballPitOn(config) then
		table.insert(out, "BallPit")
	end
	return out
end

return VenueRemovals
