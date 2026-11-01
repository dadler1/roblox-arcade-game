-- Lists a hash of every script Studio will play with, to compare with the repo
-- (see compare-hashes.py). Run with execute_luau, datamodel_type "Edit".
-- One line per script: "<root>/<path> <hash>:<length>", e.g. "client/Games/RunEscape 12345:23901".
local roots = {
	{ "shared", game.ReplicatedStorage.Shared },
	{ "server", game.ServerScriptService.Server },
	{ "client", game.StarterPlayer.StarterPlayerScripts.Client },
}
local out = {}

local function hash(src)
	src = src:gsub("\r\n", "\n")
	local h = 0
	for i = 1, #src do
		h = (h * 31 + string.byte(src, i)) % 2147483629
	end
	return h .. ":" .. #src
end

local function walk(inst, path)
	for _, child in inst:GetChildren() do
		if child:IsA("LuaSourceContainer") then
			out[#out + 1] = path .. "/" .. child.Name .. " " .. hash(child.Source)
		end
		if #child:GetChildren() > 0 then
			walk(child, path .. "/" .. child.Name)
		end
	end
end

for _, r in roots do
	walk(r[2], r[1])
end
return table.concat(out, "\n")
