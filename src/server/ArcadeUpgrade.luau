--!nonstrict
-- Which look upgrades a saved Arcade still needs (docs/arcade-overhaul.md rule
-- 1). The Arcade folder carries a LookVersion attribute; Venue.upgradeArcade
-- runs each step above it, in order, and then writes LATEST. Pure, so Lune can
-- test it; the steps themselves live in Venue.luau, keyed by these ids.
--
--   1  AO1  dark floor, floor LEDs, cluster fills, ceiling rings

local ArcadeUpgrade = {}

ArcadeUpgrade.LATEST = 1

-- The step ids above `version`, ascending. A missing or odd version counts as 0
-- (a venue saved before the overhaul); one from a newer build runs nothing.
function ArcadeUpgrade.stepsFrom(version: any): { number }
	local current = if type(version) == "number" and version == version and version >= 0 then math.floor(version) else 0
	local out = {}
	for id = current + 1, ArcadeUpgrade.LATEST do
		table.insert(out, id)
	end
	return out
end

-- Floor LED dashes around a closed loop of { x, z } corners: a dash of `length`
-- studs every `pitch` studs, never running past a corner. The leftover distance
-- carries round each corner, so the spacing stays even. Returns
-- { { x, z, alongX } } (the dash's centre and whether it runs along x).
function ArcadeUpgrade.ledDashes(loop: { { number } }, pitch: number, length: number): { { x: number, z: number, alongX: boolean } }
	local out = {}
	local travelled = 0
	for i, from in loop do
		local to = loop[i % #loop + 1]
		local dx, dz = to[1] - from[1], to[2] - from[2]
		local segment = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / segment, dz / segment
		while travelled < segment do
			if travelled + length <= segment then
				local centre = travelled + length / 2
				table.insert(out, { x = from[1] + ux * centre, z = from[2] + uz * centre, alongX = math.abs(ux) > 0.5 })
			end
			travelled += pitch
		end
		travelled -= segment
	end
	return out
end

return ArcadeUpgrade
