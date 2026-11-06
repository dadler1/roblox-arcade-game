-- Verifier helper (arcade-refresh): run in the Server datamodel of a playtest (report-receiver.py must run). Installs
-- ReplicatedStorage.UIAudit (overlap, uicheck, tokens, Mine, Digits) and ServerStorage.Harness in the playtest copy only.
local H = game:GetService("HttpService")
local function get(path)
	return H:GetAsync("http://127.0.0.1:34891/" .. path, true)
end
local f = Instance.new("Folder")
f.Name = "UIAudit"
f.Parent = game.ReplicatedStorage
for _, n in { "overlap", "uicheck" } do
	local m = Instance.new("ModuleScript")
	m.Name = n
	m.Source = get("kit/" .. n .. ".luau")
	m.Parent = f
end
local v = Instance.new("StringValue")
v.Name = "tokens"
v.Value = get("adapter/ui-tokens.json")
v.Parent = f
local mine = Instance.new("ModuleScript")
mine.Name = "Mine"
mine.Source = get("script/verify-mine.luau")
mine.Parent = f
local dig = Instance.new("ModuleScript")
dig.Name = "Digits"
dig.Source = get("script/verify-digits.luau")
dig.Parent = f
local rec = Instance.new("ModuleScript")
rec.Name = "Rec"
rec.Source = get("script/verify-rec.luau")
rec.Parent = f
local hz = Instance.new("ModuleScript")
hz.Name = "Harness"
hz.Source = get("script/verify-harness.luau")
hz.Parent = game.ServerStorage
_G.H = require(hz:Clone())
return "verify helpers installed"
