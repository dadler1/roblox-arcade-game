--!nonstrict
-- Snack Drop on the retro arcade shell (card arcade-replay-3d, R-0033, R-0024): catch falling snacks, dodge bowling balls and
-- runaway mowers. FULL-BLEED: the field is the whole screen (the shell's strips lie over its top and its corners and its move keycap
-- over its left edge), so the arena is fitted into the part of it below `layout.safeTop` and clear of the keycap.
--
-- The arena is a flat-coloured 3D floor and counters in a ViewportFrame, seen from a fixed angled camera; the snacks, balls, mowers,
-- warning cones, the basket and the stun spark are retro sprites drawn at the screen point their world position projects to, at a
-- whole-number step of their art pixels (shared/Billboard; decision D5, no new meshes). The catcher is your own avatar. The round is
-- decided by the server's seed (Shared.Sim.SnackDrop); this client reports where the player moved and the server replays it to
-- compute the real score. PRESENTATION ONLY: the sim calls and the reports are the replay contract (tests/specs/replaycontract.spec);
-- every juice call below reads the evaluator's events and the player's position after the sim and never moves one.
--
-- Feedback: a catch pops +10 (or +50) with a burst and Collect; catches in a row light the flame (ComboUp at the tiers, ComboBreak when
-- a long run ends in a miss or a stun); a ball or a mower that misses you by a hair says "WHOOSH!".

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.SnackDrop)
local ArcadeNear = require(Shared.ArcadeNear)
local ArcadePalette = require(Shared.ArcadePalette)
local Billboard = require(Shared.Billboard)
local GameCopy = require(Shared.GameCopy)
local GameAssets = require(script.Parent.Parent.GameAssets)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C = Config.SnackDrop
local P = ArcadePalette
local T = Config.ArcadeHud.Tuning.SnackDrop
local SHEET = "rsnacks"
local bestScore = 0 -- the best of this session, shown in the bottom tab
local SAMPLE_EVERY = 0.1
local SEND_EVERY = 0.25
local SNACK_SPRITES = { "donut", "cookie", "pizza", "cupcake", "icecream" } -- the sim's five snack kinds
local KEYS = {
	[Enum.KeyCode.W] = Vector2.new(0, -1),
	[Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.S] = Vector2.new(0, 1),
	[Enum.KeyCode.Down] = Vector2.new(0, 1),
	[Enum.KeyCode.A] = Vector2.new(-1, 0),
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
}
local FLOOR_A = P.mix("Steel", "Plum", 0.55)
local FLOOR_B = P.mix("Steel", "Night", 0.55)
local EDGE = P.mix("Violet", "Night", 0.45)

local function worldAt(p: Vector2, y: number): Vector3
	return Vector3.new(p.X, y, p.Y)
end

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Builds a small model whose parts are positioned relative to its root.
local function model(parent: Instance, name: string, pieces: { { any } }): Model
	local m = Instance.new("Model")
	m.Name = name
	local root: Part? = nil
	for _, spec in pieces do
		local p = part(m, { Size = spec[1], Color = spec[3], Material = spec[4] or Enum.Material.SmoothPlastic, Shape = spec[5] or Enum.PartType.Block })
		p.Size = spec[1]
		p.CFrame = CFrame.new(spec[2]) * (spec[6] or CFrame.identity)
		if not root then
			root = p
		end
	end
	m.PrimaryPart = root
	m.Parent = parent
	return m
end

-- The checkered floor and the counters round it: flat palette colours, lit flat by the viewport.
local function buildArena(folder: Instance)
	local tile = 4
	for ix = -C.HalfWidth, C.HalfWidth - tile, tile do
		for iz = -C.HalfDepth - 1, C.HalfDepth, tile do
			local even = ((ix + iz) // tile) % 2 == 0
			part(folder, {
				Size = Vector3.new(tile, 1, tile),
				CFrame = CFrame.new(Vector3.new(ix + tile / 2, -0.5, iz + tile / 2)),
				Color = if even then FLOOR_A else FLOOR_B,
			})
		end
	end
	part(folder, { Size = Vector3.new(C.HalfWidth * 2 + 4, 3, 2), CFrame = CFrame.new(Vector3.new(0, 1.5, -C.HalfDepth - 2)), Color = EDGE })
	part(folder, { Size = Vector3.new(2, 3, C.HalfDepth * 2 + 6), CFrame = CFrame.new(Vector3.new(-C.HalfWidth - 2, 1.5, 0)), Color = EDGE })
	part(folder, { Size = Vector3.new(2, 3, C.HalfDepth * 2 + 6), CFrame = CFrame.new(Vector3.new(C.HalfWidth + 2, 1.5, 0)), Color = EDGE })
	part(folder, {
		Size = Vector3.new(C.HalfWidth * 2 + 4, 0.6, 1),
		CFrame = CFrame.new(Vector3.new(0, 0.3, C.HalfDepth + 2.5)),
		Color = P.Sun,
		Material = Enum.Material.Neon,
	})
end

-- The catcher: a clone of your avatar (or a block when it cannot be cloned), kept in the arena.
local function buildAvatar(folder: Instance): (Model, Humanoid?)
	local character = Players.LocalPlayer.Character
	local avatar: Model? = nil
	if character then
		local ok = pcall(function()
			character.Archivable = true
			avatar = character:Clone()
		end)
		if not ok then
			avatar = nil
		end
	end
	local humanoid: Humanoid? = nil
	if avatar then
		local a = avatar :: Model
		for _, d in a:GetDescendants() do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Tool") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		humanoid = a:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.PlatformStand = true
		end
		local root = a:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.Anchored = true
			a.PrimaryPart = root
		end
		a.Name = "Catcher"
		a.Parent = folder
	end
	if not avatar or not (avatar :: Model).PrimaryPart then
		avatar = model(folder, "Catcher", { { Vector3.new(2, 4, 1.2), Vector3.new(0, 3, 0), P.Peach } });
		((avatar :: Model).PrimaryPart :: BasePart).Anchored = true
	end
	return avatar :: Model, humanoid
end

return {
	mount = function(shell: any, ctx: any)
		local player = Players.LocalPlayer
		local layout = shell.layout
		local fieldW, fieldH = layout.field.w, layout.field.h

		local alive = true
		local finished = false
		local forfeitSent = false

		-- Leaving: the shell's Leave key does it (two taps); the sim's partial score is what the server pays for either way. Main already
		-- reports the forfeit; this is the file's own report, sent once and never after the round ended on the clock. Whether the
		-- tap forfeited is read AFTER both handlers of the key have run (Roblox does not say which of two connections runs first): the
		-- shell's first tap only arms the key (held = true), the confirming tap lets go of it.
		local function leaveNow()
			if forfeitSent or finished then
				return
			end
			forfeitSent = true
			ctx.send({ forfeit = true })
		end
		local leaveConn = shell.leaveButton.Activated:Connect(function()
			task.defer(function()
				if alive and not shell.leaveCap.held then
					leaveNow()
				end
			end)
		end)

		-- The play region: below the shell's top bar and clear of the move keycap and the bottom tabs (shared/Billboard.snackRegion)
		local region = Billboard.snackRegion(layout, T)
		local viewW, viewH = region.w, region.h
		local viewX, viewY = region.x, region.y

		-- Fit the arena into that region with the fixed camera
		local points = {}
		for _, sx in { -1, 1 } do
			table.insert(points, { sx * (C.HalfWidth + 4), 0, C.HalfDepth + 3 })
			table.insert(points, { sx * (C.HalfWidth + 4), 0, -C.HalfDepth - 3 })
			table.insert(points, { sx * (C.HalfWidth + 4), 3, -C.HalfDepth - 3 })
		end
		local fit = Billboard.fitArena(viewW, viewH, T.Fov, T.Pitch, points, 3)
		if not fit then
			warn("[SnackDrop] the arena does not fit the screen", viewW, viewH)
			fit = Billboard.fitArena(viewW, viewH, T.Fov, T.Pitch, points, -viewW)
		end
		local cam = fit.cam
		local _, wallY = Billboard.project(cam, 0, 3, -C.HalfDepth - 2)

		-- The field: night wall behind the arena's back counter, floor tiles under it -----------------------------------------------
		local field = UI.make("Frame", {
			Name = "SnackBar",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})
		-- A region tiled with one sprite of the sheet (the wall stripe behind the arena, the floor tile round it)
		local function tiled(x: number, y: number, w: number, h: number, floor: boolean)
			local box = UI.make("Frame", {
				Name = "Tiles",
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, h),
				ZIndex = 1,
				Parent = field,
			})
			local img = if floor
				then GameHud.sprite(box, SHEET, "floorA", { Name = "Tiled", ZIndex = 1 })
				else GameHud.sprite(box, SHEET, "wallStripe", { Name = "Tiled", ZIndex = 1 })
			local native = img.Size
			img.Size = UDim2.fromOffset(w, h)
			img.ScaleType = Enum.ScaleType.Tile
			img.TileSize = native
		end
		local wallBottom = math.floor((viewY + wallY) / 3) * 3
		tiled(0, 0, fieldW, wallBottom, false)
		tiled(0, wallBottom, fieldW, fieldH - wallBottom, true)

		-- The snack counter: on a tall screen the arena (fitted by its width) leaves a floor a few hundred px tall under it. Wooden shelves of
		-- the game's own snacks fill it, above the move keycap's row; one row per 60 px of room, three at most. Pictures only.
		do
			local _, frontY = Billboard.project(cam, 0, 0, C.HalfDepth + 3)
			local pad = layout.by.PadL
			local top = math.floor(((frontY or 0) + viewY + 36) / 3) * 3
			local bottom = (if pad then pad.y - layout.field.y else fieldH - Config.ArcadeHud.Bar) - 12
			local plan = Billboard.shelfPlan(top, bottom, fieldW)
			local rows, count, x0 = plan.rows, plan.count, plan.x0
			local snacks = { "donut", "cupcake", "cookie", "pizza", "icecream" }
			for row = 0, rows - 1 do
				local y = math.floor((top + row * (bottom - top) / rows) / 3) * 3
				UI.make("Frame", {
					Name = "Shelf",
					BackgroundColor3 = P.Brown,
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(Billboard.Shelf.SideMargin, y + 24),
					Size = UDim2.fromOffset(fieldW - 2 * Billboard.Shelf.SideMargin, 12),
					ZIndex = 2,
					Parent = field,
				})
				UI.make("Frame", {
					Name = "ShelfLip",
					BackgroundColor3 = P.mix("Brown", "Paper", 0.3),
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(Billboard.Shelf.SideMargin, y + 24),
					Size = UDim2.fromOffset(fieldW - 2 * Billboard.Shelf.SideMargin, 3),
					ZIndex = 2,
					Parent = field,
				})
				for i = 0, count - 1 do
					GameHud.sprite(
						field,
						SHEET,
						snacks[(i + row) % #snacks + 1],
						{ Name = "ShelfSnack", Position = UDim2.fromOffset(x0 + i * Billboard.Shelf.StepPx, y), ZIndex = 2 }
					)
				end
			end
		end

		local view = UI.make("ViewportFrame", {
			Name = "Arena",
			BackgroundTransparency = 1,
			Ambient = P.Paper,
			LightColor = P.Void,
			LightDirection = Vector3.new(-0.4, -1, -0.3),
			Position = UDim2.fromOffset(viewX, viewY),
			Size = UDim2.fromOffset(viewW, viewH),
			ClipsDescendants = true,
			ZIndex = 3,
			Parent = field,
		})
		local worldModel = Instance.new("WorldModel")
		worldModel.Parent = view
		local camera = Instance.new("Camera")
		camera.FieldOfView = T.Fov
		camera.Parent = view
		view.CurrentCamera = camera
		camera.CFrame = CFrame.lookAt(Vector3.new(fit.pos[1], fit.pos[2], fit.pos[3]), Vector3.new(0, 0, fit.zTarget))
		-- The sprites sit over the arena, nearer ones over farther ones
		local layer = UI.make("Frame", {
			Name = "Sprites",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(viewX, viewY),
			Size = UDim2.fromOffset(viewW, viewH),
			ZIndex = 4,
			Parent = field,
		})

		local folder = Instance.new("Folder")
		folder.Name = "SnackDropArena"
		folder.Parent = worldModel
		buildArena(folder)
		local avatar, avatarHumanoid = buildAvatar(folder)

		-- Walking animation for the catcher
		local walkTrack: AnimationTrack? = nil
		if avatarHumanoid then
			local animator = avatarHumanoid:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = avatarHumanoid
			end
			local real = player.Character and player.Character:FindFirstChild("Animate")
			local walkAnim = real and real:FindFirstChild("walk") and real.walk:FindFirstChildOfClass("Animation")
			if walkAnim then
				pcall(function()
					walkTrack = (animator :: Animator):LoadAnimation(walkAnim :: Animation)
				end)
			end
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
		local function draw(name: string, p3: Vector3, k: number, alpha: number?, flip: boolean?, ground: boolean?): number?
			local sx, sy, depth = Billboard.project(cam, p3.X, p3.Y, p3.Z)
			if not sx then
				return nil
			end
			used += 1
			local img = pool[used]
			if not img then
				img = GameHud.sprite(layer, SHEET, name, { AnchorPoint = Vector2.new(0.5, 0.5) })
				pool[used] = img
				seenBy[img] = { name = name, v = true }
			end
			local seen = seenBy[img]
			if seen.name ~= name then
				GameHud.setSprite(img, SHEET, name)
				seen.name = name
			end
			local native = nativeOf(name)
			local w, h = native.X * k * (if flip then -1 else 1), native.Y * k
			if seen.w ~= w or seen.h ~= h then
				img.Size = UDim2.fromOffset(w, h)
				seen.w, seen.h = w, h
			end
			local x, y = math.floor(sx / 3) * 3, math.floor((sy - (if ground then native.Y * k / 2 else 0)) / 3) * 3
			if seen.x ~= x or seen.y ~= y then
				img.Position = UDim2.fromOffset(x, y)
				seen.x, seen.y = x, y
			end
			local z = Billboard.zIndex(depth)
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
			return depth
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
		-- A shell stat is written only when its value changes
		local shown: { [string]: any } = {}
		local function stat(name: string, value: any)
			if shown[name] ~= value then
				shown[name] = value
				shell:setStat(name, value)
			end
		end
		-- The step of a sprite whose thing is `world` units wide at the point `p3` (at least 1x: a snack is always readable)
		local function stepAt(name: string, world: number, p3: Vector3): number
			local _, _, _, pps = Billboard.project(cam, p3.X, p3.Y, p3.Z)
			if not pps then
				return 1
			end
			return math.max(1, Billboard.scale(world * pps, nativeOf(name).X, T.MaxScale))
		end
		local function fieldPoint(p3: Vector3): Vector2
			local sx, sy = Billboard.project(cam, p3.X, p3.Y, p3.Z)
			return Vector2.new(viewX + (sx or viewW / 2), viewY + (sy or viewH / 2))
		end

		-- Input -----------------------------------------------------------------
		local held: { [Enum.KeyCode]: boolean } = {}
		local keyList = {}
		for k in KEYS do
			table.insert(keyList, k)
		end
		local padInput = Vector2.zero
		local conns: { RBXScriptConnection } = {}
		table.insert(
			conns,
			UserInputService.InputChanged:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.Thumbstick1 then
					local v = Vector2.new(input.Position.X, -input.Position.Y)
					padInput = if v.Magnitude > 0.2 then v else Vector2.zero
				end
			end)
		)
		-- The move keycap is a small stick: press it and drag (a finger or the mouse); the keys move you too. The finger or the
		-- cursor is read from its own input object, in the same screen space as the keycap's AbsolutePosition.
		local stickInput = Vector2.zero
		local stickPress: InputObject? = nil
		local stickAt = Vector2.zero
		local movePad = shell.pads.L
		if movePad then
			table.insert(
				conns,
				movePad.hit.InputBegan:Connect(function(input)
					if not stickPress and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
						stickPress = input
						stickAt = Vector2.new(input.Position.X, input.Position.Y)
					end
				end)
			)
			table.insert(
				conns,
				UserInputService.InputChanged:Connect(function(input)
					local press = stickPress
					if
						press
						and (
							input == press
							or (press.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
						)
					then
						stickAt = Vector2.new(input.Position.X, input.Position.Y)
					end
				end)
			)
		end
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				if input == stickPress then
					stickPress = nil
					stickInput = Vector2.zero
				end
			end)
		)
		-- Losing the window's focus (an alt-tab, a phone call) lets go of every key, finger and stick: nothing stays held
		table.insert(
			conns,
			UserInputService.WindowFocusReleased:Connect(function()
				table.clear(held)
				padInput, stickInput, stickPress = Vector2.zero, Vector2.zero, nil
			end)
		)
		local function readStick()
			if not stickPress or not movePad then
				return
			end
			local hit = movePad.hit
			local delta = stickAt - (hit.AbsolutePosition + hit.AbsoluteSize / 2)
			local radius = hit.AbsoluteSize.X / 2
			if delta.Magnitude > radius then
				delta = delta.Unit * radius
			end
			stickInput = if delta.Magnitude > radius * 0.15 then delta / radius else Vector2.zero
		end

		-- Round state ---------------------------------------------------------------
		local schedule: Sim.Schedule? = nil
		local startAt = math.huge
		local pos = Vector2.new(0, C.StartZ)
		local times: { number } = { 0 }
		local points2: { Vector2 } = { pos }
		local pending: { { number } } = {}
		local sampleAcc, sendAcc = 0, 0
		local evaluator: any = nil
		local stunUntil = -1
		local facing = 0
		local streak = 0 -- catches in a row; breaks on a miss or a stun
		local lastWhoosh = -math.huge

		local function rawPos(t: number): Vector2
			if t <= times[1] then
				return points2[1]
			end
			for i = #times, 2, -1 do
				if t >= times[i - 1] then
					if t >= times[i] then
						return points2[i]
					end
					local a = (t - times[i - 1]) / math.max(times[i] - times[i - 1], 1e-6)
					return points2[i - 1]:Lerp(points2[i], a)
				end
			end
			return points2[#points2]
		end

		-- What is falling or resting, by the sim's index: where each thing is (the sprite is drawn there every frame)
		local snackAt: { [number]: Vector3 } = {}
		local groundedAt: { [number]: Vector3 } = {}
		local shadows: { [number]: Part } = {}
		local hazards: { [number]: boolean } = {}
		local warnings: { [number]: Part } = {}
		local landed: { [number]: boolean } = {}

		local function shadow(at: Vector2, size: number, color: Color3, transparency: number): Part
			return part(folder, {
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.1, size, size),
				CFrame = CFrame.new(worldAt(at, 0.06)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = color,
				Transparency = transparency,
			})
		end

		local function whoosh(now: number)
			if now - lastWhoosh >= T.WhooshSeconds then
				lastWhoosh = now
				shell:nearMiss(fieldPoint(worldAt(pos, 3)))
			end
		end

		local function breakStreak()
			if streak > 0 then
				streak = 0
				shell:streak(0)
			end
		end

		-- Effects for what the evaluator reports.
		local function onHappened(e: any)
			local s = schedule :: Sim.Schedule
			if e.kind == "catch" then
				local snack = s.snacks[e.index]
				shell:score(if snack.golden then C.GoldenPoints else C.SnackPoints, fieldPoint(worldAt(pos, 3)))
				if snack.golden then
					GameFx.sound("Fanfare", 0.5)
				end
				streak += 1
				shell:streak(streak)
				snackAt[e.index] = nil
				groundedAt[e.index] = nil
			elseif e.kind == "land" then
				-- Rests on the floor for the grace period and blinks until it goes.
				local at = snackAt[e.index]
				if at then
					groundedAt[e.index] = Vector3.new(at.X, 0.5, at.Z)
					snackAt[e.index] = nil
				end
			elseif e.kind == "miss" then
				breakStreak()
				groundedAt[e.index] = nil
			elseif e.kind == "stun" then
				stunUntil = e.time + C.StunSeconds
				Sfx.play("Stun", 0.6)
				breakStreak()
				shell:flash(if e.by == "mower" then GameCopy.snackDrop.bonk else GameCopy.snackDrop.thud, P.Red)
			end
			if shadows[e.index] and e.kind ~= "stun" then
				shadows[e.index]:Destroy()
				shadows[e.index] = nil
			end
		end

		-- The catcher (your avatar, your basket) for the time `t`; before the start it stands where it will begin
		local function placeCatcher(t: number, stunned: boolean)
			local avatarCF = CFrame.new(worldAt(pos, 3)) * CFrame.Angles(0, facing - math.pi / 2, 0)
			avatar:PivotTo(avatarCF * (if stunned then CFrame.Angles(0, (t * 12) % (math.pi * 2), 0) else CFrame.identity))
			-- Basket held out in front of the catcher
			local front = Vector3.new(math.cos(facing), 0, -math.sin(facing)) * 1.6
			local at = worldAt(pos, 2.4) + front
			local name = if stunned then "basketStun" else "basket"
			draw(name, at, stepAt(name, 3.4, at), 0)
			if stunned then
				local head = worldAt(pos, 7)
				draw("stunSpark", head, stepAt("stunSpark", 2, head), 0)
			end
		end

		stat("score", 0)
		stat("time", C.RoundSeconds)
		stat("best", bestScore)
		placeCatcher(0, false)
		endFrame()

		local spawnedSnacks, spawnedHazards = 0, 0
		local lastShown = -1

		local function step(dt: number)
			if not schedule or not alive then
				return
			end
			local s = schedule :: Sim.Schedule
			local now = workspace:GetServerTimeNow()
			local t = now - startAt

			-- Before the start the intro card is up and the catcher waits at its mark
			if t < 0 then
				placeCatcher(0, false)
				endFrame()
				return
			end

			local roundOver = t >= C.RoundSeconds
			local stunned = t < stunUntil

			-- Movement
			if not roundOver and not finished then
				local dir = Vector2.zero
				for key, v in KEYS do
					if held[key] then
						dir += v
					end
				end
				readStick()
				dir += padInput + stickInput
				if dir.Magnitude > 1 then
					dir = dir.Unit
				end
				if not stunned and dir.Magnitude > 0.05 then
					pos = Sim.clampToFloor(pos + dir * C.PlayerSpeed * dt)
					facing = math.atan2(-dir.Y, dir.X) -- turn toward movement
				end
				if walkTrack then
					local moving = not stunned and dir.Magnitude > 0.05
					if moving and not walkTrack.IsPlaying then
						walkTrack:Play(0.1)
					elseif not moving and walkTrack.IsPlaying then
						walkTrack:Stop(0.15)
					end
				end
				sampleAcc += dt
				if sampleAcc >= SAMPLE_EVERY then
					sampleAcc = 0
					table.insert(times, t)
					table.insert(points2, pos)
					table.insert(pending, { t, pos.X, pos.Y })
				end
				sendAcc += dt
				if sendAcc >= SEND_EVERY and #pending > 0 then
					sendAcc = 0
					ctx.send({ samples = pending })
					pending = {}
				end
			end

			-- Snacks start their fall from the schedule
			while spawnedSnacks < #s.snacks and s.snacks[spawnedSnacks + 1].t <= t do
				spawnedSnacks += 1
				local snack = s.snacks[spawnedSnacks]
				snackAt[spawnedSnacks] = worldAt(Vector2.new(snack.x, snack.z), C.DropHeight)
				shadows[spawnedSnacks] = shadow(Vector2.new(snack.x, snack.z), 0.5, P.Void, 0.35)
			end
			-- Score: the same rules the server uses, applied to the path the server will also have. The server replays the samples we
			-- sent, so an event is only shown once a sample after it exists (at most one sample interval, 0.1 s, late): that is what
			-- keeps the number on the tab equal to the score the server pays for. At the end the whole round is applied.
			local known = if roundOver then C.RoundSeconds else math.min(t, times[#times])
			if evaluator then
				for _, e in evaluator:advance(known) do
					onHappened(e)
				end
				local score = evaluator.result.score
				stat("score", score)
				stat("best", math.max(bestScore, score))
			end
			-- Bowling balls: a red warning ring grows, then the ball lands (placed once the path past the ball's start is known)
			while evaluator and spawnedHazards < #s.hazards and s.hazards[spawnedHazards + 1].t <= known do
				spawnedHazards += 1
				hazards[spawnedHazards] = true
				warnings[spawnedHazards] = shadow(evaluator:hazardTarget(spawnedHazards), 0.5, P.Red, 0.25)
			end
			local seconds = math.max(0, math.ceil(C.RoundSeconds - t))
			if seconds ~= lastShown then
				lastShown = seconds
				stat("time", seconds)
			end

			-- The catcher and its basket
			placeCatcher(t, stunned)

			-- Snacks in the air, resting snacks (they blink slowly), then the shadows grow with the fall
			local blinkOff = not UI.reducedMotion() and math.floor(t * T.BlinkStep) % 2 == 1
			for i, at in groundedAt do
				local name = if s.snacks[i].golden then "donutGolden" else SNACK_SPRITES[s.snacks[i].kind]
				draw(name, at, stepAt(name, 2, at), if blinkOff then 0.6 else 0)
			end
			for i in snackAt do
				local snack = s.snacks[i]
				local fallen = (t - snack.t) * snack.speed
				local y = math.max(C.CatchHeight, C.DropHeight - fallen)
				local at = worldAt(Vector2.new(snack.x, snack.z), y)
				snackAt[i] = at
				local name = if snack.golden then "donutGolden" else SNACK_SPRITES[snack.kind]
				draw(name, at, stepAt(name, 2, at))
				local sh = shadows[i]
				if sh then
					local progress = math.clamp(fallen / (C.DropHeight - C.CatchHeight), 0, 1)
					local d = 0.6 + progress * 2.2
					sh.Size = Vector3.new(0.1, d, d)
				end
			end

			-- Bowling balls
			for i in hazards do
				local h = s.hazards[i]
				local target = evaluator:hazardTarget(i)
				local fallen = (t - h.t) * h.speed
				local total = C.DropHeight - C.CatchHeight
				local y = math.max(1.2, C.DropHeight - fallen)
				local at = worldAt(target, y)
				draw("bowling", at, stepAt("bowling", 2.6, at))
				local w = warnings[i]
				if w then
					local d = 1 + math.clamp(fallen / total, 0, 1) * 3.4
					w.Size = Vector3.new(0.1, d, d)
					w.Transparency = if not UI.reducedMotion() and math.floor(t * T.BlinkStep) % 2 == 1 then 0.6 else 0.15
					if fallen < total then
						local cone = worldAt(target, 0)
						draw("warn", cone, stepAt("warn", 2, cone), 0, false, true)
					end
				end
				if fallen >= total + 4 then
					hazards[i] = nil
					if w then
						w:Destroy()
						warnings[i] = nil
					end
				elseif fallen >= total and not landed[i] then
					landed[i] = true -- the thud and the close-call check run once
					Sfx.play("WallBounce", 0.5, 0.5)
					if not stunned and ArcadeNear.whoosh((target - pos).Magnitude, C.HazardRadius, T.WhooshMargin) then
						whoosh(os.clock())
					end
				end
			end

			-- Mowers
			for _, mower in s.mowers do
				local mp = Sim.mowerPos(mower, math.min(t, C.RoundSeconds))
				if mp then
					local at = worldAt(mp, 0)
					local heading = Sim.mowerHeading(mower, t)
					draw("mower", at, stepAt("mower", 4.2, at), 0, math.cos(heading) < 0, true)
					if not stunned and not roundOver and ArcadeNear.whoosh((mp - pos).Magnitude, C.MowerRadius, T.WhooshMargin) then
						whoosh(os.clock())
					end
				end
			end
			endFrame()

			if roundOver and not finished then
				finished = true
				if #pending > 0 then
					ctx.send({ samples = pending })
					pending = {}
				end
				ctx.send({ done = true })
				bestScore = math.max(bestScore, if evaluator then evaluator.result.score else 0)
				shell:flash(GameCopy.snackDrop.timeUp, P.Sun)
				Sfx.play("LevelUp", 0.7)
				if walkTrack then
					walkTrack:Stop()
				end
			end
		end

		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
		-- Everything that can fail has run: only now bind the keys and start the frame step, so a failed mount leaves nothing bound
		ContextActionService:BindActionAtPriority("SnackDropMove", function(_, state, input)
			held[input.KeyCode] = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))
		local conn = RunService.RenderStepped:Connect(step)

		return {
			onState = function(data: any)
				if schedule then
					return
				end
				if not data.seed or not data.startAt then
					warn("[SnackDrop] the match start has no seed or no start time; waiting for one", data.seed, data.startAt)
					return
				end
				local sched = Sim.schedule(data.seed)
				schedule = sched
				startAt = data.startAt
				evaluator = Sim.evaluator(sched, rawPos)
				-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
				shell:intro({ device = device })
			end,
			-- The samples not sent yet, for the forfeit (Main sends them with it). Nothing once the round is over.
			takePending = function()
				if finished or #pending == 0 then
					return nil
				end
				local out = pending
				pending = {}
				return out
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
				leaveConn:Disconnect()
				for _, c in conns do
					c:Disconnect()
				end
				ContextActionService:UnbindAction("SnackDropMove")
				if walkTrack then
					walkTrack:Stop()
				end
			end,
		}
	end,
}
