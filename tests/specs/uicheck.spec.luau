-- The automatic style audit (tools/rbxtest/studio/uicheck.luau): contrast, tap sizes, text size,
-- default-look buttons, unlabelled buttons, fonts and palette; and the game's token list
-- (tests/adapters/ui-tokens.json) kept equal to UI.Colors, Config.RarityColors and Config.UIKit.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local UICheck = require("../../tools/rbxtest/studio/uicheck")

local tokens = serde.decode("json", fs.readFile("tests/adapters/ui-tokens.json"))

local function btn(id, name, w, h, extra)
	local r = {
		id = id,
		name = name,
		x = 0,
		y = 0,
		w = w,
		h = h,
		visible = true,
		class = "TextButton",
		button = true,
		bg = true,
		bgColor = { 255, 196, 64 },
		bgTransparency = 0,
		text = "Spin",
		font = "FredokaOne",
		textColor = { 11, 9, 20 },
		textTransparency = 0,
		fontPx = 26,
	}
	for k, v in extra or {} do
		r[k] = v
	end
	return r
end

local function kinds(result)
	local out = {}
	for _, f in result.findings do
		out[f.kind] = (out[f.kind] or 0) + 1
	end
	return out
end

return function(t)
	t.tag("ui")

	t.test("contrast follows WCAG", function()
		t.near("black on white is 21:1", UICheck.contrast({ 0, 0, 0 }, { 255, 255, 255 }), 21, 0.01)
		t.near("the same colour is 1:1", UICheck.contrast({ 90, 90, 90 }, { 90, 90, 90 }), 1, 0.001)
		t.check("order does not matter", UICheck.contrast({ 255, 255, 255 }, { 0, 0, 0 }) == UICheck.contrast({ 0, 0, 0 }, { 255, 255, 255 }))
	end)

	t.test("the game's own button passes", function()
		local result = UICheck.check({ btn(1, "Spin", 120, 48) }, tokens)
		t.deepEqual("no findings", result.findings, {})
	end)

	t.test("a small or unlabelled button is a major finding", function()
		local small = UICheck.check({ btn(1, "Tiny", 30, 30) }, tokens)
		t.equal("tap", kinds(small).tap, 1)
		t.equal("it is major", small.findings[1].severity, "major")
		local blank = UICheck.check({ btn(1, "Blank", 80, 60, { text = "" }) }, tokens)
		t.equal("unlabelled", kinds(blank).unlabelled, 1)
		-- A label inside the button counts.
		local inner = { id = 2, name = "Blank/Label", parent = 1, x = 0, y = 0, w = 50, h = 20, visible = true, text = "Go", bg = false }
		t.equal("a child text labels it", kinds(UICheck.check({ btn(1, "Ok", 80, 60, { text = "" }), inner }, tokens)).unlabelled, nil)
		local icon = { id = 2, name = "Ok/Icon", parent = 1, x = 0, y = 0, w = 20, h = 20, visible = true, image = true, text = "", bg = false }
		t.equal("a child image labels it", kinds(UICheck.check({ btn(1, "Ok", 80, 60, { text = "" }), icon }, tokens)).unlabelled, nil)
	end)

	t.test("an invisible overlay button is labelled by the card under it", function()
		local card = { id = 1, name = "Card", x = 0, y = 0, w = 100, h = 100, visible = true, bg = true, text = "" }
		local name = { id = 2, name = "Card/Name", parent = 1, x = 0, y = 0, w = 80, h = 20, visible = true, bg = false, text = "Kit Fox" }
		local overlay = btn(3, "Card/Equip", 100, 100, { parent = 1, text = "", bg = false, bgTransparency = 1 })
		t.equal("labelled by the card", kinds(UICheck.check({ card, name, overlay }, tokens)).unlabelled, nil)
		t.equal("an empty card is not", kinds(UICheck.check({ card, overlay }, tokens)).unlabelled, 1)
	end)

	t.test("the engine's default look is caught", function()
		local grey = UICheck.check({ btn(1, "Grey", 100, 50, { bgColor = { 163, 162, 165 } }) }, tokens)
		t.equal("default grey", kinds(grey)["default-look"], 1)
		local plain = UICheck.check({ btn(1, "Plain", 100, 50, { font = "SourceSans" }) }, tokens)
		t.equal("default font", kinds(plain)["default-look"], 1)
		t.equal("and the font is not in the style guide", kinds(plain).font, 1)
	end)

	t.test("low contrast and small text are minor findings", function()
		local label = { id = 1, name = "Hint", x = 0, y = 0, w = 100, h = 20, visible = true, text = "x", font = "GothamMedium", bg = true }
		label.bgColor, label.bgTransparency, label.textColor, label.textTransparency, label.fontPx = { 28, 26, 38 }, 0, { 60, 56, 80 }, 0, 12
		local result = UICheck.check({ label }, tokens)
		t.equal("contrast", kinds(result).contrast, 1)
		t.equal("text size", kinds(result)["text-size"], 1)
		-- The same colours at 50% text transparency are the disabled look and are exempt.
		label.textTransparency = 0.5
		t.equal("a disabled look is exempt", kinds(UICheck.check({ label }, tokens)).contrast, nil)
		-- An emoji draws in its own colours: no contrast finding.
		label.textTransparency, label.text = 0, "\u{26A1}"
		t.equal("a glyph with no letters is exempt", kinds(UICheck.check({ label }, tokens)).contrast, nil)
		label.text = "x"
		-- The background comes from the nearest opaque ancestor.
		local panel = { id = 1, name = "Panel", x = 0, y = 0, w = 200, h = 100, visible = true, bg = true, bgColor = { 245, 240, 230 }, bgTransparency = 0 }
		local child = {
			id = 2,
			name = "Panel/Text",
			parent = 1,
			x = 0,
			y = 0,
			w = 100,
			h = 20,
			visible = true,
			text = "x",
			font = "GothamMedium",
			bg = false,
			bgColor = { 0, 0, 0 },
			bgTransparency = 1,
			textColor = { 245, 240, 230 },
			textTransparency = 0,
			fontPx = 20,
		}
		t.equal("cream on cream fails", kinds(UICheck.check({ panel, child }, tokens)).contrast, 1)
		panel.gradient = true
		t.equal("a gradient behind the text makes the colour unknown", kinds(UICheck.check({ panel, child }, tokens)).contrast, nil)
		panel.gradient = nil
		t.equal("large text needs less", UICheck.check({ panel, child }, { largeText = 18, largeContrast = 1.0, minContrast = 4.5 }).counts.contrast, nil)
	end)

	t.test("colours outside the palette are grouped", function()
		local a = btn(1, "A", 100, 50, { bgColor = { 10, 200, 30 } })
		local b = btn(2, "B", 100, 50, { bgColor = { 10, 200, 30 } })
		local result = UICheck.check({ a, b }, tokens)
		t.equal("one finding for one colour", kinds(result).palette, 1)
		t.check("it counts the elements", result.findings[1].detail:find("2 elements", 1, true) ~= nil)
		t.equal("a token within tolerance passes", UICheck.paletteName({ 255, 198, 62 }, tokens.palette, 6), "Accent")
	end)

	t.test("hidden elements are ignored", function()
		t.deepEqual("no findings", UICheck.check({ btn(1, "Tiny", 10, 10, { visible = false }) }, tokens).findings, {})
	end)

	-- The token list matches the source of truth ---------------------------------------------------------
	t.test("ui-tokens.json equals UI.Colors, Config.RarityColors and Config.UIKit", function()
		local ui = fs.readFile("src/client/UI.luau")
		local Palette = t.load("src/shared/VenuePalette.luau")
		local block = ui:match("UI%.Colors = (%b{})") or ""
		local function rgb(c)
			return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
		end
		-- Every UI colour is a VenuePalette token (`Name = Palette.Token` or `Palette.Semantic.Name`), except pure white.
		local seen = 0
		for name, ref in block:gmatch("(%w+)%s*=%s*Palette%.([%w%.]+)") do
			seen += 1
			local color
			if ref:sub(1, 9) == "Semantic." then
				color = Palette.Semantic[ref:sub(10)]
			else
				color = Palette.color(ref)
			end
			t.check("UI." .. name .. " names a palette token (" .. ref .. ")", color ~= nil)
			local token = tokens.palette[name]
			t.check("palette has " .. name, token ~= nil)
			if token and color then
				t.deepEqual("palette " .. name, token, rgb(color))
			end
		end
		t.check("UI.Colors was read (" .. seen .. " colours)", seen >= 20)
		t.deepEqual("White is pure white", tokens.palette.White, { 255, 255, 255 })
		local config = fs.readFile("src/shared/Config.luau")
		local rarity = config:match("Config%.RarityColors = (%b{})") or ""
		for name, ref in rarity:gmatch("(%w+)%s*=%s*Palette%.Semantic%.(%w+)") do
			t.deepEqual("rarity " .. name, tokens.palette["Rarity" .. name], rgb(Palette.Semantic[ref]))
		end
		t.equal("minTap", tokens.minTap, tonumber(config:match("MinTap = (%d+)")))
		t.equal("minText", tokens.minText, tonumber(config:match("MinText = (%d+)")))
		t.check("UI.Font is in the list", ui:find("UI.Font = Enum.Font.FredokaOne", 1, true) ~= nil and table.find(tokens.fonts, "FredokaOne") ~= nil)
		t.check(
			"UI.BodyFont is in the list",
			ui:find("UI.BodyFont = Enum.Font.GothamMedium", 1, true) ~= nil and table.find(tokens.fonts, "GothamMedium") ~= nil
		)
		t.equal("three devices", #tokens.devices, 3)
	end)
end
