-- Ticket economy: simulated players earning tickets with the real payout
-- rules, caps and boost. Prints a report every run. The fair-first targets
-- (docs/design.md, "Economy rules") are reported as warnings until the
-- rebalance lands; then set ENFORCE_FAIR_FIRST to true so they must pass.

local Economy = require("../lib/economy")

local ENFORCE_FAIR_FIRST = false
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
		print(("    %-46s %5.1f tickets/day | first spin at: %s"):format(Economy.PROFILES[key].label, r.perDay[1], table.concat(reached, ", ")))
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

	local capTotal = Economy.soloDailyCapTotal(Config)
	t.check("solo games never pay past their daily caps", results.arcadeGrinder.perDay[1] <= capTotal)
	t.check("the boost never lifts solo earnings past the caps", results.arcadeGrinderBoosted.perDay[1] <= capTotal)
	t.check("friends who only play each other earn less than with varied opponents", results.friendPair.perDay[1] < Economy.simulate(Config, PayoutRules, {
		minutesPerDay = Economy.PROFILES.friendPair.minutesPerDay,
		mix = Economy.PROFILES.friendPair.mix,
	}, 1).perDay[1])

	-- Fair-first targets ---------------------------------------------------------
	local targets = {
		{
			label = ("a new player reaches a Basic spin within their first %d minutes"):format(Economy.TARGETS.firstSessionMinutes),
			ok = (results.newPlayer.reachedAt[basic.id] or math.huge) <= Economy.TARGETS.firstSessionMinutes,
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
