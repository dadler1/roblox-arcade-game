--!nonstrict
-- Builds the zone dress of R-0063 from Shared/ZonePropPlan on a venue: the board and pieces and the table tent on every
-- board table, the Board Cafe's sign icon, lamps and die, the Food Court's wall bands and stalls, the Party Room's props
-- and lights and the Video Alley's. It reads the stations and walls that are there, so it works on a fresh VenueV2 build
-- and on the saved place (scripts/studio/zone-dress.luau). Safe to run again: it replaces what it made before.
-- StationService calls setDisplay: the idle pieces hide while a match runs at their table.

local CollectionService = game:GetService("CollectionService")

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local ZonePropPlan = require(script.Parent:FindFirstChild("ZonePropPlan") or game.ReplicatedStorage.Shared.ZonePropPlan)

local ZonePropDress = {}

local FOLDER, DISPLAY, TENT = "ZonePropDress", "BoardDisplay", "TableTent"
local MATERIALS = {
	smooth = Enum.Material.SmoothPlastic,
	wood = Enum.Material.Wood,
	metal = Enum.Material.Metal,
	neon = Enum.Material.Neon,
}

local function group(name: string, parent: Instance): Model
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- One planned part, placed relative to `frame`.
local function make(parent: Instance, spec: any, frame: CFrame): BasePart
	local p = Instance.new(if spec.seat then "Seat" else "Part") :: any
	p.Name = spec.name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if spec.shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif spec.shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
	p.CFrame = frame * CFrame.new(spec.x, spec.y, spec.z) * CFrame.fromEulerAnglesYXZ(math.rad(spec.rx or 0), math.rad(spec.ry or 0), math.rad(spec.rz or 0))
	p.Color = Palette[spec.color]
	p.Material = MATERIALS[spec.mat or "smooth"]
	p.Transparency = spec.alpha or 0
	if spec.seat then
		-- a decor seat, as server/ArcadeDress makes them: it never sits a player by touch; SeatDress wires every "CouchSeat" prompt
		p:SetAttribute("DecorSeat", true)
		p:SetAttribute("CouchSeat", true)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SitPrompt"
		prompt.ActionText = "Sit"
		prompt.ObjectText = "Party chair"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		CollectionService:AddTag(p, "CouchSeat")
	end
	p.Parent = parent
	return p
end

local function makeAll(parent: Instance, specs: { any }, frame: CFrame)
	for _, spec in specs do
		make(parent, spec, frame)
	end
end

local function addLights(parent: Instance, specs: { any }, off: number)
	for _, l in specs do
		local host = make(
			parent,
			{ name = l.name .. "_Host", x = l.x, y = l.y, z = l.z, sx = 0.4, sy = 0.4, sz = 0.4, color = "Pearl", alpha = 1 },
			CFrame.new(off, 0, 0)
		)
		local light = Instance.new("PointLight")
		light.Name = l.name
		light.Color = Color3.fromRGB(l.rgb[1], l.rgb[2], l.rgb[3])
		light.Brightness = l.brightness
		light.Range = l.range
		light.Shadows = false
		light.Parent = host
	end
end

-- The spot in front of each station of `gameType` under `folder` (the middle of its seats), or every seat with `each`.
local function seatSpots(folder: Instance, gameType: string, off: number, each: boolean, forward: number?): { any }
	local spots = {}
	local models = {}
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("GameType") == gameType then
			table.insert(models, m)
		end
	end
	table.sort(models, function(a, b)
		return a.Name < b.Name
	end)
	for _, m in models do
		local sum, n = Vector3.zero, 0
		for _, seat in m:GetChildren() do
			if seat:IsA("Seat") then
				if each then
					table.insert(spots, { x = seat.CFrame.Position.X - off, z = seat.CFrame.Position.Z })
				end
				sum += seat.CFrame.Position
				n += 1
			end
		end
		if not each and n > 0 then
			local mid = sum / n
			local body = m:FindFirstChild("Body")
			if body and forward then
				local away = (mid - body.CFrame.Position) * Vector3.new(1, 0, 1)
				if away.Magnitude > 0.01 then
					mid += away.Unit * forward
				end
			end
			table.insert(spots, { x = mid.X - off, z = mid.Z })
		end
	end
	return spots
end

-- Hides or shows the idle pieces of a table (the board and the tent stay).
function ZonePropDress.setDisplay(model: Instance, visible: boolean)
	local display = model:FindFirstChild(DISPLAY)
	if not display then
		return
	end
	for _, p in display:GetChildren() do
		if p:IsA("BasePart") and ZonePropPlan.PieceNames[p.Name] then
			p.Transparency = if visible then 0 else 1
		end
	end
end

local function dressTables(root: Instance): number
	local games = {}
	for _, g in ZonePropPlan.Board.Games do
		games[g] = true
	end
	local tables = {}
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and games[m:GetAttribute("GameType") or ""] and m:FindFirstChild("TableTop") then
			table.insert(tables, m)
		end
	end
	for _, model in tables do
		local top = model:FindFirstChild("TableTop") :: BasePart
		local surface = top.CFrame * CFrame.new(0, top.Size.Y / 2, 0)
		local gameType = model:GetAttribute("GameType")
		makeAll(group(DISPLAY, model), ZonePropPlan.board(gameType), surface)
		makeAll(group(TENT, model), ZonePropPlan.tent(gameType), surface)
	end
	return #tables
end

-- Moves `parts` to the planned die shift, remembering on `holder` how far they have moved. A venue dressed by the first
-- version of this module carries only `ZoneShifted`: its die stood (6, 8) from the built place, its collider had not moved.
local function shiftTo(holder: Instance, parts: { any }, legacy: Vector3)
	local target = Vector3.new(ZonePropPlan.DiceShift.x, 0, ZonePropPlan.DiceShift.z)
	local moved = holder:GetAttribute("ZoneShift") or (if holder:GetAttribute("ZoneShifted") then legacy else Vector3.zero)
	for _, p in parts do
		p.CFrame += target - moved
	end
	holder:SetAttribute("ZoneShift", target)
	holder:SetAttribute("ZoneShifted", nil)
end

local function dressCafe(root: Instance, off: number): boolean
	local dress = root:FindFirstChild("BoardCafeDress", true)
	if not dress then
		return false
	end
	local zone = dress.Parent
	local victims = {}
	for _, d in dress:GetDescendants() do
		if d:IsA("BasePart") and string.match(d.Name, "^CafeSign_Icon") then
			table.insert(victims, d)
		elseif d:IsA("PointLight") and string.match(d.Name, "^Lamp_.*_Glow$") then
			local L = ZonePropPlan.CafeLamp
			d.Color = Color3.fromRGB(L.color[1], L.color[2], L.color[3])
			d.Brightness = L.brightness
			d.Range = L.range
		end
	end
	for _, d in victims do
		d:Destroy()
	end
	local dice = dress:FindFirstChild("Dice")
	if dice then
		local parts = {}
		for _, d in dice:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		shiftTo(dice, parts, Vector3.new(6, 0, 8))
	end
	local collider = root:FindFirstChild(ZonePropPlan.DiceCollider, true)
	if collider and collider:IsA("BasePart") then
		shiftTo(collider, { collider }, Vector3.zero)
	end
	makeAll(group(FOLDER, zone), ZonePropPlan.cafeIcon(), CFrame.new(off, 0, 0))
	return true
end

local function dressFood(root: Instance, off: number): number
	local zone = root:FindFirstChild("FoodCourt")
	local shell = root:FindFirstChild("Shell")
	if not zone or not shell then
		return 0
	end
	local folder = group(FOLDER, zone)
	local frame = CFrame.new(off, 0, 0)
	local walls = 0
	-- the new tile band replaces the diner's wainscot (the two would share planes)
	local dress = zone:FindFirstChild("FoodCourtDress")
	local wainscot = dress and dress:FindFirstChild("Walls")
	if wainscot then
		wainscot:ClearAllChildren()
	end
	for _, w in shell:GetChildren() do
		if w:IsA("BasePart") and w.Material ~= Enum.Material.Glass then
			for _, name in ZonePropPlan.Food.Walls do
				if string.match(w.Name, "^Wall_" .. name .. "_%d+$") then
					local right = w.CFrame.RightVector
					makeAll(
						folder,
						ZonePropPlan.wallSkin({
							x = w.CFrame.Position.X - off,
							y = w.CFrame.Position.Y,
							z = w.CFrame.Position.Z,
							thick = w.Size.X,
							height = w.Size.Y,
							len = w.Size.Z,
							nx = right.X,
							nz = right.Z,
						}),
						frame
					)
					walls += 1
				end
			end
		end
	end
	makeAll(folder, ZonePropPlan.stalls(), frame)
	addLights(folder, ZonePropPlan.foodLights(), off)
	return walls
end

-- Lowers the hanging shape the Party Room view cut at the top; its cable grows by as much.
local function lowerShape(root: Instance)
	local L = ZonePropPlan.Party.LowerShapes
	local arcade = root:FindFirstChild("Arcade")
	local dress = arcade and arcade:FindFirstChild("ArcadeDress")
	local memphis = dress and dress:FindFirstChild("Memphis")
	if not memphis or memphis:GetAttribute("ZoneLowered") then
		return
	end
	for _, d in memphis:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, #L.prefix) == L.prefix then
			if string.match(d.Name, "_Cable$") then
				d.Size += Vector3.new(0, L.by, 0)
				d.CFrame += Vector3.new(0, -L.by / 2, 0)
			else
				d.CFrame += Vector3.new(0, -L.by, 0)
			end
		end
	end
	memphis:SetAttribute("ZoneLowered", true)
end

-- Dresses the venue `root`. `ctx` = { off }. `parts` picks the halves (both by default): `lobby` = the board tables, the
-- cafe and the food court; `arcade` = the Party Room and the Video Alley.
-- Returns { tables, foodWalls, partyCabinets, videoStools, cafe }.
function ZonePropDress.dress(root: Instance, ctx: any, parts: { lobby: boolean?, arcade: boolean? }?): any
	local off = ctx.off or 0
	local result = { tables = 0, cafe = false, foodWalls = 0, partyCabinets = 0, videoStools = 0 }
	if not parts or parts.lobby then
		result.tables = dressTables(root)
		result.cafe = dressCafe(root, off)
		result.foodWalls = dressFood(root, off)
	end
	local arcade = if not parts or parts.arcade then root:FindFirstChild("Arcade") else nil
	local party = arcade and arcade:FindFirstChild("PartyRoom")
	local frame = CFrame.new(off, 0, 0)
	if party then
		local cabinets = seatSpots(party, "BrickBuddies", off, false, ZonePropPlan.Party.RingForward)
		local folder = group(FOLDER, party)
		makeAll(folder, ZonePropPlan.party(cabinets), frame)
		addLights(folder, ZonePropPlan.partyLights(), off)
		lowerShape(root)
		result.partyCabinets = #cabinets
	end
	local video = arcade and arcade:FindFirstChild("VideoAlley")
	if video then
		local stools = seatSpots(video, "RunEscape", off, true)
		local folder = group(FOLDER, video)
		makeAll(folder, ZonePropPlan.video(stools), frame)
		addLights(folder, ZonePropPlan.videoLights(), off)
		result.videoStools = #stools
	end
	return result
end

return ZonePropDress
