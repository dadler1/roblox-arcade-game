-- The settings panel's rules (R-0083, docs/cards/settings-panel.md): the patch and sanitizer (A8), the calm-motion OR and its single
-- reader (A5, A6), the camera mapping (A7), the groups and the Ambience switch (A1 to A4, read as source where the code makes
-- Instances), and the panel's layout numbers (A12). The remote is covered by tests/scenarios/settings.scenario.luau.

local fs = require("@lune/fs")

return function(t)
	t.tag("settings")
	local Config = t.load("src/shared/Config.luau")
	local SettingsRules = t.load("src/shared/SettingsRules.luau")
	local GameFxRules = t.load("src/shared/GameFxRules.luau")
	local C = Config.Settings

	local defaults = { music = 1, sfx = 1, ambience = 1, calmMotion = false, cameraMode = "Auto", haptics = true }

	-- Config ------------------------------------------------------------------------------------------------------------------------
	t.deepEqual("the groups are Music, Sfx and Ambience", C.Groups, { music = "Music", sfx = "Sfx", ambience = "Ambience" })
	t.deepEqual("the camera modes", C.CameraModes, { "Auto", "Full", "Calm", "Off" })
	t.equal("the calm attribute is the one UI.reducedMotion reads", C.CalmAttribute, "CalmMotion")
	t.equal("and the hit-feel card names the same", Config.HitFeel.CalmMotionAttribute, C.CalmAttribute)
	t.equal("the vibration attribute is the one Haptics reads", C.HapticsOffAttribute, Config.HitFeel.HapticsOffAttribute)
	t.equal("the Music row is hidden while no music plays", C.ShowMusic, false)
	local fieldCount = 0
	for _ in SettingsRules.Fields do
		fieldCount += 1
	end
	t.check("a merged pending patch always passes the key count (MaxPatchKeys >= fields)", C.MaxPatchKeys >= fieldCount)
	t.equal("one patch can carry every field, and no more", C.MaxPatchKeys, fieldCount)

	-- A8: sanitize and applyPatch -----------------------------------------------------------------------------------------------------
	t.deepEqual("new is the defaults", SettingsRules.new(), defaults)
	t.deepEqual("sanitize(nil) is the defaults", SettingsRules.sanitize(nil), defaults)
	t.deepEqual("sanitize keeps valid values", SettingsRules.sanitize({ music = 0.5, cameraMode = "Off" }).cameraMode, "Off")
	t.equal("a volume is rounded to a step", SettingsRules.volume(0.44), 0.4)
	t.equal("0.25 rounds up to 0.3", SettingsRules.volume(0.25), 0.3)
	t.equal("a volume above 1 is clamped", SettingsRules.volume(5), 1)
	t.equal("a volume below 0 is clamped", SettingsRules.volume(-0.3), 0)
	t.equal("NaN is no volume", SettingsRules.volume(0 / 0), nil)
	t.equal("inf is no volume", SettingsRules.volume(math.huge), nil)
	t.equal("-inf is no volume", SettingsRules.volume(-math.huge), nil)
	t.equal("a string is no volume", SettingsRules.volume("0.5"), nil)
	for i = 0, 10 do
		local v = SettingsRules.volume(i / 10)
		t.check("step " .. i .. " is exact to 3 places", v == math.floor(v * 1000 + 0.5) / 1000)
	end

	local current = SettingsRules.new()
	local snapshot = table.clone(current)
	local nextSettings = SettingsRules.applyPatch(current, { sfx = 0.37, cameraMode = "Calm" })
	t.equal("a patch sets a volume (rounded)", nextSettings.sfx, 0.4)
	t.equal("and the camera", nextSettings.cameraMode, "Calm")
	t.equal("other fields keep their value", nextSettings.music, 1)
	t.deepEqual("the current table is never changed", current, snapshot)
	t.equal("a volume of 9 is clamped to 1", SettingsRules.applyPatch(current, { music = 9 }).music, 1)
	t.equal("a volume of -2 is clamped to 0", SettingsRules.applyPatch(current, { music = -2 }).music, 0)

	local rejects = {
		{ "nil", nil },
		{ "a number", 5 },
		{ "an empty table", {} },
		{ "NaN", { sfx = 0 / 0 } },
		{ "inf", { sfx = math.huge } },
		{ "a string volume", { sfx = "0.5" } },
		{ "a number for calm motion", { calmMotion = 1 } },
		{ "a string for haptics", { haptics = "off" } },
		{ "a bad camera mode", { cameraMode = "Spin" } },
		{ "a camera mode in lower case", { cameraMode = "calm" } },
		{ "a number camera mode", { cameraMode = 2 } },
		{ "an unknown key", { sfx = 0.5, tickets = 1000 } },
		{ "a number key", { [1] = 0.5 } },
		{ "a table value", { sfx = { 0.5 } } },
		{ "seven keys", { music = 1, sfx = 1, ambience = 1, calmMotion = true, cameraMode = "Off", haptics = true, extra = 1 } },
	}
	for _, case in rejects do
		local out, why = SettingsRules.applyPatch(current, case[2])
		t.check("rejects " .. case[1], out == nil and type(why) == "string")
	end
	t.deepEqual("a rejected patch changed nothing", current, snapshot)
	t.check("one bad key rejects the whole patch (no partial apply)", SettingsRules.applyPatch(current, { sfx = 0.2, cameraMode = "Spin" }) == nil)
	local all = SettingsRules.applyPatch(current, { music = 0, sfx = 0, ambience = 0, calmMotion = true, cameraMode = "Off", haptics = false })
	t.check("a patch with every field is accepted", all ~= nil and all.haptics == false)
	do
		local big = {}
		for i = 1, 100000 do
			big[i] = i
		end
		t.check("a huge table is rejected", SettingsRules.applyPatch(current, big) == nil)
	end
	t.equal("diff finds the changed keys", SettingsRules.diff(current, all).cameraMode, "Off")
	t.equal("diff of equal tables is nil", SettingsRules.diff(current, SettingsRules.new()), nil)

	-- A5: calm motion is the switch OR the Roblox setting, as UI.reducedMotion composes it ----------------------------------------
	local function reduced(switchOn: boolean, device: boolean): boolean
		local attribute = SettingsRules.calmAttribute(switchOn) -- what PlayerSettings sets: true or nil
		return SettingsRules.calm(attribute == true, GameFxRules.calmMotion(nil, false, device))
	end
	t.equal("neither: not calm", reduced(false, false), false)
	t.equal("switch only: calm", reduced(true, false), true)
	t.equal("Roblox only: calm", reduced(false, true), true)
	t.equal("both: calm", reduced(true, true), true)
	t.equal("the attribute is never false", SettingsRules.calmAttribute(false), nil)
	t.equal("the attribute is true while on", SettingsRules.calmAttribute(true), true)

	local ui = fs.readFile("src/client/UI.luau")
	t.check(
		"UI.reducedMotion ORs the switch with the device setting",
		ui:find("return SettingsRules.calm(choice == true, GameFxRules.calmMotion(nil, dev, GuiService.ReducedMotionEnabled))", 1, true) ~= nil
	)

	-- A6: one client reader of GuiService.ReducedMotionEnabled -----------------------------------------------------------------------
	do
		local readers = {}
		local function walk(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					walk(path)
				elseif name:match("%.luau$") then
					local src = fs.readFile(path)
					-- comments do not count
					local code = src:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
					if code:find("ReducedMotionEnabled", 1, true) then
						table.insert(readers, path)
					end
				end
			end
		end
		walk("src/client")
		t.deepEqual("only UI.luau reads ReducedMotionEnabled", readers, { "src/client/UI.luau" })
		for _, name in { "CameraDirector", "FirstHint", "ListSettle", "Menus", "Pointer", "VenueWheel" } do
			local src = fs.readFile("src/client/" .. name .. ".luau")
			t.check(name .. " asks UI.reducedMotion", src:find("UI.reducedMotion", 1, true) ~= nil)
		end
	end

	-- A7: camera ------------------------------------------------------------------------------------------------------------------
	local default = Config.MogCutscene.DefaultMode
	t.equal("Auto gives the director nil", SettingsRules.cameraFor("Auto"), nil)
	t.equal("a bad mode gives nil", SettingsRules.cameraFor("Spin"), nil)
	for _, mode in { "Full", "Calm", "Off" } do
		t.equal(mode .. " is passed on", SettingsRules.cameraFor(mode), mode)
		t.equal(mode .. " resolves to itself, calm or not", SettingsRules.resolvedCamera({ cameraMode = mode, calmMotion = true }, true), mode)
		t.equal("the director's " .. mode .. " is saved as " .. mode, SettingsRules.cameraSetting(mode), mode)
	end
	t.equal("the director's nil is saved as Auto", SettingsRules.cameraSetting(nil), "Auto")
	t.equal("Auto with calm motion on gives Calm", SettingsRules.resolvedCamera({ cameraMode = "Auto", calmMotion = true }, false), "Calm")
	t.equal("Auto with Roblox Reduced Motion gives Calm", SettingsRules.resolvedCamera({ cameraMode = "Auto" }, true), "Calm")
	t.equal("Auto with neither gives the default", SettingsRules.resolvedCamera({ cameraMode = "Auto" }, false), default)
	local director = fs.readFile("src/client/CameraDirector.luau")
	t.check("CameraDirector's Auto asks UI.reducedMotion", director:find("pcall(UI.reducedMotion)", 1, true) ~= nil)

	-- A1 to A4: groups, routing, Ambience off, applied at once -------------------------------------------------------------------
	local volumes = SettingsRules.groupVolumes({ music = 0.2, sfx = 0.5, ambience = 0 })
	t.deepEqual("each group gets its saved volume", volumes, { Music = 0.2, Sfx = 0.5, Ambience = 0 })
	t.equal("Ambience 0 turns the beds off", SettingsRules.ambienceOff({ ambience = 0 }), true)
	t.equal("Ambience 0.1 keeps them on", SettingsRules.ambienceOff({ ambience = 0.1 }), false)
	t.equal("Effects 0 does not turn the beds off", SettingsRules.ambienceOff({ sfx = 0, ambience = 1 }), false)

	local sfx = fs.readFile("src/client/Sfx.luau")
	t.check("every Sfx.play clone goes to the Sfx group", sfx:find("s.SoundGroup = groups.Sfx", 1, true) ~= nil)
	local ambient = fs.readFile("src/client/AmbientAudio.luau")
	t.check(
		"each bed goes to the Ambience group (music-kind beds to Music)",
		ambient:find('sound.SoundGroup = Sfx.group(if AudioBeds.Beds[id].kind == "music" then "Music" else "Ambience")', 1, true) ~= nil
	)
	t.check("the beds stop on the AmbienceOff attribute", ambient:find("player:GetAttribute(cfg.OffAttribute) == true", 1, true) ~= nil)

	local ps = fs.readFile("src/client/PlayerSettings.luau")
	local setBody = ps:match("function PlayerSettings%.set%(.-\nend\n") or ""
	local applyAt = setBody:find("apply()", 1, true)
	local sendAt = setBody:find("queueSend(changed)", 1, true)
	t.check("set applies the change before it is sent (A4: no wait for the server)", applyAt ~= nil and sendAt ~= nil and applyAt < sendAt)
	t.check("apply sets each group volume", ps:find("Sfx.setGroupVolume(group, volume)", 1, true) ~= nil)
	t.check("apply sets the calm attribute through calmAttribute", ps:find("SettingsRules.calmAttribute(current.calmMotion)", 1, true) ~= nil)
	t.check("apply sets AmbienceOff", ps:find("Config.VenueAudio.OffAttribute, if SettingsRules.ambienceOff(current)", 1, true) ~= nil)
	t.check("apply switches haptics", ps:find("Haptics.setEnabled(current.haptics)", 1, true) ~= nil)
	t.check("apply sets the camera", ps:find("CameraDirector.setMode(SettingsRules.cameraFor(current.cameraMode))", 1, true) ~= nil)
	t.check("the saved values come from the first push only", ps:find("if isReady then\n\t\treturn", 1, true) ~= nil)
	t.check("nothing is sent before the saved values arrive", ps:find("if sendQueued or not isReady then", 1, true) ~= nil)
	t.check("the changes made before the push are sent after it", ps:find("queueSend({})", 1, true) ~= nil)
	t.check("the load listener is disconnected after the first load", ps:find("loadConn:Disconnect()", 1, true) ~= nil)
	local service = fs.readFile("src/server/SettingsService.luau")
	t.check("the server ignores a save after the player left", service:find("if player.Parent == nil then\n\t\treturn", 1, true) ~= nil)
	t.check(
		"the server flushes pending patches on BindToClose",
		service:find("game:BindToClose(function()\n\t\tfor player in table.clone(state) do\n\t\t\tflush(player)", 1, true) ~= nil
	)
	t.check("changes are sent with the gap from Config", ps:find("Config.Settings.SendGapSeconds", 1, true) ~= nil)

	local mog = fs.readFile("src/client/Mog.luau")
	t.check("the Mog menu's camera button saves through PlayerSettings", mog:find("PlayerSettings.set({ cameraMode =", 1, true) ~= nil)
end
