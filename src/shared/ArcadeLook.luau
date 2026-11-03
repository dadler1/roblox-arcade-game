--!nonstrict
-- The rule behind the Arcade's client-side darkness: is a player inside the
-- Arcade (Config.ArcadeLook.Bounds)? Once inside, they stay inside until they
-- are Margin studs past the edge, so walking along a wall or a doorway never
-- flickers the lighting. Rooms listed in Config.ArcadeLook.Exclude (none today)
-- are outside the look, with the same margin the other way round. Rooms listed in
-- Config.ArcadeLook.Rooms (the Prize Hall polygon inside the redesigned Arcade) are
-- inside the look but wear their own tint: ArcadeLook.room says which one a player
-- stands in, with the same hysteresis. Pure, so Lune can test it.

local Config = require(game.ReplicatedStorage.Shared.Config)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)

local ArcadeLook = {}

function ArcadeLook.inside(wasInside: boolean, x: number, z: number): boolean
	local look = Config.ArcadeLook
	local b = look.Bounds
	local m = if wasInside then look.Margin else 0
	if not (x >= b.x0 - m and x <= b.x1 + m and z >= b.z0 - m and z <= b.z1 + m) then
		return false
	end
	-- Inside a bright room the look is off. Going dark again needs a clear step out of it,
	-- and going bright needs to be Margin studs in (measured from the room's edge, whatever its
	-- angle), so the room's doorway never flickers.
	local inset = if wasInside then look.Margin else 0
	for _, e in look.Exclude or {} do
		if VenueLayout.insideShape(e, x, z, inset) then
			return false
		end
	end
	return true
end

-- The name of the tinted room (Config.ArcadeLook.Rooms) a player at x, z stands in, or nil for the plain Arcade look.
-- `was` is the room they were in a moment ago: they stay in it up to its edge, and entering one needs a clear step in
-- (Margin studs from the edge, whatever its angle), so a doorway never flickers between two tints. Call it only while
-- `inside` is true.
function ArcadeLook.room(was: string?, x: number, z: number): string?
	local look = Config.ArcadeLook
	for name, room in look.Rooms or {} do
		if VenueLayout.insideShape(room.Shape, x, z, if was == name then 0 else look.Margin) then
			return name
		end
	end
	return nil
end

return ArcadeLook
