--!nonstrict
-- Basket Toss: a side-on court. Aim with the mouse or a finger (or W/S),
-- hold to charge the power meter (it rises and falls), release to shoot.
-- Space charges too.
--
-- The round runs here with Shared.Sim.BasketToss, so shots fly at once.
-- Each shot is reported to the server as { time, angle, power }; the server
-- replays them to decide the score it pays for.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BasketToss)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.BasketToss
local W, H = C.CourtWidth, C.CourtHeight
local AIM_KEY_SPEED = 45 -- degrees per second while W/S or arrows are held

local BALL = Color3.fromRGB(240, 120, 40)
local RIM = Color3.fromRGB(255, 90, 30)
local FIRE = Color3.fromRGB(255, 150, 40)

local function ux(x: number): number
	return x / W
end

local function uy(y: number): number
	return 1 - y / H
end

-- Places `f` (AnchorPoint 0, 0) to cover x0..x1, y0..y1 in court units.
local function rect(f: GuiObject, x0: number, x1: number, y0: number, y1: number)
	f.Position = UDim2.fromScale(ux(math.min(x0, x1)), uy(math.max(y0, y1)))
	f.Size = UDim2.fromScale(math.abs(x1 - x0) / W, math.abs(y1 - y0) / H)
end

return {
	mount = function(shell: any, ctx: any)
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ClipsDescendants = true,
			Active = true,
			Parent = shell.body,
		}, { UI.corner(6), UI.stroke(RIM, 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = W / H, Parent = field })
		UI.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(70, 52, 140), Color3.fromRGB(28, 20, 60)),
			Parent = field,
		})

		local function box(color: Color3, z: number?, radius: number?): Frame
			local f = UI.make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 2, Parent = field })
			if radius then
				UI.corner(radius).Parent = f
			end
			return f
		end

		-- A thin bar from (x0, y0) to (x1, y1) in court units.
		local function line(f: Frame, x0: number, y0: number, x1: number, y1: number, thick: number)
			local dx, dy = x1 - x0, y1 - y0
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(ux((x0 + x1) / 2), uy((y0 + y1) / 2))
			f.Size = UDim2.fromScale(math.sqrt(dx * dx + dy * dy) / W, thick / H)
			f.Rotation = -math.deg(math.atan2(dy, dx))
		end

		-- Arena: a spotlight on the hoop side and a crowd in the stands
		local spotlight = box(Color3.fromRGB(255, 230, 170), 1, 999)
		spotlight.BackgroundTransparency = 0.88
		rect(spotlight, C.HoopX - 30, C.HoopX + 22, -10, C.CourtHeight + 6)
		for k = 0, 24 do
			local cx = 2 + k * 4.1
			local cy = 9 + (k * 7) % 3
			local fan = box(Color3.fromRGB(46, 34, 96), 1, 999)
			rect(fan, cx - 1.5, cx + 1.5, cy, cy + 3)
			local torso = box(Color3.fromRGB(46, 34, 96), 1, 6)
			rect(torso, cx - 1.9, cx + 1.9, 2, cy + 0.4)
		end
		local stands = box(Color3.fromRGB(36, 26, 76), 1)
		rect(stands, 0, W, 2, 7)
		-- Court floor: wood with a painted three-point mark
		local floor = box(Color3.fromRGB(196, 132, 74), 2)
		rect(floor, 0, W, 0, 2.2)
		local floorEdge = box(Color3.fromRGB(240, 190, 120), 3)
		rect(floorEdge, 0, W, 2, 2.3)
		local three = box(Color3.new(1, 1, 1), 3)
		three.BackgroundTransparency = 0.2
		rect(three, C.HoopX - C.FarDistance - 0.25, C.HoopX - C.FarDistance + 0.25, 0, 2.2)
		local threeLabel = UI.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(ux(C.HoopX - C.FarDistance), uy(2.6)),
			Size = UDim2.fromScale(0.08, 0.05),
			Text = "3 PT",
			TextColor3 = Color3.new(1, 1, 1),
			TextTransparency = 0.3,
			ZIndex = 3,
			Parent = field,
		})
		threeLabel.TextStrokeTransparency = 0.6
		-- Hoop parts, moved every frame
		local post = box(Color3.fromRGB(90, 92, 110), 2, 2)
		local board = box(Color3.fromRGB(245, 248, 255), 3, 2)
		UI.stroke(Color3.fromRGB(40, 40, 60), 2).Parent = board
		local square = box(RIM, 4)
		square.BackgroundTransparency = 1
		UI.stroke(RIM, 2).Parent = square
		local netLines: { Frame } = {}
		for _ = 1, 7 do
			local f = box(Color3.new(1, 1, 1), 5)
			f.BackgroundTransparency = 0.15
			table.insert(netLines, f)
		end
		local rim = box(RIM, 6, 4)
		UI.stroke(Color3.fromRGB(150, 50, 10), 1.5).Parent = rim
		-- Shooter on an optional step: legs, jersey, head, and arms up to the ball
		local step = box(Color3.fromRGB(120, 92, 170), 2, 3)
		local legL = box(Color3.fromRGB(40, 40, 60), 4, 3)
		local legR = box(Color3.fromRGB(40, 40, 60), 4, 3)
		local body = box(Color3.fromRGB(60, 140, 230), 4, 4)
		local number = UI.label({ Size = UDim2.fromScale(1, 1), Text = "7", TextColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = body })
		number.TextStrokeTransparency = 1
		local head = box(Color3.fromRGB(250, 205, 160), 4, 999)
		local armL = box(Color3.fromRGB(250, 205, 160), 4, 4)
		local armR = box(Color3.fromRGB(250, 205, 160), 4, 4)
		-- Ball, aim dots and power meter
		local ballShadow = box(Color3.new(0, 0, 0), 3, 999)
		ballShadow.BackgroundTransparency = 0.6
		local trailClock = 0
		local ball = box(BALL, 7, 999)
		UI.stroke(Color3.fromRGB(90, 40, 10), 2).Parent = ball
		local seam = box(Color3.fromRGB(90, 40, 10), 8)
		seam.Parent = ball
		seam.AnchorPoint = Vector2.new(0.5, 0.5)
		seam.Position = UDim2.fromScale(0.5, 0.5)
		seam.Size = UDim2.fromScale(1, 0.12)
		local aimDots: { Frame } = {}
		for k = 1, 5 do
			local d = box(Color3.new(1, 1, 1), 6, 999)
			d.BackgroundTransparency = 0.1 + k * 0.12
			table.insert(aimDots, d)
		end
		local meterBack = box(Color3.fromRGB(20, 16, 40), 5, 6)
		UI.stroke(Color3.new(1, 1, 1), 2).Parent = meterBack
		rect(meterBack, 1.5, 5, 10, 50)
		local meterFill = box(Color3.new(1, 1, 1), 6, 6)
		meterFill.AnchorPoint = Vector2.new(0, 1)
		UI.make("UIGradient", {
			Rotation = -90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 230, 120)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 220, 60)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 60)),
			}),
			Parent = meterFill,
		})
		local meterLabel = UI.label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(ux(1.2), uy(51)),
			Size = UDim2.fromScale(0.09, 0.05),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "POWER",
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 6,
			Parent = field,
		})
		meterLabel.TextStrokeTransparency = 0.4

		local function label(props: any): TextLabel
			props.ZIndex = props.ZIndex or 8
			props.Parent = props.Parent or field
			props.TextStrokeTransparency = 0
			return UI.label(props)
		end
		local windLabel = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.fromScale(0.4, 0.07), Text = "" })
		-- Arena scoreboard: score and clock, turning red for the last 10 seconds
		local scoreboard = label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.03),
			Size = UDim2.fromScale(0.3, 0.1),
			Text = "",
			BackgroundTransparency = 0.1,
			BackgroundColor3 = Color3.fromRGB(20, 16, 36),
			MaxTextSize = 30,
		})
		UI.corner(999).Parent = scoreboard
		local boardStroke = UI.stroke(UI.Colors.Accent, 2)
		boardStroke.Parent = scoreboard
		local lastTick = -1
		local fireLabel = label({
			Position = UDim2.fromScale(0.07, 0.03),
			Size = UDim2.fromScale(0.3, 0.08),
			Text = "ON FIRE ×2",
			TextColor3 = FIRE,
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = false,
		})
		local center = label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.4),
			Size = UDim2.fromScale(0.7, 0.18),
			Text = "",
			MaxTextSize = 48,
		})

		local function popup(text: string, color: Color3, x: number, y: number)
			local l = label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(ux(x), uy(y)),
				Size = UDim2.fromScale(0.3, 0.1),
				Text = text,
				TextColor3 = color,
				ZIndex = 9,
				MaxTextSize = 36,
			})
			TweenService:Create(l, TweenInfo.new(0.9), { Position = UDim2.fromScale(ux(x), uy(y + 8)), TextTransparency = 1, TextStrokeTransparency = 1 })
				:Play()
			task.delay(1, function()
				l:Destroy()
			end)
		end

		local function burst(x: number, y: number, color: Color3)
			for k = 1, 10 do
				local d = box(if k % 2 == 0 then color else Color3.new(1, 1, 1), 9, 999)
				rect(d, x - 0.5, x + 0.5, y - 0.5, y + 0.5)
				local a = k / 10 * math.pi * 2
				TweenService:Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromScale(ux(x + math.cos(a) * 7), uy(y + math.sin(a) * 7)),
					BackgroundTransparency = 1,
				}):Play()
				task.delay(0.65, function()
					d:Destroy()
				end)
			end
		end

		local banners = {} -- stage starts already announced
		local function flash(text: string, color: Color3?)
			center.Text = text
			center.TextColor3 = color or Color3.new(1, 1, 1)
			center.TextTransparency = 0
			center.TextStrokeTransparency = 0
			task.delay(1.4, function()
				if center.Text == text then
					TweenService:Create(center, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				end
			end)
		end

		-- Round state ---------------------------------------------------------
		local round: Sim.Game? = nil
		local startAt = math.huge
		local aim = 50
		local aimDir = 0
		local pressed = false
		local chargeFrom: number? = nil -- os.clock() when the meter started
		local current: Sim.Shot? = nil -- ball in the air
		local resolved = true
		local shownScore = 0
		local shownFire = false
		local doneSent = false

		local function roundTime(): number
			return workspace:GetServerTimeNow() - startAt
		end

		local function ready(t: number): boolean
			local g = round
			return g ~= nil and t >= 0 and t <= C.RoundSeconds and t >= g.readyAt
		end

		local function spot(): Sim.Spot?
			local g = round
			return if g then g.spots[g.spot] else nil
		end

		local function ballScreen(): Vector2
			local s = spot()
			if not s then
				return Vector2.zero
			end
			return field.AbsolutePosition + Vector2.new(ux(s.x) * field.AbsoluteSize.X, uy(s.y) * field.AbsoluteSize.Y)
		end

		local function aimAt(pos: Vector3)
			local from = ballScreen()
			local dx, dy = pos.X - from.X, from.Y - pos.Y
			local a = if dx <= 1 then C.MaxAngle else math.deg(math.atan2(dy, dx))
			aim = math.clamp(a, C.MinAngle, C.MaxAngle)
		end

		local function release()
			pressed = false
			local from = chargeFrom
			chargeFrom = nil
			local g = round
			if not from or not g then
				return
			end
			local t = roundTime()
			if not ready(t) then
				return
			end
			local power = Sim.meter(os.clock() - from)
			local shot = Sim.shoot(g, t, aim, power)
			if shot then
				ctx.send({ shot = { t, shot.angle, shot.power } })
				current = shot
				resolved = false
				Sfx.play("PaddleHit", 0.5, 0.7)
			end
		end

		-- Shows what a shot did once the ball has finished its flight.
		local function resolve(shot: Sim.Shot)
			resolved = true
			if shot.made then
				shownScore += shot.points
				local hx = Sim.hoopX(shot.madeAt :: number)
				popup(("+%d"):format(shot.points), if shot.points > C.FarPoints then FIRE else Color3.new(1, 1, 1), hx, C.RimY + 6)
				if not shot.touched then
					popup("Swish!", Color3.fromRGB(120, 220, 255), hx, C.RimY + 12)
				end
				Sfx.play("Collect", 0.6, if shot.touched then 1 else 1.25)
				burst(hx, C.RimY - 2, if shot.fire then FIRE else Color3.fromRGB(120, 220, 255))
				if shot.fire and not shownFire then
					flash("ON FIRE!", FIRE)
					Sfx.play("LevelUp", 0.6)
				end
			end
			shownFire = shot.fire
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local g = round
			if not g then
				return
			end
			local t = roundTime()

			-- Countdown, stage announcements and the end of the round
			if t < 0 then
				center.Text = if t > -3 then tostring(math.ceil(-t)) else "Get ready…"
				center.TextTransparency = 0
				center.TextStrokeTransparency = 0
				shell:setStatus("Get ready…")
			else
				if not banners[1] then
					banners[1] = true
					flash("Shoot!")
				end
				for i = 2, #C.Stages do
					if not banners[i] and t >= C.Stages[i][1] then
						banners[i] = true
						flash(if C.Stages[i][4] > 0 then "Faster hoop, and wind!" else "The hoop is moving!", Color3.fromRGB(255, 220, 120))
					end
				end
				local left = math.max(0, C.RoundSeconds - t)
				shell:setStatus(("Score %d  ·  %ds"):format(shownScore, math.ceil(left)))
				local secs = math.ceil(left)
				local urgent = secs <= 10 and left > 0
				scoreboard.Text = ("%d  ·  0:%02d"):format(shownScore, secs)
				scoreboard.TextColor3 = if urgent then Color3.fromRGB(255, 110, 100) else Color3.new(1, 1, 1)
				boardStroke.Color = if urgent then Color3.fromRGB(255, 80, 70) else UI.Colors.Accent
				if urgent and secs <= 5 and secs ~= lastTick then
					lastTick = secs
					Sfx.play("WallBounce", 0.4, 1.4)
				end
			end
			local shot = current
			if shot and not resolved then
				local due = if shot.made then shot.madeAt :: number else shot.endTime
				if t >= due then
					resolve(shot)
				end
			end
			if t > C.RoundSeconds and (not shot or t >= shot.endTime) and not doneSent then
				doneSent = true
				flash("Time's up!")
				ctx.send({ done = true })
			end

			-- Hoop
			local hx = Sim.hoopX(math.max(t, 0))
			local bx = hx + C.RimRadius + C.BackboardGap
			rect(board, bx, bx + 1, C.RimY - C.BackboardBelow, C.RimY + C.BackboardAbove)
			rect(square, bx - 0.4, bx + 0.6, C.RimY + 1, C.RimY + 6)
			rect(post, bx + 1, bx + 2.2, 0, C.RimY + C.BackboardAbove - 2)
			rect(rim, hx - C.RimRadius, hx + C.RimRadius, C.RimY - 0.4, C.RimY + 0.4)
			-- Net: strings taper from the rim to a narrower bottom, plus two rings
			local top0, top1 = hx - C.RimRadius + 0.4, hx + C.RimRadius - 0.4
			local bot0, bot1 = hx - C.RimRadius * 0.55, hx + C.RimRadius * 0.55
			local netBottom = C.RimY - 6
			for k = 1, 5 do
				local a = (k - 1) / 4
				line(netLines[k], top0 + (top1 - top0) * a, C.RimY - 0.3, bot0 + (bot1 - bot0) * a, netBottom, 0.25)
			end
			line(netLines[6], hx - C.RimRadius * 0.78, C.RimY - 3, hx + C.RimRadius * 0.78, C.RimY - 3, 0.25)
			line(netLines[7], bot0, netBottom, bot1, netBottom, 0.3)

			-- Shooter and ball
			local s = g.spots[g.spot]
			local stepTop = math.max(0, s.y - 6)
			step.Visible = stepTop > 0.3
			rect(step, s.x - 4, s.x + 4, 0, stepTop)
			rect(legL, s.x - 1.1, s.x - 0.2, stepTop, stepTop + 1.6)
			rect(legR, s.x + 0.2, s.x + 1.1, stepTop, stepTop + 1.6)
			rect(body, s.x - 1.4, s.x + 1.4, stepTop + 1.4, stepTop + 3.6)
			rect(head, s.x - 1.1, s.x + 1.1, stepTop + 3.5, stepTop + 5.4)
			local x, y = s.x, s.y
			local holding = not (shot and t < shot.endTime)
			armL.Visible, armR.Visible = holding, holding
			if holding then
				line(armL, s.x - 1.2, stepTop + 3.3, s.x - 0.9, s.y - 0.8, 0.6)
				line(armR, s.x + 1.2, stepTop + 3.3, s.x + 0.9, s.y - 0.8, 0.6)
			end
			if shot and t < shot.endTime then
				local i = math.clamp(math.floor((t - shot.t) / Sim.DT) + 1, 1, #shot.xs)
				x, y = shot.xs[i], shot.ys[i]
			end
			rect(ball, x - C.BallRadius, x + C.BallRadius, y - C.BallRadius, y + C.BallRadius)
			-- A shadow on the court that shrinks as the ball rises
			local lift = math.clamp(1 - (y - 2) / 40, 0.3, 1)
			ballShadow.Visible = y > 2.5
			rect(ballShadow, x - 2 * lift, x + 2 * lift, 1.6, 2.4)
			if shot and t < shot.endTime then
				trailClock += dt
				if trailClock >= 0.035 then
					trailClock = 0
					local dot = box(Color3.fromRGB(255, 180, 90), 6, 999)
					dot.BackgroundTransparency = 0.45
					rect(dot, x - C.BallRadius * 0.7, x + C.BallRadius * 0.7, y - C.BallRadius * 0.7, y + C.BallRadius * 0.7)
					TweenService:Create(dot, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
					task.delay(0.26, function()
						dot:Destroy()
					end)
				end
			end

			-- Aim arrow, power meter, wind and fire
			if aimDir ~= 0 then
				aim = math.clamp(aim + aimDir * AIM_KEY_SPEED * dt, C.MinAngle, C.MaxAngle)
			end
			local canShoot = ready(t)
			if pressed and canShoot and not chargeFrom then
				chargeFrom = os.clock()
			end
			local a = math.rad(aim)
			for k, d in aimDots do
				d.Visible = canShoot
				local r = 3 + k * 2.2
				local size = 1.1 - k * 0.12
				rect(d, s.x + math.cos(a) * r - size / 2, s.x + math.cos(a) * r + size / 2, s.y + math.sin(a) * r - size / 2, s.y + math.sin(a) * r + size / 2)
			end
			local power = if chargeFrom then Sim.meter(os.clock() - chargeFrom) else 0
			meterFill.Position = UDim2.fromScale(ux(1.5), uy(10))
			meterFill.Size = UDim2.fromScale(3.5 / W, power * 40 / H)
			meterBack.BackgroundColor3 = if chargeFrom then Color3.fromRGB(30, 24, 60) else Color3.fromRGB(20, 16, 40)
			local wind = Sim.windAt(s, math.max(t, 0))
			if math.abs(wind) < 0.5 then
				windLabel.Text = ""
			else
				local arrows = string.rep(if wind > 0 then "→" else "←", math.clamp(math.ceil(math.abs(wind) / 3), 1, 3))
				windLabel.Text = "Wind " .. arrows
			end
			fireLabel.Visible = shownFire
		end)

		-- Input -----------------------------------------------------------------
		local isPress = function(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		local c1 = field.InputBegan:Connect(function(input)
			if isPress(input) then
				aimAt(input.Position)
				pressed = true
				chargeFrom = nil
			end
		end)
		local c2 = UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or (pressed and input.UserInputType == Enum.UserInputType.Touch) then
				local p, a, b = input.Position, field.AbsolutePosition, field.AbsolutePosition + field.AbsoluteSize
				if pressed or (p.X >= a.X and p.X <= b.X and p.Y >= a.Y and p.Y <= b.Y) then
					aimAt(p)
				end
			end
		end)
		local c3 = UserInputService.InputEnded:Connect(function(input)
			if pressed and isPress(input) then
				release()
			end
		end)
		local aimKeys = { [Enum.KeyCode.W] = 1, [Enum.KeyCode.Up] = 1, [Enum.KeyCode.S] = -1, [Enum.KeyCode.Down] = -1 }
		local heldAim: { [Enum.KeyCode]: boolean } = {}
		ContextActionService:BindActionAtPriority("BasketTossKeys", function(_, state, input)
			local down = state == Enum.UserInputState.Begin
			if input.KeyCode == Enum.KeyCode.Space then
				if down then
					pressed = true
					chargeFrom = nil
				elseif state == Enum.UserInputState.End and pressed then
					release()
				end
			elseif aimKeys[input.KeyCode] then
				heldAim[input.KeyCode] = down
				aimDir = 0
				for k, held in heldAim do
					if held then
						aimDir += aimKeys[k]
					end
				end
				aimDir = math.clamp(aimDir, -1, 1)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space, Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.Up, Enum.KeyCode.Down)

		shell:setFooter("Aim, hold to charge, let go to shoot. Far spots score 3.")
		shell:setStatus("Get ready…")

		return {
			onState = function(data: any)
				if data.seed and not round then
					round = Sim.newGame(data.seed)
					startAt = data.startAt
				end
			end,
			destroy = function()
				conn:Disconnect()
				c1:Disconnect()
				c2:Disconnect()
				c3:Disconnect()
				ContextActionService:UnbindAction("BasketTossKeys")
			end,
		}
	end,
}
