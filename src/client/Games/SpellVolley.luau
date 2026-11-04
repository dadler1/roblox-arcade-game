--!nonstrict
-- Bagel Tennis. Player 1's paddle is on the left. Move with W/S or the
-- arrow keys, or drag/hover over the court.
--
-- The client runs the same ball physics as the server (Shared.Sim.Volley),
-- so bounces happen on screen at the moment they occur. Each server update
-- corrects the ball, and any difference is blended away over a few frames
-- instead of snapping.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Volley = require(Shared.Sim.Volley)
local GameArt = require(script.Parent.Parent.GameArt)
local GameCopy = require(Shared.GameCopy)
local GameFx = require(script.Parent.Parent.GameFx)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
local Arcade = require(script.Parent.Arcade)

local C = Config.SpellVolley
local PADDLE_COLORS = { UI.Colors.Coral, UI.Colors.Cyan }
local PADDLE_SPRITES = { "paddleCoral", "paddleCyan" }
local TRAIL_DOTS = Config.GameShell.TrailDots
local SNAP_DISTANCE = 25 -- larger corrections (a new serve) snap instead of blending
local BLEND_RATE = 12 -- how fast prediction errors fade, per second

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		-- The court (image art, night version of the arcade): a lit-edge floor, a dotted centre line, a centre ring and a glow at
		-- each goal in the side's colour. The shell's cabinet frame is the neon line round it.
		local field = UI.make("Frame", {
			Name = "Court",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(10) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		GameArt.nine(field, "backdropNight", { Name = "Far", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
		GameArt.nine(field, "floorGrid", { Name = "Near", Size = UDim2.fromScale(1, 1), ImageTransparency = 0.35, ZIndex = 1 })
		for i = 1, 2 do
			local crease = GameArt.sprite(field, "common", "ringGlow", {
				Name = "Goal" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then 0 else 1, 0.5),
				Size = UDim2.fromScale(0.34, 0.34 * C.Width / C.Height),
				ImageColor3 = PADDLE_COLORS[i],
				ImageTransparency = 0.45,
				ZIndex = 2,
			})
			crease:SetAttribute("IntendedOverlap", "goal glow in the court")
		end
		GameArt.sprite(field, "common", "ringGlow", {
			Name = "CentreRing",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.26, 0.26 * C.Width / C.Height),
			ImageColor3 = UI.Colors.Cyan,
			ImageTransparency = 0.35,
			ZIndex = 2,
		})
		for k = 1, 9 do
			GameArt.sprite(field, "common", "dot", {
				Name = "Centre" .. k,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, (k - 0.5) / 9),
				Size = UDim2.fromScale(0.035, 0.035 * C.Width / C.Height),
				ImageColor3 = UI.Colors.Cyan,
				ImageTransparency = 0.3,
				ZIndex = 2,
			})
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
				ZIndex = 3,
				Parent = field,
			})
			bigScores[i]:SetAttribute("IntendedOverlap", "faded score behind the play")
		end

		-- Paddles: the art is drawn flat and turned upright, so its pixel size follows the court's size.
		local paddles: { ImageLabel } = {}
		for i = 1, 2 do
			paddles[i] = GameArt.sprite(field, "balls", PADDLE_SPRITES[i], {
				Name = "Paddle" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then C.PaddleInset / C.Width else 1 - C.PaddleInset / C.Width, 0.5),
				Rotation = 90,
				ImageColor3 = if i == you then UI.Colors.White else UI.Colors.White:Lerp(UI.Colors.Ink, 0.25),
				ZIndex = 5,
			})
		end
		local function sizeArt()
			local fw, fh = field.AbsoluteSize.X, field.AbsoluteSize.Y
			for i = 1, 2 do
				paddles[i].Size = UDim2.fromOffset(C.PaddleHeight / C.Height * fh * 1.15, math.max(4.5 / C.Width * fw * 2.4, 16))
			end
		end
		sizeArt()
		field:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeArt)

		-- The bagel: drawn a bit larger than its hit size so it reads clearly.
		local bagelSize = C.BallRadius * 4.2
		local bagel = GameArt.sprite(field, "balls", "bagelSesame", {
			Name = "Bagel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(bagelSize / C.Width, bagelSize / C.Height),
			Visible = false,
			ZIndex = 6,
		})
		-- Trail: a pool of puffs reused in turn, none with reduced motion.
		local trail: { ImageLabel } = {}
		local trailNext = 1
		if not UI.reducedMotion() then
			for k = 1, TRAIL_DOTS do
				local dot = GameArt.sprite(field, "common", "puff", {
					Name = "Trail" .. k,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Size = bagel.Size,
					ImageColor3 = UI.Colors.Peach,
					ImageTransparency = 1,
					ZIndex = 4,
				})
				trail[k] = dot
			end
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
				if not out and trailClock >= 0.03 and #trail > 0 then
					trailClock = 0
					local dot = trail[trailNext]
					trailNext = trailNext % #trail + 1
					dot.Position = bagel.Position
					dot.Size = bagel.Size
					dot.ImageTransparency = 0.55
					GameFx.tween(dot, 0.22, { ImageTransparency = 1, Size = UDim2.new(0, 3, 0, 3) })
				end
			end
			for i = 1, 2 do
				paddles[i].Position = UDim2.fromScale(paddles[i].Position.X.Scale, paddleY[i] / C.Height)
			end
		end)

		-- the intro card shows the target; no footer line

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
							Name = "Flash",
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.2),
							Size = UDim2.fromScale(0.6, 0.16),
							Text = if scorer == you then GameCopy.spellVolley.point else GameCopy.spellVolley.theirPoint,
							TextColor3 = PADDLE_COLORS[scorer],
							MaxTextSize = 48,
							MinTextSize = 16,
							ZIndex = 8,
							Parent = field,
						})
						banner.TextStrokeTransparency = 0
						banner.TextStrokeColor3 = UI.Colors.Ink
						banner:SetAttribute("IntendedOverlap", "point flash over the court")
						local pop = UI.make("UIScale", { Scale = 0.5, Parent = banner })
						GameFx.tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						GameArt.burst(
							field,
							field.AbsoluteSize.X * (if scorer == 1 then 0.08 else 0.92),
							field.AbsoluteSize.Y * 0.5,
							{ "shardSun", "shardCoral", "spark" },
							10,
							18
						)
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
