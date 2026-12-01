-- The earned-today bar and card (R-0048 P4): the numbers that must hold from docs/ui/progression-without-a-wall.md, at the three
-- devices, plus the copy rules (no system or loss words, short).

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Layout = t.load("src/shared/PoolLayout.luau")
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local V2 = t.Vector2
	local DAY = 20000
	local now = DAY * 86400 + 3600

	-- The view ----------------------------------------------------------------------------------------------------------------
	local v = Layout.view({ day = DAY, earned = 45, daily = 90, games = { Snake = 20 } }, now)
	t.check("45 of 90 is half a bar", v.earned == 45 and v.daily == 90 and v.fraction == 0.5 and not v.done)
	t.check("a full day is done", Layout.view({ day = DAY, earned = 90, daily = 90, games = {} }, now).done)
	t.equal("yesterday's pool shows empty today", Layout.view({ day = DAY - 1, earned = 90, daily = 90, games = {} }, now).earned, 0)
	t.check("nothing known shows an empty bar", Layout.view(nil, now).earned == 0 and not Layout.view(nil, now).done)
	t.equal("an over-full number is held at the day's total", Layout.view({ day = DAY, earned = 500, daily = 90 }, now).earned, 90)
	t.equal("NaN earned shows empty", Layout.view({ day = DAY, earned = 0 / 0, daily = 90 }, now).earned, 0)
	t.equal("the daily total is the config's when the server sent none", Layout.view({ day = DAY, earned = 1 }, now).daily, Config.Payouts.ArcadePool.Daily)

	-- The fill (a payout is visible) -----------------------------------------------------------------------------------------
	t.equal("nothing earned is no fill", Layout.fillWidth(0, 90, 88), 0)
	t.equal("a full day fills the track", Layout.fillWidth(90, 90, 88), 88)
	t.equal("one ticket is at least 1 px", Layout.fillWidth(1, 90, 88), 1)
	t.check("a 6-ticket payout moves the bar 5 px or more on the phone track", Layout.fillWidth(6, 90, 88) >= 5)
	t.check(
		"the fill never decreases as tickets are earned",
		(function()
			local last = 0
			for earned = 0, 90 do
				local w = Layout.fillWidth(earned, 90, 88)
				if w < last then
					return false
				end
				last = w
			end
			return true
		end)()
	)

	-- The bar on the HUD at the three devices ------------------------------------------------------------------------------------
	for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
		local label, size = dev[1], dev[2]
		local readout = DoorLayout.readout(size)
		local bar = Layout.bar(size)
		t.equal(
			label .. ": the bar is as wide as the pill and the +, and as tall as the readout",
			bar.size,
			V2.new(readout.right - readout.pos.X, readout.stubSize.Y)
		)
		t.equal(label .. ": left edges equal", bar.pos.X, readout.pos.X)
		t.equal(label .. ": top is the readout's bottom plus 8", bar.pos.Y, readout.pos.Y + readout.stubSize.Y + Config.UIKit.PoolBar.gap)
		t.check(label .. ": clear of the plus box", bar.pos.Y >= readout.bottom + 8 and bar.pos.X + bar.size.X <= readout.right)
		t.equal(label .. ": the aura slot is 8 under the bar", readout.chipPos.Y, bar.bottom + Config.Doors.ChipGap)
		t.check(label .. ": the track is centred on the bar's axis", bar.track.y * 2 + bar.track.h == bar.size.Y)
		t.check(label .. ": the track is inside the box, the same inset each side", bar.track.x * 2 + bar.track.w == bar.size.X and bar.track.x == bar.track.y)
		t.check(label .. ": the icon fits the track's height", bar.icon.size <= bar.track.h)
		t.check(label .. ": a 6-ticket payout is 5 px or more of the track", Layout.fillWidth(6, 90, bar.track.w) >= 5)
		-- No top door sits in the bar's column.
		local present = {}
		for _, id in Config.Doors.Top do
			present[id] = true
		end
		for id, slot in DoorLayout.slots(size, present).slots do
			local clear = slot.pos.X >= bar.pos.X + bar.size.X + 4 or slot.pos.Y >= bar.bottom or slot.pos.Y + slot.size.Y <= bar.pos.Y
			t.check(label .. ": door " .. id .. " clear of the earned-today bar", clear)
		end
	end

	-- The bar carries its words (LB2, studio run 2 finding 4): the bar is a button, and the audit flagged it MAJOR on every screen as a
	-- button with no text or image. The label is "Today 45/90"; its size is the smallest text size or more, fits the track in height,
	-- and its width (0.55 em a letter, a wide estimate) fits the track at the largest count on the three devices.
	do
		t.equal("the bar's words are Today and the count", Layout.barLabel({ earned = 45, daily = 90 }), "Today 45/90")
		t.equal("a day done shows the whole count", Layout.barLabel({ earned = 90, daily = 90 }), "Today 90/90")
		for _, banned in Layout.Banned do
			t.check("the bar's words never use the banned word " .. banned, not Layout.barLabel({ earned = 5, daily = 90 }):lower():find(banned, 1, true))
		end
		local widest = Layout.barLabel({ earned = Config.Payouts.ArcadePool.Daily, daily = Config.Payouts.ArcadePool.Daily })
		for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
			local label, bar = dev[1], Layout.bar(dev[2])
			t.check(label .. ": the bar's words are at least the smallest text size", bar.text >= Config.UIKit.MinText)
			t.check(label .. ": the words fit the track's height (" .. bar.track.h .. " px)", bar.track.h >= bar.text + 4)
			t.check(
				label .. ": the icon and the widest words (" .. widest .. ") fit the track's width",
				bar.icon.size + bar.icon.gap + #widest * 0.55 * bar.text <= bar.track.w
			)
		end
		local source = fs.readFile("src/client/Progress.luau")
		t.check(
			"the HUD bar builds its words and keeps them current",
			source:find("PoolLayout.barLabel(view())", 1, true) ~= nil and source:find("bar.words.Text = PoolLayout.barLabel(v)", 1, true) ~= nil
		)
	end

	-- The tiles and the card ---------------------------------------------------------------------------------------------------
	local tiles = Layout.tiles({ Snake = 20, BasketToss = 7, MountainRacersPractice = 10 })
	t.equal("one tile per cabinet", #tiles, 7)
	t.check("a game that used its share is half", tiles[1].half and not tiles[3].half and tiles[5].half and not tiles[2].half)
	t.equal("no data means every tile is full rate", #Layout.tiles(nil), 7)
	for _, tile in Layout.tiles(nil) do
		t.check(tile.game .. " has a share in the config", Config.Payouts.ArcadePool.Share[tile.game] ~= nil)
	end
	for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
		local card = Layout.card(dev[2])
		t.check(dev[1] .. ": the card fits the safe area", card.wanted <= dev[2].Y - 32 and card.w <= dev[2].X - 16)
		t.check(dev[1] .. ": the tiles fit the rows", card.columns * card.rows >= #Layout.Games)
	end
	t.equal("the phone landscape card is 4 columns (seven tiles)", Layout.card(V2.new(750, 323)).columns, 4)

	-- Fizz Float's tile (R-0048.4, R-0027): the card lists it by its name and reads its share from the config, and a game added to the
	-- shared pool without a tile fails here (the verifier found Fizz Float paying through the pool with no tile).
	t.check("the card lists Fizz Float", table.find(Layout.Games, "FizzFloat") ~= nil)
	t.equal("Fizz Float's tile is named Fizz Float", Layout.GameNames.FizzFloat, "Fizz Float")
	t.equal("Fizz Float's full-rate share is the config's", Config.Payouts.ArcadePool.Share.FizzFloat, 20)
	do
		local fizz = Layout.tiles({ FizzFloat = Config.Payouts.ArcadePool.Share.FizzFloat })
		t.check("Fizz Float's tile turns half at its configured share", fizz[6].game == "FizzFloat" and fizz[6].half)
		local under = Layout.tiles({ FizzFloat = Config.Payouts.ArcadePool.Share.FizzFloat - 1 })
		t.check("and stays full rate one ticket under it", not under[6].half)
		-- Mole Mallet's tile (R-0073) is the seventh, named by the card and turned half at its share of 20
		t.equal("Mole Mallet's tile is named Mole Mallet", Layout.GameNames.MoleMallet, "Mole Mallet")
		local mole = Layout.tiles({ MoleMallet = Config.Payouts.ArcadePool.Share.MoleMallet })
		t.check("Mole Mallet's tile turns half at its configured share", mole[7].game == "MoleMallet" and mole[7].half)
	end
	for game in Config.Payouts.ArcadePool.Share do
		-- CoopPractice (R-0073) is the half-rate side pool of the co-op games: the results note shows it, so it has no tile.
		t.check(game .. " pays through the pool, so the card has a tile for it", game == "CoopPractice" or table.find(Layout.Games, game) ~= nil)
	end
	for _, game in Layout.Games do
		t.check(game .. " has a display name and a share", type(Layout.GameNames[game]) == "string" and Config.Payouts.ArcadePool.Share[game] ~= nil)
	end
	-- Seven tiles (six before Mole Mallet): the exact grid and card numbers on the binding devices (phone landscape 750 x 381 has 323 px usable).
	do
		local land = Layout.card(V2.new(750, 323))
		t.check("phone landscape: 7 tiles in 4 columns make 2 rows of 56 (grid 120)", land.rows == 2 and land.tileH == 56 and land.gridH == 120)
		t.equal("phone landscape: the card wants 284 px", land.wanted, 284)
		t.check("phone landscape: 284 px fits the 323 px usable height with its 16 px margins", land.wanted <= 323 - 32 and land.h == land.wanted)
		local portrait = Layout.card(V2.new(401, 778))
		t.check("phone portrait: 7 tiles in 2 columns make 4 rows (grid 248)", portrait.columns == 2 and portrait.rows == 4 and portrait.gridH == 248)
		t.equal("phone portrait: the card wants 412 px", portrait.wanted, 412)
		t.check("phone portrait: the card fits 778 px", portrait.wanted <= 778 - 32 and portrait.w <= 401 - 16)
	end

	-- The results line ---------------------------------------------------------------------------------------------------------
	t.equal("a finish shows XP, level and how far to the next", Layout.xpLine({ gained = 15, level = 3, toNext = 80 }), "+15 XP \u{B7} Level 3 \u{B7} 80 to go")
	t.equal("a level up shows the new level", Layout.xpLine({ gained = 15, level = 4, levelUp = true, toNext = 200 }), "+15 XP \u{B7} Level 4!")
	t.equal("no XP, no line (a finish is never '+0')", Layout.xpLine({ gained = 0, level = 1 }), nil)
	t.equal("no table, no line", Layout.xpLine(nil), nil)
	t.equal("a bad number, no line", Layout.xpLine({ gained = 0 / 0, level = 1 }), nil)
	t.check("the line never says +0", (Layout.xpLine({ gained = 1, level = 0, toNext = 99 }) or ""):find("+0", 1, true) == nil)
	do
		local line = Layout.xpLine({ gained = 99, level = 120, toNext = 600 }) or ""
		local lowered = " " .. line:lower():gsub("[^%a']", " ") .. " "
		for _, word in Layout.Banned do
			t.check(("the XP line never says %q"):format(word), lowered:find(" " .. word .. " ", 1, true) == nil)
		end
	end

	-- The results card with a Mastery line: some variant of the fallback in client/Results always fits (note + line, line alone, no best).
	do
		local GameLayout = t.load("src/shared/GameLayout.luau")
		for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
			local function lay(noteLines, best)
				return GameLayout.results(
					{ w = dev[2].X, h = dev[2].Y },
					{ gain = 12, noteLines = noteLines, best = best, replay = true, header = true, scale = 1 }
				)
			end
			local fits = lay(2, true).fits or lay(1, true).fits or lay(1, false).fits
			t.check(dev[1] .. ": a results card with a Mastery line fits in one of the three variants", fits)
			t.check(dev[1] .. ": the last variant (the line alone, no best) always fits", lay(1, false).fits)
		end
	end

	-- Copy ---------------------------------------------------------------------------------------------------------------------
	for key, text in Layout.Copy do
		local lower = text:lower()
		for _, word in Layout.Banned do
			-- whole words only: "Today's" is fine, "cap" is not
			local found = (" " .. lower:gsub("[^%a']", " ") .. " "):find(" " .. word .. " ", 1, true)
			t.check(("the copy %s (%q) never says %q"):format(key, text, word), found == nil)
		end
		t.check(("the copy %s is 8 words or fewer"):format(key), select(2, text:gsub("%S+", "")) <= 8)
	end
	t.check("the done message is 5 words", select(2, Layout.Copy.done:gsub("%S+", "")) == 5)
	-- The server's notes match the copy the card relies on.
	local ticketSource = fs.readFile("src/server/TicketService.luau")
	t.check("the server says what the card says when today's tickets are done", ticketSource:find(Layout.Copy.done .. ".", 1, true) ~= nil)
end
