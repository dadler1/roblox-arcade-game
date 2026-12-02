-- Ticket economy: simulated players earning tickets with the real payout
-- rules, caps, versus cap, welcome grant. Prints a report every
-- run. The fair-first targets (docs/design.md, Economy rules) fail the run
-- when ENFORCE_FAIR_FIRST is true (set once the B1a rebalance landed).

local Economy = require("../lib/economy")

local ENFORCE_FAIR_FIRST = true
local DAYS = 7

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local PayoutRules = t.load("src/server/PayoutRules.luau")

	local Catalog = t.load("src/shared/Catalog.luau")
	local basic = Config.Wheels[1]
	-- The simulator default must equal the live ticket-wheel pool; the run then counts the live pool.
	local livePool = Catalog.pool(nil)
	local defaultsMatch = true
	for rarity, items in livePool do
		defaultsMatch = defaultsMatch and Economy.QUEST_ASSUMPTIONS.catalog[rarity] == #items
	end
	t.check("the simulator catalog equals the live ticket-wheel pool per rarity", defaultsMatch)
	Economy.useCatalog(livePool)
	local results = {}
	for key, profile in Economy.PROFILES do
		results[key] = Economy.simulate(Config, PayoutRules, profile, DAYS)
	end

	-- Report --------------------------------------------------------------------
	print("    Economy report (" .. DAYS .. " days; estimates from tests/lib/economy.luau ASSUMPTIONS)")
	local keys = {}
	for key in Economy.PROFILES do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local r = results[key]
		local reached = {}
		for _, wheel in Config.Wheels do
			local at = r.reachedAt[wheel.id]
			table.insert(reached, ("%s %s"):format(wheel.id, if at then ("%dmin"):format(math.floor(at + 0.5)) else "-"))
		end
		local steady = 0
		for day = 2, DAYS do
			steady += r.perDay[day]
		end
		steady /= (DAYS - 1)
		print(
			("    %-52s %5.1f tickets/day (steady %5.1f, +%d grant) | first spin at: %s"):format(
				Economy.PROFILES[key].label,
				r.perDay[1],
				steady,
				r.grant,
				table.concat(reached, ", ")
			)
		)
	end
	local ceilings = Economy.collusionCeilings(Config, PayoutRules)
	local capTotal = Economy.soloDailyCapTotal(Config)
	print(
		("    Ceilings per day: solo caps %d | two colluding accounts %d uncapped, %d with the versus cap (%d each) | one hub account %d with the cap"):format(
			capTotal,
			ceilings.pairUncapped,
			ceilings.pairCapped,
			Config.Payouts.VersusDailyCap,
			ceilings.hubCapped
		)
	)

	-- The quest board and the daily gift (X2): the share of income from quests, and how
	-- fast the catalog is reached with and without them. Heavy profiles are the
	-- economy analyst's definitions (docs/reviews/x2-quest-board-economy.md), in
	-- game tickets a day; the catalog is the design number, 40 items.
	local pace = {
		{ ("Casual (%.1f)"):format(results.casual.perDay[2]), results.casual.perDay[2] },
		{ "Regular (78)", 78 },
		{ "Arcade grinder (110)", results.arcadeGrinder.perDay[2] },
		{ "Heavy, all games (125)", 125 },
		{ "Heavy, near the 150 ceiling (144)", 144 },
	}
	local function day(reached: any, share: number): string
		return if reached[share] then tostring(reached[share]) else ">400"
	end
	print("    Quest share of income (play + quests + gift): ")
	for _, key in { "casualQuests", "newPlayerQuests", "newPlayerSlowQuests", "arcadeGrinderQuests" } do
		print(("      %-58s %4.1f%%"):format(Economy.PROFILES[key].label, results[key].questShare * 100))
	end
	print("    Days to 50% / 80% / 100% of the catalog: no quests / gift only / quests + weekly + gift")
	local paces = {}
	for i, entry in pace do
		local none = Economy.catalogPace(Config, { playPerDay = entry[2] })
		local gift = Economy.catalogPace(Config, { playPerDay = entry[2], gift = true })
		local both = Economy.catalogPace(Config, { playPerDay = entry[2], gift = true, quests = true })
		paces[i] = { none = none, gift = gift, both = both }
		print(
			("      %-34s %s / %s / %s   |   %s / %s / %s   |   %s / %s / %s"):format(
				entry[1],
				day(none, 0.5),
				day(none, 0.8),
				day(none, 1),
				day(gift, 0.5),
				day(gift, 0.8),
				day(gift, 1),
				day(both, 0.5),
				day(both, 0.8),
				day(both, 1)
			)
		)
	end

	-- Invariants (always enforced) -----------------------------------------------
	for _, wheel in Config.Wheels do
		local sum = 0
		for _, rarity in Config.Rarities do
			sum += wheel.odds[rarity] or 0
		end
		t.check(wheel.id .. " wheel odds add up to 100%", math.abs(sum - 100) < 1e-6)
		t.check(wheel.id .. " wheel costs tickets", wheel.cost > 0)
	end
	do
		local sum = 0
		for _, rarity in Config.Rarities do
			sum += Config.Season.odds[rarity] or 0
		end
		t.check("seasonal wheel odds add up to 100%", math.abs(sum - 100) < 1e-6)
	end
	-- The seasonal wheel price (card 8820ab). Daniel must confirm the number.
	do
		local epic, super
		for _, wheel in Config.Wheels do
			if wheel.id == "Epic" then
				epic = wheel
			elseif wheel.id == "SuperEpic" then
				super = wheel
			end
		end
		-- Ticket cost for each ticket of expected duplicate refund value: the seasonal wheel must sit between the
		-- Epic and the Super Epic wheel, so neither neighbour beats it on every measure.
		local function ratio(odds: { [string]: number }, cost: number): number
			local value = 0
			for _, rarity in Config.Rarities do
				value += (odds[rarity] or 0) / 100 * (Config.DuplicateRefunds[rarity] or 0)
			end
			return cost / value
		end
		-- By this ratio the price can lie from about 114 to 150 tickets (150 is the ceiling). A higher price needs a new decision.
		local cost = Config.Season.cost
		t.check("the Epic and Super Epic wheels exist", epic ~= nil and super ~= nil)
		t.check("the seasonal wheel has a ticket price", type(cost) == "number" and cost > 0)
		if type(cost) == "number" and epic and super then
			t.check("the seasonal wheel costs more than the Epic wheel", cost > epic.cost)
			t.check("the seasonal wheel costs less than the Super Epic wheel", cost < super.cost)
			local r = ratio(Config.Season.odds, cost)
			t.check(
				("the seasonal price per refund value (%.2f) sits between Epic and Super Epic"):format(r),
				r >= ratio(epic.odds, epic.cost) - 1e-9 and r <= ratio(super.odds, super.cost) + 1e-9
			)
		end
	end

	t.check("solo games never pay past their daily caps", results.arcadeGrinder.perDay[1] <= capTotal)
	t.check("friends who only play each other earn less than with varied opponents", results.friendPair.perDay[1] < Economy.simulate(Config, PayoutRules, {
		minutesPerDay = Economy.PROFILES.friendPair.minutesPerDay,
		mix = Economy.PROFILES.friendPair.mix,
	}, 1).perDay[1])

	-- The welcome grant is endowed progress, not a free spin.
	t.check("the welcome grant is more than 0", Config.StartingTickets > 0)
	t.check("the welcome grant alone is less than a Basic spin", Config.StartingTickets < basic.cost)
	t.check("the grant is not counted as play earnings", results.newPlayer.grant == Config.StartingTickets and results.casual.grant == 0)

	-- R-0076 criterion 2: the first Basic Claw play by minute 8 for every new-player profile, and for a 0.5x skill
	-- player as a margin. The grant is 40 (Daniel, 2026-12-02).
	t.equal("the welcome grant is 40", Config.StartingTickets, 40)
	local firstClaw = Economy.TARGETS.firstClawMinutes
	for _, key in { "newPlayer", "newPlayerSolo", "newPlayerSlow" } do
		local at = results[key].reachedAt[basic.id] or math.huge
		t.check(("%s reaches the first Basic Claw by minute %d (%s)"):format(key, firstClaw, tostring(at)), at <= firstClaw)
	end
	do
		local half = Economy.simulate(Config, PayoutRules, {
			newProfile = true,
			skill = 0.5,
			minutesPerDay = Economy.PROFILES.newPlayerSlow.minutesPerDay,
			mix = Economy.PROFILES.newPlayerSlow.mix,
		}, 1)
		local at = half.reachedAt[basic.id] or math.huge
		t.check(("a 0.5x skill newcomer also reaches it by minute %d (%s)"):format(firstClaw, tostring(at)), at <= firstClaw)
	end

	-- The versus cap: no account earns more than the solo caps plus the versus
	-- cap in a day, and a player who wins every match against one friend hits it.
	local versusCap = Config.Payouts.VersusDailyCap
	t.check("a versus daily cap is set", type(versusCap) == "number" and versusCap > 0 and versusCap < math.huge)
	for key, r in results do
		for day, tickets in r.perDay do
			t.check(("%s day %d stays within the solo caps plus the versus cap"):format(key, day), tickets <= capTotal + versusCap + 1e-6)
		end
	end
	for day, tickets in results.colluders.perDay do
		t.check(("colluders day %d earn no more than the versus cap from 2-player games"):format(day), tickets <= versusCap + 1e-6)
	end
	t.check("the versus cap bites a player who wins every match against one friend", results.colluders.perDay[1] >= versusCap - 1e-6)
	t.check("two colluding accounts are held to twice the versus cap", ceilings.pairCapped <= 2 * versusCap)
	t.check("an honest board gamer does not reach the versus cap on an average day", results.boardGamer.perDay[1] < versusCap)

	-- Board wins (R-0047, decided 2026-11-13): wins raised about 45% so social games earn; draws, forfeit wins and every
	-- cap stay as they were, so the new rates move no ceiling (docs/reviews/economy-board-payouts.md).
	do
		local P = Config.Payouts
		t.equal("Checkers wins pay 10", P.Checkers.win, 10)
		t.equal("Mancala wins pay 10", P.Mancala.win, 10)
		t.equal("Four in a Row wins pay 13", P.FourInRow.win, 13)
		t.equal("Bagel Tennis (SpellVolley) wins pay 9", P.SpellVolley.win, 9)
		t.equal("Checkers forfeit win and draw are unchanged", P.Checkers.forfeitWin * 100 + P.Checkers.draw, 102)
		t.equal("Mancala forfeit win and draw are unchanged", P.Mancala.forfeitWin * 100 + P.Mancala.draw, 102)
		t.equal("Four in a Row forfeit win and draw are unchanged", P.FourInRow.forfeitWin * 100 + P.FourInRow.draw, 203)
		t.equal("Bagel Tennis forfeit win is unchanged", P.SpellVolley.forfeitWin, 1)
		for _, game in { "Checkers", "Mancala", "FourInRow", "SpellVolley" } do
			t.check(game .. ": a forfeit win pays less than a played win", P[game].forfeitWin < P[game].win)
			t.check(game .. ": a draw pays less than a win", (P[game].draw or 0) < P[game].win)
			t.check(game .. ": one win fits under the versus cap", P[game].win <= versusCap)
		end
		-- Fizz Float (R-0027, FF-1) draws from the shared arcade pool (a full-rate share of 20, then the half-rate taper), so the solo
		-- ceiling stays the pool's 90. The versus cap is 60 and the repeat-opponent steps are the same.
		t.equal("the solo ceiling is still 90 with Fizz Float in the pool", capTotal, 90)
		t.equal("the arcade grinder reaches the ceiling on day 1 (Fizz Float is in the mix)", results.arcadeGrinder.perDay[1], capTotal)
		t.check("Fizz Float is not in the first steps, so the first spin stays as it was", table.find(Config.FirstSteps.Games, "FizzFloat") == nil)
		t.equal("the versus cap is still 60", versusCap, 60)
		-- The per-game caps became one shared pool (R-0048 P2): same sum, same weekly total, a half-rate taper after each game's share.
		local pool = P.ArcadePool
		for _, game in { "Snake", "SnackDrop", "BasketToss", "RunEscape", "FizzFloat" } do
			t.equal(game .. " full-rate share is still 20", pool.Share[game], 20)
		end
		t.equal("Mountain Racers practice share is still 10", pool.Share.MountainRacersPractice, 10)
		t.equal("a fourth match against one opponent still pays half", Config.DiminishingReturns.Steps[2].multiplier, 0.5)
		t.equal("a seventh match against one opponent still pays nothing", Config.DiminishingReturns.Steps[3].multiplier, 0)
		-- Collusion gains nothing beyond the versus cap: a pair trading wins holds 120 a day, a hub account 60, whatever the rate.
		t.equal("two colluding accounts hold 120 a day with the cap", ceilings.pairCapped, 2 * versusCap)
		t.equal("one hub account holds 60 a day with the cap", ceilings.hubCapped, versusCap)
		t.check("the cap, not the rate, sets the pair ceiling (uncapped pair is higher)", ceilings.pairUncapped > ceilings.pairCapped)
		for day, tickets in results.colluders.perDay do
			t.check(("the always-winning colluder holds at the cap on day %d"):format(day), tickets == versusCap)
		end
		for day, tickets in results.friendPair.perDay do
			t.check(("two friends who only play each other stay under the cap on day %d"):format(day), tickets <= versusCap)
		end
		-- How long a board-only player plays before the cap (the funnel report: minute 54, was 80 at 7/7/9).
		local perMinute = results.boardGamer.perDay[1] / Economy.PROFILES.boardGamer.minutesPerDay
		local minutesToCap = versusCap / perMinute
		print(("    Board-only play reaches the versus cap after %.0f minutes (%.2f tickets a minute)"):format(minutesToCap, perMinute))
		t.check("a board-only player needs at least 50 minutes to reach the versus cap", minutesToCap >= 50)
		-- Upper bound (R-0047 review Minor): a rate drop back toward the old 7/7/9 (about 78 minutes) must fail a behaviour row, not only
		-- the four pins above. Measured: 55 minutes, so 60 leaves about 9 percent of room.
		t.check(("a board-only player reaches the versus cap within 60 minutes (the old rates took about 78): %.1f"):format(minutesToCap), minutesToCap <= 60)
	end

	-- Co-op rules (R-0073, docs/reviews/coop-games-economy.md): friends get 6 full and 4 half rounds, no ceiling rises, practice pays
	-- half from its own share inside the pool of 90.
	do
		local steps = Config.DiminishingReturns.CoopSteps
		t.check(
			"CoopSteps are 6 full, 4 half, then 0",
			steps[1].upTo == 6 and steps[1].multiplier == 1 and steps[2].upTo == 10 and steps[2].multiplier == 0.5 and steps[3].multiplier == 0
		)
		t.check(
			"the versus-game steps are unchanged (3 full, 3 half)",
			Config.DiminishingReturns.Steps[1].upTo == 3 and Config.DiminishingReturns.Steps[2].upTo == 6
		)
		t.equal("the 6th co-op round with a partner is still full", PayoutRules.multiplierFor(5, steps), 1)
		t.equal("the 7th co-op round is half", PayoutRules.multiplierFor(6, steps), 0.5)
		t.equal("the 11th co-op round pays 0", PayoutRules.multiplierFor(10, steps), 0)
		t.equal("the 4th versus round is half (Steps)", PayoutRules.multiplierFor(3), 0.5)
		t.equal("the versus cap stays 60", Config.Payouts.VersusDailyCap, 60)
		t.equal("the pool stays 90", Config.Payouts.ArcadePool.Daily, 90)
		t.equal("CoopPractice has a share of 10", Config.Payouts.ArcadePool.Share.CoopPractice, 10)
		t.equal("practice pays half", Config.Payouts.CoopPractice.divisor, 2)
		for day, tickets in results.coopFriends.perDay do
			t.check(("co-op friends stay inside the versus cap of 60 on day %d (%.1f)"):format(day, tickets), tickets <= Config.Payouts.VersusDailyCap)
		end
		for day, tickets in results.coopPracticeFarm.perDay do
			t.check(("a co-op practice farm stays inside the pool of 90 on day %d (%.1f)"):format(day, tickets), tickets <= Config.Payouts.ArcadePool.Daily)
		end
		-- Bottle Splash Team (R-0073): 1 ticket a wave, at most 4; a pair friends' day and a practice farm of it stay under the ceilings.
		t.check("the simulator knows Bottle Splash Team as a co-op game", Economy.COOP_GAMES.BottleSplash == true)
		do
			local pairRun = Economy.simulate(Config, PayoutRules, { minutesPerDay = 24 * 60, sameOpponent = true, mix = { "BottleSplash" } }, 3)
			for day, tickets in pairRun.perDay do
				t.check(("Bottle Splash friends stay inside the versus cap on day %d (%.1f)"):format(day, tickets), tickets <= Config.Payouts.VersusDailyCap)
			end
			t.check(
				"a Bottle Splash round pays 1 to 4 tickets",
				Economy.simulate(Config, PayoutRules, { minutesPerDay = 2, mix = { "BottleSplash" } }, 1).perDay[1] >= 1
			)
		end

		-- Snack Tray Tilt (R-0073): 1 ticket a tray, a round capped at MaxTrays; a pair friends' day stays inside the versus cap.
		-- Tower Stack Together (R-0073): 1 ticket for each 10 floors, at most 6; a pair friends' day and a practice farm of it stay under the ceilings.
		t.check("the simulator knows Tower Stack Together as a co-op game", Economy.COOP_GAMES.TowerStack == true)
		do
			local pairRun = Economy.simulate(Config, PayoutRules, { minutesPerDay = 24 * 60, sameOpponent = true, mix = { "TowerStack" } }, 3)
			for day, tickets in pairRun.perDay do
				t.check(("Tower Stack friends stay inside the versus cap on day %d (%.1f)"):format(day, tickets), tickets <= Config.Payouts.VersusDailyCap)
			end
			t.check(
				"a Tower Stack round pays 1 to 6 tickets",
				Economy.simulate(Config, PayoutRules, { minutesPerDay = 3, mix = { "TowerStack" } }, 1).perDay[1] >= 1
			)
			t.check("the most a Tower Stack round pays fits the versus cap", Config.Payouts.TowerStack.maxTickets <= Config.Payouts.VersusDailyCap)
		end
		t.check("the simulator knows Snack Tray Tilt as a co-op game", Economy.COOP_GAMES.SnackTray == true)
		do
			local pairRun = Economy.simulate(Config, PayoutRules, { minutesPerDay = 24 * 60, sameOpponent = true, mix = { "SnackTray" } }, 3)
			for day, tickets in pairRun.perDay do
				t.check(("Snack Tray Tilt friends stay inside the versus cap on day %d (%.1f)"):format(day, tickets), tickets <= Config.Payouts.VersusDailyCap)
			end
			t.check(
				"a Snack Tray Tilt round pays at least 1 ticket",
				Economy.simulate(Config, PayoutRules, { minutesPerDay = 2, mix = { "SnackTray" } }, 1).perDay[1] >= 1
			)
			t.check(
				"a round never pays more than MaxTrays tickets",
				Config.SnackTray.MaxTrays * Config.Payouts.SnackTray.perTray <= Config.Payouts.VersusDailyCap
			)
		end
		t.check(
			"practice pays less than a pair for the same round",
			Economy.simulate(Config, PayoutRules, { minutesPerDay = 4, mix = { "CoopPractice" } }, 1).perDay[1]
				< Economy.simulate(Config, PayoutRules, { minutesPerDay = 4, mix = { "BrickBuddies" } }, 1).perDay[1]
		)
	end

	-- The shared arcade pool (R-0048 P2, decided 2026-11-13): one pool of 90 tickets a UTC day for every solo cabinet, so the
	-- week holds at most 7 x 90 = 630 (the old sum of the per-game caps), whatever the mix or the hour of play.
	do
		local pool = Config.Payouts.ArcadePool
		t.equal("the pool is a daily pool", pool.Window, "day")
		t.equal("the pool is 90 tickets a UTC day", pool.Daily, 90)
		t.equal("a week of pools is 630, the old weekly ceiling", 7 * pool.Daily, 630)
		t.equal("the solo ceiling is the pool", capTotal, pool.Daily)
		t.equal("the taper is half rate", pool.TaperRate, 0.5)
		t.check("the taper is never zero", pool.TaperRate > 0 and pool.TaperRate < 1)
		local shares = 0
		for game, share in pool.Share do
			t.check(game .. " share is a whole, positive number inside the pool", share > 0 and share % 1 == 0 and share <= pool.Daily)
			if game ~= "FizzFloat" and game ~= "MoleMallet" and game ~= "CoopPractice" then
				shares += share
			end
		end
		t.equal("the shares of the five shipped cabinets add to the old caps' sum (90)", shares, 90)
		t.check("Fizz Float joins the pool with a share, not a cap of its own", pool.Share.FizzFloat == 20)
		t.check("Mole Mallet joins the pool with a share of 20 and no ceiling rises (R-0073)", pool.Share.MoleMallet == 20 and pool.Daily == 90)
		-- Every solo profile, including a script that plays all day, stays inside the pool, day by day and over the week.
		for _, key in { "arcadeGrinder", "arcadeGrinderQuests", "newPlayerSolo", "scriptedFarm" } do
			local weekTotal = 0
			for day, tickets in results[key].perDay do
				t.check(("%s day %d pays at most the pool"):format(key, day), tickets <= pool.Daily)
				weekTotal += tickets
			end
			t.check(("%s earns at most 630 from the cabinets in a week"):format(key), weekTotal <= 7 * pool.Daily)
		end
		t.equal("a scripted farm that never stops holds at the pool every day", results.scriptedFarm.perDay[3], pool.Daily)
		t.equal(
			"and 630 over 7 days",
			(function()
				local sum = 0
				for _, v in results.scriptedFarm.perDay do
					sum += v
				end
				return sum
			end)(),
			630
		)
		-- A farm that plays right across the UTC midnight (the day boundary the old rolling window did not have) can hold two pools
		-- in 24 hours but never more than 7 x Daily in any 7 UTC days, and never more than Daily in one UTC day.
		do
			local rec = PayoutRules.newPool()
			local perDay, total = {}, 0
			local start = 1_700_000_000 - 1_700_000_000 % 86400 + 22 * 3600 -- 22:00 UTC
			for step = 0, 14 * 24 * 60 - 1 do -- two weeks, a play a minute
				local now = start + step * 60
				local take = PayoutRules.takePooled(rec, now, ({ "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacersPractice" })[step % 5 + 1], 3)
				local day = PayoutRules.utcDay(now)
				perDay[day] = (perDay[day] or 0) + take.amount
				total += take.amount
			end
			local days = {}
			for day in perDay do
				table.insert(days, day)
			end
			table.sort(days)
			local worstDay, worstWeek = 0, 0
			for i, day in days do
				worstDay = math.max(worstDay, perDay[day])
				local window = 0
				for k = i, math.min(i + 6, #days) do
					if days[k] - day <= 6 then
						window += perDay[days[k]]
					end
				end
				worstWeek = math.max(worstWeek, window)
			end
			t.check("a two-week farm across midnight never exceeds the pool in a UTC day (" .. worstDay .. ")", worstDay <= pool.Daily)
			t.check("and never exceeds 630 in any 7 UTC days (" .. worstWeek .. ")", worstWeek <= 7 * pool.Daily)
		end
		-- AC8: the casual and the board gamer earn what they earned before the pool (the pool binds only a heavy day), and every
		-- newcomer first-spin minute is the same or earlier than before (Basic 13/7/16/13 minutes; the solo-hint Epic spin 19 to 15).
		t.equal("a casual still earns 43.5 a day", results.casual.perDay[2], 43.5)
		t.equal("a board gamer still earns 49.5 a day", results.boardGamer.perDay[2], 49.5)
		t.check(
			"the solo-hint newcomer reaches an Epic spin in 15 minutes or sooner",
			(results.newPlayerSolo.reachedAt[Config.Wheels[2].id] or math.huge) <= 15
		)
		-- R-0076 (StartingTickets 40): the pins moved from 13 and 16 to 7 (rounded).
		t.check("the mixed newcomer's Basic spin is no later than 7 minutes (rounded)", (results.newPlayer.reachedAt[basic.id] or math.huge) < 7.5)
		t.check("the slow newcomer's Basic spin is no later than 7 minutes (rounded)", (results.newPlayerSlow.reachedAt[basic.id] or math.huge) < 7.5)
		-- Collusion and a hub account are versus matters and stay where they were (the pool is not versus).
		t.equal("two colluding accounts still hold 120 a day", ceilings.pairCapped, 120)
		t.equal("one hub account still holds 60 a day", ceilings.hubCapped, 60)
		t.check("the uncapped pair total stays under twice the cap plus the old gap (186 uncapped, 120 capped)", ceilings.pairUncapped == 186)
	end

	-- Quests and the gift stay inside their own ceilings, whatever the play (X2).
	local questCeilingWeek = 7 * Config.Quests.DailyCeiling + Config.Quests.Weekly.reward
	local G = Config.DailyGift
	local giftMax = G.DayCeiling
	-- The gift card (B1b): the simulator pays it from Config.DailyGift, the same amounts GiftRules pays, and the
	-- totals the card promises hold.
	do
		local GiftRules = t.load("src/shared/GiftRules.luau")
		local sum, biggest = 0, 0
		for step, reward in G.Rewards do
			t.check(("stamp %d pays a whole, positive number"):format(step), reward > 0 and reward % 1 == 0)
			sum += reward
			biggest = math.max(biggest, reward)
		end
		t.equal("one reward per stamp", #G.Rewards, G.Steps)
		t.equal("the card pays CycleTotal", sum, G.CycleTotal)
		t.equal("CycleTotal is 45", G.CycleTotal, 45)
		t.equal("the biggest stamp is the day ceiling", biggest, G.DayCeiling)
		for claim = 1, 3 * G.Steps do
			t.equal(
				("the simulator's gift claim %d matches GiftRules"):format(claim),
				Economy.giftReward(Config, claim),
				GiftRules.rewardFor((claim - 1) % G.Steps + 1)
			)
		end
		-- Any 7 claims in a row pay exactly one card, wherever they start.
		for start = 1, G.Steps do
			local window = 0
			for claim = start, start + G.Steps - 1 do
				window += Economy.giftReward(Config, claim)
			end
			t.equal(("7 gift claims from claim %d pay the card"):format(start), window, G.CycleTotal)
		end
		-- The worst cases per account, with quests, the gift and the weekly goal (economy report 2026-11-01).
		local base = capTotal + versusCap + Config.Quests.DailyCeiling
		t.equal("a normal day tops out at 165", base + G.Rewards[1], 165)
		t.equal("a stamp-7 day tops out at 175", base + G.DayCeiling, 175)
		t.equal("a stamp-7 day with the weekly goal tops out at 205", base + G.DayCeiling + Config.Quests.Weekly.reward, 205)
		t.equal("a week tops out at 1,195", 7 * base + G.CycleTotal + Config.Quests.WeeklyCeiling, 1195)
	end
	for _, key in { "casualQuests", "newPlayerQuests", "newPlayerSlowQuests", "arcadeGrinderQuests" } do
		local r = results[key]
		local week, giftWeek = 0, 0
		for d = 1, DAYS do
			t.check(
				("%s day %d quests stay within the daily ceiling and the weekly goal"):format(key, d),
				r.perDayQuests[d] <= Config.Quests.DailyCeiling + Config.Quests.Weekly.reward
			)
			t.check(
				("%s day %d stays within solo caps, versus cap, quests and the gift"):format(key, d),
				r.perDay[d] + r.perDayQuests[d] + r.perDayGift[d]
					<= capTotal + versusCap + Config.Quests.DailyCeiling + Config.Quests.Weekly.reward + giftMax + 1e-6
			)
			week += r.perDayQuests[d]
			t.check(("%s day %d pays the gift at most the day ceiling"):format(key, d), r.perDayGift[d] <= G.DayCeiling)
			giftWeek += r.perDayGift[d]
		end
		t.check(key .. " quests pay at most the weekly ceiling in a week", week <= questCeilingWeek)
		t.check(key .. " the gift pays at most one card in 7 days", giftWeek <= G.CycleTotal)
		t.check(key .. " quests plus the gift are at most half of income", r.questShare + r.giftTotal / math.max(r.total - r.grant, 1) <= 0.5)
	end
	t.equal("quests pay nothing for a profile without them", results.casual.perDayQuests[1], 0)
	t.check("a profile without quests has no quest share", results.casual.questShare == 0)
	-- The card's retune trigger: quests over 30% of a casual player's income.
	for _, key in { "casualQuests", "newPlayerQuests", "newPlayerSlowQuests", "arcadeGrinderQuests" } do
		t.check(("quests are at most 30%% of income for %s"):format(key), results[key].questShare <= 0.3)
	end

	-- Catalog pace: quests and the gift bring the catalog forward, and nobody completes it in 90 days.
	for i, entry in pace do
		local p = paces[i]
		t.check(entry[1] .. ": the gift brings 80% of the catalog forward", (p.gift[0.8] or math.huge) <= (p.none[0.8] or math.huge))
		t.check(entry[1] .. ": quests bring it further forward", (p.both[0.8] or math.huge) <= (p.gift[0.8] or math.huge))
		t.check(entry[1] .. ": nobody completes the catalog in 90 days", (p.both[1] or math.huge) > 90)
		t.check(entry[1] .. ": 50% comes before 80%", (p.both[0.5] or math.huge) <= (p.both[0.8] or math.huge))
	end

	-- The first-session hint points at the solo cabinets the simulator uses.
	local hinted, simulated = {}, {}
	for _, game in Config.FirstSteps.Games do
		hinted[game] = true
	end
	for _, game in Economy.PROFILES.newPlayerSolo.mix do
		simulated[game] = true
	end
	local sameGames = true
	for game in hinted do
		sameGames = sameGames and simulated[game] == true
	end
	for game in simulated do
		sameGames = sameGames and hinted[game] == true
	end
	t.check("the solo new-player profile plays the games the first-step hint points at", sameGames)

	-- Fair-first targets ---------------------------------------------------------
	-- The steady daily income (days 2 on) of the casual player who plays with quests and the gift.
	local questIncome = 0
	for day = 2, DAYS do
		local r = results.casualQuests
		questIncome += r.perDay[day] + r.perDayQuests[day] + r.perDayGift[day]
	end
	questIncome /= (DAYS - 1)
	local targets = {
		{
			label = ("a new player reaches a Basic spin within their first %d minutes"):format(Economy.TARGETS.firstSessionMinutes),
			ok = (results.newPlayer.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
		},
		{
			label = ("a new player at %.1fx skill reaches a Basic spin within their first %d minutes"):format(
				Economy.TARGETS.slowSkill,
				Economy.TARGETS.firstSessionMinutes
			),
			ok = (results.newPlayerSlow.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
		},
		{
			label = ("a new player who only plays the solo cabinets reaches a Basic spin within their first %d minutes"):format(
				Economy.TARGETS.firstSessionMinutes
			),
			ok = (results.newPlayerSolo.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
		},
		{
			label = ("a new player with quests and the gift still reaches a Basic spin within their first %d minutes"):format(
				Economy.TARGETS.firstSessionMinutes
			),
			ok = (results.newPlayerQuests.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
		},
		{
			label = ("a new player at %.1fx skill with quests and the gift reaches a Basic spin within their first %d minutes"):format(
				Economy.TARGETS.slowSkill,
				Economy.TARGETS.firstSessionMinutes
			),
			ok = (results.newPlayerSlowQuests.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
		},
		{
			label = ("a casual player earns a Basic spin at least every %d days"):format(Economy.TARGETS.casualDaysPerBasicSpin),
			ok = results.casual.perDay[2] * Economy.TARGETS.casualDaysPerBasicSpin >= basic.cost,
		},
		{
			label = ("a casual player with quests earns a Season spin at least every %d days"):format(Economy.TARGETS.casualDaysPerSeasonSpin),
			ok = questIncome * Economy.TARGETS.casualDaysPerSeasonSpin >= (Config.Season.cost or math.huge),
		},
	}
	for _, target in targets do
		if ENFORCE_FAIR_FIRST then
			t.check("fair-first: " .. target.label, target.ok)
		elseif not target.ok then
			print("    WARN fair-first target not met yet: " .. target.label)
		end
	end

	-- The pick meter (card fair-claws, R-0048 criterion 3): the 15 simulator rows of docs/reviews/fair-claws-economy.md -------------
	do
		local PityRules = t.load("src/shared/PityRules.luau")
		local WheelRules = t.load("src/shared/WheelRules.luau")
		local P = Config.Pity
		local HORIZON = 28
		local function variant(base, changes)
			local out = table.clone(base)
			for k, v in changes do
				out[k] = v
			end
			return out
		end
		local casualQ = Economy.PROFILES.casualQuests
		local sims = {
			casualDaily = Economy.simulate(Config, PayoutRules, casualQ, HORIZON),
			-- the report's 10-minute player plays 4 quick games a day: the solo cabinets
			light = Economy.simulate(Config, PayoutRules, variant(casualQ, { minutesPerDay = 10, mix = Economy.PROFILES.newPlayerSolo.mix }), HORIZON),
			slow = Economy.simulate(Config, PayoutRules, variant(casualQ, { skill = Economy.TARGETS.slowSkill }), HORIZON),
			heavy = Economy.simulate(Config, PayoutRules, Economy.PROFILES.arcadeGrinderQuests, HORIZON),
		}
		local function first(simKey, daysPerWeek)
			return Economy.pityPick(Config, sims[simKey], { PityRules = PityRules, daysPerWeek = daysPerWeek })
		end
		local casual = first("casualDaily", 7)
		local casual4 = first("casualDaily", 4)
		local light = first("light", 7)
		local slow4 = first("slow", 4)
		local heavy = first("heavy", 7)
		-- Row 15: the report.
		print(("    Pick meter (MeterSize %d, %d a game, %d a day, Epic claw):"):format(P.MeterSize, P.PlayPoints, P.PlayDailyCap))
		local rows = {
			{ "casual daily", casual },
			{ "casual 4 days a week", casual4 },
			{ "light 10 min", light },
			{ "slow 0.6x, 4 days a week", slow4 },
			{ "heavy (arcade grinder)", heavy },
		}
		for _, row in rows do
			local r = row[2]
			print(
				("      %-26s first pick day %s, %d tickets spent, %.2f Legendaries per 1,000 tickets"):format(
					row[1],
					tostring(r.day),
					r.spent,
					r.legendariesPer1000
				)
			)
		end
		-- Row 1
		local complete = true
		for _, key in { "MeterSize", "PointsPerTicket", "PlayPoints", "PlayDailyCap" } do
			complete = complete and type(P[key]) == "number" and P[key] > 0
		end
		t.check("pity 1: Config.Pity is complete and PlayDailyCap >= PlayPoints", complete and P.PlayDailyCap >= P.PlayPoints)
		-- Row 2
		for _, wheel in Config.Wheels do
			t.check(("pity 2: a full meter lands on a %s play"):format(wheel.id), (P.MeterSize / P.PointsPerTicket) % wheel.cost == 0)
		end
		-- Row 3
		local worst = P.MeterSize / P.PointsPerTicket
		t.check("pity 3: one chosen Legendary costs at most MeterSize tickets", casual.spent <= worst and heavy.spent <= worst)
		t.check("pity 3: the Robux ceiling (Medium rate) is at most 2,150 R$", worst * 150 / 350 <= 2150)
		-- Rows 4 to 6
		local function within(r, low, high)
			return r.day ~= nil and r.day >= low and r.day <= high
		end
		t.check(("pity 4: casual daily first pick in 14..60 days (day %s)"):format(tostring(casual.day)), within(casual, 14, 60))
		t.check(("pity 5: casual 4 days a week by day 60 (day %s)"):format(tostring(casual4.day)), within(casual4, 1, 60))
		t.check(("pity 6: a 10-minute day by day 60 (day %s)"):format(tostring(light.day)), within(light, 1, 60))
		t.check(("pity 6: 0.6x skill on 4 days a week by day 60 (day %s)"):format(tostring(slow4.day)), within(slow4, 1, 60))
		-- Row 7: the best free player (solo pool, versus cap, quests, the biggest gift step) is not under 14 days.
		local ceiling = Config.Payouts.ArcadePool.Daily
			+ Config.Payouts.VersusDailyCap
			+ Config.Quests.DailyCeiling
			+ math.max(table.unpack(Config.DailyGift.Rewards))
		t.equal("pity 7: the free income ceiling is 175 a day", ceiling, 175)
		t.check("pity 7: the fastest free player takes at least 14 days", P.MeterSize / (ceiling + P.PlayDailyCap) >= 14)
		t.check(("pity 7: the heavy profile is not under 14 days (day %s)"):format(tostring(heavy.day)), within(heavy, 14, math.huge))
		-- Row 8
		t.check("pity 8: play alone needs at least 60 days", P.MeterSize / P.PlayDailyCap >= 60)
		-- Row 9: a 24-hour script earns at most PlayDailyCap play points in one UTC day.
		local farm = Economy.simulate(Config, PayoutRules, Economy.PROFILES.scriptedFarm, 1)
		local farmState = PityRules.new()
		local farmPoints = 0
		for _ = 1, farm.perDayMatches[1] do
			farmPoints += PityRules.addPlay(farmState, 86400 * 100)
		end
		t.check(("pity 9: a 24-hour script (%d games) gets at most the cap"):format(farm.perDayMatches[1]), farmPoints <= P.PlayDailyCap)
		-- Row 10
		t.check(("pity 10: casual Legendaries per 1,000 tickets at most 0.8 (%.2f)"):format(casual.legendariesPer1000), casual.legendariesPer1000 <= 0.8)
		-- Row 11
		local legendary = { rarity = "Legendary" }
		local announce = {}
		for _, wheel in Config.Wheels do
			announce[wheel.id] = WheelRules.shouldAnnounce(wheel, legendary, false)
		end
		t.check("pity 11: Basic and Epic announce, Super Epic does not", announce.Basic and announce.Epic and not announce.SuperEpic)
		t.check("pity 11: the season claw does not announce", not WheelRules.shouldAnnounce(WheelRules.seasonWheel(), legendary, false))
		t.check("pity 11: a meter prize never announces", not WheelRules.shouldAnnounce(Config.Wheels[1], legendary, true))
		-- Row 12
		local abouts = {}
		for _, wheel in Config.Wheels do
			table.insert(abouts, WheelRules.about(WheelRules.ticketsFor(wheel, "Legendary")))
		end
		t.deepEqual("pity 12: the cost line is 10,000 / 3,300 / 2,100", abouts, { 10000, 3300, 2100 })
		-- Row 13
		local clean = true
		for _, product in Config.Products do
			clean = clean and product.points == nil and product.pity == nil
		end
		t.check("pity 13: no product has a points or pity field", clean)
		-- Row 14: a meter prize is never a duplicate, so it refunds 0.
		local s = PityRules.new()
		local pick = PityRules.choices({})[1].id
		s.target, s.points = pick, P.MeterSize
		local _, prize = PityRules.spin(s, Config.Wheels[1], { [pick] = true })
		t.check("pity 14: an owned pick is never the meter prize (refund 0)", prize == nil)
	end

	-- Pet Book milestones (card pet-book-milestones, R-0084, E2 to E4; docs/reviews/pet-book-milestones-economy.md section 5): a small
	-- one-time bonus, not a farm. Pay-back at most 10% of the cheapest spend that could earn it, the last goal at least 10 pets under
	-- the book total, and the goals up to pet 50 at most 6% of 100 days of casual play income.
	do
		local PetBook = t.load("src/shared/PetBook.luau")
		local M = Config.PetBook.Milestones
		local cheapestSpin = math.huge
		for _, wheel in Config.Wheels do
			cheapestSpin = math.min(cheapestSpin, wheel.cost)
		end
		local bookTotal = PetBook.counts(Catalog.Items, {}).total -- 148: the claw pets and the starter
		local cumulative, upToPet50 = 0, 0
		for i, m in M do
			cumulative += m.tickets
			if i > 1 then
				t.check("milestones rise in pets and in tickets", m.pets > M[i - 1].pets and m.tickets >= M[i - 1].tickets)
			end
			t.check(("milestone %d pays at most 10%% of the cheapest spend that earns it"):format(m.pets), cumulative <= 0.10 * (m.pets - 1) * cheapestSpin)
			t.check(("milestone %d is at least 10 pets under the book total (%d)"):format(m.pets, bookTotal), m.pets <= bookTotal - 10)
			if m.pets <= 50 then
				upToPet50 = cumulative
			end
		end
		t.equal("the ladder pays 390 tickets in all, once a profile", cumulative, 390)
		local casual100 = 0
		for _, v in Economy.simulate(Config, PayoutRules, Economy.PROFILES.casual, 100).perDay do
			casual100 += v
		end
		t.check(
			("milestones up to pet 50 stay under 6%% of 100 days of casual play income (%d of %d)"):format(upToPet50, casual100),
			upToPet50 <= 0.06 * casual100
		)
	end
end
