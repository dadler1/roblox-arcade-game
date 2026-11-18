-- Loads the game's ModuleScripts from src/ under Lune, outside Studio.
--
-- Game code finds modules through Roblox instances (script.Parent.Config,
-- game.ReplicatedStorage.Shared.Sim.Snake). This loader gives each module a
-- `script` and a `game` made of small proxy objects that map those paths
-- onto the folders in default.project.json, so the same files run unchanged.
--
-- Only what the tested modules use is provided: Roblox datatypes from
-- @lune/roblox, a deterministic Random, and stub services. A fake clock
-- (Loader.clock) stands in for os.clock and workspace:GetServerTimeNow.
--
-- An L2 scenario installs a "world" (Loader.install) that replaces the stubs: its `services` answer
-- game:GetService / game.<Service>, its `game` table adds members such as JobId and BindToClose, and
-- its `env` overrides the module globals (task, os, Instance, workspace, print, warn, Random ...).
-- Installing or uninstalling forgets every loaded module, so the next require sees the new world.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Loader = {}

-- Where each Studio container lives on disk (from default.project.json).
local ROOTS = {
	ReplicatedStorage = { Shared = "src/shared" },
	ServerScriptService = { Server = "src/server" },
	StarterPlayer = { StarterPlayerScripts = { Client = "src/client" } },
}

-- Fake clock, advanced by tests.
Loader.clock = { now = 1000 }

-- A small deterministic Random (xorshift). It doesn't match Roblox's
-- sequence, but it is repeatable, which is all the tests need.
local Random = {}
Random.__index = Random
function Random.new(seed: number?)
	local s = math.floor(seed or 1) % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return setmetatable({ state = s }, Random)
end
function Random:_next(): number
	local x = self.state
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	self.state = x
	return x / 4294967296
end
function Random:NextNumber(min: number?, max: number?): number
	local lo, hi = min or 0, max or 1
	return lo + self:_next() * (hi - lo)
end
function Random:NextInteger(min: number, max: number): number
	return min + math.floor(self:_next() * (max - min + 1))
end
function Random:Clone()
	return setmetatable({ state = self.state }, Random)
end

-- Stub services and signals for modules that touch them at load time.
local function signal()
	return {
		Connect = function()
			return { Disconnect = function() end }
		end,
	}
end
local stubService = setmetatable({}, {
	__index = function(_, key)
		if key == "Heartbeat" or key == "RenderStepped" or key == "PlayerAdded" or key == "PlayerRemoving" then
			return signal()
		end
		return function()
			return nil
		end
	end,
})

local workspaceStub = {
	GetServerTimeNow = function()
		return Loader.clock.now
	end,
	-- An empty world: nothing is found in it.
	FindFirstChild = function()
		return nil
	end,
}

-- A CollectionService that remembers tags. Lune instances have no tag store, so the tags live in a
-- hidden attribute on the instance itself (comma separated).
local function tagsOf(instance: any): { string }
	local out = {}
	for tag in string.gmatch(tostring(instance:GetAttribute("__tags") or ""), "[^,]+") do
		table.insert(out, tag)
	end
	return out
end
local collectionService = {
	AddTag = function(_, instance: any, tag: string)
		local tags = tagsOf(instance)
		if not table.find(tags, tag) then
			table.insert(tags, tag)
			instance:SetAttribute("__tags", table.concat(tags, ","))
		end
	end,
	RemoveTag = function(_, instance: any, tag: string)
		local tags = tagsOf(instance)
		local at = table.find(tags, tag)
		if at then
			table.remove(tags, at)
			instance:SetAttribute("__tags", table.concat(tags, ","))
		end
	end,
	HasTag = function(_, instance: any, tag: string)
		return table.find(tagsOf(instance), tag) ~= nil
	end,
	GetTags = function(_, instance: any)
		return tagsOf(instance)
	end,
}

local cache: { [string]: any } = {}
local compiled: { [string]: string } = {} -- compiled bytecode by path (the source never changes in a run)
local activeWorld: any = nil
local node -- forward declaration

-- Every folder and file under src/, scanned once up front: Lune can't touch
-- the file system inside the proxies' metamethods.
local dirs: { [string]: boolean } = {}
local files: { [string]: boolean } = {}
local function scan(dir: string)
	dirs[dir] = true
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			scan(p)
		else
			files[p] = true
		end
	end
end
scan("src")

local function fileFor(dir: string, name: string): string?
	for _, ext in { ".luau", ".server.luau", ".client.luau" } do
		local p = dir .. "/" .. name .. ext
		if files[p] then
			return p
		end
	end
	return nil
end

local function dirname(path: string): string?
	return string.match(path, "^(.*)/[^/]+$")
end

-- A proxy for a folder or module file. `mapping` is set for the Studio
-- containers above src/ (game.ReplicatedStorage and friends).
node = function(path: string, mapping: any?)
	local self = { __path = path }
	return setmetatable(self, {
		__index = function(_, key)
			if key == "Parent" then
				local parent = dirname(path)
				return if parent and not mapping then node(parent, nil) else nil
			elseif key == "Name" then
				return string.match(path, "([^/]+)$")
			elseif key == "WaitForChild" or key == "FindFirstChild" then
				return function(proxy, child)
					return proxy[child]
				end
			end
			if mapping then
				local target = mapping[key]
				if type(target) == "string" then
					return node(target, nil)
				elseif type(target) == "table" then
					return node(path .. "/" .. key, target)
				end
				return nil
			end
			if dirs[path .. "/" .. key] then
				return node(path .. "/" .. key, nil)
			end
			local file = fileFor(path, key)
			if file then
				-- A file's own path, minus its extension, so .Parent works.
				local proxy = node(path .. "/" .. key, nil)
				rawset(proxy, "__file", file)
				return proxy
			end
			return nil
		end,
	})
end

local gameProxy = setmetatable({}, {
	__index = function(_, key)
		if activeWorld then
			local field = activeWorld.game[key]
			if field ~= nil then
				return field
			end
			local service = activeWorld.services[key]
			if service ~= nil then
				return service
			end
		end
		if key == "GetService" then
			return function(_, name)
				if activeWorld and activeWorld.services[name] ~= nil then
					return activeWorld.services[name]
				end
				if ROOTS[name] then
					return node("game/" .. name, ROOTS[name])
				elseif name == "Workspace" then
					return workspaceStub
				elseif name == "CollectionService" then
					return collectionService
				end
				return stubService
			end
		end
		if ROOTS[key] then
			return node("game/" .. key, ROOTS[key])
		elseif key == "Workspace" then
			return workspaceStub
		end
		return stubService
	end,
})

local function load(path: string): any
	if cache[path] ~= nil then
		return cache[path]
	end
	local bytecode = compiled[path]
	if not bytecode then
		bytecode = luau.compile(fs.readFile(path))
		compiled[path] = bytecode
	end
	local scriptProxy = node((string.gsub(path, "%.[%w%.]*luau$", "")), nil)
	local env = {
		script = scriptProxy,
		game = gameProxy,
		workspace = workspaceStub,
		Random = Random,
		-- Background loops and timers don't run in tests; specs drive time.
		task = {
			spawn = function() end,
			delay = function() end,
			defer = function() end,
			wait = function()
				return 0
			end,
		},
		Vector2 = roblox.Vector2,
		Vector3 = roblox.Vector3,
		Color3 = roblox.Color3,
		CFrame = roblox.CFrame,
		PhysicalProperties = roblox.PhysicalProperties,
		UDim = roblox.UDim,
		UDim2 = roblox.UDim2,
		ColorSequence = roblox.ColorSequence,
		Enum = roblox.Enum,
		Instance = roblox.Instance,
		os = setmetatable({
			clock = function()
				return Loader.clock.now
			end,
		}, { __index = os }),
		require = function(target)
			if type(target) == "table" and target.__path then
				local p = rawget(target, "__file") or fileFor(dirname(target.__path) or "", string.match(target.__path, "([^/]+)$") :: string)
				assert(p, "No module at " .. target.__path)
				return load(p)
			end
			return require(target)
		end,
	}
	if activeWorld then
		for name, value in activeWorld.env do
			env[name] = value
		end
	end
	local chunk = luau.load(bytecode, { debugName = path, environment = env, injectGlobals = true })
	local result = chunk()
	cache[path] = result
	return result
end

-- Requires a game module by its path relative to the repo, e.g.
-- "src/shared/Sim/Snake.luau".
function Loader.require(path: string): any
	return load(path)
end

-- Forgets loaded modules, so a test can edit Config and reload.
function Loader.reset()
	table.clear(cache)
end

-- Installs an L2 world (see the header). `world` = { services = {}, game = {}, env = {} }.
function Loader.install(world: any)
	assert(type(world) == "table" and world.services and world.game and world.env, "a world needs services, game and env tables")
	activeWorld = world
	table.clear(cache)
end

function Loader.uninstall()
	activeWorld = nil
	table.clear(cache)
end

function Loader.worldInstalled(): boolean
	return activeWorld ~= nil
end

-- The module folders under each Studio container, for a world to expose on its own container
-- objects: { ReplicatedStorage = { Shared = <proxy> }, ServerScriptService = { Server = <proxy> }, ... }.
function Loader.containers(): { [string]: { [string]: any } }
	local out = {}
	for container, mapping in ROOTS do
		local root = node("game/" .. container, mapping)
		local children = {}
		for key in mapping do
			children[key] = root[key]
		end
		out[container] = children
	end
	return out
end

Loader.Random = Random
Loader.Vector2 = roblox.Vector2

return Loader
