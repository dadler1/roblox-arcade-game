--!nonstrict
-- Progress surfaces (R-0048 P4, docs/ui/progression-without-a-wall.md): the earned-today bar under the ticket readout, the Earned today
-- card it opens and the Mastery window. Built with UI.make from the pure numbers in shared/PoolLayout and shared/MasteryLayout.
-- The server decides everything (the pool in the Profile push, Mastery in MasteryState); this only draws it and sends two requests:
-- "show my Mastery" and "show this earned title". Nothing here sells, links to or mentions the shop. Nothing animates at rest; a
-- payout grows the bar once (no tween under UI.reducedMotion). Every window is the window family's (UI.window) with the red Close.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local DoorLayout = require(Shared.DoorLayout)
local MasteryLayout = require(Shared.MasteryLayout)
local MasteryRules = require(Shared.MasteryRules)
local Net = require(Shared.Net)
local PoolLayout = require(Shared.PoolLayout)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local Progress = {}

local C = UI.Colors
local COPY = PoolLayout.Copy
local MCOPY = MasteryLayout.Copy
local gui: ScreenGui
local hudGui: ScreenGui
local bar: any = nil -- the HUD bar: { frame, fill, disc, done, track, words }
local barKind: string? = nil -- the class the bar was built for ("hud" or "hudTablet")
local barFraction = -1
local card: Frame? = nil
local cardParts: any = nil
local mastery: Frame? = nil
local masteryParts: any = nil
local masteryView: any = nil -- the last MasteryState view
local selected = "Trophies" -- the rail entry showing in the Mastery pane
local hudVisible = true

local function nowSeconds(): number
	return os.time()
end

local function view(): any
	return PoolLayout.view(State.profile.pool, nowSeconds())
end

local function text(parent: Instance, name: string, props: { [string]: any }): TextLabel
	props.Name = name
	props.Parent = parent
	return UI.label(props)
end

-- The earned-today bar on the HUD -------------------------------------------------------------------------------------------------

local function buildBar()
	if bar and bar.frame then
		bar.frame:Destroy()
	end
	local size = hudGui.AbsoluteSize
	local layout = PoolLayout.bar(size)
	barKind = DoorLayout.readout(size).stub
	local frame = UI.make("TextButton", {
		Name = "EarnedTodayBar",
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(layout.pos.X, layout.pos.Y),
		Size = UDim2.fromOffset(layout.size.X, layout.size.Y),
		BackgroundColor3 = C.White, -- under the gradient
		Parent = hudGui,
	}, {
		UI.corner(layout.radius),
		-- a meter, not a balance: a dark outline, and gold only as the fill (R-0060)
		UI.make("UIStroke", { Color = C.Outline, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.PanelLight, C.Ink) }),
	})
	local track = UI.make("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(layout.track.x, layout.track.y),
		Size = UDim2.fromOffset(layout.track.w, layout.track.h),
		BackgroundTransparency = 1, -- no box inside the box: the track is the inside of the bar
		Active = false,
		Parent = frame,
	})
	-- The ticket icon and the words ("Today 45/90"), one group centred on the bar over the fill: the button says what it is and
	-- what it opens (LB2, studio run 2 finding 4; R-0060).
	local group = UI.make("Frame", {
		Name = "Words",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Active = false,
		Parent = frame,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, layout.icon.gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	group:SetAttribute("IntendedOverlap", "the words sit on the fill")
	-- the ticket on a dark disc: a gold glyph alone vanished on the gold fill (R-0060 capture)
	local disc = UI.make("Frame", {
		Name = "Disc",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(layout.icon.size, layout.icon.size),
		BackgroundColor3 = C.Ink,
		BorderSizePixel = 0,
		ZIndex = 3,
		Active = false,
		Parent = group,
	}, { UI.corner(layout.icon.size), UI.stroke(C.Outline, 2) })
	local icon = UI.icon("ticket", math.floor(layout.icon.size * 0.75 + 0.5))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ZIndex = 4
	for _, part in icon:GetDescendants() do
		if part:IsA("GuiObject") then
			part.ZIndex = 4 -- the HUD's ZIndexBehavior is Global
		end
	end
	icon.Parent = disc
	-- Once today's tickets are done a tick takes the ticket's place: a white outlined check on a green disc, full icon
	-- size and clear of the shop "+" (the old tick on the bar's corner was a thin line 1 px from it; R-0060).
	local done = UI.make("Frame", {
		Name = "DoneDisc",
		LayoutOrder = 1,
		Size = disc.Size,
		BackgroundColor3 = C.Good,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
		Active = false,
		Parent = group,
	}, { UI.corner(layout.icon.size), UI.stroke(C.Outline, 2) })
	local tick = DrawnIcons.draw(nil, "tick", math.floor(layout.icon.size * 0.75 + 0.5), C.White, { outline = C.Outline })
	tick.AnchorPoint = Vector2.new(0.5, 0.5)
	tick.Position = UDim2.fromScale(0.5, 0.5)
	tick.ZIndex = 4
	for _, part in tick:GetDescendants() do
		if part:IsA("GuiObject") then
			part.ZIndex = if part.Name:find("Outline") then 4 else 5
		end
	end
	tick.Parent = done
	local words = UI.make("TextLabel", {
		Name = "Label",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, layout.size.Y),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = PoolLayout.barLabel(view()),
		TextSize = layout.text,
		TextColor3 = C.White,
		TextWrapped = false,
		ZIndex = 3,
		Active = false,
		Parent = group,
	}, {
		UI.make("UIStroke", { Color = C.Outline, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }),
	})
	local fill = UI.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromOffset(0, layout.track.h),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Active = false,
		Parent = track,
	}, { UI.corner(layout.fillRadius), UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Accent, C.AccentDeep) }) })
	frame.Activated:Connect(function()
		Sfx.play("BrickPop")
		Progress.openCard()
	end)
	bar = { frame = frame, fill = fill, disc = disc, done = done, track = layout.track, words = words }
	frame.Visible = hudVisible
	barFraction = -1
end

local function refreshBar()
	if not bar then
		return
	end
	local v = view()
	local width = PoolLayout.fillWidth(v.earned, v.daily, bar.track.w)
	local target = UDim2.fromOffset(width, bar.track.h)
	if v.fraction ~= barFraction then
		if UI.reducedMotion() or barFraction < 0 then
			bar.fill.Size = target
		else
			TweenService:Create(bar.fill, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
		end
		barFraction = v.fraction
	end
	bar.disc.Visible = not v.done
	bar.done.Visible = v.done
	bar.words.Text = PoolLayout.barLabel(v)
end

-- The Earned today card ----------------------------------------------------------------------------------------------------------

local function closeCard()
	if card then
		card:Destroy()
		card = nil
		cardParts = nil
	end
end

local function renderCard()
	if not card or not cardParts then
		return
	end
	local v = view()
	cardParts.title.Text = if v.done then COPY.titleFull else COPY.title
	cardParts.fill.Size = UDim2.fromScale(math.clamp(v.fraction, 0, 1), 1)
	cardParts.count.Text = ("%d / %d"):format(v.earned, v.daily)
	cardParts.tiles.Visible = not v.done
	cardParts.legend.Visible = not v.done
	cardParts.done.Visible = v.done
	if not v.done then
		for _, tile in PoolLayout.tiles(v.games) do
			local entry = cardParts.tileFor[tile.game]
			if entry then
				entry.rate.Text = if tile.half then COPY.legendHalf else COPY.legendFull
				entry.rate.TextColor3 = if tile.half then C.Muted else C.Accent
			end
		end
	end
end

function Progress.openCard()
	if card then
		return
	end
	local size = gui.AbsoluteSize
	local layout = PoolLayout.card(size)
	local panel, body, title =
		UI.window(gui, "EarnedTodayCard", Vector2.new(layout.w, layout.wanted), { color = UI.windowColor("Quests"), onClose = closeCard })
	title.Text = COPY.title -- the window is named for Modal (which reads the name as it opens); the tab says the words
	card = panel
	local parts: any = { title = title, tileFor = {} }
	cardParts = parts
	-- A vertical list: the hero bar, then the tiles and legend (or, when done, the message and the Mastery button).
	local list = UI.make("UIListLayout", { Padding = UDim.new(0, MasteryLayout.Gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	local _ = list
	local hero = UI.make("Frame", {
		Name = "Hero",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = C.Ink,
		Parent = body,
	}, { UI.corner(999), UI.stroke(C.Accent, 2) })
	local fillHolder = UI.make("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -16),
		BackgroundColor3 = C.PanelLight,
		BorderSizePixel = 0,
		Parent = hero,
	}, { UI.corner(999) })
	parts.fill = UI.make(
		"Frame",
		{ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = fillHolder },
		{ UI.corner(999) }
	)
	parts.count = text(hero, "Count", { Size = UDim2.fromScale(1, 1), TextColor3 = C.Text, MaxTextSize = 20, MinTextSize = Config.UIKit.MinText })
	UI.make("UIStroke", { Color = C.Outline, Thickness = 2, Parent = parts.count })

	local tiles = UI.make("Frame", { Name = "Tiles", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, layout.gridH), BackgroundTransparency = 1, Parent = body })
	UI.make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(MasteryLayout.Gap, MasteryLayout.Gap),
		CellSize = UDim2.new(1 / layout.columns, -math.ceil(MasteryLayout.Gap * (layout.columns - 1) / layout.columns), 0, layout.tileH),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tiles,
	})
	for i, tile in PoolLayout.tiles(nil) do
		local cell = UI.make(
			"Frame",
			{ Name = tile.game, LayoutOrder = i, BackgroundColor3 = C.PanelLight, Parent = tiles },
			{ UI.corner(12), UI.stroke(C.Border, 2) }
		)
		text(cell, "Name", {
			Text = tile.name,
			Position = UDim2.fromOffset(8, 4),
			Size = UDim2.new(1, -16, 0.5, -4),
			MaxTextSize = 16,
			MinTextSize = Config.UIKit.MinText,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local rate = text(cell, "Rate", {
			Text = COPY.legendFull,
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.new(1, -16, 0.5, -4),
			MaxTextSize = 16,
			MinTextSize = Config.UIKit.MinText,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		parts.tileFor[tile.game] = { rate = rate }
	end
	parts.tiles = tiles
	-- The legend: what full and half mean, in the two words the brief allows.
	local legend = UI.make("Frame", { Name = "Legend", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = body })
	UI.make(
		"UIListLayout",
		{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = legend }
	)
	for _, entry in { { "ticket", COPY.legendFull, C.Accent }, { "ticket", COPY.legendHalf, C.Muted } } do
		local item = UI.make("Frame", { Size = UDim2.fromOffset(160, 28), BackgroundTransparency = 1, Parent = legend })
		UI.make(
			"UIListLayout",
			{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = item }
		)
		local icon = UI.icon(entry[1], 24)
		UI.tintIcon(icon, entry[3])
		icon.Parent = item
		text(item, "Word", {
			Text = entry[2],
			Size = UDim2.fromOffset(120, 28),
			MaxTextSize = 16,
			MinTextSize = Config.UIKit.MinText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = entry[3],
		})
	end
	parts.legend = legend
	-- When today's tickets are done: the message, and Mastery as the next thing to do.
	local done =
		UI.make("Frame", { Name = "Done", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1, Visible = false, Parent = body })
	UI.make("UIListLayout", {
		Padding = UDim.new(0, MasteryLayout.Gap),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = done,
	})
	text(
		done,
		"Message",
		{ LayoutOrder = 1, Text = COPY.done, Size = UDim2.new(1, 0, 0, 40), MaxTextSize = 26, MinTextSize = Config.UIKit.MinText, TextColor3 = C.Accent }
	)
	UI.chunkyButton(done, {
		role = "primary",
		text = COPY.mastery,
		size = UDim2.fromOffset(220, 52),
		onClick = function()
			closeCard()
			Progress.openMastery()
		end,
	}).LayoutOrder =
		2
	text(done, "Footnote", {
		LayoutOrder = 3,
		Text = COPY.footnote,
		Size = UDim2.new(1, 0, 0, 24),
		MaxTextSize = 16,
		MinTextSize = Config.UIKit.MinText,
		TextColor3 = C.Muted,
		Font = UI.BodyFont,
	})
	parts.done = done
	panel.Destroying:Connect(function()
		if card == panel then
			card = nil
			cardParts = nil
		end
	end)
	renderCard()
end

-- The Mastery window ------------------------------------------------------------------------------------------------------------

local function closeMastery()
	if mastery then
		mastery:Destroy()
		mastery = nil
		masteryParts = nil
	end
end

local function nameOf(entry: string): string
	if entry == "Trophies" then
		return MCOPY.trophies
	elseif entry == "Aura" then
		return MCOPY.aura
	end
	return Config.GameNames[entry] or entry
end

local function clear(frame: Instance)
	for _, child in frame:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function bigBar(parent: Instance, order: number, fraction: number, words: string): Frame
	local holder = UI.make(
		"Frame",
		{ Name = "XpBar", LayoutOrder = order, Size = UDim2.new(1, 0, 0, MasteryLayout.BarH), BackgroundColor3 = C.Ink, Parent = parent },
		{ UI.corner(999), UI.stroke(C.Accent, 2) }
	)
	UI.make(
		"Frame",
		{ Name = "Fill", Size = UDim2.new(math.clamp(fraction, 0, 1), 0, 1, 0), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = holder },
		{ UI.corner(999) }
	)
	local label = text(holder, "Words", { Text = words, Size = UDim2.fromScale(1, 1), MaxTextSize = 16, MinTextSize = Config.UIKit.MinText })
	UI.make("UIStroke", { Color = C.Outline, Thickness = 2, Parent = label })
	return holder
end

-- One socket in a row: lit with the level when reached, a padlock when not. `index` is its place in the row (1 is the lowest level):
-- the row sorts by LayoutOrder, because sorting by Name would put Trail120 before Trail25.
local function socket(parent: Instance, name: string, index: number, reached: boolean, words: string)
	local frame = UI.make("Frame", {
		Name = name,
		LayoutOrder = index,
		Size = UDim2.fromOffset(MasteryLayout.SocketW, MasteryLayout.Socket),
		BackgroundColor3 = if reached then C.Accent else C.PanelLight,
		Parent = parent,
	}, { UI.corner(12), UI.stroke(C.Outline, 2) })
	-- The medal (a star when reached, a padlock when not) on the left and the level it stands for on the right, inside the socket.
	local icon = UI.icon(if reached then "star" else "padlock", 22)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 6, 0.5, 0)
	if reached then
		UI.tintIcon(icon, C.OnAccent)
	end
	icon.Parent = frame
	text(frame, "Words", {
		Text = words,
		Position = UDim2.new(0, 30, 0, 0),
		Size = UDim2.new(1, -MasteryLayout.NumberBox - 2, 1, 0),
		MaxTextSize = 20,
		MinTextSize = Config.UIKit.MinText,
		TextColor3 = if reached then C.OnAccent else C.Muted,
	})
	return frame
end

local function chooseTitle(id: string)
	Net.event("MasteryTitle"):FireServer(id)
end

-- A title chip: tapping it shows that title in the list (a gold ring on the shown one); a locked one is dim with a padlock.
local function titleChip(parent: Instance, order: number, id: string, words: string, earned: boolean, shown: boolean)
	local chip = UI.chunkyButton(parent, {
		role = "secondary", -- one coral primary per surface: the selected rail row. The shown title carries a tick instead.
		text = words,
		size = UDim2.new(0.5, -MasteryLayout.Gap / 2, 0, MasteryLayout.Chip),
		maxTextSize = 20,
		onClick = function()
			if earned then
				Sfx.play("BrickPop")
				chooseTitle(if shown then "" else id)
			end
		end,
	})
	chip.LayoutOrder = order
	chip.TextWrapped = true -- "Mountain Racers Master" takes two lines rather than clipping
	if shown then
		UI.stroke(C.Accent, 3).Parent = chip -- the shown title wears a gold ring (not a second coral button, not a word)
	end
	chip.Name = "Title_" .. id
	if not earned then
		UI.setButtonState(chip, "disabled")
	end
	return chip
end

local function renderPane()
	if not masteryParts then
		return
	end
	local pane = masteryParts.pane
	clear(pane)
	if not masteryView then
		-- Until the server answers: the pane says so instead of standing empty.
		text(pane, "Loading", {
			Text = MCOPY.loading,
			Size = UDim2.new(1, 0, 0, MasteryLayout.PlateH),
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			TextColor3 = C.Muted,
		})
		return
	end
	local v = masteryView
	local function row(order: number, height: number): Frame
		local f = UI.make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, Parent = pane })
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, MasteryLayout.Gap),
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Parent = f,
		})
		return f
	end
	if selected == "Trophies" then
		local head = row(1, MasteryLayout.PlateH)
		text(head, "Total", {
			Text = ("%s %d"):format(MCOPY.total, v.total),
			Size = UDim2.fromOffset(180, MasteryLayout.PlateH),
			MaxTextSize = 34,
			MinTextSize = Config.UIKit.MinText,
			TextColor3 = C.Accent,
		})
		local next = 0
		for _, at in Config.Mastery.Trails do
			if v.total < at then
				next = at
				break
			end
		end
		if next > 0 then
			bigBar(head, 2, v.total / next, ("%d / %d"):format(v.total, next)).Size = UDim2.new(1, -196, 0, MasteryLayout.BarH)
		end
		local trails = row(2, MasteryLayout.Socket)
		for i, at in Config.Mastery.Trails do
			socket(trails, "Trail" .. at, i, v.total >= at, tostring(at))
		end
		local none = titleChip(pane, 3, "", MCOPY.noTitle, true, v.titleShown == "")
		none.Name = "NoTitle"
		local chips = UI.make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, MasteryLayout.Chip), BackgroundTransparency = 1, Parent = pane })
		UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, MasteryLayout.Gap), Parent = chips })
		local shownCount = 0
		for _, title in v.titles do
			if shownCount < 2 then
				titleChip(chips, shownCount + 1, title.id, title.name, true, v.titleShown == title.id)
				shownCount += 1
			end
		end
		return
	end
	if selected == "Aura" then
		local aura = v.aura
		local head = row(1, MasteryLayout.PlateH)
		text(head, "Level", {
			Text = ("%d / %d"):format(aura.level, aura.levels),
			Size = UDim2.fromOffset(180, MasteryLayout.PlateH),
			MaxTextSize = 34,
			MinTextSize = Config.UIKit.MinText,
			TextColor3 = C.Accent,
		})
		bigBar(head, 2, aura.fraction, MCOPY.aura).Size = UDim2.new(1, -196, 0, MasteryLayout.BarH)
		local current: any = nil
		for _, rung in aura.rungs do
			if rung.reached then
				current = rung
			end
		end
		local words = if current then current.name else MCOPY.starter
		local id = if current then "Aura:" .. current.index else ""
		titleChip(pane, 2, id, words, current ~= nil, current ~= nil and v.titleShown == id)
		return
	end
	local entry: any = nil
	for _, r in v.rows do
		if r.track == selected then
			entry = r
		end
	end
	if not entry then
		return
	end
	local head = row(1, MasteryLayout.PlateH)
	text(head, "Name", {
		Text = nameOf(selected),
		Size = UDim2.new(1, -150, 0, MasteryLayout.PlateH),
		MaxTextSize = 26,
		MinTextSize = Config.UIKit.MinText,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	text(head, "Level", {
		Text = MCOPY.level .. " " .. MasteryLayout.levelText(entry.level, false),
		Size = UDim2.fromOffset(140, MasteryLayout.PlateH),
		MaxTextSize = 26,
		MinTextSize = Config.UIKit.MinText,
		TextColor3 = C.Accent,
	})
	bigBar(pane, 2, entry.fraction, if entry.xp == 0 then MCOPY.empty else ("%d / %d %s"):format(entry.into, entry.cost, MCOPY.xp))
	local sockets = row(3, MasteryLayout.Socket)
	for i, at in Config.Mastery.Badges do
		socket(sockets, "Badge" .. at, i, entry.level >= at, tostring(at))
	end
	local chips = UI.make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, MasteryLayout.Chip), BackgroundTransparency = 1, Parent = pane })
	UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, MasteryLayout.Gap), Parent = chips })
	for i, title in Config.Mastery.Titles do
		local id = selected .. ":" .. title.level
		titleChip(chips, i, id, MasteryRules.titleName(selected, title.level) :: string, entry.level >= title.level, v.titleShown == id)
	end
end

local function renderRail()
	if not masteryParts then
		return
	end
	local rail = masteryParts.rail
	clear(rail)
	for i, entry in MasteryLayout.rail() do
		local isSelected = entry == selected
		local button = UI.chunkyButton(rail, {
			role = if isSelected then "primary" else "secondary",
			text = nameOf(entry),
			size = if masteryParts.narrow
				then UDim2.fromOffset(MasteryLayout.StripRowW, MasteryLayout.RowH)
				else UDim2.new(1, -MasteryLayout.TrackW - 4, 0, MasteryLayout.RowH),
			maxTextSize = 20,
			onClick = function()
				selected = entry
				renderRail()
				renderPane()
			end,
		})
		button.LayoutOrder = i
		button.Name = "Rail_" .. entry
	end
end

function Progress.openMastery()
	if mastery then
		return
	end
	local size = gui.AbsoluteSize
	local layout = MasteryLayout.window(size)
	local panel, body, title = UI.window(gui, "MasteryWindow", Vector2.new(layout.w, layout.h), { color = UI.windowColor("Mastery"), onClose = closeMastery })
	title.Text = MCOPY.title
	mastery = panel
	local narrow = layout.mode == "narrow"
	-- Wide: the rail is a column at the left. Narrow (a phone upright): a strip of rows across the top, the pane under it.
	local rail = UI.make("ScrollingFrame", {
		Name = "Rail",
		Size = if narrow then UDim2.new(1, 0, 0, layout.railH) else UDim2.new(0, layout.railW, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = MasteryLayout.TrackW,
		ScrollBarImageColor3 = C.Accent,
		ScrollingDirection = if narrow then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = if narrow then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", {
		FillDirection = if narrow then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, MasteryLayout.Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = rail,
	})
	local pane = UI.make("Frame", {
		Name = "Pane",
		Position = if narrow then UDim2.fromOffset(0, layout.railH + MasteryLayout.Gap) else UDim2.fromOffset(layout.railW + MasteryLayout.Margin, 0),
		Size = if narrow then UDim2.new(1, 0, 1, -(layout.railH + MasteryLayout.Gap)) else UDim2.new(1, -(layout.railW + MasteryLayout.Margin), 1, 0),
		BackgroundTransparency = 1,
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, MasteryLayout.Gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pane })
	masteryParts = { rail = rail, pane = pane, narrow = narrow }
	if narrow and layout.cue then
		-- The strip shows only a few of its rows: a fade and a chevron over its right end say there is more, until it is scrolled to the end.
		local cue = UI.make("Frame", {
			Name = "RailCue",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(MasteryLayout.CueW, layout.railH - MasteryLayout.TrackW),
			BackgroundColor3 = C.Panel,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 5,
			Parent = body,
		}, {
			UI.make("UIGradient", {
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) }),
			}),
		})
		cue:SetAttribute("IntendedOverlap", "scroll cue over the strip's right end")
		local chevron = UI.icon("right", 20)
		chevron.AnchorPoint = Vector2.new(1, 0.5)
		chevron.Position = UDim2.new(1, -2, 0.5, 0)
		chevron.ZIndex = 6
		chevron.Parent = cue
		local function updateCue()
			cue.Visible = MasteryLayout.cueVisible(rail.CanvasPosition.X, rail.AbsoluteCanvasSize.X, rail.AbsoluteWindowSize.X)
		end
		rail:GetPropertyChangedSignal("CanvasPosition"):Connect(updateCue)
		rail:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(updateCue)
		updateCue()
	end
	panel.Destroying:Connect(function()
		if mastery == panel then
			mastery = nil
			masteryParts = nil
		end
	end)
	renderRail()
	renderPane()
	Net.event("MasteryRequest"):FireServer()
end

-- Wiring ----------------------------------------------------------------------------------------------------------------------------

-- Closes whichever progress window is open (Modal calls this when another panel opens).
function Progress.close()
	closeCard()
	closeMastery()
end

-- The bar follows the HUD (HudStepAside's "pool"): hidden under a panel, a game or a results card. The windows are closed by Close,
-- by Modal when another panel opens, and by Main when a game starts.
function Progress.setBarVisible(visible: boolean)
	hudVisible = visible
	if bar and bar.frame then
		bar.frame.Visible = visible
	end
end

function Progress.start(hud: ScreenGui, progressGui: ScreenGui)
	hudGui = hud
	gui = progressGui
	buildBar()
	refreshBar()
	State.changed:Connect(function()
		refreshBar()
		renderCard()
	end)
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if DoorLayout.readout(hud.AbsoluteSize).stub ~= barKind then
			buildBar()
			refreshBar()
		end
	end)
	Net.event("MasteryState").OnClientEvent:Connect(function(payload)
		if type(payload) == "table" and type(payload.view) == "table" then
			masteryView = payload.view
			renderPane()
		end
	end)
	-- Yesterday's bar must not stay full past UTC midnight: look again every 30 s (a number, nothing animates).
	task.spawn(function()
		while hud.Parent do
			task.wait(30)
			refreshBar()
			renderCard()
		end
	end)
	local _ = Players
end

return Progress
