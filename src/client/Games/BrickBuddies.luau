--!nonstrict
-- Brick Buddies. Player 1's paddle stays on the left half, player 2's on the
-- right. One shared life: it's over when the last ball falls.
--
-- Balls are predicted with the same physics as the server
-- (Shared.Sim.Bricks), so bounces show the moment they happen. Server
-- updates correct each ball, and differences fade out instead of snapping.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.Bricks)
local GameArt = require(script.Parent.Parent.GameArt)
local GameCopy = require(Shared.GameCopy)
local GameFx = require(script.Parent.Parent.GameFx)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
local Arcade = require(script.Parent.Arcade)

local C = Config.BrickBuddies
local ROW_SPRITES = { "brickCoral", "brickOrange", "brickSun", "brickLime", "brickCyan", "brickPurple" }
-- Special bricks are pictured on the brick itself (no text glyphs): three balls, wide arrows, a starburst.
local SPECIAL_SPRITE = { [Sim.MULTI] = "brickMulti", [Sim.WIDE] = "brickWide", [Sim.BOOM] = "brickBoom" }
local PADDLE_SPRITES = { "paddleCoral", "paddleCyan" }
local TRAIL_DOTS = Config.GameShell.TrailDots
local SNAP_DISTANCE = 25
local BLEND_RATE = 12

type Predicted = { pos: Vector2, vel: Vector2, offset: Vector2, charged: boolean, out: boolean, frame: ImageLabel, trail: { ImageLabel }?, trailNext: number? }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local field = UI.make("Frame", {
			Name = "Field",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(10) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = C.Width / C.Height, Parent = field })
		-- A night-arcade backdrop (image art): far layer of stars and skyline, near layer of lit grid floor, so the bricks glow against it.
		GameArt.nine(field, "backdropNight", { Name = "Far", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
		GameArt.nine(
			field,
			"floorGrid",
			{ Name = "Near", Size = UDim2.fromScale(1, 0.14), Position = UDim2.fromScale(0, 0.86), ImageTransparency = 0.2, ZIndex = 1 }
		)

		-- Bricks are rebuilt whenever a level brings a new grid size.
		local layout: Sim.Layout = Sim.layoutFor(1)
		local brickFrames: { ImageLabel } = {}
		local brickState: { number } = {}
		local level = 0

		local function rowSprite(i: number): string
			local row = (i - 1) // layout.cols + 1
			-- Spread the palette over however many rows this level has.
			local k = math.clamp(math.round(row * #ROW_SPRITES / layout.rows), 1, #ROW_SPRITES)
			return ROW_SPRITES[k]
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
					brickFrames[i] = GameArt.sprite(field, "balls", "brickCoral", {
						Name = "Brick" .. i,
						Size = UDim2.new(bw, -2, bh, -2),
						Position = UDim2.fromScale((col - 1) * bw, (C.BrickTop + (row - 1) * layout.brickH) / C.Height),
						Visible = false,
						ZIndex = 2,
					})
					brickState[i] = 0
				end
			end
		end

		-- A broken brick swells, fades and throws a few fragments.
		local function popBrick(b: ImageLabel)
			local x = (b.Position.X.Scale * field.AbsoluteSize.X) + b.Size.X.Offset / 2 + b.Size.X.Scale * field.AbsoluteSize.X / 2
			local y = (b.Position.Y.Scale * field.AbsoluteSize.Y) + b.Size.Y.Offset / 2 + b.Size.Y.Scale * field.AbsoluteSize.Y / 2
			GameArt.burst(field, x, y, { "shardWhite", "shardSun", "spark" }, 6, 12)
		end

		-- A starburst over the 3x3 blast.
		local function explosion(cell: number)
			local center = Sim.cellCenter(layout, cell)
			local flash = GameArt.sprite(field, "common", "spark", {
				Name = "Blast",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(center.X / C.Width, center.Y / C.Height),
				Size = UDim2.fromScale(0.02, 0.02),
				ImageColor3 = UI.Colors.Orange,
				ZIndex = 5,
			})
			flash:SetAttribute("IntendedOverlap", "blast flash over the bricks")
			local size = UDim2.fromScale(3 / layout.cols * 1.5, 3 * layout.brickH / C.Height * 1.8)
			GameFx.tween(flash, 0.35, { Size = size, ImageTransparency = 1 })
			GameArt.burst(
				field,
				center.X / C.Width * field.AbsoluteSize.X,
				center.Y / C.Height * field.AbsoluteSize.Y,
				{ "shardCoral", "shardSun", "puff" },
				10,
				18
			)
			task.delay(0.4, function()
				flash:Destroy()
			end)
			Sfx.play("Explosion", 0.5)
		end

		local paddles: { ImageLabel } = {}
		for i = 1, 2 do
			paddles[i] = GameArt.sprite(field, "balls", PADDLE_SPRITES[i], {
				Name = "Paddle" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(C.PaddleWidth / C.Width * 1.15, 4.5 / C.Height * 2.6),
				Position = UDim2.fromScale(if i == 1 then 0.25 else 0.75, C.PaddleY / C.Height),
				ImageColor3 = if i == you then UI.Colors.White else UI.Colors.White:Lerp(UI.Colors.Ink, 0.25),
				ZIndex = 5,
			})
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

		local function ballFrame(): ImageLabel
			return GameArt.sprite(field, "balls", "ballCream", {
				Name = "Ball",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(C.BallRadius * 2.6 / C.Width, C.BallRadius * 2.6 / C.Height),
				ZIndex = 4,
			})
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
				if not b.out and spawnTrail and not UI.reducedMotion() then
					-- A short fading trail behind each ball: TRAIL_DOTS puffs reused in turn (none with reduced motion)
					if not b.trail then
						b.trail = {}
						b.trailNext = 1
						for k = 1, TRAIL_DOTS do
							b.trail[k] = GameArt.sprite(field, "common", "puff", {
								Name = "Trail",
								AnchorPoint = Vector2.new(0.5, 0.5),
								Size = b.frame.Size,
								ImageTransparency = 1,
								ZIndex = 3,
							})
						end
					end
					local dot = b.trail[b.trailNext]
					b.trailNext = b.trailNext % TRAIL_DOTS + 1
					dot.Position = b.frame.Position
					dot.Size = b.frame.Size
					dot.ImageColor3 = if b.charged then UI.Colors.Accent else UI.Colors.White
					dot.ImageTransparency = 0.5
					GameFx.tween(dot, 0.25, { ImageTransparency = 1, Size = UDim2.new(0, 2, 0, 2) })
				end
				b.frame.ImageColor3 = if b.charged then UI.Colors.Orange else UI.Colors.White
			end

			shownWidth += (paddleWidth - shownWidth) * math.min(1, dt * 10)
			for i = 1, 2 do
				paddles[i].Size = UDim2.fromScale(shownWidth / C.Width * 1.15, 4.5 / C.Height * 2.6)
				paddles[i].Position = UDim2.fromScale(paddleX[i] / C.Width, C.PaddleY / C.Height)
			end
		end)

		-- (the intro card says it: keep the ball up together)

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
						local special = SPECIAL_SPRITE[v]
						if v ~= Sim.EMPTY then
							GameArt.setSprite(b, "balls", special or rowSprite(i))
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
							Text = GameCopy.brickBuddies.levelFormat:format(data.level),
							TextColor3 = UI.Colors.Accent,
							ZIndex = 8,
							MaxTextSize = 52,
							MinTextSize = 16,
							Parent = field,
						})
						banner.TextStrokeTransparency = 0
						banner.TextStrokeColor3 = UI.Colors.Ink
						banner:SetAttribute("IntendedOverlap", "level flash over the bricks")
						local pop = UI.make("UIScale", { Scale = 0.4, Parent = banner })
						GameFx.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						if not UI.reducedMotion() then
							local names = { "confettiPink", "confettiLime", "confettiCyan" }
							for k = 1, 16 do
								local bit = GameArt.sprite(field, "common", names[k % #names + 1], {
									Position = UDim2.fromScale((k - 0.5) / 16, -0.05),
									Size = UDim2.fromOffset(14, 14),
									Rotation = (k * 41) % 360,
									ZIndex = 7,
								})
								bit:SetAttribute("IntendedOverlap", "confetti over the play area")
								GameFx.tween(
									bit,
									1 + (k % 4) * 0.15,
									{ Position = UDim2.fromScale((k - 0.5) / 16, 1.05), Rotation = bit.Rotation + 200 },
									Enum.EasingStyle.Quad,
									Enum.EasingDirection.In
								)
								task.delay(1.7, function()
									bit:Destroy()
								end)
							end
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
