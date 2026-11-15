--!nonstrict
-- The signs of the scripted mog (docs/mog-cutscene.md sections 1 and 7): everything that
-- used to be text on a panel is now a sign in the world over the avatars, built from
-- BillboardGuis (pixel-sized, so the text is never under 16 px on a phone).
--
--   one block over each head: the callouts (the move names, "Super effective!", "<name> takes the
--     read") above a status row (a lantern - thinking, locked in, spinning - and the score pips)
--   one pair sign over the middle: "Clash!", "<name> wins the mog", "Good game! Rematch?"
--   plaques: the name plaque of an intro close-up
--
-- Every string comes from the caller, which takes it from MogScript (the presets in
-- MogMoves.Callouts, move names and display names). Signs hang on invisible anchor parts
-- at the floor marks, so they work the same for a player, an NPC regular and the Studio
-- practice bot (which has no body at all).
--
-- Billboards stay one pixel size whatever the distance, so every frame the blocks are nudged (in the
-- camera's right and up directions, MogPedestals.fitShift) to sit inside the safe area: under the top
-- bar and 8 px from the sides. The pair sign is pinned just under the top bar, and the blocks make room
-- for it while it shows.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MogPedestals = require(Shared.MogPedestals)
local Palette = require(Shared.VenuePalette)
local UI = require(script.Parent.UI)

local MogSigns = {}
MogSigns.__index = MogSigns

local TONES = {
	info = { fill = UI.Colors.Panel, text = UI.Colors.Text, stroke = UI.Colors.Muted },
	good = { fill = UI.Colors.Panel, text = UI.Colors.Accent, stroke = UI.Colors.Accent },
	star = { fill = UI.Colors.Accent, text = UI.Colors.OnAccent, stroke = UI.Colors.Outline },
}
local LANTERN = {
	thinking = UI.Colors.Cyan,
	locked = UI.Colors.Accent,
	off = Palette.Chain,
}
local STATUS_ORDER = 1000000 -- the status row is the last (lowest) item of a block
local BLOCK = Vector2.new(320, 220) -- the billboard of a block; signs and the row are centred in it
local PAIR = Vector2.new(360, 60)
local anchorCount = 0

local function anchorPart(folder: Instance, name: string, position: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.new(position)
	p.Parent = folder
	return p
end

local function billboard(anchor: BasePart, name: string, size: Vector2, height: number): BillboardGui
	return UI.make("BillboardGui", {
		Name = name,
		Adornee = anchor,
		Size = UDim2.fromOffset(size.X, size.Y),
		SizeOffset = Vector2.new(0, 0.5), -- the bottom edge sits at the anchor, so a stack grows upward
		StudsOffsetWorldSpace = Vector3.new(0, height, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 140,
		Active = false,
		Parent = anchor,
	})
end

local function bottomList(parent: Instance): UIListLayout
	return UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

-- opts = { folder, marks = { Vector3, Vector3 } (the floor points), names = { string, string }, readsToWin, tweens }
function MogSigns.new(opts: any)
	local self = setmetatable({}, MogSigns)
	local stage = Config.MogStage
	self.folder = opts.folder
	self.tweens = opts.tweens
	self.readsToWin = opts.readsToWin
	self.names = opts.names
	local a, b = opts.marks[1], opts.marks[2] -- floor points
	self.anchors = {
		[1] = anchorPart(self.folder, "Anchor1", a),
		[2] = anchorPart(self.folder, "Anchor2", b),
		pair = anchorPart(self.folder, "PairAnchor", (a + b) / 2),
	}
	self.blocks = {} :: { [any]: any } -- seat 1, seat 2 and "pair": { gui, holder, layout, order }
	self.status = {} :: { [number]: any }
	self.plaques = {} :: { Instance }
	self.plaqueStyle = {} :: { [number]: { color: Color3, thickness: number, gold: boolean? } } -- a worn hat's frame (ClashStage), per seat
	self.heights = stage
	self.dead = false
	anchorCount += 1
	self.bind = "MogSigns" .. anchorCount
	RunService:BindToRenderStep(self.bind, Enum.RenderPriority.Camera.Value + 2, function()
		if not self.dead then
			self:update()
		end
	end)
	return self
end

-- A pop-in for a sign or pip, unless the stage doesn't animate.
local function pop(self: any, scale: UIScale)
	if self.tweens then
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(Config.MogCutscene.SignPopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- Blocks ---------------------------------------------------------------------------------------------------

-- The block over a seat (1 or 2), or the pair sign ("pair"): created when first needed.
function MogSigns:_block(where: any)
	local existing = self.blocks[where]
	if existing then
		return existing
	end
	local gui = if where == "pair"
		then billboard(self.anchors.pair, "Pair", PAIR, self.heights.PairSignHeight)
		else billboard(self.anchors[where], "Block", BLOCK, self.heights.HeadTop)
	local holder = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	local layout = bottomList(holder)
	local block = { gui = gui, holder = holder, layout = layout, order = 0, base = gui.StudsOffsetWorldSpace }
	self.blocks[where] = block
	return block
end

-- The lantern and the pips over each head ----------------------------------------------------------------------

function MogSigns:showStatus()
	for seat = 1, 2 do
		if not self.status[seat] then
			local block = self:_block(seat)
			local row = UI.make("Frame", {
				LayoutOrder = STATUS_ORDER,
				Size = UDim2.fromOffset(110, 36),
				BackgroundTransparency = 1,
				Parent = block.holder,
			})
			UI.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = row,
			})
			local scale = UI.make("UIScale", { Parent = row })
			local lantern = UI.make("Frame", {
				LayoutOrder = 1,
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = LANTERN.off,
				Parent = row,
			}, { UI.make("UICorner", { CornerRadius = UDim.new(1, 0) }), UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3 }) })
			local gradient = UI.make("UIGradient", {
				Rotation = 0,
				Color = ColorSequence.new(UI.Colors.White, UI.Colors.Muted),
				Parent = lantern,
			})
			-- Locked in is shown by shape and a star as well as colour: a square lantern with a star in it.
			local mark = UI.icon(self.heights.LockedGlyph, 16)
			mark.AnchorPoint = Vector2.new(0.5, 0.5)
			mark.Position = UDim2.fromScale(0.5, 0.5)
			mark.Visible = false
			mark.Parent = lantern
			local pips = {}
			for i = 1, self.readsToWin do
				local pip = UI.make("Frame", {
					LayoutOrder = 1 + i,
					Size = UDim2.fromOffset(20, 20),
					BackgroundColor3 = LANTERN.off,
					BackgroundTransparency = 0.35,
					Parent = row,
				}, { UI.corner(999), UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3 }) })
				pips[i] = pip
			end
			self.status[seat] = { row = row, lantern = lantern, gradient = gradient, mark = mark, pips = pips, wins = 0, state = "off" }
			pop(self, scale)
		end
		self.status[seat].row.Visible = true
	end
end

function MogSigns:hideStatus()
	for _, s in self.status do
		s.row.Visible = false
	end
end

-- "thinking" | "locked" | "off". Locked is a gold square with a star in it, so it reads without colour.
function MogSigns:setLantern(seat: number, state: string)
	local s = self.status[seat]
	if not s then
		return
	end
	s.state = state
	s.gradient.Rotation = 0
	s.lantern.BackgroundColor3 = LANTERN[state] or LANTERN.off
	local locked = state == "locked"
	s.mark.Visible = locked
	local corner = s.lantern:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = if locked then UDim.new(0, 6) else UDim.new(1, 0)
	end
	if locked and self.tweens then
		local scale = s.lantern:FindFirstChild("Pulse") or UI.make("UIScale", { Name = "Pulse", Parent = s.lantern })
		scale.Scale = 1.4
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- Spins both lanterns for the drumroll of the suspense beat.
function MogSigns:spin(seconds: number)
	for _, s in self.status do
		s.lantern.BackgroundColor3 = LANTERN.thinking
		s.mark.Visible = false
		if self.tweens then
			s.gradient.Rotation = 0
			TweenService:Create(s.gradient, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Rotation = 720 }):Play()
		end
	end
end

-- The pips over a seat: the first `wins` are filled gold.
function MogSigns:setPips(seat: number, wins: number, animate: boolean?)
	local s = self.status[seat]
	if not s then
		return
	end
	for i, pip in s.pips do
		local filled = i <= wins
		pip.BackgroundColor3 = if filled then UI.Colors.Accent else LANTERN.off
		pip.BackgroundTransparency = if filled then 0 else 0.35
		if filled and i == wins and animate and s.wins < wins and self.tweens then
			local scale = pip:FindFirstChild("Pop") or UI.make("UIScale", { Name = "Pop", Parent = pip })
			scale.Scale = 1.7
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	s.wins = wins
end

-- Callout signs ----------------------------------------------------------------------------------------------

-- One sign over `where` (1, 2 or "pair"). `kind` tags it so a later call can clear a kind of sign:
-- "move" (the move names), "line" (everything else). `tone` is "info", "good" or "star".
function MogSigns:say(where: any, text: string, tone: string?, kind: string?, seconds: number?)
	if self.dead then
		return nil
	end
	local block = self:_block(where)
	block.order += 1
	local look = TONES[tone or "info"]
	local group = UI.make("CanvasGroup", {
		LayoutOrder = block.order,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = look.fill,
		Parent = block.holder,
	}, { UI.corner(12), UI.make("UIStroke", { Color = look.stroke, Thickness = 2 }) })
	group:SetAttribute("SignKind", kind or "line")
	UI.make("TextLabel", {
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = text,
		TextSize = 20,
		TextColor3 = look.text,
		Parent = group,
	}, { UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
	local scale = UI.make("UIScale", { Parent = group })
	pop(self, scale)
	if seconds then
		task.delay(seconds, function()
			self:_fadeOut(group)
		end)
	end
	return group
end

function MogSigns:_fadeOut(group: Instance)
	if not group.Parent then
		return
	end
	if self.tweens then
		local tween = TweenService:Create(group, TweenInfo.new(Config.MogCutscene.SignFadeSeconds), { GroupTransparency = 1 })
		tween.Completed:Once(function()
			group:Destroy()
		end)
		tween:Play()
	else
		group:Destroy()
	end
end

-- Clears the signs of one kind ("move" or "line") or, with nil, all of them. The status rows stay.
function MogSigns:clear(kind: string?)
	for _, block in self.blocks do
		for _, child in block.holder:GetChildren() do
			if child:IsA("CanvasGroup") and (kind == nil or child:GetAttribute("SignKind") == kind) then
				self:_fadeOut(child)
			end
		end
	end
end

-- Keeping the signs on screen ------------------------------------------------------------------------------------

-- The size of what a block shows now: the widest item and the stacked height, or nil if it shows nothing.
local function contentSize(block: any): Vector2?
	local items = 0
	local width = 0
	for _, child in block.holder:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			items += 1
			width = math.max(width, child.AbsoluteSize.X)
		end
	end
	if items == 0 then
		return nil
	end
	local height = block.layout.AbsoluteContentSize.Y
	return Vector2.new(math.max(width, 60), math.max(height, 36))
end

-- Every frame: each block is moved, in the camera's right and up directions, to sit inside the safe area; the
-- pair sign is pinned under the top bar and the blocks make room for it.
function MogSigns:update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cam = { cframe = camera.CFrame, fov = camera.FieldOfView, viewport = camera.ViewportSize }
	local stage = self.heights
	local pairBlock = self.blocks.pair
	local pairSize = if pairBlock then contentSize(pairBlock) else nil
	if pairBlock and pairSize then
		local point = self.anchors.pair.Position + pairBlock.base
		local shift = MogPedestals.fitShift(cam, point, pairSize.X, pairSize.Y, MogPedestals.safeRect(cam.viewport), stage.SafeTop)
		pairBlock.gui.StudsOffsetWorldSpace = pairBlock.base + shift
	end
	local safe = MogPedestals.safeRect(cam.viewport, if pairSize then stage.PairBand else 0)
	for seat = 1, 2 do
		local block = self.blocks[seat]
		local size = if block then contentSize(block) else nil
		if block and size then
			local point = self.anchors[seat].Position + block.base
			local shift = MogPedestals.fitShift(cam, point, size.X, size.Y, safe)
			block.gui.StudsOffsetWorldSpace = block.base + shift
		end
	end
end

-- Plaques --------------------------------------------------------------------------------------------------------

-- The name plaque of an intro close-up.
function MogSigns:plaque(seat: number, name: string, seconds: number)
	if self.dead then
		return
	end
	local gui = billboard(self.anchors[seat], "Plaque", Vector2.new(240, 52), self.heights.PlaqueHeight)
	local group = UI.make("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(14), UI.make("UIStroke", { Color = UI.Colors.Accent, Thickness = 3 }) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = name, TextColor3 = UI.Colors.Accent, MaxTextSize = 26, MinTextSize = 16, Parent = group })
	pop(self, UI.make("UIScale", { Parent = group }))
	table.insert(self.plaques, gui)
	self:_dress(gui, seat)
	task.delay(seconds, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
end

-- Puts the seat's plaque style (a worn hat's rarity frame) on one plaque: a stroke in the rarity colour, thicker for a better hat, and for
-- the gold frame a second inner stroke. Cosmetic only; the plaque keeps its size and its words.
function MogSigns:_dress(gui: Instance, seat: number)
	local style = self.plaqueStyle[seat]
	local group = gui:FindFirstChildOfClass("CanvasGroup")
	if not style or not group then
		return
	end
	local stroke = group:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = style.color
		stroke.Thickness = style.thickness
	end
	if style.gold and not group:FindFirstChild("GoldInner") then
		UI.make("Frame", {
			Name = "GoldInner",
			Size = UDim2.new(1, -10, 1, -10),
			Position = UDim2.fromOffset(5, 5),
			BackgroundTransparency = 1,
			Parent = group,
		}, { UI.corner(10), UI.make("UIStroke", { Color = style.color, Thickness = 2 }) })
	end
end

-- Sets the plaque style of a seat (the plaque shows now or later; one already up is dressed at once).
function MogSigns:setPlaqueStyle(seat: number, color: Color3, thickness: number, gold: boolean?)
	if self.dead then
		return
	end
	self.plaqueStyle[seat] = { color = color, thickness = thickness, gold = gold }
	for _, gui in self.plaques do
		if gui.Parent and gui.Adornee == self.anchors[seat] then
			self:_dress(gui, seat)
		end
	end
end

function MogSigns:clearPlaques()
	for _, gui in self.plaques do
		if gui.Parent then
			gui:Destroy()
		end
	end
	self.plaques = {}
end

function MogSigns:destroy()
	self.dead = true
	pcall(function()
		RunService:UnbindFromRenderStep(self.bind)
	end)
	self:clearPlaques()
	self.status, self.blocks = {}, {}
	if self.folder.Parent then
		self.folder:Destroy()
	end
end

return MogSigns
