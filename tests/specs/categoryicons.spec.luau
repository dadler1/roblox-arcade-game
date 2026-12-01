-- The Style window's category icons drawn in code (client/CategoryIcons): a drawing for every Catalog kind the rail offers, and
-- no emoji, text or raw colour in the file.

local fs = require("@lune/fs")

return function(t)
	local railKinds = { "Pet" } -- the Pet Book rail uses gems and a heart now; the old category drawings stay for the kinds that remain
	local source = fs.readFile("src/client/CategoryIcons.luau")
	local kinds = {}
	for list in string.gmatch(source, "CategoryIcons%.Kinds =%s*{([^}]*)}") do
		for kind in string.gmatch(list, '"(%w+)"') do
			table.insert(kinds, kind)
		end
	end
	-- Pets only (R-0070): the rail offers Pets alone; the drawings for the retired kinds stay, so every rail category has one.
	for _, kind in railKinds do
		t.check("the rail's " .. kind .. " has an icon", table.find(kinds, kind) ~= nil)
	end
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
