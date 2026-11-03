--!nonstrict
-- The pick stage of the scripted mog (docs/mog-cutscene.md section 2): three glowing
-- pedestals in the world, one per move, with the signature star above the middle one,
-- a ring of 12 neon segments that goes out as the pick window runs down, and the
-- big 3-2-1 numerals for the last seconds. At the end of a mog the same parts are two
-- pedestals, Rematch and Done.
--
-- Everything here is built on THIS player's client, parented to a Folder in Workspace
-- that never replicates, so nobody else can see a pedestal glow: a pick is only ever
-- visible to the one who made it. (The nod an avatar gives when it locks in is the
-- same animation for every move, so it can't show the pick either.)
--
-- Where the pedestals stand and how big their hitboxes must be comes from
-- MogPedestals, which the spec measures on phone landscape, phone portrait and a
-- tablet. Input: tap or click a pedestal (a raycast against the hitboxes only),
-- keys 1-3 and E, and a gamepad (D-pad or stick to move the focus ring, A picks,
-- Y is the star, B leaves, X skips). The stage turns all of it into actions for
-- MogCutscene: { kind = "pick", index } | { kind = "star" } | "leave" | "skip".

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local MogPedestals = require(Shared.MogPedestals)
local Palette = require(Shared.VenuePalette)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local MogStage = {}
MogStage.__index = MogStage

local COLORS = {
	Aura = UI.Colors.Cyan,
	Disrespect = UI.Colors.Pink,
	Goofy = UI.Colors.Green,
	Rematch = UI.Colors.Primary,
	Done = UI.Colors.Cyan,
	Plinth = Palette.Trim,
	Gold = UI.Colors.Accent,
	Dim = Palette.Chain,
	RingOff = Palette.Wall,
	Focus = UI.Colors.White,
}
local ICONS = { Aura = "aura", Disrespect = "zap", Goofy = "spring", Rematch = "mog", Done = "close" }
local ACTION = "MogStageInput"

local function cfg()
	return Config.MogStage
end

local function newPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	return p
end

-- An upright cylinder: Roblox cylinders lie along X, so turn it onto Y.
local function cylinder(height: number, width: number, at: Vector3, color: Color3, material: Enum.Material): Part
	return newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, width, width),
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material,
	})
end

-- Colours an icon, whether it is a glyph (text) or an uploaded image.
local function tint(icon: any, color: Color3, transparency: number)
	if icon:IsA("ImageLabel") then
		icon.ImageColor3 = color
		icon.ImageTransparency = transparency
	else
		icon.TextColor3 = color
		icon.TextTransparency = transparency
	end
end

local function outlined(label: TextLabel): TextLabel
	UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = label })
	return label
end

-- opts = {
--   folder: Folder,           -- where the stage's parts live (destroyed by the cutscene)
--   tweens: boolean,          -- rise, sink and pop (off in Calm and with Reduced Motion)
--   onAction: (action) -> (), -- what the player did
--   serverNow: () -> number,
-- }
function MogStage.new(opts: any)
	local self = setmetatable({}, MogStage)
	self.folder = opts.folder
	self.tweens = opts.tweens
	self.onAction = opts.onAction
	self.serverNow = opts.serverNow or function()
		return workspace:GetServerTimeNow()
	end
	self.up = false
	self.kind = nil :: string?
	self.items = {} :: { any } -- one per pedestal: { index, name, hit, parts, stack, key, ... }
	self.ring = {} :: { Part }
	self.window = nil :: { opensAt: number, closesAt: number }?
	self.starItem = nil :: any
	self.numeral = nil :: any
	self.hover = nil :: number?
	self.focus = cfg().GamepadStartIndex
	self.inputKind = MogPedestals.inputKind(UserInputService:GetLastInputType().Name) or "keyboard"
	self.stickSide = 0
	self.enabled = false -- the pedestals take input only while a window is open
	self.connections = {} :: { RBXScriptConnection }
	self.lastNumeral = nil :: number?
	self.hintMoves = false
	self.dead = false
	self:_bindInput()
	return self
end

-- Input ---------------------------------------------------------------------------------------------

-- Raycasts against a list of hitboxes only; returns the index of the one hit, or nil.
local function castAt(origin: Vector3, direction: Vector3, hits: { Instance }): number?
	if #hits == 0 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = hits
	local result = workspace:Raycast(origin, direction.Unit * 400, params)
	if not result then
		return nil
	end
	return result.Instance:GetAttribute("MogIndex")
end

-- What a ray hits: a pedestal's index (1, 2, 3), or 0 for the star, or nil. The pedestals are cast first and the
-- star only if none is hit, so the star's box can never take a tap meant for a pedestal's icon
-- (MogPedestals.pickHit is the same rule, which the spec measures).
function MogStage:_hitIndex(origin: Vector3, direction: Vector3): number?
	local pedestals = {}
	for _, item in self.items do
		table.insert(pedestals, item.hit)
	end
	local index = castAt(origin, direction, pedestals)
	if index ~= nil then
		return index
	end
	if self.starItem then
		return castAt(origin, direction, { self.starItem.hit })
	end
	return nil
end

function MogStage:_act(action: any)
	if self.dead or not action then
		return
	end
	self.onAction(action)
end

-- A tap, click or touch at a GUI position.
function MogStage:_tap(position: Vector2)
	local camera = workspace.CurrentCamera
	if not camera or not self.enabled then
		return
	end
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	local index = self:_hitIndex(ray.Origin, ray.Direction)
	if index == nil then
		return
	end
	if index == 0 then
		self:_act({ kind = "star" })
	else
		self:_act({ kind = "pick", index = index })
	end
end

function MogStage:_bindInput()
	local conns = self.connections
	table.insert(
		conns,
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed or self.dead then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				self:_tap(Vector2.new(input.Position.X, input.Position.Y))
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.LastInputTypeChanged:Connect(function(inputType)
			local kind = MogPedestals.inputKind(inputType.Name)
			if kind and kind ~= self.inputKind then
				self.inputKind = kind
				self:_refreshGlyphs()
			end
		end)
	)
	-- Keys and gamepad buttons go through ContextActionService so a handled button doesn't also jump or open a menu.
	local codes = {}
	for _, name in MogPedestals.keyNames() do
		table.insert(codes, Enum.KeyCode[name])
	end
	table.insert(codes, Enum.KeyCode.Thumbstick1)
	ContextActionService:BindActionAtPriority(ACTION, function(_, state, input)
		if self.dead then
			return Enum.ContextActionResult.Pass
		end
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			if self.enabled and self.kind ~= nil then
				local step, side = MogPedestals.stickStep(self.stickSide, input.Position.X)
				self.stickSide = side
				if step ~= 0 then
					self:_moveFocus(step)
				end
			end
			return Enum.ContextActionResult.Pass
		end
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Sink
		end
		local action = MogPedestals.actionForKey(input.KeyCode.Name)
		if not action then
			return Enum.ContextActionResult.Pass
		end
		if action.kind == "move" then
			self.inputKind = "gamepad"
			self:_moveFocus(action.delta)
		elseif action.kind == "confirm" then
			if self.enabled and self.kind then
				self:_act({ kind = "pick", index = self.focus })
			end
		elseif action.kind == "pick" then
			if self.enabled and self.kind then
				self:_act({ kind = "pick", index = action.index })
			end
		elseif action.kind == "star" then
			if self.enabled and self.starItem then
				self:_act({ kind = "star" })
			end
		else
			self:_act({ kind = action.kind }) -- leave, skip
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, table.unpack(codes))
	-- Hover (mouse) and the per-frame timer.
	table.insert(
		conns,
		RunService.RenderStepped:Connect(function()
			if self.dead then
				return
			end
			self:_update()
		end)
	)
end

function MogStage:_moveFocus(delta: number)
	if #self.items == 0 then
		return
	end
	self.focus = MogPedestals.stepFocus(self.focus, delta, #self.items)
	self:_refreshFocus()
end

-- Showing the stage ---------------------------------------------------------------------------------------

local function tweenTo(self: any, part: BasePart, goal: CFrame, seconds: number, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	if self.tweens then
		TweenService:Create(part, TweenInfo.new(seconds, style or Enum.EasingStyle.Back, direction or Enum.EasingDirection.Out), { CFrame = goal }):Play()
	else
		part.CFrame = goal
	end
end

-- Puts a part where it ends up, but starts it below the floor when the stage animates.
local function placeRising(self: any, part: BasePart)
	local goal = part.CFrame
	if self.tweens then
		part.CFrame = goal - Vector3.new(0, cfg().RiseDepth, 0)
		tweenTo(self, part, goal, cfg().RiseSeconds)
	end
end

-- A label stack above a plinth: the key, the icon, the name and (early on) the hint. The bottom of the
-- stack sits on the plinth whatever the distance, because a billboard in pixel units stays one size.
local function buildStack(adornee: BasePart, name: string, iconName: string, hint: string?): (BillboardGui, TextLabel, UIScale)
	local gui = UI.make("BillboardGui", {
		Name = "Stack",
		Adornee = adornee,
		Size = UDim2.fromOffset(170, 128),
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, 0.2, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 120,
		Active = false,
		Parent = adornee,
	})
	local holder = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local scale = UI.make("UIScale", { Parent = holder })
	local key = outlined(UI.label({
		Name = "Key",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 0,
		BackgroundColor3 = UI.Colors.Panel,
		Text = "",
		MaxTextSize = 20,
		MinTextSize = 16,
		Visible = false,
		Parent = holder,
	}))
	UI.corner(999).Parent = key
	local icon = UI.icon(iconName, 56)
	icon.LayoutOrder = 2
	icon.Parent = holder
	outlined(UI.label({ LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 24), Text = name, MaxTextSize = 20, MinTextSize = 16, Parent = holder }))
	if hint then
		local h = outlined(UI.label({
			Name = "Hint",
			LayoutOrder = 4,
			Size = UDim2.new(1, 0, 0, 18),
			Text = hint,
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 16,
			MinTextSize = 16,
			Parent = holder,
		}))
		h.Name = "Hint"
	end
	return gui, key, scale
end

-- Builds and raises the pedestals for a kind of choice. `kind` is "pick" (three moves and the star) or
-- "end" (Rematch and Done). `camera` = { cframe, fov, viewport } is the shot the player will be looking
-- through; `floorY` the height of the floor; `target` a point the row must stay in front of; `options` =
-- { hints = bool, starAvailable = bool, moves = {...} }.
function MogStage:rise(kind: string, camera: any, floorY: number, target: Vector3?, options: any)
	self:_tearDown()
	local stage = cfg()
	local columns = MogPedestals.columns(kind, camera.viewport)
	local plan = MogPedestals.plan(camera, floorY, columns, { target = target, heads = options.heads }, kind == "pick")
	self.kind, self.plan, self.up = kind, plan, true
	self.focus = if kind == "pick" then stage.GamepadStartIndex else 1
	local ids = if kind == "pick" then MogMoves.Order else { "Rematch", "Done" }
	for i, id in ids do
		local base = plan.layout.positions[i]
		local hitSize = plan.hitboxes[i]
		local width = MogPedestals.plinthWidth(hitSize.X)
		local color = COLORS[id]
		local item = { index = i, id = id, color = color, width = width, base = base, parts = {} }
		local plinth = cylinder(stage.PlinthHeight, width, base + Vector3.new(0, stage.PlinthHeight / 2, 0), COLORS.Plinth, Enum.Material.SmoothPlastic)
		plinth.Name = "Plinth" .. i
		local top = cylinder(0.18, width * 0.86, base + Vector3.new(0, stage.PlinthHeight + 0.09, 0), color, Enum.Material.Neon)
		top.Name = "Top"
		local rim = cylinder(0.24, width * 1.12, base + Vector3.new(0, stage.PlinthHeight - 0.02, 0), COLORS.Gold, Enum.Material.Neon)
		rim.Name = "GoldRim"
		rim.Transparency = 1
		local focusRing = cylinder(0.1, width * 1.4, base + Vector3.new(0, 0.05, 0), COLORS.Focus, Enum.Material.Neon)
		focusRing.Name = "Focus"
		focusRing.Transparency = 1
		local hit = newPart({
			Name = "Hit" .. i,
			Size = hitSize,
			CFrame = CFrame.new(plan.centers[i]) * plan.rotations[i],
			Transparency = 1,
			CanQuery = true,
		})
		hit:SetAttribute("MogIndex", i)
		for _, p in { plinth, top, rim, focusRing, hit } do
			p.Parent = self.folder
		end
		for _, p in { plinth, top, rim, focusRing } do
			placeRising(self, p)
		end
		item.hit, item.plinth, item.top, item.rim, item.focusRing = hit, plinth, top, rim, focusRing
		local name = if kind == "pick" then MogMoves.Moves[id].name else (if id == "Rematch" then "Rematch" else "Done")
		-- The pick pedestals carry the move hint early on; the Rematch pedestal says whether aura can still move (PA-2.4).
		local hint = if kind == "pick" and options.hints then MogPedestals.hint(id) elseif id == "Rematch" then options.rematchHint else nil
		item.stack, item.key, item.scale = buildStack(top, name, ICONS[id], hint)
		table.insert(self.items, item)
	end
	-- The star above the middle pedestal.
	if kind == "pick" then
		local star = plan.star
		local hit = newPart({ Name = "StarHit", Size = star.size, CFrame = CFrame.new(star.center) * star.rotation, Transparency = 1, CanQuery = true })
		hit:SetAttribute("MogIndex", 0)
		hit.Parent = self.folder
		local gui = UI.make("BillboardGui", {
			Name = "Star",
			Adornee = hit,
			Size = UDim2.fromOffset(stage.StarBillboard[1], stage.StarBillboard[2]),
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 120,
			Active = false,
			Parent = hit,
		})
		local holder = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 0),
			Parent = holder,
		})
		local scale = UI.make("UIScale", { Parent = holder })
		local icon = UI.icon("star", 56)
		icon.Parent = holder
		local label = outlined(UI.label({ Size = UDim2.new(1, 0, 0, 22), Text = "Signature", MaxTextSize = 20, MinTextSize = 16, Parent = holder }))
		self.starItem = { hit = hit, gui = gui, icon = icon, label = label, scale = scale, state = "ready" }
		self:setStar(if options.starAvailable == false then "spent" else "ready")
		local numeralGui = UI.make("BillboardGui", {
			Name = "Numerals",
			Adornee = newPart({ Name = "NumeralAnchor", Size = Vector3.one * 0.2, CFrame = CFrame.new(plan.numerals), Transparency = 1, Parent = self.folder }),
			Size = UDim2.fromOffset(stage.NumeralPixels, stage.NumeralPixels),
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 120,
			Active = false,
			Enabled = false,
		})
		numeralGui.Parent = numeralGui.Adornee
		-- The one text above the style scale (16/20/26/34/48): a diegetic countdown, 64 px at most so it never hides a lantern.
		local text = outlined(
			UI.label({ Size = UDim2.fromScale(1, 1), Text = "", TextColor3 = UI.Colors.Accent, MaxTextSize = 64, MinTextSize = 48, Parent = numeralGui })
		)
		self.numeral = { gui = numeralGui, label = text, scale = UI.make("UIScale", { Parent = text }) }
	end
	-- The ring of 12 neon segments.
	local count = #plan.ring
	for i, seg in plan.ring do
		local nextSeg = plan.ring[(i % count) + 1]
		local length = math.max(0.6, (nextSeg.position - seg.position).Magnitude * 0.8)
		local p = newPart({
			Name = "Ring" .. i,
			Size = Vector3.new(length, stage.RingThickness, stage.RingThickness * 1.6),
			CFrame = CFrame.lookAt(seg.position + Vector3.new(0, 0.16, 0), seg.position + Vector3.new(0, 0.16, 0) + seg.tangent)
				* CFrame.Angles(0, math.rad(90), 0),
			Color = UI.Colors.Cyan,
			Material = Enum.Material.Neon,
		})
		p.Parent = self.folder
		placeRising(self, p)
		self.ring[i] = p
	end
	self.hintMoves = options.hints == true
	self:_refreshGlyphs()
	self:_refreshFocus()
	if self.tweens then
		Sfx.play("BrickPop", 0.3, 1.4)
	end
end

-- Taking the stage down: the pedestals sink into the floor.
function MogStage:sink()
	if not self.up then
		return
	end
	self.enabled = false
	local seconds = cfg().SinkSeconds
	local old = self.folder:GetChildren()
	local items, starItem, numeral = self.items, self.starItem, self.numeral
	self.items, self.ring, self.starItem, self.numeral, self.up, self.kind, self.plan, self.window = {}, {}, nil, nil, false, nil, nil, nil
	for _, item in items do
		item.stack.Enabled = false
	end
	if starItem then
		starItem.gui.Enabled = false
	end
	if numeral then
		numeral.gui.Enabled = false
	end
	for _, p in old do
		if p:IsA("BasePart") then
			p.CanQuery = false
			if self.tweens then
				TweenService
					:Create(
						p,
						TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ CFrame = p.CFrame - Vector3.new(0, cfg().RiseDepth, 0) }
					)
					:Play()
				task.delay(seconds + 0.05, function()
					p:Destroy()
				end)
			else
				p:Destroy()
			end
		end
	end
end

function MogStage:_tearDown()
	for _, item in self.items do
		for _, key in { "hit", "plinth", "top", "rim", "focusRing" } do
			if item[key] then
				item[key]:Destroy()
			end
		end
	end
	if self.starItem then
		self.starItem.hit:Destroy()
	end
	if self.numeral then
		self.numeral.gui.Adornee:Destroy()
	end
	for _, p in self.ring do
		p:Destroy()
	end
	self.items, self.ring, self.starItem, self.numeral = {}, {}, nil, nil
	self.up, self.kind, self.plan, self.enabled, self.window = false, nil, nil, false, nil
end

-- States --------------------------------------------------------------------------------------------------

-- Opens the pick window: the pedestals take input and the ring counts down from `opensAt` to `closesAt`.
function MogStage:open(opensAt: number, closesAt: number)
	self.window = { opensAt = opensAt, closesAt = closesAt }
	self.enabled = true
	self.lastNumeral = nil
	for _, item in self.items do
		item.top.Transparency = 0
		item.rim.Transparency = 1
		item.stack.Enabled = true
	end
	self:_refreshFocus()
end

-- Closes input (the window ran out, or a pick went in) but leaves the pedestals standing.
function MogStage:closeInput()
	self.enabled = false
	if self.numeral then
		self.numeral.gui.Enabled = false
	end
end

-- The "star" state: "ready" | "charged" | "spent". Charging puts a gold rim on every pedestal.
function MogStage:setStar(state: string)
	local star = self.starItem
	if star then
		star.state = state
		if state == "charged" then
			tint(star.icon, UI.Colors.Accent, 0)
			star.label.Text = "Signature ON"
			star.label.TextColor3 = UI.Colors.Accent
			star.scale.Scale = if self.tweens then 1.2 else 1
			if self.tweens then
				TweenService:Create(star.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		elseif state == "spent" then
			tint(star.icon, COLORS.Dim, 0.5)
			star.label.Text = "Signature used"
			star.label.TextColor3 = UI.Colors.Muted
			star.scale.Scale = 1
		else
			tint(star.icon, UI.Colors.White, 0)
			star.label.Text = "Signature"
			star.label.TextColor3 = UI.Colors.Text
			star.scale.Scale = 1
		end
	end
	for _, item in self.items do
		item.rim.Transparency = if state == "charged" then 0 else 1
	end
end

-- The player's pick went in: that pedestal flashes gold (here only), the others dim.
function MogStage:lock(index: number)
	self.enabled = false
	for _, item in self.items do
		if item.index == index then
			item.top.Color = COLORS.Gold
			item.rim.Transparency = 0
			if self.tweens then
				item.scale.Scale = 1.15
				TweenService:Create(item.scale, TweenInfo.new(cfg().PickFlashSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		else
			item.top.Transparency = 0.7
			item.stack.Enabled = false
		end
	end
end

-- The pick didn't go through and the window is still open: put the pedestals back.
function MogStage:unlock()
	for _, item in self.items do
		item.top.Color = item.color
		item.top.Transparency = 0
		item.rim.Transparency = 1
		item.stack.Enabled = true
	end
	self.enabled = self.window ~= nil
end

-- A missed pick: the pedestals go grey.
function MogStage:grey()
	self.enabled = false
	for _, item in self.items do
		item.top.Color = COLORS.Dim
		item.rim.Transparency = 1
	end
	if self.numeral then
		self.numeral.gui.Enabled = false
	end
end

-- Glyphs and focus -----------------------------------------------------------------------------------------------

function MogStage:_refreshGlyphs()
	for _, item in self.items do
		local key = item.key
		if self.inputKind == "keyboard" and self.kind ~= nil then
			key.Text = tostring(item.index)
			key.Visible = true
		elseif self.inputKind == "gamepad" and item.index == self.focus then
			key.Text = "A"
			key.Visible = true
		else
			key.Visible = false
		end
	end
	self:_refreshFocus()
end

function MogStage:_refreshFocus()
	for _, item in self.items do
		local on = self.inputKind == "gamepad" and item.index == self.focus and self.enabled
		item.focusRing.Transparency = if on then 0.1 else 1
	end
	for _, item in self.items do
		local key = item.key
		if self.inputKind == "gamepad" then
			key.Text = "A"
			key.Visible = item.index == self.focus and self.enabled
		end
	end
end

-- Every frame ----------------------------------------------------------------------------------------------------------

function MogStage:_update()
	local now = self.serverNow()
	local window = self.window
	-- The ring: segments go out as the window runs down.
	if window and #self.ring > 0 then
		local lit = MogPedestals.ringLit(now, window.opensAt, window.closesAt, #self.ring)
		for i, p in self.ring do
			local on = i <= lit
			p.Color = if on then UI.Colors.Cyan else COLORS.RingOff
			p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	-- The numerals: 3, 2, 1 beside the star, a tick for each.
	local numeral = self.numeral
	if numeral and window and self.enabled then
		local n = MogPedestals.numeral(now, window.closesAt)
		if n ~= self.lastNumeral then
			self.lastNumeral = n
			if n then
				numeral.gui.Enabled = true
				numeral.label.Text = tostring(n)
				Sfx.play("WallBounce", Config.MogStage.TickVolume, 1.3)
				if self.tweens then
					numeral.scale.Scale = 1.5
					TweenService:Create(numeral.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			else
				numeral.gui.Enabled = false
			end
		end
	end
	-- Hover: a mouse over a pedestal grows it a little (a desktop touch of life; skipped with Reduced Motion).
	if self.inputKind == "keyboard" and self.enabled and self.tweens and #self.items > 0 then
		local camera = workspace.CurrentCamera
		local mouse = UserInputService:GetMouseLocation()
		local index = nil
		if camera then
			local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
			index = self:_hitIndex(ray.Origin, ray.Direction)
		end
		if index ~= self.hover then
			self.hover = index
			for _, item in self.items do
				local over = item.index == index
				TweenService
					:Create(item.scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = if over then cfg().HoverScale else 1 })
					:Play()
			end
		end
	end
end

function MogStage:destroy()
	if self.dead then
		return
	end
	self.dead = true
	pcall(function()
		ContextActionService:UnbindAction(ACTION)
	end)
	for _, c in self.connections do
		c:Disconnect()
	end
	self.connections = {}
	self:_tearDown()
end

return MogStage
