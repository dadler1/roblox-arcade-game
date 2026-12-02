-- UI.label's text floor (card readable-text, R-0079): the default MinTextSize is Config.UIKit.MinText, and no label in src/client
-- passes a lower one. UI.label needs Roblox, so this reads the source.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local Config = t.load("src/shared/Config.luau")

	t.test("AC3a: UI.label sets MinTextSize to the floor when the caller passes none", function()
		local src = fs.readFile("src/client/UI.luau")
		t.check("default is Config.UIKit.MinText", src:find("MinTextSize = props.MinTextSize or Config.UIKit.MinText", 1, true) ~= nil)
		t.equal("the floor is 16", Config.UIKit.MinText, 16)
	end)

	t.test("AC3a: no UI.label in src/client passes a size under the floor", function()
		local bad = {}
		local function scan(dir)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif name:match("%.luau$") then
					local n = 0
					for line in fs.readFile(path):gmatch("[^\n]+") do
						n += 1
						for _, key in { "MinTextSize", "MaxTextSize" } do
							for v in line:gmatch(key .. " = (%d+)") do
								if tonumber(v) < Config.UIKit.MinText then
									table.insert(bad, path .. ":" .. n)
								end
							end
						end
					end
				end
			end
		end
		scan("src/client")
		t.equal("labels under the floor: " .. table.concat(bad, ", "), #bad, 0)
	end)
end
