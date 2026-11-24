--!nonstrict
-- Visual release gate (R-0055, VG1): puts the Client camera at a venue view for one golden shot, or gives it back.
-- Run with execute_luau, datamodel_type "Client", during a playtest. Take the picture afterwards with screen_capture.
-- Fill CONFIG from the shot in tests/golden-shots.json ("zone", "eye", "look"): EYE and LOOK are offsets in studs from the centre of the
-- zone's floor, so a shot still works when the layout moves. MODE "restore" gives the camera back to the game. Studio only: it changes
-- the playtest camera and nothing else.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "view" -- "view" | "restore"
local ZONE = "Lobby"
local EYE = Vector3.new(0, 5.5, 0)
local LOOK = Vector3.new(0, 5, -40)
-- ----------------------------------------------------------------------------------------------------------------------

local cam = workspace.CurrentCamera

if MODE == "restore" then
	cam.CameraType = Enum.CameraType.Custom
	return "camera restored"
end

local zone = nil
for _, name in { "Venue", "VenueV2" } do
	local root = workspace:FindFirstChild(name)
	zone = zone or (root and root:FindFirstChild(ZONE, true))
end
if not zone then
	return "no zone named " .. ZONE
end
local centre: Vector3
if zone:IsA("BasePart") then
	centre = zone.Position
else
	local floor = zone:FindFirstChild("Floor", true)
	centre = if floor and floor:IsA("BasePart") then floor.Position else (zone :: any):GetPivot().Position
end
-- the floor's top is the walking level: stand 5.5 studs above the floor's surface when the floor is a part
local base = Vector3.new(centre.X, centre.Y, centre.Z)
if zone:FindFirstChild("Floor", true) and zone:FindFirstChild("Floor", true):IsA("BasePart") then
	base = Vector3.new(centre.X, centre.Y + zone:FindFirstChild("Floor", true).Size.Y / 2, centre.Z)
end
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(base + EYE, base + LOOK)
cam.FieldOfView = 70
return ("camera at %s looking at %s"):format(tostring(base + EYE), tostring(base + LOOK))
