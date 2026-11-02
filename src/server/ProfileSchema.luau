--!nonstrict
-- The saved shape of a player's profile: defaults, reconcile, version
-- migration and the table that is written to the data store. Pure, so Lune
-- can test it. DataService does the data store calls.
--
-- Adding a field with a default needs no version bump: reconcile fills it
-- in, and a server running an older build keeps fields it doesn't know
-- (extras) and writes them back unchanged. Renaming or removing a field
-- does need one: bump VERSION and add a step to migrate().

local BestScores = require(game.ReplicatedStorage.Shared.BestScores)
local GiftRules = require(game.ReplicatedStorage.Shared.GiftRules)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)
local QuestRules = require(game.ReplicatedStorage.Shared.QuestRules)

local ProfileSchema = {}

ProfileSchema.VERSION = 2

export type Profile = {
	tickets: number,
	paidTickets: number, -- how many of `tickets` were bought with Robux (TicketWallet)
	inventory: { [string]: boolean },
	equipped: { [string]: string },
	boostUntil: number,
	pairs: { [string]: { t: number, n: number } },
	snake: { t: number, earned: number },
	snackDrop: { t: number, earned: number },
	basketToss: { t: number, earned: number },
	runEscape: { t: number, earned: number },
	racePractice: { t: number, earned: number },
	bests: { [string]: number }, -- personal best score per cabinet game (X1)
	versus: { t: number, earned: number }, -- tickets earned from matches with other players in the current daily window
	receipts: { string },
	onboarding: { logged: number, seen: { [string]: number } }, -- analytics funnel: steps logged, playtime each was reached
	playSeconds: number, -- total time played, added up at each save
	duelsOff: boolean, -- mog challenges are refused (MogService)
	mogSlots: { [string]: string }, -- emote id per mog move slot (MogMoves.Slots)
	flex: number, -- Flex points from mog tournaments: personal, earned by play, never bought
	flexToday: { t: number, earned: number }, -- Flex taken in the current daily window (the cap)
	quests: any, -- the quest board's state (QuestRules): unlock, goals, swap day, weekly count, paid today
	gift: any, -- the daily gift's state (GiftRules): last claimed step, claimed day, day of the last counted match
}

export type Status = "new" | "current" | "migrated" | "newer"

function ProfileSchema.new(): Profile
	return {
		tickets = 0,
		paidTickets = 0,
		inventory = {},
		equipped = {},
		boostUntil = 0,
		pairs = {},
		snake = { t = 0, earned = 0 },
		snackDrop = { t = 0, earned = 0 },
		basketToss = { t = 0, earned = 0 },
		runEscape = { t = 0, earned = 0 },
		racePractice = { t = 0, earned = 0 },
		bests = {},
		versus = { t = 0, earned = 0 },
		receipts = {},
		onboarding = { logged = 0, seen = {} },
		playSeconds = 0,
		duelsOff = false,
		mogSlots = {},
		flex = 0,
		flexToday = { t = 0, earned = 0 },
		quests = QuestRules.new(),
		gift = GiftRules.new(),
	}
end

-- Dev only: puts a profile back to a new player's state, keeping the same table
-- so everything holding it sees the change.
function ProfileSchema.resetInPlace(profile: any, startingTickets: number?)
	for k in profile do
		profile[k] = nil
	end
	for k, v in ProfileSchema.new() do
		profile[k] = v
	end
	profile.tickets = startingTickets or 0
end

-- A brand-new player's profile: the defaults plus the one-time welcome grant.
function ProfileSchema.newPlayer(startingTickets: number): Profile
	local p = ProfileSchema.new()
	p.tickets = startingTickets
	return p
end

-- A profile with every known field taken from `data` when its type matches,
-- and the default otherwise. Unknown fields (schemaVersion, session) are
-- dropped.
function ProfileSchema.reconcile(data: any): Profile
	local p = ProfileSchema.new()
	if type(data) ~= "table" then
		return p
	end
	for k, v in data do
		if (p :: any)[k] ~= nil and type(v) == type((p :: any)[k]) then
			(p :: any)[k] = v
		end
	end
	-- An older build may have spent tickets without knowing which were bought.
	p.paidTickets = math.clamp(p.paidTickets, 0, math.max(0, p.tickets))
	p.bests = BestScores.sanitize(p.bests)
	-- Only real mog slots holding an item id survive.
	local slots = {}
	for _, slot in MogMoves.Slots do
		local id = p.mogSlots[slot]
		if type(id) == "string" then
			slots[slot] = id
		end
	end
	p.mogSlots = slots
	-- Flex is a whole, non-negative count (a bad value from a hand-edited save falls back to 0).
	if p.flex ~= p.flex or p.flex < 0 or p.flex == math.huge then
		p.flex = 0
	end
	p.flex = math.floor(p.flex)
	p.quests = QuestRules.sanitize(p.quests)
	p.gift = GiftRules.sanitize(p.gift)
	return p
end

-- Brings a stored value up to VERSION. Returns the data (nil for a new
-- player or a newer save) and what happened.
function ProfileSchema.migrate(stored: any): (any, Status)
	if type(stored) ~= "table" then
		return nil, "new"
	end
	local version = stored.schemaVersion
	if type(version) ~= "number" then
		version = 1
	end
	if version > ProfileSchema.VERSION then
		return nil, "newer"
	end
	if version == ProfileSchema.VERSION then
		return stored, "current"
	end
	-- v1 -> v2: same fields, plus schemaVersion and session.
	local data = table.clone(stored)
	data.schemaVersion = 2
	return data, "migrated"
end

-- Stored fields this build doesn't know, e.g. ones a newer build added at
-- the same VERSION. They are written back as they were.
function ProfileSchema.extras(data: any): { [string]: any }
	local out = {}
	if type(data) ~= "table" then
		return out
	end
	local known = ProfileSchema.new() :: any
	for k, v in data do
		if known[k] == nil and k ~= "schemaVersion" and k ~= "session" then
			out[k] = v
		end
	end
	return out
end

-- The table written to the data store: any extras, the profile's fields,
-- the version and the session lock (nil to release it).
function ProfileSchema.serialize(profile: Profile, session: any?, extras: { [string]: any }?): { [string]: any }
	local data = if extras then table.clone(extras) else {}
	for k, v in profile :: any do
		data[k] = v
	end
	data.schemaVersion = ProfileSchema.VERSION
	data.session = session
	return data
end

return ProfileSchema
