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
local WheelArt = require(Shared.WheelArt)
local WheelLayout = require(Shared.WheelLayout)
local WheelRules = require(Shared.WheelRules)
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

-- The arc colours: each rarity colour pulled towards the dark so item art reads on top of it.
local function fillOf(rarity: string, lit: boolean?, vivid: boolean?, shade: number?): Color3
	-- The classic spin wheel uses the full rarity colour; the small pies pull it towards the dark.
	local base = if vivid then Config.RarityColors[rarity] else Config.RarityColors[rarity]:Lerp(UI.Colors.Ink, 0.35)
	if shade and shade % 2 == 0 then
		base = base:Lerp(UI.Colors.Ink, 0.18) -- every other wedge a shade darker: the banding of a classic wheel
	end
	return if lit then base:Lerp(UI.Colors.White, 0.35) else base
end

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

-- The odds pie ------------------------------------------------------------------------------

-- Draws a wheel's odds as arcs inside `parent` (a still frame of `size` px): a dark disc, two half-disc clip frames
-- (never rotated, a rotated clipping frame renders wrongly) holding one circle per layer whose UIGradient has a hard
-- step through the centre, and a chrome rim. `arcs` is WheelArt.arcs(odds). Returns { setRotation, light, frame }.
-- opts.rim: rim colour. A static pie is about 30 instances; setRotation repaints the layers in place.
local function oddsPie(parent: Instance, size: number, arcs: { any }, opts: any?): any
	opts = opts or {}
	local rim = math.max(3, round(size * (opts.rimWidth or 0.035)))
	local d = size - 2 * rim
	local root = UI.make("Frame", { Name = "Pie", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	-- The arcs are painted one over another inside two clipping half discs, by design: one art object.
	root:SetAttribute("IntendedOverlap", "wheel art: parts of one object")
	root:SetAttribute("IntendedScope", "inside")
	local disc = UI.make("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = UI.Colors.Ink,
		Parent = root,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local halves = {
		right = UI.make("Frame", {
			Name = "RightHalf",
			Position = UDim2.fromOffset(d / 2, 0),
			Size = UDim2.fromOffset(d / 2, d),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = disc,
		}),
		left = UI.make("Frame", {
			Name = "LeftHalf",
			Size = UDim2.fromOffset(d / 2, d),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = disc,
		}),
	}
	local stepTransparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4999, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	local layerFrames = { right = {}, left = {} }
	local function layer(half: string, i: number): Frame
		local frames = layerFrames[half]
		if not frames[i] then
			local circle = UI.make("Frame", {
				Name = "Layer" .. i,
				Position = if half == "right" then UDim2.fromOffset(-d / 2, 0) else UDim2.new(),
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = UI.Colors.Ink,
				BorderSizePixel = 0,
				Visible = false,
				Parent = halves[half],
			}, {
				UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				UI.make("UIGradient", { Transparency = stepTransparency }),
			})
			frames[i] = circle
		end
		return frames[i]
	end
	local ring = UI.make("Frame", {
		Name = "Rim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(d, d),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = root,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), UI.stroke(opts.rimFill or opts.rim or UI.Colors.Muted, rim) })
	-- A thin neon edge on the outside of a dark rim band: the rim reads as its own object, apart from the wedges inside it, and
	-- the dark band is what the pegs and the dividers meet.
	if opts.rimFill then
		UI.make("Frame", {
			Name = "RimEdge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size - 4, size - 4),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = root,
		}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), UI.stroke(opts.rim or UI.Colors.Muted, 2) })
	end
	local pie = { frame = root, ring = ring, size = size, lit = nil :: string? }

	function pie.setRotation(rotation: number)
		if not root.Parent then
			return -- the window closed while the wheel was turning: its frames are gone
		end
		local layers = WheelArt.halfLayers(arcs, rotation)
		for _, half in { "right", "left" } do
			local painted = layers[half]
			for i = 1, math.max(#painted, #layerFrames[half]) do
				local spec = painted[i]
				if spec then
					local circle = layer(half, i)
					circle.Visible = true
					circle.BackgroundColor3 = fillOf(spec.rarity, pie.lit == spec.rarity .. ":" .. tostring(spec.index), opts.vivid, spec.index)
					circle:FindFirstChildOfClass("UIGradient").Rotation = spec.edge
				elseif layerFrames[half][i] then
					layerFrames[half][i].Visible = false
				end
			end
		end
		pie.rotation = rotation
	end

	function pie.light(rarity: string?)
		pie.lit = rarity
		pie.setRotation(pie.rotation or 0)
	end

	pie.setRotation(opts.rotation or 0)
	return pie
end

-- The spin wheel: the odds pie plus a ring of pegs, a featured prize on each wide arc, a hub and a flapper pointer.
-- `award` is the prize the server gave and `landing` the wheel angle the pointer will stop at: the wedge the pointer stops on
-- shows that prize, so what the wheel shows under the pointer is what the player wins.
local function spinWheel(
	parent: Instance,
	size: number,
	wedges: { any },
	tierKey: string,
	featured: { [string]: any },
	award: any?,
	landing: number?,
	rim: Color3?,
	shimmer: boolean?,
	poolId: string?
): any
	local cfg = spin()
	local holder = UI.make("Frame", { Name = "WheelLayer", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	holder:SetAttribute("IntendedOverlap", "wheel art: parts of one object")
	holder:SetAttribute("IntendedScope", "inside") -- covers the wheel's own parts only: a card laid over it is still found
	local pie = oddsPie(holder, size, wedges, {
		rim = rim or (if tierKey == "basic" then UI.Colors.Text else UI.PlaceColors.Wheel),
		rimFill = UI.Colors.Outline,
		rimWidth = WheelLayout.Ring.rimWidth,
		vivid = true,
	})
	-- Pegs turn with the wheel: a plain frame (never a clipping one) holding 24 cream dots on the rim.
	local pegRing = UI.make("Frame", {
		Name = "Pegs",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = holder,
	})
	local pegSize = math.max(5, round(size * 0.026))
	local rimPx = math.max(3, round(size * WheelLayout.Ring.rimWidth))
	local pegRadius = size / 2 - rimPx / 2 -- the pegs sit in the middle of the dark rim band
	for i = 0, cfg.Pegs - 1 do
		local a = math.rad(i * 360 / cfg.Pegs + 180 / cfg.Pegs)
		UI.make("Frame", {
			Name = "Peg" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * pegRadius, 0.5, -math.cos(a) * pegRadius),
			Size = UDim2.fromOffset(pegSize, pegSize),
			BackgroundColor3 = UI.Colors.Text,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = pegRing,
		}, { UI.corner(999) })
	end
	-- The classic wheel: every arc is cut into wedges by dark divider lines (they turn with the pegs), and a real prize
	-- of that wedge's rarity sits on each one, upright, riding the wheel. Each rarity still covers exactly its share.
	local hubRadius = size * 0.08
	local rimRadius = size / 2 - rimPx -- the dividers run from the hub to the rim band
	for i, w in wedges do
		local before = wedges[(i - 2) % #wedges + 1]
		-- a divider is 3 px: beside an arc narrower than 6 degrees it would hide that arc, so it is left out
		if w.to - w.from < 6 or before.to - before.from < 6 then
			continue
		end
		local a = math.rad(w.from)
		local mid = (hubRadius + rimRadius) / 2
		UI.make("Frame", {
			Name = "Divider" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(a) * mid, 0.5, -math.cos(a) * mid),
			Size = UDim2.fromOffset(3, rimRadius - hubRadius),
			Rotation = w.from,
			BackgroundColor3 = UI.Colors.Outline,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = pegRing,
		})
	end
	local chipSize = round(size * WheelLayout.Ring.chipSize) -- one size; neighbours on an 18 degree wedge do not touch (wheellayout.spec)
	local chips = {}
	local byRarity = {}
	local shimmerTiles = 0 -- the wedges that get a chip: the shimmer spreads its phases over them
	for _, w in wedges do
		if w.to - w.from >= cfg.ChipMinDegrees then
			shimmerTiles += 1
		end
	end
	local shimmerIndex = 0
	for _, rarity in RARITIES do
		local items = table.clone(Catalog.pool(poolId)[rarity] or {})
		table.sort(items, function(a, b)
			if (a.icon ~= nil) ~= (b.icon ~= nil) then
				return a.icon ~= nil
			end
			return a.id < b.id
		end)
		if featured[rarity] then
			table.insert(items, 1, featured[rarity]) -- the featured prize (the pedestal's) comes first
		end
		byRarity[rarity] = items
	end
	for _, w in wedges do
		if w.to - w.from >= cfg.ChipMinDegrees then
			local items = byRarity[w.rarity]
			local item = if #items > 0 then items[(w.index - 1) % #items + 1] else nil
			if award and landing and landing >= w.from and landing < w.to then
				item = award
			end
			local disc = itemDisc(holder, item, w.rarity, chipSize, 2)
			disc.Name = "FaceChip" .. w.rarity .. w.index
			disc.AnchorPoint = Vector2.new(0.5, 0.5)
			raise(disc, 4)
			if shimmer and item then
				shimmerIndex += 1
				PrizeShimmer.add(disc, w.rarity, shimmerIndex, shimmerTiles) -- after raise: the stars take the disc's ZIndex
			end
			table.insert(chips, { arc = w, disc = disc })
		end
	end
	local hub = UI.make("Frame", {
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.16, 0.16),
		BackgroundColor3 = UI.Colors.Accent,
		ZIndex = 5,
		Parent = holder,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2) })
	-- The flapper: a cream diamond that kicks aside as a peg passes. It sits inside the box, its tip on the rim.
	local pointer = UI.make("Frame", {
		Name = "Pointer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(20, 26),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = holder,
	})
	UI.make("Frame", {
		Name = "Tip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(10, 12),
		Size = UDim2.fromOffset(15, 15),
		Rotation = 45,
		BackgroundColor3 = UI.Colors.Text,
		Parent = pointer,
	}, { UI.corner(3), UI.stroke(UI.Colors.Outline, 2) })

	raise(pointer, 6)
	local wheel = { frame = holder, pie = pie, pointer = pointer }
	local function placeChips(rotation: number)
		local radius = size * WheelLayout.Ring.chipRadius -- one ring for every prize, out near the rim
		for _, c in chips do
			local a = math.rad(c.arc.center + rotation)
			c.disc.Position = UDim2.new(0.5, math.sin(a) * radius, 0.5, -math.cos(a) * radius)
		end
	end
	function wheel.setRotation(rotation: number)
		pie.setRotation(rotation)
		pegRing.Rotation = rotation
		placeChips(rotation)
		wheel.rotation = rotation
	end
	function wheel.light(rarity: string?)
		pie.light(rarity)
	end
	function wheel.kick()
		if UI.reducedMotion() then
			return
		end
		pointer.Rotation = cfg.FlapperDegrees
		TweenService:Create(pointer, TweenInfo.new(cfg.FlapperSeconds * 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
	end
	wheel.setRotation(0)
	hub.Parent = holder
	return wheel
end

-- The list's wheel (ticket ui-art-and-content, R-0039, UI-14): the reveal wheel's finish at the cabinet's size. A pie under
-- WheelLayout.Finish.PegsFrom px (the phone's 72 and 92) is the odds pie with a neon rim in the tier colour, the ink band, a gold hub
-- and a gloss sheen, all code shapes; the wide list's 208 px is the full reveal wheel (pegs, dividers, a featured prize on each wide
-- arc). Returns the frame to place.
local function listWheel(parent: Instance, size: number, wheel: any, tier: string, featured: { [string]: any }, arcs: { any }, shimmer: boolean?): Frame
	local F = WheelLayout.Finish
	if WheelLayout.fullWheel(size) then
		local wedges = WheelArt.layout(wheel.odds, spin().WedgeDegrees)
		local full = spinWheel(parent, size, wedges, tier, featured, nil, nil, TIER_TRIM[tier], shimmer, WheelRules.poolId(wheel))
		return full.frame
	end
	local pie = oddsPie(parent, size, arcs, { rim = TIER_TRIM[tier], rimFill = UI.Colors.Outline, rimWidth = 0.06, vivid = true })
	local root = pie.frame
	UI.make("Frame", {
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(F.HubSize, F.HubSize),
		BackgroundColor3 = UI.Colors.Accent,
		ZIndex = 5,
		Parent = root,
	}, { UI.corner(999), UI.stroke(UI.Colors.Outline, 2) })
	-- the gloss: a soft white ellipse along the upper left of the face, turned to follow the rim
	UI.make("Frame", {
		Name = "Sheen",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.36, 0.28),
		Size = UDim2.fromScale(F.SheenSize * 0.74, F.SheenHeight * 0.74),
		Rotation = -33,
		BackgroundColor3 = UI.Colors.White,
		BackgroundTransparency = F.SheenTransparency,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 4,
		Parent = root,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	return root
end

-- A shut cabinet's art: a round veil dims a pie or a prize disc.
local function veil(parent: Instance, size: number)
	UI.make("Frame", {
		Name = "Veil",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UI.Colors.Ink,
		BackgroundTransparency = WheelLayout.Shut.veil,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 8,
		Parent = parent,
	}, { UI.corner(999) })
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
	badge:SetAttribute("IntendedOverlap", "lock badge on the pie corner")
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
		return { "Wait for the wheel", "Wheel is busy", "Wait" }
	elseif lower:find("paused") or lower:find("down") then
		return { "Spins are paused", "Paused" }
	elseif lower:find("soon") then
		return { "Coming soon", "Soon" }
	end
	return { "Can't spin now", "Busy" }
end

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

function WheelMenu.openList(host: any)
	local plus = host.shopAllowed()
	local listed = WheelRules.listed()
	local shutAt = {}
	for order, item in listed do
		shutAt[order] = item.shut
	end
	local layout = layoutOf(host, "list", { plus = plus, shut = shutAt })
	local S, mode = layout.sizes, layout.mode
	-- the plus beside the balance leaves a phone held upright little room: the tab says "Wheels" there
	local panel, body, _, parts = openPanel(host, if plus and layout.frameMode == "narrow" then "Wheels" else "Prize Wheels", { plus = plus })
	local view = rectNamed(layout, "Cabinets")
	local cabinets
	if view.scroll then
		-- Stacked cabinets scroll up and down only. The frame starts a rim above and beside the body, so the cabinets'
		-- edges are not cut and the padding puts the first cabinet on the body's top (the layout's rects).
		local rim = WheelLayout.Finish.RimEdge
		cabinets = UI.make("ScrollingFrame", {
			Name = "Cabinets",
			Position = UDim2.fromOffset(-rim, -rim),
			Size = UDim2.new(1, 2 * rim, 1, rim),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(0, view.contentH + 2 * rim),
			Parent = body,
		}, { UI.padding(rim) })
		cabinets:SetAttribute("LayoutRegion", "Cabinets")
	else
		cabinets = frame(body, "Cabinets", UDim2.fromScale(1, 1))
	end
	list(cabinets, {
		fill = if mode == "narrow" then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = WheelLayout.Gap,
		h = Enum.HorizontalAlignment.Center,
		v = if view.scroll then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center,
	})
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
		local arcs = WheelArt.arcs(wheel.odds)
		local pool = Catalog.pool(listing.poolId)
		local featured = featuredItems(listing.poolId)
		local tier = TIER_OF[wheel.id] or "basic"
		local cabRect = rectNamed(layout, "Cab" .. order)
		local trim = UI.stroke(TIER_TRIM[tier], WheelLayout.Finish.RimEdge)
		local cab = UI.make("Frame", {
			Name = "Cabinet" .. wheel.id,
			Size = UDim2.fromOffset(cabRect.w, cabRect.h),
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
			local count = pool[rarity] and #pool[rarity] or 0
			return if count > 0 then featured[rarity] else nil
		end
		-- The name, with the star before it on the season cabinet. `centred` is the phone held sideways, where the name has
		-- its own row; elsewhere it shares the row with the cost stub.
		local function buildName(parent: Instance, height: number, centred: boolean)
			local text = wheel.name:gsub(" Wheel", "")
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
			pie = listWheel(mid, S.pie, wheel, tier, featured, arcs)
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
			pie = listWheel(top, S.pie, wheel, tier, featured, arcs)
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
			pie = listWheel(pieRow, S.pie, wheel, tier, featured, arcs, not shut)
			nameAndCost(cab, WheelLayout.NameRow).LayoutOrder = 2
			buildChips(cab).LayoutOrder = 3
		end
		pieTap(pie, wheel.name, openOdds)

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
			veil(pie, S.pie)
			lockBadge(pie)
		end
	end

	local function renderSlots()
		local spinnable = State.spinnable()
		for _, e in entries do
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
					text = "Spin",
					size = UDim2.fromScale(1, 1),
					maxTextSize = S.spinText, -- one line, not the button's full height (LB2)
					onClick = function()
						if host.isBusy() then
							plateMessage(parts, "Wait for the wheel to stop.")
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

-- A burst of small pieces from the middle of `parent`, in the rarity colour and cream, that fly outward and vanish.
local function revealBurst(parent: Instance, rarity: string, origin: UDim2)
	if UI.reducedMotion() then
		return
	end
	local fx = parent:FindFirstChild("FxLayer")
	if not fx then
		return
	end
	local count = spin().Burst[rarity] or 8
	local rng = Random.new()
	for i = 1, count do
		local piece = UI.make("Frame", {
			Name = "Burst" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = origin,
			Size = UDim2.fromOffset(8, 8),
			Rotation = rng:NextInteger(0, 90),
			BackgroundColor3 = if i % 2 == 0 then Config.RarityColors[rarity] else UI.Colors.Text,
			BorderSizePixel = 0,
			ZIndex = 21,
			Parent = fx,
		}, { UI.corner(2) })
		local a = (i / count) * math.pi * 2 + rng:NextNumber() * 0.4
		local dist = 50 + rng:NextNumber() * 50
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = origin + UDim2.fromOffset(math.sin(a) * dist, -math.cos(a) * dist), BackgroundTransparency = 1, Rotation = piece.Rotation + 120 }
		)
		tween.Completed:Once(function()
			piece:Destroy()
		end)
		tween:Play()
	end
end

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

-- Spins the wheel to the rolled rarity and shows the prize. `result` is the server's WheelResult.
local function runSpin(host: any, result: any)
	local wheelDef = WheelRules.find(result.wheel)
	assert(wheelDef, "no wheel " .. tostring(result.wheel)) -- showSpin reports it: never another wheel's odds
	local poolId = WheelRules.poolId(wheelDef)
	local item = Catalog.get(result.itemId)
	local wedges = WheelArt.layout(wheelDef.odds, spin().WedgeDegrees) -- the wedges of each rarity are spread round the wheel, mixed with the others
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
	end
	local tierKey = TIER_OF[wheelDef.id] or "basic"
	local featured = featuredItems(poolId)

	local wheelRect = rectNamed(layout, "Wheel")
	local sideRect = rectNamed(layout, "SideColumn")
	local wrap = frame(body, "Spin", UDim2.fromScale(1, 1))
	list(wrap, {
		fill = if mode == "narrow" then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		gap = WheelLayout.Space.wheelGap,
		h = Enum.HorizontalAlignment.Center,
		v = Enum.VerticalAlignment.Top, -- the wheel keeps the clear room under it (WheelLayout.RevealClear)
	})
	local wheelHolder = frame(wrap, "WheelBox", UDim2.fromOffset(wheelRect.w, wheelRect.h))
	wheelHolder.LayoutOrder = 1
	-- The computed stop: inside a wedge of the rolled rarity, clear of the wedge's edges.
	local rarity = if item then item.rarity else "Common"
	local rng = Random.new()
	local landing = WheelArt.pickWedgeLanding(wedges, rarity, rng, cfg.EdgeDegrees)
	local final = WheelArt.finalRotation(0, landing, Config.WheelArt.Turns)
	local wheel = spinWheel(wheelHolder, wheelRect.w, wedges, tierKey, featured, item, landing, nil, true, poolId)
	local side = frame(wrap, "SideColumn", UDim2.fromOffset(sideRect.w, sideRect.h))
	side.LayoutOrder = 2
	list(side, { gap = WheelLayout.Space.cardGap, h = Enum.HorizontalAlignment.Center, v = Enum.VerticalAlignment.Center })
	-- The featured strip, as a legend while it turns.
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
	local fx = frame(body, "FxLayer", UDim2.fromScale(1, 1), { ZIndex = 20, ClipsDescendants = true }) -- the burst never leaves the body
	fx:SetAttribute("IntendedOverlap", "reveal burst over the wheel and card")
	fx.Active = false

	if item and item.icon then
		task.spawn(ContentProvider.PreloadAsync, ContentProvider, { item.icon }) -- the reveal should not flash its placeholder
	end

	if UI.reducedMotion() then
		wheel.setRotation(final)
	else
		local windUp = -cfg.WindUpDegrees
		local t0 = os.clock()
		local last = 0
		-- Wind-up: back a few degrees, then the spin (3.2 s, faster or slower with the quicker-reveal perk).
		local duration = cfg.SpinSeconds * Perks.revealFactor()
		local alive = true
		panel.Destroying:Once(function()
			alive = false
		end)
		while alive do
			local t = os.clock() - t0
			local r
			if t < cfg.WindUpSeconds then
				r = windUp * math.sin((t / cfg.WindUpSeconds) * math.pi / 2)
			else
				r = WheelArt.spinAngle(windUp, final, (t - cfg.WindUpSeconds) / duration)
			end
			wheel.setRotation(r)
			if WheelArt.ticksBetween(last, r, cfg.Pegs) > 0 and t > cfg.WindUpSeconds then
				Sfx.play("BrickPop", cfg.TickVolume, cfg.TickPitch)
				wheel.kick()
			end
			last = r
			if t >= cfg.WindUpSeconds + duration then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if panel.Parent then
			wheel.setRotation(final)
		end
	end
	if not panel.Parent then
		host.setBusy(false)
		return
	end
	-- light only the wedge the pointer stopped on (the whole rarity would light wedges all round the wheel)
	local landed = wedges[1]
	for _, w in wedges do
		if landing >= w.from and landing < w.to then
			landed = w
		end
	end
	wheel.light(landed.rarity .. ":" .. landed.index)
	if not UI.reducedMotion() then
		task.wait(cfg.HoldSeconds)
	end
	if not panel.Parent then
		host.setBusy(false)
		return
	end

	-- The reveal replaces the strip: the prize on a neutral disc in a rarity ring, its rarity and name, then one line.
	strip:Destroy()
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
	local artSize = rectNamed(rlayout, "Art").w -- smaller than the mode's size on a low tablet screen
	local artBox = frame(card, "Art", UDim2.fromOffset(artSize, artSize))
	artBox.LayoutOrder = 1
	local disc = itemDisc(artBox, item, rarity, artSize, 4)
	disc.Name = "ArtDisc"
	local text =
		frame(card, "Text", if onTop then UDim2.new(1, 0, 1, -(artSize + WheelLayout.Space.card)) else UDim2.new(1, -(artSize + WheelLayout.Space.card), 1, 0))
	text.LayoutOrder = 2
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
	if not UI.reducedMotion() then
		-- the card settles in from a little smaller, with no overshoot onto the wheel (the brief designs that out); the rays of the
		-- brief are left out: they were wider than the panel and lay over the buttons
		local pop = UI.make("UIScale", { Scale = 0.92, Parent = card })
		TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local centre = wheel.frame.AbsolutePosition - fx.AbsolutePosition + wheel.frame.AbsoluteSize / 2
		if item then
			revealBurst(body, rarity, UDim2.fromOffset(centre.X, centre.Y))
		end
	end
	Sfx.play("Collect", 0.6) -- PrizeReveal when picked

	-- The way out: back to the wheels or done. No spin-again and no shop link: every spin goes through the odds.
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
		text = "Wheels",
		icon = "left", -- the drawn arrow, in the button's own centred icon-plus-words group
		size = wide(0.5),
		onClick = function()
			host.openWheels()
		end,
	})
	backButton.Name = "BackToWheels"
	backButton.LayoutOrder = if mode == "narrow" then 1 else 2
	-- Armed after a moment, so the tap that started the spin cannot dismiss the prize.
	for _, b in { doneButton, backButton } do
		b.Active = false
	end
	task.delay(cfg.RevealGuardSeconds, function()
		for _, b in { doneButton, backButton } do
			if b.Parent then
				b.Active = true
			end
		end
	end)
	if closeButton and closeButton.Parent then
		UI.setArcadeEnabled(closeButton, true)
	end
	host.setBusy(false)
end

-- Spins and reveals; an error anywhere in it never leaves the wheel busy (the window would refuse to close for good).
function WheelMenu.showSpin(host: any, result: any)
	local ok, err = pcall(runSpin, host, result)
	if not ok then
		host.setBusy(false)
		warn("[WheelMenu] " .. tostring(err))
	end
end

return WheelMenu
