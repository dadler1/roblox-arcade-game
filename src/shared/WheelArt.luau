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

-- The odds pie (card wheel-engaging): a menu wheel's face is its own odds. Every arc is a rarity sized by its
-- percentage. Angles are degrees clockwise from the top on the wheel; the wheel turns clockwise, so the pointer
-- at the top sees the wheel angle fall as the wheel turns. The arcs run Legendary, Epic, Rare, Common from 0, so a
-- clockwise spin presents Common, Rare, Epic, Legendary (then Common again) at the pointer: each arc is entered
-- from the next lower rarity, except Common, which is entered from Legendary across the wrap.

export type Arc = { rarity: string, from: number, to: number, center: number, rank: number }

WheelArt.PieOrder = { "Legendary", "Epic", "Rare", "Common" }
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

function WheelArt.rank(rarity: string): number
	return RANK[rarity] or 0
end

-- One arc per rarity whose odds are above 0, sized by `odds` (percentages; they need not add to exactly 100).
function WheelArt.arcs(odds: { [string]: number }): { Arc }
	local total = 0
	for _, rarity in WheelArt.PieOrder do
		total += math.max(0, odds[rarity] or 0)
	end
	local list: { Arc } = {}
	if total <= 0 then
		return list
	end
	local at = 0
	for _, rarity in WheelArt.PieOrder do
		local share = math.max(0, odds[rarity] or 0)
		if share > 0 then
			local span = 360 * share / total
			table.insert(list, { rarity = rarity, from = at, to = at + span, center = at + span / 2, rank = RANK[rarity] })
			at += span
		end
	end
	list[#list].to = 360 -- no drift from rounding
	list[#list].center = (list[#list].from + 360) / 2
	return list
end

-- The spin wheel's own layout (Daniel, 2026-11-02: "the ticks are all clumped up... I would want them to overlap each
-- other in a way that is more dynamic so players can feel like they almost got different results"). Like a real prize
-- wheel, the wedges of one rarity are spread all round the wheel and mixed with the others, instead of sitting in one block
-- each. Every rarity still covers exactly its share of the circle: it is cut into wedges of about `target` degrees, and the
-- wedges are dealt round the circle evenly (smooth weighted round robin, below). `index` counts a rarity's own wedges (1, 2, 3...), for the alternate shading
-- and the choice of prize shown on the wedge.
export type SpinWedge = { rarity: string, from: number, to: number, center: number, rank: number, index: number }

function WheelArt.layout(odds: { [string]: number }, target: number): { SpinWedge }
	local arcs = WheelArt.arcs(odds)
	local counts, size, rank = {}, {}, {}
	local total = 0
	for _, arc in arcs do
		local span = arc.to - arc.from
		counts[arc.rarity] = math.max(1, math.floor(span / target + 0.5))
		size[arc.rarity] = span / counts[arc.rarity]
		rank[arc.rarity] = arc.rank
		total += counts[arc.rarity]
	end
	-- Deal the wedges out one at a time by smooth weighted round robin: each step every rarity gains its wedge count, the
	-- richest takes the turn and pays back the total. That spreads each rarity evenly through the sequence, so the many
	-- Common wedges are broken up by the rarer ones instead of sitting in a block; on a tie the rarer wedge goes first.
	local credit, used = {}, {}
	for rarity in counts do
		credit[rarity], used[rarity] = 0, 0
	end
	local list: { SpinWedge } = {}
	local angle = 0
	for _ = 1, total do
		local best: string? = nil
		for rarity, n in counts do
			credit[rarity] += n
			if best == nil or credit[rarity] > credit[best] or (credit[rarity] == credit[best] and rank[rarity] > rank[best]) then
				best = rarity
			end
		end
		credit[best] -= total
		used[best] += 1
		table.insert(list, {
			rarity = best,
			from = angle,
			to = angle + size[best],
			center = angle + size[best] / 2,
			rank = rank[best],
			index = used[best],
		})
		angle += size[best]
	end
	if #list > 0 then
		list[#list].to = 360 -- no drift from rounding
		list[#list].center = (list[#list].from + 360) / 2
	end
	return list
end

-- Where the pointer stops for a rolled `rarity` on that layout: a wedge of the rarity, chosen in proportion to its size (so
-- over many spins the stops fall evenly over the rarity's whole share of the wheel), then a point inside it at least `edge`
-- degrees from its edges, so it never rests on a divider. A very thin wedge uses the middle half of what it has.
-- Nothing is arranged about what the pointer passes on the way: neighbours are wherever the layout put them.
function WheelArt.pickWedgeLanding(wedges: { SpinWedge }, rarity: string, rng: any, edge: number): number
	local total = 0
	for _, w in wedges do
		if w.rarity == rarity then
			total += w.to - w.from
		end
	end
	if total <= 0 then
		return 0
	end
	local roll = rng:NextNumber() * total
	local chosen = nil
	for _, w in wedges do
		if w.rarity == rarity then
			chosen = chosen or w
			roll -= w.to - w.from
			if roll <= 0 then
				chosen = w
				break
			end
		end
	end
	local span = chosen.to - chosen.from
	local margin = math.min(edge, span / 4)
	return chosen.from + margin + (span - 2 * margin) * rng:NextNumber()
end

-- The rotation (degrees, always larger than `start` by `turns` full turns plus the rest) that puts the wheel angle
-- `landing` under the pointer. The pointer sees the wheel angle fall as the rotation rises.
function WheelArt.finalRotation(start: number, landing: number, turns: number): number
	local base = start + 360 * turns
	local want = -landing % 360
	return base + ((want - base) % 360)
end

-- The wheel angle under the pointer at a rotation, 0 to 360.
function WheelArt.underPointer(rotation: number): number
	return -rotation % 360
end

-- The arc under the pointer at a rotation.
function WheelArt.arcAt(arcs: { Arc }, rotation: number): Arc?
	local angle = WheelArt.underPointer(rotation)
	for _, arc in arcs do
		if angle >= arc.from and angle < arc.to then
			return arc
		end
	end
	return arcs[#arcs]
end

-- The spin: one ease-out curve from `start` to `final` (progress `t` is 0 to 1), constant deceleration like a wheel
-- losing speed to friction. Speed only falls and the end is not a creep (a quartic curve parks the wheel for the
-- last third of the spin, which reads as a pause).
function WheelArt.spinAngle(start: number, final: number, t: number): number
	t = math.clamp(t, 0, 1)
	return start + (final - start) * (1 - (1 - t) ^ 2)
end

-- Pegs on the rim sit half a step off the pointer, so none rests under it. How many cross the pointer as the
-- rotation goes from `from` to `to` (either way round).
function WheelArt.ticksBetween(from: number, to: number, pegs: number): number
	local step = 360 / pegs
	local a = math.floor((from + step / 2) / step)
	local b = math.floor((to + step / 2) / step)
	return math.abs(b - a)
end

-- How to paint the pie as two still half discs (the right half is screen angle 0 to 180, the left 180 to 360).
-- A rotated clipping frame renders wrongly, so each half is a plain clip frame holding one full-size circle per
-- layer; a layer is painted from `edge` (a screen angle inside the half) to the half's end by a hard gradient step.
-- Layers are in painter's order: the first covers the whole half, each later one covers from its edge on.
-- `rotation` is the wheel's rotation in degrees clockwise.
export type Layer = { rarity: string, edge: number, index: number? }

function WheelArt.halfLayers(arcs: { Arc }, rotation: number): { right: { Layer }, left: { Layer } }
	local out = { right = {}, left = {} }
	local halves = { { key = "right", from = 0 }, { key = "left", from = 180 } }
	for _, half in halves do
		local layers: { Layer } = out[half.key]
		-- The arc under the half's start edge fills the whole half first.
		local startAngle = (half.from - rotation) % 360 -- the wheel angle that sits at this screen angle
		local base: Arc? = nil
		for _, arc in arcs do
			if startAngle >= arc.from - 1e-9 and startAngle < arc.to - 1e-9 then
				base = arc
				break
			end
		end
		if base then
			table.insert(layers, { rarity = base.rarity, edge = half.from, index = (base :: any).index })
		end
		-- Then every arc whose start edge falls inside the half, in screen order.
		local inside: { Layer } = {}
		for _, arc in arcs do
			local screen = (arc.from + rotation) % 360
			if screen > half.from + 1e-9 and screen < half.from + 180 - 1e-9 then
				table.insert(inside, { rarity = arc.rarity, edge = screen, index = (arc :: any).index })
			end
		end
		table.sort(inside, function(a, b)
			return a.edge < b.edge
		end)
		for _, layer in inside do
			table.insert(layers, layer)
		end
	end
	return out
end

return WheelArt
