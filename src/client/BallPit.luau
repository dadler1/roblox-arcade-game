--!nonstrict
-- The Party Room's ball pit on this client (card ball-pit, R-0045). Free play: no tickets, no prompt, no remote.
--
--  * Wading (P1): inside the kerb the local R15 avatar sinks (HipHeight lowered by up to SinkDepth over the shallow band) and
--    walks at WadeSpeedMultiplier. The speed goes through the player attribute PitWade, which Sprint multiplies in. Everything
--    is put back at once when the avatar sits, joins a game, dies, respawns, jumps more than RestoreTeleportStuds in a frame or
--    the pit streams out, and within SinkTweenSeconds when it simply walks out; a script error restores too.
--
-- The decisions are Shared/BallPitPlan's (pure, tested in Lune). The model is Workspace.Venue.BallPit (tag Config.BallPit.Tag),
-- built by the server; its parts are the whole server footprint.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local BallPitPlan = require(Shared.BallPitPlan)
local Config = require(Shared.Config)
local VenueLayout = require(Shared.VenueLayout)

local BallPit = {}

local cfg = Config.BallPit
local player = Players.LocalPlayer

local started = false
local pits: { [Instance]: boolean? } = {} -- the tagged models that are in the world now
local geometry: any = nil -- BallPitPlan.geometry of the layout's pit, set in start()
local sink = 0 -- the studs the avatar is lowered by right now
local baseHip: number? = nil -- the HipHeight the avatar had before we lowered it (nil while we hold nothing)
local heldHumanoid: Humanoid? = nil
local lastPosition: Vector3? = nil

local function pitIsHere(): boolean
	return next(pits) ~= nil
end

-- Puts the avatar's height and speed back (the one place that does it).
local function restore()
	if baseHip and heldHumanoid and heldHumanoid.Parent then
		heldHumanoid.HipHeight = baseHip
	end
	baseHip = nil
	heldHumanoid = nil
	sink = 0
	if player:GetAttribute("PitWade") ~= nil then
		player:SetAttribute("PitWade", nil)
	end
end

local function wadeStep(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (pitIsHere() and humanoid and root) then
		restore()
		lastPosition = nil
		return
	end
	local position = root.Position
	local moved = if lastPosition then (position - lastPosition).Magnitude else 0
	lastPosition = position
	if heldHumanoid and heldHumanoid ~= humanoid then
		baseHip = nil -- a new character: its HipHeight is its own
		heldHumanoid = nil
		sink = 0
	end
	-- Far from the pit and holding nothing: nothing to do (the common case, one comparison a frame).
	if not baseHip and sink == 0 and not BallPitPlan.inOuter(geometry, position.X, position.Z, 2) then
		return
	end
	local wade = BallPitPlan.wade(geometry, {
		x = position.X,
		z = position.Z,
		r15 = humanoid.RigType == Enum.HumanoidRigType.R15,
		sitting = humanoid.Sit,
		inGame = player:GetAttribute("InGame") == true,
		alive = humanoid.Health > 0,
		moved = moved,
	}, cfg)
	if wade.instant then
		restore()
		return
	end
	sink = BallPitPlan.stepSink(sink, wade.sink, dt, cfg)
	if sink > 0 then
		local base = baseHip or humanoid.HipHeight
		baseHip = base
		heldHumanoid = humanoid
		humanoid.HipHeight = BallPitPlan.hipFor(base, sink, cfg)
	elseif baseHip then
		humanoid.HipHeight = baseHip
		baseHip = nil
		heldHumanoid = nil
	end
	local speed = if wade.speed < 1 then wade.speed else nil
	if player:GetAttribute("PitWade") ~= speed then
		player:SetAttribute("PitWade", speed)
	end
end

local function onPit(model: Instance)
	pits[model] = true
	model.AncestryChanged:Connect(function()
		pits[model] = if model:IsDescendantOf(workspace) then true else nil -- streamed out: the next frame restores
	end)
end

function BallPit.start()
	if started or not cfg.Enabled then
		return
	end
	local entry = VenueLayout.get(Config.Venue.Layout).ballPit
	if not entry then
		return
	end
	started = true
	geometry = BallPitPlan.geometry(entry, cfg)

	for _, model in CollectionService:GetTagged(cfg.Tag) do
		if model:IsDescendantOf(workspace) then
			onPit(model)
		end
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(function(model)
		if model:IsDescendantOf(workspace) then
			onPit(model)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(function(model)
		pits[model] = nil
	end)

	player.CharacterAdded:Connect(function()
		baseHip, heldHumanoid, sink, lastPosition = nil, nil, 0, nil
		restore()
	end)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(wadeStep, dt)
		if not ok then
			restore() -- a script error never leaves the avatar slow or sunk, and never repeats every frame
			connection:Disconnect()
			warn("[BallPit] wade failed, the pit is off for this session:", err)
		end
	end)
end

return BallPit
