--!nonstrict
-- Chases the marquee bulbs of the Arcade's hanging signs (docs/arcade-redesign.md, stage VR4 follow-up) on this
-- client only. The bulbs are static anchored Neon parts the server built into each sign's Model
-- (server/ArcadeDress), a Model with the Config.ArcadeSigns.Tag tag and a BulbIdx attribute on each bulb; this
-- module finds the signs by that tag, so it works when the staged venue moves at the cutover (VenueV2.cutover adds
-- the tag then, from the Model's CutoverTag attribute; until then nothing has it and the module is inert). It writes
-- only local Colors, so nothing replicates and no server traffic is added.
--
--  * One shared loop at Config.ArcadeSigns.UpdateHz (10) or less, not one per sign.
--  * Only signs within Config.ArcadeSigns.Range (80) studs of the camera chase; the rest show steady bulbs.
--  * Nothing animates at graphics quality level 3 or below (Automatic counts as high).
-- The maths is in Shared/SignMotion (pure, tested by Lune).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local GateClock = require(game.ReplicatedStorage.Shared.GateClock)
local SignMotion = require(game.ReplicatedStorage.Shared.SignMotion)

local ArcadeSigns = {}

local cfg = Config.ArcadeSigns

local signs: { [Instance]: any } = {}
local started = false

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function register(model: Instance)
	if signs[model] or not model:IsA("Model") then
		return
	end
	local bulbs = {}
	for _, d in model:GetDescendants() do
		local index = d:IsA("BasePart") and d:GetAttribute("BulbIdx")
		if index then
			table.insert(bulbs, { part = d, index = index, on = d.Color, off = SignMotion.dimmed(d.Color, cfg) })
		end
	end
	signs[model] = { center = model:GetPivot().Position, bulbs = bulbs, last = nil }
end

function ArcadeSigns.step(now: number, cameraPosition: Vector3)
	local list = {}
	for _, sign in signs do
		table.insert(list, sign)
	end
	return SignMotion.stepSigns(list, now, cameraPosition, cfg, SignMotion.animates(qualityLevel(), cfg))
end

function ArcadeSigns.start()
	if started then
		return
	end
	started = true
	for _, model in CollectionService:GetTagged(cfg.Tag) do
		register(model)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(register)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(function(model)
		signs[model] = nil -- streamed out
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < SignMotion.interval(cfg) or next(signs) == nil then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			ArcadeSigns.step(GateClock.now(), camera.CFrame.Position)
		end
	end)
end

return ArcadeSigns
