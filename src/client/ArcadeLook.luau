--!nonstrict
-- Darkens the lighting while the local player stands inside the Arcade, so the
-- neon reads without darkening the lobby, café or snack bar. It fades over
-- Config.ArcadeLook.FadeSeconds and puts back whatever the lighting was
-- outside. Client only: nothing is sent to the server.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local ArcadeLookRules = require(Shared.ArcadeLook)
local Config = require(Shared.Config)

local ArcadeLook = {}

function ArcadeLook.start()
	local player = Players.LocalPlayer
	local look = Config.ArcadeLook
	-- What the lighting is everywhere else, captured each time the player walks in, so a
	-- later change to the venue's lighting (a day cycle, an event) isn't overwritten.
	local outside = {
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		Brightness = Lighting.Brightness,
	}
	local inside = {
		Ambient = look.Ambient,
		OutdoorAmbient = look.OutdoorAmbient,
		Brightness = look.Brightness,
	}
	local info = TweenInfo.new(look.FadeSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local isInside = false
	local tween: Tween? = nil

	task.spawn(function()
		while true do
			task.wait(look.CheckSeconds)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local now = ArcadeLookRules.inside(isInside, root.Position.X, root.Position.Z)
				if now ~= isInside then
					isInside = now
					if tween then
						tween:Cancel()
					end
					if now then
						outside.Ambient, outside.OutdoorAmbient, outside.Brightness = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
					end
					local fade = TweenService:Create(Lighting, info, if now then inside else outside)
					tween = fade
					fade:Play()
				end
			end
		end
	end)
end

return ArcadeLook
