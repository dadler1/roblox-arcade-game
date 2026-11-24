--!nonstrict
-- Visual release gate (R-0055, VG1): puts the Client camera at a fixed place for one golden shot, or gives it back.
-- Run with execute_luau, datamodel_type "Client", during a playtest. Take the picture afterwards with screen_capture.
-- Why a fixed camera: the game camera drifts between runs, so the 3D world behind a menu would differ in every set and the diff
-- would flag every screen shot. Set the camera the same way before EVERY shot of a set, screens included.
-- Fill CONFIG from the shot in tests/golden-shots.json ("zone", "eye", "look"): EYE and LOOK are offsets in studs from the floor
-- surface at the centre of the zone, so a shot still works when the layout moves. A screen shot (a menu or the HUD) uses the Lobby
-- values of the first venue view. MODE "restore" gives the camera back to the game. Studio only: it changes the playtest camera only.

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
-- a zone is a Folder or a Model: stand on its Floor part when it has one, else on the lowest point of its parts
local floor = nil
for _, f in zone:GetDescendants() do
	if f.Name == "Floor" and f:IsA("BasePart") then -- not a Model named Floor (LobbyDress has one)
		floor = f
		break
	end
end
local base: Vector3
if floor then
	base = Vector3.new(floor.Position.X, floor.Position.Y + floor.Size.Y / 2, floor.Position.Z)
else
	local mn, mx
	for _, p in zone:GetDescendants() do
		if p:IsA("BasePart") then
			mn = if mn then mn:Min(p.Position) else p.Position
			mx = if mx then mx:Max(p.Position) else p.Position
		end
	end
	if not mn then
		return "zone " .. ZONE .. " has no parts"
	end
	base = Vector3.new((mn.X + mx.X) / 2, mn.Y, (mn.Z + mx.Z) / 2)
end
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(base + EYE, base + LOOK)
cam.FieldOfView = 70
return ("camera at %s looking at %s"):format(tostring(base + EYE), tostring(base + LOOK))
