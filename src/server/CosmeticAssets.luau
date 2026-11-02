--!nonstrict
-- Finds the 3D model for a catalog item under
-- ServerStorage.Assets.Cosmetics (the server is the only side that clones them, so clients never download the
-- models; an older place with the folder under ReplicatedStorage still works) and checks it against the asset
-- contract:
--   Pet        a Model with a PrimaryPart (the part the pet follows with)
--   Hat, Back  an Accessory with one Handle and a HatAttachment or
--              BodyBackAttachment
-- Every part: welded to that root part (directly or through other parts),
-- no collisions, queries or touches, massless. At most one ParticleEmitter
-- (its rate capped by rarity, see CosmeticFx), no lights, and no scripts or Humanoids. A missing or broken model warns once and
-- the item falls back to its primitive look, so a bad import never breaks
-- equipping.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticFx = require(ReplicatedStorage.Shared.CosmeticFx)

local CosmeticAssets = {}

local warned: { [string]: boolean } = {}

local ATTACHMENT = { Hat = "HatAttachment", Back = "BodyBackAttachment" }

local function folder(): Instance?
	for _, root in { ServerStorage, ReplicatedStorage } do
		local assets = root:FindFirstChild("Assets")
		local found = assets and assets:FindFirstChild("Cosmetics")
		if found then
			return found
		end
	end
	return nil
end

-- What's wrong with `asset` for `item`, as short messages (empty when
-- fine), and whether the asset can't be used at all. Collisions and mass
-- are fixed when cloning, so they don't block.
function CosmeticAssets.problems(item: any, asset: Instance?): ({ string }, boolean)
	local out = {}
	local unusable = false
	local function broken(message: string)
		table.insert(out, message)
		unusable = true
	end
	if not asset then
		broken("missing asset " .. tostring(item.model))
		return out, unusable
	end
	local root: any = nil
	if item.kind == "Pet" then
		if not asset:IsA("Model") then
			broken("should be a Model, is a " .. asset.ClassName)
		elseif not (asset :: Model).PrimaryPart then
			broken("Model has no PrimaryPart")
		else
			root = (asset :: Model).PrimaryPart
		end
	elseif item.kind == "Hat" or item.kind == "Back" then
		if not asset:IsA("Accessory") then
			broken("should be an Accessory, is a " .. asset.ClassName)
		else
			local handle = asset:FindFirstChild("Handle")
			if not handle or not handle:IsA("BasePart") then
				broken("Accessory has no Handle part")
			elseif not handle:FindFirstChild(ATTACHMENT[item.kind]) then
				broken("Handle has no " .. ATTACHMENT[item.kind])
			else
				root = handle
			end
		end
	end
	local emitters, lights, colliding = 0, 0, 0
	local parts, links = {}, {}
	local function link(a: any, b: any)
		if a and b then
			links[a] = links[a] or {}
			links[b] = links[b] or {}
			table.insert(links[a], b)
			table.insert(links[b], a)
		end
	end
	for _, d in asset:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			emitters += 1
			local fxProblem = CosmeticFx.problem(item.rarity, (d :: any).Rate, if (d :: any).Lifetime then (d :: any).Lifetime.Max else nil)
			if fxProblem then
				table.insert(out, fxProblem)
			end
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("LuaSourceContainer") or d:IsA("Humanoid") then
			broken("contains a " .. d.ClassName .. " (" .. d.Name .. ")")
		elseif d:IsA("WeldConstraint") or d:IsA("JointInstance") then
			link((d :: any).Part0, (d :: any).Part1)
		elseif d:IsA("BasePart") then
			table.insert(parts, d)
			if d.CanCollide or d.CanQuery or d.CanTouch or not d.Massless then
				colliding += 1
			end
		end
	end
	-- Every part must hang off the root through welds, or it falls away
	-- once the parts are unanchored.
	if root then
		local reached = { [root] = true }
		local queue = { root }
		while #queue > 0 do
			local p = table.remove(queue)
			for _, other in links[p] or {} do
				if not reached[other] then
					reached[other] = true
					table.insert(queue, other)
				end
			end
		end
		local loose = 0
		for _, p in parts do
			if not reached[p] then
				loose += 1
			end
		end
		if loose > 0 then
			broken(loose .. " parts not welded to " .. root.Name)
		end
	end
	if emitters > 1 then
		table.insert(out, emitters .. " ParticleEmitters (max 1)")
	end
	if lights > 0 then
		table.insert(out, lights .. " lights (none allowed)")
	end
	if colliding > 0 then
		table.insert(out, colliding .. " parts with collisions, queries, touches or mass")
	end
	return out, unusable
end

-- A fresh copy of the item's model, ready to equip, or nil to use the
-- primitive look. Parts are made non-colliding and massless even if the
-- import missed it.
function CosmeticAssets.clone(item: any): Instance?
	if not item.model then
		return nil
	end
	local f = folder()
	local asset = f and f:FindFirstChild(item.model)
	local problems, unusable = CosmeticAssets.problems(item, asset)
	if unusable then
		if not warned[item.id] then
			warned[item.id] = true
			warn(("[CosmeticAssets] %s falls back to its primitive: %s"):format(item.id, table.concat(problems, "; ")))
		end
		return nil
	end
	local copy = (asset :: Instance):Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.Anchored = false
		elseif d:IsA("ParticleEmitter") then
			-- Whatever the import says, an effect never exceeds its rarity's cap.
			local cap = CosmeticFx.maxRate(item.rarity)
			if cap <= 0 then
				d.Enabled = false
			else
				d.Rate = math.min(d.Rate, cap)
				d.Lifetime = NumberRange.new(math.min(d.Lifetime.Min, Config.CosmeticFx.MaxLifetime), math.min(d.Lifetime.Max, Config.CosmeticFx.MaxLifetime))
			end
		end
	end
	return copy
end

-- How big a hat or back item is as modelled: the extents of all its parts,
-- measured in the Handle's own axes, as x, y, z studs.
function CosmeticAssets.size(accessory: Instance): { x: number, y: number, z: number }?
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return nil
	end
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	local inverse = handle.CFrame:Inverse()
	for _, d in accessory:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = inverse * d.CFrame
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
						lo = lo:Min(p)
						hi = hi:Max(p)
					end
				end
			end
		end
	end
	local extent = hi - lo
	return { x = extent.X, y = extent.Y, z = extent.Z }
end

-- Every catalog item with a model and its problems, for DevCommands.
function CosmeticAssets.report(items: { any }): { string }
	local out = {}
	local f = folder()
	for _, item in items do
		if item.model then
			local problems = CosmeticAssets.problems(item, f and f:FindFirstChild(item.model))
			if #problems > 0 then
				table.insert(out, item.id .. ": " .. table.concat(problems, "; "))
			end
		end
	end
	if #out == 0 then
		table.insert(out, "no problems")
	end
	return out
end

return CosmeticAssets
