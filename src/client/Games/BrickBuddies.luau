--!nonstrict
-- Brick Buddies on the retro arcade shell (card arcade-live-finish, R-0033, R-0024). Player 1's paddle stays on the left half, player 2's
-- on the right. One shared life: it's over when the last ball falls. Drag anywhere on the screen, or use A/D or the arrow keys.
--
-- Balls are predicted with the same physics as the server (Shared.Sim.Bricks), so bounces show the moment they happen. Server updates
-- correct each ball, and differences fade out instead of snapping. The send path (one `{ x }` payload at 30 Hz) is unchanged.
--
-- The field is the lit window in the stage's brick wall: a night sky with a few stars and a lit paddle lane. My paddle is cyan, my
-- partner's red. The heart tab counts the balls in play (the shared life ends when the last one falls); the flame counts bricks broken
-- in a row without losing a ball, and the ball's trail warms with it. Each tab shows only while it says something: the heart from two
-- balls on (a lone ball is the screen itself), the flame from a streak of two; when the heart is away the flame takes its place. Feedback: bricks shatter in shards, a break pops +N and sounds
-- BrickPop, a boom shows the smash star, "Saved!" when the last ball is caught at a paddle's edge, "High five!" when both paddles
-- return the same ball in a row, and a new level flashes its number. Nothing blinks; reduced motion keeps the lit frames only.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.Bricks)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
local Arcade = require(script.Parent.Arcade)

local C = Config.BrickBuddies
local H = Config.ArcadeHud
local P = ArcadePalette
local SHEET = "rbricks"
local ROW_SPRITES = { "brickRed", "brickOrange", "brickYellow", "brickGreen", "brickCyan", "brickPink", "brickViolet" }
-- Special bricks are pictured on the brick itself: three balls on steel (multi-ball), wide blue (wide paddle), flames (boom).
local SPECIAL_SPRITE = { [Sim.MULTI] = "brickSteel", [Sim.WIDE] = "brickWide", [Sim.BOOM] = "brickBoom" }
-- The colour of a brick's shards, by its sprite.
local BRICK_TINT = {
	brickRed = P.Red,
	brickOrange = P.Orange,
	brickYellow = P.Sun,
	brickGreen = P.Lime,
	brickCyan = P.Cyan,
	brickPink = P.Pink,
	brickViolet = P.Violet,
	brickSteel = P.Steel,
	brickWide = P.Blue,
	brickBoom = P.Orange,
}
local TRAIL_DOTS = Config.GameShell.TrailDots
local SNAP_DISTANCE = 25
local BLEND_RATE = 12
local STARS = 14 -- the field's stars (fixed places, so every device sees the same sky)
local SHARDS_PER_BRICK = 3
local MAX_SHARDS = 12 -- the most shards one server update makes
local FEEDBACK_GAP = 2.5 -- seconds between two "Saved!" or two "High five!" words
local FALL_GAP = 0.5 -- a ball seen falling twice within this is one fall
local SAVE_EDGE = 0.35 -- "caught at a paddle's edge": more than this share of the paddle's width from its middle
local BALL_PICTURE = 1.3 -- the ball is drawn this much bigger than its hit size

type Predicted = {
	pos: Vector2,
	vel: Vector2,
	offset: Vector2,
	charged: boolean,
	out: boolean,
	frame: ImageLabel,
	trail: { ImageLabel }?,
	trailNext: number?,
	lastHitter: number?,
}

-- A 9-sliced brick: the corners (a lit top-left edge, a dark bottom-right edge) keep their pixels while the middle stretches.
local function setBrick(img: ImageLabel, name: string)
	GameHud.setSprite(img, SHEET, name)
	img.ScaleType = Enum.ScaleType.Slice
	img.SliceScale = 1
	img.SliceCenter = Rect.new(6, 3, if name == "brickWide" then 42 else 18, 9)
end

-- The trail sprite of a streak: cream, then yellow, orange, red, pink at each tier of the streak.
local function trailName(streak: number): string
	local tier = 1
	for _, step in H.Streak.Tiers do
		if streak >= step then
			tier += 1
		end
	end
	return "trail" .. tostring(math.min(tier, 5))
end

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local other = 3 - you
		local paddleSprite = { [you] = "paddleCyan", [other] = "paddleRed" }
		local fieldRect = shell.layout.field
		local court = UI.make("Frame", {
			Name = "Court",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 3,
			Parent = shell.body,
		})
		local function pxPerUnit(): (number, number)
			return court.AbsoluteSize.X / C.Width, court.AbsoluteSize.Y / C.Height
		end

		-- The lit paddle lane under the bricks and a few stars: the field is brighter than the wall round it.
		local lane = UI.make("Frame", {
			Name = "Lane",
			BackgroundColor3 = P.Plum,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0, (C.PaddleY - 5) / C.Height),
			Size = UDim2.fromScale(1, (C.Height - C.PaddleY + 5) / C.Height),
			ZIndex = 3,
			Parent = court,
		})
		UI.make("Frame", {
			Name = "LaneEdge",
			BackgroundColor3 = P.Blue,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 3),
			ZIndex = 3,
			Parent = lane,
		})
		local seed = 7
		for i = 1, STARS do
			seed = (seed * 75 + 74) % 65537
			local x = seed / 65537
			seed = (seed * 75 + 74) % 65537
			local y = seed / 65537 * (C.PaddleY - 20) / C.Height
			UI.make("Frame", {
				Name = "Star" .. i,
				BackgroundColor3 = if i % 3 == 0 then P.Cyan else P.Paper,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				Position = UDim2.new(x, 0, y, 0),
				Size = UDim2.fromOffset(3, 3),
				ZIndex = 3,
				Parent = court,
			})
		end

		-- Bricks are rebuilt whenever a level brings a new grid size.
		local layout: Sim.Layout = Sim.layoutFor(1)
		local brickFrames: { ImageLabel } = {}
		local brickState: { number } = {}
		local multiDots: { [number]: { ImageLabel } } = {}
		local level = 0
		local streak = 0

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
			multiDots = {}
			layout = newLayout
			local bw, bh = 1 / layout.cols, layout.brickH / C.Height
			for row = 1, layout.rows do
				for col = 1, layout.cols do
					local i = (row - 1) * layout.cols + col
					local brick = GameHud.sprite(court, SHEET, "brickRed", {
						Name = "Brick" .. i,
						Size = UDim2.new(bw, -3, bh, -3),
						Position = UDim2.fromScale((col - 1) * bw, (C.BrickTop + (row - 1) * layout.brickH) / C.Height),
						Visible = false,
						ZIndex = 4,
					})
					setBrick(brick, "brickRed")
					brickFrames[i] = brick
					brickState[i] = 0
				end
			end
		end

		-- The three balls on a multi-ball brick, made when the first one appears.
		local function showMulti(i: number, on: boolean)
			local dots = multiDots[i]
			if not dots and on then
				dots = {}
				for k = 1, 3 do
					dots[k] = GameHud.sprite(brickFrames[i], SHEET, "ball", {
						Name = "Ball" .. k,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new((k - 0.5) / 3, 0, 0.5, -1),
						ZIndex = 5,
					})
				end
				multiDots[i] = dots
			end
			for _, dot in dots or {} do
				dot.Visible = on
			end
		end

		-- A broken brick throws a few shards in its colour; none with reduced motion.
		local function shards(i: number, tint: Color3, budget: number): number
			if UI.reducedMotion() or budget <= 0 then
				return 0
			end
			local center = Sim.cellCenter(layout, i)
			local ux, uy = pxPerUnit()
			local made = math.min(SHARDS_PER_BRICK, budget)
			for k = 1, made do
				local angle = (k / SHARDS_PER_BRICK) * math.pi * 2 + i
				local shard = GameHud.sprite(court, SHEET, "shard", { Position = UDim2.fromOffset(center.X * ux, center.Y * uy), ZIndex = 8 })
				shard.ImageColor3 = tint
				shard:SetAttribute("IntendedOverlap", "shard over the bricks")
				GameFx.tween(
					shard,
					0.3,
					{ Position = UDim2.fromOffset(center.X * ux + math.cos(angle) * 24, center.Y * uy + math.sin(angle) * 24 + 9), ImageTransparency = 1 }
				)
				task.delay(0.35, function()
					shard:Destroy()
				end)
			end
			return made
		end

		-- The smash star over the 3x3 blast, held a moment.
		local function explosion(cell: number)
			local center = Sim.cellCenter(layout, cell)
			local ux, uy = pxPerUnit()
			local star = GameHud.sprite(court, SHEET, "smashStar", {
				Name = "Blast",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(math.floor(center.X * ux / 3) * 3, math.floor(center.Y * uy / 3) * 3),
				ZIndex = 9,
			}, math.max(1, math.floor(3 * C.Width / layout.cols * ux / 45 + 0.5)))
			star:SetAttribute("IntendedOverlap", "blast star over the bricks")
			task.delay(0.2, function()
				star:Destroy()
			end)
			GameFx.nudge(shell.body, 0, 1)
			Sfx.play("Explosion", 0.5)
		end

		local paddles: { ImageLabel } = {}
		for i = 1, 2 do
			paddles[i] = GameHud.sprite(court, SHEET, paddleSprite[i], {
				Name = "Paddle" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then 0.25 else 0.75, C.PaddleY / C.Height),
				ZIndex = 5,
			})
		end

		local startX = if you == 1 then C.Width * 0.25 else C.Width * 0.75
		-- the drag zone is the whole screen, so a thumb never has to find the field
		local control = Arcade.control(
			shell.body,
			"X",
			C.Width,
			C.PaddleSpeed,
			startX,
			{ Enum.KeyCode.A, Enum.KeyCode.Left },
			{ Enum.KeyCode.D, Enum.KeyCode.Right },
			shell.panel
		)
		local paddleX = { C.Width * 0.25, C.Width * 0.75 }
		local paddleWidth = C.PaddleWidth
		local shownWidth = C.PaddleWidth
		local balls: { [number]: Predicted } = {}
		local sendAcc, lastSent = 0, -1
		local ballScale = 1 -- whole-number scale of the ball's pixels
		local paddleScale = 1
		local lastSave, lastFive, lastFall = -FEEDBACK_GAP, -FEEDBACK_GAP, -FALL_GAP
		local shownLife = -1
		-- The wall round the field carries two plaques with a use: LEVEL and BRICKS (how many are left). They sit in the side columns when
		-- there are some (the phone sideways, the tablet), else in the wall above and below the field (the upright phone).
		local screenRect = shell.layout.screen
		local columnW = fieldRect.x - screenRect.x
		local PLAQUE_W, PLAQUE_H = 114, 66
		local function plaqueAt(index: number): (number?, number?)
			if columnW >= PLAQUE_W + 12 then
				local x = if index == 1 then screenRect.x else fieldRect.x + fieldRect.w
				return x + math.floor((columnW - PLAQUE_W) / 6) * 3, math.floor((fieldRect.y + fieldRect.h / 2 - PLAQUE_H / 2) / 3) * 3
			end
			local bandTop = screenRect.y + H.Bar
			local freeTop = fieldRect.y - bandTop
			local bottomEdge = fieldRect.y + fieldRect.h
			local freeBottom = screenRect.y + screenRect.h - H.Bar - bottomEdge
			local x = fieldRect.x + math.floor((fieldRect.w - PLAQUE_W) / 6) * 3
			if index == 1 and freeTop >= PLAQUE_H + 12 then
				return x, bandTop + math.floor((freeTop - PLAQUE_H) / 6) * 3
			elseif index == 2 and freeBottom >= PLAQUE_H + 12 then
				return x, bottomEdge + math.floor((freeBottom - PLAQUE_H) / 6) * 3
			end
			return nil
		end
		local function plaque(index: number, word: string, color: Color3): { set: (any) -> () }?
			local x, y = plaqueAt(index)
			if not x then
				return nil
			end
			local frame = UI.make("Frame", {
				Name = word .. "Plaque",
				BackgroundColor3 = P.Void,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(PLAQUE_W, PLAQUE_H),
				ZIndex = 6,
				Parent = shell.panel,
			})
			frame:SetAttribute("IntendedOverlap", "plaque over the stage wall")
			UI.make("Frame", { Name = "Lip", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Parent = frame })
			local label = GameHud.text(frame, word, { x = 0, y = 9, w = PLAQUE_W, h = 24 }, color, "Center")
			label.front.ZIndex, label.shadow.ZIndex = 8, 7
			local digits = GameHud.digits(frame, (PLAQUE_W - 2 * 18) // 2, 36, 2)
			digits.frame.ZIndex = 8
			for _, d in digits.slots do
				d.ZIndex = 8
			end
			return {
				set = function(value: any)
					GameHud.setDigits(digits, value)
				end,
			}
		end
		local levelPlaque = plaque(1, string.upper(GameCopy.brickBuddies.level), P.Pink)
		local bricksPlaque = plaque(2, string.upper(GameCopy.brickBuddies.bricks), P.Sun)
		-- The heart tab (balls in play) shows from two balls; the flame tab takes its place while the heart is away, so the corner never
		-- holds a gap or two counters that say the same thing.
		local lifeTab, flameTab = shell.stats.life, shell.stats.streak
		local lifeHome = lifeTab and lifeTab.frame.Position
		local flameHome = flameTab and flameTab.frame.Position
		local function showLifeTab(shown: boolean)
			if lifeTab then
				lifeTab.frame.Visible = shown
			end
			if flameTab and lifeHome and flameHome then
				flameTab.frame.Position = if shown then flameHome else lifeHome
			end
		end
		showLifeTab(false)

		local function sizeBall(frame: ImageLabel)
			frame.Size = UDim2.fromOffset(9 * ballScale, 9 * ballScale)
		end
		local function sizeArt()
			local ux = pxPerUnit()
			ballScale = math.max(1, math.floor(C.BallRadius * 2 * ux * BALL_PICTURE / 9 + 0.5))
			paddleScale = math.max(1, math.floor(ux / 2.5 + 0.5))
			for _, b in balls do
				sizeBall(b.frame)
			end
		end
		sizeArt()
		court:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeArt)

		local function ballFrame(): ImageLabel
			local frame = GameHud.sprite(court, SHEET, "ball", { Name = "Ball", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6 })
			sizeBall(frame)
			return frame
		end

		-- A point in the court's units as a point in the field's pixels (what the shell's score and near-miss calls take).
		local function fieldPoint(pos: Vector2): Vector2
			local ux, uy = pxPerUnit()
			return Vector2.new(pos.X * ux, pos.Y * uy)
		end

		-- A paddle returned `b`: remember who, and name the co-op beat or the save.
		local function onPaddle(b: Predicted)
			local hitter = if math.abs(b.pos.X - paddleX[1]) <= math.abs(b.pos.X - paddleX[2]) then 1 else 2
			local now = os.clock()
			Sfx.play("PaddleHit", 0.7, 0.9 + math.random() * 0.15)
			if b.lastHitter and b.lastHitter ~= hitter and now - lastFive >= FEEDBACK_GAP then
				lastFive = now
				local word = GameFx.word(
					shell.panel,
					string.upper(GameCopy.brickBuddies.highFive),
					Vector2.new(fieldRect.x + fieldRect.w / 2, fieldRect.y + math.floor(fieldRect.h * 0.55 / 3) * 3),
					P.Pink
				)
				word:SetAttribute("IntendedOverlap", "high five over the field")
				GameFx.sound("ComboUp")
			end
			b.lastHitter = hitter
			-- the last ball in play, caught at the edge of a paddle: "Saved!"
			local live = 0
			for _, o in balls do
				if not o.out then
					live += 1
				end
			end
			if live == 1 and math.abs(b.pos.X - paddleX[hitter]) > paddleWidth * SAVE_EDGE and now - lastSave >= FEEDBACK_GAP then
				lastSave = now
				shell:nearMiss(fieldPoint(b.pos))
			end
		end

		local function onFall()
			local now = os.clock()
			if now - lastFall < FALL_GAP then
				return
			end
			lastFall = now
			Sfx.play("Denied", 0.5) -- a ball is lost
			if streak > 0 then
				streak = 0
				shell:streak(0)
			end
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
							onPaddle(b)
						elseif event == "fell" then
							b.out = true
							onFall()
							break
						end
					end
				end
				b.offset *= math.exp(-BLEND_RATE * dt)
				local pos = b.pos + b.offset
				b.frame.Visible = not b.out
				b.frame.Position = UDim2.fromScale(math.clamp(pos.X, 0, C.Width) / C.Width, pos.Y / C.Height)
				-- A short fading trail behind each ball: TRAIL_DOTS squares reused in turn, warmer with the streak (none with reduced motion)
				if not b.out and spawnTrail and not UI.reducedMotion() then
					if not b.trail then
						b.trail = {}
						b.trailNext = 1
						for k = 1, TRAIL_DOTS do
							b.trail[k] = GameHud.sprite(
								court,
								SHEET,
								"trail1",
								{ Name = "Trail", AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 1, ZIndex = 4 }
							)
						end
					end
					local dot = b.trail[b.trailNext]
					b.trailNext = b.trailNext % TRAIL_DOTS + 1
					GameHud.setSprite(dot, SHEET, trailName(streak))
					dot.Position = b.frame.Position
					dot.Size = b.frame.Size
					dot.ImageTransparency = 0.4
					GameFx.tween(dot, 0.25, { ImageTransparency = 1, Size = UDim2.fromOffset(3, 3) })
				end
				b.frame.ImageColor3 = if b.charged then P.Orange else P.Paper
			end

			shownWidth += (paddleWidth - shownWidth) * math.min(1, dt * 10)
			local ux = pxPerUnit()
			for i = 1, 2 do
				paddles[i].Size = UDim2.fromOffset(math.floor(shownWidth * ux / 3 + 0.5) * 3, 9 * paddleScale)
				paddles[i].Position = UDim2.fromScale(paddleX[i] / C.Width, C.PaddleY / C.Height)
			end
		end)

		-- the intro card (catch, don't drop, break bricks) holds for the first launch delay
		shell:intro({ device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys", digits = false })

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
					local broken, sumX, sumY, shardBudget = 0, 0, 0, MAX_SHARDS
					for i, b in brickFrames do
						local v = data.bricks[i] or 0
						if not newLevel and brickState[i] ~= Sim.EMPTY and v == Sim.EMPTY then
							broken += 1
							local center = Sim.cellCenter(layout, i)
							sumX += center.X
							sumY += center.Y
							local name = SPECIAL_SPRITE[brickState[i]] or rowSprite(i)
							shardBudget -= shards(i, BRICK_TINT[name] or P.Paper, shardBudget)
						end
						brickState[i] = v
						b.Visible = v ~= Sim.EMPTY
						if v ~= Sim.EMPTY then
							setBrick(b, SPECIAL_SPRITE[v] or rowSprite(i))
							showMulti(i, v == Sim.MULTI)
						end
					end
					if bricksPlaque then
						local left = 0
						for _, v in brickState do
							if v ~= Sim.EMPTY then
								left += 1
							end
						end
						bricksPlaque.set(left)
					end
					if broken > 0 then
						-- the scoring event: +N pop, burst, BrickPop and the nudge; then the streak in a row
						shell:score(broken, fieldPoint(Vector2.new(sumX / broken, sumY / broken)), 0, 1)
						streak += broken
						shell:streak(streak)
					end
				end
				if data.level then
					if level > 0 and newLevel then
						GameFx.sound("Fanfare")
						shell:flash(string.upper(GameCopy.level(data.level)), P.Sun)
					end
					level = data.level
					if levelPlaque then
						levelPlaque.set(level)
					end
				end
			end,
			onFrame = function(frame: any)
				paddleX[other] = if other == 1 then frame.p1 else frame.p2
				paddleWidth = frame.w or C.PaddleWidth
				local lag = math.clamp(workspace:GetServerTimeNow() - frame.t, 0, 0.25)
				local world = { bricks = brickState, layout = layout, paddleX = paddleX, paddleWidth = paddleWidth }
				local seen: { [number]: boolean } = {}
				local count = 0
				for _, data in frame.balls do
					local id = data[1]
					seen[id] = true
					count += 1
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
						for _, dot in b.trail or {} do
							dot:Destroy()
						end
						balls[id] = nil
					end
				end
				-- the heart tab: balls in play (the shared life ends with the last one)
				local life = math.min(count, 9)
				if life ~= shownLife then
					shownLife = life
					shell:setStat("life", life)
					showLifeTab(life >= 2)
				end
			end,
			destroy = function()
				conn:Disconnect()
				control.destroy()
			end,
		}
	end,
}
