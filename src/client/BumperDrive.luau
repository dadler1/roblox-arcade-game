--!nonstrict
-- The bumper cars on the driver's screen (card bumper-cars R-0044, phase P4; docs/ui/bumper-cars.md, mockup docs/ui/bumper-cars.html).
-- The server seats a player in a car's VehicleSeat and gives them the car's physics (BumperCarService). Everything here runs only for the
-- local player and sends nothing: there is no remote, and a ride pays nothing.
--
--   Drive     the engine fills the seat's ThrottleFloat and SteerFloat from the keyboard, the gamepad or the touch thumbstick;
--             BumperRules.driveTarget turns them into a speed and a turn rate, and a LinearVelocity (horizontal plane, force capped
--             so a hit can still shove the car) and an AlignOrientation (upright, following the heading) move the car
--   Bump      a contact with another car or the rail is read from the speed just BEFORE the engine's own bounce and answered with
--             BumperRules.bounce (reflect, kick, a small yaw wobble); a thud for the driver, a spark burst from one pooled emitter
--             for everyone near, no camera shake
--   Exit      the HUD button, the X key, gamepad B (the engine's Jump always unseats too, never Space-as-exit: Space is a jump)
--   HUD       one Exit button, the first ride's wordless control picture (4 s) and a one-line notice after the server sets a driver
--             down (the player attribute BumperCars.NoticeAttribute); layout from shared/BumperHudLayout
--
-- Studio only: the player attributes DevBumperKind ("touch", "keyboard", "gamepad"), DevBumperHint (a counter: shows the hint again) and
-- DevBumperToast ("idle" or "strikes") let a check show every input and state without a real device.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.BumperRules)
local Plan = require(Shared.BumperRinkPlan)
local Layout = require(Shared.BumperHudLayout)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local BumperDrive = {}

local player = Players.LocalPlayer
local K = UI.Colors
local ACTION = "BumperExit"
local BUSY = K.Panel -- the Exit button's dimmed face while the seat lets go

local ride: any = nil -- the current drive (see beginRide), nil when not driving
local started = false
local hooks: { [string]: any } = {}
local hintShownThisSession = false
local toastGui = nil
local toastToken = 0
local sparks = nil -- { part, emitter }, made on first use
local sparkTimes = {}
local pairLast = {} -- pair key -> os.clock of the last bump seen (for the spark dedupe between the two cars' watchers)
local watched = {} -- puck -> connection

local function cfg()
	return Config.BumperCars
end

-- The input in use: the engine's last input type, or the Studio attribute that stands in for a device.
local function inputKind(): string
	if RunService:IsStudio() then
		local forced = player:GetAttribute("DevBumperKind")
		if forced == "touch" or forced == "keyboard" or forced == "gamepad" then
			return forced
		end
	end
	return Layout.inputKind(UserInputService:GetLastInputType().Name)
end

-- Sparks ----------------------------------------------------------------------------------------------------------------------------------

local function ensureSparks()
	if sparks and sparks.part.Parent then
		return sparks
	end
	local part = Instance.new("Part")
	part.Name = "BumperSparks"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparks"
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.18, 0.3)
	emitter.Speed = NumberRange.new(10, 18)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(K.Green, K.Orange)
	emitter.LightEmission = 1
	emitter.Drag = 3
	emitter.Acceleration = Vector3.new(0, -24, 0)
	emitter.Parent = part
	part.Parent = workspace
	sparks = { part = part, emitter = emitter }
	return sparks
end

-- One burst at a world point, at most SparkMaxPerSecond a second on this client (BumperRules.sparkGate). Returns whether it fired.
local function burst(point: Vector3): boolean
	local c = cfg()
	local ok, kept = Rules.sparkGate(sparkTimes, os.clock(), c)
	sparkTimes = kept
	if not ok then
		return false
	end
	local s = ensureSparks()
	s.part.Position = point
	s.emitter:Emit(c.SparkBurst)
	return true
end

-- Touches ---------------------------------------------------------------------------------------------------------------------------------

local function carOfPart(part: Instance)
	local model = part:FindFirstAncestorOfClass("Model")
	if model and CollectionService:HasTag(model, cfg().CarTag) then
		return model
	end
	return nil
end

local function horizontal(v: Vector3): (number, number)
	return v.X, v.Z
end

-- The speed a car had just before a contact: of the last few frames, the one that was closing fastest on the contact normal.
local function preImpactVelocity(history, nx: number, nz: number, current: Vector3): Vector3
	local best, bestAlong = current, current.X * nx + current.Z * nz
	for _, v in history do
		local along = v.X * nx + v.Z * nz
		if along < bestAlong then
			best, bestAlong = v, along
		end
	end
	return best
end

-- The local driver's car met a car or the rail: read the speed from before the contact, bump (BumperRules.bounce), and carry the drive on
-- from the new velocity. `key` names the pair (the cooldown is per pair). Returns whether it was a bump.
local function ownBump(key: string, nx: number, nz: number, point: Vector3): boolean
	local c = cfg()
	local now = os.clock()
	local puck = ride.puck
	if not Rules.cooldownReady(ride.lastBump[key], now, c) then
		return false
	end
	local v = preImpactVelocity(ride.history, nx, nz, puck.AssemblyLinearVelocity)
	local res = Rules.bounce(v.X, v.Z, nx, nz, c, if math.random() < 0.5 then -1 else 1)
	if not res.bounced or res.closing < c.BumpMinClosing then
		return false
	end
	ride.lastBump[key] = now
	local current = puck.AssemblyLinearVelocity
	puck.AssemblyLinearVelocity = Vector3.new(res.vx, current.Y, res.vz)
	-- the drive carries on from the new velocity: its along-heading part is the speed, the rest a knock that fades
	local fx, fz = ride.fwd.X, ride.fwd.Z
	ride.speed = res.vx * fx + res.vz * fz
	ride.knock = Vector2.new(res.vx - fx * ride.speed, res.vz - fz * ride.speed)
	ride.wobble = { rate = res.spin, left = res.spinSeconds }
	Sfx.play("BumperBump", Rules.bumpVolume(res.closing, c), c.BumpPitch)
	if RunService:IsStudio() then
		-- a check reads these: how many bumps, and the last one (closing speed, the velocity out, which side or car)
		player:SetAttribute("DevBumpCount", (player:GetAttribute("DevBumpCount") or 0) + 1)
		player:SetAttribute("DevBumpLast", string.format("%s closing %.1f out (%.1f, %.1f)", key, res.closing, res.vx, res.vz))
	end
	pairLast[key] = now
	burst(point)
	return true
end

-- The local driver's car touched another car: bump. (The rail is read from the car's position each frame: the venue's rail parts do not report
-- touches. Other cars' sparks are read from positions too, see checkCarPairs: a client gets no Touched for a car it does not simulate.)
local function onTouched(puck: BasePart, other: BasePart)
	if ride == nil or ride.puck ~= puck then
		return
	end
	local otherCar = carOfPart(other)
	local myCar = puck.Parent
	if not otherCar or otherCar == myCar then
		return
	end
	local otherPuck = otherCar.PrimaryPart or otherCar:FindFirstChild("Puck")
	if not otherPuck then
		return
	end
	local pos = puck.Position
	local d = pos - otherPuck.Position
	local len = math.sqrt(d.X * d.X + d.Z * d.Z)
	if len < 1e-3 then
		return
	end
	local nx, nz = d.X / len, d.Z / len
	local point = (pos + otherPuck.Position) / 2
	local a, b = myCar.Name, otherCar.Name
	ownBump(if a < b then a .. "|" .. b else b .. "|" .. a, nx, nz, point)
end

-- Sparks for cars this client does not drive, read from where the cars are (Touched is never raised for a car another machine or the server
-- simulates: seen in the engine, 0 events in 3 head-on bounces). Runs about SparkCheckSeconds apart over every pair of watched cars that is not
-- the local driver's own (that one bumps through ownBump). A pair is a contact the frame it first comes within SparkPairGap of touching; the burst
-- needs the pair to have been closing at BumpMinClosing or more (a scrape or a car shoved by nothing is not a bump), the point within SparkRange
-- of the camera, the pair's BumpCooldown and the client's SparkMaxPerSecond.
local pairBook = Rules.newPairBook() -- every pair's state, pruned by the sweep (BumperRules.sweepPairs)
local sweepCars = {} -- reused each check: { key = puck, x, z, ghosted } per watched car, the first sweepN are live
local sweepPucks = {}
local function checkCarPairs()
	local c = cfg()
	local now = os.clock()
	if not Rules.pairsDue(pairBook, now, c) then
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		-- nobody within SparkRange of any part of the rink sees a spark: skip the pairs altogether, and forget them
		local inner = Plan.Inner
		local cam = camera.CFrame.Position
		local dx = math.max(inner.minX - cam.X, 0, cam.X - inner.maxX)
		local dz = math.max(inner.minZ - cam.Z, 0, cam.Z - inner.maxZ)
		if math.sqrt(dx * dx + dz * dz) > c.SparkRange then
			Rules.pairsClear(pairBook)
			return
		end
	end
	ensureSparks() -- the pooled part exists before the first burst, so a first burst moves it like every later one (a probe that watches the part's Position missed the first)
	local n = 0
	for puck in watched do
		if puck.Parent and not (ride ~= nil and ride.puck == puck) then
			n += 1
			local row = sweepCars[n]
			if not row then
				row = {}
				sweepCars[n] = row
			end
			local pos = puck.Position
			row.key, row.x, row.z = puck, pos.X, pos.Z
			row.ghosted = not puck.CanCollide -- the server ghosts a car on its glide home (CanCollide off): it passes through cars, it does not bump them
			sweepPucks[n] = puck
		end
	end
	for i = n + 1, #sweepPucks do -- a car that left the list is not kept alive by its old row
		sweepPucks[i] = nil
		sweepCars[i].key = nil
	end
	for hit = 1, Rules.sweepPairs(pairBook, sweepCars, n, now, c) do
		local pa, pb = sweepPucks[pairBook.hitA[hit]], sweepPucks[pairBook.hitB[hit]]
		local a, b = pa.Parent.Name, pb.Parent.Name
		local key = if a < b then a .. "|" .. b else b .. "|" .. a -- built for a hit only
		if Rules.cooldownReady(pairLast[key], now, c) then
			local point = (pa.Position + pb.Position) / 2
			if not camera or (camera.CFrame.Position - point).Magnitude <= c.SparkRange then
				if burst(point) then
					pairLast[key] = now
				end
			end
		end
	end
end

-- The rail: every frame the car's centre is checked against the rink's inside edge (BumperRules.railNormal). The driver's own car bumps;
-- other cars that arrive at speed make sparks.
local railNear = {} -- puck -> whether it was against the rail on the last frame
local function checkRails()
	local c = cfg()
	local radius = c.PuckDiameter / 2
	for puck in watched do
		if puck.Parent then
			local pos = puck.Position
			local nx, nz = Rules.railNormal(pos.X, pos.Z, Plan.Inner, radius + c.BumpRailGap)
			local near = nx ~= nil
			local mine = ride ~= nil and ride.puck == puck
			if near and not railNear[puck] then
				local point = pos - Vector3.new(nx, 0, nz) * radius
				if mine then
					ownBump(puck.Parent.Name .. "|rail", nx, nz, point)
				else
					local camera = workspace.CurrentCamera
					local vx, vz = horizontal(puck.AssemblyLinearVelocity)
					if (not camera or (camera.CFrame.Position - point).Magnitude <= c.SparkRange) and math.sqrt(vx * vx + vz * vz) >= c.BumpMinClosing then
						burst(point)
					end
				end
			end
			railNear[puck] = near
		end
	end
end

local function watchCar(car: Instance)
	if not car:IsA("Model") then
		return
	end
	task.spawn(function()
		local puck = car.PrimaryPart or car:WaitForChild("Puck", 10)
		if not puck or not puck:IsA("BasePart") or watched[puck] then
			return
		end
		puck.CanTouch = true -- the venue builds the puck untouchable; this client's own copy must report contacts (a local change, nothing replicates)
		watched[puck] = puck.Touched:Connect(function(other)
			onTouched(puck, other)
		end)
		puck.Destroying:Once(function()
			if watched[puck] then
				watched[puck]:Disconnect()
				watched[puck] = nil
			end
		end)
	end)
end

-- The HUD --------------------------------------------------------------------------------------------------------------------------------

local function newGui(name: string): ScreenGui
	return UI.make("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = 4, Parent = player:WaitForChild("PlayerGui") })
end

-- A card in the ride HUD's family: dark violet, a dark outline, a Lime inner line and a 1 px Cyan hairline (never a fill).
local function card(parent: Instance, name: string, radius: number): CanvasGroup
	local frame = UI.make("CanvasGroup", {
		Name = name,
		BackgroundColor3 = K.Panel,
		BorderSizePixel = 0,
		Parent = parent,
	}, { UI.corner(radius), UI.stroke(K.Outline, 4) })
	UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.PanelLight:Lerp(K.White, 0.04), K.Panel), Parent = frame })
	UI.make("Frame", {
		Name = "Line",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		Active = false,
		Parent = frame,
	}, { UI.corner(math.max(radius - 4, 4)), UI.make("UIStroke", { Color = K.Green, Thickness = 2, Transparency = 0.72 }) })
	return frame
end

local function hairline(frame: GuiObject, radius: number)
	-- the Cyan hairline: one pixel just outside the card's outline (the card is a CanvasGroup, which clips, so it is a sibling)
	local glow = UI.make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = frame.Position,
		Size = UDim2.fromOffset(frame.Size.X.Offset + 10, frame.Size.Y.Offset + 10),
		BackgroundTransparency = 1,
		Active = false,
		Parent = frame.Parent,
	}, { UI.corner(radius + 5), UI.make("UIStroke", { Color = K.Cyan, Thickness = 1, Transparency = 0.45 }) })
	frame.Destroying:Once(function()
		glow:Destroy() -- the hairline goes with its card
	end)
end

-- The glyph beside the word on Exit: the drawn door (touch), the X key cap (keyboard) or the red B disc (gamepad).
local function exitGlyph(parent: Instance, kind: string): GuiObject
	if kind == "touch" then
		local icon = UI.icon("exit", 24)
		icon.LayoutOrder = 1
		icon.Parent = parent
		return icon
	elseif kind == "keyboard" then
		local cap = UI.keyCap(parent, cfg().ExitKey, { size = 34 })
		cap.LayoutOrder = 1
		return cap
	end
	local disc = UI.make("Frame", {
		Name = "BDisc",
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = K.Red,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Parent = parent,
	}, { UI.corner(14), UI.stroke(K.Outline, 3) })
	UI.label({ Name = "Letter", Size = UDim2.fromScale(1, 1), Text = "B", TextColor3 = K.White, MaxTextSize = 16, MinTextSize = 16, Parent = disc })
	return disc
end

local function buildExit(parent: ScreenGui, kind: string, onClick: () -> ())
	local e = Layout.exit(parent.AbsoluteSize, kind)
	local button = UI.chunkyButton(parent, {
		role = "secondary",
		text = "",
		size = UDim2.fromOffset(e.size.X, e.size.Y),
		position = UDim2.fromOffset(e.pos.X, e.pos.Y),
		onClick = onClick,
	})
	button.Name = "Exit"
	button.BackgroundColor3 = K.PanelLight -- the quiet violet of the battle's Leave
	button:SetAttribute("Glyph", e.glyph)
	-- the glyph and the word, one group centred on the button (designed at 112 x 44, scaled whole on a tablet)
	local row = UI.make("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(cfg().ExitWidth, cfg().ExitHeight),
		BackgroundTransparency = 1,
		Active = false,
		Parent = button,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		UI.make("UIScale", { Scale = e.scale }),
	})
	exitGlyph(row, kind)
	local word = UI.make("TextLabel", {
		Name = "Word",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, cfg().ExitHeight),
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = "Exit",
		TextSize = 20,
		TextColor3 = K.White,
		Active = false,
		Parent = row,
	}, { UI.make("UIStroke", { Color = K.Outline, Thickness = 3 }) })
	word.Name = "Word"
	return button
end

-- The first ride's hint: the controls as pictures. Returns the card.
local function buildHint(parent: ScreenGui, kind: string)
	local c = cfg()
	local h = Layout.hint(parent.AbsoluteSize, kind)
	local spec = Layout.hintParts(parent.AbsoluteSize, kind)
	local look = spec.look
	local frame = card(parent, "Hint", 16)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(h.size.X, h.size.Y)
	frame.Position = UDim2.fromOffset(h.pos.X + h.size.X / 2, h.pos.Y + h.size.Y / 2)
	local row = UI.make("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(h.size.X / h.scale, c.HintHeight),
		BackgroundTransparency = 1,
		Active = false,
		Parent = frame,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, look.gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		UI.make("UIScale", { Scale = h.scale }),
	})
	local knob
	local function keyGrid(order: number, letters)
		local grid = UI.make("Frame", {
			Name = "Keys",
			Size = UDim2.fromOffset(spec.parts[order][2], spec.parts[order][3]),
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = row,
		}, {
			UI.make("UIGridLayout", {
				CellSize = UDim2.fromOffset(look.cap, look.cap),
				CellPadding = UDim2.fromOffset(c.CapGap, c.CapGap),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for i, letter in letters do
			if letter == "" then
				UI.make("Frame", { Name = "Gap", BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
			elseif string.sub(letter, 1, 1) == "#" then
				local cap = UI.keyCap(grid, nil, { size = look.cap })
				cap.LayoutOrder = i
				cap.Name = "Arrow"
				local icon = DrawnIcons.draw(cap, string.sub(letter, 2), 20, K.Text)
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, 0.5)
			else
				UI.keyCap(grid, letter, { size = look.cap }).LayoutOrder = i
			end
		end
	end
	for order, part in spec.parts do
		local name = part[1]
		if name == "stick" then
			local icon = DrawnIcons.draw(row, "stick", part[2], K.Text, { accent = K.Green })
			icon.LayoutOrder = order
			knob = icon:FindFirstChild("Knob")
			if knob then
				-- a ring round the knob: the finger that drags it (it moves with the knob's nudge)
				UI.make("Frame", {
					Name = "Finger",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.new(1.9, 0, 1.9, 0),
					BackgroundTransparency = 1,
					Active = false,
					Parent = knob,
				}, { UI.corner(999), UI.make("UIStroke", { Color = K.White, Thickness = 2, Transparency = 0.25 }) })
			end
		elseif name == "keys" then
			keyGrid(order, { "", "W", "", "A", "S", "D" })
		elseif name == "arrows" then
			keyGrid(order, { "", "#up", "", "#left", "#down", "#right" })
		elseif name == "triggers" then
			local col = UI.make(
				"Frame",
				{ Name = "Triggers", Size = UDim2.fromOffset(part[2], part[3]), BackgroundTransparency = 1, LayoutOrder = order, Parent = row },
				{
					UI.make("UIListLayout", {
						Padding = UDim.new(0, c.CapGap * 2),
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),
				}
			)
			UI.keyCap(col, "RT", { width = look.trigW, height = look.trigH, lime = true })
			UI.keyCap(col, "LT", { width = look.trigW, height = look.trigH })
		else
			local car = DrawnIcons.draw(row, "car", part[2], K.Text, { accent = K.Green })
			car.LayoutOrder = order
		end
	end
	hairline(frame, 16)
	return frame, knob
end

local function fadeOut(frame: CanvasGroup, seconds: number, after: () -> ())
	if UI.reducedMotion() then
		after()
		return
	end
	local tween = TweenService:Create(frame, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { GroupTransparency = 1 })
	tween.Completed:Once(after)
	tween:Play()
end

-- Shows the hint for HintSeconds (a pop in, the stick's knob nudging at 0.5 Hz, a fade out). Once per session unless forced.
local function showHint(force: boolean?)
	if not ride or not ride.gui or ride.hint then
		return
	end
	if not force and hintShownThisSession then
		return
	end
	if toastGui then
		return -- never with a notice up
	end
	hintShownThisSession = true
	local c = cfg()
	local frame, knob = buildHint(ride.gui, ride.kind)
	ride.hint = frame
	if not UI.reducedMotion() then
		local scale = UI.make("UIScale", { Scale = 0.6, Parent = frame })
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if knob then
			task.spawn(function()
				local home = knob.Position
				local steps = { Vector2.new(0, -8), Vector2.new(0, 0), Vector2.new(-7, 0), Vector2.new(0, 0) }
				while frame.Parent and knob.Parent do
					for _, p in steps do
						if not frame.Parent then
							return
						end
						TweenService:Create(knob, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Position = home + UDim2.fromOffset(p.X, p.Y) }):Play()
						task.wait(0.5)
					end
				end
			end)
		end
	end
	local token = ride
	task.delay(c.HintSeconds, function()
		if frame.Parent then
			fadeOut(frame, 0.2, function()
				frame:Destroy()
				if ride == token then
					ride.hint = nil
				end
			end)
		end
	end)
end

-- The set-down notice: one line in the hint's slot for ToastSeconds.
local function showToast(kind: string)
	local c = cfg()
	local text = c.Toasts[kind]
	if not text then
		return
	end
	if ride and ride.hint then
		ride.hint:Destroy()
		ride.hint = nil
	end
	if ride and ride.exit then
		ride.exit.Visible = false -- Exit is gone: the slot is the toast's (the seat clears a moment later)
	end
	if toastGui then
		toastGui:Destroy()
	end
	toastToken += 1
	local token = toastToken
	local gui = newGui("RideToast")
	toastGui = gui
	local layout = Layout.toast(gui.AbsoluteSize, inputKind())
	local frame = card(gui, "Toast", 999)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(layout.size.X, layout.size.Y)
	frame.Position = UDim2.fromOffset(layout.pos.X + layout.size.X / 2, layout.pos.Y + layout.size.Y / 2)
	local row = UI.make("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(c.ToastWidth, c.ToastHeight),
		BackgroundTransparency = 1,
		Active = false,
		Parent = frame,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		UI.make("UIScale", { Scale = layout.scale }),
	})
	local icon = DrawnIcons.draw(row, "car", 32, K.Text, { accent = K.Green })
	icon.LayoutOrder = 1
	UI.make("TextLabel", {
		Name = "Text",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, c.ToastHeight),
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = text,
		TextSize = 20,
		TextColor3 = K.Text,
		Active = false,
		Parent = row,
	})
	hairline(frame, 24)
	if not UI.reducedMotion() then
		frame.GroupTransparency = 1
		TweenService:Create(frame, TweenInfo.new(0.15), { GroupTransparency = 0 }):Play()
	end
	task.delay(c.ToastSeconds, function()
		if toastToken ~= token or not frame.Parent then
			return
		end
		fadeOut(frame, 0.2, function()
			if toastToken == token then
				toastGui = nil
			end
			gui:Destroy()
		end)
	end)
end

-- Riding ------------------------------------------------------------------------------------------------------------------------------

local function exitRide()
	local r = ride
	if not r or not r.humanoid.Parent then
		return
	end
	if r.exit and r.exit.Parent then
		-- the pressed look: dimmed until the seat clears (never disabled for good: it returns to default after BusySeconds)
		r.exit.BackgroundColor3 = BUSY
		task.delay(cfg().BusySeconds, function()
			if ride == r and r.exit and r.exit.Parent then
				r.exit.BackgroundColor3 = K.PanelLight
			end
		end)
	end
	r.humanoid.Sit = false
end

local function buildHud(r)
	local gui = newGui("RideHud")
	r.gui = gui
	r.kind = inputKind()
	gui:SetAttribute("Kind", r.kind)
	r.exit = buildExit(gui, r.kind, exitRide)
end

local function relayout(r)
	if not r.gui or not r.gui.Parent then
		return
	end
	local kind = inputKind()
	if kind == r.kind and r.size == r.gui.AbsoluteSize then
		return
	end
	local hadHint = r.hint ~= nil
	r.kind, r.size = kind, r.gui.AbsoluteSize
	r.gui:SetAttribute("Kind", kind)
	if r.exit then
		r.exit:Destroy()
	end
	if r.hint then
		r.hint:Destroy()
		r.hint = nil
	end
	r.exit = buildExit(r.gui, kind, exitRide)
	if hadHint then
		showHint(true)
	end
end

local function stepRide(dt: number)
	local r = ride
	local c = cfg()
	local puck = r.puck
	if not puck.Parent then
		return
	end
	local throttle, steer = r.seat.ThrottleFloat, r.seat.SteerFloat
	if RunService:IsStudio() and player:GetAttribute("DevBumperThrottle") ~= nil then
		throttle, steer = player:GetAttribute("DevBumperThrottle"), player:GetAttribute("DevBumperSteer") or 0 -- Studio only: a check drives without a keyboard
	end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil then
		throttle, steer = 0, 0 -- the engine can leave a key held after the menu opens
	end
	local target = Rules.driveTarget(throttle, steer, c)
	r.speed = Rules.approach(r.speed, target.speed, c.Accel, dt)
	local turn = target.turn
	if r.wobble and r.wobble.left > 0 then
		turn += r.wobble.rate
		r.wobble.left -= dt
	end
	r.heading += math.rad(turn) * dt
	r.fwd = Vector3.new(-math.sin(r.heading), 0, -math.cos(r.heading))
	-- the knock of a bump fades at Accel studs/s each second
	local kx, kz = r.knock.X, r.knock.Y
	local km = math.sqrt(kx * kx + kz * kz)
	if km > 0 then
		local keep = math.max(0, km - c.Accel * dt) / km
		r.knock = Vector2.new(kx * keep, kz * keep)
	end
	local vx, vz = Rules.clampSpeed(r.fwd.X * r.speed + r.knock.X, r.fwd.Z * r.speed + r.knock.Y, c.MaxBumpSpeed)
	r.lv.PlaneVelocity = Vector2.new(vx, vz)
	r.lv.MaxForce = math.max(puck.AssemblyMass, 1) * c.ForceAccel
	r.ao.CFrame = CFrame.Angles(0, r.heading - r.h0, 0) * r.base
	-- nothing is ever faster than MaxBumpSpeed, the engine's bounce included
	local actual = puck.AssemblyLinearVelocity
	local ax, az = Rules.clampSpeed(actual.X, actual.Z, c.MaxBumpSpeed)
	if ax ~= actual.X or az ~= actual.Z then
		puck.AssemblyLinearVelocity = Vector3.new(ax, actual.Y, az)
	end
	table.insert(r.history, 1, actual)
	r.history[c.BumpHistory + 1] = nil
	relayout(r)
end

local function endRide()
	local r = ride
	if not r then
		return
	end
	ride = nil
	for _, conn in r.conns do
		conn:Disconnect()
	end
	ContextActionService:UnbindAction(ACTION)
	for _, inst in { r.lv, r.ao, r.att } do
		if inst and inst.Parent then
			inst:Destroy()
		end
	end
	if r.gui then
		r.gui:Destroy()
	end
	local h = r.humanoid
	if h and h.Parent then
		h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, r.fallingDown)
		h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, r.ragdoll)
	end
	if hooks.onRidingChanged then
		hooks.onRidingChanged(false)
	end
end

local function beginRide(car: Model, seat: VehicleSeat, humanoid: Humanoid)
	local c = cfg()
	local puck = car.PrimaryPart or car:FindFirstChild("Puck")
	if not puck then
		return
	end
	local body = car:FindFirstChild("Body")
	local look = (if body and body:IsA("BasePart") then body.CFrame else seat.CFrame).LookVector
	local h0 = math.atan2(-look.X, -look.Z)
	local att = Instance.new("Attachment")
	att.Name = "BumperDriveAttach"
	att.Parent = puck
	local lv = Instance.new("LinearVelocity")
	lv.Name = "BumperDriveVelocity"
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.zero
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = math.max(puck.AssemblyMass, 1) * c.ForceAccel
	lv.Parent = puck
	local ao = Instance.new("AlignOrientation")
	ao.Name = "BumperDriveAlign"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.RigidityEnabled = false
	ao.Responsiveness = c.AlignResponsiveness
	ao.MaxTorque = c.AlignTorque
	ao.MaxAngularVelocity = math.rad(c.TurnRate) * 3
	ao.CFrame = puck.CFrame.Rotation
	ao.Parent = puck
	local r: any = {
		car = car,
		seat = seat,
		puck = puck,
		humanoid = humanoid,
		att = att,
		lv = lv,
		ao = ao,
		h0 = h0,
		heading = h0,
		base = puck.CFrame.Rotation,
		fwd = Vector3.new(-math.sin(h0), 0, -math.cos(h0)),
		speed = 0,
		knock = Vector2.zero,
		wobble = nil,
		history = {},
		lastBump = {},
		conns = {},
		fallingDown = humanoid:GetStateEnabled(Enum.HumanoidStateType.FallingDown),
		ragdoll = humanoid:GetStateEnabled(Enum.HumanoidStateType.Ragdoll),
	}
	ride = r
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	buildHud(r)
	r.size = r.gui.AbsoluteSize
	table.insert(r.conns, RunService.PreSimulation:Connect(stepRide))
	ContextActionService:BindActionAtPriority(ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			exitRide()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode[c.ExitKey], Enum.KeyCode.ButtonB)
	if hooks.onRidingChanged then
		hooks.onRidingChanged(true)
	end
	showHint(false)
end

local function carOfSeat(part: BasePart?)
	if part and part:IsA("VehicleSeat") then
		local car = part.Parent
		if car and car:IsA("Model") and CollectionService:HasTag(car, cfg().CarTag) then
			return car
		end
	end
	return nil
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local function check()
		local seatPart = humanoid.SeatPart
		local car = carOfSeat(seatPart)
		local action = Rules.rideAction(if ride then ride.car else nil, car)
		if ride and ride.humanoid ~= humanoid then
			action = if car then "swap" else "stop"
		end
		if action == "stop" or action == "swap" then
			endRide()
		end
		if action == "start" or action == "swap" then
			beginRide(car, seatPart, humanoid) -- an instant seat swap between two cars starts the new car's ride
		end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(check)
	humanoid.Died:Connect(function()
		endRide()
	end)
	character.Destroying:Once(function()
		endRide()
	end)
	check()
end

function BumperDrive.isRiding(): boolean
	return ride ~= nil
end

-- Starts the client side of the ride: the cars' sparks, the driver's physics and HUD. Safe to call once; inert while no car is sat in.
-- hooks.onRidingChanged(riding: boolean) lets the HUD step its own doors aside.
function BumperDrive.start(callbacks)
	if started or not cfg().Enabled then
		return
	end
	started = true
	hooks = callbacks or {}
	for _, car in CollectionService:GetTagged(cfg().CarTag) do
		watchCar(car)
	end
	CollectionService:GetInstanceAddedSignal(cfg().CarTag):Connect(watchCar)
	RunService.PreSimulation:Connect(checkRails)
	RunService.PreSimulation:Connect(checkCarPairs)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
	player.CharacterAdded:Connect(watchCharacter)
	player:GetAttributeChangedSignal(cfg().NoticeAttribute):Connect(function()
		local kind = player:GetAttribute(cfg().NoticeAttribute)
		if kind then
			showToast(kind)
		end
	end)
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("DevBumperHint"):Connect(function()
			showHint(true)
		end)
		player:GetAttributeChangedSignal("DevBumperToast"):Connect(function()
			local kind = player:GetAttribute("DevBumperToast")
			if kind then
				showToast(kind)
			end
		end)
	end
end

return BumperDrive
