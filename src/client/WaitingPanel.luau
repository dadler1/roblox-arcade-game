--!nonstrict
-- The waiting panel (card games-ui-overhaul, GS1-f): the kit panel low on the screen while you wait at a seat for a match to
-- start: the game's disc and name, "Waiting for a player" or "Starts in 12", seat pips (you and the seats still empty) and a
-- chunky Leave. Rectangles from the pure shared/GameLayout.waiting, drawn for three sizes and scaled to fit (GameStage). At most
-- 6 words a line; no mascot, no shop link.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local GameCopy = require(Shared.GameCopy)
local GameLayout = require(Shared.GameLayout)
local GameStage = require(script.Parent.GameStage)
local UI = require(script.Parent.UI)

local WaitingPanel = {}

-- The game type whose display name is `name` (the server's waiting message carries the name only).
local function typeOf(name: string): string?
	for gameType, gameName in Config.GameNames do
		if gameName == name then
			return gameType
		end
	end
	return nil
end

-- data: the StationState message ({ game, startsAt }). parent: a ScreenGui. Returns the panel; destroying it removes the stage.
function WaitingPanel.show(parent: GuiBase2d, data: any, onLeave: () -> ()): Frame
	local stageParts = GameStage.make(parent)
	local gameType = typeOf(data.game)
	local seats = (gameType and Config.SeatsRequired[gameType]) or 2
	-- The stage is scaled to fit the screen: Leave is grown until it is MinTap px on the glass (a tablet held upright scales it to 0.75).
	local fit = stageParts.stage:FindFirstChildOfClass("UIScale")
	local layout = GameLayout.waiting(stageParts.safe, { seats = seats, scale = if fit then fit.Scale else 1 })
	local by, rect = layout.by, layout.panel
	local identity = UI.GameColors[gameType or ""] or UI.Colors.WoodRim

	local panel = UI.cabinetPanel(stageParts.stage, "Waiting", Vector2.new(rect.w, rect.h), { trim = identity })
	for _, child in panel:GetChildren() do
		if child:IsA("UIAspectRatioConstraint") or child:IsA("UISizeConstraint") or child.Name == "Content" then
			child:Destroy()
		end
	end
	panel.AnchorPoint = Vector2.zero
	panel.Position = UDim2.fromOffset(rect.x, rect.y)
	panel.Size = UDim2.fromOffset(rect.w, rect.h)
	local function place(object: GuiObject, name: string)
		local r = by[name]
		object.Position = UDim2.fromOffset(r.x - rect.x, r.y - rect.y)
		object.Size = UDim2.fromOffset(r.w, r.h)
	end

	local bulbs = UI.bulbs(panel, { count = 9, shape = "row", spread = true, stroke = false, litColor = identity, size = Config.UIKit.BulbSize })
	place(bulbs.frame, "Bulbs")
	bulbs.frame:SetAttribute("IntendedOverlap", GameLayout.Reasons.bulbs)
	bulbs.set(9)

	local disc = UI.make(
		"Frame",
		{ Name = "GameDisc", BackgroundColor3 = UI.Colors.PanelLight, Parent = panel },
		{ UI.corner(by.GameDisc.w), UI.stroke(identity, 2) }
	)
	place(disc, "GameDisc")
	local name = UI.label({ Name = "Name", Text = data.game, MaxTextSize = 24, MinTextSize = Config.UIKit.MinText, Parent = panel })
	name.TextXAlignment = Enum.TextXAlignment.Left
	place(name, "Name")
	local status = UI.label({
		Name = "Status",
		Text = GameCopy.waiting.wait,
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		MaxTextSize = 20,
		MinTextSize = Config.UIKit.MinText,
		Parent = panel,
	})
	status.TextXAlignment = Enum.TextXAlignment.Left
	place(status, "Status")

	local leave = UI.chunkyButton(panel, {
		role = "secondary",
		text = GameCopy.waiting.leave,
		size = UDim2.fromOffset(by.Leave.w, by.Leave.h),
		maxTextSize = GameLayout.C.Waiting.leaveText, -- one line, not the button's full height (LB2)
		onClick = onLeave,
	})
	leave.TextWrapped = false
	leave.Name = "Leave"
	place(leave, "Leave")
	if fit then
		fit:GetPropertyChangedSignal("Scale"):Connect(function() -- the screen turned or resized
			local r = GameLayout.waiting(stageParts.safe, { seats = seats, scale = fit.Scale }).by.Leave
			leave.Size = UDim2.fromOffset(r.w, r.h)
			leave.Position = UDim2.fromOffset(r.x - rect.x, r.y - rect.y)
		end)
	end

	-- Seat pips: you (lit) and the seats still empty (dark): the count a match needs.
	for i = 1, seats do
		local seat = by["Seat" .. i]
		if seat then
			local pip = UI.make(
				"Frame",
				{ Name = "Seat" .. i, BackgroundColor3 = if i == 1 then identity else UI.Colors.Ink, Parent = panel },
				{ UI.corner(seat.w), UI.stroke(if i == 1 then identity else UI.Colors.Muted, 2) }
			)
			place(pip, "Seat" .. i)
		end
	end

	-- A co-op game that can start alone (R-0073, C7): the soft practice line sits just above the panel, no loss words.
	if type(data.practiceLine) == "string" then
		local line = UI.label({
			Name = "PracticeLine",
			Text = data.practiceLine,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = 18,
			MinTextSize = Config.UIKit.MinText,
			Parent = stageParts.stage,
		})
		line.AnchorPoint = Vector2.zero
		line.Position = UDim2.fromOffset(rect.x, rect.y - 30)
		line.Size = UDim2.fromOffset(rect.w, 26)
	end

	-- Lobby games start after a join countdown.
	if data.startsAt then
		task.spawn(function()
			while status:IsDescendantOf(game) do
				local left = math.max(0, math.ceil(data.startsAt - workspace:GetServerTimeNow()))
				status.Text = ("%s %d"):format(GameCopy.waiting.starts, left)
				task.wait(0.2)
			end
		end)
	end
	panel.Destroying:Connect(function()
		stageParts.destroy()
	end)
	return panel
end

return WaitingPanel
