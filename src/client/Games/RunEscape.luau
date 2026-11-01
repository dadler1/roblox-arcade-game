--!nonstrict
-- Run and Escape: a side-scroller in the game window. The runner moves
-- right on its own; Space/W/Up jumps (hold for higher), F/Ctrl/click fires
-- the ticket blaster, A/D or arrows slow down or speed up. Touch screens get
-- Jump and Blast buttons, and tapping the screen jumps too.
--
-- The run is simulated here with Shared.Sim.RunEscape in fixed ticks. Every
-- change to the held buttons is reported to the server as { tick, bits },
-- and the server replays them to decide the score it pays for.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RunEscapeGen)
local Sim = require(Shared.Sim.RunEscape)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.RunEscape
local VIEW_W = 22 -- blocks across the window (close enough to read the runner and tokens)
local VIEW_H = VIEW_W * 9 / 16
local CAM_BOTTOM = -1.8
local RUNNER_AT = 6 -- blocks from the left edge
local SEND_EVERY = 0.25

-- Art colours for this screen, in one place.
local COLORS = {
	Blaster = Color3.fromRGB(255, 200, 60),
	CrusherBody = Color3.fromRGB(120, 120, 140),
	CrusherEdge = Color3.fromRGB(40, 40, 50),
	CrusherWarn = Color3.fromRGB(255, 220, 60),
	Danger = Color3.fromRGB(230, 60, 60),
	Door = Color3.fromRGB(40, 160, 90),
	DroneBlue = Color3.fromRGB(80, 140, 255),
	Field = Color3.fromRGB(14, 10, 30),
	Gold = Color3.fromRGB(255, 220, 90),
	Ground = Color3.fromRGB(70, 46, 110),
	Highlight = Color3.fromRGB(255, 230, 90),
	HintBackdrop = Color3.fromRGB(20, 14, 40),
	Legs = Color3.fromRGB(40, 50, 90),
	Mint = Color3.fromRGB(120, 255, 160),
	Mover = Color3.fromRGB(110, 255, 150),
	ProgressBar = Color3.fromRGB(20, 16, 36),
	Puff = Color3.fromRGB(200, 190, 230),
	RainbowBlue = Color3.fromRGB(80, 220, 255),
	RainbowRed = Color3.fromRGB(255, 80, 80),
	RainbowViolet = Color3.fromRGB(200, 90, 255),
	RainbowYellow = Color3.fromRGB(255, 230, 60),
	Respawn = Color3.fromRGB(255, 140, 140),
	Runner = Color3.fromRGB(60, 140, 230),
	SceneryFar = Color3.fromRGB(34, 22, 60),
	SceneryNear = Color3.fromRGB(52, 30, 84),
	Skin = Color3.fromRGB(250, 205, 160),
	SkyBottom = Color3.fromRGB(10, 8, 22),
	SkyTop = Color3.fromRGB(46, 24, 80),
	Spark = Color3.fromRGB(255, 230, 120),
	TokenBronze = Color3.fromRGB(205, 127, 50),
	TokenGold = Color3.fromRGB(255, 210, 60),
	TokenSilver = Color3.fromRGB(205, 210, 225),
	TouchButton = Color3.fromRGB(40, 30, 70),
	Vac = Color3.fromRGB(230, 70, 70),
	Warn = Color3.fromRGB(255, 120, 120),
	Wheel = Color3.fromRGB(25, 25, 30),
}

local TIER_COLORS = {
	COLORS.TokenBronze,
	COLORS.TokenSilver,
	COLORS.TokenGold,
	UI.Colors.White,
}
local NEON_PINK = UI.Colors.Pink
local NEON_CYAN = UI.Colors.Cyan

return {
	mount = function(shell: any, ctx: any)
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = COLORS.Field,
			ClipsDescendants = true,
			Active = true,
			Parent = shell.body,
		}, { UI.corner(6), UI.stroke(NEON_PINK, 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 16 / 9, Parent = field })
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(COLORS.SkyTop, COLORS.SkyBottom), Parent = field })

		local scorePill = shell:addPill("star", 0)
		local timePill = shell:addPill("timer", C.RoundSeconds)
		local camX = 0
		local function sx(x: number): number
			return (x - camX) / VIEW_W
		end
		local function sy(y: number): number
			return 1 - (y - CAM_BOTTOM) / VIEW_H
		end
		-- Places `f` over x0..x1, y0..y1 in level blocks.
		local function place(f: GuiObject, x0: number, x1: number, y0: number, y1: number)
			f.Position = UDim2.fromScale(sx(x0), sy(y1))
			f.Size = UDim2.fromScale((x1 - x0) / VIEW_W, (y1 - y0) / VIEW_H)
		end
		local function frame(color: Color3, z: number, radius: number?, parent: Instance?): Frame
			local f = UI.make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Parent = parent or field })
			if radius then
				UI.corner(radius).Parent = f
			end
			return f
		end

		-- Parallax scenery: rows of arcade cabinets in two layers that scroll
		-- slower than the course and wrap around.
		local scenery: { { f: Frame, x: number, w: number, h: number, depth: number, period: number } } = {}
		for _, layer in { { depth = 0.3, count = 6, gap = 7, w = 3, z = 1 }, { depth = 0.6, count = 8, gap = 5, w = 2.2, z = 2 } } do
			for k = 0, layer.count - 1 do
				local h = if layer.depth < 0.5 then 7 + (k * 7) % 4 else 4.5 + (k * 5) % 3
				local f = frame(if layer.depth < 0.5 then COLORS.SceneryFar else COLORS.SceneryNear, layer.z, 4)
				-- Scenery stays dim so the course, bots and tokens stand out
				f.BackgroundTransparency = if layer.depth < 0.5 then 0.55 else 0.35
				local screen = frame(if k % 3 == 0 then NEON_CYAN elseif k % 3 == 1 then NEON_PINK else COLORS.Blaster, layer.z, 2, f)
				screen.BackgroundTransparency = if layer.depth < 0.5 then 0.85 else 0.7
				screen.Position = UDim2.fromScale(0.15, 0.12)
				screen.Size = UDim2.fromScale(0.7, 0.3)
				table.insert(scenery, { f = f, x = k * layer.gap, w = layer.w, h = h, depth = layer.depth, period = layer.count * layer.gap })
			end
		end

		-- The same course the server builds from the same seed.
		local level = Gen.generate(ctx.seed or 1)
		local grounds, platforms, movers, crushers, bots, tokens = {}, {}, {}, {}, {}, {}
		for i in level.ground do
			local f = frame(COLORS.Ground, 3)
			frame(NEON_PINK, 4, nil, f).Size = UDim2.new(1, 0, 0, 3)
			grounds[i] = f
		end
		for i in level.platforms do
			platforms[i] = frame(NEON_CYAN, 4, 4)
		end
		for i in level.movers do
			movers[i] = frame(COLORS.Mover, 4, 4)
		end
		for i in level.crushers do
			local f = frame(COLORS.CrusherBody, 5, 3)
			UI.stroke(COLORS.CrusherEdge, 2).Parent = f
			local teeth = frame(COLORS.Danger, 6, nil, f)
			teeth.Position = UDim2.fromScale(0, 0.88)
			teeth.Size = UDim2.fromScale(1, 0.12)
			crushers[i] = { f = f, teeth = teeth }
		end
		for i, b in level.bots do
			local f = frame(if b[1] == "vac" then COLORS.Vac else COLORS.DroneBlue, 6, 6)
			if b[1] == "vac" then
				for _, wx in { 0.22, 0.78 } do
					local wheel = frame(COLORS.Wheel, 7, 99, f)
					wheel.AnchorPoint = Vector2.new(0.5, 0.5)
					wheel.Position = UDim2.fromScale(wx, 1)
					wheel.Size = UDim2.fromScale(0.32, 0.5)
				end
			end
			local eye = frame(UI.Colors.White, 7, 99, f)
			eye.Position = UDim2.fromScale(0.15, 0.2)
			eye.Size = UDim2.fromScale(0.3, 0.4)
			bots[i] = f
		end
		local function tokenFrame(tier: number): Frame
			local f = frame(TIER_COLORS[tier], 6, 99)
			-- A bright rim makes tokens pop against the dark arcade
			local rim = UI.stroke(UI.Colors.White, 2.5)
			rim.Transparency = 0.15
			rim.Parent = f
			if tier == 4 then
				UI.make("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, COLORS.RainbowRed),
						ColorSequenceKeypoint.new(0.33, COLORS.RainbowYellow),
						ColorSequenceKeypoint.new(0.66, COLORS.RainbowBlue),
						ColorSequenceKeypoint.new(1, COLORS.RainbowViolet),
					}),
					Parent = f,
				})
			end
			return f
		end
		for i, tok in level.tokens do
			tokens[i] = tokenFrame(tok[3])
		end
		local door = frame(COLORS.Door, 3, 4)
		-- The exit glows and pulses so it reads as the goal from far away
		local doorGlow = UI.stroke(COLORS.Mint, 4)
		doorGlow.Parent = door
		local doorLabel = UI.label({ Size = UDim2.fromScale(1, 0.25), Text = "EXIT", TextColor3 = UI.Colors.White, ZIndex = 4, Parent = door })
		doorLabel.TextStrokeTransparency = 0
		local flags = {}
		for i in level.checkpoints do
			flags[i] = frame(COLORS.Gold, 3)
		end

		-- Runner
		local runner = frame(COLORS.Runner, 8, 4)
		local head = frame(COLORS.Skin, 9, 99, runner)
		head.AnchorPoint = Vector2.new(0.5, 1)
		head.Position = UDim2.fromScale(0.5, 0.05)
		head.Size = UDim2.fromScale(0.9, 0.5)
		local blaster = frame(COLORS.Blaster, 9, 2, runner)
		blaster.Position = UDim2.fromScale(0.7, 0.45)
		blaster.Size = UDim2.fromScale(0.6, 0.12)
		-- Legs that swing while running and tuck in the air
		local legs: { Frame } = {}
		for k = 1, 2 do
			local leg = frame(COLORS.Legs, 7, 3, runner)
			leg.AnchorPoint = Vector2.new(0.5, 0)
			leg.Position = UDim2.fromScale(if k == 1 then 0.32 else 0.68, 0.92)
			leg.Size = UDim2.fromScale(0.3, 0.6)
			legs[k] = leg
		end

		local shotPool: { Frame } = {}
		local dropPool: { Frame } = {}

		-- Progress bar along the bottom, with checkpoint marks
		local bar = frame(COLORS.ProgressBar, 10, 4)
		bar.Position = UDim2.fromScale(0.05, 0.03)
		bar.Size = UDim2.fromScale(0.9, 0.025)
		local fill = frame(NEON_PINK, 11, 4, bar)
		for _, x in level.checkpoints do
			local mark = frame(COLORS.Gold, 12, nil, bar)
			mark.AnchorPoint = Vector2.new(0.5, 0.5)
			mark.Position = UDim2.fromScale(math.max(x, 0) / level.door, 0.5)
			mark.Size = UDim2.new(0, 3, 2, 0)
		end
		local marker = frame(UI.Colors.White, 13, 99, bar)
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Size = UDim2.new(0, 12, 0, 12)

		local hasJumped = false
		local jumpHint = UI.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.55),
			Size = UDim2.fromScale(0.5, 0.13),
			Text = if UserInputService.TouchEnabled then "Tap JUMP!" else "SPACE: jump!",
			TextColor3 = COLORS.Highlight,
			BackgroundTransparency = 0.2,
			BackgroundColor3 = COLORS.HintBackdrop,
			ZIndex = 15,
			MaxTextSize = 34,
			Visible = false,
			Parent = field,
		})
		UI.corner(999).Parent = jumpHint
		UI.stroke(COLORS.Highlight, 2).Parent = jumpHint
		local jumpHintScale = UI.make("UIScale", { Parent = jumpHint })
		local center = UI.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.35),
			Size = UDim2.fromScale(0.7, 0.16),
			Text = "",
			ZIndex = 14,
			MaxTextSize = 48,
			Parent = field,
		})
		center.TextStrokeTransparency = 0
		local function flash(text: string, color: Color3?)
			center.Text = text
			center.TextColor3 = color or UI.Colors.White
			center.TextTransparency = 0
			center.TextStrokeTransparency = 0
			task.delay(1.2, function()
				if center.Text == text then
					TweenService:Create(center, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				end
			end)
		end
		local function popup(text: string, color: Color3, x: number, y: number)
			local l = UI.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(sx(x), sy(y)),
				Size = UDim2.fromScale(0.2, 0.08),
				Text = text,
				TextColor3 = color,
				ZIndex = 14,
				MaxTextSize = 30,
				Parent = field,
			})
			l.TextStrokeTransparency = 0
			if not UI.reducedMotion() then
				TweenService:Create(l, TweenInfo.new(0.7), { Position = UDim2.fromScale(sx(x), sy(y + 2)), TextTransparency = 1, TextStrokeTransparency = 1 })
					:Play()
			end
			task.delay(0.75, function()
				l:Destroy()
			end)
		end

		-- Run state -----------------------------------------------------------
		local state: Sim.State? = nil
		local startAt = math.huge
		local held = { jump = 0, fire = 0, slow = 0, fast = 0 } -- counts of inputs holding each
		local latch = { jump = false, fire = false } -- a quick tap lasts at least one tick
		local lastBits = -1
		local pending: { { number } } = {}
		local sendAcc = 0
		local doneSent = false

		local function currentBits(): number
			local bits = 0
			if held.jump > 0 or latch.jump then
				bits += Sim.JUMP
			end
			if held.fire > 0 or latch.fire then
				bits += Sim.FIRE
			end
			if held.slow > 0 then
				bits += Sim.SLOW
			end
			if held.fast > 0 then
				bits += Sim.FAST
			end
			return bits
		end

		local function press(name: string, down: boolean)
			held[name] = math.max(0, held[name] + (if down then 1 else -1))
			if down and latch[name] ~= nil then
				latch[name] = true
			end
		end

		-- A few specks fly out of a token. Off with reduced motion.
		local function burst(x: number, y: number, color: Color3)
			if UI.reducedMotion() then
				return
			end
			for k = 1, 6 do
				local a = k / 6 * math.pi * 2
				local speck = frame(color, 12, 99)
				speck.Size = UDim2.fromOffset(8, 8)
				speck.Position = UDim2.fromScale(sx(x), sy(y))
				TweenService:Create(speck, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromScale(sx(x) + math.cos(a) * 0.035, sy(y) + math.sin(a) * 0.07),
					BackgroundTransparency = 1,
				}):Play()
				task.delay(0.5, function()
					speck:Destroy()
				end)
			end
		end
		-- A short sideways shake of the whole screen, for a stun.
		local home = field.Position
		local nudging = false
		local function nudge()
			if UI.reducedMotion() or nudging then
				return
			end
			nudging = true
			for k = 1, 4 do
				TweenService:Create(field, TweenInfo.new(0.04), { Position = home + UDim2.fromOffset(if k % 2 == 0 then 6 else -6, 0) }):Play()
				task.wait(0.04)
			end
			TweenService:Create(field, TweenInfo.new(0.04), { Position = home }):Play()
			nudging = false
		end

		local function onEvent(e: any, s: Sim.State)
			if e.kind == "token" then
				burst(e.x, e.y, TIER_COLORS[e.tier])
				popup(("+%d"):format(C.TokenPoints[e.tier]), TIER_COLORS[e.tier], e.x, e.y + 0.6)
				Sfx.play("Point", 0.45, 0.9 + e.tier * 0.1)
			elseif e.kind == "bot" then
				Sfx.play("BrickPop", 0.6, 0.8)
			elseif e.kind == "jump" then
				hasJumped = true
				jumpHint.Visible = false
				for k = -1, if UI.reducedMotion() then -2 else 1 do
					local puff = frame(COLORS.Puff, 7, 99)
					puff.BackgroundTransparency = 0.3
					place(puff, s.x + k * 0.4 - 0.2, s.x + k * 0.4 + 0.2, s.y, s.y + 0.4)
					TweenService:Create(puff, TweenInfo.new(0.3), {
						Position = puff.Position + UDim2.fromScale(k * 0.02, 0.02),
						BackgroundTransparency = 1,
					}):Play()
					task.delay(0.32, function()
						puff:Destroy()
					end)
				end
			elseif e.kind == "fire" then
				Sfx.play("PaddleHit", 0.35, 1.6)
			elseif e.kind == "stun" then
				Sfx.play("Stun", 0.6)
				task.spawn(nudge)
				popup("Bonk!", COLORS.Warn, s.x, s.y + 2.2)
			elseif e.kind == "respawn" then
				Sfx.play("Denied", 0.5)
				flash(if e.reason == "crush" then "Squashed!" else "Oops!", COLORS.Respawn)
			elseif e.kind == "checkpoint" then
				Sfx.play("LevelUp", 0.5)
				flash("Checkpoint!", COLORS.Gold)
			elseif e.kind == "door" then
				Sfx.play("Collect", 0.7, 1.2)
				flash(("Escaped! +%d"):format(Sim.bonus(s)), COLORS.Mint)
			elseif e.kind == "timeout" then
				flash("Locked in!", COLORS.Warn)
			end
		end

		local function flush(final: boolean)
			if #pending > 0 or final then
				local payload: any = { inputs = pending }
				if final then
					payload.done = true
				end
				ctx.send(payload)
				pending = {}
			end
		end

		local shownScore = -1
		local shownSecs = -1
		local pillPop = UI.make("UIScale", { Parent = scorePill and scorePill.frame })

		local function render(s: Sim.State, t: number)
			camX = s.x - RUNNER_AT
			for _, item in scenery do
				local wrapped = (item.x - camX * item.depth + 4) % item.period - 4
				item.f.Position = UDim2.fromScale(wrapped / VIEW_W, sy(item.h - 0.5))
				item.f.Size = UDim2.fromScale(item.w / VIEW_W, item.h / VIEW_H)
			end
			for i, g in level.ground do
				place(grounds[i], g[1], g[2], CAM_BOTTOM - 1, 0)
			end
			for i, p in level.platforms do
				place(platforms[i], p[1], p[2], p[3] - 0.5, p[3])
			end
			for i, m in level.movers do
				local x0, x1, top = Sim.moverAt(m, t)
				place(movers[i], x0, x1, top - 0.5, top)
			end
			for i, c in level.crushers do
				local bottom, phase = Sim.crusherAt(c, t)
				local shake = if phase == "warn" then math.sin(t * 60) * 0.12 else 0
				place(crushers[i].f, c[1] - Sim.CRUSHER_HALF + shake, c[1] + Sim.CRUSHER_HALF + shake, bottom, Sim.CRUSHER_TOP + 6)
				crushers[i].teeth.BackgroundColor3 = if phase == "warn" then COLORS.CrusherWarn else COLORS.Danger
			end
			for i, b in level.bots do
				local f = bots[i]
				f.Visible = not s.botDead[i]
				if f.Visible then
					local bx, by = Sim.botAt(b, t)
					local size = Sim.BOT_SIZE[b[1]]
					place(f, bx - size.X / 2, bx + size.X / 2, by, by + size.Y)
				end
			end
			for i, tok in level.tokens do
				tokens[i].Visible = not s.taken[i]
				local bob = math.sin(t * 4 + i) * 0.12
				place(tokens[i], tok[1] - 0.42, tok[1] + 0.42, tok[2] - 0.42 + bob, tok[2] + 0.42 + bob)
			end
			for i, d in s.drops do
				local f = dropPool[i]
				if not f then
					f = tokenFrame(d.tier)
					dropPool[i] = f
				end
				f.Visible = not d.taken
				place(f, d.x - 0.42, d.x + 0.42, d.y - 0.42, d.y + 0.42)
			end
			for i, shot in s.shots do
				local f = shotPool[i]
				if not f then
					f = frame(COLORS.Spark, 7, 2)
					shotPool[i] = f
				end
				f.Visible = true
				place(f, shot.x - 0.3, shot.x + 0.3, shot.y - 0.12, shot.y + 0.12)
			end
			for i = #s.shots + 1, #shotPool do
				shotPool[i].Visible = false
			end
			place(door, level.door, level.door + 3, 0, 6)
			doorGlow.Thickness = 3 + (math.sin(t * 5) + 1) * 2
			for i, x in level.checkpoints do
				place(flags[i], x, x + 0.15, 0, 3)
			end

			local w = C.Width
			place(runner, s.x - w / 2, s.x + w / 2, s.y + 0.5, s.y + C.Height * 0.85)
			local swing = if s.onGround then math.sin(t * 16) * 30 else 0
			legs[1].Rotation = swing
			legs[2].Rotation = -swing
			legs[1].Size = UDim2.fromScale(0.3, if s.onGround then 0.6 else 0.4)
			legs[2].Size = legs[1].Size
			local stunned = s.tick < s.stunUntil
			runner.Rotation = if stunned then math.sin(t * 30) * 20 else 0
			local safe = s.tick < s.safeUntil and not stunned
			runner.BackgroundTransparency = if safe and math.floor(t * 12) % 2 == 0 then 0.6 else 0

			fill.Size = UDim2.fromScale(math.clamp(s.x / level.door, 0, 1), 1)
			marker.Position = UDim2.fromScale(math.clamp(s.x / level.door, 0, 1), 0.5)
			local left = math.max(0, C.RoundSeconds - s.tick / C.TickRate)
			if scorePill and shownScore ~= s.points then
				shownScore = s.points
				scorePill.set(s.points)
				if not UI.reducedMotion() then
					pillPop.Scale = 1.25
					TweenService:Create(pillPop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			end
			if timePill and shownSecs ~= math.ceil(left) then
				shownSecs = math.ceil(left)
				timePill.set(shownSecs)
			end
		end

		local intro: Frame -- the intro pictograms, built below
		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = state
			if not s then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				intro.Visible = true
				center.Text = if t > -3 then tostring(math.ceil(-t)) else ""
				center.TextTransparency = 0
				center.TextStrokeTransparency = 0
				render(s, 0)
				return
			end
			intro.Visible = false
			if s.tick == 0 and not doneSent then
				flash("RUN!", COLORS.Mint)
			end
			local target = math.min(math.floor(t * C.TickRate), Sim.RoundTicks)
			while s.tick < target and not s.done do
				local bits = currentBits()
				if bits ~= lastBits then
					lastBits = bits
					table.insert(pending, { s.tick + 1, bits })
				end
				for _, e in Sim.step(s, bits) do
					onEvent(e, s)
				end
				latch.jump = false
				latch.fire = false
			end
			render(s, s.tick * Sim.DT)
			-- Until the first jump, a prompt pops up as the first gap gets close
			if not hasJumped then
				local gapAt = level.ground[1][2]
				jumpHint.Visible = s.x > gapAt - 9 and s.x < gapAt + 2
				jumpHintScale.Scale = 1 + math.sin(os.clock() * 10) * 0.08
			end
			sendAcc += dt
			if s.done and not doneSent then
				doneSent = true
				flush(true)
			elseif sendAcc >= SEND_EVERY then
				sendAcc = 0
				flush(false)
			end
		end)

		-- Input -----------------------------------------------------------------
		local KEYS = {
			[Enum.KeyCode.Space] = "jump",
			[Enum.KeyCode.W] = "jump",
			[Enum.KeyCode.Up] = "jump",
			[Enum.KeyCode.F] = "fire",
			[Enum.KeyCode.LeftControl] = "fire",
			[Enum.KeyCode.RightControl] = "fire",
			[Enum.KeyCode.A] = "slow",
			[Enum.KeyCode.Left] = "slow",
			[Enum.KeyCode.D] = "fast",
			[Enum.KeyCode.Right] = "fast",
		}
		local keyList = {}
		for k in KEYS do
			table.insert(keyList, k)
		end
		local keyDown: { [Enum.KeyCode]: boolean } = {}
		ContextActionService:BindActionAtPriority("RunEscapeKeys", function(_, inputState, input)
			local name = KEYS[input.KeyCode]
			local down = inputState == Enum.UserInputState.Begin
			if name and down ~= (keyDown[input.KeyCode] == true) and inputState ~= Enum.UserInputState.Change then
				keyDown[input.KeyCode] = down
				press(name, down)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))

		-- Mouse clicks blast; touching the screen jumps.
		local pointer: { [InputObject]: string } = {}
		local c1 = field.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				pointer[input] = "fire"
				press("fire", true)
			elseif input.UserInputType == Enum.UserInputType.Touch then
				pointer[input] = "jump"
				press("jump", true)
			end
		end)
		local c2 = UserInputService.InputEnded:Connect(function(input)
			local name = pointer[input]
			if name then
				pointer[input] = nil
				press(name, false)
			end
		end)

		if UserInputService.TouchEnabled then
			local function touchButton(text: string, name: string, pos: UDim2)
				local b = UI.chunkyButton(field, {
					role = "secondary",
					text = text,
					anchorPoint = Vector2.new(0.5, 0.5),
					position = pos,
					size = UDim2.fromOffset(68, 48),
				})
				b.ZIndex = 15
				b.TextWrapped = false
				b.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Touch then
						pointer[input] = name
						press(name, true)
					end
				end)
			end
			touchButton("JUMP", "jump", UDim2.fromScale(0.85, 0.72))
			touchButton("BLAST", "fire", UDim2.fromScale(0.55, 0.8))
		end

		-- Intro: three pictograms (icon + one word) until the run starts.
		intro = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.62),
			Size = UDim2.fromScale(0.7, 0.26),
			BackgroundColor3 = COLORS.HintBackdrop,
			BackgroundTransparency = 0.25,
			ZIndex = 15,
			Parent = field,
		}, {
			UI.corner(16),
			UI.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 28),
			}),
		})
		for _, item in
			{
				{ "up", if UserInputService.TouchEnabled then "JUMP" else "SPACE" },
				{ "flame", if UserInputService.TouchEnabled then "BLAST" else "F" },
				{ "flag", "EXIT" },
			}
		do
			local cell = UI.make("Frame", { Size = UDim2.fromOffset(84, 64), BackgroundTransparency = 1, ZIndex = 16, Parent = intro })
			local icon = UI.icon(item[1], 36)
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.fromScale(0.5, 0)
			icon.ZIndex = 16
			icon.Parent = cell
			UI.label({ Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 24), Text = item[2], MaxTextSize = 20, ZIndex = 16, Parent = cell })
		end
		shell:setFooter("")

		return {
			onState = function(data: any)
				if data.startAt and not state then
					state = Sim.new(level)
					if data.checksum and data.checksum ~= Gen.checksum(level) then
						warn("[RunEscape] course differs from the server's", data.checksum, Gen.checksum(level))
					end
					startAt = data.startAt
				end
			end,
			destroy = function()
				conn:Disconnect()
				c1:Disconnect()
				c2:Disconnect()
				ContextActionService:UnbindAction("RunEscapeKeys")
			end,
		}
	end,
}
