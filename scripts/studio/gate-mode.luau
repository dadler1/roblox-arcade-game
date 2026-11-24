--!nonstrict
-- Visual release gate (R-0055): the CLIENT half of gate mode. Run with execute_luau, datamodel_type "Client", during a playtest, after
-- the server half: game.ServerStorage.DevCommands:Invoke("gate", "on") in the Server datamodel (fixed avatar, frozen and hidden rigs).
-- It hides toasts (and keeps new ones hidden), hides the turning wheel showcase prizes and the walkers (a client glide moves them),
-- stops particle emitters (shimmer, sparks) and the camera stays where scripts/studio/gate-shots.luau put it.
-- MODE "restore" gives everything back. Studio only: it changes the playtest copy, never the place.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "on" -- "on" | "restore"
-- ----------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local on = MODE ~= "restore"

local function hideModel(model: Instance, hide: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

local function toastGuis()
	local list = {}
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and string.find(g.Name, "Toast", 1, true) then
			table.insert(list, g)
		end
	end
	return list
end

local count = { toasts = 0, showcase = 0, walkers = 0, emitters = 0 }
for _, g in toastGuis() do
	g.Enabled = not on
	count.toasts += 1
end
for _, m in CollectionService:GetTagged("WheelShowcaseModel") do
	hideModel(m, on)
	count.showcase += 1
end
local regulars = workspace:FindFirstChild("Regulars")
if regulars then
	hideModel(regulars, on)
	count.walkers = #regulars:GetChildren()
end
for _, d in workspace:GetDescendants() do
	if d:IsA("ParticleEmitter") then
		if on then
			if d:GetAttribute("GateOrigE") == nil then
				d:SetAttribute("GateOrigE", d.Enabled)
			end
			d.Enabled = false
		else
			local orig = d:GetAttribute("GateOrigE")
			if orig ~= nil then
				d.Enabled = orig
				d:SetAttribute("GateOrigE", nil)
			end
		end
		count.emitters += 1
	end
end
-- a toast made later stays hidden too (the Toasts gui is made once, but a quest toast may add a gui)
if on then
	playerGui.ChildAdded:Connect(function(c)
		if c:IsA("ScreenGui") and string.find(c.Name, "Toast", 1, true) then
			c.Enabled = false
		end
	end)
end
if not on then
	cam.CameraType = Enum.CameraType.Custom
end
return ("gate client %s: toasts %d, showcase %d, walkers %d, emitters %d"):format(
	if on then "on" else "restored",
	count.toasts,
	count.showcase,
	count.walkers,
	count.emitters
)
