--!nonstrict
-- The L2 scenario DSL: a fake server world on a virtual clock, driven by scripted players.
--
--   local scenario = require("../../tools/rbxtest/lune/scenario")
--   return function(t)
--       t.layer("L2")
--       scenario(t, "a player buys a pack once", function(w)
--           local Shop = w:require("src/server/ShopService.luau")
--           Shop.start()
--           local ann = w:join("Ann")
--           w:advance(1)
--           w:expect("a purchase prompt was logged", #w.market.prompts == 0)
--       end)
--   end
--
-- scenario(t, name, [options,] fn) runs fn(w) inside t.test(name, ...). Before fn a new world is
-- built and installed in the loader (so modules loaded with w:require / t.load get the fakes);
-- after fn the world is torn down, and the scenario fails if any scheduler thread raised an error
-- that the scenario did not claim with w:expectError.
--
-- Options: seed (default 1), isStudio (default false), jobId, placeId, epoch, latency (data store
-- seconds per call), backing (share a data store between two worlds), services (extra
-- GetService results), echo (print the game's print/warn output), maxEvents (loop guard).
--
-- The world `w`:
--   w.t, w.scheduler, w.instances, w.players, w.net, w.datastore, w.market, w.collection, w.run,
--   w.workspace, w.services, w.rng (seeded Random), w.logs
--   w:require(path)               load a game module inside the world (cached for this world)
--   w:join(name, opts) / w:leave(name)      opts: userId, displayName, friends, character=false, settle=seconds
--   w:player(name)                the Player instance
--   w:fire(player, remote, ...)   a client fires a RemoteEvent (player = name or instance); true, or false + why
--   w:invoke(player, remote, ...) a client invokes a RemoteFunction; returns its results, raises on failure
--   w:tryInvoke(...)              like invoke but returns ok, results...
--   w:advance(seconds)            move the virtual clock, running everything due
--   w:gridWorld()                 box obstacles for workspace Raycast / Blockcast queries
--   w:call(fn, ...)               run fn in a scheduler thread (it may yield); returns its results
--   w:events(player?, remote?)    everything the server fired (see FakeNet:events)
--   w:lastEvent(player?, remote?) / w:clearEvents()
--   w:expect(label, cond) / w:expectEqual(label, a, b) / w:expectEvent(player, remote, pattern) /
--   w:expectNoEvent(player, remote, pattern?) / w:expectError(pattern)
--   w:warnings(pattern?)          the game's warn output
--   w:deliverReceipt(player, productId, purchaseId?)   a Robux purchase reaches ProcessReceipt
--   w:closeServer(maxSeconds?)    run the BindToClose callbacks (default budget 30 s)
--   w:teardown()                  done for you by scenario(...)
--
-- Known differences from the engine: see the headers of the fakes. In short: one server, no
-- physics, no replication delay, signals fire immediately, time moves only when told to.

local Scheduler = require("./scheduler")
local Instances = require("./fakes/instance")
local Signal = require("./fakes/signal")
local FakeNet = require("./fakes/net")
local FakePlayers = require("./fakes/player")
local FakeDataStore = require("./fakes/datastore")
local FakeMarketplace = require("./fakes/marketplace")
local FakeCollection = require("./fakes/collection")
local FakeRunService = require("./fakes/runservice")
local Services = require("./fakes/services")
local Asserts = require("./asserts")
local GridWorld = require("./gridworld")
local roblox = require("@lune/roblox")

local World = {}
World.__index = World

local Scenario = {}
Scenario.World = World
Scenario.Asserts = Asserts

local function formatLog(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[i] = tostring((select(i, ...)))
	end
	return table.concat(parts, " ")
end

function Scenario.new(t, options)
	local opts = options or {}
	local loader = assert(t.loader, "t.loader is missing: the runner must expose the loader to scenarios")
	local seed = opts.seed or 1
	local scheduler = Scheduler.new({ epoch = opts.epoch, maxEvents = opts.maxEvents })
	local instances = Instances.new(scheduler)
	local collection = FakeCollection.new(scheduler, instances)
	instances.collection = collection
	local players = FakePlayers.new(instances, scheduler, opts.players)
	local net = FakeNet.new(instances, scheduler)
	local datastore = FakeDataStore.new(scheduler, { backing = opts.backing, latency = opts.latency })
	local market = FakeMarketplace.new(scheduler, { placeId = opts.placeId })
	local run = FakeRunService.new(scheduler, { isStudio = opts.isStudio })
	local workspace = Services.workspace(instances, scheduler)
	instances.workspace = workspace
	local rng = t.Random.new(seed)

	local self = setmetatable({
		t = t,
		seed = seed,
		scheduler = scheduler,
		instances = instances,
		collection = collection,
		players = players,
		net = net,
		datastore = datastore,
		market = market,
		run = run,
		workspace = workspace,
		rng = rng,
		logs = {},
		closeCallbacks = {},
		_loader = loader,
		_echo = opts.echo == true,
		_torndown = false,
	}, World)

	-- Containers: fake folders that also expose the game's module folders.
	local containers = loader.containers()
	local function container(name: string)
		local inst = instances.new("Folder")
		inst.Name = name
		for key, node in containers[name] or {} do
			instances.expose(inst, key, node)
		end
		return inst
	end
	local replicated = container("ReplicatedStorage")
	-- The fake arcade of the scenarios is the old venue's shape: pin that layout (Config reads this attribute) unless a scenario asks otherwise.
	replicated:SetAttribute("VenueLayout", opts.layout or "current")
	net:setRoot(replicated)

	local policy = Services.policy(opts.policy)
	local http = Services.http(scheduler, seed)
	local services = {
		Players = players.service,
		RunService = run,
		DataStoreService = datastore,
		MarketplaceService = market,
		CollectionService = collection,
		ReplicatedStorage = replicated,
		ServerStorage = container("ServerStorage"),
		ServerScriptService = container("ServerScriptService"),
		Workspace = workspace,
		HttpService = http,
		PolicyService = policy,
		AnalyticsService = Services.recorder("AnalyticsService"),
	}
	for name, service in opts.services or {} do
		services[name] = service
	end
	self.services = services
	self.policy = policy
	self.http = http

	local function emit(kind: string, ...)
		local text = formatLog(...)
		table.insert(self.logs, { kind = kind, text = text, t = scheduler.now })
		if self._echo then
			print(("[%s] %s"):format(kind, text))
		end
	end

	local env = scheduler:globals()
	env.Instance = instances.Instance
	env.workspace = workspace
	env.print = function(...)
		emit("print", ...)
	end
	env.warn = function(...)
		emit("warn", ...)
	end
	env.Random = {
		new = function(s)
			return t.Random.new(s or rng:NextInteger(1, 2147483646))
		end,
	}
	-- Parameter objects for spatial queries: plain tables the fake workspace reads.
	local function paramsFactory()
		return {
			new = function()
				return { FilterType = roblox.Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, IgnoreWater = false }
			end,
		}
	end
	env.RaycastParams = paramsFactory()
	env.OverlapParams = paramsFactory()
	env.typeof = function(value)
		if instances.isInstance(value) then
			return "Instance"
		end
		return typeof(value)
	end

	local gameFields = {
		JobId = opts.jobId or "job-A",
		PlaceId = opts.placeId or 1,
		GameId = opts.gameId or 1,
		BindToClose = function(_, fn)
			table.insert(self.closeCallbacks, fn)
		end,
		IsLoaded = function()
			return true
		end,
	}
	self._world = { services = services, game = gameFields, env = env }
	loader.install(self._world)
	return self
end

-- Loading and time ---------------------------------------------------------------------------------

function World:require(path: string)
	return self.t.load(path)
end

-- Attaches (once) and returns the box world that answers workspace Raycast / Blockcast /
-- GetPartBoundsInBox (see gridworld.luau).
function World:gridWorld()
	if not self._grid then
		self._grid = GridWorld.new(self.instances)
	end
	return self._grid
end

function World:advance(seconds: number)
	self.scheduler:advance(seconds)
end

-- Runs fn in a scheduler thread so it may yield; returns its results, raises its error.
function World:call(fn, ...)
	local results = table.pack(self.scheduler:call(fn, ...))
	if not results[1] then
		error(results[2], 2)
	end
	return table.unpack(results, 2, results.n)
end

-- Players ----------------------------------------------------------------------------------------------

function World:join(name: string, options)
	local player = self.players:join(name, options)
	local settle = options and options.settle
	if settle then
		self.scheduler:advance(settle)
	end
	return player
end

function World:player(name)
	if type(name) == "string" then
		local player = self.players:byName(name)
		assert(player, "no player named " .. name .. " is in the game")
		return player
	end
	return name
end

function World:leave(name, options)
	local player = self:player(name)
	self.players:leave(player)
	local settle = options and options.settle
	if settle then
		self.scheduler:advance(settle)
	end
end

function World:fire(playerOrName, remote: string, ...)
	local player = self:player(playerOrName)
	assert(player.Parent ~= nil, player.Name .. " has left the game; a client that left cannot fire remotes")
	return self.net:clientFire(player, remote, ...)
end

function World:tryInvoke(playerOrName, remote: string, ...)
	local player = self:player(playerOrName)
	assert(player.Parent ~= nil, player.Name .. " has left the game; a client that left cannot invoke remotes")
	return self.net:clientInvoke(player, remote, ...)
end

function World:invoke(playerOrName, remote: string, ...)
	local results = table.pack(self:tryInvoke(playerOrName, remote, ...))
	if not results[1] then
		error(("invoke %s failed: %s"):format(remote, tostring(results[2])), 2)
	end
	return table.unpack(results, 2, results.n)
end

-- Events -----------------------------------------------------------------------------------------------

function World:events(playerOrName, remote: string?)
	local player = if playerOrName ~= nil then self:player(playerOrName) else nil
	return self.net:events(player, remote)
end

function World:lastEvent(playerOrName, remote: string?)
	local list = self:events(playerOrName, remote)
	return list[#list]
end

function World:clearEvents()
	self.net:clear()
end

-- Expectations -------------------------------------------------------------------------------------------

function World:expect(label: string, condition)
	self.t.check(label, condition)
end

function World:expectEqual(label: string, actual, expected)
	self.t.equal(label, actual, expected)
end

-- An event the server fired to the player (or to everyone) whose args match the pattern.
function World:expectEvent(playerOrName, remote: string, pattern, label: string?)
	local list = self:events(playerOrName, remote)
	local found = Asserts.find(
		(function()
			local args = {}
			for _, entry in list do
				table.insert(args, entry.args)
			end
			return args
		end)(),
		pattern or {}
	)
	self.t.check(label or ("the server sent %s %s"):format(remote, Asserts.describe(pattern)), found ~= nil)
	return found
end

function World:expectNoEvent(playerOrName, remote: string, pattern, label: string?)
	local list = self:events(playerOrName, remote)
	local n = 0
	for _, entry in list do
		if pattern == nil or Asserts.matches(entry.args, pattern) then
			n += 1
		end
	end
	self.t.check(label or ("the server did not send %s %s (%d did)"):format(remote, Asserts.describe(pattern), n), n == 0)
end

-- Claims an error raised in a scheduler thread: it must exist and match; then it is cleared.
function World:expectError(pattern: string?, label: string?)
	local errors = self.scheduler.errors
	local found = nil
	for i, e in errors do
		if pattern == nil or string.find(e.message, pattern) then
			found = i
			break
		end
	end
	self.t.check(label or ("a thread raised an error matching %s"):format(tostring(pattern)), found ~= nil)
	if found then
		table.remove(errors, found)
	end
end

function World:errors()
	return self.scheduler.errors
end

-- The game's warn() lines, optionally only those matching a Lua pattern.
function World:warnings(pattern: string?)
	local out = {}
	for _, entry in self.logs do
		if entry.kind == "warn" and (pattern == nil or string.find(entry.text, pattern)) then
			table.insert(out, entry.text)
		end
	end
	return out
end

-- Marketplace ---------------------------------------------------------------------------------------------

function World:deliverReceipt(playerOrName, productId: number, purchaseId: string?)
	local player = if type(playerOrName) == "number" then playerOrName else self:player(playerOrName)
	local results = table.pack(self.scheduler:call(function()
		return self.market:deliverReceipt(player, productId, purchaseId)
	end))
	if not results[1] then
		error(results[2], 2)
	end
	return results[2]
end

-- Runs fn (a market method call) in a scheduler thread: `w:market("redeliver")`.
function World:marketCall(method: string, ...)
	local args = table.pack(...)
	return self:call(function()
		return self.market[method](self.market, table.unpack(args, 1, args.n))
	end)
end

-- Shutdown ---------------------------------------------------------------------------------------------------

-- Runs the BindToClose callbacks together and lets them use up to maxSeconds. Returns whether all
-- finished in time.
function World:closeServer(maxSeconds: number?)
	local pending = #self.closeCallbacks
	for _, callback in self.closeCallbacks do
		self.scheduler:spawn(function()
			callback()
			pending -= 1
		end)
	end
	return self.scheduler:runUntil(function()
		return pending <= 0
	end, maxSeconds or 30)
end

function World:teardown()
	if self._torndown then
		return
	end
	self._torndown = true
	self._loader.uninstall()
end

-- Entry points -------------------------------------------------------------------------------------------------------

local function runWorld(t, name: string, opts, fn, seed)
	t.test(name, function()
		local w = Scenario.new(t, {
			seed = seed or (opts and opts.seed),
			isStudio = opts and opts.isStudio,
			jobId = opts and opts.jobId,
			placeId = opts and opts.placeId,
			epoch = opts and opts.epoch,
			latency = opts and opts.latency,
			backing = opts and opts.backing,
			policy = opts and opts.policy,
			services = opts and opts.services,
			echo = opts and opts.echo,
			maxEvents = opts and opts.maxEvents,
			players = opts and opts.players,
		})
		local ok, err = xpcall(fn, function(e)
			return debug.traceback(tostring(e), 2)
		end, w, seed)
		if ok then
			local errors = w.scheduler.errors
			t.check(
				("%s: no scheduler thread raised an error%s"):format(name, if #errors > 0 then " (first: " .. errors[1].message .. ")" else ""),
				#errors == 0
			)
		end
		w:teardown()
		if not ok then
			error(err, 0)
		end
	end)
end

function Scenario.run(t, name: string, a, b)
	if type(a) == "function" then
		runWorld(t, name, nil, a, nil)
	else
		runWorld(t, name, a, b, nil)
	end
end

-- Runs the scenario once per seed (a new world each, seeded), through t.forSeeds so a failing
-- seed is named and can be rerun with --seed.
function Scenario.forSeeds(t, name: string, count: number, a, b)
	local opts, fn = nil, a
	if type(a) ~= "function" then
		opts, fn = a, b
	end
	t.forSeeds(name, count, function(seed)
		runWorld(t, name, opts, fn, seed)
	end)
end

Scenario.Signal = Signal

return setmetatable(Scenario, {
	__call = function(_, t, name: string, a, b)
		return Scenario.run(t, name, a, b)
	end,
})
