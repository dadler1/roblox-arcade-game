--!nonstrict
-- Shared input and drawing helpers for the real-time 2-player games.

local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Arcade = {}

-- Tracks a 1-D control value (paddle position) from keys and from the
-- pointer or finger over `field` (or over the larger `zone`, a frame that holds it: the finger may start anywhere in it and the
-- value still follows the finger along `field`). `axis` is "X" or "Y".
function Arcade.control(
	field: GuiObject,
	axis: string,
	size: number,
	speed: number,
	start: number,
	keysMinus: { Enum.KeyCode },
	keysPlus: { Enum.KeyCode },
	zone: GuiObject?
)
	local self = { value = start, dir = 0, dragging = false }
	local held: { [Enum.KeyCode]: number } = {}
	local all = {}
	for _, k in keysMinus do
		held[k] = 0
		table.insert(all, k)
	end
	for _, k in keysPlus do
		held[k] = 0
		table.insert(all, k)
	end
	local action = "ArcadeControl_" .. axis
	ContextActionService:BindActionAtPriority(action, function(_, state, input)
		if held[input.KeyCode] ~= nil then
			held[input.KeyCode] = if state == Enum.UserInputState.Begin then 1 else 0
			local minus, plus = 0, 0
			for _, k in keysMinus do
				minus = math.max(minus, held[k])
			end
			for _, k in keysPlus do
				plus = math.max(plus, held[k])
			end
			self.dir = plus - minus
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, table.unpack(all))

	local function fromScreen(pos: Vector3)
		local rel = if axis == "X" then (pos.X - field.AbsolutePosition.X) / field.AbsoluteSize.X else (pos.Y - field.AbsolutePosition.Y) / field.AbsoluteSize.Y
		self.value = math.clamp(rel, 0, 1) * size
	end

	local conns = {
		(zone or field).InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				self.dragging = true
				fromScreen(input.Position)
			end
		end),
		UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local inside = input.Position.X >= field.AbsolutePosition.X
					and input.Position.X <= field.AbsolutePosition.X + field.AbsoluteSize.X
					and input.Position.Y >= field.AbsolutePosition.Y
					and input.Position.Y <= field.AbsolutePosition.Y + field.AbsoluteSize.Y
				if self.dragging or (inside and input.UserInputType == Enum.UserInputType.MouseMovement) then
					fromScreen(input.Position)
				end
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				self.dragging = false
			end
		end),
	}

	function self.step(dt: number)
		if self.dir ~= 0 then
			self.value = math.clamp(self.value + self.dir * speed * dt, 0, size)
		end
	end

	function self.destroy()
		ContextActionService:UnbindAction(action)
		for _, c in conns do
			c:Disconnect()
		end
	end

	return self
end

-- Where the ball is now, extrapolated from the last server frame.
function Arcade.ball(frame: any, maxAhead: number): (number, number)
	local dt = math.clamp(workspace:GetServerTimeNow() - frame.t, 0, maxAhead)
	return frame.bx + frame.vx * dt, frame.by + frame.vy * dt
end

-- Moves `current` toward `target` by at most `speed * dt`.
function Arcade.approach(current: number, target: number, speed: number, dt: number): number
	local diff = target - current
	local step = speed * dt
	return current + math.clamp(diff, -step, step)
end

return Arcade
