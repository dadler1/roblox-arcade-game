--!nonstrict
-- The daily gift's client side (card B1b; docs/ui/daily-gift.md): a small gift
-- button (a "!" while today's gift is ready, no mark once it is stamped), a panel
-- with the 7 stamps and one gold Claim button, and two cards in the quest toast
-- queue ("Gift ready!" and the claim). Everything shown comes from the server
-- (GiftState); the client only asks to see its gift and to claim it, and sends no
-- amount. No timers, no streak, no missed days: the strip only shows the stamps a
-- player has, and a gift not claimed today just isn't offered tomorrow, with
-- nothing lost and nothing said.
--
-- Quests.start calls Gift.start with the quest toast kit, so the two share one toast
-- queue (a gift card waits behind a game or a results card like a goal card). Its HUD door is
-- added through client/Doors, which places it.

local Shared = game.ReplicatedStorage.Shared
local CloseLayout = require(Shared.CloseLayout)
local CornerMarks = require(Shared.CornerMarks)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Doors = require(script.Parent.Doors)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local Gift = {}

local G = Config.DailyGift
local M = G.Motion
local GAP = 8 -- px between stamps

local kit: any = nil -- the quest toast kit: enqueue, card, closeOnTap, iconTile, makePips, tween, removeToast
local view: any = nil -- the latest gift from the server
local entry: any = nil -- the Gift door (client/Doors)
local panelGui: ScreenGui
local panel: Frame? = nil
local panelBody: Frame? = nil
local panelOpen = false
local claiming = false
local claimToken = 0 -- tells one claim attempt's timeout from the next
local loadToken = 0
local errorNote = false -- a claim failed: the caption says so until the next update
local slam: { step: number, reward: number }? = nil -- the stamp to land when the strip next draws
local heldCard: { step: number, reward: number }? = nil -- the claim card waits for the panel to close

local TOAST_REFUSALS = {
	played = "Finish 1 game first.",
	claimed = "Stamped today already.",
	error = "Couldn't save. Try again.",
	profile = "Couldn't save. Try again.",
	saving = "Saving is paused.",
}

-- The entry -----------------------------------------------------------------------------------

local wasReady = false
local function refreshEntry()
	if not entry then
		return
	end
	Doors.setPresent("gift", view ~= nil and view.seen == true)
	local mark = CornerMarks.gift(view) -- "!" only while ready; nothing once claimed (R-0052)
	local ready = mark == "bang"
	entry.setBadge(mark)
	if ready and not wasReady then
		Doors.attention({ "gift" })
	end
	wasReady = ready
end

local function bounceEntry()
	if not entry or UI.reducedMotion() then
		return
	end
	entry.hop()
end

-- The panel ------------------------------------------------------------------------------------

local renderPanel: () -> ()
local openPanel: () -> ()
local showClaimed: (number, number) -> ()

local function closePanel()
	local was = panelOpen
	panelOpen = false
	claiming = false
	slam = nil
	if panel then
		panel:Destroy()
		panel = nil
		panelBody = nil
	end
	-- The "+N" card plays now that the panel is out of its way.
	if was and heldCard then
		local held = heldCard
		heldCard = nil
		showClaimed(held.step, held.reward)
	end
end

local function claim()
	if claiming or not view or not view.ready or view.canSave == false then
		return
	end
	claiming = true
	errorNote = false
	claimToken += 1
	local token = claimToken
	Net.event("GiftClaim"):FireServer()
	renderPanel()
	-- If the answer never comes the button comes back, so the panel is never stuck.
	task.delay(G.LoadTimeoutSeconds, function()
		if claiming and claimToken == token then
			claiming = false
			if panelOpen then
				renderPanel()
			end
		end
	end)
end

-- Where each stamp goes in the strip: { x, y, w, h } for stamps 1 to `steps`, and the strip's height.
local function layout(width: number, steps: number, narrow: boolean, compact: boolean): ({ { x: number, y: number, w: number, h: number } }, number)
	local rects = {}
	if narrow then
		local h = G.TileHeights.narrow
		local columns = 4
		local cw = (width - GAP * (columns - 1)) / columns
		for step = 1, steps - 1 do
			rects[step] = { x = ((step - 1) % columns) * (cw + GAP), y = ((step - 1) // columns) * (h + GAP), w = cw, h = h }
		end
		-- The big stamp fills the rest of the last row.
		local lastRow = (steps - 1) // columns
		local lastCol = (steps - 1) % columns
		rects[steps] = { x = lastCol * (cw + GAP), y = lastRow * (h + GAP), w = width - lastCol * (cw + GAP), h = h }
		return rects, (lastRow + 1) * (h + GAP) - GAP
	end
	local h = if compact then G.TileHeights.compact else G.TileHeights.roomy
	local unit = (width - GAP * (steps - 1)) / (steps - 1 + G.BigStamp.Width)
	local bigH = math.floor(h * G.BigStamp.Height)
	local x = 0
	for step = 1, steps do
		local last = step == steps
		local w = if last then unit * G.BigStamp.Width else unit
		local tileH = if last then bigH else h
		rects[step] = { x = x, y = bigH - tileH, w = w, h = tileH }
		x += w + GAP
	end
	return rects, bigH
end

-- A gain readout: the drawn ticket, then the words ("+5"). It takes the rectangle a label would (AnchorPoint, Position, Size), puts the
-- icon and the number side by side against its right edge and returns the number label (its Text can change). No emoji, no glyph.
local function gainLabel(parent: Instance, props: { [string]: any }, text: string, textSize: number): TextLabel
	local holder = UI.make("Frame", {
		Name = "Gain",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = holder,
	})
	local icon = UI.icon("ticket", textSize)
	icon.LayoutOrder = 1
	icon.Parent = holder
	return UI.make("TextLabel", {
		Name = "Number",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, textSize + 4),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = text,
		TextSize = math.max(textSize, Config.UIKit.MinText),
		TextColor3 = UI.Colors.Accent,
		Parent = holder,
	})
end

-- The ink mark on a stamped tile: a ring with a tick, a little crooked like a rubber stamp.
local function inkMark(parent: Instance, size: number): Frame
	local mark = UI.make("Frame", {
		Name = "Mark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Rotation = -8,
		Parent = parent,
	}, { UI.corner(999), UI.stroke(UI.Colors.OnGood, G.Tick.RingStroke) })
	-- a chunky outlined check with a sparkle (the glyph was two bare lines), seven tenths of the ring across
	local tick = DrawnIcons.draw(mark, "tick", math.floor(size * G.Tick.Share + 0.5), UI.Colors.White, { outline = UI.Colors.Outline, sparkle = true })
	tick.AnchorPoint = Vector2.new(0.5, 0.5)
	tick.Position = UDim2.fromScale(0.5, 0.5)
	return mark
end

local function confetti(host: Frame)
	if UI.reducedMotion() then
		return
	end
	host.ClipsDescendants = true
	local neon = { UI.Colors.Pink, UI.Colors.Cyan, UI.Colors.Green, UI.Colors.Orange }
	local bits = {}
	for i = 1, M.ConfettiBits do
		local bit = UI.make("Frame", {
			Size = UDim2.fromOffset(8, 8),
			Position = UDim2.new(math.random(), 0, 0, -12),
			BackgroundColor3 = neon[i % 4 + 1],
			BorderSizePixel = 0,
			ZIndex = 6,
			Parent = host,
		})
		table.insert(bits, bit)
		kit.tween(bit, M.ConfettiSeconds * (0.8 + math.random() * 0.4), { Position = UDim2.new(bit.Position.X.Scale, 0, 1, 12), BackgroundTransparency = 1 })
	end
	task.delay(M.ConfettiSeconds * 1.3, function()
		for _, bit in bits do
			bit:Destroy()
		end
	end)
end

-- The stamp lands: the mark is lifted, slams down, the tile settles and "+N" rises.
local function landStamp(tile: Frame, mark: Frame, reward: number, last: boolean)
	Sfx.play("Collect", 0.6)
	if last then
		task.delay(0.25, function()
			Sfx.play("LevelUp", 0.7)
		end)
	end
	if UI.reducedMotion() then
		return
	end
	local lift = UI.make("UIScale", { Scale = M.LiftScale, Parent = mark })
	local stroke = mark:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 0.5
	end
	task.delay(M.LiftSeconds, function()
		if not mark:IsDescendantOf(game) then
			return
		end
		kit.tween(lift, M.SlamSeconds, { Scale = 1 }, Enum.EasingStyle.Quad)
		if stroke then
			stroke.Transparency = 0
		end
		local squash = UI.make("UIScale", { Scale = 0.94, Parent = tile })
		task.delay(M.SlamSeconds, function()
			if squash.Parent then
				kit.tween(squash, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
		local rise = UI.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(80, 30),
			Text = "+" .. reward,
			TextColor3 = UI.Colors.Accent,
			MinTextSize = 16,
			MaxTextSize = if last then 34 else 26,
			ZIndex = 8,
			Parent = tile,
		})
		kit.tween(rise, M.RiseSeconds, { Position = UDim2.new(0.5, 0, 0.5, -M.RisePixels), TextTransparency = 1 })
		task.delay(M.RiseSeconds + 0.05, function()
			rise:Destroy()
		end)
		if last and panel then
			confetti(panel)
		end
	end)
end

-- One stamp: its number, a tick mark or a ticket (a gift on the big stamp), and what it pays.
-- `ring` outlines the next stamp: gold when it can be claimed now, muted when it can't yet.
local function stampTile(parent: Instance, step: number, rect: any, ring: string?)
	local stamped = step <= view.filled
	local last = step == view.steps
	local tile = UI.make("Frame", {
		Name = "Stamp" .. step,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		BackgroundColor3 = if stamped then UI.Colors.Good else UI.Colors.PanelLight,
		Parent = parent,
	}, { UI.corner(12), UI.padding(4) })
	if ring == "gold" then
		UI.stroke(UI.Colors.Accent, 3).Parent = tile
	elseif ring == "muted" or (last and not stamped) then
		UI.stroke(UI.Colors.Muted, 2).Parent = tile
	end
	UI.label({
		Size = UDim2.new(1, 0, 0.26, 0),
		Text = tostring(step),
		TextColor3 = if stamped then UI.Colors.OnGood elseif ring then UI.Colors.Text else UI.Colors.Muted,
		MinTextSize = 16,
		MaxTextSize = if last then 20 else 16,
		Parent = tile,
	})
	local centre = UI.make("Frame", { Position = UDim2.fromScale(0, 0.26), Size = UDim2.fromScale(1, 0.44), BackgroundTransparency = 1, Parent = tile })
	local mark: Frame? = nil
	if stamped then
		mark = inkMark(centre, if last then 52 else 36)
	else
		local icon = UI.icon(if last then "gift" else "ticket", if last then 40 else 28)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = centre
	end
	local rewardColor = UI.Colors.Text
	if stamped then
		rewardColor = UI.Colors.OnGood
	elseif ring == "gold" or last then
		rewardColor = UI.Colors.Accent
	end
	UI.label({
		Position = UDim2.fromScale(0, 0.72),
		Size = UDim2.fromScale(1, 0.28),
		Text = "+" .. view.rewards[step],
		TextColor3 = rewardColor,
		MinTextSize = 16,
		MaxTextSize = if last then 26 else 20,
		Parent = tile,
	})
	if mark and slam and slam.step == step then
		local landing = slam
		slam = nil
		landStamp(tile, mark, landing.reward, last)
	end
end

local function statusLabel(body: Frame, text: string, color: Color3, y: number, size: UDim2)
	UI.label({ Position = UDim2.fromOffset(0, y), Size = size, Text = text, TextColor3 = color, MinTextSize = 16, MaxTextSize = 26, Parent = body })
end

-- "Stamped today." with a chunky drawn check before it (a text glyph was thin and small).
local function stampedStatus(body: Frame, y: number, size: UDim2)
	local row = UI.make("Frame", { Name = "Stamped", Position = UDim2.fromOffset(0, y), Size = size, BackgroundTransparency = 1, Parent = body }, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local holder = UI.make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(G.Tick.Status, G.Tick.Status), BackgroundTransparency = 1, Parent = row })
	DrawnIcons.draw(holder, "tick", G.Tick.Status, UI.Colors.Good, { outline = UI.Colors.Outline, sparkle = true })
	UI.make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, size.Y.Offset),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = "Stamped today.",
		TextColor3 = UI.Colors.Good,
		TextSize = G.Tick.StatusText,
		Parent = row,
	})
end

-- A caption that ends in the gift and its reward ("3 more to [gift] +50"): the gift is drawn beside the words, never an emoji in the
-- string (card d656dd). props: words (before the gift), reward, position, size, color, left (align left; default centred), name.
local function giftCaption(parent: Instance, props: { [string]: any })
	local row = UI.make("Frame", {
		Name = props.name or "Caption",
		Position = props.position,
		Size = props.size,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = if props.left then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local function words(order: number, text: string)
		UI.label({
			Name = "Words" .. order,
			LayoutOrder = order,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			Font = UI.BodyFont,
			TextColor3 = props.color or UI.Colors.Muted,
			TextScaled = false,
			TextSize = 16,
			Parent = row,
		})
	end
	words(1, props.words)
	local gift = UI.icon("gift", 20)
	gift.LayoutOrder = 2
	gift.Parent = row
	words(3, ("+%d"):format(props.reward))
	return row
end

local function caption(body: Frame, text: string, y: number, height: number, color: Color3?)
	UI.label({
		Name = "Caption",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, height),
		Text = text,
		Font = UI.BodyFont,
		TextColor3 = color or UI.Colors.Muted,
		TextWrapped = true,
		MinTextSize = 16,
		MaxTextSize = 18,
		Parent = body,
	})
end

local function tryAgain(body: Frame, position: UDim2, anchor: Vector2)
	UI.chunkyButton(body, {
		role = "secondary",
		text = "Try again",
		anchorPoint = anchor,
		position = position,
		size = UDim2.fromOffset(160, 44),
		maxTextSize = 20,
		onClick = function()
			loadToken = os.clock()
			Net.event("GiftRequest"):FireServer()
			renderPanel()
			task.delay(G.LoadTimeoutSeconds + 0.2, function()
				if panelOpen and not view then
					renderPanel()
				end
			end)
		end,
	})
end

-- No gift from the server yet: seven quiet tiles and a line (with Try again once it has taken too long).
local function renderLoading(body: Frame, narrow: boolean, compact: boolean, footerH: number)
	local rects, stripH = layout(body.AbsoluteSize.X, G.Steps, narrow, compact)
	for step = 1, G.Steps do
		local r = rects[step]
		UI.make("Frame", {
			Position = UDim2.fromOffset(r.x, r.y),
			Size = UDim2.fromOffset(r.w, r.h),
			BackgroundColor3 = UI.Colors.PanelLight,
			BackgroundTransparency = 0.5,
			Parent = body,
		}, { UI.corner(12) })
	end
	local y = stripH + 12
	if os.clock() - loadToken <= G.LoadTimeoutSeconds then
		statusLabel(body, "Loading your gift…", UI.Colors.Muted, y, UDim2.new(1, 0, 0, footerH))
	elseif narrow then
		tryAgain(body, UDim2.new(0.5, 0, 0, y), Vector2.new(0.5, 0))
		caption(body, "Couldn't load your gift", y + 52, 20, UI.Colors.Text)
	else
		statusLabel(body, "Couldn't load your gift", UI.Colors.Text, y, UDim2.new(1, -176, 0, footerH))
		tryAgain(body, UDim2.new(1, 0, 0, y + (footerH - 44) / 2), Vector2.new(1, 0))
	end
end

renderPanel = function()
	if not panel or not panelBody then
		return
	end
	for _, child in panelBody:GetChildren() do
		child:Destroy()
	end
	local body = panelBody
	local narrow = body.AbsoluteSize.X < G.NarrowBelow
	local camera = workspace.CurrentCamera
	local compact = camera ~= nil and camera.ViewportSize.Y < Config.UIKit.CompactHeight
	local footerH = if not narrow and not compact then 60 else 56
	if not view then
		renderLoading(body, narrow, compact, footerH)
		return
	end

	local rects, stripH = layout(body.AbsoluteSize.X, view.steps, narrow, compact)
	local gold = view.ready and view.canSave ~= false
	for step = 1, view.steps do
		local ring = nil
		if step == view.next then
			ring = if gold then "gold" else "muted"
		end
		stampTile(body, step, rects[step], ring)
	end

	local y = stripH + 12
	local captionY = y + footerH + 8
	local captionH = if narrow then 40 else 20
	local lastReward = view.rewards[view.steps]
	local state = "notReady"
	if view.canSave == false then
		state = "saving"
	elseif view.claimedToday then
		state = if view.step >= view.steps then "full" else "stamped"
	elseif view.ready then
		state = "ready"
	end

	if state == "ready" then
		local button = UI.chunkyButton(body, {
			role = "primary",
			text = ("Claim +%d"):format(view.rewards[view.next]),
			icon = "ticket",
			anchorPoint = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, y),
			size = if narrow then UDim2.new(1, 0, 0, footerH) else UDim2.fromOffset(if compact then 260 else 300, footerH),
			maxTextSize = if compact or narrow then 26 else 30,
			onClick = claim,
		})
		button.Name = "Claim"
		if claiming then
			UI.setButtonState(button, "loading")
		end
		local text
		if errorNote then
			text = "Couldn't save. Try again."
		elseif view.step == 0 then
			text = "Stamps never go away. Come back any day."
		elseif view.next == view.steps then
			text = "Today: the big stamp!"
		elseif view.filled == 0 then
			giftCaption(body, {
				words = ("New card! %d more to"):format(view.steps - view.filled),
				reward = lastReward,
				position = UDim2.fromOffset(0, captionY),
				size = UDim2.new(1, 0, 0, captionH),
			})
		else
			giftCaption(body, {
				words = ("%d more to"):format(view.steps - view.filled),
				reward = lastReward,
				position = UDim2.fromOffset(0, captionY),
				size = UDim2.new(1, 0, 0, captionH),
			})
		end
		if text then
			caption(body, text, captionY, captionH, if errorNote then UI.Colors.Text else nil)
		end
	elseif state == "stamped" then
		stampedStatus(body, y, UDim2.new(1, 0, 0, footerH))
		giftCaption(body, {
			words = ("Next stamp tomorrow. %d more to"):format(view.steps - view.filled),
			reward = lastReward,
			position = UDim2.fromOffset(0, captionY),
			size = UDim2.new(1, 0, 0, captionH),
		})
	elseif state == "full" then
		statusLabel(body, "Full card!", UI.Colors.Accent, y, UDim2.new(1, 0, 0, footerH))
		caption(body, "New card tomorrow.", captionY, captionH)
	elseif state == "saving" then
		if narrow then
			tryAgain(body, UDim2.new(0.5, 0, 0, y), Vector2.new(0.5, 0))
			caption(body, "Saving is paused. Your stamps are safe.", y + 52, 40, UI.Colors.Text)
		else
			statusLabel(body, "Saving is paused", UI.Colors.Muted, y, UDim2.new(1, -176, 0, footerH))
			tryAgain(body, UDim2.new(1, 0, 0, y + (footerH - 44) / 2), Vector2.new(1, 0))
			caption(body, "Your stamps are safe.", captionY, captionH)
		end
	else
		statusLabel(body, "Finish 1 game", UI.Colors.Text, y, UDim2.new(1, 0, 0, footerH))
		caption(body, "to open today's gift.", captionY, captionH)
	end

	local title = panel:FindFirstChild("Title", true)
	if title then
		title.Text = if view.claimedToday then "Stamped today" else "Daily gift"
	end
	-- On a tall panel (portrait, tablet) the panel is only as tall as its content.
	if not compact then
		local constraint = panel:FindFirstChildOfClass("UISizeConstraint")
		if constraint then
			constraint.MaxSize = Vector2.new(G.PanelMax.X, math.min(G.PanelMax.Y, captionY + captionH + 46 + 24 + 12))
		end
	end
end

openPanel = function()
	if panelOpen then
		return
	end
	kit.closeOtherPanels() -- one panel at a time
	panelOpen = true
	claiming = false
	errorNote = false
	loadToken = os.clock()
	-- The one window (UI.window): the tilted title tab in magenta, the red Close, the body 52 px under the top.
	local frame, bodyFrame, title = UI.window(panelGui, "GiftPanel", G.PanelMax, { color = UI.windowColor("Gift"), onClose = closePanel })
	title.Text = "Daily gift"
	panel = frame
	panelBody = bodyFrame
	Sfx.play("BrickPop", 0.4)
	Net.event("GiftRequest"):FireServer() -- today's gift, even if a new day began while the server was up
	renderPanel()
	bodyFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if panelOpen then
			renderPanel()
		end
	end)
	task.delay(G.LoadTimeoutSeconds + 0.2, function()
		if panelOpen and not view then
			renderPanel()
		end
	end)
end

-- Cards -----------------------------------------------------------------------------------------------

local function showReady()
	kit.enqueue(function()
		-- It waited in the queue: if the gift was claimed or the panel opened meanwhile, the card is stale.
		if panelOpen or not (view and view.ready) then
			return 0
		end
		local frame = kit.card(60)
		kit.iconTile(frame, "gift", 44)
		UI.label({
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -(54 + 86 + CloseLayout.reserve(0)), 0.5, 0),
			Text = "Gift ready!",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			Parent = frame,
		})
		UI.label({
			Position = UDim2.new(0, 54, 0.5, 0),
			Size = UDim2.new(1, -(54 + 86 + CloseLayout.reserve(0)), 0.45, 0),
			Text = "Tap to open",
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			MinTextSize = 16,
			MaxTextSize = 16,
			Parent = frame,
		})
		gainLabel(
			frame,
			{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -CloseLayout.reserve(0), 0.5, 0), Size = UDim2.fromOffset(86, 32) }, -- left of the X
			"+" .. (if view then view.rewards[view.next] else G.Rewards[1]),
			26
		)
		-- Tapping the card opens the panel.
		local hit = UI.make("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 0, Parent = frame })
		hit.Activated:Connect(function()
			kit.removeToast()
			openPanel()
		end)
		UI.closeButton(frame, { inset = 0, onClick = kit.removeToast }) -- puts the toast away without opening the panel
		Sfx.play("Point", 0.4)
		bounceEntry()
		return G.ReadyToastSeconds
	end)
end

showClaimed = function(step: number, reward: number)
	kit.enqueue(function()
		local steps = if view then view.steps else G.Steps
		local lastStamp = step >= steps
		local frame = kit.card(if lastStamp then 96 else 72, nil, true)
		local pips = kit.makePips(frame, steps, 12, 4)
		pips.frame.Position = UDim2.fromOffset(0, 0)
		pips.set(step)
		UI.label({
			Position = UDim2.fromOffset(0, 18),
			Size = UDim2.new(1, -120, 0, if lastStamp then 34 else 28),
			Text = if lastStamp then "Full card!" else ("Stamp %d!"):format(step),
			TextColor3 = if lastStamp then UI.Colors.Accent else UI.Colors.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			MinTextSize = 16,
			MaxTextSize = if lastStamp then 26 else 20,
			Parent = frame,
		})
		if lastStamp then
			UI.label({
				Position = UDim2.new(0, 0, 1, -22),
				Size = UDim2.new(1, -120, 0, 20),
				Text = "New card tomorrow",
				Font = UI.BodyFont,
				TextColor3 = UI.Colors.Muted,
				TextXAlignment = Enum.TextXAlignment.Left,
				MinTextSize = 16,
				MaxTextSize = 16,
				Parent = frame,
			})
		else
			giftCaption(frame, {
				words = ("%d more to"):format(steps - step),
				reward = G.Rewards[steps],
				position = UDim2.new(0, 0, 1, -22),
				size = UDim2.new(1, -120, 0, 20),
				left = true,
			})
		end
		local gain = gainLabel(
			frame,
			{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(110, if lastStamp then 56 else 44) },
			if UI.reducedMotion() then ("+%d"):format(reward) else "+0",
			if lastStamp then 40 else 30
		)
		kit.closeOnTap(frame)
		task.spawn(function()
			local count = if UI.reducedMotion() then 1 else math.max(1, math.min(reward, 15))
			for k = 1, count do
				if not gain:IsDescendantOf(game) then
					return
				end
				if count > 1 then
					task.wait(M.RiseSeconds / count)
				end
				gain.Text = ("+%d"):format(math.floor(reward * k / count))
			end
			Sfx.play("Point", 0.4)
		end)
		return G.ClaimedToastSeconds
	end)
end

local function showRefusal(reason: string)
	kit.enqueue(function()
		local frame = kit.card(52)
		kit.iconTile(frame, "gift", 36)
		UI.label({
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.new(1, -44, 1, 0),
			Text = TOAST_REFUSALS[reason] or TOAST_REFUSALS.error,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 20,
			Parent = frame,
		})
		kit.closeOnTap(frame)
		return G.ReadyToastSeconds
	end)
end

-- What the server sends ---------------------------------------------------------------------------------

local function onState(msg: any)
	if type(msg) ~= "table" or type(msg.view) ~= "table" then
		return
	end
	view = msg.view
	claiming = false
	errorNote = false
	refreshEntry()
	if type(msg.claimed) == "table" then
		if panelOpen then
			slam = { step = msg.claimed.step, reward = msg.claimed.reward }
			heldCard = { step = msg.claimed.step, reward = msg.claimed.reward }
		else
			showClaimed(msg.claimed.step, msg.claimed.reward)
		end
	elseif msg.refused then
		Sfx.play("Denied", 0.5)
		if panelOpen then
			errorNote = msg.refused == "error" or msg.refused == "profile"
		else
			showRefusal(msg.refused)
		end
	elseif msg.becameReady and not panelOpen then
		showReady()
	end
	if panelOpen then
		renderPanel()
	end
end

-- Setup -----------------------------------------------------------------------------------------------------

-- Adds the Gift door and starts listening. `gui` is the ScreenGui the panel
-- lives in; `toastKit` is the quest toast kit (see Quests.start).
function Gift.start(_hud: ScreenGui, gui: ScreenGui, toastKit: any)
	if entry then
		return
	end
	kit = toastKit
	panelGui = gui
	-- The Gift door: a gift-box sticker, a "!" badge only while today's gift is ready (none once it is
	-- claimed). It appears after the player's first counted match.
	entry = Doors.add("gift", {
		name = "GiftButton",
		icon = "door_gift",
		present = false,
		onClick = function()
			if panelOpen then
				closePanel()
			else
				openPanel()
			end
		end,
	})

	Net.event("GiftState").OnClientEvent:Connect(onState)
	-- Ask once the profile has had time to load; the server also waits for it.
	task.delay(3, function()
		Net.event("GiftRequest"):FireServer()
	end)
end

-- Closes the gift panel (the goals panel calls this when it opens).
function Gift.closePanel()
	closePanel()
end

-- The HUD hides during a game; the panel closes with it.
function Gift.setHudVisible(visible: boolean)
	refreshEntry()
	if not visible then
		closePanel()
	end
end

return Gift
