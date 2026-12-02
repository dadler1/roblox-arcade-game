-- The aura fields of the saved profile (card aura-battles P2, AC4): defaults, an old save loading with them, sanitising of
-- damaged values, the bests that only rise, the privacy defaults, and a save round trip. No VERSION bump: the fields are
-- additive. The rest of the schema is covered by profile.spec.

return function(t)
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")
	local Config = t.load("src/shared/Config.luau")
	local A = Config.Aura

	-- The aura fields a build knows, with the default of each.
	local function expectAuraDefaults(label: string, p)
		t.equal(label .. ": battle ledger starts at the start aura", p.flex, A.StartAura)
		t.equal(label .. ": passive ledger starts at 0", p.auraPassive, 0)
		t.equal(label .. ": best starts at the start aura", p.auraBest, A.StartAura)
		t.equal(label .. ": best battle starts at the start aura", p.auraBestBattle, A.StartAura)
		t.equal(label .. ": aura is shown by default", p.auraHidden, false)
		t.equal(label .. ": off the hall of fame by default", p.auraBoardOptIn, false)
		t.deepEqual(label .. ": the battle window is empty", p.flexToday, { t = 0, earned = 0 })
		t.deepEqual(label .. ": the tournament window is empty", p.auraTourneyToday, { t = 0, earned = 0 })
		t.deepEqual(label .. ": the passive window is empty", p.auraPassiveToday, { t = 0, earned = 0 })
		t.deepEqual(label .. ": no takes suffered", p.auraLost, { t = 0, n = 0 })
		t.deepEqual(label .. ": no opponents recorded", p.auraPairs, {})
	end

	-- Defaults and version --------------------------------------------------------------------------------------------
	do
		t.equal("the schema version is unchanged by aura", ProfileSchema.VERSION, 2)
		t.equal("a new player starts at 10 battle aura", A.StartAura, 10)
		expectAuraDefaults("a new profile", ProfileSchema.new())
		expectAuraDefaults("a new player", ProfileSchema.newPlayer(50))
		expectAuraDefaults("an empty save", ProfileSchema.reconcile({}))
		expectAuraDefaults("a non-table save", ProfileSchema.reconcile(nil))
		local p = ProfileSchema.new()
		p.flex, p.auraPassive, p.auraHidden = 99, 5000, true
		ProfileSchema.resetInPlace(p, 0)
		expectAuraDefaults("a profile reset in place", p)
	end

	-- An older save loads: its flex IS the battle ledger ---------------------------------------------------------------
	do
		-- A v2 save written before aura: the Flex fields, none of the new ones.
		local old = {
			schemaVersion = 2,
			tickets = 12,
			flex = 340,
			flexToday = { t = 1000, earned = 25 },
		}
		local p = ProfileSchema.reconcile(old)
		t.equal("the saved flex is the battle ledger", p.flex, 340)
		t.deepEqual("the saved daily window is kept", p.flexToday, { t = 1000, earned = 25 })
		t.equal("passive starts at 0", p.auraPassive, 0)
		t.equal("the best battle aura is at least the ledger", p.auraBestBattle, 340)
		t.equal("the best aura is at least the ledger", p.auraBest, 340)
		t.equal("hidden defaults to shown", p.auraHidden, false)
		t.equal("the board defaults to off", p.auraBoardOptIn, false)
		-- Migration does not touch the new fields either: a v1 save loads through migrate and reconcile.
		local migrated = ProfileSchema.migrate({ tickets = 3 })
		t.equal("a v1 save migrates", migrated.schemaVersion, 2)
		expectAuraDefaults("a migrated v1 save", ProfileSchema.reconcile(migrated))
		-- Fields a newer build added are still kept as extras, and the aura ones are not extras.
		local extras = ProfileSchema.extras({ flex = 1, auraPassive = 2, auraBest = 3, futureField = 9 })
		t.equal("a future field is an extra", extras.futureField, 9)
		t.equal("a known aura field is not an extra", extras.auraPassive, nil)
		t.equal("flex is not an extra", extras.flex, nil)
	end

	-- A save round trips ------------------------------------------------------------------------------------------------
	do
		local p = ProfileSchema.new()
		p.flex, p.auraPassive, p.auraBest, p.auraBestBattle = 220, 12345, 400, 300
		p.flexToday = { t = 500, earned = 40 }
		p.auraTourneyToday = { t = 500, earned = 25 }
		p.auraPassiveToday = { t = 600, earned = 7000 }
		p.auraLost = { t = 700, n = 2 }
		p.auraPairs = { ["2"] = { t = 800, n = 3, took = 1 }, ["-4"] = { t = 801, n = 1, took = 0 }, npc = { t = 802, n = 0, took = 2 } }
		p.auraHidden, p.auraBoardOptIn = false, true
		local saved = ProfileSchema.serialize(p, nil, nil)
		t.equal("the save still carries the version", saved.schemaVersion, 2)
		local back = ProfileSchema.reconcile(saved)
		t.equal("battle ledger survives", back.flex, 220)
		t.equal("passive ledger survives", back.auraPassive, 12345)
		t.equal("best survives", back.auraBest, 400)
		t.equal("best battle survives", back.auraBestBattle, 300)
		t.deepEqual(
			"windows survive",
			{ back.flexToday, back.auraTourneyToday, back.auraPassiveToday, back.auraLost },
			{ p.flexToday, p.auraTourneyToday, p.auraPassiveToday, p.auraLost }
		)
		t.deepEqual("opponent records survive", back.auraPairs, p.auraPairs)
		t.equal("the opt-in survives", back.auraBoardOptIn, true)
	end

	-- Damaged values are sanitised ---------------------------------------------------------------------------------------
	do
		local p = ProfileSchema.reconcile({ auraPassive = -5 })
		t.equal("a negative passive ledger is 0", p.auraPassive, 0)
		t.equal("a fractional passive ledger is floored", ProfileSchema.reconcile({ auraPassive = 1234.9 }).auraPassive, 1234)
		t.equal("a NaN passive ledger is 0", ProfileSchema.reconcile({ auraPassive = 0 / 0 }).auraPassive, 0)
		t.equal("an infinite passive ledger is 0", ProfileSchema.reconcile({ auraPassive = math.huge }).auraPassive, 0)
		t.equal("a wrong-type passive ledger is 0", ProfileSchema.reconcile({ auraPassive = "lots" }).auraPassive, 0)
		t.equal("an infinite battle ledger is 0", ProfileSchema.reconcile({ flex = math.huge }).flex, 0)
		t.equal("a wrong-type hide flag is shown", ProfileSchema.reconcile({ auraHidden = "yes" }).auraHidden, false)
		t.equal("a wrong-type opt-in is off", ProfileSchema.reconcile({ auraBoardOptIn = 1 }).auraBoardOptIn, false)
		t.equal("a hidden player is never on the board", ProfileSchema.reconcile({ auraHidden = true, auraBoardOptIn = true }).auraBoardOptIn, false)
		t.equal("a hidden player stays hidden", ProfileSchema.reconcile({ auraHidden = true }).auraHidden, true)
		t.deepEqual("a junk passive window is empty", ProfileSchema.reconcile({ auraPassiveToday = "x" }).auraPassiveToday, { t = 0, earned = 0 })
		t.deepEqual(
			"a window with NaN earned is emptied",
			ProfileSchema.reconcile({ auraPassiveToday = { t = 5, earned = 0 / 0 } }).auraPassiveToday,
			{ t = 5, earned = 0 }
		)
		t.deepEqual(
			"a window with a negative total is emptied",
			ProfileSchema.reconcile({ flexToday = { t = 5, earned = -9 } }).flexToday,
			{ t = 5, earned = 0 }
		)
		t.deepEqual(
			"a window with an infinite start is reset",
			ProfileSchema.reconcile({ auraTourneyToday = { t = math.huge, earned = 4 } }).auraTourneyToday,
			{ t = 0, earned = 4 }
		)
		local future = ProfileSchema.reconcile({ flexToday = { t = 1e12, earned = 40 }, auraPairs = { ["12"] = { t = 1e12, n = 1, took = 1 } } })
		t.check("a window that starts in the future is pulled back to now, so it can expire", future.flexToday.t <= os.time() and future.flexToday.earned == 40)
		t.check("so is an opponent record", future.auraPairs["12"].t <= os.time())
		t.deepEqual("a junk takes-suffered record is empty", ProfileSchema.reconcile({ auraLost = 7 }).auraLost, { t = 0, n = 0 })
	end

	-- The bests only rise ----------------------------------------------------------------------------------------------
	do
		local p = ProfileSchema.reconcile({ flex = 500, auraPassive = 30000, auraBest = 10, auraBestBattle = 10 })
		t.equal("the best battle is lifted to the ledger", p.auraBestBattle, 500)
		t.equal("the best aura is lifted to battle plus whole passive", p.auraBest, 530)
		local q = ProfileSchema.reconcile({ flex = 100, auraPassive = 1000, auraBest = 900, auraBestBattle = 800 })
		t.equal("a saved higher best battle is kept", q.auraBestBattle, 800)
		t.equal("a saved higher best aura is kept", q.auraBest, 900)
		local r = ProfileSchema.reconcile({ auraBestBattle = 700, auraBest = 20 })
		t.equal("the best aura is never below the best battle", r.auraBest, 700)
		t.equal("a negative best is dropped", ProfileSchema.reconcile({ auraBest = -3 }).auraBest, A.StartAura)
	end

	-- Opponent records ---------------------------------------------------------------------------------------------------
	do
		local junk = ProfileSchema.reconcile({
			auraPairs = {
				["12"] = { t = 100, n = 2.9, took = 1 },
				["-3"] = { t = 100, n = 1, took = 0 },
				npc = { t = 100, n = 0, took = 2 },
				["Pixel Pete"] = { t = 100, n = 1, took = 1 }, -- a name is not a key
				["5"] = "x",
				["6"] = { t = "now", n = 1, took = 1 },
				["7"] = { t = 100, n = -4, took = 1 / 0 },
				[8] = { t = 100, n = 1, took = 1 }, -- a number key is not a string
			},
		})
		t.deepEqual("good records are kept and cleaned", junk.auraPairs["12"], { t = 100, n = 2, took = 1 })
		t.check("a negative id and the npc bucket are kept", junk.auraPairs["-3"] ~= nil and junk.auraPairs.npc ~= nil)
		t.equal("a name key is dropped", junk.auraPairs["Pixel Pete"], nil)
		t.equal("a non-table record is dropped", junk.auraPairs["5"], nil)
		t.equal("a record with no start time is dropped", junk.auraPairs["6"], nil)
		t.deepEqual("bad counts become 0", junk.auraPairs["7"], { t = 100, n = 0, took = 0 })
		t.equal("a number key is dropped", junk.auraPairs[8], nil)
		t.deepEqual("a table that is not a table is empty", ProfileSchema.reconcile({ auraPairs = 4 }).auraPairs, {})

		-- Too many records: the newest stay.
		local many = {}
		for i = 1, A.MaxPairRecords + 10 do
			many[tostring(i)] = { t = i, n = 1, took = 0 }
		end
		local kept = ProfileSchema.reconcile({ auraPairs = many }).auraPairs
		local count = 0
		for _ in kept do
			count += 1
		end
		t.equal("the records are bounded", count, A.MaxPairRecords)
		t.check(
			"the newest records stay and the oldest go",
			kept[tostring(A.MaxPairRecords + 10)] ~= nil and kept["1"] == nil and kept["10"] == nil and kept["11"] ~= nil
		)
	end
	-- The arcade pool and Mastery fields (R-0048 P2, P3): additive, defaults on load, no version bump, damage repaired.
	do
		local PayoutRules = t.load("src/server/PayoutRules.luau")
		t.equal("the schema version is unchanged by the pool and Mastery", ProfileSchema.VERSION, 2)
		local fresh = ProfileSchema.new()
		t.check("a new profile has an empty pool", fresh.arcadePool.earned == 0 and fresh.arcadePool.day == 0 and next(fresh.arcadePool.games) == nil)
		t.check("and empty Mastery with no title", next(fresh.mastery.xp) == nil and fresh.mastery.today == 0 and fresh.titleShown == "")
		local old = ProfileSchema.reconcile({ schemaVersion = 2, tickets = 40 })
		t.check(
			"a v2 save without the fields loads with them empty and loses nothing",
			old.tickets == 40 and old.arcadePool.earned == 0 and next(old.mastery.xp) == nil
		)
		local now = os.time()
		local seeded = ProfileSchema.reconcile({ tickets = 1, snake = { t = now - 60, earned = 12 } })
		t.equal("a save from before the pool seeds it from the old caps", seeded.arcadePool.earned, 12)
		t.equal("and counts the share used", seeded.arcadePool.games.Snake, 12)
		local kept =
			ProfileSchema.reconcile({ arcadePool = { day = PayoutRules.utcDay(now), earned = 30, games = { Snake = 20 } }, snake = { t = now, earned = 20 } })
		t.equal("a saved pool is kept, not seeded again", kept.arcadePool.earned, 30)
		local bad = ProfileSchema.reconcile({ arcadePool = { day = "x", earned = 1e9, games = { Bogus = 5, Snake = -1 } } })
		t.check(
			"a damaged pool is cleaned and, with no valid day, starts today empty",
			bad.arcadePool.day == PayoutRules.utcDay(now) and bad.arcadePool.earned == 0 and next(bad.arcadePool.games) == nil
		)
		local round = ProfileSchema.reconcile(ProfileSchema.serialize(kept))
		t.deepEqual("the pool survives serialize and reconcile", round.arcadePool, kept.arcadePool)
		local m = ProfileSchema.reconcile({ mastery = { xp = { Snake = 450, Bogus = 5 }, day = 7, today = 20 }, titleShown = "Snake:10" })
		t.check("Mastery is kept and cleaned", m.mastery.xp.Snake == 450 and m.mastery.xp.Bogus == 5 and m.mastery.day == 7 and m.mastery.today == 20)
		t.equal("the chosen title is kept (the server checks it is earned when it is shown)", m.titleShown, "Snake:10")
	end
	-- The west annex (R-0026, AC12): nothing in saved player data is tied to the Show Lounge, the Jam Rooms, the dance floor or the Sky Climb, so a
	-- profile saved before the change loads and saves back unchanged. The fixture is a save as the build before the annex wrote it (every key
	-- the schema had, real-looking values); the window and pool times are old, so the loader's own seeding adds nothing to them.
	do
		t.equal("the schema version is unchanged by the annex", ProfileSchema.VERSION, 2)
		-- Exact keys of the retired features (R-0026 review, card 8ca707): a substring scan would false-fail a later key such as `skyBest`.
		local retiredKeys =
			{ "lounge", "loungeSeen", "jam", "jamRooms", "jamBest", "dance", "danceMoves", "danceScore", "skyClimb", "skyClimbBest", "skyClimbHeight" }
		for key in ProfileSchema.new() do
			t.check(("the saved key %s is not a key of the retired lounge, Jam Rooms, dancing or Sky Climb"):format(key), table.find(retiredKeys, key) == nil)
		end
		-- The scan can fail: a schema that gained one of those keys is caught.
		local withRetired = ProfileSchema.new()
		withRetired.skyClimbBest = 3
		local caught = false
		for key in withRetired do
			if table.find(retiredKeys, key) ~= nil then
				caught = true
			end
		end
		t.check("the scan names a retired key when a schema has one", caught)
		local today = t.load("src/server/PayoutRules.luau").utcDay(os.time()) -- a pool is only kept for its own UTC day
		local fixture = {
			schemaVersion = 2,
			tickets = 412,
			paidTickets = 40,
			inventory = { GumballSnail = true, HatTop = true, EmoteWave = true }, -- a real Catalog pet: no starter pet is added (R-0067)
			equipped = { Pet = "GumballSnail" }, -- pets only (R-0070): a pet is the one thing a save wears
			pairs = { ["12"] = { t = 1700000000, n = 3 } },
			snake = { t = 1700000000, earned = 30 },
			snackDrop = { t = 1700000000, earned = 12 },
			basketToss = { t = 1700000000, earned = 20 },
			runEscape = { t = 0, earned = 0 },
			fizzFloat = { t = 0, earned = 0 },
			racePractice = { t = 0, earned = 0 },
			arcadePool = { day = today, earned = 52, games = { Snake = 20, BasketToss = 20, SnackDrop = 12 } },
			mastery = { xp = { Snake = 450, BasketToss = 120 }, day = 19000, today = 40 },
			titleShown = "",
			bests = { Snake = 55, BasketToss = 14 },
			versus = { t = 1700000000, earned = 6 },
			receipts = { "r-1", "r-2" },
			onboarding = { logged = 3, seen = { sit = 42, play = 120 } },
			playSeconds = 5400,
			duelsOff = false,
			mogSlots = {},
			flex = 340,
			auraBest = 340,
			auraBestBattle = 340,
			auraPassive = 0,
			auraHidden = false,
			auraBoardOptIn = false,
			session = nil,
		}
		-- A canonical text of a value (keys sorted), so two saves compare byte for byte.
		local function canon(v: any): string
			if type(v) ~= "table" then
				return type(v) .. ":" .. tostring(v)
			end
			local keys = {}
			for k in v do
				table.insert(keys, tostring(k))
			end
			table.sort(keys)
			local parts = {}
			for _, k in keys do
				local value = v[k]
				if value == nil then
					value = v[tonumber(k) :: any]
				end
				table.insert(parts, k .. "=" .. canon(value))
			end
			return "{" .. table.concat(parts, ",") .. "}"
		end
		-- reconcile keeps nested tables by reference, so it works on a deep copy: the fixture stays as written and the comparison below is
		-- between two different tables (comparing a table with itself could never fail).
		local function deepCopy(v: any): any
			if type(v) ~= "table" then
				return v
			end
			local out = {}
			for k, x in v do
				out[k] = deepCopy(x)
			end
			return out
		end
		local loaded = ProfileSchema.reconcile(deepCopy(fixture))
		local saved = ProfileSchema.serialize(loaded)
		t.check("the loaded profile holds copies, not the fixture's own tables", loaded.mastery ~= fixture.mastery and saved.mastery ~= fixture.mastery)
		-- The comparison can fail: one changed number in the saved copy is seen.
		local tampered = deepCopy(saved)
		tampered.mastery.xp.Snake += 1
		t.check("a changed nested value reads as different", canon(tampered.mastery) ~= canon(fixture.mastery))
		t.equal("AC12 it saves back at the same schema version", saved.schemaVersion, 2)
		for key, value in fixture do
			if key ~= "session" then
				t.equal(("AC12 %s loads and saves back unchanged"):format(key), canon(saved[key]), canon(value))
			end
		end
		local extra = {}
		for key in saved do
			if fixture[key] == nil and key ~= "session" then
				table.insert(extra, key)
			end
		end
		-- A later build may add defaults (quests, gift, the aura windows); the annex adds none: no extra key is an annex, sky or dance key.
		for _, key in extra do
			local lower = string.lower(key)
			t.check(
				("AC12 the extra saved key %s is a schema default, not an annex key"):format(key),
				not (string.find(lower, "annex", 1, true) or string.find(lower, "sky", 1, true) or string.find(lower, "danc", 1, true))
			)
		end
		local again = ProfileSchema.reconcile(saved)
		t.deepEqual("AC12 loading what was saved changes nothing (the round trip)", ProfileSchema.serialize(again), saved)
	end

	-- R-0067 AC6: the starter pet. One inventory entry and, maybe, the Pet slot; no key added, removed or renamed; idempotent;
	-- never a pet the player owns or wears replaced; old saves load. -------------------------------------------------------------
	do
		local Catalog = t.load("src/shared/Catalog.luau")
		local STARTER = A.Passive.StarterPet
		local starter = Catalog.get(STARTER)
		t.check("the starter pet is a Catalog pet", starter ~= nil and starter.kind == "Pet")
		t.equal("the starter pet is Common", starter and starter.rarity, "Common")

		local function keys(tbl)
			local out = {}
			for k in tbl do
				table.insert(out, k)
			end
			table.sort(out)
			return out
		end
		local function copy(v)
			if type(v) ~= "table" then
				return v
			end
			local out = {}
			for k, x in v do
				out[k] = copy(x)
			end
			return out
		end
		local schemaKeys = keys(ProfileSchema.new())

		-- A new player owns and wears it, with the same key set as the defaults.
		local fresh = ProfileSchema.newPlayer(50)
		t.equal("a new player owns the starter pet", fresh.inventory[STARTER], true)
		t.equal("a new player wears the starter pet", fresh.equipped.Pet, STARTER)
		t.deepEqual("a new player has the schema's key set", keys(fresh), schemaKeys)
		t.equal("a new player owns nothing else", #keys(fresh.inventory), 1)
		local reset = ProfileSchema.new()
		ProfileSchema.resetInPlace(reset, 0)
		t.equal("a dev reset is a new player: it wears the starter pet", reset.equipped.Pet, STARTER)

		-- An old save with no pet: the pet is given and worn when the slot is empty.
		local stored = { schemaVersion = 2, tickets = 30, inventory = { HatTop = true }, equipped = { Hat = "HatTop" }, flex = 40 }
		local before = copy(stored)
		local loaded = ProfileSchema.reconcile(stored)
		t.equal("an old save with no pet gets the starter pet", loaded.inventory[STARTER], true)
		t.equal("and wears it in the empty Pet slot", loaded.equipped.Pet, STARTER)
		t.equal("the worn hat is taken off (R-0070)", loaded.equipped.Hat, nil)
		t.equal("the owned hat stays", loaded.inventory.HatTop, true)
		t.equal("the tickets stay", loaded.tickets, 30)
		t.deepEqual("the old save keeps the schema's key set", keys(loaded), schemaKeys)
		t.deepEqual("the stored data passed in is not changed", stored, before)
		local saved = ProfileSchema.serialize(loaded)
		t.deepEqual("the saved key set is the schema's plus version and session", keys(saved), keys(ProfileSchema.serialize(ProfileSchema.new())))
		-- A second load adds nothing (idempotent), and the round trip is stable.
		local again = ProfileSchema.reconcile(copy(saved))
		t.deepEqual("a second reconcile adds nothing", again.inventory, loaded.inventory)
		t.deepEqual("a second reconcile changes no slot", again.equipped, loaded.equipped)
		t.deepEqual("the round trip is stable", ProfileSchema.serialize(again), saved)
		t.equal("a second grant call changes nothing", ProfileSchema.grantStarterPet(again), false)

		-- A player who later takes the starter pet off keeps it off: owning a pet stops the grant.
		local off = ProfileSchema.reconcile(copy(saved))
		off.equipped.Pet = nil
		local offAgain = ProfileSchema.reconcile(ProfileSchema.serialize(off))
		t.equal("an unworn starter pet is not put back on", offAgain.equipped.Pet, nil)
		t.equal("and it is still owned", offAgain.inventory[STARTER], true)

		-- An old save that owns any pet gets nothing, worn or not.
		for _, case in
			{
				{ "a worn Legendary pet", { ArcadeDragon = true }, { Pet = "ArcadeDragon" } },
				{ "an owned pet, slot empty", { GumballSnail = true }, {} },
				{ "an owned pet, another worn", { GumballSnail = true, ClawCrab = true }, { Pet = "ClawCrab" } },
			}
		do
			local data = { schemaVersion = 2, inventory = copy(case[2]), equipped = copy(case[3]) }
			local p = ProfileSchema.reconcile(data)
			t.equal(case[1] .. ": no starter pet", p.inventory[STARTER], nil)
			t.deepEqual(case[1] .. ": the inventory is unchanged", p.inventory, case[2])
			t.deepEqual(case[1] .. ": the slots are unchanged", p.equipped, case[3])
		end
		-- An old save that already owns the starter pet, not worn: nothing changes.
		local owned = ProfileSchema.reconcile({ inventory = { [STARTER] = true }, equipped = {} })
		t.equal("an owned, unworn starter pet stays unworn", owned.equipped.Pet, nil)

		-- A stale Pet slot (an id that is not owned, or junk) takes the starter; only ids the Catalog knows as pets count as pets.
		local stale = ProfileSchema.reconcile({ inventory = { NotAnItem = true }, equipped = { Pet = "ArcadeDragon" } })
		t.equal("an unknown id is not a pet: the starter is given", stale.inventory[STARTER], true)
		t.equal("the unknown id stays in the inventory", stale.inventory.NotAnItem, true)
		t.equal("a Pet slot holding a pet that is not owned takes the starter", stale.equipped.Pet, STARTER)
		local junk = ProfileSchema.reconcile({ inventory = { DicePup = false }, equipped = { Pet = "" } })
		t.equal("a false inventory entry is not owned: it becomes true", junk.inventory[STARTER], true)
		t.equal("an empty-string slot takes the starter", junk.equipped.Pet, STARTER)
		local wrongKind = ProfileSchema.reconcile({ inventory = { HatTop = true }, equipped = { Pet = "HatTop" } })
		t.equal("a Pet slot holding an owned non-pet takes the starter", wrongKind.equipped.Pet, STARTER)
		t.equal("the defaults alone (no save) are not changed", ProfileSchema.reconcile(nil).inventory[STARTER], nil)

		-- Fuzz: any mix of owned items and slots: at most one entry added, the Pet slot changes only when no pet was owned, and a
		-- second load changes nothing.
		local ids = {}
		for _, item in Catalog.Items do
			table.insert(ids, item.id)
		end
		t.forSeeds("the starter grant is safe for any save", 200, function(_, rng)
			local inv, eq = {}, {}
			for _ = 1, rng:NextInteger(0, 6) do
				inv[ids[rng:NextInteger(1, #ids)]] = rng:NextNumber() < 0.9
			end
			if rng:NextNumber() < 0.5 then
				eq.Pet = ids[rng:NextInteger(1, #ids)]
			end
			if rng:NextNumber() < 0.5 then
				eq.Hat = ids[rng:NextInteger(1, #ids)]
			end
			local data = { inventory = copy(inv), equipped = copy(eq) }
			local hadPet = ProfileSchema.ownsPet({ inventory = inv })
			local p = ProfileSchema.reconcile(data)
			if hadPet then
				if p.inventory[STARTER] ~= inv[STARTER] or p.equipped.Pet ~= eq.Pet then
					t.check("a save that owns a pet is unchanged", false)
				end
			elseif p.inventory[STARTER] ~= true then
				t.check("a save with no pet gets the starter", false)
			end
			for id, v in inv do
				if id ~= STARTER and p.inventory[id] ~= v then
					t.check("no other inventory entry changes", false)
				end
			end
			for slot in p.equipped do
				if slot ~= "Pet" then
					t.check("only the Pet slot survives a load (R-0070)", false)
				end
			end
			local second = ProfileSchema.reconcile(ProfileSchema.serialize(p))
			if second.equipped.Pet ~= p.equipped.Pet or second.inventory[STARTER] ~= p.inventory[STARTER] then
				t.check("a second load changes nothing", false)
			end
		end)
	end

	-- R-0070 AC5: pets only. At load the non-pet slots of `equipped` are cleared. No field is added, removed or renamed, the
	-- inventory keeps every item (retired ones too), the pet stays worn and a second load changes nothing.
	do
		local Catalog = t.load("src/shared/Catalog.luau")
		local function keys(tbl)
			local out = {}
			for k in tbl do
				table.insert(out, k)
			end
			table.sort(out)
			return out
		end
		local function copy(v)
			if type(v) ~= "table" then
				return v
			end
			local out = {}
			for k, x in v do
				out[k] = copy(x)
			end
			return out
		end
		local inventory = {
			ClawCrab = true,
			EspressoBeanie = true,
			PopcornPack = true,
			FootTapper = true,
			ArcadeStrut = true,
			BigWave = true,
			VictorySpin = true,
		}
		for id in inventory do
			t.check(id .. " is a real Catalog id", Catalog.get(id) ~= nil)
		end
		t.check("the fixture's hat is retired", Catalog.isRetired("EspressoBeanie"))
		local stored = {
			schemaVersion = 2,
			tickets = 120,
			inventory = copy(inventory),
			equipped = {
				Pet = "ClawCrab",
				Hat = "EspressoBeanie",
				Back = "PopcornPack",
				Anim_idle = "FootTapper",
				Anim_walk = "ArcadeStrut",
				Emote = "BigWave",
			},
			mogSlots = { Goofy = "VictorySpin" },
			flex = 60,
		}
		local before = copy(stored)
		local loaded = ProfileSchema.reconcile(stored)
		t.deepEqual("the old save wears only its pet", loaded.equipped, { Pet = "ClawCrab" })
		t.deepEqual("the inventory keeps every item, retired ones too", loaded.inventory, inventory)
		t.equal("no starter pet is added (a pet is owned)", loaded.inventory[Config.Aura.Passive.StarterPet], nil)
		t.equal("the tickets stay", loaded.tickets, 120)
		t.deepEqual("no field is added, removed or renamed", keys(loaded), keys(ProfileSchema.new()))
		t.deepEqual("the stored data passed in is not changed", stored, before)
		local saved = ProfileSchema.serialize(loaded)
		t.deepEqual("the saved key set is the schema's", keys(saved), keys(ProfileSchema.serialize(ProfileSchema.new())))
		local again = ProfileSchema.reconcile(copy(saved))
		t.deepEqual("a second load changes nothing", ProfileSchema.serialize(again), saved)
		t.equal("a second clear changes nothing", ProfileSchema.clearRetiredSlots(again), false)

		-- clearRetiredSlots on its own: it reports a change once, leaves the Pet slot as it is (even a stale one) and refuses junk.
		local p = { inventory = {}, equipped = { Pet = "NotOwned", Hat = "EspressoBeanie", [1] = "junk" } }
		t.equal("a clear with retired slots reports a change", ProfileSchema.clearRetiredSlots(p), true)
		t.deepEqual("only the Pet slot is left, untouched", p.equipped, { Pet = "NotOwned" })
		t.equal("the second clear reports none", ProfileSchema.clearRetiredSlots(p), false)
		t.equal("a profile with no equipped table is refused", ProfileSchema.clearRetiredSlots({}), false)
		t.equal("a non-table is refused", ProfileSchema.clearRetiredSlots(nil), false)
		local fresh = ProfileSchema.newPlayer(Config.StartingTickets)
		t.equal("a new player's profile needs no clearing", ProfileSchema.clearRetiredSlots(fresh), false)
	end

	-- Settings (R-0083, A10 and A11): a new field with a default, no VERSION bump --------------------------------------------------
	do
		local SettingsRules = t.load("src/shared/SettingsRules.luau")
		local defaults = { music = 1, sfx = 1, ambience = 1, calmMotion = false, cameraMode = "Auto", haptics = true }
		t.equal("settings: VERSION stays 2", ProfileSchema.VERSION, 2)
		t.deepEqual("settings: a new profile has the defaults", ProfileSchema.new().settings, defaults)
		t.deepEqual("settings: a save without settings loads the defaults", ProfileSchema.reconcile({ tickets = 5 }).settings, defaults)
		t.deepEqual("settings: a settings value that is not a table loads the defaults", ProfileSchema.reconcile({ settings = "loud" }).settings, defaults)
		local damaged = { music = 0 / 0, sfx = 7, ambience = -1, calmMotion = "yes", cameraMode = "Spin", haptics = false, extra = 1 }
		local loaded = ProfileSchema.reconcile({ settings = damaged })
		t.deepEqual(
			"settings: a damaged table is sanitized (NaN default, clamp, bad types default, unknown key dropped)",
			loaded.settings,
			{ music = 1, sfx = 1, ambience = 0, calmMotion = false, cameraMode = "Auto", haptics = false }
		)
		t.equal("settings: the stored table is not changed", damaged.sfx, 7)

		-- A10: the five values (and vibration) survive a save and a load, as a leave and a rejoin do.
		local p = ProfileSchema.newPlayer(10)
		p.settings = SettingsRules.applyPatch(p.settings, { music = 0.2, sfx = 0.4, ambience = 0, calmMotion = true, cameraMode = "Off", haptics = false })
		local stored = ProfileSchema.serialize(p, nil, {})
		local data = ProfileSchema.migrate(stored)
		local back = ProfileSchema.reconcile(data)
		t.deepEqual(
			"settings: a save round trip keeps every value",
			back.settings,
			{ music = 0.2, sfx = 0.4, ambience = 0, calmMotion = true, cameraMode = "Off", haptics = false }
		)
		t.check("settings: settings is not an extra field", ProfileSchema.extras(stored).settings == nil)
	end

	-- The pick meter (card fair-claws, criterion 14): defaults, a round trip, cleaning of damaged values, no VERSION bump.
	do
		local PityRules = t.load("src/shared/PityRules.luau")
		local Catalog = t.load("src/shared/Catalog.luau")
		local P = Config.Pity
		local defaults = { target = "", points = 0, playDay = 0, playToday = 0 }
		local pick = PityRules.choices({})[1].id
		local today = PityRules.day(os.time())
		t.equal("pity: VERSION stays 2", ProfileSchema.VERSION, 2)
		t.deepEqual("pity: a new profile has the defaults", ProfileSchema.new().pity, defaults)
		t.deepEqual("pity: a save with no pity gets the defaults", ProfileSchema.reconcile({ tickets = 5 }).pity, defaults)
		t.deepEqual("pity: a pity value that is not a table gets the defaults", ProfileSchema.reconcile({ pity = 12 }).pity, defaults)

		local p = ProfileSchema.newPlayer(10)
		p.pity = { target = pick, points = 1240, playDay = today, playToday = 30 }
		local stored = ProfileSchema.serialize(p, nil, {})
		local data, status = ProfileSchema.migrate(stored)
		t.equal("pity: a current save migrates as current", status, "current")
		local back = ProfileSchema.reconcile(data)
		t.deepEqual("pity: a save round trip keeps the meter", back.pity, { target = pick, points = 1240, playDay = today, playToday = 30 })
		t.check("pity: pity is not an extra field", ProfileSchema.extras(stored).pity == nil)
		local v1 = table.clone(stored)
		v1.schemaVersion = nil
		local migrated = ProfileSchema.migrate(v1)
		t.deepEqual("pity: a v1 save keeps its meter through migrate", ProfileSchema.reconcile(migrated).pity.points, 1240)

		local function clean(raw, inventory)
			return ProfileSchema.reconcile({ pity = raw, inventory = inventory or {} }).pity
		end
		t.equal("pity: NaN points become 0", clean({ points = 0 / 0 }).points, 0)
		t.equal("pity: negative points become 0", clean({ points = -50 }).points, 0)
		t.equal("pity: infinite points become 0", clean({ points = math.huge }).points, 0)
		t.equal("pity: points over the meter stop at MeterSize", clean({ points = P.MeterSize * 3 }).points, P.MeterSize)
		t.equal("pity: fractional points are whole", clean({ points = 12.7 }).points, 12)
		t.equal("pity: an unknown target is cleared", clean({ target = "NoSuchPet", points = 10 }).target, "")
		t.equal("pity: an owned target is cleared", clean({ target = pick }, { [pick] = true }).target, "")
		t.equal("pity: an Epic target is cleared", clean({ target = Catalog.pool(nil).Epic[1].id }).target, "")
		t.equal("pity: a non-string target is cleared", clean({ target = 5 }).target, "")
		t.equal("pity: a valid target stays", clean({ target = pick }).target, pick)
		local future = clean({ playDay = today + 3, playToday = 40 })
		t.equal("pity: a future play day is cleared", future.playDay, 0)
		t.equal("pity: its count is cleared", future.playToday, 0)
		t.equal("pity: a count over the cap stops at the cap", clean({ playDay = today, playToday = 999 }).playToday, P.PlayDailyCap)
		t.equal("pity: a NaN count is 0", clean({ playDay = today, playToday = 0 / 0 }).playToday, 0)
		local raw = { target = pick, points = -3 }
		clean(raw)
		t.equal("pity: the stored table is not changed", raw.points, -3)
	end

	-- Pet Book milestones (card pet-book-milestones, AC10): a new field with a default, no VERSION bump; reconcile, sanitize, round trip.
	do
		t.equal("petBookClaimed: VERSION stays 2", ProfileSchema.VERSION, 2)
		t.deepEqual("petBookClaimed: a new profile has none", ProfileSchema.new().petBookClaimed, {})
		t.deepEqual("petBookClaimed: a new player has none", ProfileSchema.newPlayer(20).petBookClaimed, {})
		t.deepEqual("petBookClaimed: an old save gets {}", ProfileSchema.reconcile({ tickets = 5 }).petBookClaimed, {})
		t.deepEqual("petBookClaimed: a value that is not a table gets {}", ProfileSchema.reconcile({ petBookClaimed = "m10" }).petBookClaimed, {})
		local raw = { m10 = true, m25 = false, m50 = "yes", [7] = true, gone = true, [string.rep("x", 17)] = true }
		local clean = ProfileSchema.reconcile({ petBookClaimed = raw }).petBookClaimed
		t.deepEqual("petBookClaimed: only string ids set to true stay, unknown ids too", clean, { m10 = true, gone = true })
		t.equal("petBookClaimed: the stored table is not changed", raw.m25, false)
		local many = {}
		for i = 1, 40 do
			many["g" .. i] = true
		end
		local count = 0
		for _ in ProfileSchema.reconcile({ petBookClaimed = many }).petBookClaimed do
			count += 1
		end
		t.equal("petBookClaimed: at most 16 flags are kept", count, 16)
		local p = ProfileSchema.newPlayer(10)
		p.petBookClaimed = { m10 = true, m25 = true }
		local stored = ProfileSchema.serialize(p, nil, {})
		local data, status = ProfileSchema.migrate(stored)
		t.equal("petBookClaimed: a current save migrates as current", status, "current")
		t.deepEqual("petBookClaimed: serialize then reconcile keeps the flags", ProfileSchema.reconcile(data).petBookClaimed, { m10 = true, m25 = true })
		t.check("petBookClaimed: it is not an extra field", ProfileSchema.extras(stored).petBookClaimed == nil)
		local migrated = ProfileSchema.migrate({ tickets = 3, petBookClaimed = { m10 = true } })
		t.deepEqual("petBookClaimed: a v1 save keeps its flags through migrate", ProfileSchema.reconcile(migrated).petBookClaimed, { m10 = true })
		-- an older server (without this field) keeps it as an extra and writes it back unchanged
		local oldKnown = ProfileSchema.new()
		t.check("petBookClaimed: the field is known to this build", (oldKnown :: any).petBookClaimed ~= nil)
	end
end
