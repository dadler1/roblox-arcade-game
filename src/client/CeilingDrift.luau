--!nonstrict
-- The Arcade's ceiling drift (docs/arcade-redesign.md, stage VR8) on this client only: the Memphis neon shapes under the
-- ceilings turn a few degrees on their cables and breathe between their colour and a neighbouring palette colour. The shapes
-- are static anchored Neon parts the server built into a Model with the Config.CeilingDrift.Tag tag
-- (server/ArcadeDress; VenueV2.cutover adds the tag from the Model's CutoverTag attribute, so until the cutover nothing has
-- it and the module is inert). Parts are grouped into shapes by name (Shared/CeilingDrift.shapeId). Writes only local
-- CFrames and Colors.
--
--  * One shared loop at Config.CeilingDrift.UpdateHz (5) or less, not one per shape.
--  * Only shapes within Range (80) studs of the camera move; the rest rest at their built pose.
--  * Nothing at graphics quality level 3 or below (Automatic counts as high).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local CeilingDrift = require(Shared.CeilingDrift)
local Config = require(Shared.Config)
local GateClock = require(Shared.GateClock)
local VenuePalette = require(Shared.VenuePalette)

local Drift = {}

local cfg = Config.CeilingDrift

local shapes: { [string]: any } = {}
local byContainer: { [Instance]: { [string]: boolean } } = {}
local pairs_ = {}
for from, to in cfg.Drift do
	table.insert(pairs_, { from = VenuePalette.color(from), to = VenuePalette.color(to) })
end
local started = false

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function shapeOf(container: Instance, id: string): any
	local shape = shapes[id]
	if not shape then
		shape = { center = Vector3.zero, parts = {}, phase = CeilingDrift.phase(id), last = nil, haveCenter = false }
		shapes[id] = shape
		byContainer[container] = byContainer[container] or {}
		byContainer[container][id] = true
	end
	return shape
end

local function register(container: Instance, inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	local id = CeilingDrift.shapeId(inst.Name)
	local shape = shapeOf(container, id)
	local cable = CeilingDrift.isCable(inst.Name)
	if cable then
		shape.center = inst.Position -- the cable hangs straight down from the shape's middle: the shapes turn about it
		shape.haveCenter = true
	end
	table.insert(shape.parts, {
		part = inst,
		base = inst.CFrame,
		color = inst.Color,
		target = CeilingDrift.target(inst.Color, pairs_),
		still = cable,
	})
	shape.last = nil
end

local function watch(container: Instance)
	for _, child in container:GetChildren() do
		register(container, child)
	end
	container.ChildAdded:Connect(function(child)
		register(container, child)
	end)
	container.ChildRemoved:Connect(function(child)
		local shape = shapes[CeilingDrift.shapeId(child.Name)]
		if shape then
			for i = #shape.parts, 1, -1 do
				if shape.parts[i].part == child then
					table.remove(shape.parts, i)
				end
			end
			if #shape.parts == 0 then
				shapes[CeilingDrift.shapeId(child.Name)] = nil -- streamed out
			end
		end
	end)
end

-- One step at `now` for a camera at `cameraPosition`.
function Drift.step(now: number, cameraPosition: Vector3, enabled: boolean): number
	local list = {}
	for _, shape in shapes do
		if shape.haveCenter then
			table.insert(list, shape)
		end
	end
	return CeilingDrift.stepShapes(list, now, cameraPosition, cfg, enabled)
end

function Drift.start()
	if started or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	for _, container in CollectionService:GetTagged(cfg.Tag) do
		watch(container)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(watch)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CeilingDrift.interval(cfg) or next(shapes) == nil then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			local level = qualityLevel()
			Drift.step(GateClock.now(), camera.CFrame.Position, level == 0 or level >= cfg.MinQuality)
		end
	end)
end

return Drift
