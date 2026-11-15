--!nonstrict
-- Gives the local player's following pet its motion: a bob, a sway, a lean and
-- trail into the player's movement, and a hop when they jump (PetMotion). The
-- server places the pet's anchor (an Attachment on the player's root part) and
-- the pet follows it with AlignPosition and AlignOrientation. The player's
-- client owns the pet's physics, so moving the anchor here moves the pet for
-- everyone, and each client only animates its own pet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PetMotion = require(Shared:WaitForChild("PetMotion"))

local player = Players.LocalPlayer

-- The pet's own list of idle tricks (the attribute PetTricks, "Wiggle,Nod"), or
-- nil to use its style's list.
local function tricksFor(anchor: Attachment): { string }?
	local text = anchor:GetAttribute("PetTricks")
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local list = {}
	for name in string.gmatch(text, "[^,%s]+") do
		table.insert(list, name)
	end
	return list
end

local current: Attachment? = nil
local tricks: { string }? = nil
local state = nil
local wasJumping = false
local lastClashTrick = nil -- the last value of the anchor's ClashTrick attribute that was played

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local anchor = root and root:FindFirstChild("PetAnchor")
	if not anchor then
		current = nil
		return
	end
	if anchor ~= current then
		current = anchor
		state = PetMotion.newState(player.UserId)
		wasJumping = false
		tricks = tricksFor(anchor)
		lastClashTrick = nil
	end

	-- The Timing Clash asks for a trick on a showcase beat (ClashStage sets `ClashTrick` = "Name#counter"): play it once.
	local ask = anchor:GetAttribute("ClashTrick")
	if ask == nil then
		lastClashTrick = nil -- ClashStage cleared it at the end of a match: the next request always plays
	elseif type(ask) == "string" and ask ~= lastClashTrick then
		lastClashTrick = ask
		PetMotion.startTrick(state, string.match(ask, "^[^#]+") or ask)
	end

	local velocity = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local jumping = humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Jumping
	local home = anchor:GetAttribute("Home") or Config.PetMotion.Home
	local pose = PetMotion.step(state, anchor:GetAttribute("PetStyle"), dt, {
		forward = -velocity.Z,
		side = velocity.X,
		jumped = jumping and not wasJumping,
		tricks = tricks,
	})
	wasJumping = jumping
	anchor.CFrame = CFrame.new(home + Vector3.new(pose.x, pose.y, pose.z)) * CFrame.Angles(pose.pitch, pose.yaw, pose.roll)
end)
