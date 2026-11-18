-- The prize tiles' shimmer (card wheel-prize-shimmer, R-0051): flash-safe by number, stronger with rarity, still under reduced
-- motion, desynced across tiles. The driver (client/PrizeShimmerDriver) and the menu are checked in Studio (card pack U1 to U7).

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local PrizeShimmer = t.load("src/shared/PrizeShimmer.luau")
	local cfg = Config.PrizeShimmer
	local TIERS = Config.Rarities

	-- S1: flash ceiling -----------------------------------------------------------------------------
	t.equal("the ceiling is 3 flashes a second", cfg.MaxFlashesPerSecond, 3)
	t.equal("the module reads the ceiling from Config", PrizeShimmer.maxFlashesPerSecond(), cfg.MaxFlashesPerSecond)
	for _, rarity in TIERS do
		local fps = PrizeShimmer.flashesPerSecond(rarity)
		t.check(("%s is at most 3 peaks a second (got %.2f)"):format(rarity, fps), fps <= 3)
		t.check(("%s keeps the 2.5 margin (got %.2f)"):format(rarity, fps), fps <= cfg.ShippedCeiling and cfg.ShippedCeiling <= 2.5)
	end
	-- a tuned config that breaks the ceiling must fail: re-count a tier with a period too short for its events
	do
		local tier = cfg.Tiers.Legendary
		local was = tier.period
		tier.period = 1.0 -- 4 events in 1 s: over the ceiling
		local fps = PrizeShimmer.flashesPerSecond("Legendary")
		tier.period = was
		t.check("the guard sees a tuned tier over 3 a second", fps > cfg.MaxFlashesPerSecond)
	end

	-- S2: stronger with rarity -------------------------------------------------------------------------
	do
		local prev
		for _, rarity in TIERS do
			local p = PrizeShimmer.params(rarity)
			local fps = PrizeShimmer.flashesPerSecond(rarity)
			t.check(rarity .. " shimmers at rest (ring peak above zero)", p.peak > 0)
			if prev then
				t.check(rarity .. " ring peak is not below the tier before", p.peak >= prev.p.peak)
				t.check(rarity .. " has at least the tier before's stars", p.stars >= prev.p.stars)
				t.check(rarity .. " flashes at least as often as the tier before", fps >= prev.fps)
				t.check(rarity .. " has a period no longer than the tier before's", p.period <= prev.p.period)
				t.check(rarity .. " glints if the tier before did", p.sweep or not prev.p.sweep)
			end
			prev = { p = p, fps = fps }
		end
		t.check("Common has no glint and no stars", not PrizeShimmer.params("Common").sweep and PrizeShimmer.params("Common").stars == 0)
		t.equal("Epic has one star", PrizeShimmer.params("Epic").stars, 1)
		t.equal("Legendary has two stars", PrizeShimmer.params("Legendary").stars, 2)
		t.check("Legendary is livelier than Common", PrizeShimmer.flashesPerSecond("Legendary") > 4 * PrizeShimmer.flashesPerSecond("Common"))
	end

	-- the driver draws the ring as a bright base the gradient can only dim: every breath and glint must stay under that base
	t.check("the ring's base brightness is above the ring peak cap", cfg.StrokeBright > cfg.RingPeakCap)
	for _, rarity in TIERS do
		local tier = cfg.Tiers[rarity]
		t.check(rarity .. " breath is under StrokeBright, so the gradient only dims", tier.peak < cfg.StrokeBright)
		t.check(rarity .. " glint is under StrokeBright, so the gradient only dims", tier.glint < cfg.StrokeBright)
		t.check(rarity .. " is within the ring peak cap", tier.peak <= cfg.RingPeakCap and tier.glint <= cfg.RingPeakCap and tier.starPeak <= cfg.StarPeakCap)
	end

	-- S3: reduced motion, purity, range ------------------------------------------------------------------
	for _, rarity in TIERS do
		local a = PrizeShimmer.resolve(rarity, true, 0, 0)
		local b = PrizeShimmer.resolve(rarity, true, 123.4, 0.7)
		t.check(rarity .. " reduced: no sweep", a.sweepAngle == nil and a.glint == 0)
		t.check(rarity .. " reduced: no stars", #a.stars == 0)
		t.check(rarity .. " reduced: the ring is the steady tier colour", a.ring == 0)
		t.check(rarity .. " reduced: time and phase change nothing", a.ring == b.ring and a.glint == b.glint and #a.stars == #b.stars)
		local x = PrizeShimmer.sample(rarity, 7.3, 0.41)
		local y = PrizeShimmer.sample(rarity, 7.3, 0.41)
		t.check(rarity .. " sample is pure", x.ring == y.ring and x.glint == y.glint and x.sweepAngle == y.sweepAngle and #x.stars == #y.stars)
		local p = PrizeShimmer.params(rarity)
		local worstRing, worstStar = 0, 0
		for i = 0, 2000 do
			local s = PrizeShimmer.sample(rarity, i * 0.0173, (i * 0.37) % 1)
			worstRing = math.max(worstRing, s.ring, s.glint)
			for _, alpha in s.stars do
				worstStar = math.max(worstStar, alpha)
				t.check("a star is never negative", alpha >= 0)
			end
			t.check("the ring is never negative", s.ring >= 0 and s.glint >= 0)
			t.check("a sweep, if any, is within half a turn", s.sweepAngle == nil or (s.sweepAngle >= 0 and s.sweepAngle < 180))
		end
		t.check(rarity .. " ring and glint stay at or under 0.6", worstRing <= cfg.RingPeakCap + 1e-9 and worstRing <= 0.6 + 1e-9)
		t.check(rarity .. " stars stay at or under 0.8", worstStar <= cfg.StarPeakCap + 1e-9 and worstStar <= 0.8 + 1e-9)
		t.check(rarity .. " ring reaches its peak", math.abs(worstRing - math.max(p.peak, p.glintPeak)) < 0.01)
	end
	t.check("an unknown rarity still shimmers like Common", PrizeShimmer.params("Mythic").peak == PrizeShimmer.params("Common").peak)
	t.check("a negative time is total", PrizeShimmer.sample("Rare", -5.5, 0.2).ring >= 0)

	-- colours that cannot flash red: cream and the tier's own tint only
	do
		local colours = { cfg.Cream }
		for _, rarity in TIERS do
			table.insert(colours, cfg.Tiers[rarity].glintColor)
		end
		for i, c in colours do
			t.check(("shimmer colour %d is not a red flash (green and blue are at least 0.6 of red)"):format(i), c.G >= 0.6 * c.R and c.B >= 0.6 * c.R)
		end
	end

	-- S4: desync and a smooth rise -------------------------------------------------------------------------
	-- The tiles of a mix, each tier's tiles spread by the golden ratio as the driver numbers them (the nth live tile of its tier), a
	-- sampled minute at the driver's rate. A tile is "at peak" at 95 percent of its own peak: the ring (with its glint) and the stars
	-- are counted apart, and neither may have more than a quarter of the tiles at its top at once.
	local function worstShare(counts)
		local tiles, nth = {}, {}
		local total = 0
		for _, rarity in TIERS do
			for _ = 1, counts[rarity] do
				nth[rarity] = (nth[rarity] or 0) + 1
				total += 1
				table.insert(tiles, { rarity = rarity, phase = PrizeShimmer.phaseOf(nth[rarity], counts[rarity]) })
			end
		end
		local worstRing, worstStar = 0, 0
		for step = 0, cfg.TickHz * 60 do
			local now = step / cfg.TickHz
			local ringsUp, starsUp = 0, 0
			for _, tile in tiles do
				local tier = cfg.Tiers[tile.rarity]
				local s = PrizeShimmer.sample(tile.rarity, now, tile.phase)
				if s.ring >= 0.95 * tier.peak then
					ringsUp += 1
				end
				for _, alpha in s.stars do
					if alpha >= 0.95 * tier.starPeak then
						starsUp += 1
						break
					end
				end
			end
			worstRing = math.max(worstRing, ringsUp)
			worstStar = math.max(worstStar, starsUp)
		end
		return worstRing, worstStar, total
	end
	do
		-- 24 tiles as on the spin screen: six of each tier
		local ring, star, total = worstShare({ Common = 6, Rare = 6, Epic = 6, Legendary = 6 })
		t.equal("the 24 tile mix has 24 tiles", total, 24)
		t.check(("at most 25 percent of 24 tiles have their ring at peak at once (worst %d of 24)"):format(ring), ring <= 6)
		t.check(("at most 25 percent of 24 tiles have a star at peak at once (worst %d of 24)"):format(star), star <= 6)
		-- the wide list's 62 tiles (Config.PrizeShimmer.MaxAnimated is 64): 12 row chips (three of each tier) and 50 face chips, mostly Common
		local ring62, star62, total62 = worstShare({ Common = 28, Rare = 17, Epic = 11, Legendary = 6 })
		t.equal("the wide list mix has 62 tiles", total62, 62)
		t.check("62 tiles fit the driver's cap", total62 <= cfg.MaxAnimated)
		t.check(("at most 25 percent of 62 tiles have their ring at peak at once (worst %d of 62)"):format(ring62), ring62 <= 15)
		t.check(("at most 25 percent of 62 tiles have a star at peak at once (worst %d of 62)"):format(star62), star62 <= 15)
		-- phases are spread: distinct for every index, and the same twice
		local seen = {}
		for i = 1, 24 do
			local p = PrizeShimmer.phaseOf(i, 24)
			t.check("a phase is in 0..1", p >= 0 and p < 1)
			t.check("a phase repeats for the same index", p == PrizeShimmer.phaseOf(i, 24))
			t.check("phases are distinct", not seen[p])
			seen[p] = true
		end
	end
	for _, rarity in TIERS do
		-- a smooth rise: no value changes faster than a linear rise from rest to peak in RampMin of a cycle
		local tier = cfg.Tiers[rarity]
		local period = tier.period
		local dt = period / 4000
		local worst = 0
		local prev = PrizeShimmer.sample(rarity, 0, 0)
		for i = 1, 4000 do
			local s = PrizeShimmer.sample(rarity, i * dt, 0)
			worst = math.max(worst, math.abs(s.ring - prev.ring) / math.max(tier.peak, 1e-9))
			worst = math.max(worst, math.abs(s.glint - prev.glint) / math.max(tier.glint, 1e-9))
			for k, alpha in s.stars do
				worst = math.max(worst, math.abs(alpha - prev.stars[k]) / tier.starPeak)
			end
			prev = s
		end
		-- worst is the largest share of a peak moved in one sixteen-thousandth... in cycles: per-sample share over dt/period
		local slope = worst / (dt / period) -- peaks per cycle
		t.check(("%s rises no faster than a peak per %.2f cycle (slope %.2f)"):format(rarity, cfg.RampMin, slope), slope <= 1 / cfg.RampMin + 1e-6)
	end

	-- The stars are declared overlaps (verifier 2026-11-18: the overlap audit listed 12 untagged ShimmerStar over disc art). The audit reads
	-- the IntendedOverlap attribute on the star or an ancestor, and the Cross child sits inside its star, so one tag covers both.
	t.test("every shimmer star is tagged as an intended overlap", function()
		local source = require("@lune/fs").readFile("src/client/PrizeShimmerDriver.luau")
		local from = source:find('tall.Name = "ShimmerStar"', 1, true)
		t.check("the driver names its stars ShimmerStar", from ~= nil)
		local block = source:sub(from or 1, (from or 1) + 900)
		t.check("the star carries IntendedOverlap before it is parented", block:find('tall:SetAttribute("IntendedOverlap"', 1, true) ~= nil)
		t.check("the Cross is a child of the tagged star", block:find("wide.Parent = tall", 1, true) ~= nil)
	end)
end
