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
	local snackIcons = {}
	for _, snack in Snacks.list do
		t.check(snack.id .. "'s icon is a drawn kind (" .. snack.icon .. ")", seen[snack.icon] == true)
		-- card c8e2fb: each snack has its own picture (BagelBites was a pizza, the Slush and the Cola were both a cup)
		t.check(snack.id .. "'s icon " .. snack.icon .. " is used by no other snack", snackIcons[snack.icon] == nil)
		snackIcons[snack.icon] = snack.id
	end
	for _, kind in { "bagel", "slush", "cola" } do
		t.check("DrawnIcons has the snack kind " .. kind, seen[kind] == true)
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
	-- V3 (verifier, R-0037): How to Play's More games and Back to top buttons carry the drawn down and up arrows. "down" had no entry in
	-- Icons.luau, so UI.icon fell back to the help glyph (an emoji "?"), and "up" was the emoji "⏫". Every icon name a screen asks for
	-- must exist in Icons (a missing name falls back silently to the help glyph), and these two must be drawn.
	for name, kind in { up = "up", down = "down" } do
		local entry = icons:match("\n\t" .. name .. ' = { drawn = "(%w+)"')
		t.check("Icons." .. name .. " is the drawn " .. kind, entry == kind)
		t.check("the drawn kind " .. kind .. " of Icons." .. name .. " exists", seen[kind] == true)
	end
	-- Card d656dd: the gift, flame, lock and spinner are drawn kinds in Icons.luau (each its own kind, no glyph fallback), and the gift and
	-- lock shown in Gift and Quests are drawn beside their words, not typed into the string.
	for name, kind in { gift = "gift", flame = "flame", lock = "lock", spinner = "spinner", paw = "paw" } do
		local entry = icons:match("\n\t" .. name .. ' = { drawn = "(%w+)"')
		t.check("Icons." .. name .. " is the drawn " .. kind, entry == kind)
		t.check("the drawn kind " .. kind .. " of Icons." .. name .. " exists", seen[kind] == true)
		local line = icons:match("\n\t" .. name .. " = ([^\n]*)") or ""
		t.check("Icons." .. name .. " keeps no glyph fallback", line:find("glyph", 1, true) == nil)
	end
	-- Card a8a7b4: every icon a quest goal or a perk names (Config.Quests.Pool, Config.Perks.Kinds) resolves to a drawn kind in Icons.luau, so
	-- the "Goal done!" tile and the goal rows never fall back to a glyph that renders as a black tile with a white triangle.
	do
		local Config = t.load("src/shared/Config.luau")
		local names = {}
		for _, goal in Config.Quests.Pool do
			names[goal.icon] = "goal " .. goal.id
		end
		for kindName, perk in Config.Perks.Kinds do
			if perk.icon then
				names[perk.icon] = "perk " .. kindName
			end
		end
		local count = 0
		for name, who in names do
			count += 1
			local drawn = icons:match("\n\t" .. name .. ' = { drawn = "(%w+)"')
			t.check(who .. " uses the icon " .. name .. ", which Icons.luau draws", drawn ~= nil and seen[drawn] == true)
		end
		t.check("the scan found the goal and perk icons (" .. count .. ")", count >= 14)
	end
	local gift = fs.readFile("src/client/Gift.luau")
	t.check("Gift draws the gift beside its captions", select(2, gift:gsub('UI%.icon%("gift", 20%)', "")) >= 1)
	t.check("Quests draws the padlock beside the locked note", fs.readFile("src/client/Quests.luau"):find('UI.icon("lock", 64)', 1, true) ~= nil)
	t.check("a locked door's badge draws the padlock", fs.readFile("src/client/Door.luau"):find('DrawnIcons.draw(badge, "lock"', 1, true) ~= nil)
	local menus = fs.readFile("src/client/Menus.luau")
	t.check("More games asks for the down icon", menus:find('moreButton("More", "down", "More games"', 1, true) ~= nil)
	t.check("Back to top asks for the up icon", menus:find('moreButton("BackToTop", "up", "Back to top"', 1, true) ~= nil)
	t.check("the More buttons carry a word as well as the icon", menus:find("icon = icon,\n\t\t\ttext = text,", 1, true) ~= nil)
	local clientFiles = {}
	for _, file in fs.readDir("src/client") do
		if string.sub(file, -4) == ".lua" or string.sub(file, -6) == ".luau" then
			table.insert(clientFiles, file)
		end
	end
	for _, file in clientFiles do
		local text = fs.readFile("src/client/" .. file)
		for name in string.gmatch(text, '[%s{,]icon = "([%w_]+)"') do
			t.check(
				file .. " asks for the icon " .. name .. ", which Icons.luau has",
				icons:find("\n\t" .. name .. " = {", 1, true) ~= nil or seen[name] == true
			)
		end
		for name in string.gmatch(text, 'UI%.icon%("([%w_]+)"') do
			t.check(file .. " asks UI.icon for " .. name .. ", which Icons.luau has", icons:find("\n\t" .. name .. " = {", 1, true) ~= nil)
		end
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
