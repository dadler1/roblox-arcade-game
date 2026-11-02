--!nonstrict
-- A fake RBXScriptSignal. Handlers run in new scheduler threads, so they may yield and an error in
-- one is recorded instead of breaking the firing code.
--
-- Known differences from the engine:
--  * Handlers run immediately inside Fire, in connection order (the engine's "Immediate" signal
--    behaviour). A place using "Deferred" signals runs them later in the frame.
--  * A handler that disconnects during a Fire still runs for that Fire if it was in the snapshot
--    taken at the start (the engine skips a handler disconnected before its turn).
--  * Fire is how a test (or a fake) raises the event; there is no reentrancy limit.

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	if self.Connected then
		self.Connected = false
		local list = self._signal._handlers
		local at = table.find(list, self)
		if at then
			table.remove(list, at)
		end
	end
end

-- `scheduler` is a rbxtest Scheduler.
function Signal.new(scheduler, name: string?)
	return setmetatable({ _scheduler = scheduler, _handlers = {}, _waiters = {}, Name = name or "signal" }, Signal)
end

function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect needs a function")
	local connection = setmetatable({ Connected = true, _fn = fn, _signal = self }, Connection)
	table.insert(self._handlers, connection)
	if self._onConnect then
		self._onConnect(self)
	end
	return connection
end

function Signal:ConnectParallel(fn)
	return self:Connect(fn)
end

function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

-- Yields the running scheduler thread until the signal fires; returns the fired arguments.
function Signal:Wait()
	local co = coroutine.running()
	if self._scheduler.active == 0 or not coroutine.isyieldable() then
		error("Signal:Wait called outside a scheduler thread (the test's main thread cannot yield)", 2)
	end
	table.insert(self._waiters, co)
	return coroutine.yield()
end

function Signal:Fire(...)
	for _, connection in table.clone(self._handlers) do
		if connection.Connected then
			self._scheduler:spawn(connection._fn, ...)
		end
	end
	if #self._waiters > 0 then
		local waiters = self._waiters
		self._waiters = {}
		for _, co in waiters do
			self._scheduler:wake(co, ...)
		end
	end
end

function Signal:Count(): number
	return #self._handlers
end

function Signal:DisconnectAll()
	for _, connection in table.clone(self._handlers) do
		connection:Disconnect()
	end
end

return Signal
