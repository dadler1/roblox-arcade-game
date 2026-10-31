--!nonstrict
-- Which data store a server uses. Studio playtests get a separate store, so a
-- test never touches the live save.

local StoreRules = {}

-- The live name outside Studio. Inside it the version tag is swapped for the
-- suffix ("PlayerData_v1" -> "PlayerData_studio"), unless the live store was
-- asked for on purpose.
function StoreRules.storeName(base: string, suffix: string, isStudio: boolean, useLive: boolean): string
	if isStudio and not useLive then
		return (base:gsub("_v%d+$", "")) .. suffix
	end
	return base
end

return StoreRules
