--!nonstrict
-- The HUD menus: prize wheels, Customize (Style), Shop and How to Play. Only one is
-- open at a time.

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local CloseLayout = require(Shared.CloseLayout)
local SettingsLayout = require(Shared.SettingsLayout)
local SettingsPanel = require(script.Parent.SettingsPanel)
local GameArt = require(script.Parent.GameArt)
local GameAssets = require(script.Parent.GameAssets)
local HowToPlay = require(script.Parent.HowToPlay)
local ListSettle = require(script.Parent.ListSettle)
local ListSnap = require(Shared.ListSnap)
local Perks = require(script.Parent.Perks)
local AuraRules = require(Shared.AuraRules)
local PetBook = require(Shared.PetBook)
local PetBookGems = require(script.Parent.PetBookGems)
local Sfx = require(script.Parent.Sfx)
local Snacks = require(Shared.Snacks)
local StyleMenuLayout = require(Shared.StyleMenuLayout)
local WindowLayout = require(Shared.WindowLayout)
local State = require(script.Parent.State)
local DrawnIcons = require(script.Parent.DrawnIcons)
local UI = require(script.Parent.UI)
local WheelMenu = require(script.Parent.WheelMenu)
local WheelRules = require(Shared.WheelRules)
local PityRules = require(Shared.PityRules)
local PetMilestones = require(Shared.PetMilestones)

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
local toast: (string, number?, string?) -> () = function(_message: string, _seconds: number?, _icon: string?) end

function Menus.setToast(fn: (string, number?, string?) -> ())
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
	if UI.reducedMotion() then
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
		toast("Wait for the claw to stop.")
		return
	end
	local ok, message = Net.func("SpinWheel"):InvokeServer(wheel.id)
	if not ok then
		toast(WheelMenu.messageVariants(message or "")[1]) -- the server's sentence says "wheel": the claw words replace it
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

	-- The pick meter and the price of luck (card fair-claws, a policy disclosure: the meter is an odds modifier). A ticket claw shows the
	-- meter (points, pick, Pick / Change), the luck line, and "This play: <pet> 100%." when this play fills the meter; after the odds,
	-- the rule card with the numbers from Config.Pity. The season claw adds no points: it shows the luck line only.
	local pityCopy = Config.Pity.Copy
	local meterOn = not wheel.season
	if meterOn then
		WheelMenu.meter(s, wheelHost, "card").LayoutOrder = -4
	end
	local luck = WheelRules.luckLine(wheel)
	if luck then
		UI.label({
			Name = "Luck",
			Size = UDim2.new(1, -8, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = luck,
			TextColor3 = UI.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = UI.BodyFont,
			TextScaled = false,
			TextSize = 16,
			TextWrapped = true,
			LayoutOrder = -3,
			Parent = s,
		})
	end
	local thisPlay = UI.label({
		Name = "ThisPlay",
		Size = UDim2.new(1, -8, 0, 24),
		Text = "",
		TextColor3 = UI.Colors.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		MaxTextSize = 20,
		LayoutOrder = -2,
		Visible = false,
		Parent = s,
	})
	-- Review finding 3: while this play gives the pick, the rarity odds below are for the next play: one line says so, and they dim.
	local oddsLater = UI.label({
		Name = "OddsLater",
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = pityCopy.OddsLater,
		TextColor3 = UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = UI.BodyFont,
		TextScaled = false,
		TextSize = 16,
		TextWrapped = true,
		LayoutOrder = -1,
		Visible = false,
		Parent = s,
	})
	local oddsRows: { TextLabel } = {}
	if meterOn then
		local P = Config.Pity
		local card = UI.make("Frame", {
			Name = "MeterRules",
			Size = UDim2.new(1, -8, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = UI.Colors.PanelLight,
			LayoutOrder = 50, -- after the rarity sections: the last sentence says "the odds above"
			Parent = s,
		}, { UI.corner(12), UI.stroke(UI.Colors.Violet, 2), UI.padding(8) })
		UI.make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
		local rows = pityCopy.RuleRows
		local texts = {
			rows[1],
			rows[2]:format(WheelRules.commas(P.PointsPerTicket)),
			rows[3]:format(WheelRules.commas(P.PlayPoints), WheelRules.commas(P.PlayDailyCap)),
			rows[4]:format(WheelRules.commas(P.MeterSize)),
		}
		for i, text in texts do
			UI.label({
				Name = "Rule" .. i,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = text,
				TextScaled = false,
				TextSize = 16,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = UI.BodyFont,
				LayoutOrder = i,
				Parent = card,
			})
		end
	end
	local picked = if meterOn then WheelMenu.pickedItem() else nil
	for i, r in WheelRules.prizeOdds(pool, wheel.odds) do
		if r.odds > 0 then
			local row = UI.label({
				Size = UDim2.new(1, -8, 0, 24),
				Text = ("%s · %s%% · %d %s"):format(r.rarity, tostring(r.odds), r.count, if r.count == 1 then "prize" else "prizes"),
				TextColor3 = Config.RarityColors[r.rarity],
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 20,
				LayoutOrder = i * 3,
				Parent = s,
			})
			table.insert(oddsRows, row)
			table.insert(
				oddsRows,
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
			)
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
				local mine = picked ~= nil and picked.id == item.id
				local tile = UI.itemTile(
					item,
					if mine then UI.Colors.Accent else Config.RarityColors[r.rarity],
					if owned then "Owned" elseif mine then pityCopy.YourPick else nil,
					false
				)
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
		text = "Play",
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
		local view = State.profile.pity
		local item = if meterOn then WheelMenu.pickedItem() else nil
		local fills = item ~= nil and PityRules.nextPlay(view, wheel)
		thisPlay.Visible = fills
		thisPlay.Text = if fills then pityCopy.ThisPlay:format(item.name) else ""
		oddsLater.Visible = fills
		for _, label in oddsRows do
			label.TextTransparency = if fills then Config.Pity.UI.DimOdds else 0
		end
		local need = wheel.cost - State.spinnable()
		if not available then
			spinButton.Text = "Coming soon"
		elseif need > 0 then
			spinButton.Text = ("Need %d more"):format(need) -- the drawn ticket icon sits left of the words
		else
			spinButton.Text = ("Play %d"):format(wheel.cost)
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

-- Pet Book (the old Style menu) ---------------------------------------------------------------------------------------------------
-- Card pet-book (R-0070, docs/ui/pet-book.md): every pet in the game in a grid of cards, in five sections down a rail on the left (Mine,
-- Common, Rare, Epic, Legendary), each with how many you own. An owned pet shows in colour with its name and its aura a minute; a pet
-- you have not won is a dark shape with its rarity and where it comes from. One tap on an owned pet wears it (the Equip remote toggles).
-- "N of T" is read from the Catalog. The numbers are in StyleMenuLayout and Config.PetBook, the rules in shared/PetBook, all under test.
-- 148 cards stay light: a fixed canvas, icons set only for the rows in view, cards built a batch a frame, and a profile push repaints
-- only the cards whose state changed. The book sells nothing: no Robux, no shop, no timer, no "limited".

local remembered = { section = nil } -- the section the book reopens on (this session only)

-- Pet Book goals (R-0084): the server's answer to a claim. The open book takes it first (its stub settles, the claim moment plays);
-- the "+N" toast shows either way, so a claim answered after the book closed still says what it paid.
local milestoneHandler: ((any) -> ())? = nil
Net.event("PetMilestoneResult").OnClientEvent:Connect(function(msg)
	if type(msg) ~= "table" then
		return
	end
	local handled = milestoneHandler ~= nil
	if milestoneHandler then
		milestoneHandler(msg)
	end
	if type(msg.tickets) == "number" then
		if not handled then
			Sfx.play("Collect")
		end
		toast(Config.PetBook.MilestoneToast:format(msg.tickets), Config.PetBook.ToastSeconds, "ticket")
	end
end)

local styleOpenedEvent = Instance.new("BindableEvent")
Menus.styleOpened = styleOpenedEvent.Event -- fires when the Pet Book opens: Main clears the Pets door's "!" (R-0052)

-- The dark card's face: the card's own violet, lifted so the Ink shape reads against it (3:1, tests/specs/petbook.spec).
local function slotFace(): Color3
	return UI.Colors.Border:Lerp(UI.Colors.Text, Config.PetBook.SlotLift)
end

function Menus.openCustomize()
	styleOpenedEvent:Fire()
	local screen = gui.AbsoluteSize
	local layout = StyleMenuLayout.resolve(screen.X, screen.Y)
	local compact = layout.compact
	local trim = UI.Colors.Pink
	local P = table.clone(Config.PetBook) -- the card's height and art size follow the layout (a compact card on a short screen)
	P.CardHeight, P.ArtSize = layout.cardH, layout.artSize
	local panel, body = window("Pet Book", Vector2.new(StyleMenuLayout.MaxPanel.w, StyleMenuLayout.MaxPanel.h), trim, {
		titleInset = layout.titleInset,
		bodyTop = layout.bodyTop,
	})
	if compact then
		panel.Size = UDim2.fromScale(0.96, StyleMenuLayout.CompactPanelH) -- StyleMenuLayout: the compact panel takes the whole safe area
	end
	local content = body.Parent
	local GAP = StyleMenuLayout.Gap
	local colX = layout.colX
	local alive = true
	local connections = {}

	local claimedNow: () -> { [string]: boolean } -- the goal rack's claimed flags (R-0084), set with the rack below
	local paintCounts: () -> any

	-- the title row's right group, beside the Close: the Hide aura chip, then the count pill (one row, laid out by construction)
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
	-- pets that make the aura: HUD Pets door, then this chip (2 taps). The same MogSetting switch as the Mog row; the server answers
	-- with a profile push, and the chip shows loading until then. On: a cyan icon and "Hidden". A narrow window shows the icon alone.
	local hideWide = layout.hideLabel
	local hideChip = UI.chunkyButton(headerRight, {
		role = "secondary",
		icon = "eyeOff",
		text = if hideWide then Config.Aura.HideChip.Off else nil,
		size = UDim2.fromOffset(if hideWide then Config.Aura.HideChip.Width else Config.UIKit.MinTap, Config.UIKit.MinTap),
		maxTextSize = 20,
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
	table.insert(connections, State.changed:Connect(showHidden))

	-- the count pill: a star and "12 of 58" over a thin cyan meter, 44 high like the chip and the Close. On a wide window it sits in the
	-- title row; on a narrow one (a phone held upright) it is a row of its own over the grid.
	local pillHost = headerRight
	if not layout.wideHeader then
		pillHost = UI.make("Frame", {
			Name = "CountRow",
			Position = UDim2.fromOffset(layout.countRow.x, layout.countRow.y),
			Size = UDim2.fromOffset(layout.countRow.w, layout.countRow.h),
			BackgroundTransparency = 1,
			Parent = body,
		})
	end
	local pill = UI.make("Frame", {
		Name = "Collection",
		LayoutOrder = 2,
		-- a fixed width (card 496, R-0084): an AutomaticSize pill with the scale-wide Meter inside it grew to fill the title row
		Size = if layout.wideHeader then UDim2.fromOffset(Config.PetBook.PillWidth, Config.UIKit.MinTap) else UDim2.fromScale(1, 1),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = pillHost,
	}, {
		UI.corner(999),
		UI.stroke(UI.Colors.Border, 2),
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
	})
	local pillRow = UI.make("Frame", {
		Name = "Row",
		AnchorPoint = Vector2.new(if layout.wideHeader then 0 else 0.5, 0),
		Position = UDim2.new(if layout.wideHeader then 0 else 0.5, 0, 0, 2),
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = pill,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	DrawnIcons.draw(pillRow, "star", 20, UI.Colors.Text).LayoutOrder = 1
	local pillText = UI.make("TextLabel", {
		Name = "CollectionText",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = 20,
		TextColor3 = UI.Colors.Text,
		Text = "",
		Parent = pillRow,
	})
	-- the ticket cell (R-0084): the prize at the end of the meter, there while a goal is unclaimed; lit gold while one is ready
	local ticketCell = UI.make("Frame", {
		Name = "TicketCell",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(28, 32),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = pillRow,
	})
	UI.make("Frame", {
		Name = "Divider",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(2, 20),
		BackgroundColor3 = UI.Colors.Border,
		BorderSizePixel = 0,
		Parent = ticketCell,
	})
	local ticketGlyph: Frame? = nil
	local ticketLit: boolean? = nil
	local function paintTicketCell(lit: boolean)
		if ticketLit == lit and ticketGlyph then
			return
		end
		ticketLit = lit
		if ticketGlyph then
			ticketGlyph:Destroy()
		end
		local gold = UI.Colors.Accent
		local glyph = DrawnIcons.draw(ticketCell, "ticket", 22, if lit then gold else gold:Lerp(UI.Colors.PanelLight, 0.3))
		glyph.Position = UDim2.fromOffset(6, 5)
		ticketGlyph = glyph
	end
	local meterTrack = UI.make("Frame", {
		Name = "Meter",
		Position = UDim2.new(0, 0, 1, -9),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = UI.Colors.Panel,
		BorderSizePixel = 0,
		Parent = pill,
	}, { UI.corner(2) })
	local meterFill = UI.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = UI.Colors.Cyan,
		BorderSizePixel = 0,
		Parent = meterTrack,
	}, { UI.corner(2) })
	pill.Visible = false -- no count before the first profile push

	-- the rail: five labelled section buttons, each with its owned/total
	local rail = UI.make("Frame", {
		Name = "Rail",
		Size = UDim2.fromOffset(layout.rail.w, layout.rail.h),
		BackgroundTransparency = 1,
		Parent = body,
	}, { UI.make("UIListLayout", { Padding = UDim.new(0, layout.rail.gap), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local railButtons = {}
	local sectionName: string? = nil
	local setSection

	local function railIcon(section: string, holder: Frame, px: number, selected: boolean)
		if section == "Mine" then
			DrawnIcons.draw(holder, "heart", px, if selected then UI.Colors.White else UI.Colors.Pink)
		else
			PetBookGems.draw(holder, section, px / 2, px / 2, px, Config.RarityColors[section])
		end
	end

	for order, section in PetBook.Sections do
		local r = layout.rail
		local button = UI.make("TextButton", {
			Name = "Tab_" .. section,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, r.buttonH),
			AutoButtonColor = false,
			BackgroundColor3 = UI.Colors.PanelLight,
			Text = "",
			Parent = rail,
		}, { UI.corner(12), UI.stroke(UI.Colors.Border, 2) })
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
		local iconPx = if r.stacked then 32 else 28
		local holder = UI.make(
			"Frame",
			{ Name = "Glyph", LayoutOrder = 1, Size = UDim2.fromOffset(iconPx, iconPx), BackgroundTransparency = 1, Active = false, Parent = inner }
		)
		holder:SetAttribute("IntendedOverlap", "drawn icon: the parts of one shape")
		holder:SetAttribute("IntendedScope", "inside")
		railIcon(section, holder, iconPx, false)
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
		local label = UI.make("TextLabel", {
			Name = "Label",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = section,
			TextSize = Config.UIKit.MinText,
			TextColor3 = UI.Colors.Text,
			Parent = words,
		})
		local count = UI.make("TextLabel", {
			Name = "Count",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = "",
			TextSize = Config.UIKit.MinText,
			TextColor3 = UI.Colors.Muted,
			Parent = words,
		})
		button.Activated:Connect(function()
			if sectionName ~= section then
				Sfx.play("UiTap", Config.Sound.TapVolume)
				remembered.section = section
				setSection(section, nil)
			end
		end)
		railButtons[section] = { button = button, label = label, count = count, holder = holder, iconPx = iconPx }
	end

	local function paintRail()
		for section, parts in railButtons do
			local selected = section == sectionName
			parts.button.BackgroundColor3 = if selected then trim else UI.Colors.PanelLight
			local stroke = parts.button:FindFirstChildOfClass("UIStroke")
			stroke.Color = if selected then UI.Colors.White else UI.Colors.Border
			stroke.Thickness = if selected then 3 else 2
			parts.button:SetAttribute("Selected", selected)
			parts.label.TextColor3 = if selected then UI.Colors.Ink else UI.Colors.Text -- Ink on the lit pink (white on it is 2.3:1)
			parts.count.TextColor3 = if selected then UI.Colors.Ink else UI.Colors.Muted
			if section == "Mine" then
				parts.holder:ClearAllChildren()
				railIcon(section, parts.holder, parts.iconPx, selected)
			end
		end
	end

	-- the grid: a fixed canvas (PetBook.canvasHeight), so the scroll bar never jumps while cards build
	local items = UI.make("ScrollingFrame", {
		Name = "Items",
		Position = UDim2.fromOffset(colX, layout.grid.y),
		Size = UDim2.new(0, layout.grid.w, 1, -layout.grid.y), -- the goal rack (layout.rack) takes the rest of the column
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = StyleMenuLayout.ScrollBar,
		ScrollBarImageColor3 = UI.Colors.Muted, -- a visible bar says the grid scrolls (a card can sit under the bottom edge)
		ScrollBarImageTransparency = 0.2,
		VerticalScrollBarInset = Enum.ScrollBarInset.Always,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		CanvasSize = UDim2.new(),
		Parent = body,
	}, {
		UI.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(layout.cellW, layout.cardH),
			CellPadding = UDim2.fromOffset(P.Gap, P.Gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	items:SetAttribute("IconsSet", 0)
	-- A soft fade over the bottom edge while the grid has more below (a phone hides its scroll bar): the cut card reads as "scroll".
	local fade = UI.make("Frame", {
		Name = "ScrollFade",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, colX, 1, 0),
		Size = UDim2.fromOffset(layout.grid.w - StyleMenuLayout.ScrollBar, P.FadeHeight),
		BackgroundColor3 = UI.Colors.Panel,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 4,
		Parent = body,
	}, { UI.make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.1) }) })
	local function paintFade()
		fade.Visible = items.CanvasPosition.Y < items.AbsoluteCanvasSize.Y - items.AbsoluteWindowSize.Y - 2
	end
	items:GetPropertyChangedSignal("CanvasPosition"):Connect(paintFade)
	items:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(paintFade)
	items:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(paintFade)
	local columns = layout.columns

	local cards = {} -- [id] = card record of the section on show
	local cardList = {} -- by entry index
	local entries = {}
	local buildToken = 0
	local emptyBlock: any = nil
	local slot = slotFace()
	local reduced = UI.reducedMotion

	local function viewHeight(): number
		return if items.AbsoluteWindowSize.Y > 0 then items.AbsoluteWindowSize.Y else layout.grid.h
	end
	local function worn(): string?
		return (State.profile.equipped or {}).Pet
	end
	local function ownedMap(): { [string]: boolean }
		return State.profile.inventory or {}
	end

	-- The rare tag: where a dark pet comes from, for a moment after a tap on its card (one tilted tag for the whole book).
	local tag: any = nil
	local tagText: any = nil
	local tagToken = 0
	local function showTag(card)
		local word = PetBook.sourceWord(PetBook.sourceOf(card.item))
		if PetBook.sourceOf(card.item) == "unknown" or word == nil then
			return -- the "?" mark is the answer
		end
		if tag == nil then
			tagText = UI.make("TextLabel", {
				Name = "Word",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Font = UI.Font,
				TextSize = Config.UIKit.MinText,
				TextColor3 = UI.Colors.Ink,
				TextWrapped = true,
				Text = "",
			})
			tag = UI.make("Frame", {
				Name = "SourceTag",
				AnchorPoint = Vector2.new(0.5, 0.5),
				AutomaticSize = Enum.AutomaticSize.Y,
				Rotation = -4,
				ZIndex = 5,
				Parent = body,
			}, {
				UI.corner(8),
				UI.stroke(UI.Colors.Ink, 2),
				UI.make(
					"UIPadding",
					{ PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }
				),
				tagText,
			})
			tag:SetAttribute("IntendedOverlap", "source tag over card")
		end
		tagText.Text = word
		tagText.ZIndex = 6
		tag.BackgroundColor3 = Config.RarityColors[card.item.rarity]
		local at = card.button.AbsolutePosition - body.AbsolutePosition
		tag.Size = UDim2.fromOffset(card.button.AbsoluteSize.X - 8, 0)
		tag.Position = UDim2.fromOffset(at.X + card.button.AbsoluteSize.X / 2, at.Y + 78)
		tag.Visible = true
		tagToken += 1
		local mine = tagToken
		task.delay(P.TagSeconds, function()
			if tagToken == mine and tag and tag.Parent then
				tag.Visible = false
			end
		end)
	end

	local function setArt(card)
		local art = card.art
		if art and art.Parent then
			art.Image = card.item.icon or ""
		end
	end

	local function paint(card)
		local button = card.button
		for _, child in button:GetChildren() do
			child:Destroy()
		end
		card.sig = nil
		local item = card.item
		local rarityColor = Config.RarityColors[item.rarity]
		local owned = ownedMap()[card.id] == true
		local isWorn = owned and worn() == card.id
		local isNew = owned and State.newPets[card.id] == true
		local pending = card.pending == true
		card.owned = owned
		button.BackgroundColor3 = if owned then UI.Colors.PanelLight else slot
		button.BackgroundTransparency = if pending then P.DimPending else 0
		UI.corner(12).Parent = button
		local rim = if isWorn then UI.Colors.Cyan elseif isNew then UI.Colors.White else rarityColor
		card.ring = UI.stroke(rim, if isWorn or isNew then 3 else 2)
		card.ring.Parent = button

		-- the picture: the rarity placeholder shows until the icon has loaded, never a blank box
		local art = UI.make("ImageLabel", {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 4),
			Size = UDim2.fromOffset(P.ArtSize, P.ArtSize),
			BackgroundColor3 = rarityColor,
			BackgroundTransparency = 0.7,
			Image = if card.iconSet then (item.icon or "") else "",
			ImageColor3 = if owned then UI.Colors.White else UI.Colors.Ink,
			ScaleType = Enum.ScaleType.Fit,
			Active = false,
			Parent = button,
		}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		card.art = art
		art:GetPropertyChangedSignal("IsLoaded"):Connect(function()
			if art.IsLoaded then
				art.BackgroundTransparency = 1
			end
		end)
		-- the tier's shape on the art's top-left corner
		PetBookGems.draw(button, item.rarity, 14, 14, P.GemSize, rarityColor)

		if owned then
			UI.make("TextLabel", {
				Name = "Name",
				Position = UDim2.fromOffset(P.NamePad, 4 + P.ArtSize),
				Size = UDim2.new(1, -2 * P.NamePad, 0, P.NameHeight),
				BackgroundTransparency = 1,
				Font = UI.Font,
				Text = item.name,
				TextSize = Config.UIKit.MinText,
				TextColor3 = UI.Colors.Text,
				TextWrapped = true,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextYAlignment = Enum.TextYAlignment.Center,
				Active = false,
				Parent = button,
			})
			local rateText = if pending then "..." else PetBook.rateText(AuraRules.petRate(item.rarity))
			local lit = if isNew then UI.Colors.White elseif isWorn then UI.Colors.Cyan else UI.Colors.Muted
			local textW = TextService:GetTextSize(rateText, Config.UIKit.MinText, UI.Font, Vector2.new(200, P.RateHeight)).X
			local rowY = 4 + P.ArtSize + P.NameHeight
			UI.make("TextLabel", {
				Name = "Rate",
				AnchorPoint = Vector2.new(0, 0),
				Position = UDim2.fromOffset(layout.cellW / 2 - (textW + 14) / 2 + 14, rowY),
				Size = UDim2.fromOffset(textW + 2, P.RateHeight),
				BackgroundTransparency = 1,
				Font = UI.Font,
				Text = rateText,
				TextSize = Config.UIKit.MinText,
				TextColor3 = lit,
				Active = false,
				Parent = button,
			})
			-- the flame mark: lit cyan on the worn pet only; a small rounded diamond (one Frame and its corner)
			UI.make("Frame", {
				Name = "Flame",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(layout.cellW / 2 - (textW + 14) / 2 + 5, rowY + P.RateHeight / 2),
				Size = UDim2.fromOffset(9, 9),
				Rotation = 45,
				BackgroundColor3 = lit,
				BorderSizePixel = 0,
				Active = false,
				Parent = button,
			}, { UI.make("UICorner", { CornerRadius = UDim.new(0.3, 0) }) })
		else
			-- the source mark: one picture of where the pet comes from, centred in the 52 px under the shape
			local key = PetBook.sourceOf(item)
			local markColor = if key == "wheels" then UI.Colors.Pink elseif key == "starter" then UI.Colors.Accent else UI.Colors.Panel
			local mark = UI.make("Frame", {
				Name = "Source",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 4 + P.ArtSize + math.floor((P.CardHeight - 8 - P.ArtSize - P.SourceMarkSize) / 2)),
				Size = UDim2.fromOffset(P.SourceMarkSize, P.SourceMarkSize),
				BackgroundColor3 = markColor,
				Active = false,
				Parent = button,
			}, { UI.corner(999), UI.stroke(UI.Colors.Ink, 2) })
			if key == "wheels" then
				UI.make("UIGradient", { -- spokes: a wheel's slices in one gradient
					Rotation = 45,
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, UI.Colors.Pink),
						ColorSequenceKeypoint.new(0.25, UI.Colors.Pink),
						ColorSequenceKeypoint.new(0.26, UI.Colors.White),
						ColorSequenceKeypoint.new(0.5, UI.Colors.White),
						ColorSequenceKeypoint.new(0.51, UI.Colors.Pink),
						ColorSequenceKeypoint.new(0.75, UI.Colors.Pink),
						ColorSequenceKeypoint.new(0.76, UI.Colors.White),
						ColorSequenceKeypoint.new(1, UI.Colors.White),
					}),
					Parent = mark,
				})
			elseif key == "unknown" then
				UI.make("TextLabel", {
					Name = "Mark",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Font = UI.Font,
					Text = P.SourceWords.unknown,
					TextSize = Config.UIKit.MinText,
					TextColor3 = UI.Colors.Text,
					Active = false,
					Parent = mark,
				})
			end
		end
		card.sig = card.owned and (if isWorn then "w" else "o") or "d"
		card.sig ..= (if pending then "p" else "") .. (if isNew then "n" else "")
		card.button:SetAttribute("State", card.sig)
	end

	-- the answer to a tap on a card
	local function press(card, down: boolean)
		local scale = card.button:FindFirstChildOfClass("UIScale")
		if down then
			if scale == nil then
				scale = UI.make("UIScale", { Parent = card.button })
			end
			if reduced() then
				return
			end
			TweenService:Create(scale, TweenInfo.new(Config.UIKit.PopDownSeconds), { Scale = Config.UIKit.PopScale }):Play()
		elseif scale then
			scale:Destroy()
		end
	end

	local function knock(card)
		if reduced() then
			return
		end
		local button = card.button
		task.spawn(function()
			local step = P.ShakeSeconds / 3
			for _, angle in { -2, 2, 0 } do
				local tween = TweenService:Create(button, TweenInfo.new(step, Enum.EasingStyle.Quad), { Rotation = angle })
				tween:Play()
				tween.Completed:Wait()
				if not button.Parent then
					return
				end
			end
		end)
	end

	local function onTap(card)
		local owned = ownedMap()[card.id] == true
		local action = PetBook.tapAction(owned, owned and worn() == card.id, card.pending == true)
		if action == "equip" or action == "unequip" then
			Sfx.play("UiTap", Config.Sound.TapVolume)
			card.pending = true
			card.pendingAt = os.clock()
			paint(card)
			Net.event("Equip"):FireServer(card.id)
			local stamp = card.pendingAt
			task.delay(P.EquipTimeout, function()
				if alive and card.pending and card.pendingAt == stamp and card.button.Parent then
					card.pending = false -- a dropped tap: the card shows its old state again
					paint(card)
				end
			end)
		elseif action == "none" then
			Sfx.play("WallBounce", P.NoVolume)
			knock(card)
			showTag(card)
		end
	end

	local function makeCard(index: number)
		local entry = entries[index]
		local card = { id = entry.item.id, item = entry.item, index = index, iconSet = false }
		local button = UI.make("TextButton", {
			Name = "Card_" .. entry.item.id,
			LayoutOrder = index,
			AutoButtonColor = false,
			Text = "",
			Parent = items,
		})
		card.button = button
		paint(card)
		button.MouseButton1Down:Connect(function()
			press(card, true)
		end)
		button.MouseButton1Up:Connect(function()
			press(card, false)
		end)
		button.MouseLeave:Connect(function()
			press(card, false)
		end)
		button.Activated:Connect(function()
			onTap(card)
		end)
		cards[card.id] = card
		cardList[index] = card
		return card
	end

	-- Icons are set only for the rows in view and the rows next to them (PetBook.visibleRange), checked when the grid scrolls.
	local function loadIcons()
		local first, last = PetBook.visibleRange(#entries, columns, items.CanvasPosition.Y, viewHeight())
		local count = 0
		for i = first, last do
			local card = cardList[i]
			if card and not card.iconSet then
				card.iconSet = true
				setArt(card)
			end
		end
		for _, card in cardList do
			if card.iconSet then
				count += 1
			end
		end
		items:SetAttribute("IconsSet", count)
	end

	-- "21-30 of 52" while the grid moves, gone 0.9 s after it stops
	local rangeChip = UI.make("Frame", {
		Name = "RangeChip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromOffset(colX + layout.grid.w - StyleMenuLayout.ScrollBar - GAP, layout.grid.y + layout.grid.h - GAP),
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = UI.Colors.Ink,
		Visible = false,
		ZIndex = 4,
		Parent = body,
	}, {
		UI.corner(999),
		UI.stroke(UI.Colors.Border, 2),
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
	rangeChip:SetAttribute("IntendedOverlap", "range chip over grid")
	local rangeText = UI.make("TextLabel", {
		Name = "Range",
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = Config.UIKit.MinText,
		TextColor3 = UI.Colors.Text,
		ZIndex = 5,
		Text = "",
		Parent = rangeChip,
	})
	local rangeToken = 0
	local viewOnly = { CardHeight = P.CardHeight, Gap = P.Gap, Overscan = 0 }
	table.insert(
		connections,
		items:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			loadIcons()
			if #entries > columns * 2 then
				local first, last = PetBook.visibleRange(#entries, columns, items.CanvasPosition.Y, viewHeight(), viewOnly)
				rangeText.Text = ("%d-%d of %d"):format(first, last, #entries)
				rangeChip.Visible = true
				rangeToken += 1
				local mine = rangeToken
				task.delay(0.9, function()
					if rangeToken == mine and rangeChip.Parent then
						rangeChip.Visible = false
					end
				end)
			end
		end)
	)

	local function clearGrid()
		buildToken += 1
		for _, child in items:GetChildren() do
			if not child:IsA("UIGridLayout") then
				child:Destroy()
			end
		end
		table.clear(cards)
		table.clear(cardList)
		if emptyBlock then
			emptyBlock:Destroy()
			emptyBlock = nil
		end
		if tag then
			tag.Visible = false
		end
		rangeChip.Visible = false
	end

	-- A section before the first profile push: placeholder slots and no counts
	local function placeholders()
		items.CanvasSize = UDim2.fromOffset(0, PetBook.canvasHeight(columns * 3, columns))
		for i = 1, columns * 3 do
			UI.make("Frame", { Name = "Placeholder", LayoutOrder = i, BackgroundColor3 = UI.Colors.PanelLight, Parent = items }, {
				UI.corner(12),
				UI.stroke(UI.Colors.Border, 2),
				UI.make("Frame", {
					Name = "Disc",
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 14),
					Size = UDim2.fromOffset(48, 48),
					BackgroundColor3 = UI.Colors.Border,
					BackgroundTransparency = 0.5,
					BorderSizePixel = 0,
				}, { UI.corner(999) }),
			})
		end
	end

	-- An empty Mine: one line and one button, to the wheel menu and never the shop
	local function showEmpty(copy: { line: string, button: string })
		items.CanvasSize = UDim2.new()
		local block = UI.make("Frame", {
			Name = "Empty",
			Position = UDim2.fromOffset(colX, layout.grid.y),
			Size = UDim2.fromOffset(layout.grid.w, layout.grid.h),
			BackgroundTransparency = 1,
			Parent = body,
		}, {
			UI.make("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 16),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		UI.make(
			"Frame",
			{ Name = "Paw", LayoutOrder = 1, Size = UDim2.fromOffset(64, 64), BackgroundColor3 = UI.Colors.Ink, BorderSizePixel = 0, Parent = block },
			{ UI.corner(999) }
		)
		UI.make("TextLabel", {
			Name = "Line",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = copy.line,
			TextSize = 20,
			TextColor3 = UI.Colors.Text,
			Parent = block,
		})
		UI.chunkyButton(block, {
			role = "primary",
			text = copy.button,
			size = UDim2.fromOffset(124, Config.UIKit.MinTap),
			maxTextSize = 20,
			onClick = function()
				Menus.openWheels()
			end,
		}).LayoutOrder =
			3
		emptyBlock = block
	end

	-- The goal rack (card pet-book-milestones, R-0084; docs/ui/pet-book-milestones.md): four ticket stubs in layout.rack, one a goal of
	-- Config.PetBook.Milestones. A stub is "done" (a tick sticker), "ready" (coral, Claim), "next" (cyan rim, "7/10") or "later" (a dark
	-- slot). Only a ready stub (its Claim button on a tablet) is a target. The client sends the goal id only; the server counts the pets
	-- and pays (PetMilestoneService). The four stubs stay in every state, so the layout never jumps.
	local W = Config.PetBook.MilestoneWords
	local rackRect = layout.rack
	local tall = rackRect.kind == "row" -- a tablet: the stub is a card, with a Claim button inside
	local localClaimed = {} -- goals the server said are paid, before the push that carries the flag
	local pending = {} -- [id] = token while a claim waits for its answer
	local tags = {} -- [id] = { text, token } while a refusal tag shows
	local stubs = {} -- [id] = { button, face, scale, rect }
	local pendingToken = 0

	function claimedNow(): { [string]: boolean }
		local out = {}
		local saved = State.profile.petBookClaimed
		if type(saved) == "table" then
			for id, flag in saved do
				out[id] = flag
			end
		end
		for id in localClaimed do
			out[id] = true
		end
		return out
	end

	local rack = UI.make("Frame", {
		Name = "GoalRack",
		Position = UDim2.fromOffset(rackRect.x, rackRect.y),
		Size = UDim2.fromOffset(rackRect.w, rackRect.h),
		BackgroundTransparency = 1,
		Parent = body,
	})
	local gold = UI.Colors.Accent
	local dimGold = gold:Lerp(UI.Colors.PanelLight, 0.3) -- the reward of a goal that is not ready (5.5:1 on Trim)

	local function label(parent: Instance, name: string, text: string, size: number, color: Color3, props: any?): TextLabel
		local l = UI.make("TextLabel", {
			Name = name,
			Size = UDim2.fromOffset(0, size + 4),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = text,
			TextSize = size,
			TextColor3 = color,
			Active = false,
			Parent = parent,
		})
		for k, v in props or {} do
			(l :: any)[k] = v
		end
		return l
	end

	-- one horizontal row: a ticket and the reward number
	local function rewardRow(parent: Instance, order: number, goal: any, color: Color3, ticketColor: Color3, px: number): Frame
		local row = UI.make("Frame", {
			Name = "Reward",
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, px + 4),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Active = false,
			Parent = parent,
		}, {
			UI.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		DrawnIcons.draw(row, "ticket", if tall then 22 else 18, ticketColor).LayoutOrder = 1
		label(row, "Amount", tostring(goal.tickets), 20, color).LayoutOrder = 2
		return row
	end

	-- the medallion: the goal's pet count on an Ink disc, or the tick sticker once claimed
	local function medallion(parent: Instance, goal: any, status: string, px: number): Frame
		local disc = UI.make("Frame", {
			Name = "Medallion",
			Size = UDim2.fromOffset(px, px),
			BackgroundColor3 = UI.Colors.Ink,
			Active = false,
			Parent = parent,
		}, { UI.corner(999), UI.stroke(if status == "next" then UI.Colors.Cyan else UI.Colors.Border, 2) })
		if status == "done" then
			local tick = DrawnIcons.draw(disc, "tick", px - 8, UI.Colors.Good, { outline = UI.Colors.Ink })
			tick.AnchorPoint = Vector2.new(0.5, 0.5)
			tick.Position = UDim2.fromScale(0.5, 0.5)
		else
			label(disc, "Pets", tostring(goal.pets), 16, if status == "later" then UI.Colors.Muted else UI.Colors.Text, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
			})
		end
		return disc
	end

	local claimGoal -- set below

	-- Builds the face of one stub for its state. Rebuilt only when the state changes (a signature), so idle frames do nothing.
	local function paintStub(goal: any, status: string, owned: number)
		local s = stubs[goal.id]
		local isPending = pending[goal.id] ~= nil
		local refusal = tags[goal.id]
		local sig = status
			.. (if isPending then "p" else "")
			.. (if refusal then "t" .. refusal.text else "")
			.. (if status == "next" then tostring(owned) else "")
		if s.sig == sig then
			return
		end
		s.sig = sig
		local button = s.button
		if s.face then
			s.face:Destroy()
		end
		local readyFace = status == "ready" and not tall
		button.BackgroundColor3 = if readyFace then UI.Colors.Primary elseif status == "later" then UI.Colors.Panel else UI.Colors.PanelLight
		button.BackgroundTransparency = if isPending and readyFace then Config.PetBook.PendingTransparency else 0
		local stroke = button:FindFirstChildOfClass("UIStroke")
		stroke.Color = if readyFace
			then UI.Colors.Ink
			elseif status == "next" then UI.Colors.Cyan
			elseif status == "done" then UI.Colors.Good
			else UI.Colors.Border
		stroke.Thickness = if readyFace then 3 else 2
		button:SetAttribute("Status", status)
		button.Selectable = status == "ready" and not tall
		local face = UI.make("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, Parent = button })
		s.face = face
		local inkOn = readyFace -- words and the ticket in Ink on the coral face
		local amountColor = if inkOn then UI.Colors.Ink elseif status == "ready" or status == "next" then gold else dimGold
		if tall then
			-- a tablet: medallion 44, reward row 24, a 44 zone (Claim, or the progress), centred as one block
			local block = UI.make("Frame", {
				Name = "Block",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(button.Size.X.Offset, 44 + 4 + 24 + 4 + 44),
				BackgroundTransparency = 1,
				Active = false,
				Parent = face,
			}, {
				UI.make("UIListLayout", {
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 4),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})
			medallion(block, goal, status, 44).LayoutOrder = 1
			rewardRow(block, 2, goal, amountColor, amountColor, 20)
			local zone = UI.make("Frame", { Name = "Zone", LayoutOrder = 3, Size = UDim2.fromOffset(92, 44), BackgroundTransparency = 1, Parent = block })
			if status == "ready" then
				local claim = UI.chunkyButton(zone, { role = "primary", text = W.claim, size = UDim2.fromOffset(92, 44), maxTextSize = 20 })
				claim.Name = "Claim"
				if isPending then
					UI.setButtonState(claim, "loading")
				end
				claim.Activated:Connect(function()
					claimGoal(goal, claim)
				end)
			elseif status == "next" then
				label(zone, "Progress", ("%d/%d"):format(owned, goal.pets), 16, UI.Colors.Text, {
					Size = UDim2.fromScale(1, 1),
					AutomaticSize = Enum.AutomaticSize.None,
				})
			end
		else
			-- a phone: medallion 32 on the left, then one or two lines centred in the stub
			local m = medallion(face, goal, status, 32)
			m.AnchorPoint = Vector2.new(0, 0.5)
			m.Position = UDim2.new(0, 8, 0.5, 0)
			local col = UI.make("Frame", {
				Name = "Lines",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 44, 0.5, 0),
				Size = UDim2.new(1, -50, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Active = false,
				Parent = face,
			}, {
				UI.make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			rewardRow(col, 1, goal, amountColor, amountColor, 20)
			if status == "ready" then
				if isPending then
					local spinner = UI.icon("spinner", 20)
					spinner.LayoutOrder = 2
					UI.tintIcon(spinner, UI.Colors.Ink)
					spinner.Parent = col
				else
					label(col, "Claim", W.claim, 20, UI.Colors.Ink).LayoutOrder = 2
				end
			elseif status == "next" then
				label(col, "Progress", ("%d/%d"):format(owned, goal.pets), 16, UI.Colors.Text).LayoutOrder = 2
			end
		end
		if refusal then
			local t = UI.make("Frame", {
				Name = "RefusedTag",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(0, 28),
				AutomaticSize = Enum.AutomaticSize.X,
				Rotation = Config.PetBook.TagTilt,
				BackgroundColor3 = UI.Colors.Text,
				Active = false,
				ZIndex = 3,
				Parent = face,
			}, { UI.corner(8), UI.stroke(UI.Colors.Ink, 2), UI.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
			t:SetAttribute("IntendedOverlap", "refusal tag over stub")
			label(t, "Reason", refusal.text, 16, UI.Colors.Ink, { ZIndex = 3, Size = UDim2.fromOffset(0, 28) })
		end
	end

	-- loading (no profile push yet): grey stubs, no numbers, no tap
	local function paintLoading()
		for _, s in stubs do
			if s.sig ~= "loading" then
				s.sig = "loading"
				if s.face then
					s.face:Destroy()
					s.face = nil
				end
				s.button.BackgroundColor3 = UI.Colors.PanelLight
				s.button.BackgroundTransparency = 0
				s.button.Selectable = false
				s.button:SetAttribute("Status", "loading")
				local stroke = s.button:FindFirstChildOfClass("UIStroke")
				stroke.Color, stroke.Thickness = UI.Colors.Border, 2
			end
		end
	end

	local function paintRack()
		if not State.loaded then
			paintLoading()
			return
		end
		local owned = PetMilestones.owned(Catalog.Items, ownedMap())
		for _, entry in PetMilestones.state(owned, claimedNow()) do
			paintStub(entry, entry.status, owned)
		end
	end

	local function showRefusal(id: string, text: string)
		pendingToken += 1
		local mine = pendingToken
		tags[id] = { text = text, token = mine }
		task.delay(Config.PetBook.RefusedSeconds, function()
			if tags[id] and tags[id].token == mine then
				tags[id] = nil
				if alive then
					paintRack()
				end
			end
		end)
	end

	-- the press: a squash and the pending look at once, then the claim; a missing answer settles after ClaimTimeout
	function claimGoal(goal: any, _target: GuiObject?)
		if pending[goal.id] or not State.loaded then
			return
		end
		local owned = PetMilestones.owned(Catalog.Items, ownedMap())
		local entry = nil
		for _, e in PetMilestones.state(owned, claimedNow()) do
			if e.id == goal.id then
				entry = e
			end
		end
		if not entry or entry.status ~= "ready" then
			return
		end
		Sfx.play("BrickPop")
		local s = stubs[goal.id]
		if not UI.reducedMotion() then
			s.scale.Scale = 0.94
			TweenService:Create(s.scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		pendingToken += 1
		local mine = pendingToken
		pending[goal.id] = mine
		tags[goal.id] = nil
		paintRack()
		Net.event("PetMilestoneClaim"):FireServer(goal.id)
		task.delay(Config.PetBook.ClaimTimeout, function()
			if pending[goal.id] == mine then
				pending[goal.id] = nil
				if alive then
					showRefusal(goal.id, W.refusedBusy)
					paintRack()
				end
			end
		end)
	end

	-- the claim moment: the medallion stamps into the tick, three tickets fly to the HUD ticket corner (the toast "+N" is Menus')
	local function celebrate(id: string)
		Sfx.play("Collect")
		local s = stubs[id]
		if not alive or not s or UI.reducedMotion() then
			return
		end
		local face = s.face
		local m = face and face:FindFirstChild("Medallion", true)
		if m then
			local stamp = UI.make("UIScale", { Scale = 1.4, Parent = m })
			TweenService:Create(stamp, TweenInfo.new(Config.PetBook.StampSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		local from = s.button.AbsolutePosition + s.button.AbsoluteSize / 2
		local target = Config.PetBook.FlightTarget
		local px = Config.PetBook.FlightSize
		for i = 1, Config.PetBook.FlightCount do
			task.delay((i - 1) * Config.PetBook.FlightStagger, function()
				if not alive then
					return -- the book closed: no ticket flies over the world
				end
				local flier = UI.make("Frame", {
					Name = "ClaimTicket",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(from.X, from.Y),
					Size = UDim2.fromOffset(px, px),
					BackgroundTransparency = 1,
					Active = false,
					ZIndex = 50,
					Parent = gui,
				})
				flier:SetAttribute("IntendedOverlap", "claim tickets in flight")
				DrawnIcons.draw(flier, "ticket", px, gold)
				local tween = TweenService:Create(
					flier,
					TweenInfo.new(Config.PetBook.FlightSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.fromOffset(target.x, target.y) }
				)
				tween.Completed:Connect(function()
					flier:Destroy()
				end)
				tween:Play()
			end)
		end
	end

	for i, goal in PetMilestones.list() do
		local r = rackRect.stubs[i]
		local button = UI.make("TextButton", {
			Name = "Goal_" .. goal.id,
			Position = UDim2.fromOffset(r.x - rackRect.x, r.y - rackRect.y),
			Size = UDim2.fromOffset(r.w, r.h),
			AutoButtonColor = false,
			BackgroundColor3 = UI.Colors.PanelLight,
			Text = "",
			Selectable = false,
			Parent = rack,
		}, { UI.corner(12), UI.stroke(UI.Colors.Border, 2) })
		local scale = UI.make("UIScale", { Scale = 1, Parent = button })
		-- the ticket silhouette: two notches in the panel colour on the side edges
		for side = 0, 1 do
			local notch = UI.make("Frame", {
				Name = "Notch",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(side, 0.5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = UI.Colors.Panel,
				BorderSizePixel = 0,
				Active = false,
				ZIndex = 2,
				Parent = button,
			}, { UI.corner(999) })
			notch:SetAttribute("IntendedOverlap", "ticket notch on stub edge")
		end
		if not tall then
			button.Activated:Connect(function()
				if button:GetAttribute("Status") == "ready" then
					claimGoal(goal, button)
				end
			end)
		end
		stubs[goal.id] = { button = button, scale = scale, rect = r }
	end

	local myHandler -- this book's handler: a closing book clears only its own (a new book may already have set its handler)
	function myHandler(msg: any)
		local id = msg.id
		if type(id) ~= "string" or stubs[id] == nil then
			return
		end
		pending[id] = nil
		if type(msg.tickets) == "number" then
			localClaimed[id] = true
			paintRack()
			paintCounts()
			celebrate(id)
		elseif msg.refused == "claimed" then
			localClaimed[id] = true -- already paid: just the tick, no tag
		elseif msg.refused ~= nil then
			showRefusal(id, if msg.refused == "short" then W.refusedFew else W.refusedBusy)
			Sfx.play("WallBounce", Config.PetBook.NoVolume) -- the book's soft knock, not a harsh buzz (as a dark card)
		end
		paintRack()
		paintCounts()
	end
	milestoneHandler = myHandler

	-- Fills the counts: the pill, the meter and the rail.
	function paintCounts()
		local counts = PetBook.counts(Catalog.Items, ownedMap())
		if not State.loaded then
			pill.Visible = false
			for _, parts in railButtons do
				parts.count.Text = ""
			end
			return counts
		end
		pill.Visible = true
		pillText.Text = PetBook.headerText(counts.owned, counts.total)
		-- R-0084: the meter fills toward the next goal (full while one is ready), and to owned / total only after the last claim
		local meter = PetMilestones.meter(counts.owned, claimedNow(), counts.total)
		meterFill.Size = UDim2.fromScale(meter.fill, 1)
		ticketCell.Visible = meter.ticket
		if meter.ticket then
			paintTicketCell(PetMilestones.anyReady(counts.owned, claimedNow()))
		end
		railButtons.Mine.count.Text = tostring(counts.mine)
		for _, rarity in Config.Rarities do
			railButtons[rarity].count.Text = ("%d/%d"):format(counts.rarity[rarity].owned, counts.rarity[rarity].total)
		end
		return counts
	end

	function setSection(name: string, focusId: string?)
		sectionName = name
		paintRail()
		clearGrid()
		local token = buildToken
		if not State.loaded then
			placeholders()
			return
		end
		local inventory = ownedMap()
		entries = PetBook.entries(Catalog.Items, inventory, name, worn())
		local copy = PetBook.emptyCopy(name, #entries)
		if copy then
			showEmpty(copy)
			return
		end
		local canvas = PetBook.canvasHeight(#entries, columns)
		items.CanvasSize = UDim2.fromOffset(0, canvas)
		local viewH = viewHeight()
		local y = 0
		if focusId then
			for i, entry in entries do
				if entry.item.id == focusId then
					local row = math.ceil(i / columns)
					y = math.clamp((row - 1) * (P.CardHeight + P.Gap) - math.floor((viewH - P.CardHeight) / 2), 0, math.max(0, canvas - viewH))
				end
			end
		end
		items.CanvasPosition = Vector2.new(0, y)
		-- the rows in view first, then the rest, a batch a frame
		local first, last = PetBook.visibleRange(#entries, columns, y, viewH)
		local order = {}
		for i = first, last do
			table.insert(order, i)
		end
		for i = 1, #entries do
			if i < first or i > last then
				table.insert(order, i)
			end
		end
		task.spawn(function()
			for built, index in order do
				makeCard(index)
				if built % P.BuildBatch == 0 then
					loadIcons()
					RunService.Heartbeat:Wait()
					if token ~= buildToken or not alive then
						return
					end
				end
			end
			loadIcons()
		end)
	end

	-- A profile push: the counts move, and only the cards whose state changed are painted again (never the whole book).
	local shownLoaded = State.loaded
	local function onProfile()
		if not alive then
			return
		end
		paintCounts()
		paintRack()
		if State.loaded ~= shownLoaded then
			shownLoaded = State.loaded
			setSection(PetBook.clean(remembered.section, PetBook.counts(Catalog.Items, ownedMap()).owned), nil)
			return
		end
		if not State.loaded or sectionName == nil then
			return
		end
		local inventory = ownedMap()
		if sectionName == "Mine" then
			local want = PetBook.entries(Catalog.Items, inventory, "Mine", worn())
			local same = #want == #cardList
			if same then
				for _, entry in want do
					if cards[entry.item.id] == nil then
						same = false
						break
					end
				end
			end
			if not same then
				setSection("Mine", nil)
				return
			end
		end
		for _, card in cardList do
			local was = card.sig
			local wasPending = card.pending == true
			local owned = inventory[card.id] == true
			local isWorn = owned and worn() == card.id
			local isNew = owned and State.newPets[card.id] == true
			local sig = card.sig
			local want = (if owned then (if isWorn then "w" else "o") else "d") .. (if isNew then "n" else "")
			if (sig or ""):gsub("p", "") ~= want then
				card.pending = false
				paint(card)
				if wasPending and owned and was ~= card.sig then
					-- the push confirms the change: Equip for a pet put on, UiBack for one taken off (R-0080)
					if isWorn then
						Sfx.play("Equip", Config.Sound.EquipVolume)
					else
						Sfx.play("UiBack", Config.Sound.CloseVolume)
					end
				end
			end
		end
	end
	table.insert(connections, State.changed:Connect(onProfile))

	-- Open: on the section kept this session, or on the section of a pet won this session, scrolled to it and lit until the book closes.
	local counts = paintCounts()
	paintRack()
	local focusId: string? = nil
	local startSection = PetBook.clean(remembered.section, counts.owned)
	if State.loaded then
		local won = {}
		for id in State.newPets do
			table.insert(won, id)
		end
		table.sort(won)
		local item = won[1] and Catalog.get(won[1])
		if item and PetBook.isListed(item) then
			startSection = item.rarity
			focusId = item.id
			Sfx.play("Collect")
		end
	end
	setSection(startSection, focusId)
	-- A gamepad player starts on the chosen section.
	if UserInputService.GamepadEnabled and UserInputService:GetLastInputType().Name:find("Gamepad") then
		local chosen = railButtons[startSection]
		if chosen then
			GuiService.SelectedObject = chosen.button
		end
	end
	panel.Destroying:Connect(function()
		alive = false
		buildToken += 1
		if milestoneHandler == myHandler then
			milestoneHandler = nil
		end
		State.clearNewPets() -- the highlight goes when the book closes
		for _, conn in connections do
			conn:Disconnect()
		end
	end)
end

-- Shop -------------------------------------------------------------------------

local SHOP_ORDER = { "TicketsSmall", "TicketsMedium" }
local SHOP_FOOTER = "Spend tickets on prize claws. You can earn everything by playing." -- 11 words (ticket ui-art-and-content: under 12)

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

-- The settings panel (R-0083; client/SettingsPanel, shared/SettingsLayout): one window of the family, in this gui, so Modal handles it.
function Menus.openSettings()
	local screen = gui.AbsoluteSize
	local rows = SettingsLayout.rows(Config.Settings.ShowMusic)
	local L = SettingsLayout.compute(screen.X, screen.Y, #rows)
	local panel, body = window("Settings", L.cap, UI.Colors.Purple)
	popIn(panel)
	SettingsPanel.build(body, L, rows, function()
		if open == panel then
			Menus.close()
		end
	end)
end

function Menus.openHowToPlay()
	local screen = gui.AbsoluteSize
	local L = ListSnap.howToPlay(screen.X, screen.Y, #HowToPlay)
	local H = Config.HowToPlayUI
	local panel, body = window("How to Play", L.window, UI.Colors.Purple, { rightReserve = Config.SettingsUI.EntryW + CloseLayout.Gap })
	-- Settings (R-0083): a labelled button in the title row, 8 px left of the X; it opens the settings panel (2 taps from the HUD)
	UI.chunkyButton(panel:FindFirstChild("Content"), {
		role = "secondary",
		icon = "gear",
		text = "Settings",
		anchorPoint = Vector2.new(1, 0),
		position = UDim2.new(1, -CloseLayout.reserve(0), 0, 0),
		size = UDim2.fromOffset(Config.SettingsUI.EntryW, Config.UIKit.MinTap),
		maxTextSize = 20,
		onClick = function()
			Menus.openSettings()
		end,
	}).Name =
		"Settings"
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
