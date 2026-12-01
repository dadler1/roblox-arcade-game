--!nonstrict
-- One HUD door (docs/ui/hud-doors.md): a filled sticker of the thing itself with a word
-- under it and nothing behind it. The hit box is a transparent button of fixed size; only
-- the art squashes. A touch held for HoldSeconds shows the door's name and cancels the tap,
-- a mouse resting on it shows the name too. Badges (a count, "!", a tick, a lock) sit on the
-- art. Nothing here moves at rest.

local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local DoorLayout = require(game.ReplicatedStorage.Shared.DoorLayout)
local GateClock = require(game.ReplicatedStorage.Shared.GateClock)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local Door = {}

local C = UI.Colors

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function tween(object: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props):Play()
end

-- opts: id, name (the instance name), icon (an Icons key), word (shown under the door, or nil), label
-- (the hold and hover name), primary (Spin!: bigger, with a ring of dashes), kind ("primary", "big" for Gift and
-- Goals, or the default top-row size), onClick. The word always sits at the bottom of the hit box, so doors that
-- share a bottom edge share a baseline.
-- Returns { frame, layout(slot, spec), setBadge(kind, value), setEnabled(on), setWord(text),
-- ring, hop(), showLabel(), hideLabel() }; `ring` is the dash ring (Spin! only).
function Door.new(parent: Instance, opts: { [string]: any }): any
	local D = Config.Doors
	local primary = opts.primary == true
	local kind = opts.kind or (if primary then "primary" else "top")
	local enabled = true
	local spec = D.Phone
	local api: any = {}

	local hit = UI.make("TextButton", {
		Name = opts.name or "Door",
		Text = "",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(spec.w, spec.h),
		Parent = parent,
	})
	hit:SetAttribute("DoorId", opts.id)
	api.frame = hit

	-- The art: everything that squashes, hops and tilts.
	local art = UI.make("Frame", {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Active = false,
		Parent = hit,
	})
	local artScale = UI.make("UIScale", { Parent = art })
	-- A drawn sticker (the Claw! door, R-0074) is a Frame of bars sized at build time: it is drawn again at each device's size.
	local stickerPx = spec.sticker
	local function makeSticker(size: number)
		local made = UI.icon(opts.icon, size)
		made.Name = "Sticker"
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 0.5)
		made.Parent = art
		return made
	end
	local sticker = makeSticker(spec.sticker)

	if primary then
		-- The meter: 10 dashes around the wheel, one per 5 earned tickets (client/Doors fills it).
		api.ring = UI.bulbs(hit, {
			name = "SpinDash",
			count = Config.Hud.SpinBulbs,
			shape = "ring",
			radius = spec.ringRadius,
			dash = Vector2.new(spec.dashW, spec.dashL),
			startDegrees = D.RingDegrees,
			litColor = UI.PlaceColors.Wheel,
			unlitColor = C.PanelLight, -- an empty meter still reads on the world behind it
		})
		api.ring.frame.AnchorPoint = Vector2.new(0.5, 0.5)
		api.ring.frame.ZIndex = 2
	end

	local word = nil
	if opts.word then
		word = UI.make("TextLabel", {
			Name = "Word",
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Font = UI.Font,
			Text = opts.word,
			TextColor3 = C.Text,
			TextSize = spec.font,
			Active = false,
			Parent = hit,
		}, { UI.make("UIStroke", { Color = C.Outline, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }) })
	end

	-- The badge: a Badge-red circle with a count or "!", a Good tick, or an Ink lock. Built the first
	-- time a door needs one, so a door without a badge costs nothing.
	local badge: any, badgeScale: any, badgeText: any = nil, nil, nil
	local ticks: { Frame } = {} -- Goals: the three drawn checks (see setTicks)
	local badgeTick: any = nil -- the drawn tick of a "tick" badge, or the drawn padlock of a "lock" badge (never a text glyph)
	-- The art box, the sticker, the word box height and the word size for this door's kind at a device's sizes.
	local function dims(d: any): (number, number, number, number)
		if kind == "primary" then
			return d.pArt, d.pSticker, d.pWordH, d.pFont
		elseif kind == "big" then
			return d.bArt, d.bSticker, d.bWordH, d.bFont
		end
		return d.art, d.sticker, d.wordH, d.font
	end
	local function placeBadge()
		if badge then
			local box = dims(spec)
			badge.Size = UDim2.fromOffset(spec.badge, spec.badge)
			badge.Position = UDim2.fromOffset(hit.Size.X.Offset / 2 + box / 2 + 4, -4)
			badgeText.TextSize = math.max(Config.UIKit.MinText, spec.badge - 6)
			if badgeTick then
				badgeTick:Destroy()
				badgeTick = nil
			end
			if badge:GetAttribute("Kind") == "tick" then
				local px = math.floor(spec.badge * Config.Doors.TickShare + 0.5)
				badgeTick = DrawnIcons.draw(badge, "tick", px, C.White, { outline = C.Outline })
				badgeTick.AnchorPoint = Vector2.new(0.5, 0.5)
				badgeTick.Position = UDim2.fromScale(0.5, 0.5)
				badgeTick.ZIndex = 6
				for _, part in badgeTick:GetDescendants() do
					if part:IsA("GuiObject") then
						part.ZIndex = 6 -- the HUD's ZIndexBehavior is Global: the bars must sit above the badge (5)
					end
				end
			end
			if badge:GetAttribute("Kind") == "lock" then
				local px = math.floor(spec.badge * Config.Doors.TickShare + 0.5)
				badgeTick = DrawnIcons.draw(badge, "lock", px, C.White, { accent = C.Ink })
				badgeTick.AnchorPoint = Vector2.new(0.5, 0.5)
				badgeTick.Position = UDim2.fromScale(0.5, 0.5)
				badgeTick.ZIndex = 6
				for _, part in badgeTick:GetDescendants() do
					if part:IsA("GuiObject") then
						part.ZIndex = 6
					end
				end
			end
		end
	end
	local function buildBadge()
		if badge then
			return
		end
		badge = UI.make("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = C.Badge,
			Visible = false,
			ZIndex = 5,
			Active = false,
			Parent = hit,
		}, { UI.corner(99), UI.stroke(C.Outline, 2) })
		badge:SetAttribute("IntendedOverlap", "a badge sits on the sticker")
		badgeScale = UI.make("UIScale", { Parent = badge })
		badgeText = UI.make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = UI.Font,
			TextColor3 = C.White,
			Text = "",
			TextSize = 16,
			ZIndex = 6,
			Parent = badge,
		})
		badgeText:SetAttribute("IntendedOverlap", "a badge sits on the sticker")
		placeBadge()
	end

	-- The name pill (hold, hover): made the first time it is needed. A door has one only if Config.Doors.Labels (or opts.label)
	-- gives it a name that says more than its word (Daniel, 2026-11-03: the ones that repeated the word were noise).
	local pill: any = nil
	local pillToken = 0
	local function labelText(): string?
		return D.Labels[opts.id] or opts.label
	end
	function api.showLabel()
		local text = labelText()
		if not text then
			return
		end
		pillToken += 1
		if not pill then
			pill = UI.make("Frame", {
				Name = "NamePill",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 1, 4),
				Size = UDim2.fromOffset(0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = C.Ink,
				BackgroundTransparency = 0.1,
				ZIndex = 8,
				Active = false,
				Parent = hit,
			}, {
				UI.corner(10),
				UI.stroke(C.Outline, 2),
				UI.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
			})
			UI.make("TextLabel", {
				Size = UDim2.fromOffset(0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Font = UI.Font,
				Text = text,
				TextColor3 = C.Text,
				TextSize = Config.UIKit.MinText,
				ZIndex = 9,
				Parent = pill,
			})
		end
		pill.Visible = true
		-- under the door, or above it when there is no room below (the bottom doors), and never past a side of the screen
		task.defer(function()
			local gui = hit:FindFirstAncestorOfClass("ScreenGui")
			if not pill or not pill.Visible or not gui then
				return
			end
			local screen = gui.AbsoluteSize
			local at, across = hit.AbsolutePosition - gui.AbsolutePosition, hit.AbsoluteSize
			local above = at.Y + across.Y + 4 + pill.AbsoluteSize.Y > screen.Y - 4
			local centre = at.X + across.X / 2
			local half = pill.AbsoluteSize.X / 2
			local shift = math.clamp(centre, 4 + half, screen.X - 4 - half) - centre
			pill.AnchorPoint = Vector2.new(0.5, if above then 1 else 0)
			pill.Position = UDim2.new(0.5, shift, if above then 0 else 1, if above then -4 else 4)
		end)
	end
	function api.hideLabel(afterSeconds: number?)
		pillToken += 1
		local token = pillToken
		local function hide()
			if token == pillToken and pill then
				pill.Visible = false
			end
		end
		if afterSeconds and afterSeconds > 0 then
			task.delay(afterSeconds, hide)
		else
			hide()
		end
	end

	-- Where everything sits for a slot (a hit box position and size) at a device's door sizes.
	function api.layout(slot: { pos: Vector2, size: Vector2 }, d: any)
		spec = d
		hit.Position = UDim2.fromOffset(slot.pos.X, slot.pos.Y)
		hit.Size = UDim2.fromOffset(slot.size.X, slot.size.Y)
		local box, px, wordH, font = dims(d)
		art.Position = UDim2.fromOffset(slot.size.X / 2, box / 2)
		art.Size = UDim2.fromOffset(box, box)
		if sticker:IsA("Frame") then
			if px ~= stickerPx then
				sticker:Destroy()
				stickerPx = px
				sticker = makeSticker(px)
				UI.fadeIcon(sticker, if enabled then 0 else 0.55) -- the redrawn sticker keeps the disabled fade (review 2026-11-30)
			end
		else
			sticker.Size = UDim2.fromOffset(px, px)
		end
		if sticker:IsA("TextLabel") then
			sticker.TextSize = math.max(px - 4, Config.UIKit.MinText)
		end
		if word then
			word.Position = UDim2.new(0.5, 0, 0, slot.size.Y - wordH)
			word.Size = UDim2.new(1, 8, 0, wordH)
			word.TextSize = font
		end
		if api.ring then
			api.ring.frame.Position = UDim2.fromOffset(slot.size.X / 2, box / 2)
			for _, dash in api.ring.bulbs do
				dash.Size = UDim2.fromOffset(d.dashW, d.dashL)
			end
		end
		placeBadge()
		if #ticks > 0 then
			api.drawTicks()
		end
		if api.meterTag then
			api.placeMeter()
		end
	end
	api.layout({ pos = Vector2.zero, size = Vector2.new(spec.w, spec.h) }, spec)

	-- Badges ---------------------------------------------------------------------------
	-- kind: nil (none), "count" (value 1-9, then 9+), "bang" ("!"), "tick" (done) or "lock".
	function api.setBadge(badgeKind: string?, value: number?)
		if not badgeKind then
			if badge then
				badge.Visible = false
			end
			return
		end
		buildBadge()
		local was = badge.Visible
		badge.Visible = true
		badge:SetAttribute("Kind", badgeKind)
		placeBadge() -- a tick badge draws its check, any other kind takes it away
		if badgeKind == "tick" then
			badge.BackgroundColor3 = C.Good
			badgeText.Text = ""
		elseif badgeKind == "lock" then
			badge.BackgroundColor3 = C.Ink
			badgeText.Text = "" -- the padlock is drawn (placeBadge)
			badgeText.TextColor3 = C.White
		else
			badge.BackgroundColor3 = C.Badge
			badgeText.Text = if badgeKind == "bang" then "!" else (if (value or 0) > 9 then "9+" else tostring(value or 0))
			badgeText.TextColor3 = C.White
		end
		if not was and not UI.reducedMotion() then
			badgeScale.Scale = 0
			tween(badgeScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			badgeScale.Scale = 1
		end
	end

	-- Goals: a green tick over each of the clipboard's three boxes for each goal done today. The ticks
	-- are placed for the sticker PNG; until it is uploaded (the emoji stands in) a small Good count
	-- badge says the same.
	local count: any = nil
	local countText: any = nil
	-- (Re)draws the three checks at a fifth of the sticker across, above the sticker (the HUD's ZIndexBehavior is Global).
	function api.drawTicks()
		local px = math.floor(sticker.AbsoluteSize.X * 0.2 + 0.5)
		if px < 8 then
			px = math.floor((if kind == "primary" then spec.pSticker elseif kind == "big" then spec.bSticker else spec.sticker) * 0.2 + 0.5)
		end
		for _, tick in ticks do
			tick:ClearAllChildren()
			local drawn = DrawnIcons.draw(tick, "tick", px, C.Good, { outline = C.Outline })
			drawn.AnchorPoint = Vector2.new(0.5, 0.5)
			drawn.Position = UDim2.fromScale(0.5, 0.5)
			drawn.ZIndex = 4
			for _, part in drawn:GetDescendants() do
				if part:IsA("GuiObject") then
					part.ZIndex = 4
				end
			end
		end
	end
	function api.setTicks(done: number)
		if sticker:IsA("ImageLabel") then
			if #ticks == 0 then
				for i = 1, 3 do
					-- The boxes sit at x 0.41 and y 0.42, 0.57, 0.71 of the sticker (docs/ui/hud-doors.md). Each tick is the drawn
					-- bold check (a text glyph was thin), redrawn at the sticker's size by drawTicks.
					ticks[i] = UI.make("Frame", {
						Name = "GoalTick",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.41, 0.42 + (i - 1) * 0.145),
						Size = UDim2.fromScale(0.2, 0.2),
						BackgroundTransparency = 1,
						ZIndex = 3,
						Active = false,
						Parent = sticker,
					})
				end
				api.drawTicks()
			end
			for i, tick in ticks do
				tick.Visible = i <= done
			end
		else
			if not count then
				count = UI.make("Frame", {
					Name = "GoalCount",
					AnchorPoint = Vector2.new(0, 0),
					Size = UDim2.fromOffset(22, 22),
					Position = UDim2.new(0, 0, 0, -2),
					BackgroundColor3 = C.Good,
					ZIndex = 5,
					Active = false,
					Parent = hit,
				}, { UI.corner(99), UI.stroke(C.Outline, 2) })
				countText = UI.make("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Font = UI.Font,
					TextColor3 = C.OnGood,
					TextSize = Config.UIKit.MinText,
					ZIndex = 6,
					Parent = count,
				})
			end
			count.Visible = done > 0
			countText.Text = tostring(done)
		end
	end

	-- Spin!: the meter tag on the wheel's lower edge, inside the art, so the word under the door stays on the shared baseline.
	-- It says what is still to earn (with a ticket icon) or that the spin is ready (DoorLayout.spinTag, R-0060).
	local meter: any = nil -- what the tag shows ({ text, ready }), nil when it hides
	function api.placeMeter()
		local tag = api.meterTag
		tag.Visible = meter ~= nil
		if not meter then
			return
		end
		tag.Size = UDim2.fromOffset(0, spec.tagH)
		tag.Position = UDim2.new(0.5, 0, 0, DoorLayout.spinTagY(spec))
		tag.BackgroundColor3 = if meter.ready then C.Good else C.Ink
		local old = tag:FindFirstChild("Icon")
		if old then
			old:Destroy()
		end
		if not meter.ready then
			local icon = UI.icon("ticket", spec.tagIcon)
			icon.Name = "Icon"
			icon.LayoutOrder = 1
			icon.ZIndex = 5
			for _, part in icon:GetDescendants() do
				if part:IsA("GuiObject") then
					part.ZIndex = 5 -- the HUD's ZIndexBehavior is Global
				end
			end
			icon.Parent = tag
		end
		tag.Label.Text = meter.text
		tag.Label.TextSize = spec.tagText
		tag.Label.Size = UDim2.fromOffset(0, spec.tagH)
		tag.Label.TextColor3 = if meter.ready then C.OnGood else C.Text
	end
	function api.setMeter(view: { text: string, ready: boolean }?)
		meter = view
		if not api.meterTag then
			if not view then
				return
			end
			local pad = UDim.new(0, D.SpinTag.Pad)
			api.meterTag = UI.make("Frame", {
				Name = "MeterTag",
				AnchorPoint = Vector2.new(0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				ZIndex = 4,
				Active = false,
				Parent = hit,
			}, {
				UI.corner(999),
				UI.stroke(C.Outline, 2),
				UI.make("UIPadding", { PaddingLeft = pad, PaddingRight = pad }),
				UI.make("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, D.SpinTag.Gap),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				UI.make("TextLabel", {
					Name = "Label",
					LayoutOrder = 2,
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					Font = UI.Font,
					ZIndex = 5,
					Active = false,
				}),
			})
			api.meterTag:SetAttribute("IntendedOverlap", "the count sits on the claw's lower edge")
		end
		api.placeMeter()
	end

	function api.setEnabled(on: boolean)
		enabled = on
		if sticker:IsA("Frame") then
			UI.fadeIcon(sticker, if on then 0 else 0.55)
		elseif sticker:IsA("ImageLabel") then
			sticker.ImageTransparency = if on then 0 else 0.55
		else
			sticker.TextTransparency = if on then 0 else 0.55
		end
		if word then
			word.TextColor3 = if on then C.Text else C.Muted
		end
	end

	function api.setWord(text: string?)
		if word then
			word.Text = text or ""
			word.Visible = text ~= nil
		end
	end

	-- A soft halo that breathes behind the art while `on` (Spin! when a spin is affordable): a disc that grows and fades back every
	-- Config.Doors.PulseSeconds (about 0.6 Hz, nothing quick), none with reduced motion. Off removes it at once.
	local glow: Frame? = nil
	local pulseToken = 0
	local pulsing = false
	function api.setPulse(on: boolean)
		local want = on and not UI.reducedMotion()
		if want == pulsing then
			return -- already as asked: do not restart the loop (it would jump)
		end
		pulsing = want
		pulseToken += 1
		local token = pulseToken
		if not want then
			if glow then
				glow.Visible = false
			end
			return
		end
		local box = dims(spec)
		if not glow then
			local made = UI.make("Frame", {
				Name = "Glow",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = UI.PlaceColors.Wheel,
				ZIndex = 0,
				Active = false,
				Parent = art,
			}, { UI.corner(999) })
			made:SetAttribute("IntendedOverlap", "the halo breathes behind the claw")
			glow = made
		end
		local halo = glow :: Frame
		halo.Visible = true
		halo.Size = UDim2.fromOffset(box * D.PulseSmall, box * D.PulseSmall)
		halo.BackgroundTransparency = D.PulseFaint
		task.spawn(function()
			while token == pulseToken and hit:IsDescendantOf(game) do
				local inBox = dims(spec)
				if GateClock.frozen() then -- a capture: the halo rests at its small size
					halo.Size = UDim2.fromOffset(inBox * D.PulseSmall, inBox * D.PulseSmall)
					halo.BackgroundTransparency = D.PulseFaint
					task.wait(D.PulseSeconds / 2)
					continue
				end
				tween(halo, D.PulseSeconds / 2, {
					Size = UDim2.fromOffset(inBox * D.PulseBig, inBox * D.PulseBig),
					BackgroundTransparency = D.PulseSoft,
				}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(D.PulseSeconds / 2)
				if token ~= pulseToken then
					break
				end
				tween(halo, D.PulseSeconds / 2, {
					Size = UDim2.fromOffset(inBox * D.PulseSmall, inBox * D.PulseSmall),
					BackgroundTransparency = D.PulseFaint,
				}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(D.PulseSeconds / 2)
			end
		end)
	end

	-- A short hop, three times (Gift and Goals when something is waiting). Not with reduced motion.
	function api.hop()
		if UI.reducedMotion() then
			return
		end
		task.spawn(function()
			for _ = 1, 3 do
				if not hit:IsDescendantOf(game) then
					return
				end
				tween(art, 0.15, { Position = art.Position - UDim2.fromOffset(0, 6) })
				task.wait(0.15)
				tween(art, 0.15, { Position = art.Position + UDim2.fromOffset(0, 6) }, Enum.EasingStyle.Bounce)
				task.wait(0.15)
			end
		end)
	end

	-- Input: press squashes the art, a hold shows the name and cancels the tap -------------
	local pressed, held = false, false
	local pressId = 0
	local function squash(down: boolean)
		if UI.reducedMotion() then
			return
		end
		if down then
			tween(artScale, 0.06, { Scale = D.PressScale })
			tween(art, 0.06, { Position = UDim2.new(art.Position.X.Scale, art.Position.X.Offset, art.Position.Y.Scale, art.Position.Y.Offset + D.PressDrop) })
		else
			tween(artScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(art, 0.16, { Position = UDim2.new(art.Position.X.Scale, art.Position.X.Offset, art.Position.Y.Scale, art.Position.Y.Offset - D.PressDrop) })
		end
	end
	hit.InputBegan:Connect(function(input)
		if not isPress(input) or pressed then
			return
		end
		pressed, held = true, false
		pressId += 1
		local id = pressId
		Sfx.play("BrickPop", D.TapVolume)
		squash(true)
		if input.UserInputType ~= Enum.UserInputType.Touch or not labelText() then
			return -- a mouse shows the name on hover instead; only a touch has a hold, and only a door with a name
		end
		task.delay(D.HoldSeconds, function()
			if pressed and pressId == id then
				held = true
				Sfx.play("BrickPop", 0.1, 1.6)
				api.showLabel()
			end
		end)
	end)
	hit.InputEnded:Connect(function(input)
		if not isPress(input) or not pressed then
			return
		end
		pressed = false
		squash(false)
		if held then
			api.hideLabel(D.LabelStaySeconds)
		end
	end)
	-- A mouse: the art grows and tilts, and the name shows after a moment.
	local hoverId = 0
	hit.MouseEnter:Connect(function()
		if UI.reducedMotion() then
			Sfx.play("BrickPop", 0.12, 1.5)
		else
			Sfx.play("BrickPop", 0.12, 1.5)
			tween(artScale, 0.12, { Scale = D.HoverScale })
			tween(art, 0.12, { Rotation = D.HoverTilt })
		end
		hoverId += 1
		local id = hoverId
		if not labelText() then
			return
		end
		task.delay(D.HoverLabelSeconds, function()
			if hoverId == id then
				api.showLabel()
			end
		end)
	end)
	hit.MouseLeave:Connect(function()
		hoverId += 1
		if not UI.reducedMotion() then
			tween(artScale, 0.12, { Scale = 1 })
			tween(art, 0.12, { Rotation = 0 })
		end
		api.hideLabel()
	end)
	hit.Activated:Connect(function()
		if held then
			held = false -- the tap after a hold only closed the name
			return
		end
		if not enabled then
			Sfx.play("Denied", D.TapVolume)
			if not UI.reducedMotion() then
				local home = art.Position
				for _, dx in { -2, 2, -2, 2, 0 } do
					tween(art, 0.04, { Position = home + UDim2.fromOffset(dx, 0) })
					task.wait(0.04)
				end
			end
			return
		end
		if opts.onClick then
			opts.onClick()
		end
	end)
	-- The HUD hid or came back mid-press: put the art back.
	function api.reset()
		pressed, held = false, false
		pressId += 1
		artScale.Scale = 1
		art.Rotation = 0
		api.hideLabel()
		api.layout({ pos = Vector2.new(hit.Position.X.Offset, hit.Position.Y.Offset), size = Vector2.new(hit.Size.X.Offset, hit.Size.Y.Offset) }, spec)
	end
	return api
end

return Door
