--!nonstrict
-- A "show me" pointer: a gold beam from the player's feet to a part and a
-- bobbing arrow over it, for a while. It ends on its own when the time is up,
-- when the player sits, walks up to it, or the part goes away. Used by the
-- quest panel's Show me button; FirstHint has its own copy of the same look
-- for the first-minute hint.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local Pointer = {}

local player = Players.LocalPlayer

local ARROW_HEIGHT = 4 -- studs above the part
local ARRIVE_STUDS = 6 -- close enough: the pointer is no longer needed

local beam: Beam? = nil
local startAttachment: Attachment? = nil
local endAttachment: Attachment? = nil
local arrow: BillboardGui? = nil
local connection: RBXScriptConnection? = nil

function Pointer.hide()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for _, item in { beam, startAttachment, endAttachment, arrow } do
		if item then
			item:Destroy()
		end
	end
	beam, startAttachment, endAttachment, arrow = nil, nil, nil, nil
end

-- Points at `part` for `seconds`. Returns "ok", "noCharacter" (no character yet) or "here"
-- (the player is already sitting or standing at the part, so there is nothing to show).
function Pointer.show(part: BasePart, seconds: number): string
	Pointer.hide()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and root:IsA("BasePart")) then
		return "noCharacter"
	end
	if humanoid.Sit or (root.Position - part.Position).Magnitude < ARRIVE_STUDS then
		return "here"
	end
	startAttachment = UI.make("Attachment", { Name = "PointerStart", Position = Vector3.new(0, -2.5, 0), Parent = root })
	endAttachment = UI.make("Attachment", { Name = "PointerEnd", Position = Vector3.new(0, 2, 0), Parent = part })
	beam = UI.make("Beam", {
		Name = "PointerBeam",
		Attachment0 = startAttachment,
		Attachment1 = endAttachment,
		Color = ColorSequence.new(UI.Colors.Accent),
		Width0 = Config.FirstSteps.BeamWidth,
		Width1 = Config.FirstSteps.BeamWidth,
		Transparency = NumberSequence.new(0.15),
		LightEmission = 1,
		FaceCamera = true,
		Segments = 1,
		Parent = root,
	})
	local billboard = UI.make("BillboardGui", {
		Name = "PointerArrow",
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(48, 48),
		StudsOffsetWorldSpace = Vector3.new(0, ARROW_HEIGHT, 0),
		ResetOnSpawn = false,
		Adornee = part,
		Parent = player:WaitForChild("PlayerGui"),
	}, {
		UI.label({ Size = UDim2.fromScale(1, 1), Text = "▼", TextColor3 = UI.Colors.Accent, MaxTextSize = 44 }),
	})
	arrow = billboard
	local endsAt = os.clock() + seconds
	connection = RunService.Heartbeat:Connect(function()
		local done = os.clock() > endsAt or not part:IsDescendantOf(workspace) or humanoid.Sit or humanoid.Health <= 0 or not root:IsDescendantOf(workspace)
		if not done then
			done = (root.Position - part.Position).Magnitude < ARRIVE_STUDS
		end
		if done then
			Pointer.hide()
		elseif not GuiService.ReducedMotionEnabled then
			billboard.StudsOffsetWorldSpace = Vector3.new(0, ARROW_HEIGHT + math.sin(os.clock() * 4) * Config.FirstSteps.ArrowBob, 0)
		end
	end)
	return "ok"
end

return Pointer
