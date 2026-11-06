--!nonstrict
-- Mountain Racers on the retro arcade shell (card arcade-replay-3d, R-0033, R-0024): a 3D chase view of your car inside the game
-- window. The car drives itself; steer with A/D or the arrow keys, a gamepad stick, the two keycaps beside the field (STEER LEFT and
-- STEER RIGHT) or a touch on either half of the screen.
--
-- The road, the kerbs, the logs, the bumps, the ramps and the boost strips are flat-coloured 3D parts in a ViewportFrame; the cars,
-- the rocks, the pines and the finish banner are retro sprites drawn at the screen point their world position projects to, at a
-- whole-number step of their art pixels (shared/Billboard; decision D5, no new meshes). The sky behind is stepped bands in the palette:
-- dusk or night, chosen by the race's seed so everyone in a race sees the same one.
--
-- Your car runs here with Shared.Sim.Racer, and every steering change is
-- reported to the server as { tick, bits } with `upTo` (the tick you've
-- driven to). The server steps every car the same way and sends where
-- everyone is, which is drawn as see-through ghost cars. PRESENTATION ONLY: the sim steps, the reports and the tick each input is
-- tagged with are the replay contract (tests/specs/replaycontract.spec); the juice below reads the sim's events and state after a
-- step and never moves one.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Gen = require(Shared.Sim.RacerTrackGen)
local Sim = require(Shared.Sim.Racer)
local ArcadeNear = require(Shared.ArcadeNear)
local ArcadePalette = require(Shared.ArcadePalette)
local Billboard = require(Shared.Billboard)
local GameCopy = require(Shared.GameCopy)
local GameAssets = require(script.Parent.Parent.GameAssets)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.MountainRacers
local P = ArcadePalette
local T = Config.ArcadeHud.Tuning.MountainRacers
local SHEET = "rracers"
local SLOPE = 0.12 -- the road drops this much per unit forward
local SEGMENT = 20
local SEND_EVERY = 0.1
local CAR_SPRITES = { "carRed", "carCyan", "carLime", "carViolet" }
local FOV = 70

-- The two stages: the sky bands from the top down to the horizon, the ground colours and the stars. All palette colours or a mix.
local STAGES = {
	dusk = {
		sky = { P.Blue, P.Violet, P.Pink, P.Orange, P.Sun },
		road = P.mix("Steel", "Void", 0.25),
		dash = P.Paper,
		grassA = P.Forest,
		grassB = P.mix("Forest", "Void", 0.3),
		wall = P.mix("Brown", "Plum", 0.4),
		ground = P.mix("Forest", "Void", 0.3),
		stars = 0,
	},
	night = {
		sky = { P.Void, P.Night, P.Plum, P.mix("Plum", "Violet", 0.5), P.Violet },
		road = P.mix("Steel", "Void", 0.6),
		dash = P.Steel,
		grassA = P.mix("Forest", "Void", 0.55),
		grassB = P.mix("Forest", "Void", 0.7),
		wall = P.mix("Plum", "Void", 0.3),
		ground = P.mix("Forest", "Void", 0.7),
		stars = 16,
	},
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

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local count = #ctx.names
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		if not ctx.seed then
			warn("[MountainRacers] the match start has no seed: the track and the stage fall back to seed 1, which the server's will not match")
		end
		local night = (ctx.seed or 1) % 2 == 1
		local stage = if night then STAGES.night else STAGES.dusk
		local horizonY = math.floor(fieldH * T.HorizonShare / 3) * 3

		-- The field: sky bands, stars and hills behind the 3D view; the ground colour under the horizon --------------------------------
		local field = UI.make("Frame", {
			Name = "Mountain",
			BackgroundColor3 = stage.ground,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})
		local bandH = math.ceil(horizonY / #stage.sky / 3) * 3
		for i, color in stage.sky do
			UI.make("Frame", {
				Name = "Sky" .. i,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, (i - 1) * bandH),
				Size = UDim2.fromOffset(fieldW, bandH + 3),
				ZIndex = 1,
				Parent = field,
			})
		end
		for k = 1, stage.stars do
			UI.make("Frame", {
				Name = "Star",
				BackgroundColor3 = P.Paper,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset((k * 97 + (ctx.seed or 1) * 13) % (fieldW - 6) // 3 * 3, (k * 41) % math.max(3, horizonY - 30) // 3 * 3),
				Size = UDim2.fromOffset(3, 3),
				ZIndex = 1,
				Parent = field,
			})
		end
		local hillW = (GameAssets.spriteSize(SHEET, "hills") :: Vector2).X
		local hills = {}
		for i = 0, math.ceil(fieldW / hillW) + 1 do
			hills[i + 1] = GameHud.sprite(
				field,
				SHEET,
				"hills",
				{ Position = UDim2.fromOffset(i * hillW, horizonY - 27), ZIndex = 2, ImageColor3 = if night then P.Steel else P.Paper }
			)
		end

		-- The 3D view: see-through, flat-lit, so a part shows exactly its palette colour
		local view = UI.make("ViewportFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = P.Paper,
			LightColor = P.Void,
			LightDirection = Vector3.new(-0.4, -1, -0.3),
			Active = true,
			ZIndex = 3,
			Parent = field,
		})
		local worldModel = Instance.new("WorldModel")
		worldModel.Parent = view
		local camera = Instance.new("Camera")
		camera.FieldOfView = FOV
		camera.Parent = view
		view.CurrentCamera = camera
		-- The sprites sit over the view, nearer ones over farther ones
		local layer = UI.make("Frame", { Name = "Sprites", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = field })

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
		local statics: { { d: number, x: number, y: number, z: number, kind: string, wide: number, tall: boolean? } } = {} -- sprites that stay put
		local function addStatic(d: number, p: Vector3, kind: string, wide: number, tall: boolean?)
			table.insert(statics, { d = d, x = p.X, y = p.Y, z = p.Z, kind = kind, wide = wide, tall = tall })
		end

		-- The road is cut into segments of SEGMENT units; only the segments near the car exist as parts (a window from TrackBehind
		-- behind it to TrackAhead ahead), built as the car comes and removed once it is past, so a phone holds about 150 parts, not
		-- the whole mountain's 1,100. Beyond the window the road simply ends in the haze of the stage's ground colour.
		local FIRST_D = -40
		local segCount = math.floor((track.length + 120 - FIRST_D) / SEGMENT) + 1
		local function segmentIndex(d: number): number
			return math.clamp(math.floor((d - FIRST_D) / SEGMENT) + 1, 1, segCount)
		end
		local wallsBySeg: { [number]: { number } } = {}
		for d = 0, track.length + 100, 80 do
			local i = segmentIndex(d)
			wallsBySeg[i] = wallsBySeg[i] or {}
			table.insert(wallsBySeg[i], d)
		end
		local obstaclesBySeg: { [number]: { any } } = {}
		for _, o in track.obstacles do
			if o[1] == "rock" then
				addStatic(o[2], world(o[2], o[3], 0), "rock", o[4] * 2.2) -- rocks are sprites
			else
				local i = segmentIndex(o[2])
				obstaclesBySeg[i] = obstaclesBySeg[i] or {}
				table.insert(obstaclesBySeg[i], o)
			end
		end
		local finishSeg = segmentIndex(track.length)
		-- Pines on both sides of every odd segment (sprites)
		for i = 1, segCount do
			local d, seg = FIRST_D + (i - 1) * SEGMENT, i - 1
			if seg % 2 == 1 then
				for k, side in { -1, 1 } do
					local x = side * (half + 6 + ((seg * 7 + k * 5) % 14))
					addStatic(d, world(d, x, -0.4), "pine", T.PineShow)
				end
			end
		end

		-- One segment's parts, in a folder of their own
		local function buildSegment(i: number): Folder
			local folder = Instance.new("Folder")
			folder.Name = "Seg" .. i
			local d, seg = FIRST_D + (i - 1) * SEGMENT, i - 1
			local a, b = world(d, 0, 0), world(d + SEGMENT, 0, 0)
			local cf = CFrame.lookAt((a + b) / 2, b)
			local len = (b - a).Magnitude + 0.5
			part({ Parent = folder, Size = Vector3.new(half * 2, 0.4, len), CFrame = cf * CFrame.new(0, -0.2, 0), Color = stage.road })
			if seg % 2 == 0 then
				part({ Parent = folder, Size = Vector3.new(0.4, 0.42, len * 0.5), CFrame = cf * CFrame.new(0, -0.18, 0), Color = stage.dash })
			end
			for _, side in { -1, 1 } do
				part({
					Parent = folder,
					Size = Vector3.new(0.6, 1.2, len),
					CFrame = cf * CFrame.new(side * (half + 0.3), 0.6, 0),
					Color = if seg % 2 == 0 then P.Red else P.Paper,
				})
				part({
					Parent = folder,
					Size = Vector3.new(60, 0.4, len),
					CFrame = cf * CFrame.new(side * (half + 30.6), -0.6, 0),
					Color = if seg % 2 == 0 then stage.grassA else stage.grassB,
				})
			end
			-- Rock walls on the far edges make the pass feel enclosed
			for _, wd in (wallsBySeg[i] or {}) :: { number } do
				for _, side in { -1, 1 } do
					part({
						Parent = folder,
						Size = Vector3.new(10, 26, 84),
						CFrame = CFrame.lookAt(world(wd, side * (half + 58), 10), world(wd + 1, side * (half + 58), 10)),
						Color = stage.wall,
					})
				end
			end
			-- Logs, bumps, ramps and boost strips (rocks are sprites)
			for _, o in (obstaclesBySeg[i] or {}) :: { any } do
				local kind, od = o[1], o[2]
				local x0, x1 = o[3], o[4]
				local mid = world(od, (x0 + x1) / 2, 0)
				local ocf = CFrame.lookAt(mid, mid + forward(od))
				if kind == "log" then
					part({
						Parent = folder,
						Shape = Enum.PartType.Cylinder,
						Size = Vector3.new(x1 - x0, 1.8, 1.8),
						CFrame = ocf * CFrame.new(0, 0.9, -1),
						Color = P.Brown,
					})
				elseif kind == "bump" then
					part({ Parent = folder, Size = Vector3.new(x1 - x0, 0.5, 2.5), CFrame = ocf * CFrame.new(0, 0.2, 0), Color = P.Sun })
				elseif kind == "ramp" then
					local w = Instance.new("WedgePart")
					w.Anchored = true
					w.CanCollide = false
					w.Size = Vector3.new(x1 - x0, 2.4, 7)
					w.CFrame = ocf * CFrame.new(0, 1.2, 3.5) * CFrame.Angles(0, math.pi, 0)
					w.Color = P.Orange
					w.Material = Enum.Material.SmoothPlastic
					w.Parent = folder
				elseif kind == "boost" then
					local blen = o[5]
					local m = world(od + blen / 2, (x0 + x1) / 2, 0)
					part({
						Parent = folder,
						Size = Vector3.new(x1 - x0, 0.45, blen),
						CFrame = CFrame.lookAt(m, m + forward(od + blen / 2)) * CFrame.new(0, -0.15, 0),
						Color = P.Cyan,
						Material = Enum.Material.Neon,
					})
				end
			end
			-- Finish: a checkered line on the road
			if i == finishSeg then
				local fd = track.length
				local fcf = CFrame.lookAt(world(fd, 0, 0), world(fd, 0, 0) + forward(fd))
				for k = 0, 11 do
					part({
						Parent = folder,
						Size = Vector3.new(half * 2 / 12, 0.45, 2),
						CFrame = fcf * CFrame.new(-half + (k + 0.5) * half * 2 / 12, -0.15, 0),
						Color = if k % 2 == 0 then P.Paper else P.Void,
					})
				end
			end
			folder.Parent = worldModel
			return folder
		end
		-- The banner and its two posts are sprites at the line
		for _, side in { -1, 1 } do
			addStatic(track.length, world(track.length, side * (half + 1), 0), "post", 10, true)
		end
		addStatic(track.length, world(track.length, 0, 9), "finishBanner", half * 2 + 3)
		table.sort(statics, function(a, b)
			return a.d < b.d
		end)

		-- The window: the segments from `behind` to `ahead` of the car exist; the rest are removed (or not built yet)
		local built: { [number]: Folder } = {}
		local lastLo, lastHi = 0, -1
		local function showWindow(carD: number)
			local lo, hi = segmentIndex(carD - T.TrackBehind), segmentIndex(carD + T.TrackAhead)
			if lo == lastLo and hi == lastHi then
				return
			end
			lastLo, lastHi = lo, hi
			for i, folder in built do
				if i < lo or i > hi then
					folder:Destroy()
					built[i] = nil
				end
			end
			for i = lo, hi do
				if not built[i] then
					built[i] = buildSegment(i)
				end
			end
		end
		showWindow(0)

		-- Cars: only where they are (a sprite is drawn there); the see-through ghosts are the other racers -------------------------------
		local ramps = {}
		for _, o in track.obstacles do
			if o[1] == "ramp" then
				table.insert(ramps, o[2])
			end
		end
		-- Airborne just after a ramp is a big jump; anywhere else it's a bump.
		local function jumpHeight(d: number): number
			for _, rd in ramps do
				if d >= rd and d <= rd + 80 then
					return 5
				end
			end
			return 1
		end
		-- A car's contact point with the road, lifted when it hops
		local function carPoint(d: number, x: number, air: number?): Vector3
			local hop = if air then math.sin(air * math.pi) * jumpHeight(d) else 0
			return world(d, x, hop)
		end

		-- Sprite pool: one image label per sprite drawn this frame, reused every frame; a property is written only when it changed ------
		local sizes: { [string]: Vector2 } = {}
		local function nativeOf(name: string): Vector2
			local size = sizes[name]
			if not size then
				size = GameAssets.spriteSize(SHEET, name) :: Vector2
				sizes[name] = size
			end
			return size
		end
		local pool: { ImageLabel } = {}
		local seenBy: { [ImageLabel]: { [string]: any } } = {}
		local used = 0
		local function draw(name: string, sx: number, sy: number, depth: number, k: number, alpha: number?, anchorY: number?, zPlus: number?): ImageLabel
			used += 1
			local img = pool[used]
			if not img then
				img = GameHud.sprite(layer, SHEET, name, { AnchorPoint = Vector2.new(0.5, 1) })
				pool[used] = img
				seenBy[img] = { name = name, ay = 1, v = true }
			end
			local seen = seenBy[img]
			if seen.name ~= name then
				GameHud.setSprite(img, SHEET, name)
				seen.name = name
			end
			local native = nativeOf(name)
			local w, h = native.X * k, native.Y * k
			if seen.w ~= w or seen.h ~= h then
				img.Size = UDim2.fromOffset(w, h)
				seen.w, seen.h = w, h
			end
			local ay = anchorY or 1
			if seen.ay ~= ay then
				img.AnchorPoint = Vector2.new(0.5, ay)
				seen.ay = ay
			end
			local x, y = math.floor(sx / 3) * 3, math.floor(sy / 3) * 3
			if seen.x ~= x or seen.y ~= y then
				img.Position = UDim2.fromOffset(x, y)
				seen.x, seen.y = x, y
			end
			local z = Billboard.zIndex(depth) + (zPlus or 0)
			if seen.z ~= z then
				img.ZIndex = z
				seen.z = z
			end
			local a = alpha or 0
			if seen.a ~= a then
				img.ImageTransparency = a
				seen.a = a
			end
			if not seen.v then
				img.Visible = true
				seen.v = true
			end
			return img
		end
		local function endFrame()
			for i = used + 1, #pool do
				local seen = seenBy[pool[i]]
				if seen.v then
					pool[i].Visible = false
					seen.v = false
				end
			end
			used = 0
		end
		local function stepOf(name: string, wide: number, pps: number, tall: boolean?): number
			local native = nativeOf(name)
			return Billboard.scale(wide * pps, if tall then native.Y else native.X, T.MaxScale)
		end
		-- A shell stat is written only when its value changes
		local shown: { [string]: any } = {}
		local function stat(name: string, value: any)
			if shown[name] ~= value then
				shown[name] = value
				shell:setStat(name, value)
			end
		end

		-- Speed lines streak in from the edges while boosting (plain palette blocks; none under reduced motion)
		local speedLines: { Frame } = {}
		for k = 1, T.SpeedLines do
			speedLines[k] = UI.make("Frame", {
				Name = "SpeedLine",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(18, 3),
				BackgroundColor3 = P.Paper,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 5,
				Parent = field,
			})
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
		local alive = true
		local staticFrom = 1
		local nearNext = 1
		local lastD = 0
		local lastNear = -math.huge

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

		-- Presentation: reads the car after a step. A rock or a log passed with less than NearMargin to spare is "ALMOST!".
		local function nearCheck(c: any)
			local obstacles = track.obstacles
			while nearNext <= #obstacles and obstacles[nearNext][2] <= c.d do
				local o = obstacles[nearNext]
				nearNext += 1
				if lastD < o[2] and not Sim.crashed(c) and not Sim.airborne(c) and ArcadeNear.racerPass(o, c.x, C.CarHalfWidth, T.NearMargin) then
					local now = os.clock()
					if now - lastNear >= T.NearSeconds then
						lastNear = now
						shell:nearMiss()
					end
				end
			end
			lastD = c.d
		end

		local function celebrate()
			for k = 1, 5 do
				task.delay(0.15 * (k - 1), function()
					if alive and field:IsDescendantOf(game) then
						GameFx.burst(
							shell.panel,
							Vector2.new(shell.layout.field.x + fieldW * (k * 0.18), shell.layout.field.y + fieldH * (0.25 + (k % 2) * 0.2))
						)
					end
				end)
			end
		end

		local function onEvent(e: any)
			if e.kind == "crash" then
				Sfx.play("Explosion", 0.4, 1.4)
				shell:flash(GameCopy.mountainRacers.crash, P.Red)
			elseif e.kind == "boost" then
				GameFx.sound("Boost")
				shell:flash(GameCopy.mountainRacers.boost, P.Cyan)
			elseif e.kind == "bump" then
				Sfx.play("WallBounce", 0.5, 0.6)
			elseif e.kind == "jump" then
				Sfx.play("LevelUp", 0.5, 0.8)
			elseif e.kind == "finish" then
				GameFx.sound("Fanfare")
				shell:flash(GameCopy.mountainRacers.finish, P.Lime, 2)
				celebrate()
			end
		end

		local function cameraTable()
			local cf = camera.CFrame
			local p, r, u, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
			return Billboard.camera({ p.X, p.Y, p.Z }, { r.X, r.Y, r.Z }, { u.X, u.Y, u.Z }, { l.X, l.Y, l.Z }, FOV, fieldW, fieldH)
		end

		-- before the first state the camera waits at the start line
		camera.CFrame = CFrame.lookAt(world(0, 0, 0.8) - forward(6) * 13 + Vector3.new(0, 6, 0), world(0, 0, 0.8) + forward(6) * 18 + Vector3.new(0, 1, 0))

		local lastDrift, linesShown = nil, false
		local function step(dt: number)
			local c = car
			if not c then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t >= 0 then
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
					nearCheck(c)
				end
				sendAcc += dt
				if sendAcc >= SEND_EVERY and not finishedSent then
					sendAcc = 0
					ctx.send({ inputs = pending, upTo = c.tick })
					pending = {}
					finishedSent = c.finishedAt ~= nil
				end
			end

			-- Only the road near the car exists as parts
			showWindow(c.d)

			-- The camera follows your car; the projection below is the same one the engine draws with
			local p = world(c.d, c.x, 0.8)
			local f = forward(c.d + 6)
			camera.CFrame = CFrame.lookAt(p - f * 13 + Vector3.new(0, 6, 0), p + f * 18 + Vector3.new(0, 1, 0))
			local cam = cameraTable()

			-- Stats from the shell: place, mph and the course progress
			local place = 1
			for i, g in ghosts do
				if i ~= you and not g.out and (g.done and not c.finishedAt or (not g.done and not c.finishedAt and g.td > c.d)) then
					place += 1
				end
			end
			stat("place", if count > 1 then place else 1)
			stat("speed", math.floor(c.speed * 1.2))
			stat("progress", math.floor(math.clamp(c.d / track.length, 0, 1) * 60) / 60)

			-- The hills drift with the road's bend
			local drift = if UI.reducedMotion() then 0 else math.floor(centerX(c.d) * 2 / 3) * 3
			if drift ~= lastDrift then
				lastDrift = drift
				for i, hill in hills do
					hill.Position = UDim2.fromOffset((i - 1) * hillW - (drift % hillW), horizonY - 27)
				end
			end

			-- Sprites: statics ahead of the car, then the cars (nearer on top)
			while staticFrom < #statics and statics[staticFrom].d < c.d - 25 do
				staticFrom += 1
			end
			for i = staticFrom, #statics do
				local s = statics[i]
				if s.d > c.d + T.RenderDepth then
					break
				end
				local sx, sy, depth, pps = Billboard.project(cam, s.x, s.y, s.z)
				if sx and (s.kind ~= "pine" or depth <= T.TreeDepth) and sx > -60 and sx < fieldW + 60 then
					local name = s.kind
					if name == "pine" and (night or depth > T.DimDepth) then
						name = "pineDim"
					end
					local k = stepOf(name, s.wide, pps, s.tall)
					if k > 0 then
						draw(name, sx, sy, depth, k)
					end
				end
			end
			local boosting = Sim.boosting(c)
			for i = 1, count do
				local d, x, crashed, air, alpha
				if i == you then
					d, x, crashed, air, alpha = c.d, c.x, Sim.crashed(c), Sim.airPhase(c), 0
				else
					local g = ghosts[i]
					if g then
						local a = math.clamp(dt * 10, 0, 1)
						g.d += (g.td - g.d) * a
						g.x += (g.tx - g.x) * a
						if not g.out then
							d, x, crashed, air, alpha = g.d, g.x, g.crashed, g.air, 0.45
						end
					end
				end
				if d then
					local q = carPoint(d, x, air)
					local sx, sy, depth, pps = Billboard.project(cam, q.X, q.Y, q.Z)
					if sx then
						local k = stepOf(CAR_SPRITES[1], C.CarHalfWidth * T.CarShow, pps)
						k = math.max(k, 0.5)
						local name = if crashed then "crash" else CAR_SPRITES[(i - 1) % #CAR_SPRITES + 1]
						draw(name, sx, sy, depth, k, alpha, nil, if i == you then 2 else 0)
						-- the car's exhaust trails behind it; the boost chevrons ride above it while boosting
						if not crashed and i == you then
							local native = nativeOf(name)
							draw("exhaust", sx, sy + 3 * k, depth + 0.05, k, 0.3, 0)
							if boosting then
								draw("boost", sx, sy - native.Y * k, depth - 0.05, k)
							end
						end
					end
				end
			end
			endFrame()

			-- Speed lines while boosting
			local showLines = boosting and not UI.reducedMotion()
			if showLines ~= linesShown then
				linesShown = showLines
				for _, line in speedLines do
					line.Visible = showLines
				end
			end
			for k, line in speedLines do
				if showLines then
					local a = k / #speedLines * math.pi * 2
					local r = 0.32 + ((os.clock() * 2.5 + k * 0.37) % 1) * 0.3
					line.Position =
						UDim2.fromOffset(math.floor(fieldW * (0.5 + math.cos(a) * r) / 3) * 3, math.floor(fieldH * (0.55 + math.sin(a) * r * 0.8) / 3) * 3)
				end
			end
		end

		-- Input -------------------------------------------------------------------
		local KEYS = {
			[Enum.KeyCode.A] = "left",
			[Enum.KeyCode.Left] = "left",
			[Enum.KeyCode.D] = "right",
			[Enum.KeyCode.Right] = "right",
		}
		local keyDown: { [Enum.KeyCode]: boolean } = {}
		local c1 = UserInputService.InputChanged:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				stick = input.Position.X
			end
		end)

		-- The keycaps hold a steer while a finger or the mouse is down on them; a touch anywhere else steers by half of the screen.
		local pointer: { [InputObject]: string } = {}
		local conns: { RBXScriptConnection } = {}
		local function isPress(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		local function hold(name: string, input: InputObject)
			if not pointer[input] then
				pointer[input] = name
				keys[name] += 1
			end
		end
		local function bindPad(pad: any, name: string)
			if pad then
				table.insert(
					conns,
					pad.hit.InputBegan:Connect(function(input)
						if isPress(input) then
							hold(name, input)
						end
					end)
				)
			end
		end
		bindPad(shell.pads.L, "left")
		bindPad(shell.pads.R, "right")
		-- A touch on a keycap (a steer pad or the Leave key) is that key's, never a half-screen steer
		local function overKey(pos: Vector3): boolean
			local keysHit = { shell.leaveButton }
			for _, pad in shell.pads do
				table.insert(keysHit, pad.hit)
			end
			for _, hit in keysHit do
				if hit and hit.AbsolutePosition then
					local a, b = hit.AbsolutePosition, hit.AbsolutePosition + hit.AbsoluteSize
					if pos.X >= a.X and pos.X <= b.X and pos.Y >= a.Y and pos.Y <= b.Y then
						return true
					end
				end
			end
			return false
		end
		table.insert(
			conns,
			shell.panel.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch and not pointer[input] and not overKey(input.Position) then
					local mid = shell.panel.AbsolutePosition.X + shell.panel.AbsoluteSize.X / 2
					hold(if input.Position.X < mid then "left" else "right", input)
				end
			end)
		)
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				local name = pointer[input]
				if name then
					pointer[input] = nil
					keys[name] = math.max(0, keys[name] - 1)
				end
			end)
		)

		-- Losing the window's focus (an alt-tab, a phone call) lets go of every key, finger and stick: nothing stays held
		table.insert(
			conns,
			UserInputService.WindowFocusReleased:Connect(function()
				keys.left, keys.right, stick = 0, 0, 0
				table.clear(keyDown)
				table.clear(pointer)
			end)
		)

		stat("place", 1)
		stat("speed", 0)
		stat("progress", 0)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
		-- Everything that can fail has run: only now bind the keys and start the frame step, so a failed mount leaves nothing bound
		ContextActionService:BindActionAtPriority("RacerKeys", function(_, inputState, input)
			local name = KEYS[input.KeyCode]
			local down = inputState == Enum.UserInputState.Begin
			if name and inputState ~= Enum.UserInputState.Change and down ~= (keyDown[input.KeyCode] == true) then
				keyDown[input.KeyCode] = down
				keys[name] = math.max(0, keys[name] + (if down then 1 else -1))
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right)
		local conn = RunService.RenderStepped:Connect(step)

		return {
			onState = function(data: any)
				if data.startAt and not car then
					car = Sim.new(track)
					if data.checksum and data.checksum ~= Gen.checksum(track) then
						warn("[MountainRacers] track differs from the server's", data.checksum, Gen.checksum(track))
					end
					startAt = data.startAt
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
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
				alive = false
				conn:Disconnect()
				c1:Disconnect()
				for _, cn in conns do
					cn:Disconnect()
				end
				ContextActionService:UnbindAction("RacerKeys")
			end,
		}
	end,
}
