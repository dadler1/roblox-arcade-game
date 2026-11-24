--!nonstrict
-- Scenario 7: every remote in src/shared/Net.luau, fired with malformed arguments at the services
-- that register handlers, in three world states (idle with a tournament sign-up open, mid-play
-- with matches and a mog running, and a player whose profile has not loaded). Asserts that no
-- error escapes a handler, no ticket, inventory or Flex change happens on a malformed call, no
-- player is kicked, and the documented rate limits hold under a burst.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Fuzz = require("../../tools/rbxtest/lune/fuzz")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("fuzz", "remotes", "risk-high")

	local function boot(w)
		local arena = Game.arena(w)
		local svc = Game.start(w)
		return svc, Game.config(w), arena
	end

	-- Every remote name the game declares.
	local function allRemotes(w): { string }
		local Net = w:require("src/shared/Net.luau")
		local out = {}
		for _, list in { Net.Events, Net.Unreliable, Net.Functions } do
			for _, name in list do
				table.insert(out, name)
			end
		end
		table.sort(out)
		return out
	end

	-- The number of the latest Timing Clash round a player was told of (0: none yet).
	local function roundOf(w2, player)
		local round = 0
		for _, e in w2:events(player, "MogState") do
			if e.args[1].kind == "round" then
				round = e.args[1].round
			end
		end
		return round
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.25)
			waited += 0.25
		end
		return cond()
	end

	local function summary(report): string
		local lines = {}
		for i, e in report.errors do
			if i > 3 then
				break
			end
			table.insert(lines, ("%s [%s / %s]: %s"):format(e.remote, e.phase, e.label, string.sub(e.message, 1, 160)))
		end
		return table.concat(lines, " | ")
	end

	scenario(t, "no malformed call to any remote raises, changes a balance, or kicks anyone", { isStudio = true, seed = 7 }, function(w)
		local svc, Config = boot(w)
		local remotes = allRemotes(w)
		w:expect(("the Net list is not empty (%d remotes)"):format(#remotes), #remotes >= 30)
		for _, name in { "MatchInput", "ArcadeInput", "SpinWheel", "BuyProduct", "BuySnack", "TournamentJoin", "MogPick", "Equip" } do
			w:expect(name .. " is declared", table.find(remotes, name) ~= nil)
		end

		local names = { "Ann", "Bea", "Cal", "Dan", "Eve" }
		local p = {}
		for i, name in names do
			p[i] = Game.join(w, name, { userId = i })
		end
		local Catalog = w:require("src/shared/Catalog.luau")
		local itemId = Catalog.Items[1].id
		local snackId = w:require("src/shared/Snacks.luau").list[1].id

		local valid = {
			LeaveSeat = {},
			PlayAgain = {},
			Equip = { itemId },
			MatchInput = function(w2, player)
				local m = Game.lastMatch(w2, player)
				return { m and m.matchId or "none", { col = 1 } }
			end,
			ArcadeInput = function(w2, player)
				local m = Game.lastMatch(w2, player)
				return { m and m.matchId or "none", { turn = { step = 3, dir = "up" }, progress = 3 } }
			end,
			MogChallenge = { 5 },
			MogRespond = { 4, true },
			MogPick = function(w2, player)
				return { roundOf(w2, player) }
			end,
			MogLeave = {},
			MogReport = { 5, "Rude" },
			MogSetting = { false },
			MogSlot = { "Aura", itemId },
			MogBlocked = { { 1, 2, 3 } },
			MogSkip = {},
			MogRematchVote = { true },
			TournamentJoin = { true },
			QuestRequest = {},
			QuestSwap = { 1 },
			GiftRequest = {},
			GiftClaim = {},
			SpinWheel = { Config.Wheels[1].id },
			GetShop = {},
			BuyProduct = { "TicketsSmall" },
			BuySnack = { snackId },
		}

		local function snapshot(w2)
			local out = {}
			for _, player in w2.players:all() do
				local profile = svc.DataService.get(player)
				if profile then
					local inventory = {}
					for id in profile.inventory do
						table.insert(inventory, id)
					end
					table.sort(inventory)
					out[player.Name] = {
						tickets = profile.tickets,
						paidTickets = profile.paidTickets,
						flex = profile.flex,
						inventory = inventory,
					}
				end
			end
			return out
		end

		-- Nothing may be added or taken on a malformed call. A call that is the valid call plus
		-- extra arguments may still spend (the extras are ignored): it must never earn.
		-- A match that ends during the run pays through its own, legitimate path: a rise for a
		-- player who was just sent a MatchResult is the game working, not the fuzz call.
		-- The same goes for aura: a battle that ends pays its base through AuraService, which tells the player ("aura"), and a
		-- tournament placing pays through AuraService.awardPlacing and is shown in the player's TournamentState (`reward`). That is
		-- the whole of card 76ec66: a "Flex changed 10 -> 20" (the start aura plus a 10 Flex semi-finalist placing, or a battle win)
		-- was this legitimate payout inside the window; every Flex write is in AuraLedger (tests/specs/fuzzpaidpaths).
		local resultsSeen = {}
		local function invariant(before, after, call)
			local paid = {}
			for _, player in w.players:all() do
				local count = #w:events(player, "MatchResult")
				for _, event in w:events(player, "MogState") do
					if event.args[1].kind == "aura" then
						count += 1
					end
				end
				for _, event in w:events(player, "TournamentState") do
					if event.args[1].reward ~= nil then
						count += 1
					end
				end
				if resultsSeen[player.Name] ~= nil and count > resultsSeen[player.Name] then
					paid[player.Name] = true
				end
				resultsSeen[player.Name] = count
			end
			for name, was in before do
				local now = after[name]
				if now and not paid[name] then
					if now.flex ~= was.flex then
						return ("%s: Flex changed %d -> %d"):format(name, was.flex, now.flex)
					end
					if #now.inventory ~= #was.inventory then
						return ("%s: inventory changed %d -> %d items"):format(name, #was.inventory, #now.inventory)
					end
					if now.tickets > was.tickets then
						return ("%s: tickets rose %d -> %d"):format(name, was.tickets, now.tickets)
					end
					if now.tickets < was.tickets and not string.find(call.label, "extra", 1, true) then
						return ("%s: tickets fell %d -> %d"):format(name, was.tickets, now.tickets)
					end
				end
			end
			return nil
		end

		local phases = {
			{
				name = "idle",
				prepare = function(w2)
					-- Sign-up for the tournament is open, so TournamentJoin has something to do.
					until_(w2, function()
						local state = Game.tournament(w2, p[1])
						return state ~= nil and state.phase == "signup"
					end, Config.Tournament.FirstSignupDelay + 30)
				end,
				players = { "Ann", "Bea" },
				step = 0.25,
			},
			{
				name = "in play",
				prepare = function(w2)
					local four = Game.station(w2, "FourInRow")
					Game.sit(w2, "Ann", four, 1)
					Game.sit(w2, "Bea", four, 2)
					local solo = Game.station(w2, "Snake")
					Game.sit(w2, "Cal", solo, 1)
					w2:fire("Dan", "MogChallenge", 5)
					w2:advance(1.2)
					w2:fire("Eve", "MogRespond", 4, true)
					w2:advance(12) -- through the intro, into the first read
				end,
				players = { "Ann", "Cal", "Dan", "Eve" },
				step = 0.02,
			},
			{
				name = "profile still loading",
				prepare = function(w2)
					w2.datastore.latency = 600
					Game.join(w2, "Gus", { userId = 6, settle = 0, blocked = false })
				end,
				players = { "Gus" },
				step = 0.25,
			},
		}

		local report = Fuzz.fuzzRemotes(w, remotes, {
			valid = valid,
			phases = phases,
			snapshot = snapshot,
			invariant = invariant,
			maxCalls = 90,
		})

		w:expect(("a large number of calls was made (%d)"):format(report.calls), report.calls > 5000)
		w:expect("every remote was fired", #report.remotes == #remotes)
		w:expectEqual("no error escaped a handler: " .. summary(report), #report.errors, 0)
		w:expectEqual("no malformed call changed a balance or inventory", #report.violations, 0)
		if #report.violations > 0 then
			local v = report.violations[1]
			w:expect(("first violation: %s [%s / %s] %s"):format(v.remote, v.phase, v.label, v.message), false)
		end
		w:expectEqual("nobody was kicked", next(w.players.kicks), nil)
		w:expect("the remotes with no server handler are the server-to-client ones", report.noHandler.GetShop == nil and report.noHandler.BuySnack == nil)
		-- The server still answers normally afterwards.
		w.datastore.latency = 0
		local shop = w:invoke("Ann", "GetShop")
		w:expect("GetShop still answers", type(shop) == "table" and shop.products ~= nil)
		w:expect("the players are all still in the game", #w.players:all() == 6)
		w:expect("per-player counts were recorded", report.perPlayer.Ann ~= nil and report.perPlayer.Ann.MogChallenge.calls > 0)
	end)

	-- Rate limits ---------------------------------------------------------------------------------------

	scenario(t, "a burst of challenges reaches the target once", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local incoming = Fuzz.burst(w, ann, "MogChallenge", { 2 }, 60, {
			measure = function()
				local n = 0
				for _, e in w:events(bea, "MogState") do
					if e.args[1].kind == "incoming" then
						n += 1
					end
				end
				return n
			end,
		})
		w:expectEqual("sixty challenges in no time reach the target once", incoming, 1)
	end)

	scenario(t, "challenges are limited per window even when each is answered", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local others = {}
		for i = 1, 8 do
			others[i] = Game.join(w, "T" .. i, { userId = 100 + i })
		end
		local reached = 0
		for i = 1, 8 do
			w:fire(ann, "MogChallenge", 100 + i)
			local got = false
			for _, e in w:events(others[i], "MogState") do
				if e.args[1].kind == "incoming" then
					got = true
				end
			end
			if got then
				reached += 1
				w:fire(others[i], "MogRespond", 1, false)
			end
			w:advance(Config.Mog.ChallengeGapSeconds + 0.1)
		end
		w:expect(
			("no more than %d challenges went out in a window (%d did)"):format(Config.Mog.MaxChallengesPerWindow, reached),
			reached <= Config.Mog.MaxChallengesPerWindow
		)
		w:expect("but they were not all refused", reached >= 3)
	end)

	scenario(t, "spamming sign-up, picks, reports and requests has bounded effect", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		until_(w, function()
			local state = Game.tournament(w, ann)
			return state ~= nil and state.phase == "signup"
		end, Config.Tournament.FirstSignupDelay + 30)
		-- TournamentJoin: toggling sixty times in no time lands once.
		local notices = Fuzz.burst(w, ann, "TournamentJoin", { true }, 60, {
			measure = function()
				return #w:events(ann, "Notice")
			end,
		})
		w:expect(("one sign-up notice for sixty calls (%d)"):format(notices), notices <= 1)
		-- Reports: only one is filed per gap, and only for someone from a mog.
		w:advance(2)
		Fuzz.burst(w, ann, "MogReport", { 2, "Rude" }, 40)
		w:expectEqual("no report without a mog together", #svc.MogService.reports, 0)
		-- A stop burst inside a real round lands once. (Leave the tournament first: a signed-up player
		-- is busy and cannot be challenged.)
		w:fire(ann, "TournamentJoin", false)
		w:fire(ann, "MogSetting", false)
		w:advance(1)
		w:fire(ann, "MogChallenge", 2)
		w:advance(1)
		w:fire(bea, "MogRespond", 1, true)
		w:expect(
			"a round opens",
			until_(w, function()
				return roundOf(w, ann) > 0
			end, 60)
		)
		local round
		for _, e in w:events(ann, "MogState") do
			if e.args[1].kind == "round" then
				round = e.args[1]
			end
		end
		-- The sweep has to be running: a stop before it starts is refused (and not spent).
		w:advance(round.sweepAt + 0.5 - w.workspace:GetServerTimeNow())
		local stopped = Fuzz.burst(w, ann, "MogPick", { round.round }, 80, {
			measure = function()
				local n = 0
				for _, e in w:events(ann, "MogState") do
					if e.args[1].kind == "stopped" then
						n += 1
					end
				end
				return n
			end,
		})
		w:expectEqual("eighty stops for one round land once", stopped, 1)
		-- Quest and gift requests answer at most once per gap.
		w:advance(5)
		local gifts = Fuzz.burst(w, ann, "GiftRequest", {}, 80, {
			measure = function()
				return #w:events(ann, "GiftState")
			end,
		})
		w:expect(("eighty gift requests get a handful of answers at most (%d)"):format(gifts), gifts <= 3)
		local quests = Fuzz.burst(w, ann, "QuestRequest", {}, 80, {
			measure = function()
				return #w:events(ann, "QuestState")
			end,
		})
		w:expect(("so do quest requests (%d)"):format(quests), quests <= 3)
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)

	scenario(t, "buying and spinning in a burst can only spend what the player has", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local snack = w:require("src/shared/Snacks.luau").list[1]
		local start = Game.tickets(w, ann)
		Fuzz.burst(w, ann, "BuySnack", { snack.id }, 40)
		local spent = start - Game.tickets(w, ann)
		w:expect("tickets never go negative", Game.tickets(w, ann) >= 0)
		w:expect(("snacks cost at most what was held (%d of %d)"):format(spent, start), spent <= start)
		local before = Game.tickets(w, ann)
		Fuzz.burst(w, ann, "SpinWheel", { Config.Wheels[1].id }, 30)
		w:expect("spinning without the cost spends nothing it does not have", Game.tickets(w, ann) >= 0 and Game.tickets(w, ann) <= before)
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)
end
