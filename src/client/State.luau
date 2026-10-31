--!nonstrict
-- The local player's profile as last sent by the server, plus a changed
-- signal for UI that displays it.

local State = {}

State.profile = {
	tickets = 0,
	paidTickets = 0,
	inventory = {} :: { [string]: boolean },
	equipped = {} :: { [string]: string },
	boostUntil = 0,
}

local changed = Instance.new("BindableEvent")
State.changed = changed.Event

-- Tickets this player may spin on the wheels: where paid random items are
-- restricted, only the ones earned by playing.
function State.spinnable(): number
	local p = State.profile
	if game:GetService("Players").LocalPlayer:GetAttribute("ShopRestricted") ~= false then
		return math.max(0, p.tickets - (p.paidTickets or 0))
	end
	return p.tickets
end

function State.set(profile: any)
	State.profile = profile
	changed:Fire()
end

return State
