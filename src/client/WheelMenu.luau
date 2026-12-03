--!nonstrict
-- The prize wheel menus (card wheel-engaging, docs/ui/wheel-engaging.md): the wheels list (four cabinets, the
-- season wheel last and shut until it opens, docs/ui/season-wheel-cabinet.md; each an odds pie with its prizes and chances), the spin (the wheel's face is its odds, pegs tick past a pointer, the
-- stop is computed to sit inside the rolled rarity's arc) and the reveal. Menus owns the window; this module
-- builds what goes in it through a small `host`:
--   host.gui         the Menus ScreenGui (its AbsoluteSize is the safe area)
--   host.register(panel)   makes `panel` the one open window (closes another)
--   host.close()           closes the open window
--   host.setBusy(bool) / host.isBusy()   the wheel is turning: the window cannot be closed
--   host.openWheels()      back to the list
--   host.openPrizes(wheel) the policy screen (Prizes & odds)
-- It also draws the pick meter (card fair-claws): WheelMenu.meter, the picker (WheelMenu.openPicker) and each claw's luck line.
-- Sizes come from the pure WheelLayout (checked by tests/specs/wheellayout.spec.luau); this file only places
-- them with list layouts, so siblings cannot overlap. Free offsets are used inside one art object only: the
-- wheel (pie, pegs, chips, pointer, hub), a chip's pips, the goal bar's fill and the reveal burst.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local ClawReveal = require(Shared.ClawReveal)
local WheelLayout = require(Shared.WheelLayout)
local WheelRules = require(Shared.WheelRules)
local PityRules = require(Shared.PityRules)
local WindowLayout = require(Shared.WindowLayout)
local ClawArt = require(script.Parent.ClawArt)
local GameFx = require(script.Parent.GameFx)
local Haptics = require(script.Parent.Haptics)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Perks = require(script.Parent.Perks)
local PrizeShimmer = require(script.Parent.PrizeShimmerDriver)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local WheelMenu = {}

local RARITIES = Config.Rarities
local PIPS = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
local KIND_WORD = { Pet = "Pets", Hat = "Hats", Back = "Backs", Animation = "Moves", Emote = "Emotes" }
local KIND_ICON = { Pet = "paw", Hat = "hat", Back = "wings", Animation = "footprints", Emote = "emote" }
local TIER_TRIM = { basic = UI.Colors.Cyan, epic = UI.Colors.Purple, super = UI.Colors.Accent, season = UI.Colors.Season } -- the cabinet edge and the rim: blue, purple, gold (the mockup's tiers), magenta for the season
local TIER_OF = { Basic = "basic", Epic = "epic", SuperEpic = "super", [Config.Season.id] = "season" }

-- The spin's tunables (Config.WheelSpin: wind-up, spin seconds, pegs, quiet and edge degrees, burst sizes, ...).
local function spin(): { [string]: any }
	return Config.WheelSpin
end

-- The Menus gui draws by absolute ZIndex (ZIndexBehavior Global), so a raised object's own parts must be raised with it.
local function raise(root: GuiObject, z: number)
	root.ZIndex = z
	for _, d in root:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z
		end
	end
end

local function round(n: number): number
	return math.floor(n + 0.5)
end

-- Icons drawn in code ---------------------------------------------------------------------
-- A back arrow and a list, built from rounded bars in the button's own colour (client/DrawnIcons), so a button carries a real
-- icon and not a text character (some glyphs do not render in the game's fonts). `size` is the icon's square.
local drawIcon = DrawnIcons.draw

-- Gives a chunky button a drawn icon beside its label: the two sit together, centred in the button, 8 px apart. The button's
-- padding keeps the label clear of the icon's side; the icon follows the label's width (TextBounds) as the button resizes.
local function withIcon(button: TextButton, kind: string, color: Color3, size: number)
	local pad = button:FindFirstChildOfClass("UIPadding")
	local padLeft = size + 8 + 8
	if pad then
		pad.PaddingLeft = UDim.new(0, padLeft)
		UI.fitFace(button) -- the lit face and gloss were placed for the old padding: centre them again (V2)
	end
	local icon = drawIcon(button, kind, size, color)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.ZIndex = button.ZIndex + 1
	local function place()
		if not icon.Parent then
			return
		end
		-- the label is centred in what the padding leaves; children are measured from the padded origin as well
		local right = if pad then pad.PaddingRight.Offset else 0
		local textCentre = (button.AbsoluteSize.X - padLeft - right) / 2 -- from the padded origin
		local x = textCentre - button.TextBounds.X / 2 - 8 - size
		icon.Position = UDim2.new(0, math.max(x, -padLeft + 6), 0.5, 0)
	end
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	button:GetPropertyChangedSignal("TextBounds"):Connect(place)
	task.defer(place)
end

-- Layout -------------------------------------------------------------------------------

local function layoutOf(host: any, view: string, opts: any?)
	local safe = host.gui.AbsoluteSize
	return WheelLayout.compute({ w = safe.X, h = safe.Y }, view, opts)
end

local function rectNamed(layout: any, name: string): any
	for _, r in layout.rects do
		if r.name == name then
			return r
		end
	end
	return { w = 0, h = 0, x = 0, y = 0 }
end

local function list(parent: Instance, props: { [string]: any }): UIListLayout
	local layout = UI.make("UIListLayout", {
		FillDirection = props.fill or Enum.FillDirection.Vertical,
		HorizontalAlignment = props.h or Enum.HorizontalAlignment.Left,
		VerticalAlignment = props.v or Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, props.gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
	if props.flex then
		layout.HorizontalFlex = props.flex
	end
	return layout
end

local function frame(parent: Instance, name: string, size: UDim2, extra: { [string]: any }?): Frame
	local props: { [string]: any } = { Name = name, Size = size, BackgroundTransparency = 1, Parent = parent }
	local more: { [string]: any } = extra or {}
	for k, v in more do
		props[k] = v
	end
	local made = UI.make("Frame", props)
	made:SetAttribute("LayoutRegion", name) -- the audit names regions by this (card wheel-engaging, A12)
	return made
end

-- Featured prizes ------------------------------------------------------------------------

-- One real prize per rarity to show on a cabinet, from that wheel's own pool: the four pedestals in the Prize Hall (one
-- server-set attribute) when they belong to it, else the first pet with an icon of each rarity.
local function featuredItems(poolId: string?): { [string]: any }
	local out = {}
	local attr = ReplicatedStorage:GetAttribute("WheelShowcase")
	if type(attr) == "string" then
		for id in attr:gmatch("[^,]+") do
			local item = Catalog.get(id)
			if item and item.season == poolId and not out[item.rarity] then
				out[item.rarity] = item
			end
		end
	end
	local pool = Catalog.pool(poolId)
	for _, rarity in RARITIES do
		if not out[rarity] then
			local items = table.clone(pool[rarity] or {})
			table.sort(items, function(a, b)
				if (a.kind == "Pet") ~= (b.kind == "Pet") then
					return a.kind == "Pet"
				end
				if (a.icon ~= nil) ~= (b.icon ~= nil) then
					return a.icon ~= nil
				end
				return a.id < b.id
			end)
			out[rarity] = items[1]
		end
	end
	return out
end

-- A prize in a neutral disc with a rarity ring: the item's icon, or its kind's glyph while the icon loads or if it
-- never does (and for items without one).
local function itemDisc(parent: Instance, item: any?, rarity: string, size: number, ring: number): Frame
	local disc = UI.make("Frame", {
		Name = "Disc",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UI.Colors.Ink,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(Config.RarityColors[rarity], ring) })
	local glyph = UI.icon(if item then KIND_ICON[item.kind] or "gift" else "gift", round(size * 0.6))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	if item and item.icon then
		local image = UI.make("ImageLabel", {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.82, 0.82),
			BackgroundTransparency = 1,
			Image = item.icon,
			ImageTransparency = 1,
			Parent = disc,
		})
		task.spawn(function()
			ContentProvider:PreloadAsync({ image }, function(_, status)
				if image.Parent and status == Enum.AssetFetchStatus.Success then
					glyph.Visible = false
					if UI.reducedMotion() then
						image.ImageTransparency = 0
					else
						TweenService:Create(image, TweenInfo.new(0.15), { ImageTransparency = 0 }):Play()
					end
				end
			end)
		end)
	end
	return disc
end

-- One to four small pips under a chip: the rarity as a count, so colour is never the only signal.
local function pips(parent: Instance, rarity: string, center: UDim2, anchor: Vector2?)
	local count = PIPS[rarity]
	local holder = UI.make("Frame", {
		Name = "Pips",
		AnchorPoint = anchor or Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(count * 5 + (count - 1), 6),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = parent,
	})
	holder:SetAttribute("IntendedOverlap", "pips badge on the chip corner")
	list(holder, { fill = Enum.FillDirection.Horizontal, gap = 1, h = Enum.HorizontalAlignment.Center, v = Enum.VerticalAlignment.Center })
	for i = 1, count do
		UI.make("Frame", {
			Name = "Pip" .. i,
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = Config.RarityColors[rarity],
			BorderSizePixel = 0,
			LayoutOrder = i,
			ZIndex = 3,
			Parent = holder,
		}, { UI.corner(999) })
	end
end

-- A chip's art: the prize disc centred in the chip with its pips on the lower edge (`pipsY`). `shimmer` hands the disc to the
-- shimmer driver.
local function chipArt(
	chip: GuiObject,
	item: any?,
	rarity: string,
	S: any,
	ring: number,
	pipsY: number,
	shimmer: boolean?,
	shimmerIndex: number?,
	shimmerTiles: number?
)
	local disc = itemDisc(chip, item, rarity, S.disc, ring)
	disc.Position = UDim2.fromOffset((S.chipW - S.disc) / 2, 0)
	if shimmer and item then
		PrizeShimmer.add(disc, rarity, shimmerIndex, shimmerTiles) -- the tile's place and the tile count spread the phases (PrizeShimmer.phaseOf)
	end
	pips(chip, rarity, UDim2.new(0.5, 0, 0, pipsY))
end

-- A prize as a picture, not a tap: the phone held sideways (R-0056). Its pips end at the disc's lower edge.
local function pictureChip(parent: Instance, item: any?, rarity: string, S: any, shimmer: boolean?): Frame
	local chip = UI.make("Frame", {
		Name = "Chip" .. rarity,
		Size = UDim2.fromOffset(S.chipW, S.disc),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	chipArt(chip, item, rarity, S, 2, S.disc - WheelLayout.PipsSize.h / 2, shimmer)
	return chip
end

-- A featured prize with its chance, one tap to the policy screen.
-- `shimmer` hands the disc to the shimmer driver (card wheel-prize-shimmer): a real prize on a wheel that can be spun.
local function prizeChip(
	parent: Instance,
	item: any?,
	rarity: string,
	percent: string?,
	S: any,
	onClick: (() -> ())?,
	shimmer: boolean?,
	shimmerIndex: number?,
	shimmerTiles: number?
): TextButton
	local button = UI.make("TextButton", {
		Name = "Chip" .. rarity,
		Size = UDim2.fromOffset(S.chipW, S.disc + 4 + (if percent then S.pct else 0)),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = parent,
	})
	button:SetAttribute("Label", (if item then item.name else rarity) .. (if percent then " " .. percent else ""))
	chipArt(button, item, rarity, S, 3, S.disc - 1, shimmer, shimmerIndex, shimmerTiles)
	if percent then
		UI.label({
			Name = "Pct",
			Position = UDim2.fromOffset(0, S.disc + 4),
			Size = UDim2.fromOffset(S.chipW, S.pct),
			Text = percent,
			Font = UI.BodyFont,
			MaxTextSize = S.pct,
			MinTextSize = Config.UIKit.MinText,
			Parent = button,
		})
	end
	if onClick then
		button.Activated:Connect(function()
			Sfx.play("BrickPop", 0.25)
			onClick()
		end)
	end
	return button
end

-- The list's claw cabinet (R-0074, slice B): the tier's claw art in a square the old pie took, so the layout keeps its numbers. The cabinet
-- is 0.78 of the square wide and as high, centred. Returns the square.
local function listCabinet(parent: Instance, size: number, tier: string, shut: boolean?): Frame
	local holder = UI.make("Frame", { Name = "ClawArt", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	local w = math.floor(size * 0.78)
	local cab = ClawArt.cabinet(holder, w, size, tier, shut)
	cab.AnchorPoint = Vector2.new(0.5, 0)
	cab.Position = UDim2.new(0.5, 0, 0, 0)
	return holder
end

-- A shut cabinet's art: a round veil dims a pie or a prize disc.
local function veil(parent: Instance, size: number, square: boolean?)
	local cover = UI.make("Frame", {
		Name = "Veil",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = if square then UDim2.fromScale(1, 1) else UDim2.fromOffset(size, size),
		BackgroundColor3 = UI.Colors.Ink,
		BackgroundTransparency = WheelLayout.Shut.veil,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 8,
		Parent = parent,
	}, { UI.corner(if square then 10 else 999) })
	cover:SetAttribute("IntendedOverlap", "veil dims a shut cabinet's art (coming soon)")
end

-- The lock badge on a shut wheel's top-right corner.
local function lockBadge(pie: Frame)
	local size = WheelLayout.Shut.lock
	local badge = UI.make("Frame", {
		Name = "Lock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 9,
		Parent = pie,
	}, { UI.corner(999), UI.stroke(UI.Colors.Text, 2) })
	badge:SetAttribute("IntendedOverlap", "lock badge on the cabinet corner")
	local icon = DrawnIcons.draw(badge, "lock", round(size * 0.7), UI.Colors.Text, { accent = UI.Colors.Panel })
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	raise(icon, 9)
end

-- The whole pie opens the prize list, shut or open, as the Odds button does.
local function pieTap(pie: Frame, name: string, onClick: () -> ())
	local tap = UI.make("TextButton", {
		Name = "PieTap",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 10,
		Parent = pie,
	})
	tap:SetAttribute("Label", name .. " prizes")
	tap.Activated:Connect(function()
		Sfx.play("BrickPop", 0.25)
		onClick()
	end)
end

-- The title tab --------------------------------------------------------------------------------

-- A short message in the title tab (errors, notices), for a few seconds; nothing is laid over the panel.
-- The server's refusals are sentences ("Only tickets you earn by playing can be spun here..."); the tab has room for
-- a few words, so each becomes fixed words, from a longer form to a shorter one, and `WheelLayout.fitMessage` takes the longest
-- that fits the tab beside the stub and the plus.
local function messageVariants(text: string): { string }
	local lower = text:lower()
	if lower:find("need") or lower:find("only tickets") then
		return { "Need more tickets", "Need tickets", "No tickets", "Tickets" }
	elseif lower:find("finish your game") then
		return { "Finish your game", "Busy playing", "Busy" }
	elseif lower:find("already") or lower:find("wait") then
		return { "Wait for the claw", "Claw is busy", "Wait" }
	elseif lower:find("paused") or lower:find("down") then
		return { "Claws are paused", "Paused" }
	elseif lower:find("soon") then
		return { "Coming soon", "Soon" }
	end
	return { "Can't play now", "Busy" }
end

-- The claw words for a server refusal, longest first (Menus toasts the first).
WheelMenu.messageVariants = messageVariants

local function plateMessage(parts: any, text: string)
	local title = parts.title
	if not title then
		return
	end
	local variants = messageVariants(text)
	text = WheelLayout.fitMessage(variants, WheelLayout.tabMax(if parts.content then parts.content.AbsoluteSize.X else 0, parts.rightReserve or 0))
	local token = (parts.messageToken or 0) + 1
	parts.messageToken = token
	parts.titleText = parts.titleText or title.Text
	title.Text = text
	task.delay(spin().MessageSeconds, function()
		if parts.messageToken == token and title.Parent then
			title.Text = parts.titleText
		end
	end)
end

local function openPanel(host: any, title: string, opts: any)
	local showStub = opts.tickets ~= false
	local showPlus = showStub and opts.plus == true and host.shopAllowed()
	local reserve = WheelLayout.rightReserve(showStub, showPlus)
	local stubReserve = reserve
	if opts.meterW then
		-- The pick meter's capsule sits left of the stub and the Plus, HeaderGap from each side (the title tab shrinks first).
		reserve += opts.meterW + Config.Pity.UI.HeaderGap + (Config.Pity.UI.HeaderGap - WindowLayout.ClusterGap)
	end
	-- the one window (UI.window, card dc8431): the tilted title tab in the wheel's pink, the red Close, the ticket stub and the plus
	-- beside it, the body WindowLayout.BodyTop under the top
	local safe = host.gui.AbsoluteSize
	local maxW, maxH = WheelLayout.panelMax({ w = safe.X, h = safe.Y })
	if opts.size then -- the spin and the reveal: as big as their content (WheelLayout.spinPanel, R-0061)
		maxW, maxH = opts.size.X, opts.size.Y
	end
	local panel, body, heading = UI.window(host.gui, title, Vector2.new(maxW, maxH), {
		color = UI.PlaceColors.Wheel,
		rightReserve = reserve,
		onClose = function()
			if not host.isBusy() then
				host.close()
			end
		end,
	})
	local content = body.Parent
	local parts: { [string]: any } = { title = heading, rightReserve = reserve, content = content }
	for _, child in content:GetChildren() do
		if child:GetAttribute("CloseButton") then
			parts.close = child -- the wheel turning disables it (UI.setArcadeEnabled)
		end
	end
	local rightEdge = WheelLayout.CloseSize + WheelLayout.Gap
	if showStub then
		local st = WheelLayout.StubSize
		parts.stub = UI.ticketStub(content, {
			size = "title",
			value = State.spinnable(),
			name = "TicketStub",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.new(1, -rightEdge, 0, (WheelLayout.CloseSize - st.h) / 2),
		})
		rightEdge += st.w + WheelLayout.Gap
		if showPlus then
			-- a "+" beside the balance that buys more: the way to the Robux ticket shop
			parts.plus = UI.arcadeButton(content, {
				name = "Plus",
				icon = "plus",
				size = WheelLayout.Tap,
				role = "primary",
				anchorPoint = Vector2.new(1, 0),
				position = UDim2.new(1, -rightEdge, 0, 0),
				onClick = function()
					host.openShop()
				end,
			})
		end
	end
	if opts.meterW then
		local capsule = WheelMenu.meter(content, host, "capsule", opts.meterW)
		capsule.AnchorPoint = Vector2.new(1, 0)
		capsule.Position =
			UDim2.new(1, -(WheelLayout.CloseSize + stubReserve + Config.Pity.UI.HeaderGap), 0, (WheelLayout.CloseSize - Config.Pity.UI.CapsuleH) / 2)
		parts.meter = capsule
	end
	host.register(panel)
	PrizeShimmer.pause(false) -- a spin pauses it after this; every panel starts live
	panel.Destroying:Once(function()
		PrizeShimmer.dropWithin(panel) -- only this panel's tiles: the next panel may already have added its own
	end)
	if not UI.reducedMotion() then
		local scale = UI.make("UIScale", { Scale = 0.96, Parent = panel })
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	if parts.stub and opts.live ~= false then
		-- The stub follows the tickets that can be spun, as the cabinets' bars do.
		local conn = State.changed:Connect(function()
			parts.stub.set(State.spinnable())
		end)
		panel.Destroying:Connect(function()
			conn:Disconnect()
		end)
	end
	return panel, body, heading, parts
end

-- The wheels list ------------------------------------------------------------------------------

-- A tap that cannot spin: the sound and a small bump.
local function denied(target: GuiObject)
	Sfx.play("Denied", 0.3)
	if not UI.reducedMotion() then
		local scale = UI.make("UIScale", { Scale = 1, Parent = target })
		TweenService:Create(scale, TweenInfo.new(0.075, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Scale = 1.04 }):Play()
		task.delay(0.2, function()
			scale:Destroy()
		end)
	end
end

local function goalBar(parent: Instance, need: number, ratio: number, slotW: number, size: UDim2): Frame
	local bar = UI.make("TextButton", {
		Name = "Goal",
		Size = size,
		BackgroundColor3 = UI.Colors.PanelLight,
		Text = "",
		AutoButtonColor = false,
		Parent = parent,
	}, { UI.corner(Config.UIKit.ButtonRadius), UI.stroke(UI.Colors.Outline, 2) })
	local fill = UI.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(math.clamp(ratio, 0.04, 1), 1),
		BackgroundColor3 = UI.Colors.Accent,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Parent = bar,
	}, { UI.corner(Config.UIKit.ButtonRadius) })
	fill:SetAttribute("IntendedOverlap", "goal bar fill under its label")
	local row = frame(bar, "Label", UDim2.fromScale(1, 1), { ZIndex = 2 })
	list(row, { fill = Enum.FillDirection.Horizontal, gap = 6, h = Enum.HorizontalAlignment.Center, v = Enum.VerticalAlignment.Center })
	local ticket = UI.icon("ticket", WheelLayout.Goal.icon)
	ticket.LayoutOrder = 1
	ticket.ZIndex = 2
	ticket.Parent = row
	-- a box as wide as the text needs, not an automatic one that the slot can squeeze under the text (LB2, run 2 finding 3)
	local textSize, textWidth, text = WheelLayout.goalLabel(slotW, ("%s more"):format(UI.formatNumber(need)))
	UI.label({
		Name = "More",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(textWidth, WheelLayout.Goal.h),
		Text = text,
		MaxTextSize = textSize,
		MinTextSize = Config.UIKit.MinText,
		TextScaled = false,
		TextSize = textSize,
		ZIndex = 2,
		Parent = row,
	})
	return bar
end

-- The pick meter (card fair-claws, docs/ui/fair-claws.md) ----------------------------------------------------------------------------
-- A player picks a Legendary pet; claw plays and finished games fill one meter (shared/PityRules, Config.Pity); the play that fills
-- it gives the pick. The meter shows the pick as a picture, a bar with "points / size" and a Pick / Change button. It is a capsule
-- in the window header (phone held sideways), a block above the claws (phone held upright, tablet) or a card on top of the Prizes &
-- odds list. Nothing here sells anything: no Plus, no Robux, no countdown, no loss word; the word "pity" never shows.

-- The meter as the last Profile push sent it, or nil when it is paused (before the first push, or a temporary profile).
local function pityView(): any?
	local paused = game:GetService("Players").LocalPlayer:GetAttribute(Config.Pity.PausedAttribute) == true
	return PityRules.shownView(State.loaded, State.profile.pity, paused)
end

-- The picked pet (an item) or nil.
local function pickedItem(view: any?): any?
	if view and type(view.target) == "string" and view.target ~= "" then
		return Catalog.get(view.target)
	end
	return nil
end
WheelMenu.pickedItem = function(): any?
	return pickedItem(pityView())
end

-- The meter's words for the state line (block and card only; the capsule shows the picture alone).
local function meterLine(view: any?, item: any?, choices: number): string
	local copy = Config.Pity.Copy
	if not view then
		return copy.Paused
	end
	if item then
		return item.name
	end
	if choices == 0 then
		return copy.AllFound
	end
	if view.points >= Config.Pity.MeterSize then
		return copy.FullLine
	end
	return copy.PickLine
end

-- Builds the meter into `parent`. kind: "capsule" (w wide, Config.Pity.UI.CapsuleH high), "block" (full width), "blockWide" (the
-- tablet's block, higher and with a larger button) or "card" (the odds list). Keeps itself up to date from State until it is destroyed. Returns the frame.
function WheelMenu.meter(parent: Instance, host: any, kind: string, w: number?): Frame
	local U = Config.Pity.UI
	local copy = Config.Pity.Copy
	local capsule = kind == "capsule"
	local wide = kind == "blockWide"
	local height = if capsule then U.CapsuleH elseif wide then U.BlockHWide elseif kind == "block" then U.BlockH else U.CardMeterH
	local disc = if capsule then U.Disc else 52
	local buttonW = if wide then U.ButtonWWide else U.ButtonW
	local root = UI.make("Frame", {
		Name = "PickMeter",
		Size = if capsule then UDim2.fromOffset(w or U.CapsuleW, height) else UDim2.new(1, if kind == "card" then -8 else 0, 0, height),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = parent,
	}, {
		UI.corner(if capsule then 999 else 12),
		UI.stroke(UI.Colors.Violet, 3),
		UI.make("UIPadding", {
			PaddingLeft = UDim.new(0, if capsule then 4 else 8),
			PaddingRight = UDim.new(0, 0),
			PaddingTop = UDim.new(0, if capsule then 0 else U.MeterPadY),
			PaddingBottom = UDim.new(0, if capsule then 0 else U.MeterPadY),
		}),
	})
	root:SetAttribute("LayoutRegion", "PickMeter")
	list(root, { fill = Enum.FillDirection.Horizontal, gap = 8, v = Enum.VerticalAlignment.Center })

	local discSlot = frame(root, "Pick", UDim2.fromOffset(disc, disc), { LayoutOrder = 1 })
	local buttonH = if capsule then U.CapsuleH elseif wide then U.ButtonHWide else Config.UIKit.MinTap
	local middle = frame(root, "Middle", UDim2.new(1, -(disc + buttonW + 16 + (if capsule then 4 else 8)), 1, 0), { LayoutOrder = 2 })
	list(middle, { gap = 4, v = Enum.VerticalAlignment.Center })
	local line: TextLabel? = nil
	if not capsule then
		line = UI.label({
			Name = "Line",
			Size = UDim2.new(1, 0, 0, U.LineH),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			MaxTextSize = 16,
			LayoutOrder = 1,
			Parent = middle,
		})
	end
	local track = UI.make("Frame", {
		Name = "Bar",
		Size = UDim2.new(1, 0, 0, U.BarH),
		BackgroundColor3 = UI.Colors.Ink,
		LayoutOrder = 2,
		ClipsDescendants = true,
		Parent = middle,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2) })
	local fill = UI.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = UI.Colors.Violet,
		BorderSizePixel = 0,
		Parent = track,
	}, { UI.corner(999) })
	local number = UI.label({
		Name = "Number",
		Size = UDim2.fromScale(1, 1),
		Text = "",
		MaxTextSize = 16,
		ZIndex = 3,
		Parent = track,
	})
	number:SetAttribute("IntendedOverlap", "meter number over fill")
	UI.make("UIStroke", { Color = UI.Colors.Outline, Thickness = 2, Parent = number })
	local button = UI.chunkyButton(root, {
		role = "secondary",
		text = copy.Pick,
		size = UDim2.fromOffset(buttonW, buttonH),
		maxTextSize = 20,
		onClick = function()
			Sfx.play("BrickPop", 0.5)
			WheelMenu.openPicker(host)
		end,
	})
	button.Name = "PickButton"
	button.LayoutOrder = 3

	local shownTarget, shownPoints = nil, nil
	local function refresh()
		if not root.Parent then
			return
		end
		local view = pityView()
		local item = pickedItem(view)
		local choices = if State.loaded then #PityRules.choices(State.profile.inventory) else 1
		local target = if item then item.id else ""
		if target ~= shownTarget then
			shownTarget = target
			for _, child in discSlot:GetChildren() do
				child:Destroy()
			end
			if item then
				local d = itemDisc(discSlot, item, "Legendary", disc, 3)
				local rim = d:FindFirstChildOfClass("UIStroke")
				if rim then
					rim.Color = UI.Colors.Accent
				end
			else
				-- No pick: an empty disc with a paw (a star when every Legendary is found).
				local empty = UI.make("Frame", {
					Name = "Disc",
					Size = UDim2.fromOffset(disc, disc),
					BackgroundColor3 = UI.Colors.Ink,
					Parent = discSlot,
				}, { UI.corner(999), UI.stroke(UI.Colors.Muted, 2) })
				local glyph = UI.icon(if choices == 0 then "star" else "paw", round(disc * 0.6))
				glyph.AnchorPoint = Vector2.new(0.5, 0.5)
				glyph.Position = UDim2.fromScale(0.5, 0.5)
				glyph.Parent = empty
			end
		end
		local size = Config.Pity.MeterSize
		local points = if view then math.clamp(view.points or 0, 0, size) else 0
		local ratio = if view then points / size else 1 -- paused: the whole bar is grey, with no number
		-- the capsule has no state line, so its bar carries the paused words
		number.Text = if view then copy.Bar:format(WheelRules.commas(points), WheelRules.commas(size)) elseif capsule then copy.Paused else ""
		fill.BackgroundColor3 = if not view then UI.Colors.Muted elseif points >= size then UI.Colors.Accent else UI.Colors.Violet
		if shownPoints ~= nil and view and points ~= shownPoints and not UI.reducedMotion() then
			TweenService:Create(fill, TweenInfo.new(U.FillSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(ratio, 1) })
				:Play()
			if points > shownPoints then
				Sfx.play("Point", 0.4)
			end
		else
			fill.Size = UDim2.fromScale(ratio, 1)
		end
		shownPoints = if view then points else nil
		if line then
			line.Text = meterLine(view, item, choices)
			-- a pet's name stays on one line; a sentence gets room for two ("Meter full. Pick a Legendary pet.")
			line.TextWrapped = item == nil
			line.Size = UDim2.new(1, 0, 0, if item then U.LineH else U.LineTwoH)
			line.TextColor3 = if item then UI.Colors.Accent else UI.Colors.Text
		end
		local allFound = view ~= nil and item == nil and choices == 0
		button.Visible = not allFound
		track.Visible = not allFound or capsule
		button:SetAttribute("Label", nil)
		button.Text = if item then copy.Change else copy.Pick
		UI.setButtonState(button, if view then "default" else "disabled")
	end
	refresh()
	local conn = State.changed:Connect(refresh)
	local pausedConn = game:GetService("Players").LocalPlayer:GetAttributeChangedSignal(Config.Pity.PausedAttribute):Connect(refresh)
	root.Destroying:Connect(function()
		conn:Disconnect()
		pausedConn:Disconnect()
	end)
	return root
end

-- The picker: every Legendary pet of the ticket claws the player does not own, as picture tiles. One tap saves the pick and goes back
-- to the claw list; Clear removes it. The server checks every pick (SetPityTarget); a refusal leaves the old pick shown.
function WheelMenu.openPicker(host: any)
	local U = Config.Pity.UI
	local copy = Config.Pity.Copy
	local panel, body, heading, parts = openPanel(host, copy.PickerTitle, { tickets = false })
	-- Back at the left of the title row, as on the Prizes & odds list.
	local backWidth, tap = Config.MenuLayout.BackWidth, Config.UIKit.MinTap
	heading.Parent.Position = UDim2.fromOffset(backWidth + 8, WindowLayout.TitleY)
	local back = UI.chunkyButton(parts.content, {
		role = "secondary",
		icon = "left",
		text = "Back",
		size = UDim2.fromOffset(backWidth, tap),
		position = UDim2.fromOffset(0, 0),
		onClick = function()
			host.openWheels()
		end,
	})
	back.Name = "Back"

	local total = #PityRules.choices({}) -- every pickable pet; the claws' pool comes from PityRules (the ticket claws' own pool)
	local inventory = State.profile.inventory or {}
	local choices = PityRules.choices(inventory)
	local current = pickedItem(pityView())

	-- The top row: the pick's name, the owned count, Clear.
	local top = frame(body, "TopRow", UDim2.new(1, 0, 0, U.TopRow))
	list(top, { fill = Enum.FillDirection.Horizontal, gap = 8, v = Enum.VerticalAlignment.Center })
	local reserved = U.CountW + 8 + (if current then U.ClearW + 8 else 0)
	UI.label({
		Name = "PickName",
		Size = UDim2.new(1, -reserved, 0, 24),
		Text = if current then ("%s: %s"):format(copy.YourPick, current.name) else copy.NoPick,
		TextColor3 = if current then UI.Colors.Accent else UI.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		MaxTextSize = 20,
		LayoutOrder = 1,
		Parent = top,
	})
	local count = UI.label({
		Name = "Owned",
		Size = UDim2.fromOffset(U.CountW, 36),
		BackgroundTransparency = 0,
		BackgroundColor3 = UI.Colors.Ink,
		Text = ("%d/%d"):format(total - #choices, total),
		MaxTextSize = 20,
		LayoutOrder = 2,
		Parent = top,
	})
	UI.corner(999).Parent = count

	local waiting = false
	-- Sends a pick ("" clears) and waits for the push that shows it; then back to the list. On a refusal or no answer the old pick stays.
	local function send(id: string, tile: GuiObject?)
		if waiting then
			return
		end
		waiting = true
		if tile then
			tile.BackgroundTransparency = 0.5
		end
		Net.event("SetPityTarget"):FireServer(id)
		local done = false
		local conn
		conn = State.changed:Connect(function()
			local view = pityView()
			if view and view.target == id and not done then
				done = true
				conn:Disconnect()
				Sfx.play("Point", 0.5)
				if panel.Parent then
					host.openWheels()
				end
			end
		end)
		task.delay(U.WaitSeconds, function()
			if done then
				return
			end
			done = true
			conn:Disconnect()
			waiting = false
			if tile and tile.Parent then
				tile.BackgroundTransparency = 0
				denied(tile)
			end
		end)
	end

	if current then
		local clear = UI.chunkyButton(top, {
			role = "secondary",
			text = copy.Clear,
			size = UDim2.fromOffset(U.ClearW, tap),
			onClick = function()
				Sfx.play("BrickPop", 0.5)
				send("", nil)
			end,
		})
		clear.Name = "Clear"
		clear.LayoutOrder = 3
	end

	local scroll = UI.make("ScrollingFrame", {
		Name = "Pets",
		Position = UDim2.fromOffset(0, U.TopRow + 8),
		Size = UDim2.new(1, 0, 1, -(U.TopRow + 8)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = body,
	})
	scroll:SetAttribute("LayoutRegion", "Pets")
	if #choices == 0 then
		UI.label({
			Name = "AllFound",
			Size = UDim2.new(1, 0, 0, 32),
			Text = copy.AllFound,
			MaxTextSize = 20,
			Parent = scroll,
		})
		return
	end
	UI.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(U.TileW, U.TileH),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = scroll,
	})
	for order, item in choices do
		local mine = current ~= nil and current.id == item.id
		local tile = UI.make("TextButton", {
			Name = "Pet_" .. item.id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = UI.Colors.PanelLight,
			LayoutOrder = order,
			Parent = scroll,
		}, { UI.corner(12), UI.stroke(if mine then UI.Colors.Accent else Config.RarityColors.Legendary, if mine then 3 else 2) })
		local d = itemDisc(tile, item, "Legendary", U.TileArt, 2)
		d.AnchorPoint = Vector2.new(0.5, 0)
		d.Position = UDim2.new(0.5, 0, 0, 6)
		UI.label({
			Name = "Name",
			Position = UDim2.fromOffset(4, U.TileArt + 10),
			Size = UDim2.new(1, -8, 0, U.TileH - U.TileArt - 14),
			Text = item.name,
			TextWrapped = true,
			Font = UI.BodyFont,
			MaxTextSize = 16,
			Parent = tile,
		})
		if mine then
			local ribbon = UI.label({
				Name = "YourPick",
				Position = UDim2.fromOffset(-2, -4),
				Size = UDim2.fromOffset(U.TileW - 20, 20),
				BackgroundTransparency = 0,
				BackgroundColor3 = UI.Colors.Accent,
				TextColor3 = UI.Colors.OnAccent,
				Text = copy.YourPick,
				MaxTextSize = 16,
				ZIndex = 3,
				Parent = tile,
			})
			UI.corner(8).Parent = ribbon
			ribbon:SetAttribute("IntendedOverlap", "pick sticker on tile corner")
		end
		tile.Activated:Connect(function()
			if mine then
				host.openWheels() -- already the pick: nothing to send
				return
			end
			Sfx.play("BrickPop", 0.5)
			send(item.id, tile)
		end)
	end
end

-- The luck line under a claw card's chips (phone held upright, tablet): "About 10,000 tickets for a Legendary by luck alone", or,
-- when this claw's next play fills the meter, "This play: <pet> 100%." in gold. Returns the label and a refresh function.
local function luckTag(parent: Instance, wheel: any, height: number): (TextLabel, () -> ())
	local tag = UI.label({
		Name = "Luck",
		Size = UDim2.new(1, 0, 0, height),
		Text = "",
		TextWrapped = true,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		LayoutOrder = 5,
		Parent = parent,
	})
	local function refresh()
		local view = pityView()
		local item = pickedItem(view)
		if item and PityRules.nextPlay(view, wheel) then
			tag.Text = Config.Pity.Copy.ThisPlay:format(item.name)
			tag.TextColor3 = UI.Colors.Accent
			tag.Font = UI.Font
		else
			tag.Text = WheelRules.luckLine(wheel) or ""
			tag.TextColor3 = UI.Colors.Muted
			tag.Font = UI.BodyFont
		end
	end
	refresh()
	return tag, refresh
end

-- The luck sticker on a phone held sideways (review finding 2, PO ruling): "About" over "10,000" on the lower edge of the cabinet art,
-- or "This play" over "100%" in gold when this claw's next play fills the meter. The full sentence is on the Prizes & odds list.
-- An art object's part (an intended overlap); it takes no taps, so the art still opens the odds. Returns a refresh function.
local function luckSticker(art: Frame, wheel: any, width: number): () -> ()
	local U = Config.Pity.UI
	local sticker = UI.make("TextLabel", {
		Name = "LuckSticker",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -math.floor(U.StickerH / 2)),
		Size = UDim2.fromOffset(width, U.StickerH),
		BackgroundColor3 = UI.Colors.Ink,
		Font = UI.Font,
		TextSize = 16,
		TextScaled = false,
		TextWrapped = false,
		TextColor3 = UI.Colors.Text,
		LineHeight = 0.95,
		Text = "",
		Active = false,
		ZIndex = 4,
		Parent = art,
	}, { UI.corner(8), UI.stroke(UI.Colors.Accent, 2) })
	sticker:SetAttribute("IntendedOverlap", "luck sticker on cabinet art")
	local about = WheelRules.about(WheelRules.ticketsFor(wheel, Config.Pity.TargetRarity))
	local function refresh()
		local view = pityView()
		if pickedItem(view) and PityRules.nextPlay(view, wheel) then
			sticker.Text = Config.Pity.Copy.ThisPlayShort
			sticker.BackgroundColor3 = UI.Colors.Accent
			sticker.TextColor3 = UI.Colors.OnAccent
		else
			sticker.Text = if about then Config.Pity.Copy.LuckShort:format(WheelRules.commas(about)) else ""
			sticker.BackgroundColor3 = UI.Colors.Ink
			sticker.TextColor3 = UI.Colors.Text
		end
		sticker.Visible = sticker.Text ~= ""
	end
	refresh()
	return refresh
end

-- The width of the header capsule on a phone held sideways when the header has room beside the title tab, else nil. `reserve` is the stub and the Plus with their gaps.
local function capsuleWidth(host: any, title: string, reserve: number): number?
	local U = Config.Pity.UI
	local safe = host.gui.AbsoluteSize
	local maxW = WheelLayout.panelMax({ w = safe.X, h = safe.Y })
	local contentW = math.min(maxW, safe.X - 2 * WindowLayout.MarginX) - 2 * WindowLayout.ContentInset
	local tabW = WindowLayout.TitleX + WheelLayout.shelfTextWidth(title, WindowLayout.TitleSizeSmall) + 2 * WindowLayout.TitlePadX
	local free = contentW - WheelLayout.CloseSize - reserve - tabW - 2 * U.HeaderGap
	local width = math.min(U.CapsuleW, math.floor(free))
	return if width >= U.CapsuleMinW then width else nil
end

function WheelMenu.openList(host: any)
	local plus = host.shopAllowed()
	local listed = WheelRules.listed()
	local shutAt = {}
	for order, item in listed do
		shutAt[order] = item.shut
	end
	local layout = layoutOf(host, "list", { plus = plus, shut = shutAt, meter = true })
	local S, mode = layout.sizes, layout.mode
	-- the plus beside the balance leaves a phone held upright little room: the tab says "Claws" there
	local title = if plus and layout.frameMode == "narrow" then "Claws" else "Prize Claws"
	-- The pick meter (fair-claws): a capsule in the header on a phone held sideways, else a block above the claws.
	local meterW = if layout.frameMode == "short" then capsuleWidth(host, title, WheelLayout.rightReserve(true, plus)) else nil
	local panel, body, _, parts = openPanel(host, title, { plus = plus, meterW = meterW })
	local view = rectNamed(layout, "Cabinets")
	local U = Config.Pity.UI
	-- The luck line under each card's chips. On a phone held sideways there is no row for it: a short sticker on the cabinet art says
	-- "About 10,000" (PO ruling, text budget) and the full line is on the Prizes & odds list. Only when every card still fits, or the
	-- cards scroll.
	local luckExtra = U.LuckH + S.cabGap
	local withLuck = mode ~= "short" and (view.scroll or rectNamed(layout, "Cab1").h + luckExtra <= view.h)
	local wideBlock = layout.frameMode == "wide" -- the tablet's block stands over the cards (the layout's Meter rect)
	local withBlock = not wideBlock and meterW == nil and view.scroll == true -- a phone held upright: the block scrolls with the cards
	local viewTop = view.y - layout.body.y
	if wideBlock then
		WheelMenu.meter(body, host, "blockWide")
	end
	local cabinets
	if view.scroll then
		-- Stacked cabinets scroll up and down only. The frame starts a rim above and beside the body, so the cabinets'
		-- edges are not cut and the padding puts the first cabinet on the body's top (the layout's rects).
		local rim = WheelLayout.Finish.RimEdge
		cabinets = UI.make("ScrollingFrame", {
			Name = "Cabinets",
			Position = UDim2.fromOffset(-rim, viewTop - rim),
			Size = UDim2.new(1, 2 * rim, 1, rim - viewTop),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(
				0,
				view.contentH + 2 * rim + (if withLuck then #listed * luckExtra else 0) + (if withBlock then U.BlockH + U.BlockGap else 0)
			),
			Parent = body,
		}, { UI.padding(rim) })
		cabinets:SetAttribute("LayoutRegion", "Cabinets")
	else
		cabinets = frame(body, "Cabinets", UDim2.new(1, 0, 1, -viewTop), { Position = UDim2.fromOffset(0, viewTop) })
	end
	list(cabinets, {
		fill = if mode == "narrow" then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = S.listGap,
		h = Enum.HorizontalAlignment.Center,
		v = if view.scroll or wideBlock then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center, -- 12 under the tablet's block
	})
	if withBlock then
		-- the slot holds the part of BlockGap that the list's own gap does not give
		local slot = frame(cabinets, "MeterSlot", UDim2.new(1, 0, 0, U.BlockH + U.BlockGap - S.listGap), { LayoutOrder = 0 })
		WheelMenu.meter(slot, host, "block")
	end
	local entries = {}
	local busy = false

	local function setLoading(active: any)
		busy = active ~= nil
		for _, e in entries do
			if e.spin then
				UI.setButtonState(e.spin, if active == e then "loading" elseif busy then "disabled" else "default")
			end
		end
	end

	for order, listing in listed do
		local wheel, shut = listing.wheel, listing.shut
		local pool = Catalog.pool(listing.poolId)
		local featured = featuredItems(listing.poolId)
		local tier = TIER_OF[wheel.id] or "basic"
		local cabRect = rectNamed(layout, "Cab" .. order)
		local trim = UI.stroke(TIER_TRIM[tier], WheelLayout.Finish.RimEdge)
		local cab = UI.make("Frame", {
			Name = "Cabinet" .. wheel.id,
			Size = UDim2.fromOffset(cabRect.w, cabRect.h + (if withLuck then luckExtra else 0)),
			BackgroundColor3 = UI.Colors.PanelLight,
			LayoutOrder = order,
			Parent = cabinets,
		}, { UI.corner(12), trim, UI.padding(S.cabPad) })
		cab:SetAttribute("LayoutRegion", "Cabinet")
		list(cab, { gap = S.cabGap, h = Enum.HorizontalAlignment.Center })
		local entry = { wheel = wheel, shut = shut, slotW = rectNamed(layout, (if shut then "Soon" else "Spin") .. order).w }
		table.insert(entries, entry)

		local function openOdds(rarity: string?)
			host.openPrizes(wheel, rarity)
		end
		local function featuredOf(rarity: string): any?
			-- The Legendary chip of a ticket claw shows the player's pick (fair-claws).
			local picked = if rarity == Config.Pity.TargetRarity and not wheel.season then WheelMenu.pickedItem() else nil
			if picked then
				return picked
			end
			local count = pool[rarity] and #pool[rarity] or 0
			return if count > 0 then featured[rarity] else nil
		end
		-- The name, with the star before it on the season cabinet. `centred` is the phone held sideways, where the name has
		-- its own row; elsewhere it shares the row with the cost stub.
		local function buildName(parent: Instance, height: number, centred: boolean)
			local text = wheel.name
			local size = S.listName or S.name
			local taken = if centred then 0 else WheelLayout.MiniStub.w + WheelLayout.Gap
			if wheel.season then
				local star = drawIcon(parent, "star", WheelLayout.StarIcon, TIER_TRIM[tier])
				star.LayoutOrder = 0
				if not centred then
					taken += WheelLayout.StarIcon + WheelLayout.Gap
				end
			end
			UI.label({
				Name = "Name",
				LayoutOrder = 1,
				Size = if centred and wheel.season then UDim2.fromOffset(WheelLayout.nameWidth(text, size), height) else UDim2.new(1, -taken, 0, height),
				Text = text,
				TextXAlignment = if centred then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
				MaxTextSize = size,
				MinTextSize = Config.UIKit.MinText,
				Parent = parent,
			})
		end
		local function nameAndCost(parent: Instance, height: number): Frame
			local row = frame(parent, "Meta", UDim2.new(1, 0, 0, height))
			list(row, { fill = Enum.FillDirection.Horizontal, gap = WheelLayout.Gap, v = Enum.VerticalAlignment.Center })
			buildName(row, height, false)
			local stub = UI.ticketStub(row, { size = "mini", value = wheel.cost, name = "Cost" })
			stub.frame.LayoutOrder = 2
			return row
		end
		local function buildChips(parent: Instance)
			local row = frame(parent, "ChipRow", UDim2.new(1, 0, 0, S.disc + 4 + S.pct))
			list(row, { fill = Enum.FillDirection.Horizontal, flex = Enum.UIFlexAlignment.SpaceBetween, v = Enum.VerticalAlignment.Top })
			for i, rarity in RARITIES do
				local chip = prizeChip(row, featuredOf(rarity), rarity, tostring(wheel.odds[rarity]) .. "%", S, function()
					openOdds(rarity)
				end, not shut)
				chip.LayoutOrder = i
				if shut then
					veil(chip:FindFirstChild("Disc"), S.disc + 6)
				end
			end
			return row
		end

		-- The short cabinet's chips: pictures in a 2 x 2 grid (Common, Rare / Epic, Legendary), no percentage and no tap.
		local function buildChipGrid(parent: Instance): Frame
			local side = 2 * S.chipW + S.chipGap
			local grid = frame(parent, "ChipGrid", UDim2.fromOffset(side, 2 * S.disc + S.chipGap))
			list(grid, { gap = S.chipGap })
			for r = 1, 2 do
				local row = frame(grid, "ChipRow" .. r, UDim2.fromOffset(side, S.disc))
				row.LayoutOrder = r
				list(row, { fill = Enum.FillDirection.Horizontal, gap = S.chipGap })
				for c = 1, 2 do
					local rarity = RARITIES[(r - 1) * 2 + c]
					local chip = pictureChip(row, featuredOf(rarity), rarity, S, not shut)
					chip.LayoutOrder = c
					if shut then
						veil(chip:FindFirstChild("Disc"), S.disc + 4)
					end
				end
			end
			return grid
		end

		local pie: Frame
		if mode == "short" then
			-- Phone held sideways: the name on its own row; under it the pie and, beside it, the cost and the four prize
			-- pictures (no percentages: the odds are behind the pie and the Odds button); then the buttons.
			local short = WheelLayout.Short
			local top = frame(cab, "Top", UDim2.new(1, 0, 0, short.nameH + S.nameGap + short.block))
			top.LayoutOrder = 1
			list(top, { gap = S.nameGap })
			local head = frame(top, "Meta", UDim2.new(1, 0, 0, short.nameH))
			head.LayoutOrder = 1
			list(head, {
				fill = Enum.FillDirection.Horizontal,
				gap = 4,
				h = Enum.HorizontalAlignment.Center,
				v = Enum.VerticalAlignment.Center,
			})
			buildName(head, short.nameH, true)
			local mid = frame(top, "PieRow", UDim2.new(1, 0, 0, short.block))
			mid.LayoutOrder = 2
			list(mid, { fill = Enum.FillDirection.Horizontal, gap = WheelLayout.Gap, v = Enum.VerticalAlignment.Center })
			pie = listCabinet(mid, S.pie, tier, shut)
			pie.LayoutOrder = 1
			local column = frame(mid, "Column", UDim2.new(1, -(S.pie + WheelLayout.Gap), 1, 0))
			column.LayoutOrder = 2
			list(column, { gap = short.stubGap, h = Enum.HorizontalAlignment.Center })
			local width = math.floor(rectNamed(layout, "Stub" .. order).w)
			local stub = UI.ticketStub(column, { size = "micro", width = width, value = wheel.cost, name = "Cost", centerGroup = true })
			stub.frame.LayoutOrder = 1
			buildChipGrid(column).LayoutOrder = 2
		elseif mode == "narrow" then
			local top = frame(cab, "Top", UDim2.new(1, 0, 0, WheelLayout.MiniStub.h + S.gap + S.disc + 4 + S.pct))
			top.LayoutOrder = 1
			list(top, { fill = Enum.FillDirection.Horizontal, gap = WheelLayout.Gap })
			pie = listCabinet(top, S.pie, tier, shut)
			pie.LayoutOrder = 1
			local right = frame(top, "Right", UDim2.new(1, -(S.pie + WheelLayout.Gap), 1, 0))
			right.LayoutOrder = 2
			list(right, { gap = S.gap })
			nameAndCost(right, WheelLayout.MiniStub.h).LayoutOrder = 1
			buildChips(right).LayoutOrder = 2
		else
			local pieRow = frame(cab, "PieRow", UDim2.new(1, 0, 0, S.pie))
			pieRow.LayoutOrder = 1
			list(pieRow, { h = Enum.HorizontalAlignment.Center })
			pie = listCabinet(pieRow, S.pie, tier, shut)
			nameAndCost(cab, WheelLayout.NameRow).LayoutOrder = 2
			buildChips(cab).LayoutOrder = 3
		end
		pieTap(pie, wheel.name, openOdds)
		if withLuck then
			local _, refreshLuck = luckTag(cab, wheel, U.LuckH)
			entry.luck = refreshLuck
		elseif mode == "short" and not shut then
			entry.luck = luckSticker(pie, wheel, S.pie)
		end

		-- The button row: Spin (or the goal bar, or "Coming soon") and Odds.
		local buttons = frame(cab, "Buttons", UDim2.new(1, 0, 0, S.spinH))
		buttons.LayoutOrder = 9
		list(buttons, { fill = Enum.FillDirection.Horizontal, gap = WheelLayout.Gap })
		local slot = frame(buttons, "Slot", UDim2.new(1, -(S.odds + WheelLayout.Gap), 1, 0))
		slot.LayoutOrder = 1
		local odds = UI.chunkyButton(buttons, {
			role = "secondary",
			text = "Odds",
			size = UDim2.fromOffset(S.odds, S.spinH),
			maxTextSize = S.oddsText,
			onClick = function()
				openOdds()
			end,
		})
		if mode ~= "short" then
			withIcon(odds, "list", UI.Colors.Text, 16)
		end
		odds.Name = "Odds" .. wheel.id
		odds.LayoutOrder = 2
		entry.slot = slot
		if shut then
			cab.BackgroundTransparency = WheelLayout.Shut.fill
			trim.Transparency = WheelLayout.Shut.trim
			local art = pie:FindFirstChild("Cabinet") or pie
			veil(art, S.pie, true)
			lockBadge(art)
		end
	end

	local function renderSlots()
		local spinnable = State.spinnable()
		for _, e in entries do
			if e.luck then
				e.luck()
			end
			for _, c in e.slot:GetChildren() do
				c:Destroy()
			end
			e.spin = nil
			local wheel = e.wheel
			if e.shut then
				-- No spin here: a tap only bumps the words.
				local soon = UI.make("TextButton", {
					Name = "Soon",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Font = UI.Font,
					Text = if mode == "short" then "Coming\nsoon" else "Coming soon",
					TextColor3 = UI.Colors.Muted,
					TextSize = S.soonText,
					TextWrapped = true, -- the tablet's 116 px slot can take two lines
					Parent = e.slot,
				})
				soon:SetAttribute("Label", "Coming soon")
				soon.Activated:Connect(function()
					denied(soon)
				end)
			elseif spinnable >= wheel.cost then
				local button = UI.chunkyButton(e.slot, {
					role = "primary",
					text = "Play",
					size = UDim2.fromScale(1, 1),
					maxTextSize = S.spinText, -- one line, not the button's full height (LB2)
					onClick = function()
						if host.isBusy() then
							plateMessage(parts, "Wait for the claw to stop.")
							return
						end
						if busy then
							return
						end
						setLoading(e)
						local called, ok, message = pcall(function()
							return Net.func("SpinWheel"):InvokeServer(wheel.id)
						end)
						if not called or not ok then
							plateMessage(parts, if called then message or "" else "")
						end
						if panel.Parent then
							setLoading(nil)
						end
					end,
				})
				button.Name = "Spin" .. wheel.id
				e.spin = button
			else
				local need = wheel.cost - spinnable
				local bar = goalBar(e.slot, need, spinnable / wheel.cost, e.slotW, UDim2.fromScale(1, 1))
				bar.Activated:Connect(function()
					denied(bar)
				end)
			end
		end
	end
	renderSlots()
	local conn = State.changed:Connect(function()
		if not busy then
			renderSlots()
		end
	end)
	panel.Destroying:Connect(function()
		conn:Disconnect()
	end)
end

-- The spin and the reveal --------------------------------------------------------------------

-- The count label has a fixed width (the row less the glyph and its gap, WheelLayout.shelfLabelWidth) instead of sizing itself to the
-- text: an automatic width measured 77 px for 81 px of text in the review (UI-12), and the spec can check a fixed width against the
-- longest line ("Emotes 12/40").
local function shelfLine(parent: Instance, item: any, result: any, plateStub: any, centred: boolean?)
	local row = frame(parent, "Shelf", UDim2.new(1, 0, 0, 24))
	row.LayoutOrder = 3
	list(row, {
		fill = Enum.FillDirection.Horizontal,
		gap = WheelLayout.ShelfGap,
		h = if centred then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left,
		v = Enum.VerticalAlignment.Center,
	})
	if result.duplicate then
		UI.label({
			Name = "Duplicate",
			LayoutOrder = 1,
			Size = UDim2.new(0, 0, 0, 24),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "Duplicate",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			TextSize = 20,
			TextScaled = false,
			Parent = row,
		})
		local stub = UI.ticketStub(row, { size = "mini", value = result.refund or 0, prefix = "+", name = "Refund" })
		stub.frame.LayoutOrder = 2
		stub.frame.Size = UDim2.fromOffset(WheelLayout.MiniStub.w, 24)
		if plateStub then
			task.delay(0.3, function()
				if stub.frame.Parent and plateStub.frame.Parent then
					UI.flyTickets(stub.frame, plateStub, result.refund or 0, function()
						plateStub.set(State.spinnable())
						plateStub.pop()
					end)
				end
			end)
		end
		return
	end
	local total, owned = 0, 0
	for _, other in Catalog.Items do
		if other.kind == item.kind then
			total += 1
			if State.profile.inventory[other.id] then
				owned += 1
			end
		end
	end
	local glyph = UI.icon(KIND_ICON[item.kind] or "gift", WheelLayout.ShelfGlyph)
	glyph.LayoutOrder = 1
	glyph.Parent = row
	local countSize = WheelLayout.ShelfTextSize
	local count = UI.label({
		Name = "Count",
		LayoutOrder = 2,
		Size = UDim2.new(1, -(WheelLayout.ShelfGlyph + WheelLayout.ShelfGap), 0, 24),
		Text = ("%s %d/%d"):format(KIND_WORD[item.kind] or item.kind, owned, total),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = UI.BodyFont,
		TextColor3 = UI.Colors.Muted,
		MaxTextSize = countSize,
		MinTextSize = Config.UIKit.MinText,
		TextSize = countSize,
		TextScaled = false,
		Parent = row,
	})
	if centred then
		-- The row is as wide as the glyph and the words, so the group sits in the middle of the card. The width comes from the
		-- text service: TextBounds is read while the card is still popping in (scaled), and a row cut to it showed only "...".
		local words = TextService:GetTextSize(count.Text, countSize, UI.BodyFont, Vector2.new(1000, 24)).X
		row.Size = UDim2.fromOffset(WheelLayout.ShelfGlyph + WheelLayout.ShelfGap + math.ceil(words) + 4, 24)
	end
end

local revealClose: GuiObject? = nil -- the Close button the open reveal greyed, so an error can give it back

-- Plays the claw for the rolled rarity and shows the prize. `result` is the server's WheelResult. The server decided the prize first: the
-- claw only shows it (shared/ClawReveal holds the timeline, client/ClawArt draws it).
local function runSpin(host: any, result: any)
	local wheelDef = WheelRules.find(result.wheel)
	assert(wheelDef, "no wheel " .. tostring(result.wheel)) -- showSpin reports it: never another wheel's odds
	local poolId = WheelRules.poolId(wheelDef)
	local item = Catalog.get(result.itemId)
	local cfg = spin()
	-- The prize is already known, so its perk line is made now and the window has the reveal's size from the start.
	local safe = host.gui.AbsoluteSize
	local deviceMode = WheelLayout.mode({ w = safe.X, h = safe.Y })
	local perkLine = if item then Perks.revealLine(item, deviceMode ~= "wide") else nil -- what a pet, hat or back item does (nil when it has no perk)
	local perk = perkLine ~= nil
	local layout = layoutOf(host, "spin", { perk = perk })
	local S, mode = layout.sizes, layout.mode
	local panel, body, _, parts =
		openPanel(host, wheelDef.name, { tickets = layout.mode ~= "narrow", live = false, size = Vector2.new(layout.panel.w, layout.panel.h) })
	host.setBusy(true) -- after the panel is registered: opening it replaces the open window, which a busy wheel would refuse
	PrizeShimmer.pause(true) -- still while the wheel turns and through the reveal (no near-miss effect)
	panel.Destroying:Once(PrizeShimmer.resumeIfIdle) -- after openPanel's own hook has dropped this panel's tiles: Done leaves nothing paused
	if parts.stub then
		-- The profile already holds a duplicate's refund: show the wallet before it, so the stub does not give the prize away.
		parts.stub.set(math.max(0, State.spinnable() - (result.refund or 0)))
	end
	local closeButton = parts.close
	if closeButton then
		UI.setArcadeEnabled(closeButton, false)
		revealClose = closeButton
	end
	local tierKey = TIER_OF[wheelDef.id] or "basic"
	local featured = featuredItems(poolId)

	local clawRect = rectNamed(layout, "Wheel") -- the claw box takes the old wheel's rect (WheelLayout)
	local sideRect = rectNamed(layout, "SideColumn")
	local wrap = frame(body, "Spin", UDim2.fromScale(1, 1))
	list(wrap, {
		fill = if mode == "narrow" then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = WheelLayout.Space.wheelGap,
		h = Enum.HorizontalAlignment.Center,
		v = Enum.VerticalAlignment.Top, -- the claw box keeps the clear room under it (WheelLayout.RevealClear)
	})
	local clawHolder = frame(wrap, "ClawHolder", UDim2.fromOffset(clawRect.w, clawRect.h))
	clawHolder.LayoutOrder = 1
	local rarity = if item then item.rarity else "Common"
	local plan = ClawReveal.plan(rarity, Perks.revealFactor())
	local rng = Random.new()
	local pickXs = ClawReveal.pickXs()
	local pickX = pickXs[rng:NextInteger(1, #pickXs)] -- for looks only: the prize is already decided
	local claw = ClawArt.box(clawHolder, clawRect.w, tierKey, rarity, pickX, function(parent: Instance, size: number)
		local disc = itemDisc(parent, item, rarity, size, 3)
		disc.Size = UDim2.fromScale(1, 1) -- the pet's frame grows through the pop
		return disc
	end)
	local side = frame(wrap, "SideColumn", UDim2.fromOffset(sideRect.w, sideRect.h))
	side.LayoutOrder = 2
	list(side, { gap = WheelLayout.SkipGap, h = Enum.HorizontalAlignment.Center, v = Enum.VerticalAlignment.Center })
	-- The featured strip, as a legend while the claw runs.
	local strip = frame(side, "Strip", UDim2.new(1, 0, 0, S.stripDisc + 4 + S.pct))
	strip.LayoutOrder = 1
	list(strip, { fill = Enum.FillDirection.Horizontal, gap = WheelLayout.Gap, h = Enum.HorizontalAlignment.Center })
	local stripS = { chipW = S.stripW, disc = S.stripDisc, pct = S.pct }
	local pool = Catalog.pool(poolId)
	local stripTiles, stripIndex = 0, 0
	for _, name in RARITIES do
		if (wheelDef.odds[name] or 0) > 0 then
			stripTiles += 1
		end
	end
	for i, name in RARITIES do
		if (wheelDef.odds[name] or 0) > 0 then
			local count = pool[name] and #pool[name] or 0
			stripIndex += 1
			local chip = prizeChip(
				strip,
				if count > 0 then featured[name] else nil,
				name,
				tostring(wheelDef.odds[name]) .. "%",
				stripS,
				nil,
				true,
				stripIndex,
				stripTiles
			)
			chip.LayoutOrder = i
			chip.Active = false
		end
	end
	-- Skip: from SkipAfterSeconds on, half the column wide at its right edge; one tap shows the card (never bound to a key).
	local skipH = if mode == "wide" then S.spinH else WheelLayout.Tap
	local skipRow = frame(side, "SkipRow", UDim2.new(1, 0, 0, skipH))
	skipRow.LayoutOrder = 2
	list(
		skipRow,
		{ fill = Enum.FillDirection.Horizontal, h = if WheelLayout.skipLeft(mode) then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right }
	)
	local skipped = false
	local skipButton = UI.chunkyButton(skipRow, {
		role = "secondary",
		text = "Skip",
		icon = "skip",
		size = UDim2.new(0.5, -WheelLayout.Gap / 2, 1, 0),
		onClick = function()
			skipped = true
		end,
	})
	skipButton.Name = "Skip"
	skipButton.Visible = false

	if item and item.icon then
		task.spawn(ContentProvider.PreloadAsync, ContentProvider, { item.icon }) -- the reveal should not flash its placeholder
	end

	local reduced = UI.reducedMotion()
	local alive = true
	-- The motor sounds that are playing: Skip, close or the end of a motor run stops them within MotorFadeSeconds (R-0080).
	local motors: { { sound: Sound?, stopAt: number } } = {}
	local function stopMotors()
		for _, motor in motors do
			Sfx.stop(motor.sound)
		end
		table.clear(motors)
	end
	panel.Destroying:Once(function()
		alive = false
		stopMotors()
	end)
	if reduced then
		-- one still frame (the claw holding the lit capsule), then the card: no travel, crack, flash or confetti
		local still = ClawReveal.reducedPlan(rarity)
		claw.apply(ClawReveal.stateAt(still.plan, ClawReveal.step(still.plan, "lift").to, pickX))
		Haptics.tap("crack") -- calm motion keeps the sounds and the tap (no punch: it is motion)
		for _, cue in ClawReveal.finalCues(rarity) do
			Sfx.play(cue.sound, cue.volume) -- calm motion keeps the sounds (the pop and the stinger)
		end
		task.wait(still.holdSeconds)
	else
		local t0 = os.clock()
		local cues = ClawReveal.cues(plan)
		local nextCue = 1
		while alive and not skipped do
			local t = os.clock() - t0
			if t >= plan.cardAt then
				break
			end
			claw.apply(ClawReveal.stateAt(plan, t, pickX))
			while cues[nextCue] and t >= cues[nextCue].t do
				local cue = cues[nextCue]
				if cue.stopAt then
					if t < cue.stopAt then
						table.insert(motors, { sound = Sfx.play(cue.sound, cue.volume), stopAt = cue.stopAt })
					end
				else
					Sfx.play(cue.sound, cue.volume)
					if cue.name == "crack" then
						Haptics.tap("crack") -- the same tap for every rarity
						GameFx.punch(claw.frame, "small", nil, { flash = false }) -- the claw box punches once: no flash, no hold
					end
				end
				nextCue += 1
			end
			for i = #motors, 1, -1 do
				if t >= motors[i].stopAt then
					Sfx.stop(motors[i].sound)
					table.remove(motors, i)
				end
			end
			skipButton.Visible = ClawReveal.skipState(plan, t, false).visible
			RunService.RenderStepped:Wait()
		end
		stopMotors()
		if alive and skipped then
			for _, cue in ClawReveal.finalCues(rarity) do
				Sfx.play(cue.sound, cue.volume) -- the sounds of the jump to the card: the pop and the stinger
			end
		elseif alive then
			while cues[nextCue] do -- a slow frame must not drop a cue (a motor run that is over stays silent)
				local cue = cues[nextCue]
				if not cue.stopAt then
					Sfx.play(cue.sound, cue.volume)
					if cue.name == "crack" then
						Haptics.tap("crack")
					end
				end
				nextCue += 1
			end
		end
	end
	if not panel.Parent then
		host.setBusy(false)
		return
	end
	claw.apply(ClawReveal.skippedState(plan, pickX)) -- the card's moment: pet standing, bulbs in the rarity colour, no flash or confetti

	-- The reveal replaces the strip: the prize on a neutral disc in a rarity ring, its rarity and name, then one line.
	strip:Destroy()
	skipRow:Destroy()
	local rlayout = layoutOf(host, "reveal", { perk = perk })
	local onTop = mode == "wide" -- the art on top of the words, everything centred
	local sideReveal = rectNamed(rlayout, "SideColumn")
	side.Size = UDim2.fromOffset(sideReveal.w, sideReveal.h)
	local card = UI.make("Frame", {
		Name = "Card",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, rectNamed(rlayout, "Card").h),
		BackgroundColor3 = UI.Colors.PanelLight,
		Parent = side,
	}, { UI.corner(12), UI.stroke(Config.RarityColors[rarity], 3), UI.padding(rlayout.cardPad) })
	list(card, {
		fill = if onTop then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = WheelLayout.Space.card,
		h = if onTop then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left,
		v = Enum.VerticalAlignment.Center,
	})
	-- The pet stands in the claw box; the card holds the words only (a second pet beside the first would repeat the hero).
	local text = frame(card, "Text", UDim2.fromScale(1, 1))
	text.LayoutOrder = 1
	local textAlign = if onTop then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	list(text, { gap = 4, h = textAlign, v = Enum.VerticalAlignment.Center })
	local wordRow = frame(text, "Rarity", UDim2.new(1, 0, 0, 22))
	wordRow.LayoutOrder = 1
	list(wordRow, { fill = Enum.FillDirection.Horizontal, gap = 6, h = textAlign, v = Enum.VerticalAlignment.Center })
	if item then
		local pipBox = frame(wordRow, "PipBox", UDim2.fromOffset(PIPS[rarity] * 8, 8))
		pipBox.LayoutOrder = 1
		list(pipBox, { fill = Enum.FillDirection.Horizontal, gap = 2, v = Enum.VerticalAlignment.Center })
		for i = 1, PIPS[rarity] do
			UI.make("Frame", {
				Name = "Pip" .. i,
				Size = UDim2.fromOffset(6, 6),
				LayoutOrder = i,
				BackgroundColor3 = Config.RarityColors[rarity],
				BorderSizePixel = 0,
				Parent = pipBox,
			}, { UI.corner(999) })
		end
		local word = UI.label({
			Name = "Word",
			LayoutOrder = 2,
			Size = UDim2.new(1, -(PIPS[rarity] * 8 + 6), 1, 0),
			Text = rarity:upper(),
			TextColor3 = Config.RarityColors[rarity]:Lerp(UI.Colors.White, 0.25), -- the word, a little lighter than the ring, passes 4.5:1 on the card
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			MinTextSize = Config.UIKit.MinText,
			Parent = wordRow,
		})
		if onTop then -- as wide as the word, so the pips and the word are one centred group
			word.TextScaled = false
			word.TextSize = 20
			word.Size = UDim2.new(0, 0, 1, 0)
			word.AutomaticSize = Enum.AutomaticSize.X
		end
		UI.label({
			Name = "ItemName",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, if mode == "wide" then 40 else 32),
			Text = item.name,
			TextXAlignment = if onTop then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
			TextWrapped = true,
			MaxTextSize = if mode == "wide" then 34 else 26,
			MinTextSize = Config.UIKit.MinText,
			Parent = text,
		})
		shelfLine(text, item, result, parts.stub, onTop)
		if perkLine then
			perkLine.LayoutOrder = 4
			perkLine.Parent = text
		end
	else
		wordRow:Destroy()
		UI.label({
			Name = "Saved",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 32),
			Text = "Prize saved. Rejoin to see it.",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 26,
			MinTextSize = Config.UIKit.MinText,
			Parent = text,
		})
	end
	if not reduced then
		-- the card settles in from a little smaller, with no overshoot onto the claw box
		local pop = UI.make("UIScale", { Scale = 0.85, Parent = card })
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	-- The way out: back to the claws or done. No play-again and no shop link: every play goes through the odds.
	local buttons = frame(
		side,
		"ResultButtons",
		UDim2.new(1, 0, 0, if mode == "narrow" then 2 * WheelLayout.Tap + WheelLayout.Gap else (if mode == "wide" then S.spinH else WheelLayout.Tap))
	)
	buttons.LayoutOrder = 2
	list(buttons, {
		fill = if mode == "narrow" then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = WheelLayout.Gap,
		h = Enum.HorizontalAlignment.Center,
	})
	local tap = if mode == "wide" then S.spinH else WheelLayout.Tap
	local function wide(share: number): UDim2
		return if mode == "narrow" then UDim2.new(1, 0, 0, tap) else UDim2.new(share, -WheelLayout.Gap / 2, 1, 0)
	end
	local doneButton = UI.chunkyButton(buttons, {
		role = "primary",
		text = "Done",
		size = wide(0.5),
		onClick = function()
			host.close()
		end,
	})
	doneButton.Name = "Done"
	doneButton.LayoutOrder = if mode == "narrow" then 2 else 1
	local backButton = UI.chunkyButton(buttons, {
		role = "secondary",
		text = "Claws",
		icon = "left", -- the drawn arrow, in the button's own centred icon-plus-words group
		size = wide(0.5),
		onClick = function()
			host.openWheels()
		end,
	})
	backButton.Name = "BackToWheels"
	backButton.LayoutOrder = if mode == "narrow" then 1 else 2
	-- Armed after a moment, so the tap that started the play cannot dismiss the prize; the disabled face shows until then.
	for _, b in { doneButton, backButton } do
		UI.setButtonState(b, "disabled")
	end
	task.delay(cfg.RevealGuardSeconds, function()
		for _, b in { doneButton, backButton } do
			if b.Parent then
				UI.setButtonState(b, "default")
			end
		end
	end)
	if closeButton and closeButton.Parent then
		UI.setArcadeEnabled(closeButton, true)
	end
	host.setBusy(false)
end

-- Plays the claw and reveals; an error anywhere in it never leaves the wheel busy (the window would refuse to close for good).
function WheelMenu.showSpin(host: any, result: any)
	local ok, err = pcall(runSpin, host, result)
	if not ok then
		host.setBusy(false)
		if revealClose and revealClose.Parent then
			UI.setArcadeEnabled(revealClose, true)
		end
		warn("[WheelMenu] " .. tostring(err))
	end
end

return WheelMenu
