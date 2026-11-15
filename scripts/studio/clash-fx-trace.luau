--!nonstrict
-- Trace of the world effects of a Timing Clash (R-0043 P7): run in the Client datamodel of a playtest with `Config.AuraClash.Enabled` patched
-- true in the Studio copy; MODE "start" records in a background thread for DURATION seconds into a StringValue, MODE "read" returns it.
-- Use it where screenshots are blank (Studio hidden): what is built, when, in which colour and rate. One line per event, time from the start.
local MODE = "start" -- "start" | "read"
local DURATION = 45

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
if MODE == "read" then
	local v = RS:FindFirstChild("ClashFxTrace")
	return v and v.Value or "no trace"
end
local old = RS:FindFirstChild("ClashFxTrace")
if old then
	old:Destroy()
end
local out = Instance.new("StringValue")
out.Name = "ClashFxTrace"
out.Parent = RS
local t0 = os.clock()
local function say(text)
	out.Value ..= string.format("%.1f %s\n", os.clock() - t0, text)
end
local function hex(c)
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function describe(d)
	if d:IsA("ParticleEmitter") then
		return string.format("emitter on %s rate %.1f life %.1f color %s", d.Parent.Name, d.Rate, d.Lifetime.Max, hex(d.Color.Keypoints[1].Value))
	elseif d:IsA("SpotLight") or d:IsA("PointLight") then
		return string.format("%s on %s range %d color %s", d.ClassName, d.Parent.Name, d.Range, hex(d.Color))
	elseif d:IsA("BasePart") and d.Name:sub(1, 5) == "Clash" then
		return string.format("part %s size %.1f,%.1f,%.1f color %s", d.Name, d.Size.X, d.Size.Y, d.Size.Z, hex(d.Color))
	end
end
local conn = workspace.DescendantAdded:Connect(function(d)
	task.defer(function()
		local text = describe(d)
		if text then
			say(text)
		end
	end)
end)
local last = {}
local function watch(label, value)
	if last[label] ~= value then
		last[label] = value
		say(label .. " = " .. tostring(value))
	end
end
task.spawn(function()
	while os.clock() - t0 < DURATION do
		local me = Players.LocalPlayer
		local char = me.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local anchor = root and root:FindFirstChild("PetAnchor")
		watch("pet ClashTrick", anchor and anchor:GetAttribute("ClashTrick"))
		local stage = workspace:FindFirstChild("MogStageLocal")
		for _, gui in if stage then stage:GetDescendants() else {} do
			if gui:IsA("BillboardGui") and gui.Name == "Plaque" then
				local stroke = gui:FindFirstChildWhichIsA("UIStroke", true)
				if stroke then
					watch("plaque on " .. tostring(gui.Adornee and gui.Adornee.Parent and gui.Adornee.Parent.Name), hex(stroke.Color) .. " x" .. stroke.Thickness)
				end
			end
		end
		local rooms = workspace:FindFirstChild("AuraRooms")
		local neon = rooms and rooms:FindFirstChild("RingNeon", true)
		if neon then
			watch("RingNeon colour", hex(neon.Color))
		end
		task.wait(0.1)
	end
	conn:Disconnect()
	say("end")
end)
return "tracing for " .. DURATION .. " s"
