--!nonstrict
-- Sound check (R-0080, card pack docs/cards/sound-pack.md). Run with execute_luau, datamodel_type "Client", DURING a playtest: edit the
-- CONFIG block and paste the file as the code (loadstring is off in a playtest). Not run in the build session (no Studio); the PO
-- or the verifier runs it. Evidence goes to reports/<date>-sound-pack/<mode>.json.
--
-- MODE "audition": plays the 10 new sounds one after the other, 1.6 s apart, so Daniel hears each one on a phone speaker (device
--   simulator) and names swaps. Returns the list with the Sound ids. Do not call another tool while it runs.
-- MODE "groups": checks SoundService.Mix (Music, Sfx, Ambience), the group of every Sfx clone and bed, and setGroupVolume clamps.
-- MODE "results" | "claw" | "menus": starts a background log of every Sound that appears in SoundService.Sfx (name, volume, pitch, group, time),
--   then you trigger the beat (a finished match, a claw reveal, a pet wear and take-off and a close X) and call MODE "read".
--   claw: also press Skip at 1.2 s in one run and close at 1.5 s in another (the motor must stop within 0.15 s: "read" counts the
--   ClawMotor Sounds left 0.3 s after the stop).
-- MODE "read": prints the log, the order the pack expects for that beat and the ClawMotor Sounds left in SoundService.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "groups" -- "audition" | "groups" | "results" | "claw" | "menus" | "read"
local RARITY = "Common" -- claw: the rarity you will reveal (the expected order depends on it)
local EXPECT_AFTER = 0.3 -- claw: seconds after Skip or close before the motor count is read
-- -----------------------------------------------------------------------------------------------------------------------

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local Sfx = require(player.PlayerScripts:WaitForChild("Client"):WaitForChild("Sfx"))

local NEW = { "UiTap", "UiBack", "RewardBig", "LegendaryStinger", "WinJingle", "LoseSting", "ClawMotor", "ClawGrab", "CapsuleCrack", "Equip" }

local EXPECT = {
	claw = {
		Common = { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect" },
		Rare = { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect" },
		Epic = { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect", "RewardBig" },
		Legendary = { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "LegendaryStinger", "Collect" },
	},
	results = { "WinJingle", "UiTap", "Collect" }, -- a win: the jingle, ticks (for 7 or more tickets), one catch. A loss: LoseSting. A spent pool: nothing
	menus = { "UiTap", "Equip", "UiBack" }, -- a section tap or a pet tap, the wear, then the take-off and the X
}

local function motorsLeft(): number
	local n = 0
	for _, d in SoundService:GetDescendants() do
		if d:IsA("Sound") and d.Name == "ClawMotor" and d.Parent and d.Parent.Name == "Sfx" and d.IsPlaying then
			n += 1
		end
	end
	return n
end

local function names(list)
	local out = {}
	for _, e in list do
		table.insert(out, e.name)
	end
	return out
end

if MODE == "audition" then
	local out = {}
	for _, name in NEW do
		local sound = Sfx.play(name)
		table.insert(out, { name = name, id = sound and sound.SoundId or "no sound (stand-in missing)" })
		task.wait(1.6)
	end
	return HttpService:JSONEncode(out)
elseif MODE == "groups" then
	local mix = SoundService:FindFirstChild("Mix")
	local report = { mix = mix ~= nil, groups = {}, sfxClones = {}, beds = {}, ok = true }
	for _, name in { "Music", "Sfx", "Ambience" } do
		local g = mix and mix:FindFirstChild(name)
		report.groups[name] = g and g.Volume or "missing"
		if not g then
			report.ok = false
		end
	end
	Sfx.setGroupVolume("Sfx", 3)
	report.clampHigh = Sfx.getGroupVolume("Sfx")
	Sfx.setGroupVolume("Sfx", -1)
	report.clampLow = Sfx.getGroupVolume("Sfx")
	Sfx.setGroupVolume("Voices", 0.2)
	report.unknownIgnored = Sfx.getGroupVolume("Voices") == nil
	Sfx.setGroupVolume("Sfx", 1)
	Sfx.play("UiTap")
	task.wait(0.05)
	for _, s in SoundService:WaitForChild("Sfx"):GetChildren() do
		if s:IsA("Sound") and s.IsPlaying then
			table.insert(report.sfxClones, { name = s.Name, group = s.SoundGroup and s.SoundGroup.Name or "none" })
			if not s.SoundGroup or s.SoundGroup.Name ~= "Sfx" then
				report.ok = false
			end
		end
	end
	local home = SoundService:FindFirstChild("VenueBeds")
	if home then
		for _, s in home:GetChildren() do
			if s:IsA("Sound") then
				table.insert(report.beds, { name = s.Name, group = s.SoundGroup and s.SoundGroup.Name or "none", volume = s.Volume })
				if not s.SoundGroup or s.SoundGroup.Name ~= "Ambience" then
					report.ok = false
				end
			end
		end
	end
	report.ok = report.ok and report.clampHigh == 1 and report.clampLow == 0 and report.unknownIgnored
	return HttpService:JSONEncode(report)
elseif MODE == "results" or MODE == "claw" or MODE == "menus" then
	_G.SoundCheckLog = { beat = MODE, rarity = RARITY, t0 = os.clock(), list = {} }
	local folder = SoundService:WaitForChild("Sfx")
	folder.ChildAdded:Connect(function(s)
		if s:IsA("Sound") and _G.SoundCheckLog then
			table.insert(_G.SoundCheckLog.list, {
				name = s.Name,
				t = os.clock() - _G.SoundCheckLog.t0,
				volume = s.Volume,
				pitch = s.PlaybackSpeed,
				group = s.SoundGroup and s.SoundGroup.Name or "none",
			})
		end
	end)
	return "logging " .. MODE .. "; trigger the beat, then call MODE read"
elseif MODE == "read" then
	local log = _G.SoundCheckLog
	if not log then
		return "no log: start a beat first"
	end
	task.wait(EXPECT_AFTER)
	local got = names(log.list)
	local report = { beat = log.beat, log = log.list, got = got, motorsLeft = motorsLeft() }
	local want = if log.beat == "claw" then EXPECT.claw[log.rarity] else EXPECT[log.beat]
	report.expected = want
	local maxVolume = 0
	for _, e in log.list do
		maxVolume = math.max(maxVolume, e.volume)
	end
	report.maxVolume = maxVolume
	report.volumesOk = maxVolume <= 0.6
	if log.beat == "claw" then
		-- a full reveal logs the expected names in order; a Skip or close logs a prefix and ends with the pop, and no motor is left
		report.orderOk = table.concat(got, ",") == table.concat(want, ",")
		report.noMotorLeft = report.motorsLeft == 0
	end
	return HttpService:JSONEncode(report)
end
return "unknown MODE " .. tostring(MODE)
