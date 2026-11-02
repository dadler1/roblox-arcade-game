--!nonstrict
-- Virtual scheduler: one fake clock behind task.*, os.clock, os.time, time(), tick() and
-- workspace:GetServerTimeNow(). Nothing here sleeps; `advance(seconds)` runs every due timer in
-- order (a timer may schedule more timers, and they run too if they are due) and wakes yielded
-- coroutines.
--
-- Known differences from the engine:
--  * No frames: task.wait() / task.wait(0) waits `frame` seconds (1/60) instead of "until the next
--    Heartbeat", and nothing runs "at the end of a frame". task.defer runs on the next step of
--    `advance` (or `flush`), after the code that deferred it has yielded or finished.
--  * Timers due at the same instant run in the order they were created.
--  * A thread that errors is not printed: the error and traceback are recorded in `errors` (and
--    passed to `onError`), because a test wants to assert that none happened.
--  * task.spawn runs the function immediately until its first yield, as the engine does.
--  * Time never moves unless a test advances it: a busy loop that waits for the clock hangs.

local Scheduler = {}
Scheduler.__index = Scheduler

local FRAME = 1 / 60

-- A binary min-heap of timers ordered by (time, sequence).
local function less(a, b)
	if a.t ~= b.t then
		return a.t < b.t
	end
	return a.seq < b.seq
end

local function heapPush(heap, item)
	table.insert(heap, item)
	local i = #heap
	while i > 1 do
		local parent = i // 2
		if less(heap[i], heap[parent]) then
			heap[i], heap[parent] = heap[parent], heap[i]
			i = parent
		else
			break
		end
	end
end

local function heapPop(heap)
	local top = heap[1]
	local last = table.remove(heap)
	local n = #heap
	if n > 0 then
		heap[1] = last
		local i = 1
		while true do
			local l, r, smallest = i * 2, i * 2 + 1, i
			if l <= n and less(heap[l], heap[smallest]) then
				smallest = l
			end
			if r <= n and less(heap[r], heap[smallest]) then
				smallest = r
			end
			if smallest == i then
				break
			end
			heap[i], heap[smallest] = heap[smallest], heap[i]
			i = smallest
		end
	end
	return top
end

export type Options = {
	start: number?, -- the clock's first reading (os.clock)
	epoch: number?, -- the unix time at that first reading (os.time, GetServerTimeNow)
	maxEvents: number?, -- the loop guard: most events one advance may run
	frame: number?,
	onError: ((message: string, traceback: string) -> ())?,
}

function Scheduler.new(options: Options?)
	local opts = options or {}
	local self = setmetatable({
		now = opts.start or 1000,
		start = opts.start or 1000,
		epoch = opts.epoch or 1700000000,
		frame = opts.frame or FRAME,
		maxEvents = opts.maxEvents or 500000,
		onError = opts.onError,
		heap = {},
		seq = 0,
		errors = {}, -- { { message, traceback, at } } from threads that raised
		cancelled = {}, -- thread -> true
		events = 0, -- timers run since creation
		everyFrame = {}, -- fns run at each frame while any are registered
		frameTimerArmed = false,
		active = 0, -- how many scheduler-resumed threads are on the stack (0 = the test's main thread)
	}, Scheduler)
	self.task = self:_makeTask()
	self.os = self:_makeOs()
	return self
end

-- Time -------------------------------------------------------------------------------------

function Scheduler:clock(): number
	return self.now
end

-- Seconds since the scheduler was created.
function Scheduler:elapsed(): number
	return self.now - self.start
end

-- The fake unix time (a float).
function Scheduler:unixNow(): number
	return self.epoch + (self.now - self.start)
end

-- Threads --------------------------------------------------------------------------------------

function Scheduler:_record(co: thread, message: any)
	local text = tostring(message)
	local trace = debug.traceback(co, text)
	table.insert(self.errors, { message = text, traceback = trace, at = self.now })
	if self.onError then
		self.onError(text, trace)
	end
end

-- Resumes a thread; a raised error is recorded, never propagated.
function Scheduler:_resume(co: thread, ...)
	if coroutine.status(co) ~= "suspended" then
		return
	end
	self.active += 1
	local ok, err = coroutine.resume(co, ...)
	self.active -= 1
	if not ok then
		self:_record(co, err)
	end
end

function Scheduler:_push(t: number, entry)
	self.seq += 1
	entry.t = t
	entry.seq = self.seq
	heapPush(self.heap, entry)
	return entry
end

local function sourceOf(fn)
	if type(fn) ~= "function" then
		return "?"
	end
	local src, line = debug.info(fn, "sl")
	return ("%s:%s"):format(tostring(src), tostring(line))
end

-- Wakes a suspended thread now (used by signals that resume waiters).
function Scheduler:wake(co: thread, ...)
	self:_resume(co, ...)
end

-- Runs `fn(...)` in a new thread immediately, as task.spawn does.
function Scheduler:spawn(fn, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	self:_resume(co, ...)
	return co
end

function Scheduler:defer(fn, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	self:_push(self.now, { co = co, args = table.pack(...), src = sourceOf(fn) })
	return co
end

function Scheduler:delay(seconds: number, fn, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	local wait = if type(seconds) == "number" and seconds == seconds and seconds > 0 then seconds else 0
	self:_push(self.now + wait, { co = co, args = table.pack(...), src = sourceOf(fn) })
	return co
end

-- Yields the running thread for `seconds` (at least one frame). Returns the time waited.
function Scheduler:wait(seconds: number?): number
	if self.active == 0 or not coroutine.isyieldable() then
		error("task.wait called outside a scheduler thread (the test's main thread cannot yield; use w:run or w:advance)", 2)
	end
	local want = if type(seconds) == "number" and seconds == seconds and seconds > self.frame then seconds else self.frame
	local co = coroutine.running()
	local started = self.now
	self:_push(self.now + want, { co = co, args = table.pack(), src = "task.wait" })
	coroutine.yield()
	return self.now - started
end

function Scheduler:cancel(thread: thread)
	self.cancelled[thread] = true
	if coroutine.status(thread) == "suspended" then
		pcall(coroutine.close, thread)
	end
end

function Scheduler:_makeTask()
	local s = self
	return {
		spawn = function(fn, ...)
			return s:spawn(fn, ...)
		end,
		defer = function(fn, ...)
			return s:defer(fn, ...)
		end,
		delay = function(seconds, fn, ...)
			return s:delay(seconds, fn, ...)
		end,
		wait = function(seconds)
			return s:wait(seconds)
		end,
		cancel = function(thread)
			s:cancel(thread)
		end,
		synchronize = function() end,
		desynchronize = function() end,
	}
end

function Scheduler:_makeOs()
	local s = self
	return setmetatable({
		clock = function()
			return s.now
		end,
		time = function(t)
			if t ~= nil then
				return os.time(t)
			end
			return math.floor(s:unixNow())
		end,
		date = function(format, t)
			return os.date(format, t or math.floor(s:unixNow()))
		end,
	}, { __index = os })
end

-- The legacy globals a module may use (wait, delay, spawn, tick, time).
function Scheduler:globals()
	local s = self
	return {
		task = self.task,
		os = self.os,
		wait = function(seconds)
			return s:wait(seconds)
		end,
		delay = function(seconds, fn)
			return s:delay(seconds, fn)
		end,
		spawn = function(fn)
			return s:delay(0, fn)
		end,
		tick = function()
			return s:unixNow()
		end,
		time = function()
			return s.now - s.start
		end,
	}
end

-- Running ---------------------------------------------------------------------------------------

-- Registers a callback run once per frame while time advances (RunService.Heartbeat uses this).
-- Returns a function that removes it.
function Scheduler:onFrame(fn: (dt: number) -> ())
	local handle = { fn = fn }
	table.insert(self.everyFrame, handle)
	self:_armFrames()
	return function()
		local at = table.find(self.everyFrame, handle)
		if at then
			table.remove(self.everyFrame, at)
		end
	end
end

function Scheduler:_armFrames()
	if self.frameTimerArmed or #self.everyFrame == 0 then
		return
	end
	self.frameTimerArmed = true
	self:_push(self.now + self.frame, { frame = true, src = "frame" })
end

-- Runs the next timer if it is due at or before `limit`. Returns whether one ran.
function Scheduler:_step(limit: number): boolean
	local top = self.heap[1]
	if not top or top.t > limit then
		return false
	end
	heapPop(self.heap)
	if top.t > self.now then
		self.now = top.t
	end
	if top.frame then
		self.frameTimerArmed = false
		for _, handle in table.clone(self.everyFrame) do
			local co = coroutine.create(handle.fn)
			self:_resume(co, self.frame)
		end
		self:_armFrames()
		return true
	end
	if self.cancelled[top.co] then
		return true
	end
	self.events += 1
	self:_resume(top.co, table.unpack(top.args, 1, top.args.n))
	return true
end

function Scheduler:_guardError(count: number): string
	local lines = { ("loop guard: more than %d timers ran in one advance (a loop that never lets time pass?)"):format(count) }
	for i = 1, math.min(5, #self.heap) do
		local e = self.heap[i]
		table.insert(lines, ("  pending at t=%.3f from %s"):format(e.t - self.start, e.src or "?"))
	end
	return table.concat(lines, "\n")
end

-- Moves the clock forward, running every timer due on the way.
function Scheduler:advance(seconds: number)
	assert(type(seconds) == "number" and seconds >= 0, "advance needs a number of seconds >= 0")
	local limit = self.now + seconds
	local ran = 0
	while self:_step(limit) do
		ran += 1
		if ran > self.maxEvents then
			error(self:_guardError(ran), 2)
		end
	end
	if limit > self.now then
		self.now = limit
	end
end

-- Runs everything due right now (deferred work, zero-length delays).
function Scheduler:flush()
	self:advance(0)
end

-- Steps timers until `done()` is true or `maxSeconds` of virtual time pass. Returns whether done.
function Scheduler:runUntil(done: () -> boolean, maxSeconds: number?): boolean
	local limit = self.now + (maxSeconds or 600)
	local ran = 0
	while not done() do
		if not self:_step(limit) then
			if self.now < limit and #self.heap == 0 then
				self.now = limit
			end
			return done()
		end
		ran += 1
		if ran > self.maxEvents then
			error(self:_guardError(ran), 2)
		end
	end
	return true
end

-- Calls fn(...) from the test's main thread, letting it yield: it runs in its own thread and time
-- is stepped until it returns. Returns (true, results...) or (false, error). A function that is
-- still waiting after `maxSeconds` of virtual time returns (false, "still waiting ...").
-- Inside a scheduler thread it simply calls fn.
function Scheduler:call(fn, ...)
	return self:callFor(600, fn, ...)
end

function Scheduler:callFor(maxSeconds: number, fn, ...)
	if self.active > 0 and coroutine.isyieldable() then
		return pcall(fn, ...)
	end
	local result
	local co = coroutine.create(function(...)
		result = table.pack(pcall(fn, ...))
	end)
	self:_resume(co, ...)
	local finished = self:runUntil(function()
		return result ~= nil
	end, maxSeconds)
	if not finished then
		return false, ("still waiting after %ds of virtual time (deadlock, or a wait that is never woken)"):format(maxSeconds)
	end
	return table.unpack(result, 1, result.n)
end

return Scheduler
