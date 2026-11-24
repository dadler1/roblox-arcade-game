-- Worn hat and back item size (WearScale): hats are brought up to a readable
-- size, big or small heads and bodies scale them, Roblox's own HeadScale and
-- body scale values are not applied twice, and bad measurements fall back to 1.

return function(t)
	local WearScale = t.load("src/shared/WearScale.luau")
	local Config = t.load("src/shared/Config.luau")
	local W = Config.Wear

	local function near(label: string, actual: number, expected: number)
		t.check(("%s (got %.3f, expected %.3f)"):format(label, actual, expected), math.abs(actual - expected) < 0.001)
	end
	local function size(x: number, y: number, z: number)
		return { x = x, y = y, z = z }
	end
	-- A default R15 wearer: 1.2 stud head, 1.6 stud torso, all scales 1.
	local default = { headWidth = 1.2, headScale = 1, torsoHeight = 1.6, heightScale = 1 }
	local function with(changes: any)
		local m = table.clone(default)
		for k, v in changes do
			m[k] = v
		end
		return m
	end

	-- Hat fit: small hats are boosted, big ones left alone, tall ones held back.
	do
		-- 1.2 wide, 1.2 tall: wants 1.68 wide (1.4 x 1.2), 1.8 tall -> width limits.
		near("small hat is boosted to the footprint", WearScale.fit("Hat", size(1.2, 1.2, 1.2)), 1.4)
		near("a very small hat hits the ceiling", WearScale.fit("Hat", size(1, 1, 1)), W.HatFitMax)
		-- 1.06 x 1.4 x 1.06 (the Checkers Crown): width wants 1.58, height wants 1.29.
		near("tall hat is held to the height limit", WearScale.fit("Hat", size(1.06, 1.4, 1.05)), 1.8 / 1.4)
		near("a hat already big enough is not boosted", WearScale.fit("Hat", size(1.68, 1, 1.68)), 1)
		t.check("a huge hat is shrunk", WearScale.fit("Hat", size(3, 3, 3)) < 1)
		near("shrinking stops at the minimum", WearScale.fit("Hat", size(30, 30, 30)), W.HatFitMin)
		near("boost stops at the maximum", WearScale.fit("Hat", size(0.1, 0.1, 0.1)), W.HatFitMax)
		near("the wider of x and z counts", WearScale.fit("Hat", size(1, 1, 1.4)), 1.2)
	end

	-- Back fit: boosted up to a longest side, brought down above BackMaxLongest, left alone in between.
	do
		near("small back item is boosted", WearScale.fit("Back", size(1, 1, 0.5)), 1.4)
		near("back item boost has a ceiling", WearScale.fit("Back", size(0.5, 0.5, 0.5)), W.BackFitMax)
		near("a back item at the boost target is left alone", WearScale.fit("Back", size(1.7, 1, 0.5)), 1)
		near("a mid-size back item is left alone", WearScale.fit("Back", size(2.2, 1.36, 0.78)), 1)
		near("the longest side counts", WearScale.fit("Back", size(1, 1.9, 1)), 1)
		near("a back item at the shrink limit is left alone", WearScale.fit("Back", size(W.BackMaxLongest, 1, 1)), 1)
	end

	-- Back items over the limit (card 6aeacd1a; hat-audit.luau limit 1.49 torso heights = BackLongest * BackFitMax / DefaultTorsoHeight).
	-- On a default wearer the worn longest side over the torso height is size * fit / torso, so it is checked here for the whole range.
	do
		local backLimit = W.BackLongest * W.BackFitMax / W.DefaultTorsoHeight
		t.check("the shrink target is under the audit limit with a margin", W.BackMaxLongest / W.DefaultTorsoHeight <= backLimit * 0.97)
		t.check("the shrink target is not below the boost target", W.BackMaxLongest >= W.BackLongest)
		-- The measured catalog sizes: PaddleWings 1.66, CrystalWings 1.52, RainbowWings 1.49 torso heights (stretch 5 of the LS1 run).
		for _, found in { { "PaddleWings", 1.66 }, { "CrystalWings", 1.52 }, { "RainbowWings", 1.4875 } } do
			local longest = found[2] * W.DefaultTorsoHeight
			local ratio = longest * WearScale.fit("Back", size(longest, longest * 0.6, longest * 0.1)) / W.DefaultTorsoHeight
			t.check(("%s (%.2f torso heights) ends under the limit (got %.3f)"):format(found[1], found[2], ratio), ratio <= backLimit * 0.97)
			t.check(found[1] .. " is shrunk, not boosted", WearScale.fit("Back", size(longest, 1, 1)) < 1)
		end
		-- Every longest side up to the point where the floor stops the shrink ends under the limit, on a default wearer and on others.
		local worst, floorAt = 0, W.BackMaxLongest / W.BackFitMin
		local wearers = { default, with({ torsoHeight = 1.2 }), with({ torsoHeight = 2.4 }), with({ torsoHeight = 1.9, heightScale = 1.19 }) }
		for _, wearer in wearers do
			for longest = 0.2, floorAt, 0.05 do
				local worn = longest * WearScale.factor("Back", size(longest, longest * 0.5, longest * 0.2), wearer)
				worst = math.max(worst, worn / wearer.torsoHeight * (wearer.heightScale or 1))
			end
		end
		t.check(
			("every back item up to %.1f studs ends under %.2f torso heights (worst %.3f)"):format(floorAt, backLimit, worst),
			worst <= backLimit * 0.97 + 1e-6
		)
		-- The shrink has a floor and a sanity ceiling.
		near("the shrink stops at the floor", WearScale.fit("Back", size(floorAt * 1.2, 1, 1)), W.BackFitMin)
		near("an absurd size (a stray part) is left at 1, not shrunk to a speck", WearScale.fit("Back", size(64, 1, 1)), 1)
		near("just under the sanity ceiling is still shrunk to the floor", WearScale.fit("Back", size(W.BackSaneLongest, 1, 1)), W.BackFitMin)
		-- Items that already fit, and hats, are unchanged.
		for _, longest in { 0.5, 1, 1.5, 1.7, 1.9, 2.1, 2.25 } do
			local expected = math.min(W.BackFitMax, math.max(1, W.BackLongest / longest))
			near(("a %.2f stud back item keeps its fit"):format(longest), WearScale.fit("Back", size(longest, 0.4, 0.4)), expected)
		end
		near("a hat is unchanged by the back rule", WearScale.fit("Hat", size(3, 3, 3)), math.max(W.HatFitMin, math.min(W.HatFitMax, 1.4 * 1.2 / 3)))
		near("a back item size does not change a hat", WearScale.fit("Hat", size(1.2, 1.2, 1.2)), 1.4)
	end

	-- A default wearer changes nothing beyond the fit.
	do
		near("default head", WearScale.body("Hat", default), 1)
		near("default torso", WearScale.body("Back", default), 1)
		local s = size(1.06, 1.4, 1.05)
		near("factor = fit on a default avatar", WearScale.factor("Hat", s, default), WearScale.fit("Hat", s))
	end

	-- HeadScale is Roblox's job: a head that is big only because HeadScale is
	-- big gets no extra scale from us.
	do
		for _, scale in { 0.5, 0.8, 1, 1.3, 2, 3 } do
			local m = with({ headWidth = 1.2 * scale, headScale = scale })
			near(("HeadScale %.1f adds nothing"):format(scale), WearScale.body("Hat", m), 1)
		end
		-- No HeadScale value on the humanoid: the head size is all there is.
		near("no HeadScale value, 2.4 head", WearScale.body("Hat", with({ headWidth = 2.4, headScale = false })), 2)
	end

	-- A head that is big at scale 1 (a big-head or Rthro avatar) scales hats.
	do
		near("big head at scale 1", WearScale.body("Hat", with({ headWidth = 1.8 })), 1.5)
		near("big head and HeadScale 2", WearScale.body("Hat", with({ headWidth = 3.6, headScale = 2 })), 1.5)
		near("small head", WearScale.body("Hat", with({ headWidth = 0.9 })), 0.75)
		near("head ratio is clamped high", WearScale.body("Hat", with({ headWidth = 30 })), W.BodyMax)
		near("head ratio is clamped low", WearScale.body("Hat", with({ headWidth = 0.1 })), W.BodyMin)
	end

	-- Back items follow the torso height, with BodyHeightScale divided out.
	do
		near("tall torso at scale 1", WearScale.body("Back", with({ torsoHeight = 2.4 })), 1.5)
		near("BodyHeightScale 1.5 adds nothing", WearScale.body("Back", with({ torsoHeight = 2.4, heightScale = 1.5 })), 1)
		near("short torso", WearScale.body("Back", with({ torsoHeight = 1.2 })), 0.75)
		near("the head does not scale a back item", WearScale.body("Back", with({ headWidth = 3 })), 1)
		near("the torso does not scale a hat", WearScale.body("Hat", with({ torsoHeight = 3 })), 1)
	end

	-- The Checkers Crown (1.06 x 1.40 x 1.05) and Popcorn Pack (1.39 x 1.42 x 1.17)
	-- on avatars that differ a lot: the worn size follows the wearer.
	do
		local crown = size(1.06, 1.4, 1.05)
		local pack = size(1.39, 1.42, 1.17)
		local wearers = {
			{ "default", default, 1, 1 },
			{ "big head (1.8)", with({ headWidth = 1.8 }), 1.5, 1 },
			{ "tiny head, HeadScale 0.5", with({ headWidth = 0.6, headScale = 0.5 }), 1, 1 },
			{ "tall body 1.3", with({ torsoHeight = 2.08, heightScale = 1.3 }), 1, 1 },
			{ "native tall torso 2.4", with({ torsoHeight = 2.4 }), 1, 1.5 },
		}
		for _, w in wearers do
			near(w[1] .. " crown", WearScale.factor("Hat", crown, w[2]), WearScale.fit("Hat", crown) * w[3])
			near(w[1] .. " pack", WearScale.factor("Back", pack, w[2]), WearScale.fit("Back", pack) * w[4])
		end
		-- A hat on a big head ends up wider than the head (not "tiny").
		local worn = WearScale.factor("Hat", crown, with({ headWidth = 1.8 })) * math.max(crown.x, crown.z)
		t.check("hat is wider than a big head", worn > 1.8)
	end

	-- Bad measurements never produce nonsense.
	do
		for _, bad in { 0, -1, math.huge, 0 / 0, "x", false } do
			near("bad head width " .. tostring(bad), WearScale.body("Hat", with({ headWidth = bad })), 1)
			near("bad torso height " .. tostring(bad), WearScale.body("Back", with({ torsoHeight = bad })), 1)
			near("bad HeadScale " .. tostring(bad), WearScale.body("Hat", with({ headScale = bad })), 1)
			near("bad size " .. tostring(bad), WearScale.fit("Hat", size(bad, 1, 1)), 1)
		end
	end

	-- Whatever the inputs, the factor stays in a sane range.
	do
		local lo = W.HatFitMin * W.BodyMin
		local hi = W.HatFitMax * W.BodyMax
		local worst = true
		for hw = 0.05, 40, 3.7 do
			for sx = 0.1, 6, 1.1 do
				for sy = 0.1, 6, 1.1 do
					local f = WearScale.factor("Hat", size(sx, sy, sx), with({ headWidth = hw }))
					if f < lo - 1e-9 or f > hi + 1e-9 then
						worst = false
					end
				end
			end
		end
		t.check("hat factor stays in range over a sweep", worst)
	end

	-- Scenery rigs (NpcRig.addAccessory) use the same factor: whatever a hat was modelled at, on the small heads the walkers wear (head
	-- scale 0.95 to 1) its worn width ends up inside the audit's limit, unless the fit floor stops it (a hat more than 1.4 / 0.6 times
	-- the head's width, which the audit then names).
	local limit = WearScale.maxHatRatio()
	t.check("the audit's limit is the scenery footprint plus the margin", math.abs(limit - (WearScale.SceneryHatFootprint + WearScale.HatMargin)) < 1e-9)
	t.check("a scenery hat is smaller than a player's", WearScale.SceneryHatFootprint < W.HatFootprint and WearScale.SceneryHatHeight < W.HatHeight)
	t.check(
		"players' hats are unchanged by the scenery rule",
		WearScale.factor("Hat", size(1.2, 0.7, 1.2), default) == WearScale.fit("Hat", size(1.2, 0.7, 1.2)) * WearScale.body("Hat", default)
	)
	local worstRatio = 0
	for _, headScale in { 0.95, 1.0 } do
		for native = 0.6, 3.2, 0.1 do
			local measure = { headWidth = 1.2 * headScale, headScale = headScale, torsoHeight = 1.6, heightScale = 1 }
			local factor = WearScale.factor("Hat", size(native, native * 0.6, native), measure, true)
			-- Roblox scales the worn hat by HeadScale; WearScale.factor divides that out of the head measure and applies the rest.
			local worn = native * headScale * factor
			local ratio = worn / (1.2 * headScale)
			if native <= WearScale.SceneryHatFootprint * 1.2 / W.HatFitMin then
				worstRatio = math.max(worstRatio, ratio)
			end
		end
	end
	t.check(
		("a hat modelled up to %.1f studs wide is worn within the limit (worst %.2f)"):format(WearScale.SceneryHatFootprint * 1.2 / W.HatFitMin, worstRatio),
		worstRatio <= limit + 1e-6
	)
end
