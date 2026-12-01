--!nonstrict
-- Snack Tray Tilt on the retro arcade shell (R-0073): a silver tray seen from above, three snacks and three holes. Player 1 (SIDES) tilts it
-- left and right, player 2 (ENDS) toward and away; each screen shows only that player's two pads (the shell's PadL and PadR). Seat 2 sees
-- the tray turned half a round (TrayTiltLayout.toScreen), so UP is up on their own screen. The two edges you tilt are bright and carry a
-- cream notch; your pal's edges are dim until the pal pushes. One pixel grid, no gradients, no round shapes; no red and no buzzer.
--
-- The SERVER decides every fit, fall and clear (Shared.Sim.TrayTilt). This screen sends a tilt (-1, 0 or 1) when a pad or key goes down
-- or up and moves the snacks between server frames with Sim.move (the same rule), so the tray answers a press at once. Server frames
-- replace the snacks every 1/15 s; fits, falls and clears come only from the server's messages.
--
-- Controls: hold a pad, or A and D (SIDES), W and S (ENDS). The Leave key is the way out.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.TrayTilt)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local TrayTiltLayout = require(Shared.TrayTiltLayout)
local Sfx = require(script.Parent.Parent.Sfx)
local GameArt = require(script.Parent.Parent.GameArt)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)

local C = Config.SnackTray
local P = ArcadePalette
local COPY = GameCopy.snackTray
local SHEET = "rtray"
local SNACK_COLORS = { P.Pink, P.Peach, P.Lime } -- a donut, a cookie, a gummy: each hole has the colour of its snack
local SNACK_NAMES = { "donut", "cookie", "gummy" }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local role = TrayTiltLayout.role(you)
		local roleColor = if you == 2 then P.Pink else P.Orange
		local palColor = if you == 2 then P.Orange else P.Pink
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local L = TrayTiltLayout.compute(fieldW, fieldH)
		local cell, AP = L.cell, L.ap

		if not ctx.seed then
			warn("[SnackTray] the match start carried no seed: the client builds the seed-1 trays, as the server does")
		end
		local seed = ctx.seed or 1
		local sim: any = nil -- the Sim state, once the server's start message arrived
		local alive = true
		local practice = false
		local held = { L = false, R = false }
		local sentDir = 0

		local field = UI.make("Frame", {
			Name = "Field",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})
		local function rect(name: string, x: number, y: number, w: number, h: number, color: Color3, z: number, parent: Instance?): Frame
			return UI.make("Frame", {
				Name = name,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, h),
				ZIndex = z,
				Parent = parent or field,
			})
		end
		local function label(name: string, text: string, x: number, y: number, w: number, color: Color3): TextLabel
			return UI.make("TextLabel", {
				Name = name,
				BackgroundTransparency = 1,
				Font = Enum.Font.Arcade,
				Text = text,
				TextColor3 = color,
				TextSize = Config.ArcadeHud.TextSize or 24,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, 28),
				ZIndex = 6,
				Parent = field,
			})
		end

		-- The tray: a silver plate on a grid of cells, with a frame of four edges.
		local tray = rect("Tray", L.x, L.y, L.size, L.size, P.Steel, 2)
		for r = 0, C.Size - 1 do
			for c = 0, C.Size - 1 do
				if (r + c) % 2 == 0 then
					rect("Cell", c * cell, r * cell, cell, cell, P.Plum, 2, tray).BackgroundTransparency = 0.82
				end
			end
		end
		-- The edges: own ones are bright with a cream notch, the pal's dim until the pal pushes. Seat 1 tilts the left and right edges.
		local EDGE = AP * 2
		local edgeRects = {
			{ x = -EDGE, y = 0, w = EDGE, h = L.size, axis = 1 },
			{ x = L.size, y = 0, w = EDGE, h = L.size, axis = 1 },
			{ x = 0, y = -EDGE, w = L.size, h = EDGE, axis = 2 },
			{ x = 0, y = L.size, w = L.size, h = EDGE, axis = 2 },
		}
		local edges = {}
		for i, e in edgeRects do
			local own = e.axis == role.axis
			edges[i] = { frame = rect("Edge" .. i, e.x, e.y, e.w, e.h, if own then roleColor else P.Plum, 3, tray), own = own, axis = e.axis }
			if own then
				local horizontal = e.w > e.h
				rect(
					"Notch",
					if horizontal then (e.w - 6 * AP) // 2 else 0,
					if horizontal then 0 else (e.h - 6 * AP) // 2,
					if horizontal then 6 * AP else e.w,
					if horizontal then e.h else 6 * AP,
					P.Paper,
					4,
					edges[i].frame
				)
			end
		end

		-- The holes and the snacks. A point of the sim (in cells) is a point on this player's screen (toScreen), in px.
		local function px(x: number, y: number): (number, number)
			local sx, sy = TrayTiltLayout.toScreen(you, x, y)
			return sx * cell, sy * cell
		end
		local holeFrames, snackFrames = {}, {}
		local art = math.max(AP, cell // 10) -- the art pixel of the snack sprites (8 x 8): a snack is 8 art pixels, a hole 10
		local body = 8 * art
		local hole = math.min(10 * art, cell)
		for k = 1, C.Snacks do
			local outline = rect("Hole" .. k, 0, 0, hole, hole, SNACK_COLORS[k], 3, tray)
			GameArt.drawn(outline, SHEET, "hole", { ap = art, ZIndex = 3, Position = UDim2.fromOffset((hole - body) // 2, (hole - body) // 2) })
			holeFrames[k] = outline
			local holder = rect("Snack" .. k, 0, 0, body, body, P.Void, 5, tray)
			holder.BackgroundTransparency = 1
			GameArt.drawn(holder, SHEET, SNACK_NAMES[k], { ap = art, ZIndex = 5 })
			snackFrames[k] = holder
		end
		local function place()
			for k = 1, C.Snacks do
				local hx, hy = px(sim.holes[k].x, sim.holes[k].y)
				holeFrames[k].Position = UDim2.fromOffset(math.floor(hx - hole / 2), math.floor(hy - hole / 2))
				local s = sim.snacks[k]
				local x, y = px(s.x, s.y)
				snackFrames[k].Position = UDim2.fromOffset(math.floor(x - body / 2), math.floor(y - body / 2))
				snackFrames[k].Visible = true
			end
			if sim.tilt then
				for _, e in edges do
					local pushing = sim.tilt[e.axis] ~= 0
					e.frame.BackgroundColor3 = if e.own then roleColor elseif pushing then palColor else P.Plum
				end
			end
		end

		-- The plaques: your role on the left, your pal on the right (BOT when the server steers the other axis).
		local plaqueW = math.max(L.x - 2 * AP, 0)
		local roleLabel = label("Role", role.word, AP, AP * 2, plaqueW, roleColor)
		local palLabel = label("Pal", string.upper(COPY.pal), L.x + L.size + AP, AP * 2, plaqueW, palColor)
		roleLabel.ZIndex, palLabel.ZIndex = 6, 6

		-- The pads: two keycaps in the columns beside the tray (the arcade shell's keycap, so they look and press like the other games'). SIDES:
		-- LEFT and RIGHT. ENDS: the same keys turned to UP and DOWN. Each is at least 72 px on its shorter side and well clear of the thumb zones.
		local pads = {}
		local gap = 6
		local padW = math.max(L.x - 2 * gap, 72)
		local padH = math.min(84 * AP // 3, fieldH - 2 * gap)
		for _, side in { "L", "R" } do
			local x = if side == "L" then gap else L.x + L.size + gap
			local rectOf = { x = x, y = (fieldH - padH) // 2 + AP * 4, w = padW, h = padH, name = if side == "L" then "PadL" else "PadR" }
			local pad = GameHud.keycap(
				field,
				"pad",
				rectOf,
				{ x = 0, y = 0 },
				if side == "L" then "padLeft" else "padRight",
				nil,
				if side == "L" then role.left else role.right
			)
			if role.rotation ~= 0 and pad.icon then
				pad.icon.Rotation = role.rotation -- a quarter turn clockwise: the left arrow points up, the right arrow points down
			end
			pads[side] = pad
		end

		-- Sending a tilt: the two pads and the keys make one direction; both held is none.
		local function dirNow(): number
			local d = 0
			for _, side in { "L", "R" } do
				if held[side] then
					d += TrayTiltLayout.padDir(you, side)
				end
			end
			return d
		end
		local function push()
			local d = dirNow()
			if d == sentDir then
				return
			end
			sentDir = d
			if sim then
				Sim.setTilt(sim, you, d)
			end
			ctx.sendArcade({ dir = d })
		end
		local conns = {}
		for _, side in { "L", "R" } do
			local pad = pads[side]
			if pad then
				table.insert(
					conns,
					pad.hit.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							held[side] = true
							push()
						end
					end)
				)
				table.insert(
					conns,
					pad.hit.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							held[side] = false
							push()
						end
					end)
				)
			end
		end
		local keyHeld = {}
		local function key(input: InputObject, down: boolean)
			local dir = TrayTiltLayout.keyDir(you, input.KeyCode.Name)
			if dir == nil then
				return
			end
			keyHeld[input.KeyCode.Name] = down or nil
			local side = if dir == TrayTiltLayout.padDir(you, "L") then "L" else "R"
			held[side] = down
			push()
		end
		table.insert(
			conns,
			UserInputService.InputBegan:Connect(function(input, processed)
				if not processed then
					key(input, true)
				end
			end)
		)
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				key(input, false)
			end)
		)

		-- The round: the sim moves between frames; before the start message (and during the intro) nothing moves.
		local startAt: number? = nil
		local started = false
		local conn = RunService.RenderStepped:Connect(function(dt)
			if not (alive and sim) then
				return
			end
			if startAt and workspace:GetServerTimeNow() >= startAt then
				if not started then
					started = true
					if sentDir ~= 0 then
						ctx.sendArcade({ dir = sentDir }) -- a pad held through the intro: the server dropped that tilt, so send it again
					end
				end
				Sim.move(sim, math.min(dt, 0.1))
			end
			place()
		end)

		local function rebuild(trayNumber: number)
			local tilt = sim and sim.tilt or { 0, 0 }
			sim = Sim.new(seed, trayNumber)
			sim.tilt = tilt
			place()
		end

		shell:setStat("score", 0)
		shell:setStat("life", C.Lives)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
		local lastLives = C.Lives

		return {
			onState = function(data: any)
				if data.seed and not startAt then
					startAt = data.startAt
					practice = data.practice == true
					palLabel.Text = string.upper(if practice then COPY.bot else COPY.pal)
					palLabel.TextColor3 = if practice then P.Steel else palColor
					rebuild(data.tray or 0)
					shell:intro({ device = device })
					return
				end
				if not sim then
					return
				end
				if data.tray and data.tray ~= sim.tray then
					rebuild(data.tray)
				end
				if data.fits and #data.fits > 0 then
					Sfx.play("Collect")
				end
				if data.fell and #data.fell > 0 then
					Sfx.play("Stun", 0.5) -- a soft thud: a snack rolled off, no buzzer
				end
				if data.lives and data.lives ~= lastLives then
					lastLives = data.lives
					shell:setStat("life", data.lives)
				end
				if data.trays then
					shell:setStat("score", data.trays)
				end
				if data.cleared then
					Sfx.play("LevelUp", 0.6)
					shell:flash(COPY.served, P.Sun)
				end
			end,
			onFrame = function(frame: any)
				if not sim or type(frame) ~= "table" then
					return
				end
				local own = sim.tilt[you] -- the pad in hand is ahead of the server: keep it
				if Sim.unpack(sim, frame.s) then
					sim.tilt[you] = own
					local lag = math.clamp(workspace:GetServerTimeNow() - (frame.t or 0), 0, 0.25)
					while lag > 0 do
						local step = math.min(C.Step, lag)
						lag -= step
						Sim.move(sim, step)
					end
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
				for _, c in conns do
					c:Disconnect()
				end
			end,
		}
	end,
}
