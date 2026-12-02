--!nonstrict
-- Light phone vibration for good moments (R-0081): Haptics.tap("hit" | "big" | "win" | "crack"). The pure rules (strengths, caps, the
-- gates in order) live in shared/GameFxRules; this file makes the engine call. Nothing here shakes the screen or the camera.
--
-- The switch: Haptics.setEnabled(false) turns every tap off (the settings card calls it). The LocalPlayer attribute HapticsOff = true
-- does the same. Calm motion does not mute haptics: a vibration is not on-screen motion.
-- Path: a HapticEffect (Custom, a two-key waveform) first; if that is not available, HapticService:SetMotor on the touch device.
-- Studio only: DevHapticsForce skips the support gate, and each tap that would reach the engine sets DevHapticLast and DevHapticCount.

local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)

local Haptics = {}

local enabled = true
local lastAt: number? = nil
local supportCache: boolean? = nil

-- The one switch. Off means no tap reaches the engine.
function Haptics.setEnabled(on: boolean)
	enabled = on == true
end

function Haptics.isEnabled(): boolean
	return enabled
end

-- Whether this device can vibrate (cached; every engine call is in a pcall).
local function supported(): boolean
	if supportCache == nil then
		local ok, result = pcall(function()
			return HapticService:IsVibrationSupported(Enum.UserInputType.Touch)
				and HapticService:IsMotorSupported(Enum.UserInputType.Touch, Enum.VibrationMotor.Small)
		end)
		supportCache = ok and result == true
	end
	return supportCache :: boolean
end

local motorToken = 0

local function play(strength: number, seconds: number)
	-- HapticEffect first: a short pulse that fades out. If anything throws after the parent is set, the effect is destroyed.
	local effect: Instance? = nil
	local ok = pcall(function()
		effect = Instance.new("HapticEffect")
		local e: any = effect
		e.Type = (Enum :: any).HapticEffectType.Custom
		e.Waveform = NumberSequence.new({ NumberSequenceKeypoint.new(0, strength), NumberSequenceKeypoint.new(1, 0) })
		e.Looped = false
		e.Parent = Players.LocalPlayer
		e:Play()
	end)
	if ok and effect then
		local made = effect
		task.delay(seconds + 0.05, function()
			made:Destroy()
		end)
		return
	end
	if effect then
		effect:Destroy()
	end
	if supported() then
		motorToken += 1
		local mine = motorToken
		pcall(function()
			HapticService:SetMotor(Enum.UserInputType.Touch, Enum.VibrationMotor.Small, strength)
		end)
		task.delay(seconds, function()
			if motorToken == mine then -- a newer tap owns the motor: do not cut it short
				pcall(function()
					HapticService:SetMotor(Enum.UserInputType.Touch, Enum.VibrationMotor.Small, 0)
				end)
			end
		end)
	end
end

-- One tap. Makes no engine call (and raises no error) with the switch off, on a device without touch or support, or inside the gap
-- since the last tap. Returns true when it reached the engine.
function Haptics.tap(kind: string): boolean
	local player = Players.LocalPlayer
	local studio = RunService:IsStudio()
	local now = os.clock()
	local off = (not enabled) or (player ~= nil and player:GetAttribute(Config.HitFeel.HapticsOffAttribute) == true)
	local touch = UserInputService.TouchEnabled
	local plan = GameFxRules.hapticGate(kind, {
		off = off,
		touch = touch,
		supported = (not off) and touch and supported(), -- no engine query at all on a desktop or with the switch off
		force = studio and player ~= nil and player:GetAttribute("DevHapticsForce") == true,
		now = now,
		last = lastAt,
	})
	if not plan then
		return false
	end
	lastAt = now
	if studio and player then
		player:SetAttribute("DevHapticLast", kind)
		player:SetAttribute("DevHapticCount", (tonumber(player:GetAttribute("DevHapticCount")) or 0) + 1)
	end
	play(plan.strength, plan.seconds)
	return true
end

return Haptics
