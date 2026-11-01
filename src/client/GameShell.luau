--!nonstrict
-- The panel every game is played in: player names and avatars, whose turn
-- it is, the turn timer or score line, the game area and a Forfeit button.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local CORNER_BUTTON = 96 -- width of the header Forfeit button on a short screen

local GameShell = {}
GameShell.__index = GameShell

export type Start = {
	matchId: string,
	gameType: string,
	gameName: string,
	you: number,
	names: { string },
	userIds: { number },
}

local BOARD = { Checkers = true, Mancala = true, FourInRow = true }
local ARCADE = { Snake = true, SpellVolley = true, BrickBuddies = true, BasketToss = true, RunEscape = true, MountainRacers = true }

function GameShell.new(parent: Instance, start: Start, onForfeit: () -> ())
	local self = setmetatable({}, GameShell)
	self.start = start
	self.deadline = nil :: number?
	self.turn = nil :: number?

	local arcade = ARCADE[start.gameType] == true
	local panel = UI.panel(parent, "GamePanel", Vector2.new(720, 760))
	-- A short screen (a phone held sideways) with one player: the game gets
	-- the room. The panel grows, and Forfeit moves into the header, so the
	-- footer row goes.
	local short = parent:IsA("GuiBase2d") and parent.AbsoluteSize.Y < Config.UIKit.CompactHeight
	local compact = short and (#start.names == 1 or BOARD[start.gameType] == true)
	self.compact = compact
	if compact then
		panel.Size = UDim2.fromScale(0.98, 0.98)
	elseif BOARD[start.gameType] and parent:IsA("GuiBase2d") and parent.AbsoluteSize.X < 500 then
		-- A phone in portrait: use the width, so an 8-column board keeps 44 px cells.
		panel.Size = UDim2.new(1, -8, 0.88, 0)
	end
	if arcade then
		UI.bezel(panel, start.gameType)
	elseif BOARD[start.gameType] then
		UI.tableBezel(panel)
	end
	self.panel = panel

	local header = UI.make("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = panel })
	self.header = header
	-- Two players on a short screen: the plates leave the top-right corner to Forfeit.
	if compact and #start.names == 2 then
		header.Size = UDim2.new(1, -(CORNER_BUTTON + 8), 0, 56)
	end
	self.pillRow = nil :: Frame?
	self.usesPills = false
	self.nameplates = {}
	self.plates = {}
	-- One or two players: plates at the ends with the status between them.
	-- Three or more: a row of plates, and the status moves to the footer.
	local many = #start.names > 2
	for i, name in start.names do
		local isLeft = i == 1 or many
		local plate = UI.make("Frame", {
			Size = if many then UDim2.new(1 / #start.names, -6, 1, 0) else UDim2.new(0.38, 0, 1, 0),
			Position = if many then UDim2.fromScale((i - 1) / #start.names, 0) elseif isLeft then UDim2.fromScale(0, 0) else UDim2.fromScale(0.62, 0),
			BackgroundColor3 = UI.Colors.PanelLight,
			Parent = header,
		}, { UI.corner(10) })
		local stroke = UI.stroke(UI.Colors.Accent, 3)
		stroke.Enabled = false
		stroke.Parent = plate
		local avatar = UI.make("ImageLabel", {
			Size = UDim2.new(0, 48, 0, 48),
			Position = if isLeft then UDim2.new(0, 4, 0.5, -24) else UDim2.new(1, -52, 0.5, -24),
			BackgroundTransparency = 1,
			Parent = plate,
		}, { UI.corner(24) })
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(start.userIds[i], Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			end)
			if ok then
				avatar.Image = image
			end
		end)
		UI.label({
			Size = UDim2.new(1, -62, 1, -8),
			Position = if isLeft then UDim2.new(0, 56, 0, 4) else UDim2.new(0, 6, 0, 4),
			Text = name .. (if i == start.you then " (you)" else ""),
			TextXAlignment = if isLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			MaxTextSize = 22,
			Parent = plate,
		})
		self.nameplates[i] = stroke
		self.plates[i] = plate
	end

	self.status = UI.label({
		Size = if #start.names == 1 then UDim2.new(0.6, 0, 1, 0) else UDim2.new(0.24, 0, 1, 0),
		Position = if #start.names == 1 then UDim2.fromScale(0.4, 0) else UDim2.fromScale(0.38, 0),
		Text = start.gameName,
		TextColor3 = UI.Colors.Accent,
		MaxTextSize = 24,
		Parent = header,
	})
	if many then
		self.status.Visible = false
	end

	self.body = UI.make("Frame", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, 64),
		Size = UDim2.new(1, 0, 1, if compact then -64 else -64 - 52),
		BackgroundTransparency = 1,
		Parent = panel,
	})

	local footer = UI.make("Frame", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -44), BackgroundTransparency = 1, Parent = panel })
	if many then
		self.status = UI.label({
			Size = UDim2.new(0.3, 0, 1, 0),
			Text = start.gameName,
			TextColor3 = UI.Colors.Accent,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 22,
			Parent = footer,
		})
	end
	self.footerText = UI.label({
		Position = if many then UDim2.fromScale(0.31, 0) else UDim2.fromScale(0, 0),
		Size = if many then UDim2.new(0.42, 0, 1, 0) else UDim2.new(0.7, 0, 1, 0),
		Text = "",
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = UI.BodyFont,
		MaxTextSize = 20,
		Parent = footer,
	})
	if compact then
		footer.Visible = false
		local oneAtATable = #start.names == 1
		UI.chunkyButton(if oneAtATable then header else panel, {
			role = "destructive",
			text = "Forfeit",
			anchorPoint = if oneAtATable then Vector2.new(1, 0.5) else Vector2.new(1, 0),
			size = UDim2.fromOffset(CORNER_BUTTON, Config.UIKit.MinTap),
			position = if oneAtATable then UDim2.fromScale(1, 0.5) else UDim2.new(1, 0, 0, 6),
			onClick = onForfeit,
		})
	else
		UI.chunkyButton(footer, {
			role = "destructive",
			text = "Forfeit",
			size = UDim2.new(0.26, 0, 1, 0),
			position = UDim2.fromScale(0.74, 0),
			onClick = onForfeit,
		})
	end

	self.conn = RunService.RenderStepped:Connect(function()
		self:tick()
	end)
	return self
end

-- Highlights whose turn it is and starts the countdown to `deadline`
-- (server time). Pass nil to hide both.
function GameShell:setTurn(turn: number?, deadline: number?)
	self.turn = turn
	self.deadline = deadline
	for i, stroke in self.nameplates do
		stroke.Enabled = turn == i
		stroke.Color = UI.Colors.Accent
		stroke.Thickness = 3
		-- The side not on turn dims, so whose turn it is reads without the words.
		self.plates[i].BackgroundTransparency = if turn and turn ~= i then 0.55 else 0
	end
end

-- Adds a score, lives or timer pill to the header (one-player games only;
-- returns nil otherwise). With pills the header has no room for the status
-- line, so setStatus does nothing; use setFooter for hints.
function GameShell:addPill(icon: string, value: any): { frame: Frame, set: (any) -> () }?
	if #self.start.names > 1 then
		return nil
	end
	if not self.pillRow then
		self.pillRow = UI.make("Frame", {
			Name = "Pills",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, if self.compact then -(CORNER_BUTTON + 8) else 0, 0.5, 0),
			Size = UDim2.fromScale(0.6, 1),
			BackgroundTransparency = 1,
			Parent = self.header,
		}, {
			UI.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		self.status.Visible = false
		self.usesPills = true
	end
	return UI.pill(self.pillRow, icon, value)
end

-- With pills there is no status line; the footer is the game's own hint.
function GameShell:setStatus(text: string)
	if not self.usesPills then
		self.status.Text = text
	end
end

function GameShell:setFooter(text: string)
	self.footerText.Text = text
end

function GameShell:tick()
	if self.turn and self.deadline then
		local left = math.max(0, math.ceil(self.deadline - workspace:GetServerTimeNow()))
		local mine = self.turn == self.start.you
		self.status.Text = (if mine then "Your turn" else "Their turn") .. "  " .. left .. "s"
		self.status.TextColor3 = if left <= 5 then UI.Colors.Bad elseif mine then UI.Colors.Accent else UI.Colors.Muted
		-- The active plate's glow breathes, and goes red for the last seconds.
		local stroke = self.nameplates[self.turn]
		if stroke then
			stroke.Color = if left <= 5 then UI.Colors.Bad else UI.Colors.Accent
			stroke.Thickness = if UI.reducedMotion() then 3 else 3 + (math.sin(os.clock() * 5) + 1) * 0.8
		end
	end
end

function GameShell:destroy()
	self.conn:Disconnect()
	self.panel:Destroy()
end

return GameShell
