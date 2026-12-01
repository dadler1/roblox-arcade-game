-- Aura rules (card aura-battles P1): the config values, the passive tick, the rolling daily caps, the battle awards,
-- the take, the shown number, its format and tier, and the regular NPCs' pools. All pure; a 400-seed fuzz holds
-- the bounds (no take over 50, none under the floor or from under 50, no ledger below 0, the combined ceiling).

local fs = require("@lune/fs")

return function(t)
	local AuraRules = t.load("src/shared/AuraRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local A = Config.Aura
	local DAY = A.WindowSeconds

	-- For the fuzz loops: record only a failure, so a million passing checks do not slow the run.
	local function must(label, condition)
		if not condition then
			t.check(label, false)
		end
	end
	local function mustEqual(label, actual, expected)
		if actual ~= expected then
			t.equal(label, actual, expected)
		end
	end

	-- The config.
	do
		t.equal("a new profile starts at 10", A.StartAura, 10)
		t.equal("the window is a day", DAY, 86400)
		t.equal("win base", A.WinBase, 10)
		t.equal("draw base", A.DrawBase, 3)
		t.equal("loss base", A.LossBase, 2)
		t.deepEqual("repeat factors", A.RepeatFactors, { 1, 0.5, 0 })
		t.equal("take is 10%", A.TakePercent, 0.10)
		t.equal("take max 50", A.TakeMax, 50)
		t.equal("no take from under 50", A.TakeMinLoserAura, 50)
		t.equal("floor share is half the best", A.FloorShareOfBest, 0.5)
		t.equal("floor minimum 50", A.FloorMin, 50)
		t.equal("3 takes from one victim a day", A.LoserTakesPerDay, 3)
		t.equal("1 take per pair a day", A.PairTakesPerDay, 1)
		t.equal("battle cap 100", A.BattleDailyCap, 100)
		t.equal("tournament sub-cap 60", A.TournamentDailyCap, 60)
		t.deepEqual("placings", A.Placings, { 25, 15, 10 })
		t.equal("passive cap 100", A.Passive.DailyCap, 100)
		t.equal("tick every 30 s", A.Passive.TickSeconds, 30)
		t.equal("base tick 0.2", A.Passive.Base, 0.2)
		-- R-0067, economy option E (docs/reviews/pet-aura-economy.md).
		t.deepEqual("pet ticks", A.Passive.Pet, { Common = 0.4, Rare = 0.5, Epic = 0.6, Legendary = 0.7 })
		t.deepEqual("gear ticks are 0: pets only (R-0070)", A.Passive.Gear, { Common = 0, Rare = 0, Epic = 0, Legendary = 0 })
		t.deepEqual("collection ticks", A.Passive.Collection, { Common = 0.01, Rare = 0.01, Epic = 0.01, Legendary = 0.01 })
		t.equal("the collection stops at 0.1 a tick", A.Passive.CollectionMax, 0.1)
		t.equal("the starter pet", A.Passive.StarterPet, "DicePup")
		t.equal("milli-aura storage", A.Passive.StoreScale, 1000)
		t.equal("the combined ceiling is battle plus passive", AuraRules.dailyCeiling(), 200)
		t.check("the tournament sub-cap sits inside the battle cap", A.TournamentDailyCap <= A.BattleDailyCap)
		t.deepEqual("regular pool numbers", A.Regulars, { PoolMin = 100, PoolMax = 300, Floor = 50, RefillAmount = 10, RefillSeconds = 600, TakesPerDay = 3 })
		t.deepEqual("hint slots are Pet, Hat and Back", A.HintSlots, { "Pet", "Hat", "Back" })
		t.equal("the board keys the battle high-water", A.Board.Key, "auraBestBattle")
		t.check("the board is opt-in", A.Board.OptInOnly == true)
		local tierMins = {}
		for _, tier in A.Tiers do
			table.insert(tierMins, tier.min)
		end
		t.deepEqual("tier thresholds", tierMins, { 0, 100, 500, 2000, 10000 })
	end

	-- The passive tick: pet of any rarity, Hat and Back only, nil items allowed (R-0067 AC1, AC2).
	do
		t.equal("nothing worn is the base", AuraRules.tickValue(nil, nil, nil), 0.2)
		t.equal("AC1: nothing worn, no pets is 200", AuraRules.tickMilli(nil, nil, nil), 200)
		t.equal("AC1: the starter Common pet alone is 600", AuraRules.tickMilli("Common", nil, nil), 600)
		t.equal("a Rare pet", AuraRules.tickMilli("Rare", nil, nil), 700)
		t.equal("an Epic pet", AuraRules.tickMilli("Epic", nil, nil), 800)
		t.equal("AC1: a Legendary pet alone is 900", AuraRules.tickMilli("Legendary", nil, nil), 900)
		-- Pets only (R-0070): the Hat and Back terms add 0 (Config.Aura.Passive.Gear), so gear never changes a tick.
		t.equal("a Common hat adds 0", AuraRules.tickMilli(nil, "Common", nil), 200)
		t.equal("a Rare hat adds 0", AuraRules.tickMilli(nil, "Rare", nil), 200)
		t.equal("an Epic back adds 0", AuraRules.tickMilli(nil, nil, "Epic"), 200)
		t.equal("a Legendary back adds 0", AuraRules.tickMilli(nil, nil, "Legendary"), 200)
		t.equal("all Common is the Common pet", AuraRules.tickMilli("Common", "Common", "Common"), 600)
		t.equal("all Legendary, no collection, is the Legendary pet", AuraRules.tickMilli("Legendary", "Legendary", "Legendary"), 900)
		t.near("all Common in aura", AuraRules.tickValue("Common", "Common", "Common"), 0.6, 1e-12)
		t.near("all Legendary in aura", AuraRules.tickValue("Legendary", "Legendary", "Legendary"), 0.9, 1e-12)
		t.equal("a mixed set is the pet", AuraRules.tickMilli("Rare", "Epic", "Common"), 200 + 500)
		t.equal("an unknown pet rarity adds nothing", AuraRules.tickMilli("Mythic", nil, nil), 200)
		t.equal("a non-string rarity adds nothing", AuraRules.tickMilli(5, {}, true), 200)
		t.equal("an unknown hat rarity adds nothing", AuraRules.tickMilli(nil, "Mythic", "common"), 200)
		-- AC2: each other owned pet adds 10 milli (any rarity), the collection stops at 100.
		t.equal("no other pets add nothing", AuraRules.collectionMilli({}), 0)
		t.equal("a nil list adds nothing", AuraRules.collectionMilli(nil), 0)
		t.equal("one other Common pet adds 10", AuraRules.collectionMilli({ "Common" }), 10)
		t.equal("one other Legendary pet adds 10", AuraRules.collectionMilli({ "Legendary" }), 10)
		t.equal("four other pets of each rarity add 40", AuraRules.collectionMilli({ "Common", "Rare", "Epic", "Legendary" }), 40)
		local many = {}
		for i = 1, 50 do
			many[i] = Config.Rarities[(i % 4) + 1]
		end
		t.equal("50 other pets stop at 100", AuraRules.collectionMilli(many), 100)
		local ten = table.move(many, 1, 10, 1, {})
		t.equal("10 other pets are exactly the cap", AuraRules.collectionMilli(ten), 100)
		t.equal("unknown and non-string rarities add nothing", AuraRules.collectionMilli({ "Mythic", 5, true, "common" }), 0)
		t.equal("the maximum is 1,000 (no gear, R-0070)", AuraRules.tickMilli("Legendary", "Common", "Common", many), 1000)
		t.near("the maximum in aura is 1.0", AuraRules.tickValue("Legendary", "Legendary", "Legendary", many), 1.0, 1e-12)
		t.equal("the starter pet worn with one other pet", AuraRules.tickMilli("Common", nil, nil, { "Rare" }), 610)
		-- Per hour (120 ticks): bare 24, starter 72, the maximum 120.
		t.equal("no gear is 24 an hour", AuraRules.tickMilli() * 120 / 1000, 24)
		t.equal("the starter pet is 72 an hour", AuraRules.tickMilli("Common") * 120 / 1000, 72)
		t.equal("the maximum is 120 an hour", AuraRules.tickMilli("Legendary", "Legendary", "Legendary", many) * 120 / 1000, 120)
		-- The gradient (AC15): the maximum over the starter pet tick at most 1.84 (the economy report's 1.83x).
		local ratio = AuraRules.tickMilli("Legendary", "Legendary", "Legendary", many) / AuraRules.tickMilli("Common")
		t.check("the maximum is at most 1.84x the starter pet", ratio <= 1.84)
		for _, kind in { "Pet", "Gear", "Collection" } do
			local table_ = A.Passive[kind]
			t.check(kind .. " Legendary is at most 3x Common", table_.Legendary <= 3 * table_.Common + 1e-12)
		end
		-- Ticks are whole milli-aura however they are combined.
		for _, pet in { "Common", "Rare", "Epic", "Legendary" } do
			for _, hat in { "Common", "Rare", "Epic", "Legendary" } do
				for _, back in { "Common", "Rare", "Epic", "Legendary" } do
					local m = AuraRules.tickMilli(pet, hat, back, { pet, hat })
					t.equal("whole milli " .. pet .. hat .. back, m, math.floor(m))
				end
			end
		end
		-- Rarity comes from the item and only for the right slot.
		t.equal("a pet's rarity", AuraRules.itemRarity({ kind = "Pet", rarity = "Epic" }, "Pet"), "Epic")
		t.equal("a hat is not a pet", AuraRules.itemRarity({ kind = "Hat", rarity = "Epic" }, "Pet"), nil)
		t.equal("an animation gives nothing", AuraRules.itemRarity({ kind = "Animation", rarity = "Legendary" }, "Hat"), nil)
		t.equal("an emote gives nothing", AuraRules.itemRarity({ kind = "Emote", rarity = "Legendary" }, "Back"), nil)
		t.equal("no item", AuraRules.itemRarity(nil, "Pet"), nil)
		t.equal("an item with no rarity", AuraRules.itemRarity({ kind = "Pet" }, "Pet"), nil)
		-- Every real Pet, Hat and Back in the Catalog has a rarity the tick knows.
		local counted = 0
		for _, entry in Catalog.Items do
			if entry.kind == "Pet" or entry.kind == "Hat" or entry.kind == "Back" then
				counted += 1
				local table_ = if entry.kind == "Pet" then A.Passive.Pet else A.Passive.Gear
				t.check(entry.id .. " has a known rarity", table_[entry.rarity] ~= nil)
			end
		end
		t.check("the Catalog has pets, hats and backs", counted > 0)
	end

	-- Rolling daily records.
	do
		local T = 1000000
		local rec = { t = 0, earned = 0 }
		t.equal("a grant inside the cap", AuraRules.grantCapped(rec, T, 30, 100), 30)
		t.equal("the window starts at the first grant of a stale record", rec.t, T)
		t.equal("a second grant", AuraRules.grantCapped(rec, T + 100, 60, 100), 60)
		t.equal("only the rest of the cap", AuraRules.grantCapped(rec, T + 200, 60, 100), 10)
		t.equal("nothing after the cap", AuraRules.grantCapped(rec, T + 300, 5, 100), 0)
		t.equal("remaining is read-only", AuraRules.remaining(rec, T + 300, 100), 0)
		t.equal("still the old window just before a day", AuraRules.grantCapped(rec, T + DAY - 1, 5, 100), 0)
		t.equal("a fresh window after a day", AuraRules.grantCapped(rec, T + DAY, 40, 100), 40)
		t.equal("the new window starts then", rec.t, T + DAY)
		t.equal("remaining after the renewal grant", AuraRules.remaining(rec, T + DAY + 1, 100), 60)
		t.equal("remaining of an expired record is the cap", AuraRules.remaining(rec, T + 2 * DAY, 100), 100)
		t.equal("a negative ask grants 0", AuraRules.grantCapped({ t = 0, earned = 0 }, 0, -5, 100), 0)
		t.equal("a NaN ask grants 0", AuraRules.grantCapped({ t = 0, earned = 0 }, 0, 0 / 0, 100), 0)
		t.equal("a fraction is floored", AuraRules.grantCapped({ t = 0, earned = 0 }, 0, 7.9, 100), 7)
		local damaged = { t = 0 / 0, earned = 500 }
		t.equal("a damaged record starts afresh", AuraRules.grantCapped(damaged, 10, 20, 100), 20)
		local negative = { t = 5, earned = -50 }
		t.equal("a negative earned starts afresh", AuraRules.grantCapped(negative, 10, 200, 100), 100)
		t.equal("earned is never negative", negative.earned, 100)

		-- Passive: milli-aura, so 0.2 ticks lose nothing, and the cap is 100 aura = 100,000 milli.
		local passive = { t = 0, earned = 0 }
		local total = 0
		for i = 1, 2000 do
			total += AuraRules.passiveGrant(passive, i * 30, 200)
		end
		t.equal("2000 base ticks pay 400 aura of milli", 2000 * 200, 400000)
		t.equal("the passive cap holds in milli-aura", total, 100000)
		t.equal("no fraction lost below the cap", AuraRules.passiveGrant({ t = 0, earned = 0 }, 0, 200), 200)
		local small = { t = 0, earned = 0 }
		local sum = 0
		for i = 1, 100 do
			sum += AuraRules.passiveGrant(small, i * 30, AuraRules.tickMilli("Common", "Rare", nil))
		end
		t.equal("a hundred ticks add up exactly", sum, 100 * 600)
		t.equal("the shown value of that", AuraRules.shownAura(0, sum), 60)

		-- The battle cap and the tournament sub-cap.
		local battle, tourney = { t = 0, earned = 0 }, { t = 0, earned = 0 }
		t.equal("champion pays 25", AuraRules.tournamentGrant(battle, tourney, 0, 1), 25)
		t.equal("finalist pays 15", AuraRules.tournamentGrant(battle, tourney, 1, 2), 15)
		t.equal("semi pays 10", AuraRules.tournamentGrant(battle, tourney, 2, 3), 10)
		t.equal("a fourth place pays 0", AuraRules.tournamentGrant(battle, tourney, 3, 4), 0)
		t.equal("the battle record holds 50", battle.earned, 50)
		t.equal("the sub-cap holds 50", tourney.earned, 50)
		t.equal("the sub-cap clips the next champion", AuraRules.tournamentGrant(battle, tourney, 4, 1), 10)
		t.equal("the sub-cap is spent", tourney.earned, 60)
		t.equal("nothing more from tournaments", AuraRules.tournamentGrant(battle, tourney, 5, 1), 0)
		t.equal("the battle record took the same 60", battle.earned, 60)
		t.equal("base aura still has the other 40", AuraRules.battleGrant(battle, 6, 50), 40)
		local full, other = { t = 0, earned = 95 }, { t = 0, earned = 0 }
		t.equal("a full battle cap clips a placing", AuraRules.tournamentGrant(full, other, 0, 1), 5)
		t.equal("the sub-cap saw the same 5", other.earned, 5)
	end

	-- Battle awards: 10 / 3 / 2 with repeat factors 1, 0.5, 0.
	do
		t.equal("first win", AuraRules.battleAward("win", 0), 10)
		t.equal("second win against the same opponent", AuraRules.battleAward("win", 1), 5)
		t.equal("third win", AuraRules.battleAward("win", 2), 0)
		t.equal("a later win", AuraRules.battleAward("win", 9), 0)
		t.equal("first draw", AuraRules.battleAward("draw", 0), 3)
		t.equal("second draw rounds down", AuraRules.battleAward("draw", 1), 1)
		t.equal("third draw", AuraRules.battleAward("draw", 2), 0)
		t.equal("first finished loss", AuraRules.battleAward("loss", 0), 2)
		t.equal("second loss", AuraRules.battleAward("loss", 1), 1)
		t.equal("third loss", AuraRules.battleAward("loss", 2), 0)
		t.equal("a leaver before the reveal pays 0", AuraRules.battleAward("noContest", 0), 0)
		t.equal("an unknown outcome pays 0", AuraRules.battleAward("quit", 0), 0)
		t.equal("a nil outcome pays 0", AuraRules.battleAward(nil, 0), 0)
		t.equal("a nil repeat count is the first", AuraRules.battleAward("win", nil), 10)
		t.equal("a negative repeat count is the first", AuraRules.battleAward("win", -3), 10)
		t.equal("the biggest single battle is a win plus a take", AuraRules.battleAward("win", 0) + A.TakeMax, 60)
	end

	-- The take.
	do
		local function take(loser, best, victimTakes, pairTook, room, mode)
			return AuraRules.takeAmount(loser, best, victimTakes, pairTook, room, mode)
		end
		t.equal("10% of 100", take(100, 100, 0, false, 100), 10)
		t.equal("10% of 99 rounds down", take(99, 99, 0, false, 100), 9)
		t.equal("10% of 55 is 5", take(55, 55, 0, false, 100), 5)
		t.equal("a loser at exactly 50 is at the floor", take(50, 50, 0, false, 100), 0)
		t.equal("10% of 59 is 5", take(59, 59, 0, false, 100), 5)
		t.equal("10% of 60 is 6", take(60, 60, 0, false, 100), 6)
		t.equal("10% of 70 is 7 (float safe)", take(70, 70, 0, false, 100), 7)
		t.equal("10% of 30 is below the minimum target", take(30, 30, 0, false, 100), 0)
		t.equal("49 is immune", take(49, 49, 0, false, 100), 0)
		t.equal("0 is immune", take(0, 0, 0, false, 100), 0)
		t.equal("the take stops at 50", take(5000, 5000, 0, false, 100), 50)
		t.equal("500 is exactly 50", take(500, 500, 0, false, 100), 50)
		t.equal("499 is 49", take(499, 499, 0, false, 100), 49)
		-- The floor: max(50, half the best).
		t.equal("the floor of a small best is 50", AuraRules.floorOf(60), 50)
		t.equal("the floor is half the best", AuraRules.floorOf(1000), 500)
		t.equal("the floor rounds down", AuraRules.floorOf(1001), 500)
		t.equal("a bad best has the minimum floor", AuraRules.floorOf(nil), 50)
		t.equal("a loser at the floor loses nothing", take(500, 1000, 0, false, 100), 0)
		t.equal("a loser just over the floor loses only the excess", take(520, 1000, 0, false, 100), 20)
		t.equal("a loser under the floor loses nothing", take(300, 1000, 0, false, 100), 0)
		t.equal("a take cannot leave less than 50", take(52, 52, 0, false, 100), 2)
		t.equal("10% of 55 stops at the floor of 50", take(55, 55, 0, false, 100), 5)
		t.equal("55 with a bigger best is clipped by the floor", take(55, 200, 0, false, 100), 0)
		-- Per victim and per pair.
		t.equal("a first take", take(200, 200, 0, false, 100), 20)
		t.equal("a second take from the same victim", take(200, 200, 1, false, 100), 20)
		t.equal("a third", take(200, 200, 2, false, 100), 20)
		t.equal("a fourth is refused", take(200, 200, 3, false, 100), 0)
		t.equal("the pair already took today", take(200, 200, 0, true, 100), 0)
		t.equal("the pair count as a number", take(200, 200, 0, 1, 100), 0)
		t.equal("a pair count of 0 allows", take(200, 200, 0, 0, 100), 20)
		-- The winner's remaining cap.
		t.equal("clipped by the winner's cap", take(200, 200, 0, false, 7), 7)
		t.equal("a full winner takes nothing", take(200, 200, 0, false, 0), 0)
		t.equal("a negative cap takes nothing", take(200, 200, 0, false, -4), 0)
		-- Draws, no-contests and tournaments never move aura.
		t.equal("a casual win by name", take(200, 200, 0, false, 100, "casualWin"), 20)
		t.equal("a draw moves nothing", take(200, 200, 0, false, 100, "draw"), 0)
		t.equal("a no-contest moves nothing", take(200, 200, 0, false, 100, "noContest"), 0)
		t.equal("a tournament never transfers", take(5000, 5000, 0, false, 100, "tournament"), 0)
		-- Bad inputs.
		t.equal("NaN loser", take(0 / 0, 0, 0, false, 100), 0)
		t.equal("nil loser", take(nil, nil, nil, nil, 100), 0)
		t.equal("an infinite loser is not a number to take from", take(math.huge, 0, 0, false, 100), 0)
		t.equal("best only rises", AuraRules.bestOf(100, 50), 100)
		t.equal("best takes the larger", AuraRules.bestOf(100, 50, 400, 20), 400)
		t.equal("best ignores a bad value", AuraRules.bestOf(100, 0 / 0, -5), 100)
		t.equal("best of nothing new", AuraRules.bestOf(100), 100)
	end

	-- The shown number, its format and its tier.
	do
		t.equal("battle plus passive", AuraRules.shownAura(150, 25000), 175)
		t.equal("the passive fraction is floored", AuraRules.shownAura(150, 25999), 175)
		t.equal("under a whole aura of passive", AuraRules.shownAura(10, 999), 10)
		t.equal("a new profile shows 10", AuraRules.shownAura(A.StartAura, 0), 10)
		t.equal("bad values are 0", AuraRules.shownAura(nil, 0 / 0), 0)
		t.equal("negative values are 0", AuraRules.shownAura(-40, -9000), 0)

		for _, case in
			{
				{ 0, "0" },
				{ 7, "7" },
				{ 999, "999" },
				{ 1000, "1K" },
				{ 1049, "1K" },
				{ 1100, "1.1K" },
				{ 1234, "1.2K" },
				{ 1999, "1.9K" },
				{ 9999, "9.9K" },
				{ 10000, "10K" },
				{ 12345, "12K" },
				{ 99999, "99K" },
				{ 100000, "100K" },
				{ 999999, "999K" },
				{ 1000000, "1M" },
				{ 1234567, "1.2M" },
				{ 12345678, "12M" },
				{ 999999999, "999M" },
				{ 1000000000, "1B" },
				{ -5, "0" },
			}
		do
			t.equal("format " .. tostring(case[1]), AuraRules.format(case[1]), case[2])
		end
		t.equal("format of a fraction floors", AuraRules.format(999.9), "999")
		t.equal("format of NaN", AuraRules.format(0 / 0), "0")

		local function tier(shown)
			local index, name = AuraRules.tierFor(shown)
			return index .. name
		end
		t.equal("0 is Mist", tier(0), "1Mist")
		t.equal("99 is Mist", tier(99), "1Mist")
		t.equal("100 is Cyan", tier(100), "2Cyan")
		t.equal("499 is Cyan", tier(499), "2Cyan")
		t.equal("500 is Lime", tier(500), "3Lime")
		t.equal("1999 is Lime", tier(1999), "3Lime")
		t.equal("2000 is Purple", tier(2000), "4Purple")
		t.equal("9999 is Purple", tier(9999), "4Purple")
		t.equal("10000 is Magenta", tier(10000), "5Magenta")
		t.equal("a million is Magenta", tier(1000000), "5Magenta")
		t.equal("a bad value is Mist", tier(nil), "1Mist")
	end

	-- Regular NPC pools.
	do
		local R = A.Regulars
		t.equal("the lowest roll is the smallest pool", AuraRules.npcPoolNew(0, 0).aura, R.PoolMin)
		t.equal("the highest roll is the largest pool", AuraRules.npcPoolNew(0.9999999, 0).aura, R.PoolMax)
		t.equal("a pool starts full", AuraRules.npcPoolNew(0.5, 0).aura, AuraRules.npcPoolNew(0.5, 0).max)
		for roll = 0, 1, 0.01 do
			local pool = AuraRules.npcPoolNew(roll, 0)
			t.check("pool size in range", pool.aura >= R.PoolMin and pool.aura <= R.PoolMax)
		end

		local pool = { aura = 200, max = 200, t = 0 }
		t.equal("a take is 10%", AuraRules.npcPoolTake(pool, 0, 0, 100), 20)
		t.equal("the pool lost it", pool.aura, 180)
		t.equal("no refill before 600 s", AuraRules.npcRefill(pool, 599), 0)
		t.equal("10 back after 600 s", AuraRules.npcRefill(pool, 600), 10)
		t.equal("the pool is 190", pool.aura, 190)
		t.equal("a refill is not repeated", AuraRules.npcRefill(pool, 600), 0)
		t.equal("two intervals refill 20 but not past the size", AuraRules.npcRefill(pool, 1800), 10)
		t.equal("the pool is full again", pool.aura, 200)
		-- Takes per player a day.
		t.equal("a third take today", AuraRules.npcPoolTake(pool, 1800, 2, 100), 20)
		t.equal("a fourth is refused", AuraRules.npcPoolTake(pool, 1800, 3, 100), 0)
		t.equal("refused takes leave the pool alone", pool.aura, 180)
		-- The floor of 50.
		local low = { aura = 55, max = 300, t = 0 }
		t.equal("a pool near the floor gives only the excess", AuraRules.npcPoolTake(low, 1, 0, 100), 5)
		t.equal("the pool sits at the floor", low.aura, 50)
		t.equal("nothing below the floor", AuraRules.npcPoolTake(low, 2, 0, 100), 0)
		t.equal("it refills 10 per 10 minutes", AuraRules.npcPoolTake(low, 603, 0, 100), 6)
		-- The winner's cap and a full-pool clock.
		local capped = { aura = 300, max = 300, t = 0 }
		t.equal("clipped by the winner's cap", AuraRules.npcPoolTake(capped, 5, 0, 4), 4)
		t.equal("a full pool restarts its clock on a take", capped.t, 5)
		t.equal("a damaged pool below the floor cannot be taken from", AuraRules.npcPoolTake({ aura = 10, max = 300, t = 0 }, 0, 0, 100), 0)

		-- Fuzz: a pool never goes under 50 or over its size, however a player hammers it.
		t.forSeeds("npc pool fuzz", 100, function(seed, rng)
			local p = AuraRules.npcPoolNew(rng:NextNumber(), 0)
			local now, takes = 0, 0
			for _ = 1, 300 do
				now += rng:NextInteger(0, 900)
				if rng:NextInteger(1, 20) == 1 then
					takes = 0
				end
				local got = AuraRules.npcPoolTake(p, now, takes, rng:NextInteger(0, 100))
				if got > 0 then
					takes += 1
				end
				must("pool at least the floor", p.aura >= R.Floor)
				must("pool at most its size", p.aura <= p.max)
				must("a pool take is at most 50", got >= 0 and got <= A.TakeMax)
			end
		end)
	end

	-- Fuzz: 400 seeds of duels between accounts. No take over 50, none under the floor or from under 50, no
	-- ledger below 0, the ledgers' windows never exceed their caps, the combined ceiling holds, passive is untouched.
	do
		local takesSeen, floorHits = 0, 0
		local seeds = t.forSeeds("aura duels", 400, function(seed, rng)
			local accounts = {}
			for i = 1, 4 do
				accounts[i] = {
					battle = A.StartAura + rng:NextInteger(0, 600),
					best = 0,
					passive = rng:NextInteger(0, 50000),
					battleRec = { t = 0, earned = 0 },
					tourneyRec = { t = 0, earned = 0 },
					passiveRec = { t = 0, earned = 0 },
					victimTakes = { t = 0, n = 0 },
					pairs = {},
					granted = 0,
				}
				accounts[i].best = accounts[i].battle
			end
			local now = 0
			for _ = 1, 160 do
				now += rng:NextInteger(0, 3000)
				local w = rng:NextInteger(1, 4)
				local l = rng:NextInteger(1, 4)
				if w ~= l then
					local win, lose = accounts[w], accounts[l]
					local passiveBefore = lose.passive
					local roll = rng:NextInteger(1, 10)
					if roll <= 6 then
						-- A casual win: base first (capped), then the take.
						local repeatCount = rng:NextInteger(0, 3)
						local base = AuraRules.battleGrant(win.battleRec, now, AuraRules.battleAward("win", repeatCount))
						win.battle += base
						win.granted += base
						if now - lose.victimTakes.t >= DAY then
							lose.victimTakes = { t = now, n = 0 }
						end
						local pairKey = w .. ">" .. l
						local pairRec = lose.pairs[pairKey]
						if pairRec == nil or now - pairRec.t >= DAY then
							pairRec = { t = now, n = 0 }
							lose.pairs[pairKey] = pairRec
						end
						local before = lose.battle
						local amount = AuraRules.takeAmount(
							lose.battle,
							lose.best,
							lose.victimTakes.n,
							pairRec.n >= A.PairTakesPerDay,
							AuraRules.remaining(win.battleRec, now, A.BattleDailyCap)
						)
						must("a take is whole", amount == math.floor(amount))
						must("no take over 50", amount <= A.TakeMax)
						must("no take below 0", amount >= 0)
						if amount == 0 and before >= A.TakeMinLoserAura then
							floorHits += 1
						end
						if amount > 0 then
							takesSeen += 1
							must("none from under 50 battle aura", before >= A.TakeMinLoserAura)
							must("none below the floor", before - amount >= AuraRules.floorOf(lose.best))
							must("at most 10% of the ledger", amount <= math.floor(before * A.TakePercent + 1e-9))
							local paid = AuraRules.battleGrant(win.battleRec, now, amount)
							mustEqual("the winner had room for the whole take", paid, amount)
							win.battle += paid
							win.granted += paid
							lose.battle -= paid
							lose.victimTakes.n += 1
							pairRec.n += 1
						end
						-- The loser still gets a finished-loss base.
						local lossBase = AuraRules.battleGrant(lose.battleRec, now, AuraRules.battleAward("loss", repeatCount))
						lose.battle += lossBase
						lose.granted += lossBase
					elseif roll <= 8 then
						local d = AuraRules.battleGrant(win.battleRec, now, AuraRules.battleAward("draw", rng:NextInteger(0, 2)))
						win.battle += d
						win.granted += d
						mustEqual("a draw takes nothing", AuraRules.takeAmount(lose.battle, lose.best, 0, false, 100, "draw"), 0)
					else
						local placing = rng:NextInteger(1, 4)
						local g = AuraRules.tournamentGrant(win.battleRec, win.tourneyRec, now, placing)
						win.battle += g
						win.granted += g
						mustEqual("a tournament never takes", AuraRules.takeAmount(lose.battle, lose.best, 0, false, 100, "tournament"), 0)
					end
					mustEqual("passive is never taken", lose.passive, passiveBefore)
				end
				-- Passive ticks for a random account.
				local p = accounts[rng:NextInteger(1, 4)]
				local tick = AuraRules.tickMilli("Legendary", "Legendary", "Legendary")
				for _ = 1, rng:NextInteger(0, 20) do
					p.passive += AuraRules.passiveGrant(p.passiveRec, now, tick)
				end
				for _, a in accounts do
					a.best = AuraRules.bestOf(a.best, AuraRules.shownAura(a.battle, a.passive))
					must("battle ledger never negative", a.battle >= 0)
					must("passive ledger never negative", a.passive >= 0)
					must("battle window inside its cap", a.battleRec.earned <= A.BattleDailyCap)
					must("tournament window inside its sub-cap", a.tourneyRec.earned <= A.TournamentDailyCap)
					must("passive window inside its cap", a.passiveRec.earned <= A.Passive.DailyCap * A.Passive.StoreScale)
					must("a battle ledger is a whole number", a.battle == math.floor(a.battle))
				end
			end
			-- The combined ceiling: a window of each record, plus one more at the boundary.
			local days = math.floor(now / DAY) + 1
			for _, a in accounts do
				must("battle aura earned stays inside the daily ceiling", a.granted <= (days + 1) * A.BattleDailyCap)
				must("passive earned stays inside the daily ceiling", a.passive <= 50000 + (days + 1) * A.Passive.DailyCap * A.Passive.StoreScale)
			end
		end)
		t.check("all 400 seeds ran", seeds == 400 or t.singleSeed)
		t.check("the fuzz made real takes", takesSeen > 400 or t.singleSeed)
		t.check("the fuzz hit the floor and the limits", floorHits > 100 or t.singleSeed)
	end

	-- The combined daily ceiling under an adversarial script: grant as often and as much as possible all week.
	do
		local battle, tourney, passive = { t = 0, earned = 0 }, { t = 0, earned = 0 }, { t = 0, earned = 0 }
		local battleTotal, passiveTotal = 0, 0
		local WEEK = 7
		for second = 0, WEEK * DAY, 30 do
			passiveTotal += AuraRules.passiveGrant(passive, second, AuraRules.tickMilli("Legendary", "Legendary", "Legendary"))
			battleTotal += AuraRules.tournamentGrant(battle, tourney, second, 1)
			battleTotal += AuraRules.battleGrant(battle, second, 60)
		end
		t.check("a week of spam stays inside the battle ceiling", battleTotal <= (WEEK + 1) * A.BattleDailyCap)
		t.check("a week of spam stays inside the passive ceiling", passiveTotal / A.Passive.StoreScale <= (WEEK + 1) * A.Passive.DailyCap)
		t.check("the spam did reach the caps", battleTotal >= WEEK * A.BattleDailyCap and passiveTotal / A.Passive.StoreScale >= WEEK * A.Passive.DailyCap)
		t.check(
			"a forfeit loop (2 base aura per finished loss) cannot pass the battle cap",
			(function()
				local rec = { t = 0, earned = 0 }
				local sum = 0
				for i = 1, 5000 do
					sum += AuraRules.battleGrant(rec, i, AuraRules.battleAward("loss", 0))
				end
				return sum <= A.BattleDailyCap
			end)()
		)
	end

	-- The Rematch pedestal's second line (policy PA-2.4): the server's boolean picks the words, and the words stay inside the
	-- policy: short enough for the pedestal, no betting words, no loss text.
	do
		local live, percent = A.TakeLive, A.TakePercent
		A.TakeLive, A.TakePercent = true, 0.10
		t.equal("a rematch that could take says so", AuraRules.rematchHint(true), A.RematchTakeHint)
		t.equal("one that cannot reads (no take today)", AuraRules.rematchHint(false), "(no take today)")
		t.equal("no answer from the server shows nothing", AuraRules.rematchHint(nil), nil)
		t.equal("a forged value shows nothing", AuraRules.rematchHint("yes" :: any), nil)
		A.TakePercent = 0
		t.equal("with the kill switch the pedestal says nothing about a take", AuraRules.rematchHint(true), nil)
		t.equal("...nor that there is none", AuraRules.rematchHint(false), nil)
		A.TakeLive, A.TakePercent = live, percent
		for _, text in { A.RematchTakeHint, A.RematchNoTakeHint } do
			t.check(('"%s" is 4 words or fewer (the label with "Rematch" stays under 6)'):format(text), #text:split(" ") <= 4)
			t.check(('"%s" fits a pedestal line (24 characters at most)'):format(text), #text <= 24)
			local lower = text:lower()
			for _, word in { "bet", "wager", "stake", "gamble", "steal", "rob", "loot", "destroy", "pwned", "lose", "lost", "loss" } do
				t.check(('"%s" has no %s'):format(text, word), lower:find("%f[%a]" .. word .. "%f[%A]") == nil)
			end
		end
	end

	-- The set bonus (R-0043 P5, AC11): a share of the base after the repeat factor, in exact milli-aura, only with a complete set.
	do
		local C = Config.AuraClash
		t.equal("the bonus is a quarter of the base", C.SetBonus, 0.25)
		t.equal("a win's bonus is 2.5 aura", AuraRules.setBonusMilli(AuraRules.battleAward("win", 0), true), 2500)
		t.equal("a draw's bonus is 0.75", AuraRules.setBonusMilli(AuraRules.battleAward("draw", 0), true), 750)
		t.equal("a finished loss's bonus is 0.5", AuraRules.setBonusMilli(AuraRules.battleAward("loss", 0), true), 500)
		t.equal("after the repeat factor: a second win's base 5 gives 1.25", AuraRules.setBonusMilli(AuraRules.battleAward("win", 1), true), 1250)
		t.equal("a third battle's base is 0 and so is its bonus", AuraRules.setBonusMilli(AuraRules.battleAward("win", 2), true), 0)
		t.equal("no complete set, no bonus", AuraRules.setBonusMilli(10, false), 0)
		t.equal("a nil set is no set", AuraRules.setBonusMilli(10, nil), 0)
		t.equal("a forged truthy value is no set", AuraRules.setBonusMilli(10, "yes" :: any), 0)
		t.equal("a nonsense base pays nothing", AuraRules.setBonusMilli(0 / 0, true), 0)
		t.equal("a negative base pays nothing", AuraRules.setBonusMilli(-5, true), 0)
		t.equal("an infinite base pays nothing", AuraRules.setBonusMilli(math.huge, true), 0)
		t.check("the bonus is a whole number of milli-aura", AuraRules.setBonusMilli(3, true) % 1 == 0)
		for _, outcome in { "win", "draw", "loss" } do
			local pays = AuraRules.battleAward(outcome, 0)
			t.check(outcome .. ": the bonus never exceeds a quarter of the base", AuraRules.setBonusMilli(pays, true) <= pays * 250)
		end

		-- Exact milli on the battle record: 100 aura of room is 100,000 milli, shared by whole-aura grants and the bonus.
		local rec: any = { t = 1000, earned = 0 }
		t.equal("a bonus is granted in full while there is room", AuraRules.setBonusGrant(rec, 1000, 750), 750)
		t.equal("and held on the record in milli", rec.bonus, 750)
		t.equal("a fraction of an aura already takes a whole one out of the room", AuraRules.remaining(rec, 1000, A.BattleDailyCap), 99)
		t.equal("a base grant sees the same room", AuraRules.battleGrant(rec, 1000, 500), 99)
		t.equal("which leaves 0.25 aura, not 1", 100000 - rec.earned * 1000 - rec.bonus, 250)
		t.equal("the bonus is clipped to the exact milli left", AuraRules.setBonusGrant(rec, 1000, 500), 250)
		t.equal("and then pays nothing", AuraRules.setBonusGrant(rec, 1000, 500), 0)
		t.equal("the record is exactly full", rec.earned * 1000 + rec.bonus, 100000)
		t.equal("no base fits any more", AuraRules.battleGrant(rec, 1000, 10), 0)
		t.equal("a tournament placing sees no room either", AuraRules.tournamentGrant(rec, { t = 1000, earned = 0 }, 1000, 1), 0)
		t.equal("the window rolling clears the bonus with the record", AuraRules.setBonusGrant(rec, 1000 + DAY, 2500), 2500)
		t.equal("and the new window holds only the new bonus", rec.bonus, 2500)
		t.equal("with the earned part back to 0", rec.earned, 0)
		local bad = { t = 1000, earned = 0, bonus = 0 / 0 }
		t.equal("a damaged bonus reads as 0", AuraRules.remaining(bad, 1000, A.BattleDailyCap), A.BattleDailyCap)
		t.equal("a bonus asked for with nonsense pays nothing", AuraRules.setBonusGrant({ t = 1000, earned = 0 }, 1000, 0 / 0), 0)
		t.equal("a negative ask pays nothing", AuraRules.setBonusGrant({ t = 1000, earned = 0 }, 1000, -5), 0)
		-- There is no uncapped path: a player at the battle cap gets no bonus (P5 review Minor, economy M2).
		t.equal("at the cap the bonus pays nothing", AuraRules.setBonusGrant({ t = 1000, earned = 100, bonus = 0 }, 1000, 2500), 0)

		-- The tick gradient (PA-3.6, R-0067 option E). Pets only (R-0070): gear adds 0, so the outfit is the pet alone and the ratio is
		-- the unchanged pet terms, (0.2 + 0.7) / (0.2 + 0.4) = 1.5 exactly. Before R-0070 the gear made it 1.43 (under 1.5).
		t.check(
			"the Legendary outfit over the Common outfit is at most 1.5",
			AuraRules.tickMilli("Legendary", "Legendary", "Legendary") / AuraRules.tickMilli("Common", "Common", "Common") <= 1.5 + 1e-9
		)
	end

	-- The perk (presentation only, D1 = A): never above 5 percent, 0 while PerksLive is false, never an input to a result.
	do
		local Perk = Config.AuraClash.Perk
		local live = Perk.PerksLive
		t.equal("PerksLive ships false", live, false)
		t.equal("so the perk widens nothing", AuraRules.perfectWiden("Legendary", "Legendary", "Legendary"), 0)
		Perk.PerksLive = true
		t.equal("an all-Legendary outfit widens by the cap, 5 percent", AuraRules.perfectWiden("Legendary", "Legendary", "Legendary"), Perk.PerkCap)
		t.equal("an all-Common outfit widens nothing", AuraRules.perfectWiden("Common", "Common", "Common"), 0)
		t.equal("an empty outfit widens nothing", AuraRules.perfectWiden(nil, nil, nil), 0)
		t.check("a Rare Hat alone widens by a ninth of the cap", math.abs(AuraRules.perfectWiden("Rare", nil, nil) - Perk.PerkCap / 9) < 1e-12)
		t.check("one Legendary of three widens by a third of the cap", math.abs(AuraRules.perfectWiden(nil, "Legendary", nil) - Perk.PerkCap / 3) < 1e-12)
		t.equal("an unknown rarity counts as Common", AuraRules.perfectWiden("Mythic", "Mythic", "Mythic"), 0)
		t.equal("garbage counts as Common", AuraRules.perfectWiden(5 :: any, {} :: any, true :: any), 0)
		local top = 0
		for _, a in { "Common", "Rare", "Epic", "Legendary" } do
			for _, b in { "Common", "Rare", "Epic", "Legendary" } do
				for _, c in { "Common", "Rare", "Epic", "Legendary" } do
					top = math.max(top, AuraRules.perfectWiden(a, b, c))
				end
			end
		end
		t.check("no outfit widens past the 5 percent cap", top <= 0.05)
		local cap = Perk.PerkCap
		Perk.PerkCap = 0.9
		t.check("a changed cap still bounds it (the cap is the limit)", AuraRules.perfectWiden("Legendary", "Legendary", "Legendary") <= 0.9)
		Perk.PerkCap = cap
		Perk.PerksLive = live
		-- The widened window shows a raw 3.5 as 3.675 at most; never the rounded-up 4 (ceil(3.15) = 4 would be a slip).
		t.check(
			"the widest displayed window stays under PerfectWindow + 0.5 times 1.05",
			(Config.AuraClash.PerfectWindow + 0.5) * (1 + Perk.PerkCap) < Config.AuraClash.PerfectWindow + 1
		)
	end

	-- Aura is never an input to a battle result: nothing in the module takes a battle state, and the module requires
	-- only Config (no Rules/ or Sim/).
	do
		local source = fs.readFile("src/shared/AuraRules.luau")
		t.check("AuraRules requires only Config", select(2, source:gsub("require%(", "")) == 1)
		t.check("AuraRules never reads Instances", not source:find("Instance.new", 1, true) and not source:find("game:GetService", 1, true))
	end
end
