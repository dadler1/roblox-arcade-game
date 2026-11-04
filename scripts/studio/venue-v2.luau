-- VR1 (docs/arcade-redesign.md): build, check or clear the redesigned venue's grey blockout.
-- Paste into execute_luau (Edit datamodel; `teleport` runs in the Server datamodel of a playtest).
-- Set MODE first:
--   "build"     builds Workspace.VenueV2 at +Config.Venue.StagedOffsetX on X (replacing an old one) and
--               returns part, light and station counts and a per-zone summary. The DRESS_ARENA,
--               DRESS_STATIONS, DRESS_ARCADE and DRESS_PRIZEHALL flags below switch Config.Venue.DressArena,
--               DressStations, DressArcade and DressPrizeHall on for this build only (all default to false in Config)
--   "check"     re-reads the existing VenueV2: counts, missing names, tags (none while staged) and the
--               sightline and camera raycasts
--   "clear"     deletes Workspace.VenueV2
--   "zones"     lists the BO_<Zone> names
--   "teleport"  (playtest, Server datamodel) moves the first player onto BO_<ZONE>'s floor
-- The code is loaded fresh by cloning the modules into a temp folder (a `require` of the real ones is
-- cached by the plugin until Studio restarts). The clone needs its sibling modules too: Venue
-- needs ArcadeUpgrade (script.Parent) and VenueV2 finds a VenueBlockout copy next to it. Config and
-- VenueLayout are required by path, so after changing them restart Studio (the check below says so).
-- Back up first (scripts/studio/README.md): this adds parts to the live place beside the venue.

local MODE = "build"
local ZONE = "Lobby"
local DRESS_ARENA = true -- build: dress the Mog Arena as a film set (ArenaDress; needs the VR3 templates in ServerStorage.ArcadeKit)
local DRESS_STATIONS = true -- build: cabinet shells, racers, hoop machines and air hockey tables from ServerStorage.ArcadeKit (VenueKit; VR2 and VR4)
local DRESS_ARCADE = true -- build: the Arcade floor (ArcadeDress: facade, section blades, joystick, Memphis, LEDs, gold path, benches, bins; VR4 templates)
local DRESS_LOBBY = true -- build: the lobby promenade, the food court and the board cafe (LobbyDress: terrazzo, palms, storefront gates, diner counter, cone, cafe rugs, dice; VR6 templates)
local DRESS_SEATS = true -- build: generated stools on the cabinet and snack-bar seats and the lobby's mall bench (FurnitureDress; needs the ArcadeStool, DinerStool and BenchB templates in ServerStorage.ArcadeKit; batch 1 of docs/mesh-replacement-plan.md)
local DRESS_DINER = true -- build: the diner counter modules, soft-serve machine, table sets and booth tables, and the cafe's palette-true party booths and table sets (FurnitureDress; needs the CounterModule, SoftServeMachine, DinerTableSet, DinerBoothTable, PartyBoothB and CafeTableSetB templates; batch 1 of docs/mesh-replacement-plan.md)
local DRESS_WESTWING = true -- build: the Show Lounge, Jam Rooms, Sky Climb atrium and Back Hall, and the last blockout landmarks (WestWingDress; needs the batch 3 templates in ServerStorage.ArcadeKit: DJBooth, SpeakerStack, Amp, Keytar, DrumKit, LoungeCouch, LoungePouf, CRTCluster, BalloonCluster, CrateStack, ShelvingUnit, BallRack, CloudPuff, WaterFountain; VR7)
local DRESS_SURFACES = true -- build: real materials on floors, walls and columns, and the tunnel pylon (SurfaceDress; needs the MaterialVariants in MaterialService; batch 1 of docs/mesh-replacement-plan.md)
local DRESS_DOORWAYS = true -- build: the doorway wayfinding, a neon frame on the gates that had none and a neon sign over each doorway naming the room beyond (DoorwayDress, from DoorwayPlan; 2026-11-03)
local DRESS_GLASS = true -- build: the glass trim, a lit edge on every pane and a band and mullions on the tall ones (GlassDress; 2026-11-03)
local DRESS_PRIZEHALL = true -- build: the Prize Hall, photo corner and ticket mascot (PrizeHallDress: wheel dais, counter, shelves, muncher, claw-slot benches, booths; VR5 templates)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local VenueLayout = require(ReplicatedStorage.Shared.VenueLayout)
if not Config.Venue.Heights or not Config.Venue.StagedFolder then
	return "Config is stale in this Studio session (no Config.Venue.Heights): restart Studio, let Rojo sync, and run again"
end

local FOLDER = Config.Venue.StagedFolder
local layout = VenueLayout.get("redesign")

local function lines(list)
	return table.concat(list, "\n")
end

local function loadModules()
	local old = ServerStorage:FindFirstChild("VenueV2Temp")
	if old then
		old:Destroy()
	end
	local temp = Instance.new("Folder")
	temp.Name = "VenueV2Temp"
	temp.Parent = ServerStorage
	local server = ServerScriptService.Server
	for _, source in
		{
			server.VenueV2,
			server.Venue,
			server.ArcadeUpgrade,
			server.QuestBoardBuild,
			server.VenueKit,
			server.ArenaDress,
			server.ArcadeDress,
			server.PrizeHallDress,
			server.LobbyDress,
			server.WestWingDress,
			server.SurfaceDress,
			server.FurnitureDress,
			server.DoorwayDress,
			server.GlassDress,
			server.SignPlate,
			ReplicatedStorage.Shared.ArcadeDressPlan,
			ReplicatedStorage.Shared.ArcadeSignPlan,
			ReplicatedStorage.Shared.PrizeHallPlan,
			ReplicatedStorage.Shared.LobbyPlan,
			ReplicatedStorage.Shared.WestWingPlan,
			ReplicatedStorage.Shared.SkyClimbPlan,
			ReplicatedStorage.Shared.SurfacePlan,
			ReplicatedStorage.Shared.FurniturePlan,
			ReplicatedStorage.Shared.DoorwayPlan,
			ReplicatedStorage.Shared.ZoneAesthetics,
			ReplicatedStorage.Shared.VenuePalette,
			ReplicatedStorage.Shared.VenueStyle,
			ReplicatedStorage.Shared.SignStyle,
			ReplicatedStorage.Shared.VenueBlockout,
			ReplicatedStorage.Shared.ArenaKitPlan,
			ReplicatedStorage.Shared.CrowdPlan,
			ReplicatedStorage.Shared.CrowdMotion,
			ReplicatedStorage.Shared.Config,
			ReplicatedStorage.Shared.VenueLayout,
		}
	do
		source:Clone().Parent = temp
	end
	-- The fresh layout goes to the build as an override (the plugin's cached VenueLayout may be stale).
	-- Tables the plugin's cached Config lacks (it was required before they existed) are copied in from the fresh one.
	local fresh = require(temp.Config)
	for key, value in fresh do
		if Config[key] == nil then
			Config[key] = value
		end
	end
	return require(temp.VenueV2), temp, require(temp.VenueLayout).get("redesign")
end

local function describe(V2, root)
	local s = V2.summary(root, layout)
	local zoneNames = {}
	for name in s.zones do
		table.insert(zoneNames, name)
	end
	table.sort(zoneNames)
	local arena = root:FindFirstChild("Arcade") and root.Arcade:FindFirstChild("MogArena_Staged")
	local arenaParts, arenaLights = 0, 0
	for _, d in if arena then arena:GetDescendants() else {} do
		if d:IsA("BasePart") then
			arenaParts += 1
		elseif d:IsA("Light") then
			arenaLights += 1
		end
	end
	local out = {
		("%s: %d parts, %d lights, %d SurfaceGui/BillboardGui, %d stations (%d tagged), %d reserved slots"):format(
			root.Name,
			s.total,
			s.lights,
			s.guis,
			s.stations,
			s.tagged,
			s.reserved
		),
		"by folder: " .. (function()
			local f = {}
			for name, n in s.folders do
				table.insert(f, name .. "=" .. n)
			end
			table.sort(f)
			return table.concat(f, " ")
		end)(),
	}
	for _, name in zoneNames do
		table.insert(out, ("  %-14s %d parts"):format(name, s.zones[name]))
	end
	local fans = arena and arena:FindFirstChild("Fans")
	local fanCount = 0
	for _, d in if fans then fans:GetChildren() else {} do
		if d:IsA("BasePart") then
			fanCount += 1
		end
	end
	table.insert(
		out,
		("arena (MogArena_Staged): %d parts incl. %d fans (%d without the crowd), %d lights, Dress model: %s"):format(
			arenaParts,
			fanCount,
			arenaParts - fanCount,
			arenaLights,
			tostring(arena and arena:FindFirstChild("Dress") ~= nil)
		)
	)
	-- The Arcade without the arena (budget: 1,900 parts, 18 lights), the cabinet shells and the dressing (VR4).
	local aParts, aLights, shells, dressParts = 0, 0, 0, 0
	for _, d in if root:FindFirstChild("Arcade") then root.Arcade:GetDescendants() else {} do
		if not (arena and d:IsDescendantOf(arena)) then
			if d:IsA("BasePart") then
				aParts += 1
				if d:FindFirstAncestor("ArcadeDress") then
					dressParts += 1
				end
			elseif d:IsA("Light") then
				aLights += 1
			elseif d:IsA("Model") and d.Name == "Shell" and d:GetAttribute("Look") then
				shells += 1
			end
		end
	end
	table.insert(
		out,
		("Arcade without the arena: %d parts (%d of them ArcadeDress), %d lights; %d station shells with a Look"):format(aParts, dressParts, aLights, shells)
	)
	local missing = V2.missing(root, layout)
	table.insert(out, if #missing == 0 then "names: every required name is there" else "MISSING: " .. table.concat(missing, ", "))
	return out
end

if MODE == "zones" then
	local names = {}
	for name in layout.zones do
		table.insert(names, "BO_" .. name)
	end
	table.sort(names)
	return table.concat(names, " ")
elseif MODE == "clear" then
	local root = workspace:FindFirstChild(FOLDER)
	if root then
		root:Destroy()
	end
	local temp = ServerStorage:FindFirstChild("VenueV2Temp")
	if temp then
		temp:Destroy()
	end
	return "cleared Workspace." .. FOLDER
elseif MODE == "teleport" then
	local root = workspace:FindFirstChild(FOLDER) or workspace:FindFirstChild("Venue")
	local model = root and root.Zones:FindFirstChild("BO_" .. ZONE)
	local floor = model and model:FindFirstChild("Floor")
	local player = Players:GetPlayers()[1]
	if not floor or not player or not player.Character then
		return "no player, no character or no BO_" .. ZONE
	end
	player.Character:PivotTo(CFrame.new(floor.Position + Vector3.new(0, 5, 0)))
	return "teleported to BO_" .. ZONE
elseif MODE == "build" then
	local V2, temp, freshLayout = loadModules()
	local existing = workspace:FindFirstChild(FOLDER)
	if existing then
		existing:Destroy()
	end
	local started = os.clock()
	local was = {
		arena = Config.Venue.DressArena,
		stations = Config.Venue.DressStations,
		arcade = Config.Venue.DressArcade,
		hall = Config.Venue.DressPrizeHall,
		lobby = Config.Venue.DressLobby,
		westwing = Config.Venue.DressWestWing,
		surfaces = Config.Venue.SurfaceMaterials,
		seats = Config.Venue.SkinSeats,
		diner = Config.Venue.DinerCounter,
		doorways = Config.Venue.DressDoorways,
		glass = Config.Venue.DressGlass,
	}
	Config.Venue.DressArena = DRESS_ARENA
	Config.Venue.DressStations = DRESS_STATIONS
	Config.Venue.DressArcade = DRESS_ARCADE
	Config.Venue.DressPrizeHall = DRESS_PRIZEHALL
	Config.Venue.DressLobby = DRESS_LOBBY
	Config.Venue.DressWestWing = DRESS_WESTWING
	Config.Venue.SurfaceMaterials = DRESS_SURFACES
	Config.Venue.SkinSeats = DRESS_SEATS
	Config.Venue.DinerCounter = DRESS_DINER
	Config.Venue.DressDoorways = DRESS_DOORWAYS
	Config.Venue.DressGlass = DRESS_GLASS
	local ok, root = pcall(V2.build, workspace, Config.Venue.StagedOffsetX, true, freshLayout)
	Config.Venue.DressArena, Config.Venue.DressStations, Config.Venue.DressArcade, Config.Venue.DressPrizeHall = was.arena, was.stations, was.arcade, was.hall
	Config.Venue.DressLobby = was.lobby
	Config.Venue.DressWestWing = was.westwing
	Config.Venue.SurfaceMaterials = was.surfaces
	Config.Venue.SkinSeats = was.seats
	Config.Venue.DinerCounter = was.diner
	Config.Venue.DressDoorways = was.doorways
	Config.Venue.DressGlass = was.glass
	if not ok then
		temp:Destroy()
		return "build failed: " .. tostring(root)
	end
	temp:Destroy()
	local out = describe(V2, root)
	table.insert(out, 1, ("built in %.1f s"):format(os.clock() - started))
	return lines(out)
elseif MODE == "check" then
	local root = workspace:FindFirstChild(FOLDER)
	if not root then
		return "no Workspace." .. FOLDER .. ': run MODE = "build" first'
	end
	local V2, temp, freshLayout = loadModules()
	layout = freshLayout -- the rays below use the layout as it is in the repo, not the plugin's cached copy
	local out = describe(V2, root)
	temp:Destroy()
	local off = root:GetAttribute("OffsetX") or 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local function ray(label, from, to, okNames)
		local hit = workspace:Raycast(from, to - from, params)
		local blocked = hit and not okNames[hit.Instance.Name]
		table.insert(out, ("%s: %s"):format(label, if blocked then "BLOCKED by " .. hit.Instance:GetFullName() else "clear"))
	end
	local sp, screen = layout.spawn, layout.hooks.screen.center
	local eye = Vector3.new(sp.x + off, 5, sp.z)
	ray("sightline spawn -> main screen", eye, Vector3.new(screen.x + off, screen.y, screen.z + 1), { Display = true, ScreenGui = true })
	local marks = layout.hooks.stageMarks
	for _, spot in layout.hooks.cameraSpots do
		local from = Vector3.new(spot.from.x + off, spot.from.y, spot.from.z)
		for i, m in marks do
			ray(
				("CameraSpot_%s -> mark %d"):format(spot.name, i),
				from,
				Vector3.new(m.x + off, m.y + 1, m.z),
				{ Mark1 = true, Mark2 = true, Thrust = true, Deck = true }
			)
		end
	end
	return lines(out)
end
return "unknown MODE " .. tostring(MODE)
