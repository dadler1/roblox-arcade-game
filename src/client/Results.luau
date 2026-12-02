--!nonstrict
-- The results card (cards HUD3b and games-ui-overhaul GS1; docs/ui/games-ui-overhaul.md "Results"): a cabinet panel in the game's
-- identity colour with marquee bulbs along its top edge. Every rectangle comes from the pure shared/GameLayout.results, drawn
-- for three sizes and scaled to fit any screen (GameStage). In order: the game name, the title, the server's detail line, the hero
-- (a big gold ticket stub with "+6" beside a mini Spin! meter and its tag, "Earn 44" or "Ready!"), a line for a new best, a short note, and the buttons:
-- "Again" (primary) beside "Leave" (secondary) when a rematch is offered, otherwise "Done" (primary): chunky buttons, never ghost text. The
-- title row is the window family's (UI.titleTab, UI.closeButton). Earned tickets fly from the stub into the HUD's counter, and the
-- meter lights a dash for every five earned. There is no plus or shop link here (a gain, not a balance; decision D7).

local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local ArcadeKit = require(Shared.ArcadeKit)
local BestScores = require(Shared.BestScores)
local Config = require(Shared.Config)
local DoorLayout = require(Shared.DoorLayout)
local GameCopy = require(Shared.GameCopy)
local GameLayout = require(Shared.GameLayout)
local Net = require(Shared.Net)
local PoolLayout = require(Shared.PoolLayout)
local ResultSounds = require(Shared.ResultSounds)
local InviteRules = require(Shared.InviteRules)
local GameStage = require(script.Parent.GameStage)
local Haptics = require(script.Parent.Haptics)
local Invite = require(script.Parent.Invite)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local Results = {}

-- How many results cards are up (one at a time in play), so the tournament banner can step aside while one is (card ed225d).
local openCards = 0
local changedEvent = Instance.new("BindableEvent")
Results.changed = changedEvent.Event

function Results.isOpen(): boolean
	return openCards > 0
end

local C = UI.Colors

-- The panel's trim: an arcade game's identity colour, or the wood rim of a board game.
local function trimFor(gameType: string?): Color3
	return UI.GameColors[gameType or ""] or C.WoodRim
end

-- A frame or label placed by a layout rectangle, relative to the card's corner.
local function placeIn(object: GuiObject, rect: any, card: any)
	object.Position = UDim2.fromOffset(rect.x - card.x, rect.y - card.y)
	object.Size = UDim2.fromOffset(rect.w, rect.h)
end

-- opts: parent (a ScreenGui), msg (the MatchResult message), gameType, stub (the HUD's ticket stub, or
-- nil), before (the counter's value before this payout), paid (tickets that were bought), onLand, onClose. Returns the panel.
function Results.show(opts: { [string]: any }): Frame
	local msg = opts.msg
	local won = msg.tickets > 0
	if won then
		Haptics.tap("win") -- one light tap for a win (also under calm motion); a loss gets none
	end
	local kit = Config.UIKit
	local stageParts = GameStage.make(opts.parent)
	local fit = stageParts.stage:FindFirstChildOfClass("UIScale")
	local bestLine = BestScores.bestLine(msg.best)
	local note = GameCopy.shortNote(msg.note)
	-- The Mastery line goes under the note, so a finish after the pool is spent still shows what it earned (R-0048 AC4).
	local xpLine = PoolLayout.xpLine(msg.xp)
	local spentToday = msg.done == true and msg.tickets <= 0 -- never a "+0": the stub says Done
	-- R-0082: "Play again together" after a two-human match (the server sends the partner's name and id), and Invite when Roblox
	-- said this player may invite (a false or failed check hides it with no message).
	local together = if type(msg.together) == "table" then msg.together else nil
	local inviteShown = Invite.visible()
	local function lay(noteLines: number, withBest: boolean, offer: boolean?): any
		return GameLayout.results(stageParts.safe, {
			gain = msg.tickets,
			noteLines = noteLines,
			best = withBest,
			replay = msg.replay == true,
			together = if offer == nil then together ~= nil else offer,
			invite = inviteShown,
			header = true, -- the window family's title row: the lime tab with the game's name and the red X
			fit = true, -- as high as its content, with the meter's tag under the ring (R-0061)
			scale = if fit then fit.Scale else 1, -- the stage is scaled to fit: the X and the buttons stay 44 px on the glass (V4)
		})
	end
	-- What fits wins, in this order: the note and the Mastery line, then the Mastery line alone (what the finish earned matters
	-- more than a repeat of the pay note), then without the best line too. The card never lets text lie over the buttons.
	local noteText = if note and xpLine then note .. "\n" .. xpLine else note or xpLine
	local layout = lay((if note then 1 else 0) + (if xpLine then 1 else 0), bestLine ~= nil)
	if not layout.fits and note and xpLine then
		noteText = xpLine
		layout = lay(1, bestLine ~= nil)
	end
	if not layout.fits and bestLine ~= nil then
		bestLine = nil
		layout = lay(if noteText then 1 else 0, false)
	end
	local by, card = layout.by, layout.card

	local panel = UI.cabinetPanel(stageParts.stage, "Results", Vector2.new(card.w, card.h), { trim = trimFor(opts.gameType) })
	for _, child in panel:GetChildren() do
		if child:IsA("UIAspectRatioConstraint") or child:IsA("UISizeConstraint") or child.Name == "Content" then
			child:Destroy()
		end
	end
	panel.AnchorPoint = Vector2.zero
	panel.Position = UDim2.fromOffset(card.x, card.y)
	panel.Size = UDim2.fromOffset(card.w, card.h)
	panel.Destroying:Connect(stageParts.destroy) -- the stage goes with the card, however the card is removed
	openCards += 1
	changedEvent:Fire(true)
	panel.Destroying:Once(function()
		openCards -= 1
		changedEvent:Fire(openCards > 0)
	end)
	local closed = false
	local settled = false
	-- The payout is settled once: on the last landing, when the card closes early, or at once.
	local function settle()
		if settled then
			return
		end
		settled = true
		if opts.onLand then
			opts.onLand(1, 1)
		end
	end
	local withdraw: (() -> ())? = nil -- set while a "Play again together" vote is open: closing the card says no (D4)
	local function close()
		if closed then
			return
		end
		closed = true
		if withdraw then
			withdraw()
		end
		settle()
		if panel:IsDescendantOf(game) then
			panel:Destroy()
		end
		if opts.onClose then
			opts.onClose(panel)
		end
	end

	-- Marquee bulbs along the top edge; one lap when the card opens.
	local marquee = UI.bulbs(panel, { name = "MarqueeBulb", count = 10, shape = "row", spread = true, stroke = false, size = kit.BulbSize })
	placeIn(marquee.frame, by.ResultsBulbs, card)
	marquee.frame:SetAttribute("IntendedOverlap", GameLayout.Reasons.bulbs)
	marquee.set(10)
	task.defer(marquee.chase)

	local pop = UI.make("UIScale", { Scale = if UI.reducedMotion() then 1 else 0.6, Parent = panel })
	if not UI.reducedMotion() then
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	local function label(name: string, rect: any, props: { [string]: any })
		props.Name = name
		props.Parent = panel
		local made = UI.label(props)
		placeIn(made, rect, card)
		return made
	end
	-- The title row is the window family's: a lime tab with the game's name at the left and the red X at the right (the X leaves like
	-- Leave and Done do: the payout is settled once, then the card goes).
	local header = UI.make("Frame", { Name = "Header", BackgroundTransparency = 1, Active = false, Parent = panel })
	placeIn(header, by.Header, card)
	UI.titleTab(header, msg.game, UI.windowColor("Results"), { rightReserve = layout.tap - Config.UIKit.MinTap }).Name = "GameTab"
	UI.closeButton(header, { inset = 0, size = layout.tap, onClick = close })
	label("Title", by.Title, { Text = msg.title, TextColor3 = C.Accent, MaxTextSize = 26, MinTextSize = Config.UIKit.MinText })
	label("Detail", by.Detail, {
		Text = msg.detail or "",
		Font = UI.BodyFont,
		TextWrapped = true,
		TextScaled = false,
		TextSize = 16,
		MaxTextSize = 16,
		MinTextSize = Config.UIKit.MinText,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	-- The hero: the payout as a big ticket stub, and how close the next spin is.
	local stub = UI.ticketStub(panel, { name = "GainStub", size = "big", width = layout.stub.w, value = 0, prefix = "+", muted = not won })
	placeIn(stub.frame, by.Stub, card)
	stub.frame:SetAttribute("IntendedOverlap", GameLayout.Reasons.stub)

	-- The mini meter: the Spin! sticker in a ring of ten dashes, one per 5 earned tickets, with the HUD meter's tag under it.
	local before = opts.before or 0
	local paid = if opts.paid then opts.paid else 0
	local cost = Config.Wheels[1].cost
	local litBefore = ArcadeKit.spinLit(before, paid, cost, Config.Hud.SpinBulbs)
	local litAfter = ArcadeKit.spinLit(before + msg.tickets, paid, cost, Config.Hud.SpinBulbs)
	local meter = UI.make("Frame", { Name = "Meter", BackgroundTransparency = 1, Active = false, Parent = panel })
	placeIn(meter, by.Meter, card)
	meter:SetAttribute("IntendedOverlap", GameLayout.Reasons.meter)
	local wheel = UI.icon("door_spin", GameLayout.C.Results.ringIcon)
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromScale(0.5, 0.5)
	if wheel:IsA("TextLabel") then
		wheel.TextSize = GameLayout.C.Results.ringIcon - 4
	end
	wheel.Parent = meter
	local ring = UI.bulbs(meter, {
		name = "MeterDash",
		count = Config.Hud.SpinBulbs,
		shape = "ring",
		radius = GameLayout.C.Results.ringRadius,
		dash = Vector2.new(4, 8),
		startDegrees = Config.Doors.RingDegrees,
		litColor = UI.PlaceColors.Wheel,
		unlitColor = C.PanelLight,
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
	})
	ring.set(litBefore)
	local earnedAfter = math.max(0, before + msg.tickets - paid)
	-- The tag says the same words as the HUD's Spin! meter (DoorLayout.spinTag): what is still to earn, or that the spin is
	-- ready; it hides when the player can spin with bought tickets.
	local view = DoorLayout.spinTag(earnedAfter, cost, before + msg.tickets)
	if view then
		local spec = Config.Doors.SpinTag
		local pad = UDim.new(0, spec.Pad)
		local tag = UI.make("Frame", {
			Name = "MeterTag",
			BackgroundColor3 = if view.ready then C.Good else C.Ink,
			ZIndex = 2,
			Active = false,
			Parent = panel,
		}, {
			UI.corner(999),
			UI.stroke(C.Outline, 2),
			UI.make("UIPadding", { PaddingLeft = pad, PaddingRight = pad }),
			UI.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, spec.Gap),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		placeIn(tag, by.MeterCount, card)
		tag:SetAttribute("IntendedOverlap", GameLayout.Reasons.meterTag)
		if not view.ready then
			local icon = UI.icon("ticket", GameLayout.C.Results.meterCountText)
			icon.LayoutOrder = 1
			icon.ZIndex = 3
			for _, part in icon:GetDescendants() do
				if part:IsA("GuiObject") then
					part.ZIndex = 3 -- the Seat gui's ZIndexBehavior is Global: the drawn bars must be over the opaque tag
				end
			end
			icon.Parent = tag
		end
		UI.label({
			Name = "MeterCount",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, by.MeterCount.h),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = view.text,
			TextColor3 = if view.ready then C.OnGood else C.Text,
			TextScaled = false,
			TextSize = GameLayout.C.Results.meterCountText,
			TextWrapped = false, -- a count that is a hair too wide must never drop its last digit to a second line ("50/5")
			MaxTextSize = GameLayout.C.Results.meterCountText,
			MinTextSize = Config.UIKit.MinText,
			ZIndex = 3,
			Parent = tag,
		})
	end

	-- The sounds (R-0080): WinJingle or a soft LoseSting as the card opens (a spent pool plays none), a tick every few steps of the count,
	-- one catch when the tickets land. Calm motion keeps the open sound and the catch.
	local countSteps = if UI.reducedMotion() then 1 else math.min(msg.tickets, 20)
	local sounds = ResultSounds.plan({ tickets = msg.tickets, done = msg.done == true, steps = countSteps, reduced = UI.reducedMotion() })
	if sounds.open then
		Sfx.play(sounds.open.name, sounds.open.volume)
	end
	local caught = false
	local function playCatch()
		if sounds.catch and not caught then
			caught = true
			Sfx.play(sounds.catch.name, sounds.catch.volume)
		end
	end

	-- The count rolls up on the stub, the meter lights a dash at a time, then the tickets fly.
	task.spawn(function()
		if spentToday then
			local value = stub.frame:FindFirstChild("Value")
			if value then
				-- The stub's box is sized for "+6": the word shrinks to fit it (never under 16 px) instead of spilling over the meter.
				value.TextScaled = true
				UI.make("UITextSizeConstraint", { MaxTextSize = value.TextSize, MinTextSize = Config.UIKit.MinText, Parent = value })
				value.Text = PoolLayout.Copy.doneStub
			end
			return
		end
		local steps = countSteps
		local tickAt = table.create(steps + 1, false)
		for _, k in sounds.ticks do
			tickAt[k] = true
		end
		for k = 1, steps do
			if steps > 1 then
				task.wait(0.03)
			end
			if not stub.frame:IsDescendantOf(game) then
				return
			end
			stub.set(math.floor(msg.tickets * k / steps))
			if tickAt[k] then
				Sfx.play(sounds.tick.name, sounds.tick.volume, nil, { rise = true })
			end
		end
		stub.set(msg.tickets)
	end)
	task.spawn(function()
		if UI.reducedMotion() then
			ring.set(litAfter)
			return
		end
		for lit = litBefore + 1, litAfter do
			task.wait(0.06)
			if not meter:IsDescendantOf(game) then
				return
			end
			ring.set(lit)
		end
	end)
	if won and opts.stub and not UI.reducedMotion() then
		task.delay(0.4, function()
			if closed or not stub.frame:IsDescendantOf(game) then
				return -- closing the card already settled the payout
			end
			local n = UI.flyTickets(stub.frame, opts.stub, msg.tickets, function(i, total)
				if i >= total then
					playCatch()
					settle()
				elseif not settled and opts.onLand then
					opts.onLand(i, total)
				end
			end)
			if n == 0 then
				playCatch()
				settle()
			end
		end)
	else
		playCatch() -- reduced motion has no flight: the catch plays with the counter's new value
		settle() -- no flight (a loss, or reduced motion): the counter shows the new value in the same frame
	end

	-- A new personal best leads (no wording at all for a missed one); the note after it is the short form.
	if bestLine and by.Best then
		local best = label("Best", by.Best, { Text = bestLine, TextColor3 = C.Accent, MaxTextSize = 16, MinTextSize = Config.UIKit.MinText })
		if not UI.reducedMotion() then
			local bestPop = UI.make("UIScale", { Scale = 0.8, Parent = best })
			TweenService:Create(bestPop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	if noteText and by.Note then
		label(
			"Note",
			by.Note,
			{ Text = noteText, TextColor3 = C.Muted, Font = UI.BodyFont, TextWrapped = true, MaxTextSize = 16, MinTextSize = Config.UIKit.MinText }
		)
	end

	-- The buttons.
	local function button(rect: any, role: string, words: string, onClick: () -> (), icon: string?)
		local made = UI.chunkyButton(panel, { role = role, text = words, icon = icon, size = UDim2.fromOffset(rect.w, rect.h), onClick = onClick })
		made.Name = words
		placeIn(made, rect, card)
		return made
	end
	-- Invite (R-0082 D3): the last and smallest button. A tap opens Roblox's prompt (Invite.onTap, the only caller); the button
	-- then rests for the cooldown with no number on it. Nothing is paid or counted for inviting.
	local inviteButton: TextButton? = nil
	local function buildInvite(rect: any)
		if not rect then
			return
		end
		local made = button(rect, "secondary", GameCopy.results.invite, function()
			if Invite.onTap() then
				Sfx.play("BrickPop")
			end
		end, "invite")
		made.Name = "Invite"
		inviteButton = made
		local function rest()
			if made:IsDescendantOf(game) then
				UI.setButtonState(made, if Invite.ready() then "default" else "disabled")
			end
		end
		rest()
		local conn = Invite.promptChanged:Connect(function()
			rest()
			task.delay(Config.Invite.CooldownSeconds, rest)
		end)
		made.Destroying:Once(function()
			conn:Disconnect()
		end)
	end

	-- "Play again together" (R-0082 D4 to D9): a consent vote. My yes shows "Waiting for <name>" in calm violet; the partner's yes
	-- lights the face chip with a tick; both yes closes the card and the server seats the pair. Any no, a close, a walk away or the
	-- server's window ending shows Done on both cards. No countdown is shown.
	local voteOpen = together ~= nil
	local voteConn: RBXScriptConnection? = nil
	local playButton: TextButton? = nil
	local leaveButton: TextButton? = nil
	local tick: GuiObject? = nil
	local function endVoteHere()
		voteOpen = false
		withdraw = nil
		if voteConn then
			voteConn:Disconnect()
			voteConn = nil
		end
	end
	local function showDone()
		if not panel:IsDescendantOf(game) then
			return
		end
		endVoteHere()
		-- the row falls back to Done (and Invite), laid out by the card without the offer and kept at the same distance from the
		-- card's bottom edge
		local lines = if noteText then (if string.find(noteText, "\n", 1, true) then 2 else 1) else 0
		local after = lay(lines, bestLine ~= nil, false)
		local function placeFromBottom(object: GuiObject, rect: any)
			object.Position = UDim2.fromOffset(rect.x - after.card.x, card.h - (after.card.y + after.card.h - rect.y))
			object.Size = UDim2.fromOffset(rect.w, rect.h)
		end
		for _, old in { playButton, leaveButton, inviteButton } do
			if old then
				old:Destroy()
			end
		end
		playButton, leaveButton = nil, nil
		local done = UI.chunkyButton(panel, { role = "primary", text = GameCopy.results.done, onClick = close })
		done.Name = GameCopy.results.done
		placeFromBottom(done, after.by.Done)
		if after.by.Invite then
			buildInvite(after.by.Invite)
			if inviteButton then
				placeFromBottom(inviteButton, after.by.Invite)
			end
		end
	end
	local function buildChip(parent: TextButton)
		local K = GameLayout.C.Results
		-- the text stops short of the chip; the inner rim keeps its 4 px inset on the button's edge
		local pad = parent:FindFirstChildOfClass("UIPadding")
		local grow = 0
		if pad then
			grow = K.chipTextPad - pad.PaddingRight.Offset
			pad.PaddingRight = UDim.new(0, K.chipTextPad)
		end
		local rim = parent:FindFirstChild("Rim")
		if rim and rim:IsA("GuiObject") then
			rim.Size = rim.Size + UDim2.fromOffset(grow, 0)
		end
		local chip = UI.make("Frame", {
			Name = "PartnerChip",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, K.chipTextPad - K.chipRight, 0.5, 0), -- the padded box's right edge is chipTextPad in from the button's
			Size = UDim2.fromOffset(K.chip, K.chip),
			BackgroundColor3 = C.PanelLight,
			Active = false,
			ZIndex = parent.ZIndex + 1,
			Parent = parent,
		}, { UI.corner(999), UI.stroke(C.Outline, 2) })
		chip:SetAttribute("IntendedOverlap", "partner chip sits in the Play again button")
		local face = UI.make("ImageLabel", {
			Name = "Face",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ImageTransparency = 0.4, -- a faint face until the partner says yes
			Active = false,
			ZIndex = chip.ZIndex,
			Parent = chip,
		}, { UI.corner(999) })
		task.spawn(function()
			local ok, image = pcall(function()
				return game:GetService("Players"):GetUserThumbnailAsync(together.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			end)
			if ok and type(image) == "string" and face:IsDescendantOf(game) then
				face.Image = image
			end
		end)
		local mark = UI.icon("check", K.chipTick)
		mark.Name = "ReadyTick"
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.new(1, -2, 1, -2)
		mark.Visible = false
		mark:SetAttribute("IntendedOverlap", "ready mark on the partner chip")
		for _, part in mark:GetDescendants() do
			if part:IsA("GuiObject") then
				part.ZIndex = chip.ZIndex + 1
			end
		end
		mark.ZIndex = chip.ZIndex + 1
		mark.Parent = chip
		tick = mark
		return chip, face
	end

	if together then
		local chip, face
		local name = InviteRules.shortName(together.name)
		local voted = false -- one yes from this card: Activated still fires on an inactive button (review roblox 1)
		playButton = button(by.Play, "primary", GameCopy.results.playTogether, function()
			if voted or not voteOpen or not playButton then
				return
			end
			voted = true
			-- the swap is on the screen at once (optimistic); the server's "waiting" or "ended" follows
			Sfx.play("BrickPop")
			playButton:SetAttribute("Label", nil)
			playButton.Text = GameCopy.waitingFor(name)
			playButton:SetAttribute("Role", "secondary")
			playButton.BackgroundColor3 = C.Secondary
			playButton.TextColor3 = C.White
			playButton.Active = false
			Net.event("PlayTogether"):FireServer(true)
		end)
		local made = playButton :: TextButton
		made.Name = "Play"
		chip, face = buildChip(made)
		leaveButton = button(by.Leave, "secondary", GameCopy.results.leave, close)
		withdraw = function()
			endVoteHere()
			Net.event("PlayTogether"):FireServer(false)
		end
		voteConn = Net.event("PlayTogether").OnClientEvent:Connect(function(update)
			local state = type(update) == "table" and update.state or nil
			if not voteOpen then
				return
			end
			if state == "partnerReady" then
				face.ImageTransparency = 0
				if tick then
					tick.Visible = true
				end
				Sfx.play("Equip", 0.6) -- a soft pop (the coin "Point" is kept off the results card, R-0080)
				if not UI.reducedMotion() then
					local chipPop = UI.make("UIScale", { Scale = 0.7, Parent = chip })
					TweenService:Create(chipPop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			elseif state == "start" then
				endVoteHere()
				Sfx.play("Collect")
				close()
			elseif state == "ended" then
				showDone()
			end
		end)
		-- A failsafe only: the server always ends the vote inside its window; a lost message cannot hold the card for ever.
		task.delay(Config.PlayTogether.Seconds + 3, function()
			if voteOpen and not closed then
				showDone()
			end
		end)
	elseif msg.replay then
		button(by.Again, "primary", GameCopy.results.again, function()
			close()
			Net.event("PlayAgain"):FireServer()
		end)
		button(by.Leave, "secondary", GameCopy.results.leave, close)
	else
		button(by.Done, "primary", GameCopy.results.done, close)
	end
	buildInvite(by.Invite)
	panel.Destroying:Once(function()
		if withdraw then
			withdraw() -- a newer card or a new match took this card's place
		end
	end)

	-- The card closes itself ResultsSeconds after it opened, but it waits while a vote is open or the Roblox invite prompt is open
	-- (Decisions 2026-12-02), and then closes ResultsSeconds after that ends.
	local closeAt = os.clock() + Config.Hud.ResultsSeconds
	task.spawn(function()
		while not closed and panel:IsDescendantOf(game) do
			task.wait(0.25)
			if voteOpen or Invite.isPromptOpen() then
				closeAt = os.clock() + Config.Hud.ResultsSeconds
			elseif os.clock() >= closeAt then
				close()
			end
		end
	end)
	return panel
end

return Results
