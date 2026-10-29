--!nonstrict
-- The local player's profile as last sent by the server, plus a changed
-- signal for UI that displays it.

local State = {}

State.profile = {
	tickets = 0,
	inventory = {} :: { [string]: boolean },
	equipped = {} :: { [string]: string },
	boostUntil = 0,
}

local changed = Instance.new("BindableEvent")
State.changed = changed.Event

function State.set(profile: any)
	State.profile = profile
	changed:Fire()
end

return State
