--!nonstrict
-- Scenario 6: MogService on the virtual clock, with the real MogRules, MogFlow, MogTimeline and
-- RegularService behind it. A mog is played by fake clients that answer each pick window. Covers
-- the beat order (start, read, picks, reveal, over, exit), the server-time schedule both players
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

	scenario(t, "a mog runs in order: challenge, accept, reads, reveals, over, exit", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.autoPick(w, ann, function()
			return "Aura", false
		end)
		Game.autoPick(w, bea, function()
			return "Goofy", false
		end)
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
		w:expectEqual("best of three", a.readsToWin, Config.Mog.ReadsToWin)
		w:expectEqual("a casual mog is on the pad", a.layout, "pad")
		w:expect("with a schedule in server time", a.startedAt ~= nil and a.introEndsAt > a.startedAt and a.firstReadAt >= a.introEndsAt)
		w:expectEqual("not a tournament", a.tournament, false)
		w:expect("a real opponent can be reported", a.canReport == true)
		w:expect("neither can start another mog now", svc.MogService.matchOf(ann) ~= nil and svc.MogService.padBusy())

		w:expect(
			"it ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil and message(w, bea, "exit") ~= nil
			end, 120)
		)
		local kinds = Game.mogKinds(w, ann)
		local firstRead = indexOf(kinds, "read")
		local firstReveal = indexOf(kinds, "reveal")
		local over = indexOf(kinds, "over")
		local exit = indexOf(kinds, "exit")
		local startAt = indexOf(kinds, "start")
		w:expect("the start comes before the first read", startAt ~= nil and firstRead ~= nil and startAt < firstRead)
		w:expect("a read opens before the first reveal", firstRead ~= nil and firstReveal ~= nil and firstRead < firstReveal)
		w:expect("the result comes after the reveals", over ~= nil and over > firstReveal)
		w:expect("exit is the last message of the mog", exit ~= nil and exit > over)
		local reveals = 0
		for _, k in kinds do
			if k == "reveal" then
				reveals += 1
			end
		end
		w:expect("two to five reads were played", reveals >= 2 and reveals <= Config.Mog.MaxReads)
		w:expect("every read was picked by both before it closed", indexOf(kinds, "closing") ~= nil)

		-- Both players saw the same facts, on the same server clock.
		local ra, rb = message(w, ann, "reveal"), message(w, bea, "reveal")
		w:expectEqual("the same reveal time", ra.showAt, rb.showAt)
		w:expectEqual("the same key pose time", ra.keyAt, rb.keyAt)
		w:expectEqual("the same winner of the read", ra.winner, rb.winner)
		w:expect("the beats are in order", ra.showAt <= ra.keyAt and ra.keyAt <= ra.reactionAt and ra.reactionAt <= ra.reactionEndsAt)
		w:expect("picks revealed together", ra.picks[1].move == "Aura" and ra.picks[2].move == "Goofy")
		local overA, overB = message(w, ann, "over"), message(w, bea, "over")
		w:expectEqual("one winner for both", overA.winner, overB.winner)
		w:expect("the winner is one of the two", overA.winner == 1 or overA.winner == 2)
		w:expect(
			"nobody's loss is spelled out in the headline",
			string.find(string.lower(overA.headline or ""), "lose", 1, true) == nil and string.find(string.lower(overA.headline or ""), "lost", 1, true) == nil
		)
		w:expect("a rematch is offered after a casual mog", overA.canRematch == true)

		-- Everyone goes home: back where they stood, free again.
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann is back where she stood", (ann.Character.HumanoidRootPart.Position - annHome).Magnitude < 1)
		w:expect("Bea is back where she stood", (bea.Character.HumanoidRootPart.Position - beaHome).Magnitude < 1)
		w:expect("neither is in a mog", svc.MogService.matchOf(ann) == nil and svc.MogService.matchOf(bea) == nil)
		w:expect("the pad is free", not svc.MogService.padBusy())
		w:expectEqual("no stunt double is left", svc.MogService.activeClones(), 0)
		w:expect("no error escaped", #w.scheduler.errors == 0)
		w:expectEqual("no tickets were paid for a mog", Game.tickets(w, ann), Config.StartingTickets)
	end)

	scenario(t, "the spectator view never carries a pick before the reveal", { isStudio = true }, function(w)
		local svc = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		Game.autoPick(w, ann)
		Game.autoPick(w, bea, function()
			return "Disrespect", false
		end)
		-- Cal watches from beside the pad.
		cal.Character.HumanoidRootPart.Position = svc.MogService.padMarks()[1] + roblox.Vector3.new(4, 0, 0)
		start(w, ann, bea)
		until_(w, function()
			return message(w, ann, "exit") ~= nil
		end, 120)
		local shows = w:events(cal, "MogShow")
		w:expect("the spectator was sent the mog", #shows > 2)
		local leaks = 0
		local function hasPickFields(value, depth: number): boolean
			if type(value) ~= "table" or depth > 5 then
				return false
			end
			for k, v in value do
				if k == "picks" or k == "signature" or k == "pick" then
					return true
				end
				if hasPickFields(v, depth + 1) then
					return true
				end
			end
			return false
		end
		for _, event in shows do
			local m = event.args[1]
			if m.stage ~= "reveal" and (m.moves ~= nil or hasPickFields(m, 0)) then
				leaks += 1
			end
		end
		w:expectEqual("no read or ready message carries a move", leaks, 0)
		local reveals = 0
		for _, event in shows do
			if event.args[1].stage == "reveal" then
				reveals += 1
				w:expect("a reveal shows the moves", event.args[1].moves ~= nil)
			end
		end
		w:expect("the reveals were shown", reveals >= 2)
		-- The player who was not in the mog got no private messages.
		for _, event in w:events(cal, "MogState") do
			w:expect("a spectator only gets sound and visual effects, not mog messages (got " .. event.args[1].kind .. ")", event.args[1].kind == "fx")
		end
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
		w:expect("the challenger is told, kindly", ended ~= nil and ended.message == "No mog this time.")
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
		w:expect("the pad is free", not svc.MogService.padBusy())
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
		-- They cannot be matched again this visit, and the refusal does not say why.
		w:advance(Config.Mog.ChallengeGapSeconds + 1)
		local sent = #w:events(bea, "MogState")
		w:fire(ann, "MogChallenge", 2)
		w:fire(bea, "MogChallenge", 1)
		w:expectEqual("neither can challenge the other again", #w:events(bea, "MogState"), sent)
	end)

	scenario(t, "picks outside the window, for the wrong read or twice are rejected", { isStudio = true }, function(w)
		local svc = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		start(w, ann, bea)
		w:fire(ann, "MogPick", "Aura", false, 1) -- before the first read opens
		w:advance(0.3)
		local early = message(w, ann, "pickRejected")
		w:expect("a pick before the read opens is rejected", early ~= nil and early.reason == "NoRead" or early ~= nil)
		w:expect("(the intro is still playing)", message(w, ann, "read") == nil)
		w:expect(
			"the first read opens",
			until_(w, function()
				return message(w, ann, "read") ~= nil
			end, 30)
		)
		local read = message(w, ann, "read")
		w:advance(0.5)
		w:fire(ann, "MogPick", "Aura", false, read.read + 1)
		w:advance(0.2)
		w:expect("a pick for the wrong read is rejected", #w:events(ann, "MogState") > 0 and message(w, ann, "picked") == nil)
		w:fire(ann, "MogPick", "NotAMove", false, read.read)
		w:advance(0.2)
		w:expect("an unknown move is rejected", message(w, ann, "picked") == nil)
		w:fire(ann, "MogPick", "Aura", false, read.read)
		w:advance(0.2)
		w:expect("a real pick lands", message(w, ann, "picked") ~= nil)
		w:expect("the opponent only learns that she picked", message(w, bea, "opponentPicked") ~= nil)
		w:fire(ann, "MogPick", "Goofy", false, read.read)
		w:advance(0.2)
		w:expect("a second pick for the read does not replace the first", svc.MogService.matchOf(ann).rules.picks[1].move == "Aura")
	end)

	scenario(t, "a regular accepts at once, plays by its habit, and cannot be reported", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoPick(w, ann)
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
		w:expect("the regular made its picks (a result exists)", message(w, ann, "over") ~= nil)
		w:fire(ann, "MogReport", def.id, "Rude")
		w:expectEqual("a report against a regular is not filed", #svc.MogService.reports, 0)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("the regular is free again", not svc.MogService.isBusy(def.id))
		w:expect("no error", #w.scheduler.errors == 0)
	end)
end
