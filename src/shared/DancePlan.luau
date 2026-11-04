--!nonstrict
-- Who dances where in the Show Lounge (card dance-floor-life). Pure: it returns plain data, so Lune can test the placement, the
-- budget and the level of detail; server/DanceService builds the rigs and client/DanceFloor moves their joints (DanceMotion).
--
-- Ten dancers stand on the lounge's dance floor in loose clusters (a few small rings and a single or two, never a grid) and one DJ
-- stands on the stage beside the booth. Every position, dance, speed and phase comes from Tuning.Seed, so the same inputs make the
-- same floor.

local WestWingPlan = require(script.Parent:FindFirstChild("WestWingPlan") or game.ReplicatedStorage.Shared.WestWingPlan)
local DanceMotion = require(script.Parent:FindFirstChild("DanceMotion") or game.ReplicatedStorage.Shared.DanceMotion)

local DancePlan = {}

DancePlan.Tuning = {
	Seed = 2207,
	Dancers = 10, -- on the floor; the DJ makes the eleventh animated rig
	Clusters = { 4, 3, 2 }, -- sizes of the loose groups; the rest of the dancers stand alone
	ClusterSeparation = 15, -- studs between group centres
	ClusterRadius = { 2.0, 3.4 }, -- how far a group member stands from the centre
	AxisGap = 0.6, -- no two dancers share a row or a column within this many studs (so never a grid)
	MinGap = 3.4, -- studs between any two dancers
	EdgeMargin = 2.6, -- studs from the slab's edge
	SingleFacing = 40, -- degrees a lone dancer may turn off the stage
	RingJitter = 30, -- degrees a group member may turn off the group's centre
	SpeedRange = { 0.9, 1.15 }, -- of DanceMotion.CycleHz
	DJOffset = { x = 3.9, z = 7.8 }, -- from the booth's stamp point (the mesh is 10.8 long, 5.1 deep, 6.6 tall: taller than a person): at its end, on the deck, where the room sees the DJ
	DJRootAbove = 3.1, -- HumanoidRootPart height above the floor under an R15 rig
	-- Level of detail (the client loop).
	UpdateHzFar = 10, -- never faster than 10 poses a second beyond FullRange
	Range = 80, -- studs from the camera: farther dancers hold their rest pose
	FullRange = 40, -- the nearest MaxFull dancers inside this range update every frame
	MaxFull = 4,
	MinQuality = 4, -- nothing animates at graphics quality 3 or below (0 is Automatic)
	MaxAnimated = 11, -- the most rigs a client animates at once (ten dancers and the DJ)
	PartBudget = 260, -- BaseParts of the dancers and the DJ together
	CollisionGroup = "Regulars", -- rigs never push a player
}

-- Deterministic noise in [0, 1) from an integer and a salt.
local function noise(i: number, salt: number): number
	local x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453
	return x - math.floor(x)
end

-- The yaw (degrees, for CFrame.Angles(0, yaw, 0) on a model whose front is -Z) that turns a body at (x, z) toward (tx, tz).
function DancePlan.facingYaw(x: number, z: number, tx: number, tz: number): number
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end

local function floorRect(): any
	return WestWingPlan.DanceFloor
end

-- The dancers of the floor: { id ("Dancer_01"), x, z, yaw, style, speed, phase, cluster (0 for a single) } in layout coordinates.
function DancePlan.dancers(cfg: any?): { any }
	local T = cfg or DancePlan.Tuning
	local f = floorRect()
	local x0, x1, z0, z1 = f.x0 + T.EdgeMargin, f.x1 - T.EdgeMargin, f.z0 + T.EdgeMargin, f.z1 - T.EdgeMargin
	local stageX, stageZ = f.x0 - 40, (f.z0 + f.z1) / 2 -- the stage is to the west
	local out: { any } = {}
	local salt = 0
	local function rnd(): number
		salt += 1
		return noise(salt, T.Seed)
	end
	local function farFromAll(x: number, z: number, gap: number): boolean
		for _, d in out do
			if (d.x - x) ^ 2 + (d.z - z) ^ 2 < gap ^ 2 or math.abs(d.x - x) < T.AxisGap or math.abs(d.z - z) < T.AxisGap then
				return false
			end
		end
		return true
	end

	-- Group centres by best candidate: the candidate furthest from the centres already chosen.
	local centres = {}
	for _ = 1, #T.Clusters do
		local best, bestScore = nil, -1
		for _ = 1, 24 do
			local x, z =
				x0 + T.ClusterRadius[2] + rnd() * (x1 - x0 - 2 * T.ClusterRadius[2]), z0 + T.ClusterRadius[2] + rnd() * (z1 - z0 - 2 * T.ClusterRadius[2])
			local score = math.huge
			for _, c in centres do
				score = math.min(score, math.sqrt((c.x - x) ^ 2 + (c.z - z) ^ 2))
			end
			if score > bestScore then
				best, bestScore = { x = x, z = z }, score
			end
		end
		table.insert(centres, best)
	end

	local function add(x: number, z: number, yaw: number, cluster: number)
		table.insert(out, { x = x, z = z, yaw = yaw, cluster = cluster })
	end
	for c, size in T.Clusters do
		local centre = centres[c]
		local first = rnd() * 360
		for k = 1, size do
			for _ = 1, 30 do
				local angle = math.rad(first + (k - 1) * 360 / size + (rnd() - 0.5) * 50)
				local r = T.ClusterRadius[1] + rnd() * (T.ClusterRadius[2] - T.ClusterRadius[1])
				local x, z = centre.x + math.sin(angle) * r, centre.z + math.cos(angle) * r
				if x >= x0 and x <= x1 and z >= z0 and z <= z1 and farFromAll(x, z, T.MinGap) then
					add(x, z, DancePlan.facingYaw(x, z, centre.x, centre.z) + (rnd() - 0.5) * 2 * T.RingJitter, c)
					break
				end
			end
		end
	end
	-- The singles: wherever the floor is emptiest, facing the stage.
	local attempts = 0
	while #out < T.Dancers and attempts < 200 do
		attempts += 1
		local x, z = x0 + rnd() * (x1 - x0), z0 + rnd() * (z1 - z0)
		if farFromAll(x, z, T.MinGap + 1.5) then
			add(x, z, DancePlan.facingYaw(x, z, stageX, stageZ) + (rnd() - 0.5) * 2 * T.SingleFacing, 0)
		end
	end

	-- Dances: each group mate and each neighbour in the list gets a different one while the styles last.
	local styles = DanceMotion.Styles
	for i, d in out do
		d.id = ("Dancer_%02d"):format(i)
		d.style = styles[(i * 5 + math.floor(noise(i, T.Seed + 1) * 3)) % #styles + 1]
		if i > 1 and d.style == out[i - 1].style then
			d.style = styles[(table.find(styles, d.style) :: number) % #styles + 1]
		end
		d.speed = T.SpeedRange[1] + noise(i, T.Seed + 2) * (T.SpeedRange[2] - T.SpeedRange[1])
		d.phase = noise(i, T.Seed + 3)
	end
	return out
end

-- The DJ: beside the booth on the stage deck, turned to the room (+x). { id, x, z, y (the deck's top), yaw, style, speed, phase }.
function DancePlan.dj(cfg: any?): any
	local T = cfg or DancePlan.Tuning
	local booth = WestWingPlan.DJBoothAt
	local x, z = booth.x + T.DJOffset.x, booth.z + T.DJOffset.z
	return {
		id = "DJ",
		x = x,
		z = z,
		y = WestWingPlan.StageTop,
		yaw = DancePlan.facingYaw(x, z, x + 10, z - 10), -- half toward the room, half toward the deck
		style = DanceMotion.DJ,
		speed = 1,
		phase = 0,
	}
end

-- The roster handed to NpcLooks.assign: the DJ first, then the dancers in the order of the plan (group mates are neighbours in the
-- list, so the look rules keep them apart).
function DancePlan.roster(cfg: any?): { any }
	local list = { { key = "DJ" } }
	for _, d in DancePlan.dancers(cfg) do
		table.insert(list, { key = d.id })
	end
	return list
end

-- Does a client animate at this graphics quality (0 is Automatic)?
function DancePlan.animates(quality: number, cfg: any?): boolean
	local T = cfg or DancePlan.Tuning
	return quality == 0 or quality >= T.MinQuality
end

-- How each rig updates this tick: list = { { id, distance } } (studs from the camera); returns { [id] = "full" | "slow" }. A rig missing from
-- the result holds its rest pose. Only the nearest MaxFull inside FullRange are "full" (every frame); the rest within Range are "slow" (10 Hz);
-- at most MaxAnimated rigs in all.
function DancePlan.lod(list: { any }, quality: number, cfg: any?): { [string]: string }
	local T = cfg or DancePlan.Tuning
	local out = {}
	if not DancePlan.animates(quality, T) then
		return out
	end
	local near = {}
	for _, r in list do
		if r.distance <= T.Range then
			table.insert(near, r)
		end
	end
	table.sort(near, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id < b.id
	end)
	local full = 0
	for i, r in near do
		if i > T.MaxAnimated then
			break
		end
		if r.distance <= T.FullRange and full < T.MaxFull then
			full += 1
			out[r.id] = "full"
		else
			out[r.id] = "slow"
		end
	end
	return out
end

return DancePlan
