-- Saved profile shape: v1 -> v2 migration, reconcile defaults, newer saves
-- refused, and serialize/reconcile round trips.

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

return function(t)
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")

	-- A v1 save as written by the old DataService (no schemaVersion, no session).
	local function v1Save()
		return {
			tickets = 321,
			inventory = { GumballSnail = true }, -- a real Catalog pet, so the starter pet (R-0067) is not added
			equipped = { Pet = "GumballSnail" },
			boostUntil = 0,
			pairs = { ["Checkers:42"] = { t = 1_000_000, n = 2 } },
			snake = { t = 1_000_000, earned = 12 },
			snackDrop = { t = 1_000_000, earned = 5 },
			basketToss = { t = 0, earned = 0 },
			runEscape = { t = 1_000_000, earned = 3 },
			racePractice = { t = 0, earned = 0 },
			receipts = { "r1", "r2", "r3" },
		}
	end

	do
		local stored = v1Save()
		local data, status = ProfileSchema.migrate(stored)
		t.equal("v1 save migrates", status, "migrated")
		t.equal("migrated data is version 2", data.schemaVersion, 2)
		t.equal("migration leaves the stored table alone", stored.schemaVersion, nil)
		local p = ProfileSchema.reconcile(data)
		local v1 = v1Save()
		local same = true
		for k, v in v1 do
			-- boostUntil is the retired 2x boost (card A3d): it is not loaded, and an old save that has it still loads.
			same = same and (k == "boostUntil" or deepEqual(p[k], v))
		end
		t.check("every v1 field survives migration", same)
		t.equal("the retired boost field is not part of a profile", p.boostUntil, nil)
		t.equal("a save that still holds the retired boost field keeps its tickets", p.tickets, 321)
		t.equal("the retired boost field is kept as an extra, not lost", ProfileSchema.extras(data).boostUntil, 0)
		t.equal("new fields get defaults", p.playSeconds, 0)
		local written = ProfileSchema.serialize(p, nil)
		t.equal("next save writes version 2", written.schemaVersion, 2)
		t.equal("released save has no session", written.session, nil)
	end

	do
		local _, status = ProfileSchema.migrate(nil)
		t.equal("nil is a new player", status, "new")
		_, status = ProfileSchema.migrate("garbage")
		t.equal("non-table is a new player", status, "new")
		t.check("new player gets defaults", deepEqual(ProfileSchema.reconcile(nil), ProfileSchema.new()))
	end

	do
		local stored = v1Save()
		stored.schemaVersion = 2
		local data, status = ProfileSchema.migrate(stored)
		t.equal("version 2 is current", status, "current")
		t.check("current data is unchanged", data == stored)
	end

	do
		local stored = v1Save()
		stored.schemaVersion = 3
		local data, status = ProfileSchema.migrate(stored)
		t.equal("version 3 is newer", status, "newer")
		t.equal("newer save returns no data", data, nil)
	end

	do
		local stored = v1Save() :: any
		stored.tickets = "lots"
		stored.inventory = 5
		local p = ProfileSchema.reconcile(stored)
		t.equal("wrong-type tickets falls back to 0", p.tickets, 0)
		-- R-0067: an inventory that falls back to empty owns no pet, so it gets the starter pet and nothing else.
		local only = {}
		for id in p.inventory do
			table.insert(only, id)
		end
		t.deepEqual("wrong-type inventory falls back to the starter pet only", only, { "DicePup" })
		t.equal("other fields kept", p.snake.earned, 12)
	end

	do
		local p = ProfileSchema.reconcile(v1Save())
		local session = { id = "abc", job = "job", t = 5 }
		local written = ProfileSchema.serialize(p, session)
		t.check("serialize keeps the session", written.session == session)
		t.check("reconcile(serialize(p)) == p", deepEqual(ProfileSchema.reconcile(written), p))
		t.equal("reconcile drops session", ProfileSchema.reconcile(written).session, nil)
	end

	-- Bought tickets (A3a): an old save has none, and the count never exceeds
	-- the balance (an older build may have spent them).
	do
		t.equal("old save has no bought tickets", ProfileSchema.reconcile(v1Save()).paidTickets, 0)
		local stored = v1Save() :: any
		stored.tickets = 30
		stored.paidTickets = 100
		t.equal("bought tickets capped at the balance", ProfileSchema.reconcile(stored).paidTickets, 30)
		stored.paidTickets = -5
		t.equal("bought tickets never negative", ProfileSchema.reconcile(stored).paidTickets, 0)
	end

	-- Mog fields (MG1): defaults, and junk in the slots is dropped.
	do
		local p = ProfileSchema.reconcile({ duelsOff = true, mogSlots = { Aura = "ArcadeChampion", Mew = "x", Goofy = 5 } })
		t.equal("duelsOff kept", p.duelsOff, true)
		t.equal("a real slot kept", p.mogSlots.Aura, "ArcadeChampion")
		t.equal("an unknown slot dropped", p.mogSlots.Mew, nil)
		t.equal("a non-string item dropped", p.mogSlots.Goofy, nil)
		t.equal("duelsOff defaults off", ProfileSchema.reconcile({}).duelsOff, false)
		t.equal("wrong-type duelsOff defaults", ProfileSchema.reconcile({ duelsOff = "yes" }).duelsOff, false)
	end

	-- Flex (TN1), now the battle ledger of aura: an old save without one starts at the start aura; a damaged value falls
	-- back to 0 (negative) or to the default (wrong type); the count is whole.
	do
		t.equal("old save has no Flex: it starts at the start aura", ProfileSchema.reconcile(v1Save()).flex, 10)
		t.equal("Flex is kept", ProfileSchema.reconcile({ flex = 40 }).flex, 40)
		t.equal("a negative Flex is dropped", ProfileSchema.reconcile({ flex = -5 }).flex, 0)
		t.equal("a fractional Flex is floored", ProfileSchema.reconcile({ flex = 7.9 }).flex, 7)
		t.equal("wrong-type Flex defaults", ProfileSchema.reconcile({ flex = "lots" }).flex, 10)
		t.equal("the daily Flex window defaults empty", ProfileSchema.reconcile({}).flexToday.earned, 0)
		t.equal("a junk daily Flex window defaults", ProfileSchema.reconcile({ flexToday = "x" }).flexToday.earned, 0)
		t.equal("the daily Flex window is kept", ProfileSchema.reconcile({ flexToday = { t = 5, earned = 30 } }).flexToday.earned, 30)
	end

	-- Quest board (X2): an old save has a locked board; saved goals survive; junk is cleaned.
	do
		local old = ProfileSchema.reconcile(v1Save())
		t.equal("an old save has a locked quest board", old.quests.unlocked, false)
		t.equal("a new profile has a locked quest board", ProfileSchema.new().quests.unlocked, false)
		local saved = { quests = { unlocked = true, slots = { { id = "playTwoGames", progress = 1, doneDay = 0, games = { Snake = true } } }, swapDay = 5 } }
		local kept = ProfileSchema.reconcile(saved)
		t.equal("a saved goal survives", kept.quests.slots[1].id, "playTwoGames")
		t.equal("with its progress", kept.quests.slots[1].progress, 1)
		t.equal("and the swap day", kept.quests.swapDay, 5)
		t.equal("a junk quest field falls back", ProfileSchema.reconcile({ quests = "x" }).quests.unlocked, false)
		local fixed = ProfileSchema.reconcile({ quests = { unlocked = true, slots = { { id = "nope" } } } }).quests
		t.check("an unknown goal is replaced on load", fixed.slots[1] ~= nil and fixed.slots[1].id ~= "nope")
		t.equal("a saved board never has holes", #fixed.slots, 3)
		local round = ProfileSchema.reconcile(ProfileSchema.serialize(kept, nil))
		t.equal("quests survive a save", round.quests.slots[1].id, "playTwoGames")
		local reset: any = ProfileSchema.newPlayer(20)
		reset.quests.unlocked = true
		ProfileSchema.resetInPlace(reset, 20)
		t.equal("a reset locks the board again", reset.quests.unlocked, false)
	end

	-- Daily gift (B1b): an old save starts a new calendar; saved state survives; junk is cleaned.
	do
		local old = ProfileSchema.reconcile(v1Save())
		t.equal("an old save starts the calendar", old.gift.step, 0)
		t.equal("and has not claimed", old.gift.claimedDay, 0)
		t.equal("a new profile starts the calendar", ProfileSchema.new().gift.step, 0)
		t.equal("the gift needs no schema bump", ProfileSchema.VERSION, 2)
		t.equal("a v2 save without a gift reconciles to step 0", ProfileSchema.reconcile({ schemaVersion = 2, tickets = 40 }).gift.step, 0)
		local kept = ProfileSchema.reconcile({ gift = { step = 4, claimedDay = 19990, playedDay = 19991 } })
		t.equal("a saved step survives", kept.gift.step, 4)
		t.equal("and the claimed day", kept.gift.claimedDay, 19990)
		t.equal("and the played day", kept.gift.playedDay, 19991)
		t.equal("a junk gift field falls back", ProfileSchema.reconcile({ gift = "x" }).gift.step, 0)
		t.equal("a junk step is cleaned", ProfileSchema.reconcile({ gift = { step = "x", claimedDay = -4 } }).gift.claimedDay, 0)
		t.equal("a step past the calendar is the last one", ProfileSchema.reconcile({ gift = { step = 40 } }).gift.step, 7)
		local round = ProfileSchema.reconcile(ProfileSchema.serialize(kept, nil))
		t.equal("the gift survives a save", round.gift.step, 4)
		local reset: any = ProfileSchema.newPlayer(20)
		reset.gift.step = 5
		ProfileSchema.resetInPlace(reset, 20)
		t.equal("a reset starts the calendar again", reset.gift.step, 0)
	end

	-- Analytics fields (A5): kept when valid, defaulted when the wrong type.
	do
		local stored = v1Save() :: any
		stored.onboarding = { logged = 3, seen = { Joined = 0, FirstSit = 40, FirstMatchStarted = 90 } }
		stored.playSeconds = 1234.5
		local p = ProfileSchema.reconcile(stored)
		t.equal("onboarding kept", p.onboarding.logged, 3)
		t.equal("playSeconds kept", p.playSeconds, 1234.5)
		stored.onboarding = { logged = 4, seen = { FirstMatchFinished = 100, ArenaOffered = 105 } }
		p = ProfileSchema.reconcile(stored)
		t.equal("the arena hint's offered mark is kept", p.onboarding.seen.ArenaOffered, 105)
		stored.onboarding = "done"
		stored.playSeconds = "lots"
		p = ProfileSchema.reconcile(stored)
		t.equal("wrong-type onboarding defaults", p.onboarding.logged, 0)
		t.equal("wrong-type playSeconds defaults", p.playSeconds, 0)
	end

	-- A field added by a newer build at the same version survives a save by
	-- this build.
	do
		local stored = v1Save() :: any
		stored.schemaVersion = 2
		stored.session = { id = "x", t = 1 }
		stored.futureField = { level = 3 }
		local data = ProfileSchema.migrate(stored)
		local extras = ProfileSchema.extras(data)
		t.check("unknown field kept as an extra", extras.futureField == stored.futureField)
		t.equal("known fields aren't extras", extras.tickets, nil)
		t.equal("session isn't an extra", extras.session, nil)
		t.equal("version isn't an extra", extras.schemaVersion, nil)
		local p = ProfileSchema.reconcile(data)
		p.tickets = 999
		local written = ProfileSchema.serialize(p, nil, extras)
		t.check("extra written back", written.futureField == stored.futureField)
		t.equal("profile wins over extras", written.tickets, 999)
		t.equal("reconcile still ignores the extra", ProfileSchema.reconcile(written).futureField, nil)
	end
	-- B1a: the welcome grant and the versus cap field.
	do
		t.equal("a new player gets the welcome grant", ProfileSchema.newPlayer(20).tickets, 20)
		t.equal("a new player has no bought tickets", ProfileSchema.newPlayer(20).paidTickets, 0)
		t.equal("plain defaults still start at 0", ProfileSchema.new().tickets, 0)
		t.equal("an old save keeps its tickets, with no grant", ProfileSchema.reconcile(v1Save()).tickets, 321)
		t.equal("a wrong-type save is not granted tickets", ProfileSchema.reconcile({ tickets = "lots" }).tickets, 0)
		t.equal("old saves start with an empty versus window", ProfileSchema.reconcile(v1Save()).versus.earned, 0)
		local p: any = ProfileSchema.newPlayer(20)
		p.versus = { t = 5, earned = 33 }
		p.tickets = 99
		ProfileSchema.resetInPlace(p, 20)
		t.equal("reset puts the welcome grant back", p.tickets, 20)
		t.equal("reset clears the versus window", p.versus.earned, 0)
		ProfileSchema.resetInPlace(p)
		t.equal("reset without a grant starts at 0", p.tickets, 0)
	end
	-- X1: personal bests.
	do
		t.equal("a new profile has no bests", next(ProfileSchema.new().bests), nil)
		t.equal("an old save has no bests", next(ProfileSchema.reconcile(v1Save()).bests), nil)
		t.equal("saved bests survive", ProfileSchema.reconcile({ bests = { Snake = 31 } }).bests.Snake, 31)
		t.equal("a corrupt bests array is cleaned", next(ProfileSchema.reconcile({ bests = { 1, 2 } }).bests), nil)
	end
end
