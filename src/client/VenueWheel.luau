--!nonstrict
-- The lobby prize wheel. It turns when anyone in the server spins (the server
-- throttles this and sends no player or prize), flashes gold with the winner's
-- name after a Legendary win, and its prompt opens Prize Wheels.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local VenueWheelRules = require(Shared.VenueWheelRules)
local Menus = require(script.Parent.Menus)

local player = Players.LocalPlayer

local VenueWheel = {}

local GOLD = Color3.fromRGB(255, 215, 70)

local function signLabels(sign: Instance): { TextLabel }
	local labels = {}
	for _, d in sign:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(labels, d)
		end
	end
	return labels
end

function VenueWheel.start()
	task.spawn(function()
		local venue = workspace:WaitForChild("Venue", 30)
		local corner = venue and venue:WaitForChild("Lobby", 30) and venue.Lobby:WaitForChild("PrizeCorner", 30)
		if not corner then
			return
		end
		local model = corner:WaitForChild("Wheel", 30)
		local prompt = corner:WaitForChild("WheelPromptPart", 30) and corner.WheelPromptPart:WaitForChild("WheelPrompt", 30)
		if not model or not model.PrimaryPart then
			return
		end

		-- The prompt opens the same menu as the HUD button, and hides while seated.
		if prompt then
			prompt.Triggered:Connect(function()
				Menus.openWheels()
			end)
			local function track(character: Model)
				local humanoid = character:WaitForChild("Humanoid", 10)
				if not humanoid then
					return
				end
				local function update()
					prompt.Enabled = humanoid.SeatPart == nil
				end
				humanoid:GetPropertyChangedSignal("SeatPart"):Connect(update)
				update()
			end
			if player.Character then
				task.spawn(track, player.Character)
			end
			player.CharacterAdded:Connect(track)
		end

		-- Turning: eases out over SpinSeconds to a random stop. Reduced motion
		-- jumps straight to it.
		local pivot = model:GetPivot()
		local angle = 0
		local turning: { from: number, to: number, start: number }? = nil
		Net.event("VenueWheelSpin").OnClientEvent:Connect(function()
			local to = VenueWheelRules.endAngle(angle, Config.VenueWheel.Turns, math.random())
			if GuiService.ReducedMotionEnabled then
				turning = nil
				angle = to
				model:PivotTo(pivot * CFrame.Angles(math.rad(angle), 0, 0))
				return
			end
			turning = { from = angle, to = to, start = os.clock() }
		end)
		RunService.RenderStepped:Connect(function()
			if not turning then
				return
			end
			local t = math.clamp((os.clock() - turning.start) / Config.VenueWheel.SpinSeconds, 0, 1)
			local eased = 1 - (1 - t) ^ 4
			angle = turning.from + (turning.to - turning.from) * eased
			-- The hub is a cylinder whose axis is its local X.
			model:PivotTo(pivot * CFrame.Angles(math.rad(angle), 0, 0))
			if t >= 1 then
				turning = nil
			end
		end)

		-- A Legendary win: the rim flashes gold and the sign shows the winner.
		local rim = model:FindFirstChild("Rim")
		local rimColor = rim and rim.Color
		local normalText = {} -- each sign label's own text, noted the first time it is changed
		local celebrations = 0
		Net.event("VenueWheelWin").OnClientEvent:Connect(function(text)
			if type(text) ~= "string" then
				return
			end
			celebrations += 1
			local mine = celebrations
			if rim then
				rim.Color = GOLD
				rim.Material = Enum.Material.Neon
			end
			-- Looked up now: the sign can arrive after the wheel does.
			local sign = corner:FindFirstChild("Sign")
			local labels = if sign then signLabels(sign) else {}
			for _, label in labels do
				if normalText[label] == nil then
					normalText[label] = label.Text
				end
				label.Text = text
			end
			task.delay(Config.VenueWheel.CelebrateSeconds, function()
				if celebrations ~= mine then
					return
				end
				if rim then
					rim.Color = rimColor
					rim.Material = Enum.Material.Metal
				end
				for label, original in normalText do
					label.Text = original
				end
			end)
		end)
	end)
end

return VenueWheel
