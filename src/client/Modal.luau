--!nonstrict
-- One panel at a time (docs/reviews/ui-audit-2026-11-02.md findings 1, 2, 3, 7, 8; decided by Daniel 2026-11-02).
-- Each panel module (Menus, Quests, Gift, Mog) keeps its own ScreenGui and its own close function. Modal watches the
-- panels those guis hold: when one opens, every other open panel is closed (so two panels are never stacked), and
-- while any panel is open the tournament sign-up banner and, on a phone, the ticket counter and the engine's touch
-- controls step aside instead of lying over it. They return when the last panel closes.

local Players = game:GetService("Players")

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

-- A phone is a small window: the ticket counter and the thumbstick sit where a panel is. A big screen leaves them be.
local function isPhone(): boolean
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return math.min(size.X, size.Y) < 600
end

-- On a phone the HUD (the ticket counter and the doors) and the engine's touch controls sit where a panel is, so
-- they step aside while it is open. `hud` = { counter = the ticket stub frame, doors = Doors, counterVisible and
-- doorsVisible = functions saying what shows when no panel is up }.
function Modal.stepAside(hud: { counter: GuiObject, doors: any, counterVisible: () -> boolean, doorsVisible: () -> boolean })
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
		if open and isPhone() then
			hud.counter.Visible = false
			hud.doors.setVisible(false)
			for _, gui in touchGuis() do
				if gui.Enabled then
					hidden[gui] = true
					gui.Enabled = false
				end
			end
		else
			hud.counter.Visible = hud.counterVisible()
			hud.doors.setVisible(hud.doorsVisible())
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
