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
	-- every draw call in the client names a known kind
	for _, path in { "src/client/WheelMenu.luau" } do
		local text = fs.readFile(path)
		for kind in string.gmatch(text, 'drawIcon%([^,]+, "(%w+)"') do
			t.check(path .. " draws a known kind: " .. kind, seen[kind] == true)
		end
	end
end
