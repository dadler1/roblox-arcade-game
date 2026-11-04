-- Empty-floor audit of the Arcade (execute_luau, datamodel_type "Edit"; read-only). Grid-samples every Arcade zone polygon
-- (Config layout "redesign") in CELL-stud cells and measures each cell's distance to the nearest prop: any part of
-- Workspace.Venue that is at least 1.2 studs tall, stands within 6 studs of the floor and is seen or collides (stations, props, columns,
-- landmarks, benches...). The shell, floors, aisle strips and floor art do not count; neither does anything hung above 6 studs.
-- A cell farther than FAR studs from every prop is "empty". Prints, per zone, the area, the empty area and the empty share, then
-- the biggest empty clumps (flood fill) with centre and area, and whether the clump lies on a walkway band (loop / aisles).
-- The tunnel, the arena rotunda and the Prize Hall (a separate dressed room) are listed but left out of the total.
-- Run 2026-11-03 before and after the arcade-floor pass: see docs/reviews/arcade-floor-plan.md.
-- Usage: loadstring(source)(FAR, CELL) -- or paste it and edit the two numbers below.

local FAR = (...) or 12
local CELL = select(2, ...) or 4

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local clone = Shared:Clone() -- a fresh copy: the plugin context caches modules
local VenueLayout = require(clone.VenueLayout)
local layout = VenueLayout.get("redesign")
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

-- Props -----------------------------------------------------------------------------------------------------
local props = {}
local skipTop = { Shell = true, Zones = true, Aisles = true, Lobby = true }
for _, d in venue:GetDescendants() do
	if d:IsA("BasePart") then
		local root = d
		while root.Parent ~= venue do
			root = root.Parent
		end
		local keep = not skipTop[root.Name] or (root.Name == "Zones" and d.Name:match("^Landmark_") ~= nil)
		local bottom, topY = d.Position.Y - d.Size.Y / 2, d.Position.Y + d.Size.Y / 2
		if keep and d.Size.Y >= 1.2 and bottom < 6 and topY > 1.2 and (d.Transparency < 1 or d.CanCollide) then
			-- an upright footprint: for a station's invisible Body keep it too (it is the cabinet)
			table.insert(
				props,
				{ cf = d.CFrame:Inverse(), hx = d.Size.X / 2, hz = d.Size.Z / 2, cx = d.Position.X, cz = d.Position.Z, r = math.max(d.Size.X, d.Size.Z) }
			)
		end
	end
end
local function nearest(x, z, cap)
	local best = cap
	for _, p in props do
		if math.abs(p.cx - x) < best + p.r and math.abs(p.cz - z) < best + p.r then
			local l = p.cf * Vector3.new(x, 0, z)
			local dx = math.max(math.abs(l.X) - p.hx, 0)
			local dz = math.max(math.abs(l.Z) - p.hz, 0)
			local d = math.sqrt(dx * dx + dz * dz)
			if d < best then
				best = d
			end
		end
	end
	return best
end

-- Walkway bands ----------------------------------------------------------------------------------------------
local bands = {}
for _, s in venue.Aisles:GetChildren() do
	if s:IsA("BasePart") then
		table.insert(bands, { cf = s.CFrame:Inverse(), hx = s.Size.X / 2, hz = s.Size.Z / 2 })
	end
end
local function onBand(x, z)
	for _, b in bands do
		local l = b.cf * Vector3.new(x, 0, z)
		if math.abs(l.X) <= b.hx and math.abs(l.Z) <= b.hz then
			return true
		end
	end
	return false
end

-- Zones --------------------------------------------------------------------------------------------------------
local arcadeZones = {
	"Arcade",
	"EntrancePlaza",
	"Raceway",
	"PhotoRest",
	"SportsCourt",
	"RetroCorner",
	"Backstage",
	"PartyRoom",
	"VideoAlley",
	"EntranceTunnel",
	"MogArena",
	"PrizeHall",
}
local excluded = { EntranceTunnel = true, MogArena = true, PrizeHall = true, Backstage = true }
local out = {}
local cells = {} -- [key] = { x, z, zone, empty, band }
local zoneStat = {}
for _, zone in arcadeZones do
	local poly = layout.zones[zone]
	if poly then
		local box = VenueLayout.polygonBox(poly)
		local st = { n = 0, empty = 0, band = 0 }
		zoneStat[zone] = st
		for x = box.x0 + CELL / 2, box.x1, CELL do
			for z = box.z0 + CELL / 2, box.z1, CELL do
				if VenueLayout.inPolygon(poly, x, z) and VenueLayout.distanceToBoundary(poly, x, z) >= 2 then
					-- the Arcade polygon holds the nested zones: skip cells that a nested room owns
					local owned = false
					if zone == "Arcade" then
						for _, other in arcadeZones do
							if other ~= "Arcade" and layout.zones[other] and VenueLayout.inPolygon(layout.zones[other], x, z) then
								owned = true
								break
							end
						end
					end
					if not owned then
						local d = nearest(x, z, FAR)
						local empty = d >= FAR
						local band = onBand(x, z)
						st.n += 1
						if empty then
							st.empty += 1
						end
						if band then
							st.band += 1
						end
						if not excluded[zone] then
							cells[math.floor(x / CELL) .. "," .. math.floor(z / CELL)] = { x = x, z = z, zone = zone, empty = empty, band = band }
						end
					end
				end
			end
		end
	end
end
local totalN, totalE = 0, 0
for _, zone in arcadeZones do
	local st = zoneStat[zone]
	if st then
		local a, e = st.n * CELL * CELL, st.empty * CELL * CELL
		table.insert(
			out,
			("%-15s area %6d  empty %6d (%3d%%)  on walkways %5d%s"):format(
				zone,
				a,
				e,
				a > 0 and 100 * e / a or 0,
				st.band * CELL * CELL,
				excluded[zone] and "  (not counted)" or ""
			)
		)
		if not excluded[zone] then
			totalN += a
			totalE += e
		end
	end
end
table.insert(
	out,
	("TOTAL counted     area %6d  empty %6d (%3d%%)  props=%d  FAR=%d CELL=%d"):format(totalN, totalE, 100 * totalE / math.max(totalN, 1), #props, FAR, CELL)
)

-- Clumps -------------------------------------------------------------------------------------------------------
local seen, clumps = {}, {}
for key, c in cells do
	if c.empty and not seen[key] then
		local stack, clump = { key }, { n = 0, sx = 0, sz = 0, band = 0, zones = {}, x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9 }
		seen[key] = true
		while #stack > 0 do
			local k = table.remove(stack)
			local cc = cells[k]
			clump.n += 1
			clump.sx += cc.x
			clump.sz += cc.z
			clump.band += cc.band and 1 or 0
			clump.zones[cc.zone] = (clump.zones[cc.zone] or 0) + 1
			clump.x0, clump.x1, clump.z0, clump.z1 = math.min(clump.x0, cc.x), math.max(clump.x1, cc.x), math.min(clump.z0, cc.z), math.max(clump.z1, cc.z)
			local cx, cz = math.floor(cc.x / CELL), math.floor(cc.z / CELL)
			for dx = -1, 1 do
				for dz = -1, 1 do
					local nk = (cx + dx) .. "," .. (cz + dz)
					if cells[nk] and cells[nk].empty and not seen[nk] then
						seen[nk] = true
						table.insert(stack, nk)
					end
				end
			end
		end
		table.insert(clumps, clump)
	end
end
table.sort(clumps, function(a, b)
	return a.n > b.n
end)
for i = 1, math.min(#clumps, 25) do
	local c = clumps[i]
	local zs = {}
	for z, n in c.zones do
		table.insert(zs, z .. ":" .. n * CELL * CELL)
	end
	table.insert(
		out,
		("clump %2d area %5d centre (%4d,%4d) box x %4d..%4d z %4d..%4d walkway %3d%%  %s"):format(
			i,
			c.n * CELL * CELL,
			c.sx / c.n,
			c.sz / c.n,
			c.x0,
			c.x1,
			c.z0,
			c.z1,
			100 * c.band / c.n,
			table.concat(zs, " ")
		)
	)
end
clone:Destroy()
return table.concat(out, "\n")
