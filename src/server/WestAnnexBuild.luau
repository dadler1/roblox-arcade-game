--!nonstrict
-- The west arcade annex (R-0026, card remove-west-wing-annex, phase W2): builds what a saved redesign venue lacks once the Show Lounge and
-- the Jam Rooms are gone, from Shared/WestAnnexPlan and the layout's own annex stations:
--   * Arcade/WestAnnex: BasketToss_4..6 and SpellVolley_4..5 (the same builders as the other stations, tagged GameStation by them, so
--     StationService gives every seat its Sit prompt), two benches with real "Sit" seats and a bin;
--   * Shell/Wall_AnnexWest_1: the solid wall (-128, 6) to (-128, -90) that seals the old lounge's west part;
--   * Shell/JamGapFill: closes the Jam Rooms' old gate (-170, -90) in the lounge's south wall;
--   * Shell/SkyDoorPanel: closes the Sky door's 16-wide opening until the bumper rink opens it (bumper-cars P3 sets the venue attribute
--     SkyDoorOpen when it takes the panel away). No plate, no SurfaceGui (venue_guis stays put).
-- Venue.ensure calls ensure() inside its redesign branch (after BallPitBuild.ensure); scripts/studio/west-annex.luau (W3) calls it too.
-- It is idempotent (a second call adds nothing) and each piece is added only when missing. The station builders live in Venue (which
-- requires this module), so ensure() takes them as `builders` (Venue passes itself) instead of requiring Venue back.

local CollectionService = game:GetService("CollectionService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local VenueLayout = require(Shared.VenueLayout)
local WestAnnexPlan = require(Shared.WestAnnexPlan)
local VenueStyle = require(script.Parent:FindFirstChild("VenueStyle") or Shared.VenueStyle)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or Shared.VenuePalette)

local WestAnnexBuild = {}

local SMOOTH = Enum.Material.SmoothPlastic
local DETAIL = { -- looks-only parts the grey shell drops (as VenueV2's greyOut)
	Square = true,
	Hole = true,
	Pit = true,
	MancalaBoard = true,
	Frame = true,
	Puck = true,
	Mallet = true,
	CenterLine = true,
	Rail = true,
	Label = true,
	Glow = true,
	Wheel = true,
}

local function newPart(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, collide: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Material = SMOOTH
	part.Color = color
	part.Size = size
	part.CFrame = cf
	part.CanCollide = collide
	part.CanQuery = collide
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function folderIn(parent: Instance, name: string): Folder
	local f = parent:FindFirstChild(name)
	if f then
		return f :: Folder
	end
	f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f :: Folder
end

-- Is something solid of the shell already standing at the point (x, y, z)? (Each collidable part's own box is tested, so a rotated wall
-- piece counts and a Lune test with plain Instances can run it.)
local function solidAt(shell: Instance, x: number, y: number, z: number): boolean
	local point = Vector3.new(x, y, z)
	for _, part in shell:GetChildren() do
		if part:IsA("BasePart") and part.CanCollide then
			local rel = part.CFrame:Inverse() * point
			local half = part.Size / 2
			if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

-- The shell's pieces ----------------------------------------------------------------------------------------------

local function ensureWall(shell: Instance, layout: any): boolean
	for _, child in shell:GetChildren() do
		if string.sub(child.Name, 1, #"Wall_AnnexWest_") == "Wall_AnnexWest_" then
			return false
		end
	end
	local w = WestAnnexPlan.wall(layout)
	local dx, dz = w.x1 - w.x0, w.z1 - w.z0
	newPart(
		shell,
		"Wall_AnnexWest_1",
		Vector3.new(w.thickness, w.h, w.length + w.thickness), -- the ends are squared like every other wall's
		CFrame.new((w.x0 + w.x1) / 2, w.h / 2, (w.z0 + w.z1) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0),
		Palette[Palette.Surfaces.Wall],
		true
	)
	return true
end

local function ensureJamFill(shell: Instance, layout: any): boolean
	local fill = WestAnnexPlan.jamFill(layout)
	if shell:FindFirstChild(fill.name) then
		return false
	end
	-- a venue rebuilt from the version 3 layout has no gap there: nothing to close
	if solidAt(shell, fill.x, fill.height / 2, fill.z) then
		return false
	end
	-- the wall runs along x here (the south wall of the Jam Rooms), so the panel is `width` along x and `thickness` along z
	newPart(
		shell,
		fill.name,
		Vector3.new(fill.width + WestAnnexPlan.PanelOverlap, fill.height, fill.thickness),
		CFrame.new(fill.x, fill.height / 2, fill.z),
		Palette[Palette.Surfaces.Wall],
		true
	)
	return true
end

local function ensureSkyPanel(venue: Instance, shell: Instance, layout: any): boolean
	local panel = WestAnnexPlan.skyPanel(layout)
	if shell:FindFirstChild(panel.name) or venue:GetAttribute(WestAnnexPlan.SkyOpenAttribute) == true then
		return false
	end
	-- the opening is in a wall along x (the lounge's Sky wall, z -90): the panel is `width` along x. Something solid already
	-- standing in the opening (a door the rink brought) means it is closed.
	if solidAt(shell, panel.x, panel.height / 2, panel.z) then
		return false
	end
	-- A plain wall panel: no plate, no SurfaceGui, no text (AC14).
	newPart(
		shell,
		panel.name,
		Vector3.new(panel.width, panel.height, panel.thickness),
		CFrame.new(panel.x, panel.height / 2, panel.z),
		Palette[Palette.Surfaces.Wall],
		true
	)
	return true
end

-- Stations ------------------------------------------------------------------------------------------------------------

-- A plain grey shell, as the redesign's blockout stations (VenueV2 greyOut): no lights, no GUIs, none of the looks-only parts.
local function greyOut(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("BillboardGui") or (d:IsA("BasePart") and DETAIL[d.Name]) then
			d:Destroy()
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Material = SMOOTH
			d.Color = if d:IsA("Seat") then Palette[Palette.Surfaces.Seat] else Palette[Palette.Surfaces.Station]
			if d.Name == "Screen" then
				d.Transparency = 0
			end
		end
	end
end

local function buildStation(parent: Instance, slot: any, builders: any, dress: any?): Model?
	local n = tonumber(string.match(slot.name, "(%d+)$"))
	local cf = VenueLayout.toCFrame(slot.cf)
	if slot.gameType == "SpellVolley" then
		builders.airHockeyTable(parent, n, cf)
	elseif slot.gameType == "BasketToss" then
		builders.hoopGame(parent, n, cf, VenueStyle.Orange)
	else
		error("WestAnnexBuild has no station shell for " .. tostring(slot.gameType))
	end
	local model = parent:FindFirstChild(slot.name)
	if not (model and model:IsA("Model")) then
		return nil
	end
	greyOut(model)
	model:SetAttribute("Zone", slot.zone)
	if dress then
		-- the ArcadeKit shells (the saved place's other stations wear them); a station without a template stays a grey shell
		local glow = Palette[Palette.GameColors[slot.gameType]] or Palette.Magenta
		dress.dress(model, slot.gameType, glow, n, nil)
		dress.skin(model, slot.gameType, glow)
	end
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- a seat and its prompt arrive together
	end)
	return model
end

-- Benches and the bin ---------------------------------------------------------------------------------------------------

local function buildBench(parent: Instance, prop: any): Model
	local model = Instance.new("Model")
	model.Name = prop.id
	local cf = CFrame.new(prop.x, 0, prop.z) * CFrame.Angles(0, math.rad(prop.yaw), 0)
	local accent = Palette[Palette.ZoneAccents[WestAnnexPlan.Zone] or "Trim"]
	local frame = Palette[Palette.Surfaces.Station]
	newPart(model, "Plank", Vector3.new(5, 0.5, 2.4), cf * CFrame.new(0, 1.65, 0), accent, true)
	newPart(model, "LegL", Vector3.new(0.6, 1.4, 2), cf * CFrame.new(-2, 0.7, 0), frame, true)
	newPart(model, "LegR", Vector3.new(0.6, 1.4, 2), cf * CFrame.new(2, 0.7, 0), frame, true)
	newPart(model, "Back", Vector3.new(5, 1.5, 0.4), cf * CFrame.new(0, 2.65, -1), accent, true) -- the sitter faces +z at yaw 0
	-- A real seat like the arcade's benches (ArcadeDress): invisible, never sits you on touch; SeatDress wires its "Sit" prompt at run time.
	local seat = Instance.new("Seat")
	seat.Name = "Seat1"
	seat.Size = Vector3.new(4.6, 0.4, 1.8)
	seat.CFrame = cf * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, math.pi, 0) -- a seat's front is its -Z face
	seat.Anchored = true
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false
	seat.CanQuery = false
	seat.CastShadow = false
	seat:SetAttribute("DecorSeat", true)
	seat:SetAttribute("CouchSeat", true)
	seat:SetAttribute("Zone", WestAnnexPlan.Zone)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SitPrompt"
	prompt.ActionText = "Sit"
	prompt.ObjectText = "Bench"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	seat.Parent = model
	CollectionService:AddTag(seat, WestAnnexPlan.Tag)
	model.Parent = parent
	return model
end

local function buildBin(parent: Instance, prop: any): Model
	local model = Instance.new("Model")
	model.Name = prop.id
	local cf = CFrame.new(prop.x, 0, prop.z) * CFrame.Angles(0, math.rad(prop.yaw), 0)
	newPart(model, "Body", Vector3.new(2.6, 3, 2.6), cf * CFrame.new(0, 1.5, 0), Palette[Palette.Surfaces.Station], true)
	newPart(model, "Lid", Vector3.new(3, 0.6, 3), cf * CFrame.new(0, 3.3, 0), Palette[Palette.ZoneAccents[WestAnnexPlan.Zone] or "Trim"], true)
	model.Parent = parent
	return model
end

-- The whole annex ----------------------------------------------------------------------------------------------------------

-- Adds what `venue` (Workspace.Venue) lacks. `builders` is the table with `airHockeyTable` and `hoopGame` (Venue passes itself).
-- `options.dress` (optional): { dress = VenueKit.dress, skin = VenueKit.skin } to put the ArcadeKit shells on the stations (W3 passes it;
-- the live ensure leaves the stations grey, as the Config.Venue.DressStations flag does). Returns the counts it added, or nil when
-- the layout has no annex or the venue has no Arcade folder.
function WestAnnexBuild.ensure(venue: Instance, builders: any, options: any?): any?
	local layout = VenueLayout.get(Config.Venue.Layout)
	if #WestAnnexPlan.stations(layout) == 0 then
		return nil
	end
	local arcade = venue:FindFirstChild("Arcade")
	if not arcade then
		return nil
	end
	local opts = options or {}
	local added = { stations = 0, props = 0, wall = false, jamFill = false, skyPanel = false }
	local folder = folderIn(arcade, WestAnnexPlan.Folder)
	for _, slot in WestAnnexPlan.stations(layout) do
		if not venue:FindFirstChild(slot.name, true) then
			if buildStation(folder, slot, builders, opts.dress) then
				added.stations += 1
			end
		end
	end
	for _, prop in WestAnnexPlan.Props do
		if not folder:FindFirstChild(prop.id) then
			if prop.kind == "bench" then
				buildBench(folder, prop)
			else
				buildBin(folder, prop)
			end
			added.props += 1
		end
	end
	local shell = venue:FindFirstChild("Shell")
	if shell then
		added.wall = ensureWall(shell, layout)
		added.jamFill = ensureJamFill(shell, layout)
		added.skyPanel = ensureSkyPanel(venue, shell, layout)
	end
	return added
end

return WestAnnexBuild
