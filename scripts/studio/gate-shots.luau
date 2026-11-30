--!nonstrict
-- Visual release gate (R-0055, VG1): puts the Client camera at a fixed place for one golden shot, or gives it back.
-- Run with execute_luau, datamodel_type "Client", during a playtest. Take the picture afterwards with screen_capture.
-- Why a fixed camera: the game camera drifts between runs, so the 3D world behind a menu would differ in every set and the diff
-- would flag every screen shot. Set the camera the same way before EVERY shot of a set, screens included.
-- Fill CONFIG from the shot in tests/golden-shots.json ("zone", "base", "eye", "look"): BASE is the shot's fixed anchor, a floor point
-- in world studs, and EYE and LOOK are offsets from it. The anchor is data, so a new prop never moves a camera (R-0058; before, the
-- anchor came from the zone's parts). A screen shot (a menu or the HUD) uses the Lobby values of the first venue view. ZONE only
-- checks that the room exists. MODE "restore" gives the camera back to the game. Studio only: it changes the playtest camera only.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "view" -- "view" | "restore"
local ZONE = "Lobby"
local BASE = Vector3.new(100, 0, 188)
local EYE = Vector3.new(0, 9, 0)
local LOOK = Vector3.new(0, 4, -50)
-- ----------------------------------------------------------------------------------------------------------------------

local CAMERA_STEP = "GateCamera" -- the render step that pins the camera (gate-mode.luau "restore" removes it too)

local RunService = game:GetService("RunService")
local cam = workspace.CurrentCamera
RunService:UnbindFromRenderStep(CAMERA_STEP)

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
local target = CFrame.lookAt(BASE + EYE, BASE + LOOK)
-- the game gives the camera back to Custom after a capture or a move, so a render step holds it until the next call
local function pin()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = target
	cam.FieldOfView = 70
end
pin()
RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Camera.Value + 1, pin)
return ("camera at %s looking at %s"):format(tostring(BASE + EYE), tostring(BASE + LOOK))
