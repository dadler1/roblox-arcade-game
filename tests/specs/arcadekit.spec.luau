-- The arcade kit's pure maths (card KIT2): the spin ring's bulb positions, how
-- many bulbs light, how many stubs fly and the text-budget word count; plus the
-- rule that kit code takes its colours from UI.Colors.

local fs = require("@lune/fs")

return function(t)
	local ArcadeKit = t.load("src/shared/ArcadeKit.luau")
	local Config = t.load("src/shared/Config.luau")

	-- The Spin! ring on a 46 px cap: 10 bulbs of 5 px at radius 17.
	do
		local cap, size, radius = 46, 5, 17
		local ring = ArcadeKit.ringPositions(10, radius)
		t.equal("ten bulbs", #ring, 10)
		t.check("the first bulb is at the top", math.abs(ring[1].X) < 1e-6 and math.abs(ring[1].Y + radius) < 1e-6)
		t.check("the sixth bulb is at the bottom", math.abs(ring[6].X) < 1e-6 and math.abs(ring[6].Y - radius) < 1e-6)
		t.check("bulbs go clockwise (the second is right of centre)", ring[2].X > 0)
		for i, p in ring do
			t.check("bulb " .. i .. " is on the radius", math.abs(math.sqrt(p.X * p.X + p.Y * p.Y) - radius) < 1e-6)
			t.check("bulb " .. i .. " is inside the cap", math.sqrt(p.X * p.X + p.Y * p.Y) + size / 2 <= cap / 2)
		end
		local clear = radius - size / 2 -- the inner edge of the ring
		t.check("the icon (20 px) keeps 4 px clear of the ring", 20 / 2 + 4 <= clear)
		local a, b = ring[1], ring[2]
		t.check("neighbouring bulbs don't touch", math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) > size)
	end

	-- Every earned ticket toward the Basic Wheel is worth a tenth of the ring.
	local cost = 50
	for _, case in { { 0, 0 }, { 4, 0 }, { 5, 1 }, { 30, 6 }, { 49, 9 }, { 50, 10 }, { 80, 10 }, { -3, 0 } } do
		t.equal(("%d tickets light %d bulbs"):format(case[1], case[2]), ArcadeKit.litBulbs(case[1], cost, 10), case[2])
	end
	t.equal("a zero cost lights nothing", ArcadeKit.litBulbs(10, 0, 10), 0)

	-- The ring fills with earned tickets only: bought ones don't light it.
	t.equal("earned tickets light the ring", ArcadeKit.spinLit(30, 0, 50, 10), 6)
	t.equal("bought tickets don't", ArcadeKit.spinLit(30, 30, 50, 10), 0)
	t.equal("half bought", ArcadeKit.spinLit(40, 20, 50, 10), 4)
	t.equal("an old save with no paid count", ArcadeKit.spinLit(50, nil, 50, 10), 10)
	t.equal("paid more than held never goes negative", ArcadeKit.spinLit(10, 30, 50, 10), 0)
	do
		local ring = ArcadeKit.ringPositions(10, 23, 18)
		t.check("a start angle moves the first dash off the top", ring[1].X > 0 and ring[1].Y < 0)
		t.check("no dash sits at the top (under the wheel's pointer)", math.abs(ring[1].X) > 5 and math.abs(ring[10].X) > 5)
	end

	-- One stub per three earned tickets, at least one, at most eight.
	for _, case in { { 0, 0 }, { -2, 0 }, { 1, 1 }, { 3, 1 }, { 4, 2 }, { 6, 2 }, { 30, 8 }, { 1000, 8 } } do
		t.equal(("%d tickets fly %d stubs"):format(case[1], case[2]), ArcadeKit.flyCount(case[1]), case[2])
	end
	t.equal("the cap is the config's", ArcadeKit.flyCount(1e6), Config.UIKit.FlyMax)

	-- The text budget counts words, not names, numbers or symbols.
	t.equal("empty text has no words", ArcadeKit.wordCount("", nil), 0)
	t.equal("two words", ArcadeKit.wordCount("Play again", nil), 2)
	t.equal("a number is not a word", ArcadeKit.wordCount("+6", nil), 0)
	t.equal("a symbol is not a word", ArcadeKit.wordCount("13/40 x", nil), 1)
	t.equal("extra spaces and newlines are fine", ArcadeKit.wordCount("  Not\n now  ", nil), 2)
	t.equal("a name doesn't count", ArcadeKit.wordCount("Snake Wins!", { "Snake" }), 1)
	t.equal("a two-word name doesn't count", ArcadeKit.wordCount("Brick Buddies done", { "Brick Buddies" }), 1)
	t.equal("a longer name wins over a shorter one", ArcadeKit.wordCount("Super Epic Wheel", { "Epic", "Super Epic Wheel" }), 0)
	t.equal("names are matched exactly", ArcadeKit.wordCount("snakes", { "Snake" }), 1)

	-- Kit code never invents colours: they come from UI.Colors and UI.PlaceColors.
	for _, path in { "src/client/UIArcade.luau", "src/client/UIKitGallery.luau", "src/shared/ArcadeKit.luau" } do
		local source = fs.readFile(path)
		t.check(path .. " has no Color3.fromRGB", not string.find(source, "Color3.fromRGB", 1, true))
	end
end
