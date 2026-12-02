--!nonstrict
-- The player's settings (R-0083): three volumes, calm motion, the camera style and vibration, saved in profile.settings. Pure, so
-- Lune tests it. The server (SettingsService) and the client (PlayerSettings) both change settings only through applyPatch.
--
--  * new: the defaults. sanitize: a clean table from anything (a damaged or missing value is its default).
--  * applyPatch: all or nothing. A patch is a table of 1 to Config.Settings.MaxPatchKeys known keys with values of the right type;
--    a volume is a finite number (clamped to 0..1 and rounded to VolumeStep), a camera mode is one of CameraModes. One bad key
--    rejects the whole patch and the current table is never changed.
--  * calm: calm motion is the switch OR the Roblox Reduced Motion setting; the switch cannot turn the Roblox setting off.

local Config = require(script.Parent.Config)
local MogScript = require(script.Parent.MogScript)

local SettingsRules = {}

-- Every saved field and its type.
SettingsRules.Fields = {
	music = "number",
	sfx = "number",
	ambience = "number",
	calmMotion = "boolean",
	cameraMode = "string",
	haptics = "boolean",
}

function SettingsRules.new(): { [string]: any }
	local C = Config.Settings
	return {
		music = C.DefaultVolume,
		sfx = C.DefaultVolume,
		ambience = C.DefaultVolume,
		calmMotion = false,
		cameraMode = C.DefaultCameraMode,
		haptics = true,
	}
end

local function finite(v: any): boolean
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

-- A volume: clamped to 0..1 and rounded to the nearest VolumeStep (0.25 -> 0.3). Nil for a value that is not a finite number.
function SettingsRules.volume(v: any): number?
	if not finite(v) then
		return nil
	end
	local step = Config.Settings.VolumeStep
	local steps = math.floor(math.clamp(v, 0, 1) / step + 0.5)
	return math.clamp(math.floor(steps * step * 1000 + 0.5) / 1000, 0, 1)
end

function SettingsRules.isCameraMode(v: any): boolean
	return type(v) == "string" and table.find(Config.Settings.CameraModes, v) ~= nil
end

-- The clean value of one field, or nil when `v` is not valid for it.
local function clean(key: string, v: any): any
	local kind = SettingsRules.Fields[key]
	if kind == "number" then
		return SettingsRules.volume(v)
	elseif kind == "boolean" then
		return if type(v) == "boolean" then v else nil
	elseif kind == "string" then
		return if SettingsRules.isCameraMode(v) then v else nil
	end
	return nil
end

-- A clean settings table from anything: each valid field is kept (volumes rounded), every other field is its default, unknown
-- keys are dropped. Never returns `data` itself.
function SettingsRules.sanitize(data: any): { [string]: any }
	local out = SettingsRules.new()
	if type(data) ~= "table" then
		return out
	end
	for key in SettingsRules.Fields do
		local v = clean(key, rawget(data, key))
		if v ~= nil then
			out[key] = v
		end
	end
	return out
end

-- Checks a patch without applying it. Returns the clean patch (a new table) or nil and the reason.
function SettingsRules.checkPatch(patch: any): ({ [string]: any }?, string?)
	if type(patch) ~= "table" then
		return nil, "not a table"
	end
	local out = {}
	local count = 0
	for key, value in patch do -- stops at the first bad key, so a huge table costs at most MaxPatchKeys + 1 steps
		count += 1
		if count > Config.Settings.MaxPatchKeys then
			return nil, "too many keys"
		end
		if type(key) ~= "string" or SettingsRules.Fields[key] == nil then
			return nil, "unknown key"
		end
		local v = clean(key, value)
		if v == nil then
			return nil, "bad value for " .. key
		end
		out[key] = v
	end
	if count == 0 then
		return nil, "empty"
	end
	return out, nil
end

-- A new settings table: `current` (sanitized) with the patch applied. Nil and the reason when the patch is rejected; `current` is
-- never changed either way.
function SettingsRules.applyPatch(current: any, patch: any): ({ [string]: any }?, string?)
	local checked, why = SettingsRules.checkPatch(patch)
	if not checked then
		return nil, why
	end
	local out = SettingsRules.sanitize(current)
	for key, v in checked do
		out[key] = v
	end
	return out, nil
end

-- The keys whose values differ between two settings tables, as a patch (nil when nothing differs).
function SettingsRules.diff(from: any, to: any): { [string]: any }?
	local a, b = SettingsRules.sanitize(from), SettingsRules.sanitize(to)
	local out, any = {}, false
	for key in SettingsRules.Fields do
		if a[key] ~= b[key] then
			out[key] = b[key]
			any = true
		end
	end
	return if any then out else nil
end

-- Calm motion: the switch OR the Roblox setting.
function SettingsRules.calm(calmMotion: boolean?, device: boolean?): boolean
	return calmMotion == true or device == true
end

-- The CalmMotion attribute for the switch: true while on, nil while off. Never false, because UI.reducedMotion lets a false choice
-- win over the device setting (GameFxRules.calmMotion), and the switch must never turn the Roblox setting off.
function SettingsRules.calmAttribute(calmMotion: boolean?): boolean?
	return if calmMotion == true then true else nil
end

-- Ambience at 0 turns the beds off (Config.VenueAudio.OffAttribute): they stop instead of playing silently.
function SettingsRules.ambienceOff(settings: any): boolean
	return SettingsRules.sanitize(settings).ambience <= 0
end

-- The mode to give CameraDirector.setMode: nil for Auto (the director then picks), else the mode itself.
function SettingsRules.cameraFor(cameraMode: any): string?
	if cameraMode == "Auto" or not SettingsRules.isCameraMode(cameraMode) then
		return nil
	end
	return cameraMode
end

-- The saved camera mode for a director choice (nil is Auto).
function SettingsRules.cameraSetting(chosen: string?): string
	if chosen ~= nil and chosen ~= "Auto" and SettingsRules.isCameraMode(chosen) then
		return chosen
	end
	return "Auto"
end

-- The mode CameraDirector resolves for these settings: a chosen mode wins; Auto gives Calm when calm motion is on (the switch or
-- the Roblox setting), else Config.MogCutscene.DefaultMode.
function SettingsRules.resolvedCamera(settings: any, device: boolean?): string
	local s = SettingsRules.sanitize(settings)
	return MogScript.resolveMode(SettingsRules.cameraFor(s.cameraMode), SettingsRules.calm(s.calmMotion, device), Config.MogCutscene.DefaultMode)
end

-- The volume of each SoundGroup: { Music = 1, Sfx = 0.5, Ambience = 1 }.
function SettingsRules.groupVolumes(settings: any): { [string]: number }
	local s = SettingsRules.sanitize(settings)
	local out = {}
	for key, group in Config.Settings.Groups do
		out[group] = s[key]
	end
	return out
end

return SettingsRules
