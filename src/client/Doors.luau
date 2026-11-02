--!nonstrict
-- The HUD's row of doors (docs/ui/hud-doors.md): Spin!, Style, Emotes, Gift, Goals, Mog and
-- Help in the top-right corner, the ticket readout and the shop "+" at the top left. Door
-- owners register their door here; DoorLayout says where each one goes and this module
-- applies it again whenever the screen changes shape or a door appears or hides.

local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local DoorLayout = require(game.ReplicatedStorage.Shared.DoorLayout)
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

local function size(): Vector2
	return hud.AbsoluteSize
end

-- Places every door that is present (and hides the rest).
local function layout()
	if not hud then
		return
	end
	local d = DoorLayout.spec(size())
	local result = DoorLayout.slots(size(), present)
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
	if not hud then
		return 70
	end
	return math.max(DoorLayout.below(size(), present), 70)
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
	local result = DoorLayout.slots(size(), present)
	local rank = 0
	for _, id in Config.Doors.Order do
		local door, slot = doors[id], result.slots[id]
		if door and slot then
			local frame = door.frame
			local home = frame.Position
			frame.Position = home - UDim2.fromOffset(0, Config.Doors.DropFrom)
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
