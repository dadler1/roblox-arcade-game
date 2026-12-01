--!nonstrict
-- The local player's profile as last sent by the server, plus a changed
-- signal for UI that displays it.

local PetBook = require(game:GetService("ReplicatedStorage").Shared.PetBook)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Catalog)

local State = {}

State.profile = {
	tickets = 0,
	paidTickets = 0,
	inventory = {} :: { [string]: boolean },
	equipped = {} :: { [string]: string },
}

-- Has the first profile push arrived? Before it the Pet Book shows placeholders and no count (PetBook.phase).
State.loaded = false

-- The pets that came into the inventory after the first push (PetBook.newIds), kept until the Pet Book that shows them closes. Not saved.
State.newPets = {} :: { [string]: boolean }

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
	local previous = if State.loaded then State.profile.inventory else nil
	if previous ~= nil and type(profile) == "table" and type(profile.inventory) == "table" then
		for _, id in PetBook.newIds(previous, profile.inventory, Catalog.Items) do
			State.newPets[id] = true
		end
	end
	State.profile = profile
	State.loaded = true
	changed:Fire()
end

-- The Pet Book closed: its highlight goes with it.
function State.clearNewPets()
	table.clear(State.newPets)
end

return State
