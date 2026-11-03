--!nonstrict
-- Where the Mog Arena's fans stand (docs/arcade-redesign.md, stage VR3). Pure: it reads layout.arena and
-- layout.hooks and returns plain data, so Lune can test the placement and the budget; server/ArenaDress
-- stamps one ArcadeKit fan mesh per member and client/ArenaCrowd animates them.
--
-- Fans stand in rows on the bowl's tiers (one row down the middle of each tier of the west, east and two
-- south sectors, the next row staggered half a step) and in one row along the balcony's inner rail. They
-- face the middle between the stage marks (CrowdPlan.focusPoint) exactly, plus cfg.YawJitter degrees of jitter (none by default). The row step starts at cfg.MinSpacing and
-- widens until the crowd fits cfg.Budget. The 36 CrowdSpot_NN hooks stay where the NPC regulars stand: a
-- fan never stands within SPOT_CLEAR of one. Nothing stands near a balcony camera spot or a ramp landing.
--
-- Member: { id, x, y (feet), z, yaw (degrees, for CFrame.Angles(0, yaw, 0) on a model facing -Z), side,
-- tier (0 on the balcony), variant (1..#cfg.Templates), tint (1..cfg.PaletteSize), scale, phase, wave }.
-- `wave` is 0 for the fan nearest the stage and 1 for the farthest (a cheer travels outward along it).

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)
local CrowdMotion = require(script.Parent:FindFirstChild("CrowdMotion") or game.ReplicatedStorage.Shared.CrowdMotion)

local CrowdPlan = {}

local SPOT_CLEAR = 1.7 -- studs a fan keeps from an NPC crowd spot
local CAMERA_CLEAR = 8 -- and from a camera spot above the balcony
local RAMP_CLEAR = 7 -- and from where a balcony ramp lands
local EDGE_MARGIN = 1.6 -- studs from a row's ends
local ROW_DEPTH = 4 -- the middle of a tier (tiers are 8 deep)
local RAIL_BACK = 1.6 -- the balcony row stands this far behind the rail

-- Deterministic noise in [0, 1) from an integer and a salt.
local function noise(i: number, salt: number): number
	local x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453
	return x - math.floor(x)
end

-- The extent of the line n . p = c + depth across a convex sector, along u = (-nz, nx), or nil.
local function extent(sector: { any }, nx: number, nz: number, c: number, depth: number): (number?, number?)
	local ux, uz = -nz, nx
	local lo, hi = math.huge, -math.huge
	for i = 1, #sector do
		local p, q = sector[i], sector[i % #sector + 1]
		local dp, dq = nx * p[1] + nz * p[2] - c - depth, nx * q[1] + nz * q[2] - c - depth
		dp, dq = if math.abs(dp) < 1e-6 then 0 else dp, if math.abs(dq) < 1e-6 then 0 else dq
		if (dp <= 0 and dq >= 0) or (dp >= 0 and dq <= 0) then
			local k = if math.abs(dq - dp) < 1e-9 then 0 else dp / (dp - dq)
			local along = ux * (p[1] + (q[1] - p[1]) * k) + uz * (p[2] + (q[2] - p[2]) * k)
			lo, hi = math.min(lo, along), math.max(hi, along)
		end
	end
	if lo > hi then
		return nil, nil
	end
	return lo, hi
end

-- The point every fan faces: the middle between the two stage marks, which is where the contestants stand and where the
-- cutscene cameras look (MogShots.context builds its `pair` frame there). Not the rotunda's centre
-- (layout.arena.focus, 19 studs south of it: up to 38 degrees off for a fan on a side tier).
function CrowdPlan.focusPoint(layout: any): (number, number)
	local marks = layout.hooks.stageMarks
	return (marks[1].x + marks[2].x) / 2, (marks[1].z + marks[2].z) / 2
end

-- The yaw (degrees, for CFrame.Angles(0, yaw, 0) on a model whose front is -Z) that turns a fan at (x, z) toward (tx, tz).
local function facingYaw(x: number, z: number, tx: number, tz: number, jitter: number): number
	return math.deg(math.atan2(-(tx - x), -(tz - z))) + jitter
end
CrowdPlan.facingYaw = facingYaw

-- The fans of the tiers at row step `step`.
local function tierMembers(layout: any, step: number, add: (any) -> ())
	local a = layout.arena
	local focusX, focusZ = CrowdPlan.focusPoint(layout)
	for _, name in { "West", "East", "SouthWest", "SouthEast" } do
		local sector = a.tierSectors[name]
		local nx, nz, c = VenueBlockout.sectorFrame(sector, a.pitPoly, a.focus)
		if nx then
			local ux, uz = -nz, nx
			for tier = 1, a.tierCount do
				local depth = (tier - 1) * a.tierDepth + ROW_DEPTH
				local lo, hi = extent(sector, nx, nz, c, depth)
				if lo then
					local from, to = lo + EDGE_MARGIN, hi - EDGE_MARGIN
					local shift = if tier % 2 == 0 then step / 2 else 0
					local n = math.floor((to - from - shift) / step) + 1
					local slack = (to - from - shift) - (n - 1) * step
					for k = 0, n - 1 do
						local along = from + shift + slack / 2 + k * step
						local x, z = nx * (c + depth) + ux * along, nz * (c + depth) + uz * along
						if VenueBlockout.contains(sector, x, z) then
							add({ x = x, y = a.pitY + tier * a.tierRise, z = z, side = name, tier = tier, tx = focusX, tz = focusZ })
						end
					end
				end
			end
		end
	end
end

-- The fans of the balcony: one row along the inner rail, `step` apart (or wider to stay under cfg.BalconyMax).
local function balconyMembers(layout: any, cfg: any, add: (any) -> ())
	local a = layout.arena
	if not a.balcony then
		return
	end
	local inner = {}
	for i = #a.balcony / 2 + 1, #a.balcony do
		table.insert(inner, a.balcony[i])
	end
	local total = 0
	for i = 1, #inner - 1 do
		total += math.sqrt((inner[i + 1][1] - inner[i][1]) ^ 2 + (inner[i + 1][2] - inner[i][2]) ^ 2)
	end
	local step = math.max(cfg.BalconyMinStep, total / cfg.BalconyMax)
	local focusX, focusZ = CrowdPlan.focusPoint(layout)
	local avoid = {}
	for _, spot in layout.hooks.cameraSpots do
		if spot.from.y > a.balconyY then
			table.insert(avoid, { spot.from.x, spot.from.z, CAMERA_CLEAR })
		end
	end
	for _, path in { a.balconyRampPaths.West, a.balconyRampPaths.East } do
		local last = path[#path]
		table.insert(avoid, { last.x, last.z, RAMP_CLEAR })
	end
	local walked = step / 2
	for i = 1, #inner - 1 do
		local p, q = inner[i], inner[i + 1]
		local dx, dz = q[1] - p[1], q[2] - p[2]
		local len = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / len, dz / len
		local nx, nz = uz, -ux -- toward the outer edge: away from the focus
		if nx * (p[1] - a.focus.x) + nz * (p[2] - a.focus.z) < 0 then
			nx, nz = -nx, -nz
		end
		local at = walked
		while at < len - 0.5 do
			local x, z = p[1] + ux * at + nx * RAIL_BACK, p[2] + uz * at + nz * RAIL_BACK
			local clear = true
			for _, v in avoid do
				clear = clear and (x - v[1]) ^ 2 + (z - v[2]) ^ 2 >= v[3] ^ 2
			end
			if clear then
				add({ x = x, y = a.balconyY, z = z, side = "Balcony", tier = 0, tx = focusX, tz = focusZ })
			end
			at += step
		end
		walked = at - len
	end
end

-- The crowd for a layout: { members, step (the row step used), tiers, balcony }.
function CrowdPlan.build(layout: any, cfg: any): any
	local focusX, focusZ = CrowdPlan.focusPoint(layout)
	local function finish(list: { any }): { any }
		local out = {}
		local near, far = math.huge, 0
		for _, m in list do
			local dist = math.sqrt((m.x - focusX) ^ 2 + (m.z - focusZ) ^ 2)
			near, far = math.min(near, dist), math.max(far, dist)
		end
		for i, m in list do
			local dist = math.sqrt((m.x - focusX) ^ 2 + (m.z - focusZ) ^ 2)
			local jitter = (noise(i, 1) - 0.5) * (cfg.YawJitter or 0) * 2 -- cfg.YawJitter degrees either way (0: everyone faces the focus point)
			table.insert(out, {
				id = ("Fan_%03d"):format(i),
				x = m.x,
				y = m.y,
				z = m.z,
				yaw = facingYaw(m.x, m.z, m.tx, m.tz, jitter),
				side = m.side,
				tier = m.tier,
				variant = 1 + math.floor(noise(i, 2) * #cfg.Templates),
				tint = 1 + math.floor(noise(i, 3) * cfg.PaletteSize),
				scale = 0.92 + noise(i, 4) * 0.16,
				phase = CrowdMotion.phase(i, 0.137),
				wave = if far > near then (dist - near) / (far - near) else 0,
			})
		end
		return out
	end
	-- NPC standing spots and the balcony camera clearances are applied as each member is added.
	local balconyList = {}
	balconyMembers(layout, cfg, function(m)
		table.insert(balconyList, m)
	end)
	local step = cfg.MinSpacing
	local tiers
	repeat
		tiers = {}
		tierMembers(layout, step, function(m)
			for _, spot in layout.hooks.crowdSpots do
				if (m.x - spot.x) ^ 2 + (m.z - spot.z) ^ 2 < SPOT_CLEAR ^ 2 then
					return
				end
			end
			table.insert(tiers, m)
		end)
		step += 0.05
	until #tiers + #balconyList <= cfg.Budget
	local all = table.clone(tiers)
	for _, m in balconyList do
		table.insert(all, m)
	end
	return { members = finish(all), step = step - 0.05, tiers = #tiers, balcony = #balconyList }
end

return CrowdPlan
