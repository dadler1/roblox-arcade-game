--!nonstrict
-- The live score board over each air hockey table (Bagel Tennis, internally SpellVolley): a block hung above the table's
-- centre with the same board on all four faces, so both players and onlookers on every side read the score, the two
-- names and the state of the match (waiting, get ready, rally, game over). The server publishes the match as attributes
-- on the station model (StationService ctx.publish, SpellVolley:publish); this module only reads them, so there is no
-- remote of its own. What each face shows is Shared/ScoreboardPlan.tableView, its boxes ScoreboardPlan.tableLayout.
--
--  * The nearest Config.Scoreboards.MaxTableBoards tables within TableRange of the camera have a board (4 guis each);
--    the rest have none, and nothing exists at graphics quality 3 or below.
--  * One Heartbeat loop at Config.Scoreboards.UpdateHz makes and removes boards; the text itself is event-driven (an
--    attribute or a seat's occupant changing redraws that table at once).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MirrorPlan = require(Shared.MirrorPlan)
local ScoreboardPlan = require(Shared.ScoreboardPlan)
local VenuePalette = require(Shared.VenuePalette)

local TableBoards = {}

local GAME = "SpellVolley"

type Board = {
	part: Part,
	labels: { [string]: { TextLabel } },
	connections: { RBXScriptConnection },
	key: string,
}

local tables: { [Model]: boolean } = {} -- air hockey stations that are streamed in
local boards: { [Model]: Board } = {}

local function color(token: string): Color3
	return VenuePalette.color(token) or VenuePalette.color("Pearl")
end

local function seatedCount(model: Model): number
	local count = 0
	for _, name in { "Seat1", "Seat2" } do
		local seat = model:FindFirstChild(name)
		if seat and seat:IsA("Seat") and seat.Occupant then
			count += 1
		end
	end
	return count
end

-- Writes what the table shows onto every face; skips the work when nothing changed.
local function refresh(model: Model, board: Board)
	local attrs = {}
	for _, name in ScoreboardPlan.TableAttributes do
		attrs[name] = model:GetAttribute(name)
	end
	local view = ScoreboardPlan.tableView(attrs, seatedCount(model))
	local key = table.concat({
		view.left.name,
		view.left.score,
		view.right.name,
		view.right.score,
		view.status,
		view.tone,
		tostring(view.winner),
	}, "|")
	if key == board.key then
		return
	end
	board.key = key
	local box = ScoreboardPlan.canvas(ScoreboardPlan.TableBoard.w, ScoreboardPlan.TableBoard.h)
	local function put(name: string, text: string, token: string)
		local list: { TextLabel } = board.labels[name] or {}
		local at = ScoreboardPlan.tableLayout[name]
		for _, label in list do
			label.Text = text
			label.TextColor3 = color(token)
			label.TextSize = ScoreboardPlan.fitSize(text, at.w * box.x, at.h * box.y)
		end
	end
	put("Title", view.title, view.titleColor)
	-- The winner's score and name light up in the Sun colour; the other side stays dim.
	put("Score1", view.left.score, if view.winner == 1 then "Sun" else view.left.color)
	put("Score2", view.right.score, if view.winner == 2 then "Sun" else view.right.color)
	put("Name1", view.left.name, if view.winner == 1 then "Sun" else view.left.color)
	put("Name2", view.right.name, if view.winner == 2 then "Sun" else view.right.color)
	put("Divider", ":", "Pearl")
	put("Status", view.status, view.statusColor)
end

local function remove(model: Model)
	tables[model] = nil
	local board = boards[model]
	if board then
		boards[model] = nil
		for _, c in board.connections do
			c:Disconnect()
		end
		board.part:Destroy() -- its guis go with it
	end
end

local function build(model: Model): boolean
	local base = model:FindFirstChild("TableBase")
	if not base or not base:IsA("BasePart") then
		return false
	end
	local spec = ScoreboardPlan.TableBoard
	local floorY = base.Position.Y - base.Size.Y / 2
	-- Above the table's centre, turned like the table (its long axis is Z, a seat at each end).
	local centre = Vector3.new(base.Position.X, floorY + base.Size.Y + spec.clearance + spec.h / 2, base.Position.Z)
	local part = Instance.new("Part")
	part.Name = "TableScoreBoard"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color("Ink")
	part.Size = Vector3.new(spec.w, spec.h, spec.d)
	part.CFrame = CFrame.new(centre) * base.CFrame.Rotation
	local board: Board = { part = part, labels = {}, connections = {}, key = "" }
	local canvas = ScoreboardPlan.canvas(spec.w, spec.h)
	for _, face in MirrorPlan.faces(part.Size, 4) do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Table" .. face
		gui.Face = Enum.NormalId[face]
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(canvas.x, canvas.y)
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.MaxDistance = Config.Scoreboards.TableRange + 20
		gui.Adornee = part
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = color("Ink")
		frame.BorderSizePixel = 0
		frame.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = color(VenuePalette.GameColors[GAME] or "Coral")
		stroke.Thickness = 8
		stroke.Parent = frame
		for name, box in ScoreboardPlan.tableLayout do
			local label = Instance.new("TextLabel")
			label.Name = name
			label.BackgroundTransparency = 1
			label.Position = UDim2.fromScale(box.x, box.y)
			label.Size = UDim2.fromScale(box.w, box.h)
			label.Font = Enum.Font.Arcade
			label.TextScaled = false -- sized by ScoreboardPlan.fitSize when the text is set
			label.TextWrapped = false
			label.TextSize = 8
			label.TextColor3 = color("Pearl")
			label.Text = ""
			label.Parent = frame
			board.labels[name] = board.labels[name] or {}
			table.insert(board.labels[name], label)
		end
		gui.Parent = part
	end
	part.Parent = model
	boards[model] = board
	local function redraw()
		refresh(model, board)
	end
	table.insert(board.connections, model.AttributeChanged:Connect(redraw))
	for _, name in { "Seat1", "Seat2" } do
		local seat = model:FindFirstChild(name)
		if seat and seat:IsA("Seat") then
			table.insert(board.connections, seat:GetPropertyChangedSignal("Occupant"):Connect(redraw))
		end
	end
	redraw()
	return true
end

-- One update for a camera at `cameraPosition`: the nearest tables in range have a board, the others do not. `enabled` is
-- false at a low graphics quality (every board goes). Returns how many boards exist.
function TableBoards.step(cameraPosition: Vector3, enabled: boolean): number
	local cfg = Config.Scoreboards
	local items, live = {}, {}
	if enabled then
		for model in tables do
			local position = model:GetPivot().Position
			table.insert(items, { key = model, x = position.X, y = position.Y, z = position.Z })
		end
		for model in boards do
			live[model] = true
		end
	end
	local keep = {}
	for _, model in ScoreboardPlan.pick(items, cameraPosition.X, cameraPosition.Y, cameraPosition.Z, cfg.TableRange, cfg.MaxTableBoards, live) do
		keep[model] = true
	end
	for model in boards do
		if not keep[model] then
			local board = boards[model]
			boards[model] = nil
			for _, c in board.connections do
				c:Disconnect()
			end
			board.part:Destroy()
		end
	end
	local count = 0
	for model in keep do
		if boards[model] or build(model) then
			count += 1
		end
	end
	return count
end

function TableBoards.start()
	local function track(model: Instance)
		if model:IsA("Model") and model:GetAttribute("GameType") == GAME then
			tables[model] = true
		end
	end
	for _, model in CollectionService:GetTagged(Config.Venue.StationTag) do
		track(model)
	end
	CollectionService:GetInstanceAddedSignal(Config.Venue.StationTag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(Config.Venue.StationTag):Connect(remove) -- streamed out
	local cfg = Config.Scoreboards
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) or next(tables) == nil then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local level = 0
		pcall(function()
			level = settings().Rendering.QualityLevel.Value
		end)
		TableBoards.step(camera.CFrame.Position, ScoreboardPlan.enabled(level, cfg.MinQuality))
	end)
end

return TableBoards
