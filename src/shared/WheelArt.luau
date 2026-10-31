--!nonstrict
-- Geometry for the prize wheel drawings (the spin menu and the venue wheel).
-- Angles are degrees clockwise from the top. Wedge i is centred on
-- (i - 1) * 360 / n, so the pointer at the top lands in the middle of a wedge.

local WheelArt = {}

export type Wedge = { index: number, from: number, to: number, center: number }

function WheelArt.wedges(n: number): { Wedge }
	local step = 360 / n
	local list = {}
	for i = 1, n do
		local center = (i - 1) * step
		table.insert(list, { index = i, from = center - step / 2, to = center + step / 2, center = center })
	end
	return list
end

-- Angles of `count` thin radial slivers that fill a wedge, each centred in its
-- share of the wedge.
function WheelArt.slivers(wedge: Wedge, count: number): { number }
	local span = (wedge.to - wedge.from) / count
	local list = {}
	for j = 1, count do
		table.insert(list, wedge.from + (j - 0.5) * span)
	end
	return list
end

-- The rotation that puts wedge `index` under the pointer after `turns` full turns.
function WheelArt.landing(n: number, index: number, turns: number): number
	return 360 * turns - (index - 1) * (360 / n)
end

return WheelArt
