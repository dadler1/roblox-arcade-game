--!nonstrict
-- The HUD menus: prize wheels, Customize, Emotes, Shop and How to Play. Only one is
-- open at a time.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local HowToPlay = require(script.Parent.HowToPlay)
local CustomizeFilter = require(Shared.CustomizeFilter)
local Perks = require(script.Parent.Perks)
local Snacks = require(Shared.Snacks)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)
local WheelArt = require(Shared.WheelArt)
local WheelRules = require(Shared.WheelRules)

local player = Players.LocalPlayer

local Menus = {}

local gui: ScreenGui = UI.make("ScreenGui", {
	Name = "Menus",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	DisplayOrder = 5,
	Parent = player:WaitForChild("PlayerGui"),
})

local open: Frame? = nil
local busySpinning = false
local toast: (string) -> () = function(_message: string) end

function Menus.setToast(fn: (string) -> ())
	toast = fn
end

function Menus.close()
	if open and not busySpinning then
		open:Destroy()
		open = nil
	end
end

local function window(title: string, maxSize: Vector2): (Frame, Frame, TextLabel)
	Menus.close()
	local panel = UI.panel(gui, title, maxSize)
	open = panel
	local heading =
		UI.label({ Name = "Title", Size = UDim2.new(1, -54, 0, 36), Text = title, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 30, Parent = panel })
	UI.button({
		Size = UDim2.new(0, 44, 0, 44),
		Position = UDim2.new(1, -44, 0, 0),
		Name = "Close",
		Text = "X",
		BackgroundColor3 = UI.Colors.PanelLight,
		TextColor3 = UI.Colors.Text,
		Parent = panel,
	}, Menus.close)
	local body = UI.make("Frame", { Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 1, -46), BackgroundTransparency = 1, Parent = panel })
	return panel, body, heading
end

local function scroller(parent: Instance, cellSize: UDim2): ScrollingFrame
	local s = UI.make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = parent,
	})
	UI.make("UIGridLayout", { CellSize = cellSize, CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	return s
end

local function rarityOrder(r: string): number
	return table.find(Config.Rarities, r) or 0
end

-- Wheels ------------------------------------------------------------------------

local function oddsText(odds: { [string]: number }): string
	local parts = {}
	for _, r in Config.Rarities do
		table.insert(parts, ("%s %s%%"):format(r, tostring(odds[r])))
	end
	return table.concat(parts, " · ")
end

-- Animates a wheel of rarity segments landing on `rarity`, then shows the
-- reveal card. The landing is always the middle of the segment: no near-miss
-- effects.
local function playSpin(body: Frame, result: any)
	local item = Catalog.get(result.itemId)
	if not item then
		return
	end
	busySpinning = true
	-- Start loading the icon now, so the reveal doesn't flash the placeholder.
	if item.icon then
		task.spawn(ContentProvider.PreloadAsync, ContentProvider, { item.icon })
	end
	for _, c in body:GetChildren() do
		c:Destroy()
	end
	local wheelName = "Prize Wheel"
	for _, wheel in Config.Wheels do
		if wheel.id == result.wheel then
			wheelName = wheel.name
		end
	end
	-- Plain wedges: the wheel doesn't colour them by rarity, because equal
	-- slices would make rare prizes look far more likely than they are. The
	-- reveal card shows the rarity. UI.wheelArt draws the disc, the turning
	-- wedges, the rim, the hub and the pointer.
	local wheel = UI.wheelArt(body, UDim2.fromScale(0.62, 0.62), nil, { hubText = wheelName })
	local wheelFrame = wheel.frame
	wheelFrame.AnchorPoint = Vector2.new(0.5, 0)
	wheelFrame.Position = UDim2.fromScale(0.5, 0.02)
	local spinner = wheel.spinner
	local segments = Config.WheelArt.Segments
	-- The name only fits in the hub on a wheel this big; on a phone it would
	-- spill out of it, so it stays hidden there (the window title says it).
	local function fitHub()
		wheel.hubLabel.Visible = wheelFrame.AbsoluteSize.X >= Config.WheelArt.HubNameMinWheel
	end
	wheelFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHub)
	fitHub()

	-- Wedge k sits at k * 45 degrees; land it under the pointer. Reduced
	-- motion shows the stopped wheel with no tween.
	local k = math.random(0, segments - 1)
	local final = WheelArt.landing(segments, k + 1, Config.WheelArt.Turns)
	if GuiService.ReducedMotionEnabled then
		spinner.Rotation = final
	else
		local tween =
			TweenService:Create(spinner, TweenInfo.new(3.2 * Perks.revealFactor(), Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = final })
		tween:Play()
		tween.Completed:Wait()
	end

	-- The reveal: the prize's icon on its rarity glow, then rarity and name.
	-- It pops in, or appears at once with reduced motion.
	-- The card covers the lower part of the wheel once it has stopped. Short
	-- screens (phones in landscape) get a smaller icon so it fits the window.
	-- Two buttons sit under the card: side by side, or stacked on a narrow phone.
	local short = gui.AbsoluteSize.Y < Config.UIKit.CompactHeight
	local stacked = gui.AbsoluteSize.X < 600 and not short -- a short narrow phone keeps them side by side
	local tap = Config.UIKit.MinTap
	local rowHeight = if stacked then tap * 2 + 8 else tap
	local artSize = if short then 48 else 104
	-- Row offsets below the icon, and the card's height beyond it.
	-- An item with a perk gets a line under the note (Perks.revealLine), so its card is that much taller.
	local perkLine = Perks.revealLine(item, short)
	local perkExtra = if perkLine and not short then 36 else 0
	local rarityY, nameY, nameH, noteY, noteH, cardExtra = 4, 28, 40, 72, 36, 132 + perkExtra
	if short then
		wheelFrame.Visible = false -- the card and buttons need the room
		rarityY, nameY, nameH, noteY, noteH, cardExtra = 2, 22, 32, 54, 24, 102 + perkExtra
		-- A very short screen (a small phone in landscape) shrinks the icon,
		-- or drops it, so the card never reaches the title row.
		artSize = math.clamp(body.AbsoluteSize.Y - rowHeight - 8 - cardExtra, 0, artSize)
		if artSize < 32 then
			artSize = 0
		end
	end
	local card = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(rowHeight + 8)),
		Size = UDim2.new(0.9, 0, 0, artSize + cardExtra),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = body,
	}, { UI.corner(12), UI.stroke(Config.RarityColors[item.rarity], 2), UI.padding(12) })
	if artSize > 0 then
		local art = UI.itemArt(item, Config.RarityColors[item.rarity], artSize)
		art.AnchorPoint = Vector2.new(0.5, 0)
		art.Position = UDim2.fromScale(0.5, 0)
		art.Parent = card
	end
	UI.label({
		Position = UDim2.fromOffset(0, artSize + rarityY),
		Size = UDim2.new(1, 0, 0, if short then 20 else 22),
		Text = item.rarity:upper(),
		TextColor3 = Config.RarityColors[item.rarity],
		MaxTextSize = 20,
		Parent = card,
	})
	UI.label({
		Position = UDim2.fromOffset(0, artSize + nameY),
		Size = UDim2.new(1, 0, 0, nameH),
		Text = item.name,
		MaxTextSize = if short then 28 else 34,
		Parent = card,
	})
	UI.label({
		Position = UDim2.fromOffset(0, artSize + noteY),
		Size = UDim2.new(1, 0, 0, noteH),
		Text = if result.duplicate then ("Duplicate: +%d tickets refunded"):format(result.refund) else "New! Find it in Customize.",
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		MaxTextSize = 20,
		Parent = card,
	})
	if perkLine then
		if short then
			perkLine.AnchorPoint = Vector2.new(1, 0)
			perkLine.Position = UDim2.fromScale(1, 0)
		else
			perkLine.Position = UDim2.fromOffset(0, artSize + noteY + noteH + 4)
		end
		perkLine.Parent = card
	end
	if not GuiService.ReducedMotionEnabled then
		local pop = UI.make("UIScale", { Scale = 0.6, Parent = card })
		local popTween = TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		popTween:Play()
		popTween.Completed:Wait()
	end
	if not body:IsDescendantOf(game) then
		busySpinning = false
		return
	end

	-- The way out: back to the wheels list (odds and costs), or close. No
	-- spin-again here and no shop link: every spin goes through the odds.
	local row = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(0.9, 0, 0, rowHeight),
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		UI.make("UIListLayout", {
			FillDirection = if stacked then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	local backButton = UI.chunkyButton(row, {
		role = "primary",
		text = "Back to wheels",
		size = if stacked then UDim2.new(1, 0, 0, tap) else UDim2.new(0.6, -4, 1, 0),
		onClick = Menus.openWheels,
	})
	backButton.Name = "BackToWheels"
	backButton.LayoutOrder = if stacked then 1 else 2
	local doneButton = UI.chunkyButton(row, {
		role = "quiet",
		text = "Done",
		size = if stacked then UDim2.new(1, 0, 0, tap) else UDim2.new(0.4, -4, 1, 0),
		onClick = function()
			local own = body.Parent -- this reveal's own window, even if another one opened meanwhile
			if open == own then
				open = nil
			end
			own:Destroy()
		end,
	})
	doneButton.Name = "Done"
	doneButton.LayoutOrder = if stacked then 2 else 1
	busySpinning = false
end

-- 3 item tiles a row on a phone in portrait, 5 in landscape, 4 on bigger
-- screens, but never so many that a tile drops below 96 px. `maxWidth` is
-- the panel's size cap.
local function tileColumns(maxWidth: number): number
	local screen = gui.AbsoluteSize
	local preferred = if screen.Y < 500 then 5 elseif screen.X < 600 then 3 else 4
	local width = math.min(screen.X * 0.92, maxWidth) - 32 -- panel padding and scroll bar
	return math.clamp(math.floor((width + 8) / 104), 2, preferred)
end

-- Opens a panel with a short pop, or instantly with reduced motion.
local function popIn(panel: Frame)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = UI.make("UIScale", { Scale = 0.96, Parent = panel })
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.AutoButtonColor = enabled
	button.BackgroundTransparency = if enabled then 0 else 0.5
	button.TextTransparency = if enabled then 0 else 0.5
end

local function spin(wheel: any)
	if busySpinning then
		toast("Wait for the wheel to stop.")
		return
	end
	local ok, message = Net.func("SpinWheel"):InvokeServer(wheel.id)
	if not ok then
		toast(message or "Can't spin right now.")
	end
end

function Menus.openWheels()
	local panel, body = window("Prize Wheels", Vector2.new(560, 640))
	popIn(panel)
	local list = UI.make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local pool = Catalog.pool(nil)
	for order, wheel in Config.Wheels do
		local available = WheelRules.available(pool, wheel.odds)
		local row = UI.make(
			"Frame",
			{ Size = UDim2.new(1, -8, 0, 112), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = order, Parent = list },
			{ UI.corner(12), UI.padding(10) }
		)
		UI.label({ Size = UDim2.new(0.62, 0, 0, 28), Text = wheel.name, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 26, Parent = row })
		UI.label({
			Position = UDim2.fromOffset(0, 28),
			Size = UDim2.new(0.62, 0, 0, 18),
			Text = oddsText(wheel.odds),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = 16,
			Parent = row,
		})
		local details = UI.button({
			Name = "Odds" .. wheel.id,
			Position = UDim2.new(0, 0, 1, -44),
			Size = UDim2.new(0.62, 0, 0, 44),
			Text = "Prizes & odds ›",
			BackgroundColor3 = UI.Colors.Panel,
			TextColor3 = UI.Colors.Text,
			MaxTextSize = 18,
			Parent = row,
		}, function()
			Menus.openPrizes(wheel)
		end)
		UI.stroke(UI.Colors.Muted, 2).Parent = details
		local b = UI.button({
			Name = "Spin" .. wheel.id,
			Position = UDim2.fromScale(0.66, 0),
			Size = UDim2.fromScale(0.34, 1),
			Text = if available then ("Spin · %d 🎟"):format(wheel.cost) else "Coming soon",
			Parent = row,
		}, function()
			if available then
				spin(wheel)
			end
		end)
		setEnabled(b, available)
	end
end

-- Every prize a wheel can drop, grouped by rarity with each prize's odds,
-- before any spin. Required for paid random items: no Robux on this screen.
function Menus.openPrizes(wheel: any)
	local panel, body, title = window(wheel.name .. ": prizes & odds", Vector2.new(560, 640))
	popIn(panel)
	-- On short screens (phones in landscape) only the Spin button stays
	-- pinned; the rounding note and refunds move to the end of the list.
	local screen = gui.AbsoluteSize
	local short = screen.Y < 500
	local FOOTER = if short then 50 else 104
	-- A quiet Back button at the left of the title row.
	title.Position = UDim2.fromOffset(84, 0)
	title.Size = UDim2.new(1, -134, 0, 36)
	UI.button({
		Name = "Back",
		Size = UDim2.fromOffset(80, 36),
		Text = "‹ Back",
		BackgroundTransparency = 1,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = 20,
		Parent = panel,
	}, Menus.openWheels)
	local s = UI.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -FOOTER),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })

	local columns = tileColumns(560)

	local pool = Catalog.pool(nil)
	-- A one-word legend for the perk token (up to three of the kinds in this wheel's pool), only when the pool has a
	-- perk item.
	do
		local kinds = {}
		for _, items in pool do
			for _, item in items do
				local kind = Perks.kindOf(item)
				if kind and not table.find(kinds, kind) then
					table.insert(kinds, kind)
				end
			end
		end
		if #kinds > 0 then
			local row = UI.make("Frame", { Name = "PerkLegend", Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, LayoutOrder = 0, Parent = s }, {
				UI.make("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, 4),
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Center,
				}),
			})
			for i = 1, math.min(#kinds, 3) do
				local token = Perks.token(kinds[i], 20)
				token.LayoutOrder = i
				token.Parent = row
			end
			UI.label({
				Size = UDim2.fromOffset(60, 20),
				Text = "Perks",
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = UI.BodyFont,
				TextColor3 = UI.Colors.Muted,
				MaxTextSize = 16,
				LayoutOrder = 4,
				Parent = row,
			})
		end
	end
	local available = WheelRules.available(pool, wheel.odds)
	for i, r in WheelRules.prizeOdds(pool, wheel.odds) do
		if r.odds > 0 then
			UI.label({
				Size = UDim2.new(1, -8, 0, 24),
				Text = ("%s · %s%% · %d %s"):format(r.rarity, tostring(r.odds), r.count, if r.count == 1 then "prize" else "prizes"),
				TextColor3 = Config.RarityColors[r.rarity],
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 20,
				LayoutOrder = i * 3,
				Parent = s,
			})
			UI.label({
				Size = UDim2.new(1, -8, 0, 18),
				Text = if r.count > 0 then ("Each prize: %s%%"):format(WheelRules.formatPercent(r.each)) else "Coming soon",
				TextColor3 = UI.Colors.Muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = UI.BodyFont,
				MaxTextSize = 16,
				LayoutOrder = i * 3 + 1,
				Parent = s,
			})
			local grid = UI.make(
				"Frame",
				{ Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = i * 3 + 2, Parent = s }
			)
			UI.make("UIGridLayout", {
				CellSize = UDim2.new(1 / columns, -8, 0, UI.TILE_HEIGHT),
				CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.Name,
				Parent = grid,
			})
			for _, item in pool[r.rarity] do
				local owned = State.profile.inventory[item.id] == true
				local tile = UI.itemTile(item, Config.RarityColors[r.rarity], if owned then "Owned ✓" else nil, false)
				tile.Name = item.name
				tile.Parent = grid
				Perks.markTile(tile, item)
			end
		end
	end

	local footer = UI.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, FOOTER),
		BackgroundTransparency = 1,
		Parent = body,
	})
	local refunds = {}
	for _, rarity in Config.Rarities do
		table.insert(refunds, ("%s %d"):format(rarity, Config.DuplicateRefunds[rarity] or 0))
	end
	local notes = footer
	if short then
		notes = UI.make("Frame", { Size = UDim2.new(1, -8, 0, 56), BackgroundTransparency = 1, LayoutOrder = 100, Parent = s })
	end
	UI.label({
		Size = UDim2.new(1, 0, 0, 18),
		Text = "Odds are rounded, so the odds shown may not add up to exactly 100%.",
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		Parent = notes,
	})
	UI.label({
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 34),
		Text = "Duplicates refund tickets: " .. table.concat(refunds, " · "),
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = 16,
		Parent = notes,
	})
	local spinButton = UI.button({
		Name = "Spin",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 44),
		Parent = footer,
	}, function()
		if available and State.spinnable() >= wheel.cost then
			spin(wheel)
		end
	end)
	local function refresh()
		local need = wheel.cost - State.spinnable()
		if not available then
			spinButton.Text = "Coming soon"
		elseif need > 0 then
			spinButton.Text = ("Need %d more 🎟"):format(need)
		else
			spinButton.Text = ("Spin · %d 🎟"):format(wheel.cost)
		end
		setEnabled(spinButton, available and need <= 0)
	end
	refresh()
	local conn = State.changed:Connect(refresh)
	panel.Destroying:Connect(function()
		conn:Disconnect()
	end)
end

function Menus.showSpin(result: any)
	local _, body = window("Prize Wheels", Vector2.new(560, 640))
	playSpin(body, result)
end

-- Customize ---------------------------------------------------------------------

local function ownedOfKind(kind: string): { Catalog.Item }
	local out = {}
	for _, item in Catalog.Items do
		if item.kind == kind and State.profile.inventory[item.id] then
			table.insert(out, item)
		end
	end
	table.sort(out, function(a, b)
		if a.rarity ~= b.rarity then
			return rarityOrder(a.rarity) > rarityOrder(b.rarity)
		end
		return a.name < b.name
	end)
	return out
end

function Menus.openCustomize()
	local panel, body = window("Customize", Vector2.new(620, 640))
	-- A row of filter chips above the list (kind, rarity, perks), each with how many you own out of how many exist.
	-- Tapping the active chip clears it; kind and rarity combine. The row scrolls sideways on a narrow screen.
	local BAR = Config.UIKit.MinTap + 8
	local kindFilter: string? = nil
	local rarityFilter: string? = nil
	local perkOnly = false
	local bar = UI.make("ScrollingFrame", {
		Name = "FilterBar",
		Size = UDim2.new(1, 0, 0, BAR),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Parent = bar,
	})
	local s = UI.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, BAR),
		Size = UDim2.new(1, 0, 1, -BAR),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })

	local render
	local function chip(order: number, text: string, active: boolean, accent: Color3, onTap: () -> ())
		local button = UI.make("TextButton", {
			Name = "Chip",
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, Config.UIKit.MinTap),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if active then accent else UI.Colors.PanelLight,
			Text = text,
			TextSize = Config.UIKit.MinText,
			TextColor3 = if active then UI.Colors.OnAccent else UI.Colors.Text,
			Font = UI.BodyFont,
			Parent = bar,
		}, {
			UI.corner(10),
			UI.stroke(accent, 2),
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		})
		button.Activated:Connect(onTap)
	end

	local function renderBar(counts: any)
		for _, c in bar:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local none = kindFilter == nil and rarityFilter == nil and not perkOnly
		chip(1, "All " .. CustomizeFilter.countText(counts.all):gsub(" of ", "/"), none, UI.Colors.Accent, function()
			kindFilter, rarityFilter, perkOnly = nil, nil, false
			render()
		end)
		for i, kind in CustomizeFilter.Kinds do
			local count = counts.kind[kind]
			if count.total > 0 then
				chip(1 + i, ("%s %d/%d"):format(CustomizeFilter.ChipLabels[kind], count.owned, count.total), kindFilter == kind, UI.Colors.Accent, function()
					kindFilter = CustomizeFilter.toggle(kindFilter, kind)
					render()
				end)
			end
		end
		for i, rarity in Config.Rarities do
			local count = counts.rarity[rarity]
			chip(10 + i, ("%s %d/%d"):format(rarity, count.owned, count.total), rarityFilter == rarity, Config.RarityColors[rarity], function()
				rarityFilter = CustomizeFilter.toggle(rarityFilter, rarity)
				render()
			end)
		end
		chip(20, "Perks", perkOnly, UI.Colors.Accent, function()
			perkOnly = not perkOnly
			render()
		end)
	end

	function render()
		for _, c in s:GetChildren() do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local counts = CustomizeFilter.counts(Catalog.Items, State.profile.inventory)
		renderBar(counts)
		local any = false
		Perks.rack(s, 0)
		local filter = { rarity = rarityFilter, perkOnly = perkOnly }
		for _, kind in CustomizeFilter.visibleKinds(kindFilter) do
			local order = table.find(CustomizeFilter.Kinds, kind) :: number
			local items = CustomizeFilter.owned(Catalog.Items, State.profile.inventory, kind, filter)
			if #items > 0 then
				any = true
				UI.label({
					Size = UDim2.new(1, 0, 0, 28),
					Text = ("%s · %s"):format(CustomizeFilter.KindLabels[kind], CustomizeFilter.countText(counts.kind[kind])),
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = order * 2,
					MaxTextSize = 22,
					Parent = s,
				})
				local grid = UI.make(
					"Frame",
					{ Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order * 2 + 1, Parent = s }
				)
				UI.make("UIGridLayout", {
					CellSize = UDim2.new(1 / tileColumns(620), -8, 0, UI.TILE_HEIGHT),
					CellPadding = UDim2.fromOffset(8, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
					Parent = grid,
				})
				for i, item in items do
					local slot = Catalog.slotFor(item)
					local equipped = slot ~= nil and State.profile.equipped[slot] == item.id
					local pill = if equipped then "Equipped ✓" elseif not slot then "Use in Emotes" else nil
					local tile = UI.itemTile(item, Config.RarityColors[item.rarity], pill, equipped)
					tile.LayoutOrder = i
					tile.Parent = grid
					Perks.markTile(tile, item)
					-- The whole tile is the button; it dims while pressed.
					local press = UI.make("TextButton", {
						Name = "Equip",
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = Color3.new(0, 0, 0),
						BackgroundTransparency = 1,
						Text = "",
						Parent = tile,
					}, { UI.corner(8) })
					-- Holding a perk tile for half a second shows what it does (while held); letting go then doesn't
					-- equip. A tap, a gamepad press or a key press equips as before.
					local perkKind = Perks.kindOf(item)
					local pressId = 0
					local showedLine = false
					press.MouseButton1Down:Connect(function()
						press.BackgroundTransparency = 0.7
						pressId += 1
						local mine = pressId
						showedLine = false
						if perkKind then
							task.delay(0.5, function()
								if pressId == mine then
									showedLine = true
									toast(Config.Perks.Kinds[perkKind].short)
								end
							end)
						end
					end)
					press.MouseButton1Up:Connect(function()
						press.BackgroundTransparency = 1
						pressId += 1 -- the hold timer ends with the press
					end)
					press.MouseLeave:Connect(function()
						press.BackgroundTransparency = 1
						pressId += 1 -- a slide off cancels the hold
						showedLine = false
					end)
					press.Activated:Connect(function()
						pressId += 1
						if showedLine then
							showedLine = false
							return
						end
						if slot then
							Net.event("Equip"):FireServer(item.id)
						else
							toast("Play emotes from the Emotes menu.")
						end
					end)
				end
			end
		end
		if not any then
			local filtered = kindFilter ~= nil or rarityFilter ~= nil or perkOnly
			UI.label({
				Size = UDim2.new(1, 0, 0, 60),
				Text = if filtered then "Nothing matches these filters. Tap All to see everything." else "Nothing yet. Spin a prize wheel to win cosmetics!",
				TextColor3 = UI.Colors.Muted,
				Font = UI.BodyFont,
				TextWrapped = true,
				MaxTextSize = 20,
				Parent = s,
			})
		end
	end

	render()
	local conn = State.changed:Connect(render)
	-- A perk pausing or resuming (a mog, a tournament) redraws the rack's dimming.
	local perkConn = player:GetAttributeChangedSignal("PerkPaused"):Connect(render)
	panel.Destroying:Connect(function()
		conn:Disconnect()
		perkConn:Disconnect()
	end)
end

-- Emotes ------------------------------------------------------------------------

local currentEmote: AnimationTrack? = nil

local function playEmote(item: Catalog.Item)
	if player:GetAttribute("InGame") then
		toast("Emotes are off while you're seated at a game.")
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or not item.animationId then
		return
	end
	if currentEmote then
		currentEmote:Stop(0.2)
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = item.animationId
	local track = (animator :: Animator):LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = false
	track:Play(0.2)
	currentEmote = track
	-- Moving cancels the emote.
	local conn
	conn = (humanoid :: Humanoid).Running:Connect(function(speed)
		if speed > 0.5 then
			track:Stop(0.2)
			conn:Disconnect()
		end
	end)
end

function Menus.openEmotes()
	local _, body = window("Emotes", Vector2.new(420, 520))
	local s = scroller(body, UDim2.new(0.5, -6, 0, 60))
	local items = ownedOfKind("Emote")
	for _, item in items do
		local b = UI.button(
			{ Text = item.name, BackgroundColor3 = UI.Colors.PanelLight, TextColor3 = UI.Colors.Text, Font = UI.BodyFont, MaxTextSize = 18, Parent = s },
			function()
				playEmote(item)
				Menus.close()
			end
		)
		UI.stroke(Config.RarityColors[item.rarity], 3).Parent = b
	end
	if #items == 0 then
		UI.label({
			Text = "No emotes yet. Win them on the prize wheels.",
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			TextWrapped = true,
			MaxTextSize = 18,
			Parent = s,
		})
	end
end

-- Shop -------------------------------------------------------------------------

local SHOP_ORDER = { "TicketsSmall", "TicketsMedium" }

-- Ticket packs. Both buy buttons use the secondary role, so neither pack is
-- pushed. The game never opens this by itself: only the ticket counter does.
function Menus.openShop()
	local panel, body = window("Shop", Vector2.new(520, 600))
	local list = UI.make("Frame", { Size = UDim2.new(1, 0, 1, -56), BackgroundTransparency = 1, Parent = body })
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	UI.label({
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 52),
		Text = "Tickets are spent on prize wheels with random prizes. Each wheel lists its prizes and odds. Everything in the game can be earned by playing.",
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = 16,
		Parent = body,
	})
	local loading = UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = "Loading…", TextColor3 = UI.Colors.Muted, Parent = list })
	local ok, shop = pcall(function()
		return Net.func("GetShop"):InvokeServer()
	end)
	if not loading.Parent then
		return
	end
	loading:Destroy()
	local function message(text: string)
		UI.label({
			Size = UDim2.new(1, 0, 0, 60),
			Text = text,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			TextWrapped = true,
			MaxTextSize = 16,
			Parent = list,
		})
	end
	if not ok or not shop then
		message("The shop is unavailable right now. Your tickets are safe.")
		return
	end
	if shop.restricted then
		message("Ticket packs aren't available on your account. Keep earning tickets by playing!")
		return
	end

	local buttons: { [string]: TextButton } = {}
	local labels: { [string]: string } = {}
	local pending = false
	local function settle()
		pending = false
		for key, b in buttons do
			b.Text = labels[key]
			b.Active = true
			b.AutoButtonColor = true
		end
	end
	for order, key in SHOP_ORDER do
		local product = shop.products[key]
		if product then
			local row = UI.make(
				"Frame",
				{ Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = order, Parent = list },
				{ UI.corner(8), UI.padding(8) }
			)
			UI.label({ Size = UDim2.fromScale(0.64, 0.55), Text = product.name, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 26, Parent = row })
			UI.label({
				Position = UDim2.fromScale(0, 0.55),
				Size = UDim2.fromScale(0.64, 0.45),
				Text = ("+%s tickets"):format(UI.formatNumber(product.tickets or 0)),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = UI.Colors.Muted,
				Font = UI.BodyFont,
				MaxTextSize = 16,
				Parent = row,
			})
			local label = if not product.enabled then "Coming soon" elseif product.price then ("R$ %d"):format(product.price) else "Buy"
			local b = UI.button({
				Name = "Buy" .. key,
				Position = UDim2.fromScale(0.68, 0),
				Size = UDim2.fromScale(0.32, 1),
				Text = label,
				BackgroundColor3 = UI.Colors.Panel,
				TextColor3 = UI.Colors.Text,
				BackgroundTransparency = if product.enabled then 0 else 0.5,
				TextTransparency = if product.enabled then 0 else 0.5,
				Active = product.enabled,
				AutoButtonColor = product.enabled,
				MaxTextSize = 20,
				Parent = row,
			}, nil)
			local stroke = UI.stroke(UI.Colors.Muted, 2)
			stroke.Transparency = if product.enabled then 0 else 0.5
			stroke.Parent = b
			if product.enabled then
				buttons[key] = b
				labels[key] = label
				b.Activated:Connect(function()
					if pending then
						return
					end
					pending = true
					for _, other in buttons do
						other.Active = false
						other.AutoButtonColor = false
					end
					b.Text = "…"
					local called, prompted = pcall(function()
						return Net.func("BuyProduct"):InvokeServer(key)
					end)
					if not called or not prompted then
						settle()
						toast("You can't buy this right now.")
						return
					end
					-- If the prompt never shows (another one is already open),
					-- don't leave the buttons stuck.
					task.delay(Config.Shop.PromptTimeoutSeconds, function()
						if pending then
							settle()
						end
					end)
				end)
			end
		end
	end
	-- The buttons wait for the purchase prompt to close.
	local conn = MarketplaceService.PromptProductPurchaseFinished:Connect(function()
		settle()
	end)
	panel.Destroying:Connect(function()
		conn:Disconnect()
	end)
end

-- Snack bar ----------------------------------------------------------------------

local snackPanel: Frame? = nil

function Menus.closeSnackBar()
	if snackPanel and open == snackPanel then
		Menus.close()
	end
	snackPanel = nil
end

function Menus.openSnackBar()
	local panel, body = window("Snack Bar", Vector2.new(560, 600))
	snackPanel = panel
	UI.label({
		Size = UDim2.new(1, 0, 0, 22),
		Text = "Pay with tickets. Click or tap a snack in your hands to eat it.",
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		MaxTextSize = 15,
		Parent = body,
	})
	local s = UI.make("ScrollingFrame", {
		Position = UDim2.new(0, 0, 0, 28),
		Size = UDim2.new(1, 0, 1, -28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })

	local rows: { { button: TextButton, price: number, note: TextLabel } } = {}
	for order, snack in Snacks.list do
		local row = UI.make(
			"Frame",
			{ Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = order, Parent = s },
			{ UI.corner(12), UI.padding(8) }
		)
		UI.label({ Size = UDim2.fromScale(0.14, 1), Text = snack.icon, MaxTextSize = 36, Parent = row })
		UI.label({
			Position = UDim2.fromScale(0.15, 0),
			Size = UDim2.fromScale(0.5, 0.55),
			Text = snack.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			Parent = row,
		})
		local note = UI.label({
			Position = UDim2.fromScale(0.15, 0.55),
			Size = UDim2.fromScale(0.5, 0.45),
			Text = ("%s · %d uses"):format(if snack.kind == "drink" then "Drink" else "Snack", snack.uses),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = 15,
			Parent = row,
		})
		local button = UI.button({
			Name = "Buy" .. snack.id,
			Position = UDim2.fromScale(0.68, 0.1),
			Size = UDim2.fromScale(0.32, 0.8),
			Text = ("Buy · %d 🎟"):format(snack.price),
			Parent = row,
		}, function()
			if State.profile.tickets < snack.price then
				return
			end
			local ok, message = Net.func("BuySnack"):InvokeServer(snack.id)
			if ok then
				toast(("Enjoy your %s!"):format(snack.name))
			elseif message then
				toast(message)
			end
		end)
		table.insert(rows, { button = button, price = snack.price, note = note, uses = snack.uses, kind = snack.kind } :: any)
	end

	local function refresh()
		for _, r in rows do
			local affordable = State.profile.tickets >= r.price
			r.button.Active = affordable
			r.button.AutoButtonColor = affordable
			r.button.BackgroundColor3 = if affordable then UI.Colors.Accent else Color3.fromRGB(80, 80, 90)
			r.button.TextColor3 = if affordable then Color3.fromRGB(40, 30, 10) else UI.Colors.Muted
			local base = ("%s · %d uses"):format(if (r :: any).kind == "drink" then "Drink" else "Snack", (r :: any).uses)
			r.note.Text = if affordable then base else ("Need %d more tickets"):format(r.price - State.profile.tickets)
			r.note.TextColor3 = if affordable then UI.Colors.Muted else UI.Colors.Bad
		end
	end
	refresh()
	local conn = State.changed:Connect(refresh)
	panel.Destroying:Connect(function()
		conn:Disconnect()
		if snackPanel == panel then
			snackPanel = nil
		end
	end)
end

-- How to Play ------------------------------------------------------------------

local function textBlock(parent: Instance, order: number, text: string, color: Color3, font: Enum.Font, size: number)
	UI.make("TextLabel", {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color,
		Font = font,
		TextSize = size,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		Parent = parent,
	})
end

local function openGuide(guide: any)
	local _, body = window(Config.GameNames[guide.gameType], Vector2.new(520, 620))
	local s = UI.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	local muted, text, accent = UI.Colors.Muted, UI.Colors.Text, UI.Colors.Accent
	textBlock(s, 1, guide.where, muted, UI.BodyFont, 15)
	textBlock(s, 2, "<b>Goal</b>  " .. guide.goal, text, UI.BodyFont, 17)
	textBlock(s, 3, "How to play", accent, UI.Font, 20)
	local steps = {}
	for _, step in guide.steps do
		table.insert(steps, "•  " .. step)
	end
	textBlock(s, 4, table.concat(steps, "\n"), text, UI.BodyFont, 16)
	textBlock(s, 5, "How to win", accent, UI.Font, 20)
	textBlock(s, 6, guide.win, text, UI.BodyFont, 16)
	textBlock(s, 7, "<b>Controls</b>  " .. guide.controls, text, UI.BodyFont, 16)
	textBlock(s, 8, "<b>Tickets</b>  " .. guide.tickets, UI.Colors.Good, UI.BodyFont, 16)
	UI.button({
		Name = "Back",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0.4, 0, 0, 40),
		Text = "← Back",
		BackgroundColor3 = UI.Colors.PanelLight,
		TextColor3 = UI.Colors.Text,
		Parent = body,
	}, function()
		Menus.openHowToPlay()
	end)
end

function Menus.openHowToPlay()
	local _, body = window("How to Play", Vector2.new(520, 560))
	local s = scroller(body, UDim2.new(0.5, -6, 0, 70))
	for order, guide in HowToPlay do
		local b = UI.button({
			Name = guide.gameType,
			LayoutOrder = order,
			Text = Config.GameNames[guide.gameType] .. "\n" .. guide.where,
			BackgroundColor3 = UI.Colors.PanelLight,
			TextColor3 = UI.Colors.Text,
			Font = UI.BodyFont,
			MaxTextSize = 18,
			Parent = s,
		}, function()
			openGuide(guide)
		end)
		UI.stroke(UI.Colors.Accent, 2).Parent = b
	end
end

return Menus
