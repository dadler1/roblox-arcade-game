--!nonstrict
-- The UTC day the quest board and the daily gift both run on. One shared clock, so
-- the Studio dev commands that shift the day ("quest" day, "gift" day) move both
-- together: a gift made ready on the quest clock's day is claimable on the gift's.

local QuestRules = require(game.ReplicatedStorage.Shared.QuestRules)

local DayClock = {}

local offset = 0 -- dev only: shifts the UTC day so a playtest can cross midnight

-- Today's UTC day number (plus any dev shift).
function DayClock.today(): number
	return QuestRules.dayOf(os.time() + offset * 86400)
end

-- Dev only: moves the clock by `days`.
function DayClock.shift(days: number)
	offset += days
end

function DayClock.offset(): number
	return offset
end

return DayClock
