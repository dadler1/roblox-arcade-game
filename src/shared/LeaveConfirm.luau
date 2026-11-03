--!nonstrict
-- The two-tap Leave (card games-ui-overhaul, decision D4): the first tap arms the button ("Sure?"), a second tap inside the
-- window forfeits, and a second tap that comes too soon (a double tap) is ignored. Pure, so Lune can check the timing; the
-- button, its colour and its drain bar are built in client/GameShell. Times are seconds on any one clock (os.clock).

local LeaveConfirm = {}
LeaveConfirm.__index = LeaveConfirm

-- `confirmSeconds`: how long the armed state lasts. `guardSeconds`: a tap sooner than this after arming does nothing.
function LeaveConfirm.new(confirmSeconds: number, guardSeconds: number)
	return setmetatable({ confirm = confirmSeconds, guard = guardSeconds, armedAt = nil :: number?, fired = false }, LeaveConfirm)
end

-- A tap at `now`: "armed" (first tap, or a tap after the window ran out), "ignored" (inside the guard, or already left) or
-- "fire" (the confirmed leave; it comes once).
function LeaveConfirm:press(now: number): string
	if self.fired then
		return "ignored"
	end
	local armedAt = self.armedAt
	if armedAt and now - armedAt <= self.confirm then
		if now - armedAt < self.guard then
			return "ignored"
		end
		self.fired = true
		self.armedAt = nil
		return "fire"
	end
	self.armedAt = now
	return "armed"
end

-- "idle" or "armed" at `now`, and the share of the window left (1 just armed, 0 as it runs out).
function LeaveConfirm:state(now: number): (string, number)
	local armedAt = self.armedAt
	if not armedAt or self.fired or now - armedAt > self.confirm then
		return "idle", 0
	end
	return "armed", math.clamp(1 - (now - armedAt) / self.confirm, 0, 1)
end

return LeaveConfirm
