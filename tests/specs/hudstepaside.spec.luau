-- The HUD steps aside under every panel (ui-fix-hud-stepaside, UI-01 to UI-04, UI-09; docs/cards/ui-fix-hud-stepaside.md).
-- shared/HudStepAside holds the rules; client/Main.client.luau applies them. The first block tests the rules on the four project
-- devices, the second guards the wiring (a new HUD element or door cannot be forgotten), the third the Close X's accessible name.

local fs = require("@lune/fs")

local DEVICES = {
	{ name = "phone landscape", w = 750, h = 381 },
	{ name = "phone portrait", w = 401, h = 778 },
	{ name = "tablet landscape", w = 1375, h = 1032 },
	{ name = "tablet portrait", w = 1032, h = 1375 },
}

return function(t)
	t.tag("ui")
	local Step = t.load("src/shared/HudStepAside.luau")
	local Config = t.load("src/shared/Config.luau")
	local CloseLayout = t.load("src/shared/CloseLayout.luau")
	local V2 = t.Vector2

	local function state(extra)
		local s = { hudShown = true, resultsOpen = false, panelOpen = false, seatPanelUp = false, shopOffered = true }
		for k, v in extra or {} do
			s[k] = v
		end
		return s
	end

	local function sourceOf(path)
		return (fs.readFile(path):gsub("\r\n", "\n"))
	end

	t.test("with no panel up every HUD element shows", function()
		local show = Step.visibility(state())
		for _, element in Step.Elements do
			t.check(element .. " shows", show[element] == true)
		end
	end)

	t.test("an open panel hides the counter, the plus, the chip and every door, on every device", function()
		for _, device in DEVICES do
			-- the rule reads no screen size: the same set steps aside on a phone and on a tablet
			local show = Step.visibility(state({ panelOpen = true }))
			for _, element in Step.Elements do
				t.check(device.name .. ": " .. element .. " is hidden", show[element] == false)
			end
		end
		t.check("the set holds the counter", table.find(Step.Elements, "counter") ~= nil)
		t.check("the set holds the plus", table.find(Step.Elements, "plus") ~= nil)
		t.check("the set holds the doors", table.find(Step.Elements, "doors") ~= nil)
	end)

	t.test("closing the panel restores all of it", function()
		local open = Step.visibility(state({ panelOpen = true }))
		local closed = Step.visibility(state({ panelOpen = false }))
		for _, element in Step.Elements do
			t.check(element .. " was hidden under the panel", open[element] == false)
			t.check(element .. " is back after it", closed[element] == true)
		end
	end)

	t.test("a result arriving under an open menu keeps the HUD stepped aside (UI-04)", function()
		local show = Step.visibility(state({ panelOpen = true, resultsOpen = true, hudShown = false }))
		for _, element in Step.Elements do
			t.check("results over a menu: " .. element .. " is hidden", show[element] == false)
		end
		-- the menu closes and the card is still up: the counter waits for the tickets, the doors wait for the card
		local card = Step.visibility(state({ resultsOpen = true, hudShown = false }))
		t.check("the counter stays under the card", card.counter == true)
		t.check("the doors wait for the card", card.doors == false)
		t.check("the plus waits for the card", card.plus == false)
	end)

	t.test("the seat panel takes the doors away and leaves the top corner alone (UI-02)", function()
		local show = Step.visibility(state({ seatPanelUp = true }))
		t.check("the doors are hidden under the seat panel", show.doors == false)
		t.check("the counter stays", show.counter == true)
		t.check("the plus stays", show.plus == true)
		t.check("the doors return when the seat panel goes", Step.visibility(state()).doors == true)
	end)

	t.test("riding a bumper car frees the column under the counter and keeps the counter, the plus and the doors (R-0044)", function()
		local show = Step.visibility(state({ riding = true }))
		t.check("the counter stays", show.counter == true)
		t.check("the plus stays", show.plus == true)
		t.check("the doors stay", show.doors == true)
		t.check("the chip waits for the Exit button", show.chip == false)
		t.check("the earned-today bar waits for the Exit button", show.pool == false)
		local off = Step.visibility(state({ riding = false }))
		t.check("both come back when the ride ends", off.chip == true and off.pool == true)
	end)

	t.test("a game or a results card hides the doors and the plus as before", function()
		local game = Step.visibility(state({ hudShown = false }))
		t.check("no counter in a game", game.counter == false)
		t.check("no doors in a game", game.doors == false)
		t.check("no plus in a game", game.plus == false)
		t.check("no plus when the shop is not offered", Step.visibility(state({ shopOffered = false })).plus == false)
	end)

	t.test("the touch controls step aside under a panel on the phones only", function()
		for _, device in DEVICES do
			local phone = math.min(device.w, device.h) < 600
			t.equal(device.name .. " is a phone", Step.isPhone(V2.new(device.w, device.h)), phone)
			t.equal(device.name .. " hides the touch controls under a panel", Step.touchControlsHidden(true, V2.new(device.w, device.h)), phone)
			t.equal(device.name .. " leaves them with no panel", Step.touchControlsHidden(false, V2.new(device.w, device.h)), false)
		end
	end)

	t.test("every element is applied, every door is in the Doors group and Modal asks Main to apply", function()
		local main = sourceOf("src/client/Main.client.luau")
		for _, element in Step.Elements do
			t.check("Main applies " .. element, main:find("\n\t" .. element .. " = function(on: boolean)", 1, true) ~= nil)
		end
		t.check("Main applies the set on every change", main:find("Modal.stepAside(applyHud)", 1, true) ~= nil)
		t.check("the seat panel calls the apply", main:find("applyHud() -- the panel sits over the bottom doors", 1, true) ~= nil)
		t.check("the doors group is the one switch for every door", sourceOf("src/client/Doors.luau"):find("Door.new(group,", 1, true) ~= nil)
		local plus = main:find('name = "ShopPlus"', 1, true)
		t.check("the plus is the element the rules name", plus ~= nil and main:find("plusAction.Visible = on", 1, true) ~= nil)
		-- a door registered anywhere is one of the doors the group holds, so the rule above hides it: none outside Config.Doors.Order
		local known = {}
		for _, id in Config.Doors.Order do
			known[id] = true
		end
		for _, file in { "Main.client.luau", "Gift.luau", "Quests.luau", "Mog.luau", "Menus.luau" } do
			for id in sourceOf("src/client/" .. file):gmatch('Doors%.add%("([%w_]+)"') do
				t.check(file .. " door " .. id .. " is in Config.Doors.Order", known[id] == true)
			end
		end
		t.check("Modal hands the touch controls to the shared rule", sourceOf("src/client/Modal.luau"):find("HudStepAside.touchControlsHidden", 1, true) ~= nil)
	end)

	t.test("the Close X carries an accessible name the audit can read", function()
		t.equal("the name", CloseLayout.AccessibleName, "Close")
		t.check("drawn under the audit's 0.95 text cut-off so it counts", CloseLayout.LabelTransparency < 0.95)
		t.check("and past the eye's threshold so it does not show", CloseLayout.LabelTransparency >= 0.9)
		local ui = sourceOf("src/client/UI.luau")
		t.check("UI.closeButton adds the label", ui:find("CloseLayout.AccessibleName", 1, true) ~= nil)
		t.check("UI.closeButton sets the attribute", ui:find('button:SetAttribute("AccessibleName"', 1, true) ~= nil)
	end)
end
