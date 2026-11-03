--!nonstrict
-- The Prize Hall's prize showcase (card wheel-engaging, card B): four pedestals beside the floor wheel, one real
-- prize per rarity, swapped every Config.WheelShowcase.RotateSeconds. Pure: the server module
-- (server/WheelShowcaseService) feeds it the pool and the part counts; a Lune spec runs it.

local WheelShowcase = {}

WheelShowcase.Order = { "Common", "Rare", "Epic", "Legendary" }

-- Which swap round a time falls in. Every server agrees, so two servers show the same four prizes.
function WheelShowcase.round(now: number, seconds: number): number
	return math.floor(now / seconds)
end

-- One prize id per rarity (Common to Legendary), or nil when a rarity has nothing that fits.
--   candidates: { [rarity]: { { id, kind, parts } } }   parts = the model's BaseParts, nil when unknown
-- Items over `maxParts` are skipped; `preferKind` (pets) is used whenever a rarity has one. The pick moves on every
-- round, and the four rarities are staggered so they do not all change to the "same" index.
function WheelShowcase.pick(candidates: { [string]: { any } }, round: number, maxParts: number, preferKind: string?): { [string]: string }?
	local out = {}
	for rank, rarity in WheelShowcase.Order do
		local fit = {}
		local pool: { any } = candidates[rarity] or {}
		for _, c in pool do
			if c.parts == nil or c.parts <= maxParts then
				table.insert(fit, c)
			end
		end
		local preferred = {}
		for _, c in fit do
			if c.kind == preferKind then
				table.insert(preferred, c)
			end
		end
		if #preferred > 0 then
			fit = preferred
		end
		if #fit == 0 then
			return nil
		end
		table.sort(fit, function(a, b)
			return a.id < b.id
		end)
		out[rarity] = fit[(round + (rank - 1) * 2) % #fit + 1].id
	end
	return out
end

-- The attribute the client reads for the menu's featured prizes: ids in Common to Legendary order.
function WheelShowcase.attribute(ids: { [string]: string }): string
	local list = {}
	for _, rarity in WheelShowcase.Order do
		table.insert(list, ids[rarity])
	end
	return table.concat(list, ",")
end

-- True when nobody stands within `radius` of the pedestals, so a swap is not seen (no pop-in).
function WheelShowcase.quiet(distances: { number }, radius: number): boolean
	for _, d in distances do
		if d < radius then
			return false
		end
	end
	return true
end

-- The yaw (degrees) after `dt` more seconds of turning, kept in 0 to 360.
function WheelShowcase.turn(yaw: number, dt: number, degreesPerSecond: number): number
	return (yaw + dt * degreesPerSecond) % 360
end

return WheelShowcase
