--!nonstrict
-- Bagel Tennis on the retro arcade shell (card arcade-live-finish, R-0033, R-0024). Player 1's paddle is on the left. Move with W/S or
-- the arrow keys, or drag anywhere on the screen. The station is the air hockey table: the shell's stage draws the table, so the
-- court here is see-through and holds only the paddles, the bagel, its trail and the juice. A bagel that scores flies on into the
-- table's goal slot (drawn by the stage at the screen's end), so the goal is where the table says it is.
--
-- The client runs the same ball physics as the server (Shared.Sim.Volley), so bounces happen on screen at the moment they occur. Each
-- server update corrects the ball, and any difference is blended away over a few frames instead of snapping. The send path (one
-- `{ y }` payload at 30 Hz) is unchanged.
--
-- My paddle is cyan and the other one red whichever side I sit on, the same colours as the two score tabs (paddle icon plus digit).
-- Feedback: every paddle hit sparks and sounds; a rally pops "x3", "x5"... at the tiers; a hard edge hit shows the smash star; a point
-- bursts, pops +1, flashes who scored and counts the serve in (3, 2, 1). Nothing blinks; reduced motion keeps the lit frames only.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Volley = require(Shared.Sim.Volley)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local GameFxRules = require(Shared.GameFxRules)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)
local Arcade = require(script.Parent.Arcade)

local C = Config.SpellVolley
local H = Config.ArcadeHud
local P = ArcadePalette
local SHEET = "rbagel"
local TRAIL_DOTS = Config.GameShell.TrailDots
local SNAP_DISTANCE = 25 -- larger corrections (a new serve) snap instead of blending
local BLEND_RATE = 12 -- how fast prediction errors fade, per second
local SMASH_RETURNS = 5 -- a hit this far into a rally, near a paddle's end, shows the smash star
local EDGE_SHARE = 0.35 -- "near a paddle's end": more than this share of the paddle's height from its middle
-- The bagel's trail warms with the rally: cream, then yellow, orange, red, pink, violet at each rally tier.
local TRAIL_COLORS = { P.Paper, P.Sun, P.Orange, P.Red, P.Pink, P.Violet }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local other = 3 - you
		local paddleSprite = { [you] = "paddleCyanV", [other] = "paddleRedV" }
		local field = shell.layout.field
		local court = UI.make("Frame", {
			Name = "Court",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = shell.body,
		})

		-- whole-number scale of the pixel art for this court, so the sprites stay crisp
		local artScale = 1
		local function pxPerUnit(): (number, number)
			return court.AbsoluteSize.X / C.Width, court.AbsoluteSize.Y / C.Height
		end

		local paddles: { ImageLabel } = {}
		for i = 1, 2 do
			paddles[i] = GameHud.sprite(court, SHEET, paddleSprite[i], {
				Name = "Paddle" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(if i == 1 then C.PaddleInset / C.Width else 1 - C.PaddleInset / C.Width, 0.5),
				ZIndex = 5,
			})
		end

		-- The bagel: two frames of the sprite swap as it travels, so it turns in whole pixels (no rotated pixel art).
		local bagel = GameHud.sprite(court, SHEET, "bagel", { Name = "Bagel", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 6 })
		-- Trail: a pool of squares reused in turn, none with reduced motion.
		local trail: { ImageLabel } = {}
		local trailNext = 1
		if not UI.reducedMotion() then
			for k = 1, TRAIL_DOTS do
				trail[k] = GameHud.sprite(court, SHEET, "centerDash", {
					Name = "Trail" .. k,
					AnchorPoint = Vector2.new(0.5, 0.5),
					ImageTransparency = 1,
					ZIndex = 4,
				})
			end
		end

		local function sizeArt()
			local ux, uy = pxPerUnit()
			artScale = math.max(1, math.floor(ux / 2.8 + 0.5))
			local paddleH = math.floor(C.PaddleHeight * uy / 3 + 0.5) * 3
			for i = 1, 2 do
				paddles[i].Size = UDim2.fromOffset(9 * artScale, paddleH)
			end
			bagel.Size = UDim2.fromOffset(24 * artScale, 24 * artScale)
			for _, dot in trail do
				dot.Size = UDim2.fromOffset(6 * artScale, 6 * artScale)
			end
		end
		sizeArt()
		local resizeConn = court:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeArt)

		-- Both score tabs start at 0.
		shell:setStat("mine", 0)
		shell:setStat("theirs", 0)

		-- the drag zone is the whole screen, so a thumb never has to find the table
		local control = Arcade.control(
			shell.body,
			"Y",
			C.Height,
			C.PaddleSpeed,
			C.Height / 2,
			{ Enum.KeyCode.W, Enum.KeyCode.Up },
			{ Enum.KeyCode.S, Enum.KeyCode.Down },
			shell.panel
		)
		local paddleY = { C.Height / 2, C.Height / 2 }
		local ball: Volley.Ball? = nil
		local offset = Vector2.zero -- display correction being blended away
		local out = false -- ball left the court; wait for the next serve
		local lastTotal = 0
		local lastScores = { 0, 0 }
		local trailClock = 0
		local travel = 0 -- distance the bagel has covered, for its turning frames
		local rally = 0 -- paddle hits since the serve
		local alive = true

		-- A point in the court's units as a point in the shell's panel (for the pops and words).
		local function panelPoint(x: number, y: number): Vector2
			local ux, uy = pxPerUnit()
			return Vector2.new(field.x + x * ux, field.y + y * uy)
		end

		-- A held frame of a sprite at a court point: the hit spark and the smash star. Static, so reduced motion needs no change.
		local function flashSprite(name: string, x: number, y: number, seconds: number)
			local spark = GameHud.sprite(court, SHEET, name, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 8 }, artScale)
			local ux, uy = pxPerUnit()
			spark.Position = UDim2.fromOffset(math.floor(x * ux / 3) * 3, math.floor(y * uy / 3) * 3)
			spark:SetAttribute("IntendedOverlap", "hit spark over the court")
			task.delay(seconds, function()
				if spark:IsDescendantOf(game) then
					spark:Destroy()
				end
			end)
		end

		-- The bagel that scored flies on from where the sim lost it into the goal slot at the table's end (a few whole steps).
		local function flyIntoGoal(scorer: number)
			if not ball then
				return
			end
			local ux, uy = pxPerUnit()
			local screen = shell.layout.screen
			local from = Vector2.new(math.clamp(ball.pos.X, 0, C.Width) * ux, math.clamp(ball.pos.Y, 0, C.Height) * uy)
			local toX = if scorer == 1 then court.AbsoluteSize.X + (screen.x + screen.w - field.x - field.w) - 12 else -(field.x - screen.x) + 12
			local slope = if ball.vel.X ~= 0 then ball.vel.Y / math.abs(ball.vel.X) else 0
			local toY = math.clamp(from.Y + slope * math.abs(toX - from.X), court.AbsoluteSize.Y / 2 - 21, court.AbsoluteSize.Y / 2 + 21)
			local ghost = GameHud.sprite(court, SHEET, "bagel", { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6 }, artScale)
			ghost:SetAttribute("IntendedOverlap", "scoring bagel flying into the goal slot")
			GameFx.steps(ghost, UDim2.fromOffset(from.X, from.Y), UDim2.fromOffset(toX, toY), 4, 0.24, function()
				if ghost:IsDescendantOf(game) then
					ghost:Destroy()
				end
			end)
		end

		local function onBounce(kind: string)
			if kind ~= "paddle" then
				Sfx.play("WallBounce", 0.35)
				return
			end
			Sfx.play("PaddleHit", 0.8, 0.95 + math.random() * 0.1)
			if not ball then
				return
			end
			rally += 1
			local pos = ball.pos
			local side = if pos.X < C.Width / 2 then 1 else 2
			flashSprite("hitSpark", pos.X, pos.Y, 0.12)
			local edge = math.abs(pos.Y - paddleY[side]) > C.PaddleHeight * EDGE_SHARE
			if edge and rally >= SMASH_RETURNS and ball.speed >= C.StartSpeed * C.SpeedUpPerReturn ^ SMASH_RETURNS then
				flashSprite("smashStar", pos.X, pos.Y, 0.15)
				GameFx.nudge(shell.body, if side == 1 then 1 else -1, 0)
			end
			local event = GameFxRules.streakEvent(rally - 1, rally, H.Streak.Tiers, math.huge)
			if event == "up" then
				GameFx.sound("ComboUp")
				local at = panelPoint(pos.X, pos.Y)
				GameFx.pop(shell.panel, "x" .. tostring(rally), Vector2.new(at.X, at.Y - 24), P.Orange)
			end
		end

		-- The serve count: 3, 2, 1 over the table while the server waits ServeDelay, one beep each.
		local function countServe()
			local steps = 3
			task.spawn(function()
				for n = 1, steps do
					if not alive then
						return
					end
					local at = Vector2.new(field.x + field.w / 2, field.y + math.floor(field.h * 0.6 / 3) * 3)
					local word = GameFx.word(shell.panel, GameCopy.countdown[n], at, P.Sun, C.ServeDelay / steps)
					word:SetAttribute("IntendedOverlap", "serve count over the table")
					GameFx.sound("NearMiss")
					task.wait(C.ServeDelay / steps)
				end
			end)
		end

		-- The intro card holds the server's first ServeDelay (the `hold` passed to the intro, not a second number), and the client mounts one network trip after
		-- the server started: the bagel stays hidden (no trail) until the card is gone, so the first serve is never played under it.
		local introCard: Instance? = nil
		local function introUp(): boolean
			return introCard ~= nil and introCard:IsDescendantOf(game)
		end
		local sendAcc, lastSent = 0, -1
		local conn = RunService.RenderStepped:Connect(function(dt)
			control.step(dt)
			local half = C.PaddleHeight / 2
			local target = math.clamp(control.value, half, C.Height - half)
			paddleY[you] = Arcade.approach(paddleY[you], target, C.PaddleSpeed, dt)
			sendAcc += dt
			if sendAcc >= 1 / 30 and target ~= lastSent then
				sendAcc = 0
				lastSent = target
				ctx.sendArcade({ y = target })
			end

			if ball and not out then
				if Volley.advance(ball, dt, paddleY, onBounce) then
					out = true
					rally = 0
				end
			end
			offset *= math.exp(-BLEND_RATE * dt)
			if ball then
				local pos = ball.pos + offset
				bagel.Visible = not out and not introUp()
				bagel.Position = UDim2.fromScale(pos.X / C.Width, math.clamp(pos.Y, 0, C.Height) / C.Height)
				travel += dt * ball.vel.Magnitude
				GameHud.setSprite(bagel, SHEET, if math.floor(travel / 12) % 2 == 0 then "bagel" else "bagelSesame")
				trailClock += dt
				if not out and not introUp() and trailClock >= 0.03 and #trail > 0 then
					trailClock = 0
					local dot = trail[trailNext]
					trailNext = trailNext % #trail + 1
					local tier = 1
					for _, step in H.Streak.Tiers do
						if rally >= step then
							tier += 1
						end
					end
					dot.ImageColor3 = TRAIL_COLORS[math.min(tier, #TRAIL_COLORS)]
					dot.Position = bagel.Position
					dot.Size = UDim2.fromOffset(6 * artScale, 6 * artScale)
					dot.ImageTransparency = 0.45
					GameFx.tween(dot, 0.22, { ImageTransparency = 1, Size = UDim2.fromOffset(3, 3) })
				end
			end
			for i = 1, 2 do
				paddles[i].Position = UDim2.fromScale(paddles[i].Position.X.Scale, paddleY[i] / C.Height)
			end
		end)

		-- the intro card (three pictures: hit, first to N, your paddle is cyan) holds for the server's first serve delay, then the bagel flies
		introCard = shell:intro({
			device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys",
			points = C.PointsToWin,
			digits = false,
			hold = C.ServeDelay, -- the card is up exactly as long as the server waits before its first serve
		})

		return {
			onState = function(data: any)
				if data.scores then
					shell:setStat("mine", data.scores[you])
					shell:setStat("theirs", data.scores[other])
					local total = data.scores[1] + data.scores[2]
					if total > lastTotal and lastTotal >= 0 then
						Sfx.play("Point", 0.7)
						-- Who scored: the side whose count went up. The bagel went into the other side's goal.
						local scorer = if data.scores[1] > lastScores[1] then 1 else 2
						local mine = scorer == you
						local goalX = if scorer == 1 then 0.9 else 0.1
						flyIntoGoal(scorer)
						shell:score(1, Vector2.new(field.w * goalX, field.h / 2), if scorer == 1 then 1 else -1, 0, { other = not mine })
						shell:flash(string.upper(if mine then GameCopy.spellVolley.point else GameCopy.spellVolley.theirPoint), if mine then P.Cyan else P.Red)
						rally = 0
						if math.max(data.scores[1], data.scores[2]) < C.PointsToWin then
							countServe()
						end
					end
					lastScores = { data.scores[1], data.scores[2] }
					lastTotal = total
				end
			end,
			onFrame = function(frame: any)
				-- The opponent's paddle comes from the server; ours is local.
				paddleY[other] = if other == 1 then frame.p1 else frame.p2
				-- Where the server's ball is now, after network delay.
				local server: Volley.Ball = { pos = Vector2.new(frame.bx, frame.by), vel = Vector2.new(frame.vx, frame.vy), speed = frame.sp or C.StartSpeed }
				local lag = math.clamp(workspace:GetServerTimeNow() - frame.t, 0, 0.25)
				local scored = Volley.advance(server, lag, paddleY)
				-- Keep the visible position continuous: the gap between our
				-- prediction and the server becomes an offset that fades out.
				-- Big gaps (a new serve) snap instead.
				if ball and not out and (server.pos - ball.pos).Magnitude < SNAP_DISTANCE then
					offset += ball.pos - server.pos
				else
					offset = Vector2.zero
				end
				ball = server
				out = scored ~= nil
			end,
			destroy = function()
				alive = false
				resizeConn:Disconnect()
				conn:Disconnect()
				control.destroy()
			end,
		}
	end,
}
