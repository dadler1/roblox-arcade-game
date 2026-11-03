--!nonstrict
-- The Prize Hall's prize showcase (card wheel-engaging, card B): puts one real prize of each rarity on the four
-- pedestals beside the floor wheel (the drums carry the tag "WheelPedestal", built by PrizeHallDress), recolours each
-- pedestal's ring by rarity, marks the rarity with 1 to 4 small neon pips on the drum, swaps the four every
-- Config.WheelShowcase.RotateSeconds only when nobody is near, and publishes their ids in the ReplicatedStorage attribute
-- "WheelShowcase" (Common to Legendary) so the wheel menu's featured prizes show the same four items.
-- The prizes turn on the client (client/VenueWheel), not here. Nothing is saved and no remote is used.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local WheelShowcase = require(Shared.WheelShowcase)

local WheelShowcaseService = {}

local PEDESTAL_TAG = "WheelPedestal"
local MODEL_TAG = "WheelShowcaseModel"
local PIPS = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

local builtRound: { [Instance]: number } = {} -- the first drum of each hall -> the round on show

local function cosmeticsFolder(): Instance?
	local assets = ServerStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Cosmetics")
end

local function isStaged(part: Instance): boolean
	return part:FindFirstAncestor("VenueV2") ~= nil
end

-- A prize's parts, ready to show: a Model wrapping a clone of its model (an Accessory's Handle and friends), with
-- everything that moves or lights stripped, anchored, and no collision. Nil when the item has no model or too many parts.
local function makeModel(item: any): Model?
	local folder = cosmeticsFolder()
	local src = folder and item.model and folder:FindFirstChild(item.model)
	if not src then
		return nil
	end
	local wrap = Instance.new("Model")
	wrap.Name = item.id
	for _, c in src:GetChildren() do
		if not src:IsA("Accessory") or c:IsA("BasePart") or c:IsA("Folder") or c:IsA("Model") then
			c:Clone().Parent = wrap
		end
	end
	local parts = 0
	local first: BasePart? = nil
	for _, d in wrap:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Attachment") or d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Script") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			parts += 1
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			first = first or d
		end
	end
	if parts == 0 or parts > Config.WheelShowcase.MaxModelParts then
		wrap:Destroy()
		return nil
	end
	wrap.PrimaryPart = wrap:FindFirstChild("Handle") or first
	return wrap
end

-- The world-aligned bounds of a model's parts.
local function extent(model: Model): (Vector3, Vector3)
	local mn, mx = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						mn = Vector3.new(math.min(mn.X, w.X), math.min(mn.Y, w.Y), math.min(mn.Z, w.Z))
						mx = Vector3.new(math.max(mx.X, w.X), math.max(mx.Y, w.Y), math.max(mx.Z, w.Z))
					end
				end
			end
		end
	end
	return mn, mx
end

-- The candidates for the picker: every ticket-pool item that has a model that fits, with its part count.
local function candidates(): { [string]: { any } }
	local pool = Catalog.pool(nil)
	local out = {}
	for _, rarity in WheelShowcase.Order do
		out[rarity] = {}
		local folder = cosmeticsFolder()
		for _, item in pool[rarity] or {} do
			-- counted on the source model, so no clone is made for the 150 items just to count their parts
			local src = folder and item.model and folder:FindFirstChild(item.model)
			if src and not Config.WheelShowcase.Skip[item.id] then
				local parts = 0
				for _, d in src:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
					end
				end
				if parts > 0 then -- a model with no parts would leave an empty pedestal for a whole round
					table.insert(out[rarity], { id = item.id, kind = item.kind, parts = parts })
				end
			end
		end
	end
	return out
end

local function clearOld(drum: BasePart)
	local home = drum.Parent :: Instance
	for _, c in home:GetChildren() do
		if c:GetAttribute("ShowcaseSlot") == drum:GetAttribute("Slot") then
			c:Destroy()
		end
	end
end

-- Puts one prize, its pips and the ring colour on one pedestal.
local function dress(drum: BasePart, item: any)
	clearOld(drum)
	local home = drum.Parent :: Instance
	local slot = drum:GetAttribute("Slot")
	local rarity = item.rarity
	local ring = home:FindFirstChild("Showcase_Ring" .. slot)
	if ring then
		ring.Color = Config.RarityColors[rarity]
	end
	-- a drum's height lies along its Size.X (the cylinder is turned upright)
	local top = drum.Position + Vector3.new(0, drum.Size.X / 2 + 0.1, 0)
	local model = makeModel(item)
	if model then
		local cfg = Config.WheelShowcase
		local mn, mx = extent(model)
		model:ScaleTo(math.min(cfg.ModelWidth / math.max(mx.X - mn.X, mx.Z - mn.Z), cfg.ModelHeight / (mx.Y - mn.Y)))
		-- a prize faces the approach (models look toward -Z; the hall's entrance is toward +Z)
		model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.pi, 0))
		mn, mx = extent(model)
		local centre = (mn + mx) / 2
		local target = top + Vector3.new(0, 0.5 + (mx.Y - mn.Y) / 2, 0)
		model:PivotTo(model:GetPivot() + (target - centre))
		model:SetAttribute("ShowcaseSlot", slot)
		model:SetAttribute("ItemId", item.id)
		CollectionService:AddTag(model, MODEL_TAG)
		model.Parent = home
	end
	-- 1 to 4 small neon pips on the drum's front: the rarity as a count, so colour is never the only signal
	local count = PIPS[rarity] or 1
	for i = 1, count do
		local pip = Instance.new("Part")
		pip.Name = "ShowcasePip"
		pip.Size = Vector3.new(0.3, 0.3, 0.12)
		pip.Material = Enum.Material.Neon
		pip.Color = Config.RarityColors[rarity]
		pip.Anchored, pip.CanCollide, pip.CanQuery, pip.CanTouch, pip.CastShadow = true, false, false, false, false
		-- on the drum's curved face: each pip sits on the cylinder's surface and turns to face along its normal, so none floats
		local radius = drum.Size.Z / 2
		local theta = math.asin(math.clamp((i - (count + 1) / 2) * 0.34 / radius, -0.9, 0.9))
		local normal = Vector3.new(math.sin(theta), 0, math.cos(theta))
		-- just under the ring, above the plinth's top edge
		local surface = drum.Position + Vector3.new(0, drum.Size.X / 2 - 0.3, 0) + normal * radius
		pip.CFrame = CFrame.new(surface + normal * 0.04) * CFrame.Angles(0, theta, 0) * CFrame.Angles(0, 0, math.rad(45))
		pip:SetAttribute("ShowcaseSlot", slot)
		pip.Parent = home
	end
end

-- The tagged drums of live halls, grouped by their folder, each group with its four slots.
local function halls(): { { BasePart } }
	local groups: { [Instance]: { [number]: BasePart } } = {}
	for _, drum in CollectionService:GetTagged(PEDESTAL_TAG) do
		if drum:IsA("BasePart") and drum.Parent and not isStaged(drum) then
			local slot = drum:GetAttribute("Slot")
			if slot then
				groups[drum.Parent] = groups[drum.Parent] or {}
				groups[drum.Parent][slot] = drum
			end
		end
	end
	local list = {}
	for _, slots in groups do
		if slots[1] and slots[2] and slots[3] and slots[4] then
			table.insert(list, slots)
		end
	end
	return list
end

local function distancesTo(position: Vector3): { number }
	local out = {}
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(out, (root.Position - position).Magnitude)
		end
	end
	return out
end

-- Swaps a hall's four prizes for this round's, when it is due and nobody is near (the first build never waits).
function WheelShowcaseService.refresh(force: boolean?)
	local cfg = Config.WheelShowcase
	local round = WheelShowcase.round(os.time(), cfg.RotateSeconds)
	for _, slots in halls() do
		local key = slots[1]
		local due = builtRound[key] ~= round
		if due and (force or builtRound[key] == nil or WheelShowcase.quiet(distancesTo(key.Position), cfg.QuietRadius)) then
			local picked = WheelShowcase.pick(candidates(), round, cfg.MaxModelParts, cfg.PreferKind)
			if picked then
				local ids = {}
				for i, rarity in WheelShowcase.Order do
					local item = Catalog.get(picked[rarity])
					if item then
						dress(slots[i], item)
						ids[rarity] = item.id
					end
				end
				builtRound[key] = round
				ReplicatedStorage:SetAttribute("WheelShowcase", WheelShowcase.attribute(ids))
			end
		end
	end
end

function WheelShowcaseService.start()
	task.spawn(function()
		while true do
			local ok, err = pcall(WheelShowcaseService.refresh)
			if not ok then
				warn("[WheelShowcase] " .. tostring(err))
			end
			task.wait(Config.WheelShowcase.TickSeconds)
		end
	end)
end

return WheelShowcaseService
