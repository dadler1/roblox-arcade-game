--!nonstrict
-- The arcade kit (card KIT2, docs/ui/hud-overhaul.md): the parts every screen of
-- the UI overhaul is built from. They are the objects of a real arcade: ticket
-- stubs, round push buttons, marquee bulbs, neon-trimmed cabinet panels, prize
-- wheels and Tix the ticket mascot. UI.luau builds them (`require(...)(UI)`) and
-- republishes each, so screens call UI.arcadeButton and friends.
--
-- Colours come from UI.Colors and UI.PlaceColors only. Every animated part skips
-- its motion when reduced motion is on, and none animates at rest.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local ArcadeKit = require(Shared.ArcadeKit)
local DrawnIcons = require(script.Parent.DrawnIcons)
local Config = require(Shared.Config)
local WheelArt = require(Shared.WheelArt)

return function(UI)
	local C = UI.Colors
	local kit = Config.UIKit

	local Arcade = {}

	local function setIconColor(icon: any, color: Color3)
		UI.tintIcon(icon, color)
	end

	-- A stepped transparency sequence: `dashes` opaque stretches with gaps between.
	local function dashed(dashes: number): NumberSequence
		local points = { NumberSequenceKeypoint.new(0, 0) }
		local step = 1 / dashes
		for i = 1, dashes do
			local a, b = (i - 0.5) * step, i * step
			table.insert(points, NumberSequenceKeypoint.new(math.min(a, 0.998), 0))
			table.insert(points, NumberSequenceKeypoint.new(math.min(a + 0.002, 0.999), 1))
			if i < dashes then
				table.insert(points, NumberSequenceKeypoint.new(math.min(b - 0.002, 0.999), 1))
				table.insert(points, NumberSequenceKeypoint.new(math.min(b, 0.999), 0))
			end
		end
		table.insert(points, NumberSequenceKeypoint.new(1, 1))
		return NumberSequence.new(points)
	end

	-- Neon trim -------------------------------------------------------------------------

	-- A 2 px neon line inside the frame's edge with a soft 6 px glow behind it.
	-- Returns { trim = UIStroke, glow = UIStroke }; the line's frame is named NeonTrim.
	function Arcade.neonTrim(frame: GuiObject, color: Color3): { trim: UIStroke, glow: UIStroke }
		local corner = frame:FindFirstChildOfClass("UICorner")
		local radius = if corner then corner.CornerRadius.Offset else 12
		local function ring(name: string, inset: number, thickness: number, transparency: number): UIStroke
			local holder = UI.make("Frame", {
				Name = name,
				Position = UDim2.fromOffset(inset, inset),
				Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
				BackgroundTransparency = 1,
				Active = false,
				Parent = frame,
			}, { UI.corner(math.max(radius - inset, 2)) })
			local stroke = UI.stroke(color, thickness)
			stroke.Transparency = transparency
			stroke.Parent = holder
			return stroke
		end
		local glow = ring("NeonGlow", 5, 6, 0.75)
		local trim = ring("NeonTrim", 3, 2, 0)
		return { trim = trim, glow = glow }
	end

	-- Bulbs -----------------------------------------------------------------------------

	-- Marquee bulbs in a row or a ring. Unlit is Ink with a Muted ring, lit is
	-- `litColor` with a soft glow. opts: count, shape ("row" or "ring"), size (px),
	-- radius (ring), gap (row), spread (a row that fills a frame of the caller's
	-- width), dash (a Vector2 w x l: a ring of rotated dashes instead of round bulbs), startDegrees (ring), litColor, stroke (false for the plain two-instance bulb), name (each
	-- bulb's name), position, anchorPoint. Steady at rest; chase() runs one lap.
	-- Returns { frame, bulbs, set(lit), setColor(color), chase() }.
	function Arcade.bulbs(parent: Instance?, opts: { [string]: any }): any
		local count = opts.count
		local dash: Vector2? = opts.dash -- ring only: rotated dashes (w x l px) instead of round bulbs
		local size = if dash then dash.Y else (opts.size or kit.BulbSize)
		local ring = opts.shape == "ring"
		local withStroke = opts.stroke ~= false
		local litColor = opts.litColor or C.Text
		local unlitColor = opts.unlitColor or C.Ink
		local lit = 0
		local frame
		if ring then
			local side = 2 * ((opts.radius or 17) + size / 2)
			frame = UI.make("Frame", { Size = UDim2.fromOffset(side, side), BackgroundTransparency = 1, Active = false })
		else
			local width = if opts.spread then nil else count * size + (count - 1) * (opts.gap or 3)
			frame = UI.make(
				"Frame",
				{ Size = if width then UDim2.fromOffset(width, size) else UDim2.new(1, 0, 0, size), BackgroundTransparency = 1, Active = false }
			)
		end
		frame.Name = opts.name and (opts.name .. "s") or "Bulbs"
		frame.Position = opts.position or UDim2.new()
		frame.AnchorPoint = opts.anchorPoint or Vector2.zero
		local offsets = if ring then ArcadeKit.ringPositions(count, opts.radius or 17, opts.startDegrees) else nil
		local bulbs, strokes = {}, {}
		for i = 1, count do
			local position
			if ring then
				position = UDim2.new(0.5, offsets[i].X, 0.5, offsets[i].Y)
			elseif opts.spread then
				position = UDim2.new((i - 0.5) / count, 0, 0.5, 0)
			else
				position = UDim2.new(0, (i - 1) * (size + (opts.gap or 3)) + size / 2, 0.5, 0)
			end
			local bulb = UI.make("Frame", {
				Name = opts.name or "Bulb",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = position,
				Size = if dash then UDim2.fromOffset(dash.X, dash.Y) else UDim2.fromOffset(size, size),
				Rotation = if dash and offsets then math.deg(math.atan2(offsets[i].X, -offsets[i].Y)) else 0,
				BackgroundColor3 = C.Ink,
				BorderSizePixel = 0,
				Active = false,
				Parent = frame,
			}, { UI.corner(if dash then 2 else size) })
			if withStroke then
				strokes[i] = UI.stroke(C.Muted, 1)
				strokes[i].Parent = bulb
			end
			bulbs[i] = bulb
		end

		local function paint(i: number, bright: boolean?)
			local bulb, stroke = bulbs[i], strokes[i]
			if bright then
				bulb.BackgroundColor3 = C.White
				if stroke then
					stroke.Color, stroke.Thickness, stroke.Transparency = litColor, 3, 0.2
				end
			elseif i <= lit then
				bulb.BackgroundColor3 = litColor
				if stroke then
					stroke.Color, stroke.Thickness, stroke.Transparency = litColor, 2, 0.6
				end
			else
				bulb.BackgroundColor3 = unlitColor
				if stroke then
					stroke.Color, stroke.Thickness, stroke.Transparency = C.Muted, 1, 0
				end
			end
		end
		local function paintAll()
			for i = 1, count do
				paint(i)
			end
		end
		local api = { frame = frame, bulbs = bulbs, count = count }
		local running: Tween? = nil
		local runner: NumberValue? = nil
		local function stopChase()
			if running then
				running:Cancel()
				running = nil
			end
			if runner then
				runner:Destroy()
				runner = nil
			end
		end
		function api.set(n: number)
			lit = math.clamp(math.floor(n), 0, count)
			paintAll()
		end
		function api.setColor(color: Color3)
			litColor = color
			paintAll()
		end
		-- One lap in ChaseSeconds: each bulb flashes in turn, then it settles back.
		-- Nothing happens with reduced motion; it leaves no tween running.
		function api.chase()
			if UI.reducedMotion() then
				return
			end
			stopChase()
			local value = Instance.new("NumberValue")
			runner = value
			local last = 0
			value.Changed:Connect(function(x)
				local index = math.clamp(math.ceil(x), 1, count)
				if index ~= last then
					if last > 0 then
						paint(last)
					end
					paint(index, true)
					last = index
				end
			end)
			local tween = TweenService:Create(value, TweenInfo.new(kit.ChaseSeconds, Enum.EasingStyle.Linear), { Value = count })
			running = tween
			tween.Completed:Once(function()
				value:Destroy()
				if running == tween then
					running = nil
					runner = nil
					paintAll()
				end
			end)
			value.Value = 0.001
			tween:Play()
		end
		frame.Destroying:Connect(stopChase)
		frame.Parent = parent
		paintAll()
		return api
	end

	-- Arcade push button ------------------------------------------------------------

	local ARCADE_ROLES = {
		primary = { bg = C.Accent, icon = C.OnAccent },
		secondary = { bg = C.PanelLight, icon = C.Text },
		quiet = { bg = C.Panel, icon = C.Muted },
		danger = { bg = C.Badge, icon = C.White }, -- close: a red cap, as in every top game's window
	}

	-- A round cap with a dark bezel, an inner rim and an icon. opts: icon, size (px
	-- across, at least MinTap), role ("primary", "secondary", "quiet"), ring (a neon
	-- colour for the inner rim: only for a place you can walk to), caption, name,
	-- position, anchorPoint, iconSize, onClick. 8 instances. It sinks when pressed.
	function Arcade.arcadeButton(parent: Instance?, opts: { [string]: any }): TextButton
		local role = ARCADE_ROLES[opts.role or "secondary"]
		local d = math.max(opts.size or 48, kit.MinTap)
		local anchor = opts.anchorPoint or Vector2.zero
		local button = UI.make("TextButton", {
			Name = opts.name or "ArcadeButton",
			AnchorPoint = anchor,
			Position = opts.position or UDim2.new(),
			Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = role.bg,
			AutoButtonColor = false,
			Text = "",
			Parent = parent,
		}, { UI.corner(d) })
		UI.stroke(C.Outline, 3).Parent = button
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.White, C.White:Lerp(C.Muted, 0.35)), Parent = button })
		local rimStroke = UI.stroke(opts.ring or C.White, 2)
		rimStroke.Transparency = if opts.ring then 0 else 0.7
		UI.make("Frame", {
			Name = "Rim",
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundTransparency = 1,
			Active = false,
			Parent = button,
		}, { UI.corner(d), rimStroke })
		local icon = UI.icon(opts.icon or "help", opts.iconSize or math.floor(d * 0.45 + 0.5))
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		setIconColor(icon, role.icon)
		icon.Parent = button
		button:SetAttribute("Role", opts.role or "secondary")
		if opts.caption then
			UI.label({
				Name = "Caption",
				Position = UDim2.new(0, 0, 1, 2),
				Size = UDim2.new(1, 0, 0, kit.MinText + 2),
				Text = opts.caption,
				TextColor3 = C.Muted,
				Font = UI.BodyFont,
				MaxTextSize = kit.MinText,
				MinTextSize = kit.MinText,
				Parent = button,
			})
		end

		-- Pressed: sink to PopScale about the centre in the next frame; released: spring back.
		local restPosition, restSize = nil, nil
		local sunk = false -- shrunk, or springing back: the rest size is kept until it has landed
		local function pop(down: boolean)
			if down then
				if UI.reducedMotion() or not button.Active then
					return
				end
				if not sunk then
					restPosition, restSize = button.Position, button.Size
					sunk = true
				end
			elseif not sunk then
				return
			end
			local across = restSize.X.Offset
			local shrunk = across * kit.PopScale
			local shift = (0.5 - anchor.X) * (across - shrunk)
			local shiftY = (0.5 - anchor.Y) * (across - shrunk)
			local goal = if down
				then {
					Size = UDim2.fromOffset(shrunk, shrunk),
					Position = UDim2.new(restPosition.X.Scale, restPosition.X.Offset + shift, restPosition.Y.Scale, restPosition.Y.Offset + shiftY),
				}
				else { Size = restSize, Position = restPosition }
			local seconds = if down then kit.PopDownSeconds else kit.PopUpSeconds
			local tween = TweenService:Create(button, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
			if not down then
				tween.Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed then
						sunk = false
					end
				end)
			end
			tween:Play()
		end
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				pop(true)
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				pop(false)
			end
		end)
		if opts.onClick then
			button.Activated:Connect(opts.onClick)
		end
		return button
	end

	-- Greys an arcade button out (or brings it back).
	function Arcade.setArcadeEnabled(button: TextButton, enabled: boolean)
		button.Active = enabled
		button.BackgroundTransparency = if enabled then 0 else 0.4
		local icon = button:FindFirstChild("Icon")
		if icon then
			UI.fadeIcon(icon, if enabled then 0 else 0.5)
		end
	end

	-- Ticket stub -------------------------------------------------------------------------

	-- The ticket count. Two looks: "chip" (every size but big; Daniel, 2026-11-02: the gold slab was ugly) is a dark glass
	-- capsule with a gold outline, a gold coin disc carrying the ticket glyph and the number in gold; "gold" (the results card's
	-- big stub, the reward moment) is the paper ticket with a perforation, two punched notches and the number on gold.
	-- opts: value, size ("hud", "title", "mini", "big"), style ("chip" or "gold"; default chip, gold for big), width (a stub wider
	-- than its size says), tearOff (gold only: a "+" end for the shop), muted, prefix ("+" for a gain), button (a TextButton instead
	-- of a Frame), name, position, anchorPoint.
	-- Returns { frame, set(n), pop(), setTearOff(on), value }.
	function Arcade.ticketStub(parent: Instance?, opts: { [string]: any }): any
		local base = kit.Stubs[opts.size or "hud"]
		local s = if opts.width then { w = opts.width, h = base.h, font = base.font, icon = base.icon } else base
		local style = opts.style or (if opts.size == "big" then "gold" else "chip")
		local chip = style == "chip"
		local g = ArcadeKit.stubGeometry(s, style, opts.tearOff == true)
		local pad, numberX = g.pad, g.numberX
		local radius = if chip then s.h else math.floor(s.h * 0.17 + 0.5)
		local frame = UI.make(if opts.button then "TextButton" else "Frame", {
			Name = opts.name or "TicketStub",
			AnchorPoint = opts.anchorPoint or Vector2.zero,
			Position = opts.position or UDim2.new(),
			Size = UDim2.fromOffset(s.w, s.h),
			BackgroundColor3 = C.White,
			BackgroundTransparency = if opts.muted then 0.45 else 0,
			Parent = parent,
		}, { UI.corner(radius), UI.stroke(if chip then (if opts.muted then C.Muted else C.Accent) else C.Outline, if chip then 2 else 3) })
		if opts.button then
			frame.Text = ""
			frame.AutoButtonColor = false
		end
		if chip then
			UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.PanelLight, C.Ink), Parent = frame })
		else
			UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Accent, C.AccentDeep), Parent = frame })
		end
		local icon
		local disc
		if chip then
			-- the coin: a gold disc with the ticket glyph in it
			disc = UI.make("Frame", {
				Name = "Disc",
				Position = UDim2.fromOffset(pad, pad),
				Size = UDim2.fromOffset(g.disc, g.disc),
				BackgroundColor3 = C.White,
				BorderSizePixel = 0,
				Active = false,
				Parent = frame,
			}, { UI.corner(g.disc), UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Accent, C.AccentDeep) }) })
			-- drawn, not a text glyph: it is centred on the disc by construction (an emoji sits off to one side)
			icon = DrawnIcons.draw(disc, "ticket", math.floor(g.disc * 0.7 + 0.5), C.OnAccent)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
		else
			icon = DrawnIcons.draw(frame, "ticket", s.icon, C.OnAccent)
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, pad, 0.5, 0)
		end
		icon.Name = "Icon"
		local label = UI.make("TextLabel", {
			Name = "Value",
			Position = UDim2.fromOffset(numberX, 0),
			Size = UDim2.fromOffset(g.box, s.h),
			BackgroundTransparency = 1,
			Font = UI.Font,
			TextSize = s.font,
			TextColor3 = if chip then (if opts.muted then C.Muted else C.Accent) else C.OnAccent,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		})
		local notch = math.floor(s.h * 0.21 + 0.5)
		local perforation, plus
		local notches = {}
		if not chip then
			perforation = UI.make("Frame", {
				Name = "Perforation",
				Size = UDim2.new(0, 2, 1, -(notch + 6)),
				BackgroundColor3 = C.AccentDeep,
				BorderSizePixel = 0,
				Active = false,
				Parent = frame,
			}, { UI.make("UIGradient", { Rotation = 90, Transparency = dashed(4) }) })
			for y = 0, 1 do
				notches[y + 1] = UI.make("Frame", {
					Name = "Notch",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Size = UDim2.fromOffset(notch, notch),
					BackgroundColor3 = C.Outline,
					BorderSizePixel = 0,
					Active = false,
					Parent = frame,
				}, { UI.corner(notch) })
				notches[y + 1]:SetAttribute("IntendedOverlap", "notch punched out of the stub's edge")
			end
			plus = UI.make("TextLabel", {
				Name = "Plus",
				BackgroundTransparency = 1,
				Font = UI.Font,
				Text = "+",
				TextSize = math.floor(s.font * 0.85),
				TextColor3 = C.OnAccent,
				Parent = frame,
			})
		end
		local scale = UI.make("UIScale", { Parent = frame })
		local api = { frame = frame, value = 0 }
		local boxWidth = g.box
		local placeGroup: (() -> ())? = nil
		function api.set(n: number)
			api.value = n
			-- The value keeps 2 px clear of the edge or perforation: the full number at the biggest size that fits the box, then
			-- smaller down to the stub's readable floor (a chip never goes below StubReadable: 12,450 shortens to "12.4K" at full
			-- size instead of shrinking), then shortened ("12.3K", "1.2M").
			local clear = boxWidth - 2
			local floor = if chip then kit.StubReadable else kit.MinText
			local text = (opts.prefix or "") .. UI.formatNumber(n)
			local size, fits = ArcadeKit.stubFontSize(text, clear, s.font, floor)
			if not fits then
				text = (opts.prefix or "") .. ArcadeKit.formatShort(n, 10000)
				size, fits = ArcadeKit.stubFontSize(text, clear, s.font, kit.MinText)
				if not fits then
					text = (opts.prefix or "") .. ArcadeKit.formatShort(n, 10000, true) -- "99K" for a box too small for "99.9K"
					size = ArcadeKit.stubFontSize(text, clear, s.font, kit.MinText)
				end
			end
			label.Text = text
			label.TextSize = size
			if placeGroup then
				placeGroup()
			end
		end
		if chip and opts.centerGroup then
			-- the coin and the number are one group centred in the capsule: it moves as the number grows, and again when the real text
			-- width is known (the font may load after the first value is set, when only an estimate is available)
			local lastW = -1
			local function refit()
				local textW = label.TextBounds.X
				if textW <= 0 then
					textW = ArcadeKit.textWidth(label.Text, label.TextSize)
				end
				if math.abs(textW - lastW) < 0.01 then
					return
				end
				lastW = textW
				local group = ArcadeKit.stubGroup(s, g, textW)
				disc.Position = UDim2.fromOffset(group.discX, pad)
				label.Position = UDim2.fromOffset(group.numberX, 0)
				label.Size = UDim2.fromOffset(textW + 2, s.h)
			end
			placeGroup = refit
			label:GetPropertyChangedSignal("TextBounds"):Connect(refit)
			refit()
		end
		-- A quick swell when tickets land (nothing with reduced motion).
		function api.pop()
			if UI.reducedMotion() then
				return
			end
			scale.Scale = kit.SwellScale
			TweenService:Create(scale, TweenInfo.new(kit.SwellSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		-- The "+" tear-off end (gold style only) says the stub is also the way into the shop: the perforation moves left to make
		-- room for it.
		function api.setTearOff(on: boolean)
			if chip then
				return
			end
			local geometry = ArcadeKit.stubGeometry(s, style, on)
			local perfX = geometry.perfX
			perforation.Position = UDim2.fromOffset(perfX - 1, notch / 2 + 3)
			for y, n in notches do
				n.Position = UDim2.new(0, perfX, y - 1, 0)
			end
			boxWidth = geometry.box
			label.Size = UDim2.fromOffset(boxWidth, s.h)
			plus.Position = UDim2.fromOffset(perfX, 0)
			plus.Size = UDim2.fromOffset(s.w - perfX, s.h)
			plus.Visible = on
			api.set(api.value) -- the box moved: refit the value
		end
		api.setTearOff(opts.tearOff == true)
		api.set(opts.value or 0)
		return api
	end

	-- Cabinet panel -----------------------------------------------------------------------

	-- A centred panel like UI.panel, dressed as an arcade cabinet: an Ink-to-Panel
	-- gradient, a dark bezel, a neon trim and (with a title) a marquee title plate.
	-- It blocks taps behind it (Active). opts: title, icon, trim (a colour), marquee
	-- (false for no bulbs), tickets (a number: shows a ticket stub left of Close),
	-- onClose (default: destroys the panel), back (a function: a back button at the
	-- left), aspect. Returns panel, body, plate (nil without a title), parts
	-- ({ bulbs, stub, close, title, content }).
	function Arcade.cabinetPanel(parent: Instance, name: string, maxSize: Vector2, opts: any): (Frame, Frame, Frame?, { [string]: any })
		opts = opts or {}
		local panel = UI.panel(parent, name, maxSize, opts.aspect)
		local padding = panel:FindFirstChildOfClass("UIPadding")
		if padding then
			padding:Destroy()
		end
		panel.BackgroundColor3 = C.White
		panel.Active = true
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Ink, C.Panel), Parent = panel })
		local stroke = panel:FindFirstChildOfClass("UIStroke")
		stroke.Color = C.Outline
		stroke.Thickness = 3
		Arcade.neonTrim(panel, opts.trim or C.Chrome)
		local content = UI.make("Frame", {
			Name = "Content",
			Position = UDim2.fromOffset(12, 12),
			Size = UDim2.new(1, -24, 1, -24),
			BackgroundTransparency = 1,
			Parent = panel,
		})
		local parts = { content = content }
		if not opts.title then
			return panel, content, nil, parts
		end
		local plateH = kit.PlateHeight
		local plate = UI.make("Frame", {
			Name = "Plate",
			Size = UDim2.new(1, 0, 0, plateH),
			BackgroundColor3 = C.PanelLight,
			Parent = content,
		}, { UI.corner(12), UI.stroke(C.Outline, 2) })
		local close = function()
			if opts.onClose then
				opts.onClose()
			else
				panel:Destroy()
			end
		end
		parts.close = UI.closeButton(plate, { onClick = close }) -- 4 px from the plate's top, right and bottom (CloseLayout.plateHeight; UI-07)
		local rightEdge = kit.MinTap + 12
		if opts.tickets then
			parts.stub =
				Arcade.ticketStub(plate, { size = "title", value = opts.tickets, name = "TicketStub", position = UDim2.new(1, -rightEdge - 112, 0, 8) })
			rightEdge += 112 + 8
			if opts.plus then
				-- a "+" beside the balance that buys more (opts.plus is its handler): the way to the Robux ticket shop
				parts.plus = Arcade.arcadeButton(plate, {
					name = "Plus",
					icon = "plus",
					size = kit.MinTap,
					role = "primary",
					position = UDim2.new(1, -rightEdge - kit.MinTap, 0, 4),
					onClick = opts.plus,
				})
				rightEdge += kit.MinTap + 8
			end
		end
		if opts.marquee ~= false then
			parts.bulbs = Arcade.bulbs(plate, {
				name = "MarqueeBulb",
				count = kit.MarqueeBulbs,
				shape = "row",
				spread = true,
				stroke = false,
				size = kit.BulbSize,
				position = UDim2.fromOffset(12, 4),
			})
			parts.bulbs.frame.Size = UDim2.new(1, -(24 + kit.MinTap + 4), 0, kit.BulbSize)
			parts.bulbs.frame:SetAttribute("IntendedOverlap", "marquee bulbs on the plate edge") -- a row of lights along the plate, under the stub and title
			parts.bulbs.set(kit.MarqueeBulbs)
		end
		local leftEdge = 12
		if opts.back then
			Arcade.arcadeButton(
				plate,
				{ name = "Back", icon = "back", size = kit.MinTap, role = "quiet", position = UDim2.fromOffset(4, 4), onClick = opts.back }
			)
			leftEdge = kit.MinTap + 12
		elseif opts.icon then
			local icon = UI.icon(opts.icon, 26)
			icon.Name = "TitleIcon"
			icon.Position = UDim2.fromOffset(12, 19)
			icon.Parent = plate
			leftEdge = 12 + 26 + 8
		end
		parts.title = UI.label({
			Name = "Title",
			Position = UDim2.fromOffset(leftEdge, 16),
			Size = UDim2.new(1, -(leftEdge + rightEdge + 4), 0, 30),
			Text = opts.title,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 26,
			MinTextSize = kit.MinText,
			Parent = plate,
		})
		local body = UI.make("Frame", {
			Name = "Body",
			Position = UDim2.fromOffset(0, plateH + 8),
			Size = UDim2.new(1, 0, 1, -(plateH + 8)),
			BackgroundTransparency = 1,
			Parent = content,
		})
		if parts.bulbs then
			task.defer(parts.bulbs.chase) -- one lap when the panel opens
		end
		return panel, body, plate, parts
	end

	-- Tix, the ticket mascot ------------------------------------------------------------

	local MOODS = {
		idle = { eye = Vector2.new(0.1, 0.14), mouth = Vector2.new(0.24, 0.045), mouthY = 0.64, tilt = 0 },
		happy = { eye = Vector2.new(0.13, 0.04), mouth = Vector2.new(0.36, 0.14), mouthY = 0.62, tilt = -4 },
		wow = { eye = Vector2.new(0.14, 0.18), mouth = Vector2.new(0.15, 0.17), mouthY = 0.64, tilt = 0 },
		point = { eye = Vector2.new(0.1, 0.14), mouth = Vector2.new(0.24, 0.045), mouthY = 0.64, tilt = 8 },
	}

	-- Tix: a gold ticket with two eyes and a mouth, `size` px tall. Moods: "idle",
	-- "happy", "wow", "point". 12 instances. Never on a purchase screen.
	-- Returns { frame, setMood(mood) }.
	function Arcade.mascot(parent: Instance?, mood: string, size: number): any
		local width = math.floor(size * 0.72 + 0.5)
		local frame = UI.make("Frame", {
			Name = "Tix",
			Size = UDim2.fromOffset(width, size),
			BackgroundColor3 = C.White,
			Parent = parent,
		}, { UI.corner(math.floor(size * 0.16)), UI.stroke(C.Outline, math.max(2, math.floor(size / 16))) })
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Accent, C.AccentDeep), Parent = frame })
		for _, x in { 0, 1 } do
			UI.make("Frame", {
				Name = "Notch",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, 0.5),
				Size = UDim2.fromOffset(size * 0.14, size * 0.14),
				Rotation = 45,
				BackgroundColor3 = C.Outline,
				BorderSizePixel = 0,
				Parent = frame,
			})
		end
		local eyes = {}
		for i, x in { 0.3, 0.7 } do
			eyes[i] = UI.make("Frame", {
				Name = "Eye",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, 0.4),
				BackgroundColor3 = C.Outline,
				BorderSizePixel = 0,
				Parent = frame,
			}, { UI.corner(size) })
		end
		local mouth = UI.make("Frame", {
			Name = "Mouth",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Outline,
			BorderSizePixel = 0,
			Parent = frame,
		}, { UI.corner(size) })
		-- the notches, eyes and mouth are laid on the ticket by design; the mark covers only what is inside it
		frame:SetAttribute("IntendedOverlap", "Tix: the face and notches are drawn on the ticket")
		frame:SetAttribute("IntendedScope", "inside")
		local api = { frame = frame }
		function api.setMood(name: string)
			local m = MOODS[name] or MOODS.idle
			for _, eye in eyes do
				eye.Size = UDim2.fromOffset(m.eye.X * size, m.eye.Y * size)
			end
			mouth.Size = UDim2.fromOffset(m.mouth.X * size, math.max(2, m.mouth.Y * size))
			mouth.Position = UDim2.fromScale(0.5, m.mouthY)
			frame.Rotation = m.tilt
		end
		api.setMood(mood)
		return api
	end

	-- Flying tickets ------------------------------------------------------------------

	local flyGui: ScreenGui? = nil
	local function getFlyGui(): ScreenGui
		if flyGui and flyGui.Parent then
			return flyGui :: ScreenGui
		end
		local created: ScreenGui = UI.make("ScreenGui", {
			Name = "TicketFly",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 100,
			Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
		})
		flyGui = created
		return created
	end

	-- A GuiObject's centre in the fly gui's pixels (which start at the screen's corner).
	local function centreOf(object: GuiObject): Vector2
		local layer = object:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = if layer and not layer.IgnoreGuiInset then GuiService:GetGuiInset() else Vector2.zero
		return object.AbsolutePosition + object.AbsoluteSize / 2 + inset
	end

	-- Earned tickets fly from `fromGui` into `toStub` (a ticketStub or its frame):
	-- one stub per TicketsPerStub tickets, at most FlyMax, each destroyed on landing.
	-- Returns how many flew; with reduced motion none do and the caller shows the new
	-- value at once. The caller sets the counter itself, or does it per landing through `onLand(i, n)`.
	function Arcade.flyTickets(fromGui: GuiObject, toStub: any, amount: number, onLand: ((number, number) -> ())?): number
		if UI.reducedMotion() then
			return 0
		end
		local target = toStub.frame or toStub
		local n = ArcadeKit.flyCount(amount)
		local gui = getFlyGui()
		local from = centreOf(fromGui)
		for i = 1, n do
			task.delay((i - 1) * kit.FlyStagger, function()
				if not target:IsDescendantOf(game) then
					return
				end
				local stub = UI.make("Frame", {
					Name = "FlyStub",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(from.X + (i - n / 2 - 0.5) * 8, from.Y),
					Size = UDim2.fromOffset(24, 14),
					Rotation = (i % 2 == 0 and 1 or -1) * 20,
					BackgroundColor3 = C.Accent,
					Parent = gui,
				}, { UI.corner(3), UI.stroke(C.Outline, 2) })
				local to = centreOf(target)
				local tween = TweenService:Create(stub, TweenInfo.new(kit.FlySeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset(to.X, to.Y),
					Rotation = 0,
					Size = UDim2.fromOffset(18, 10),
				})
				tween.Completed:Once(function()
					stub:Destroy()
					if type(toStub.pop) == "function" then
						toStub.pop()
					end
					if onLand then
						onLand(i, n)
					end
				end)
				tween:Play()
			end)
		end
		return n
	end

	-- Rays ------------------------------------------------------------------------------

	-- A burst of 8 thin rays behind a reveal; it fades and destroys itself. A plain
	-- stack of rotated frames, not a CanvasGroup. Returns the holder.
	function Arcade.rays(parent: Instance, color: Color3?): Frame
		local holder = UI.make("Frame", {
			Name = "Rays",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Active = false,
			ZIndex = 0,
			Parent = parent,
		})
		local bars = {}
		for i = 0, 7 do
			bars[i + 1] = UI.make("Frame", {
				Name = "Ray",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, 0, 0, 6),
				Rotation = i * 22.5,
				BackgroundColor3 = color or C.Accent,
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				Active = false,
				ZIndex = 0,
				Parent = holder,
			})
		end
		if UI.reducedMotion() then
			task.delay(1, function()
				holder:Destroy()
			end)
		else
			for _, bar in bars do
				TweenService:Create(bar, TweenInfo.new(kit.RaysSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
			end
			local turn = TweenService:Create(holder, TweenInfo.new(kit.RaysSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = 30 })
			turn.Completed:Once(function()
				holder:Destroy()
			end)
			turn:Play()
		end
		return holder
	end

	-- Prize wheel art ---------------------------------------------------------------------

	-- The prize wheel, static: a light disc, alternate wedges drawn as thin radial
	-- bars (two wedges per bar, as a bar is a whole diameter), a rim, a hub and the
	-- pointer. `size` is pixels or a UDim2 (kept square); `tier` is "basic", "epic"
	-- or "super" (they differ by rim and bulbs only, never by wedges, so equal slices
	-- never imply odds), or nil for the plain gold rim. opts.hubText names the wheel
	-- in the hub. A wheel under SmallWheel px draws MiniSlivers and one-instance
	-- bulbs, so it stays under 40 instances. Returns { frame, spinner, hub, hubLabel }.
	function Arcade.wheelArt(parent: Instance?, size: number | UDim2, tier: string?, opts: any): any
		opts = opts or {}
		local wa = Config.WheelArt
		local px = if type(size) == "number" then size else nil
		local small = px ~= nil and px < wa.SmallWheel
		local def = wa.Tiers[tier or ""]
		local frame = UI.make("Frame", {
			Name = "WheelArt",
			Size = if px then UDim2.fromOffset(px, px) else size,
			BackgroundTransparency = 1,
			Parent = parent,
		})
		if not px then
			UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = frame })
		end
		-- the disc, rim, bulbs, hub and pointer are layers of one wheel by design; a card laid over the wheel is still found
		frame:SetAttribute("IntendedOverlap", "wheel art: the disc, rim, bulbs, hub and pointer are layered by design")
		frame:SetAttribute("IntendedScope", "inside")
		UI.make("Frame", {
			Name = "Disc",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.9),
			BackgroundColor3 = C.PanelLight,
			Parent = frame,
		}, { UI.corner(999) })
		local spinner = UI.make("Frame", {
			Name = "Spinner",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.9),
			BackgroundTransparency = 1,
			Parent = frame,
		})
		local segments = wa.Segments
		local slivers = if small then wa.MiniSlivers else wa.SliversPerWedge
		-- A bar this wide leaves no gap at the rim between neighbours.
		local width = 1.15 * math.tan(math.rad(180 / segments / slivers))
		local half = segments // 2
		for _, w in WheelArt.wedges(segments) do
			-- With an even half, a wedge's opposite is an odd wedge too, so one
			-- diameter bar fills both.
			if w.index % 2 == 1 and (half % 2 == 1 or w.index <= half) then
				local diameter = half % 2 == 0
				for _, angle in WheelArt.slivers(w, slivers) do
					UI.make("Frame", {
						Name = "Sliver",
						AnchorPoint = Vector2.new(0.5, if diameter then 0.5 else 1),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(width, if diameter then 1 else 0.5),
						Rotation = angle,
						BackgroundColor3 = C.PanelLight:Lerp(C.Muted, 0.3),
						BorderSizePixel = 0,
						Parent = spinner,
					})
				end
			end
		end
		-- The rim sits over the disc's edge and the bars' outer ends.
		local rimThickness = if px then math.max(3, math.floor(px * 0.07)) else wa.RimThickness
		local rimColor = if def == nil then C.Accent elseif def.rim == "chrome" then C.Muted else C.Pink
		UI.make("Frame", {
			Name = "Rim",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.88, 0.88),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = frame,
		}, { UI.corner(999), UI.stroke(rimColor, rimThickness) })
		if def and def.rim == "double" then
			UI.make("Frame", {
				Name = "InnerRim",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.8, 0.8),
				BackgroundTransparency = 1,
				ZIndex = 2,
				Parent = frame,
			}, { UI.corner(999), UI.stroke(C.Accent, math.max(2, rimThickness // 2)) })
		end
		if def then
			local bulbPx = if small then math.max(3, math.floor((px or 100) * 0.05)) else 10
			for i, p in ArcadeKit.ringPositions(def.bulbs, 0.47) do
				UI.make("Frame", {
					Name = "RimBulb",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5 + p.X, 0.5 + p.Y),
					Size = UDim2.fromOffset(bulbPx, bulbPx),
					BackgroundColor3 = if i % 2 == 0 then C.Accent else C.Text,
					BorderSizePixel = 0,
					ZIndex = 3,
					Parent = frame,
				}, if small then nil else { UI.corner(bulbPx) })
			end
		end
		local hub = UI.make("Frame", {
			Name = "Hub",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.28, 0.28),
			BackgroundColor3 = C.Accent,
			ZIndex = 3,
			Parent = frame,
		}, { UI.corner(999) })
		local hubLabel = nil
		if opts.hubText then
			hubLabel = UI.label({
				Size = UDim2.fromScale(0.8, 0.5),
				Position = UDim2.fromScale(0.1, 0.25),
				Text = opts.hubText,
				TextColor3 = C.Panel,
				MinTextSize = kit.MinText,
				ZIndex = 4,
				Parent = hub,
			})
		end
		-- The pointer sits on the rim and never turns with the wheel.
		UI.label({
			Name = "Pointer",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.03),
			Size = UDim2.fromScale(0.14, 0.12),
			Text = "▼",
			TextColor3 = C.Red,
			ZIndex = 5,
			Parent = frame,
		})
		return { frame = frame, spinner = spinner, hub = hub, hubLabel = hubLabel }
	end

	return Arcade
end
