--!nonstrict
-- Hold Shift to sprint. Touch screens get a Sprint button that toggles it.
-- Sprinting is off while seated or at a game.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local ACTION = "Sprint"

local Sprint = {}

local held = false -- Shift held, or the touch toggle on

local function humanoid(): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function apply()
	local h = humanoid()
	if not h then
		return
	end
	local allowed = not player:GetAttribute("InGame") and not h.Sit
	if not allowed then
		held = false
	end
	h.WalkSpeed = if held and allowed then Config.Movement.SprintSpeed else Config.Movement.WalkSpeed
	local button = ContextActionService:GetButton(ACTION)
	if button then
		button.ImageColor3 = if held then Color3.fromRGB(255, 210, 90) else Color3.new(1, 1, 1)
	end
end

function Sprint.start()
	ContextActionService:BindAction(ACTION, function(_, state, input)
		if input.UserInputType == Enum.UserInputType.Touch then
			-- The touch button toggles instead of needing to be held.
			if state == Enum.UserInputState.Begin then
				held = not held
				apply()
			end
		elseif state == Enum.UserInputState.Begin then
			held = true
			apply()
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			held = false
			apply()
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle(ACTION, "Sprint")
	ContextActionService:SetPosition(ACTION, UDim2.new(1, -160, 1, -70))

	player:GetAttributeChangedSignal("InGame"):Connect(apply)
	local function onCharacter(character: Model)
		held = false
		local h = character:WaitForChild("Humanoid") :: Humanoid
		h:GetPropertyChangedSignal("Sit"):Connect(apply)
		apply()
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return Sprint
