--!nonstrict
-- Keeps the aisle crowd cheap on a phone set to low graphics (card arcade-life-crowd, decision f). The extras are scenery, so
-- at graphics quality 1 to 3 only the nearest few that are close show, and the rest are hidden for this player alone
-- (LocalTransparencyModifier; nothing is destroyed and the server is not told). Quality 0 (Automatic) and 4 or more change
-- nothing, so most phones are guarded by the server's caps (AisleWalkPlan.Tuning.MaxWalking and MaxAnimated) instead.
--
-- Deliberately the opposite of ArcadeAttract and CeilingDrift: those ADD animation, so they switch off at low quality; this one
-- only SAVES cost, so it switches on there. One shared loop at AisleWalkPlan.Tuning.CrowdLod.UpdateHz (2) or less, not one per rig.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local AisleWalkPlan = require(Shared.AisleWalkPlan)

local CrowdLod = {}

local lod = AisleWalkPlan.Tuning.CrowdLod
local hidden: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local started = false

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function setHidden(model: Model, on: boolean)
	if hidden[model] == on then
		return
	end
	hidden[model] = on
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

function CrowdLod.step(cameraPosition: Vector3, folder: Instance, quality: number)
	local extras, models = {}, {}
	for _, model in folder:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("Extra") == true then
			local pivot = model:GetPivot().Position
			table.insert(extras, { id = model.Name, distance = (pivot - cameraPosition).Magnitude })
			models[model.Name] = model
		end
	end
	local visible = AisleWalkPlan.lodVisible(extras, quality)
	for name, model in models do
		setHidden(model, visible ~= nil and not visible[name])
	end
end

function CrowdLod.start()
	if started or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / lod.UpdateHz then
			return
		end
		elapsed = 0
		local folder = workspace:FindFirstChild("Regulars")
		local camera = workspace.CurrentCamera
		if folder and camera then
			CrowdLod.step(camera.CFrame.Position, folder, qualityLevel())
		end
	end)
end

return CrowdLod
