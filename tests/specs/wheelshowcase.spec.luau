-- The Prize Hall's prize showcase picker (card wheel-engaging, card B, criterion B3).

return function(t)
	local Showcase = t.load("src/shared/WheelShowcase.luau")
	local Config = t.load("src/shared/Config.luau")
	local cfg = Config.WheelShowcase

	local function pool(counts)
		local out = {}
		for _, rarity in Showcase.Order do
			out[rarity] = {}
			for i = 1, counts[rarity] or 0 do
				table.insert(out[rarity], { id = rarity .. i, kind = if i % 2 == 0 then "Pet" else "Hat", parts = (i % 4) + 3 })
			end
		end
		return out
	end

	local full = pool({ Common = 6, Rare = 5, Epic = 4, Legendary = 3 })
	local a = Showcase.pick(full, 10, cfg.MaxModelParts, cfg.PreferKind)
	t.check("a pick has one item for every rarity", a ~= nil and a.Common and a.Rare and a.Epic and a.Legendary)
	t.equal("the same round gives the same pick", Showcase.attribute(Showcase.pick(full, 10, cfg.MaxModelParts, cfg.PreferKind)), Showcase.attribute(a))
	for _, rarity in Showcase.Order do
		t.check(rarity .. "'s pick is a " .. rarity .. " item", a[rarity]:find("^" .. rarity) ~= nil)
	end
	local moved = 0
	for r = 11, 14 do
		if Showcase.attribute(Showcase.pick(full, r, cfg.MaxModelParts, cfg.PreferKind)) ~= Showcase.attribute(a) then
			moved += 1
		end
	end
	t.check("the pick moves on with the round", moved >= 3)
	t.equal("the attribute lists Common to Legendary", Showcase.attribute({ Common = "a", Rare = "b", Epic = "c", Legendary = "d" }), "a,b,c,d")
	-- Pets first, and nothing over the part limit.
	for r = 0, 12 do
		local pick = Showcase.pick(full, r, 4, "Pet")
		t.check("round " .. r .. ": pets are preferred", pick.Common:match("%d+") % 2 == 0)
		for _, rarity in Showcase.Order do
			for _, c in full[rarity] do
				if c.id == pick[rarity] then
					t.check(("round %d: %s fits the part limit"):format(r, c.id), c.parts <= 4)
				end
			end
		end
	end
	t.equal("a rarity with nothing that fits gives no pick", Showcase.pick(pool({ Common = 2, Rare = 2, Epic = 2 }), 1, cfg.MaxModelParts, "Pet"), nil)
	t.equal("rounds are RotateSeconds long", Showcase.round(cfg.RotateSeconds * 3 + 1, cfg.RotateSeconds), 3)
	t.check(
		"a swap waits for the dais to empty",
		not Showcase.quiet({ 80, cfg.QuietRadius - 1 }, cfg.QuietRadius) and Showcase.quiet({ 80, 31 }, cfg.QuietRadius)
	)
	t.check("turning wraps at 360", math.abs(Showcase.turn(350, 1, cfg.TurnDegreesPerSecond) - 10) < 1e-9)
end
