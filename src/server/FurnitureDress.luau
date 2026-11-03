--!nonstrict
-- Puts generated furniture on the staged venue (docs/mesh-replacement-plan.md, batch 1, F1 to F7) from the plan in
-- Shared/FurniturePlan. A SEAT SKIN is the VenueKit.skin pattern: the station's seat (a Seat, or a table's TableTop) keeps its
-- name, tags, attributes, size, position and prompt; the generated mesh is an anchored, non-colliding, non-querying visual that
-- stands on the same spot, scaled from the floor to the top of the seat, and the seat and its post go invisible (they keep their
-- collision, like the cabinets' Body). A missing template leaves the part-built piece as it is and is warned about once, so a
-- venue built without the kit still works. Meshes live in ServerStorage.ArcadeKit (generated in Studio, so in the place, not git).
-- Runs in VenueV2.build after the lobby and Prize Hall dressing, behind Config.Venue.SkinSeats (and DinerCounter for the counter).

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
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
		if skin.tint then
			for _, d in shell:GetDescendants() do
				if d:IsA("BasePart") then
					if d:IsA("MeshPart") then
						d.TextureID = "" -- a texture hides the part's Color: drop it so the palette token shows (the shape stays)
					end
					d.Color = Palette[skin.tint]
					d.Material = Enum.Material.Wood
				end
			end
		end
	end
	return shell
end

-- A skin fitted to a box, not scaled uniformly: the template (axis aligned, front -Z) is stretched to `fit` = { w (its X), h, d (its Z) }, stands on
-- the floor point and turns to face the +Z of the `yaw` frame (as VenueKit.place does). For tables and counters, whose top must meet a
-- measured surface exactly.
local function stampFit(template: string, skin: any, parent: Instance, name: string, find: (string) -> Model?): Model?
	local source = find(template)
	if not source then
		return nil
	end
	local shell = source:Clone()
	shell.Name = name
	for _, d in shell:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Tool") then
			d:Destroy()
		end
	end
	local lo, hi = VenueKit.bounds(shell)
	local size = hi - lo
	if size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
		shell:Destroy()
		return nil
	end
	local centre = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	local k = Vector3.new(skin.fit.w / size.X, skin.fit.h / size.Y, skin.fit.d / size.Z)
	local turn = CFrame.Angles(0, math.rad(skin.yaw), 0) * CFrame.Angles(0, math.pi, 0)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = d.CFrame.Position - centre
			d.Size = d.Size * k
			d.CFrame = CFrame.new(skin.x, skin.y, skin.z) * turn * CFrame.new(rel * k) * d.CFrame.Rotation
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	shell.Parent = parent
	shell:SetAttribute("Template", template)
	shell:SetAttribute("Skin", true)
	finish(shell)
	return shell
end

-- Dresses the venue `root` (the VenueV2 folder). `ctx` = { off, layout }. `lookup` finds a template by name (default: ServerStorage.ArcadeKit).
-- Returns { stools = n, snackStools = n, benches = n, removed = n, missing = { template names } }.
function FurnitureDress.dress(root: Instance, ctx: any, lookup: ((string) -> Model?)?, parts: { seats: boolean?, diner: boolean? }?): any
	local doSeats = not parts or parts.seats ~= false
	local doDiner = not parts or parts.diner ~= false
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
	local result = {
		stools = 0,
		snackStools = 0,
		benches = 0,
		removed = 0,
		missing = missing,
		counterModules = 0,
		machine = 0,
		dinerTables = 0,
		boothTables = 0,
		boardTables = 0,
		boardChairs = 0,
		cafeSwaps = 0,
	}

	if doSeats then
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
	end

	-- Swaps of the lobby plan's own stamps for palette-true meshes: the lobby's benches (BenchB) and, in the cafe, the party booths and the table
	-- sets (PartyBoothB, CafeTableSetB). Each keeps the old stamp's place, yaw and size.
	local swaps = {}
	local layout = ctx.layout
	if layout then
		if doSeats then
			for _, b in FurniturePlan.lobbyBenches(layout) do
				b.zone, b.from = "Lobby", "Bench"
				table.insert(swaps, b)
			end
		end
		if doDiner then
			for _, b in FurniturePlan.cafeSwaps(layout) do
				b.zone = "BoardCafe"
				table.insert(swaps, b)
			end
		end
	end
	for _, b in swaps do
		local zoneFolder = root:FindFirstChild(b.zone)
		if zoneFolder and have(b.template) then
			local old
			for _, d in zoneFolder:GetDescendants() do
				if d:IsA("Model") and d.Name == b.id and d:GetAttribute("Template") == b.from then
					old = d
					break
				end
			end
			if old then
				local parent = old.Parent
				old:Destroy()
				local shell
				if b.fit then
					shell = stampFit(b.template, { x = b.x + ctx.off, y = b.y, z = b.z, yaw = b.yaw, fit = b.fit }, parent, b.id, find)
				else
					shell = stamp(
						{ template = b.template, x = b.x + ctx.off, y = b.y, z = b.z, yaw = b.yaw, height = b.height, maxWidth = b.maxWidth },
						parent,
						b.id,
						find
					)
				end
				if shell then
					if b.zone == "Lobby" then
						result.benches += 1
					else
						result.cafeSwaps += 1
					end
				end
			end
		end
	end

	if doDiner then
		-- Stage 3: the diner. The counter's five modules, the soft-serve machine, the four table sets and the two booth tables.
		local food = root:FindFirstChild("FoodCourt")
		local function groupOf(zoneFolder: Instance?, dressName: string, group: string): Instance?
			local dress = zoneFolder and zoneFolder:FindFirstChild(dressName)
			return dress and dress:FindFirstChild(group)
		end
		local function destroyWhere(zoneFolder: Instance?, test: (string) -> boolean): number
			local victims = {}
			local all: { any } = if zoneFolder then zoneFolder:GetDescendants() else {}
			for _, d in all do
				if d:IsA("BasePart") and test(d.Name) then
					table.insert(victims, d)
				end
			end
			for _, d in victims do
				d:Destroy()
			end
			return #victims
		end
		local counterGroup = groupOf(food, "FoodCourtDress", "Counter")
		if counterGroup and have(FurniturePlan.CounterModule) then
			local c = FurniturePlan.counter()
			local made = {}
			for _, m in c.modules do
				local skin = { x = m.x + ctx.off, y = 0, z = m.z, yaw = m.yaw, fit = { w = m.fit.length, h = m.fit.height, d = m.fit.depth } }
				local shell = stampFit(m.template, skin, counterGroup, m.id, find)
				if shell then
					table.insert(made, shell)
				end
			end
			if #made == c.count then
				result.counterModules = #made
				result.removed += destroyWhere(food, function(name)
					return FurniturePlan.replacedCounterPart(name) and string.sub(name, 1, 7) == "Counter"
				end)
			else
				for _, shell in made do
					shell:Destroy()
				end
			end
		end
		if counterGroup and have(FurniturePlan.SoftServe) then
			local m = FurniturePlan.counter().machine
			local skin = { x = m.x + ctx.off, y = m.y, z = m.z, yaw = m.yaw, fit = { w = m.fit.w, h = m.fit.h, d = m.fit.d } }
			if stampFit(m.template, skin, counterGroup, "SoftServeMachine", find) then
				result.machine = 1
				result.removed += destroyWhere(food, function(name)
					return string.sub(name, 1, 8) == "Machine_"
				end)
			end
		end
		local tablesGroup = groupOf(food, "FoodCourtDress", "Tables")
		if tablesGroup and have(FurniturePlan.DinerTableSet) then
			for _, t in FurniturePlan.dinerTables() do
				local skin = { template = t.template, x = t.x + ctx.off, y = 0, z = t.z, yaw = t.yaw, height = t.height, maxWidth = t.maxWidth }
				if stamp(skin, tablesGroup, t.id, find) then
					result.dinerTables += 1
					result.removed += destroyWhere(food, function(name)
						return string.match(name, "^DTable" .. t.n .. "_") ~= nil and FurniturePlan.replacedTablePart(name)
					end)
				end
			end
		end
		local boothGroup = groupOf(food, "FoodCourtDress", "Booths")
		if boothGroup and have(FurniturePlan.DinerBoothTable) then
			for _, t in FurniturePlan.boothTables() do
				local skin = { x = t.x + ctx.off, y = 0, z = t.z, yaw = t.yaw, fit = t.fit }
				if stampFit(t.template, skin, boothGroup, t.id, find) then
					result.boothTables += 1
					result.removed += destroyWhere(food, function(name)
						return string.match(name, "^BoothTable%a*" .. t.n .. "$") ~= nil and FurniturePlan.replacedTablePart(name)
					end)
				end
			end
		end
	end

	if doSeats then
		-- Stage 4: the board cafe. A table skin on each TableTop and a chair on each seat; the seats, the TableTop and their prompts are unchanged.
		local boardGames = {}
		for _, g in FurniturePlan.BoardGames do
			boardGames[g] = true
		end
		local boardModels = {}
		for _, d in root:GetDescendants() do
			local gameType = if d:IsA("Model") then d:GetAttribute("GameType") else nil
			if gameType and boardGames[gameType] and d:FindFirstChild("TableTop") then
				table.insert(boardModels, d)
			end
		end
		for _, model in boardModels do
			local tableTop = model:FindFirstChild("TableTop")
			if tableTop and tableTop:IsA("BasePart") and have(FurniturePlan.BoardTable) then
				local leg = model:FindFirstChild("TableLeg")
				local pos = tableTop.CFrame.Position
				local floorY = if leg and leg:IsA("BasePart") then leg.CFrame.Position.Y - leg.Size.Y / 2 else 0
				local skin = FurniturePlan.boardTable({
					x = pos.X,
					z = pos.Z,
					floorY = floorY,
					topY = pos.Y + tableTop.Size.Y / 2,
					thick = tableTop.Size.Y,
					sx = tableTop.Size.X,
					sz = tableTop.Size.Z,
					yaw = yawOf(tableTop),
				})
				for _, old in model:GetChildren() do
					if old.Name == "TableSkin" then
						old:Destroy()
					end
				end
				if stamp(skin, model, "TableSkin", find) then
					-- the generated base stands under the TableTop, which stays the visible slab the boards sit on; the old leg goes invisible (it keeps its collision)
					if leg and leg:IsA("BasePart") then
						leg.Transparency = 1
					end
					result.boardTables += 1
					for _, seat in model:GetChildren() do
						if seat:IsA("Seat") then
							local chair = FurniturePlan.boardChair({
								name = seat.Name,
								seatNo = tonumber(string.match(seat.Name, "(%d+)$")) or 1,
								x = seat.CFrame.Position.X,
								z = seat.CFrame.Position.Z,
								floorY = floorY,
								topY = seat.CFrame.Position.Y + seat.Size.Y / 2,
							}, pos.X, pos.Z)
							if have(chair.template) then
								local template = find(chair.template)
								-- the seat is not at the chair's full height: scale so that the cushion meets the Seat's top
								chair.height = chair.height / (template:GetAttribute("SeatTopFrac") or 1)
								for _, old in model:GetChildren() do
									if old.Name == "SeatSkin_" .. seat.Name then
										old:Destroy()
									end
								end
								if stamp(chair, model, "SeatSkin_" .. seat.Name, find) then
									seat.Transparency = 1
									result.boardChairs += 1
								end
							end
						end
					end
					for _, part in model:GetChildren() do
						if part:IsA("BasePart") and (part.Name == "SeatBase" or part.Name == "SeatBack") then
							part.Transparency = 1
						end
					end
				end
			end
		end
	end
	return result
end

return FurnitureDress
