-- VR9 (docs/arcade-redesign.md): the Edit-mode cutover of the staged venue, as it was run on 2026-11-03.
-- Run with execute_luau, datamodel_type "Edit", after a venue backup (scripts/studio/README.md) and with the place saved.
-- Set MODE first:
--   "redress"  rebuilds the Prize Hall of Workspace.VenueV2 from today's code (the saved staged copy is older than the code; the
--              rehearsal does the same in memory with DevCommands "redress"). Returns the fingerprint of VenueV2: after the
--              2026-11-03 run it was 6759 / 1760570226, identical to the playtest's redress.
--   "cutover"  VenueV2.cutover(Workspace.VenueV2, { retireOld = true }): the staged venue becomes Workspace.Venue (parts moved by
--              -1000, stations, wheel and pad tagged, spawn enabled, LayoutVersion 2) and the old venue goes to
--              ServerStorage.Venue_Retired. Returns "cutover: 4519 parts moved by -1000, venue is now Venue" and the tag counts
--              (59 stations, 1 wheel, 1 pad).
-- Then Config.Venue.Layout must be "redesign" (it is the default since the cutover), save the place, publish.
-- The modules are loaded fresh by cloning them into a temp folder (a plugin `require` is cached until Studio restarts), and the
-- plugin's cached Config is brought up to the fresh one first so the dress uses today's numbers.

local MODE = "redress"

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local CS = game:GetService("CollectionService")
local old = SS:FindFirstChild("VenueV2Temp")
if old then
	old:Destroy()
end
local temp = Instance.new("Folder")
temp.Name = "VenueV2Temp"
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
		server.SignPlate,
		sh.ArcadeDressPlan,
		sh.ArcadeSignPlan,
		sh.PrizeHallPlan,
		sh.LobbyPlan,
		sh.WestWingPlan,
		sh.SkyClimbPlan,
		sh.SurfacePlan,
		sh.FurniturePlan,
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

local function fingerprint(root)
	local lines, n = {}, 0
	for _, d in root:GetDescendants() do
		n += 1
		local s = d:GetFullName():gsub("^.-VenueV2", "V") .. "|" .. d.ClassName
		if d:IsA("BasePart") then
			s ..= string.format(
				"|%.2f,%.2f,%.2f|%s|%s|%.2f|%.1f,%.1f,%.1f",
				d.Size.X,
				d.Size.Y,
				d.Size.Z,
				d.Color:ToHex(),
				tostring(d.Material),
				d.Transparency,
				d.Position.X,
				d.Position.Y,
				d.Position.Z
			)
		end
		table.insert(lines, s)
	end
	table.sort(lines)
	local h = 0
	for _, line in lines do
		for i = 1, #line do
			h = (h * 31 + string.byte(line, i)) % 2147483629
		end
	end
	return n, h
end

local result
if MODE == "redress" then
	local staged = workspace:FindFirstChild("VenueV2")
	if not staged then
		temp:Destroy()
		return "no Workspace.VenueV2"
	end
	local VenueLayout = require(temp.VenueLayout)
	local PHD = require(temp.PrizeHallDress)
	local ctx = { off = staged:GetAttribute("OffsetX") or Config.Venue.StagedOffsetX, layout = VenueLayout.get("redesign"), staged = true }
	local ok, err = pcall(function()
		PHD.dress(staged, ctx)
		PHD.finish(staged)
	end)
	local n, h = fingerprint(staged)
	result = ("redress ok=%s err=%s; VenueV2 is now %d / %d"):format(tostring(ok), tostring(err), n, h)
elseif MODE == "cutover" then
	local staged = workspace:FindFirstChild("VenueV2")
	if not staged then
		temp:Destroy()
		return "no Workspace.VenueV2"
	end
	local msg = require(temp.VenueV2).cutover(staged, { retireOld = true })
	local venue = workspace:FindFirstChild("Venue")
	result = table.concat({
		msg,
		"Workspace.Venue LayoutVersion=" .. tostring(venue and venue:GetAttribute("LayoutVersion")),
		"VenueV2 left: " .. tostring(workspace:FindFirstChild("VenueV2") ~= nil) .. "; Venue_Retired in ServerStorage: " .. tostring(
			SS:FindFirstChild("Venue_Retired") ~= nil
		),
		("tagged: stations %d, wheel %d, pad %d"):format(
			#CS:GetTagged(Config.Venue.StationTag),
			#CS:GetTagged(Config.Venue.WheelTag),
			#CS:GetTagged(Config.Venue.ChallengePadTag)
		),
	}, "\n")
else
	result = "unknown MODE"
end
temp:Destroy()
return result
