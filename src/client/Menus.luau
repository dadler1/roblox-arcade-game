--!nonstrict
-- The HUD menus: prize wheels, Customize, Emotes, Shop and How to Play. Only one is
-- open at a time.

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local GameArt = require(script.Parent.GameArt)
local GameAssets = require(script.Parent.GameAssets)
local HowToPlay = require(script.Parent.HowToPlay)
local ListSettle = require(script.Parent.ListSettle)
local ListSnap = require(Shared.ListSnap)
local CategoryIcons = require(script.Parent.CategoryIcons)
local CustomizeFilter = require(Shared.CustomizeFilter)
local Perks = require(script.Parent.Perks)
local AuraHintBadge = require(script.Parent.AuraHintBadge)
local Snacks = require(Shared.Snacks)
local StyleMenuLayout = require(Shared.StyleMenuLayout)
local WindowLayout = require(Shared.WindowLayout)
local State = require(script.Parent.State)
local DrawnIcons = require(script.Parent.DrawnIcons)
local UI = require(script.Parent.UI)
local WheelMenu = require(script.Parent.WheelMenu)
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

-- Every window here is UI.window (the one window family: Menus, Quests, Gift, Aura Battles, Results). `opts.titleInset` moves the tab
-- right and `opts.bodyTop` sets where the body starts (the Style window shares its title row with the category rail on a short
-- screen); `opts.rightReserve` is the width of anything beside Close in the title row.
local function window(
	title: string,
	maxSize: Vector2,
	trim: Color3?,
	opts: { titleInset: number?, bodyTop: number?, rightReserve: number? }?
): (Frame, Frame, TextLabel)
	-- A new window replaces the open one even while a wheel is turning (a door pressed mid-spin must not stack two panels); the
	-- spin notices its window is gone and stops (WheelMenu), the prize is already in the inventory.
	if open then
		open:Destroy()
		open = nil
		busySpinning = false
	end
	local panel, body, heading = UI.window(gui, title, maxSize, {
		color = trim or UI.Colors.Chrome,
		titleInset = opts and opts.titleInset,
		bodyTop = opts and opts.bodyTop,
		rightReserve = opts and opts.rightReserve,
		onClose = function()
			Menus.close()
		end,
	})
	open = panel
	return panel, body, heading
end

-- A window with nothing to show says so in the middle of its body, with the one thing to do about it (card
-- games-ui-overhaul pass on negative space: an empty list is a short block of words and a button, centred, not a corner of text
-- in a tall panel). `action` is a button label and its handler.
local function emptyState(body: Instance, line: string, action: string?, onAction: (() -> ())?, height: number?)
	local block = UI.make(
		"Frame",
		{ Name = "Empty", Size = if height then UDim2.new(1, 0, 0, height) else UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body }
	)
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 16),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = block,
	})
	local words = UI.label({
		Name = "Line",
		LayoutOrder = 1,
		Size = UDim2.new(0.8, 0, 0, 52),
		Text = line,
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = 20,
		MinTextSize = Config.UIKit.MinText,
		Parent = block,
	})
	words.TextXAlignment = Enum.TextXAlignment.Center
	if action then
		UI.chunkyButton(block, { role = "primary", text = action, size = UDim2.fromOffset(160, 52), onClick = onAction }).LayoutOrder = 2
	end
	return block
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
	UI.make("UIGridLayout", { CellSize = cellSize, CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	return s
end

local function rarityOrder(r: string): number
	return table.find(Config.Rarities, r) or 0
end

-- Wheels ------------------------------------------------------------------------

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

-- What WheelMenu needs from the window system: the Menus gui (its size is the safe area), the one open window, and
-- whether a wheel is turning (the window cannot be closed then).
local wheelHost = {
	gui = gui,
	register = function(panel: Frame)
		if open and open ~= panel then
			open:Destroy()
		end
		open = panel
	end,
	close = function()
		Menus.close()
	end,
	setBusy = function(busy: boolean)
		busySpinning = busy
	end,
	isBusy = function()
		return busySpinning
	end,
	openWheels = function()
		(Menus :: any).openWheels()
	end,
	openShop = function()
		(Menus :: any).openShop()
	end,
	shopAllowed = function()
		return player:GetAttribute("ShopRestricted") == false
	end,
	openPrizes = function(wheel: any, rarity: string?)
		(Menus :: any).openPrizes(wheel, rarity)
	end,
}

function Menus.openWheels()
	WheelMenu.openList(wheelHost)
end

-- Every prize a wheel can drop, grouped by rarity with each prize's odds,
-- before any spin. Required for paid random items: no Robux on this screen.
function Menus.openPrizes(wheel: any, _rarity: string?)
	local panel, body, title = window(wheel.name, Vector2.new(560, 640), UI.PlaceColors.Wheel)
	popIn(panel)
	-- On short screens (phones in landscape) only the Spin button stays
	-- pinned; the rounding note and refunds move to the end of the list.
	local screen = gui.AbsoluteSize
	local short = screen.Y < 500
	local FOOTER = if short then 50 else 104
	-- A Back button (the secondary chunky button, a drawn arrow and the word) at the left of the title row; the title tab moves
	-- right of it (the family's tab is the same one, pushed by `titleInset`).
	local backWidth, tap = Config.MenuLayout.BackWidth, Config.UIKit.MinTap
	title.Parent.Position = UDim2.fromOffset(backWidth + 8, WindowLayout.TitleY)
	UI.chunkyButton(panel:FindFirstChild("Content"), {
		role = "secondary",
		icon = "left",
		text = "Back",
		size = UDim2.fromOffset(backWidth, tap),
		position = UDim2.fromOffset(0, 0),
		onClick = Menus.openWheels,
	}).Name =
		"Back"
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

	local pool = Catalog.pool(WheelRules.poolId(wheel)) -- each wheel lists its own prizes only (R-0056)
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
			local row = UI.make(
				"Frame",
				{ Name = "PerkLegend", Size = UDim2.new(1, -8, 0, Config.MenuLayout.PerkLegendRow), BackgroundTransparency = 1, LayoutOrder = 0, Parent = s },
				{
					UI.make("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = UDim.new(0, 4),
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),
				}
			)
			for i = 1, math.min(#kinds, 3) do
				local token = Perks.token(kinds[i], Config.MenuLayout.PerkLegendToken)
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
				MinTextSize = Config.UIKit.MinText,
				LayoutOrder = 4,
				Parent = row,
			})
		end
	end
	local available = not WheelRules.shut(wheel) -- the season wheel is also shut until its season opens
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
				local tile = UI.itemTile(item, Config.RarityColors[r.rarity], if owned then "Owned" else nil, false)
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
	local spinButton = UI.chunkyButton(footer, {
		role = "primary",
		icon = "ticket",
		text = "Spin",
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.fromScale(0, 1),
		size = UDim2.new(1, 0, 0, 44),
		onClick = function()
			if available and State.spinnable() >= wheel.cost then
				spin(wheel)
			end
		end,
	})
	spinButton.Name = "Spin"
	local function refresh()
		local need = wheel.cost - State.spinnable()
		if not available then
			spinButton.Text = "Coming soon"
		elseif need > 0 then
			spinButton.Text = ("Need %d more"):format(need) -- the drawn ticket icon sits left of the words
		else
			spinButton.Text = ("Spin %d"):format(wheel.cost)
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
	WheelMenu.showSpin(wheelHost, result)
end

-- The owned items of a kind, rarest first (the Emotes menu).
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

-- Style (Customize) ------------------------------------------------------------
-- A rail of category buttons down the left (Pets, Hats, Backs, Moves, Emotes, each with how many you own), then in the right column
-- a row of rarity chips (All, Common, Rare, Epic, Legendary, and a Perks switch) over the item grid. Only the grid scrolls, up and down.
-- The category and the filters are kept while the game runs, so the window opens where you left it. The numbers are in
-- StyleMenuLayout and the rules in CustomizeFilter, both under test (card style-menu-tabs, docs/ui/style-menu-tabs.md).

local remembered = CustomizeFilter.newState()

local styleOpenedEvent = Instance.new("BindableEvent")
Menus.styleOpened = styleOpenedEvent.Event -- fires when the Style menu opens: Main clears the Style door's "!" (R-0052)

function Menus.openCustomize()
	styleOpenedEvent:Fire()
	local screen = gui.AbsoluteSize
	local layout = StyleMenuLayout.resolve(screen.X, screen.Y)
	local compact = layout.compact
	local trim = UI.Colors.Pink
	local panel, body = window("Style", Vector2.new(StyleMenuLayout.MaxPanel.w, StyleMenuLayout.MaxPanel.h), trim, {
		titleInset = layout.titleInset,
		bodyTop = layout.bodyTop,
	})
	if compact then
		panel.Size = UDim2.fromScale(0.96, 0.96) -- StyleMenuLayout: the rail needs five 44 px buttons and the gaps between them
	end
	local content = body.Parent
	local GAP = StyleMenuLayout.Gap
	local colX = layout.chips.x
	local state = remembered

	-- the title row's right group, beside the Close: the Hide aura chip, then the collection readout (one row, laid out by construction)
	local headerRight = UI.make("Frame", {
		Name = "HeaderRight",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -(Config.UIKit.MinTap + GAP), 0, 0),
		Size = UDim2.fromOffset(0, Config.UIKit.MinTap),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = content,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- Hide aura (R-0067, docs/ui/pet-aura.md): with battles hidden the Mog menu is closed, so the switch also lives here, beside the
	-- pets that make the aura: HUD Style door, then this chip (2 taps). The same MogSetting switch as the Mog row; the server answers
	-- with a profile push, and the chip shows loading until then. On: a cyan icon and "Hidden". A narrow window shows the icon alone.
	local hideWide = layout.content.w >= Config.Aura.HideChip.WideFrom
	local hideChip = UI.chunkyButton(headerRight, {
		role = "secondary",
		icon = "eyeOff",
		text = if hideWide then Config.Aura.HideChip.Off else nil,
		size = UDim2.fromOffset(if hideWide then Config.Aura.HideChip.Width else Config.UIKit.MinTap, Config.UIKit.MinTap),
	})
	hideChip.Name = "HideAura"
	hideChip.LayoutOrder = 1
	local hideWaiting = false
	local function showHidden()
		local hidden = State.profile.auraHidden == true
		if hideWide then
			hideChip:SetAttribute("Label", if hidden then Config.Aura.HideChip.On else Config.Aura.HideChip.Off)
		end
		UI.setButtonState(hideChip, "default")
		local icon = hideChip:FindFirstChild("Icon")
		if icon then
			UI.tintIcon(icon, if hidden then UI.Colors.Cyan else UI.Colors.White) -- lit cyan while hidden (the words change too)
		end
		hideWaiting = false
	end
	showHidden()
	hideChip.MouseButton1Click:Connect(function()
		if hideWaiting then
			return
		end
		hideWaiting = true
		UI.setButtonState(hideChip, "loading")
		Net.event("MogSetting"):FireServer({ hideAura = State.profile.auraHidden ~= true })
		-- a dropped tap (the server's rate limit pushes the profile back anyway) never leaves the chip spinning
		task.delay(Config.Aura.HideChip.TimeoutSeconds, function()
			if hideWaiting and hideChip:IsDescendantOf(game) then
				showHidden()
			end
		end)
	end)
	local hideConn = State.changed:Connect(showHidden)
	hideChip.Destroying:Connect(function()
		hideConn:Disconnect()
	end)

	-- the collection readout: a star and "37 of 150"
	local summary = UI.make("Frame", {
		Name = "Collection",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = headerRight,
	}, {
		UI.corner(999),
		UI.stroke(UI.Colors.Border, 2),
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }),
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local star = DrawnIcons.draw(summary, "star", 20, UI.Colors.Text)
	star.LayoutOrder = 1
	local summaryText = UI.make("TextLabel", {
		Name = "CollectionText",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = 18,
		TextColor3 = UI.Colors.Text,
		Text = "",
		Parent = summary,
	})

	-- the rail
	local rail = UI.make("Frame", {
		Name = "Rail",
		Size = UDim2.fromOffset(layout.rail.w, layout.rail.h),
		BackgroundTransparency = 1,
		Parent = body,
	}, { UI.make("UIListLayout", { Padding = UDim.new(0, layout.rail.gap), SortOrder = Enum.SortOrder.LayoutOrder }) })

	-- the right column: the chips (one row, or two balanced rows of three: StyleMenuLayout.chipLayout, never sideways) over the grid
	local chipGrid = StyleMenuLayout.chipLayout(layout.chips.w)
	local chips = UI.make("Frame", {
		Name = "Chips",
		Position = UDim2.fromOffset(colX, layout.chips.y),
		Size = UDim2.new(1, -colX, 0, StyleMenuLayout.chipsHeight(chipGrid.rows)),
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		UI.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(chipGrid.cellW, StyleMenuLayout.ChipHeight),
			CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local s = UI.make("ScrollingFrame", {
		Name = "Items",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	local function placeGrid()
		local y = chips.Position.Y.Offset + chips.Size.Y.Offset + GAP
		s.Position = UDim2.fromOffset(colX, y)
		s.Size = UDim2.new(1, -colX, 1, -y)
	end
	placeGrid()

	local render
	-- the window's real width can differ from the layout's model by a few px: the chips follow the real column
	chips:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local g = StyleMenuLayout.chipLayout(chips.AbsoluteSize.X)
		if g.rows ~= chipGrid.rows or g.cellW ~= chipGrid.cellW then
			chipGrid = g
			chips:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(g.cellW, StyleMenuLayout.ChipHeight)
			chips.Size = UDim2.new(1, -colX, 0, StyleMenuLayout.chipsHeight(g.rows))
			placeGrid()
			if render then
				render()
			end
		end
	end)

	-- A rarity chip: its rarity colour round it, filled and outlined in white when chosen, dimmed when you own none of that tier here.
	local function chip(order: number, key: string, label: string, accent: Color3, selected: boolean, dim: boolean, drawIcon: string?, onTap: () -> ())
		-- a cell too narrow for the drawn icon and the word (the phone held upright) says the word alone
		local showIcon = drawIcon ~= nil and chipGrid.cellW >= 84
		local button = UI.make("TextButton", {
			Name = "Chip_" .. key,
			LayoutOrder = order,
			AutoButtonColor = false,
			BackgroundColor3 = if selected then accent else UI.Colors.PanelLight,
			Text = StyleMenuLayout.chipLabel(label, chipGrid.cellW),
			Font = UI.Font,
			TextSize = Config.UIKit.MinText,
			TextColor3 = UI.Colors.White,
			TextTransparency = if dim and not selected then 0.45 else 0,
			Parent = chips,
		}, {
			UI.corner(12),
			UI.stroke(if selected then UI.Colors.White else accent, if selected then 3 else 2),
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, if showIcon then 32 else 4), PaddingRight = UDim.new(0, 4) }),
		})
		button:SetAttribute("Selected", selected)
		UI.candy(button)
		if showIcon then
			local icon = DrawnIcons.draw(button, drawIcon :: string, 20, UI.Colors.White)
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, -24, 0.5, 0) -- UIPadding offsets its children: this is 8 px from the chip's left edge
		end
		button.Activated:Connect(onTap)
		return button
	end

	-- A category button on the rail: its drawn icon, the name and "12 of 58"; the chosen one is lit in the window's colour.
	local function tab(kind: string, order: number, count: { owned: number, total: number }, selected: boolean)
		local r = layout.rail
		local button = UI.make("TextButton", {
			Name = "Tab_" .. kind,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, r.buttonH),
			AutoButtonColor = false,
			BackgroundColor3 = if selected then trim else UI.Colors.PanelLight,
			Text = "",
			Parent = rail,
		}, { UI.corner(12), UI.stroke(if selected then UI.Colors.White else UI.Colors.Border, if selected then 3 else 2) })
		button:SetAttribute("Selected", selected)
		UI.candy(button)
		local inner = UI.make("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, Parent = button }, {
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			UI.make("UIListLayout", {
				FillDirection = if r.stacked then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, if r.stacked then 2 else 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local iconPx = if r.stacked then 36 else 28
		local ink = if selected then UI.Colors.White else UI.Colors.Text
		local icon = CategoryIcons.draw(inner, kind, iconPx, ink, if selected then trim else UI.Colors.PanelLight)
		icon.LayoutOrder = 1
		local words = UI.make("Frame", {
			Name = "Words",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			Active = false,
			Parent = inner,
		}, {
			UI.make("UIListLayout", {
				HorizontalAlignment = if r.stacked then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		UI.make("TextLabel", {
			Name = "Label",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 22),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = CustomizeFilter.ChipLabels[kind],
			TextSize = 18,
			TextColor3 = UI.Colors.White,
			Parent = words,
		}, { UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 2 }) })
		UI.make("TextLabel", {
			Name = "Count",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.BodyFont,
			Text = CustomizeFilter.countText(count),
			TextSize = Config.UIKit.MinText,
			TextColor3 = if selected then UI.Colors.White else UI.Colors.Muted,
			Parent = words,
		})
		button.Activated:Connect(function()
			if state.kind ~= kind then
				state.kind = kind
				s.CanvasPosition = Vector2.zero
				render()
			end
		end)
		return button
	end

	-- An empty list: one friendly line, one hint, and what to do about it.
	local function emptyBlock(copy: any, spaceAbove: number)
		-- as tall as the grid area, so the words and buttons sit in its middle
		local room = if s.AbsoluteWindowSize.Y > 0 then s.AbsoluteWindowSize.Y else layout.grid.h
		local block = UI.make("Frame", {
			Name = "Empty",
			LayoutOrder = 10,
			Size = UDim2.new(1, -8, 0, math.max(120, room - spaceAbove)),
			BackgroundTransparency = 1,
			Parent = s,
		}, {
			UI.make("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, GAP),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		UI.make("TextLabel", {
			Name = "Line",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = copy.line,
			TextSize = 18,
			TextColor3 = UI.Colors.Text,
			Parent = block,
		})
		local row = UI.make("Frame", {
			Name = "Actions",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Parent = block,
		})
		UI.make(
			"UIListLayout",
			{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row }
		)
		if copy.showAll then
			UI.chunkyButton(row, {
				role = "secondary",
				text = "Show all",
				size = UDim2.fromOffset(124, 44),
				maxTextSize = 18,
				onClick = function()
					state.rarity, state.perkOnly = nil, false
					render()
				end,
			}).LayoutOrder =
				1
		end
		if copy.spin then
			UI.chunkyButton(row, {
				role = "primary",
				text = "Spin",
				size = UDim2.fromOffset(124, 44),
				maxTextSize = 18,
				onClick = function()
					Menus.openWheels()
				end,
			}).LayoutOrder =
				2
		end
	end

	-- The last tile of a whole category: a question mark and how many are still to win; it opens the prize wheels.
	local function toFindTile(count: number, order: number)
		local tile = UI.make("TextButton", {
			Name = "ToFind",
			LayoutOrder = order,
			AutoButtonColor = false,
			BackgroundColor3 = UI.Colors.Panel,
			Text = "",
		}, { UI.corner(8), UI.stroke(UI.Colors.Border, 2) })
		local mark = UI.icon("help", 48)
		mark.AnchorPoint = Vector2.new(0.5, 0)
		mark.Position = UDim2.new(0.5, 0, 0, 16)
		mark.Active = false
		mark.Parent = tile
		UI.label({
			Name = "Caption",
			Position = UDim2.new(0, 4, 0, 78),
			Size = UDim2.new(1, -8, 0, 52),
			Text = ("%d to find"):format(count),
			TextWrapped = true,
			TextColor3 = UI.Colors.Muted,
			Font = UI.BodyFont,
			MaxTextSize = Config.UIKit.MinText,
			MinTextSize = Config.UIKit.MinText,
			Parent = tile,
		})
		tile.Activated:Connect(function()
			Menus.openWheels()
		end)
		return tile
	end

	function render()
		local inventory = State.profile.inventory
		local counts = CustomizeFilter.counts(Catalog.Items, inventory)
		if state.kind == nil then
			state.kind = CustomizeFilter.defaultKind(counts)
		end
		local kind = state.kind
		local kindCounts = CustomizeFilter.kindCounts(Catalog.Items, inventory, kind)

		summaryText.Text = CustomizeFilter.countText(counts.all)

		-- the rail
		for _, c in rail:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local selectedTab
		for i, k in CustomizeFilter.Kinds do
			local b = tab(k, i, counts.kind[k], k == kind)
			if k == kind then
				selectedTab = b
			end
		end

		-- the chips
		for _, c in chips:GetChildren() do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local firstChip = chip(1, "All", "All", UI.Colors.Secondary, state.rarity == nil, false, nil, function()
			state.rarity = nil
			s.CanvasPosition = Vector2.zero
			render()
		end)
		for i, rarity in Config.Rarities do
			chip(1 + i, rarity, rarity, Config.RarityColors[rarity], state.rarity == rarity, kindCounts.rarity[rarity].owned == 0, nil, function()
				state.rarity = rarity
				s.CanvasPosition = Vector2.zero
				render()
			end)
		end
		chip(20, "Perks", "Perks", UI.Colors.Secondary, state.perkOnly, false, "bolt", function()
			state.perkOnly = not state.perkOnly
			s.CanvasPosition = Vector2.zero
			render()
		end)

		-- gamepad and keyboard: right from the chosen tab goes to the chips, left from the first chip comes back
		selectedTab.NextSelectionRight = firstChip
		firstChip.NextSelectionLeft = selectedTab

		-- the grid
		for _, c in s:GetChildren() do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local rack = Perks.rack(s, 0)
		local items = CustomizeFilter.view(Catalog.Items, inventory, state)
		if #items == 0 then
			emptyBlock(CustomizeFilter.emptyCopy(state, kindCounts.kind.owned), if rack then 44 else 0)
			return
		end
		local grid = UI.make(
			"Frame",
			{ Name = "Grid", Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 5, Parent = s }
		)
		UI.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(layout.cellW, UI.TILE_HEIGHT), -- StyleMenuLayout: whole pixels, so rounding never wraps a column
			CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = grid,
		})
		for i, item in items do
			local slot = Catalog.slotFor(item)
			local equipped = slot ~= nil and State.profile.equipped[slot] == item.id
			local pill = if equipped then "Equipped" elseif not slot then "Use in Emotes" else nil
			local tile = UI.itemTile(item, Config.RarityColors[item.rarity], pill, equipped)
			tile.LayoutOrder = i
			tile.Parent = grid
			Perks.markTile(tile, item)
			AuraHintBadge.markTile(tile, item, equipped, Perks.kindOf(item) ~= nil) -- "Adds aura" on Pet, Hat and Back only (AC27)
			-- The whole tile is the button; it dims while pressed.
			local press = UI.make("TextButton", {
				Name = "Equip",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = UI.Colors.Ink,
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
		-- the rest of the category, as one tile at the end (only when the list is the whole category)
		local toFind = CustomizeFilter.toFind(kindCounts.kind, state)
		if toFind > 0 then
			toFindTile(toFind, #items + 1).Parent = grid
		end
	end

	render()
	-- A gamepad player starts on the chosen tab.
	if UserInputService.GamepadEnabled and UserInputService:GetLastInputType().Name:find("Gamepad") then
		local chosen = rail:FindFirstChild("Tab_" .. tostring(state.kind))
		if chosen then
			GuiService.SelectedObject = chosen
		end
	end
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
	local panel, body = window("Emotes", Vector2.new(420, 520), UI.Colors.Orange)
	local items = ownedOfKind("Emote")
	if #items == 0 then
		panel.Size = UDim2.new(0.92, 0, 0, 260) -- the panel is as tall as what it holds
		emptyState(body, "No emotes yet. Win them on the prize wheels.", "Spin", function()
			Menus.openWheels()
		end)
		return
	end
	local s = scroller(body, UDim2.new(0.5, -6, 0, 60))
	for _, item in items do
		local b = UI.button({
			Text = item.name,
			BackgroundColor3 = UI.Colors.Secondary,
			TextColor3 = UI.Colors.White,
			Font = UI.BodyFont,
			MaxTextSize = 18,
			Parent = s,
		}, function()
			playEmote(item)
			Menus.close()
		end)
		UI.stroke(Config.RarityColors[item.rarity], 3).Parent = b
	end
end

-- Shop -------------------------------------------------------------------------

local SHOP_ORDER = { "TicketsSmall", "TicketsMedium" }
local SHOP_FOOTER = "Spend tickets on prize wheels. You can earn everything by playing." -- 11 words (ticket ui-art-and-content: under 12)

-- Ticket packs. The Buy buttons are the coral primary (the one action of this window). A pack is marked only when it gives
-- strictly more tickets for each Robux than every other pack (WindowLayout.bestValue). The tag names the exact bonus, "+50 bonus"
-- (WindowLayout.bonusTickets, R-0065), or says "Best value" when the bonus is under 1 ticket. The window is as high as its
-- content (WindowLayout.shop, R-0061). The game never opens this by itself: only the ticket counter does.
function Menus.openShop()
	local safe = gui.AbsoluteSize
	local fit = WindowLayout.shop(safe.X, safe.Y, "list", #SHOP_ORDER)
	local panel, body = window("Shop", Vector2.new(fit.w, fit.h), UI.Colors.Primary)
	-- a turned or resized screen needs other rows: the window is drawn again for the new size
	local resized = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local now = WindowLayout.shop(gui.AbsoluteSize.X, gui.AbsoluteSize.Y, "list", #SHOP_ORDER)
		if now.stacked ~= fit.stacked or now.rowH ~= fit.rowH or now.h ~= fit.h then
			task.defer(function()
				if open == panel then
					Menus.openShop()
				end
			end)
		end
	end)
	panel.Destroying:Connect(function()
		resized:Disconnect()
	end)
	local list = UI.make("Frame", { Name = "Packs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	UI.make("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local footer = UI.label({
		Name = "Footer",
		LayoutOrder = 100,
		Size = UDim2.new(1, 0, 0, Config.MenuLayout.ShopFooterH),
		Text = SHOP_FOOTER,
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = Config.UIKit.MinText,
		MinTextSize = Config.UIKit.MinText,
		Parent = list,
	})
	local loading = UI.label({ Size = UDim2.new(1, 0, 0, fit.rowH), Text = "Loading…", TextColor3 = UI.Colors.Muted, Parent = list })
	local ok, shop = pcall(function()
		return Net.func("GetShop"):InvokeServer()
	end)
	if not loading.Parent then
		return
	end
	loading:Destroy()
	local function message(text: string)
		-- one block of words: the window shrinks to it
		local constraint = panel:FindFirstChildOfClass("UISizeConstraint")
		if constraint then
			local small = WindowLayout.shop(safe.X, safe.Y, "message", #SHOP_ORDER)
			constraint.MaxSize = Vector2.new(small.w, small.h)
		end
		footer:Destroy()
		UI.label({
			Size = UDim2.new(1, 0, 0, Config.MenuLayout.ShopMessageH),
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

	-- the hero: the one pack that really gives more for each Robux (none on a tie)
	local bestKey = WindowLayout.bestValue(shop.products, SHOP_ORDER)
	local bonus = bestKey and WindowLayout.bonusTickets(shop.products, SHOP_ORDER, bestKey)
	local buttons: { [string]: TextButton } = {}
	local labels: { [string]: string } = {}
	local pending = false
	local function settle()
		pending = false
		for key, b in buttons do
			b.Text = labels[key]
			b.Active = true
		end
	end
	for order, key in SHOP_ORDER do
		local product = shop.products[key]
		if product then
			local hero = key == bestKey
			local stacked = fit.stacked -- a narrow screen: Buy goes under the name, across the row, so the name keeps one line
			local inner = (if stacked then Config.MenuLayout.ShopRow else fit.rowH) - 16 -- the art and the two lines of words
			local art = math.min(56, inner)
			local row = UI.make("Frame", {
				Name = "Pack" .. key,
				Size = UDim2.new(1, 0, 0, fit.rowH),
				BackgroundColor3 = UI.Colors.White,
				LayoutOrder = order,
				Parent = list,
			}, {
				UI.corner(14),
				UI.stroke(if hero then UI.Colors.Accent else UI.Colors.Outline, 3),
				UI.padding(8),
				UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Colors.PanelLight:Lerp(UI.Colors.Secondary, 0.35), UI.Colors.PanelLight) }),
			})
			-- the art: a dark plate with the drawn ticket, two for the bigger pack, side by side and never overlapping
			local plate = UI.make("Frame", {
				Name = "Art",
				Position = UDim2.fromOffset(0, (inner - art) / 2),
				Size = UDim2.fromOffset(art, art),
				BackgroundColor3 = UI.Colors.Ink,
				Parent = row,
			}, { UI.corner(10), UI.stroke(UI.Colors.Outline, 2) })
			local fan = math.min(order, 3)
			for i = 1, fan do
				local ticket = DrawnIcons.draw(plate, "ticket", if fan == 1 then 34 else 24, UI.Colors.White)
				ticket.AnchorPoint = Vector2.new(0.5, 0.5)
				ticket.Position = UDim2.new(0.5, (i - (fan + 1) / 2) * (if fan == 1 then 0 else 26), 0.5, 0)
				ticket.Rotation = if i % 2 == 1 then -6 else 6
			end
			local textLeft = 56 + 12
			local textRight = if stacked then 0 else Config.MenuLayout.ShopBuyW + 8
			local subH = math.min(24, math.floor(inner / 2))
			local nameH = math.min(28, inner - subH)
			local name = UI.label({
				Name = "PackName",
				Position = UDim2.fromOffset(textLeft, 0),
				Size = UDim2.new(1, -(textLeft + textRight), 0, nameH),
				Text = product.name,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextScaled = false,
				TextSize = 20,
				TextWrapped = false,
				MaxTextSize = 20,
				MinTextSize = Config.UIKit.MinText,
				Parent = row,
			})
			UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 2, Parent = name })
			local sub = UI.make("Frame", {
				Name = "Sub",
				Position = UDim2.fromOffset(textLeft, inner - subH),
				Size = UDim2.new(1, -(textLeft + textRight), 0, subH),
				BackgroundTransparency = 1,
				Parent = row,
			}, {
				UI.make("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})
			UI.label({
				Name = "Tickets",
				LayoutOrder = 1,
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = ("+%s tickets"):format(UI.formatNumber(product.tickets or 0)),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = UI.Colors.Accent,
				Font = UI.BodyFont,
				TextScaled = false,
				TextSize = Config.UIKit.MinText,
				Parent = sub,
			})
			if hero then
				local tag = UI.make("Frame", {
					Name = "BestValue",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(0, subH),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = UI.Colors.Accent,
					Parent = sub,
				}, { UI.corner(6), UI.stroke(UI.Colors.Outline, 2), UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
				UI.make("TextLabel", {
					Size = UDim2.fromOffset(0, subH),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					Font = UI.Font,
					Text = if bonus then ("+%s bonus"):format(UI.formatNumber(bonus)) else "Best value",
					TextSize = Config.UIKit.MinText,
					TextColor3 = UI.Colors.OnPrimary,
					Parent = tag,
				})
			end
			local label = if not product.enabled then "Coming soon" elseif product.price then ("Buy R$ %d"):format(product.price) else "Buy"
			-- the coral primary (UI.Colors.Primary), one chunky button per pack
			local b = UI.chunkyButton(row, {
				role = "primary",
				text = label,
				anchorPoint = if stacked then Vector2.new(0, 1) else Vector2.new(1, 0.5),
				position = if stacked then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 0.5),
				size = if stacked then UDim2.new(1, 0, 0, 48) else UDim2.fromOffset(Config.MenuLayout.ShopBuyW, math.min(56, inner)),
				maxTextSize = 20,
			})
			b.Name = "Buy" .. key
			-- the price is always on one line, at 20 px (a TextScaled button without wrapping drew at the 16 px floor)
			b.TextScaled = false
			b.TextSize = 20
			b.TextWrapped = false
			if not product.enabled then
				UI.setButtonState(b, "disabled")
				b.Active = false
			end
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

-- A snack's picture: its drawn kind (DrawnIcons: fries, corn, pizza, bagel, slush, pretzel, cola) in a round tile. The two colours are the body and the
-- filling (a snack's `icon` is the kind's name, in shared/Snacks).
local SNACK_COLORS = {
	fries = { "Accent", "Primary" },
	corn = { "Accent", "Good" },
	pizza = { "Orange", "Accent" },
	bagel = { "Orange", "Accent" },
	pretzel = { "Orange", "Orange" },
	slush = { "Cyan", "Pink" },
	cola = { "Primary", "White" },
	cup = { "Primary", "White" },
}

local function snackArt(row: Instance, snack: any)
	local tile = UI.make("Frame", {
		Name = "Art",
		Size = UDim2.fromOffset(Config.MenuLayout.SnackTile, Config.MenuLayout.SnackTile),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = row,
	}, { UI.corner(Config.MenuLayout.SnackTile), UI.stroke(UI.Colors.Outline, 2) })
	local colors = SNACK_COLORS[snack.id] or SNACK_COLORS[snack.icon] or SNACK_COLORS.cup
	local px = Config.MenuLayout.SnackIcon
	local art = DrawnIcons.draw(tile, snack.icon, px, UI.Colors[colors[1]], { accent = UI.Colors[colors[2]] })
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	return tile
end

function Menus.openSnackBar()
	-- The list shows whole rows (ListSnap): the window shrinks to its rows when they all fit, else the viewport is n rows high
	local step = Config.UIKit.ListSnap.SnackStep
	local gap = step - Config.MenuLayout.SnackRowHeight
	local listTop = Config.MenuLayout.SnackHintHeight + Config.MenuLayout.SnackHintGap
	local screen = gui.AbsoluteSize
	local chrome = WindowLayout.BodyTop + 2 * WindowLayout.ContentInset
	local capH = math.min(600, chrome + listTop + #Snacks.list * step - gap)
	local _, windowH = WindowLayout.size(screen.X, screen.Y, 560, capH)
	local viewportH = ListSnap.viewport(windowH - chrome - listTop, step, gap, #Snacks.list)
	local panel, body = window("Snack Bar", Vector2.new(560, capH), UI.PlaceColors.Snack)
	snackPanel = panel
	UI.label({
		Size = UDim2.new(1, 0, 0, Config.MenuLayout.SnackHintHeight),
		Text = "Pay with tickets. Click or tap a snack in your hands to eat it.",
		TextColor3 = UI.Colors.Muted,
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = Config.UIKit.MinText,
		MinTextSize = Config.UIKit.MinText,
		Parent = body,
	})
	local s = UI.make("ScrollingFrame", {
		Name = "Rows",
		Position = UDim2.new(0, 0, 0, listTop),
		Size = UDim2.new(1, 0, 0, viewportH),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	ListSettle.attach(s, function(offset, maxOffset)
		return ListSnap.snap(offset, step, maxOffset)
	end)

	local rows: { { button: TextButton, price: number, note: TextLabel } } = {}
	for order, snack in Snacks.list do
		local row = UI.make(
			"Frame",
			{ Size = UDim2.new(1, -8, 0, Config.MenuLayout.SnackRowHeight), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = order, Parent = s },
			{ UI.corner(12), UI.padding(Config.MenuLayout.SnackRowPad) }
		)
		snackArt(row, snack)
		UI.label({
			Position = UDim2.fromScale(0.15, 0),
			Size = UDim2.fromScale(0.5, 0.55),
			Text = snack.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			MinTextSize = Config.UIKit.MinText,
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
			MaxTextSize = Config.UIKit.MinText,
			MinTextSize = Config.UIKit.MinText,
			Parent = row,
		})
		-- The chunky primary button: the drawn ticket, then "Buy 12" (the icon and the words are one group centred on the face).
		local button = UI.chunkyButton(row, {
			role = "primary",
			icon = "ticket",
			text = ("Buy %d"):format(snack.price),
			position = UDim2.fromScale(1 - Config.MenuLayout.SnackBuyWidth, 0),
			size = UDim2.fromScale(Config.MenuLayout.SnackBuyWidth, 1),
			onClick = function()
				if State.profile.tickets < snack.price then
					return
				end
				local ok, message = Net.func("BuySnack"):InvokeServer(snack.id)
				if ok then
					toast(("Enjoy your %s!"):format(snack.name))
				elseif message then
					toast(message)
				end
			end,
		})
		button.Name = "Buy" .. snack.id
		table.insert(rows, { button = button, price = snack.price, note = note, uses = snack.uses, kind = snack.kind } :: any)
	end

	local function refresh()
		for _, r in rows do
			local affordable = State.profile.tickets >= r.price
			UI.setButtonState(r.button, if affordable then "default" else "disabled") -- 50 percent face, words and ticket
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
	local _, body = window(Config.GameNames[guide.gameType], Vector2.new(520, 620), UI.Colors.Purple)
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
	UI.chunkyButton(body, {
		role = "secondary",
		icon = "left",
		text = "Back",
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.fromScale(0, 1),
		size = UDim2.new(0.4, 0, 0, Config.UIKit.MinTap),
		onClick = function()
			Menus.openHowToPlay()
		end,
	}).Name =
		"Back"
end

-- One How to Play tile: the cabinet's own sprite on a dark plate (GameAssets, drawn icon if the sheet is missing), the game's name
-- (wraps to two lines) and its player count, on the game's identity colour. Art left of the words on a wide or short screen, over
-- the words on a phone held upright (ListSnap.howToPlay says which).
local function howToPlayTile(parent: Instance, guide: any, order: number, L: any, onTap: () -> ()): TextButton
	local H = Config.HowToPlayUI
	local identity = UI.GameColors[guide.gameType]
	local tile = UI.make("TextButton", {
		Name = guide.gameType,
		LayoutOrder = order,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = if identity then identity:Lerp(UI.Colors.Ink, 0.55) else UI.Colors.Secondary,
		Parent = parent,
	}, { UI.corner(12), UI.stroke(UI.Colors.Border, 2), UI.padding(H.Pad) })
	UI.candy(tile)
	local plate = UI.make("Frame", {
		Name = "Plate",
		AnchorPoint = if L.stacked then Vector2.new(0.5, 0) else Vector2.new(0, 0.5),
		Position = if L.stacked then UDim2.fromScale(0.5, 0) else UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(L.plate, L.plate),
		BackgroundColor3 = UI.Colors.Ink,
		Active = false,
		Parent = tile,
	}, { UI.corner(10), UI.stroke(UI.Colors.Outline, 2) })
	local size = GameAssets.spriteSize(guide.art.sheet, guide.art.sprite)
	if GameAssets.sprite(guide.art.sheet, guide.art.sprite) and size then
		local scale = L.sprite / math.max(size.X, size.Y)
		GameArt.sprite(plate, guide.art.sheet, guide.art.sprite, {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(size.X * scale), math.floor(size.Y * scale)),
		})
	else
		local icon = DrawnIcons.draw(plate, guide.icon, math.floor(L.sprite * 0.7), UI.Colors.White)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
	end
	local words = UI.make("Frame", {
		Name = "Words",
		Position = if L.stacked then UDim2.fromOffset(0, L.plate + H.PlateGap) else UDim2.fromOffset(L.plate + H.PlateGap, 0),
		Size = if L.stacked then UDim2.new(1, 0, 1, -(L.plate + H.PlateGap)) else UDim2.new(1, -(L.plate + H.PlateGap), 1, 0),
		BackgroundTransparency = 1,
		Active = false,
		Parent = tile,
	}, {
		UI.make("UIListLayout", {
			HorizontalAlignment = if L.stacked then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left,
			VerticalAlignment = if L.stacked then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, H.LineGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local align = if L.stacked then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	-- the name wraps to HowToPlayUI.NameLines lines where it must (the words column is 80 px on a 160 px tile) and is cut after that
	UI.make("TextLabel", {
		Name = "GameName",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = Config.GameNames[guide.gameType],
		TextSize = H.TextSize,
		TextColor3 = UI.Colors.White,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = align,
		Active = false,
		Parent = words,
	}, {
		UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 1.5 }),
		UI.make("UISizeConstraint", { MaxSize = Vector2.new(math.huge, H.NameLines * (H.TextSize + 2)) }),
	})
	UI.make("TextLabel", {
		Name = "Players",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = UI.BodyFont,
		Text = guide.players,
		TextSize = H.TextSize,
		TextColor3 = UI.Colors.Text,
		TextXAlignment = align,
		Active = false,
		Parent = words,
	})
	tile.Activated:Connect(onTap)
	return tile
end

function Menus.openHowToPlay()
	local screen = gui.AbsoluteSize
	local L = ListSnap.howToPlay(screen.X, screen.Y, #HowToPlay)
	local H = Config.HowToPlayUI
	local _, body = window("How to Play", L.window, UI.Colors.Purple)
	local viewport = UI.make("ScrollingFrame", {
		Name = "Guides",
		Size = UDim2.new(1, 0, 0, L.viewport),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0, -- the More games button is the sign that there is more; a swipe still scrolls
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	UI.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(L.tile.w, L.tile.h),
		CellPadding = UDim2.fromOffset(H.Gap, H.Gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = viewport,
	})
	for order, guide in HowToPlay do
		howToPlayTile(viewport, guide, order, L, function()
			openGuide(guide)
		end)
	end
	if not L.more then
		return
	end
	-- More games: scrolls one page of whole rows; at the end the same place says Back to top
	ListSettle.attach(viewport, function(offset, maxOffset)
		return ListSnap.snap(offset, L.step, maxOffset)
	end)
	local function page(offset: number)
		local maxOffset = math.max(0, viewport.AbsoluteCanvasSize.Y - viewport.AbsoluteWindowSize.Y)
		local target = ListSnap.snap(math.clamp(offset, 0, maxOffset), L.step, maxOffset)
		TweenService:Create(viewport, TweenInfo.new(Config.UIKit.ListSnap.SettleSeconds * 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CanvasPosition = Vector2.new(0, target),
		}):Play()
	end
	local function moreButton(name: string, icon: string, text: string, onClick: () -> ())
		local b = UI.chunkyButton(body, {
			role = "secondary",
			icon = icon,
			text = text,
			anchorPoint = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, L.moreY),
			size = UDim2.fromOffset(200, H.MoreHeight),
			onClick = onClick,
		})
		b.Name = name
		return b
	end
	local more = moreButton("More", "down", "More games", function()
		page(viewport.CanvasPosition.Y + L.rows * L.step)
	end)
	local top = moreButton("BackToTop", "up", "Back to top", function()
		page(0)
	end)
	local function sync()
		local maxOffset = math.max(0, viewport.AbsoluteCanvasSize.Y - viewport.AbsoluteWindowSize.Y)
		local atEnd = viewport.CanvasPosition.Y >= maxOffset - L.step * 0.5
		more.Visible = not atEnd
		top.Visible = atEnd
	end
	viewport:GetPropertyChangedSignal("CanvasPosition"):Connect(sync)
	viewport:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(sync)
	sync()
end

return Menus
