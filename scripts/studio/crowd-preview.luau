-- VR3: previews the Mog Arena crowd's animation in Studio's Edit mode (the staged arena cannot be playtested).
-- Run with execute_luau (Edit datamodel) after building the staged venue with venue-v2.luau. It runs the very
-- same function the client's ArenaCrowd runs every update (CrowdMotion.stepMembers) on the staged fans
-- (Workspace.VenueV2.Arcade.MogArena_Staged.Fans), once, for a chosen time, then you take a screenshot.
-- Set the variables first:
--   MODE    "step" poses the fans for time T; "reset" puts every fan back at rest
--   T       the time in seconds the pose is computed for
--   CHEER   nil for the idle bob, or { startAt, seconds, strength } for a cheer that began at startAt
--   CAMERA  where the camera is (fans farther than Config.ArenaCrowd.Range, 80 studs, from it stay at rest)
-- The fans' rest CFrame and size are remembered in the PreviewBase / PreviewSize attributes, so a step
-- can be repeated for any T and "reset" always works. Rebuilding the venue also resets everything.
-- The modules are cloned fresh (a plugin's `require` of the real ones is cached).

local MODE = "step"
local T = 0
local CHEER = nil -- e.g. { startAt = 0, seconds = 4.5, strength = 1 }
local CAMERA = Vector3.new(1100, 22, -6)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local fans = workspace.VenueV2.Arcade.MogArena_Staged:FindFirstChild("Fans")
if not fans then
	return "no staged fans: build the venue with venue-v2.luau first"
end

local temp = Instance.new("Folder")
temp.Parent = ServerStorage
ReplicatedStorage.Shared.CrowdMotion:Clone().Parent = temp
ReplicatedStorage.Shared.Config:Clone().Parent = temp
ReplicatedStorage.Shared.VenueLayout:Clone().Parent = temp -- Config requires it
ReplicatedStorage.Shared.VenuePalette:Clone().Parent = temp -- and the palette
local CrowdMotion = require(temp.CrowdMotion)
local cfg = require(temp.Config).ArenaCrowd
temp:Destroy()

local members, moved = {}, 0
for _, part in fans:GetChildren() do
	if part:IsA("BasePart") then
		if part:GetAttribute("PreviewBase") == nil then
			part:SetAttribute("PreviewBase", part.CFrame)
			part:SetAttribute("PreviewSize", part.Size)
		end
		table.insert(members, {
			part = part,
			base = part:GetAttribute("PreviewBase"),
			size = part:GetAttribute("PreviewSize"),
			phase = part:GetAttribute("Phase") or 0,
			wave = part:GetAttribute("Wave") or 0,
			moving = true, -- so a reset puts everyone back
		})
	end
end

if MODE == "reset" then
	CrowdMotion.stepMembers(members, 0, CAMERA, {}, cfg, false)
	return ("reset %d fans"):format(#members)
end

local cheers = if CHEER then { CHEER } else {}
CrowdMotion.stepMembers(members, T, CAMERA, cheers, cfg, true)
local highest, tallest = 0, 0
for _, m in members do
	if m.moving then
		moved += 1
		highest = math.max(highest, m.part.CFrame.Position.Y - m.base.Position.Y)
		tallest = math.max(tallest, m.part.Size.Y / m.size.Y - 1)
	end
end
return ("t=%.2f: %d of %d fans in range moved; highest lift %.2f studs, tallest stretch %.0f%%"):format(T, moved, #members, highest, tallest * 100)
