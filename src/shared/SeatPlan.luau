--!nonstrict
-- Couches and poufs sized for the tallest avatar, with the seats on them (card show-lounge-couches). Pure: given a stamp (a template, a
-- point on the floor, a yaw) it returns the stamp's height and the seats to put on it; the venue builders (WestWingPlan now, the
-- Arcade's floor pockets when their owner adopts it) call it, and server/SeatDress turns each seat into a Seat part with a "Sit" prompt.
--
-- Everything is worked out from the avatar, not from the mesh: a seated avatar's feet reach the floor, so the cushion's top is at the
-- tallest avatar's shin plus a little; each person gets Tuning.PerPerson studs of the cushion's width. The mesh scales uniformly from its
-- stamp height, so the numbers measured on the generated meshes (Tuning.Couch / Tuning.Pouf: how high the cushion is on a stamp of
-- height 3.0 or 1.7, how wide and deep it is, how much of the depth is cushion) fix the stamp height that gives the wanted cushion.

local SeatPlan = {}

SeatPlan.Tuning = {
	TallestShin = 2.1, -- floor to knee of the tallest R15 avatar the game allows (height scale 1.05), studs
	Clearance = 0.1, -- the cushion's top is this far above the tallest shin
	PerPerson = 2.45, -- studs of cushion width for one person (the widest avatar is about 2.3)
	SeatWidth = 2.2, -- the Seat part's width, a little under PerPerson
	SeatDepthFrac = 0.6, -- share of a couch's depth that is cushion (the rest is the back)
	PromptDistance = 7,
	-- Measured in Studio on the stamps (docs/arcade-redesign.md): at stamp height `at` the cushion top is `seat` high, the mesh is `w` wide
	-- and `d` deep. LoungeCouch: height 3.0, cushion 1.62, back 2.93, 6.51 x 3.04. LoungePouf: height 1.7, top 1.70, 2.29 across.
	Couch = { template = "LoungeCouch", at = 3.0, seat = 1.62, back = 2.93, w = 6.51, d = 3.04, arm = 0.45 },
	Pouf = { template = "LoungePouf", at = 1.7, seat = 1.70, w = 2.29, d = 2.29 },
}

local T = SeatPlan.Tuning

-- The cushion height every seat gets.
function SeatPlan.seatTop(): number
	return T.TallestShin + T.Clearance
end

-- Is this template one that seats people?
function SeatPlan.seats(template: string): boolean
	return template == T.Couch.template or template == T.Pouf.template
end

-- The size of a stamp: { height (the stamp height), w, d (footprint), seatTop, backTop, people }.
function SeatPlan.size(template: string): any
	local want = SeatPlan.seatTop()
	if template == T.Couch.template then
		local c = T.Couch
		local height = c.at * want / c.seat
		local f = height / c.at
		local people = math.max(1, math.floor((c.w * f - 2 * c.arm * f) / T.PerPerson))
		return { height = height, w = c.w * f, d = c.d * f, seatTop = want, backTop = c.back * f, people = people }
	elseif template == T.Pouf.template then
		local p = T.Pouf
		local height = p.at * want / p.seat
		local f = height / p.at
		return { height = height, w = p.w * f, d = p.d * f, seatTop = want, backTop = want, people = 1 }
	end
	return nil
end

-- The seats of one stamp at (x, z) on a floor at height y, turned `yaw` degrees (the plan's convention: yaw 0 stamps a couch whose back
-- is toward -z and whose front faces +z; a positive yaw turns it counter-clockwise seen from above, as CFrame.Angles(0, yaw, 0)).
-- Returns { { x, y (top of the cushion), z, yaw (degrees: the way the sitter faces), width, depth, index } }.
function SeatPlan.placeSeats(template: string, x: number, y: number, z: number, yaw: number): { any }
	local size = SeatPlan.size(template)
	if not size then
		return {}
	end
	local rad = math.rad(yaw)
	local cos, sin = math.cos(rad), math.sin(rad)
	-- Local frame: u along the couch's width (+x at yaw 0), v toward the front (+z at yaw 0).
	local function world(u: number, v: number): (number, number)
		return x + u * cos + v * sin, z - u * sin + v * cos
	end
	local out = {}
	if template == T.Couch.template then
		local c = T.Couch
		local f = size.height / c.at
		local inner = size.w - 2 * c.arm * f
		local per = inner / size.people
		local depth = size.d * T.SeatDepthFrac
		local v = size.d / 2 - depth / 2 -- the cushion is the front part
		for i = 1, size.people do
			local u = -inner / 2 + per * (i - 0.5)
			local sx, sz = world(u, v)
			table.insert(out, { x = sx, y = y + size.seatTop, z = sz, yaw = yaw, width = math.min(T.SeatWidth, per), depth = depth, index = i })
		end
	else
		table.insert(out, { x = x, y = y + size.seatTop, z = z, yaw = yaw, width = math.min(T.SeatWidth, size.w), depth = size.d * 0.8, index = 1 })
	end
	return out
end

return SeatPlan
