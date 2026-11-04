-- Bigger couches and poufs with seats (card show-lounge-couches), applied to the saved venue (execute_luau, datamodel_type "Edit"). The venue
-- lives in the place file, so the generators' change has to be made to it as well: this runs WestWingDress.dress again on Workspace.Venue,
-- which rebuilds the Show Lounge, Jam Rooms, Sky Climb and Back Hall dressing (couches at the tall-avatar size, a Seat part and a "Sit" prompt
-- for every place on them). Returns one string: the seats made per room and the stamped couch sizes.
-- Back up first (scripts/studio/README.md) and save + publish the place afterwards (Claude cannot). Running it twice changes nothing more.
-- The modules are cloned fresh into a temp folder (a plugin `require` is cached until Studio restarts), like arcade-floor.luau.

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local venue = workspace:FindFirstChild("Venue")
if not venue or not venue:FindFirstChild("ShowLounge") then
	return "no Workspace.Venue.ShowLounge"
end
local old = SS:FindFirstChild("WestWingSeatsTemp")
if old then
	old:Destroy()
end
local temp = Instance.new("Folder")
temp.Name = "WestWingSeatsTemp"
temp.Parent = SS
local server, sh = SSS.Server, RS.Shared
for _, source in
	{
		server.WestWingDress,
		server.SeatDress,
		server.VenueKit,
		server.SignPlate,
		sh.WestWingPlan,
		sh.SeatPlan,
		sh.SkyClimbPlan,
		sh.SurfacePlan,
		sh.SignStyle,
		sh.VenuePalette,
		sh.VenueStyle,
		sh.VenueBlockout,
		sh.VenueLayout,
		sh.Config,
	}
do
	source:Clone().Parent = temp
end
local ok, result = pcall(function()
	local Dress = require(temp.WestWingDress)
	local VenueLayout = require(temp.VenueLayout)
	return Dress.dress(venue, { off = 0, layout = VenueLayout.get("redesign"), staged = false })
end)
temp:Destroy()
if not ok then
	return "dress FAILED: " .. tostring(result)
end
local seats, byZone, sizes = 0, {}, {}
for _, d in venue:GetDescendants() do
	if d:IsA("Seat") and d:GetAttribute("CouchSeat") then
		seats += 1
		local zone = d:GetAttribute("Zone")
		byZone[zone] = (byZone[zone] or 0) + 1
	elseif d:IsA("Model") and d:GetAttribute("Template") == "LoungeCouch" and #sizes < 1 then
		local part = d:FindFirstChildWhichIsA("MeshPart", true)
		table.insert(sizes, d.Name .. " " .. tostring(part and part.Size))
	end
end
local parts = {}
for zone, n in byZone do
	table.insert(parts, zone .. "=" .. n)
end
return ("seats %d (%s); missing templates %s; a couch: %s"):format(seats, table.concat(parts, ", "), table.concat(result.missing or {}, ","), sizes[1] or "?")
