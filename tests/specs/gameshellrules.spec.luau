-- The game shell's pure rules (card games-ui-overhaul, GS0-c, GS0-d, GG-j): the two-tap Leave, the blink clamp and the
-- turn ring.

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local LeaveConfirm = t.load("src/shared/LeaveConfirm.luau")
	local GameFxRules = t.load("src/shared/GameFxRules.luau")
	local cfg = Config.GameShell

	-- Leave: arm, guard, confirm, expire.
	do
		local lc = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
		t.equal("idle at first", (lc:state(0)), "idle")
		t.equal("the first tap arms", lc:press(10), "armed")
		local state, share = lc:state(10)
		t.equal("armed after the first tap", state, "armed")
		t.equal("a full window just after arming", share, 1)
		t.equal("a second tap inside the guard is ignored", lc:press(10 + cfg.ConfirmGuard / 2), "ignored")
		t.equal("still armed after an ignored tap", (lc:state(10 + cfg.ConfirmGuard / 2)), "armed")
		t.equal("a second tap after the guard and inside the window fires", lc:press(10 + cfg.ConfirmGuard + 0.01), "fire")
		t.equal("it fires once only", lc:press(10 + cfg.ConfirmGuard + 0.5), "ignored")
		t.equal("idle after leaving", (lc:state(10.6)), "idle")
	end
	do
		local lc = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
		lc:press(0)
		t.equal("the window ends and the button reverts", (lc:state(cfg.ConfirmSeconds + 0.01)), "idle")
		t.equal("a tap after the window arms again, it does not fire", lc:press(cfg.ConfirmSeconds + 1), "armed")
		local _, share = lc:state(cfg.ConfirmSeconds + 1 + cfg.ConfirmSeconds / 2)
		t.check("the bar drains over the window", math.abs(share - 0.5) < 1e-9)
		t.equal("a tap exactly at the window's end still fires", lc:press(cfg.ConfirmSeconds + 1 + cfg.ConfirmSeconds), "fire")
	end

	-- No blink above the limit.
	t.equal("a 6 Hz blink is clamped to the limit", GameFxRules.blinkHz(6), cfg.MaxFlashHz)
	t.equal("4.8 Hz is clamped", GameFxRules.blinkHz(4.8), cfg.MaxFlashHz)
	t.equal("2 Hz runs as asked", GameFxRules.blinkHz(2), 2)
	t.equal("a negative rate is none", GameFxRules.blinkHz(-1), 0)
	t.check("the period of a clamped blink is at least a third of a second", GameFxRules.blinkPeriod(10) >= 1 / 3 - 1e-9)
	t.equal("no period when it does not blink", GameFxRules.blinkPeriod(0), nil)
	t.check("the limit is three flashes a second at most", cfg.MaxFlashHz <= 3)

	-- The turn ring: full at the start, darker by steps, never rounds up, urgent at the end.
	do
		local lit, urgent = GameFxRules.ring(20, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("a full ring at the start", lit, cfg.TurnBulbs)
		t.equal("not urgent at the start", urgent, false)
		lit = GameFxRules.ring(19.9, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("a bulb goes dark in the first moments, not rounded up", lit, cfg.TurnBulbs)
		lit = GameFxRules.ring(9, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("under half the time is under half the bulbs", lit, 5)
		lit, urgent = GameFxRules.ring(cfg.UrgentSeconds, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("urgent at the limit", urgent, true)
		lit = GameFxRules.ring(0, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("dark at zero", lit, 0)
		lit = GameFxRules.ring(5, 0, cfg.TurnBulbs, cfg.UrgentSeconds)
		t.equal("no turn length, no bulbs", lit, 0)
		local previous = cfg.TurnBulbs
		local steady = true
		for tenths = 200, 0, -1 do
			local now = GameFxRules.ring(tenths / 10, 20, cfg.TurnBulbs, cfg.UrgentSeconds)
			if now > previous then
				steady = false
			end
			previous = now
		end
		t.check("the ring only ever darkens as time runs out", steady)
	end

	-- The retro arcade juice (card arcade-hud-juice): the intro's bulbs chase under the flash limit; streak events follow the tiers.
	do
		local H = Config.ArcadeHud
		t.check("the intro bulbs chase under the flash limit", GameFxRules.blinkHz(H.IntroBulbHz) == H.IntroBulbHz)
		t.equal("ComboUp on reaching the first tier", GameFxRules.streakEvent(H.Streak.Tiers[1] - 1, H.Streak.Tiers[1], H.Streak.Tiers, H.Streak.BreakAt), "up")
		t.equal("a break from the break length is ComboBreak", GameFxRules.streakEvent(H.Streak.BreakAt, 0, H.Streak.Tiers, H.Streak.BreakAt), "break")
	end
end
