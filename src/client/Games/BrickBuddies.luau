--!nonstrict
-- Brick Buddies. Player 1's paddle stays on the left half, player 2's on the
-- right. One shared life: it's over when the last ball falls.
--
-- Balls are predicted with the same physics as the server
-- (Shared.Sim.Bricks), so bounces show the moment they happen. Server
-- updates correct each ball, and differences fade out instead of snapping.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.Bricks)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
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
local SPECIAL_LOOK = {
	[Sim.MULTI] = { icon = "×3", color = Color3.fromRGB(240, 240, 255) },
	[Sim.WIDE] = { icon = "↔", color = Color3.fromRGB(120, 255, 200) },
	[Sim.BOOM] = { icon = "💥", color = Color3.fromRGB(255, 120, 40) },
}
local PADDLE = { Color3.fromRGB(255, 130, 70), Color3.fromRGB(80, 200, 255) }
local SNAP_DISTANCE = 25
local BLEND_RATE = 12

type Predicted = { pos: Vector2, vel: Vector2, offset: Vector2, charged: boolean, out: boolean, frame: Frame }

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
		}, { UI.corner(8), UI.stroke(Color3.fromRGB(255, 120, 60), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		-- A deep space-arcade backdrop with a faint grid, so the bricks glow against it
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(40, 24, 72), Color3.fromRGB(10, 8, 20)), Parent = field })
		for k = 1, 7 do
			UI.make("Frame", {
				Position = UDim2.fromScale(k / 8, 0),
				Size = UDim2.new(0, 1, 1, 0),
				BackgroundColor3 = Color3.fromRGB(120, 90, 200),
				BackgroundTransparency = 0.85,
				BorderSizePixel = 0,
				Parent = field,
			})
		end
		UI.make("Frame", {
			Size = UDim2.new(0, 2, 0.12, 0),
			Position = UDim2.fromScale(0.5, 0.88),
			BackgroundColor3 = Color3.fromRGB(80, 60, 100),
			BorderSizePixel = 0,
			Parent = field,
		})

		-- Bricks are rebuilt whenever a level brings a new grid size.
		local layout: Sim.Layout = Sim.layoutFor(1)
		local brickFrames: { Frame } = {}
		local brickState: { number } = {}
		local level = 0

		local function rowColor(i: number): Color3
			local row = (i - 1) // layout.cols + 1
			-- Spread the palette over however many rows this level has.
			local k = math.clamp(math.round(row * #ROW_COLORS / layout.rows), 1, #ROW_COLORS)
			return ROW_COLORS[k]
		end

		local function buildBricks(newLayout: Sim.Layout)
			for _, b in brickFrames do
				b:Destroy()
			end
			brickFrames = {}
			brickState = {}
			layout = newLayout
			local bw, bh = 1 / layout.cols, layout.brickH / C.Height
			for row = 1, layout.rows do
				for col = 1, layout.cols do
					local i = (row - 1) * layout.cols + col
					local b = UI.make("Frame", {
						Size = UDim2.new(bw, -3, bh, -3),
						Position = UDim2.fromScale((col - 1) * bw, (C.BrickTop + (row - 1) * layout.brickH) / C.Height),
						BorderSizePixel = 0,
						Visible = false,
						Parent = field,
					}, { UI.corner(4) })
					-- Shading and a glowing edge give each brick some depth
					UI.make("UIGradient", {
						Rotation = 90,
						Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
						Parent = b,
					})
					local edge = UI.stroke(Color3.new(1, 1, 1), 1.5)
					edge.Transparency = 0.55
					edge.Parent = b
					UI.label({
						Name = "Icon",
						Size = UDim2.fromScale(1, 1),
						Text = "",
						TextColor3 = Color3.fromRGB(30, 20, 40),
						Visible = false,
						MaxTextSize = 22,
						Parent = b,
					})
					brickFrames[i] = b
					brickState[i] = 0
				end
			end
		end

		-- A broken brick swells, fades and throws a few fragments.
		local function popBrick(b: Frame)
			local ghost = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = b.Position + UDim2.new(b.Size.X.Scale / 2, b.Size.X.Offset / 2, b.Size.Y.Scale / 2, b.Size.Y.Offset / 2),
				Size = b.Size,
				BackgroundColor3 = b.BackgroundColor3,
				BorderSizePixel = 0,
				ZIndex = 4,
				Parent = field,
			}, { UI.corner(3) })
			local grow = UDim2.new(ghost.Size.X.Scale * 1.4, 0, ghost.Size.Y.Scale * 1.6, 0)
			TweenService:Create(ghost, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = grow, BackgroundTransparency = 1 }):Play()
			task.delay(0.25, function()
				ghost:Destroy()
			end)
			for k = 1, 4 do
				local angle = (k - 0.5) * math.pi / 2 + math.random() * 0.6
				local shard = UI.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = ghost.Position,
					Size = UDim2.fromScale(0.012, 0.016),
					BackgroundColor3 = b.BackgroundColor3,
					BorderSizePixel = 0,
					Rotation = math.random(0, 90),
					ZIndex = 4,
					Parent = field,
				})
				local fly = ghost.Position + UDim2.fromScale(math.cos(angle) * 0.05, math.sin(angle) * 0.07 + 0.03)
				TweenService:Create(
					shard,
					TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = fly, BackgroundTransparency = 1, Rotation = shard.Rotation + 180 }
				):Play()
				task.delay(0.42, function()
					shard:Destroy()
				end)
			end
		end

		-- An expanding orange flash over the 3x3 blast.
		local function explosion(cell: number)
			local center = Sim.cellCenter(layout, cell)
			local flash = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(center.X / C.Width, center.Y / C.Height),
				Size = UDim2.fromScale(0.02, 0.02),
				BackgroundColor3 = Color3.fromRGB(255, 160, 40),
				BackgroundTransparency = 0.1,
				ZIndex = 5,
				Parent = field,
			}, { UI.corner(999) })
			local size = UDim2.fromScale(3 / layout.cols * 1.2, 3 * layout.brickH / C.Height * 1.4)
			TweenService:Create(
				flash,
				TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = size, BackgroundTransparency = 1, BackgroundColor3 = Color3.fromRGB(255, 240, 160) }
			):Play()
			task.delay(0.4, function()
				flash:Destroy()
			end)
			Sfx.play("Explosion", 0.5)
		end

		local paddles: { Frame } = {}
		for i = 1, 2 do
			paddles[i] = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(C.PaddleWidth / C.Width, 4.5 / C.Height),
				Position = UDim2.fromScale(if i == 1 then 0.25 else 0.75, C.PaddleY / C.Height),
				BackgroundColor3 = PADDLE[i],
				Parent = field,
			}, { UI.corner(4), if i == you then UI.stroke(Color3.new(1, 1, 1), 2) else UI.stroke(PADDLE[i], 0) })
		end

		local startX = if you == 1 then C.Width * 0.25 else C.Width * 0.75
		local control = Arcade.control(
			field,
			"X",
			C.Width,
			C.PaddleSpeed,
			startX,
			{ Enum.KeyCode.A, Enum.KeyCode.Left },
			{ Enum.KeyCode.D, Enum.KeyCode.Right }
		)
		local paddleX = { C.Width * 0.25, C.Width * 0.75 }
		local paddleWidth = C.PaddleWidth
		local shownWidth = C.PaddleWidth
		local balls: { [number]: Predicted } = {}
		local sendAcc, lastSent = 0, -1

		local function ballFrame(): Frame
			return UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(C.BallRadius * 2 / C.Width, C.BallRadius * 2 / C.Height),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 3,
				Parent = field,
			}, { UI.corner(999), UI.stroke(Color3.fromRGB(255, 140, 40), 0) })
		end

		local trailClock = 0
		local conn = RunService.RenderStepped:Connect(function(dt)
			control.step(dt)
			trailClock += dt
			local spawnTrail = trailClock >= 0.03
			if spawnTrail then
				trailClock = 0
			end
			local lo, hi = Sim.limits(you, paddleWidth)
			control.value = math.clamp(control.value, lo, hi)
			local target = control.value
			paddleX[you] = math.clamp(Arcade.approach(paddleX[you], target, C.PaddleSpeed, dt), lo, hi)
			sendAcc += dt
			if sendAcc >= 1 / 30 and target ~= lastSent then
				sendAcc = 0
				lastSent = target
				ctx.sendArcade({ x = target })
			end

			-- Predict each ball against the bricks we know about.
			local world = { bricks = brickState, layout = layout, paddleX = paddleX, paddleWidth = paddleWidth }
			for _, b in balls do
				if not b.out then
					local remaining = dt
					while remaining > 0 do
						local step = math.min(Sim.SUBSTEP, remaining)
						remaining -= step
						local event = Sim.substep(b :: any, step, world)
						if event == "paddle" then
							Sfx.play("PaddleHit", 0.7, 0.9 + math.random() * 0.15)
						elseif event == "fell" then
							b.out = true
							break
						end
					end
				end
				b.offset *= math.exp(-BLEND_RATE * dt)
				local pos = b.pos + b.offset
				b.frame.Visible = not b.out
				b.frame.Position = UDim2.fromScale(math.clamp(pos.X, 0, C.Width) / C.Width, pos.Y / C.Height)
				-- A short fading trail behind each ball
				if not b.out and spawnTrail then
					local dot = UI.make("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = b.frame.Position,
						Size = b.frame.Size,
						BackgroundColor3 = if b.charged then Color3.fromRGB(255, 200, 80) else Color3.fromRGB(200, 220, 255),
						BackgroundTransparency = 0.5,
						ZIndex = 2,
						Parent = field,
					}, { UI.corner(999) })
					TweenService:Create(dot, TweenInfo.new(0.25), { BackgroundTransparency = 1, Size = UDim2.new(0, 2, 0, 2) }):Play()
					task.delay(0.26, function()
						dot:Destroy()
					end)
				end
				local stroke = b.frame:FindFirstChildOfClass("UIStroke") :: UIStroke
				stroke.Thickness = if b.charged then 3 else 0
				b.frame.BackgroundColor3 = if b.charged then Color3.fromRGB(255, 200, 80) else Color3.new(1, 1, 1)
			end

			shownWidth += (paddleWidth - shownWidth) * math.min(1, dt * 10)
			for i = 1, 2 do
				paddles[i].Size = UDim2.fromScale(shownWidth / C.Width, 4.5 / C.Height)
				paddles[i].Position = UDim2.fromScale(paddleX[i] / C.Width, C.PaddleY / C.Height)
			end
		end)

		shell:setFooter(("Your paddle is outlined (%s half). A/D, arrows, or drag."):format(if you == 1 then "left" else "right"))

		return {
			onState = function(data: any)
				local newLevel = data.level ~= nil and data.level ~= level
				if data.layout and (newLevel or data.layout.cols ~= layout.cols or data.layout.rows ~= layout.rows) then
					buildBricks(data.layout)
				end
				if data.explosion and not newLevel then
					explosion(data.explosion)
				end
				if data.bricks then
					local broken = 0
					for i, b in brickFrames do
						local v = data.bricks[i] or 0
						if not newLevel and brickState[i] ~= Sim.EMPTY and v == Sim.EMPTY then
							broken += 1
							popBrick(b)
						end
						brickState[i] = v
						b.Visible = v ~= Sim.EMPTY
						local look = SPECIAL_LOOK[v]
						local icon = b:FindFirstChild("Icon") :: TextLabel
						icon.Visible = look ~= nil
						if look then
							icon.Text = look.icon
							b.BackgroundColor3 = look.color
						else
							b.BackgroundColor3 = rowColor(i)
						end
					end
					if broken > 0 then
						Sfx.play("BrickPop", 0.6, 0.9 + math.random() * 0.25)
					end
				end
				if data.level then
					if level > 0 and newLevel then
						Sfx.play("LevelUp", 0.7)
						local banner = UI.label({
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.55),
							Size = UDim2.fromScale(0.8, 0.16),
							Text = ("Level %d!"):format(data.level),
							TextColor3 = Color3.fromRGB(255, 220, 80),
							ZIndex = 8,
							MaxTextSize = 52,
							Parent = field,
						})
						banner.TextStrokeTransparency = 0
						local pop = UI.make("UIScale", { Scale = 0.4, Parent = banner })
						TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
						for k = 1, 16 do
							local bit = UI.make("Frame", {
								Position = UDim2.fromScale((k - 0.5) / 16, -0.05),
								Size = UDim2.fromOffset(7, 11),
								BackgroundColor3 = ROW_COLORS[k % #ROW_COLORS + 1],
								ZIndex = 7,
								Parent = field,
							})
							TweenService:Create(bit, TweenInfo.new(1 + (k % 4) * 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
								Position = UDim2.fromScale((k - 0.5) / 16, 1.05),
								Rotation = 200,
							}):Play()
							task.delay(1.7, function()
								bit:Destroy()
							end)
						end
						task.delay(1.4, function()
							banner:Destroy()
						end)
					end
					level = data.level
					shell:setStatus(("Level %d"):format(data.level))
				end
			end,
			onFrame = function(frame: any)
				local other = 3 - you
				paddleX[other] = if other == 1 then frame.p1 else frame.p2
				paddleWidth = frame.w or C.PaddleWidth
				local lag = math.clamp(workspace:GetServerTimeNow() - frame.t, 0, 0.25)
				local world = { bricks = brickState, layout = layout, paddleX = paddleX, paddleWidth = paddleWidth }
				local seen: { [number]: boolean } = {}
				for _, data in frame.balls do
					local id = data[1]
					seen[id] = true
					local server = { pos = Vector2.new(data[2], data[3]), vel = Vector2.new(data[4], data[5]) }
					-- Bring the server's ball up to now before comparing.
					local remaining = lag
					while remaining > 0 do
						local step = math.min(Sim.SUBSTEP, remaining)
						remaining -= step
						if Sim.substep(server :: any, step, world) == "fell" then
							break
						end
					end
					local b = balls[id]
					if b and not b.out and (server.pos - b.pos).Magnitude < SNAP_DISTANCE then
						b.offset += b.pos - server.pos
					elseif b then
						b.offset = Vector2.zero
					else
						b = { pos = server.pos, vel = server.vel, offset = Vector2.zero, charged = false, out = false, frame = ballFrame() }
						balls[id] = b
					end
					local p = b :: Predicted
					p.pos = server.pos
					p.vel = server.vel
					p.charged = data[6] == true
					p.out = false
				end
				for id, b in balls do
					if not seen[id] then
						b.frame:Destroy()
						balls[id] = nil
					end
				end
			end,
			destroy = function()
				conn:Disconnect()
				control.destroy()
			end,
		}
	end,
}
