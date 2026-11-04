--!nonstrict
-- The aura plate above every head (card aura-battles, P3; docs/ui/aura-battles.md, "World stack").
-- A separate pixel-sized billboard sits directly above the engine's own name tag, which is NOT touched: the plate, a 4 px gap and
-- a transparent space the height of the name tag are one billboard, so the gap holds at every distance.
--  * Whose number: a model's `AuraValue` attribute wins (a regular NPC, or a stand-in frozen at the score from before a private
--    battle); otherwise the Player's server attribute `Aura` is read live (nil while that player hides it). Nothing from a client
--    is written anywhere (AuraLayout.valueFor, tests/specs/auratags.spec).
--  * At most Config.Aura.Tag.Pool plates are alive (a pool, nearest first), chosen four times a second. A greedy declutter marks
--    every other player's name tag occupied first, so a plate never covers a name; a plate that does not fit simply is not shown.
--  * Off at graphics quality 1 to 3 (the own plate stays), and hidden for everyone while a battle cutscene plays.
-- No Sfx, no tweens beyond a 0.15 s fade; nothing here runs per frame except the 4 Hz step's accumulator.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local AuraLayout = require(Shared.AuraLayout)
local AuraRules = require(Shared.AuraRules)
local AuraTitles = require(Shared.AuraTitles)
local Config = require(Shared.Config)
local DrawnIcons = require(script.Parent.DrawnIcons)
local MogCutscene = require(script.Parent.MogCutscene)
local UI = require(script.Parent.UI)

local AuraTags = {}

local A = Config.Aura
local T = A.Tag
local WORD = T.Word -- the small cartoon word "AURA" after the score
local player = Players.LocalPlayer

-- The tier colours (Mist, Cyan, Lime, Purple, Magenta): tokens only, shared with the HUD chip.
local TIER_COLORS = { UI.Colors.Muted, UI.Colors.Cyan, UI.Colors.Green, UI.Colors.Purple, UI.Colors.Frame }

function AuraTags.tierColor(index: number): Color3
	return TIER_COLORS[math.clamp(index, 1, #TIER_COLORS)]
end

type Slot = {
	gui: BillboardGui,
	plate: CanvasGroup,
	glow: Frame,
	glowFade: UIGradient,
	title: TextLabel,
	number: TextLabel,
	word: TextLabel,
	iconHolder: Frame,
	iconKey: string?,
	shield: Frame?,
	id: any?,
	shape: string?,
	tier: number?,
	shown: boolean,
	fade: Tween?,
}

local folder: ScreenGui? = nil
local slots: { Slot } = {}
local slotOf: { [any]: Slot } = {}
local hiddenAt: { [any]: number } = {} -- when a plate last left the screen (hysteresis before it comes back)

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	return UI.make(className, props, children)
end

local function fadeSequence(mid: number, edge: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(edge, mid),
		NumberSequenceKeypoint.new(1 - edge, mid),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function glowSequence(mid: number): NumberSequence
	return fadeSequence(mid, 0.5)
end

local function fadeGradient(parent: Instance, mid: number, edge: number): UIGradient
	return make("UIGradient", { Transparency = fadeSequence(mid, edge), Parent = parent })
end

local function outline(parent: Instance)
	make("UIStroke", { Color = UI.Colors.Outline, Thickness = T.Outline, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = parent })
end

-- The plate is not a box: a soft tier-coloured glow and a dark band with faded ends sit behind large outlined lettering (the title on
-- top, the score below in its own row with a drawn sparkle and the small word AURA). Nothing has a hard rectangular edge.
local function newSlot(): Slot
	local gui = make("BillboardGui", {
		Name = "AuraPlate",
		Enabled = false,
		AlwaysOnTop = false,
		LightInfluence = 0,
		ResetOnSpawn = false,
		MaxDistance = T.MaxDistance,
		SizeOffset = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(T.Shapes.plain.w, T.Shapes.plain.h),
		Parent = folder,
	})
	local plate = make("CanvasGroup", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(T.Shapes.plain.w, T.Shapes.plain.h),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = gui,
	})
	local glow = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UI.Colors.Muted,
		BorderSizePixel = 0,
		Parent = plate,
	}, { UI.corner(999) })
	local glowFade = fadeGradient(glow, T.GlowAlpha, 0.5)
	local band = make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.86, 0, 1, -8),
		BackgroundColor3 = UI.Colors.Ink,
		BorderSizePixel = 0,
		Parent = plate,
	}, { UI.corner(999) })
	fadeGradient(band, T.BandAlpha, 0.2)
	local content = make("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = plate })
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = content,
	})
	local title = make("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		Size = UDim2.new(1, -8, 0, T.TitleRow),
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = T.TitleText,
		TextColor3 = UI.Colors.Muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		ZIndex = 2,
		Parent = content,
	})
	outline(title)
	local row =
		make("Frame", { Name = "Row", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, T.NumberRow), BackgroundTransparency = 1, ZIndex = 2, Parent = content })
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	local iconHolder =
		make("Frame", { Name = "Sparkle", LayoutOrder = 1, Size = UDim2.fromOffset(T.Icon, T.Icon), BackgroundTransparency = 1, ZIndex = 2, Parent = row })
	local number = make("TextLabel", {
		Name = "Number",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, T.NumberRow),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = T.NumberText,
		TextColor3 = UI.Colors.Text,
		ZIndex = 2,
		Parent = row,
	})
	outline(number)
	-- The small cartoon word after the score: it says what the number is without a sentence.
	local word = make("TextLabel", {
		Name = "Word",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(0, T.NumberRow),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = UI.Font,
		Text = "AURA",
		TextSize = WORD.Text,
		TextColor3 = UI.Colors.Text,
		Rotation = -WORD.Tilt,
		ZIndex = 2,
		Parent = row,
	})
	outline(word)
	return {
		gui = gui,
		plate = plate,
		glow = glow,
		glowFade = glowFade,
		title = title,
		number = number,
		word = word,
		iconHolder = iconHolder,
		shown = false,
	} :: any
end

local function slotRow(slot: Slot): Instance
	return slot.number.Parent :: Instance
end

local function setFade(slot: Slot, visible: boolean)
	if slot.shown == visible then
		return
	end
	slot.shown = visible
	if slot.fade then
		slot.fade:Cancel()
	end
	if visible then
		slot.gui.Enabled = true
	end
	if UI.reducedMotion() then
		slot.plate.GroupTransparency = if visible then 0 else 1
		slot.gui.Enabled = visible
		return
	end
	local tween = TweenService:Create(
		slot.plate,
		TweenInfo.new(T.FadeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ GroupTransparency = if visible then 0 else 1 }
	)
	slot.fade = tween
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and not slot.shown then
			slot.gui.Enabled = false
		end
	end)
	tween:Play()
end

local function slotFor(id: any): Slot?
	local slot = slotOf[id]
	if slot then
		return slot
	end
	for _, s in slots do
		if s.id == nil then
			slotOf[id] = s
			s.id = id
			return s
		end
	end
	if #slots < T.Pool then
		local s = newSlot()
		table.insert(slots, s)
		slotOf[id] = s
		s.id = id
		return s
	end
	return nil
end

local function releaseSlot(id: any)
	local slot = slotOf[id]
	if not slot then
		return
	end
	slotOf[id] = nil
	hiddenAt[id] = os.clock()
	setFade(slot, false)
	slot.id = nil -- free at once: a new owner's fade-in cancels this fade-out (setFade)
end

-- Dresses a slot for one candidate: shape, the number, the tier colour and flame, the title and the shield.
local function dress(slot: Slot, c: any, shapeName: string)
	local shape = AuraLayout.shape(shapeName)
	slot.shape = shapeName
	slot.gui.Size = UDim2.fromOffset(shape.w, AuraLayout.stackHeight(shape, c.npc))
	slot.gui.Adornee = c.head
	slot.gui.StudsOffsetWorldSpace = c.offset
	slot.plate.Size = UDim2.fromOffset(shape.w, shape.h)
	local tier = select(1, AuraRules.tierFor(c.value))
	local color = AuraTags.tierColor(tier)
	slot.glow.BackgroundColor3 = color
	slot.glowFade.Transparency = glowSequence(if c.own then T.OwnGlowAlpha else T.GlowAlpha)
	local text = AuraRules.format(c.value)
	if slot.number.Text ~= text then
		slot.number.Text = text
	end
	slot.number.TextSize = if shapeName == "compact" then T.NumberTextCompact else T.NumberText
	local showTitle = shapeName == "full" and c.rung ~= nil
	slot.title.Visible = showTitle
	if showTitle then
		local rung = AuraTitles.forPlate(c.rung)
		slot.title.Text = if rung then rung.name else ""
		slot.title.TextColor3 = AuraTags.tierColor(AuraLayout.titleTier(c.rung)):Lerp(UI.Colors.White, T.TitleLift)
	end
	slot.word.TextColor3 = color
	slot.word.Visible = shapeName ~= "compact"
	local iconSize = if shapeName == "compact" then T.IconCompact else T.Icon
	local iconKey = tier .. ":" .. iconSize
	if slot.iconKey ~= iconKey then
		slot.iconKey = iconKey
		slot.iconHolder:ClearAllChildren()
		slot.iconHolder.Size = UDim2.fromOffset(iconSize, iconSize)
		DrawnIcons.draw(slot.iconHolder, "aura", iconSize, color)
	end
	-- Battles off: a small shield beside the number (others see "no challenge" at a glance).
	if c.shield and not slot.shield then
		local holder = make(
			"Frame",
			{ Name = "Shield", LayoutOrder = 3, Size = UDim2.fromOffset(T.ShieldSize, T.ShieldSize), BackgroundTransparency = 1, Parent = slotRow(slot) }
		)
		DrawnIcons.draw(holder, "shield", T.ShieldSize, UI.Colors.Muted)
		slot.shield = holder
	elseif not c.shield and slot.shield then
		slot.shield:Destroy()
		slot.shield = nil
	end
end

-- Candidates --------------------------------------------------------------------------------------------------------------

local function accessoryTop(model: Model, head: BasePart): number
	local top = head.Position.Y + head.Size.Y / 2
	for _, child in model:GetChildren() do
		if child:IsA("Accessory") then
			local handle = child:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				top = math.max(top, handle.Position.Y + handle.Size.Y / 2)
			end
		end
	end
	return top
end

-- The studs-offset (from the head's centre) of a player's plate anchor: above the default name tag's own anchor. The engine's
-- tag follows the head; the plate also clears the highest accessory so a tall hat can never push into it (M3, kept safe).
local function playerOffset(model: Model, head: BasePart, own: boolean): Vector3
	local scale = head.Size.Y / T.HeadStuds
	local top = accessoryTop(model, head) - head.Position.Y
	return Vector3.new(0, top + (if own then T.OwnYBase else T.YBase) * scale, 0)
end

-- Where the engine's own name tag anchors: it follows the head, not a hat (kept apart from the plate's accessory-aware anchor).
local function tagOffset(head: BasePart): Vector3
	return Vector3.new(0, head.Size.Y / 2 + T.YBase * head.Size.Y / T.HeadStuds, 0)
end

local function project(camera: Camera, head: BasePart, offset: Vector3): (number, number, boolean)
	local p, onScreen = camera:WorldToViewportPoint(head.Position + offset)
	return p.X, p.Y, onScreen and p.Z > 0
end

local function humanoidName(model: Model): string
	local h = model:FindFirstChildOfClass("Humanoid")
	return if h then h.DisplayName else ""
end

-- Builds the list of what could carry a plate right now, with their obstacles (every other visible default name tag).
local function gather(camera: Camera, lowQuality: boolean)
	local cameraPos = camera.CFrame.Position
	local candidates, obstacles = {}, {}
	local viewport = camera.ViewportSize

	-- `tagged`: the model shows the engine's own name tag (a player, a stand-in), which this plate sits above and which is an
	-- obstacle for everyone else's plate. A regular's NameTag is its own world object; the plate sits on its top edge.
	local function add(
		id,
		model: Model,
		value: number?,
		own: boolean,
		tagged: boolean,
		rung: number?,
		shield: boolean?,
		maxDistance: number,
		plainOnly: boolean,
		name: string
	)
		local head = model:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") then
			return
		end
		local distance = (head.Position - cameraPos).Magnitude
		-- The engine does not draw your own name tag, so nothing is an obstacle here and your plate sits close to your head.
		local underTag = tagged and not own
		local tooFar = distance > maxDistance
		if tooFar and not (underTag and distance <= T.NameTagDistance) then
			return
		end
		local offset = if tagged then playerOffset(model, head, own) else Vector3.new(0, T.NpcY, 0)
		local x, y, visible = project(camera, head, offset)
		if not visible then
			return
		end
		if underTag then
			-- every visible engine name tag is an obstacle (they draw out to NameTagDistance, further than a plate does)
			local tx, ty = x, y
			if offset.Y ~= tagOffset(head).Y then
				tx, ty = project(camera, head, tagOffset(head))
			end
			table.insert(obstacles, { id = id, rect = AuraLayout.nameRect(tx, ty, #name) })
		end
		if tooFar or value == nil or (lowQuality and not own) then
			return
		end
		table.insert(candidates, {
			id = id,
			head = head,
			own = own,
			npc = not underTag,
			offset = offset,
			value = value,
			rung = rung,
			shield = shield,
			distance = distance,
			x = x,
			bottomY = AuraLayout.plateBottom(y, not underTag),
			shapes = AuraLayout.shapesFor(distance, rung ~= nil, own, viewport.Y, plainOnly),
		})
	end

	for _, other in Players:GetPlayers() do
		local model = other.Character
		if model then
			local value = AuraLayout.valueFor(model:GetAttribute(A.ModelAttribute), other:GetAttribute("Aura"), true)
			local rung = other:GetAttribute("AuraRung")
			add(
				other.UserId,
				model,
				value,
				other == player,
				true,
				if type(rung) == "number" then rung else nil,
				other:GetAttribute("AuraShield") == true,
				T.MaxDistance,
				false,
				other.DisplayName
			)
		end
	end
	-- Stand-ins and NPCs: only a model carrying `AuraValue` shows a plate (a stand-in keeps the engine's tag; a regular has its own NameTag).
	for _, folderName in T.ModelFolders do
		local f = workspace:FindFirstChild(folderName)
		if f then
			for _, model in f:GetChildren() do
				local head = if model:IsA("Model") then model:FindFirstChild("Head") else nil
				local value = AuraLayout.valueFor(model:GetAttribute(A.ModelAttribute), nil, false)
				if head and value then
					local regular = head:FindFirstChild("NameTag") ~= nil
					local rung = model:GetAttribute("AuraRung")
					add(
						model,
						model,
						value,
						false,
						not regular,
						if type(rung) == "number" then rung else nil,
						false,
						if regular then T.NpcDistance else T.MaxDistance,
						regular or type(rung) ~= "number", -- a stand-in keeps its owner's title row only when it carries the rung
						humanoidName(model)
					)
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		if a.own ~= b.own then
			return a.own
		end
		return a.distance < b.distance
	end)
	return candidates, obstacles
end

local function qualityLevel(): number
	local ok, level = pcall(function()
		return settings().Rendering.QualityLevel.Value
	end)
	return if ok then level else 0
end

-- One declutter pass.
function AuraTags.step()
	local camera = workspace.CurrentCamera
	if not camera or not folder then
		return
	end
	local quality = qualityLevel()
	local low = quality >= 1 and quality <= T.OffQualityMax
	local now = os.clock()
	local wanted: { [any]: boolean } = {}
	if not MogCutscene.isActive() then
		local candidates, obstacles = gather(camera, low)
		local chosen = AuraLayout.place(candidates, obstacles, T.TopMargin, T.Pool)
		for _, c in candidates do
			local shape = chosen[c.id]
			-- a plate that just left the screen waits before it comes back, so a crowd does not make it flicker
			if shape and (slotOf[c.id] ~= nil or now - (hiddenAt[c.id] or -math.huge) >= T.Hysteresis) then
				local slot = slotFor(c.id)
				if slot then
					wanted[c.id] = true
					dress(slot, c, shape)
					setFade(slot, true)
				end
			end
		end
	end
	for id in table.clone(slotOf) do
		if not wanted[id] then
			releaseSlot(id)
		end
	end
	-- forget plates that left long ago (a stand-in's Model must not be held for the whole session)
	for id, at in table.clone(hiddenAt) do
		if now - at > T.Hysteresis + 1 then
			hiddenAt[id] = nil
		end
	end
end

-- How many plates are showing, and how many instances the pool holds (the budget checks).
function AuraTags.stats(): { shown: number, slots: number, instances: number }
	local shown, instances = 0, 0
	for _, s in slots do
		if s.shown then
			shown += 1
		end
		instances += 1 + #s.gui:GetDescendants()
	end
	return { shown = shown, slots = #slots, instances = instances }
end

function AuraTags.start()
	if folder then
		return
	end
	-- a ScreenGui that survives a respawn (a Folder in the PlayerGui is cleared when the character reloads)
	folder = make("ScreenGui", { Name = "AuraTags", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock >= 1 / T.DeclutterHz then
			clock = 0
			local ok, err = pcall(AuraTags.step)
			if not ok then
				warn("[AuraTags]", err)
			end
		end
	end)
end

return AuraTags
