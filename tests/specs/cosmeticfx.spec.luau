-- Particle effects on cosmetics (CosmeticFx): none on Common, capped rates on
-- Rare, Epic and Legendary, a lifetime limit, and bad input.

return function(t)
	local CosmeticFx = t.load("src/shared/CosmeticFx.luau")
	local Config = t.load("src/shared/Config.luau")
	local F = Config.CosmeticFx

	-- Config: a cap for every rarity, rising with the rarity.
	do
		for _, rarity in Config.Rarities do
			t.check(rarity .. " has a cap", type(F.MaxRate[rarity]) == "number" and F.MaxRate[rarity] >= 0)
		end
		t.equal("Common has no effect", F.MaxRate.Common, 0)
		t.check("Rare is gentle", F.MaxRate.Rare > 0 and F.MaxRate.Rare <= 3)
		t.check("Epic is subtle", F.MaxRate.Epic >= F.MaxRate.Rare and F.MaxRate.Epic <= 5)
		t.check("Legendary is the most", F.MaxRate.Legendary >= F.MaxRate.Epic and F.MaxRate.Legendary <= 10)
		t.check("lifetime limit is short", F.MaxLifetime > 0 and F.MaxLifetime <= 5)
	end

	-- maxRate
	do
		t.equal("Epic cap", CosmeticFx.maxRate("Epic"), F.MaxRate.Epic)
		t.equal("unknown rarity has none", CosmeticFx.maxRate("Mythic"), 0)
		t.equal("missing rarity has none", CosmeticFx.maxRate(nil), 0)
	end

	-- problem
	do
		t.check("Common is refused", CosmeticFx.problem("Common", 1, 1) ~= nil)
		t.check("unknown rarity is refused", CosmeticFx.problem("Mythic", 1, 1) ~= nil)
		for _, rarity in { "Rare", "Epic", "Legendary" } do
			local cap = F.MaxRate[rarity]
			t.equal(rarity .. " at its cap is fine", CosmeticFx.problem(rarity, cap, 1), nil)
			t.check(rarity .. " over its cap is refused", CosmeticFx.problem(rarity, cap + 1, 1) ~= nil)
			t.equal(rarity .. " with no rate given is fine", CosmeticFx.problem(rarity, nil, nil), nil)
		end
		t.check("a long lifetime is refused", CosmeticFx.problem("Epic", 2, F.MaxLifetime + 1) ~= nil)
		t.equal("a lifetime at the limit is fine", CosmeticFx.problem("Epic", 2, F.MaxLifetime), nil)
		t.check("the message names the cap", string.find(CosmeticFx.problem("Rare", 99, 1) :: string, tostring(F.MaxRate.Rare), 1, true) ~= nil)
	end
end
