-- Ticket economy: simulated players earning tickets with the real payout
-- rules, caps, versus cap, welcome grant and boost. Prints a report every
-- run. The fair-first targets (docs/design.md, Economy rules) fail the run
-- when ENFORCE_FAIR_FIRST is true (set once the B1a rebalance landed).

local Economy = require("../lib/economy")

local ENFORCE_FAIR_FIRST = true
local DAYS = 7

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local PayoutRules = t.load("src/server/PayoutRules.luau")

	local basic = Config.Wheels[1]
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

	t.check("solo games never pay past their daily caps", results.arcadeGrinder.perDay[1] <= capTotal)
	t.check("the boost never lifts solo earnings past the caps", results.arcadeGrinderBoosted.perDay[1] <= capTotal)
	t.check("friends who only play each other earn less than with varied opponents", results.friendPair.perDay[1] < Economy.simulate(Config, PayoutRules, {
		minutesPerDay = Economy.PROFILES.friendPair.minutesPerDay,
		mix = Economy.PROFILES.friendPair.mix,
	}, 1).perDay[1])

	-- The welcome grant is endowed progress, not a free spin.
	t.check("the welcome grant is more than 0", Config.StartingTickets > 0)
	t.check("the welcome grant alone is less than a Basic spin", Config.StartingTickets < basic.cost)
	t.check("the grant is not counted as play earnings", results.newPlayer.grant == Config.StartingTickets and results.casual.grant == 0)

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
			label = ("a casual player earns a Basic spin at least every %d days"):format(Economy.TARGETS.casualDaysPerBasicSpin),
			ok = results.casual.perDay[2] * Economy.TARGETS.casualDaysPerBasicSpin >= basic.cost,
		},
	}
	for _, target in targets do
		if ENFORCE_FAIR_FIRST then
			t.check("fair-first: " .. target.label, target.ok)
		elseif not target.ok then
			print("    WARN fair-first target not met yet: " .. target.label)
		end
	end
end
