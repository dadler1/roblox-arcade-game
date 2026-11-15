--!nonstrict
-- Hold Shift to sprint. Touch screens get a Sprint button that toggles it.
-- Sprinting is off while seated or at a game.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Palette = require(game.ReplicatedStorage.Shared.VenuePalette)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local ACTION = "Sprint"

local Sprint = {}

local held = false -- Shift held, or the touch toggle on
-- Whether the action is bound right now. ContextActionService warns ("could not find the function passed in") when
-- GetButton, SetTitle or SetPosition name an action that is not bound, so every such call checks this first.
local bound = false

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
	-- A walk perk (server-decided: PerkService) adds a little speed in the hub only.
	local perk = player:GetAttribute("PerkWalk")
	local multiplier = if type(perk) == "number" and perk >= 1 then perk else 1
	-- Wading through the ball pit (client/BallPit sets PitWade, a fraction under 1) slows sprint and perk alike.
	local wade = player:GetAttribute("PitWade")
	local wadeMultiplier = if type(wade) == "number" and wade > 0 and wade < 1 then wade else 1
	h.WalkSpeed = (if held and allowed then Config.Movement.SprintSpeed else Config.Movement.WalkSpeed) * multiplier * wadeMultiplier
	local button = if bound then ContextActionService:GetButton(ACTION) else nil
	if button then
		button.ImageColor3 = if held then Palette.Gold else UI.Colors.White
	end
end

-- Puts the Sprint touch button above the jump button. The button's position is
-- relative to the touch frame, so it is worked out from where both are now.
local function place()
	local playerGui = player:WaitForChild("PlayerGui")
	local jump, frame, button
	for _ = 1, 40 do
		if not bound then
			return -- unbound while waiting (a mog took the action away): nothing to place
		end
		local touch = playerGui:FindFirstChild("TouchGui")
		local controls = touch and touch:FindFirstChild("TouchControlFrame")
		local context = playerGui:FindFirstChild("ContextActionGui")
		jump = controls and controls:FindFirstChild("JumpButton")
		frame = context and context:FindFirstChild("ContextButtonFrame")
		button = if bound then ContextActionService:GetButton(ACTION) else nil
		if jump and frame and button and button.AbsoluteSize.X > 0 then
			break
		end
		task.wait(0.25)
	end
	if not (jump and frame and button) then
		return
	end
	local offset = jump.AbsolutePosition - frame.AbsolutePosition
	local x = offset.X + (jump.AbsoluteSize.X - button.AbsoluteSize.X) / 2
	local y = offset.Y - button.AbsoluteSize.Y - Config.Movement.SprintButtonGap
	if bound then
		ContextActionService:SetPosition(ACTION, UDim2.fromOffset(x, y))
	end
end

-- One placement at a time, a frame after the trigger so the touch controls
-- have laid out. A new trigger replaces a pending or waiting one.
local placing: thread? = nil
local function schedulePlace()
	if placing then
		task.cancel(placing)
	end
	placing = task.spawn(function()
		task.wait()
		place()
		placing = nil
	end)
end

-- Binds the action (and, on touch, puts its button above the jump button).
local function bind()
	bound = true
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
	if UserInputService.TouchEnabled then
		schedulePlace()
	end
end

-- Takes the Sprint action (and its touch button) away while a mog's cutscene has the controls locked, and
-- gives it back afterwards.
function Sprint.setSuspended(suspended: boolean)
	if suspended then
		held = false
		if placing then
			task.cancel(placing)
			placing = nil
		end
		if bound then
			bound = false
			ContextActionService:UnbindAction(ACTION)
		end
		apply()
	elseif not bound then
		bind()
	end
end

function Sprint.start()
	bind()
	-- The touch button sits right above the jump button, wherever the touch
	-- controls end up on this screen (portrait, landscape, tablet).
	if UserInputService.TouchEnabled then
		local camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(schedulePlace)
		end
	end

	player:GetAttributeChangedSignal("InGame"):Connect(apply)
	player:GetAttributeChangedSignal("PerkWalk"):Connect(apply)
	player:GetAttributeChangedSignal("PitWade"):Connect(apply)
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
