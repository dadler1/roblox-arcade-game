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
		t.equal(label .. ": the bar is the readout's width and height", bar.size, readout.stubSize)
		t.equal(label .. ": left edges equal", bar.pos.X, readout.pos.X)
		t.equal(label .. ": top is the readout's bottom plus 8", bar.pos.Y, readout.pos.Y + readout.stubSize.Y + Config.UIKit.PoolBar.gap)
		t.check(label .. ": clear of the plus box", bar.pos.Y >= readout.bottom + 8 and bar.pos.X + bar.size.X <= readout.right)
		t.equal(label .. ": the aura slot is 8 under the bar", readout.chipPos.Y, bar.bottom + Config.Doors.ChipGap)
		t.check(
			label .. ": icon and track are centred on the bar's axis",
			bar.icon.y * 2 + bar.icon.size == bar.size.Y and bar.track.y * 2 + bar.track.h == bar.size.Y
		)
		t.check(
			label .. ": the track is clear of the icon and inside the box",
			bar.track.x >= bar.icon.x + bar.icon.size + 4 and bar.track.x + bar.track.w <= bar.size.X
		)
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

	-- The tiles and the card ---------------------------------------------------------------------------------------------------
	local tiles = Layout.tiles({ Snake = 20, BasketToss = 7, MountainRacersPractice = 10 })
	t.equal("one tile per cabinet", #tiles, 5)
	t.check("a game that used its share is half", tiles[1].half and not tiles[3].half and tiles[5].half and not tiles[2].half)
	t.equal("no data means every tile is full rate", #Layout.tiles(nil), 5)
	for _, tile in Layout.tiles(nil) do
		t.check(tile.game .. " has a share in the config", Config.Payouts.ArcadePool.Share[tile.game] ~= nil)
	end
	for _, dev in { { "phone landscape", V2.new(750, 323) }, { "phone portrait", V2.new(401, 720) }, { "tablet", V2.new(1375, 974) } } do
		local card = Layout.card(dev[2])
		t.check(dev[1] .. ": the card fits the safe area", card.wanted <= dev[2].Y - 32 and card.w <= dev[2].X - 16)
		t.check(dev[1] .. ": the tiles fit the rows", card.columns * card.rows >= 5)
	end
	t.equal("the phone landscape card is 3 columns", Layout.card(V2.new(750, 323)).columns, 3)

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
