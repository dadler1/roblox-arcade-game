--!nonstrict
-- Darkens the lighting while the local player stands inside the Arcade, so the
-- neon reads without darkening the lobby, café or snack bar. The Prize Hall is a
-- room of the look with its own, slightly warmer tint (Config.ArcadeLook.Rooms).
-- It fades over Config.ArcadeLook.FadeSeconds and puts back whatever the lighting
-- was outside. Client only: nothing is sent to the server.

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
	local function tint(t: any)
		return { Ambient = t.Ambient, OutdoorAmbient = t.OutdoorAmbient, Brightness = t.Brightness }
	end
	local inside = tint(look)
	local info = TweenInfo.new(look.FadeSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local isInside = false
	local room: string? = nil -- the tinted room (Config.ArcadeLook.Rooms) the player stands in, if any
	local tween: Tween? = nil

	task.spawn(function()
		while true do
			task.wait(look.CheckSeconds)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local now = ArcadeLookRules.inside(isInside, root.Position.X, root.Position.Z)
				local nowRoom = if now then ArcadeLookRules.room(room, root.Position.X, root.Position.Z) else nil
				if now ~= isInside or nowRoom ~= room then
					local wasInside = isInside
					isInside, room = now, nowRoom
					if tween then
						tween:Cancel()
					end
					if now and not wasInside then
						outside.Ambient, outside.OutdoorAmbient, outside.Brightness = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
					end
					-- one fade whichever way: out of the venue's lighting, into the Arcade's or a room's tint, or back
					local target = if not now then outside elseif nowRoom then tint(look.Rooms[nowRoom]) else inside
					local fade = TweenService:Create(Lighting, info, target)
					tween = fade
					fade:Play()
				end
			end
		end
	end)
end

return ArcadeLook
