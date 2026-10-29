--!nonstrict
-- Bagel Tennis. Player 1's paddle is on the left. Move with W/S or the
-- arrow keys, or drag/hover over the court.
--
-- The client runs the same ball physics as the server (Shared.Sim.Volley),
-- so bounces happen on screen at the moment they occur. Each server update
-- corrects the ball, and any difference is blended away over a few frames
-- instead of snapping.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Volley = require(Shared.Sim.Volley)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
local Arcade = require(script.Parent.Arcade)

local C = Config.SpellVolley
local PADDLE_COLORS = { Color3.fromRGB(255, 170, 70), Color3.fromRGB(80, 190, 255) }
local SNAP_DISTANCE = 25 -- larger corrections (a new serve) snap instead of blending
local BLEND_RATE = 12 -- how fast prediction errors fade, per second

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(18), UI.stroke(Color3.fromRGB(60, 230, 255), 5) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		-- An air hockey surface: glossy ice, a red centre line and circle, and
		-- a coloured goal crease at each end.
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(240, 248, 255), Color3.fromRGB(226, 240, 252)), Parent = field })
		UI.make("Frame", {
			Size = UDim2.new(0, 4, 1, 0),
			Position = UDim2.new(0.5, -2, 0, 0),
			BackgroundColor3 = Color3.fromRGB(230, 60, 70),
			BorderSizePixel = 0,
			Parent = field,
		})
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.26, 0.26 * C.Width / C.Height),
			BackgroundTransparency = 1,
			Parent = field,
		}, { UI.corner(999), UI.stroke(Color3.fromRGB(230, 60, 70), 3) })
		for i = 1, 2 do
			UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then 0 else 1, 0.5),
				Size = UDim2.fromScale(0.2, 0.5),
				BackgroundColor3 = PADDLE_COLORS[i],
				BackgroundTransparency = 0.75,
				Parent = field,
			}, { UI.corner(999) })
		end
		-- Big faded score in each half
		local bigScores: { TextLabel } = {}
		for i = 1, 2 do
			bigScores[i] = UI.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then 0.25 else 0.75, 0.5),
				Size = UDim2.fromScale(0.3, 0.5),
				Text = "0",
				TextColor3 = PADDLE_COLORS[i],
				TextTransparency = 0.55,
				MaxTextSize = 140,
				Parent = field,
			})
		end

		local paddles: { Frame } = {}
		for i = 1, 2 do
			paddles[i] = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(4.5 / C.Width, C.PaddleHeight / C.Height),
				Position = UDim2.fromScale(if i == 1 then C.PaddleInset / C.Width else 1 - C.PaddleInset / C.Width, 0.5),
				BackgroundColor3 = PADDLE_COLORS[i],
				Parent = field,
			}, { UI.corner(8), if i == you then UI.stroke(Color3.fromRGB(30, 30, 50), 3) else UI.stroke(PADDLE_COLORS[i], 0) })
		end

		-- The bagel: drawn a bit larger than its hit size so it reads clearly.
		local bagelSize = C.BallRadius * 2.8
		local bagel = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(bagelSize / C.Width, bagelSize / C.Height),
			BackgroundColor3 = Color3.fromRGB(214, 150, 74),
			Visible = false,
			Parent = field,
		}, { UI.corner(999), UI.stroke(Color3.fromRGB(150, 92, 40), 2) })
		UI.make("Frame", { -- the hole
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.34, 0.34),
			BackgroundColor3 = Color3.fromRGB(226, 240, 252),
			Parent = bagel,
		}, { UI.corner(999), UI.stroke(Color3.fromRGB(150, 92, 40), 1) })
		for k = 1, 5 do -- sesame seeds, so the spin is visible
			local a = k * (math.pi * 2 / 5)
			UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + math.cos(a) * 0.33, 0.5 + math.sin(a) * 0.33),
				Size = UDim2.fromScale(0.1, 0.06),
				Rotation = math.deg(a),
				BackgroundColor3 = Color3.fromRGB(250, 240, 210),
				BorderSizePixel = 0,
				Parent = bagel,
			}, { UI.corner(999) })
		end

		local control = Arcade.control(
			field,
			"Y",
			C.Height,
			C.PaddleSpeed,
			C.Height / 2,
			{ Enum.KeyCode.W, Enum.KeyCode.Up },
			{ Enum.KeyCode.S, Enum.KeyCode.Down }
		)
		local paddleY = { C.Height / 2, C.Height / 2 }
		local ball: Volley.Ball? = nil
		local offset = Vector2.zero -- display correction being blended away
		local out = false -- ball left the court; wait for the next serve
		local spin = 0
		local lastTotal = 0
		local lastScores = { 0, 0 }
		local trailClock = 0
		local function onBounce(kind: string)
			if kind == "paddle" then
				Sfx.play("PaddleHit", 0.8, 0.95 + math.random() * 0.1)
			else
				Sfx.play("WallBounce", 0.35)
			end
		end
		local sendAcc, lastSent = 0, -1

		local conn = RunService.RenderStepped:Connect(function(dt)
			control.step(dt)
			local half = C.PaddleHeight / 2
			local target = math.clamp(control.value, half, C.Height - half)
			paddleY[you] = Arcade.approach(paddleY[you], target, C.PaddleSpeed, dt)
			sendAcc += dt
			if sendAcc >= 1 / 30 and target ~= lastSent then
				sendAcc = 0
				lastSent = target
				ctx.sendArcade({ y = target })
			end

			if ball and not out then
				if Volley.advance(ball, dt, paddleY, onBounce) then
					out = true
				end
			end
			offset *= math.exp(-BLEND_RATE * dt)
			if ball then
				local pos = ball.pos + offset
				bagel.Visible = not out
				bagel.Position = UDim2.fromScale(pos.X / C.Width, math.clamp(pos.Y, 0, C.Height) / C.Height)
				spin += dt * ball.vel.Magnitude * 6 * (if ball.vel.X >= 0 then 1 else -1)
				bagel.Rotation = spin
				trailClock += dt
				if not out and trailClock >= 0.03 then
					trailClock = 0
					local dot = UI.make("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = bagel.Position,
						Size = bagel.Size,
						BackgroundColor3 = Color3.fromRGB(240, 190, 120),
						BackgroundTransparency = 0.55,
						Parent = field,
					}, { UI.corner(999) })
					TweenService:Create(dot, TweenInfo.new(0.22), { BackgroundTransparency = 1, Size = UDim2.new(0, 3, 0, 3) }):Play()
					task.delay(0.23, function()
						dot:Destroy()
					end)
				end
			end
			for i = 1, 2 do
				paddles[i].Position = UDim2.fromScale(paddles[i].Position.X.Scale, paddleY[i] / C.Height)
			end
		end)

		shell:setFooter(("Your paddle is outlined (%s). First to %d. W/S, arrows, or drag."):format(if you == 1 then "left" else "right", C.PointsToWin))

		return {
			onState = function(data: any)
				if data.scores then
					shell:setStatus(("%d  –  %d"):format(data.scores[1], data.scores[2]))
					bigScores[1].Text = tostring(data.scores[1])
					bigScores[2].Text = tostring(data.scores[2])
					local total = data.scores[1] + data.scores[2]
					if total > lastTotal and lastTotal >= 0 then
						Sfx.play("Point", 0.7)
						-- Who scored: the side whose count went up
						local scorer = if data.scores[1] > lastScores[1] then 1 else 2
						local banner = UI.label({
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.2),
							Size = UDim2.fromScale(0.6, 0.16),
							Text = if scorer == you then "Point!" else "Their point",
							TextColor3 = PADDLE_COLORS[scorer],
							MaxTextSize = 48,
							ZIndex = 5,
							Parent = field,
						})
						banner.TextStrokeTransparency = 0
						local pop = UI.make("UIScale", { Scale = 0.5, Parent = banner })
						TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
						task.delay(0.9, function()
							banner:Destroy()
						end)
					end
					lastScores = { data.scores[1], data.scores[2] }
					lastTotal = total
				end
			end,
			onFrame = function(frame: any)
				-- The opponent's paddle comes from the server; ours is local.
				local other = 3 - you
				paddleY[other] = if other == 1 then frame.p1 else frame.p2
				-- Where the server's ball is now, after network delay.
				local server: Volley.Ball = { pos = Vector2.new(frame.bx, frame.by), vel = Vector2.new(frame.vx, frame.vy), speed = frame.sp or C.StartSpeed }
				local lag = math.clamp(workspace:GetServerTimeNow() - frame.t, 0, 0.25)
				local scored = Volley.advance(server, lag, paddleY)
				-- Keep the visible position continuous: the gap between our
				-- prediction and the server becomes an offset that fades out.
				-- Big gaps (a new serve) snap instead.
				if ball and not out and (server.pos - ball.pos).Magnitude < SNAP_DISTANCE then
					offset += ball.pos - server.pos
				else
					offset = Vector2.zero
				end
				ball = server
				out = scored ~= nil
			end,
			destroy = function()
				conn:Disconnect()
				control.destroy()
			end,
		}
	end,
}
