--!nonstrict
-- Moves the joints of the Show Lounge's DJ and dancers (card dance-floor-life). The server parks the rigs (server/DanceService) with
-- their dance, speed and phase as attributes; this one shared loop poses the nearest ones with DanceMotion and DancePlan.lod decides who
-- updates: the nearest four inside 40 studs every frame, the rest within 80 studs at 10 a second, nobody beyond that or at graphics
-- quality 3 or below (they hold the rest pose). Nothing is replicated: the joint Transform written here stays on this client.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local DanceMotion = require(Shared.DanceMotion)
local DancePlan = require(Shared.DancePlan)

local DanceFloor = {}

local T = DancePlan.Tuning
local PLAN_SECONDS = 0.25 -- how often the level of detail is worked out again
local REST = CFrame.new()

local started = false
local rigs: { [Model]: any } = {}

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

-- The joint of each name the dances move. A rig made from a HumanoidDescription today carries AnimationConstraints (a Motor6D in older
-- places); both have a Transform that is written the same way.
local function findJoints(model: Model): { [string]: Instance }
	local out = {}
	for _, name in DanceMotion.Joints do
		local motor = model:FindFirstChild(name, true)
		if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
			out[name] = motor
		end
	end
	return out
end

local function track(model: Model)
	if rigs[model] or not model:GetAttribute("Dancer") then
		return
	end
	rigs[model] = { model = model, joints = findJoints(model), mode = nil, posed = false }
end

local function rest(rig: any)
	for _, motor in rig.joints do
		motor.Transform = REST
	end
	rig.posed = false
end

local function pose(rig: any, now: number)
	local style = rig.model:GetAttribute("Style")
	local p = DanceMotion.pose(style or "bounce", now, rig.model:GetAttribute("Speed"), rig.model:GetAttribute("Phase"))
	for name, motor in rig.joints do
		local j = p[name]
		motor.Transform = if j then CFrame.new(j.px, j.py, j.pz) * CFrame.Angles(j.rx, j.ry, j.rz) else REST
	end
	rig.posed = true
end

-- One planning step: who updates this second, from where the camera is.
function DanceFloor.plan(cameraPosition: Vector3, quality: number)
	local list = {}
	for model in rigs do
		if model:IsDescendantOf(workspace) then
			table.insert(list, { id = model.Name, distance = (model:GetPivot().Position - cameraPosition).Magnitude })
		end
	end
	local modes = DancePlan.lod(list, quality, T)
	for model, rig in rigs do
		rig.mode = modes[model.Name]
	end
end

-- Facts for the rehearsal: how many rigs this client tracks and how many are posed in each mode right now.
function DanceFloor.stats(): any
	local tracked, full, slow, posed, joints = 0, 0, 0, 0, 0
	for _, rig in rigs do
		tracked += 1
		for _ in rig.joints do
			joints += 1
		end
		if rig.mode == "full" then
			full += 1
		elseif rig.mode == "slow" then
			slow += 1
		end
		if rig.posed then
			posed += 1
		end
	end
	return { tracked = tracked, full = full, slow = slow, posed = posed, joints = joints, started = started }
end

function DanceFloor.start()
	if started or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	local function watch(folder: Instance)
		folder.ChildAdded:Connect(function(child)
			if child:IsA("Model") then
				track(child)
			end
		end)
		folder.ChildRemoved:Connect(function(child)
			rigs[child] = nil
		end)
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				track(child)
			end
		end
	end
	local existing = workspace:FindFirstChild("Dancers")
	if existing then
		watch(existing)
	end
	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Dancers" then
			watch(child)
		end
	end)

	local sincePlan, sinceSlow = PLAN_SECONDS, 0
	RunService.Heartbeat:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera or next(rigs) == nil then
			return
		end
		sincePlan += dt
		if sincePlan >= PLAN_SECONDS then
			sincePlan = 0
			DanceFloor.plan(camera.CFrame.Position, qualityLevel())
		end
		sinceSlow += dt
		local slowTick = sinceSlow >= 1 / T.UpdateHzFar
		if slowTick then
			sinceSlow = 0
		end
		local now = workspace:GetServerTimeNow() -- the same clock for everyone, so the floor is in time across clients
		for _, rig in rigs do
			if rig.mode == "full" or (rig.mode == "slow" and slowTick) then
				pose(rig, now)
			elseif rig.mode == nil and rig.posed then
				rest(rig)
			end
		end
	end)
end

return DanceFloor
