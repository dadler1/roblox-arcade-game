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

	-- S6: flash rate measured on the drawn samples, and reduced motion has no moving flash (card 318, R-0051) -------------
	-- Source of the limit: WCAG 2.1 SC 2.3.1 (docs/cards/wheel-prize-shimmer.md, "Flash safety"): at most three flashes in any one
	-- second. Independent of PrizeShimmer.flashesPerSecond (which only divides events by the period): this samples `sample` itself
	-- at 240 Hz over 28.8 s (two repeats of the venue pattern), takes each signal's peaks (ring, glint, each star; one peak is one
	-- flash, a rise and a fall), merges peaks within three samples of each other (the ring and glint share an envelope, so they are
	-- one event), then finds the most events in any closed one second window.
	do
		local DT = 1 / 240
		local STEPS = math.floor(28.8 / DT + 0.5)
		local function peakTimes(values)
			local times = {}
			for i = 1, STEPS - 1 do
				if values[i] > values[i - 1] and values[i] >= values[i + 1] and values[i] > 0 then
					table.insert(times, i * DT)
				end
			end
			return times
		end
		local function worstFlashesInOneSecond(rarity, phase)
			local signals = {}
			for step = 0, STEPS do
				local s = PrizeShimmer.sample(rarity, step * DT, phase)
				local list = { s.ring, s.glint }
				for _, alpha in s.stars do
					table.insert(list, alpha)
				end
				for k, value in list do
					signals[k] = signals[k] or {}
					signals[k][step] = value
				end
			end
			local all = {}
			for _, values in signals do
				for _, at in peakTimes(values) do
					table.insert(all, at)
				end
			end
			table.sort(all)
			local events = {}
			for _, at in all do
				if #events == 0 or at - events[#events] > 3 * DT then
					table.insert(events, at)
				end
			end
			local worst = 0
			for i = 1, #events do
				local n = 0
				for j = i, #events do
					if events[j] <= events[i] + 1 + 1e-9 then
						n += 1
					else
						break
					end
				end
				worst = math.max(worst, n)
			end
			return worst, #events
		end
		for _, rarity in TIERS do
			local worst, events = worstFlashesInOneSecond(rarity, 0)
			t.check(("%s has flashes to count (%d events in 28.8 s)"):format(rarity, events), events > 0)
			t.check(("%s has at most 3 flashes in any one second (WCAG 2.3.1; worst window %d)"):format(rarity, worst), worst <= cfg.MaxFlashesPerSecond)
			t.check(("%s keeps the shipped margin: at most 2.5 in any one second (worst window %d)"):format(rarity, worst), worst <= cfg.ShippedCeiling)
			local shifted = worstFlashesInOneSecond(rarity, 0.37)
			t.equal(rarity .. " worst window does not depend on the tile's phase", shifted, worst)
		end
		-- the guard sees a tuned tier over the limit: Legendary at 0.9 s has events 0.3 s apart, so four fall in one second
		do
			local tier = cfg.Tiers.Legendary
			local was = tier.period
			tier.period = 0.9
			local worst = worstFlashesInOneSecond("Legendary", 0)
			tier.period = was
			t.check(("the measured guard sees a tuned tier over 3 a second (worst window %d)"):format(worst), worst > cfg.MaxFlashesPerSecond)
		end
		-- reduced motion: sampled over the same run and several phases, nothing moves, so there is no flash at all
		for _, rarity in TIERS do
			local moving = false
			for _, phase in { 0, 0.37, 0.9 } do
				local ring, glint = {}, {}
				for step = 0, STEPS do
					local r = PrizeShimmer.resolve(rarity, true, step * DT, phase)
					ring[step], glint[step] = r.ring, r.glint
					if r.ring ~= 0 or r.glint ~= 0 or #r.stars ~= 0 or r.sweepAngle ~= nil then
						moving = true
					end
				end
				t.equal(rarity .. " reduced motion: no ring peaks in 28.8 s", #peakTimes(ring), 0)
				t.equal(rarity .. " reduced motion: no glint peaks in 28.8 s", #peakTimes(glint), 0)
			end
			t.check(rarity .. " reduced motion: nothing moves over 28.8 s at any phase (no moving flash)", not moving)
		end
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
		-- R-0051: Common and Rare shimmer visibly too, each with one faint star
		t.check("Common has no glint", not PrizeShimmer.params("Common").sweep)
		t.equal("Common has one star", PrizeShimmer.params("Common").stars, 1)
		t.equal("Rare has one star", PrizeShimmer.params("Rare").stars, 1)
		t.equal("Epic has one star", PrizeShimmer.params("Epic").stars, 1)
		t.equal("Legendary has two stars", PrizeShimmer.params("Legendary").stars, 2)
		-- card 310: Common's star is lifted (peak and size) to read at 15 fps, still below Rare's
		t.check("Common's star peak is at least 0.5 (it was 0.40 and faint)", cfg.Tiers.Common.starPeak >= 0.5)
		t.check("Common's star is bigger than the base size", PrizeShimmer.params("Common").starScale >= 1.25)
		t.check("Common's star peak stays under Rare's", cfg.Tiers.Common.starPeak < cfg.Tiers.Rare.starPeak)
		for _, rarity in TIERS do
			local scale = PrizeShimmer.params(rarity).starScale
			t.check(rarity .. " star scale is within 1 and the cap", scale >= 1 and scale <= cfg.StarScaleCap)
		end
		t.check("Legendary is livelier than Common", PrizeShimmer.flashesPerSecond("Legendary") > 3 * PrizeShimmer.flashesPerSecond("Common"))
		-- rarer is strictly stronger on every measure that differs between tiers
		local before
		for _, rarity in TIERS do
			local tier = cfg.Tiers[rarity]
			local fps = PrizeShimmer.flashesPerSecond(rarity)
			if before then
				t.check(rarity .. " ring peak is above the tier before", tier.peak > before.tier.peak)
				t.check(rarity .. " star peak is above the tier before", tier.starPeak > before.tier.starPeak)
				t.check(rarity .. " flashes more often than the tier before", fps > before.fps)
			end
			before = { tier = tier, fps = fps }
		end
	end

	-- S5: Common and Rare are visible (R-0051; verifier 2026-11-18 saw nothing move on them in the 15 fps strips) ------------
	-- Measured on the samples the driver draws, at the rig's 15 frames a second: the lead twinkle's peak minus rest, the share of the
	-- time it is on screen, an unbroken run of visible frames, and a fade (no frame jumps more than a third of the amplitude).
	do
		local v = cfg.Visible
		t.equal("the visibility check samples at 15 fps", v.SampleHz, 15)
		local before
		for _, rarity in TIERS do
			local vis = PrizeShimmer.visibility(rarity)
			local label = ("%s (amplitude %.2f, share %.2f, run %d frames, step %.2f, strength %.3f)"):format(
				rarity,
				vis.amplitude,
				vis.share,
				vis.runFrames,
				vis.maxStep,
				vis.strength
			)
			t.check(label .. " rises and falls by at least the amplitude floor", vis.amplitude >= v.MinAmplitude)
			t.check(label .. " is on screen at least the share floor of the time", vis.share >= v.MinShare)
			t.check(label .. " stays visible for a run of frames", vis.runFrames >= v.MinRunFrames)
			t.check(label .. " fades rather than pops at 15 fps", vis.maxStep <= v.MaxStepShare)
			if before then
				t.check(
					rarity .. " is stronger than the tier before (" .. ("%.3f"):format(vis.strength) .. " against " .. ("%.3f"):format(before) .. ")",
					vis.strength > before
				)
			end
			before = vis.strength
		end
		-- a tier with no twinkle must fail the floors: the guard can see an invisible tile
		local tier = cfg.Tiers.Common
		local was = tier.starPeak
		tier.starPeak = 0.05
		local weak = PrizeShimmer.visibility("Common")
		tier.starPeak = was
		t.check("the guard sees a tuned tier that is too faint", weak.amplitude < v.MinAmplitude and weak.share < v.MinShare)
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
	-- The tiers' periods divide 14.4 s, so the venue's pattern repeats and the minute sampled above is every pattern there is
	-- (this is what lets S4 hold at any start time, not only from t = 0).
	for _, rarity in TIERS do
		local tier = cfg.Tiers[rarity]
		t.check(rarity .. " period divides 14.4 s", math.abs(14.4 / tier.period - math.floor(14.4 / tier.period + 0.5)) < 1e-9)
		for _, at in { 0, 3.37, 9.1 } do
			local a, b = PrizeShimmer.sample(rarity, at, 0.3), PrizeShimmer.sample(rarity, at + 14.4, 0.3)
			t.check(rarity .. " repeats after 14.4 s", math.abs(a.ring - b.ring) < 1e-9 and math.abs((a.stars[1] or 0) - (b.stars[1] or 0)) < 1e-9)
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
	-- Every tile has its own phase (card 59b1f8): the wheel menu hands the driver each tile's place and the tile count. Without them the driver
	-- counts tiles of the same rarity, so the face chips (one per wedge) would peak together.
	t.test("the wheel menu gives every shimmer tile its index and the tile count", function()
		local source = require("@lune/fs").readFile("src/client/WheelMenu.luau")
		local calls = 0
		for call in source:gmatch("PrizeShimmer%.add%(([^%)]*)%)") do
			calls += 1
			t.check("a call passes the index and the count: " .. call, call:find("Index", 1, true) ~= nil and call:find("Tiles", 1, true) ~= nil)
		end
		t.equal("the chip and nothing else add a tile (the claw cabinet has no face chips)", calls, 1)
		t.check("the strip counts its own tiles", source:find("stripIndex,", 1, true) ~= nil and source:find("stripTiles", 1, true) ~= nil)
		-- the phases over 20 tiles (a 5 degree wedge each) are all different, so no two neighbours peak together
		local seen, distinct = {}, 0
		for n = 1, 20 do
			local p = PrizeShimmer.phaseOf(n, 20)
			local key = math.floor(p * 1e6)
			if not seen[key] then
				seen[key] = true
				distinct += 1
			end
		end
		t.equal("twenty tiles, twenty phases", distinct, 20)
	end)
end
