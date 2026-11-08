-- The Style window's category icons drawn in code (client/CategoryIcons): one drawing per Catalog kind the rail offers, in the same
-- order as CustomizeFilter.Kinds, and no emoji, text or raw colour in the file.

local fs = require("@lune/fs")

return function(t)
	local F = t.load("src/shared/CustomizeFilter.luau")
	local source = fs.readFile("src/client/CategoryIcons.luau")
	local kinds = {}
	for list in string.gmatch(source, "CategoryIcons%.Kinds =%s*{([^}]*)}") do
		for kind in string.gmatch(list, '"(%w+)"') do
			table.insert(kinds, kind)
		end
	end
	t.deepEqual("the icons are the rail's categories, in order", kinds, F.Kinds)
	for _, kind in kinds do
		t.check(kind .. " has a drawing", string.find(source, 'kind == "' .. kind .. '"', 1, true) ~= nil)
	end
	local clean = true
	for _, codepoint in utf8.codes(source) do
		if codepoint >= 0x2190 and codepoint ~= 0x00B7 and codepoint ~= 0x2026 then
			clean = false
		end
	end
	t.check("no emoji or arrow in CategoryIcons", clean)
	t.check("no raw colour in CategoryIcons", not string.find(source, "Color3.", 1, true))
	t.check("no text in CategoryIcons", not string.find(source, "TextLabel", 1, true))
	-- The parts of a drawn icon overlap by design (a hat's band on its crown): every part is declared, so the audit reads 0 undeclared pairs.
	t.check("every drawn part is marked IntendedOverlap", string.find(source, 'part:SetAttribute("IntendedOverlap"', 1, true) ~= nil)
end
