-- VR7: a scripted character climbs the staged Sky Climb (docs/arcade-redesign.md VR7: "the Sky Climb still climbs: the perch reached").
-- Run in the CLIENT datamodel of a playtest (execute_luau, datamodel_type "Client") with Workspace.VenueV2 built (scripts/studio/venue-v2.luau
-- with DressWestWing on). The client owns its character, so Humanoid:MoveTo and Jump move it like a player's input would. The script:
--   1. teleports the character to the start pad's south side, on the floor,
--   2. for each of the 24 steps in order: walks toward the step's centre, jumps when it is within a walking jump of the edge, and waits to land,
--   3. then walks onto the perch deck,
-- and returns ONE string: per step the time it took and whether the character ended standing on it, the totals, the humanoid's real jump numbers
-- (JumpHeight, the highest point reached in the first jump) and "PERCH REACHED" or the step it failed on. It never writes anything to the world.
-- A step counts as reached when the character's root is over the step's rectangle (2 studs of slack) and its feet are within 1.5 of the step's top.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local root = character:WaitForChild("HumanoidRootPart")
local venue = workspace:WaitForChild("VenueV2")
local off = venue:GetAttribute("OffsetX") or 1000
local dress = venue.SkyClimb.SkyClimbDress

local steps = {}
local pad, perch
for _, d in dress:GetDescendants() do
	if d:IsA("BasePart") then
		local n = d:GetAttribute("Step")
		if n then
			steps[n] = d
		elseif d.Name == "StartPad" then
			pad = d
		elseif d.Name == "Perch" then
			perch = d
		end
	end
end
assert(#steps == 24 and pad and perch, "the climb is not built")

local function topOf(p: BasePart): number
	return p.Position.Y + (if p.Shape == Enum.PartType.Cylinder then p.Size.X else p.Size.Y) / 2
end
local function footY(): number
	return root.Position.Y - (humanoid.HipHeight + root.Size.Y / 2)
end
local function overRect(p: BasePart, slack: number): boolean
	local rel = p.CFrame:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= p.Size.X / 2 + slack and math.abs(rel.Z) <= p.Size.Z / 2 + slack
end

-- (humanoid.Jump = true is overwritten each frame by the control scripts; ChangeState(Jumping) is not)
local function jump()
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end
local out = {}
humanoid.WalkSpeed = 16 -- the Config walk speed: no sprint
local jumpPower = humanoid.UseJumpPower
table.insert(
	out,
	("humanoid: JumpHeight %.2f, UseJumpPower %s, JumpPower %.0f, HipHeight %.2f, WalkSpeed %.0f, Gravity %.1f"):format(
		humanoid.JumpHeight,
		tostring(jumpPower),
		humanoid.JumpPower,
		humanoid.HipHeight,
		humanoid.WalkSpeed,
		workspace.Gravity
	)
)

-- 1. onto the floor south of the pad
local start = pad.Position + Vector3.new(0, 0, 9)
character:PivotTo(CFrame.new(start.X, 6, start.Z))
task.wait(1.5)

local function waitGrounded(timeout: number): boolean
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			return true
		end
		RunService.Heartbeat:Wait()
	end
	return false
end

-- walks to the pad first
humanoid:MoveTo(Vector3.new(pad.Position.X, pad.Position.Y, pad.Position.Z))
do
	local t0 = os.clock()
	while os.clock() - t0 < 6 and not overRect(pad, 0) do
		RunService.Heartbeat:Wait()
	end
end
table.insert(out, ("on the start pad: %s (foot y %.2f)"):format(tostring(overRect(pad, 0.5)), footY()))

local maxHeight = 0
local failedAt = nil
local t0all = os.clock()
for i, step in steps do
	local t0 = os.clock()
	local target = step.Position + Vector3.new(0, 1, 0)
	local reached = false
	local jumped = false
	local peak = footY()
	while os.clock() - t0 < 5 do
		humanoid:MoveTo(target)
		local flat = Vector3.new(root.Position.X - step.Position.X, 0, root.Position.Z - step.Position.Z).Magnitude
		-- jump when the character stands on the previous surface and the next step is within a walking jump of its edge
		if not jumped and humanoid.FloorMaterial ~= Enum.Material.Air and flat < 9 then
			jump()
			jumped = true
		end
		peak = math.max(peak, footY())
		if humanoid.FloorMaterial ~= Enum.Material.Air and overRect(step, 0.5) and math.abs(footY() - topOf(step)) < 1.5 then
			reached = true
			break
		end
		RunService.Heartbeat:Wait()
	end
	maxHeight = math.max(maxHeight, peak)
	table.insert(
		out,
		("step %2d top %4.1f: %s in %.2f s (peak foot y %.1f)"):format(i, topOf(step), if reached then "reached" else "FAILED", os.clock() - t0, peak)
	)
	if not reached then
		failedAt = i
		break
	end
	task.wait(0.15)
end

local perchReached = false
if not failedAt then
	-- the perch: walk to a point on the deck on the side the last step is on
	local last = steps[24]
	local dir = (Vector3.new(last.Position.X - perch.Position.X, 0, last.Position.Z - perch.Position.Z)).Unit
	local target = Vector3.new(perch.Position.X, topOf(perch) + 1, perch.Position.Z) + dir * 5
	local tp = os.clock()
	local jumped = false
	while os.clock() - tp < 5 do
		humanoid:MoveTo(target)
		if not jumped and humanoid.FloorMaterial ~= Enum.Material.Air then
			jump()
			jumped = true
		end
		local flat = Vector3.new(root.Position.X - perch.Position.X, 0, root.Position.Z - perch.Position.Z).Magnitude
		-- on the deck itself: well inside its radius (the last step's edge touches the circle) and the feet within 0.7 of the deck's top
		if humanoid.FloorMaterial ~= Enum.Material.Air and flat <= perch.Size.Y / 2 - 2 and math.abs(footY() - topOf(perch)) < 0.7 then
			perchReached = true
			break
		end
		RunService.Heartbeat:Wait()
	end
	table.insert(
		out,
		("perch deck: %s (foot y %.2f of %.2f, %.2f s)"):format(if perchReached then "reached" else "FAILED", footY(), topOf(perch), os.clock() - tp)
	)
end
table.insert(
	out,
	("%s: 24 steps in %.1f s, highest foot y %.1f"):format(
		if perchReached then "PERCH REACHED" elseif failedAt then "FAILED at step " .. failedAt else "perch not reached",
		os.clock() - t0all,
		maxHeight
	)
)
return table.concat(out, "\n")
