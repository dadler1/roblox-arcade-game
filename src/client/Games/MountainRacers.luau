--!nonstrict
-- Mountain Racers: a 3D chase view of your car inside the game window. The
-- car drives itself; steer with A/D or the arrow keys, a gamepad stick, or
-- the on-screen arrows on touch screens.
--
-- Your car runs here with Shared.Sim.Racer, and every steering change is
-- reported to the server as { tick, bits } with `upTo` (the tick you've
-- driven to). The server steps every car the same way and sends where
-- everyone is, which is drawn as see-through ghost cars.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RacerTrackGen)
local Sim = require(Shared.Sim.Racer)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.MountainRacers
local SLOPE = 0.12 -- the road drops this much per unit forward
local SEGMENT = 20
local SEND_EVERY = 0.1
local CAR_COLORS = {
	Color3.fromRGB(230, 60, 60),
	Color3.fromRGB(60, 130, 240),
	Color3.fromRGB(70, 200, 90),
	Color3.fromRGB(250, 200, 50),
}

-- The road bends on screen only; gameplay is straight along d.
local function centerX(d: number): number
	return 18 * math.sin(d / 220) + 8 * math.sin(d / 90)
end

local function world(d: number, x: number, up: number): Vector3
	return Vector3.new(centerX(d) + x, -d * SLOPE + up, -d)
end

local function forward(d: number): Vector3
	return (world(d + 5, 0, 0) - world(d, 0, 0)).Unit
end

local function ordinal(n: number): string
	return ({ "1st", "2nd", "3rd", "4th" })[n] or tostring(n)
end

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local count = #ctx.names

		-- A gradient sky behind the 3D view (the viewport itself is see-through)
		local sky = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = shell.body,
		}, { UI.corner(6), UI.stroke(Color3.fromRGB(255, 140, 40), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 16 / 10, Parent = sky })
		UI.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 130, 230)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(150, 200, 250)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 210, 170)),
			}),
			Parent = sky,
		})
		local view = UI.make("ViewportFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(150, 150, 160),
			LightColor = Color3.fromRGB(255, 245, 225),
			LightDirection = Vector3.new(-0.4, -1, -0.3),
			Active = true,
			Parent = sky,
		}, { UI.corner(6) })
		local worldModel = Instance.new("WorldModel")
		worldModel.Parent = view
		local camera = Instance.new("Camera")
		camera.FieldOfView = 70
		camera.Parent = view
		view.CurrentCamera = camera

		local function part(props: any): Part
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Material = Enum.Material.SmoothPlastic
			for k, v in props do
				(p :: any)[k] = v
			end
			p.Parent = props.Parent or worldModel
			return p
		end

		-- Track -------------------------------------------------------------------
		-- The same track the server builds from the same seed.
		local track = Gen.generate(ctx.seed or 1)
		local half = track.halfWidth
		local segment = 0
		for d = -40, track.length + 120, SEGMENT do
			local a, b = world(d, 0, 0), world(d + SEGMENT, 0, 0)
			local cf = CFrame.lookAt((a + b) / 2, b)
			local len = (b - a).Magnitude + 0.5
			part({ Size = Vector3.new(half * 2, 0.4, len), CFrame = cf * CFrame.new(0, -0.2, 0), Color = Color3.fromRGB(64, 64, 72) })
			if segment % 2 == 0 then
				part({ Size = Vector3.new(0.4, 0.42, len * 0.5), CFrame = cf * CFrame.new(0, -0.18, 0), Color = Color3.new(1, 1, 1) })
			end
			for _, side in { -1, 1 } do
				part({
					Size = Vector3.new(0.6, 1.2, len),
					CFrame = cf * CFrame.new(side * (half + 0.3), 0.6, 0),
					Color = if segment % 2 == 0 then Color3.fromRGB(230, 50, 50) else Color3.new(1, 1, 1),
				})
				part({
					Size = Vector3.new(60, 0.4, len),
					CFrame = cf * CFrame.new(side * (half + 30.6), -0.6, 0),
					Color = Color3.fromRGB(80, 130, 70),
					Material = Enum.Material.Grass,
				})
			end
			-- Pines on both sides
			if segment % 2 == 1 then
				for k, side in { -1, 1 } do
					local x = side * (half + 6 + ((segment * 7 + k * 5) % 14))
					local base = world(d, x, -0.4)
					part({ Size = Vector3.new(0.8, 2.5, 0.8), CFrame = CFrame.new(base + Vector3.new(0, 1.25, 0)), Color = Color3.fromRGB(100, 70, 40) })
					part({
						Shape = Enum.PartType.Ball,
						Size = Vector3.new(4, 6, 4),
						CFrame = CFrame.new(base + Vector3.new(0, 4.5, 0)),
						Color = Color3.fromRGB(40, 100, 55),
					})
				end
			end
			segment += 1
		end
		-- Rock walls on the far edges make the pass feel enclosed
		for d = 0, track.length + 100, 80 do
			for _, side in { -1, 1 } do
				part({
					Size = Vector3.new(10, 26, 84),
					CFrame = CFrame.lookAt(world(d, side * (half + 58), 10), world(d + 1, side * (half + 58), 10)),
					Color = Color3.fromRGB(110, 100, 95),
					Material = Enum.Material.Slate,
				})
			end
		end
		-- Obstacles
		for _, o in track.obstacles do
			local kind, d = o[1], o[2]
			local f = forward(d)
			if kind == "rock" then
				part({
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * o[4] * 2,
					CFrame = CFrame.new(world(d, o[3], o[4] * 0.6)),
					Color = Color3.fromRGB(92, 80, 74),
					Material = Enum.Material.Slate,
				})
			else
				local x0, x1 = o[3], o[4]
				local mid = world(d, (x0 + x1) / 2, 0)
				local cf = CFrame.lookAt(mid, mid + f)
				if kind == "log" then
					part({
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(x1 - x0, 1.8, 1.8),
						CFrame = cf * CFrame.new(0, 0.9, -1),
						Color = Color3.fromRGB(120, 80, 45),
						Material = Enum.Material.Wood,
					})
				elseif kind == "bump" then
					part({ Size = Vector3.new(x1 - x0, 0.5, 2.5), CFrame = cf * CFrame.new(0, 0.2, 0), Color = Color3.fromRGB(200, 170, 90) })
				elseif kind == "ramp" then
					local w = Instance.new("WedgePart")
					w.Anchored = true
					w.Size = Vector3.new(x1 - x0, 2.4, 7)
					w.CFrame = cf * CFrame.new(0, 1.2, 3.5) * CFrame.Angles(0, math.pi, 0)
					w.Color = Color3.fromRGB(240, 140, 40)
					w.Parent = worldModel
				elseif kind == "boost" then
					local len = o[5]
					local m = world(d + len / 2, (x0 + x1) / 2, 0)
					part({
						Size = Vector3.new(x1 - x0, 0.45, len),
						CFrame = CFrame.lookAt(m, m + forward(d + len / 2)) * CFrame.new(0, -0.15, 0),
						Color = Color3.fromRGB(60, 230, 255),
						Material = Enum.Material.Neon,
					})
				end
			end
		end
		-- Finish arch with a checkered line
		do
			local d = track.length
			local cf = CFrame.lookAt(world(d, 0, 0), world(d, 0, 0) + forward(d))
			for k = 0, 11 do
				part({
					Size = Vector3.new(half * 2 / 12, 0.45, 2),
					CFrame = cf * CFrame.new(-half + (k + 0.5) * half * 2 / 12, -0.15, 0),
					Color = if k % 2 == 0 then Color3.new(1, 1, 1) else Color3.new(0.1, 0.1, 0.1),
				})
			end
			for _, side in { -1, 1 } do
				part({ Size = Vector3.new(1, 10, 1), CFrame = cf * CFrame.new(side * (half + 1), 5, 0), Color = Color3.fromRGB(240, 240, 240) })
			end
			part({ Size = Vector3.new(half * 2 + 3, 2.4, 0.6), CFrame = cf * CFrame.new(0, 10, 0), Color = Color3.fromRGB(230, 50, 50) })
		end

		-- Cars ----------------------------------------------------------------------
		local function makeCar(color: Color3, ghost: boolean): Model
			local m = Instance.new("Model")
			local body = part({ Size = Vector3.new(2.4, 1, 4), Color = color, Parent = m })
			m.PrimaryPart = body
			part({ Size = Vector3.new(2, 0.8, 2), CFrame = CFrame.new(0, 0.9, 0.3), Color = color:Lerp(Color3.new(0, 0, 0), 0.35), Parent = m })
			for _, w in { { -1.25, 1.3 }, { 1.25, 1.3 }, { -1.25, -1.3 }, { 1.25, -1.3 } } do
				part({
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.5, 1.1, 1.1),
					CFrame = CFrame.new(w[1], -0.3, w[2]),
					Color = Color3.fromRGB(25, 25, 25),
					Parent = m,
				})
			end
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					p.Transparency = if ghost then 0.45 else 0
				end
			end
			m.Parent = worldModel
			return m
		end
		local cars: { Model } = {}
		for i = 1, count do
			cars[i] = makeCar(CAR_COLORS[(i - 1) % #CAR_COLORS + 1], i ~= you)
		end

		-- Airborne just after a ramp is a big jump; anywhere else it's a bump.
		local ramps = {}
		for _, o in track.obstacles do
			if o[1] == "ramp" then
				table.insert(ramps, o[2])
			end
		end
		local function jumpHeight(d: number): number
			for _, rd in ramps do
				if d >= rd and d <= rd + 80 then
					return 5
				end
			end
			return 1
		end

		local function placeCar(m: Model, d: number, x: number, steer: number, crashed: boolean, air: number?, tick: number)
			local hop = if air then math.sin(air * math.pi) * jumpHeight(d) else 0
			local p = world(d, x, 0.85 + hop)
			local f = forward(d)
			local cf = CFrame.lookAt(p, p + f) * CFrame.Angles(0, -steer * 0.3, 0)
			if crashed then
				cf *= CFrame.Angles(0, tick * 0.35, 0)
			end
			m:PivotTo(cf)
		end

		-- HUD -----------------------------------------------------------------------
		local function hud(props: any): TextLabel
			props.TextStrokeTransparency = 0
			props.ZIndex = 5
			props.Parent = view
			return UI.label(props)
		end
		local center =
			hud({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35), Size = UDim2.fromScale(0.6, 0.18), Text = "", MaxTextSize = 56 })
		local placeLabel = hud({
			Position = UDim2.fromScale(0.03, 0.03),
			Size = UDim2.fromScale(0.3, 0.1),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 36,
		})
		local speedLabel = hud({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.97, 0.03),
			Size = UDim2.fromScale(0.3, 0.1),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Right,
			MaxTextSize = 30,
		})
		-- A speed bar under the readout; it turns cyan while boosting
		local gauge = UI.make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.97, 0.13),
			Size = UDim2.fromScale(0.22, 0.025),
			BackgroundColor3 = Color3.fromRGB(20, 20, 30),
			BackgroundTransparency = 0.3,
			ZIndex = 5,
			Parent = view,
		}, { UI.corner(999) })
		local gaugeFill = UI.make("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Color3.fromRGB(255, 170, 60),
			ZIndex = 6,
			Parent = gauge,
		}, { UI.corner(999) })
		local boostLabel = hud({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.97, 0.17),
			Size = UDim2.fromScale(0.3, 0.07),
			Text = "BOOST!",
			TextColor3 = Color3.fromRGB(60, 230, 255),
			TextXAlignment = Enum.TextXAlignment.Right,
			Visible = false,
		})
		local bar = UI.make("Frame", {
			Position = UDim2.fromScale(0.1, 0.93),
			Size = UDim2.fromScale(0.8, 0.02),
			BackgroundColor3 = Color3.fromRGB(20, 20, 30),
			BackgroundTransparency = 0.3,
			ZIndex = 5,
			Parent = view,
		}, { UI.corner(6) })
		local dots: { Frame } = {}
		for i = 1, count do
			local dot = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(if i == you then 16 else 12, if i == you then 16 else 12),
				BackgroundColor3 = CAR_COLORS[(i - 1) % #CAR_COLORS + 1],
				ZIndex = if i == you then 7 else 6,
				Parent = bar,
			}, { UI.corner(999), UI.stroke(Color3.new(1, 1, 1), if i == you then 2 else 1) })
			dots[i] = dot
		end

		-- Race state ----------------------------------------------------------------
		local car: Sim.Car? = nil
		local startAt = math.huge
		local ghosts: { { d: number, x: number, td: number, tx: number, crashed: boolean, air: number?, done: boolean, out: boolean } } = {}
		local keys = { left = 0, right = 0 }
		local stick = 0
		local lastBits = -1
		local pending: { { number } } = {}
		local sendAcc = 0
		local finishedSent = false

		local function bits(): number
			local b = 0
			if keys.left > 0 or stick < -0.3 then
				b += Sim.LEFT
			end
			if keys.right > 0 or stick > 0.3 then
				b += Sim.RIGHT
			end
			return b
		end

		-- Speed lines streak in from the edges while boosting
		local speedLines: { Frame } = {}
		for k = 1, 10 do
			speedLines[k] = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(0.12, 0.006),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.3,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 4,
				Parent = view,
			})
		end

		local function confetti()
			local colours = { Color3.fromRGB(255, 196, 64), Color3.fromRGB(90, 200, 120), Color3.fromRGB(255, 70, 200), Color3.fromRGB(60, 230, 255) }
			for k = 1, 24 do
				local bit = UI.make("Frame", {
					Position = UDim2.fromScale((k - 0.5) / 24, -0.05),
					Size = UDim2.fromOffset(8, 12),
					Rotation = (k * 37) % 90,
					BackgroundColor3 = colours[k % #colours + 1],
					ZIndex = 7,
					Parent = view,
				})
				TweenService:Create(bit, TweenInfo.new(1.2 + (k % 4) * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromScale((k - 0.5) / 24 + ((k % 3) - 1) * 0.04, 1.05),
					Rotation = bit.Rotation + 220,
				}):Play()
				task.delay(2.2, function()
					bit:Destroy()
				end)
			end
		end

		local function onEvent(e: any)
			if e.kind == "crash" then
				Sfx.play("Explosion", 0.4, 1.4)
				center.Text = "CRASH!"
				center.TextColor3 = Color3.fromRGB(255, 110, 90)
			elseif e.kind == "recover" then
				center.Text = ""
			elseif e.kind == "boost" then
				Sfx.play("LevelUp", 0.5, 1.2)
			elseif e.kind == "bump" then
				Sfx.play("WallBounce", 0.5, 0.6)
			elseif e.kind == "jump" then
				Sfx.play("LevelUp", 0.5, 0.8)
			elseif e.kind == "finish" then
				Sfx.play("Collect", 0.7)
				confetti()
				center.Text = "FINISH!"
				center.TextColor3 = Color3.fromRGB(120, 255, 160)
			end
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local c = car
			if not c then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				center.Text = if t > -3 then tostring(math.ceil(-t)) else "Get ready…"
				center.TextColor3 = Color3.new(1, 1, 1)
				shell:setStatus("Get ready…")
			else
				if c.tick == 0 then
					center.Text = "GO!"
					Sfx.play("Point", 0.7)
					task.delay(0.8, function()
						if center.Text == "GO!" then
							center.Text = ""
						end
					end)
				end
				local target = math.min(math.floor(t * C.TickRate), Sim.LimitTicks)
				while c.tick < target and not c.finishedAt do
					local b = bits()
					if b ~= lastBits then
						lastBits = b
						table.insert(pending, { c.tick + 1, b })
					end
					for _, e in Sim.step(c, b) do
						onEvent(e)
					end
				end
				sendAcc += dt
				if sendAcc >= SEND_EVERY and not finishedSent then
					sendAcc = 0
					ctx.send({ inputs = pending, upTo = c.tick })
					pending = {}
					finishedSent = c.finishedAt ~= nil
				end
				local raceTime = (c.finishedAt or c.tick) / C.TickRate
				shell:setStatus(("Time %.1fs"):format(raceTime))
			end

			-- Your car, the ghosts and the camera
			local steer = c.vx / C.SteerSpeed
			placeCar(cars[you], c.d, c.x, steer, Sim.crashed(c), Sim.airPhase(c), c.tick)
			local place = 1
			for i, g in ghosts do
				if i ~= you then
					local a = math.clamp(dt * 10, 0, 1)
					g.d += (g.td - g.d) * a
					g.x += (g.tx - g.x) * a
					cars[i].Parent = if g.out then nil else worldModel
					placeCar(cars[i], g.d, g.x, 0, g.crashed, g.air, c.tick)
					if not g.out and (g.done and not c.finishedAt or (not g.done and not c.finishedAt and g.td > c.d)) then
						place += 1
					end
				end
			end
			for i, dot in dots do
				local d = if i == you then c.d else (ghosts[i] and ghosts[i].d or 0)
				dot.Position = UDim2.fromScale(math.clamp(d / track.length, 0, 1), 0.5)
			end
			if count > 1 then
				placeLabel.Text = ("%s / %d"):format(ordinal(place), count)
			else
				placeLabel.Text = "Practice"
			end
			speedLabel.Text = ("%d mph"):format(math.floor(c.speed * 1.2))
			gaugeFill.Size = UDim2.fromScale(math.clamp(c.speed / (C.MaxSpeed * C.BoostMultiplier), 0, 1), 1)
			gaugeFill.BackgroundColor3 = if Sim.boosting(c) then Color3.fromRGB(60, 230, 255) else Color3.fromRGB(255, 170, 60)
			boostLabel.Visible = Sim.boosting(c)
			local boosting = Sim.boosting(c)
			for k, line in speedLines do
				line.Visible = boosting
				if boosting then
					local a = k / #speedLines * math.pi * 2
					local r = 0.32 + ((os.clock() * 2.5 + k * 0.37) % 1) * 0.3
					line.Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.55 + math.sin(a) * r * 0.8)
					line.Rotation = math.deg(a)
				end
			end

			local p = world(c.d, c.x, 0.8)
			local f = forward(c.d + 6)
			camera.CFrame = CFrame.lookAt(p - f * 13 + Vector3.new(0, 6, 0), p + f * 18 + Vector3.new(0, 1, 0))
		end)

		-- Input -------------------------------------------------------------------
		local KEYS = {
			[Enum.KeyCode.A] = "left",
			[Enum.KeyCode.Left] = "left",
			[Enum.KeyCode.D] = "right",
			[Enum.KeyCode.Right] = "right",
		}
		local keyDown: { [Enum.KeyCode]: boolean } = {}
		ContextActionService:BindActionAtPriority("RacerKeys", function(_, inputState, input)
			local name = KEYS[input.KeyCode]
			local down = inputState == Enum.UserInputState.Begin
			if name and inputState ~= Enum.UserInputState.Change and down ~= (keyDown[input.KeyCode] == true) then
				keyDown[input.KeyCode] = down
				keys[name] = math.max(0, keys[name] + (if down then 1 else -1))
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right)
		local c1 = UserInputService.InputChanged:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				stick = input.Position.X
			end
		end)
		local touches: { [InputObject]: string } = {}
		local c2 = UserInputService.InputEnded:Connect(function(input)
			local name = touches[input]
			if name then
				touches[input] = nil
				keys[name] = math.max(0, keys[name] - 1)
			end
		end)
		if UserInputService.TouchEnabled then
			for _, b in { { "◀", "left", 0.1 }, { "▶", "right", 0.9 } } do
				local button = UI.make("TextButton", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(b[3], 0.72),
					Size = UDim2.fromScale(0.16, 0.26),
					Text = b[1],
					TextScaled = true,
					Font = UI.Font,
					TextColor3 = Color3.new(1, 1, 1),
					BackgroundColor3 = Color3.fromRGB(30, 30, 40),
					BackgroundTransparency = 0.35,
					AutoButtonColor = false,
					ZIndex = 8,
					Parent = view,
				}, { UI.corner(999), UI.stroke(Color3.fromRGB(255, 140, 40), 3) })
				button.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Touch then
						touches[input] = b[2]
						keys[b[2]] += 1
					end
				end)
			end
		end

		shell:setFooter(if count > 1 then "Steer: A/D or arrows. First to the finish wins!" else "Practice run. Steer: A/D or arrows.")
		shell:setStatus("Get ready…")

		return {
			onState = function(data: any)
				if data.startAt and not car then
					car = Sim.new(track)
					if data.checksum and data.checksum ~= Gen.checksum(track) then
						warn("[MountainRacers] track differs from the server's", data.checksum, Gen.checksum(track))
					end
					startAt = data.startAt
				end
			end,
			onFrame = function(frame: any)
				if type(frame) ~= "table" or type(frame.cars) ~= "table" then
					return
				end
				for i, info in frame.cars do
					local g = ghosts[i]
					if not g then
						g = { d = info[1], x = info[2], td = info[1], tx = info[2], crashed = false, air = nil, done = false, out = false }
						ghosts[i] = g
					end
					g.td, g.tx, g.crashed, g.air, g.done, g.out = info[1], info[2], info[3], info[4], info[6], info[7]
				end
			end,
			destroy = function()
				conn:Disconnect()
				c1:Disconnect()
				c2:Disconnect()
				ContextActionService:UnbindAction("RacerKeys")
			end,
		}
	end,
}
