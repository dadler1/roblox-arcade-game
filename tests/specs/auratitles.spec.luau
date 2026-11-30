-- Aura titles (card aura-battles P1; ladder lowered by R-0067 while battles are off): ten ascending rungs from Aura Farmer at 200 to
-- Aura God at 40,000, no rung closer than 200 to the next, lookup edges, and a best aura that never falls keeps its title.

local fs = require("@lune/fs")

return function(t)
	local AuraTitles = t.load("src/shared/AuraTitles.luau")
	local Config = t.load("src/shared/Config.luau")
	local A = Config.Aura
	local rungs = AuraTitles.Rungs

	-- For the fuzz loop: record only a failure.
	local function must(label, condition)
		if not condition then
			t.check(label, false)
		end
	end

	-- The table.
	do
		t.equal("ten rungs", #rungs, 10)
		t.equal("the first rung is 200", rungs[1].at, 200)
		t.equal("the first rung is Aura Farmer", rungs[1].name, "Aura Farmer")
		t.equal("the top rung is 40,000", rungs[10].at, 40000)
		t.equal("the top rung is Aura God", rungs[10].name, "Aura God")
		t.equal("the fallback for the top", AuraTitles.TopFallback, "Aura Legend")
		t.equal("Aura Legend is the eighth rung", rungs[8].name, "Aura Legend")
		local smallestGap = math.huge
		local seen = {}
		for i, rung in rungs do
			t.equal("rung " .. i .. " knows its index", rung.index, i)
			t.check("rung " .. i .. " has a name", type(rung.name) == "string" and #rung.name > 0)
			t.check("rung " .. i .. " name is unique", not seen[rung.name])
			seen[rung.name] = true
			t.check("rung " .. i .. " is a whole number", rung.at == math.floor(rung.at))
			t.check("rung " .. i .. " says aura", rung.name:lower():find("aura", 1, true) ~= nil)
			t.check("rung " .. i .. " has no banned words", not rung.name:lower():find("mog", 1, true))
			t.equal("rung " .. i .. " reads Config", rung.at, A.Titles[i])
			if i > 1 then
				t.check("rung " .. i .. " is above the one before", rung.at > rungs[i - 1].at)
				smallestGap = math.min(smallestGap, rung.at - rungs[i - 1].at)
			end
		end
		t.check("the smallest gap is at least 200", smallestGap >= 200)
		-- No rung is skipped by one battle (at most 60) or by one day at the ceiling (200: a day moves at most one rung on).
		t.check("a rung is farther than one battle", smallestGap > A.WinBase + A.TakeMax)
		t.check("a rung is no nearer than a day at the ceiling", smallestGap >= A.BattleDailyCap + A.Passive.DailyCap)
	end

	-- Lookup edges.
	do
		t.equal("nothing below the first rung", AuraTitles.forBest(0), nil)
		t.equal("199 has no title", AuraTitles.forBest(199), nil)
		t.equal("200 is Aura Farmer", AuraTitles.forBest(200).name, "Aura Farmer")
		t.equal("399 is still Aura Farmer", AuraTitles.forBest(399).name, "Aura Farmer")
		t.equal("400 is Aura Spark", AuraTitles.forBest(400).name, "Aura Spark")
		for i, rung in rungs do
			t.equal("exactly rung " .. i, AuraTitles.forBest(rung.at).index, i)
			t.equal("one under rung " .. i, AuraTitles.forBest(rung.at - 1) and AuraTitles.forBest(rung.at - 1).index or 0, i - 1)
		end
		t.equal("39,999 is Aura Royal", AuraTitles.forBest(39999).name, "Aura Royal")
		t.equal("40,000 is Aura God", AuraTitles.forBest(40000).name, "Aura God")
		t.equal("a billion is still Aura God", AuraTitles.forBest(1000000000).name, "Aura God")
		t.equal("a negative has no title", AuraTitles.forBest(-5), nil)
		t.equal("NaN has no title", AuraTitles.forBest(0 / 0), nil)
		t.equal("nil has no title", AuraTitles.forBest(nil), nil)
		t.equal("a fraction under a rung has the one below", AuraTitles.forBest(399.5).name, "Aura Farmer")
	end

	-- The starter title: everyone wears one on the plate (Daniel, 2026-11-03), and it is not a rung.
	do
		t.equal("the starter is Aura Rookie", AuraTitles.Starter.name, "Aura Rookie")
		t.equal("the starter is index 0", AuraTitles.Starter.index, 0)
		t.check("the starter says aura", AuraTitles.Starter.name:lower():find("aura", 1, true) ~= nil)
		t.equal("the starter is not a rung", #AuraTitles.Rungs, 10)
		t.equal("a plate with AuraRung 0 shows the starter", AuraTitles.forPlate(0), AuraTitles.Starter)
		t.equal("a plate with AuraRung 3 shows Aura Glow", AuraTitles.forPlate(3).name, "Aura Glow")
		t.equal("no attribute, no title", AuraTitles.forPlate(nil), nil)
		t.equal("a rung past the top is nothing", AuraTitles.forPlate(11), nil)
		t.equal("forBest still answers nil below 200 (no title toast)", AuraTitles.forBest(199), nil)
	end

	-- The next rung and progress.
	do
		t.equal("a new player is heading for Aura Farmer", AuraTitles.nextRung(10).name, "Aura Farmer")
		t.equal("at 200 the next is Aura Spark", AuraTitles.nextRung(200).name, "Aura Spark")
		t.equal("at 399 the next is Aura Spark", AuraTitles.nextRung(399).name, "Aura Spark")
		t.equal("at 400 the next is Aura Glow", AuraTitles.nextRung(400).name, "Aura Glow")
		t.equal("at 39,999 the next is Aura God", AuraTitles.nextRung(39999).name, "Aura God")
		t.equal("at the top there is no next", AuraTitles.nextRung(40000), nil)
		t.equal("a bad value heads for the first", AuraTitles.nextRung(0 / 0) and AuraTitles.nextRung(0 / 0).name or "none", "Aura Farmer")
		t.equal("progress at 0", AuraTitles.progress(0), 0)
		t.near("progress halfway to the first", AuraTitles.progress(100), 0.5, 1e-9)
		t.equal("progress at a rung restarts", AuraTitles.progress(200), 0)
		t.near("progress halfway from 200 to 400", AuraTitles.progress(300), 0.5, 1e-9)
		t.equal("progress at the top", AuraTitles.progress(40000), 1)
		t.equal("progress of a bad value", AuraTitles.progress(0 / 0), 0)
	end

	-- A best aura that never falls keeps its title: walk a best up and down and the title never drops.
	do
		local AuraRules = t.load("src/shared/AuraRules.luau")
		t.forSeeds("titles never fall", 200, function(seed, rng)
			local best, shown, lastIndex = 0, 10, 0
			for _ = 1, 400 do
				shown = math.max(0, shown + rng:NextInteger(-300, 400))
				best = AuraRules.bestOf(best, shown)
				local rung = AuraTitles.forBest(best)
				local index = rung and rung.index or 0
				must("the title index never falls", index >= lastIndex)
				lastIndex = index
				-- The shown number may fall below a rung while the title stays.
				if rung then
					must("the title is earned", best >= rung.at)
				end
			end
		end)
		t.equal("a shown number below the rung keeps the title", AuraTitles.forBest(AuraRules.bestOf(500, 150)).name, "Aura Spark")
	end

	-- The module needs only Config.
	do
		local source = fs.readFile("src/shared/AuraTitles.luau")
		t.check("AuraTitles requires only Config", select(2, source:gsub("require%(", "")) == 1)
		t.check("AuraTitles never reads Instances", not source:find("Instance.new", 1, true) and not source:find("game:GetService", 1, true))
	end
end
