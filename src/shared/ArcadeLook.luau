--!nonstrict
-- The rule behind the Arcade's client-side darkness: is a player inside the
-- Arcade (Config.ArcadeLook.Bounds)? Once inside, they stay inside until they
-- are Margin studs past the edge, so walking along a wall or a doorway never
-- flickers the lighting. Rooms listed in Config.ArcadeLook.Exclude (the Prize
-- Hall inside the redesigned Arcade) are outside the look, with the same
-- margin the other way round. Pure, so Lune can test it.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ArcadeLook = {}

function ArcadeLook.inside(wasInside: boolean, x: number, z: number): boolean
	local look = Config.ArcadeLook
	local b = look.Bounds
	local m = if wasInside then look.Margin else 0
	if not (x >= b.x0 - m and x <= b.x1 + m and z >= b.z0 - m and z <= b.z1 + m) then
		return false
	end
	-- Inside a bright room the look is off. Going dark again needs a clear step out of it,
	-- and going bright needs to be Margin studs in, so the room's doorway never flickers.
	local shrink = if wasInside then look.Margin else 0
	for _, e in look.Exclude or {} do
		if x >= e.x0 + shrink and x <= e.x1 - shrink and z >= e.z0 + shrink and z <= e.z1 - shrink then
			return false
		end
	end
	return true
end

return ArcadeLook
