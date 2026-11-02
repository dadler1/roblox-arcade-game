--!nonstrict
-- The results card (card HUD3b, docs/ui/hud-overhaul.md "Results card"): a cabinet panel in the
-- game's identity colour with ten marquee bulbs along its top edge. In order: the game name, the
-- title, the server's detail line, the hero (a big gold ticket stub with "+6" beside a mini Spin!
-- meter), a line for a new best, and the buttons. Earned tickets fly from the stub into the HUD's
-- counter, and the meter lights a dash for every five earned.

local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local ArcadeKit = require(Shared.ArcadeKit)
local BestScores = require(Shared.BestScores)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local Results = {}

local C = UI.Colors

-- The panel's trim: an arcade game's identity colour, or the wood rim of a board game.
local function trimFor(gameType: string?): Color3
	return UI.GameColors[gameType or ""] or C.WoodRim
end

-- opts: parent (a ScreenGui), msg (the MatchResult message), gameType, stub (the HUD's ticket stub, or
-- nil), before (the counter's value before this payout), onClose. Returns the panel.
function Results.show(opts: { [string]: any }): Frame
	local msg = opts.msg
	local won = msg.tickets > 0
	local kit = Config.UIKit
	local panel, _, _, parts = UI.cabinetPanel(opts.parent, "Results", Vector2.new(400, 290), { trim = trimFor(opts.gameType), aspect = 400 / 290 })
	local content = parts.content
	-- Phone landscape: 16 px right of centre, clear of the left edge (card C1).
	if opts.parent.AbsoluteSize.Y < kit.CompactHeight then
		panel.Position = UDim2.new(0.5, Config.Hud.ResultsShiftCompact, 0.5, 0)
	end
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
	local function close()
		if closed then
			return
		end
		closed = true
		settle()
		if panel.Parent then
			panel:Destroy()
		end
		if opts.onClose then
			opts.onClose(panel)
		end
	end

	-- Ten marquee bulbs along the top edge; one lap when the card opens.
	local marquee = UI.bulbs(panel, {
		name = "MarqueeBulb",
		count = 10,
		shape = "row",
		spread = true,
		stroke = false,
		size = kit.BulbSize,
		position = UDim2.fromOffset(24, 6),
	})
	marquee.frame.Size = UDim2.new(1, -48, 0, kit.BulbSize)
	marquee.set(10)
	task.defer(marquee.chase)

	local pop = UI.make("UIScale", { Scale = if UI.reducedMotion() then 1 else 0.6, Parent = panel })
	if not UI.reducedMotion() then
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	UI.label({
		Name = "Game",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 8),
		Text = msg.game,
		TextColor3 = C.Muted,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		MinTextSize = 16,
		Parent = content,
	})
	UI.label({
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.fromOffset(0, 26),
		Text = msg.title,
		TextColor3 = C.Accent,
		MaxTextSize = 26,
		MinTextSize = 16,
		Parent = content,
	})
	UI.label({
		Name = "Detail",
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 60),
		Text = msg.detail,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		MinTextSize = 16,
		Parent = content,
	})

	-- The hero: the payout as a big ticket stub, and how close the next spin is.
	local hero = UI.make(
		"Frame",
		{ Name = "Hero", Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1, Active = false, Parent = content }
	)
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = hero,
	})
	local stub = UI.ticketStub(hero, { name = "GainStub", size = "big", value = 0, prefix = "+", muted = not won })
	stub.frame.LayoutOrder = 1

	-- The mini meter: the Spin! sticker in a ring of ten dashes, one per 5 earned tickets.
	local before = opts.before or 0
	local paid = if opts.paid then opts.paid else 0
	local cost = Config.Wheels[1].cost
	local litBefore = ArcadeKit.spinLit(before, paid, cost, Config.Hud.SpinBulbs)
	local litAfter = ArcadeKit.spinLit(before + msg.tickets, paid, cost, Config.Hud.SpinBulbs)
	local meter =
		UI.make("Frame", { Name = "Meter", LayoutOrder = 2, Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Active = false, Parent = hero })
	local wheel = UI.icon("door_spin", 36)
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromScale(0.5, 0.5)
	if wheel:IsA("TextLabel") then
		wheel.TextSize = 32
	end
	wheel.Parent = meter
	local ring = UI.bulbs(meter, {
		name = "MeterDash",
		count = Config.Hud.SpinBulbs,
		shape = "ring",
		radius = 27,
		dash = Vector2.new(4, 8),
		startDegrees = Config.Doors.RingDegrees,
		litColor = UI.PlaceColors.Wheel,
		unlitColor = C.PanelLight,
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
	})
	ring.set(litBefore)

	-- The count rolls up on the stub, the meter lights a dash at a time, then the tickets fly.
	task.spawn(function()
		local steps = if UI.reducedMotion() then 1 else math.min(msg.tickets, 20)
		for k = 1, steps do
			if steps > 1 then
				task.wait(0.03)
			end
			if not stub.frame.Parent then
				return
			end
			stub.set(math.floor(msg.tickets * k / steps))
		end
		stub.set(msg.tickets)
		if won then
			Sfx.play("Point", 0.6, 1.2)
		end
	end)
	task.spawn(function()
		if UI.reducedMotion() then
			ring.set(litAfter)
			return
		end
		for lit = litBefore + 1, litAfter do
			task.wait(0.06)
			if not meter.Parent then
				return
			end
			ring.set(lit)
		end
	end)
	if won and opts.stub and not UI.reducedMotion() then
		task.delay(0.4, function()
			if closed or not stub.frame.Parent then
				return -- closing the card already settled the payout
			end
			local n = UI.flyTickets(stub.frame, opts.stub, msg.tickets, function(i, total)
				if i >= total then
					settle()
				elseif not settled and opts.onLand then
					opts.onLand(i, total)
				end
			end)
			if n == 0 then
				settle()
			end
		end)
	else
		settle() -- no flight (a loss, or reduced motion): the counter shows the new value in the same frame
	end

	-- A new personal best leads the note line (no wording at all for a missed one).
	local note = msg.note
	local bestLine = BestScores.bestLine(msg.best)
	if bestLine then
		local gold = ('<font color="#%s">%s</font>'):format(C.Accent:ToHex(), bestLine)
		note = if note then gold .. "\n" .. note else gold
	end
	if note then
		local noteLabel = UI.label({
			Name = "Note",
			Position = UDim2.fromOffset(0, 160),
			Size = UDim2.new(1, 0, 0, 32),
			Text = note,
			TextColor3 = C.Muted,
			RichText = bestLine ~= nil,
			Font = UI.BodyFont,
			TextWrapped = true,
			MinTextSize = 16,
			MaxTextSize = 16,
			Parent = content,
		})
		if bestLine and not UI.reducedMotion() then
			local notePop = UI.make("UIScale", { Scale = 0.8, Parent = noteLabel })
			TweenService:Create(notePop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end

	-- The buttons.
	if msg.replay then
		UI.chunkyButton(content, {
			role = "primary",
			text = "Play again",
			anchorPoint = Vector2.new(0, 1),
			position = UDim2.fromScale(0, 1),
			size = UDim2.new(0.56, 0, 0, 52),
			onClick = function()
				close()
				Net.event("PlayAgain"):FireServer()
			end,
		})
		UI.chunkyButton(content, {
			role = "quiet",
			text = "Leave",
			anchorPoint = Vector2.new(1, 1),
			position = UDim2.fromScale(1, 1),
			size = UDim2.new(0.38, 0, 0, 52),
			onClick = close,
		})
	else
		UI.chunkyButton(content, {
			role = "primary",
			text = "OK",
			anchorPoint = Vector2.new(0.5, 1),
			position = UDim2.fromScale(0.5, 1),
			size = UDim2.new(0.4, 0, 0, 52),
			onClick = close,
		})
	end
	task.delay(8, close)
	return panel
end

return Results
