--!nonstrict
-- Scenario 6: MogService on the virtual clock, with the real ClashRules, MogFlow, MogTimeline and
-- RegularService behind it. A battle is played by fake clients that stop each Timing Clash round. Covers
-- the beat order (start, round, stops, round result, over, exit), the server-time schedule both players
-- and spectators share, the ways out (leave, disconnect, death, sitting at a cabinet), reports,
-- the opt-in rules of docs/review-policy-mog.md (accept each time, Duels off, blocks, friends,
-- cooldowns, no reason given for a refusal) and a mog against a regular (negative id).

local roblox = require("@lune/roblox")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("mog", "policy")

	local SERVICES = { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "MogService", "RegularService" }

	local function boot(w)
		local arena = Game.arena(w)
		local svc = Game.start(w, SERVICES)
		return svc, Game.config(w), arena
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.25)
			waited += 0.25
		end
		return cond()
	end

	local function indexOf(list, value, from: number?): number?
		return table.find(list, value, from or 1)
	end

	-- The notices a player was sent, oldest first.
	local function notices(w, player): { string }
		local out = {}
		for _, e in w:events(player, "Notice") do
			table.insert(out, e.args[1])
		end
		return out
	end

	local function lastNotice(w, player): string?
		local list = notices(w, player)
		return list[#list]
	end

	-- Ann challenges Bea and Bea accepts; returns once the mog has started.
	local function start(w, from, to)
		w:fire(from, "MogChallenge", to.UserId)
		w:advance(0.2)
		w:advance(0.4)
		w:fire(to, "MogRespond", from.UserId, true)
		w:advance(0.2)
	end

	local function startedFor(w, player)
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == "start" then
				return e.args[1]
			end
		end
		return nil
	end

	-- First message of a kind sent to a player, or nil.
	local function message(w, player, kind: string, from: number?)
		local n = 0
		for _, e in w:events(player, "MogState") do
			n += 1
			if n >= (from or 1) and e.args[1].kind == kind then
				return e.args[1]
			end
		end
		return nil
	end

	scenario(t, "a battle runs in order: challenge, accept, rounds, results, over, exit", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.winLose(w, ann, bea)
		local annHome, beaHome = ann.Character.HumanoidRootPart.Position, bea.Character.HumanoidRootPart.Position

		w:fire(ann, "MogChallenge", bea.UserId)
		local incoming, outgoing = message(w, bea, "incoming"), message(w, ann, "outgoing")
		w:expect("the target is told who challenged", incoming ~= nil and incoming.from == 1 and incoming.name == "Ann")
		w:expect("the challenger is told it was sent", outgoing ~= nil and outgoing.to == 2)
		w:expectEqual("the answer window is the configured one", incoming.seconds, Config.Mog.ChallengeSeconds)
		w:advance(3)
		w:expect("nothing starts without an accept", startedFor(w, ann) == nil)
		w:fire(bea, "MogRespond", 1, true)
		w:advance(0.2)

		local a, b = startedFor(w, ann), startedFor(w, bea)
		w:expect("both got the start", a ~= nil and b ~= nil)
		w:expectEqual("the same match", a.matchId, b.matchId)
		w:expect("they are told whose side they are", a.you == 1 and b.you == 2)
		w:expectEqual("the opponent is named", a.opponent.name, "Bea")
		w:expectEqual("best of three", a.readsToWin, Config.AuraClash.RoundsToWin)
		w:expectEqual("a casual mog is in a private ring", a.layout, "room")
		w:expect("with a schedule in server time", a.startedAt ~= nil and a.introEndsAt > a.startedAt and a.firstReadAt >= a.introEndsAt)
		w:expectEqual("not a tournament", a.tournament, false)
		w:expect("a real opponent can be reported", a.canReport == true)
		w:expect("neither can start another mog now", svc.MogService.matchOf(ann) ~= nil and svc.MogService.roomOf(ann) == 1 and not svc.MogService.roomsFull())

		w:expect(
			"it ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil and message(w, bea, "exit") ~= nil
			end, 120)
		)
		local kinds = Game.mogKinds(w, ann)
		local firstRound = indexOf(kinds, "round")
		local firstResult = indexOf(kinds, "roundResult")
		local over = indexOf(kinds, "over")
		local exit = indexOf(kinds, "exit")
		local startAt = indexOf(kinds, "start")
		w:expect("the start comes before the first round", startAt ~= nil and firstRound ~= nil and startAt < firstRound)
		w:expect("a round opens before the first result", firstRound ~= nil and firstResult ~= nil and firstRound < firstResult)
		w:expect("the result comes after the round results", over ~= nil and over > firstResult)
		w:expect("exit is the last message of the battle", exit ~= nil and exit > over)
		local results = 0
		for _, k in kinds do
			if k == "roundResult" then
				results += 1
			end
		end
		w:expect("two to five rounds were played", results >= 2 and results <= Config.AuraClash.MaxRounds)
		w:expect("no message of the old reads was sent", indexOf(kinds, "read") == nil and indexOf(kinds, "reveal") == nil and indexOf(kinds, "picked") == nil)

		-- Both players saw the same facts, on the same server clock.
		local ra, rb = message(w, ann, "roundResult"), message(w, bea, "roundResult")
		w:expectEqual("the same result time", ra.showAt, rb.showAt)
		w:expectEqual("the same winner of the round", ra.winnerSeat, rb.winnerSeat)
		w:expect("the beats are in order", ra.showAt <= ra.revealEndsAt and (ra.nextAt == nil or ra.revealEndsAt <= ra.nextAt))
		w:expect("both stops are revealed together", ra.positions[1] ~= false and ra.positions[2] ~= false and ra.offs[1] < ra.offs[2])
		local overA, overB = message(w, ann, "over"), message(w, bea, "over")
		w:expectEqual("one winner for both", overA.winner, overB.winner)
		w:expect("the winner is one of the two", overA.winner == 1 or overA.winner == 2)
		w:expect(
			"nobody's loss is spelled out in the headline",
			string.find(string.lower(overA.headline or ""), "lose", 1, true) == nil and string.find(string.lower(overA.headline or ""), "lost", 1, true) == nil
		)
		w:expect("a rematch is offered after a casual battle", overA.canRematch == true)

		-- Everyone goes home: back where they stood, free again.
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann is back where she stood", (ann.Character.HumanoidRootPart.Position - annHome).Magnitude < 1)
		w:expect("Bea is back where she stood", (bea.Character.HumanoidRootPart.Position - beaHome).Magnitude < 1)
		w:expect("neither is in a mog", svc.MogService.matchOf(ann) == nil and svc.MogService.matchOf(bea) == nil)
		w:expect("the ring is free", svc.MogService.roomOf(ann) == nil and w:require("src/server/AuraRooms.luau").stats().used == 0)
		w:expectEqual("no stunt double is left", svc.MogService.activeClones(), 0)
		w:expect("no error escaped", #w.scheduler.errors == 0)
		w:expectEqual("no tickets were paid for a mog", Game.tickets(w, ann), Config.StartingTickets)
	end)

	scenario(t, "a casual battle is private even when rings are off: nobody nearby is sent a MogShow", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		-- The rings' kill switch: the battle is played in place, and still nobody watches it (only a tournament is watched; the
		-- MogShow whitelist that keeps a stop out of a spectator's view is in tests/specs/mogtimeline.spec.luau).
		Config.AuraRooms.Enabled = false
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		Game.winLose(w, ann, bea)
		-- Cal stands right beside the pair.
		cal.Character:PivotTo(roblox.CFrame.new(ann.Character.HumanoidRootPart.Position + roblox.Vector3.new(6, 0, 0)))
		start(w, ann, bea)
		w:expectEqual("in place", message(w, ann, "start").layout, "inPlace")
		until_(w, function()
			return message(w, ann, "exit") ~= nil
		end, 120)
		w:expectEqual("the neighbour was sent no MogShow at all", #w:events(cal, "MogShow"), 0)
		-- The player who was not in the mog got no private messages.
		for _, event in w:events(cal, "MogState") do
			w:expect("a bystander only gets sound and visual effects, not mog messages (got " .. event.args[1].kind .. ")", event.args[1].kind == "fx")
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a blocked pair, Duels off and a busy target are refused with the same words", { isStudio = true }, function(w)
		local svc = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		local dan = Game.join(w, "Dan", { userId = 4, blocked = false })
		-- Bea blocks Ann; Cal turns Duels off.
		w:fire(bea, "MogBlocked", { 1 })
		w:fire(cal, "MogSetting", true)
		w:advance(1)
		w:fire(ann, "MogChallenge", 2)
		local blocked = lastNotice(w, ann)
		w:advance(1.1)
		w:fire(ann, "MogChallenge", 3)
		local off = lastNotice(w, ann)
		w:advance(1.1)
		-- Dan never reported a block list: unknown fails closed.
		w:fire(ann, "MogChallenge", 4)
		local unknown = lastNotice(w, ann)
		w:expect("a refusal gets a notice", blocked ~= nil and off ~= nil and unknown ~= nil)
		w:expectEqual("blocked reads the same as Duels off", blocked, off)
		w:expectEqual("and as an unknown block list", unknown, off)
		w:expect(
			"no reason is given",
			string.find(string.lower(blocked or ""), "block", 1, true) == nil and string.find(string.lower(off or ""), "duels", 1, true) == nil
		)
		w:expect("the target heard nothing of it", #w:events(bea, "MogState") == 0 and #w:events(cal, "MogState") == 0)
		w:expect("no mog started", svc.MogService.matchOf(ann) == nil)
		-- Challenging oneself or a stranger id does nothing.
		local before = #w:events(ann, "Notice")
		w:advance(1.1)
		w:fire(ann, "MogChallenge", 1)
		w:fire(ann, "MogChallenge", 99999)
		w:advance(1.1)
		w:expectEqual("self and unknown targets are ignored", #w:events(ann, "Notice"), before)
	end)

	scenario(t, "on a live server mogs are with friends only", { isStudio = false }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 1, friends = { 2 } })
		local bea = Game.join(w, "Bea", { userId = 2, friends = { 1 } })
		local cal = Game.join(w, "Cal", { userId = 3 })
		w:fire(ann, "MogChallenge", 3)
		w:expect("a stranger is refused", message(w, cal, "incoming") == nil and lastNotice(w, ann) ~= nil)
		w:advance(1.1)
		w:fire(ann, "MogChallenge", 2)
		w:expect("a friend is asked", message(w, bea, "incoming") ~= nil)
	end)

	scenario(t, "a declined or unanswered challenge cools down for that pair", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:fire(ann, "MogChallenge", 2)
		w:fire(bea, "MogRespond", 1, false)
		w:advance(0.5)
		local ended = message(w, ann, "challengeEnded")
		w:expect("the challenger is told, kindly", ended ~= nil and ended.message == "No aura battle this time.")
		w:expect("no mog started", svc.MogService.matchOf(ann) == nil)
		w:advance(Config.Mog.ChallengeGapSeconds + 1)
		local sent = #w:events(bea, "MogState")
		w:fire(ann, "MogChallenge", 2)
		w:expectEqual("a new challenge to the same player is refused during the cooldown", #w:events(bea, "MogState"), sent)
		w:advance(Config.Mog.DeclineCooldownSeconds + 1)
		w:fire(ann, "MogChallenge", 2)
		w:expect("it works again afterwards", #w:events(bea, "MogState") > sent)
		-- No answer: it expires and says so.
		w:advance(Config.Mog.ChallengeSeconds + 2)
		local last
		for _, e in w:events(ann, "MogState") do
			last = e.args[1]
		end
		w:expectEqual("an unanswered challenge ends with 'No answer.'", last.message, "No answer.")
	end)

	scenario(t, "leaving a mog is a forfeit: the other side wins, both go home", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local homeA, homeB = ann.Character.HumanoidRootPart.Position, bea.Character.HumanoidRootPart.Position
		start(w, ann, bea)
		w:advance(3)
		w:expect("the mog is on", svc.MogService.matchOf(ann) ~= nil)
		w:fire(bea, "MogLeave")
		w:advance(0.5)
		local over = message(w, ann, "over")
		w:expect("Ann gets the result", over ~= nil and over.winner == 1 and over.forfeit == true)
		w:expect("Bea is just closed out", message(w, bea, "closed") ~= nil and message(w, bea, "over") == nil)
		w:expect("Bea is out at once", svc.MogService.matchOf(bea) == nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann goes home after the winner moment", (ann.Character.HumanoidRootPart.Position - homeA).Magnitude < 1)
		w:expect("Bea is home", (bea.Character.HumanoidRootPart.Position - homeB).Magnitude < 1)
		w:expect("the ring is free", w:require("src/server/AuraRooms.luau").stats().used == 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "disconnecting, dying and sitting at a cabinet all leave the mog", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local names = { "Ann", "Bea", "Cal", "Dan", "Eve", "Fay" }
		local p = {}
		for i, name in names do
			p[i] = Game.join(w, name, { userId = i })
		end
		-- Disconnect.
		start(w, p[1], p[2])
		w:advance(2)
		w:leave("Bea")
		w:advance(0.5)
		w:expect("a disconnect forfeits", message(w, p[1], "over") ~= nil and message(w, p[1], "over").forfeit == true)
		-- Death.
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		start(w, p[3], p[4])
		w:advance(2)
		p[4].Character:FindFirstChildOfClass("Humanoid").Health = 0
		w:advance(0.5)
		w:expect("dying forfeits", message(w, p[3], "over") ~= nil and message(w, p[3], "over").forfeit == true)
		w:expect("the dead player is out of the mog", svc.MogService.matchOf(p[4]) == nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		-- Sitting down at a cabinet.
		local station = Game.station(w, "Snake")
		start(w, p[5], p[6])
		w:advance(2)
		w:expect("(a free cabinet)", station ~= nil)
		p[6]:SetAttribute("InGame", true)
		w:advance(0.5)
		w:expect("sitting at a cabinet forfeits", message(w, p[5], "over") ~= nil and message(w, p[5], "over").forfeit == true)
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)

	-- Plays until round 2 is on screen for `player`, so one round has been scored.
	local function untilSecondRound(w, player)
		for _ = 1, 80 do
			local last
			for _, e in w:events(player, "MogState") do
				if e.args[1].kind == "round" then
					last = e.args[1]
				end
			end
			if last and last.round >= 2 then
				return last
			end
			w:advance(0.5)
		end
		return nil
	end

	scenario(t, "a report from the player who is losing does not end the mog", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.winLose(w, ann, bea)
		start(w, ann, bea)
		local round = untilSecondRound(w, bea)
		w:expect("round 1 was scored: Bea is behind 0 to 1", round ~= nil and round.mine == 0 and round.theirs == 1)
		w:fire(bea, "MogReport", 1, "Rude")
		w:advance(0.5)
		w:expectEqual("the report is filed", #svc.MogService.reports, 1)
		w:expect("it is marked as not ending the mog", svc.MogService.reports[1].endedMog == false)
		w:expect("the mog is still on for both", svc.MogService.matchOf(ann) ~= nil and svc.MogService.matchOf(bea) ~= nil)
		w:expect("the reporter is told it carries on", string.find(lastNotice(w, bea) or "", "carries on", 1, true) ~= nil)
		w:expect("nobody was closed out", message(w, ann, "closed") == nil and message(w, bea, "closed") == nil)
		-- The battle plays on to its result and the winner is the leader, as if no report was made.
		w:advance(40)
		w:expect("the battle reached a result", message(w, ann, "over") ~= nil)
		w:expectEqual("Ann won", message(w, ann, "over").winnerSeat, 1)
		-- The pair is still kept apart for the rest of the visit.
		w:advance(Config.Mog.ChallengeGapSeconds + 1)
		local sent = #w:events(bea, "MogState")
		w:fire(ann, "MogChallenge", bea.UserId)
		w:advance(0.5)
		w:expect("the reported pair cannot be matched again", message(w, bea, "incoming", sent + 1) == nil)
	end)

	scenario(t, "a report from the player who is leading still ends the mog", { isStudio = true }, function(w)
		local svc = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.winLose(w, ann, bea)
		start(w, ann, bea)
		w:expect("round 2 is reached", untilSecondRound(w, ann) ~= nil)
		w:fire(ann, "MogReport", 2, "Rude")
		w:advance(0.5)
		w:expectEqual("the report is filed", #svc.MogService.reports, 1)
		w:expect("it ended the mog", svc.MogService.reports[1].endedMog == true and svc.MogService.matchOf(ann) == nil)
	end)

	scenario(t, "a report that cannot be saved is kept and saved later, after the ones that arrive meanwhile", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local ReportLog = w:require("src/server/ReportLog.luau")
		local log = Config.Mog.ReportLog
		local name = log.Store .. Config.Data.StudioStoreSuffix
		local at = os.time()
		w.datastore:failNext("UpdateAsync", 1)
		ReportLog.add({ reporter = 1, reported = 2, reason = "Rude", at = at })
		w:advance(1)
		ReportLog.add({ reporter = 3, reported = 4, reason = "Other", at = at })
		w:expectEqual("nothing is saved while the store fails", w.datastore:peek(name, os.date("!%Y-%m-%d", at)), nil)
		w:advance(log.RetrySeconds + 1)
		local saved = w.datastore:peek(name, os.date("!%Y-%m-%d", at))
		w:expect("both are saved once, in order", saved ~= nil and #saved == 2 and saved[1].reporter == 1 and saved[2].reporter == 3)
		w:advance(log.WriteGapSeconds * 2)
		w:expectEqual("nothing is written twice", #w.datastore:peek(name, os.date("!%Y-%m-%d", at)), 2)
	end)

	scenario(t, "a report ends the mog with no result and keeps the pair apart", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		start(w, ann, bea)
		w:advance(3)
		-- Bad reports are ignored: unknown reason, a stranger, a regular, a negative id.
		w:fire(ann, "MogReport", 2, "Because I said so")
		w:fire(ann, "MogReport", 77, "Rude")
		w:fire(ann, "MogReport", -3, "Rude")
		w:fire(ann, "MogReport", "2", "Rude")
		w:fire(ann, "MogReport", 2, nil)
		w:advance(Config.Mog.ReportGapSeconds + 0.1) -- (a report that names a stranger still uses up the throttle)
		w:expectEqual("none of them was filed", #svc.MogService.reports, 0)
		w:expect("the mog is still on", svc.MogService.matchOf(ann) ~= nil)
		w:fire(ann, "MogReport", 2, "Rude")
		w:advance(0.5)
		w:expectEqual("a valid report is filed", #svc.MogService.reports, 1)
		w:expect(
			"with who, whom and why",
			svc.MogService.reports[1].reporter == 1 and svc.MogService.reports[1].reported == 2 and svc.MogService.reports[1].reason == "Rude"
		)
		w:expect("the reporter is thanked", string.find(lastNotice(w, ann) or "", "Thanks", 1, true) ~= nil)
		local log = Config.Mog.ReportLog
		local name = log.Store .. Config.Data.StudioStoreSuffix
		local saved = w.datastore:peek(name, os.date("!%Y-%m-%d", svc.MogService.reports[1].at))
		w:expect("the report is saved in its own store", saved ~= nil and #saved == 1 and saved[1].reported == 2 and saved[1].reason == "Rude")
		local closedA, closedB = message(w, ann, "closed"), message(w, bea, "closed")
		w:expect(
			"both are closed out with the reason 'report'",
			closedA ~= nil and closedA.reason == "report" and closedB ~= nil and closedB.reason == "report"
		)
		w:expect("nobody is declared the winner", message(w, ann, "over") == nil and message(w, bea, "over") == nil)
		w:expect("no mog is left", svc.MogService.matchOf(ann) == nil and svc.MogService.matchOf(bea) == nil)
		-- Reports are throttled: a second one straight away is not filed.
		w:fire(ann, "MogReport", 2, "Rude")
		w:expectEqual("a second report inside the gap is not filed", #svc.MogService.reports, 1)
		w:advance(Config.Mog.ReportGapSeconds + 0.1)
		w:fire(ann, "MogReport", 2, "Rude")
		w:expectEqual("a repeat after the mog is not filed again", #svc.MogService.reports, 1)
		-- They cannot be matched again this visit, and the refusal does not say why.
		w:advance(Config.Mog.ChallengeGapSeconds + 1)
		local sent = #w:events(bea, "MogState")
		w:fire(ann, "MogChallenge", 2)
		w:fire(bea, "MogChallenge", 1)
		w:expectEqual("neither can challenge the other again", #w:events(bea, "MogState"), sent)
	end)

	scenario(
		t,
		"one player's reports end only Config.Mog.ReportVoidsPerWindow mogs; later ones are filed and the mog carries on",
		{ isStudio = true },
		function(w)
			local svc, Config = boot(w)
			local ann = Game.join(w, "Ann", { userId = 1 })
			local others = {}
			for i = 2, Config.Mog.ReportVoidsPerWindow + 2 do
				others[i] = Game.join(w, "P" .. i, { userId = i })
			end
			for i = 2, Config.Mog.ReportVoidsPerWindow + 1 do
				start(w, ann, others[i])
				w:advance(3)
				w:fire(ann, "MogReport", i, "Rude")
				w:advance(Config.Mog.ReportGapSeconds + 0.1)
				w:expect(("report %d ended the mog"):format(i - 1), svc.MogService.matchOf(ann) == nil)
				w:advance(Config.Mog.ChallengeGapSeconds + 1)
			end
			local last = Config.Mog.ReportVoidsPerWindow + 2
			start(w, ann, others[last])
			w:advance(3)
			w:expect("a new mog is on", svc.MogService.matchOf(ann) ~= nil)
			local filed = #svc.MogService.reports
			w:fire(ann, "MogReport", last, "Rude")
			w:advance(0.5)
			w:expectEqual("the report over the limit is filed", #svc.MogService.reports, filed + 1)
			w:expect("it did not end the mog", svc.MogService.reports[filed + 1].endedMog == false and svc.MogService.matchOf(ann) ~= nil)
			w:expect("the opponent is still in it", svc.MogService.matchOf(others[last]) ~= nil)
			w:expect("the reporter is told it carries on", string.find(lastNotice(w, ann) or "", "carries on", 1, true) ~= nil)
			-- Another player's reports are not counted against Ann: her limit is her own.
			w:advance(Config.Mog.ReportGapSeconds + 0.1)
			w:fire(others[last], "MogReport", 1, "Rude")
			w:advance(0.5)
			w:expect("the other player's first report still ends the mog", svc.MogService.matchOf(ann) == nil)
		end
	)

	scenario(t, "a leaver's void list stays inside the window and is dropped after it", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		Config.Mog.ReportVoidWindowSeconds = 60 -- a short window keeps the virtual clock cheap (a day of timers is too many)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		start(w, ann, bea)
		w:advance(3)
		w:fire(ann, "MogReport", 2, "Rude")
		w:advance(Config.Mog.ReportGapSeconds + 0.1)
		w:expect("the report ended the mog", svc.MogService.matchOf(ann) == nil)
		w:expectEqual("Ann has one void list", svc.MogService.voidListCount(), 1)
		w:leave("Bea")
		w:expectEqual("a leaver with no void keeps nothing", svc.MogService.voidListCount(), 1)
		w:leave("Ann")
		w:expectEqual("Ann's recent void stays after she leaves, so a rejoin keeps the limit", svc.MogService.voidListCount(), 1)
		w:advance(Config.Mog.ReportVoidWindowSeconds + 1)
		local cy = Game.join(w, "Cy", { userId = 3 })
		w:leave("Cy")
		w:expectEqual("the next leaver prunes the old list", svc.MogService.voidListCount(), 0)
		w:expect("no error", #w.scheduler.errors == 0 and cy ~= nil)
	end)

	scenario(t, "the Studio practice bot plays at the level its mode names: win = Ace, lose = Rookie, else Regular", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		for _, case in { { "win", "Ace" }, { "lose", "Rookie" }, { "random", "Regular" }, { nil, "Regular" } } do
			local started = svc.MogService.startPractice(ann, case[1])
			w:expect("the practice battle starts (" .. tostring(case[1]) .. ")", started == true)
			local match = svc.MogService.matchOf(ann)
			w:expectEqual("the bot's level for " .. tostring(case[1]), match and match.npc and match.npc.part.level, case[2])
			w:fire(ann, "MogLeave")
			w:advance(Config.MogCutscene.RematchSeconds + 20)
			w:expect("the battle is over before the next", svc.MogService.matchOf(ann) == nil)
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a regular accepts at once, plays by its level, and cannot be reported", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		local def = w:require("src/shared/Regulars.luau").List[1]
		w:expect("regulars have negative ids", def.id < 0)
		local model = svc.RegularService.model(def.id)
		w:expect("the regular has a rig", model ~= nil)
		-- Too far away: told to walk up.
		ann.Character.HumanoidRootPart.Position = model.HumanoidRootPart.Position + roblox.Vector3.new(200, 0, 0)
		w:fire(ann, "MogChallenge", def.id)
		w:expect("from far away the player is told to walk up", string.find(lastNotice(w, ann) or "", "Walk up", 1, true) ~= nil)
		w:expect("no mog started", svc.MogService.matchOf(ann) == nil)
		-- Next to it.
		w:advance(Config.Mog.ChallengeCallGapSeconds + Config.Regulars.ChallengeGapSeconds)
		ann.Character.HumanoidRootPart.Position = model.HumanoidRootPart.Position + roblox.Vector3.new(2, 0, 0)
		w:fire(ann, "MogChallenge", def.id)
		w:advance(0.2)
		local started = startedFor(w, ann)
		w:expect("the mog starts without an accept step", started ~= nil)
		w:expectEqual("the opponent is the regular's id", started.opponent.id, def.id)
		w:expectEqual("by name", started.opponent.name, def.name)
		w:expectEqual("it says the opponent is a regular", started.opponentKind, "regular")
		w:expect("a regular cannot be reported", started.canReport == false)
		w:expect("the regular is busy and cannot be challenged again", svc.MogService.isBusy(def.id))
		w:expect(
			"it ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil
			end, 200)
		)
		w:expect("the regular made its stops (a result exists)", message(w, ann, "over") ~= nil)
		w:fire(ann, "MogReport", def.id, "Rude")
		w:expectEqual("a report against a regular is not filed", #svc.MogService.reports, 0)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("the regular is free again", not svc.MogService.isBusy(def.id))
		w:expect("no error", #w.scheduler.errors == 0)
	end)
end
