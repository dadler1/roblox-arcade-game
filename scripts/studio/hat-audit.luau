-- Every catalog hat on a scenery rig, measured against the head (card: NPC hats too big). Run with execute_luau in the SERVER datamodel of a
-- playtest (the NPC modules need the server). For each Hat item with a model it builds a rig with the smallest head the walkers get
-- (NpcLooks.Heads), puts the hat on through NpcRig.addAccessory (the same path the dancers use; the walkers use it once RegularService calls it)
-- and once through a bare AddAccessory (what the walkers did before), and reports the width of the worn hat against the head's width.
-- Returns one string: the limit, how many hats, the worst ratios with and without the fit, and every hat over the limit.
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local NpcRig = require(SSS.Server.NpcRig)
local NpcLooks = require(RS.Shared.NpcLooks)
local Catalog = require(RS.Shared.Catalog)
local CosmeticAssets = require(SSS.Server.CosmeticAssets)
local WearScale = require(RS.Shared.WearScale)

local limit = WearScale.maxHatRatio()
local head = math.min(table.unpack(NpcLooks.Heads))
local look = { key = "audit", index = 1, skin = Color3.fromRGB(240, 190, 150), height = 1, width = 1, head = head, walkSpeed = 8, top = "Orange", bottom = "Steel", shoes = "Pearl" }
local colors = NpcLooks.partColors
local ok0 = pcall(function()
	colors(look)
end)
if not ok0 then
	return "NpcLooks.partColors rejected the audit look; adapt this script to the current look fields"
end

local folder = Instance.new("Folder")
folder.Name = "HatAudit"
folder.Parent = workspace

local function ratioOf(model: Model): number?
	local rows = NpcRig.hatRatios(folder)
	for _, r in rows do
		if r.name == model.Name then
			return r.ratio
		end
	end
	return nil
end

local with, without, over, count = 0, 0, {}, 0
for _, item in Catalog.Items do
	if item.kind == "Hat" and item.model then
		local rig = NpcRig.build(look, "Fit_" .. item.id, "Default")
		if rig then
			rig.model.Parent = folder
			NpcRig.addAccessory(rig.humanoid, item.id, "Hat")
			local fitted = ratioOf(rig.model)
			local bare = CosmeticAssets.clone(item)
			rig.model:FindFirstChild("Cosmetic_Hat"):Destroy()
			local rawRatio
			if bare then
				bare.Name = "Cosmetic_Hat"
				rig.humanoid:AddAccessory(bare)
				rawRatio = ratioOf(rig.model)
			end
			if fitted then
				count += 1
				with = math.max(with, fitted)
				if rawRatio then
					without = math.max(without, rawRatio)
				end
				if fitted > limit then
					table.insert(over, ("%s %.2f (unfitted %.2f)"):format(item.id, fitted, rawRatio or 0))
				end
			end
			rig.model:Destroy()
		end
	end
end
folder:Destroy()
return ("limit %.2f; %d hats; worst fitted %.2f; worst unfitted %.2f; over the limit: %s"):format(limit, count, with, without, if #over == 0 then "none" else table.concat(over, ", "))
