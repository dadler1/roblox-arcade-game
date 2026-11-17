--!nonstrict
-- The west arcade annex as data and maths (R-0026, card remove-west-wing-annex, phase W2), pure so Lune can test it.
-- server/WestAnnexBuild builds what this describes into a saved venue that lacks it: the annex stations (read from the layout, zone
-- WestAnnex), the wall AnnexWest that seals the old lounge's west part, the Jam gap fill (the Jam Rooms' gate at (-170, -90) is gone, so its
-- opening in the lounge's south wall is closed), the Sky door's panel (Option B of the pack: the rink behind the door does not open until
-- bumper-cars P3, so the 16-wide opening is panelled: no plate, no SurfaceGui), and two benches and a bin in the annex's east block.
-- Every number that is not here comes from VenueLayout, so a layout change moves the build with it.

local VenueLayout = require(script.Parent.VenueLayout)
local VenueBlockout = require(script.Parent.VenueBlockout)
local Config = require(script.Parent.Config)

local WestAnnexPlan = {}

WestAnnexPlan.Zone = "WestAnnex"
WestAnnexPlan.Folder = "WestAnnex" -- Arcade/WestAnnex: stations, benches, bin (the budget rows westannex_parts and westannex_lights read it)
WestAnnexPlan.WallName = "AnnexWest"
WestAnnexPlan.JamFillName = "JamGapFill"
WestAnnexPlan.JamWall = "LoungeSouthOfJam"
WestAnnexPlan.JamGap = { x = -170, z = -90, width = 12 } -- the retired JamRooms gate (VenueLayout version 2)
WestAnnexPlan.SkyWall = "LoungeSkyWall"
WestAnnexPlan.SkyPanelName = "SkyDoorPanel"
WestAnnexPlan.SkyOpenAttribute = "SkyDoorOpen" -- bumper-cars P3 sets this on Workspace.Venue when it takes the panel away, so ensure does not put it back
WestAnnexPlan.PanelOverlap = 0.2 -- the panel is this much wider than the opening, into the jambs
WestAnnexPlan.Tag = "CouchSeat" -- SeatDress wires every seat with this tag at run time

-- Benches and the bin: the east block of the annex, x -84 to -40, between the DoorB lane (z -64 to -52) and the Sky wall (inner face z -89).
-- yaw follows VenueLayout (0 faces +z). Kinds: "bench" 5 x 2.4 (the ArcadeKit's size), "bin" 3 x 3.
WestAnnexPlan.Props = {
	{ id = "Bench_1", kind = "bench", x = -72, z = -87.6, yaw = 0 },
	{ id = "Bench_2", kind = "bench", x = -56, z = -87.6, yaw = 0 },
	{ id = "Bin_1", kind = "bin", x = -46, z = -86.8, yaw = 0 },
}
WestAnnexPlan.Sizes = { bench = { w = 5, d = 2.4, h = 3.4 }, bin = { w = 3, d = 3, h = 3.6 } }
WestAnnexPlan.Block = { x0 = -84, x1 = -40, z0 = -90, z1 = -64 } -- where props may stand: clear of both lanes

local function wallOf(layout: any, name: string): any
	for _, w in layout.walls do
		if w.name == name then
			return w
		end
	end
	error("WestAnnexPlan: the layout has no wall " .. name)
end

-- The annex's station slots (BasketToss_4..6, SpellVolley_4..5), in the layout's order.
function WestAnnexPlan.stations(layout: any): { any }
	local out = {}
	for _, slot in layout.stations do
		if slot.zone == WestAnnexPlan.Zone then
			table.insert(out, slot)
		end
	end
	return out
end

-- The wall that seals the old lounge's west part: { name, x0, z0, x1, z1, h, thickness, length }, a straight run.
function WestAnnexPlan.wall(layout: any): any
	local w = wallOf(layout, WestAnnexPlan.WallName)
	assert(#w.points == 2, "AnnexWest is one straight run")
	local p, q = w.points[1], w.points[2]
	return {
		name = w.name,
		x0 = p[1],
		z0 = p[2],
		x1 = q[1],
		z1 = q[2],
		h = w.h,
		thickness = VenueBlockout.wallThickness(w),
		length = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2),
	}
end

-- The Jam gap's fill: it closes the opening up to the door height, in the lounge's south wall (the lintel above stays).
function WestAnnexPlan.jamFill(layout: any): any
	local w = wallOf(layout, WestAnnexPlan.JamWall)
	local gap = WestAnnexPlan.JamGap
	return {
		name = WestAnnexPlan.JamFillName,
		x = gap.x,
		z = gap.z,
		width = gap.width,
		height = Config.Venue.Heights.Door,
		thickness = VenueBlockout.wallThickness(w),
	}
end

-- The Sky door's panel: the opening of the lounge's Sky wall, filled to the door's top.
function WestAnnexPlan.skyPanel(layout: any): any
	local w = wallOf(layout, WestAnnexPlan.SkyWall)
	local o = w.openings and w.openings[1]
	assert(o, "the Sky wall has its door opening")
	return {
		name = WestAnnexPlan.SkyPanelName,
		x = o.x,
		z = o.z,
		opening = o.width,
		width = o.width + WestAnnexPlan.PanelOverlap,
		height = o.top or Config.Venue.Heights.Door,
		thickness = VenueBlockout.wallThickness(w),
	}
end

-- A prop's footprint polygon (its size and `margin` round it).
function WestAnnexPlan.footprint(prop: any, margin: number?): { any }
	local s = WestAnnexPlan.Sizes[prop.kind]
	local m = margin or 0
	return VenueBlockout.rectPoly(prop.x, prop.z, s.w + m, s.d + m, prop.yaw)
end

-- The two route lanes as rectangles (the spine's floor reaches the Sky wall; the DoorB lane runs from DoorB to the spine).
function WestAnnexPlan.lanes(layout: any): { any }
	local out = {}
	for _, a in layout.aisles do
		if a.name == "AnnexSpine" or a.name == "AnnexDoorB" then
			local x0, x1 = math.huge, -math.huge
			local z0, z1 = math.huge, -math.huge
			for _, p in a.points do
				x0, x1 = math.min(x0, p[1]), math.max(x1, p[1])
				z0, z1 = math.min(z0, p[2]), math.max(z1, p[2])
			end
			local half = a.width / 2
			local vertical = x0 == x1
			table.insert(out, {
				name = a.name,
				poly = VenueBlockout.rectPoly(
					(x0 + x1) / 2,
					(z0 + z1) / 2,
					if vertical then a.width else (x1 - x0),
					if vertical then (z1 - z0) + 2 * half else a.width,
					0
				),
			})
		end
	end
	return out
end

-- The facts the build and the specs share: every prop is in the east block, off both lanes and off the stations.
function WestAnnexPlan.problems(layout: any): { string }
	local out = {}
	local polys = VenueBlockout.zonePolygons(layout)
	local zone = polys[WestAnnexPlan.Zone]
	local B = WestAnnexPlan.Block
	local seen = {}
	for _, prop in WestAnnexPlan.Props do
		if seen[prop.id] then
			table.insert(out, "duplicate id " .. prop.id)
		end
		seen[prop.id] = true
		local foot = WestAnnexPlan.footprint(prop)
		for _, v in foot do
			if v[1] < B.x0 or v[1] > B.x1 or v[2] < B.z0 or v[2] > B.z1 then
				table.insert(out, prop.id .. " leaves the east block")
				break
			end
			if not VenueBlockout.contains(zone, v[1], v[2]) or VenueLayout.distanceToBoundary(zone, v[1], v[2]) < 0.6 then
				table.insert(out, prop.id .. " is not inside the annex")
				break
			end
		end
		for _, lane in WestAnnexPlan.lanes(layout) do
			if VenueBlockout.convexOverlap(WestAnnexPlan.footprint(prop, 1), lane.poly) then
				table.insert(out, prop.id .. " enters the " .. lane.name .. " lane")
			end
		end
		for _, other in WestAnnexPlan.Props do
			if other.id < prop.id and VenueBlockout.convexOverlap(WestAnnexPlan.footprint(prop, 0.5), WestAnnexPlan.footprint(other, 0.5)) then
				table.insert(out, prop.id .. " touches " .. other.id)
			end
		end
		for _, slot in WestAnnexPlan.stations(layout) do
			if VenueBlockout.convexOverlap(WestAnnexPlan.footprint(prop, 1), VenueLayout.slotCorners(layout, slot)) then
				table.insert(out, prop.id .. " is in the footprint of " .. slot.name)
			end
		end
	end
	return out
end

return WestAnnexPlan
