--!nonstrict
-- Run and Escape on the retro arcade shell (card arcade-replay-2d, R-0033, R-0024): a side-scroller on the moon in the game window.
-- The runner moves right on its own; Space/W/Up jumps (hold for higher), F/Ctrl/click fires the ticket blaster, A/D or arrows slow down
-- or speed up. On a touch screen the two keycaps beside the field do it: BLAST (the bolt, left) and JUMP (the caret, right); tapping
-- the screen jumps too. The field is the lit moon strip; the stage round it is the same horizon with the striped planet and craters.
--
-- The run is simulated here with Shared.Sim.RunEscape in fixed ticks. Every
-- change to the held buttons is reported to the server as { tick, bits },
-- and the server replays them to decide the score it pays for. PRESENTATION ONLY: the sim steps, the reports and the tick each
-- input is tagged with are the replay contract (tests/specs/replaycontract.spec); every juice call below reads the sim's events and
-- state after a step and never moves one.
--
-- Feedback: a token pops +N with a burst and Collect; tokens in a row light the flame (ComboUp at the tiers, ComboBreak when a long
-- run ends in a bonk or a fall); sliding clear under a crusher or past a bot shows "PHEW!".

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RunEscapeGen)
local Sim = require(Shared.Sim.RunEscape)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.RunEscape
local P = ArcadePalette
local SHEET = "rrunner"
local VIEW_W = 22 -- blocks across the window (close enough to read the runner and tokens)
local VIEW_H = VIEW_W * 9 / 16
local CAM_BOTTOM = -1.8
local RUNNER_AT = 6 -- blocks from the left edge
local SEND_EVERY = 0.25
local TOKEN_SIZE = { 18, 21, 24, 27 } -- px of a bronze, silver, gold and rainbow token: the richer the bigger
local TOKEN_TINT = { P.Orange, P.Peach, P.Sun, P.Pink }
local TOKEN_FRAMES = { "token1", "token2", "token3", "token2" } -- the coin turns in four held frames
local RAINBOW = { P.Pink, P.Cyan, P.Lime, P.Sun }
local T = Config.ArcadeHud.Tuning.RunEscape -- PhewGap, PhewSeconds, BlinkStep, CoinFrameHz, CullMargin

-- The best score of this session, shown in the bottom tab.
local bestPoints = 0

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local ppu = fieldW / VIEW_W -- px per block
		local field = UI.make("Frame", {
			Name = "Moon",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})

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
		-- Puts a centred sprite of `side` px with its bottom at (x, y) blocks.
		local function stand(f: GuiObject, x: number, y: number, side: number)
			f.AnchorPoint = Vector2.new(0.5, 1)
			f.Position = UDim2.fromScale(sx(x), sy(y))
			f.Size = UDim2.fromOffset(side, side)
		end
		local function frame(color: Color3, z: number, parent: Instance?): Frame
			return UI.make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Parent = parent or field })
		end
		-- A strip of one sprite repeated over the frame `parent` (its sheet rectangle is the tile).
		local function tiled(parent: GuiObject, name: string, w: number, h: number, z: number)
			local img = GameHud.sprite(parent, SHEET, name, { Name = "Tiles", ZIndex = z })
			img.Size = UDim2.fromScale(1, 1)
			img.ScaleType = Enum.ScaleType.Tile
			img.TileSize = UDim2.fromOffset(w, h)
			return img
		end

		-- Far scenery: stars and a ridge that scrolls slower than the course and wraps (the stage outside draws the planet and repeats these).
		local stars = frame(P.Night, 1)
		stars.Size = UDim2.fromScale(1, 1)
		tiled(stars, "stars", 192, 72, 1)
		local ridges: { ImageLabel } = {}
		for k = 0, 3 do
			ridges[k + 1] = GameHud.sprite(field, SHEET, "ridge", { Name = "Ridge", ZIndex = 2 })
			ridges[k + 1]:SetAttribute("Slot", k)
		end

		-- The same course the server builds from the same seed.
		if not ctx.seed then
			warn("[RunEscape] the match start carried no seed: the client builds the seed-1 course, as the server does")
		end
		local level = Gen.generate(ctx.seed or 1)
		local grounds, platforms, movers, crushers, bots, tokens = {}, {}, {}, {}, {}, {}
		for i in level.ground do
			local f = frame(P.Plum, 3)
			local top = UI.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 9), ZIndex = 3, Parent = f })
			tiled(top, "moonA", 24, 9, 3)
			grounds[i] = f
		end
		for i in level.platforms do
			local f = UI.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4, Parent = field })
			tiled(f, "platform", 24, 9, 4)
			platforms[i] = f
		end
		for i in level.movers do
			local f = UI.make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4, Parent = field })
			tiled(f, "platform", 24, 9, 4)
			local lamp = frame(P.Lime, 5, f) -- a lit top edge marks a platform that moves
			lamp.Size = UDim2.new(1, 0, 0, 3)
			movers[i] = f
		end
		for i in level.crushers do
			local f = frame(P.Steel, 5)
			local head = UI.make("Frame", {
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 24),
				ZIndex = 6,
				Parent = f,
			})
			tiled(head, "crusher", 24, 24, 6)
			local warn = frame(P.Sun, 7, f)
			warn.AnchorPoint = Vector2.new(0, 1)
			warn.Position = UDim2.new(0, 0, 1, -24)
			warn.Size = UDim2.new(1, 0, 0, 3)
			warn.Visible = false
			crushers[i] = { f = f, warn = warn }
		end
		for i, b in level.bots do
			local f = GameHud.sprite(field, SHEET, if b[1] == "vac" then "droneRed" else "droneBlue", { Name = "Bot", ZIndex = 6 })
			bots[i] = f
		end
		local function tokenSprite(tier: number): ImageLabel
			local f = GameHud.sprite(field, SHEET, "token1", { Name = "Token", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6 })
			f.Size = UDim2.fromOffset(TOKEN_SIZE[tier], TOKEN_SIZE[tier])
			f.ImageColor3 = TOKEN_TINT[tier]
			return f
		end
		for i, tok in level.tokens do
			tokens[i] = tokenSprite(tok[3])
		end
		local door = GameHud.sprite(field, SHEET, "doorShut", { Name = "Exit", ZIndex = 3 })
		local doorLabel = GameHud.text(field, string.upper(GameCopy.runEscape.exit), { x = 0, y = 0, w = 90, h = 30 }, P.Lime, "Center")
		doorLabel.front.ZIndex, doorLabel.shadow.ZIndex = 5, 4
		local flags = {}
		for i in level.checkpoints do
			flags[i] = GameHud.sprite(field, SHEET, "checkpoint", { Name = "Checkpoint", ZIndex = 3 })
		end

		-- Runner
		local runner = GameHud.sprite(field, SHEET, "stand", { Name = "Runner", ZIndex = 8 })
		local runnerSide = math.floor(C.Height * ppu / 3 + 0.5) * 3
		local shotPool: { Frame } = {}
		local dropPool: { ImageLabel } = {}

		-- Progress along the top of the field: a lit track, a mark at each checkpoint, a square for the runner
		local barX = math.floor(fieldW * 0.08 / 3) * 3
		local barW = math.floor(fieldW * 0.84 / 3) * 3
		local bar = frame(P.Void, 10)
		bar.Position = UDim2.fromOffset(barX, 9)
		bar.Size = UDim2.fromOffset(barW, 9)
		local fill = frame(P.Pink, 11, bar)
		for _, x in level.checkpoints do
			local mark = frame(P.Sun, 12, bar)
			mark.Position = UDim2.fromOffset(math.floor(math.max(x, 0) / level.door * barW / 3) * 3, 0)
			mark.Size = UDim2.fromOffset(3, 9)
		end
		local marker = frame(P.Paper, 13, bar)
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Size = UDim2.fromOffset(9, 15)

		local hasJumped = false
		local hintShown = false

		-- Where a point of the level is in the shell's panel (for the pop and the words), clamped inside the field
		local function panelAt(x: number, y: number): Vector2
			local px = math.clamp((x - camX) / VIEW_W * fieldW, 24, fieldW - 24)
			local py = math.clamp((1 - (y - CAM_BOTTOM) / VIEW_H) * fieldH, 24, fieldH - 24)
			return Vector2.new(px, py)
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
		-- juice only (reads the sim's events and state, never feeds the sim)
		local streakCount = 0
		local lastPhew = -100
		local crusherSeen: { [number]: boolean } = {}
		local passedBot: { [number]: boolean } = {}
		local shownScore, shownSecs = -1, -1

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

		local function breakStreak()
			if streakCount > 0 then
				streakCount = 0
				shell:streak(0)
			end
		end

		local function phew(x: number, y: number)
			if os.clock() - lastPhew >= T.PhewSeconds then
				lastPhew = os.clock()
				shell:nearMiss(panelAt(x, y))
			end
		end

		local function onEvent(e: any, s: Sim.State)
			if e.kind == "token" then
				shell:score(C.TokenPoints[e.tier], panelAt(e.x, e.y), 0, 1)
				streakCount += 1
				shell:streak(streakCount)
			elseif e.kind == "bot" then
				Sfx.play("BrickPop", 0.6, 0.8)
			elseif e.kind == "jump" then
				hasJumped = true
				local puff = GameHud.sprite(field, SHEET, "dustPuff", { Name = "Puff", AnchorPoint = Vector2.new(0.5, 1), ZIndex = 7 })
				puff.Position = UDim2.fromScale(sx(s.x), sy(s.y))
				task.delay(0.3, function()
					if puff:IsDescendantOf(game) then
						puff:Destroy()
					end
				end)
			elseif e.kind == "fire" then
				Sfx.play("PaddleHit", 0.35, 1.6)
			elseif e.kind == "stun" then
				Sfx.play("Stun", 0.6)
				GameFx.nudge(shell.body, 1, 0)
				breakStreak()
				local at = panelAt(s.x, s.y + 2.2)
				GameFx.word(field, string.upper(GameCopy.runEscape.bonk), Vector2.new(at.X, at.Y - 36), P.Red)
			elseif e.kind == "respawn" then
				Sfx.play("Denied", 0.5)
				breakStreak()
				shell:flash(if e.reason == "crush" then GameCopy.runEscape.squashed else GameCopy.runEscape.oops, P.Red)
			elseif e.kind == "checkpoint" then
				Sfx.play("LevelUp", 0.5)
				shell:flash(GameCopy.runEscape.checkpoint, P.Sun)
			elseif e.kind == "door" then
				Sfx.play("Collect", 0.7, 1.2)
				shell:flash(GameCopy.runEscape.escapedFormat:format(Sim.bonus(s)), P.Lime)
			elseif e.kind == "timeout" then
				shell:flash(GameCopy.runEscape.lockedIn, P.Red)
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

		local named: { [ImageLabel]: string } = {} -- the sprite each label shows now, so a frame writes only what changed
		local function show(img: ImageLabel, name: string)
			if named[img] ~= name then
				named[img] = name
				GameHud.setSprite(img, SHEET, name)
			end
		end
		local function vis(f: GuiObject, visible: boolean)
			if f.Visible ~= visible then
				f.Visible = visible
			end
		end

		local function render(s: Sim.State, t: number)
			camX = s.x - RUNNER_AT
			local view0, view1 = camX - T.CullMargin, camX + VIEW_W + T.CullMargin
			-- only what is in (or just beside) the window is placed; the rest is hidden
			local function inView(x0: number, x1: number): boolean
				return x1 >= view0 and x0 <= view1
			end
			-- ridges: three copies wrap round, at 0.3 of the course's speed
			local ridgeW = 168
			local period = #ridges * ridgeW
			for k, r in ridges do
				local x = ((k - 1) * ridgeW - camX * 0.3 * ppu) % period - ridgeW
				r.Position = UDim2.fromOffset(math.floor(x / 3) * 3, math.floor(sy(0) * fieldH) - 45)
			end
			for i, g in level.ground do
				local seen = inView(g[1], g[2])
				vis(grounds[i], seen)
				if seen then
					place(grounds[i], g[1], g[2], CAM_BOTTOM - 1, 0)
				end
			end
			for i, p in level.platforms do
				local seen = inView(p[1], p[2])
				vis(platforms[i], seen)
				if seen then
					place(platforms[i], p[1], p[2], p[3] - 0.5, p[3])
				end
			end
			for i, m in level.movers do
				local x0, x1, top = Sim.moverAt(m, t)
				local seen = inView(x0, x1)
				vis(movers[i], seen)
				if seen then
					place(movers[i], x0, x1, top - 0.5, top)
				end
			end
			for i, c in level.crushers do
				local seen = inView(c[1] - Sim.CRUSHER_HALF, c[1] + Sim.CRUSHER_HALF)
				vis(crushers[i].f, seen)
				if seen then
					local bottom, phase = Sim.crusherAt(c, t)
					local shake = if phase == "warn" and not UI.reducedMotion() then math.sin(t * 60) * 0.12 else 0
					place(crushers[i].f, c[1] - Sim.CRUSHER_HALF + shake, c[1] + Sim.CRUSHER_HALF + shake, bottom, Sim.CRUSHER_TOP + 6)
					vis(crushers[i].warn, phase == "warn")
					-- a runner that slid out from under a crusher with little to spare
					if not crusherSeen[i] and s.x > c[1] + Sim.CRUSHER_HALF + C.Width / 2 and s.x < c[1] + Sim.CRUSHER_HALF + 3 then
						crusherSeen[i] = true
						if bottom - (s.y + C.Height) < T.PhewGap and s.tick >= s.stunUntil then
							phew(s.x, s.y + C.Height)
						end
					end
				end
			end
			for i, b in level.bots do
				local f = bots[i]
				local bx, by = Sim.botAt(b, t)
				local size = Sim.BOT_SIZE[b[1]]
				local seen = not s.botDead[i] and inView(bx - size.X, bx + size.X)
				vis(f, seen)
				if seen then
					stand(f, bx, by, math.floor(size.X * ppu / 3 + 0.5) * 3)
					-- a runner that cleared a bot's top with little to spare
					if not passedBot[i] and s.x > bx + size.X / 2 and s.x < bx + size.X / 2 + 2 then
						passedBot[i] = true
						local gap = s.y - (by + size.Y)
						if gap >= 0 and gap < T.PhewGap * 0.4 and s.tick >= s.stunUntil then
							phew(s.x, s.y + C.Height)
						end
					end
				end
			end
			-- the coins turn and the rainbow token changes colour in held frames; reduced motion holds the first frame
			local frameAt = if UI.reducedMotion() then 0 else math.floor(t * T.CoinFrameHz)
			for i, tok in level.tokens do
				local seen = not s.taken[i] and inView(tok[1] - 1, tok[1] + 1)
				vis(tokens[i], seen)
				if seen then
					local bob = if UI.reducedMotion() then 0 else math.floor(math.sin(t * 4 + i) * 2 + 0.5) * 0.06
					tokens[i].Position = UDim2.fromScale(sx(tok[1]), sy(tok[2] + bob))
					show(tokens[i], TOKEN_FRAMES[(frameAt + i) % #TOKEN_FRAMES + 1])
					if tok[3] == 4 then
						tokens[i].ImageColor3 = RAINBOW[(frameAt + i) % #RAINBOW + 1]
					end
				end
			end
			for i, d in s.drops do
				local f = dropPool[i]
				if not f then
					f = tokenSprite(d.tier)
					dropPool[i] = f
				end
				vis(f, not d.taken)
				f.Position = UDim2.fromScale(sx(d.x), sy(d.y))
				show(f, TOKEN_FRAMES[(frameAt + i) % #TOKEN_FRAMES + 1])
			end
			for i, shot in s.shots do
				local f = shotPool[i]
				if not f then
					f = frame(P.Sun, 7)
					shotPool[i] = f
				end
				vis(f, true)
				place(f, shot.x - 0.3, shot.x + 0.3, shot.y - 0.12, shot.y + 0.12)
			end
			for i = #s.shots + 1, #shotPool do
				vis(shotPool[i], false)
			end
			-- the exit door opens as the runner nears it
			local toDoor = level.door - s.x
			local doorSide = math.floor(3 * ppu / 3 + 0.5) * 3
			local doorSeen = inView(level.door - 1, level.door + 4)
			vis(door, doorSeen)
			vis(doorLabel.front, doorSeen)
			vis(doorLabel.shadow, doorSeen)
			if doorSeen then
				show(door, if toDoor > 14 then "doorShut" elseif toDoor > 6 then "doorHalf" else "doorOpen")
				door.AnchorPoint = Vector2.new(0, 1)
				door.Position = UDim2.fromScale(sx(level.door), sy(0))
				door.Size = UDim2.fromOffset(doorSide, doorSide)
				doorLabel.front.Position = UDim2.fromScale(sx(level.door + 1.5), sy(0)) + UDim2.fromOffset(-45, -doorSide - 33)
				doorLabel.shadow.Position = doorLabel.front.Position + UDim2.fromOffset(3, 3)
			end
			for i, x in level.checkpoints do
				local seen = inView(x, x + 1)
				vis(flags[i], seen)
				if seen then
					flags[i].AnchorPoint = Vector2.new(0, 1)
					flags[i].Position = UDim2.fromScale(sx(x), sy(0))
					flags[i].Size = UDim2.fromOffset(24, 24)
				end
			end

			-- the runner: a frame for standing, running (two), jumping and a bonk; blinks while safe
			local stunned = s.tick < s.stunUntil
			local safe = s.tick < s.safeUntil and not stunned
			local runFrame = if stunned
				then "bonk"
				elseif not s.onGround then "jump"
				elseif s.tick == 0 then "stand"
				elseif math.floor(t * 7) % 2 == 0 then "run1"
				else "run2"
			show(runner, runFrame)
			stand(runner, s.x, s.y, runnerSide)
			runner.ImageTransparency = if safe and (UI.reducedMotion() or math.floor(t * T.BlinkStep) % 2 == 0) then 0.5 else 0

			fill.Size = UDim2.fromOffset(math.floor(math.clamp(s.x / level.door, 0, 1) * barW / 3) * 3, 9)
			marker.Position = UDim2.fromOffset(math.floor(math.clamp(s.x / level.door, 0, 1) * barW / 3) * 3, 4)
			local left = math.max(0, C.RoundSeconds - s.tick / C.TickRate)
			-- the tab shows the same total as Results: tokens plus the time bonus once the exit is reached
			local total = s.points + Sim.bonus(s)
			if shownScore ~= total then
				shownScore = total
				bestPoints = math.max(bestPoints, total)
				shell:setStat("score", total)
				shell:setStat("best", bestPoints)
			end
			if shownSecs ~= math.ceil(left) then
				shownSecs = math.ceil(left)
				shell:setStat("time", shownSecs)
			end
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = state
			if not s then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				render(s, 0)
				return
			end
			if s.tick == 0 and not doneSent then
				shell:flash(GameCopy.runEscape.run, P.Lime)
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
			-- Until the first jump, a word pops up as the first gap gets close
			if not hasJumped and not hintShown then
				local gapAt = level.ground[1][2]
				if s.x > gapAt - 9 and s.x < gapAt + 2 then
					hintShown = true
					GameFx.word(
						shell.panel,
						string.upper(GameCopy.runEscape.jump) .. "!",
						Vector2.new(shell.layout.field.x + fieldW / 2, shell.layout.field.y + fieldH * 0.45),
						P.Sun,
						2
					)
				end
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

		-- The keycaps: BLAST (the bolt) on the left, JUMP (the caret) on the right, held while a finger or the mouse is down.
		local pointer: { [InputObject]: string } = {}
		local conns: { RBXScriptConnection } = {}
		local function isPress(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		local function bindPad(pad: any, name: string)
			if not pad then
				return
			end
			table.insert(
				conns,
				pad.hit.InputBegan:Connect(function(input)
					if isPress(input) and not pointer[input] then
						pointer[input] = name
						press(name, true)
					end
				end)
			)
		end
		bindPad(shell.pads.L, "fire")
		bindPad(shell.pads.R, "jump")

		local function overPad(pos: Vector3): boolean
			for _, pad in shell.pads do
				local a, b = pad.hit.AbsolutePosition, pad.hit.AbsolutePosition + pad.hit.AbsoluteSize
				if pos.X >= a.X and pos.X <= b.X and pos.Y >= a.Y and pos.Y <= b.Y then
					return true
				end
			end
			return false
		end

		-- Mouse clicks blast; touching the screen (anywhere off the keycaps) jumps.
		local c1 = shell.panel.InputBegan:Connect(function(input)
			if pointer[input] or overPad(input.Position) then
				return
			end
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

		shell:setStat("score", 0)
		shell:setStat("time", C.RoundSeconds)
		shell:setStat("best", bestPoints)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.startAt and not state then
					state = Sim.new(level)
					if data.checksum and data.checksum ~= Gen.checksum(level) then
						warn("[RunEscape] course differs from the server's", data.checksum, Gen.checksum(level))
					end
					startAt = data.startAt
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
				end
			end,
			destroy = function()
				conn:Disconnect()
				c1:Disconnect()
				c2:Disconnect()
				for _, c in conns do
					c:Disconnect()
				end
				ContextActionService:UnbindAction("RunEscapeKeys")
			end,
		}
	end,
}
