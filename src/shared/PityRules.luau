--!nonstrict
-- The pick meter (card fair-claws, R-0048 criterion 3). A player picks one Legendary pet they do not own (the target). Tickets
-- spent on a ticket claw and counted finished games add points to one meter; the claw play that brings the points to
-- Config.Pity.MeterSize gives the target at the normal price, and the meter drops by MeterSize (the rest stays). With no target the
-- points stop at MeterSize and every play rolls the published odds. A lucky win of the target clears it; the points stay. Pure, so
-- Lune tests it; WheelService and ProfileSchema call it. The saved shape is { target, points, playDay, playToday }.

local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)

local PityRules = {}

export type State = { target: string, points: number, playDay: number, playToday: number }

local DAY = 24 * 60 * 60

-- Whether a Notice is the answer to a refused pick. It is the picker's own feedback, so the client shows it over the open window.
function PityRules.isPickNotice(text: any): boolean
	local copy = Config.Pity.Copy
	return text == copy.RefusedPet or text == copy.RefusedWait or text == copy.Paused
end

function PityRules.new(): State
	return { target = "", points = 0, playDay = 0, playToday = 0 }
end

-- The UTC day number of `now` (os.time seconds).
function PityRules.day(now: number): number
	return now // DAY
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Whether `id` can be the target for a player who owns `inventory`. Returns ok and, when not, a reason: "type", "unknown",
-- "kind" (not a pet), "rarity", "season", "pool" (a starter or retired item, which no claw drops) or "owned".
function PityRules.pickable(id: any, inventory: any): (boolean, string?)
	if type(id) ~= "string" or #id == 0 or #id > Config.Pity.MaxTargetId then
		return false, "type"
	end
	local item = Catalog.get(id)
	if not item then
		return false, "unknown"
	end
	if item.kind ~= "Pet" then
		return false, "kind"
	end
	if item.rarity ~= Config.Pity.TargetRarity then
		return false, "rarity"
	end
	if item.season ~= nil then
		return false, "season"
	end
	if not Catalog.inPool(item, nil) then
		return false, "pool" -- the filter of Catalog.pool(nil): a starter or retired item, which no claw drops
	end
	if type(inventory) == "table" and inventory[id] == true then
		return false, "owned"
	end
	return true, nil
end

-- The pets a player can pick: the ticket claws' Legendary pets they do not own, in catalog order. `pool` replaces Catalog.pool(nil).
function PityRules.choices(inventory: any, pool: any?): { any }
	local source = pool or Catalog.pool(nil)
	local out = {}
	for _, item in source[Config.Pity.TargetRarity] or {} do
		if item.kind == "Pet" and not (type(inventory) == "table" and inventory[item.id] == true) then
			table.insert(out, item)
		end
	end
	return out
end

-- A saved meter made safe: whole points from 0 to MeterSize, a target that is still pickable (else none), a play day that is not
-- in the future and a play count from 0 to PlayDailyCap. Anything that is not a table gets the defaults. Returns a new table.
function PityRules.sanitize(raw: any, inventory: any, now: number): State
	local P = Config.Pity
	local out = PityRules.new()
	if type(raw) ~= "table" then
		return out
	end
	if isFinite(raw.points) and raw.points > 0 then
		out.points = math.min(math.floor(raw.points), P.MeterSize)
	end
	if type(raw.target) == "string" and PityRules.pickable(raw.target, inventory) then
		out.target = raw.target
	end
	local today = PityRules.day(now)
	if isFinite(raw.playDay) and raw.playDay >= 0 and raw.playDay <= today then
		out.playDay = math.floor(raw.playDay)
		if isFinite(raw.playToday) and raw.playToday > 0 then
			out.playToday = math.min(math.floor(raw.playToday), P.PlayDailyCap)
		end
	end
	return out
end

-- The points a play on `wheel` adds: its price times PointsPerTicket on a ticket claw, 0 on the season claw.
function PityRules.spinPoints(wheel: any): number
	if type(wheel) ~= "table" or wheel.season or type(wheel.cost) ~= "number" then
		return 0
	end
	return math.max(0, math.floor(wheel.cost * Config.Pity.PointsPerTicket))
end

-- One claw play, after the server took the price. Adds the play's points; when they reach MeterSize, the target is pickable and
-- this is a ticket claw, the meter drops by MeterSize and the target id is returned: this play gives it. A target the player owns
-- by now (a race) is cleared and the play rolls as normal. Points never stay above MeterSize. Returns the points added and the
-- meter prize id (or nil).
function PityRules.spin(state: State, wheel: any, inventory: any): (number, string?)
	local P = Config.Pity
	local added = PityRules.spinPoints(wheel)
	state.points += added
	local prize = nil
	if added > 0 and state.points >= P.MeterSize and state.target ~= "" then
		if PityRules.pickable(state.target, inventory) then
			prize = state.target
			state.points -= P.MeterSize
		else
			state.target = ""
		end
	end
	state.points = math.min(state.points, P.MeterSize)
	return added, prize
end

-- A counted finished game at `now`: PlayPoints, at most PlayDailyCap in one UTC day. Returns the points added.
function PityRules.addPlay(state: State, now: number): number
	local P = Config.Pity
	local today = PityRules.day(now)
	if state.playDay ~= today then
		state.playDay = today
		state.playToday = 0
	end
	local room = math.max(0, P.PlayDailyCap - state.playToday)
	local added = math.min(P.PlayPoints, room)
	if added <= 0 then
		return 0
	end
	state.playToday += added
	local before = state.points
	state.points = math.min(state.points + added, P.MeterSize)
	return state.points - before
end

-- A prize was won (by luck or from the meter): the target, when it is that prize, is cleared. The points stay.
function PityRules.onPrize(state: State, itemId: string)
	if state.target ~= "" and state.target == itemId then
		state.target = ""
	end
end

-- Sets (or, with "", clears) the target. Returns ok and, when refused, the reason from PityRules.pickable. The points stay.
function PityRules.setTarget(state: State, id: any, inventory: any): (boolean, string?)
	if id == "" then
		state.target = ""
		return true, nil
	end
	local ok, reason = PityRules.pickable(id, inventory)
	if not ok then
		return false, reason
	end
	state.target = id
	return true, nil
end

-- Whether a play on `wheel` gives the target for sure: a target is set and the play's points bring the meter to MeterSize.
-- `state` is the saved meter or its client view.
function PityRules.nextPlay(state: any, wheel: any): boolean
	if type(state) ~= "table" or type(state.target) ~= "string" or state.target == "" then
		return false
	end
	local added = PityRules.spinPoints(wheel)
	return added > 0 and (tonumber(state.points) or 0) + added >= Config.Pity.MeterSize
end

-- The meter the client shows: the pushed view, or nil (paused) before the first push and on a temporary profile.
function PityRules.shownView(loaded: boolean, view: any, paused: boolean): any?
	if not loaded or paused or type(view) ~= "table" then
		return nil
	end
	return view
end

-- What the client is sent in the Profile push.
function PityRules.view(state: any): { target: string, points: number, size: number, playToday: number, playDay: number }
	local s = if type(state) == "table" then state else PityRules.new()
	return {
		target = s.target,
		points = s.points,
		size = Config.Pity.MeterSize,
		playToday = s.playToday,
		playDay = s.playDay,
	}
end

return PityRules
