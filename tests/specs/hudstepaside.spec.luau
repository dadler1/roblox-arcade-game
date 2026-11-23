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

	t.test("an open panel hides the counter, the plus, the chip and every door, whatever the screen size", function()
		-- the rule reads no screen size: a size in the state changes nothing, so a phone and a tablet step aside the same set
		local base = Step.visibility(state({ panelOpen = true }))
		for _, device in DEVICES do
			local show = Step.visibility(state({ panelOpen = true, w = device.w, h = device.h, viewport = V2.new(device.w, device.h) }))
			for _, element in Step.Elements do
				t.check(device.name .. ": " .. element .. " is hidden", show[element] == false and show[element] == base[element])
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

	-- Modal runs here for real, on a fake PlayerGui: the panels are fake GuiObjects that fire ChildAdded and Destroying, the apply is
	-- the rule Main passes (HudStepAside.visibility with panelOpen = Modal.isOpen). Each case loads a fresh Modal in its own world.
	local function signal()
		local handlers = {}
		local self = {}
		function self.Connect(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end
		function self.Once(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end
		function self.fire(...)
			for _, fn in table.clone(handlers) do
				fn(...)
			end
		end
		return self
	end

	-- Runs `body(env)` with Modal loaded in a fake world. env = { Modal, menus and quests (the fake ScreenGuis), touch, newPanel }.
	local function withModal(viewport, body)
		local playerGui = { _children = {} }
		function playerGui:FindFirstChild(name)
			return self._children[name]
		end
		function playerGui:WaitForChild(name)
			return self._children[name]
		end
		local touch = { Enabled = true, Parent = playerGui }
		function touch:IsA(class)
			return class == "ScreenGui"
		end
		playerGui._children.TouchGui = touch
		local function fakeGui(name)
			local gui = { added = signal(), kids = {} }
			gui.ChildAdded = gui.added
			function gui:GetChildren()
				return self.kids
			end
			playerGui._children[name] = gui
			return gui
		end
		local menusGui, questsGui = fakeGui("Menus"), fakeGui("Quests")
		local player = {}
		function player:WaitForChild(name)
			return playerGui._children[name] or playerGui
		end
		function player:FindFirstChildOfClass()
			return playerGui
		end
		local world = {
			services = { Players = { LocalPlayer = player } },
			game = {},
			env = {
				workspace = { CurrentCamera = { ViewportSize = viewport } },
				Instance = {
					new = function(class)
						assert(class == "BindableEvent", "Modal builds only a BindableEvent")
						local ev = signal()
						return {
							Event = ev,
							Fire = function(_, ...)
								ev.fire(...)
							end,
						}
					end,
				},
			},
		}
		t.loader.install(world)
		local ok, err = pcall(function()
			local Modal = t.load("src/client/Modal.luau")
			-- a fake panel: Destroy fires Destroying once; the gui lists it as a child and fires ChildAdded
			local function newPanel(gui)
				local destroying = signal()
				local panel = { Destroying = destroying, destroyed = false }
				function panel:IsA(class)
					return class == "GuiObject"
				end
				function panel:Destroy()
					if not self.destroyed then
						self.destroyed = true
						destroying.fire()
					end
				end
				table.insert(gui.kids, panel)
				gui.added.fire(panel)
				return panel
			end
			body({ Modal = Modal, menus = menusGui, quests = questsGui, touch = touch, newPanel = newPanel })
		end)
		t.loader.uninstall()
		if not ok then
			error(err, 0)
		end
	end

	-- Watches both fake guis and applies the shared rule on every change; returns the panels table and the log of what each apply showed.
	local function wire(env, closeLog)
		local panels: { [string]: any } = {}
		env.Modal.watch("menus", "Menus", function()
			table.insert(closeLog, "menus")
			if panels.menus then
				panels.menus:Destroy()
			end
		end)
		env.Modal.watch("quests", "Quests", function()
			table.insert(closeLog, "quests")
			if panels.quests then
				panels.quests:Destroy()
			end
		end)
		local log = {}
		env.Modal.stepAside(function()
			table.insert(log, Step.visibility(state({ panelOpen = env.Modal.isOpen() })))
		end)
		return panels, log
	end

	t.test("Modal hides every HUD element under a panel and restores all of it when the panel closes (fake PlayerGui)", function()
		withModal(V2.new(1375, 1032), function(env)
			local panels, log = wire(env, {})
			t.equal("no apply before any panel", #log, 0)
			panels.menus = env.newPanel(env.menus)
			t.equal("one apply when the panel opens", #log, 1)
			for _, element in Step.Elements do
				t.check("under the panel " .. element .. " is hidden", log[1][element] == false)
			end
			t.check("a tablet keeps its touch controls", env.touch.Enabled == true)
			panels.menus:Destroy()
			t.equal("one more apply when it closes", #log, 2)
			for _, element in Step.Elements do
				t.check("after the panel " .. element .. " is back", log[2][element] == true)
			end
		end)
	end)

	t.test("Modal switches the engine's touch controls off under a panel on a phone only, and back on after (fake PlayerGui)", function()
		withModal(V2.new(750, 381), function(env)
			local panels = wire(env, {})
			panels.menus = env.newPanel(env.menus)
			t.check("the phone's touch controls are off under the panel", env.touch.Enabled == false)
			panels.menus:Destroy()
			t.check("and on again when the panel closes", env.touch.Enabled == true)
		end)
		withModal(V2.new(750, 381), function(env)
			local panels = wire(env, {})
			env.touch.Enabled = false -- something else switched them off: Modal must leave them off
			panels.menus = env.newPanel(env.menus)
			panels.menus:Destroy()
			t.check("a gui Modal did not switch off stays off", env.touch.Enabled == false)
		end)
	end)

	t.test("Modal closes the first panel when a second opens and the HUD stays hidden throughout (fake PlayerGui)", function()
		withModal(V2.new(1375, 1032), function(env)
			local closed = {}
			local panels, log = wire(env, closed)
			panels.menus = env.newPanel(env.menus)
			panels.quests = env.newPanel(env.quests)
			t.equal("the first panel was asked to close", closed[1], "menus")
			t.check("the first panel is gone", panels.menus.destroyed == true)
			t.check("the Modal is still open with the second panel", env.Modal.isOpen() == true)
			t.equal("no extra apply for the swap", #log, 1)
			for _, shown in log do
				for _, element in Step.Elements do
					t.check("no flash of " .. element .. " between the two panels", shown[element] == false)
				end
			end
			panels.quests:Destroy()
			t.equal("closing the last panel applies once more", #log, 2)
			t.check("and the HUD is back", log[2].counter == true and log[2].doors == true)
		end)
	end)

	-- Card 38d8ab: the decision "build the readout again" is a pure function, so a behaviour test fails when it breaks (the hudlayout spec
	-- used to pin the source text of refreshReadout). Replays a session: a phone, a tablet window, a results card, the card closing, the
	-- window back to a phone, and counts the builds.
	t.test("the readout is rebuilt when the screen class changes and never under a results card", function()
		local DoorLayout = t.load("src/shared/DoorLayout.luau")
		t.check("the same class is not rebuilt", not Step.shouldRebuildReadout("hud", "hud", false))
		t.check("a new class is rebuilt", Step.shouldRebuildReadout("hud", "hudTablet", false))
		t.check("the first build (nothing built yet) is rebuilt", Step.shouldRebuildReadout(nil, "hud", false))
		t.check("a new class waits under a results card", not Step.shouldRebuildReadout("hud", "hudTablet", true))
		t.check("the same class under a results card is not rebuilt either", not Step.shouldRebuildReadout("hud", "hud", true))
		local built, builds, resultsOpen = nil, 0, false
		local function resize(size)
			local wanted = DoorLayout.readout(size).stub
			if Step.shouldRebuildReadout(built, wanted, resultsOpen) then
				built, builds = wanted, builds + 1
			end
		end
		resize(V2.new(750, 323)) -- first build: a phone
		resize(V2.new(750, 323))
		t.equal("one build for a phone", builds, 1)
		t.equal("built as a phone readout", built, "hud")
		resize(V2.new(1375, 974)) -- the window is made a tablet
		t.equal("a second build for the tablet", builds, 2)
		t.equal("built as a tablet readout", built, "hudTablet")
		resultsOpen = true
		resize(V2.new(401, 720)) -- back to a phone while a results card is up: no build
		t.equal("no build under the results card", builds, 2)
		t.equal("the tablet readout stays for the tickets to land in", built, "hudTablet")
		resultsOpen = false
		resize(V2.new(401, 720)) -- the card closes and asks again
		t.equal("the card closing builds the phone readout", builds, 3)
		t.equal("built as a phone readout again", built, "hud")
	end)

	-- Main.client cannot run under Lune, so these stay source pins, written to survive a reformat (spaces and comments do not matter).
	-- The real guard is Main's own assert over HudStepAside.Elements, which fails the first run if an applier is missing.
	t.test("source pins: Main applies every element, every door is in the Doors group", function()
		local main = sourceOf("src/client/Main.client.luau")
		for _, element in Step.Elements do
			t.check("Main has an applier for " .. element, main:find("\n%s*" .. element .. "%s*=%s*function%s*%(") ~= nil)
		end
		t.check("Main hands applyHud to Modal.stepAside", main:find("Modal%.stepAside%(%s*applyHud%s*%)") ~= nil)
		t.check("Main's hudState feeds the seat panel to the rule", main:find("seatPanelUp%s*=%s*waitingPanel") ~= nil)
		t.check("the doors group is the one switch for every door", sourceOf("src/client/Doors.luau"):find("Door.new(group,", 1, true) ~= nil)
		local plus = main:find('name = "ShopPlus"', 1, true)
		t.check("the plus is the element the rules name", plus ~= nil and main:find("plusAction%.Visible%s*=%s*on") ~= nil)
		-- card 38d8ab: the counter's visibility is written in one place (its applier), and the rebuild decision is the pure function's
		local _, counterWrites = main:gsub("ticketButton%.Visible%s*=", "")
		t.equal("ticketButton.Visible is written only by the counter applier", counterWrites, 1)
		t.check(
			"Main asks the pure rule when to rebuild the readout",
			main:find("HudStepAside.shouldRebuildReadout(readoutKind, r.stub, resultsOpen)", 1, true) ~= nil
		)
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
