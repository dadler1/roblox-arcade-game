--!strict
-- Snake on a 20x20 grid. Arrow keys / WASD, or swipe on the screen.

local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Parent.UI)

local SNAKE = Color3.fromRGB(90, 230, 140)
local HEAD = Color3.fromRGB(190, 255, 120)
local FRUIT = Color3.fromRGB(255, 90, 120)

local KEYS = {
	[Enum.KeyCode.Up] = "U",
	[Enum.KeyCode.W] = "U",
	[Enum.KeyCode.Down] = "D",
	[Enum.KeyCode.S] = "D",
	[Enum.KeyCode.Left] = "L",
	[Enum.KeyCode.A] = "L",
	[Enum.KeyCode.Right] = "R",
	[Enum.KeyCode.D] = "R",
}

return {
	mount = function(shell: any, ctx: any)
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(16, 22, 30),
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(6), UI.stroke(Color3.fromRGB(80, 255, 140), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = field })

		local grid = 20
		local pool: { Frame } = {}
		local function cellFrame(n: number): Frame
			local f = pool[n]
			if not f then
				f = UI.make("Frame", { BorderSizePixel = 0, Parent = field }, { UI.corner(4) })
				pool[n] = f
			end
			return f
		end
		local fruit = UI.make("Frame", { BackgroundColor3 = FRUIT, BorderSizePixel = 0, Parent = field }, { UI.corner(999) })

		local function place(f: Frame, cell: number, inset: number)
			local x, y = (cell - 1) % grid, (cell - 1) // grid
			f.Size = UDim2.fromScale((1 - inset) / grid, (1 - inset) / grid)
			f.Position = UDim2.fromScale((x + inset / 2) / grid, (y + inset / 2) / grid)
		end

		local function send(dir: string)
			ctx.send({ dir = dir })
		end

		ContextActionService:BindActionAtPriority("SnakeSteer", function(_, state, input)
			if state == Enum.UserInputState.Begin then
				local dir = KEYS[input.KeyCode]
				if dir then
					send(dir)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack((function()
			local keys = {}
			for k in KEYS do
				table.insert(keys, k)
			end
			return keys
		end)()))

		-- Swipes anywhere on the field
		local swipeStart: Vector2? = nil
		local c1 = field.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				swipeStart = Vector2.new(input.Position.X, input.Position.Y)
			end
		end)
		local c2 = UserInputService.InputEnded:Connect(function(input)
			if not swipeStart then
				return
			end
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				local delta = Vector2.new(input.Position.X, input.Position.Y) - swipeStart
				swipeStart = nil
				if delta.Magnitude < 20 then
					return
				end
				if math.abs(delta.X) > math.abs(delta.Y) then
					send(if delta.X > 0 then "R" else "L")
				else
					send(if delta.Y > 0 then "D" else "U")
				end
			end
		end)

		shell:setFooter("Arrow keys / WASD, or swipe. 1 ticket per 4 fruit.")
		shell:setStatus("Get ready…")

		return {
			onState = function(data: any)
				grid = data.grid
				for n, cell in data.body do
					local f = cellFrame(n)
					f.Visible = true
					f.BackgroundColor3 = if n == 1 then HEAD else SNAKE
					place(f, cell, 0.1)
				end
				for n = #data.body + 1, #pool do
					pool[n].Visible = false
				end
				fruit.Visible = data.fruitCell > 0
				if data.fruitCell > 0 then
					place(fruit, data.fruitCell, 0.25)
				end
				shell:setStatus(("Fruit: %d"):format(data.fruit))
			end,
			destroy = function()
				ContextActionService:UnbindAction("SnakeSteer")
				c1:Disconnect()
				c2:Disconnect()
			end,
		}
	end,
}
