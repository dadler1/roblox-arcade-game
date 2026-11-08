--!nonstrict
-- The panel every game is played in (card games-ui-overhaul, slice GS0): the cabinet or cafe table you sat at. Every rectangle
-- comes from the pure shared/GameLayout (side rails on a phone held sideways, a column on a phone held upright, a cabinet panel
-- on a tablet); this file only builds frames in them. People are cards (avatar with a turn ring, name, "You" tag, whose turn),
-- Leave takes two taps, and the game draws into `shell.body`, the Play rectangle.
--
-- The games' own API is unchanged: setTurn, addPill, setStatus, setFooter, body, panel, destroy.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadeKit = require(game.ReplicatedStorage.Shared.ArcadeKit)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local GameLayout = require(game.ReplicatedStorage.Shared.GameLayout)
local LeaveConfirm = require(game.ReplicatedStorage.Shared.LeaveConfirm)
local DrawnIcons = require(script.Parent.DrawnIcons)
local GameArt = require(script.Parent.GameArt)
local GameFx = require(script.Parent.GameFx)
local GameStage = require(script.Parent.GameStage)
local ArcadeShell = require(script.Parent.ArcadeShell)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local GameShell = {}
GameShell.__index = GameShell

export type Start = {
	matchId: string,
	gameType: string,
	gameName: string,
	you: number,
	names: { string },
	userIds: { number },
}

-- The seven arcade games take the retro shell (ArcadeShell); everything below this line is the cafe table of the board games.
local ARCADE = { Snake = true, SpellVolley = true, BrickBuddies = true, BasketToss = true, RunEscape = true, MountainRacers = true, SnackDrop = true }
local REGIONS = { "LeftRail", "RightRail", "Bar", "Header", "People", "Action", "Footer", "Deck", "Strip" }

-- Frames sit in the panel: a layout rect (screen pixels) becomes an offset from the panel's corner.
local function placeIn(frame: GuiObject, rect: any, origin: any)
	frame.Position = UDim2.fromOffset(rect.x - origin.x, rect.y - origin.y)
	frame.Size = UDim2.fromOffset(rect.w, rect.h)
end

local function makeFrame(parent: Instance, name: string, rect: any, origin: any, props: any?): Frame
	local frame = UI.make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		Parent = parent,
	})
	placeIn(frame, rect, origin)
	for key, value in props or {} do
		frame[key] = value
	end
	return frame
end

local function text(parent: Instance, name: string, rect: any, origin: any, props: any): TextLabel
	local label = UI.label(props)
	label.Name = name
	label.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	label.Parent = parent
	placeIn(label, rect, origin)
	return label
end

-- A drawn icon in a chunky button, left of its text (the flag on Leave): the button's padding makes room for it.
local function addDrawnIcon(button: TextButton, kind: string, px: number, color: Color3)
	local pad = button:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingLeft = UDim.new(0, pad.PaddingLeft.Offset + px + 6)
	end
	local icon = DrawnIcons.draw(button, kind, px, color)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, -(px + 6), 0.5, 0) -- UIPadding offsets children too
end

function GameShell.new(parent: Instance, start: Start, onForfeit: () -> ())
	if ARCADE[start.gameType] then
		return ArcadeShell.new(parent, start, onForfeit)
	end
	local self = setmetatable({}, GameShell)
	self.start = start
	self.deadline = nil :: number?
	self.turn = nil :: number?
	self.cards = {} :: { [number]: any }
	self.pills = {} :: { any }
	self.pillRects = {} :: { any }
	self.lastSecond = nil :: number?

	-- The layout is drawn for three sizes (GameStage): any other screen gets the nearest design scaled to fit.
	local stageParts = GameStage.make(parent :: any, { backdrop = true })
	local stage = stageParts.stage
	local safe = stageParts.safe
	self.stageParts = stageParts
	self.stage = stage
	self.safe = safe
	local layout = GameLayout.compute(safe, start.gameType, "play", { you = start.you, players = #start.names })
	self.layout = layout
	local by = layout.by
	local origin = layout.panel or { x = 0, y = 0, w = safe.w, h = safe.h }

	local panel = UI.make("Frame", {
		Name = "GamePanel",
		BackgroundColor3 = UI.Colors.Ink,
		BorderSizePixel = 0,
		Active = true, -- taps stop here and never reach the world behind
		Parent = stage,
	})
	panel.Position = UDim2.fromOffset(origin.x, origin.y)
	panel.Size = UDim2.fromOffset(origin.w, origin.h)
	if layout.mode == "wide" then
		UI.corner(Config.GameShell.PanelRadius).Parent = panel
	end
	UI.tableBezel(panel)
	-- The cabinet's outer edge is a quiet line: the identity colour is the neon line round the field (GameArt.cabinet).
	local edge = panel:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = UI.Colors.Border
	end
	self.panel = panel

	-- The regions of the layout, each a named frame (the audit reads LayoutRegion).
	for _, name in REGIONS do
		if by[name] then
			local region = makeFrame(panel, name, by[name], origin)
			region:SetAttribute("LayoutRegion", name)
			if name == "LeftRail" or name == "RightRail" then
				GameArt.railSkin(region) -- the cabinet's side panels (image art)
				region:SetAttribute("IntendedOverlap", GameLayout.Reasons.rail)
			end
		end
	end

	-- The marquee (portrait bar, tablet header): the game's name between two rows of steady bulbs, in the colour of its cabinet.
	if by.Marquee then
		local identity = UI.GameColors[start.gameType] or UI.Colors.WoodRim
		local marquee = makeFrame(panel, "Marquee", by.Marquee, origin, { BackgroundTransparency = 0, BackgroundColor3 = UI.Colors.Panel })
		UI.corner(12).Parent = marquee
		UI.stroke(identity, 2).Parent = marquee
		local label = UI.label({
			Name = "GameName",
			Size = UDim2.fromScale(1, 1),
			Text = start.gameName,
			TextColor3 = UI.Colors.Text,
			MaxTextSize = 26,
			MinTextSize = Config.UIKit.MinText,
			Parent = marquee,
		})
		label.TextXAlignment = Enum.TextXAlignment.Center
		local bulbs = UI.bulbs(marquee, {
			count = 9,
			size = 5,
			spread = true,
			litColor = identity,
			position = UDim2.new(0, 0, 1, -8),
		})
		bulbs.frame:SetAttribute("IntendedOverlap", GameLayout.Reasons.bulbs)
		bulbs.set(9)
		bulbs.frame.Size = UDim2.new(1, -24, 0, 5)
		bulbs.frame.Position = UDim2.new(0, 12, 1, -9)
	end

	-- Play: the game draws into this.
	local body = makeFrame(panel, "Play", by.Play or origin, origin)
	body:SetAttribute("LayoutRegion", "Play")
	self.body = body
	-- The frame round the field: dark plastic with a neon line in the cabinet's colour, or the cafe table's wood (image art).
	GameArt.cabinet(panel, body, { tint = UI.GameColors[start.gameType], wood = true })

	-- People.
	for i, name in start.names do
		local prefix = if by["Card" .. i] then "Card" .. i elseif by["Chip" .. i] then "Chip" .. i elseif i == 1 and by.Card then "Card" else nil
		if prefix then
			self.cards[i] = self:_card(panel, prefix, i, name, origin)
		end
	end

	-- Hint (boards and the tablet footer).
	if by.Hint then
		self.footerText = text(panel, "Hint", by.Hint, origin, {
			Text = "",
			TextColor3 = UI.Colors.Muted:Lerp(UI.Colors.Text, Config.GameShell.HintLift), -- Muted alone reads 4.3:1 on the tablet panel
			Font = UI.BodyFont,
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			TextWrapped = true,
		})
		self.footerText.Text = GameCopy.boardHint(start.gameType) or ""
	end

	-- Pills: the layout names them in order; addPill takes the next.
	for _, rect in layout.rects do
		if string.find(rect.name, "Pill$") then
			table.insert(self.pillRects, rect)
		end
	end
	table.sort(self.pillRects, function(a, b)
		if a.y ~= b.y then
			return a.y < b.y
		end
		return a.x < b.x
	end)

	self:_leave(panel, by.Leave, origin, onForfeit)

	-- Where the Aura Tournament banner shrinks to while this game is open (client/Tournament finds it by name): the small corner the
	-- board layout reserves (GameLayout, TournamentChipSlot). An empty frame paints nothing.
	makeFrame(panel, "TournamentChipSlot", by.TournamentChipSlot, origin)

	self.conn = RunService.RenderStepped:Connect(function()
		self:tick()
	end)
	return self
end

-- One player's card: the avatar in a turn ring, the name (one line, "…" when long), the "You" tag on yours, and whose turn.
function GameShell:_card(panel: Frame, prefix: string, index: number, name: string, origin: any)
	local by = self.layout.by
	local start = self.start
	local card = makeFrame(panel, prefix, by[prefix], origin, { BackgroundTransparency = 0, BackgroundColor3 = UI.Colors.PanelLight })
	UI.corner(12).Parent = card
	local stroke = UI.stroke(UI.Colors.Border, 2)
	stroke.Parent = card
	local parts = { card = card, stroke = stroke }
	local cardRect = by[prefix]

	local avatarRect = by[prefix .. "Avatar"]
	if avatarRect then
		local ring = by[prefix .. "Ring"]
		local avatar = UI.make("ImageLabel", { Name = "Avatar", BackgroundColor3 = UI.Colors.Panel, Parent = card }, { UI.corner(avatarRect.w) })
		placeIn(avatar, avatarRect, cardRect)
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(start.userIds[index], Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			end)
			if ok and avatar:IsDescendantOf(game) then
				avatar.Image = image
			end
		end)
		if ring and by[prefix .. "Bulbs"] then
			local holder = makeFrame(card, "TurnRing", ring, cardRect)
			holder:SetAttribute("IntendedOverlap", GameLayout.Reasons.ring)
			parts.bulbs = UI.bulbs(holder, {
				count = Config.GameShell.TurnBulbs,
				shape = "ring",
				size = 5,
				radius = ring.w / 2 - 3,
				litColor = UI.Colors.Text,
				unlitColor = UI.Colors.Border,
				position = UDim2.fromScale(0.5, 0.5),
				anchorPoint = Vector2.new(0.5, 0.5),
			})
			parts.bulbs.frame.Parent = holder
			parts.bulbs.set(0)
		end
	end
	local secondsRect = by[prefix .. "Seconds"]
	if secondsRect then
		local badge = UI.make(
			"Frame",
			{ Name = "Seconds", BackgroundColor3 = UI.Colors.Ink, Visible = false, Parent = card },
			{ UI.corner(12), UI.stroke(UI.Colors.Muted, 1) }
		)
		placeIn(badge, secondsRect, cardRect)
		badge:SetAttribute("IntendedOverlap", GameLayout.Reasons.seconds)
		parts.secondsBadge = badge
		parts.seconds = UI.label({ Size = UDim2.fromScale(1, 1), Text = "", MaxTextSize = 16, MinTextSize = Config.UIKit.MinText, Parent = badge })
		parts.seconds.TextXAlignment = Enum.TextXAlignment.Center
	end
	local chipRect = by[prefix .. "SideChip"]
	if chipRect then
		local chip = UI.make(
			"Frame",
			{ Name = "SideChip", BackgroundColor3 = if index == 1 then UI.Colors.Red else UI.Colors.Blue, Parent = card },
			{ UI.corner(chipRect.w), UI.stroke(UI.Colors.Outline, 2) }
		)
		placeIn(chip, chipRect, cardRect)
		chip:SetAttribute("IntendedOverlap", GameLayout.Reasons.sideChip)
	end
	local nameRect = by[prefix .. "Name"]
	if nameRect then
		parts.name = text(card, "Name", nameRect, cardRect, {
			Text = GameCopy.cardName(name),
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextScaled = false,
			TextSize = 20,
		})
	end
	local youRect = by[prefix .. "You"]
	if youRect and index == start.you then
		local tag = UI.make("Frame", { Name = "You", BackgroundColor3 = UI.Colors.Accent, Parent = card }, { UI.corner(10) })
		placeIn(tag, youRect, cardRect)
		local label = UI.label({
			Size = UDim2.fromScale(1, 1),
			Text = GameCopy.shell.you,
			TextColor3 = UI.Colors.OnAccent,
			MaxTextSize = 16,
			MinTextSize = Config.UIKit.MinText,
			Parent = tag,
		})
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	local statusRect = by[prefix .. "Status"]
	if statusRect then
		parts.status = text(card, "Status", statusRect, cardRect, {
			Text = "",
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = 16,
			MinTextSize = Config.UIKit.MinText,
			TextScaled = false,
			TextSize = 16,
		})
	end
	return parts
end

-- Leave: the first tap turns it into "Sure?" with a draining bar for ConfirmSeconds, a second tap after the guard forfeits.
function GameShell:_leave(panel: Frame, rect: any, origin: any, onForfeit: () -> ())
	local cfg = Config.GameShell
	local confirm = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
	-- The stage is scaled to fit the screen (GameStage), so the button is grown, about its centre, until it is MinTap px on the glass
	-- (a tablet held upright scales the stage to 0.75: 44 design px would be 33).
	local fit = self.stage:FindFirstChildOfClass("UIScale")
	local function leaveRect()
		return GameLayout.tapRect(rect, if fit then fit.Scale else 1)
	end
	local grown = leaveRect()
	local button = UI.chunkyButton(panel, { role = "secondary", text = GameCopy.shell.leave, size = UDim2.fromOffset(grown.w, grown.h) })
	button.Name = "Leave"
	placeIn(button, grown, origin)
	addDrawnIcon(button, "flag", 20, UI.Colors.Text)
	self.leaveButton = button
	local function drainRectOf(r: any)
		return { x = r.x, y = r.y + r.h - GameLayout.C.Drain.h, w = r.w, h = GameLayout.C.Drain.h }
	end
	local drainRect = drainRectOf(grown)
	local drain =
		makeFrame(panel, "DrainBar", drainRect, origin, { BackgroundTransparency = 0, BackgroundColor3 = UI.Colors.White, Visible = false, ZIndex = 5 })
	UI.corner(2).Parent = drain
	drain:SetAttribute("IntendedOverlap", GameLayout.Reasons.drain)
	self.drain = drain
	if fit then
		fit:GetPropertyChangedSignal("Scale"):Connect(function() -- the screen turned or resized
			grown = leaveRect()
			drainRect = drainRectOf(grown)
			button.Size = UDim2.fromOffset(grown.w, grown.h)
			placeIn(button, grown, origin)
			drain.Position = UDim2.fromOffset(drainRect.x - origin.x, drainRect.y - origin.y) -- also while armed: the bar follows the button
			if not drain.Visible then
				drain.Size = UDim2.fromOffset(drainRect.w, drainRect.h)
			end
		end)
	end
	local token = 0
	local function revert()
		button.Text = GameCopy.shell.leave
		button.BackgroundColor3 = UI.Colors.PanelLight
		button.TextColor3 = UI.Colors.Text
		drain.Visible = false
	end
	button.Activated:Connect(function()
		local result = confirm:press(os.clock())
		if result == "armed" then
			token += 1
			local mine = token
			button.Text = GameCopy.shell.sure
			button.BackgroundColor3 = UI.Colors.Badge -- white on Badge is 5.3:1
			button.TextColor3 = UI.Colors.White
			drain.Visible = true
			drain.Size = UDim2.fromOffset(drainRect.w, drainRect.h)
			if not UI.reducedMotion() then -- with reduced motion the bar stays full until the button reverts
				GameFx.tween(drain, cfg.ConfirmSeconds, { Size = UDim2.fromOffset(0, drainRect.h) }, Enum.EasingStyle.Linear)
			end
			task.delay(cfg.ConfirmSeconds, function()
				if token == mine and button:IsDescendantOf(game) then
					revert()
				end
			end)
		elseif result == "fire" then
			token += 1
			revert()
			UI.setButtonState(button, "loading") -- the match is ending: no further taps
			onForfeit()
		end
	end)
end

-- Highlights whose turn it is and starts the countdown to `deadline` (server time). Pass nil to hide both.
function GameShell:setTurn(turn: number?, deadline: number?)
	local changed = turn ~= self.turn
	self.turn = turn
	self.deadline = deadline
	self.turnSeconds = if deadline then math.max(1, deadline - workspace:GetServerTimeNow()) else nil
	self.lastSecond = nil
	for i, card in self.cards do
		local active = turn == i
		card.stroke.Color = if active then UI.Colors.Frame else UI.Colors.Border
		card.stroke.Thickness = if active then 3 else 2
		-- The side not on turn dims, so whose turn it is reads without the words.
		card.card.BackgroundTransparency = if turn and not active then Config.GameShell.DimTransparency else 0
		if card.secondsBadge then
			card.secondsBadge.Visible = active and deadline ~= nil
		end
		if card.status then
			card.status.Text = if not turn
				then ""
				elseif active and i == self.start.you then GameCopy.shell.yourTurn
				elseif active then GameCopy.shell.theirTurn
				else ""
		end
		if card.bulbs then
			card.bulbs.set(if active and deadline then Config.GameShell.TurnBulbs else 0)
			card.bulbs.setColor(UI.Colors.Text)
		end
	end
	if changed and turn == self.start.you then
		Sfx.play("PaddleHit")
	end
end

-- Adds a score, lives or timer pill (one-player games): the next pill rectangle of the layout. Nil when the layout has no more.
function GameShell:addPill(icon: string, value: any): { frame: Frame, set: (any) -> () }?
	local rect = self.pillRects[#self.pills + 1]
	if not rect then
		return nil
	end
	local by = self.layout.by
	local holder = if rect.parent and rect.parent ~= "GamePanel" then self.panel:FindFirstChild(rect.parent, true) else nil
	local origin = if holder and by[rect.parent] then by[rect.parent] else (self.layout.panel or { x = 0, y = 0 })
	local pill = UI.pill(holder or self.panel, icon, value)
	pill.frame.AutomaticSize = Enum.AutomaticSize.None
	placeIn(pill.frame, rect, origin)
	table.insert(self.pills, pill)
	return pill
end

-- The one contextual primary action (Checkers mid-chain "Done"): a chunky primary button in the layout's Done rectangle, hidden until
-- the game shows it. Nil when the layout has no Done rectangle for this game.
function GameShell:contextButton(label: string, onTap: () -> ()): TextButton?
	local rect = self.layout.by.Done
	if not rect then
		return nil
	end
	local origin = self.layout.panel or { x = 0, y = 0 }
	local button = UI.chunkyButton(self.panel, { role = "primary", text = label, size = UDim2.fromOffset(rect.w, rect.h) })
	button.Name = "Done"
	placeIn(button, rect, origin)
	button.Visible = false
	button.Activated:Connect(onTap)
	return button
end

-- A game's status line (a score, "Level 3", "Get ready…"): a small pill over the top of the play area until the game is converted
-- to its own pills and cards (slices GS2 to GS5). Empty text hides it.
function GameShell:setStatus(line: string)
	if line == "" then
		if self.statusPill then
			self.statusPill.Visible = false
		end
		return
	end
	if not self.statusPill then
		local pill = UI.make("Frame", {
			Name = "StatusPill",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(0, GameLayout.C.Pill.h),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = UI.Colors.Panel,
			BackgroundTransparency = 0.15,
			ZIndex = 4,
			Parent = self.body,
		}, {
			UI.corner(999),
			UI.stroke(UI.Colors.Border, 2),
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		})
		pill:SetAttribute("IntendedOverlap", GameLayout.Reasons.status)
		self.statusLabel = UI.label({
			Name = "Status",
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "",
			TextScaled = false,
			TextSize = 20,
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			ZIndex = 5,
			Parent = pill,
		})
		self.statusPill = pill
	end
	self.statusPill.Visible = true
	self.statusLabel.Text = line
end

-- The hint line, where the layout has one (the boards and the tablet footer). A game's own text shows only if it fits the
-- budget (8 words) and says nothing the design forbids; otherwise the board's short hint from GameCopy does.
function GameShell:setFooter(hint: string)
	if not self.footerText then
		return
	end
	local fallback = GameCopy.boardHint(self.start.gameType) or ""
	if hint == "" or GameCopy.words(hint) > 8 or string.find(string.lower(hint), "connect", 1, true) then
		self.footerText.Text = fallback
	else
		self.footerText.Text = hint
	end
end

-- The pictogram of each intro caption (drawn icons; the pictorial art comes with the uploaded PNGs, decision D10).
local PICTO_KINDS = {
	Snake = { "right" },
	SpellVolley = { "star" },
	BrickBuddies = { "up" },
	BasketToss = { "left", "timer", "up" },
	RunEscape = { "up", "bolt", "flag" },
	MountainRacers = { "left" },
	SnackDrop = { "down", "cross" },
}

-- The shared intro (GS0-g): the cabinet's marquee card (a brass plate on a board table) over the play area with the game's
-- name, up to three pictograms with their captions, bulbs that chase once, and "3, 2, 1, Go!" in the game's colour; then
-- `onDone`. opts: points (Bagel Tennis target), device ("touch" or "keys"), digits (false: no countdown, the card holds
-- for IntroHoldSeconds). With reduced motion the bulbs do not chase and the digits change without a pop.
function GameShell:intro(options: { points: number?, device: string?, digits: boolean? }?, onDone: (() -> ())?)
	local opts: any = options or {}
	local start = self.start
	local captions = GameCopy.pictos(start.gameType, opts.device or "touch", opts.points)
	local layout = GameLayout.compute(self.safe, start.gameType, "intro", { you = start.you, players = #start.names, pictos = math.max(#captions, 1) })
	local by = layout.by
	local origin = self.layout.panel or { x = 0, y = 0, w = self.safe.w, h = self.safe.h }
	local identity = UI.GameColors[start.gameType] or UI.Colors.WoodRim
	local cfg = Config.GameShell
	local root = by.Intro or by.Plate
	local layer = makeFrame(self.panel, "Intro", root, origin, { BackgroundTransparency = 0, BackgroundColor3 = UI.Colors.Panel, ZIndex = 30, Active = false })
	UI.corner(14).Parent = layer
	UI.stroke(identity, 3).Parent = layer
	layer:SetAttribute("IntendedOverlap", GameLayout.Reasons.intro)
	local function nameLabel(rect: any, textSize: number)
		local label = text(layer, "IntroName", rect, root, {
			Text = start.gameName,
			TextColor3 = UI.Colors.Text,
			MaxTextSize = textSize,
			MinTextSize = Config.UIKit.MinText,
			ZIndex = 31,
		})
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		if layer:IsDescendantOf(game) then
			layer:Destroy()
		end
		if onDone then
			onDone()
		end
	end
	if by.Plate then
		-- a board: the brass plate with the game's name, held a moment
		nameLabel(by.PlateName, 26)
		task.delay(cfg.IntroHoldSeconds, finish)
		return layer
	end
	local bulbs = UI.bulbs(layer, { count = 9, spread = true, litColor = identity, position = UDim2.new(0, 0, 0, 0) })
	placeIn(bulbs.frame, by.IntroBulbs, root)
	bulbs.set(9)
	-- the Game gui draws by absolute ZIndex: the bulbs rise with the layer
	bulbs.frame.ZIndex = 31
	for _, d in bulbs.frame:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 31
		end
	end
	if not UI.reducedMotion() then
		bulbs.chase()
	end
	nameLabel(by.IntroName, 34)
	local kinds = PICTO_KINDS[start.gameType] or {}
	for index, caption in captions do
		local icon = by["Picto" .. index .. "Icon"]
		local captionRect = by["Picto" .. index .. "Caption"]
		if icon and kinds[index] then
			local drawn = DrawnIcons.draw(layer, kinds[index], icon.w, identity)
			placeIn(drawn, icon, root)
			drawn.ZIndex = 31
			for _, d in drawn:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 31
				end
			end
		end
		if captionRect then
			local label = text(layer, "Caption" .. index, captionRect, root, {
				Text = caption,
				TextColor3 = UI.Colors.Muted,
				Font = UI.BodyFont,
				MaxTextSize = 16,
				MinTextSize = Config.UIKit.MinText,
				ZIndex = 31,
			})
			label.TextXAlignment = Enum.TextXAlignment.Center
		end
	end
	local digit =
		text(layer, "IntroDigit", by.IntroDigit, root, { Text = "", TextColor3 = identity, MaxTextSize = 48, MinTextSize = Config.UIKit.MinText, ZIndex = 31 })
	digit.TextXAlignment = Enum.TextXAlignment.Center
	local scale = UI.make("UIScale", { Parent = digit })
	if opts.digits == false then
		task.delay(cfg.IntroHoldSeconds, finish)
		return layer
	end
	task.spawn(function()
		for n, word in GameCopy.countdown do
			if not layer:IsDescendantOf(game) then
				return
			end
			digit.Text = word
			Sfx.play(if n == #GameCopy.countdown then "PaddleHit" else "WallBounce")
			if not UI.reducedMotion() then
				scale.Scale = Config.UIKit.CountdownPop
				GameFx.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			task.wait(if n == #GameCopy.countdown then Config.UIKit.CountdownGoSeconds else Config.UIKit.CountdownSeconds)
		end
		finish()
	end)
	return layer
end

-- A word over the play area (the flash layer: "Point!", "Faster!", "Crashed!"): one size, shown for `seconds` (default
-- Config.GameShell.FlashSeconds), then gone. A new flash replaces the last. Static under reduced motion.
function GameShell:flash(word: string, color: Color3?, seconds: number?)
	if self.flashLabel then
		self.flashLabel:Destroy()
	end
	local width = math.clamp(ArcadeKit.textWidth(word, 34) + 32, GameLayout.C.Flash.w / 2, self.layout.play.w - 16)
	local layout = GameLayout.compute(self.safe, self.start.gameType, "flash", { you = self.start.you, players = #self.start.names, flashW = width })
	local rect = layout.by.Flash
	local origin = self.layout.panel or { x = 0, y = 0, w = self.safe.w, h = self.safe.h }
	local label = text(self.panel, "Flash", rect, origin, {
		Text = word,
		TextColor3 = color or UI.Colors.Text,
		MaxTextSize = 34,
		MinTextSize = Config.UIKit.MinText,
		ZIndex = 25,
	})
	label.TextXAlignment = Enum.TextXAlignment.Center
	label:SetAttribute("IntendedOverlap", GameLayout.Reasons.flash)
	UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3, Parent = label })
	self.flashLabel = label
	task.delay(seconds or Config.GameShell.FlashSeconds, function()
		if self.flashLabel == label then
			self.flashLabel = nil
		end
		if label:IsDescendantOf(game) then
			label:Destroy()
		end
	end)
end

function GameShell:tick()
	if not (self.turn and self.deadline) then
		return
	end
	local cfg = Config.GameShell
	local left = math.max(0, self.deadline - workspace:GetServerTimeNow())
	local lit, urgent = GameFxRules.ring(left, self.turnSeconds or left, cfg.TurnBulbs, cfg.UrgentSeconds)
	local card = self.cards[self.turn]
	if not card then
		return
	end
	local whole = math.ceil(left)
	-- only what changed is written: the ring changes once a bulb, the number once a second
	if card.shownSeconds ~= whole then
		card.shownSeconds = whole
		if card.seconds then
			card.seconds.Text = tostring(whole)
		end
	end
	if card.shownLit ~= lit then
		card.shownLit = lit
		if card.bulbs then
			card.bulbs.set(lit)
		end
	end
	if card.shownUrgent ~= urgent then
		card.shownUrgent = urgent
		if card.bulbs then
			card.bulbs.setColor(if urgent then UI.Colors.Bad else UI.Colors.Text)
		end
		card.stroke.Color = if urgent then UI.Colors.Bad else UI.Colors.Frame
		if card.secondsBadge then
			card.secondsBadge.BackgroundColor3 = if urgent then UI.Colors.Badge else UI.Colors.Ink
		end
	end
	if urgent and self.turn == self.start.you and self.lastSecond ~= whole and whole > 0 then
		self.lastSecond = whole
		Sfx.play("WallBounce")
	end
end

function GameShell:destroy()
	self.conn:Disconnect()
	self.panel:Destroy()
	self.stageParts.destroy()
end

return GameShell
