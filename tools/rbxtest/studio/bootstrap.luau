--!nonstrict
-- Studio-side loader for the rehearsal. An agent runs it through execute_luau, one line per call.
--
--   Edit datamodel (loadstring and HttpService work there):
--     return loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34891/kit/bootstrap.luau", true))()("<phase>", "<run>")
--   Server and Client datamodels of a playtest (loadstring is off there, the kit is a folder of
--   ModuleScripts that the first Edit phase installed in ReplicatedStorage):
--     return require(game.ReplicatedStorage.RbxtestKit.bootstrap:Clone())("<phase>", "<run>")
--   (the clone makes the plugin context evaluate the module afresh every call). The phase "refresh"
--   installs the kit again from the receiver, in Edit or in the Server datamodel of a playtest (the new
--   folder replicates to the clients): for fixing an adapter without restarting the playtest.
--
-- It builds the runtime `rt` that rehearsal_core expects (see that file), then runs the phase from the
-- game's adapter and returns a short text. In Edit every call fetches the kit and the adapter fresh from
-- the receiver (tools/rbxtest/python/report-receiver.py); in a playtest the installed copy is used, which
-- is the same text because the playtest started after the install.
--
-- HTTP works in Edit and in the Server datamodel only (the engine refuses it on a client), so a client
-- phase files its part through a RemoteEvent that the Server datamodel creates and listens to
-- (ReplicatedStorage.RbxtestRelay, made by `rt.openRelay()` in the first Server phase; it exists only
-- in the playtest copy and carries nothing else).
--
-- State that must outlive one call lives in `shared.rbxtest.state` (a datamodel keeps its own `shared`).
-- Nothing here requires a game module: the adapter reaches the game through its own dev hook.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BASE = "http://127.0.0.1:34891"
local KIT_FOLDER = "RbxtestKit"
local RELAY = "RbxtestRelay"
local MODULES = { "audit", "contract", "budgets", "console", "nav", "assets", "perf", "rehearsal_core" }
local JSON_FILES = { "contract.json", "budgets.json", "console-allowlist.json" }

shared.rbxtest = shared.rbxtest or { state = {} }
local rt = shared.rbxtest
rt.base = BASE

local function fetch(path: string): string
	return HttpService:GetAsync(BASE .. path, true) -- true: never a cached copy
end
rt.get = fetch

function rt.datamodel(): string
	if RunService:IsEdit() then
		return "Edit"
	elseif RunService:IsServer() then
		return "Server"
	end
	return "Client"
end

local function kitFolder(): Instance?
	return ReplicatedStorage:FindFirstChild(KIT_FOLDER)
end

local cache = {}

local function compile(source: string, name: string): any
	local chunk, err = loadstring(source, "=" .. name)
	if not chunk then
		error("could not compile " .. name .. ": " .. tostring(err))
	end
	return chunk()
end

-- A kit module: required from the installed folder in a playtest, fetched and compiled in Edit.
function rt.module(name: string): any
	if rt.datamodel() ~= "Edit" then
		local folder = kitFolder()
		local inst = folder and folder:FindFirstChild(name)
		assert(inst, "RbxtestKit." .. name .. " is not installed: run the prepare phase before starting the playtest")
		return require(inst:Clone())
	end
	local key = "kit/" .. name
	if cache[key] == nil then
		cache[key] = compile(fetch("/" .. key .. ".luau"), key)
	end
	return cache[key]
end

function rt.adapter(): any
	if rt.datamodel() ~= "Edit" then
		local folder = kitFolder()
		local inst = folder and folder:FindFirstChild("rehearsal")
		assert(inst, "RbxtestKit.rehearsal is not installed: run the prepare phase before starting the playtest")
		return require(inst:Clone())
	end
	if cache.adapter == nil then
		cache.adapter = compile(fetch("/adapter/rehearsal.luau"), "adapter/rehearsal")
	end
	return cache.adapter
end

-- A JSON file of the adapter (contract, budgets, allowlist), decoded.
function rt.adapterJson(name: string): any
	local folder = kitFolder()
	local value = folder and folder:FindFirstChild(name)
	if value and value:IsA("StringValue") then
		return HttpService:JSONDecode(value.Value)
	end
	return HttpService:JSONDecode(fetch("/adapter/" .. name))
end

-- Edit only: puts the kit and the adapter into ReplicatedStorage.RbxtestKit for the playtest to use.
function rt.installKit()
	rt.removeKit()
	local folder = Instance.new("Folder")
	folder.Name = KIT_FOLDER
	local function module(name: string, source: string)
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = source
		m.Parent = folder
	end
	for _, name in MODULES do
		module(name, fetch("/kit/" .. name .. ".luau"))
	end
	module("bootstrap", fetch("/kit/bootstrap.luau"))
	module("rehearsal", fetch("/adapter/rehearsal.luau"))
	for _, name in JSON_FILES do
		local v = Instance.new("StringValue")
		v.Name = name
		v.Value = fetch("/adapter/" .. name)
		v.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	return #folder:GetChildren()
end

-- Edit only: takes the kit away again. True if there was one.
function rt.removeKit(): boolean
	local folder = kitFolder()
	if folder then
		folder:Destroy()
		return true
	end
	return false
end

function rt.time(): number
	return os.time()
end

function rt.clock(): number
	return os.clock()
end

function rt.wait(seconds: number)
	task.wait(seconds)
end

rt.json = {
	encode = function(value: any): string
		return HttpService:JSONEncode(value)
	end,
	decode = function(text: string): any
		return HttpService:JSONDecode(text)
	end,
}

-- Sends a JSON text to the receiver (Edit and Server datamodels).
function rt.postHttp(run: string, part: string, body: string): (boolean, string)
	local ok, result = pcall(function()
		return HttpService:RequestAsync({
			Url = ("%s/report?run=%s&part=%s"):format(BASE, run, part),
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = body,
		})
	end)
	if not ok then
		return false, tostring(result)
	end
	return result.Success, result.Body
end

-- Server datamodel: the RemoteEvent a client files its parts through, and the listener that posts them.
function rt.openRelay(): Instance
	local relay = ReplicatedStorage:FindFirstChild(RELAY)
	if not relay then
		relay = Instance.new("RemoteEvent")
		relay.Name = RELAY
		relay.Parent = ReplicatedStorage
	end
	if not rt.relayListening then
		rt.relayListening = true
		relay.OnServerEvent:Connect(function(_, run, part, body)
			if type(run) == "string" and type(part) == "string" and type(body) == "string" and #body < 200000 then
				rt.postHttp(run, part, body)
			end
		end)
	end
	return relay
end

function rt.post(run: string, part: string, value: any): (boolean, string)
	local body = HttpService:JSONEncode(value)
	if rt.datamodel() == "Client" then
		local relay = ReplicatedStorage:FindFirstChild(RELAY)
		if not relay then
			return false, "no ReplicatedStorage." .. RELAY .. ": run the boot phase (Server) first"
		end
		relay:FireServer(run, part, body)
		return true, "relayed through the Server datamodel"
	end
	return rt.postHttp(run, part, body)
end

return function(phase: string, run: string?): string
	if phase == "refresh" then
		local ok, count = pcall(rt.installKit)
		return if ok then ("kit installed again: %d items"):format(count) else "refresh failed: " .. tostring(count)
	end
	local ok, result = pcall(function()
		return rt.module("rehearsal_core").run(rt, phase, run)
	end)
	if not ok then
		return "rehearsal error: " .. tostring(result)
	end
	return result
end
