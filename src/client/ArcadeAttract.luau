--!nonstrict
-- Attract mode for the Arcade's cabinet screens (docs/arcade-redesign.md, stage VR8) on this client only. An idle cabinet
-- (nobody in either seat) plays a short loop of its game on its Screen part; a seated cabinet goes dark. The scenes are
-- Shared/AttractPlan (pure, tested by Lune). To pay for six guis and not 44, a small pool of SurfaceGuis is moved onto the
-- nearest idle screens within Config.ArcadeAttract.Range of the camera.
--
--  * One shared loop at Config.ArcadeAttract.UpdateHz (10) or less, not one per cabinet.
--  * Only screens within Range of the camera, at most MaxScreens at once; the rest stay dark (no gui).
--  * Nothing at graphics quality level 3 or below (Automatic counts as high): the pool is emptied.
--  * Waits for the redesigned layout (Config.Venue.Layout == "redesign", set at the VR9 cutover): until then the stations
--    that exist are the live venue's, and nothing is drawn. Stations are found by the GameStation tag.
-- Writes only local instances, so nothing replicates and no server traffic is added.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local AttractPlan = require(Shared.AttractPlan)
local Config = require(Shared.Config)
local GateClock = require(Shared.GateClock)
local VenuePalette = require(Shared.VenuePalette)

local ArcadeAttract = {}

local cfg = Config.ArcadeAttract

type Station = { model: Model, screen: BasePart, seats: { Seat }, game: string, offset: number }
type Pooled = { gui: SurfaceGui, frames: { Frame }, text: TextLabel, station: Station?, step: number?, shown: number }

local stations: { [Model]: Station } = {}
local pool: { Pooled } = {}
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

local function register(inst: Instance)
	if not inst:IsA("Model") then
		return
	end
	local model = inst :: Model
	if stations[model] then
		return
	end
	local game = model:GetAttribute("GameType")
	local screen = model:FindFirstChild("Screen")
	if type(game) ~= "string" or not AttractPlan.hasScene(game) or not (screen and screen:IsA("BasePart")) then
		return
	end
	local seats = {}
	for _, name in { "Seat1", "Seat2" } do
		local seat = model:FindFirstChild(name)
		if seat and seat:IsA("Seat") then
			table.insert(seats, seat)
		end
	end
	stations[model] = { model = model :: Model, screen = screen, seats = seats, game = game, offset = AttractPlan.offset(model.Name) }
end

local function idle(s: Station): boolean
	for _, seat in s.seats do
		if seat.Occupant then
			return false
		end
	end
	return true
end

local function newPooled(): Pooled
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Attract"
	gui.Face = Enum.NormalId.Back -- the cabinet's Screen part faces its player with its back face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(150, 100)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.MaxDistance = cfg.Range + 20
	gui.ClipsDescendants = true
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BorderSizePixel = 0
	back.BackgroundColor3 = color(AttractPlan.Background)
	back.Parent = gui
	local frames = {}
	for i = 1, AttractPlan.MaxRects do
		local f = Instance.new("Frame")
		f.Name = "R" .. i
		f.BorderSizePixel = 0
		f.Visible = false
		f.Parent = back
		frames[i] = f
	end
	local text = Instance.new("TextLabel")
	text.Name = "Start"
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromScale(0.05, AttractPlan.TextTop)
	text.Size = UDim2.fromScale(0.9, AttractPlan.TextHeight)
	text.Font = Enum.Font.Arcade
	text.TextScaled = true
	text.Text = cfg.Text
	text.Parent = back
	return { gui = gui, frames = frames, text = text, station = nil, step = nil, shown = 0 }
end

local function attach(p: Pooled, s: Station)
	p.station = s
	p.step = nil
	p.gui.Adornee = s.screen
	p.gui.Parent = s.screen
	p.text.TextColor3 = color(AttractPlan.accent(s.game))
end

local function detach(p: Pooled)
	p.station = nil
	p.step = nil
	(p.gui :: any).Adornee = nil
	p.gui.Parent = nil
end

-- Draws `s`'s scene at the global `step` (plus the cabinet's own offset) on one pooled gui. Writes only what changed.
local function draw(p: Pooled, s: Station, step: number)
	local own = step + s.offset
	if p.step == own then
		return
	end
	p.step = own
	local rects = AttractPlan.rects(s.game, own)
	for i, rect in rects do
		local f = p.frames[i]
		if not f then
			break
		end
		f.Position = UDim2.fromScale(rect.x, rect.y)
		f.Size = UDim2.fromScale(rect.w, rect.h)
		f.BackgroundColor3 = color(rect.c)
		f.Visible = true
	end
	for i = #rects + 1, p.shown do
		p.frames[i].Visible = false
	end
	p.shown = math.min(#rects, #p.frames)
	p.text.Visible = AttractPlan.blink(own)
end

-- One update at `now` for a camera at `cameraPosition`: gives the pooled guis to the nearest idle screens in range and
-- draws them. `enabled` is false when the graphics quality is too low. Returns how many guis are attached.
function ArcadeAttract.step(now: number, cameraPosition: Vector3, enabled: boolean): number
	local list, candidates = {}, {}
	if enabled then
		for _, s in stations do
			table.insert(list, s)
			table.insert(candidates, { pos = s.screen.Position, idle = idle(s) })
		end
	end
	local chosen = AttractPlan.select(candidates, cameraPosition, cfg.Range, cfg.MaxScreens)
	local wanted: { [Station]: boolean } = {}
	for _, index in chosen do
		wanted[list[index]] = true
	end
	-- Free the guis whose screen is no longer wanted, then hand the free ones to the wanted screens that have none.
	local have: { [Station]: Pooled } = {}
	for _, p in pool do
		if p.station and not wanted[p.station] then
			detach(p)
		end
		if p.station then
			have[p.station] = p
		end
	end
	for _, index in chosen do
		local s = list[index]
		if not have[s] then
			local free
			for _, p in pool do
				if not p.station then
					free = p
					break
				end
			end
			if not free and #pool < cfg.MaxScreens then
				free = newPooled()
				table.insert(pool, free)
			end
			if free then
				attach(free, s)
				have[s] = free
			end
		end
	end
	local step = AttractPlan.stepAt(now, cfg)
	local attached = 0
	for _, p in pool do
		if p.station then
			attached += 1
			draw(p, p.station, step)
		end
	end
	return attached
end

function ArcadeAttract.start()
	if started or not cfg.Enabled or Config.Venue.Layout ~= "redesign" then
		return
	end
	started = true
	local function watch(inst: Instance)
		register(inst)
	end
	for _, model in CollectionService:GetTagged(Config.Venue.StationTag) do
		watch(model)
	end
	CollectionService:GetInstanceAddedSignal(Config.Venue.StationTag):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(Config.Venue.StationTag):Connect(function(model)
		local s = stations[model]
		stations[model] = nil -- streamed out
		for _, p in pool do
			if p.station == s then
				detach(p)
			end
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / math.min(cfg.UpdateHz, 10) or (next(stations) == nil and #pool == 0) then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			local level = qualityLevel()
			ArcadeAttract.step(GateClock.now(), camera.CFrame.Position, level == 0 or level >= cfg.MinQuality)
		end
	end)
end

return ArcadeAttract
