-- Analytics event plan: economy reasons and clamping, onboarding order,
-- playtime buckets, custom event checks, AnalyticsService's limits, and
-- every addTickets call passing a reason.

local fs = require("@lune/fs")

return function(t)
	local AnalyticsEvents = t.load("src/server/AnalyticsEvents.luau")
	local Config = t.load("src/shared/Config.luau")

	-- Economy events.
	do
		local e = AnalyticsEvents.economy(12, 40, AnalyticsEvents.play("Snake"))
		t.equal("payout is a source", e.flow, "Source")
		t.equal("payout amount", e.amount, 12)
		t.equal("payout ending balance", e.endingBalance, 40)
		t.equal("payout type", e.transactionType, "Gameplay")
		t.equal("payout sku", e.sku, "Play_Snake")

		e = AnalyticsEvents.economy(-50, 0, AnalyticsEvents.wheel("Basic"))
		t.equal("spin is a sink", e.flow, "Sink")
		t.equal("sink amount is positive", e.amount, 50)
		t.equal("spin sku", e.sku, "Wheel_Basic")
		t.equal("spin type", e.transactionType, "Shop")

		-- A sink clamped at 0 logs the actual change, which the caller passes.
		e = AnalyticsEvents.economy(-3, 0, AnalyticsEvents.snack("CheesyDiceFries"))
		t.equal("clamped sink logs the actual change", e.amount, 3)

		t.equal("refund type", AnalyticsEvents.economy(15, 65, AnalyticsEvents.refund("Rare")).transactionType, "Refund")
		t.equal("refund sku", AnalyticsEvents.economy(15, 65, AnalyticsEvents.refund("Rare")).sku, "Refund_Rare")
		t.equal("pack type", AnalyticsEvents.economy(100, 137, AnalyticsEvents.purchase("TicketsSmall")).transactionType, "IAP")
		-- Quest tickets (X2) are earned Gameplay tickets with their own SKUs.
		t.equal("daily quest sku", AnalyticsEvents.economy(3, 53, AnalyticsEvents.quest("Daily")).sku, "Quest_Daily")
		t.equal("weekly quest sku", AnalyticsEvents.economy(30, 83, AnalyticsEvents.quest("Weekly")).sku, "Quest_Weekly")
		t.equal("quests are gameplay", AnalyticsEvents.economy(3, 53, AnalyticsEvents.quest("Daily")).transactionType, "Gameplay")
		t.check(
			"quest skus are in the plan",
			table.find(AnalyticsEvents.allSkus(), "Quest_Daily") ~= nil and table.find(AnalyticsEvents.allSkus(), "Quest_Weekly") ~= nil
		)
		t.check("QuestDone is logged with a kind and a bucket", pcall(AnalyticsEvents.custom, "QuestDone", 3, "daily", "scoreTotal", "under20m"))
		t.check("QuestDone takes the weekly kind", pcall(AnalyticsEvents.custom, "QuestDone", 30, "weekly", "weekly", "5hPlus"))
		t.check("QuestDone refuses a name or an unlisted kind", not pcall(AnalyticsEvents.custom, "QuestDone", 3, "daily", "Pixel Pete", "under20m"))
		-- The daily gift (B1b): earned Gameplay tickets with their own SKU, and a step-and-bucket event.
		t.equal("gift sku", AnalyticsEvents.economy(5, 55, AnalyticsEvents.gift("Daily")).sku, "Gift_Daily")
		t.equal("the gift is gameplay", AnalyticsEvents.economy(5, 55, AnalyticsEvents.gift("Daily")).transactionType, "Gameplay")
		t.equal("the gift is a source", AnalyticsEvents.economy(5, 55, AnalyticsEvents.gift("Daily")).flow, "Source")
		t.check("the gift sku is in the plan", table.find(AnalyticsEvents.allSkus(), "Gift_Daily") ~= nil)
		-- Pet Book milestones (R-0084, AC4): earned tickets with the SKU PetBook_<id>
		t.equal("pet book sku", AnalyticsEvents.economy(30, 80, AnalyticsEvents.petBook("m10")).sku, "PetBook_m10")
		t.equal("pet book is gameplay", AnalyticsEvents.petBook("m10").type, "Gameplay")
		t.check("every pet book sku is in the plan", table.find(AnalyticsEvents.allSkus(), "PetBook_m100") ~= nil)
		t.equal("the gift reason is Gameplay", AnalyticsEvents.gift("Daily").type, "Gameplay")
		t.check("DailyGift is logged claimed, with a step and a bucket", pcall(AnalyticsEvents.custom, "DailyGift", 5, "claimed", "3", "under20m"))
		t.check("DailyGift is logged ready with no tickets", pcall(AnalyticsEvents.custom, "DailyGift", 0, "ready", "1", "under20m"))
		t.check("DailyGift takes the last step", pcall(AnalyticsEvents.custom, "DailyGift", 15, "claimed", "7", "5hPlus"))
		t.check("DailyGift refuses a step past the card", not pcall(AnalyticsEvents.custom, "DailyGift", 5, "claimed", "8", "under20m"))
		t.check("DailyGift refuses a name", not pcall(AnalyticsEvents.custom, "DailyGift", 5, "claimed", "Pixel Pete", "under20m"))
		t.check("DailyGift refuses an unlisted kind", not pcall(AnalyticsEvents.custom, "DailyGift", 5, "double", "3", "under20m"))
		-- Aura (card aura-battles): fields are fixed words and a bucket, never an id or a name.
		t.check("AuraTake is logged with an amount, a clip flag and a source", pcall(AnalyticsEvents.custom, "AuraTake", 12, "limited", "regular", "under1h"))
		t.check("AuraTake refuses a name", not pcall(AnalyticsEvents.custom, "AuraTake", 12, "full", "Pixel Pete", "under1h"))
		t.check("AuraPassiveDay is logged with a battles flag", pcall(AnalyticsEvents.custom, "AuraPassiveDay", 100, "capReached", "noBattles", "5hPlus"))
		t.check("AuraPassiveDay refuses an unlisted flag", not pcall(AnalyticsEvents.custom, "AuraPassiveDay", 100, "capReached", "afk", "5hPlus"))
		t.equal("dev grant logs nothing", AnalyticsEvents.economy(500, 537, AnalyticsEvents.Dev), nil)
		t.equal("no change logs nothing", AnalyticsEvents.economy(0, 10, AnalyticsEvents.play("Snake")), nil)
		t.check("missing reason errors", not pcall(AnalyticsEvents.economy, 5, 5, nil))
		t.check("unknown type errors", not pcall(AnalyticsEvents.economy, 5, 5, { type = "Gift" }))
	end

	-- Onboarding order.
	do
		local function names(list)
			local out = {}
			for _, s in list do
				table.insert(out, s.index .. s.name)
			end
			return table.concat(out, ",")
		end
		local state = { logged = 0, seen = {} }
		t.equal("Joined logs step 1", names(AnalyticsEvents.reach(state, "Joined", 10)), "1Joined")
		t.equal("FirstSit logs step 2", names(AnalyticsEvents.reach(state, "FirstSit", 20)), "2FirstSit")
		t.equal("step 4 before 3 waits", names(AnalyticsEvents.reach(state, "FirstMatchFinished", 30)), "")
		t.equal("step 3 then logs 3 and 4", names(AnalyticsEvents.reach(state, "FirstMatchStarted", 40)), "3FirstMatchStarted,4FirstMatchFinished")
		t.equal("a repeated step logs nothing", names(AnalyticsEvents.reach(state, "FirstSit", 50)), "")
		t.equal("CanAffordSpin logs step 5", names(AnalyticsEvents.reach(state, "CanAffordSpin", 60)), "5CanAffordSpin")

		local fresh = {}
		t.equal("missing seen and logged handled", names(AnalyticsEvents.reach(fresh, "Joined", 70)), "1Joined")

		t.equal("a step reports the playtime it was reached", AnalyticsEvents.reach(state, "FirstSpin", 999)[1].at, 999)
		AnalyticsEvents.reach(state, "FirstEquip", 1000)
		t.equal("FirstMogFinished is the last step", AnalyticsEvents.STEPS[#AnalyticsEvents.STEPS], "FirstMogFinished")
		t.equal("FirstMogFinished logs step 8", names(AnalyticsEvents.reach(state, "FirstMogFinished", 1100)), "8FirstMogFinished")
		t.equal("a finished funnel logs nothing more", #AnalyticsEvents.reach(state, "Joined", 2000), 0)
		t.equal("all 8 steps logged", state.logged, 8)

		-- A mog before the first spin keeps its own time and logs once the earlier steps have.
		local earlyMog = { logged = 4, seen = { Joined = 1, FirstSit = 2, FirstMatchStarted = 3, FirstMatchFinished = 4 } }
		t.equal("a first mog before the first spin waits", names(AnalyticsEvents.reach(earlyMog, "FirstMogFinished", 150)), "")
		AnalyticsEvents.reach(earlyMog, "CanAffordSpin", 400)
		AnalyticsEvents.reach(earlyMog, "FirstSpin", 410)
		local later = AnalyticsEvents.reach(earlyMog, "FirstEquip", 420)
		t.equal("the waiting mog logs last", later[#later].name, "FirstMogFinished")
		t.equal("the waiting mog reports when it happened", later[#later].at, 150)
		local _, _, fields = AnalyticsEvents.custom("OnboardingTime", 150, "FirstMogFinished")
		t.equal("the first mog time is allowed in OnboardingTime", fields.CustomField01, "FirstMogFinished")

		local delayed = { logged = 3, seen = { Joined = 1, FirstSit = 2, FirstMatchStarted = 3 } }
		AnalyticsEvents.reach(delayed, "CanAffordSpin", 300)
		local due = AnalyticsEvents.reach(delayed, "FirstMatchFinished", 1800)
		t.equal("held CanAffordSpin reports when it was reached", due[2].at, 300)

		local early = { logged = 2, seen = { Joined = true, FirstSit = true } }
		t.equal("CanAffordSpin before FirstMatchFinished waits", names(AnalyticsEvents.reach(early, "CanAffordSpin", 80)), "")
		AnalyticsEvents.reach(early, "FirstMatchStarted", 90)
		t.equal("logged after FirstMatchFinished", names(AnalyticsEvents.reach(early, "FirstMatchFinished", 100)), "4FirstMatchFinished,5CanAffordSpin")
	end

	-- Playtime buckets.
	t.equal("1199 s", AnalyticsEvents.bucket(1199), "under20m")
	t.equal("1200 s", AnalyticsEvents.bucket(1200), "under1h")
	t.equal("3600 s", AnalyticsEvents.bucket(3600), "under5h")
	t.equal("5 h", AnalyticsEvents.bucket(5 * 3600), "5hPlus")

	-- Custom events.
	do
		local name, value, fields = AnalyticsEvents.custom("MatchFinished", 95, "Checkers", "win", "under20m")
		t.equal("custom name", name, "MatchFinished")
		t.equal("custom value", value, 95)
		t.equal("field 1", fields.CustomField01, "Checkers")
		t.equal("field 3", fields.CustomField03, "under20m")
		local _, one, empty = AnalyticsEvents.custom("WheelPrize", nil)
		t.equal("value defaults to 1", one, 1)
		t.equal("no fields", next(empty), nil)
		local _, _, gap = AnalyticsEvents.custom("MatchStarted", 2, "Snake", nil, "under1h")
		t.equal("a skipped field stays empty", gap.CustomField02, nil)
		t.equal("field after a gap kept", gap.CustomField03, "under1h")
		t.check("unlisted event errors", not pcall(AnalyticsEvents.custom, "PlayerJoined", 1))
		t.check("unlisted field value errors", not pcall(AnalyticsEvents.custom, "MatchFinished", 1, "Checkers", "victory"))
		t.check("names can't go in fields", not pcall(AnalyticsEvents.custom, "WheelPrize", 1, "Basic", "Legendary", "DicePup"))
		-- The seasonal wheel (A3c) logs its prize under the season's id, which is a listed wheel value.
		t.check("a seasonal prize is logged", pcall(AnalyticsEvents.custom, "WheelPrize", 1, Config.Season.id, "Epic", "new"))
		t.check("a pick-meter prize is logged as meter (fair-claws)", pcall(AnalyticsEvents.custom, "WheelPrize", 1, "Basic", "Legendary", "meter"))
		local seasonSpin = AnalyticsEvents.economy(-Config.Season.cost, 0, AnalyticsEvents.wheel(Config.Season.id))
		t.equal("a season spin is a sink of its price", seasonSpin.amount, Config.Season.cost)
		t.equal("a season spin has its own sku", seasonSpin.sku, "Wheel_" .. Config.Season.id)
	end

	-- Live telemetry events (card live-telemetry P1): fixed words only, never a name, an id or free text.
	do
		-- MatchStarted carries the run number in field 2.
		t.check("MatchStarted takes run1", pcall(AnalyticsEvents.custom, "MatchStarted", 1, "Snake", "run1", "under20m"))
		t.check("MatchStarted takes run3plus", pcall(AnalyticsEvents.custom, "MatchStarted", 2, "Checkers", "run3plus", "5hPlus"))
		t.check("MatchStarted refuses run4", not pcall(AnalyticsEvents.custom, "MatchStarted", 1, "Snake", "run4", "under20m"))
		t.check("SessionEnd is logged with minutes, a device and a games word", pcall(AnalyticsEvents.custom, "SessionEnd", 12, "unknown", "g2to4", "under20m"))
		t.check("SessionEnd refuses a game count that is not a word", not pcall(AnalyticsEvents.custom, "SessionEnd", 12, "unknown", "3", "under20m"))
		t.check("SessionEnd refuses a device model", not pcall(AnalyticsEvents.custom, "SessionEnd", 12, "iPhone 15", "g1", "under20m"))
		t.check("PerfPing is logged in a game", pcall(AnalyticsEvents.custom, "PerfPing", 48, "Snake", "unknown", "under80"))
		t.check(
			"PerfPing is logged in the lobby and the mog",
			pcall(AnalyticsEvents.custom, "PerfPing", 90, "lobby", "unknown", "under150")
				and pcall(AnalyticsEvents.custom, "PerfPing", 90, "mog", "unknown", "300plus")
		)
		t.check("PerfPing refuses a name as context", not pcall(AnalyticsEvents.custom, "PerfPing", 48, "Pixel Pete", "unknown", "under80"))
		t.check("PerfPing refuses a UserId", not pcall(AnalyticsEvents.custom, "PerfPing", 48, "lobby", "unknown", "12345"))
		-- The words of every telemetry field are letters and digits and never a bare number (so no id fits).
		for _, name in { "SessionEnd", "PerfPing" } do
			for i, values in AnalyticsEvents.FIELDS[name] do
				for _, v in values do
					t.check(("%s field %d word %s is a fixed word"):format(name, i, v), v:match("^%w+$") ~= nil and v:match("^%d+$") == nil)
				end
			end
		end
		for _, v in AnalyticsEvents.FIELDS.MatchStarted[2] do
			t.check("MatchStarted run word " .. v, v:match("^run%d?%a*$") ~= nil)
		end
		t.check("both events are in the plan", AnalyticsEvents.CUSTOM_EVENTS.SessionEnd == true and AnalyticsEvents.CUSTOM_EVENTS.PerfPing == true)
	end

	-- Mog and tournament events (card 76c422): fixed words, the slot name and the playtime bucket; never a name, an item id or a UserId.
	do
		t.check("TournamentSignup signedUp", pcall(AnalyticsEvents.custom, "TournamentSignup", 1, "signedUp", nil, "under20m"))
		t.check("TournamentSignup withdrew", pcall(AnalyticsEvents.custom, "TournamentSignup", 1, "withdrew", nil, "5hPlus"))
		t.check("TournamentSignup refuses a name", not pcall(AnalyticsEvents.custom, "TournamentSignup", 1, "Pixel Pete", nil, "under20m"))
		t.check("MogStarted casual new", pcall(AnalyticsEvents.custom, "MogStarted", 1, "casual", "new", "under1h"))
		t.check("MogStarted tournament rematch", pcall(AnalyticsEvents.custom, "MogStarted", 1, "tournament", "rematch", "under1h"))
		t.check("MogStarted refuses an unlisted kind", not pcall(AnalyticsEvents.custom, "MogStarted", 1, "duel", "new", "under1h"))
		t.check("MogFinished win", pcall(AnalyticsEvents.custom, "MogFinished", 40, "regular", "win", "under5h"))
		t.check("MogFinished noResult", pcall(AnalyticsEvents.custom, "MogFinished", 5, "casual", "noResult", "under5h"))
		t.check("MogFinished refuses an opponent id", not pcall(AnalyticsEvents.custom, "MogFinished", 40, "casual", "12345", "under5h"))
		t.check("MogRematch timeout", pcall(AnalyticsEvents.custom, "MogRematch", 1, "timeout", nil, "under20m"))
		t.check("MogRematch refuses an unlisted answer", not pcall(AnalyticsEvents.custom, "MogRematch", 1, "maybe", nil, "under20m"))
		t.check(
			"MogMoveSet takes every slot",
			pcall(AnalyticsEvents.custom, "MogMoveSet", 1, "Signature", "set", "under20m")
				and pcall(AnalyticsEvents.custom, "MogMoveSet", 1, "Aura", "cleared", "under20m")
		)
		t.check("MogMoveSet refuses an item id", not pcall(AnalyticsEvents.custom, "MogMoveSet", 1, "BigWave", "set", "under20m"))
		t.check("ArenaVisit takes a bucket", pcall(AnalyticsEvents.custom, "ArenaVisit", 1, "under20m"))
		t.check("ArenaVisit refuses a name", not pcall(AnalyticsEvents.custom, "ArenaVisit", 1, "Ann"))
		for _, name in { "TournamentSignup", "MogStarted", "MogFinished", "MogRematch", "MogMoveSet", "ArenaVisit" } do
			t.check(name .. " is in the plan", AnalyticsEvents.CUSTOM_EVENTS[name] == true and AnalyticsEvents.FIELDS[name] ~= nil)
		end
	end

	-- AnalyticsService limits.
	do
		local skus = AnalyticsEvents.allSkus()
		t.check(("SKUs within 100 (%d)"):format(#skus), #skus <= 100)
		local seen = {}
		for _, sku in skus do
			t.check("unique sku " .. sku, not seen[sku])
			seen[sku] = true
		end
		local types = 0
		for _ in AnalyticsEvents.TRANSACTION_TYPES do
			types += 1
		end
		t.check("transaction types within 20", types <= 20)
		local names, combos = 0, 0
		for name in AnalyticsEvents.CUSTOM_EVENTS do
			names += 1
			local n = 1
			for i = 1, 3 do
				local values = AnalyticsEvents.FIELDS[name][i]
				n *= if values then #values else 1
			end
			combos += n
		end
		t.check("custom event names within 100", names <= 100)
		t.check(("field combinations within 8,000 (%d)"):format(combos), combos <= 8000)
		t.check("onboarding steps within 100", #AnalyticsEvents.STEPS <= 100)
		t.equal("playtime bucket limits", #Config.Analytics.PlaytimeBuckets, 3)
	end

	-- Every addTickets call passes a reason (a third argument).
	do
		local function scan(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif name:match("%.luau$") and name ~= "DataService.luau" then
					local source = fs.readFile(path)
					for args in source:gmatch("addTickets(%b())") do
						local commas = select(2, args:gsub(",", ""))
						t.check(("%s: addTickets%s passes a reason"):format(name, args), commas >= 2)
					end
				end
			end
		end
		scan("src")
	end
end
