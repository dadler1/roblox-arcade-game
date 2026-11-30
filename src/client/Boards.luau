--!nonstrict
-- The high-score boards over each score cabinet: three chunky tabs (You,
-- Today, All-time) and the top rows. The server sends the Today and
-- All-time lists (BoardData); "You" comes from the profile. A board hangs above
-- the cabinet: on the part named by the station's `BoardAnchor` attribute, else
-- on its marquee part (Basket Toss keeps one), else above the top of its Shell
-- (the dressed cabinets lose their marquee part, which is why only Basket Toss
-- showed a board). Boards exist only near the camera: the nearest
-- Config.Scoreboards.MaxStationBoards cabinets within Range (ScoreboardPlan.pick),
-- made and removed by one throttled loop, and none at graphics quality 3 or
-- below. Scores pay no tickets. Tracked in docs/cards/scoreboards-all.md.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local BestScores = require(Shared.BestScores)
local Config = require(Shared.Config)
local GateClock = require(Shared.GateClock)
local Net = require(Shared.Net)
local ScoreboardPlan = require(Shared.ScoreboardPlan)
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
local boards: { [Model]: { game: string, render: () -> (), rotate: () -> (), gui: SurfaceGui, part: Part } } = {}
local lastBests = ""
local candidates: { [Model]: boolean } = {} -- every score cabinet that is streamed in; a board exists for the nearest few

-- Redraws the boards of one game (or all of them).
local function renderAll(game: string?)
	for _, board in boards do
		if not game or board.game == game then
			board.render()
		end
	end
end

local function remove(model: Model)
	candidates[model] = nil
	local board = boards[model]
	if board then
		boards[model] = nil
		board.gui:Destroy()
		board.part:Destroy()
	end
end

-- Where a cabinet's board hangs: a CFrame facing the way the cabinet faces, or nil when the cabinet has nothing to hang
-- it on yet (its shell has not streamed in).
local function anchorFor(model: Model): CFrame?
	local named = model:GetAttribute("BoardAnchor")
	local anchor = if type(named) == "string" then model:FindFirstChild(named) else model:FindFirstChild("Marquee")
	if anchor and anchor:IsA("BasePart") then
		return anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2 + 0.3 + BOARD_SIZE.Y / 2, 0)
	end
	-- A dressed cabinet: above the top of its shell, turned like its Body (+Z is the front).
	local body = model:FindFirstChild("Body")
	local shell = model:FindFirstChild("Shell")
	if body and body:IsA("BasePart") and shell and shell:IsA("Model") then
		local box, size = shell:GetBoundingBox()
		local top = box.Position.Y + size.Y / 2
		return CFrame.new(body.Position.X, top + 0.6 + BOARD_SIZE.Y / 2, body.Position.Z) * body.CFrame.Rotation
	end
	return nil
end

local function build(model: Model)
	local gameType = model:GetAttribute("GameType")
	if type(gameType) ~= "string" or not table.find(Config.BestScores.Games, gameType) or boards[model] then
		return
	end
	local at = anchorFor(model)
	if not at then
		return
	end
	-- A thin client-only panel above the cabinet, facing the way it faces.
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
		CFrame = at,
		Parent = model,
	})
	local gui = UI.make("SurfaceGui", {
		Name = "Board_" .. model.Name,
		Adornee = part,
		Face = Enum.NormalId.Back,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = CANVAS,
		LightInfluence = 0,
		MaxDistance = Config.Scoreboards.Range + 15,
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
		if GateClock.frozen() then -- a capture: every board shows Today
			if tab ~= "today" then
				tab = "today"
				render()
			end
			return
		end
		if os.clock() - clickedAt > Config.BestScores.IdleSeconds then
			tab = if tab == "today" then "all" else "today"
			render()
		end
	end

	boards[model] = { game = gameType, render = render, rotate = rotate, gui = gui, part = part }
	render()
end

function Boards.start()
	require(script.Parent.TableBoards).start() -- the live match boards over the air hockey tables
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
	local function track(model: Instance)
		local gameType = model:GetAttribute("GameType")
		if model:IsA("Model") and type(gameType) == "string" and table.find(Config.BestScores.Games, gameType) then
			candidates[model] = true
		end
	end
	for _, model in CollectionService:GetTagged("GameStation") do
		track(model)
	end
	CollectionService:GetInstanceAddedSignal("GameStation"):Connect(track)
	-- A cabinet streamed out or removed takes its board with it.
	CollectionService:GetInstanceRemovedSignal("GameStation"):Connect(remove)

	-- One loop, a couple of times a second: the nearest few cabinets get a board and the rest lose theirs; an untouched
	-- board flips between Today and All-time now and then.
	local cfg = Config.Scoreboards
	local elapsed, sinceRotate = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) then
			return
		end
		sinceRotate += elapsed
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local level = 0
		pcall(function()
			level = settings().Rendering.QualityLevel.Value
		end)
		Boards.step(camera.CFrame.Position, ScoreboardPlan.enabled(level, cfg.MinQuality))
		if GateClock.frozen() or sinceRotate >= Config.BestScores.RotateSeconds then
			sinceRotate = 0
			for _, board in boards do
				board.rotate()
			end
		end
	end)
end

-- One update for a camera at `cameraPosition`: builds the boards of the nearest cabinets in range and removes the others'.
-- `enabled` is false at a low graphics quality (every board goes). Returns how many boards exist.
function Boards.step(cameraPosition: Vector3, enabled: boolean): number
	local cfg = Config.Scoreboards
	local items, live = {}, {}
	if enabled then
		for model in candidates do
			-- (a cabinet whose shell has not streamed in has nothing to hang a board on: it must not take a slot)
			if boards[model] or anchorFor(model) then
				local position = model:GetPivot().Position
				table.insert(items, { key = model, x = position.X, y = position.Y, z = position.Z })
			end
		end
		for model in boards do
			live[model] = true
		end
	end
	local keep = {}
	for _, model in ScoreboardPlan.pick(items, cameraPosition.X, cameraPosition.Y, cameraPosition.Z, cfg.Range, cfg.MaxStationBoards, live) do
		keep[model] = true
	end
	for model in boards do
		if not keep[model] then
			local board = boards[model]
			boards[model] = nil
			board.gui:Destroy()
			board.part:Destroy()
		end
	end
	local count = 0
	for model in keep do
		if not boards[model] then
			build(model)
		end
		if boards[model] then
			count += 1
		end
	end
	return count
end

return Boards
