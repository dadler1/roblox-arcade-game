--!nonstrict
-- The player's settings on this client (R-0083): get, set, onChanged and ready. A change applies at once, in the same frame (the
-- SoundGroup volumes, the CalmMotion, AmbienceOff and HapticsOff attributes, the haptics switch, the camera style), before the server
-- hears of it. Changes go to the server through SaveSettings, at most once every Config.Settings.SendGapSeconds and with only the
-- latest values. The saved values arrive with the first Profile push (State); later pushes do not change them, because only this
-- client changes them. The rules are shared/SettingsRules.

local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Net = require(game.ReplicatedStorage.Shared.Net)
local SettingsRules = require(game.ReplicatedStorage.Shared.SettingsRules)
local CameraDirector = require(script.Parent.CameraDirector)
local Haptics = require(script.Parent.Haptics)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)

local PlayerSettings = {}

local current = SettingsRules.new()
local isReady = false
local listeners: { (any) -> () } = {}
local unsent: { [string]: any }? = nil
local lastSent = -math.huge
local sendQueued = false
local loadConn: RBXScriptConnection? = nil

local function apply()
	for group, volume in SettingsRules.groupVolumes(current) do
		Sfx.setGroupVolume(group, volume)
	end
	local player = Players.LocalPlayer
	if player then
		player:SetAttribute(Config.Settings.CalmAttribute, SettingsRules.calmAttribute(current.calmMotion))
		player:SetAttribute(Config.VenueAudio.OffAttribute, if SettingsRules.ambienceOff(current) then true else nil)
		player:SetAttribute(Config.Settings.HapticsOffAttribute, if current.haptics then nil else true)
	end
	Haptics.setEnabled(current.haptics)
	CameraDirector.setMode(SettingsRules.cameraFor(current.cameraMode))
end

local function fire()
	local copy = table.clone(current)
	for _, fn in listeners do
		task.spawn(fn, copy)
	end
end

local function send()
	sendQueued = false
	if not unsent then
		return
	end
	local patch = unsent
	unsent = nil
	lastSent = os.clock()
	Net.event("SaveSettings"):FireServer(patch)
end

local function queueSend(patch: { [string]: any })
	unsent = unsent or {}
	for key, v in patch do
		(unsent :: any)[key] = v
	end
	if sendQueued or not isReady then
		return -- before the saved values arrive nothing is sent (the server has no profile yet): fromProfile sends `unsent` then
	end
	sendQueued = true
	local wait = lastSent + Config.Settings.SendGapSeconds - os.clock()
	if wait <= 0 then
		task.defer(send) -- one call for every change made in this frame
	else
		task.delay(wait, send)
	end
end

-- A copy of the settings in force.
function PlayerSettings.get(): { [string]: any }
	return table.clone(current)
end

-- True once the saved values have arrived.
function PlayerSettings.ready(): boolean
	return isReady
end

-- Changes some settings: { sfx = 0.5 } or { cameraMode = "Calm", calmMotion = true }. Applies at once and saves. False (nothing
-- changed) for a patch SettingsRules rejects.
function PlayerSettings.set(patch: { [string]: any }): boolean
	local nextSettings = SettingsRules.applyPatch(current, patch)
	if not nextSettings then
		return false
	end
	local changed = SettingsRules.diff(current, nextSettings)
	if not changed then
		return true
	end
	current = nextSettings
	apply()
	queueSend(changed)
	fire()
	return true
end

-- Calls fn(settings) after every change, the arrival of the saved values included.
function PlayerSettings.onChanged(fn: (any) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

local function fromProfile()
	if isReady then
		return
	end
	local profile = State.profile
	if type(profile) ~= "table" or type(profile.settings) ~= "table" then
		return
	end
	isReady = true
	-- A change made before the push arrived is kept on top of the saved values.
	current = SettingsRules.sanitize(profile.settings)
	if loadConn then
		loadConn:Disconnect()
		loadConn = nil
	end
	if unsent then
		current = SettingsRules.applyPatch(current, unsent) or current
	end
	apply()
	fire()
	if unsent then
		queueSend({}) -- the changes made before the push go to the server now
	end
end

function PlayerSettings.start()
	apply() -- the defaults until the saved values arrive
	loadConn = State.changed:Connect(fromProfile)
	fromProfile()
end

return PlayerSettings
