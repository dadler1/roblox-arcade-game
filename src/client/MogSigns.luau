--!nonstrict
-- The signs of the scripted mog (docs/mog-cutscene.md sections 1 and 7): everything that
-- used to be text on a panel is now a sign in the world over the avatars, built from
-- BillboardGuis (pixel-sized, so the text is never under 16 px on a phone).
--
--   status    a lantern (thinking, locked in, spinning) and the score pips over each head
--   callouts  the move signs, "Super effective!", "<name> takes the read", "Good game! Rematch?"
--   plaques   the name plaque of an intro close-up
--
-- Every string comes from the caller, which takes it from MogScript (the presets in
-- MogMoves.Callouts, move names and display names). Signs hang on invisible anchor parts
-- at the floor marks, so they work the same for a player, an NPC regular and the Studio
-- practice bot (which has no body at all).

local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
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
	off = Color3.fromRGB(70, 66, 88),
}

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

local function billboard(anchor: BasePart, name: string, size: UDim2, height: number): BillboardGui
	return UI.make("BillboardGui", {
		Name = name,
		Adornee = anchor,
		Size = size,
		SizeOffset = Vector2.new(0, 0.5), -- the bottom edge sits at the anchor, so a stack grows upward
		StudsOffsetWorldSpace = Vector3.new(0, height, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 140,
		Active = false,
		Parent = anchor,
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
	self.status = {} :: { [number]: any }
	self.stacks = {} :: { [any]: { gui: BillboardGui, holder: Frame } }
	self.plaques = {} :: { Instance }
	self.heights = stage
	self.dead = false
	return self
end

-- A pop-in for a sign or pip, unless the stage doesn't animate.
local function pop(self: any, scale: UIScale)
	if self.tweens then
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(Config.MogCutscene.SignPopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- The lantern and the pips over each head --------------------------------------------------------------

function MogSigns:showStatus()
	for seat = 1, 2 do
		if not self.status[seat] then
			local gui = billboard(self.anchors[seat], "Status", UDim2.fromOffset(150, 40), self.heights.LanternHeight)
			local row = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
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
			}, { UI.corner(999), UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3 }) })
			local gradient = UI.make("UIGradient", {
				Rotation = 0,
				Color = ColorSequence.new(UI.Colors.White, Color3.fromRGB(190, 190, 190)),
				Parent = lantern,
			})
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
			self.status[seat] = { gui = gui, lantern = lantern, gradient = gradient, pips = pips, wins = 0, state = "off", spinning = false }
			pop(self, scale)
		end
		self.status[seat].gui.Enabled = true
	end
end

function MogSigns:hideStatus()
	for _, s in self.status do
		s.gui.Enabled = false
	end
end

-- "thinking" | "locked" | "off". Thinking pulses (unless the stage doesn't animate).
function MogSigns:setLantern(seat: number, state: string)
	local s = self.status[seat]
	if not s then
		return
	end
	s.state = state
	s.spinning = false
	s.gradient.Rotation = 0
	local color = LANTERN[state] or LANTERN.off
	s.lantern.BackgroundColor3 = color
	if state == "locked" and self.tweens then
		local scale = s.lantern:FindFirstChild("Pulse") or UI.make("UIScale", { Name = "Pulse", Parent = s.lantern })
		scale.Scale = 1.4
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- Spins both lanterns for the drumroll of the suspense beat.
function MogSigns:spin(seconds: number)
	for _, s in self.status do
		s.lantern.BackgroundColor3 = LANTERN.thinking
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

-- The stack of signs over a seat (1 or 2) or over the pair.
function MogSigns:_stack(where: any)
	local existing = self.stacks[where]
	if existing then
		return existing
	end
	local height = if where == "pair" then self.heights.PairSignHeight else self.heights.CalloutHeight
	local gui = billboard(self.anchors[where], "Callouts", UDim2.fromOffset(360, 200), height)
	local holder = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local stack = { gui = gui, holder = holder, order = 0 }
	self.stacks[where] = stack
	return stack
end

-- One sign over `where` (1, 2 or "pair"). `kind` tags it so a later call can clear a kind of sign:
-- "move" (the move names), "line" (everything else). `tone` is "info", "good" or "star".
function MogSigns:say(where: any, text: string, tone: string?, kind: string?, seconds: number?)
	if self.dead then
		return nil
	end
	local stack = self:_stack(where)
	stack.order += 1
	local look = TONES[tone or "info"]
	local group = UI.make("CanvasGroup", {
		LayoutOrder = stack.order,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = look.fill,
		Parent = stack.holder,
	}, { UI.corner(12), UI.make("UIStroke", { Color = look.stroke, Thickness = 2 }) })
	group:SetAttribute("SignKind", kind or "line")
	UI.make("TextLabel", {
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = text,
		TextSize = 22,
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

-- Clears the signs of one kind ("move" or "line") or, with nil, all of them.
function MogSigns:clear(kind: string?)
	for _, stack in self.stacks do
		for _, child in stack.holder:GetChildren() do
			if child:IsA("GuiObject") and (kind == nil or child:GetAttribute("SignKind") == kind) then
				self:_fadeOut(child)
			end
		end
	end
end

-- The name plaque of an intro close-up.
function MogSigns:plaque(seat: number, name: string, seconds: number)
	if self.dead then
		return
	end
	local gui = billboard(self.anchors[seat], "Plaque", UDim2.fromOffset(240, 52), self.heights.PlaqueHeight)
	local group = UI.make("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(14), UI.make("UIStroke", { Color = UI.Colors.Accent, Thickness = 3 }) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = name, TextColor3 = UI.Colors.Accent, MaxTextSize = 28, MinTextSize = 16, Parent = group })
	pop(self, UI.make("UIScale", { Parent = group }))
	table.insert(self.plaques, gui)
	task.delay(seconds, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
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
	self:clearPlaques()
	self.status, self.stacks = {}, {}
	if self.folder.Parent then
		self.folder:Destroy()
	end
end

return MogSigns
