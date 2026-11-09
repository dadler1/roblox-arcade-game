--!nonstrict
-- Makes a ScrollingFrame settle on a row when it comes to rest (ticket ui-art-and-content, R-0039, UI-19 and UI-22). The target comes
-- from the pure ListSnap (`snap` for rows of one height, `snapToStarts` for rows of different heights); this file only waits for the
-- list to be still and with no finger or mouse button down, then glides there in Config.UIKit.ListSnap.SettleSeconds.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)

local ListSettle = {}

-- Fingers and the mouse button currently down anywhere: a list is never pulled from under them.
local held = 0
local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
UserInputService.InputBegan:Connect(function(input)
	if isPointer(input) then
		held += 1
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isPointer(input) then
		held = math.max(0, held - 1)
	end
end)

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
			if mine == token and held == 0 then
				settle()
			end
		end)
	end)
	return settle
end

return ListSettle
