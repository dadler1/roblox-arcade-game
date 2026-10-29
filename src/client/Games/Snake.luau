--!nonstrict
-- Snake on a 20x20 grid. Arrow keys / WASD, or swipe on the screen.
--
-- The game runs here on the player's device using Shared.Sim.Snake, so turns
-- respond instantly. Every turn is reported to the server, which replays the
-- game to confirm the score.
--
-- Grace window: a turn pressed just after a step (before the snake has
-- visibly moved far into the new square) is applied to that step instead of
-- the next one, including a step that would have crashed.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Sim = require(Shared.Sim.Snake)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local SNAKE = Color3.fromRGB(90, 230, 140)
local HEAD = Color3.fromRGB(190, 255, 120)
local FRUIT = Color3.fromRGB(255, 90, 120)
local CRASH = Color3.fromRGB(255, 80, 80)
local GRACE = 0.45 -- fraction of a step during which a late turn still counts
local PROGRESS_INTERVAL = 0.3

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

type Snapshot = { body: { number }, dir: string, step: number }

return {
	mount = function(shell: any, ctx: any)
		local field = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(16, 22, 30),
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(6), UI.stroke(Color3.fromRGB(80, 255, 140), 3) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = field })

		local pool: { Frame } = {}
		local fruitFrame = UI.make("Frame", { BackgroundColor3 = FRUIT, BorderSizePixel = 0, Visible = false, Parent = field }, { UI.corner(999) })

		local sim: Sim.State? = nil
		local startAt = math.huge
		local running = false
		local finished = false
		local acc = 0
		local lastStepAt = 0
		local lastStepAte = false
		local snapshot: Snapshot? = nil
		local prevBody: { number } = {}
		local queue: { string } = {}
		local deathAt: number? = nil
		local progressAcc = 0

		local function cellXY(cell: number, n: number): (number, number)
			return (cell - 1) % n, (cell - 1) // n
		end

		local function report(payload: any)
			ctx.send(payload)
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
				Sfx.play("BrickPop", 0.35, 1.15 + math.random() * 0.1)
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
			s.body = table.clone(snap.body)
			s.dir = snap.dir
			s.step = snap.step
			s.dead = false
			deathAt = nil
			lastStepAte = Sim.step(s, dir)
			report({ turn = { step = s.step, dir = s.dir } })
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
			for k, cell in s.body do
				local f = pool[k]
				if not f then
					f = UI.make(
						"Frame",
						{ BorderSizePixel = 0, Size = UDim2.fromScale(0.9 / n, 0.9 / n), AnchorPoint = Vector2.new(0.5, 0.5), Parent = field },
						{ UI.corner(4) }
					)
					pool[k] = f
				end
				local x1, y1 = cellXY(cell, n)
				local x0, y0 = cellXY(prevBody[k] or cell, n)
				local x = x0 + (x1 - x0) * alpha
				local y = y0 + (y1 - y0) * alpha
				f.Position = UDim2.fromScale((x + 0.5) / n, (y + 0.5) / n)
				f.Size = UDim2.fromScale(0.9 / n, 0.9 / n)
				f.BackgroundColor3 = if s.dead then CRASH elseif k == 1 then HEAD else SNAKE
				f.ZIndex = if k == 1 then 3 else 2
				f.Visible = true
			end
			for k = #s.body + 1, #pool do
				pool[k].Visible = false
			end
			fruitFrame.Visible = s.fruitCell > 0
			if s.fruitCell > 0 then
				local fx, fy = cellXY(s.fruitCell, n)
				fruitFrame.Size = UDim2.fromScale(0.7 / n, 0.7 / n)
				fruitFrame.Position = UDim2.fromScale((fx + 0.15) / n, (fy + 0.15) / n)
			end
			shell:setStatus(if running or s.dead then ("Fruit: %d"):format(s.fruit) else "Get ready…")
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = sim
			if not s or finished then
				return
			end
			if not running and os.clock() >= startAt then
				running = true
				lastStepAt = os.clock()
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

		-- Swipes anywhere on the field
		local swipeStart: Vector2? = nil
		local c1 = field.InputBegan:Connect(function(input)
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

		shell:setFooter("Arrow keys / WASD, or swipe. 1 ticket per 4 fruit.")
		shell:setStatus("Get ready…")

		return {
			onState = function(data: any)
				if data.seed and not sim then
					local newSim = Sim.new(data.seed)
					sim = newSim
					prevBody = table.clone(newSim.body)
					startAt = os.clock() + (data.countdown or 1.5)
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
