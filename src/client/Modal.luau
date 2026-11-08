--!nonstrict
-- One panel at a time (docs/reviews/ui-audit-2026-11-02.md findings 1, 2, 3, 7, 8; decided by Daniel 2026-11-02).
-- Each panel module (Menus, Quests, Gift, Mog) keeps its own ScreenGui and its own close function. Modal watches the
-- panels those guis hold: when one opens, every other open panel is closed (so two panels are never stacked), and
-- while any panel is open the tournament sign-up banner, the HUD (counter, shop plus, doors) and, on a phone, the engine's
-- touch controls step aside instead of lying over it. They return when the last panel closes.

local Players = game:GetService("Players")

local HudStepAside = require(game.ReplicatedStorage.Shared.HudStepAside)

local Modal = {}

local player = Players.LocalPlayer

-- One watcher per kind of panel: { id, panels = { [Frame] = true }, close }.
local watchers: { [string]: any } = {}
local isOpen = false
local changedEvent = Instance.new("BindableEvent")
Modal.changed = changedEvent.Event

function Modal.isOpen(): boolean
	return isOpen
end

local function update()
	local any = false
	for _, w in watchers do
		if next(w.panels) ~= nil then
			any = true
			break
		end
	end
	if any ~= isOpen then
		isOpen = any
		changedEvent:Fire(any)
	end
end

local function opened(w: any, panel: GuiObject)
	w.panels[panel] = true
	for id, other in watchers do
		if id ~= w.id and next(other.panels) ~= nil then
			other.close()
		end
	end
	panel.Destroying:Once(function()
		w.panels[panel] = nil
		update()
	end)
	update()
end

-- Watches the ScreenGui named `guiName` in PlayerGui for panels (children that `filter` accepts, or all of them).
-- `close` closes the panel and must destroy it. It may do nothing while the panel cannot close (a wheel is turning).
function Modal.watch(id: string, guiName: string, close: () -> (), filter: ((Instance) -> boolean)?)
	local w = { id = id, panels = {}, close = close }
	watchers[id] = w
	local gui = player:WaitForChild("PlayerGui"):WaitForChild(guiName)
	local function consider(child: Instance)
		if child:IsA("GuiObject") and (filter == nil or filter(child)) then
			opened(w, child)
		end
	end
	gui.ChildAdded:Connect(consider)
	for _, child in gui:GetChildren() do
		consider(child)
	end
end

-- The tournament banner's gui is hidden while a panel is open.
function Modal.hideWhileOpen(gui: ScreenGui)
	local function apply()
		gui.Enabled = not isOpen
	end
	Modal.changed:Connect(apply)
	apply()
end

-- The viewport the touch-controls rule reads (HudStepAside.touchControlsHidden).
local function viewport(): Vector2
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1920, 1080)
end

-- Under a panel the HUD steps aside on every device (the ticket counter, the shop plus, the Aura chip and every door: Main's
-- `apply` shows each one by HudStepAside.visibility, which reads Modal.isOpen), and on a phone the engine's touch controls
-- step aside too. `apply` runs on every open and close, so the HUD is always rebuilt from the whole state, never patched.
function Modal.stepAside(apply: () -> ())
	local hidden: { [ScreenGui]: boolean } = {} -- touch guis this module switched off
	local function touchGuis(): { ScreenGui }
		local list = {}
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		for _, name in { "TouchGui", "ContextActionGui" } do
			local gui = playerGui and playerGui:FindFirstChild(name)
			if gui and gui:IsA("ScreenGui") then
				table.insert(list, gui)
			end
		end
		return list
	end
	Modal.changed:Connect(function(open)
		apply()
		if HudStepAside.touchControlsHidden(open, viewport()) then
			for _, gui in touchGuis() do
				if gui.Enabled then
					hidden[gui] = true
					gui.Enabled = false
				end
			end
		else
			for gui in hidden do
				if gui.Parent then
					gui.Enabled = true
				end
				hidden[gui] = nil
			end
		end
	end)
end

return Modal
