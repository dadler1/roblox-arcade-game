--!nonstrict
-- The pure rules of the game screens' motion (card games-ui-overhaul, GG-j): nothing blinks faster than Config.GameShell
-- MaxFlashHz (WCAG 2.3.1, three flashes a second), and a requested blink rate is clamped here in one place. The tweens
-- themselves are client/GameFx.

local Config = require(game.ReplicatedStorage.Shared.Config)

local GameFxRules = {}

-- The blink rate that will run for a requested one (never above the limit, never below zero).
function GameFxRules.blinkHz(requested: number): number
	return math.clamp(requested, 0, Config.GameShell.MaxFlashHz)
end

-- Seconds from one on-phase to the next at the clamped rate (nil when it does not blink).
function GameFxRules.blinkPeriod(requested: number): number?
	local hz = GameFxRules.blinkHz(requested)
	if hz <= 0 then
		return nil
	end
	return 1 / hz
end

-- The turn ring: `total` bulbs, `left` seconds of `seconds` remaining; the bulbs go dark one step at a time (never rounds up,
-- so a full ring means the whole turn is left) and the ring is urgent in the last `urgentSeconds`.
function GameFxRules.ring(left: number, seconds: number, total: number, urgentSeconds: number): (number, boolean)
	if seconds <= 0 then
		return 0, false
	end
	local lit = math.clamp(math.ceil(math.clamp(left, 0, seconds) / seconds * total), 0, total)
	return lit, left <= urgentSeconds
end

-- The streak display (card arcade-hud-juice): what a change of streak from `prev` to `now` should do. "up" when `now` reaches a tier of
-- `tiers` it had not reached before (the flame flashes, ComboUp plays), "break" when a streak of `breakAt` or more falls back to 0
-- (ComboBreak plays once), nil otherwise. The streak shows from `showFrom` (a streak of 1 is just a score).
function GameFxRules.streakEvent(prev: number, now: number, tiers: { number }, breakAt: number): string?
	if now == 0 and prev >= breakAt then
		return "break"
	end
	if now > prev then
		for _, tier in tiers do
			if prev < tier and now >= tier then
				return "up"
			end
		end
	end
	return nil
end

function GameFxRules.streakShown(streak: number, showFrom: number): boolean
	return streak >= showFrom
end

return GameFxRules
