--!nonstrict
-- The rule behind the Arcade's client-side darkness: is a player inside the
-- Arcade (Config.ArcadeLook.Bounds)? Once inside, they stay inside until they
-- are Margin studs past the edge, so walking along a wall or a doorway never
-- flickers the lighting. Pure, so Lune can test it.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ArcadeLook = {}

function ArcadeLook.inside(wasInside: boolean, x: number, z: number): boolean
	local b = Config.ArcadeLook.Bounds
	local m = if wasInside then Config.ArcadeLook.Margin else 0
	return x >= b.x0 - m and x <= b.x1 + m and z >= b.z0 - m and z <= b.z1 + m
end

return ArcadeLook
