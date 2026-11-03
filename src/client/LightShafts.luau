--!nonstrict
-- Light shafts and dust (docs/arcade-redesign.md, stage VR8) on this client only: soft translucent beams under the plaza's
-- ceiling, in front of the arena mouth and under the lobby's skylights, and slow dust motes in two of them. The positions
-- are Shared/ShaftPlan (pure, tested by Lune); every instance is made here, locally, when the redesigned layout is live
-- (Config.Venue.Layout == "redesign", set at the VR9 cutover), so the staged copy and the live venue are never touched and
-- nothing replicates.
--
--  * Beams and emitters are made once (at most Config.LightShafts.BeamBudget and EmitterBudget) on invisible local anchors
--    in one folder, and are only ENABLED within Config.LightShafts.Range of the camera; the translucent beams are the
--    overdraw risk on phones, so a shaft out of range, or any shaft at graphics quality 3 or below, costs nothing.
--  * One shared loop at Config.LightShafts.UpdateHz (2) or less.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ShaftPlan = require(Shared.ShaftPlan)
local VenueLayout = require(Shared.VenueLayout)
local VenuePalette = require(Shared.VenuePalette)

local LightShafts = {}

local cfg = Config.LightShafts

type Item = { enabled: boolean, set: (boolean) -> (), center: Vector3 }

local items: { Item } = {}
local started = false

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function color(token: string): Color3
	return VenuePalette.color(token) or VenuePalette.color("Pearl")
end

local function anchor(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function makeBeam(parent: Instance, spec: any): Item
	local top = Vector3.new(spec.top.x, spec.top.y, spec.top.z)
	local bottom = Vector3.new(spec.bottom.x, spec.bottom.y, spec.bottom.z)
	local a0 = anchor(parent, spec.id .. "_Top", CFrame.new(top), Vector3.one)
	local a1 = anchor(parent, spec.id .. "_Bottom", CFrame.new(bottom), Vector3.one)
	local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment")
	at0.Parent, at1.Parent = a0, a1
	local beam = Instance.new("Beam")
	beam.Name = spec.id
	beam.Attachment0, beam.Attachment1 = at0, at1
	beam.Width0, beam.Width1 = spec.width0, spec.width1
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightEmission = 1 -- additive: it only ever brightens what is behind it
	beam.LightInfluence = 0
	beam.Texture = cfg.Texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.Color = ColorSequence.new(color(spec.color))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, spec.transparency),
		NumberSequenceKeypoint.new(0.7, spec.transparency + (1 - spec.transparency) * 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Enabled = false
	beam.Parent = a0
	return {
		enabled = false,
		center = (top + bottom) / 2,
		set = function(on)
			beam.Enabled = on
		end,
	}
end

local function makeDust(parent: Instance, spec: any): Item
	local c = Vector3.new(spec.center.x, spec.center.y, spec.center.z)
	local box = anchor(parent, spec.id, CFrame.new(c), Vector3.new(spec.size.x, spec.size.y, spec.size.z))
	local e = Instance.new("ParticleEmitter")
	e.Name = "Dust"
	e.Texture = cfg.DustTexture
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = spec.rate
	e.Lifetime = NumberRange.new(7, 11)
	e.Speed = NumberRange.new(0.1, 0.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.18)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.55),
		NumberSequenceKeypoint.new(0.8, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color = ColorSequence.new(color("Pearl"))
	e.LightEmission = 0.6
	e.LightInfluence = 0
	e.Enabled = false
	e.Parent = box
	return {
		enabled = false,
		center = c,
		set = function(on)
			e.Enabled = on
		end,
	}
end

local function build()
	local plan = ShaftPlan.build(VenueLayout.get(Config.Venue.Layout))
	local f = Instance.new("Folder")
	f.Name = "LightShafts"
	f.Parent = workspace
	for i, spec in plan.beams do
		if i <= cfg.BeamBudget then
			table.insert(items, makeBeam(f, spec))
		end
	end
	for i, spec in plan.emitters do
		if i <= cfg.EmitterBudget then
			table.insert(items, makeDust(f, spec))
		end
	end
end

-- One update for a camera at `cameraPosition`: switches the shafts and dust within Range on, the rest off. Returns how many
-- are on. `enabled` is false when the graphics quality is too low.
function LightShafts.step(cameraPosition: Vector3, enabled: boolean): number
	local on = 0
	for _, item in items do
		local near = enabled and (item.center - cameraPosition).Magnitude <= cfg.Range
		if near ~= item.enabled then
			item.enabled = near
			item.set(near)
		end
		if near then
			on += 1
		end
	end
	return on
end

function LightShafts.start()
	if started or not cfg.Enabled or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	build()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			local level = qualityLevel()
			LightShafts.step(camera.CFrame.Position, level == 0 or level >= cfg.MinQuality)
		end
	end)
end

return LightShafts
