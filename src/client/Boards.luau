--!nonstrict
-- The high-score boards over each score cabinet: three chunky tabs (You,
-- Today, All-time) and the top rows. The server sends the Today and
-- All-time lists (BoardData); "You" comes from the profile. A board hangs above
-- the cabinet's marquee, or on the part named by the station's `BoardAnchor`
-- attribute, so a rebuilt cabinet shell can keep it. Scores pay no tickets.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local BestScores = require(Shared.BestScores)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Boards = {}

local CANVAS = Vector2.new(520, 520) -- pixels on the board's face
local BOARD_SIZE = Vector3.new(6.4, 6.4, 0.2) -- studs
local TABS = { { id = "you", text = "You" }, { id = "today", text = "Today" }, { id = "all", text = "All-time" } }
local ROW_HEIGHT = 62

local data: { [string]: any } = {} -- game -> { today = rows, allTime = rows }
local boards: { [Model]: { game: string, render: () -> (), rotate: () -> (), gui: SurfaceGui } } = {}
local lastBests = ""

-- Redraws the boards of one game (or all of them).
local function renderAll(game: string?)
	for _, board in boards do
		if not game or board.game == game then
			board.render()
		end
	end
end

local function remove(model: Model)
	local board = boards[model]
	if board then
		boards[model] = nil
		board.gui:Destroy()
	end
end

local function build(model: Model)
	local gameType = model:GetAttribute("GameType")
	if type(gameType) ~= "string" or not table.find(Config.BestScores.Games, gameType) or boards[model] then
		return
	end
	local anchorName: string = tostring(model:GetAttribute("BoardAnchor") or "Marquee")
	local anchor = model:WaitForChild(anchorName, 10)
	if not anchor or not anchor:IsA("BasePart") or boards[model] then
		return
	end
	-- A thin client-only panel above the anchor, facing the way the cabinet faces.
	local part = UI.make("Part", {
		Name = "ScoreBoard",
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		Color = UI.Colors.PanelLight,
		Size = BOARD_SIZE,
		CFrame = anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2 + 0.3 + BOARD_SIZE.Y / 2, 0),
		Parent = model,
	})
	local gui = UI.make("SurfaceGui", {
		Name = "Board_" .. model.Name,
		Adornee = part,
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = CANVAS,
		LightInfluence = 0,
		MaxDistance = 80,
		ResetOnSpawn = false,
		ClipsDescendants = true,
		Parent = playerGui,
	})
	local accent = UI.GameColors[gameType] or UI.Colors.Accent
	local root = UI.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.PanelLight, Parent = gui },
		{ UI.stroke(accent, 6), UI.padding(14) }
	)
	UI.label({
		Size = UDim2.new(1, 0, 0, 56),
		Text = Config.GameNames[gameType]:upper(),
		TextColor3 = accent,
		MaxTextSize = 52,
		Parent = root,
	})
	local tabRow = UI.make("Frame", { Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = root }, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	local body = UI.make("Frame", { Position = UDim2.fromOffset(0, 134), Size = UDim2.new(1, 0, 1, -134), BackgroundTransparency = 1, Parent = root })

	local tab = "today"
	local clickedAt = -math.huge
	local tabButtons = {}
	local render

	local function message(text: string, size: number?)
		UI.label({
			Size = UDim2.fromScale(1, 0.5),
			Position = UDim2.fromScale(0, 0.15),
			Text = text,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = size or 44,
			TextWrapped = true,
			Parent = body,
		})
	end

	render = function()
		for _, child in body:GetChildren() do
			child:Destroy()
		end
		for _, entry in TABS do
			local button = tabButtons[entry.id]
			if button then
				local active = entry.id == tab
				button.BackgroundColor3 = if active then UI.Colors.Primary else UI.Colors.PanelLight
				button.TextColor3 = if active then UI.Colors.OnPrimary else UI.Colors.Text
			end
		end
		if tab == "you" then
			local best = State.profile.bests and State.profile.bests[gameType]
			if type(best) == "number" and best > 0 then
				UI.label({
					Size = UDim2.new(1, 0, 0, 52),
					Position = UDim2.fromOffset(0, 20),
					Text = "Your best",
					TextColor3 = UI.Colors.Muted,
					MaxTextSize = 40,
					Parent = body,
				})
				UI.label({
					Size = UDim2.new(1, 0, 0, 130),
					Position = UDim2.fromOffset(0, 76),
					Text = BestScores.format(best),
					TextColor3 = accent,
					MaxTextSize = 96,
					Parent = body,
				})
				UI.label({
					Size = UDim2.new(1, 0, 0, 44),
					Position = UDim2.fromOffset(0, 214),
					Text = Config.BestScores.Units[gameType] or "points",
					TextColor3 = UI.Colors.Muted,
					MaxTextSize = 36,
					Parent = body,
				})
			else
				message("Play to set your best!")
			end
			return
		end
		local rows = data[gameType] and data[gameType][if tab == "today" then "today" else "allTime"] or {}
		if #rows == 0 then
			message("Be the first!", 52)
			return
		end
		local list = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }, {
			UI.make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		})
		for i, row in rows do
			if i > Config.BestScores.BoardRows then
				break
			end
			local line = UI.make("Frame", { Size = UDim2.new(1, 0, 0, ROW_HEIGHT), BackgroundTransparency = 1, LayoutOrder = i, Parent = list })
			local function cell(text: string, position: UDim2, size: UDim2, align: Enum.TextXAlignment, color: Color3?)
				UI.label({
					Position = position,
					Size = size,
					Text = text,
					TextColor3 = color or UI.Colors.Text,
					TextScaled = false,
					TextSize = 40,
					TextXAlignment = align,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = line,
				})
			end
			cell(tostring(i), UDim2.fromOffset(0, 0), UDim2.fromOffset(56, ROW_HEIGHT), Enum.TextXAlignment.Left, accent)
			cell(row.name, UDim2.fromOffset(60, 0), UDim2.new(1, -250, 1, 0), Enum.TextXAlignment.Left)
			cell(BestScores.format(row.score), UDim2.new(1, -184, 0, 0), UDim2.fromOffset(184, ROW_HEIGHT), Enum.TextXAlignment.Right, UI.Colors.White)
		end
	end

	for order, entry in TABS do
		tabButtons[entry.id] = UI.chunkyButton(tabRow, {
			role = "secondary",
			text = entry.text,
			size = UDim2.new(1 / 3, -6, 1, 0),
			maxTextSize = 32,
			onClick = function()
				tab = entry.id
				clickedAt = os.clock()
				render()
			end,
		})
		tabButtons[entry.id].LayoutOrder = order
	end

	-- From a distance the tabs are hard to tap, so a board nobody has touched
	-- flips between Today and All-time by itself.
	local function rotate()
		if os.clock() - clickedAt > Config.BestScores.IdleSeconds then
			tab = if tab == "today" then "all" else "today"
			render()
		end
	end

	boards[model] = { game = gameType, render = render, rotate = rotate, gui = gui }
	render()
	model.Destroying:Connect(function()
		remove(model)
	end)
end

function Boards.start()
	Net.event("BoardData").OnClientEvent:Connect(function(payload)
		-- Redraw only the games whose lists changed.
		for _, game in Config.BestScores.Games do
			local before = HttpService:JSONEncode(data[game] or {})
			data[game] = payload[game]
			if HttpService:JSONEncode(data[game] or {}) ~= before then
				renderAll(game)
			end
		end
	end)
	-- "You" shows the profile's bests; redraw only when one changes.
	State.changed:Connect(function()
		local parts = {}
		for _, game in Config.BestScores.Games do
			table.insert(parts, tostring(State.profile.bests and State.profile.bests[game]))
		end
		local key = table.concat(parts, ",")
		if key ~= lastBests then
			lastBests = key
			renderAll()
		end
	end)
	for _, model in CollectionService:GetTagged("GameStation") do
		task.spawn(build, model)
	end
	CollectionService:GetInstanceAddedSignal("GameStation"):Connect(function(model)
		task.spawn(build, model)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.BestScores.RotateSeconds)
			for _, board in boards do
				board.rotate()
			end
		end
	end)
	-- A cabinet streamed out or removed takes its board with it.
	CollectionService:GetInstanceRemovedSignal("GameStation"):Connect(remove)
end

return Boards
