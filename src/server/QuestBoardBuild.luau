--!nonstrict
-- The lobby's quest board (card X2): a plain neon notice board, tagged
-- Config.Quests.Board.Tag. Its face is blank here: every client draws that
-- player's own goals on it (client/Quests). The ProximityPrompt opens the goals
-- panel. A placeholder built from parts until the venue redesign (VR6) puts a
-- modelled board in the lobby promenade; Venue.ensure calls ensure() once.

local CollectionService = game:GetService("CollectionService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)

local QuestBoardBuild = {}

local COLORS = {
	Face = Palette[Palette.UI.Panel], -- the notice face (drawn over by each client)
	Frame = Palette[Palette.UI.PanelLight],
	Trim = Palette.Gold, -- the gold marquee strip (tickets and rewards)
}

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- Adds the board to the lobby if it isn't there. Returns it (nil when there is no lobby yet).
function QuestBoardBuild.ensure(venue: Instance): Model?
	local lobby = venue:FindFirstChild("Lobby")
	if not lobby then
		return nil
	end
	local existing = lobby:FindFirstChild("QuestBoard")
	if existing then
		return existing :: Model
	end
	local board = Config.Quests.Board
	local model = Instance.new("Model")
	model.Name = "QuestBoard"
	local at, size = board.Position, board.Size
	local faceY = board.FaceY

	-- The face looks toward +Z, into the lobby; the SurfaceGui is on its Back side.
	local face = block(model, "Face", size, CFrame.new(at.X, faceY, at.Z), COLORS.Face)
	block(model, "Frame", Vector3.new(size.X + 0.6, size.Y + 0.6, size.Z * 0.6), CFrame.new(at.X, faceY, at.Z - size.Z * 0.5), COLORS.Frame)
	block(model, "Marquee", Vector3.new(size.X + 0.6, 0.4, size.Z + 0.4), CFrame.new(at.X, faceY + size.Y / 2 + 0.5, at.Z), COLORS.Trim, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		local height = faceY - size.Y / 2
		block(model, "Post", Vector3.new(0.6, height, 0.6), CFrame.new(at.X + side * (size.X / 2 - 0.4), height / 2, at.Z - size.Z), COLORS.Frame)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "QuestPrompt"
	prompt.ObjectText = "Your goals"
	prompt.ActionText = "Open"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = board.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = face

	model.PrimaryPart = face
	CollectionService:AddTag(model, board.Tag)
	model.Parent = lobby
	return model
end

return QuestBoardBuild
