--!nonstrict
-- The HUD's doors (docs/ui/hud-doors.md): Style, Emotes, Arena and Help in the top-right corner, Gift and Goals
-- at the bottom left and Spin! at the bottom right (inside the thumb zones), the ticket readout and the shop "+"
-- at the top left. Door owners register their door here; DoorLayout says where each one goes and this module
-- applies it again whenever the screen changes shape or a door appears or hides.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local DoorLayout = require(game.ReplicatedStorage.Shared.DoorLayout)
local TournamentLayout = require(game.ReplicatedStorage.Shared.TournamentLayout)
local ToastQueue = require(game.ReplicatedStorage.Shared.ToastQueue)
local Door = require(script.Parent.Door)
local UI = require(script.Parent.UI)

local Doors = {}

local hud: ScreenGui
local group: Frame
local doors: { [string]: any } = {}
local present: { [string]: boolean } = {} -- doors that exist for this player right now (Goals waits for its unlock)
local groupVisible = true
local lastHop: { [string]: number } = {}
local listeners: { () -> () } = {}
local bannerSpan: { x: number, w: number }? = nil -- the tournament banner on screen ({ x, w }): the hint line and toasts share its axis
local topExtra = 0 -- px a banner at the top reserves, so toasts and hints drop under it (Doors.setTopExtra)

local function size(): Vector2
	return hud.AbsoluteSize
end

-- The thumbstick and the jump button are on screen: the bottom doors keep out of their corners.
local function touch(): boolean
	return UserInputService.TouchEnabled
end

-- Places every door that is present (and hides the rest).
local function layout()
	if not hud then
		return
	end
	local d = DoorLayout.spec(size())
	local result = DoorLayout.slots(size(), present, touch())
	for id, door in doors do
		local slot = result.slots[id]
		door.frame.Visible = groupVisible and slot ~= nil
		if slot then
			door.layout(slot, d)
		end
	end
	for _, fn in listeners do
		task.defer(fn)
	end
end

-- Calls `fn` whenever the doors are placed again (a door appears, or the screen changes shape), so a
-- hint line or a banner under them can follow.
function Doors.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

-- Adds a door and returns it. opts as for Door.new, plus `id`; `present` says whether it shows
-- at once (false for a door that waits, like Goals).
function Doors.add(id: string, opts: { [string]: any }): any
	local door = Door.new(group, {
		id = id,
		name = opts.name,
		icon = opts.icon,
		word = Config.Doors.Words[id],
		primary = id == "spin",
		kind = Config.Doors.Kind[id],
		onClick = opts.onClick,
	})
	doors[id] = door
	present[id] = opts.present ~= false
	layout()
	return door
end

function Doors.get(id: string): any
	return doors[id]
end

-- A door appears or hides (Goals before the first game, Gift before its first appearance).
function Doors.setPresent(id: string, on: boolean)
	if present[id] == on then
		return
	end
	present[id] = on
	layout()
end

-- The top edge for a toast, a hint line or a banner that must clear the doors.
function Doors.below(): number
	return Doors.belowDoors() + topExtra
end

-- The same without the banner's extra: the bottom edge of the doors themselves.
function Doors.belowDoors(): number
	if not hud then
		return 70
	end
	return math.max(DoorLayout.below(size(), present), 70)
end

-- Calls every listener again (the banner appeared, moved or went: the hint line and toasts follow it).
function Doors.changed()
	for _, fn in listeners do
		task.defer(fn)
	end
end

-- The tournament banner on screen as { x, w } in the Hud's pixels, or nil when none shows (R-0049 finding 4: the hint line and the toasts
-- take its centre and width, TournamentLayout.shared).
function Doors.setBanner(span: { x: number, w: number }?)
	local same = (span == nil and bannerSpan == nil) or (span ~= nil and bannerSpan ~= nil and span.x == bannerSpan.x and span.w == bannerSpan.w)
	if not same then
		bannerSpan = span
		Doors.changed()
	end
end

local function hudSize(): Vector2
	if hud then
		return hud.AbsoluteSize
	end
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1920, 1080)
end

-- Where a toast goes (R-0049 finding 2): { top, cx, w } for a toast at most `maxW` wide (and 0.8 of the screen) and `h` tall: under the
-- doors and the banner, centred on the screen, or in the band right of the bottom-left column when it would touch it.
function Doors.toastRect(maxW: number, h: number): { top: number, cx: number, w: number }
	local top = Doors.below()
	local s = hudSize()
	local span = DoorLayout.noticeSpan(s, present, touch(), top, h, math.min(maxW, ToastQueue.width(s.X)))
	return { top = top, cx = span.cx, w = span.w }
end

-- Puts a toast card where Doors.toastRect says. The card keeps its size limits as attributes, so a later call (a door appeared, the banner
-- came) can move it without them; `positionOnly` leaves the size alone (a card that sizes itself).
function Doors.placeToast(frame: GuiObject, maxW: number?, h: number?, positionOnly: boolean?)
	if maxW then
		frame:SetAttribute("NoticeMaxW", maxW)
	end
	if h then
		frame:SetAttribute("NoticeH", h)
	end
	local height: number = (frame:GetAttribute("NoticeH") :: number?) or frame.AbsoluteSize.Y
	local r = Doors.toastRect((frame:GetAttribute("NoticeMaxW") :: number?) or 440, height)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0, r.cx, 0, r.top)
	if not positionOnly then
		frame.Size = UDim2.fromOffset(r.w, height)
	end
end

-- Where the first-steps hint line goes: { top, cx, w, h, fits }. While the banner shows it takes the banner's axis and width, else it is
-- centred at `maxW`; its height is cut to the room above the bottom-left column, and `fits` is false when that is under
-- Config.Doors.NoticeMinHeight (the line waits rather than cover a door).
function Doors.hintRect(maxW: number, h: number): { top: number, cx: number, w: number, h: number, fits: boolean }
	local top = Doors.below()
	local s = hudSize()
	local shared = TournamentLayout.shared(s.X, bannerSpan, maxW)
	if not bannerSpan then
		-- clear of the ticket pill, the + and the earned-today bar; the band right of them when centred it would be a sliver
		local axis = DoorLayout.noticeAxis(s, top, shared.cx, shared.w)
		shared.cx, shared.w = axis.cx, axis.w
	end
	local room = DoorLayout.roomAbove(s, present, touch(), shared.cx - shared.w / 2, shared.w, top)
	local height = math.min(h, room)
	return { top = top, cx = shared.cx, w = shared.w, h = height, fits = height >= Config.Doors.NoticeMinHeight }
end

-- A banner at the top reserves its height so toasts and hints drop under it.
function Doors.setTopExtra(px: number)
	if px ~= topExtra then
		topExtra = px
		for _, fn in listeners do
			task.defer(fn)
		end
	end
end

-- The HUD hides during a game, a results card and (on phones) a menu; the doors drop back in
-- when it returns, staggered from the corner.
function Doors.setVisible(visible: boolean)
	if not hud or visible == groupVisible then
		return
	end
	groupVisible = visible
	for _, door in doors do
		door.reset()
	end
	layout()
	if not visible or UI.reducedMotion() then
		return
	end
	local result = DoorLayout.slots(size(), present, touch())
	local rank = 0
	for _, id in Config.Doors.Order do
		local door, slot = doors[id], result.slots[id]
		if door and slot then
			local frame = door.frame
			local home = frame.Position
			-- the top doors drop in from above, the bottom ones rise from below
			local fromBelow = slot.pos.Y > size().Y / 2
			frame.Position = home + UDim2.fromOffset(0, if fromBelow then Config.Doors.DropFrom else -Config.Doors.DropFrom)
			TweenService:Create(
				frame,
				TweenInfo.new(Config.Doors.DropSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, rank * Config.Doors.DropStagger),
				{ Position = home }
			):Play()
			rank += 1
		end
	end
end

-- Gift and Goals hop when something is waiting, at most once per HopCooldownSeconds.
function Doors.attention(ids: { string })
	if UI.reducedMotion() then
		return
	end
	for _, id in ids do
		if doors[id] and doors[id].frame.Visible and os.clock() - (lastHop[id] or -math.huge) >= Config.Doors.HopCooldownSeconds then
			lastHop[id] = os.clock()
			doors[id].hop()
		end
	end
end

function Doors.start(parent: ScreenGui)
	hud = parent
	group = UI.make("Frame", { Name = "Doors", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, Parent = hud })
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	task.defer(layout) -- the safe area is known one frame later
end

return Doors
