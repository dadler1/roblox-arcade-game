--!strict
-- Brick Buddies. Player 1's paddle stays on the left half, player 2's on the
-- right. One shared ball and one shared life.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Parent.UI)
local Arcade = require(script.Parent.Arcade)

local C = Config.BrickBuddies
local ROW_COLORS = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 160, 70),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(110, 220, 110),
	Color3.fromRGB(80, 180, 255),
	Color3.fromRGB(170, 120, 255),
}
local PADDLE = { Color3.fromRGB(255, 130, 70), Color3.fromRGB(80, 200, 255) }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(16, 12, 26),
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(8), UI.stroke(Color3.fromRGB(255, 120, 60), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		UI.make("Frame", {
			Size = UDim2.new(0, 2, 0.12, 0),
			Position = UDim2.fromScale(0.5, 0.88),
			BackgroundColor3 = Color3.fromRGB(80, 60, 100),
			BorderSizePixel = 0,
			Parent = field,
		})

		local bw, bh = 1 / C.Columns, C.BrickHeight / C.Height
		local bricks: { Frame } = {}
		for row = 1, C.Rows do
			for col = 1, C.Columns do
				local b = UI.make("Frame", {
					Size = UDim2.new(bw, -3, bh, -3),
					Position = UDim2.fromScale((col - 1) * bw, (C.BrickTop + (row - 1) * C.BrickHeight) / C.Height),
					BackgroundColor3 = ROW_COLORS[row] or ROW_COLORS[1],
					BorderSizePixel = 0,
					Visible = false,
					Parent = field,
				}, { UI.corner(3) })
				bricks[(row - 1) * C.Columns + col] = b
			end
		end

		local paddles: { Frame } = {}
		for i = 1, 2 do
			paddles[i] = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(C.PaddleWidth / C.Width, 3 / C.Height),
				Position = UDim2.fromScale(if i == 1 then 0.25 else 0.75, C.PaddleY / C.Height),
				BackgroundColor3 = PADDLE[i],
				Parent = field,
			}, { UI.corner(4), if i == you then UI.stroke(Color3.new(1, 1, 1), 2) else UI.stroke(PADDLE[i], 0) })
		end
		local ball = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(C.BallRadius * 2 / C.Width, C.BallRadius * 2 / C.Height),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Visible = false,
			Parent = field,
		}, { UI.corner(999) })

		local half = C.PaddleWidth / 2
		local lo = if you == 1 then half else C.Width / 2 + half
		local hi = if you == 1 then C.Width / 2 - half else C.Width - half
		local startX = if you == 1 then C.Width * 0.25 else C.Width * 0.75
		local control = Arcade.control(field, "X", C.Width, C.PaddleSpeed, startX, { Enum.KeyCode.A, Enum.KeyCode.Left }, { Enum.KeyCode.D, Enum.KeyCode.Right })
		local myX, theirX = startX, if you == 1 then C.Width * 0.75 else C.Width * 0.25
		local last: any = nil
		local sendAcc, lastSent = 0, -1

		local conn = RunService.RenderStepped:Connect(function(dt)
			control.step(dt)
			control.value = math.clamp(control.value, lo, hi)
			local target = control.value
			myX = Arcade.approach(myX, target, C.PaddleSpeed, dt)
			sendAcc += dt
			if sendAcc >= 0.05 and target ~= lastSent then
				sendAcc = 0
				lastSent = target
				ctx.sendArcade({ x = target })
			end
			if last then
				local them = if you == 1 then last.p2 else last.p1
				theirX = theirX + (them - theirX) * math.min(1, dt * 15)
				local bx, by = Arcade.ball(last, 0.15)
				ball.Visible = true
				ball.Position = UDim2.fromScale(math.clamp(bx, 0, C.Width) / C.Width, by / C.Height)
			end
			paddles[you].Position = UDim2.fromScale(myX / C.Width, C.PaddleY / C.Height)
			paddles[3 - you].Position = UDim2.fromScale(theirX / C.Width, C.PaddleY / C.Height)
		end)

		shell:setFooter(("Your paddle is outlined (%s half). A/D, arrows, or drag."):format(if you == 1 then "left" else "right"))

		return {
			onState = function(data: any)
				if data.bricks then
					for i, b in bricks do
						b.Visible = data.bricks[i] == 1
					end
				end
				if data.level then
					shell:setStatus(("Level %d"):format(data.level))
				end
			end,
			onFrame = function(frame: any)
				last = frame
			end,
			destroy = function()
				conn:Disconnect()
				control.destroy()
			end,
		}
	end,
}
