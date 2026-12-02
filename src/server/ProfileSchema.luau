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
local Catalog = require(game.ReplicatedStorage.Shared.Catalog)
local Config = require(game.ReplicatedStorage.Shared.Config)
local GiftRules = require(game.ReplicatedStorage.Shared.GiftRules)
local MasteryRules = require(game.ReplicatedStorage.Shared.MasteryRules)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)
local PetMilestones = require(game.ReplicatedStorage.Shared.PetMilestones)
local PityRules = require(game.ReplicatedStorage.Shared.PityRules)
local QuestRules = require(game.ReplicatedStorage.Shared.QuestRules)
local SettingsRules = require(game.ReplicatedStorage.Shared.SettingsRules)
local PayoutRules = require(script.Parent.PayoutRules)

local ProfileSchema = {}

ProfileSchema.VERSION = 2

export type Profile = {
	tickets: number,
	paidTickets: number, -- how many of `tickets` were bought with Robux (TicketWallet)
	inventory: { [string]: boolean },
	equipped: { [string]: string },
	pairs: { [string]: { t: number, n: number } },
	-- The per-game daily caps of before R-0048 P2. Nothing in this build decides from them: arcadePool replaced them. They are kept
	-- so an old save is read (the pool is seeded from them) and, while an older server may share the save, TicketService keeps them
	-- in step with the pool (a mirror) so that server sees a spent cap.
	snake: { t: number, earned: number },
	snackDrop: { t: number, earned: number },
	basketToss: { t: number, earned: number },
	runEscape: { t: number, earned: number },
	fizzFloat: { t: number, earned: number }, -- Fizz Float's own daily window until the shared arcade pool (progression P2)
	racePractice: { t: number, earned: number },
	arcadePool: { day: number, earned: number, games: { [string]: number } }, -- the shared solo-cabinet pool (PayoutRules.takePooled): UTC day, tickets earned that day, full-rate tickets used per game
	mastery: { xp: { [string]: number }, day: number, today: number }, -- per-game Mastery XP and today's XP (MasteryRules): prestige only, pays no tickets or aura
	titleShown: string, -- the Mastery title chosen for the Mastery list (an id from MasteryRules.titles; "" none)
	bests: { [string]: number }, -- personal best score per cabinet game (X1)
	versus: { t: number, earned: number }, -- tickets earned from matches with other players in the current daily window
	receipts: { string },
	onboarding: { logged: number, seen: { [string]: number } }, -- analytics funnel: steps logged, playtime each was reached
	playSeconds: number, -- total time played, added up at each save
	duelsOff: boolean, -- mog challenges are refused (MogService)
	mogSlots: { [string]: string }, -- emote id per mog move slot (MogMoves.Slots)
	-- Aura (card aura-battles). `flex` is the BATTLE ledger: whole aura from battles, takes and tournament placings, the only
	-- stakeable pool (the saved key keeps its old name). The passive ledger is separate, in whole milli-aura, never taken.
	flex: number,
	flexToday: { t: number, earned: number, bonus: number? }, -- battle aura granted in the current daily window (the battle cap); bonus = set bonus paid in it, milli-aura
	auraTourneyToday: { t: number, earned: number }, -- the tournament part of that window (the tournament sub-cap)
	auraPassive: number, -- passive ledger, milli-aura
	auraPassiveToday: { t: number, earned: number }, -- milli-aura granted in the current window (the passive cap)
	auraBest: number, -- best shown aura (battle + passive) ever; only rises; keys the titles
	auraBestBattle: number, -- best battle ledger ever; only rises; keys the take floor and the hall of fame
	auraHidden: boolean, -- Hide aura: no number is published for this player
	auraBoardOptIn: boolean, -- the hall of fame lists this player (off by default; never on while hidden)
	auraLost: { t: number, n: number }, -- takes suffered in the current window (the per-victim limit)
	auraPairs: { [string]: { t: number, n: number, took: number } }, -- per opponent id: battles finished and takes made in the window
	quests: any, -- the quest board's state (QuestRules): unlock, goals, swap day, weekly count, paid today
	gift: any, -- the daily gift's state (GiftRules): last claimed step, claimed day, day of the last counted match
	settings: any, -- the settings panel (R-0083, SettingsRules): music, sfx, ambience 0..1; calmMotion; cameraMode; haptics
	pity: any, -- the pick meter (card fair-claws, PityRules): target pet id ("" none), points, UTC day and points from games that day
	petBookClaimed: { [string]: boolean }, -- Pet Book milestones claimed (R-0084, PetMilestones): goal id -> true; a flag is never removed
}

export type Status = "new" | "current" | "migrated" | "newer"

-- The starter pet (R-0067): a profile that owns no pet gets Config.Aura.Passive.StarterPet, worn when its Pet slot is empty, so aura
-- grows from minute one. No field is added, removed or renamed: it is one inventory entry and, maybe, the Pet slot. It never takes
-- or replaces a pet the player owns or wears, and once any pet is owned it does nothing, so it runs on every load (idempotent).

-- Does the profile own a pet the Catalog knows?
function ProfileSchema.ownsPet(p: any): boolean
	if type(p) ~= "table" or type(p.inventory) ~= "table" then
		return false
	end
	for id, owned in p.inventory do
		if owned == true and type(id) == "string" then
			local item = Catalog.get(id)
			if item and item.kind == "Pet" then
				return true
			end
		end
	end
	return false
end

-- Gives the starter pet to a profile that owns no pet, and wears it when the Pet slot holds no owned pet. Returns true when it
-- changed the profile. A second call changes nothing.
function ProfileSchema.grantStarterPet(p: any): boolean
	local id = Config.Aura.Passive.StarterPet
	local item = if type(id) == "string" then Catalog.get(id) else nil
	if not item or item.kind ~= "Pet" or type(p) ~= "table" or type(p.inventory) ~= "table" or type(p.equipped) ~= "table" then
		return false
	end
	if ProfileSchema.ownsPet(p) then
		return false
	end
	p.inventory[id] = true
	-- The profile owned no pet a moment ago, so whatever the slot holds is not an owned pet: an empty or stale slot takes the starter.
	local worn = p.equipped.Pet
	local wornItem = if type(worn) == "string" then Catalog.get(worn) else nil
	if not (wornItem and wornItem.kind == "Pet" and p.inventory[worn] == true) then
		p.equipped.Pet = id
	end
	return true
end

-- Pets only (R-0070): a profile wears nothing but a pet. Clears every key of `equipped` except "Pet" (the Hat, Back, Anim_* and
-- any Emote slot an older build saved). No field is added, removed or renamed, the inventory keeps every item (retired ones
-- too) and the Pet slot is left as it is. Returns true when it changed the profile. A second call changes nothing.
function ProfileSchema.clearRetiredSlots(p: any): boolean
	if type(p) ~= "table" or type(p.equipped) ~= "table" then
		return false
	end
	local changed = false
	for slot in table.clone(p.equipped) do
		if slot ~= "Pet" then
			p.equipped[slot] = nil
			changed = true
		end
	end
	return changed
end

function ProfileSchema.new(): Profile
	return {
		tickets = 0,
		paidTickets = 0,
		inventory = {},
		equipped = {},
		pairs = {},
		snake = { t = 0, earned = 0 },
		snackDrop = { t = 0, earned = 0 },
		basketToss = { t = 0, earned = 0 },
		runEscape = { t = 0, earned = 0 },
		fizzFloat = { t = 0, earned = 0 },
		racePractice = { t = 0, earned = 0 },
		arcadePool = PayoutRules.newPool(),
		mastery = MasteryRules.new(),
		titleShown = "",
		bests = {},
		versus = { t = 0, earned = 0 },
		receipts = {},
		onboarding = { logged = 0, seen = {} },
		playSeconds = 0,
		duelsOff = false,
		mogSlots = {},
		flex = Config.Aura.StartAura,
		flexToday = { t = 0, earned = 0 },
		auraTourneyToday = { t = 0, earned = 0 },
		auraPassive = 0,
		auraPassiveToday = { t = 0, earned = 0 },
		auraBest = Config.Aura.StartAura,
		auraBestBattle = Config.Aura.StartAura,
		auraHidden = false,
		auraBoardOptIn = false,
		auraLost = { t = 0, n = 0 },
		auraPairs = {},
		quests = QuestRules.new(),
		gift = GiftRules.new(),
		settings = SettingsRules.new(),
		pity = PityRules.new(),
		petBookClaimed = {},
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
	ProfileSchema.grantStarterPet(profile)
end

-- A brand-new player's profile: the defaults plus the one-time welcome grant.
function ProfileSchema.newPlayer(startingTickets: number): Profile
	local p = ProfileSchema.new()
	p.tickets = startingTickets
	ProfileSchema.grantStarterPet(p)
	return p
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- A whole number of at least 0; anything else is `fallback`.
local function wholeOr(value: any, fallback: number): number
	if not isFinite(value) or value < 0 then
		return fallback
	end
	return math.floor(value)
end

-- A daily record { t, <field> }: a damaged one starts empty (grantCapped would start a fresh window from it anyway).
local function cleanRecord(rec: any, field: string): { [string]: number }
	if type(rec) ~= "table" then
		return { t = 0, [field] = 0 }
	end
	local t = if isFinite(rec.t) then math.min(rec.t, os.time()) else 0 -- a start in the future would never expire
	return { t = t, [field] = wholeOr(rec[field], 0) }
end

-- The aura fields: whole non-negative ledgers, clean daily records, booleans, per-opponent records keyed by an opponent's
-- user id (or "npc" for the regulars) and at most Config.Aura.MaxPairRecords of them (the newest stay). The bests only
-- rise: never below what the ledgers hold now. A hidden player is not on the board.
local function sanitizeAura(p: any)
	-- The battle record also holds the set bonus paid in the window (whole milli-aura, R-0043 P5): kept across a save, a missing or
	-- damaged one is 0 and never more than the cap itself, so a relog cannot clear it.
	local bonus = if type(p.flexToday) == "table" then wholeOr(p.flexToday.bonus, 0) else 0
	p.flexToday = cleanRecord(p.flexToday, "earned")
	if bonus > 0 then
		p.flexToday.bonus = math.min(bonus, Config.Aura.BattleDailyCap * Config.Aura.Passive.StoreScale)
	end
	p.auraTourneyToday = cleanRecord(p.auraTourneyToday, "earned")
	p.auraPassiveToday = cleanRecord(p.auraPassiveToday, "earned")
	p.auraLost = cleanRecord(p.auraLost, "n")
	p.auraPassive = wholeOr(p.auraPassive, 0)
	p.auraHidden = p.auraHidden == true
	p.auraBoardOptIn = p.auraBoardOptIn == true and not p.auraHidden
	local cleaned = {}
	if type(p.auraPairs) == "table" then
		for key, rec in p.auraPairs do
			if type(key) == "string" and (key == "npc" or key:match("^%-?%d+$")) and type(rec) == "table" and isFinite(rec.t) then
				cleaned[key] = { t = math.min(rec.t, os.time()), n = wholeOr(rec.n, 0), took = wholeOr(rec.took, 0) }
			end
		end
	end
	local keys = {}
	for key in cleaned do
		table.insert(keys, key)
	end
	if #keys > Config.Aura.MaxPairRecords then
		table.sort(keys, function(a, b)
			if cleaned[a].t ~= cleaned[b].t then
				return cleaned[a].t > cleaned[b].t
			end
			return a < b
		end)
		for i = Config.Aura.MaxPairRecords + 1, #keys do
			cleaned[keys[i]] = nil
		end
	end
	p.auraPairs = cleaned
	local shown = p.flex + math.floor(p.auraPassive / Config.Aura.Passive.StoreScale)
	p.auraBestBattle = math.max(wholeOr(p.auraBestBattle, 0), p.flex)
	p.auraBest = math.max(wholeOr(p.auraBest, 0), shown, p.auraBestBattle)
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
	-- The arcade pool replaced the per-game caps: a save without one is from before it, so today's pool starts from what the
	-- old caps had paid in the last 24 hours (no second set of caps on the day of the update). A pool that is a table is cleaned
	-- (damaged fields start empty); one that is missing or not a table is seeded the same way.
	if type(data.arcadePool) == "table" then
		p.arcadePool = PayoutRules.cleanPool(p.arcadePool)
		PayoutRules.mergeLegacy(p.arcadePool, p, os.time())
	else
		p.arcadePool = PayoutRules.seedPool(p, os.time())
	end
	p.mastery = MasteryRules.sanitize(p.mastery)
	if #p.titleShown > Config.Mastery.MaxTitleId then
		p.titleShown = ""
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
	sanitizeAura(p)
	p.quests = QuestRules.sanitize(p.quests)
	p.gift = GiftRules.sanitize(p.gift)
	-- Settings (R-0083): a save from before the panel has none and gets the defaults; a damaged one keeps its valid fields only.
	p.settings = SettingsRules.sanitize(p.settings)
	-- Pets only (R-0070): an old save that wears a hat, back item, animation or emote wears only its pet now. `equipped` is a copy
	-- first (as below), so the stored data passed in is never changed.
	p.equipped = table.clone(p.equipped)
	ProfileSchema.clearRetiredSlots(p)
	-- An old save with no pet gets the starter pet (R-0067). Not for reconcile(nil): that is the defaults, and a new player gets
	-- the pet through newPlayer. The two tables are copies first, so the stored data passed in is never changed.
	if not ProfileSchema.ownsPet(p) then
		p.inventory = table.clone(p.inventory)
		p.equipped = table.clone(p.equipped)
		ProfileSchema.grantStarterPet(p)
	end
	-- The pick meter (fair-claws): a save from before it gets the defaults; damaged values are cleaned and a target the player owns
	-- or that no claw drops is cleared. After the inventory is final, so the owned test reads the real inventory.
	p.pity = PityRules.sanitize(p.pity, p.inventory, os.time())
	-- Pet Book milestones (R-0084): a save from before them gets {} (nothing claimed); only string ids set to true are kept, unknown
	-- ids too. A veteran who owns 50 pets can then claim the goals up to 50, each one once. No VERSION step: a new field with a default.
	p.petBookClaimed = PetMilestones.sanitize(p.petBookClaimed)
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
