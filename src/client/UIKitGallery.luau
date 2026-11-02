--!nonstrict
-- Studio only: a gallery of every part of the arcade kit (card KIT2) in every
-- state and size, opened by DevCommands("uikit"). It shows each part's instance
-- count so the kit's budgets can be read off the screen. Words here are dev
-- labels, not game text.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local Gallery = {}

local C = UI.Colors
local gui: ScreenGui? = nil

local function count(instance: Instance): number
	return #instance:GetDescendants() + 1
end

local function section(list: Instance, title: string, order: number): Frame
	UI.label({
		Name = "Heading" .. order,
		LayoutOrder = order * 2,
		Size = UDim2.new(1, 0, 0, 24),
		Text = title,
		TextColor3 = C.Muted,
		Font = UI.BodyFont,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 18,
		MinTextSize = 16,
		Parent = list,
	})
	local row = UI.make("Frame", {
		Name = "Row" .. order,
		LayoutOrder = order * 2 + 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = list,
	})
	UI.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Wraps = true,
		Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Parent = row,
	})
	return row
end

-- A cell: the part, then its instance count under it.
local function cell(row: Instance, build: (Frame) -> Instance?, height: number, width: number): Frame
	local holder = UI.make("Frame", { Size = UDim2.fromOffset(width, height + 22), BackgroundTransparency = 1, Parent = row })
	local part = build(holder)
	if part then
		UI.label({
			Position = UDim2.new(0, 0, 1, -20),
			Size = UDim2.new(1, 0, 0, 20),
			Text = ("%d inst"):format(count(part)),
			TextColor3 = C.Muted,
			Font = UI.BodyFont,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			MinTextSize = 16,
			Parent = holder,
		})
	end
	return holder
end

local function devButton(parent: Instance, text: string, onClick: () -> ()): TextButton
	return UI.chunkyButton(parent, { text = text, role = "secondary", size = UDim2.fromOffset(120, 44), onClick = onClick })
end

function Gallery.close()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function Gallery.open()
	Gallery.close()
	gui = UI.make("ScreenGui", { Name = "UIKitGallery", ResetOnSpawn = false, DisplayOrder = 90, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local root = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Ink, Active = true, Parent = gui })
	local top = UI.make("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = C.Panel, Parent = root })
	UI.label({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -90, 0, 36),
		Text = "Arcade kit",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 26,
		Parent = top,
	})
	UI.arcadeButton(top, { name = "GalleryClose", icon = "close", size = 44, role = "quiet", position = UDim2.new(1, -52, 0, 4), onClick = Gallery.close })
	local list = UI.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 1, -52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = root,
	})
	UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	UI.make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 40), Parent = list }
	)

	-- Arcade buttons: sizes, roles, rings, states ---------------------------------------
	local buttons = section(list, "arcadeButton: sizes 44 46 48 56, roles, place rings, disabled", 1)
	for _, size in { 44, 46, 48, 56 } do
		cell(buttons, function(h)
			return UI.arcadeButton(h, { icon = "wheel", size = size })
		end, size, size + 8)
	end
	for _, role in { "primary", "secondary", "quiet" } do
		cell(buttons, function(h)
			return UI.arcadeButton(h, { icon = "star", size = 48, role = role })
		end, 48, 56)
	end
	cell(buttons, function(h)
		return UI.arcadeButton(h, { icon = "wheel", size = 48, ring = UI.PlaceColors.Wheel })
	end, 48, 56)
	cell(buttons, function(h)
		return UI.arcadeButton(h, { icon = "mog", size = 48, ring = UI.PlaceColors.Arena })
	end, 48, 56)
	cell(buttons, function(h)
		return UI.arcadeButton(h, { icon = "emote", size = 48, ring = UI.PlaceColors.Snack })
	end, 48, 56)
	cell(buttons, function(h)
		local b = UI.arcadeButton(h, { icon = "customize", size = 48 })
		UI.setArcadeEnabled(b, false)
		return b
	end, 48, 56)
	cell(buttons, function(h)
		return UI.arcadeButton(h, { icon = "help", size = 48, caption = "Help" })
	end, 70, 64)

	-- Ticket stubs ------------------------------------------------------------------------
	local stubs = section(list, "ticketStub: hud (with tear-off), hud, title, mini, big, muted; + adds tickets", 2)
	local hudStub
	cell(stubs, function(h)
		hudStub = UI.ticketStub(h, { size = "hud", value = 1234, tearOff = true })
		return hudStub.frame
	end, 48, 176)
	cell(stubs, function(h)
		return UI.ticketStub(h, { size = "hud", value = 12 }).frame
	end, 48, 176)
	cell(stubs, function(h)
		return UI.ticketStub(h, { size = "title", value = 480 }).frame
	end, 36, 120)
	cell(stubs, function(h)
		return UI.ticketStub(h, { size = "mini", value = 6, prefix = "+" }).frame
	end, 30, 96)
	cell(stubs, function(h)
		return UI.ticketStub(h, { size = "big", value = 6, prefix = "+" }).frame
	end, 72, 208)
	cell(stubs, function(h)
		return UI.ticketStub(h, { size = "hud", value = 0, muted = true }).frame
	end, 48, 176)
	cell(stubs, function(h)
		devButton(h, "+7", function()
			hudStub.set(hudStub.value + 7)
			hudStub.pop()
		end)
	end, 44, 128)

	-- Bulbs -------------------------------------------------------------------------------
	local bulbRow = section(list, "bulbs: row of 6 (3 lit), ring of 10 on a cap (+1 lights one, chase runs a lap)", 3)
	cell(bulbRow, function(h)
		local b = UI.bulbs(h, { count = 6, shape = "row", size = 8 })
		b.set(3)
		return b.frame
	end, 8, 90)
	local spinCap
	local lit = 0
	local ring
	cell(bulbRow, function(h)
		spinCap = UI.arcadeButton(h, { icon = "wheel", size = 46, ring = UI.PlaceColors.Wheel, iconSize = 20 })
		ring = UI.bulbs(spinCap, {
			name = "SpinBulb",
			count = Config.Hud.SpinBulbs,
			shape = "ring",
			radius = 17,
			size = 5,
			anchorPoint = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.5),
		})
		ring.frame.ZIndex = 3
		ring.set(lit)
		return ring.frame
	end, 46, 56)
	cell(bulbRow, function(h)
		devButton(h, "+1 bulb", function()
			lit = (lit % 10) + 1
			ring.set(lit)
			ring.setColor(if lit == 10 then C.Good else C.Text)
		end)
	end, 44, 128)
	cell(bulbRow, function(h)
		devButton(h, "Chase", function()
			ring.chase()
		end)
	end, 44, 128)

	-- Neon trims --------------------------------------------------------------------------
	local trims = section(list, "neonTrim: Pink (wheel), Cyan (arena), Orange (snack), chrome", 4)
	for _, color in { UI.PlaceColors.Wheel, UI.PlaceColors.Arena, UI.PlaceColors.Snack, C.Chrome } do
		cell(trims, function(h)
			local f = UI.make("Frame", { Size = UDim2.fromOffset(120, 70), BackgroundColor3 = C.Panel, Parent = h }, { UI.corner(16), UI.stroke(C.Outline, 3) })
			UI.neonTrim(f, color)
			return f
		end, 70, 128)
	end

	-- Cabinet panel -----------------------------------------------------------------------
	local panels = section(list, "cabinetPanel: with title, bulbs, tickets and Close; and without a title", 5)
	cell(panels, function(h)
		local holder = UI.make("Frame", { Size = UDim2.fromOffset(400, 230), BackgroundTransparency = 1, Parent = h })
		local panel, body, _, parts = UI.cabinetPanel(
			holder,
			"SampleMenu",
			Vector2.new(400, 230),
			{ title = "Prize Wheels", icon = "wheel", trim = UI.PlaceColors.Wheel, tickets = 480, onClose = function() end }
		)
		panel.Size = UDim2.fromScale(1, 1)
		UI.label({ Size = UDim2.fromScale(1, 1), Text = "body", TextColor3 = C.Muted, Parent = body })
		parts.bulbs.chase()
		return panel
	end, 230, 408)
	cell(panels, function(h)
		local holder = UI.make("Frame", { Size = UDim2.fromOffset(300, 160), BackgroundTransparency = 1, Parent = h })
		local panel = UI.cabinetPanel(holder, "SampleCard", Vector2.new(300, 160), { trim = C.Cyan })
		panel.Size = UDim2.fromScale(1, 1)
		return panel
	end, 160, 308)

	-- Tix ---------------------------------------------------------------------------------
	local tix = section(list, "mascot Tix: idle, happy, wow, point (96 px) and 30 px", 6)
	for _, mood in { "idle", "happy", "wow", "point" } do
		cell(tix, function(h)
			return UI.mascot(h, mood, 96).frame
		end, 96, 80)
	end
	cell(tix, function(h)
		return UI.mascot(h, "point", 30).frame
	end, 30, 40)

	-- Rays and fly tickets --------------------------------------------------------------------
	local motion = section(list, "rays burst; flyTickets 12 from the button into the stub", 7)
	local rayHolder = cell(motion, function(h)
		local box = UI.make(
			"Frame",
			{ Name = "RayBox", Size = UDim2.fromOffset(120, 90), BackgroundColor3 = C.Panel, ClipsDescendants = true, Parent = h },
			{ UI.corner(12) }
		)
		return box
	end, 90, 128)
	cell(motion, function(h)
		devButton(h, "Rays", function()
			UI.rays(rayHolder:FindFirstChild("RayBox"), C.Accent)
		end)
	end, 44, 128)
	cell(motion, function(h)
		local b
		b = devButton(h, "Fly 12", function()
			UI.flyTickets(b, hudStub, 12)
			task.delay(Config.UIKit.FlySeconds + 0.2, function()
				hudStub.set(hudStub.value + 12)
			end)
		end)
	end, 44, 128)

	-- Wheel art ---------------------------------------------------------------------------
	local wheels = section(list, "wheelArt: basic, epic, super at 88, 116, 160, and 220 (plain gold rim, hub text)", 8)
	for _, spec in { { "basic", 88 }, { "epic", 116 }, { "super", 160 }, { "super", 220 } } do
		cell(wheels, function(h)
			return UI.wheelArt(h, spec[2], spec[1]).frame
		end, spec[2], spec[2] + 8)
	end
	cell(wheels, function(h)
		return UI.wheelArt(h, 220, nil, { hubText = "Prize Wheel" }).frame
	end, 220, 228)
end

-- Opens when DevCommands("uikit") sets the DevUIKit attribute (Studio only).
function Gallery.start()
	if not RunService:IsStudio() then
		return
	end
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("DevUIKit"):Connect(function()
		if player:GetAttribute("DevUIKit") then
			Gallery.open()
		end
	end)
end

return Gallery
