-- Card e5454e (verifier V6): every layered part of the drawn art says why it overlaps. TableArt builds each key, plaque, ring and prop from
-- rectangles; each part name it uses must have a reason in shared/LayerReasons, and the builder must set the mark. DrawnIcons marks its
-- root, UIArcade its stub notches, Tix and wheel art, UI its close X.

local fs = require("@lune/fs")

return function(t)
	local Reasons = t.load("src/shared/LayerReasons.luau")

	t.test("baseName drops a trailing number and reasonFor reads it", function()
		t.equal("Bulb12 is a Bulb", Reasons.baseName("Bulb12"), "Bulb")
		t.equal("Lip has no number", Reasons.baseName("Lip"), "Lip")
		t.check("Bulb7 has the Bulb reason", Reasons.reasonFor("Bulb7") == Reasons.Reasons.Bulb)
		t.equal("an unknown part has no reason", Reasons.reasonFor("Mystery"), nil)
	end)

	t.test("every reason is a real sentence, not a placeholder", function()
		for name, reason in Reasons.Reasons do
			t.check(name .. " has a reason of at least 4 words", #string.split(reason, " ") >= 4)
		end
	end)

	t.test("every part name TableArt builds has a reason", function()
		local source = fs.readFile("src/client/TableArt.luau")
		local names = { Block = true } -- a box with no name is a "Block"
		local count = 0
		for line in string.gmatch(source, "[^\n]+") do
			if string.find(line, "box(", 1, true) and not string.find(line, "local function box", 1, true) then
				for name in string.gmatch(line, '"([A-Z]%w*)"') do
					names[name] = true
				end
			end
		end
		for name in pairs(names) do
			count += 1
			t.check("TableArt part " .. name .. " has a reason", Reasons.reasonFor(name) ~= nil)
		end
		t.check("the scan found the key, plaque and ring parts", names.Base and names.Face and names.Lip and names.Bulb and count >= 15)
		t.check(
			"TableArt builds its parts through one box that sets the mark",
			string.find(source, 'part:SetAttribute("IntendedOverlap", LayerReasons.reasonFor(name or "Block"))', 1, true) ~= nil
		)
	end)

	t.test("the other drawn layers carry a mark with a reason", function()
		local icons = fs.readFile("src/client/DrawnIcons.luau")
		t.check("DrawnIcons marks every icon root", string.find(icons, 'icon:SetAttribute("IntendedOverlap", "drawn icon:', 1, true) ~= nil)
		t.check("the icon mark covers only its own parts", string.find(icons, 'icon:SetAttribute("IntendedScope", "inside")', 1, true) ~= nil)
		local arcade = fs.readFile("src/client/UIArcade.luau")
		for _, text in { "notch punched out of the stub", "Tix: the face and notches", "wheel art: the disc, rim" } do
			t.check("UIArcade carries the mark: " .. text, string.find(arcade, text, 1, true) ~= nil)
		end
		local ui = fs.readFile("src/client/UI.luau")
		t.check("UI marks the two bars of the close X", string.find(ui, "the two bars of the X cross by design", 1, true) ~= nil)
	end)

	t.test("no IntendedOverlap in the drawn files is empty or a single word", function()
		for _, path in { "src/client/TableArt.luau", "src/client/DrawnIcons.luau", "src/client/UIArcade.luau", "src/client/UI.luau" } do
			local source = fs.readFile(path)
			for reason in string.gmatch(source, 'SetAttribute%("IntendedOverlap", "([^"]*)"') do
				t.check(path .. " mark has a reason: " .. reason, #string.split(reason, " ") >= 3)
			end
		end
	end)
end
