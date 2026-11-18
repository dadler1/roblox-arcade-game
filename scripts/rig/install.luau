--!nonstrict
-- Rig install: puts the rbxtest kit, the rehearsal adapter and the rig's adapters into ReplicatedStorage.RbxtestKit (Edit datamodel,
-- before the playtest starts; the playtest copies it), or takes them out again. Run with execute_luau, datamodel_type "Edit", the
-- receiver running (python tools/rbxtest/python/report-receiver.py). Nothing is saved: never save the place with the kit in it
-- (run MODE "remove" when the stretch is done; scripts/rig/run.py reminds you).
-- Same code as the rehearsal's `prepare` install, plus rig_common, rig_l5, rig_bot (tests/adapters/) and the kit's uicheck and overlap.
local MODE = "install" -- "install" | "remove"

local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local BASE = "http://127.0.0.1:34891"

local function fetch(path: string): string
	return HttpService:GetAsync(BASE .. path, true)
end

local boot = loadstring(fetch("/kit/bootstrap.luau"))()
local rt = shared.rbxtest

if MODE == "remove" then
	return if rt.removeKit() then "kit removed" else "no kit was installed"
end

local count = rt.installKit()
local folder = RS:FindFirstChild("RbxtestKit")
local function module(name: string, source: string)
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = source
	m.Parent = folder
end
for _, name in { "rig_common", "rig_l5", "rig_bot" } do
	module(name, fetch("/adapter/" .. name .. ".luau"))
end
for _, name in { "uicheck", "overlap" } do
	module(name, fetch("/kit/" .. name .. ".luau"))
end
return ("kit installed: %d items, plus the rig adapters (%d in the folder)"):format(count, #folder:GetChildren())
