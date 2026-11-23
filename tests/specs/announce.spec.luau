-- Card f55135: an Announce carries no emoji. The server sends the line and, for a tournament, an Icons key ("trophy") as the third
-- argument; the client draws that icon in its toast (client/DrawnIcons through UI.icon) and writes the chat line with no icon text.
-- A text emoji did not render in the toast font and could not be tinted or sized.

local fs = require("@lune/fs")

return function(t)
	local function walk(dir: string, out: { string })
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				walk(path, out)
			elseif string.sub(name, -5) == ".luau" then
				table.insert(out, path)
			end
		end
	end
	local function hasEmoji(text: string): boolean
		for _, codepoint in utf8.codes(text) do
			if codepoint >= 0x2190 and codepoint ~= 0x00B7 and codepoint ~= 0x2026 then
				return true
			end
		end
		return false
	end

	local files = {}
	walk("src/server", files)
	local icons = fs.readFile("src/client/Icons.luau")
	local announcers = 0
	t.test("no server Announce holds an emoji, and a named icon is a drawn Icons key", function()
		for _, path in files do
			local text = fs.readFile(path)
			-- every FireAllClients call on the Announce event, up to the end of its argument list
			for args in string.gmatch(text, 'event%("Announce"%):FireAllClients%((.-)%)\n') do
				announcers += 1
				t.check(path .. ": the Announce arguments hold no emoji (" .. args .. ")", not hasEmoji(args))
				local key = args:match(', nil, "([%w_]+)"')
				if key then
					t.check(path .. ": the icon key " .. key .. " is a drawn icon in Icons.luau", icons:find("\n\t" .. key .. ' = { drawn = "', 1, true) ~= nil)
				end
			end
		end
		t.check("the scan found the Announce calls (" .. announcers .. ")", announcers >= 2)
	end)

	t.test("every tournament announcement string is free of emoji", function()
		local text = fs.readFile("src/server/TournamentService.luau")
		local count = 0
		for line in string.gmatch(text, "announce%((.-)%)") do
			count += 1
			t.check("announce(" .. line .. ") holds no emoji", not hasEmoji(line))
		end
		t.check("the tournament announces at least four things (" .. count .. ")", count >= 4)
		t.check("the announce helper passes the trophy key", text:find('FireAllClients(text, nil, "trophy")', 1, true) ~= nil)
		t.check("TournamentService.luau has no emoji at all", not hasEmoji(text))
	end)

	t.test("the client writes the chat line with no icon text and draws the icon in a toast", function()
		local main = fs.readFile("src/client/Main.client.luau")
		local from = main:find('Net.event("Announce").OnClientEvent', 1, true) or 1
		local handler = main:sub(from, from + 1200)
		t.check("the chat line has no icon prefix", handler:find('"%s %s"', 1, true) == nil and not hasEmoji(handler))
		t.check("an announcement with an icon key shows a toast with the drawn icon", handler:find("toastWhenFree(text, 5, icon)", 1, true) ~= nil)
		local toast = main:sub(main:find("local function toast(", 1, true), main:find("local function toastWhenFree", 1, true))
		t.check("the toast draws its icon with UI.icon", toast:find("UI.icon(iconName", 1, true) ~= nil)
	end)
end
