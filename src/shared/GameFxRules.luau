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

-- The one shared hit punch (R-0081). `strength` is "small" or "big"; `gameType` picks whether a big hit also holds; `height` is the punched
-- frame's height in px (the squash never takes more than Config.HitFeel.SquashMaxShare of it). `since` = { hold = seconds since the last
-- hold, flash = seconds since the last flash } (nil fields mean none yet). Returns { shakePx, squashPx, holdMs, flashAlpha }: shake and
-- squash are whole art pixels, the hold is 30 to 60 ms and only in HoldGames, the flash is one low frame and never above the flash limit.
function GameFxRules.punchPlan(strength: string, gameType: string?, height: number?, since: { hold: number?, flash: number? }?): any
	local cfg = Config.HitFeel
	local big = strength == "big"
	local base = if big then cfg.Punch.Big else cfg.Punch.Small
	local ap = Config.ArcadeHud.AP
	local squash = base.SquashAP * ap
	if height then
		squash = math.min(squash, math.floor(height * cfg.SquashMaxShare / ap) * ap)
	end
	local plan = { shakePx = base.ShakeAP * ap, squashPx = squash, holdMs = 0, flashAlpha = 0 }
	if big then
		if gameType and cfg.HoldGames[gameType] then
			plan.holdMs = math.clamp(cfg.HoldMsByGame[gameType] or base.HoldMs, cfg.HoldMinMs, cfg.HoldMaxMs)
		end
		plan.flashAlpha = math.min(base.FlashAlpha, cfg.FlashMaxAlpha)
		if since then
			if since.hold and since.hold < cfg.HoldGapSeconds then
				plan.holdMs = 0
			end
			if since.flash and since.flash < 1 / Config.GameShell.MaxFlashHz then
				plan.flashAlpha = 0
			end
		end
	end
	return plan
end

-- A pose of `ap` art pixels settles to 0 in `steps` whole steps: the size at step `i` (1 to steps), in art pixels (rounded up, so it never skips a pixel row).
function GameFxRules.settleAP(ap: number, i: number, steps: number): number
	return math.max(0, math.ceil(ap * (1 - i / steps) - 1e-9))
end

-- Calm motion: the player's choice (true, false or nil for not chosen) wins, then the Studio-only dev flag, then the device setting.
function GameFxRules.calmMotion(choice: boolean?, dev: boolean?, device: boolean?): boolean
	if choice ~= nil then
		return choice
	end
	if dev then
		return true
	end
	return device == true
end

-- The haptic for a kind: { strength, seconds } clamped to the caps (nil for an unknown kind).
function GameFxRules.hapticPlan(kind: string): { strength: number, seconds: number }?
	local cfg = Config.HitFeel.Haptics
	local k = cfg.Kinds[kind]
	if not k then
		return nil
	end
	return { strength = math.clamp(k.Strength, 0, cfg.MaxStrength), seconds = math.clamp(k.Seconds, 0, cfg.MaxSeconds) }
end

-- Whether a tap may reach the engine. `s` = { off, touch, supported, force, now, last }; the gates run in order: off switch, touch device,
-- support (skipped by the Studio-only `force`), then the gap since the last tap. Returns the plan or nil and the reason that stopped it.
function GameFxRules.hapticGate(kind: string, s: any): ({ strength: number, seconds: number }?, string?)
	if s.off then
		return nil, "off"
	end
	if not s.touch then
		return nil, "no touch"
	end
	if not (s.supported or s.force) then
		return nil, "unsupported"
	end
	if s.last and s.now - s.last < Config.HitFeel.Haptics.MinGapSeconds then
		return nil, "gap"
	end
	local plan = GameFxRules.hapticPlan(kind)
	if not plan then
		return nil, "kind"
	end
	return plan, nil
end

return GameFxRules
