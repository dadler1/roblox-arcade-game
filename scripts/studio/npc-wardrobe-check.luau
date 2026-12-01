--!nonstrict
-- Studio check for card npc-real-looks (R-0072). Run in the Edit datamodel with execute_luau, the receiver running
-- (python scripts/studio/backup-receiver.py). Read-only on the place except a temporary Workspace.T6Rigs folder that "clear" removes.
--   local HttpService = game:GetService("HttpService")
--   return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/npc-wardrobe-check.luau"))("assets")
-- MODE: "assets"   GetProductInfo for every id of Shared.NpcWardrobe: creator, price, on sale (one line per id)
--       "rigs"     builds the 24 walkers like RegularService does (HumanoidDescription with the look's hair, face, shirt, pants), lines
--                  them up in front of the camera at Workspace.T6Rigs, prints parts, items and hair width per head width
--       "fallback" builds one rig with a bad shirt id and a bad hair id and reports what the loader did
--       "clear"    removes Workspace.T6Rigs and the temporary modules
-- The modules come from the receiver (/src/shared/...), so the check runs the repo's code, not what Studio holds.

local MODE = ...
MODE = MODE or "assets"

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local BASE = "http://127.0.0.1:34891/src/shared/"

local function temp(): Folder
	local folder = game.ReplicatedStorage:FindFirstChild("T6Tmp")
	if folder then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "T6Tmp"
	for _, name in { "NpcLooks", "NpcWardrobe", "VenuePalette", "Regulars", "HairFit" } do
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = HttpService:GetAsync(BASE .. name .. ".luau")
		m.Parent = folder
	end
	folder.Parent = game.ReplicatedStorage
	return folder
end

if MODE == "clear" then
	local f = game.ReplicatedStorage:FindFirstChild("T6Tmp")
	if f then
		f:Destroy()
	end
	local r = workspace:FindFirstChild("T6Rigs")
	if r then
		r:Destroy()
	end
	return "cleared"
end

local mods = temp()
local Wardrobe = require(mods.NpcWardrobe)
local NpcLooks = require(mods.NpcLooks)
local Regulars = require(mods.Regulars)
local HairFit = require(mods.HairFit)

if MODE == "assets" then
	local lines = {}
	local bad = 0
	for _, row in Wardrobe.all() do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(row.id, Enum.InfoType.Asset)
		end)
		if ok then
			local creator = info.Creator and info.Creator.Id
			local good = creator == 1 and info.PriceInRobux == 0
			local sale = info.IsForSale
			if not good then
				bad += 1
			end
			table.insert(
				lines,
				("%s|%d|%s|creator=%s(%s)|price=%s|onSale=%s|type=%s|%s"):format(
					row.slot,
					row.id,
					info.Name,
					tostring(creator),
					tostring(info.Creator and info.Creator.Name),
					tostring(info.PriceInRobux),
					tostring(sale),
					tostring(info.AssetTypeId),
					if good then "OK" else "FAIL"
				)
			)
		else
			bad += 1
			table.insert(lines, ("%s|%d|%s|ERROR %s"):format(row.slot, row.id, row.name, tostring(info)))
		end
		task.wait(0.15)
	end
	table.insert(lines, 1, "failures=" .. bad)
	return table.concat(lines, "\n")
end

local function describe(look, overrides)
	local desc = Instance.new("HumanoidDescription")
	local colors = NpcLooks.partColors(look, true)
	desc.HeadColor = look.skin
	desc.TorsoColor = colors.UpperTorso
	desc.LeftArmColor = colors.LeftUpperArm
	desc.RightArmColor = colors.RightUpperArm
	desc.LeftLegColor = colors.LeftUpperLeg
	desc.RightLegColor = colors.RightUpperLeg
	desc.HeightScale = look.height
	desc.WidthScale = look.width
	desc.DepthScale = look.width
	desc.HeadScale = look.head
	desc.BodyTypeScale = look.bodyType or 0
	desc.ProportionScale = look.proportion or 0
	desc.Face = overrides and overrides.face or look.face
	desc.HairAccessory = tostring(overrides and overrides.hair or look.hair)
	desc.Shirt = overrides and overrides.shirt or look.shirt
	desc.Pants = overrides and overrides.pants or look.pants
	return desc
end

local function build(look, overrides)
	local desc = describe(look, overrides)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or not model then
		return nil, tostring(model)
	end
	local colors = NpcLooks.partColors(look, true)
	for partName, color in colors do
		local part = model:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
	local head = model:FindFirstChild("Head")
	if head and not head:FindFirstChildWhichIsA("Decal") then
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		local texture = Wardrobe.resolveFace(overrides and overrides.face or look.face, game:GetService("InsertService"))
		face.Texture = texture or "rbxassetid://144075659"
		face.Parent = head
	end
	if not (overrides and overrides.nofit) then
		HairFit.fit(model, NpcLooks.Defaults.HairFootprint)
	end
	return model
end

local function stats(model, look)
	local parts = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local head = model:FindFirstChild("Head")
	local accessories = 0
	for _, a in model:GetChildren() do
		if a:IsA("Accessory") then
			accessories += 1
		end
	end
	local ratio = HairFit.ratio(model)
	local hairRatio = if ratio then ("%.2f"):format(ratio) else "none"
	return ("%s|parts=%d|accessories=%d|shirt=%s|pants=%s|face=%s|hairW/headW=%s|%s"):format(
		look.key,
		parts,
		accessories,
		tostring(model:FindFirstChildOfClass("Shirt") ~= nil),
		tostring(model:FindFirstChildOfClass("Pants") ~= nil),
		tostring(head and head:FindFirstChildWhichIsA("Decal") ~= nil),
		hairRatio,
		look.presentation
	)
end

if MODE == "rigs" then
	local looks = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
	local old = workspace:FindFirstChild("T6Rigs")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "T6Rigs"
	folder.Parent = workspace
	local ordered = {}
	for _, look in looks do
		table.insert(ordered, look)
	end
	table.sort(ordered, function(a, b)
		return a.index < b.index
	end)
	local lines = {}
	-- Far above the venue so nothing stands in the way of the capture; 12 per row, 5 studs apart.
	local origin = Vector3.new(0, 600, 0)
	for n, look in ordered do
		local model, err = build(look)
		if model then
			model.Name = "Rig_" .. look.key
			model.Parent = folder
			local row = (n - 1) // 12
			local col = (n - 1) % 12
			model:PivotTo(CFrame.new(origin + Vector3.new(col * 5, 0, row * 8)) * CFrame.Angles(0, math.pi, 0))
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
			table.insert(lines, stats(model, look))
		else
			table.insert(lines, look.key .. "|BUILD FAILED " .. tostring(err))
		end
		task.wait()
	end
	return table.concat(lines, "\n")
end

if MODE == "fallback" then
	local looks = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
	local look = looks.PixelPete
	local lines = {}
	for _, case in {
		{ "bad shirt", { shirt = 1 } },
		{ "bad hair", { hair = 1 } },
		{ "bad face", { face = 1 } },
		{ "bad pants", { pants = 1 } },
	} do
		local t0 = os.clock()
		local model, err = build(look, case[2])
		table.insert(
			lines,
			("%s|%s|%.2fs|%s"):format(case[1], if model then "built" else "FAILED " .. tostring(err), os.clock() - t0, if model then stats(model, look) else "")
		)
		if model then
			model:Destroy()
		end
	end
	return table.concat(lines, "\n")
end

return "unknown MODE " .. tostring(MODE)
