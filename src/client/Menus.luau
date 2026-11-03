--!nonstrict
-- The HUD menus: prize wheels, Customize, Emotes, Shop and How to Play. Only one is
-- open at a time.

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

local function window(title: string, maxSize: Vector2, trim: Color3?): (Frame, Frame, TextLabel)
	-- A new window replaces the open one even while a wheel is turning (a door pressed mid-spin must not stack two panels); the
	-- spin notices its window is gone and stops (WheelMenu), the prize is already in the inventory.
	if open then
		open:Destroy()
		open = nil
		busySpinning = false
	end
	-- The window's top row (docs/ui/references: the title is an object): a tilted tab in the window's own colour with the name in
	-- big outlined type, and a red round Close at the other end; the body sits under them.
	local color = trim or UI.Colors.Chrome
	local panel, content = UI.cabinetPanel(gui, title, maxSize, { trim = color })
	open = panel
	local tab = UI.make("Frame", {
		Name = "TitleTab",
		Position = UDim2.fromOffset(2, 4),
		Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.White,
		Rotation = -2,
		Parent = content,
	}, {
		UI.corner(12),
		UI.stroke(UI.Colors.Outline, 3),
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(UI.Colors.White, 0.2), color:Lerp(UI.Colors.Ink, 0.25)) }),
	})
	local heading = UI.make("TextLabel", {
		Name = "Title",
		Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = title,
		TextSize = 26,
		TextColor3 = UI.Colors.White,
		Parent = tab,
	}, { UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 3 }) })
	UI.arcadeButton(content, {
		name = "Close",
		icon = "close",
		size = Config.UIKit.MinTap,
		role = "danger",
		position = UDim2.new(1, -Config.UIKit.MinTap, 0, 0),
		onClick = function()
			Menus.close()
		end,
	})
	local body =
		UI.make("Frame", { Name = "Body", Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, Parent = content })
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
	-- A quiet Back button at the left of the title row.
	title.Position = UDim2.fromOffset(84, 0)
	title.Size = UDim2.new(1, -134, 0, 36)
	UI.button({
		Name = "Back",
		Size = UDim2.fromOffset(80, 36),
		Text = "‹ Back",
		BackgroundColor3 = UI.Colors.Secondary,
		TextColor3 = UI.Colors.White,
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
	WheelMenu.showSpin(wheelHost, result)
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
	local panel, body = window("Customize", Vector2.new(620, 640), UI.Colors.Pink)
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
			BackgroundColor3 = if active then accent else UI.Colors.Secondary,
			Text = text,
			TextSize = Config.UIKit.MinText,
			TextColor3 = if active then UI.Colors.OnAccent else UI.Colors.White,
			Font = UI.BodyFont,
			Parent = bar,
		}, {
			UI.corner(10),
			UI.stroke(accent, 2),
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		})
		UI.candy(button)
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
			end
		end
		if not any then
			-- a short screen (a phone held sideways) has about 130 px under the filter chips: the words and the button fill it
			local emptyHeight = if gui.AbsoluteSize.Y < Config.UIKit.CompactHeight then 130 else 200
			local filtered = kindFilter ~= nil or rarityFilter ~= nil or perkOnly
			if filtered then
				emptyState(s, "Nothing matches these filters.", "All", function()
					kindFilter, rarityFilter, perkOnly = nil, nil, false
					render()
				end, emptyHeight)
			else
				emptyState(s, "Nothing yet. Win cosmetics on the prize wheels.", "Spin", function()
					Menus.openWheels()
				end, emptyHeight)
			end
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

-- Ticket packs. Both buy buttons use the secondary role, so neither pack is
-- pushed. The game never opens this by itself: only the ticket counter does.
function Menus.openShop()
	local panel, body = window("Shop", Vector2.new(520, 600), UI.Colors.Primary)
	local list = UI.make("Frame", { Size = UDim2.new(1, 0, 1, -76), BackgroundTransparency = 1, Parent = body })
	UI.make("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	UI.label({
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 60),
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
			local row = UI.make("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = UI.Colors.White, LayoutOrder = order, Parent = list }, {
				UI.corner(14),
				UI.stroke(UI.Colors.Outline, 3),
				UI.padding(8),
				UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Colors.PanelLight:Lerp(UI.Colors.Secondary, 0.35), UI.Colors.PanelLight) }),
			})
			-- the art: a fan of white tickets, one more for the bigger pack
			local fan = if order >= 2 then 3 else 2
			local art =
				UI.make("Frame", { Name = "Art", Size = UDim2.fromOffset(64, 48), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Parent = row })
			for i = 1, fan do
				local ticket = UI.icon("ticket", 30)
				ticket.AnchorPoint = Vector2.new(0.5, 0.5)
				ticket.Position = UDim2.new(0.5, (i - (fan + 1) / 2) * 14, 0.5, 0)
				ticket.Rotation = (i - (fan + 1) / 2) * 16
				if ticket:IsA("ImageLabel") then
					ticket.ImageColor3 = UI.Colors.White
				else
					ticket.TextColor3 = UI.Colors.White
				end
				ticket.ZIndex = i + 1
				ticket.Parent = art
			end
			local name = UI.label({
				Position = UDim2.fromOffset(72, 0),
				Size = UDim2.new(0.6, -72, 0.55, 0),
				Text = product.name,
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 24,
				MinTextSize = Config.UIKit.MinText,
				Parent = row,
			})
			UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 2, Parent = name })
			UI.label({
				Position = UDim2.new(0, 72, 0.55, 0),
				Size = UDim2.new(0.6, -72, 0.45, 0),
				Text = ("+%s tickets"):format(UI.formatNumber(product.tickets or 0)),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = UI.Colors.Text,
				Font = UI.BodyFont,
				MaxTextSize = 18,
				MinTextSize = Config.UIKit.MinText,
				Parent = row,
			})
			local label = if not product.enabled then "Coming soon" elseif product.price then ("R$ %d"):format(product.price) else "Buy"
			local b = UI.button({
				Name = "Buy" .. key,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.new(0.34, 0, 1, 0),
				Text = label,
				BackgroundColor3 = UI.Colors.Secondary,
				TextColor3 = UI.Colors.White,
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
	local panel, body = window("Snack Bar", Vector2.new(560, 600), UI.PlaceColors.Snack)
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
			r.button.BackgroundColor3 = if affordable then UI.Colors.Primary else UI.Colors.PanelLight
			r.button.TextColor3 = if affordable then UI.Colors.OnPrimary else UI.Colors.Muted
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
	UI.button({
		Name = "Back",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0.4, 0, 0, 40),
		Text = "← Back",
		BackgroundColor3 = UI.Colors.Secondary,
		TextColor3 = UI.Colors.White,
		Parent = body,
	}, function()
		Menus.openHowToPlay()
	end)
end

function Menus.openHowToPlay()
	local _, body = window("How to Play", Vector2.new(520, 560), UI.Colors.Purple)
	local s = scroller(body, UDim2.new(0.5, -8, 0, 84))
	for order, guide in HowToPlay do
		local b = UI.button({
			Name = guide.gameType,
			LayoutOrder = order,
			Text = Config.GameNames[guide.gameType] .. "\n" .. guide.where,
			BackgroundColor3 = if UI.GameColors[guide.gameType] then UI.GameColors[guide.gameType]:Lerp(UI.Colors.Ink, 0.55) else UI.Colors.Secondary,
			TextColor3 = UI.Colors.White,
			Font = UI.BodyFont,
			MaxTextSize = 18,
			Parent = s,
		}, function()
			openGuide(guide)
		end)
		UI.stroke(UI.Colors.Border, 2).Parent = b
		UI.make(
			"UIPadding",
			{ PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = b }
		)
	end
end

return Menus
