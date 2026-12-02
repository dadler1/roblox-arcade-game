-- The sound pack's mixing rules (R-0080): the pitch change on repeats, the rise of a quick run, the group volume clamp, the ten new
-- sound names (each with a library comment or a stand-in), the volume ceiling and the three SoundGroups. Sfx makes Instances, so it
-- is read as source; the maths is in shared/SoundMix (pure).

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local SoundMix = t.load("src/shared/SoundMix.luau")
	local S = Config.Sound
	local sfx = fs.readFile("src/client/Sfx.luau")

	-- criterion 4: pitch
	do
		local seen = {}
		local count = 0
		local lo, hi = math.huge, -math.huge
		for _ = 1, 100 do
			local p = SoundMix.pitch(nil)
			lo, hi = math.min(lo, p), math.max(hi, p)
			if not seen[p] then
				seen[p] = true
				count += 1
			end
		end
		t.check("no caller pitch: 100 rolls stay in 0.94 to 1.06", lo >= 0.94 - 1e-9 and hi <= 1.06 + 1e-9)
		t.check("100 rolls give at least 10 different pitches", count >= 10)
		t.near("roll 0 gives the bottom of the range", SoundMix.pitch(nil, 0), 0.94, 1e-9)
		t.near("roll 1 gives the top of the range", SoundMix.pitch(nil, 1), 1.06, 1e-9)
		t.equal("a caller pitch is unchanged", SoundMix.pitch(0.6), 0.6)
		t.equal("a caller pitch of 1.2 is unchanged", SoundMix.pitch(1.2, 0.3), 1.2)
	end

	-- criterion 4: rise
	do
		local state = nil
		local pitch
		pitch, state = SoundMix.rise(state, 10)
		t.equal("the first sound of a run is at 1", pitch, 1)
		pitch, state = SoundMix.rise(state, 10.1)
		t.near("the second is 0.02 higher", pitch, 1.02, 1e-9)
		pitch, state = SoundMix.rise(state, 10.2)
		t.near("the third is 0.04 higher", pitch, 1.04, 1e-9)
		for i = 1, 20 do
			pitch, state = SoundMix.rise(state, 10.2 + i * 0.1)
		end
		t.near("the rise stops at 1.2", pitch, 1.2, 1e-9)
		pitch, state = SoundMix.rise(state, 20)
		t.equal("a pause of 0.8 s and more starts again at 1", pitch, 1)
		pitch, state = SoundMix.rise(state, 20.75)
		t.near("just under 0.8 s still continues the run", pitch, 1.02, 1e-9)
	end

	-- criterion 5: group volume and names
	t.equal("a volume above 1 is clamped to 1", SoundMix.clampVolume(3), 1)
	t.equal("a volume below 0 is clamped to 0", SoundMix.clampVolume(-2), 0)
	t.equal("a volume of 0.4 stays", SoundMix.clampVolume(0.4), 0.4)
	t.equal("a non-number becomes the default 1", SoundMix.clampVolume("loud"), 1)
	t.equal("NaN becomes the default 1", SoundMix.clampVolume(0 / 0), 1)
	t.deepEqual("the three groups", SoundMix.Groups, { "Music", "Sfx", "Ambience" })
	t.check("Music, Sfx and Ambience are groups", SoundMix.isGroup("Music") and SoundMix.isGroup("Sfx") and SoundMix.isGroup("Ambience"))
	t.check("an unknown name is not a group", not SoundMix.isGroup("Voices"))
	for _, name in SoundMix.Groups do
		t.equal(name .. " starts at volume 1", S.Groups[name], 1)
	end
	t.check("Sfx.setGroupVolume ignores an unknown group", sfx:find("local g = groups[name]\n\tif not g then\n\t\treturn", 1, true) ~= nil)
	t.check("Sfx.setGroupVolume clamps through SoundMix", sfx:find("SoundMix.clampVolume(value)", 1, true) ~= nil)
	t.check("Sfx makes Mix with the groups", sfx:find('mix.Name = "Mix"', 1, true) ~= nil and sfx:find('Instance.new("SoundGroup")', 1, true) ~= nil)
	t.check("each clone goes to the Sfx group", sfx:find("s.SoundGroup = groups.Sfx", 1, true) ~= nil)
	t.check(
		"Sfx reads the ceiling and the gap from Config",
		sfx:find("Config.Sound.BaseVolume", 1, true) ~= nil and sfx:find("Config.Sound.MinGap", 1, true) ~= nil
	)
	t.check("a clone that never ends is removed by Debris", sfx:find("Debris:AddItem(s,", 1, true) ~= nil)
	t.check("Sfx.stop exists for the claw motor", sfx:find("function Sfx.stop", 1, true) ~= nil)

	-- criterion 1: the ten names
	local effects = sfx:match("local IDS = {(.-)\n}") or ""
	for _, name in { "UiTap", "UiBack", "RewardBig", "LegendaryStinger", "WinJingle", "LoseSting", "ClawMotor", "ClawGrab", "CapsuleCrack", "Equip" } do
		local comment = effects:match("\n\t" .. name .. " = %d+,%s*%-%-([^\n]*)")
		local standIn = S.StandIns[name]
		local ok = comment ~= nil and (comment:find("Pro Sound Effects", 1, true) ~= nil or comment:find("Daily Sounds", 1, true) ~= nil)
		if not ok and standIn then
			ok = effects:find("\n\t" .. standIn .. " = %d+") ~= nil
		end
		t.check(name .. " has a library comment or a stand-in that exists", ok)
	end
	for name, standIn in S.StandIns do
		t.check("stand-in " .. name .. " names an existing sound", effects:find("\n\t" .. standIn .. " = %d+") ~= nil)
	end

	-- criterion 6: nothing above the ceiling
	t.check("the ceiling is 0.6", S.BaseVolume <= 0.6)
	local function scan(label: string, tbl: any)
		for key, value in tbl do
			if type(value) == "table" then
				scan(label .. "." .. key, value)
			elseif type(value) == "number" and key:find("Volume") and not key:find("Min") then
				t.check(label .. "." .. key .. " is at or under 0.6", value <= 0.6)
			end
		end
	end
	scan("Config.Sound", S)
	for key, value in Config.ClawReveal.Volumes do
		t.check("Config.ClawReveal.Volumes." .. key .. " is at or under 0.6", value <= 0.6)
	end
	for _, file in { "src/client/Results.luau", "src/client/WheelMenu.luau", "src/client/Menus.luau", "src/client/UI.luau" } do
		for call, volume in fs.readFile(file):gmatch('Sfx%.play%("(%w+)", ([%d%.]+)') do
			t.check(file .. " " .. call .. " plays at " .. volume .. ", at or under 0.6", tonumber(volume) <= 0.6)
		end
	end

	-- criterion 11 and the group routing of the beds
	local ambient = fs.readFile("src/client/AmbientAudio.luau")
	t.check("AmbientAudio makes no SoundGroup", ambient:find('Instance.new("SoundGroup")', 1, true) == nil)
	t.check("the beds go to Ambience (Music for a music bed)", ambient:find('"Music" else "Ambience"', 1, true) ~= nil)
	t.check(
		"the Sfx API for R-0083 exists",
		sfx:find("function Sfx.setGroupVolume", 1, true) ~= nil
			and sfx:find("function Sfx.getGroupVolume", 1, true) ~= nil
			and sfx:find("function Sfx.group", 1, true) ~= nil
	)

	-- criterion 9: close, equip, take-off
	t.check("UI.closeButton plays UiBack", fs.readFile("src/client/UI.luau"):find('play("UiBack", Config.Sound.CloseVolume)', 1, true) ~= nil)
	local menus = fs.readFile("src/client/Menus.luau")
	t.check("a pet wear plays Equip", menus:find('Sfx.play("Equip", Config.Sound.EquipVolume)', 1, true) ~= nil)
	t.check("a take-off plays UiBack", menus:find('Sfx.play("UiBack", Config.Sound.CloseVolume)', 1, true) ~= nil)
end
