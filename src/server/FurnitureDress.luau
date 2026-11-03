--!nonstrict
-- Puts generated furniture on the staged venue (docs/mesh-replacement-plan.md, batch 1, F1 to F7) from the plan in
-- Shared/FurniturePlan. A SEAT SKIN is the VenueKit.skin pattern: the station's seat (a Seat, or a table's TableTop) keeps its
-- name, tags, attributes, size, position and prompt; the generated mesh is an anchored, non-colliding, non-querying visual that
-- stands on the same spot, scaled from the floor to the top of the seat, and the seat and its post go invisible (they keep their
-- collision, like the cabinets' Body). A missing template leaves the part-built piece as it is and is warned about once, so a
-- venue built without the kit still works. Meshes live in ServerStorage.ArcadeKit (generated in Studio, so in the place, not git).
-- Runs in VenueV2.build after the lobby and Prize Hall dressing, behind Config.Venue.SkinSeats (and DinerCounter for the counter).

local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)
local FurniturePlan = require(script.Parent:FindFirstChild("FurniturePlan") or game.ReplicatedStorage.Shared.FurniturePlan)

local FurnitureDress = {}

local warned = {}
local function warnOnce(name: string)
	if not warned[name] then
		warned[name] = true
		warn("FurnitureDress: no ArcadeKit template called " .. name .. "; that piece keeps its part-built look")
	end
end

local CABINET = {}
for _, gameType in FurniturePlan.CabinetGames do
	CABINET[gameType] = true
end

-- A skin's parts are decor: anchored and inert (VenueKit.place), no shadows, automatic level of detail, box collision shape.
local function finish(shell: Instance)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
			if d:IsA("MeshPart") then
				d.RenderFidelity = Enum.RenderFidelity.Automatic
				d.CollisionFidelity = Enum.CollisionFidelity.Box
			end
		end
	end
end

local function yawOf(part: BasePart): number
	local _, ry = part.CFrame:ToOrientation()
	return math.deg(ry)
end

-- The SeatBase (post) standing under a seat: the sibling of that name closest to it, if it is under it.
local function postUnder(seat: Seat): BasePart?
	local best, bestDist = nil, 0.3
	local siblings: { any } = if seat.Parent then seat.Parent:GetChildren() else {}
	for _, c in siblings do
		if c:IsA("BasePart") and c.Name == "SeatBase" then
			local a, b = c.CFrame.Position, seat.CFrame.Position
			local d = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
			if d < bestDist and a.Y < b.Y then
				best, bestDist = c, d
			end
		end
	end
	return best
end

-- Where a seat's stool stands: the descriptor FurniturePlan wants.
local function describe(seat: Seat, post: BasePart?): any
	local pos = seat.CFrame.Position
	local floorY = if post then post.CFrame.Position.Y - post.Size.Y / 2 else pos.Y - seat.Size.Y / 2 - 1.2
	return {
		name = seat.Name,
		x = pos.X,
		z = pos.Z,
		floorY = floorY,
		topY = pos.Y + seat.Size.Y / 2,
		yaw = yawOf(seat),
	}
end

-- The cabinet stools of the venue: { seat, post, descriptor } for every Seat of a cabinet game's station.
function FurnitureDress.cabinetSeats(root: Instance): { any }
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Seat") and d.Parent and d.Parent:IsA("Model") then
			local gameType = d.Parent:GetAttribute("GameType")
			if type(gameType) == "string" and CABINET[gameType] then
				local post = postUnder(d)
				local desc = describe(d, post)
				desc.game = gameType
				desc.index = tonumber(string.match(d.Parent.Name, "(%d+)$")) or 1
				desc.seatNo = tonumber(string.match(d.Name, "(%d+)$")) or 1
				desc.station = d.Parent
				table.insert(list, { seat = d, post = post, desc = desc })
			end
		end
	end
	return list
end

-- The six snack-bar stools: Seats flagged SnackStool, standing in the food court's folder.
function FurnitureDress.snackSeats(root: Instance): { any }
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Seat") and d:GetAttribute("SnackStool") == true then
			-- the pole sits under the seat and is called <seat name>Pole
			local pole = d.Parent and d.Parent:FindFirstChild(d.Name .. "Pole")
			table.insert(list, {
				seat = d,
				post = if pole and pole:IsA("BasePart") then pole else nil,
				desc = describe(d, if pole and pole:IsA("BasePart") then pole else nil),
			})
		end
	end
	table.sort(list, function(a, b)
		return a.seat.Name < b.seat.Name
	end)
	return list
end

local function stamp(skin: any, parent: Instance, name: string, find: (string) -> Model?): Model?
	local shell =
		VenueKit.place(skin.template, parent, Vector3.new(skin.x, skin.y, skin.z), CFrame.Angles(0, math.rad(skin.yaw), 0), skin.height, skin.maxWidth, find)
	if shell then
		shell.Name = name
		shell:SetAttribute("Template", skin.template)
		shell:SetAttribute("Skin", true)
		finish(shell)
	end
	return shell
end

-- Dresses the venue `root` (the VenueV2 folder). `ctx` = { off, layout }. `lookup` finds a template by name (default: ServerStorage.ArcadeKit).
-- Returns { stools = n, snackStools = n, benches = n, removed = n, missing = { template names } }.
function FurnitureDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?): any
	local find = lookup or VenueKit.template
	local missing, seenMissing = {}, {}
	local function have(name: string): boolean
		if find(name) then
			return true
		end
		if not seenMissing[name] then
			seenMissing[name] = true
			table.insert(missing, name)
			warnOnce(name)
		end
		return false
	end
	local result = { stools = 0, snackStools = 0, benches = 0, removed = 0, missing = missing }

	-- Cabinet stools: a skin per seat, parented to its station (the station streams as one, so the skin arrives with its seat).
	local cabinet = FurnitureDress.cabinetSeats(root)
	local descs = {}
	for _, c in cabinet do
		table.insert(descs, c.desc)
	end
	local skins = FurniturePlan.arcadeStools(descs)
	for i, c in cabinet do
		local skin = skins[i]
		if have(skin.template) then
			for _, old in c.seat.Parent:GetChildren() do
				if old.Name == "SeatSkin_" .. c.seat.Name then
					old:Destroy()
				end
			end
			if stamp(skin, c.seat.Parent, "SeatSkin_" .. c.seat.Name, find) then
				c.seat.Transparency = 1 -- the Seat and its post keep their collision, size and place; only their look goes
				if c.post then
					c.post.Transparency = 1
				end
				result.stools += 1
			end
		end
	end

	-- The six snack-bar stools (SnackStool1..6): the seat keeps its name, its SnackStool attribute and its sit prompt.
	local snack = FurnitureDress.snackSeats(root)
	local snackDescs = {}
	for _, c in snack do
		table.insert(snackDescs, c.desc)
	end
	local snackSkins = FurniturePlan.snackStools(snackDescs)
	for i, c in snack do
		local skin = snackSkins[i]
		if have(skin.template) then
			for _, old in c.seat.Parent:GetChildren() do
				if old.Name == "SeatSkin_" .. c.seat.Name then
					old:Destroy()
				end
			end
			if stamp(skin, c.seat.Parent, "SeatSkin_" .. c.seat.Name, find) then
				c.seat.Transparency = 1
				if c.post then
					c.post.Transparency = 1
				end
				result.snackStools += 1
			end
		end
	end
	if result.snackStools == #snack and #snack > 0 then
		-- the part-built cushions, rims, poles and bases of the lobby plan are redundant now
		local victims = {}
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and FurniturePlan.replacedStoolPart(d.Name) then
				table.insert(victims, d)
			end
		end
		for _, d in victims do
			d:Destroy()
			result.removed += 1
		end
	end

	-- The lobby's benches: the mall-palette bench replaces the lobby's own stamps (same place, yaw and size).
	local lobby = root:FindFirstChild("Lobby")
	if lobby and ctx.layout and have(FurniturePlan.BenchTemplate) then
		for _, b in FurniturePlan.lobbyBenches(ctx.layout) do
			local old
			for _, d in lobby:GetDescendants() do
				if d:IsA("Model") and d.Name == b.id and d:GetAttribute("Template") ~= nil then
					old = d
					break
				end
			end
			if old then
				local parent = old.Parent
				old:Destroy()
				local skin = { template = b.template, x = b.x + ctx.off, y = b.y, z = b.z, yaw = b.yaw, height = b.height, maxWidth = b.maxWidth }
				if stamp(skin, parent, b.id, find) then
					result.benches += 1
				end
			end
		end
	end
	return result
end

return FurnitureDress
