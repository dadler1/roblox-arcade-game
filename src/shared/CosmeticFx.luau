--!nonstrict
-- How much particle effect a cosmetic may carry, by rarity (Config.CosmeticFx):
-- none on Common, a gentle sparkle on Rare, a subtle emitter on Epic and an
-- aura on Legendary. Pure, so Lune can test it; CosmeticAssets checks every
-- emitter against it and clamps the rate when it clones an item.

local Config = require(game.ReplicatedStorage.Shared.Config)

local CosmeticFx = {}

-- Most particles per second an item of this rarity may emit (0: none).
function CosmeticFx.maxRate(rarity: string?): number
	return Config.CosmeticFx.MaxRate[rarity or ""] or 0
end

-- What is wrong with an emitter on an item of this rarity (nil when fine).
-- `rate` and `lifetimeMax` may be nil for a stand-in without them.
function CosmeticFx.problem(rarity: string?, rate: number?, lifetimeMax: number?): string?
	local cap = CosmeticFx.maxRate(rarity)
	if cap <= 0 then
		return ("%s items have no particle effect"):format(tostring(rarity))
	end
	if rate ~= nil and rate > cap then
		return ("emitter Rate %.1f is over the %s cap of %d"):format(rate, tostring(rarity), cap)
	end
	if lifetimeMax ~= nil and lifetimeMax > Config.CosmeticFx.MaxLifetime then
		return ("emitter Lifetime %.1f is over %d seconds"):format(lifetimeMax, Config.CosmeticFx.MaxLifetime)
	end
	return nil
end

return CosmeticFx
