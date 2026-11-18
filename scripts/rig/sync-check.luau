--!nonstrict
-- Rig sync check: compares every script Studio will play with the repo (the receiver's /sync route) in one call.
-- Run with execute_luau, datamodel_type "Edit", the receiver running (python tools/rbxtest/python/report-receiver.py).
-- Returns "0 differ (N scripts)" or "K differ: name (studio|repo), ...". Same hash as studio-hashes.luau / compare-hashes.py.
local HttpService = game:GetService("HttpService")
local repo = HttpService:JSONDecode(HttpService:GetAsync("http://127.0.0.1:34891/sync", true))

local roots = {
	{ "shared", game.ReplicatedStorage.Shared },
	{ "server", game.ServerScriptService.Server },
	{ "client", game.StarterPlayer.StarterPlayerScripts.Client },
}

local function hash(src)
	src = src:gsub("\r\n", "\n")
	local h = 0
	for i = 1, #src do
		h = (h * 31 + string.byte(src, i)) % 2147483629
	end
	return h .. ":" .. #src
end

local studio = {}
local function walk(inst, path)
	for _, child in inst:GetChildren() do
		if child:IsA("LuaSourceContainer") then
			studio[path .. "/" .. child.Name] = hash(child.Source)
		end
		if #child:GetChildren() > 0 then
			walk(child, path .. "/" .. child.Name)
		end
	end
end
for _, r in roots do
	walk(r[2], r[1])
end

local diffs = {}
local count = 0
for name, h in repo do
	count += 1
	if studio[name] ~= h then
		diffs[#diffs + 1] = ("%s (%s|%s)"):format(name, tostring(studio[name]), h)
	end
end
for name in studio do
	if not repo[name] then
		diffs[#diffs + 1] = name .. " (studio only)"
	end
end
table.sort(diffs)
if #diffs == 0 then
	return ("0 differ (%d scripts)"):format(count)
end
return ("%d differ: %s"):format(#diffs, table.concat(diffs, ", "))
