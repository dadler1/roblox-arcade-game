--!nonstrict
-- Cosmetic perks, client side (card cosmetic-perks, card A). The server decides what is on (PerkService sets
-- PerkContext, PerkWalk, PerkOn and PerkPaused on the player); this shows it: the perk token on tiles, the rack
-- of worn perks in Customize, the line on a prize reveal, and a one-time toast the first time each kind is worn
-- in a session. Other players see nothing of it.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local PerkRules = require(Shared.PerkRules)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer

local Perks = {}

-- The server's PerkOn and PerkPaused lists as sets, rebuilt only when they change (FriendPins asks every frame).
local sets: { [string]: { [string]: boolean } } = { PerkOn = {}, PerkPaused = {} }

local function rebuild(name: string)
	local set = {}
	local value = player:GetAttribute(name)
	if type(value) == "string" and value ~= "" then
		for part in value:gmatch("[^,]+") do
			set[part] = true
		end
	end
	sets[name] = set
end

for name in sets do
	rebuild(name)
	player:GetAttributeChangedSignal(name):Connect(function()
		rebuild(name)
	end)
end

-- Whether a kind is working for this player right now.
function Perks.on(kind: string): boolean
	return sets.PerkOn[kind] == true
end

function Perks.paused(kind: string): boolean
	return sets.PerkPaused[kind] == true
end

-- Why worn perks are paused now ("Off in mogs"), or nil.
function Perks.pauseReason(): string?
	if next(sets.PerkPaused) == nil then
		return nil
	end
	return Config.Perks.OffReasons[player:GetAttribute("PerkContext") or "off"] or Config.Perks.OffReasons.off
end

-- The share of a reveal's length that stays (1 unless a quicker-reveals perk is on).
function Perks.revealFactor(): number
	if Perks.on("fastReveal") then
		return Config.Perks.Kinds.fastReveal.value
	end
	return 1
end

-- The perk kind an item shows a token for: its own kind, if that kind is built.
function Perks.kindOf(item: any): string?
	local kind = item and item.perk
	local def = kind and Config.Perks.Kinds[kind]
	if def and def.enabled and (item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back") then
		return kind
	end
	return nil
end

-- The worn perk kinds from the profile, each once, in rack order, built kinds only.
function Perks.wornKinds(): { string }
	local items = {}
	for _, id in State.profile.equipped or {} do
		local item = Catalog.get(id)
		if item then
			table.insert(items, item)
		end
	end
	local out = {}
	for _, entry in PerkRules.worn(items) do
		if Config.Perks.Kinds[entry.kind].enabled then
			table.insert(out, entry.kind)
		end
	end
	return out
end

-- One perk token: a cream disc with a dark ring and the kind's icon. The placeholder glyphs are coloured emoji,
-- which are unreadable on a dark disc; when the white icon PNGs are uploaded (Icons.luau) the disc can go back
-- to Ink with a cream ring. `dim` draws it paused. Children keep the default ZIndex: a higher ZIndex on the
-- disc would draw it over its own ring and icon (the menus use global z-ordering).
function Perks.token(kind: string, size: number, dim: boolean?): GuiObject
	local def = Config.Perks.Kinds[kind]
	local fade = if dim then 0.5 else 0
	local ring = UI.stroke(UI.Colors.Outline, 2)
	ring.Transparency = fade
	local disc = UI.make("Frame", {
		Name = "PerkToken",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UI.Colors.Text,
		BackgroundTransparency = fade,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(1, 0) }), ring })
	disc:SetAttribute("Kind", kind)
	local iconSize = math.floor(size * 0.64)
	local icon = UI.icon(def.icon, iconSize)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	if icon:IsA("TextLabel") then
		icon.TextTransparency = fade
	else
		icon.ImageTransparency = fade
	end
	icon.Parent = disc
	return disc
end

-- Puts the token on a prize or Customize tile (UI.itemTile) at the art's bottom-left corner, clear of the
-- silhouette's middle. Items without a built perk get nothing.
function Perks.markTile(tile: Frame, item: any, size: number?)
	local kind = Perks.kindOf(item)
	if not kind then
		return
	end
	local camera = workspace.CurrentCamera
	local px = size
		or (
			if camera
					and math.max(camera.ViewportSize.X, camera.ViewportSize.Y) >= 1000
					and math.min(camera.ViewportSize.X, camera.ViewportSize.Y) >= 700
				then 32
				else 28
		)
	local token = Perks.token(kind, px)
	token.AnchorPoint = Vector2.new(0.5, 0.5)
	-- The art is 72 wide, centred, from y 4: its top-left corner, clear of the silhouette's middle and of
	-- the name below (the worn check badge is at the top right).
	token.Position = UDim2.new(0.5, -36 + px / 2 - 2, 0, 4 + px / 2 - 2)
	token.Parent = tile
	-- What the perk does, as a line you can read without holding the tile: between the name (y 78 to 112) and the pill.
	UI.label({
		Name = "PerkCaption",
		Position = UDim2.fromOffset(4, 112),
		Size = UDim2.new(1, -8, 0, 20),
		Text = Config.Perks.Kinds[kind].short,
		Font = UI.BodyFont,
		TextColor3 = UI.Colors.Muted,
		TextScaled = false,
		TextSize = Config.UIKit.MinText,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = tile,
	})
end

-- The rack: one token and its short line per worn perk, in rack order. Nothing (no frame at all) when no built
-- perk is worn, so the strip takes no room. Paused kinds are dimmed and the reason is added.
function Perks.rack(parent: Instance, layoutOrder: number?): Frame?
	local kinds = Perks.wornKinds()
	if #kinds == 0 then
		return nil
	end
	local rack = UI.make("Frame", {
		Name = "PerkRack",
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = layoutOrder or 0,
		Parent = parent,
	}, {
		UI.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local reason = Perks.pauseReason()
	for i, kind in kinds do
		local dim = Perks.paused(kind)
		local pair = UI.make(
			"Frame",
			{ Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = i, Parent = rack },
			{
				UI.make(
					"UIListLayout",
					{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }
				),
			}
		)
		local token = Perks.token(kind, 32, dim)
		token.LayoutOrder = 1
		token.Parent = pair
		local text = Config.Perks.Kinds[kind].short
		if dim and reason then
			text = text .. " · " .. reason
		end
		UI.label({
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			TextScaled = false,
			TextSize = 16,
			Font = UI.BodyFont,
			TextColor3 = if dim then UI.Colors.Muted else UI.Colors.Text,
			LayoutOrder = 2,
			Parent = pair,
		})
	end
	return rack
end

-- The perk line on a prize reveal: the token and the kind's line, on a pill. nil when the item has no perk.
-- `compact` (a short screen) is a 24 px pill with the short line, sized to its text, for the card's corner.
function Perks.revealLine(item: any, compact: boolean?): Frame?
	local kind = Perks.kindOf(item)
	if not kind then
		return nil
	end
	local pill = UI.make("Frame", {
		Name = "PerkLine",
		Size = if compact then UDim2.fromOffset(150, 24) else UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = UI.Colors.Panel,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(1, 0) }), UI.stroke(UI.Colors.Outline, 2) })
	local token = Perks.token(kind, if compact then 20 else 24)
	token.AnchorPoint = Vector2.new(0, 0.5)
	token.Position = UDim2.new(0, 4, 0.5, 0)
	token.Parent = pill
	UI.label({
		Position = UDim2.new(0, if compact then 28 else 34, 0, 0),
		Size = UDim2.new(1, if compact then -34 else -42, 1, 0),
		Text = if compact then Config.Perks.Kinds[kind].short else Config.Perks.Kinds[kind].line,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = false,
		TextSize = Config.UIKit.MinText,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = UI.BodyFont,
		Parent = pill,
	})
	return pill
end

-- Shows the first-equip toast once per kind per session. `toast(text, seconds)` is Main's toast.
function Perks.start(toast: (string, number?) -> ())
	local seen: { [string]: boolean } = {} -- kinds already toasted (or worn at join) this session
	local worn: { [string]: boolean } = {}
	local first = true
	local function check()
		local now = {}
		for _, kind in Perks.wornKinds() do
			now[kind] = true
			if not first and not worn[kind] and not seen[kind] then
				seen[kind] = true
				toast(Config.Perks.Kinds[kind].toast, Config.Perks.ToastSeconds)
			end
		end
		worn = now
		first = false
	end
	-- The first profile from the server is the baseline: what is worn at join gets no toast.
	State.changed:Connect(check)
end

return Perks
