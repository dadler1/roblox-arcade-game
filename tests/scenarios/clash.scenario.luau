--!nonstrict
-- Scenario: the aura battle Timing Clash on the server (R-0043 P2, docs/cards/aura-timing-clash-spec.md section 2), on the
-- virtual clock with the real MogService, ClashRules, MogTimeline, MogFlow and AuraService behind it. Fake clients answer each `round` message with a stop (Game.autoStop). Covers a full best-of-3 in
-- a private ring with the aura ledger, that the server judges every stop from its own clock (forged extra arguments change
-- nothing, the packet carries only the round), early / late / duplicate / wrong-round / bad-payload / missing stops, the lock
-- lamp rule, washes and the 5-round draw, forfeit mid-sweep, a report, a tournament match with a spectator, a regular, a
-- rematch and the latency compensation and its clamp counters.

local fs = require("@lune/fs")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("mog", "aura", "clash", "policy")

	local SERVICES = { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "AuraService", "MogService", "RegularService" }

	local function boot(w)
		Game.arena(w)
		local svc = Game.start(w, SERVICES)
		local Config = Game.config(w)
		Config.Aura.TakeLive = true
		return svc, Config
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.05)
			waited += 0.05
		end
		return cond()
	end

	-- Every MogState message of a kind sent to a player, oldest first.
	local function all(w, player, kind: string): { any }
		local out = {}
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				table.insert(out, e.args[1])
			end
		end
		return out
	end

	local function count(w, player, kind: string): number
		return #all(w, player, kind)
	end

	local function kindsOf(w, player): { string }
		return Game.mogKinds(w, player)
	end

	local function friends(...)
		return { ... }
	end

	local function pair(w)
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		return ann, bea
	end

	-- `from` challenges `to` and `to` accepts.
	local function start(w, from, to)
		w:fire(from, "MogChallenge", to.UserId)
		w:advance(0.6)
		w:fire(to, "MogRespond", from.UserId, true)
		w:advance(0.2)
	end

	-- Plays the match to both players' exit and waits for them to be home.
	local function finish(w, Config, a, b, maxSeconds: number?)
		local done = until_(w, function()
			return count(w, a, "exit") > 0 and count(w, b, "exit") > 0
		end, maxSeconds or 200)
		w:expect("the battle ended", done)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
	end

	-- Moves the virtual clock to `seconds` after the sweep of `round` starts, plus the fake packet latency, so a stop fired now
	-- is judged at that moment.
	local function toSweep(w, round, seconds: number)
		local delta = round.sweepAt + seconds + Game.ClashLatency - w.workspace:GetServerTimeNow()
		if delta > 0 then
			w:advance(delta)
		end
	end

	local function nextRound(w, player, n: number)
		w:expect(
			("round %d opens"):format(n),
			until_(w, function()
				return count(w, player, "round") >= n
			end, 60)
		)
		return all(w, player, "round")[n]
	end

	local function crossing(message): number
		return message.halfPeriod / 2
	end

	-- ---------------------------------------------------------------------------------------------------------------

	scenario(t, "a full best-of-3 in a private ring: rounds, results, the aura base, the same facts for both", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann, bea = pair(w)
		-- Ann stops dead on the centre; Bea 0.1 s after it.
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.1
		end)
		local tickets = { Game.tickets(w, ann), Game.tickets(w, bea) }
		local addTickets = svc.DataService.addTickets
		local spied = 0
		svc.DataService.addTickets = function(...)
			spied += 1
			return addTickets(...)
		end

		start(w, ann, bea)
		local a, b = all(w, ann, "start")[1], all(w, bea, "start")[1]
		w:expect("both got the start", a ~= nil and b ~= nil)
		w:expect("it carries no mode: there is only the clash", a.mode == nil and a.readsToWin == Config.AuraClash.RoundsToWin)
		w:expectEqual("best of three", a.readsToWin, Config.AuraClash.RoundsToWin)
		w:expectEqual("in a private ring", a.layout, "room")
		finish(w, Config, ann, bea)
		local beatLines = 0
		for _, e in w:events(ann, "Notice") do
			if e.args[1] == "Aura battle!" then
				beatLines += 1
			end
		end
		w:expectEqual("a clash sends no 'Aura battle!' toast (it sat over the avatar's hat in the entrance)", beatLines, 0)

		local ra, rb = all(w, ann, "round"), all(w, bea, "round")
		w:expectEqual("two rounds were opened", #ra, 2)
		w:expectEqual("the same for Bea", #rb, 2)
		for i = 1, 2 do
			w:expectEqual(("round %d is numbered"):format(i), ra[i].round, i)
			w:expectEqual("both see the same sweep time", ra[i].sweepAt, rb[i].sweepAt)
			w:expect("the sweep starts after the get-ready beat", math.abs(ra[i].sweepAt - ra[i].opensAt - Config.AuraClash.GetReadySeconds) < 1e-6)
			w:expect("the window is the configured one", math.abs(ra[i].closesAt - ra[i].sweepAt - Config.AuraClash.StopWindowSeconds) < 1e-6)
			w:expectEqual(("the speed of round %d"):format(i), ra[i].halfPeriod, Config.AuraClash.HalfPeriods[i])
		end
		w:expect("the score is carried", ra[2].mine == 1 and ra[2].theirs == 0 and rb[2].mine == 0 and rb[2].theirs == 1)

		local results = all(w, ann, "roundResult")
		local resultsB = all(w, bea, "roundResult")
		w:expectEqual("two round results", #results, 2)
		w:expectEqual("the same for Bea", #resultsB, 2)
		for i, r in results do
			w:expectEqual("Ann's stop is dead on the centre", r.offs[1], 0)
			w:expect("Bea's stop is off the centre", r.offs[2] > 10 and r.offs[2] < 40)
			w:expectEqual("the closer stop wins", r.winnerSeat, 1)
			w:expect("a perfect for Ann only", r.perfect[1] == true and r.perfect[2] == false)
			w:expect("nobody missed", r.missed[1] == false and r.missed[2] == false)
			w:expect("both stops are revealed together", r.positions[1] ~= false and r.positions[2] ~= false)
			w:expectEqual("Bea sees the same result", resultsB[i].offs[2], r.offs[2])
			w:expectEqual("at the same time", resultsB[i].showAt, r.showAt)
			w:expect(
				"the reveal follows the close and the next round follows the reveal",
				r.revealEndsAt > r.showAt and (r.nextAt == nil or r.nextAt > r.revealEndsAt)
			)
		end
		w:expect("the first result is not the end", results[1].matchOver == false and results[1].wins[1] == 1)
		w:expect("the second is", results[2].matchOver == true and results[2].wins[1] == 2 and results[2].cannonAt ~= nil)

		local overA, overB = all(w, ann, "over")[1], all(w, bea, "over")[1]
		w:expect("both are told the result", overA ~= nil and overB ~= nil)
		w:expect("Ann won", overA.winner == 1 and overB.winner == 1 and overA.drawn == false)
		w:expect("the loser is not told 'lost'", string.find(string.lower(overB.headline or ""), "lost", 1, true) == nil)
		w:expect("a rematch is offered after a casual battle", overA.canRematch == true)
		local ks = kindsOf(w, ann)
		local function at(kind, from)
			return table.find(ks, kind, from or 1)
		end
		w:expect(
			"the order is start, round, stopped, opponentStopped, roundResult, over, exit",
			(at("start") or 99) < (at("round") or 99)
				and (at("round") or 99) < (at("stopped") or 99)
				and (at("stopped") or 99) < (at("roundResult") or 99)
				and (at("roundResult") or 99) < (at("over") or 99)
				and (at("over") or 99) < (at("exit") or 99)
		)
		w:expect("no pick or read message of the old game", at("read") == nil and at("reveal") == nil and at("picked") == nil)
		-- AC2: about 20 s, and well under the ceiling.
		w:expect(
			("the whole battle is about 20 s (%.1f)"):format(overA.endsAt - a.startedAt),
			overA.endsAt - a.startedAt > 12 and overA.endsAt - a.startedAt < 25
		)
		-- The ledger is the old one: the win base for Ann, the loss base for Bea (nothing to take from a loser under 50), no tickets.
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		w:expectEqual("Ann got the win base", pa.flex, A.StartAura + A.WinBase)
		w:expectEqual("Bea got the loss base", pb.flex, A.StartAura + A.LossBase)
		w:expectEqual("no tickets were paid for a battle", spied, 0)
		w:expect("tickets are as they were", Game.tickets(w, ann) == tickets[1] and Game.tickets(w, bea) == tickets[2])
		w:expect("everyone is home and the ring is free", svc.MogService.matchOf(ann) == nil and w:require("src/server/AuraRooms.luau").stats().used == 0)
		w:expectEqual("no stunt double is left", svc.MogService.activeClones(), 0)
		local stats = svc.MogService.clashStats()
		w:expectEqual("two rounds were counted", stats.rounds, 2)
		w:expectEqual("a ping sample per player per round", stats.compSamples, 4)
		w:expectEqual("none was clamped at the fake ping of 0.05", stats.compClamped, 0)
		w:expectEqual("four stops were accepted", stats.stops, 4)
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)

	scenario(t, "the server judges a stop from its own clock: forged times, positions and scores change nothing", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		-- Bea stops at 0.7 s (x = 0.4, 40 off).
		Game.autoStop(w, bea, function()
			return 0.7
		end)
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		-- Too early (the sweep has not started): rejected and not spent.
		w:fire(ann, "MogPick", 1)
		w:expect("an early stop is not locked", count(w, ann, "stopped") == 0)
		-- Wrong rounds and bad payloads are dropped; none of them locks anything or spends the stop.
		w:advance(0.11)
		for _, bad in { 2, 0, -1, math.huge, "1", 1.5, 0 / 0, { 1 }, true } do
			w:fire(ann, "MogPick", bad)
			w:advance(0.11)
		end
		w:fire(ann, "MogPick")
		w:advance(0.11)
		w:expect("none of them locked a stop", count(w, ann, "stopped") == 0)
		-- A real stop at 0.9 s (x = 0.8, 80 off) that claims, in extra arguments, to be a perfect centre stop.
		toSweep(w, r1, 0.9)
		w:fire(ann, "MogPick", 1, r1.sweepAt + 0.5, 0, 0, { time = r1.sweepAt + 0.5, off = 0, score = 0, x = 0 })
		w:advance(0.01)
		w:expectEqual("it is locked", count(w, ann, "stopped"), 1)
		-- A second stop from Ann (a better one) is ignored: the first stands.
		w:advance(0.15)
		toSweep(w, r1, 1.1) -- before the round closes (0.4 s after the second lock)
		w:fire(ann, "MogPick", 1)
		w:advance(0.01)
		w:expectEqual("the duplicate is not locked again", count(w, ann, "stopped"), 1)
		w:expect(
			"the round resolves",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 10)
		)
		local r = all(w, ann, "roundResult")[1]
		w:expectEqual("Ann's score is from the server's clock (80), not the forged 0", r.offs[1], 80)
		w:expectEqual("Bea's is from hers (40)", r.offs[2], 40)
		w:expectEqual("so the closer stop, Bea's, wins", r.winnerSeat, 2)
		local rejected = svc.MogService.clashStats().rejected
		w:expectEqual("one early stop was refused by the rules", rejected.TooEarly, 1)
		w:expectEqual("one duplicate", rejected.Already, 1)
		w:expect("the wrong rounds were refused (2, 0, -1 and infinity)", (rejected.NoRound or 0) == 4)
		w:expect("the bad payloads were dropped before the rules", (rejected.Dropped or 0) >= 4)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(t, "the flourish slots take any emote in any slot, and nothing that is not an emote", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		profile.inventory.VictorySpin = true -- an Epic emote of the Aura family
		profile.inventory.BigWave = true -- a Goofy-family emote
		w:fire(ann, "MogSlot", "Aura", "BigWave")
		w:advance(3)
		w:expectEqual("a Goofy emote goes in the Aura slot", Game.profile(w, ann).mogSlots.Aura, "BigWave")
		w:fire(ann, "MogSlot", "Goofy", "VictorySpin")
		w:advance(3)
		w:expectEqual("an Aura emote goes in the Goofy slot", Game.profile(w, ann).mogSlots.Goofy, "VictorySpin")
		w:fire(ann, "MogSlot", "Disrespect", "NotAnItem")
		w:advance(3)
		w:expectEqual("an unknown item still fits nowhere", Game.profile(w, ann).mogSlots.Disrespect, nil)
		profile.inventory.SnackBarCap = true -- a Hat is not an emote
		w:fire(ann, "MogSlot", "Signature", "SnackBarCap")
		w:advance(3)
		w:expectEqual("a hat fits no flourish slot", Game.profile(w, ann).mogSlots.Signature, nil)
		profile.inventory.BigWave = nil
		w:fire(ann, "MogSlot", "Goofy", "BigWave")
		w:advance(3)
		w:expectEqual("an emote that is not owned changes nothing", Game.profile(w, ann).mogSlots.Goofy, "VictorySpin")
		w:expect("no error escaped", #w.scheduler.errors == 0)
	end)

	scenario(t, "the stop handler reads the round number and nothing else the client sent", { isStudio = false }, function(w)
		-- A source guard next to the behaviour above: nothing but the round reaches the stop handler.
		local source = fs.readFile("src/server/MogService.luau")
		w:expect(
			"onStop takes the match, the player and the round only",
			string.find(source, "local function onStop(m: any, player: Player, round: any)", 1, true) ~= nil
		)
		w:expect("onPick hands it the first argument only", string.find(source, "onStop(m, player, round)", 1, true) ~= nil)
		local handler = string.match(source, "local function onStop%b()(.-)\nend\n")
		w:expect("the handler was found", handler ~= nil)
		w:expect(
			"it reads no varargs, tick, os.time, GetServerTimeNow or attribute from the client",
			handler ~= nil
				and string.find(handler, "...", 1, true) == nil
				and string.find(handler, "tick(", 1, true) == nil
				and string.find(handler, "os.time", 1, true) == nil
				and string.find(handler, "GetServerTimeNow", 1, true) == nil
				and string.find(handler, "GetAttribute", 1, true) == nil
		)
		w:expect("it judges at the server's own os.clock", handler ~= nil and string.find(handler, "os.clock()", 1, true) ~= nil)
	end)

	scenario(t, "a missing stop scores 100 and the lock lamp lights only after your own lock or the close", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		-- Round 1: Ann stops on the centre, Bea never stops. Round 2: Ann stops on the centre, Bea's stop is too late.
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function(message)
			if message.round == 2 then
				return Config.AuraClash.StopWindowSeconds + 0.02
			end
			return nil
		end)
		start(w, ann, bea)
		finish(w, Config, ann, bea)
		local results = all(w, bea, "roundResult")
		w:expectEqual("two rounds", #results, 2)
		w:expect(
			"Bea's missing stop scores the worst",
			results[1].offs[2] == Config.AuraClash.MissedOff and results[1].missed[2] == true and results[1].positions[2] == false
		)
		w:expect("a late stop is a miss too", results[2].offs[2] == Config.AuraClash.MissedOff and results[2].missed[2] == true)
		w:expect("Ann won both", results[1].winnerSeat == 1 and results[2].winnerSeat == 1)
		w:expectEqual("the late stop was refused by the rules", svc.MogService.clashStats().rejected.TooLate, 1)
		-- The lamp: Ann locked first, Bea never did, so Ann was never told about Bea (Bea never locked), and Bea is told about
		-- Ann's lock only at the close, just before the result.
		local ka, kb = kindsOf(w, ann), kindsOf(w, bea)
		w:expect("Ann, whose opponent never locked, is told nothing about a lock", table.find(ka, "opponentStopped") == nil)
		w:expect("Bea never locked in round 1 and is told only at the close", table.find(kb, "stopped") == nil and table.find(kb, "opponentStopped") ~= nil)
		local lamp = table.find(kb, "opponentStopped")
		w:expect("just before the result", lamp ~= nil and kb[lamp + 1] == "roundResult")
	end)

	scenario(t, "the lamp lights for a player only once they have locked, and for both when both have", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		toSweep(w, r1, 0.5)
		w:fire(ann, "MogPick", 1)
		w:advance(0.01)
		w:expectEqual("Ann is locked", count(w, ann, "stopped"), 1)
		w:expect("Bea, who has not locked, is told nothing about it", count(w, bea, "opponentStopped") == 0 and count(w, bea, "stopped") == 0)
		w:expect("Ann is told nothing about Bea yet", count(w, ann, "opponentStopped") == 0)
		toSweep(w, r1, 0.7)
		w:fire(bea, "MogPick", 1)
		w:advance(0.01)
		local lampA, lampB = all(w, ann, "opponentStopped")[1], all(w, bea, "opponentStopped")[1]
		w:expect("both lamps light when the second stop lands", lampA ~= nil and lampB ~= nil)
		w:expect(
			"with the time the round closes: a short beat after, never the full window",
			lampA.closesAt < r1.closesAt and lampA.closesAt > r1.sweepAt + 0.7
		)
		w:expect("Bea's own lock came first for her", table.find(kindsOf(w, bea), "stopped") < table.find(kindsOf(w, bea), "opponentStopped"))
		w:expect("a lamp carries no position or time of the stop", lampA.x == nil and lampA.off == nil and lampA.at == nil)
		w:expect(
			"the round closes early and the result comes",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 3)
		)
		local rr = all(w, ann, "roundResult")[1]
		w:expect("it closed well before the window", rr.showAt < r1.closesAt)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(t, "a stop sent in time that lands just after the window still counts (the compensation grace)", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function()
			return Config.AuraClash.StopWindowSeconds - 0.01 -- pressed 10 ms before the window closes; lands 25 ms later
		end)
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		w:expect(
			"round 1 resolves",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 10)
		)
		local r = all(w, ann, "roundResult")[1]
		w:expect("Bea's stop was accepted, not a miss", r.missed[2] == false and r.offs[2] < 100)
		w:expect("it is scored at 2.99 s: 98 off", r.offs[2] == 98)
		w:expect("it landed after the window closed", w.workspace:GetServerTimeNow() > r1.closesAt)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(t, "two missing stops are a wash replayed at the same speed; five washes are a draw", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann, bea = pair(w)
		start(w, ann, bea)
		local startMsg = all(w, ann, "start")[1]
		finish(w, Config, ann, bea)
		local results = all(w, ann, "roundResult")
		w:expectEqual("five rounds (the cap, washes included)", #results, Config.AuraClash.MaxRounds)
		for i, r in results do
			w:expectEqual(("round %d is a wash"):format(i), r.reason, "wash")
			w:expect("with no winner", r.winnerSeat == nil and r.winner == nil)
			w:expectEqual("replayed at the first speed", r.halfPeriod, Config.AuraClash.HalfPeriods[1])
			w:expectEqual("numbered by the rounds played", r.round, i)
		end
		local over = all(w, ann, "over")[1]
		w:expect("the match is drawn", over.drawn == true and over.winner == nil)
		w:expect("with no cannon", results[5].cannonAt == nil and over.cannonAt == nil)
		-- AC2: even five rounds with no early close stay under the ceiling.
		w:expect(
			("the longest match (%.1f s) is under the ceiling"):format(over.endsAt - startMsg.startedAt),
			over.endsAt - startMsg.startedAt <= Config.MogCutscene.CeilingSeconds
		)
		w:expectEqual("a draw pays the draw base", Game.profile(w, ann).flex, A.StartAura + A.DrawBase)
		w:expectEqual("to both", Game.profile(w, bea).flex, A.StartAura + A.DrawBase)
	end)

	scenario(t, "leaving mid-sweep is a forfeit: no base, no take, no cannon; leaving later pays as before", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann, bea = pair(w)
		start(w, ann, bea)
		nextRound(w, ann, 1)
		w:advance(1.5) -- the sweep is running
		w:fire(bea, "MogLeave")
		w:advance(0.5)
		local over = all(w, ann, "over")[1]
		w:expect("Ann gets the result: she won by forfeit", over ~= nil and over.winner == 1 and over.forfeit == true)
		w:expect("with no cannon", over.cannonAt == nil)
		w:expect("Bea is just closed out", count(w, bea, "closed") == 1 and count(w, bea, "over") == 0)
		w:expectEqual("no round was scored", count(w, ann, "roundResult"), 0)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("no base for the winner (a leaver before the first reveal)", Game.profile(w, ann).flex, A.StartAura)
		w:expectEqual("none for the leaver", Game.profile(w, bea).flex, A.StartAura)
		w:expect(
			"both are home, the ring is free",
			svc.MogService.matchOf(ann) == nil and svc.MogService.matchOf(bea) == nil and w:require("src/server/AuraRooms.luau").stats().used == 0
		)
		w:expect("no error", #w.scheduler.errors == 0)

		-- After a first reveal a forfeit counts, as it always did.
		local cal = Game.join(w, "Cal", { userId = 3, friends = friends(4) })
		local dan = Game.join(w, "Dan", { userId = 4, friends = friends(3) })
		Game.autoStop(w, cal, crossing)
		Game.autoStop(w, dan, function(message)
			return crossing(message) + 0.1
		end)
		start(w, cal, dan)
		nextRound(w, cal, 2)
		w:advance(1)
		w:fire(dan, "MogLeave")
		w:advance(0.5)
		local over2 = all(w, cal, "over")[1]
		w:expect("Cal won by forfeit", over2 ~= nil and over2.winner == 3 and over2.forfeit == true and over2.cannonAt == nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("after a reveal the winner is paid the win base", Game.profile(w, cal).flex, A.StartAura + A.WinBase)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a report mid-sweep ends the battle with no result", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann, bea = pair(w)
		start(w, ann, bea)
		nextRound(w, ann, 1)
		w:advance(1.5)
		w:fire(ann, "MogReport", 2, "Rude")
		w:advance(0.5)
		w:expect(
			"both are closed out with the reason report",
			all(w, ann, "closed")[1] ~= nil and all(w, ann, "closed")[1].reason == "report" and all(w, bea, "closed")[1] ~= nil
		)
		w:expect("nobody won", count(w, ann, "over") == 0 and count(w, bea, "over") == 0 and count(w, ann, "roundResult") == 0)
		w:advance(Config.AuraClash.StopWindowSeconds + 10)
		w:expectEqual("no further round was opened", count(w, ann, "round"), 1)
		w:expectEqual("no aura moved", Game.profile(w, ann).flex, A.StartAura)
		w:expect("no mog is left", svc.MogService.matchOf(ann) == nil and w:require("src/server/AuraRooms.luau").stats().used == 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a tournament match is judged the same way, spectators see the result only when it is revealed and no locks", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		local cal = Game.join(w, "Cal", { userId = 3 })
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.08
		end)
		local done = {}
		local m = svc.MogService.startTournament({ player = ann }, { player = bea }, function(winnerId, drawn, leaver)
			table.insert(done, { winner = winnerId, drawn = drawn, leaver = leaver })
		end)
		w:expect("the bracket match started", m ~= nil)
		w:expect(
			"it plays to the end",
			until_(w, function()
				return #done > 0
			end, 90)
		)
		w:expectEqual("the bracket is told Ann won", done[1] and done[1].winner, 1)
		w:expect("with no leaver", done[1] ~= nil and done[1].leaver == nil and done[1].drawn == false)
		local stages = {}
		for _, e in w:events(cal, "MogShow") do
			table.insert(stages, e.args[1])
		end
		local seen = {}
		for _, s in stages do
			seen[s.stage] = (seen[s.stage] or 0) + 1
			w:expect("a spectator message carries no stop, lock or time of one", s.stopped == nil and s.locks == nil and s.ready == nil and s.stops == nil)
		end
		w:expect(
			"the spectator saw the start, both rounds and their results, and the end",
			seen.start == 1 and seen.round == 2 and seen.roundResult == 2 and seen.over == 1
		)
		for _, s in stages do
			if s.stage == "roundResult" then
				w:expect("a result reaches the spectator only from its reveal", s.now >= s.showAt)
				w:expect("it shows both scores", s.offs ~= nil and s.offs[1] == 0 and s.offs[2] > 0 and s.winnerSeat == 1)
			end
		end
		w:expect("a tournament match has no rematch", all(w, ann, "over")[1] ~= nil and all(w, ann, "over")[1].canRematch == false)
		w:advance(30)
		w:expect("everyone is out and free", svc.MogService.matchOf(ann) == nil and svc.MogService.matchOf(bea) == nil)
		w:expectEqual("a tournament match moves no aura", Game.profile(w, ann).flex, Config.Aura.StartAura)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- The first round's reveal positions of the NPC (seat 2), by how the human played, for the no-peeking case below.
	local npcRoundOne = {}

	-- Plays a battle against Pixel Pete (a Rookie) where Ann's stop is `plan(message)` (a time after the sweep, or nil for none).
	local function againstPete(w, plan, label)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, plan)
		local def = w:require("src/shared/Regulars.luau").List[1]
		local model = svc.RegularService.model(def.id)
		local roblox = require("@lune/roblox")
		ann.Character.HumanoidRootPart.Position = model.HumanoidRootPart.Position + roblox.Vector3.new(2, 0, 0)
		w:fire(ann, "MogChallenge", def.id)
		w:advance(0.2)
		w:expect("the battle started against the regular", all(w, ann, "start")[1] ~= nil and all(w, ann, "start")[1].opponentKind == "regular")
		w:expect(
			label .. ": it ends",
			until_(w, function()
				return count(w, ann, "exit") > 0
			end, 90)
		)
		return svc, Config, ann, def
	end

	scenario(
		t,
		"against a regular the NPC stops through the server like a player (P3): an exact stop beats a Rookie, and the NPC's stop is revealed",
		{ isStudio = true, seed = 11 },
		function(w)
			local svc, Config, ann, def = againstPete(w, crossing, "exact player")
			local over = all(w, ann, "over")[1]
			w:expect("Ann won", over ~= nil and over.winner == 1)
			local results = all(w, ann, "roundResult")
			local landed = 0
			for _, r in results do
				if r.missed[2] == false then
					landed += 1
					w:expect("the NPC's reveal has a position", type(r.positions[2]) == "number")
					w:expect("...and a score under the miss", r.offs[2] < Config.AuraClash.MissedOff)
				end
			end
			w:expect("the NPC stopped in at least one round", landed >= 1)
			npcRoundOne.exact = { missed = results[1].missed[2], position = results[1].positions[2] }
			w:expect("the server counted the NPC's stops with the player's", svc.MogService.clashStats().stops > #results)
			w:expect("no stop was refused", next(svc.MogService.clashStats().rejected) == nil)
			w:advance(Config.MogCutscene.RematchSeconds + 20)
			w:expect("the regular is free again", not svc.MogService.isBusy(def.id))
			w:expect("no error", #w.scheduler.errors == 0)
		end
	)

	scenario(
		t,
		"against a regular a player who never stops loses: the NPC really stops, and its first stop does not depend on the player's",
		{ isStudio = true, seed = 11 },
		function(w)
			local svc, Config, ann, def = againstPete(w, function()
				return nil
			end, "idle player")
			local over = all(w, ann, "over")[1]
			w:expect("the regular won (the player never stopped)", over ~= nil and over.winner == def.id)
			local results = all(w, ann, "roundResult")
			w:expect("two rounds were enough", #results >= 2)
			w:expect("the player's rounds were all misses", results[1].missed[1] == true)
			npcRoundOne.idle = { missed = results[1].missed[2], position = results[1].positions[2] }
			w:expect(
				"the regular's first stop is the same as when the player stopped on the crossing",
				npcRoundOne.exact ~= nil and npcRoundOne.exact.missed == npcRoundOne.idle.missed and npcRoundOne.exact.position == npcRoundOne.idle.position
			)
			w:advance(Config.MogCutscene.RematchSeconds + 20)
			w:expect("the regular is free again", not svc.MogService.isBusy(def.id))
			w:expect("no error", #w.scheduler.errors == 0)
		end
	)

	scenario(t, "a rematch plays a new clash from round 1", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.1
		end)
		start(w, ann, bea)
		w:expect(
			"the first battle ends",
			until_(w, function()
				return count(w, ann, "over") > 0
			end, 60)
		)
		local over = all(w, ann, "over")[1]
		w:expect("a rematch is offered", over.canRematch == true and over.rematch ~= nil)
		toSweep(w, { sweepAt = over.endsAt }, 0.1)
		w:fire(ann, "MogRematchVote", true)
		w:fire(bea, "MogRematchVote", true)
		w:advance(0.5)
		w:expect("a second start, marked as a rematch", count(w, ann, "start") == 2 and all(w, ann, "start")[2].rematch == true)
		w:expect(
			"a new round 1 opens",
			until_(w, function()
				return count(w, ann, "round") >= 3
			end, 30)
		)
		w:expectEqual("numbered from 1 again", all(w, ann, "round")[3].round, 1)
		w:expectEqual("with the score back to nothing", all(w, ann, "round")[3].mine, 0)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(t, "latency compensation: half the server-measured ping comes off a stop, clamped, and the clamp is counted", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		-- The fake ping is 0.05 s, so half is 0.025; a limit of 0.02 clamps every sample.
		Config.AuraClash.MaxCompensationSeconds = 0.02
		local ann, bea = pair(w)
		Game.autoStop(w, ann, crossing) -- lands 0.005 s after the centre in true time once only 0.02 is taken off
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.1
		end)
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		w:expect(
			"round 1 resolves",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 10)
		)
		local r = all(w, ann, "roundResult")[1]
		w:expectEqual("0.005 s past the centre at 2 half-bars a second is 1 off", r.offs[1], 1)
		local stats = svc.MogService.clashStats()
		w:expectEqual("every sample was clamped", stats.compClamped, stats.compSamples)
		w:expect("two samples were taken", stats.compSamples == 2 and r1.round == 1)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	-- Lets a scenario set what Player:GetNetworkPing returns for a player (the fake's method is fixed at 0.05): wraps the fake
	-- instance metatable's __index. Returns the table to set: pings[userId] = seconds (nil: the fake's own value).
	local function controlPings(player)
		local meta = getmetatable(player)
		local original = meta.__index
		local pings = {}
		meta.__index = function(inst, key)
			if key == "GetNetworkPing" then
				return function(self)
					local ping = pings[original(inst, "UserId")]
					if ping ~= nil then
						return ping
					end
					return original(inst, key)(self)
				end
			end
			return original(inst, key)
		end
		return pings
	end

	scenario(t, "a lag spike at the round's open does not give every stop the full compensation", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		local pings = controlPings(ann)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.1
		end)
		pings[1] = 0.30 -- a spike at the instant the round opens: half would be 0.15, clamped to 0.12
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		pings[1] = 0.02 -- ... then a clean line: she presses on the centre and the packet takes 0.01 s
		local delta = r1.sweepAt + crossing(r1) + 0.01 - w.workspace:GetServerTimeNow()
		w:advance(math.max(0, delta))
		w:fire(ann, "MogPick", 1)
		w:expect(
			"round 1 resolves",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 10)
		)
		local r = all(w, ann, "roundResult")[1]
		-- With the spike's 0.12 s held for the round the stop would be judged 0.11 s early (22 off); with the lower ping it is on
		-- the centre.
		w:expect(("the stop is judged with the clean ping: on the centre (got %d off)"):format(r.offs[1]), r.offs[1] <= 1)
		local stats = svc.MogService.clashStats()
		w:expect("the spike is still counted as a clamped sample", stats.compClamped == 1 and stats.compSamples == 2)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(t, "a stop refused as too early is not spent and does not use up the throttle", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.1
		end)
		start(w, ann, bea)
		local r1 = nextRound(w, ann, 1)
		-- Lands 10 ms into the sweep: judged 15 ms before it starts (fake ping 0.05, half taken off): too early.
		w:advance(math.max(0, r1.sweepAt + 0.01 - w.workspace:GetServerTimeNow()))
		w:fire(ann, "MogPick", 1)
		w:expectEqual("the early tap locks nothing", count(w, ann, "stopped"), 0)
		-- 50 ms later (inside the 0.1 s throttle gap): judged 35 ms into the sweep: it counts.
		w:advance(0.05)
		w:fire(ann, "MogPick", 1)
		w:expectEqual("the second tap, inside the gap, is locked", count(w, ann, "stopped"), 1)
		w:expectEqual("the early one was counted as refused by the rules", svc.MogService.clashStats().rejected.TooEarly, 1)
		w:expect(
			"round 1 resolves",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 10)
		)
		w:expectEqual("scored at 35 ms in: 93 off", all(w, ann, "roundResult")[1].offs[1], 93)
		w:fire(ann, "MogLeave")
		w:advance(1)
	end)

	scenario(
		t,
		"early stops are throttled to a floor: a hundred taps in the get-ready beat reach the rules a handful of times",
		{ isStudio = false },
		function(w)
			local svc, Config = boot(w)
			local ann, bea = pair(w)
			start(w, ann, bea)
			local r1 = nextRound(w, ann, 1)
			w:advance(math.max(0, r1.sweepAt - 0.3 - w.workspace:GetServerTimeNow()))
			for _ = 1, 100 do
				w:fire(ann, "MogPick", 1)
				w:advance(0.0005) -- 100 taps in 50 ms, all before the sweep
			end
			local early = svc.MogService.clashStats().rejected.TooEarly or 0
			w:expect(("some early taps reached the rules (%d)"):format(early), early >= 1)
			w:expect(("...but only a handful, one per EarlyRetrySeconds (%d)"):format(early), early <= math.ceil(0.05 / Config.AuraClash.EarlyRetrySeconds) + 1)
			w:expectEqual("none of them locked a stop", count(w, ann, "stopped"), 0)
			w:fire(ann, "MogLeave")
			w:advance(1)
		end
	)

	scenario(t, "someone leaving in the reveal lead: the spectators get the end and no stale round result after it", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local ann, bea = pair(w)
		local cal = Game.join(w, "Cal", { userId = 3 })
		Game.autoStop(w, ann, crossing)
		Game.autoStop(w, bea, function(message)
			return crossing(message) + 0.08
		end)
		local done = {}
		svc.MogService.startTournament({ player = ann }, { player = bea }, function(winnerId, drawn, leaver)
			table.insert(done, { winner = winnerId, drawn = drawn, leaver = leaver })
		end)
		w:expect(
			"round 1 is resolved and its result sent",
			until_(w, function()
				return count(w, ann, "roundResult") >= 1
			end, 30)
		)
		local result = all(w, ann, "roundResult")[1]
		w:expect("the reveal is still ahead", result.showAt > w.workspace:GetServerTimeNow())
		w:fire(bea, "MogLeave")
		w:advance(5)
		local stages = {}
		for _, e in w:events(cal, "MogShow") do
			table.insert(stages, e.args[1].stage)
		end
		w:expect("the spectator saw the end", table.find(stages, "over") ~= nil)
		w:expect("and no round result for the round that was cut short", table.find(stages, "roundResult") == nil)
		w:expect("the bracket was told Ann won and Bea left", done[1] ~= nil and done[1].winner == 1 and done[1].leaver == 2)
		w:expect("no error", #w.scheduler.errors == 0)
	end)
end
