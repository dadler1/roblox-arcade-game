-- Applies the full roof (Shared/RoofPlan, docs/reviews/full-roof-audit.md) to the saved venue (execute_luau, datamodel_type "Edit").
-- The venue lives in the place file, so what VenueV2.buildRoof now makes on a rebuild has to be made in it as well:
-- every Ceiling_*, RoofHeader_* and RoofStep_* part of Workspace.Venue.Shell is deleted and the plan's roof is built (the
-- slabs of every zone as boxes and wedges, plus the fascias); nothing else is touched. Safe to run again.
-- MODE "apply" does it; "check" only counts what is there now. Back up first (scripts/studio/README.md); save and publish after.
-- The modules are cloned fresh into a temp folder (a plugin `require` is cached until Studio restarts), like arcade-floor.luau.
-- Start from backup-receiver.py:
--   return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34891/script/roof-apply.luau"))("apply")

local MODE = ... or "check"

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local venue = workspace:FindFirstChild("Venue")
local shell = venue and venue:FindFirstChild("Shell")
if not shell then
	return "no Workspace.Venue.Shell"
end

local function count()
	local slabs, fascias = 0, 0
	for _, d in shell:GetChildren() do
		if d.Name:match("^Ceiling_") then
			slabs += 1
		elseif d.Name:match("^RoofHeader_") or d.Name:match("^RoofStep_") then
			fascias += 1
		end
	end
	return slabs, fascias
end
local s0, f0 = count()
if MODE ~= "apply" then
	return ("roof now: %d Ceiling_* parts, %d fascias (RoofHeader_*, RoofStep_*)"):format(s0, f0)
end

local old = SS:FindFirstChild("RoofTemp")
if old then
	old:Destroy()
end
local temp = Instance.new("Folder")
temp.Name = "RoofTemp"
temp.Parent = SS
local server, sh = SSS.Server, RS.Shared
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
		server.SeatDress,
		sh.RoofPlan,
		sh.ArcadeDressPlan,
		sh.ArcadeFloorPlan,
		sh.SeatPlan,
		sh.ArcadeSignPlan,
		sh.PrizeHallPlan,
		sh.LobbyPlan,
		sh.WestWingPlan,
		sh.SkyClimbPlan,
		sh.SurfacePlan,
		sh.FurniturePlan,
		sh.DoorwayPlan,
		sh.ZoneAesthetics,
		sh.VenuePalette,
		sh.VenueStyle,
		sh.SignStyle,
		sh.VenueBlockout,
		sh.ArenaKitPlan,
		sh.CrowdPlan,
		sh.CrowdMotion,
		sh.Config,
		sh.VenueLayout,
	}
do
	source:Clone().Parent = temp
end
-- the plugin's cached Config brought up to the fresh one
local Config = require(sh.Config)
local fresh = require(temp.Config)
local function sync(a, b)
	for k, v in b do
		if type(v) == "table" and type(a[k]) == "table" then
			sync(a[k], v)
		elseif type(v) ~= "function" and a[k] ~= v then
			a[k] = v
		end
	end
end
sync(Config, fresh)
local ok, a, b = pcall(function()
	local VenueLayout = require(temp.VenueLayout)
	return require(temp.VenueV2).rebuildRoof(venue, VenueLayout.get("redesign"))
end)
temp:Destroy()
if not ok then
	return "rebuildRoof FAILED: " .. tostring(a)
end
local s1, f1 = count()
return ("roof rebuilt: removed %d parts, built %d; Ceiling_* %d -> %d, fascias %d -> %d"):format(a, b, s0, s1, f0, f1)
