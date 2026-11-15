--!nonstrict
-- The Party Room's ball pit (card ball-pit, R-0045): a padded kerb round a bed of balls, built from Shared/BallPitPlan's parts into
-- Workspace.Venue.BallPit and tagged Config.BallPit.Tag. The balls and the splash are NOT here: each client draws its own
-- (client/BallPit), so the server holds only the 14 parts of the kerb, the bed and the balloon tether (30 at most) and no light.
-- Decision D2: the Party Room's old hub (a rug, four poufs and a balloon bunch, ArcadeFloorPlan's PR_Hub pocket) goes, and the
-- balloon bunch is re-hung from the ceiling over the pit. Venue.ensure calls ensure() inside its redesign branch, like
-- QuestBoardBuild; it is idempotent (a second call adds nothing) and does nothing when Config.BallPit.Enabled is false.

local CollectionService = game:GetService("CollectionService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BallPitPlan = require(Shared.BallPitPlan)
local VenueLayout = require(Shared.VenueLayout)
local Palette = require(script.Parent:FindFirstChild("VenuePalette") or Shared.VenuePalette)
local VenueKit = require(script.Parent:FindFirstChild("VenueKit") or script.Parent.VenueKit)

local BallPitBuild = {}

local MATERIALS = {
	Fabric = Enum.Material.Fabric,
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Plastic = Enum.Material.Plastic,
	Neon = Enum.Material.Neon,
}

-- Takes the old Party Room hub out of a saved venue. ArcadeFloorPlan put the pocket "PR_Hub" in three groups of ArcadeDress: the
-- pouf and balloon meshes in Floor_partyHub, its rug in Floor_Rugs (PR_Hub_Rug) and its four invisible Sit seats in Floor_Seats
-- (PR_Hub_NN_Seat). All of it goes (the seats would be ghost "Pouf" prompts over the pit), by the group and by the pocket's name
-- prefix. A venue rebuilt from the floor plan has none of it. Returns how many instances it removed.
function BallPitBuild.removeHub(venue: Instance): number
	local removed = 0
	local arcade = venue:FindFirstChild("Arcade")
	local dress = arcade and arcade:FindFirstChild("ArcadeDress")
	if not dress then
		return 0
	end
	local hub = dress:FindFirstChild("Floor_partyHub")
	if hub then
		hub:Destroy()
		removed += 1
	end
	local doomed = {}
	for _, d in dress:GetDescendants() do
		if string.sub(d.Name, 1, 7) == "PR_Hub_" then
			table.insert(doomed, d)
		end
	end
	for _, d in doomed do
		d:Destroy()
		removed += 1
	end
	return removed
end

local function build(entry: any, layout: any, find: ((string) -> Model?)?): Model
	local g = BallPitPlan.geometry(entry)
	local ceilingY = layout.ceilingY[entry.zone]
	local model = Instance.new("Model")
	model.Name = "BallPit"
	for _, spec in BallPitPlan.parts(g, ceilingY) do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = true
		part.CanCollide = spec.collide
		part.CanQuery = spec.collide -- the camera and raycasts see only what is solid
		part.CanTouch = false
		part.CastShadow = false
		part.Material = MATERIALS[spec.material]
		part.Color = Palette[spec.colour]
		if spec.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
			part.CFrame = CFrame.new(spec.x, spec.y, spec.z) * CFrame.Angles(0, 0, math.pi / 2) -- stood up on its flat face
		else
			part.Size = Vector3.new(spec.sx, spec.sy, spec.sz)
			part.CFrame = CFrame.new(spec.x, spec.y, spec.z)
		end
		part.Parent = model
	end
	-- The balloon bunch (a mesh template; a venue built without the ArcadeKit just has no balloons).
	local balloon = BallPitPlan.balloon(ceilingY)
	local shell = VenueKit.place("BalloonCluster", model, Vector3.new(g.x, balloon.bottom, g.z), CFrame.new(), balloon.height, nil, find)
	if shell then
		shell.Name = "Balloons"
	end
	model.PrimaryPart = model:FindFirstChild("Bed")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the kerb and each client's local balls stream in and out together
	return model
end

-- Adds the pit to `venue` if it is not there (and takes the old hub out). Returns the model; nil when the pit is switched off
-- (Config.BallPit.Enabled), the layout has none, or the venue is not the redesign. `find` is the template lookup (tests pass one).
function BallPitBuild.ensure(venue: Instance, find: ((string) -> Model?)?): Model?
	if not Config.BallPit.Enabled then
		return nil
	end
	local layout = VenueLayout.get(Config.Venue.Layout)
	local entry = layout.ballPit
	if not entry then
		return nil
	end
	BallPitBuild.removeHub(venue)
	local existing = venue:FindFirstChild("BallPit")
	if existing then
		return existing :: Model
	end
	local model = build(entry, layout, find)
	CollectionService:AddTag(model, Config.BallPit.Tag)
	model.Parent = venue
	return model
end

return BallPitBuild
