--!nonstrict
-- The one place the game screens animate from (card games-ui-overhaul, GG-j): tweens that jump to their end state under reduced
-- motion, and blinks that never run faster than Config.GameShell.MaxFlashHz (shared/GameFxRules). Game screens call these and
-- do not use TweenService themselves.

local TweenService = game:GetService("TweenService")

local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local UI = require(script.Parent.UI)

local GameFx = {}

-- Tweens `goal` on `instance`; with reduced motion the properties are set at once. Returns the tween (nil when set at once).
function GameFx.tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween?
	if UI.reducedMotion() or seconds <= 0 then
		for property, value in goal do
			instance[property] = value
		end
		return nil
	end
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Blinks `property` of `instance` between `on` and `off` at `hz` (clamped to the flash limit) until the returned function is called.
-- With reduced motion nothing blinks: the instance stays at `on`. Stop it with the returned function (the property rests at `on`).
function GameFx.blink(instance: Instance, property: string, on: any, off: any, hz: number): () -> ()
	local period = GameFxRules.blinkPeriod(hz)
	instance[property] = on
	if UI.reducedMotion() or not period then
		return function() end
	end
	local alive = true
	task.spawn(function()
		local lit = true
		while alive and instance:IsDescendantOf(game) do
			task.wait(period / 2)
			lit = not lit
			if alive and instance:IsDescendantOf(game) then
				instance[property] = if lit then on else off
			end
		end
	end)
	return function()
		alive = false
		if instance:IsDescendantOf(game) then
			instance[property] = on
		end
	end
end

return GameFx
