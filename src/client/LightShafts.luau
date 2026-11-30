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
local GateClock = require(Shared.GateClock)
local ShaftPlan = require(Shared.ShaftPlan)
local VenueLayout = require(Shared.VenueLayout)
local VenuePalette = require(Shared.VenuePalette)

local LightShafts = {}

local cfg = Config.LightShafts

type Item = { level: number, set: (number) -> (), center: Vector3, distance: (Vector3) -> number }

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

-- The beam's Transparency at a fade level (0 to 1): the shaft's own gradient (bright near the ceiling, fading toward the
-- floor), thinned by `level`. Flat colour, no texture: the engine's puff texture rendered as nothing in the playtest.
local function gradient(base: number, level: number): NumberSequence
	local function t(v: number): number
		return 1 - (1 - v) * level
	end
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, t(base + 0.04)),
		NumberSequenceKeypoint.new(0.25, t(base - 0.1)),
		NumberSequenceKeypoint.new(0.7, t(base - 0.02)),
		NumberSequenceKeypoint.new(1, 1),
	})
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
	beam.Segments = cfg.Segments
	beam.LightEmission = 1 -- additive: it only ever brightens what is behind it
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(color(spec.color))
	beam.Transparency = gradient(spec.transparency, 1)
	beam.Enabled = false
	beam.Parent = a0
	return {
		level = 0,
		center = (top + bottom) / 2,
		distance = function(camera)
			return ShaftPlan.axisDistance(camera, top, bottom)
		end,
		set = function(level)
			beam.Enabled = level > 0
			if level > 0 then
				beam.Transparency = gradient(spec.transparency, level)
			end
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
		level = 0,
		center = c,
		distance = function(camera) -- 0 inside the dust box; never inside the near fade (dust belongs at the lens too)
			local d = camera - c
			local half = Vector3.new(spec.size.x, spec.size.y, spec.size.z) / 2
			local out = Vector3.new(math.max(math.abs(d.X) - half.X, 0), math.max(math.abs(d.Y) - half.Y, 0), math.max(math.abs(d.Z) - half.Z, 0))
			return math.max(cfg.NearFadeEnd, out.Magnitude)
		end,
		set = function(level)
			e.Enabled = level > 0 and not GateClock.frozen() -- dust is random, so gate mode shows none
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

-- One update for a camera at `cameraPosition`: shows each shaft at the level its distance gives (nothing too near or beyond
-- Range), the dust on within Range. Returns how many are showing. `enabled` is false when the graphics quality is too low.
function LightShafts.step(cameraPosition: Vector3, enabled: boolean): number
	local on = 0
	for _, item in items do
		local level = if enabled then ShaftPlan.level(item.distance(cameraPosition), cfg) else 0
		if level ~= item.level then
			item.level = level
			item.set(level)
		end
		if level > 0 then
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
