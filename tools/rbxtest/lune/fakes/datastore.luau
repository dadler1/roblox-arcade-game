--!nonstrict
-- FakeDataStore: DataStoreService with in-memory stores.
--
--   local service = FakeDataStore.new(scheduler, { backing = shared })  -- two services may share
--                                                                        -- one `backing` table: two servers
--   local store = service:GetDataStore("Name")
--   store:GetAsync(key) / SetAsync(key, value, userIds?) / UpdateAsync(key, fn) / RemoveAsync(key)
--
-- Test controls:
--   service.latency = 0.2                  every call yields this many virtual seconds first
--   service:failNext("UpdateAsync", 2)     the next 2 UpdateAsync calls raise (op "*" = any call)
--   service:failWhen(function(op, key) return ... end, message)   raise while the predicate is true
--   service:throttle("UpdateAsync", 5, 60) more than 5 calls inside 60 virtual seconds raise
--   service.available = false              GetDataStore itself raises (data stores unreachable)
--   service:seed(name, key, value)         write straight to the backing table (no budget, no log)
--   service:peek(name, key)                read a copy of the backing value (no budget, no log)
--   service:plantLock(name, key, session)  put another server's session ({id, job, t}) on the value
--   service.log                            { { op, store, key, t, ok } }; service:count(op?)
--
-- Known differences from the engine:
--  * Budgets are a simple "N calls per M seconds" error, not the engine's request queue (which
--    delays calls and only fails when the queue is full). Throttle errors use a made-up code.
--  * Values are validated and copied the way JSON storage needs (string or array keys only, no
--    NaN/infinity, no functions or cycles) but there is no 4 MB size limit and no key-length limit.
--  * UpdateAsync is atomic here: the read, the callback and the write happen without anything
--    else running between them. The callback must not yield (it raises if it does, as the engine
--    does). Cross-server write races are modelled only through a shared `backing` table.
--  * No metadata, versions (ListVersionsAsync), ordered stores or key listing.
--  * Error messages are shaped like the engine's but not identical.

local FakeDataStore = {}
FakeDataStore.__index = FakeDataStore

local Store = {}
Store.__index = Store

-- Validates a value the way JSON storage would and returns a deep copy.
local function encode(value, path, seen)
	local kind = type(value)
	if kind == "nil" then
		return nil
	elseif kind == "boolean" or kind == "string" then
		return value
	elseif kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			error(("cannot store %s at %s (NaN and infinity are not allowed)"):format(tostring(value), path), 0)
		end
		return value
	elseif kind == "table" then
		if seen[value] then
			error("cannot store a cyclic table at " .. path, 0)
		end
		seen[value] = true
		local count, maxIndex, strings = 0, 0, 0
		for k in value do
			count += 1
			if type(k) == "number" then
				if k ~= math.floor(k) or k < 1 then
					error(("cannot store a table with key %s at %s"):format(tostring(k), path), 0)
				end
				maxIndex = math.max(maxIndex, k)
			elseif type(k) == "string" then
				strings += 1
			else
				error(("cannot store a table with a %s key at %s"):format(type(k), path), 0)
			end
		end
		if strings > 0 and count > strings then
			error("cannot store a table with both array and dictionary keys at " .. path, 0)
		end
		if strings == 0 and count > 0 and maxIndex ~= count then
			error("cannot store a sparse array at " .. path, 0)
		end
		local out = {}
		for k, v in value do
			out[k] = encode(v, path .. "." .. tostring(k), seen)
		end
		seen[value] = nil
		return out
	end
	error(("cannot store a %s at %s"):format(kind, path), 0)
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

function FakeDataStore.new(scheduler, options)
	local opts = options or {}
	return setmetatable({
		scheduler = scheduler,
		backing = opts.backing or {}, -- store name -> { key -> value }
		latency = opts.latency or 0,
		available = true,
		log = {},
		_failNext = {},
		_failWhen = {},
		_throttle = {},
		_stores = {},
	}, FakeDataStore)
end

function FakeDataStore:GetDataStore(name: string, scope: string?)
	if not self.available then
		error("DataStoreService is not available: 403 (Studio access to API services is disabled)", 2)
	end
	local fullName = name .. (if scope then "/" .. scope else "")
	local store = self._stores[fullName]
	if not store then
		self.backing[fullName] = self.backing[fullName] or {}
		store = setmetatable({ _service = self, _name = fullName, _data = self.backing[fullName] }, Store)
		self._stores[fullName] = store
	end
	return store
end

-- Test controls ---------------------------------------------------------------------------------

function FakeDataStore:failNext(op: string, count: number?, message: string?)
	table.insert(self._failNext, { op = op, left = count or 1, message = message or "502: API Services rejected request (injected failure)" })
end

function FakeDataStore:failWhen(predicate, message: string?)
	table.insert(self._failWhen, { predicate = predicate, message = message or "502: API Services rejected request (injected failure)" })
	return #self._failWhen
end

function FakeDataStore:clearFailures()
	table.clear(self._failNext)
	table.clear(self._failWhen)
end

function FakeDataStore:throttle(op: string, calls: number, perSeconds: number)
	self._throttle[op] = { calls = calls, per = perSeconds, times = {} }
end

function FakeDataStore:seed(name: string, key: string, value)
	self.backing[name] = self.backing[name] or {}
	self.backing[name][key] = encode(value, key, {})
end

function FakeDataStore:peek(name: string, key: string)
	local data = self.backing[name]
	return deepCopy(data and data[key])
end

-- Puts another server's session on the stored value (creates a bare value if there is none).
function FakeDataStore:plantLock(name: string, key: string, session)
	self.backing[name] = self.backing[name] or {}
	local value = self.backing[name][key]
	if type(value) ~= "table" then
		value = { schemaVersion = 2 }
	end
	value.session = deepCopy(session)
	self.backing[name][key] = value
end

function FakeDataStore:count(op: string?, store: string?, key: string?): number
	local n = 0
	for _, entry in self.log do
		if (op == nil or entry.op == op) and (store == nil or entry.store == store) and (key == nil or entry.key == key) then
			n += 1
		end
	end
	return n
end

-- The calls ---------------------------------------------------------------------------------------

function Store:_enter(op: string, key: string)
	local service = self._service
	local scheduler = service.scheduler
	local entry = { op = op, store = self._name, key = key, t = scheduler.now, ok = false }
	table.insert(service.log, entry)
	if service.latency > 0 then
		scheduler:wait(service.latency)
	end
	for _, rule in service._failNext do
		if rule.left > 0 and (rule.op == "*" or rule.op == op) then
			rule.left -= 1
			entry.error = rule.message
			error(rule.message, 0)
		end
	end
	for _, rule in service._failWhen do
		if rule.predicate(op, key, self._name) then
			entry.error = rule.message
			error(rule.message, 0)
		end
	end
	for _, name in { op, "*" } do
		local throttle = service._throttle[name]
		if throttle then
			local now = scheduler.now
			local kept = {}
			for _, t in throttle.times do
				if now - t < throttle.per then
					table.insert(kept, t)
				end
			end
			throttle.times = kept
			if #kept >= throttle.calls then
				entry.error = "throttled"
				error(("429: request was throttled (%s budget of %d per %ds exceeded)"):format(op, throttle.calls, throttle.per), 0)
			end
			table.insert(kept, now)
		end
	end
	return entry
end

function Store:GetAsync(key: string)
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	local entry = self:_enter("GetAsync", key)
	entry.ok = true
	return deepCopy(self._data[key])
end

function Store:SetAsync(key: string, value, _userIds, _options)
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	local entry = self:_enter("SetAsync", key)
	self._data[key] = encode(value, key, {})
	entry.ok = true
	return "version-" .. tostring(#self._service.log)
end

function Store:RemoveAsync(key: string)
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	local entry = self:_enter("RemoveAsync", key)
	local old = self._data[key]
	self._data[key] = nil
	entry.ok = true
	return deepCopy(old)
end

-- fn(old) returns (new, userIds?, metadata?); returning nil cancels the update.
function Store:UpdateAsync(key: string, fn)
	assert(type(key) == "string" and #key > 0, "key must be a non-empty string")
	assert(type(fn) == "function", "UpdateAsync needs a function")
	local entry = self:_enter("UpdateAsync", key)
	local old = deepCopy(self._data[key])
	local co = coroutine.create(fn)
	local ok, new = coroutine.resume(co, old)
	if not ok then
		entry.error = tostring(new)
		error(new, 0)
	end
	if coroutine.status(co) == "suspended" then
		entry.error = "yielded"
		error("Can't yield in an UpdateAsync callback", 0)
	end
	if new == nil then
		entry.ok = true
		entry.cancelled = true
		return nil
	end
	self._data[key] = encode(new, key, {})
	entry.ok = true
	return deepCopy(self._data[key])
end

return FakeDataStore
