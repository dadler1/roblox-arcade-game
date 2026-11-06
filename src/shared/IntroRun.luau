--!nonstrict
-- One run of the arcade intro (card arcade-hud-juice, review fix): the intro owns a chasing-bulb loop, a countdown and an `onDone`
-- callback. When the shell is destroyed in the middle (Leave twice, the match ends, the player leaves) the loop must stop and `onDone`
-- must never fire on a dead screen. This is the small pure rule that both ArcadeShell paths go through, so Lune can test it.

local IntroRun = {}
IntroRun.__index = IntroRun

-- `onDone` runs once, when the intro finishes by itself.
function IntroRun.new(onDone: (() -> ())?)
	return setmetatable({ onDone = onDone, cleanups = {}, done = false, cancelled = false }, IntroRun)
end

-- Registers something to stop when the intro ends or is cancelled (the chase's stop function, a pending layer).
function IntroRun:onEnd(cleanup: () -> ())
	if self.done then
		cleanup()
		return
	end
	table.insert(self.cleanups, cleanup)
end

-- True while the intro may still act (the countdown loop checks this before every step).
function IntroRun:alive(): boolean
	return not self.done
end

local function runCleanups(self)
	local list = self.cleanups
	self.cleanups = {}
	for _, cleanup in list do
		cleanup()
	end
end

-- The intro finished by itself: stop everything, then `onDone` once. Nothing happens after a cancel or a second call.
function IntroRun:finish()
	if self.done then
		return
	end
	self.done = true
	runCleanups(self)
	if self.onDone then
		self.onDone()
	end
end

-- The shell was destroyed: stop everything and never call `onDone`.
function IntroRun:cancel()
	if self.done then
		return
	end
	self.done = true
	self.cancelled = true
	runCleanups(self)
end

return IntroRun
