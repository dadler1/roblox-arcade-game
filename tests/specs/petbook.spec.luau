-- The Pet Book (card pet-book, R-0070): the pure rules (sections, counts from the Catalog, where a pet comes from, new pets, lazy rows,
-- the fixed canvas, what a tap does, the section kept, the empty line, the loading phase), the aura number on a card, the card's
-- budget, and a source scan of the window: no Robux, shop, purchase, "limited" or timer word, no literal 58 or 148.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local PetBook = t.load("src/shared/PetBook.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")
	local AuraRules = t.load("src/shared/AuraRules.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local P = Config.PetBook

	local function listed()
		local out = {}
		for _, item in Catalog.Items do
			if item.kind == "Pet" and not item.retired then
				table.insert(out, item)
			end
		end
		return out
	end
	local function ids(list)
		local out = {}
		for _, e in list do
			table.insert(out, (e.item or e).id)
		end
		return out
	end

	t.test("AC2: the four rarity sections list every listed pet once, in Catalog order, and no other item", function()
		local seen, total = {}, 0
		for _, rarity in Config.Rarities do
			local entries = PetBook.entries(Catalog.Items, {}, rarity, nil)
			local lastIndex = 0
			for _, e in entries do
				t.equal(e.item.id .. " is a pet", e.item.kind, "Pet")
				t.check(e.item.id .. " is not retired", e.item.retired ~= true)
				t.check(e.item.id .. " is in one section only", not seen[e.item.id])
				seen[e.item.id] = true
				total += 1
				local at = table.find(Catalog.Items, e.item) or 0
				t.check(e.item.id .. " keeps Catalog order", at > lastIndex)
				lastIndex = at
			end
		end
		t.equal("the sections add up to every listed pet", total, #listed())
		for _, item in listed() do
			t.check(item.id .. " is in a section", seen[item.id] == true)
		end
	end)

	t.test("AC3: the total is the Catalog's count of pets that are not retired", function()
		t.equal("total", PetBook.total(Catalog.Items), #listed())
		local counts = PetBook.counts(Catalog.Items, {})
		t.equal("counts.total", counts.total, #listed())
		local sum = 0
		for _, rarity in Config.Rarities do
			sum += counts.rarity[rarity].total
		end
		t.equal("the rail's totals add up to T", sum, counts.total)
		t.equal("the header words", PetBook.headerText(12, counts.total), ("12 of %d"):format(counts.total))
		-- a retired item is in no count
		local inv = { BigWave = true }
		for _, item in Catalog.Items do
			if item.retired then
				inv[item.id] = true
			end
		end
		t.equal("owning retired items adds nothing", PetBook.counts(Catalog.Items, inv).owned, 0)
	end)

	t.test("counts: owned adds up (N of T equals the Mine count and the rarity sums)", function()
		local inv, n = {}, 0
		for i, item in listed() do
			if i % 3 == 0 then
				inv[item.id] = true
				n += 1
			end
		end
		local c = PetBook.counts(Catalog.Items, inv)
		t.equal("owned", c.owned, n)
		t.equal("mine", c.mine, n)
		local sum = 0
		for _, rarity in Config.Rarities do
			sum += c.rarity[rarity].owned
		end
		t.equal("rarity owned adds up", sum, n)
		t.equal("Mine lists the owned pets only", #PetBook.entries(Catalog.Items, inv, "Mine", nil), n)
	end)

	t.test("Mine: the worn pet first, then the rarest, then by name", function()
		local inv = {}
		for _, item in listed() do
			inv[item.id] = true
		end
		local worn = listed()[1]
		for _, item in listed() do
			if item.rarity == "Common" then
				worn = item
			end
		end
		local mine = PetBook.entries(Catalog.Items, inv, "Mine", worn.id)
		t.equal("worn first", mine[1].item.id, worn.id)
		local rank = function(r)
			return table.find(Config.Rarities, r)
		end
		for i = 3, #mine do
			local a, b = mine[i - 1].item, mine[i].item
			t.check(
				"rarest first, then by name (" .. a.id .. ", " .. b.id .. ")",
				rank(a.rarity) > rank(b.rarity) or (a.rarity == b.rarity and a.name <= b.name)
			)
		end
	end)

	t.test("AC6: sourceOf, for every Catalog pet and for fixtures", function()
		local words = { starter = true, season = true, wheels = true, unknown = true }
		for _, item in listed() do
			local key = PetBook.sourceOf(item)
			t.check(item.id .. " has a source key (" .. key .. ")", words[key] == true)
			if item.starter then
				t.equal(item.id .. " is the free pet", key, "starter")
			elseif item.test then
				t.equal(item.id .. " is a test pet", key, "unknown")
			elseif item.season == nil then
				t.equal(item.id .. " drops from the wheels", key, "wheels")
			end
		end
		local cfg = {
			Season = { id = "S1", name = "Season 1 Wheel", Open = false },
			Wheels = { { odds = { Common = 70, Rare = 30, Epic = 0 } } },
			PetBook = P,
		}
		t.equal("a closed-season pet", PetBook.sourceOf({ kind = "Pet", rarity = "Rare", season = "S1" }, cfg), "unknown")
		cfg.Season.Open = true
		t.equal("an open-season pet", PetBook.sourceOf({ kind = "Pet", rarity = "Rare", season = "S1" }, cfg), "season")
		t.equal("another season's pet", PetBook.sourceOf({ kind = "Pet", rarity = "Rare", season = "S0" }, cfg), "unknown")
		t.equal("a pet of a tier no wheel gives", PetBook.sourceOf({ kind = "Pet", rarity = "Epic" }, cfg), "unknown")
		t.equal("a pet of a tier a wheel gives", PetBook.sourceOf({ kind = "Pet", rarity = "Rare" }, cfg), "wheels")
		t.equal("a test pet", PetBook.sourceOf({ kind = "Pet", rarity = "Rare", test = true }, cfg), "unknown")
		t.equal("the starter pet", PetBook.sourceOf({ kind = "Pet", rarity = "Common", starter = true }, cfg), "starter")
		t.equal("a retired item", PetBook.sourceOf({ kind = "Hat", rarity = "Rare", retired = true }, cfg), "unknown")
		t.equal("the wheels word comes from Config", PetBook.sourceWord("wheels"), P.SourceWords.wheels)
		t.equal("the starter word", PetBook.sourceWord("starter"), P.SourceWords.starter)
		t.equal("the unknown mark", PetBook.sourceWord("unknown"), "?")
		t.equal("the season word is the season's name", PetBook.sourceWord("season", cfg), "Season 1 Wheel")
	end)

	t.test("AC7: tapAction", function()
		t.equal("owned, not worn", PetBook.tapAction(true, false, false), "equip")
		t.equal("worn", PetBook.tapAction(true, true, false), "unequip")
		t.equal("not owned", PetBook.tapAction(false, false, false), "none")
		t.equal("pending owned", PetBook.tapAction(true, false, true), "wait")
		t.equal("pending worn", PetBook.tapAction(true, true, true), "wait")
		t.equal("pending dark", PetBook.tapAction(false, false, true), "wait")
	end)

	t.test("AC8: the number on a card is AuraRules.petRate, from Config.Aura.Passive, for every pet", function()
		for _, item in listed() do
			local want = Config.Aura.Passive.Pet[item.rarity] * 60 / Config.Aura.Passive.TickSeconds
			t.check(item.id .. " rate", math.abs(AuraRules.petRate(item.rarity) - want) < 1e-9)
		end
		t.equal("unknown tier", AuraRules.petRate("Mythic"), 0)
		t.equal("nil tier", AuraRules.petRate(nil), 0)
		t.equal("one decimal and a unit", PetBook.rateText(AuraRules.petRate("Epic")), "1.2/min")
		t.equal("Common", PetBook.rateText(AuraRules.petRate("Common")), "0.8/min")
	end)

	t.test("AC11: canvasHeight and visibleRange edges", function()
		local rowH = P.CardHeight + P.Gap
		t.equal("0 cards", PetBook.canvasHeight(0, 5), 0)
		t.equal("1 card", PetBook.canvasHeight(1, 5), P.CardHeight)
		t.equal("5 cards, one row", PetBook.canvasHeight(5, 5), P.CardHeight)
		t.equal("6 cards, a partial last row", PetBook.canvasHeight(6, 5), 2 * P.CardHeight + P.Gap)
		t.equal("rows x 136 + (rows - 1) x 8", PetBook.canvasHeight(52, 5), 11 * P.CardHeight + 10 * P.Gap)
		local a, b = PetBook.visibleRange(0, 5, 0, 289)
		t.check("0 cards: an empty range", a == 1 and b == 0)
		a, b = PetBook.visibleRange(1, 5, 0, 289)
		t.check("1 card", a == 1 and b == 1)
		a, b = PetBook.visibleRange(52, 5, 0, 289)
		t.equal("top: first", a, 1)
		-- 289 px shows 3 rows (0 to 289 of rows 144 px: rows 1 to 3), plus 1 row of overscan
		t.equal("top: last is the fourth row", b, 20)
		t.check("at most the icon budget on open at 750x381", b - a + 1 <= P.IconBudgetPhone)
		local maxY = PetBook.canvasHeight(52, 5) - 289
		a, b = PetBook.visibleRange(52, 5, maxY, 289)
		t.equal("bottom: the last card is in range", b, 52)
		t.check("bottom: the first row is in range of the bottom", a > 1)
		a, b = PetBook.visibleRange(52, 5, 2 * rowH, 289)
		t.check("mid scroll stays within the budget (" .. b - a + 1 .. ")", b - a + 1 <= P.IconBudgetPhone)
		a, b = PetBook.visibleRange(7, 5, 5000, 289)
		t.equal("scrolled past the end clamps to the last card", b, 7)
		a, b = PetBook.visibleRange(52, 5, -50, 289)
		t.equal("scrolled above the top clamps", a, 1)
	end)

	t.test("AC15: newIds returns only ids added after the first push", function()
		local items = Catalog.Items
		local pets = listed()
		local a, b = pets[1].id, pets[2].id
		t.equal("the first push marks nothing", #PetBook.newIds(nil, { [a] = true, [b] = true }, items), 0)
		t.equal("no change, nothing new", #PetBook.newIds({ [a] = true }, { [a] = true }, items), 0)
		local got = PetBook.newIds({ [a] = true }, { [a] = true, [b] = true }, items)
		t.equal("one new id", #got, 1)
		t.equal("it is the new pet", got[1], b)
		t.equal("a retired item is not new", #PetBook.newIds({}, { BigWave = true }, items), 0)
		t.equal("a pet that left is not new", #PetBook.newIds({ [a] = true, [b] = true }, { [a] = true }, items), 0)
	end)

	t.test("AC4: the section kept, and the first open", function()
		t.equal("a remembered section", PetBook.clean("Epic", 1), "Epic")
		t.equal("an unknown section", PetBook.clean("Hats", 1), "Common")
		t.equal("first open with more than the starter", PetBook.clean(nil, 3), "Mine")
		t.equal("first open with only the starter", PetBook.clean(nil, 1), "Common")
		t.equal("five sections", #PetBook.Sections, 5)
		t.equal("the rail words", table.concat(PetBook.Sections, ","), "Mine,Common,Rare,Epic,Legendary")
	end)

	t.test("AC13 and AC14: loading and empty", function()
		t.equal("before the first push", PetBook.phase(false), "loading")
		t.equal("after it", PetBook.phase(true), "ready")
		local copy = PetBook.emptyCopy("Mine", 0)
		t.check("an empty Mine has one line and a button", copy ~= nil and copy.line == P.EmptyLine and copy.button == P.EmptyButton)
		t.equal("a Mine with a pet has none", PetBook.emptyCopy("Mine", 1), nil)
		t.equal("a rarity section has none", PetBook.emptyCopy("Rare", 0), nil)
	end)

	t.test("the card budget: instances of the most complex card are at most Config.PetBook.InstancesPerCard", function()
		local Gems = t.load("src/client/PetBookGems.luau")
		-- owned: card + corner + stroke, art + corner, name, rate, flame + corner = 9 plus the gem
		local owned = 9
		-- dark: card + corner + stroke, art + corner, source mark + corner + stroke + one of (gradient or "?") = 9 plus the gem
		local dark = 9
		for _, rarity in Config.Rarities do
			t.check(rarity .. " owned card", owned + Gems.Parts[rarity] <= P.InstancesPerCard)
			t.check(rarity .. " dark card", dark + Gems.Parts[rarity] <= P.InstancesPerCard)
		end
	end)

	t.test("UI7: the dark shape reads against the card face at 3:1", function()
		local face = Palette.Violet:Lerp(Palette.Text, P.SlotLift)
		t.check("Ink on the slot face", Palette.contrast(Palette.Ink, face) >= 3)
	end)

	t.test("the card is the layout's height and the aura row, name and art fill it", function()
		t.equal("4 + art + name + rate + 4", 4 + P.ArtSize + P.NameHeight + P.RateHeight + 4, P.CardHeight)
	end)

	t.test("AC16 and AC3: a source scan of the Pet Book code", function()
		local function strip(text)
			return (text:gsub("%-%-[^\n]*", ""))
		end
		local files = {
			"src/shared/PetBook.luau",
			"src/client/PetBookGems.luau",
			"src/shared/StyleMenuLayout.luau",
		}
		local menus = fs.readFile("src/client/Menus.luau")
		local from = menus:find("function Menus.openCustomize", 1, true)
		local to = menus:find("-- Shop ---", 1, true)
		t.check("the window's code is found", from ~= nil and to ~= nil and to > from)
		local sources = { menus:sub(from, to - 1) }
		for _, path in files do
			table.insert(sources, fs.readFile(path))
		end
		for i, raw in sources do
			local code = strip(raw)
			local lower = code:lower()
			local name = if i == 1 then "the Pet Book window" else files[i - 1]
			for _, word in { "robux", "purchase", "openshop", "marketplace", "limited", "countdown", "expires", "timer", "last chance" } do
				t.check(name .. " has no '" .. word .. "'", not lower:find(word, 1, true))
			end
			t.check(name .. " never opens the shop", not code:find("Menus.openShop", 1, true))
			t.check(name .. " has no literal 58", not code:find("%f[%w]58%f[%W]"))
			t.check(name .. " has no literal 148", not code:find("%f[%w]148%f[%W]"))
			t.check(
				name .. " has no emoji",
				(function()
					for _, codepoint in utf8.codes(code) do
						if codepoint >= 0x2190 and codepoint ~= 0x00B7 and codepoint ~= 0x2026 then
							return false
						end
					end
					return true
				end)()
			)
		end
		local window = sources[1]
		t.check("the window opens the wheel menu from the empty state", window:find("Menus.openWheels()", 1, true) ~= nil)
		t.check("the title is Pet Book", window:find('window("Pet Book"', 1, true) ~= nil)
		t.check("a tap fires Equip", window:find('Net.event("Equip")', 1, true) ~= nil)
		t.check("the dark card's sound is WallBounce, not Denied", window:find('"WallBounce"', 1, true) ~= nil and not window:find('"Denied"', 1, true))
		t.check("it reads the total from the Catalog (counts)", window:find("PetBook.counts(Catalog.Items", 1, true) ~= nil)
	end)

	t.test("AC1c: every pet name fits 2 lines of 88 px at 16 px (em 0.55)", function()
		local em, size = 0.55, Config.UIKit.MinText
		local box = 88
		t.equal("the card name box is the cell less 2 x NamePad", 104 - 2 * P.NamePad, 100)
		local worst, longest = 0, ""
		for _, item in listed() do
			local lines, lineW = 1, nil
			for word in item.name:gmatch("%S+") do
				local w = #word * em * size
				t.check(item.name .. ": the word '" .. word .. "' fits one line", w <= box)
				if lineW == nil then
					lineW = w
				elseif lineW + em * size + w <= box then
					lineW += em * size + w
				else
					lines += 1
					lineW = w
				end
			end
			t.check(item.name .. " needs at most 2 lines (has " .. lines .. ")", lines <= 2)
			if #item.name > worst then
				worst, longest = #item.name, item.name
			end
		end
		t.check("the longest name was seen: " .. longest, worst > 0)
	end)

	t.test("AC1: the door word is Pets", function()
		t.equal("door word", Config.Doors.Words.style, "Pets")
	end)
end
