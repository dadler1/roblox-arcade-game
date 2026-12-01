--!nonstrict
-- Animates the Mog Arena's crowd (docs/arcade-redesign.md, stage VR3) on this client only. The fans are
-- static anchored MeshParts the server built into the arena (server/ArenaDress.dressCrowd), held in a
-- Model with the Config.ArenaCrowd.Tag tag; this module finds them by that tag, so it keeps working
-- when the staged arena is renamed and moved at the cutover (VenueV2.cutover adds the tag then, from the
-- Model's CutoverTag attribute, and until then there is nothing to find, so the module is inert). It
-- writes only local CFrames and Sizes, so nothing replicates.
--
--  * One shared loop at Config.ArenaCrowd.UpdateHz (10) or less, not one per fan.
--  * Only fans within Config.ArenaCrowd.Range (80) studs of the camera move; the rest stay at rest.
--  * Nothing animates at graphics quality level 3 or below (Automatic counts as high).
--  * A cheer (a jump with arms stretching up) runs through the stands as a wave when the mog sends
--    MogShow (spectators in range) or MogState (the contestants): `start`, `reveal` and `over`. These
--    are the messages the cutscene already receives, so no new server traffic is added.
-- The maths is in Shared/CrowdMotion (pure, tested by Lune).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local CrowdMotion = require(game.ReplicatedStorage.Shared.CrowdMotion)
local GateClock = require(game.ReplicatedStorage.Shared.GateClock)
local Net = require(game.ReplicatedStorage.Shared.Net)

local ArenaCrowd = {}

local cfg = Config.ArenaCrowd

type Member = { part: BasePart, base: CFrame, size: Vector3, color: Color3, phase: number, wave: number, moving: boolean }

local members: { [BasePart]: Member } = {}
local cheers: { { startAt: number, seconds: number, strength: number } } = {}
local started = false
local glow: { color: Color3, startAt: number, seconds: number }? = nil -- the glowsticks' colour after a Timing Clash round win
local glowing = false

local function register(inst: Instance)
	if inst:IsA("BasePart") and not members[inst] then
		members[inst] = {
			part = inst,
			base = inst.CFrame,
			size = inst.Size,
			color = inst.Color,
			phase = inst:GetAttribute("Phase") or 0,
			wave = inst:GetAttribute("Wave") or 0,
			moving = false,
		}
	end
end

local function unregister(inst: Instance)
	if inst:IsA("BasePart") then
		members[inst] = nil
	end
end

local function watch(container: Instance)
	for _, child in container:GetChildren() do
		register(child)
	end
	container.ChildAdded:Connect(register) -- streaming brings fans in and out
	container.ChildRemoved:Connect(unregister)
end

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function cheer(kind: string?)
	local c = CrowdMotion.cheerFor(kind)
	if c then
		table.insert(cheers, { startAt = time(), seconds = c.seconds, strength = c.strength })
	end
end

-- A Timing Clash round win in a tournament match on the stage (R-0043 P7, ClashFx.crowdFor): the crowd reacts by the winner's variety
-- (a clap, a cheer, a roar) and the fans take the colour of the winner's highest worn rarity for the cheer (the glowsticks). Local only.
function ArenaCrowd.react(reaction: { cheer: string, color: Color3 })
	cheer(reaction.cheer)
	local c = CrowdMotion.cheerFor(reaction.cheer)
	if c then
		glow = { color = reaction.color, startAt = time(), seconds = c.seconds + cfg.WaveSeconds }
	end
end

local GLOW_STEP = 1 / 15
local lastGlowWrite = -math.huge

-- Blends the fans toward the glow colour while it lasts (fading out), then puts every colour back.
local function applyGlow(now: number)
	if glow and now > glow.startAt + glow.seconds then
		glow = nil
	end
	if glow then
		-- about 15 Hz is smooth enough for a slow tint and keeps a big crowd from writing a Color every frame
		if now - lastGlowWrite >= GLOW_STEP then
			lastGlowWrite = now
			local u = (now - glow.startAt) / glow.seconds
			local k = 0.55 * math.clamp(math.min(u * 6, 1) * (1 - u), 0, 1)
			for _, m in members do
				if m.part.Parent then
					m.part.Color = m.color:Lerp(glow.color, k)
				end
			end
		end
		glowing = true
	elseif glowing then
		glowing = false
		for _, m in members do
			if m.part.Parent then
				m.part.Color = m.color
			end
		end
	end
end

-- One step at `now` for a camera at `cameraPosition`: moves the fans in range, rests the rest.
function ArenaCrowd.step(now: number, cameraPosition: Vector3)
	-- Drop finished cheers (the longest wave delay counts, so wait for it too).
	for i = #cheers, 1, -1 do
		local c = cheers[i]
		if now > c.startAt + c.seconds + cfg.WaveSeconds then
			table.remove(cheers, i)
		end
	end
	local list = {}
	for _, m in members do
		table.insert(list, m)
	end
	CrowdMotion.stepMembers(list, now, cameraPosition, cheers, cfg, CrowdMotion.animates(qualityLevel(), cfg))
end

function ArenaCrowd.start()
	if started or Config.AuraBattles.Live ~= true then -- R-0068: no stadium, no crowd
		return
	end
	started = true
	for _, container in CollectionService:GetTagged(cfg.Tag) do
		watch(container)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(watch)
	Net.event("MogShow").OnClientEvent:Connect(function(msg)
		cheer(msg.stage)
	end)
	-- The contestant's own messages cheer the crowd only in a tournament match on the stage: a casual aura battle
	-- is played in a private ring far away, where there is no crowd to hear it.
	local onStage = false
	Net.event("MogState").OnClientEvent:Connect(function(msg)
		if msg.kind == "start" then
			onStage = msg.layout == "stage"
		end
		-- a round result is left out: a contestant's own crowd reaction comes from the plan (ClashFx.crowdFor), not twice
		if onStage and msg.kind ~= "roundResult" then
			cheer(msg.kind)
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CrowdMotion.interval(cfg) or next(members) == nil then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			ArenaCrowd.step(GateClock.now(), camera.CFrame.Position)
			applyGlow(GateClock.now())
		end
	end)
end

return ArenaCrowd
