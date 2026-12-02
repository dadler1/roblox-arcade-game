--!nonstrict
-- Basket Toss on the retro arcade shell (card arcade-replay-2d, R-0033, R-0024): a side-on court seen through the hoop machine's cage.
-- Aim with the mouse or a finger (or W/S), hold to charge the power meter (it rises and falls), release to shoot. Space charges too.
-- The field is the lit court: night sky, a crowd on the horizon, the wood floor, the backboard and the hoop; the stage round it is the
-- cage net and the floor line (shell/ArcadeStage), the horizon lined up with the field's.
--
-- The round runs here with Shared.Sim.BasketToss, so shots fly at once.
-- Each shot is reported to the server as { time, angle, power }; the server
-- replays them to decide the score it pays for. PRESENTATION ONLY: the shots, the sends and when they happen are the replay contract
-- (tests/specs/replaycontract.spec); every juice call reads the result of a shot after it flew and never feeds the sim.
--
-- Feedback: a basket pops +N with a burst and Point (a swish adds "SWISH!" and the net's three frames); baskets in a row light the
-- flame (ComboUp at the tiers, ComboBreak when a long run ends); a shot that rattled the rim and missed shows "SO CLOSE!".

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BasketToss)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.BasketToss
local P = ArcadePalette
local W, H = C.CourtWidth, C.CourtHeight
local AIM_KEY_SPEED = 45 -- degrees per second while W/S or arrows are held
local METER_SEGMENTS = 10 -- the power meter is a stack of lit blocks, like a test-your-strength machine
local HORIZON = 90 -- px from the field's bottom to the floor line; the stage's floor line sits at the same height
local SWISH_FRAMES = { "hoopSwish1", "hoopSwish2", "hoopSwish3", "hoopSwish2", "hoop" }

-- The best score of this session, shown in the bottom tab.
local bestPoints = 0

local function ux(x: number): number
	return x / W
end

local function uy(y: number): number
	return 1 - y / H
end

-- Places `f` (AnchorPoint 0, 0) to cover x0..x1, y0..y1 in court units.
-- (a property is written only when it changed: a frame moves a handful of things, not forty)
local function put(f: Instance, property: string, value: any)
	if f[property] ~= value then
		f[property] = value
	end
end

local function rect(f: GuiObject, x0: number, x1: number, y0: number, y1: number)
	put(f, "Position", UDim2.fromScale(ux(math.min(x0, x1)), uy(math.max(y0, y1))))
	put(f, "Size", UDim2.fromScale(math.abs(x1 - x0) / W, math.abs(y1 - y0) / H))
end

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local ppu = fieldW / W -- px per court unit
		-- a size in px for `units` of court, in whole art pixels (3 px) so the pixel art stays on its grid
		local function snapPx(units: number): number
			return math.max(3, math.floor(units * ppu / 3 + 0.5) * 3)
		end

		local field = UI.make("Frame", {
			Name = "Court",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})

		local function box(color: Color3, z: number?): Frame
			return UI.make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 2, Parent = field })
		end

		-- Sky: two stepped bands, then the crowd on the horizon and the wood floor (a lit line, then two boards)
		local skyLow = box(P.Plum, 1)
		skyLow.BackgroundTransparency = 0.5
		skyLow.Position = UDim2.fromOffset(0, math.floor(fieldH * 0.45 / 3) * 3)
		skyLow.Size = UDim2.fromOffset(fieldW, fieldH)
		local horizon = fieldH - HORIZON
		local crowdX = 0
		while crowdX < fieldW do
			GameHud.sprite(field, "rtoss", "crowd", { Position = UDim2.fromOffset(crowdX, horizon - 18), ZIndex = 2 })
			crowdX += 72
		end
		local floor = UI.make("Frame", {
			Name = "Floor",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(0, horizon),
			Size = UDim2.fromOffset(fieldW, HORIZON),
			ZIndex = 2,
			Parent = field,
		})
		local boards = GameHud.sprite(floor, "rtoss", "woodA", { Name = "Boards", ZIndex = 2 })
		boards.Size = UDim2.fromScale(1, 1)
		boards.ScaleType = Enum.ScaleType.Tile
		boards.TileSize = UDim2.fromOffset(24, 12)
		local floorEdge = box(P.Paper, 3)
		floorEdge.Position = UDim2.fromOffset(0, horizon)
		floorEdge.Size = UDim2.fromOffset(fieldW, 3)
		-- the three-point mark: a lit line across the boards and a "3" over it
		local three = box(P.Paper, 3)
		three.Position = UDim2.fromOffset(math.floor((C.HoopX - C.FarDistance) * ppu / 3) * 3, horizon + 3)
		three.Size = UDim2.fromOffset(3, HORIZON - 3)
		local threeDigit = GameHud.digits(field, math.floor((C.HoopX - C.FarDistance) * ppu / 3) * 3 - 6, horizon + 9, 1, P.Orange)
		GameHud.setDigits(threeDigit, tostring(C.FarPoints))
		threeDigit.frame.ZIndex = 3
		for _, d in threeDigit.slots do
			d.ZIndex = 3
		end

		-- Hoop parts, moved every frame
		local hoopW = snapPx(2 * C.RimRadius + 2)
		local boardEdge = box(P.Plum, 3)
		local boardFace = box(P.Paper, 4)
		local boardMark = box(P.Red, 5) -- the target square
		local hoop = GameHud.sprite(field, "rtoss", "hoop", { Name = "Hoop", AnchorPoint = Vector2.new(0.5, 0), ZIndex = 6 })
		local function hoopFrame(name: string)
			GameHud.setSprite(hoop, "rtoss", name)
			hoop.Size = UDim2.fromOffset(hoopW, math.floor(hoopW * (if name == "hoop" then 24 else 33) / 48 + 0.5))
		end
		hoopFrame("hoop")

		-- Shooter: a blocky player (legs, jersey, head) on an optional step, arms up to the ball
		local step = box(P.Violet, 2)
		local legL = box(P.Void, 4)
		local legR = box(P.Void, 4)
		local body = box(P.Blue, 4)
		local stripe = box(P.Paper, 5)
		local head = box(P.Peach, 4)
		local hair = box(P.Brown, 5)
		local armL = box(P.Peach, 4)
		local armR = box(P.Peach, 4)
		-- Ball, its shadow, a flame behind it while on fire, the aim squares
		local ballShadow = box(P.Void, 3)
		ballShadow.BackgroundTransparency = 0.5
		local ballSize = snapPx(2 * C.BallRadius)
		local flameTrail = GameHud.sprite(field, "rtoss", "flameTrail", { Name = "Flame", AnchorPoint = Vector2.new(0.7, 0.5), Visible = false, ZIndex = 6 })
		local ball = GameHud.sprite(field, "rtoss", "ball", {
			Name = "Ball",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(ballSize, ballSize),
			ZIndex = 7,
		})
		local trailDots: { Frame } = {}
		local trailNext = 1
		if not UI.reducedMotion() then
			for k = 1, 8 do
				local dot = box(P.Orange, 6)
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Size = UDim2.fromOffset(6, 6)
				dot.BackgroundTransparency = 1
				trailDots[k] = dot
			end
		end
		local aimDots: { Frame } = {}
		for k = 1, 5 do
			local d = box(P.Paper, 6)
			d.BackgroundTransparency = 0.1 + k * 0.1
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Size = UDim2.fromOffset(if k <= 2 then 6 else 3, if k <= 2 then 6 else 3)
			aimDots[k] = d
		end

		-- Power meter: a stack of blocks, lit from the bottom (green, yellow, red); the sweet spot is a lit bar beside it. The word POWER
		-- sits above it, so the stack is never an unlabelled bar (card arcade-polish-live, R-0033 criterion 11).
		local meterX = 9
		local meterTop = math.floor(fieldH * 0.17 / 3) * 3
		local segH = math.floor((fieldH * 0.66 / METER_SEGMENTS) / 3) * 3
		local segments: { Frame } = {}
		local meterBack = box(P.Void, 5)
		meterBack.Position = UDim2.fromOffset(meterX - 3, meterTop - 3)
		meterBack.Size = UDim2.fromOffset(21, segH * METER_SEGMENTS + 3)
		for k = 1, METER_SEGMENTS do
			local seg = box(P.Plum, 6)
			seg.Position = UDim2.fromOffset(meterX, meterTop + (METER_SEGMENTS - k) * segH)
			seg.Size = UDim2.fromOffset(15, segH - 3)
			segments[k] = seg
		end
		local meterWord =
			GameHud.text(field, string.upper(GameCopy.basketToss.power), { x = meterX - 3, y = meterTop - 6 - 24, w = 120, h = 24 }, P.Paper, "Left")
		meterWord.front.ZIndex, meterWord.shadow.ZIndex = 7, 6
		-- On an upright screen the shell draws the wide POWER meter in the deck, under the thumb (R-0041): this field's own stack and word are
		-- hidden there. Both are painted from the same value below; only where they are drawn differs.
		local deckMeter = if shell.powerMeter then shell:powerMeter(METER_SEGMENTS) else nil
		if deckMeter then
			meterBack.Visible = false
			meterWord.front.Visible, meterWord.shadow.Visible = false, false
			for _, seg in segments do
				seg.Visible = false
			end
		end
		local sweet = box(P.Sun, 6)
		sweet.Size = UDim2.fromOffset(3, 3)
		sweet.Visible = false
		local sweetHas = false
		local sweetKey = ""
		local sweetAt = 0

		-- Wind: arrows at the top centre, pointing the way it blows, one to three of them
		local windArrows: { ImageLabel } = {}
		for k = 1, 3 do
			windArrows[k] = GameHud.sprite(field, "rhud", "arrowR", {
				Name = "Wind" .. k,
				Position = UDim2.fromOffset(math.floor((fieldW / 2 + (k - 2) * 30 - 12) / 3) * 3, 12),
				Visible = false,
				ZIndex = 8,
			})
		end

		-- Where a point of the court is in the shell's panel (the pops and the words are drawn there)
		local function fieldPoint(x: number, y: number): Vector2
			return Vector2.new(x * ppu, uy(y) * fieldH)
		end
		local function panelPoint(at: Vector2): Vector2
			return Vector2.new(shell.layout.field.x + at.X, shell.layout.field.y + at.Y)
		end

		local function wordAt(word: string, color: Color3, x: number, y: number)
			local at = panelPoint(fieldPoint(x, y))
			GameFx.word(shell.panel, string.upper(word), Vector2.new(at.X, at.Y - 36), color)
		end

		local banners = {} -- stage starts already announced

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
		local streakCount = 0 -- baskets in a row (juice only)
		local shownSecs = -1
		local lastTick = -1
		local swishToken = 0
		local alive = true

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

		-- The net swishes in three frames (a held frame under reduced motion: the first)
		local function swishNet()
			swishToken += 1
			local mine = swishToken
			if UI.reducedMotion() then
				hoopFrame("hoopSwish1")
				task.delay(0.3, function()
					if alive and mine == swishToken then
						hoopFrame("hoop")
					end
				end)
				return
			end
			task.spawn(function()
				for _, name in SWISH_FRAMES do
					if not alive or mine ~= swishToken then
						return
					end
					hoopFrame(name)
					task.wait(0.07)
				end
			end)
		end

		-- Shows what a shot did once the ball has finished its flight.
		local function resolve(shot: Sim.Shot)
			resolved = true
			if shot.made then
				shownScore += shot.points
				bestPoints = math.max(bestPoints, shownScore)
				local hx = Sim.hoopX(shot.madeAt :: number)
				shell:setStat("score", shownScore)
				shell:setStat("best", bestPoints)
				shell:score(shot.points, fieldPoint(hx, C.RimY + 2), 0, 1, { big = shot.points > C.Points })
				if not shot.touched then
					wordAt(GameCopy.basketToss.swish, P.Cyan, hx, C.RimY + 12)
					GameFx.sound("Swish")
					swishNet()
				end
				streakCount += 1
				shell:streak(streakCount)
				if shot.fire and not shownFire then
					shell:flash(GameCopy.basketToss.onFire, P.Orange)
					Sfx.play("LevelUp", 0.6)
				end
			else
				if streakCount > 0 then
					streakCount = 0
					shell:streak(0)
				end
				if shot.touched then
					-- it rattled the rim or the board and stayed out
					shell:nearMiss(fieldPoint(Sim.hoopX(shot.endTime), C.RimY + 2))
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

			-- Stage announcements and the end of the round
			if t >= 0 then
				if not banners[1] then
					banners[1] = true
					shell:flash(GameCopy.basketToss.shootFlash, P.Orange)
				end
				for i = 2, #C.Stages do
					if not banners[i] and t >= C.Stages[i][1] then
						banners[i] = true
						shell:flash(if C.Stages[i][4] > 0 then GameCopy.basketToss.wind else GameCopy.basketToss.movingHoop, P.Sun)
					end
				end
				local left = math.max(0, C.RoundSeconds - t)
				local secs = math.ceil(left)
				local urgent = secs <= 10 and left > 0
				if shownSecs ~= secs then
					shownSecs = secs
					shell:setStat("time", secs)
				end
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
				shell:flash(GameCopy.basketToss.timeUp, P.Red)
				ctx.send({ done = true })
			end

			-- Hoop and backboard
			local hx = Sim.hoopX(math.max(t, 0))
			local bx = hx + C.RimRadius + C.BackboardGap
			put(hoop, "Position", UDim2.new(ux(hx), 0, uy(C.RimY), 0))
			local boardW = snapPx(1)
			local boardLeft = bx * ppu
			put(boardEdge, "Position", UDim2.fromOffset(math.floor(boardLeft / 3) * 3 + 3, uy(C.RimY + C.BackboardAbove) * fieldH))
			put(boardEdge, "Size", UDim2.fromOffset(boardW, (C.BackboardAbove + C.BackboardBelow) * ppu))
			put(boardFace, "Position", UDim2.fromOffset(math.floor(boardLeft / 3) * 3, uy(C.RimY + C.BackboardAbove) * fieldH))
			put(boardFace, "Size", UDim2.fromOffset(boardW, (C.BackboardAbove + C.BackboardBelow) * ppu))
			put(boardMark, "Position", UDim2.fromOffset(math.floor(boardLeft / 3) * 3, uy(C.RimY + 6) * fieldH))
			put(boardMark, "Size", UDim2.fromOffset(boardW, snapPx(4)))

			-- Shooter and ball
			local s = g.spots[g.spot]
			local stepTop = math.max(0, s.y - 6)
			put(step, "Visible", stepTop > 0.3)
			rect(step, s.x - 4, s.x + 4, 0, stepTop)
			rect(legL, s.x - 1.1, s.x - 0.2, stepTop, stepTop + 1.6)
			rect(legR, s.x + 0.2, s.x + 1.1, stepTop, stepTop + 1.6)
			rect(body, s.x - 1.4, s.x + 1.4, stepTop + 1.4, stepTop + 3.6)
			rect(stripe, s.x - 1.4, s.x + 1.4, stepTop + 2.3, stepTop + 2.8)
			rect(head, s.x - 1.1, s.x + 1.1, stepTop + 3.5, stepTop + 5.4)
			rect(hair, s.x - 1.1, s.x + 1.1, stepTop + 4.8, stepTop + 5.4)
			local bx0, by0 = s.x, s.y
			local holding = not (shot and t < shot.endTime)
			put(armL, "Visible", holding)
			put(armR, "Visible", holding)
			if holding then
				rect(armL, s.x - 1.5, s.x - 0.9, stepTop + 3.3, s.y - 0.8)
				rect(armR, s.x + 0.9, s.x + 1.5, stepTop + 3.3, s.y - 0.8)
			end
			if shot and t < shot.endTime then
				local i = math.clamp(math.floor((t - shot.t) / Sim.DT) + 1, 1, #shot.xs)
				bx0, by0 = shot.xs[i], shot.ys[i]
			end
			put(ball, "Position", UDim2.fromScale(ux(bx0), uy(by0)))
			-- a flame behind the ball while on fire
			put(flameTrail, "Visible", shownFire and shot ~= nil and t < shot.endTime)
			if flameTrail.Visible then
				put(flameTrail, "Position", UDim2.fromScale(ux(bx0), uy(by0)))
				put(flameTrail, "Size", UDim2.fromOffset(ballSize, math.floor(ballSize * 21 / 24 / 3 + 0.5) * 3))
			end
			-- A shadow on the court that shrinks as the ball rises
			local lift = math.clamp(1 - (by0 - 2) / 40, 0.3, 1)
			put(ballShadow, "Visible", by0 > 2.5)
			rect(ballShadow, bx0 - 2 * lift, bx0 + 2 * lift, 1.6, 2.4)
			if shot and t < shot.endTime and #trailDots > 0 then
				local dot = trailDots[trailNext]
				if os.clock() - (dot:GetAttribute("At") or 0) > 0.03 then
					trailNext = trailNext % #trailDots + 1
					dot:SetAttribute("At", os.clock())
					put(dot, "BackgroundColor3", if shownFire then P.Red else P.Orange)
					put(dot, "Position", UDim2.fromScale(ux(bx0), uy(by0)))
					dot.BackgroundTransparency = 0.3
					GameFx.tween(dot, 0.25, { BackgroundTransparency = 1 })
				end
			end

			-- Aim squares, power meter, wind
			if aimDir ~= 0 then
				aim = math.clamp(aim + aimDir * AIM_KEY_SPEED * dt, C.MinAngle, C.MaxAngle)
			end
			local canShoot = ready(t)
			if pressed and canShoot and not chargeFrom then
				chargeFrom = os.clock()
			end
			local a = math.rad(aim)
			for k, d in aimDots do
				put(d, "Visible", canShoot)
				local r = 3 + k * 2.2
				put(d, "Position", UDim2.fromScale(ux(s.x + math.cos(a) * r), uy(s.y + math.sin(a) * r)))
			end
			-- Only a hint while the hoop holds still (a swaying hoop makes it wrong
			-- by the time the ball arrives), only when you can shoot, and not more
			-- than ~7 times a second.
			local now = math.max(t, 0)
			local still = math.abs(Sim.hoopX(now) - Sim.hoopX(now + 1.5)) < 0.01
			if canShoot and still and os.clock() - sweetAt > 0.15 then
				local key = ("%d:%d:%d:%d"):format(g.spot, math.floor(aim * 2), math.floor(now), math.floor(Sim.windAt(s, now) * 2))
				if key ~= sweetKey then
					sweetKey = key
					sweetAt = os.clock()
					local lo, hi
					for k = 0, 20 do
						local p = k / 20
						if Sim.fly(now, s.x, s.y, aim, p, Sim.windAt(s, now)).made then
							lo = lo or p
							hi = p
						end
					end
					sweetHas = lo ~= nil
					if lo and hi then
						local top = meterTop + (METER_SEGMENTS * segH) * (1 - math.max(hi, lo + 0.05))
						local bottom = meterTop + (METER_SEGMENTS * segH) * (1 - lo)
						put(sweet, "Position", UDim2.fromOffset(meterX + 15, math.floor(top / 3) * 3))
						put(sweet, "Size", UDim2.fromOffset(3, math.max(3, math.floor((bottom - top) / 3) * 3)))
					end
				end
			end
			put(sweet, "Visible", sweetHas and canShoot and still and not deckMeter)
			local power = if chargeFrom then Sim.meter(os.clock() - chargeFrom) else 0
			local lit = math.floor(power * METER_SEGMENTS + 0.5)
			for k, seg in segments do
				put(seg, "BackgroundColor3", if k > lit then P.Plum elseif k <= 4 then P.Lime elseif k <= 7 then P.Sun else P.Red)
				if deckMeter then
					put(deckMeter.segs[k], "BackgroundColor3", seg.BackgroundColor3)
				end
			end
			local wind = Sim.windAt(s, math.max(t, 0))
			local arrows = if math.abs(wind) < 0.5 then 0 else math.clamp(math.ceil(math.abs(wind) / 3), 1, 3)
			for k, arrow in windArrows do
				put(arrow, "Visible", k <= arrows)
				put(arrow, "Rotation", if wind < 0 then 180 else 0)
			end
		end)

		-- Input -----------------------------------------------------------------
		local isPress = function(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		-- The finger or mouse button that started the charge: a second finger never aims, resets or ends it, and a cancelled touch (a
		-- call, a swipe from the screen's edge) drops the charge without a shot.
		local chargeInput: InputObject? = nil
		local function isCharger(input: InputObject): boolean
			local c = chargeInput
			if not c then
				return false
			end
			if c.UserInputType == Enum.UserInputType.Touch then
				return input == c
			end
			return input.UserInputType == c.UserInputType
		end
		local function cancelCharge()
			pressed = false
			chargeFrom = nil
			chargeInput = nil
		end
		-- a press anywhere on the screen aims and charges, so a thumb never has to find the court
		local c1 = shell.panel.InputBegan:Connect(function(input)
			if isPress(input) and not pressed then
				aimAt(input.Position)
				pressed = true
				chargeFrom = nil
				chargeInput = input
			end
		end)
		local c2 = UserInputService.InputChanged:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseMovement or (pressed and input.UserInputType == Enum.UserInputType.Touch and isCharger(input))
			then
				local p, a, b = input.Position, field.AbsolutePosition, field.AbsolutePosition + field.AbsoluteSize
				if pressed or (p.X >= a.X and p.X <= b.X and p.Y >= a.Y and p.Y <= b.Y) then
					aimAt(p)
				end
			end
		end)
		local c3 = UserInputService.InputEnded:Connect(function(input)
			if pressed and isPress(input) and isCharger(input) then
				if input.UserInputState == Enum.UserInputState.Cancel then
					cancelCharge()
				else
					release()
					chargeInput = nil
				end
			end
		end)
		local aimKeys = { [Enum.KeyCode.W] = 1, [Enum.KeyCode.Up] = 1, [Enum.KeyCode.S] = -1, [Enum.KeyCode.Down] = -1 }
		local heldAim: { [Enum.KeyCode]: boolean } = {}
		ContextActionService:BindActionAtPriority("BasketTossKeys", function(_, state, input)
			local down = state == Enum.UserInputState.Begin
			if input.KeyCode == Enum.KeyCode.Space then
				if down then
					if not pressed then
						pressed = true
						chargeFrom = nil
					end
				elseif state == Enum.UserInputState.End and pressed and not chargeInput then
					release()
				elseif state == Enum.UserInputState.Cancel and not chargeInput then
					cancelCharge()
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

		shell:setStat("score", 0)
		shell:setStat("time", C.RoundSeconds)
		shell:setStat("best", bestPoints)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.seed and data.startAt and not round then
					round = Sim.newGame(data.seed)
					startAt = data.startAt
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
				c1:Disconnect()
				c2:Disconnect()
				c3:Disconnect()
				ContextActionService:UnbindAction("BasketTossKeys")
			end,
		}
	end,
}
