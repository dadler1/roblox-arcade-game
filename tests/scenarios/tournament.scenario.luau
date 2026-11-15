--!nonstrict
-- Scenario 5: the mog tournament from sign-up to champion on the virtual clock, through the real
-- TournamentService, TournamentRules, MogService (the actual mog, played with picks sent from
-- fake clients) and RegularService (six regulars built from fake rigs fill the empty seats).
-- Covers the opt-in rules of docs/review-policy-mog.md: sign-up is a choice, Duels off and blocks
-- are respected, Leave works at any time, and nobody who did not sign up is moved.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("tournament", "mog", "policy")

	local SERVICES = { "Analytics", "DataService", "QuestService", "MogService", "RegularService", "TournamentService" }

	local function boot(w, extra)
		local arena = Game.arena(w)
		local names = table.clone(SERVICES)
		if extra then
			table.insert(names, 2, "StationService")
			table.insert(names, 2, "BoardService")
		end
		local svc = Game.start(w, names)
		local Config = Game.config(w)
		Config.Aura.TakeLive = true -- so the checks that a tournament match moves no aura are not vacuous
		return svc, Config, arena
	end

	-- Advances in half-second steps until cond() is true (or maxSeconds pass); returns whether it held.
	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.5)
			waited += 0.5
		end
		return cond()
	end

	local function phaseOf(w, player): string?
		local state = Game.tournament(w, player)
		return state and state.phase
	end

	-- Waits for the results phase, then a moment more: the service reacts to the bracket's events on its own
	-- half-second tick, so the champion announcement and the Flex awards land just after the phase flips.
	local function untilResults(w, player, maxSeconds: number): boolean
		local reached = until_(w, function()
			return phaseOf(w, player) == "results"
		end, maxSeconds)
		w:advance(1)
		return reached
	end

	-- Opens sign-up (the first one is due FirstSignupDelay after the server starts).
	local function openSignup(w, Config, player)
		return until_(w, function()
			return phaseOf(w, player) == "signup"
		end, Config.Tournament.FirstSignupDelay + 30)
	end

	local function announcements(w): { string }
		local out = {}
		for _, event in w:events(nil, "Announce") do
			table.insert(out, event.args[1])
		end
		return out
	end

	local function has(list: { string }, fragment: string): boolean
		for _, line in list do
			if string.find(line, fragment, 1, true) then
				return true
			end
		end
		return false
	end

	scenario(t, "one player and three regulars play from sign-up to champion", { isStudio = true }, function(w)
		local svc, Config, arena = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		w:advance(5)
		local first = Game.tournament(w, ann)
		w:expectEqual("a joining player is told the tournament is idle", first and first.phase, "idle")
		w:expectEqual("the screen counts down to the next one", arena.labels.Title.Text, "AURA ARENA")

		w:expect("sign-up opens on schedule", openSignup(w, Config, ann))
		w:expect("it was announced", has(announcements(w), "The Aura Tournament is open! Sign up at the podium in the Aura Arena."))
		w:expectEqual("the state says fresh sign-up", Game.tournament(w, ann).fresh, true)
		w:expectEqual("the screen shows the sign-up", arena.labels.Title.Text, "AURA TOURNAMENT")
		w:expect("the podium prompt is on", arena.arena.Podium.PromptAnchor.TournamentPrompt.Enabled)

		w:fire(ann, "TournamentJoin", true)
		local joined = Game.tournament(w, ann)
		w:expect("Ann is in", joined.joined == true and joined.count == 1 and joined.canLeave == true)
		w:expect("she was told", w:lastEvent(ann, "Notice") ~= nil)
		w:expect("the sign-up card has the countdown", joined.closesIn ~= nil and joined.closesIn <= Config.Tournament.SignupSeconds)

		-- The window closes; regulars take the three empty seats.
		w:expect(
			"the bracket starts",
			until_(w, function()
				return phaseOf(w, ann) == "bracket"
			end, Config.Tournament.SignupSeconds + 5)
		)
		w:expect("the bracket was announced", has(announcements(w), "bracket is set"))
		w:expect("the podium prompt is off during the bracket", not arena.arena.Podium.PromptAnchor.TournamentPrompt.Enabled)
		local line = svc.TournamentService.dev("state")
		w:expect("Ann is in a semi-final", string.find(line, "Ann", 1, true) ~= nil)
		w:expect("three regulars are held for the bracket", #svc.RegularService.available() == 3)

		w:expect("the results come", untilResults(w, ann, 400))
		local results = Game.tournament(w, ann)
		w:expect("a champion is named", results.champion ~= nil)
		w:expect("after a final that was actually played", string.find(svc.TournamentService.dev("state"), "Final[done", 1, true) ~= nil)
		w:expect("it was announced", has(announcements(w), "champion"))
		w:expect("the screen shows the champion", string.find(arena.labels.Title.Text, "CHAMPION", 1, true) ~= nil)
		local reward = results.reward
		w:expect("Ann's reward is her place", reward ~= nil and Config.Tournament.Flex[reward.place] ~= nil)
		w:expectEqual("paid in Flex by placing", reward.flex, Config.Tournament.Flex[reward.place])
		local annProfile = Game.profile(w, ann)
		w:expectEqual("her battle ledger has it on top of the start", annProfile.flex, Config.Aura.StartAura + reward.flex)
		w:expectEqual(
			"the total shown is her shown aura (battle plus whole passive)",
			reward.total,
			annProfile.flex + math.floor(annProfile.auraPassive / Config.Aura.Passive.StoreScale)
		)
		w:expectEqual("a tournament moved no aura between players", #w:require("src/server/AuraService.luau").recentTakes(), 0)
		w:expectEqual("Flex is the only reward: tickets did not move", Game.tickets(w, ann), Config.StartingTickets)

		-- Back to idle: the regulars are free again and rewards are cleared.
		w:expect(
			"it returns to idle",
			until_(w, function()
				return phaseOf(w, ann) == "idle"
			end, Config.Tournament.ResultsSeconds + 10)
		)
		w:expectEqual("all six regulars are free again", #svc.RegularService.available(), 6)
		w:expect("the reward is no longer shown", Game.tournament(w, ann).reward == nil)
		-- And the next sign-up comes by itself, a random gap later.
		local idleAt = w.scheduler:elapsed()
		w:expect(
			"another sign-up opens",
			until_(w, function()
				return phaseOf(w, ann) == "signup"
			end, Config.Tournament.IntervalMax + 30)
		)
		local gap = w.scheduler:elapsed() - idleAt
		w:expect(
			("after the configured gap (%d s)"):format(math.floor(gap)),
			gap >= Config.Tournament.IntervalMin - 30 and gap <= Config.Tournament.IntervalMax + 5
		)
		w:expect("with no leftover entrants", Game.tournament(w, ann).joined == false and Game.tournament(w, ann).count == 0)
	end)

	scenario(t, "three players, an odd number, share the bracket with one regular", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local names = { "Ann", "Bea", "Cal" }
		local players = {}
		for i, name in names do
			players[i] = Game.join(w, name, { userId = i })
			Game.autoStop(w, players[i], function(message)
				return Game.stopAfterCrossing(((i + message.round) % 3) * 0.04)(message)
			end)
		end
		w:expect("sign-up opens", openSignup(w, Config, players[1]))
		for _, p in players do
			w:fire(p, "TournamentJoin", true)
			w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		end
		w:expectEqual("three players are counted", Game.tournament(w, players[1]).count, 3)
		w:expectEqual("of four seats", Game.tournament(w, players[1]).spots, 4)
		w:expect(
			"the bracket starts",
			until_(w, function()
				return phaseOf(w, players[1]) == "bracket"
			end, 300)
		)
		local line = svc.TournamentService.dev("state")
		for _, name in names do
			w:expect(name .. " has a seat", string.find(line, name, 1, true) ~= nil)
		end
		w:expectEqual("one regular was called up to fill the fourth seat", 6 - #svc.RegularService.available(), 1)
		w:expect("it finishes", untilResults(w, players[1], 600))
		local totalFlex = 0
		for i, p in players do
			local state = Game.tournament(w, p)
			if state.reward then
				w:expectEqual(names[i] .. "'s Flex matches their placing", state.reward.flex, Config.Tournament.Flex[state.reward.place])
				totalFlex += state.reward.flex
			end
			w:expectEqual(
				names[i] .. "'s battle ledger is the start plus the placing",
				Game.profile(w, p).flex,
				Config.Aura.StartAura + (if state.reward then state.reward.flex else 0)
			)
		end
		w:expect(
			"at least the champion and the finalist were rewarded",
			totalFlex >= Config.Tournament.Flex.champion or totalFlex >= Config.Tournament.Flex.finalist
		)
	end)

	scenario(t, "a player who leaves the bracket during their match gives it away and earns nothing", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:expect(
			"her match goes live",
			until_(w, function()
				return string.find(svc.TournamentService.dev("state"), "live", 1, true) ~= nil
			end, 200)
		)
		w:advance(1)
		w:expect("she is in the mog", svc.MogService.matchOf(ann) ~= nil)
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", false)
		w:expect("she is told she left", w:lastEvent(ann, "Notice") ~= nil)
		w:expectEqual("she is no longer an entrant", Game.tournament(w, ann).joined, false)
		w:advance(0.5)
		w:expect(
			"her mog is over",
			svc.MogService.matchOf(ann) == nil or svc.MogService.matchOf(ann).finished == true or svc.MogService.matchOf(ann).ended == true
		)
		w:expect("the bracket carries on to a champion", untilResults(w, ann, 400))
		w:expectEqual("she earned no aura from the bracket", Game.profile(w, ann).flex, Config.Aura.StartAura)
		w:expect("and has no reward line", Game.tournament(w, ann).reward == nil)
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)

	scenario(t, "a player who disconnects mid-bracket does not stall it", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.autoStop(w, bea, Game.crossing)
		openSignup(w, Config, bea)
		w:fire(ann, "TournamentJoin", true)
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(bea, "TournamentJoin", true)
		w:expect(
			"a match goes live",
			until_(w, function()
				return string.find(svc.TournamentService.dev("state"), "live", 1, true) ~= nil
			end, 300)
		)
		w:advance(2)
		w:leave("Ann")
		w:expect("the bracket still finishes", untilResults(w, bea, 600))
		w:expect("with no error", #w.scheduler.errors == 0)
		w:expectEqual("Ann earned nothing", w.datastore:peek("PlayerData_studio", "u_1").flex, Config.Aura.StartAura)
		local beaReward = Game.tournament(w, bea).reward
		w:expectEqual("Bea's aura matches what she was shown", Game.profile(w, bea).flex, Config.Aura.StartAura + (if beaReward then beaReward.flex else 0))
	end)

	scenario(t, "signing up is a choice: closed, duplicate, full, Duels off, busy and blocked players are refused", { isStudio = true }, function(w)
		local svc, Config = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 1 })
		w:fire(ann, "TournamentJoin", true)
		w:expect(
			"before sign-up opens the join is refused",
			w:lastEvent(ann, "Notice") ~= nil and string.find(w:lastEvent(ann, "Notice").args[1], "isn't open", 1, true) ~= nil
		)
		w:expectEqual("and nobody is in", Game.tournament(w, ann) == nil or Game.tournament(w, ann).count == 0, true)

		openSignup(w, Config, ann)
		-- Duels off: refused.
		w:fire(ann, "MogSetting", true)
		w:advance(1)
		w:clearEvents()
		w:fire(ann, "TournamentJoin", true)
		w:expect("Duels off cannot sign up", string.find(w:lastEvent(ann, "Notice").args[1], "Turn Duels on", 1, true) ~= nil)
		w:fire(ann, "MogSetting", false)
		w:advance(1)

		-- Busy at a cabinet: refused.
		local station = Game.station(w, "Snake")
		Game.sit(w, ann, station, 1)
		w:advance(1.1)
		w:fire(ann, "TournamentJoin", true)
		w:expect("a player at a cabinet is asked to finish first", string.find(w:lastEvent(ann, "Notice").args[1], "Finish what", 1, true) ~= nil)
		w:fire(ann, "LeaveSeat")
		w:advance(1.1)

		-- A normal join, then a duplicate.
		w:fire(ann, "TournamentJoin", true)
		w:expect("a free player joins", Game.tournament(w, ann).joined == true)
		w:advance(1.1)
		w:fire(ann, "TournamentJoin", true)
		w:expect("a second join says already in", string.find(w:lastEvent(ann, "Notice").args[1], "already in", 1, true) ~= nil)
		w:expectEqual("and she is counted once", Game.tournament(w, ann).count, 1)

		-- A block either way keeps a pair out of one bracket, without saying why.
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:fire(bea, "MogBlocked", { 1 })
		w:advance(1.1)
		w:fire(bea, "TournamentJoin", true)
		w:expect("a blocked pair cannot share a bracket", string.find(w:lastEvent(bea, "Notice").args[1], "Can't join this round", 1, true) ~= nil)
		w:expect("and the notice does not say why", string.find(w:lastEvent(bea, "Notice").args[1], "block", 1, true) == nil)

		-- Full at four.
		local more = {}
		for i = 3, 6 do
			more[i] = Game.join(w, "P" .. i, { userId = i })
			w:fire(more[i], "TournamentJoin", true)
		end
		w:expectEqual("four seats fill up (Ann and three more)", Game.tournament(w, ann).count, 4)
		w:expect("the fifth is turned away", string.find(w:lastEvent(more[6], "Notice").args[1], "full", 1, true) ~= nil)
		w:expect("the window is shortened once it is full", Game.tournament(w, ann).closesIn <= Config.Tournament.FullStartSeconds + 1)
	end)

	scenario(t, "sign-up calls faster than the gap are ignored", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:fire(ann, "TournamentJoin", false) -- inside the gap: ignored
		w:expectEqual("still in", Game.tournament(w, ann).joined, true)
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", false)
		w:expectEqual("out after the gap", Game.tournament(w, ann).joined, false)
		w:expect("she was told", string.find(w:lastEvent(ann, "Notice").args[1], "left the tournament", 1, true) ~= nil)
	end)

	scenario(t, "turning Duels off after signing up is backing out", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:expectEqual("in", Game.tournament(w, ann).joined, true)
		w:fire(ann, "MogSetting", true)
		w:advance(2)
		w:expectEqual("out again", Game.tournament(w, ann).joined, false)
		w:expect(
			"with a plain notice",
			has(
				(function()
					local out = {}
					for _, e in w:events(ann, "Notice") do
						table.insert(out, e.args[1])
					end
					return out
				end)(),
				"Duels are off"
			)
		)
	end)

	scenario(t, "nobody signing up cancels the tournament and nobody is moved", { isStudio = true }, function(w)
		local svc, Config, arena = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local before = ann.Character.HumanoidRootPart.Position
		openSignup(w, Config, ann)
		w:expect(
			"the window closes with nobody in",
			until_(w, function()
				return phaseOf(w, ann) == "idle"
			end, Config.Tournament.SignupSeconds + 10)
		)
		w:expect("it says so", has(announcements(w), "Nobody signed up"))
		w:expect("the prompt is off", not arena.arena.Podium.PromptAnchor.TournamentPrompt.Enabled)
		w:expect("nobody who did not sign up was moved", ann.Character.HumanoidRootPart.Position == before)
		w:expectEqual("no regular was held", #svc.RegularService.available(), 6)
		w:expect(
			"sign-up opens again later",
			until_(w, function()
				return phaseOf(w, ann) == "signup"
			end, Config.Tournament.IntervalMax + 20)
		)
	end)

	scenario(t, "a player who leaves during sign-up can rejoin, and the count follows", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:fire(bea, "TournamentJoin", true)
		w:expectEqual("two in", Game.tournament(w, ann).count, 2)
		w:leave("Bea")
		w:advance(1)
		w:expectEqual("a player who disconnects drops out of the count", Game.tournament(w, ann).count, 1)
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", false)
		w:expectEqual("and leaving empties it", Game.tournament(w, ann).count, 0)
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", true)
		w:expectEqual("rejoining works", Game.tournament(w, ann).joined, true)
	end)

	scenario(t, "tournament aura is capped per day by the tournament sub-cap", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		local profile = Game.profile(w, ann)
		profile.auraTourneyToday = { t = math.floor(w.scheduler:unixNow()), earned = Config.Aura.TournamentDailyCap - 4 }
		profile.flex = 100
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:expect("it finishes", untilResults(w, ann, 700))
		local reward = Game.tournament(w, ann).reward
		w:expect("Ann placed", reward ~= nil)
		w:expectEqual("only what the cap leaves was paid", reward.flex, 4)
		w:expectEqual("and it is flagged as capped", reward.capped, true)
		w:expectEqual("her Flex rose by that much", profile.flex, 104)
	end)

	scenario(t, "regulars held for the bracket leave the stage when they lose and cannot be challenged meanwhile", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		openSignup(w, Config, ann)
		w:fire(ann, "TournamentJoin", true)
		w:expect(
			"the bracket starts",
			until_(w, function()
				return phaseOf(w, ann) == "bracket"
			end, 200)
		)
		local free = svc.RegularService.available()
		w:expectEqual("three of the six are taken", #free, 3)
		-- Challenging a held regular by id does nothing.
		local taken
		for _, regular in w:require("src/shared/Regulars.luau").List do
			local available = false
			for _, f in free do
				if f.id == regular.id then
					available = true
				end
			end
			if not available then
				taken = regular.id
			end
		end
		w:expect("a held regular was found", taken ~= nil)
		if taken then
			w:advance(2)
			local sentBefore = #w:events(ann, "MogState")
			w:fire(ann, "MogChallenge", taken)
			w:advance(0.2)
			w:expectEqual("no mog starts against a held regular", #w:events(ann, "MogState"), sentBefore)
		end
		until_(w, function()
			return phaseOf(w, ann) == "idle"
		end, 700)
		w:expectEqual("everyone is released at the end", #svc.RegularService.available(), 6)
	end)
end
