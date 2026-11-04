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

	-- A number short enough for a small box (K0-f).
	t.equal("999 stays whole", ArcadeKit.formatShort(999), "999")
	t.equal("99,999 stays whole", ArcadeKit.formatShort(99999), "99,999")
	t.equal("123,456 is 123K", ArcadeKit.formatShort(123456), "123K")
	t.equal("999,999 never rounds up", ArcadeKit.formatShort(999999), "999K")
	t.equal("1,234,567 is 1.2M", ArcadeKit.formatShort(1234567), "1.2M")
	t.equal("2,000,000 is 2M", ArcadeKit.formatShort(2000000), "2M")
	t.equal("zero", ArcadeKit.formatShort(0), "0")
	t.equal("exactly one million is 1M", ArcadeKit.formatShort(1000000), "1M")
	t.equal("a negative keeps its sign and its commas", ArcadeKit.formatShort(-1234), "-1,234")
	t.equal("a billion is capped, not 1000M", ArcadeKit.formatShort(1000000000), "999M+")
	t.equal("999,999,999 is 999.9M", ArcadeKit.formatShort(999999999), "999.9M")

	-- A ticket stub's value fits its box at 16 px or more and keeps 2 px clear of the perforation, for the worst values of
	-- each stub (the HUD's, the plate's and the results card's), with and without the shop tear-off end.
	do
		local kit = Config.UIKit
		local function commas(n: number): string
			local out = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
			return (out:gsub("^,", ""))
		end
		local cases = {
			{ "hud", "", { 0, 2120, 12450, 99999, 123456, 1234567 } },
			{ "title", "", { 0, 2120, 99999, 1234567 } },
			{ "mini", "", { 0, 250, 99999 } },
			{ "big", "+", { 0, 7, 1234, 12345, 123456, 1234567 } },
		}
		for _, case in cases do
			local name, prefix, values = case[1], case[2], case[3]
			local s = kit.Stubs[name]
			local style = if name == "big" then "gold" else "chip"
			for _, tearOff in { false, true } do
				if style == "chip" and tearOff then
					continue -- the capsule has no tear-off end
				end
				local clear = ArcadeKit.stubGeometry(s, style, tearOff).box - 2
				local floor = if style == "chip" then kit.StubReadable else kit.MinText
				for _, n in values do
					local text = prefix .. commas(n)
					local size, fits = ArcadeKit.stubFontSize(text, clear, s.font, floor)
					if not fits then
						text = prefix .. ArcadeKit.formatShort(n, 10000)
						size, fits = ArcadeKit.stubFontSize(text, clear, s.font, kit.MinText)
						if not fits then
							text = prefix .. ArcadeKit.formatShort(n, 10000, true)
							size, fits = ArcadeKit.stubFontSize(text, clear, s.font, kit.MinText)
						end
					end
					t.check(
						("%s stub (tear-off %s) shows %s at %d px within %d px"):format(name, tostring(tearOff), text, size, clear),
						fits and size >= kit.MinText
					)
				end
			end
		end
		-- With the tear-off end only the very largest values need the short form; the plain stub shows 99,999 whole.
		local s = kit.Stubs.title
		local clear = ArcadeKit.stubGeometry(s, "chip", false).box - 2
		local _, fits = ArcadeKit.stubFontSize("99,999", clear, s.font, kit.MinText)
		t.check("the title stub shows 99,999 whole", fits)
		t.equal("a small box shortens from 10,000", ArcadeKit.formatShort(99999, 10000), "99.9K")
		t.equal("12,450 shortens to 12.4K", ArcadeKit.formatShort(12450, 10000), "12.4K")
		t.equal("10,000 is 10K", ArcadeKit.formatShort(10000, 10000), "10K")
	end

	-- Kit code never invents colours: they come from UI.Colors and UI.PlaceColors.
	for _, path in { "src/client/UIArcade.luau", "src/client/UIKitGallery.luau", "src/shared/ArcadeKit.luau" } do
		local source = fs.readFile(path)
		t.check(path .. " has no Color3.fromRGB", not string.find(source, "Color3.fromRGB", 1, true))
	end
end
