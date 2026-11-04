-- The Arcade floor pass (2026-11-03), applied to the saved venue (execute_luau, datamodel_type "Edit"). The venue lives in the place file,
-- so the generators' changes have to be made to it as well; this does exactly what a rebuild now makes:
--   1. ArcadeDress.dressFloor: the pockets (rugs, lounges, snack stops, the party hub: Shared/ArcadeFloorPlan), the loop's LED dashes
--      (pitch 8, length 4: 147 dashes became 111) and the gold chevrons (one bar of each pair 0.04 higher) are rebuilt in
--      Workspace.Venue.Arcade.ArcadeDress; every other piece of the dressing is left alone
--   2. every reserved slot's plate becomes an invisible marker and every Lit_* inset is deleted (VenueV2.buildSlots); the claw slots'
--      plates stay the Prize Hall's plain platforms
--   2b. the aisle floor (Workspace.Venue.Aisles) is rebuilt by VenueV2.rebuildAisles: the loop is eight mitred legs, the spokes stop at
--      the ring, no two pieces overlap (the old strips were squares that poked past the ring's corners)
--   3. the lobby's floor trim sits 0.03 or more apart (LobbyPlan): threshold LEDs 0.28, runner edges 0.29, chevrons 0.275, compass bars
--      0.36 / 0.39 / 0.42 / 0.45
-- Set MODE: "apply" does all three (running it twice changes nothing more); "check" only reports what is out of date.
-- Back up first (scripts/studio/README.md) and save + publish the place afterwards (Claude cannot).
-- The modules are cloned fresh into a temp folder (a plugin `require` is cached until Studio restarts), like vr9-cutover.luau.

local MODE = "apply"

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local venue = workspace:FindFirstChild("Venue")
if not venue or not venue:FindFirstChild("Arcade") or not venue.Arcade:FindFirstChild("ArcadeDress") then
	return "no Workspace.Venue.Arcade.ArcadeDress"
end

-- 2 and 3 first: they need no modules -------------------------------------------------------------------------------
local out = {}
local markers, lit, claws = 0, 0, 0
local pending = 0
for _, d in venue.Arcade:GetDescendants() do
	if d:IsA("BasePart") and d:GetAttribute("Reserved") == true then
		if d:GetAttribute("GameType") == "Claw" then
			claws += 1 -- the Prize Hall's platform
		else
			if d.Transparency < 1 or d.CanCollide or d.CanQuery then
				pending += 1
			end
			if MODE == "apply" then
				d.Transparency = 1
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
			markers += 1
		end
	elseif d:IsA("BasePart") and string.sub(d.Name, 1, 13) == "Lit_Reserved_" then
		lit += 1
	end
end
if MODE == "apply" then
	for _, d in venue.Arcade:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 13) == "Lit_Reserved_" then
			d:Destroy()
		end
	end
end
table.insert(
	out,
	("reserved markers %d (claw platforms left alone: %d); %d still visible before this run; lit insets found %d%s"):format(
		markers,
		claws,
		pending,
		lit,
		if MODE == "apply" then " (deleted)" else ""
	)
)

local TRIM_Y = {
	Cafe_Led = 0.28,
	Food_Led = 0.28,
	Lip_Led = 0.28,
	Photo_Led = 0.28,
	Prize_Led = 0.28,
	RunnerEdge1 = 0.29,
	RunnerEdge2 = 0.29,
	Compass_EW = 0.39,
	Compass_D1 = 0.42,
	Compass_D2 = 0.45,
}
for k = 0, 4 do
	for side = 1, 2 do
		TRIM_Y[("Chevron%d_%d"):format(k, side)] = 0.275
	end
end
local moved, stale = 0, 0
local lobby = venue:FindFirstChild("Lobby") and venue.Lobby:FindFirstChild("LobbyDress")
for _, d in if lobby then lobby:GetDescendants() else {} do
	local y = TRIM_Y[d.Name]
	if y and d:IsA("BasePart") then
		if math.abs(d.Position.Y - y) > 0.001 then
			stale += 1
			if MODE == "apply" then
				d.CFrame = CFrame.new(d.Position.X, y, d.Position.Z) * d.CFrame.Rotation
				moved += 1
			end
		end
	end
end
table.insert(out, ("lobby trim parts out of date %d, moved %d"):format(stale, moved))

-- 1: the dressing --------------------------------------------------------------------------------------------------------
local led = venue.Arcade.ArcadeDress:FindFirstChild("Led")
local ledBefore = led and #led:GetChildren() or 0
if MODE == "apply" then
	local old = SS:FindFirstChild("ArcadeFloorTemp")
	if old then
		old:Destroy()
	end
	local temp = Instance.new("Folder")
	temp.Name = "ArcadeFloorTemp"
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
	-- the plugin's cached Config brought up to the fresh one (ArcadeDress reads Config.ArcadeSigns)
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
	local ok, result = pcall(function()
		local Dress = require(temp.ArcadeDress)
		local VenueLayout = require(temp.VenueLayout)
		local floor = Dress.dressFloor(venue, { off = 0, layout = VenueLayout.get("redesign"), staged = false })
		-- 4: the aisle floor as mitred, non-overlapping pieces (VenueBlockout.aisleBlocks)
		floor.aislePieces = require(temp.VenueV2).rebuildAisles(venue, VenueLayout.get("redesign"))
		return floor
	end)
	temp:Destroy()
	if not ok then
		table.insert(out, "dressFloor FAILED: " .. tostring(result))
	else
		table.insert(out, ("aisle floor rebuilt: %d parts in Aisles (pieces are mitred and do not overlap)"):format(result.aislePieces))
		local names = {}
		for _, p in result.pockets do
			table.insert(names, ("%s(%d)"):format(p.id, p.parts))
		end
		table.insert(
			out,
			("dressFloor: %d parts made by hand, %d meshes, %d BaseParts built (planned %d%s), missing templates [%s], unplaced %d; pockets %s"):format(
				result.parts,
				result.meshes,
				result.built,
				result.planned,
				if result.built == result.planned then "" else ": DIFFERENT, a template's real part count is not the plan's",
				table.concat(result.missing, ","),
				#result.unplaced,
				table.concat(names, " ")
			)
		)
	end
else
	table.insert(
		out,
		("LED dashes now %d (111 after the pass); Floor_ groups present: %s"):format(
			ledBefore,
			tostring(venue.Arcade.ArcadeDress:FindFirstChild("Floor_Rugs") ~= nil)
		)
	)
end
led = venue.Arcade.ArcadeDress:FindFirstChild("Led")
table.insert(out, ("LED dashes %d -> %d"):format(ledBefore, led and #led:GetChildren() or 0))
return table.concat(out, "\n")
