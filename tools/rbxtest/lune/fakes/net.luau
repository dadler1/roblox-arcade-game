--!nonstrict
-- FakeNet: RemoteEvent, UnreliableRemoteEvent and RemoteFunction as fake Instance classes, and a
-- log of everything that crosses them.
--
--   remote:FireClient(player, ...)    logged as a server -> client event for that player
--   remote:FireAllClients(...)        logged once, with player = nil
--   net:clientFire(player, name, ...) a client -> server event: runs OnServerEvent handlers
--   net:clientInvoke(player, name, ...) a client -> server call: runs OnServerInvoke, may yield
--   net.sent / net.received           the ordered logs; net:events(player?, name?) filters sent
--   net.calls[name]                   every client -> server call, with player and virtual time
--
-- Arguments cross the "network" the way they do in the engine: tables are copied (so later changes
-- on the sending side are not seen), metatables are dropped, and functions or cyclic tables raise
-- an error at the sender.
--
-- Known differences from the engine:
--  * Mixed tables, sparse arrays and non-string keys are copied as they are; the engine converts
--    some of them (numeric keys that are not a sequence may become strings, for example).
--  * No bandwidth limit, no ordering difference between reliable and unreliable events, and an
--    unreliable event is never dropped.
--  * FireClient takes any Player instance, including one that has left; the engine ignores that.
--  * InvokeServer with no OnServerInvoke set raises here; the engine waits forever.
--  * InvokeClient is not implemented (the server must never wait on a client).
--  * The client never runs: tests read the log, and `net:onClient` handlers stand in for the
--    OnClientEvent connections of a client script.

local FakeNet = {}
FakeNet.__index = FakeNet

local MAX_DEPTH = 200

-- Copies a value the way the network does. Raises on functions and cyclic tables.
local function sanitize(value, seen, depth)
	local kind = type(value)
	if kind == "function" or kind == "thread" then
		error("cannot send a " .. kind .. " through a remote", 0)
	end
	if kind ~= "table" then
		return value
	end
	-- A fake Instance is a table with a metatable; leave those alone (the engine sends a reference).
	if getmetatable(value) ~= nil then
		return value
	end
	if depth > MAX_DEPTH then
		error("table nested too deeply for a remote", 0)
	end
	if seen[value] then
		error("cyclic table cannot be sent through a remote", 0)
	end
	seen[value] = true
	local out = {}
	for k, v in value do
		out[sanitize(k, seen, depth + 1)] = sanitize(v, seen, depth + 1)
	end
	seen[value] = nil
	return out
end

function FakeNet.sanitize(value)
	return sanitize(value, {}, 0)
end

function FakeNet.copyArgs(...)
	local packed = table.pack(...)
	local out = { n = packed.n }
	for i = 1, packed.n do
		out[i] = sanitize(packed[i], {}, 0)
	end
	return out
end

-- `instances` is a fake Instance factory; `scheduler` the Scheduler.
function FakeNet.new(instances, scheduler)
	local net = setmetatable({
		sent = {}, -- server -> client: { remote, kind, player, args, t, seq }
		received = {}, -- client -> server: { remote, kind, player, args, t, seq }
		calls = {}, -- remote name -> array of { player, args, t }
		clientListeners = {}, -- remote name -> array of { player, fn }
		seq = 0,
		_instances = instances,
		_scheduler = scheduler,
	}, FakeNet)

	local function nextSeq()
		net.seq += 1
		return net.seq
	end

	local function logSent(remote, kind, player, packed)
		local entry = { remote = remote.Name, kind = kind, player = player, args = packed, t = scheduler.now, seq = nextSeq() }
		table.insert(net.sent, entry)
		for _, listener in net.clientListeners[remote.Name] or {} do
			if listener.player == nil or listener.player == player or player == nil then
				scheduler:spawn(listener.fn, table.unpack(packed, 1, packed.n))
			end
		end
	end

	local function defineEvent(className: string)
		instances.define(className, {
			signals = { "OnServerEvent", "OnClientEvent" },
			methods = {
				FireClient = function(self, player, ...)
					assert(instances.isInstance(player) and player.ClassName == "Player", "FireClient needs a Player")
					logSent(self, "FireClient", player, FakeNet.copyArgs(...))
				end,
				FireAllClients = function(self, ...)
					logSent(self, "FireAllClients", nil, FakeNet.copyArgs(...))
				end,
				FireServer = function()
					error("FireServer is a client call; use net:clientFire(player, remoteName, ...)", 2)
				end,
			},
		})
	end
	defineEvent("RemoteEvent")
	defineEvent("UnreliableRemoteEvent")

	instances.define("RemoteFunction", {
		methods = {
			InvokeServer = function()
				error("InvokeServer is a client call; use net:clientInvoke(player, remoteName, ...)", 2)
			end,
			InvokeClient = function()
				error("InvokeClient is not implemented in the fake (the server must not wait on a client)", 2)
			end,
		},
	})

	return net
end

-- The remote with this name, found under any folder named `Remotes` (or anywhere, if none).
function FakeNet:setRoot(root)
	self._root = root
end

function FakeNet:remote(name: string)
	local found = self._root and self._root:FindFirstChild(name, true)
	assert(found, "no remote named " .. name .. " (has the Net module been loaded?)")
	return found
end

function FakeNet:_record(remote, kind: string, player, packed)
	local entry = { remote = remote.Name, kind = kind, player = player, args = packed, t = self._scheduler.now, seq = self.seq + 1 }
	self.seq += 1
	table.insert(self.received, entry)
	local list = self.calls[remote.Name]
	if not list then
		list = {}
		self.calls[remote.Name] = list
	end
	table.insert(list, entry)
	return entry
end

-- A client fires a RemoteEvent / UnreliableRemoteEvent. Returns true, or false and why when the
-- arguments could not be sent (a function or cyclic table) so the server never saw them.
function FakeNet:clientFire(player, name: string, ...)
	local remote = self:remote(name)
	local ok, packed = pcall(FakeNet.copyArgs, ...)
	if not ok then
		return false, packed
	end
	self:_record(remote, "FireServer", player, packed)
	self._instances.signalOf(remote, "OnServerEvent"):Fire(player, table.unpack(packed, 1, packed.n))
	return true
end

-- A client invokes a RemoteFunction. Runs the server callback (which may yield on the virtual
-- clock). Returns (true, results...) or (false, error text).
function FakeNet:clientInvoke(player, name: string, ...)
	local remote = self:remote(name)
	local ok, packed = pcall(FakeNet.copyArgs, ...)
	if not ok then
		return false, packed
	end
	self:_record(remote, "InvokeServer", player, packed)
	local callback = remote.OnServerInvoke
	if type(callback) ~= "function" then
		return false, "OnServerInvoke is not set on " .. name
	end
	local results = table.pack(self._scheduler:call(callback, player, table.unpack(packed, 1, packed.n)))
	if results[1] then
		local out = { true, n = results.n }
		for i = 2, results.n do
			out[i] = sanitize(results[i], {}, 0)
		end
		return table.unpack(out, 1, out.n)
	end
	return table.unpack(results, 1, results.n)
end

-- Everything the server fired, in order, optionally only for one player (their own events and
-- FireAllClients) and/or one remote. Each entry: { remote, kind, player, args, t, seq }.
function FakeNet:events(player, remoteName: string?)
	local out = {}
	for _, entry in self.sent do
		if (remoteName == nil or entry.remote == remoteName) and (player == nil or entry.player == player or entry.player == nil) then
			table.insert(out, entry)
		end
	end
	return out
end

function FakeNet:clear()
	table.clear(self.sent)
	table.clear(self.received)
	table.clear(self.calls)
end

-- Registers a stand-in for a client script's OnClientEvent connection. player = nil hears all.
function FakeNet:onClient(player, remoteName: string, fn)
	self.clientListeners[remoteName] = self.clientListeners[remoteName] or {}
	table.insert(self.clientListeners[remoteName], { player = player, fn = fn })
end

-- How many client -> server calls a player made to a remote within the last `window` seconds.
function FakeNet:callCount(player, remoteName: string, window: number?): number
	local count = 0
	local now = self._scheduler.now
	for _, entry in self.calls[remoteName] or {} do
		if (player == nil or entry.player == player) and (window == nil or now - entry.t <= window) then
			count += 1
		end
	end
	return count
end

return FakeNet
