-- Mastery (R-0048 P3): the level curve, XP from a finish, the daily XP ceiling, the prestige list and the guarantees that it pays
-- no tickets and touches no aura (AC1, AC2, AC2b, AC3, AC5 of docs/cards/progression-without-a-wall.md).

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Rules = t.load("src/shared/MasteryRules.luau")
	local Aura = t.load("src/shared/MasteryAura.luau")
	local AuraTitles = t.load("src/shared/AuraTitles.luau")
	local Registry = t.load("src/shared/GameRegistry.luau")
	local M = Config.Mastery
	local DAY = 20000

	-- Levels (AC2) --------------------------------------------------------------------------------------------------------------
	t.equal("level 1 costs 100", Rules.levelCost(1), 100)
	t.equal("level 2 costs 150", Rules.levelCost(2), 150)
	t.equal("level 10 costs 550", Rules.levelCost(10), 550)
	t.equal("level 11 costs the 600 maximum", Rules.levelCost(11), 600)
	t.equal("level 99 costs the 600 maximum", Rules.levelCost(99), 600)
	t.equal("level 3 needs 450 XP in all", Rules.cumulative(3), 450)
	t.equal("level 10 needs 3,250 XP", Rules.cumulative(10), 3250)
	t.equal("level 20 needs 9,250 XP", Rules.cumulative(20), 9250)
	t.equal("level 35 needs 18,250 XP", Rules.cumulative(35), 18250)
	t.equal("level 50 needs 27,250 XP", Rules.cumulative(50), 27250)
	t.equal("level 0 needs nothing", Rules.cumulative(0), 0)
	do
		-- cumulative and progress agree with a plain loop, for every level up to 300 (there is no top level).
		local sum = 0
		for n = 1, 300 do
			sum += Rules.levelCost(n)
			t.check("cumulative(" .. n .. ") is the sum of the costs", Rules.cumulative(n) == sum)
			t.check("the XP for level " .. n .. " is level " .. n, Rules.level(sum) == n)
			t.check("one XP less is level " .. (n - 1), Rules.level(sum - 1) == n - 1)
		end
		local p = Rules.progress(450 + 75)
		t.check("progress inside level 4 (cost 250)", p.level == 3 and p.into == 75 and p.cost == 250 and p.toNext == 175 and p.fraction == 0.3)
		t.equal("a new player is level 0", Rules.level(0), 0)
		t.equal("a huge XP is a finite level", Rules.level(1e12) > 1000, true)
		t.equal("NaN XP is level 0", Rules.level(0 / 0), 0)
		t.equal("negative XP is level 0", Rules.level(-50), 0)
	end

	-- XP from a finish (AC1) ----------------------------------------------------------------------------------------------------
	t.equal("a 60 s finish is 10 XP", Rules.baseXp({ outcome = "done", seconds = 60 }), 10)
	t.equal("a 15 s finish is 2 XP (the shortest that counts)", Rules.baseXp({ outcome = "done", seconds = 15 }), 2)
	t.equal("a 14 s finish counts for nothing", Rules.baseXp({ outcome = "done", seconds = 14 }), 0)
	t.equal("a 600 s finish is 100 XP", Rules.baseXp({ outcome = "done", seconds = 600 }), 100)
	t.equal("minutes past 600 s are not counted", Rules.baseXp({ outcome = "done", seconds = 6000 }), 100)
	t.equal("a win adds 5", Rules.baseXp({ outcome = "win", seconds = 60, bonus = true }), 15)
	t.equal("a loss pays the minutes only", Rules.baseXp({ outcome = "loss", seconds = 60 }), 10)
	for _, outcome in { "forfeit", "forfeitWin", "left", "dnf", "nonsense" } do
		t.equal(outcome .. " earns no XP", Rules.baseXp({ outcome = outcome, seconds = 300, bonus = true }), 0)
	end
	t.equal("a missing info earns nothing", Rules.baseXp(nil), 0)
	t.equal("NaN seconds earn nothing past the bonus", Rules.baseXp({ outcome = "done", seconds = 0 / 0 }) <= M.BonusXp, true)
	t.equal("the same opponent is full XP up to the 5th match", Rules.repeatFactor(5), 1)
	t.equal("and half from the 6th", Rules.repeatFactor(6), 0.5)
	t.equal("a solo game has no opponent, so full XP", Rules.repeatFactor(nil), 1)

	-- Granting XP -----------------------------------------------------------------------------------------------------------------
	do
		local s = Rules.new()
		local g = Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 120 })
		t.equal("a 2 minute run is 20 XP", g.gained, 20)
		t.equal("the track holds it", s.xp.Snake, 20)
		t.equal("and today's total", s.today, 20)
		t.equal("level 0 still", g.level, 0)
		t.check("to next counts down (80 of 100)", g.toNext == 80 and g.fraction == 0.2)
		local up = Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 600 })
		t.check("100 more XP reaches level 1", up.levelUp and up.level == 1 and up.levelBefore == 0)
		t.equal(
			"a repeat finish halves, never to 0 (120 s, 6th match: 20 to 10)",
			Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 120 }, 6).gained,
			10
		)
		t.equal("a tiny finish halved is still 1", Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 15 }, 9).gained, 1)
		t.equal("a finish that does not count changes nothing", Rules.grant(s, DAY, "Snake", { outcome = "forfeit", seconds = 300 }).gained, 0)
		t.check("an unknown track grants nothing", Rules.grant(s, DAY, "NoSuchGame", { outcome = "done", seconds = 300 }) == nil)
		-- R-0077 c1: the five newer games give Mastery XP (10 XP for a 60 s finish).
		for _, id in { "FizzFloat", "MoleMallet", "BottleSplash", "SnackTray", "TowerStack" } do
			t.check(id .. " is a track", Rules.IsTrack[id] == true)
			local fresh = Rules.new()
			local got = Rules.grant(fresh, DAY, id, { outcome = "done", seconds = 60 })
			t.equal(id .. " gives 10 XP for a 60 s finish", got and got.gained, 10)
		end
		-- R-0077 c1: every game in GameRegistry has a track, so a new game cannot be missed. A game with no track goes in noTrack
		-- with a comment saying why. Today none is exempt.
		local noTrack: { [string]: boolean } = {}
		for _, row in Registry.games do
			t.check(row.id .. " has a mastery track", noTrack[row.id] == true or Rules.IsTrack[row.id] == true)
		end
		t.check("tracks stay under the save limit", #Config.Mastery.Tracks <= Config.Mastery.MaxSavedTracks)
	end
	do
		-- Badges, titles and trails fire once, on the finish that reaches them.
		local s = Rules.new()
		s.xp.Checkers = Rules.cumulative(3) - 1
		local g = Rules.grant(s, DAY, "Checkers", { outcome = "win", seconds = 60, bonus = true })
		t.check("level 3 earns the first badge", #g.newBadges == 1 and g.newBadges[1] == 3)
		t.check("and no title yet", #g.newTitles == 0)
		local again = Rules.grant(s, DAY, "Checkers", { outcome = "win", seconds = 60, bonus = true })
		t.check("a badge is not earned twice", #again.newBadges == 0)
		s.xp.Checkers = Rules.cumulative(10) - 1
		local ten = Rules.grant(s, DAY, "Checkers", { outcome = "win", seconds = 60, bonus = true })
		t.check("level 10 earns a badge and the Ace title", ten.newBadges[1] == 10 and ten.newTitles[1] == "Checkers:10")
		t.equal("the title text is fixed developer text", Rules.titleName("Checkers", 10), "Checkers Ace")
		t.equal("a game name with spaces", Rules.titleName("SpellVolley", 50), "Bagel Tennis Master")
		t.check("no title at other levels", Rules.titleName("Checkers", 11) == nil)
	end
	do
		local s = Rules.new()
		for i = 1, 10 do -- the first 10 tracks only, so a new track does not move the totals below
			s.xp[Config.Mastery.Tracks[i]] = Rules.cumulative(2) -- level 2 in each of 10 games = 20 total
		end
		t.equal("total levels add up across games", Rules.totalLevels(s), 20)
		s.xp.Snake = Rules.cumulative(7) - 1 -- total 25 - 2 + 6 = 24
		t.equal("one short of the first trail", Rules.totalLevels(s), 24)
		local g = Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 600 })
		t.check("the 25th total level reaches the first trail", g.total == 25 and g.newTrails[1] == 25)
		t.check("trails read the total", #Rules.trails(24) == 0 and #Rules.trails(25) == 1 and #Rules.trails(60) == 2 and #Rules.trails(120) == 3)
	end

	-- The daily XP ceiling (AC2b) -------------------------------------------------------------------------------------------------
	do
		local s = Rules.new()
		local total, ceilingSeen = 0, false
		for _ = 1, 40 do -- 40 ten-minute finishes: 4,000 XP of base in a day
			local g = Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 600 })
			total += g.gained
			ceilingSeen = ceilingSeen or g.ceiling
		end
		-- 15 full (1,500) then 25 at a quarter (25 each) = 2,125
		t.equal("full rate to the ceiling, a quarter after", total, M.DailyXpFull + 25 * 25)
		t.check("the ceiling was reported", ceilingSeen)
		t.equal("today's XP is what was paid", s.today, total)
		t.check("a finish past the ceiling is never 0", Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 15 }).gained == 1)
		-- A finish that straddles the ceiling splits.
		local edge = Rules.new()
		edge.day, edge.today = DAY, M.DailyXpFull - 20
		local straddle = Rules.grant(edge, DAY, "Snake", { outcome = "done", seconds = 600 })
		t.equal("20 at full rate, the other 80 at a quarter", straddle.gained, 20 + 20)
		-- A new UTC day starts over.
		local next = Rules.grant(s, DAY + 1, "Snake", { outcome = "done", seconds = 600 })
		t.equal("the next UTC day pays full again", next.gained, 100)
		t.equal("and today's total starts over", s.today, 100)
		-- An idle or scripted account reaches level 50 in 1.9 days without a ceiling (27,250 XP at 14,400 base a day); the ceiling
		-- and the quarter rate make it about 6. The owner may want a lower factor, or input counts (economy report finding 2).
		local day = M.DailyXpFull + math.floor((24 * 60 * 10 - M.DailyXpFull) * M.DailyXpFactor)
		local days = math.ceil(Rules.cumulative(50) / day)
		t.check("level 50 takes a script round the clock at least 5 days, not 1.9 (" .. days .. ")", days >= 5)
		-- An honest 2 hours a day (1,200 XP) stays under the ceiling.
		t.check("two honest hours a day stay under the ceiling", 120 * M.XpPerMinute <= M.DailyXpFull)
	end
	do
		local s = Rules.new()
		s.day, s.today = DAY - 3, 99999
		t.equal("an old day's total never limits today", Rules.grant(s, DAY, "Snake", { outcome = "done", seconds = 60 }).gained, 10)
	end

	-- Saved state (damage) --------------------------------------------------------------------------------------------------------
	do
		local clean = Rules.sanitize({
			xp = { Snake = 99.9, Bogus = 5, Checkers = -3, Mancala = 0 / 0, SnackDrop = math.huge, BasketToss = 1e15 },
			day = "x",
			today = -4,
		})
		t.equal("XP is whole", clean.xp.Snake, 99)
		t.equal("a track this build does not know is kept (a newer build's game survives an older server)", clean.xp.Bogus, 5)
		t.check(
			"odd or over-long keys are dropped",
			Rules.sanitize({ xp = { ["bad key"] = 5, [string.rep("x", 30)] = 5 } }).xp["bad key"] == nil
				and next(Rules.sanitize({ xp = { [string.rep("x", 30)] = 5 } }).xp) == nil
		)
		do
			local crowd = { Snake = 10 }
			for i = 1, 40 do
				crowd["Aaa" .. i] = 5 -- sorts before "Snake"
			end
			t.equal("a real track is kept even among a crowd of odd keys", Rules.sanitize({ xp = crowd }).xp.Snake, 10)
		end
		t.check(
			"an unknown track is not a track here",
			not Rules.IsTrack.Bogus and Rules.grant(Rules.new(), DAY, "Bogus", { outcome = "done", seconds = 60 }) == nil
		)
		t.check("negative, NaN and infinite XP are dropped", clean.xp.Checkers == nil and clean.xp.Mancala == nil and clean.xp.SnackDrop == nil)
		t.equal("an absurd XP is capped", clean.xp.BasketToss, M.MaxXp)
		t.check("a bad day and today's XP are 0", clean.day == 0 and clean.today == 0)
		t.equal("not a table is a new state", Rules.sanitize("x").today, 0)
		t.equal("nil is a new state", next(Rules.sanitize(nil).xp), nil)
	end

	-- The prestige list: one source, aura rungs included (AC5) ---------------------------------------------------------------------
	do
		local aura = Aura.track(1000) -- rungs at 200, 400, 800 reached (R-0067 ladder)
		t.equal("the Aura track has the ladder's rungs", #aura.rungs, #AuraTitles.Rungs)
		t.equal("three rungs reached at 1,000", aura.level, 3)
		for i, rung in AuraTitles.Rungs do
			t.check("aura rung " .. i .. " keeps its name and threshold", aura.rungs[i].name == rung.name and aura.rungs[i].at == rung.at)
		end
		t.equal("the progress is the title ladder's own", aura.fraction, AuraTitles.progress(1000))
		t.equal("below the first rung nothing is reached", Aura.track(100).level, 0)
		t.equal("a bad value reads as none", Aura.track(0 / 0).level, 0)
		local s = Rules.new()
		s.xp.Snake = Rules.cumulative(10)
		local titles = Rules.titles(s, aura)
		local ids = {}
		for _, title in titles do
			ids[title.id] = title.name
		end
		t.equal("the Snake Ace title is listed", ids["Snake:10"], "Snake Ace")
		t.equal("the aura rungs are listed from the same call", ids["Aura:1"], AuraTitles.Rungs[1].name)
		t.check("an unreached aura rung is not", ids["Aura:4"] == nil)
		t.equal("a shown game title resolves", Rules.shownTitle(s, "Snake:10", aura), "Snake Ace")
		t.equal("a shown aura title resolves", Rules.shownTitle(s, "Aura:3", aura), AuraTitles.Rungs[3].name)
		t.check("a title that is not earned shows nothing", Rules.shownTitle(s, "Snake:50", aura) == nil and Rules.shownTitle(s, "Aura:9", aura) == nil)
		t.check(
			"a forged id shows nothing",
			Rules.shownTitle(s, "x", aura) == nil and Rules.shownTitle(s, 5, aura) == nil and Rules.shownTitle(s, nil, aura) == nil
		)
		t.check("an empty id may always be set (clears)", Rules.canShow(s, "", aura))
		t.check("an earned id may be set, an unearned one not", Rules.canShow(s, "Snake:10", aura) and not Rules.canShow(s, "Mancala:10", aura))
		local view = Rules.view(s, DAY, "Snake:10", aura)
		t.equal("the view has a row per game", #view.rows, #Config.Mastery.Tracks)
		t.equal("the view carries the shown title", view.titleShown, "Snake:10")
		t.equal("a title no longer earned is dropped from the view", Rules.view(s, DAY, "Mancala:10", aura).titleShown, "")
		t.check("today's XP is shown only for today", Rules.view({ xp = {}, day = DAY - 1, today = 300 }, DAY, "", nil).todayXp == 0)
		t.equal("the view's ceiling is the config", view.ceiling, M.DailyXpFull)
		t.equal("the view carries the aura track", view.aura, aura)
	end
	-- The aura plate shows no Mastery title: the plate reads AuraTitles only (decision 9).
	do
		local tags = fs.readFile("src/client/AuraTags.luau")
		t.check("the aura plate does not read Mastery", tags:find("Mastery", 1, true) == nil)
		local service = fs.readFile("src/server/AuraService.luau")
		t.check("AuraService does not read Mastery", service:find("Mastery", 1, true) == nil)
		local mog = fs.readFile("src/server/MogService.luau")
		t.check("MogService does not read Mastery", mog:find("Mastery", 1, true) == nil)
	end

	-- Mastery pays no tickets and touches no aura (AC3): a source scan of every Mastery file ---------------------------------------
	do
		local forbidden = {
			"addTickets",
			"TicketService",
			"TicketWallet",
			"AuraLedger",
			"AuraRules",
			"AuraService",
			"MogService",
			"auraPassive",
			".auraBest =",
			".flex",
			"flex =",
			"boostUntil",
			"ShopService",
		}
		for _, path in { "src/shared/MasteryRules.luau", "src/shared/MasteryAura.luau" } do
			local source = fs.readFile(path):gsub("%-%-[^\n]*", "") -- comments may name them
			for _, word in forbidden do
				t.check(path .. " never mentions " .. word, source:find(word, 1, true) == nil)
			end
		end
	end
end
