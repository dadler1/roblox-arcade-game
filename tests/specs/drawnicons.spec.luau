-- The icons drawn in code (client/DrawnIcons): every kind it lists has a drawing, names are unique, the file holds no emoji or
-- text arrows and no raw colour, and the screens ask only for kinds that exist.

local fs = require("@lune/fs")

return function(t)
	local source = fs.readFile("src/client/DrawnIcons.luau")
	local kinds = {}
	for list in string.gmatch(source, "DrawnIcons%.Kinds =%s*{([^}]*)}") do
		for kind in string.gmatch(list, '"(%w+)"') do
			table.insert(kinds, kind)
		end
	end
	t.check("the module lists its kinds (" .. #kinds .. ")", #kinds >= 10)
	local seen = {}
	for _, kind in kinds do
		t.check("kind " .. kind .. " is listed once", not seen[kind])
		seen[kind] = true
		t.check("kind " .. kind .. " has a drawing", string.find(source, 'kind == "' .. kind .. '"', 1, true) ~= nil)
	end
	local clean = true
	for _, codepoint in utf8.codes(source) do
		if codepoint >= 0x2190 and codepoint ~= 0x00B7 and codepoint ~= 0x2026 then
			clean = false
		end
	end
	t.check("no emoji or arrow in DrawnIcons", clean)
	t.check("no raw colour in DrawnIcons", not string.find(source, "Color3.", 1, true))
	-- Snack art is drawn (card ui-window-family, A7): every snack's icon is a drawn kind, none is an emoji.
	local Snacks = t.load("src/shared/Snacks.luau")
	for _, snack in Snacks.list do
		t.check(snack.id .. "'s icon is a drawn kind (" .. snack.icon .. ")", seen[snack.icon] == true)
	end
	for _, kind in { "play", "trophy", "fries", "corn", "pizza", "pretzel", "cup", "swap" } do
		t.check("DrawnIcons has the new kind " .. kind, seen[kind] == true)
	end
	-- The icons the screens ask for by name (UI.icon) are drawn kinds where Icons.luau says so: the ticket, the star, the trophy, the
	-- play pointer and the tick are drawn, and Quests' goal icons are among them (A8, A10).
	local icons = fs.readFile("src/client/Icons.luau")
	for name, kind in { ticket = "ticket", star = "star", trophy = "trophy", play = "play", check = "tick", stamp = "tick", left = "left", swap = "swap" } do
		local entry = icons:match("\n\t" .. name .. ' = { drawn = "(%w+)"')
		t.check("Icons." .. name .. " is the drawn " .. kind, entry == kind)
		t.check("the drawn kind " .. kind .. " of Icons." .. name .. " exists", seen[kind] == true)
	end
	local Config = t.load("src/shared/Config.luau")
	for _, goal in Config.Quests.Goals or Config.Quests.Pool or {} do
		if goal.icon == "play" or goal.icon == "star" or goal.icon == "trophy" then
			t.check("goal " .. goal.id .. " uses a drawn icon (" .. goal.icon .. ")", icons:find("\n\t" .. goal.icon .. ' = { drawn = "', 1, true) ~= nil)
		end
	end
	-- every draw call in the client names a known kind
	for _, path in { "src/client/WheelMenu.luau" } do
		local text = fs.readFile(path)
		for kind in string.gmatch(text, 'drawIcon%([^,]+, "(%w+)"') do
			t.check(path .. " draws a known kind: " .. kind, seen[kind] == true)
		end
	end
end
