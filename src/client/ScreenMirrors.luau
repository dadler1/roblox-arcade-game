--!nonstrict
-- The Mog Arena's scoreboard mirrors (docs/arcade-redesign.md, stage VR8) on this client only: the four-faced scoreboard
-- and the three ribbons show what the big screen shows. The big screen is Screen.Display.ScreenGui in the same arena; the
-- server (TournamentService) writes its labels, and this module copies their text onto SurfaceGuis it makes on the mirror
-- parts (Shared/MirrorPlan has the layouts). The text is EVENT-DRIVEN (a label's Text changing updates the copies at
-- once); the one loop only creates and removes the guis as the camera comes and goes.
--
--  * One shared loop at Config.ScreenMirrors.UpdateHz (2) or less.
--  * A mirror gets guis only within Range (80) studs of the camera; the guis are removed beyond it.
--  * Nothing at graphics quality level 3 or below (Automatic counts as high).
--  * The mirror parts carry the Config.ScreenMirrors.Tag tag, which VenueV2.cutover adds from the part's CutoverTag
--    attribute; until then nothing has it and the module is inert.
-- At most 10 guis exist (the scoreboard's 4 faces and 3 ribbons x 2).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MirrorPlan = require(Shared.MirrorPlan)
local VenuePalette = require(Shared.VenuePalette)

local ScreenMirrors = {}

local cfg = Config.ScreenMirrors

type Mirror = { part: BasePart, guis: { SurfaceGui }, labels: { [string]: { TextLabel } } }

local mirrors: { [BasePart]: Mirror } = {}
local texts: { [string]: string } = {}
local source: Instance? = nil -- the big screen's ScreenGui
local sourceConnections: { RBXScriptConnection } = {}
local started = false

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

local function color(token: string): Color3
	return VenuePalette.color(token) or VenuePalette.color("Pearl")
end

local function refresh(m: Mirror)
	local ribbon = MirrorPlan.ribbonText(texts)
	for name, list in m.labels do
		for _, label in list do
			label.Text = if name == "Line" then ribbon else texts[name] or ""
		end
	end
end

local function refreshAll()
	for _, m in mirrors do
		refresh(m)
	end
end

-- Finds the big screen next to a mirror (the mirror sits in the arena's ScreenMirrors model; the screen is the arena's
-- Screen.Display) and follows its labels. Returns true when it is connected.
local function connectSource(part: BasePart): boolean
	if source and source.Parent then
		return true
	end
	local holder = part:FindFirstAncestor("ScreenMirrors")
	local arena = holder and holder.Parent
	local screen = arena and arena:FindFirstChild("Screen")
	local display = screen and screen:FindFirstChild("Display")
	local gui = display and display:FindFirstChild("ScreenGui")
	if not gui then
		return false
	end
	for _, c in sourceConnections do
		c:Disconnect()
	end
	table.clear(sourceConnections)
	source = gui
	for _, name in MirrorPlan.Sources do
		local label = gui:FindFirstChild(name)
		if label and label:IsA("TextLabel") then
			texts[name] = label.Text
			table.insert(
				sourceConnections,
				label:GetPropertyChangedSignal("Text"):Connect(function()
					texts[name] = label.Text
					refreshAll()
				end)
			)
		end
	end
	return true
end

local function build(m: Mirror)
	local size = m.part.Size
	local count = m.part:GetAttribute("Faces") or 2
	for _, face in MirrorPlan.faces(size, count) do
		local width = MirrorPlan.faceWidth(size, face)
		local kind = MirrorPlan.kindOf(size, face)
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Mirror" .. face
		gui.Face = Enum.NormalId[face]
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = MirrorPlan.canvas(width, size.Y)
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.MaxDistance = cfg.Range + 20
		gui.Adornee = m.part
		for name, box in MirrorPlan.layout(kind) do
			local label = Instance.new("TextLabel")
			label.Name = name
			label.BackgroundTransparency = 1
			label.Position = UDim2.fromScale(box.x, box.y)
			label.Size = UDim2.fromScale(box.w, box.h)
			label.Font = Enum.Font.Arcade
			label.TextScaled = true
			label.TextWrapped = false
			label.TextColor3 = color(box.c)
			label.TextXAlignment = if kind == "ribbon" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			label.Text = ""
			label.Parent = gui
			m.labels[name] = m.labels[name] or {}
			table.insert(m.labels[name], label)
		end
		gui.Parent = m.part
		table.insert(m.guis, gui)
	end
	refresh(m)
end

local function clear(m: Mirror)
	for _, gui in m.guis do
		gui:Destroy()
	end
	table.clear(m.guis)
	table.clear(m.labels)
end

local function register(part: Instance)
	if part:IsA("BasePart") and not mirrors[part] then
		mirrors[part] = { part = part, guis = {}, labels = {} }
	end
end

-- One update for a camera at `cameraPosition`: builds the guis of the mirrors in range, removes the others. `enabled` is
-- false when the graphics quality is too low. Returns how many guis exist.
function ScreenMirrors.step(cameraPosition: Vector3, enabled: boolean): number
	local total = 0
	for _, m in mirrors do
		local near = enabled and (m.part.Position - cameraPosition).Magnitude <= cfg.Range
		if near and #m.guis == 0 and connectSource(m.part) then
			build(m)
		elseif not near and #m.guis > 0 then
			clear(m)
		end
		total += #m.guis
	end
	return total
end

function ScreenMirrors.start()
	if started or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	for _, part in CollectionService:GetTagged(cfg.Tag) do
		register(part)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(register)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(function(part)
		local m = mirrors[part]
		if m then
			clear(m)
			mirrors[part] = nil -- streamed out
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) or next(mirrors) == nil then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			local level = qualityLevel()
			ScreenMirrors.step(camera.CFrame.Position, level == 0 or level >= cfg.MinQuality)
		end
	end)
end

return ScreenMirrors
