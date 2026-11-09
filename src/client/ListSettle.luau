--!nonstrict
-- Makes a ScrollingFrame settle on a row when it comes to rest (ticket ui-art-and-content, R-0039, UI-19 and UI-22). The target comes
-- from the pure ListSnap (`snap` for rows of one height, `snapToStarts` for rows of different heights); this file only waits for the
-- list to be still and with no finger or mouse button down, then glides there in Config.UIKit.ListSnap.SettleSeconds.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)

local ListSettle = {}

-- Is a finger or the mouse button down anywhere? A list is never pulled from under it. The mouse is asked directly; touches are the
-- ones seen to begin and not yet to end. A pointer released over a text box or a gui sink may never report its end, so an entry
-- whose state is End is dropped, and every entry is dropped when the window loses focus.
local touches: { [InputObject]: boolean } = {}
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	touches[input] = nil
end)
UserInputService.WindowFocusReleased:Connect(function()
	touches = {}
end)
local function pointerDown(): boolean
	for _, button in UserInputService:GetMouseButtonsPressed() do
		if button.UserInputType == Enum.UserInputType.MouseButton1 then
			return true
		end
	end
	for input in touches do
		if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
			touches[input] = nil
		else
			return true
		end
	end
	return false
end

-- `target(offset, maxOffset)` returns the offset to settle on. Returns a function that settles now (used by the More button's scroll).
function ListSettle.attach(scroller: ScrollingFrame, target: (number, number) -> number): () -> ()
	local token = 0
	local function maxOffset(): number
		return math.max(0, scroller.AbsoluteCanvasSize.Y - scroller.AbsoluteWindowSize.Y)
	end
	local function settle()
		if not scroller.Parent then
			return
		end
		local from = scroller.CanvasPosition.Y
		local to = target(from, maxOffset())
		if math.abs(to - from) <= 0.5 then
			return
		end
		if GuiService.ReducedMotionEnabled then
			scroller.CanvasPosition = Vector2.new(0, to)
			return
		end
		TweenService:Create(scroller, TweenInfo.new(Config.UIKit.ListSnap.SettleSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, to),
		}):Play()
	end
	scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		token += 1
		local mine = token
		task.delay(Config.UIKit.ListSnap.IdleSeconds, function()
			if mine == token and not pointerDown() then
				settle()
			end
		end)
	end)
	return settle
end

return ListSettle
