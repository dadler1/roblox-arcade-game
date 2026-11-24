-- Every catalog hat on a scenery rig, measured against the head (card: NPC hats too big). Run with execute_luau in the SERVER datamodel of a
-- playtest (the NPC modules need the server). For each Hat item with a model it builds a rig with the smallest head the walkers get
-- (NpcLooks.Heads), puts the hat on through NpcRig.addAccessory (the same path the dancers use; the walkers use it once RegularService calls it)
-- and once through a bare AddAccessory (what the walkers did before), and reports the width of the worn hat against the head's width.
-- Returns one string: the limit, how many hats, the worst ratios with and without the fit, and every hat over the limit.
--
-- Back items (lesson (k), docs/quality-lessons.md 2026-11-04 "the NPC hats are way too big"): the same run also puts every catalog Back item on
-- the smallest walker body (NpcLooks.Heights.low, the narrowest width) and appends "back items: ...": how many, the worst ratio of the worn
-- item's longest side to the wearer's torso height, and every item over BACK_LIMIT. BACK_LIMIT is derived from Config.Wear (BackLongest
-- times BackFitMax, over the default torso height, about 1.49 torso heights): WearScale brings a small back item UP to that size and a big one
-- DOWN to Config.Wear.BackMaxLongest (card 6aeacd1a, 2026-11-23; a longest side above BackSaneLongest is left alone and named
-- here with its furthest part), so an item still over the limit is a real asset fault. Written 2026-11-23 offline, NOT RUN since the fit change: a verifier runs it in Studio (SERVER
-- datamodel, a playtest) and records the output in the lessons row (k); the limit is a proposal that Daniel or the PO confirms.
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local NpcRig = require(SSS.Server.NpcRig)
local NpcLooks = require(RS.Shared.NpcLooks)
local Catalog = require(RS.Shared.Catalog)
local CosmeticAssets = require(SSS.Server.CosmeticAssets)
local WearScale = require(RS.Shared.WearScale)
local Config = require(RS.Shared.Config)

local limit = WearScale.maxHatRatio()
local head = math.min(table.unpack(NpcLooks.Heads))
local look = {
	key = "audit",
	index = 1,
	skin = Color3.fromRGB(240, 190, 150),
	height = 1,
	width = 1,
	head = head,
	walkSpeed = 8,
	top = "Orange",
	bottom = "Steel",
	shoes = "Pearl",
}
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
-- Back items --------------------------------------------------------------------------------------------------------------------------------
local BACK_LIMIT = Config.Wear.BackLongest * Config.Wear.BackFitMax / Config.Wear.DefaultTorsoHeight
local smallBody = table.clone(look)
smallBody.height = NpcLooks.Heights.low
smallBody.width = math.min(table.unpack(NpcLooks.Widths))

-- The longest side of the worn back item, measured in the torso's own axes, divided by the torso's height.
local function backRatio(model: Model): number?
	local torso = model:FindFirstChild("UpperTorso")
	local back = model:FindFirstChild("Cosmetic_Back")
	if not (torso and back and torso:IsA("BasePart")) then
		return nil
	end
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, d in back:GetDescendants() do
		if d:IsA("BasePart") then
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = torso.CFrame:PointToObjectSpace(d.CFrame * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
						lo = lo:Min(p)
						hi = hi:Max(p)
					end
				end
			end
		end
	end
	if lo.X == math.huge then
		return nil
	end
	local size = hi - lo
	return math.max(size.X, size.Y, size.Z) / math.max(torso.Size.Y, 0.01)
end

-- Names the part that makes a back item huge: the part furthest from the Handle (a stray part, an invisible part, a mesh at the wrong scale,
-- or a part a legacy Weld has not moved yet), with its size and its distance from the Handle. Used only for items over the limit.
local function culprit(model: Model): string
	local back = model:FindFirstChild("Cosmetic_Back")
	local handle = back and back:FindFirstChild("Handle")
	if not (back and handle and handle:IsA("BasePart")) then
		return "no Handle"
	end
	local far, farDistance = nil, -1
	local parts = 0
	for _, d in back:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			local distance = (d.Position - handle.Position).Magnitude + d.Size.Magnitude / 2
			if distance > farDistance then
				far, farDistance = d, distance
			end
		end
	end
	if not far then
		return "no parts"
	end
	return ("%d parts; furthest %s size %.1f x %.1f x %.1f, %.1f studs from the Handle (transparency %.2f, %s)"):format(
		parts,
		far:GetFullName():gsub("^.*Cosmetic_Back%.?", ""),
		far.Size.X,
		far.Size.Y,
		far.Size.Z,
		(far.Position - handle.Position).Magnitude,
		far.Transparency,
		far.ClassName
	)
end

local backCount, backWorst, backOver, backMissing = 0, 0, {}, {}
for _, item in Catalog.Items do
	if item.kind == "Back" and item.model then
		local rig = NpcRig.build(smallBody, "BackFit_" .. item.id, "Default")
		if rig then
			rig.model.Parent = folder
			NpcRig.addAccessory(rig.humanoid, item.id, "Back")
			-- Let the welds settle before measuring: a part joined by a legacy Weld sits at its stored position until the next physics step, which
			-- reads as a huge item (the LS1 run read JoystickJetpack at 39.93 torso heights).
			RunService.Heartbeat:Wait()
			RunService.Heartbeat:Wait()
			local ratio = backRatio(rig.model)
			if ratio then
				backCount += 1
				backWorst = math.max(backWorst, ratio)
				if ratio > BACK_LIMIT then
					table.insert(backOver, ("%s %.3f [%s]"):format(item.id, ratio, culprit(rig.model)))
				end
			else
				table.insert(backMissing, item.id)
			end
			rig.model:Destroy()
		end
	end
end
folder:Destroy()
return ("limit %.2f; %d hats; worst fitted %.2f; worst unfitted %.2f; over the limit: %s; back items: limit %.2f torso heights; %d measured; worst %.2f; over the limit: %s; not measured: %s"):format(
	limit,
	count,
	with,
	without,
	if #over == 0 then "none" else table.concat(over, ", "),
	BACK_LIMIT,
	backCount,
	backWorst,
	if #backOver == 0 then "none" else table.concat(backOver, ", "),
	if #backMissing == 0 then "none" else table.concat(backMissing, ", ")
)
