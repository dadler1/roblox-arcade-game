--!strict
-- Spell Volley. Player 1's wizard is on the left. Move with W/S or the
-- arrow keys, or drag/hover over the field.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Parent.UI)
local Arcade = require(script.Parent.Arcade)

local C = Config.SpellVolley
local WIZARD = { Color3.fromRGB(150, 100, 255), Color3.fromRGB(60, 200, 255) }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(14, 12, 34),
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(8), UI.stroke(Color3.fromRGB(150, 110, 255), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		UI.make("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.fromScale(0.5, 0), BackgroundColor3 = Color3.fromRGB(70, 60, 120), BorderSizePixel = 0, Parent = field })

		local paddles: { Frame } = {}
		for i = 1, 2 do
			local p = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(4 / C.Width, C.PaddleHeight / C.Height),
				Position = UDim2.fromScale(if i == 1 then C.PaddleInset / C.Width else 1 - C.PaddleInset / C.Width, 0.5),
				BackgroundColor3 = WIZARD[i],
				Parent = field,
			}, { UI.corner(6) })
			UI.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				-- Beside the paddle on the court side, so the field edge doesn't clip it.
				Position = UDim2.fromScale(if i == 1 then 2.4 else -1.4, 0.5),
				Size = UDim2.fromScale(2.2, 0.5),
				Text = "🧙",
				Parent = p,
			})
			paddles[i] = p
		end
		local orb = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(C.BallRadius * 2 / C.Width, C.BallRadius * 2 / C.Height),
			BackgroundColor3 = Color3.fromRGB(255, 240, 120),
			Visible = false,
			Parent = field,
		}, { UI.corner(999), UI.stroke(Color3.fromRGB(120, 200, 255), 2) })

		local control = Arcade.control(field, "Y", C.Height, C.PaddleSpeed, C.Height / 2, { Enum.KeyCode.W, Enum.KeyCode.Up }, { Enum.KeyCode.S, Enum.KeyCode.Down })
		local myY = C.Height / 2
		local theirY = C.Height / 2
		local last: any = nil
		local sendAcc, lastSent = 0, -1

		local conn = RunService.RenderStepped:Connect(function(dt)
			control.step(dt)
			local half = C.PaddleHeight / 2
			local target = math.clamp(control.value, half, C.Height - half)
			myY = Arcade.approach(myY, target, C.PaddleSpeed, dt)
			sendAcc += dt
			if sendAcc >= 0.05 and target ~= lastSent then
				sendAcc = 0
				lastSent = target
				ctx.sendArcade({ y = target })
			end
			if last then
				local them = if you == 1 then last.p2 else last.p1
				theirY = theirY + (them - theirY) * math.min(1, dt * 15)
				local bx, by = Arcade.ball(last, 0.15)
				orb.Visible = true
				orb.Position = UDim2.fromScale(bx / C.Width, math.clamp(by, 0, C.Height) / C.Height)
			end
			paddles[you].Position = UDim2.fromScale(paddles[you].Position.X.Scale, myY / C.Height)
			paddles[3 - you].Position = UDim2.fromScale(paddles[3 - you].Position.X.Scale, theirY / C.Height)
		end)

		shell:setFooter(("You're the %s wizard. First to %d. W/S, arrows, or drag."):format(if you == 1 then "left" else "right", C.PointsToWin))

		return {
			onState = function(data: any)
				if data.scores then
					shell:setStatus(("%d  –  %d"):format(data.scores[1], data.scores[2]))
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
