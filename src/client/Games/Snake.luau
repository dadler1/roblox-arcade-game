--!nonstrict
-- Snake on a 15x15 grid, on the retro arcade shell (card arcade-replay-2d, R-0033, R-0024). Arrow keys / WASD, or swipe anywhere on the
-- screen. The field is a night lawn inside a 4-step stone block wall (Thin Ice's bricks); the stage round it is the garden the cabinet
-- sits in (shell/ArcadeStage). The snake, the fruit and the wall are pixel sprites from the `rsnake` sheet.
--
-- The game runs here on the player's device using Shared.Sim.Snake, so turns
-- respond instantly. Every turn is reported to the server, which replays the
-- game to confirm the score. PRESENTATION ONLY: the sim steps, the reports and
-- when they happen are the replay contract (tests/specs/replaycontract.spec);
-- every juice call below reads the sim after a step and never moves one.
--
-- Grace window: a turn pressed just after a step (before the snake has
-- visibly moved far into the new square) is applied to that step instead of
-- the next one, including a step that would have crashed.
--
-- Feedback: each fruit pops +1 with a burst, the Crunch sound and a nudge; fruit eaten close together build a chain (the flame, ComboUp
-- at the tiers, ComboBreak when a long one ends); "CLOSE!" when a late turn saves a crash or the snake squeezes past its own body.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Sim = require(Shared.Sim.Snake)
local Config = require(Shared.Config)
local ArcadePalette = require(Shared.ArcadePalette)
local ArcadeLayout = require(Shared.ArcadeLayout)
local GameCopy = require(Shared.GameCopy)
local GateClock = require(Shared.GateClock)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local P = ArcadePalette
local SHEET = "rsnake"
local FRUITS = { "apple", "orange", "cherry", "grape", "starFruit" } -- fruit changes as you eat: apple, orange, cherry, grape, star
local GRACE = 0.45 -- fraction of a step during which a late turn still counts
local PROGRESS_INTERVAL = 0.3
local T = Config.ArcadeHud.Tuning.Snake -- ChainSteps (a fruit eaten within this many steps of the last keeps the chain), SqueezeSeconds

local KEYS = {
	[Enum.KeyCode.Up] = "U",
	[Enum.KeyCode.W] = "U",
	[Enum.KeyCode.Down] = "D",
	[Enum.KeyCode.S] = "D",
	[Enum.KeyCode.Left] = "L",
	[Enum.KeyCode.A] = "L",
	[Enum.KeyCode.Right] = "R",
	[Enum.KeyCode.D] = "R",
}
local HEADS = { R = "headR", D = "headD", L = "headL", U = "headU" }
local TAILS = { R = "tailR", D = "tailD", L = "tailL", U = "tailU" }

type Snapshot = { body: { number }, dir: string, step: number }

-- Best fruit count this session, shown under every game.
local bestFruit = 0

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local wall = ArcadeLayout.snakeWall(fieldW) -- (shared with the layout, which sizes the field so the cells are whole art pixels)
		local gridN = Config.Snake.GridSize
		local cell = (math.min(fieldW, fieldH) - 2 * wall) / gridN
		local originX = math.floor((fieldW - cell * gridN) / 2)
		local originY = math.floor((fieldH - cell * gridN) / 2)
		local cellPx = math.ceil(cell)

		local field = UI.make("Frame", {
			Name = "Lawn",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})

		-- A checker of dark cells so the grid (and the snake's speed) reads at a glance; it lines up with the stage's own lattice.
		for ty = 0, gridN - 1 do
			for tx = 0, gridN - 1 do
				if (tx + ty) % 2 == 0 then
					UI.make("Frame", {
						Position = UDim2.fromOffset(originX + math.floor(tx * cell), originY + math.floor(ty * cell)),
						Size = UDim2.fromOffset(cellPx, cellPx),
						BackgroundColor3 = P.Plum,
						BackgroundTransparency = 0.45,
						BorderSizePixel = 0,
						ZIndex = 1,
						Parent = field,
					})
				end
			end
		end

		-- The wall: four runs of stone blocks round the lawn, a mossy block here and there.
		local function wallRun(x: number, y: number, w: number, h: number)
			local run = UI.make("Frame", {
				Name = "Wall",
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, h),
				ZIndex = 6,
				Parent = field,
			})
			local tiled = GameHud.sprite(run, SHEET, "wallBlock", { Name = "Blocks", ZIndex = 6 })
			tiled.Size = UDim2.fromScale(1, 1)
			tiled.ScaleType = Enum.ScaleType.Tile
			tiled.TileSize = UDim2.fromOffset(wall, wall)
			return run
		end
		wallRun(0, 0, fieldW, wall)
		wallRun(0, fieldH - wall, fieldW, wall)
		wallRun(0, wall, wall, fieldH - 2 * wall)
		wallRun(fieldW - wall, wall, wall, fieldH - 2 * wall)
		for _, spot in { { 0.25, 0 }, { 0.7, 1 }, { 0, 0.55 }, { 1, 0.3 } } do
			local x = math.floor(spot[1] * (fieldW - wall) / wall) * wall
			local y = math.floor(spot[2] * (fieldH - wall) / wall) * wall
			GameHud.sprite(field, SHEET, "wallBlockMoss", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wall, wall), ZIndex = 7 })
		end

		local pool: { ImageLabel } = {}
		local named: { [ImageLabel]: string } = {} -- the sprite each label shows now, so a frame writes only what changed
		local function show(img: ImageLabel, name: string)
			if named[img] ~= name then
				named[img] = name
				GameHud.setSprite(img, SHEET, name)
			end
		end
		local fruitSprite = GameHud.sprite(field, SHEET, "apple", { Name = "Fruit", Visible = false, ZIndex = 4 })

		local sim: Sim.State? = nil
		local startAt = math.huge
		local running = false
		local finished = false
		local crashShown = false
		local acc = 0
		local lastStepAt = 0
		local lastStepAte = false
		local snapshot: Snapshot? = nil
		local prevBody: { number } = {}
		local queue: { string } = {}
		local deathAt: number? = nil
		local progressAcc = 0
		-- juice only (reads the sim, never feeds it)
		local chain = 0
		local lastEatStep = -1000
		local lastSqueeze = -100
		local shownFruit, shownBest = -1, -1

		local function cellXY(index: number, n: number): (number, number)
			return (index - 1) % n, (index - 1) // n
		end

		local function report(payload: any)
			ctx.send(payload)
		end

		-- A cell's centre in the field's pixels (for the pop and the words).
		local function centreOf(c: number, n: number): Vector2
			local cx, cy = cellXY(c, n)
			return Vector2.new(originX + (cx + 0.5) * cell, originY + (cy + 0.5) * cell)
		end

		-- The head ended a step beside a part of its own body (not the neck): a squeeze, worth a word now and then.
		local function squeezed(s: Sim.State): boolean
			local n = s.n
			local hx, hy = cellXY(s.body[1], n)
			for k = 3, #s.body do
				local bx, by = cellXY(s.body[k], n)
				if math.abs(bx - hx) + math.abs(by - hy) == 1 then
					return true
				end
			end
			return false
		end

		local function breakChain()
			if chain > 0 then
				shell:streak(0)
				chain = 0
			end
		end

		-- A fruit was eaten: the pop, burst and sound of the shell, the chain, and the speed-up word.
		local function onEat(s: Sim.State)
			shell:score(1, centreOf(s.body[1], s.n), 0, 1)
			if s.step - lastEatStep <= T.ChainSteps then
				chain += 1
			else
				breakChain()
				chain = 1
			end
			lastEatStep = s.step
			shell:streak(chain)
			if s.fruit % Config.Snake.SpeedUpEvery == 0 then
				shell:flash(GameCopy.snake.faster, P.Sun)
			end
		end

		local function doStep()
			local s = sim :: Sim.State
			local snap = { body = table.clone(s.body), dir = s.dir, step = s.step }
			snapshot = snap
			prevBody = snap.body
			local turn = table.remove(queue, 1)
			local dirBefore = s.dir
			lastStepAte = Sim.step(s, turn)
			if lastStepAte then
				onEat(s)
			elseif not s.dead and squeezed(s) and os.clock() - lastSqueeze >= T.SqueezeSeconds then
				lastSqueeze = os.clock()
				shell:nearMiss(centreOf(s.body[1], s.n))
			end
			lastStepAt = os.clock()
			if s.dir ~= dirBefore then
				report({ turn = { step = s.step, dir = s.dir } })
			end
			if s.dead then
				deathAt = os.clock()
			end
		end

		-- Re-runs the last step with a new direction (grace window).
		local function rewindWith(dir: string): boolean
			local s = sim :: Sim.State
			local snap = snapshot
			if not snap or lastStepAte or s.dir ~= snap.dir or not Sim.canTurn(snap.dir, dir) then
				return false
			end
			if os.clock() - lastStepAt > GRACE * s.interval then
				return false
			end
			local wasDead = s.dead
			s.body = table.clone(snap.body)
			s.dir = snap.dir
			s.step = snap.step
			s.dead = false
			deathAt = nil
			lastStepAte = Sim.step(s, dir)
			report({ turn = { step = s.step, dir = s.dir } })
			if lastStepAte then
				onEat(s)
			elseif wasDead and not s.dead then
				shell:nearMiss(centreOf(s.body[1], s.n)) -- a late turn that saved the snake from a crash
			end
			if s.dead then
				deathAt = os.clock()
			end
			return true
		end

		local function steer(dir: string)
			local s = sim
			if not s or finished then
				return
			end
			if running and #queue == 0 and rewindWith(dir) then
				return
			end
			local lastDir = queue[#queue] or s.dir
			if #queue < 2 and Sim.canTurn(lastDir, dir) then
				table.insert(queue, dir)
			end
		end

		local function render()
			local s = sim
			if not s then
				return
			end
			local n = s.n
			local alpha = if running and not s.dead then math.clamp((os.clock() - lastStepAt) / s.interval, 0, 1) else 1
			local count = #s.body
			for k, c in s.body do
				local f = pool[k]
				if not f then
					f = GameHud.sprite(field, SHEET, "bodyA", { Name = "Segment", Size = UDim2.fromOffset(cellPx, cellPx), ZIndex = if k == 1 then 5 else 3 })
					named[f] = "bodyA"
					pool[k] = f
				end
				local x1, y1 = cellXY(c, n)
				local x0, y0 = cellXY(prevBody[k] or c, n)
				local x = x0 + (x1 - x0) * alpha
				local y = y0 + (y1 - y0) * alpha
				f.Position = UDim2.fromOffset(originX + math.floor(x * cell + 0.5), originY + math.floor(y * cell + 0.5))
				local name
				if k == 1 then
					name = HEADS[s.dir]
				elseif k == count then
					-- the tail's tip points away from the segment in front of it
					local px, py = cellXY(s.body[k - 1], n)
					local tx, ty = cellXY(c, n)
					local dx, dy = tx - px, ty - py
					name = TAILS[if dx > 0 then "R" elseif dx < 0 then "L" elseif dy > 0 then "D" else "U"]
				else
					name = if k % 2 == 0 then "bodyA" else "bodyB"
				end
				show(f, name)
				local fade = if s.dead then 0.5 else 0
				if f.ImageTransparency ~= fade then
					f.ImageTransparency = fade
				end
				if not f.Visible then
					f.Visible = true
				end
			end
			for k = count + 1, #pool do
				if pool[k].Visible then
					pool[k].Visible = false
				end
			end
			fruitSprite.Visible = s.fruitCell > 0
			if s.fruitCell > 0 then
				local fx, fy = cellXY(s.fruitCell, n)
				-- the fruit bobs one art pixel up and down, in whole steps (still under reduced motion and in gate mode)
				local bob = if not UI.reducedMotion() and not GateClock.frozen() and math.floor(os.clock() * 2.5) % 2 == 0 then 3 else 0
				show(fruitSprite, FRUITS[s.fruit % #FRUITS + 1])
				fruitSprite.Size = UDim2.fromOffset(cellPx, cellPx)
				fruitSprite.Position = UDim2.fromOffset(originX + math.floor(fx * cell + 0.5), originY + math.floor(fy * cell + 0.5) - bob)
			end
			if s.fruit ~= shownFruit or math.max(bestFruit, s.fruit) ~= shownBest then
				shownFruit, shownBest = s.fruit, math.max(bestFruit, s.fruit)
				shell:setStat("score", shownFruit)
				shell:setStat("best", shownBest)
			end
			-- The crash is final only once the grace window has passed (a late turn can still save the snake), so the word, the sound and
			-- the end of the chain wait for `finished`.
			if s.dead and finished and not crashShown then
				crashShown = true
				breakChain()
				if s.fruit > bestFruit then
					bestFruit = s.fruit
					shell:flash(GameCopy.snake.newBest, P.Sun)
				else
					shell:flash(GameCopy.snake.crashed, P.Red)
				end
			end
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = sim
			if not s or finished then
				return
			end
			if not running and os.clock() >= startAt then
				running = true
				lastStepAt = os.clock()
				shell:flash(GameCopy.countdown[#GameCopy.countdown], P.Lime)
			end
			if running then
				if deathAt then
					-- Wait out the grace window before the crash is final.
					if os.clock() - deathAt > GRACE * s.interval then
						finished = true
						Sfx.play("Stun", 0.6)
						report({ done = s.step })
					end
				else
					acc += dt
					while acc >= s.interval and not s.dead do
						acc -= s.interval
						doStep()
					end
					progressAcc += dt
					if progressAcc >= PROGRESS_INTERVAL then
						progressAcc = 0
						-- The newest step can still change, so report one less.
						report({ progress = s.step - 1 })
					end
				end
			end
			render()
		end)

		local keyList = {}
		for k in KEYS do
			table.insert(keyList, k)
		end
		ContextActionService:BindActionAtPriority("SnakeSteer", function(_, state, input)
			if state == Enum.UserInputState.Begin then
				local dir = KEYS[input.KeyCode]
				if dir then
					steer(dir)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))

		-- Swipes anywhere on the screen (the shell's panel), so a thumb never has to find the lawn
		local swipeStart: Vector2? = nil
		local c1 = shell.panel.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				swipeStart = Vector2.new(input.Position.X, input.Position.Y)
			end
		end)
		local c2 = UserInputService.InputChanged:Connect(function(input)
			-- Turn as soon as the finger has moved far enough, not on release.
			if swipeStart and input.UserInputType == Enum.UserInputType.Touch then
				local delta = Vector2.new(input.Position.X, input.Position.Y) - swipeStart
				if delta.Magnitude >= 24 then
					swipeStart = Vector2.new(input.Position.X, input.Position.Y)
					if math.abs(delta.X) > math.abs(delta.Y) then
						steer(if delta.X > 0 then "R" else "L")
					else
						steer(if delta.Y > 0 then "D" else "U")
					end
				end
			end
		end)
		local c3 = UserInputService.InputEnded:Connect(function(input)
			if swipeStart and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
				local delta = Vector2.new(input.Position.X, input.Position.Y) - swipeStart
				swipeStart = nil
				if delta.Magnitude >= 20 then
					if math.abs(delta.X) > math.abs(delta.Y) then
						steer(if delta.X > 0 then "R" else "L")
					else
						steer(if delta.Y > 0 then "D" else "U")
					end
				end
			end
		end)

		shell:setStat("score", 0)
		shell:setStat("best", bestFruit)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.seed and not sim then
					local newSim = Sim.new(data.seed)
					sim = newSim
					prevBody = table.clone(newSim.body)
					startAt = os.clock() + (data.countdown or 1.5)
					-- the intro card holds until the server's countdown is nearly over; the game starts at startAt either way
					shell:intro({ device = device, digits = false })
					render()
				end
			end,
			destroy = function()
				conn:Disconnect()
				ContextActionService:UnbindAction("SnakeSteer")
				c1:Disconnect()
				c2:Disconnect()
				c3:Disconnect()
			end,
		}
	end,
}
