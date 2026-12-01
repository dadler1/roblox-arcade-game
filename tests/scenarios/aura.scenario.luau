--!nonstrict
-- Scenario: aura on the server (card aura-battles P2, docs/review-policy-aura.md gates G1 to G6), with the real
-- DataService, AuraService, MogService and RegularService on the virtual clock. Covers the passive tick (30 s, worn pet,
-- Hat and Back by rarity, the daily cap, a missed tick never repaid), the server-only `Aura` attribute (a forged value is
-- ignored and overwritten), Hide aura and its payload, the casual win (base, take, 3 takes a victim, 1 a pair, the floor),
-- what stops a take (a block, Battles off, a lost friendship, a draw, a leaver before the first reveal, the kill switch),
-- leaving and rejoining, the regulars' pools, and that aura never calls addTickets or changes a battle result.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("aura", "mog", "policy")

	local SERVICES = { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "AuraService", "MogService", "RegularService" }

	-- The take ships live (P3 shows the stake line on the card); the scenario that checks the closed gate switches it off.
	local function boot(w, shipped: boolean?)
		Game.arena(w)
		local svc = Game.start(w, SERVICES)
		local Config = Game.config(w)
		Config.Aura.TakeLive = not shipped
		return svc, Config
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.25)
			waited += 0.25
		end
		return cond()
	end

	local function count(w, player, kind: string): number
		local n = 0
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				n += 1
			end
		end
		return n
	end

	local function last(w, player, kind: string)
		local found
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				found = e.args[1]
			end
		end
		return found
	end

	-- `from` challenges `to` and `to` accepts; returns once the battle has started.
	local function start(w, from, to)
		w:fire(from, "MogChallenge", to.UserId)
		w:advance(0.6)
		w:fire(to, "MogRespond", from.UserId, true)
		w:advance(0.2)
	end

	-- Plays a battle to its end and waits for both to be home; the stops come from Game.autoStop.
	local function fight(w, Config, from, to)
		local exits = { count(w, from, "exit"), count(w, to, "exit") }
		start(w, from, to)
		local done = until_(w, function()
			return count(w, from, "exit") > exits[1] and count(w, to, "exit") > exits[2]
		end, 200)
		w:expect("the battle ended", done)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
	end

	-- A friend list both ways.
	local function friends(...)
		return { ... }
	end

	local function setAura(w, name, flex: number, best: number?)
		local p = Game.profile(w, name)
		p.flex = flex
		p.auraBestBattle = best or flex
		p.auraBest = math.max(p.auraBest, p.auraBestBattle)
	end

	local function item(Catalog, kind: string, rarity: string)
		for _, it in Catalog.Items do
			if it.kind == kind and it.rarity == rarity then
				return it
			end
		end
		error("no " .. rarity .. " " .. kind .. " in the catalog")
	end

	-- Two players: the first stops dead on the centre every round and the other a tenth of a second after it, so the first always wins.
	local function pickers(w, winner, loser)
		Game.winLose(w, winner, loser)
	end

	-- A player who wins the rounds numbered in `wins` (a set of round numbers) and loses the others.
	local function stopsFor(wins: { [number]: boolean })
		return function(message)
			return Game.stopAfterCrossing(if wins[message.round] then 0 else 0.1)(message)
		end
	end

	-- The passive tick ----------------------------------------------------------------------------------------------------------

	scenario(t, "the passive tick pays every 30 seconds by the worn pet, Hat and Back, and stops at the daily cap", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local Catalog = w:require("src/shared/Catalog.luau")
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1 })
		local p = Game.profile(w, ann)
		w:expectEqual("a new player shows the start aura", ann:GetAttribute("Aura"), A.StartAura)

		-- Cadence: find the first tick, then each 30 s adds exactly one tick and nothing in between.
		w:expect(
			"a first tick lands",
			until_(w, function()
				return p.auraPassive > 0
			end, 40)
		)
		-- R-0067: a new player wears the free Common starter pet, so a tick is 0.2 + 0.4.
		w:expectEqual("a new player wears the starter pet", p.equipped.Pet, A.Passive.StarterPet)
		w:expectEqual("with the starter pet a tick is 0.6", p.auraPassive, 600)
		for i = 1, 3 do
			local before = p.auraPassive
			w:advance(A.Passive.TickSeconds - 5)
			w:expectEqual("no tick in between (" .. i .. ")", p.auraPassive, before)
			w:advance(5.5)
			w:expectEqual("one tick every 30 s (" .. i .. ")", p.auraPassive, before + 600)
		end

		-- Worn items: a Legendary pet, hat and back (owned and worn), and an item worn but not owned adds nothing.
		local pet, hat, back = item(Catalog, "Pet", "Legendary"), item(Catalog, "Hat", "Legendary"), item(Catalog, "Back", "Legendary")
		p.inventory[pet.id], p.inventory[hat.id], p.inventory[back.id] = true, true, true
		p.equipped.Pet, p.equipped.Hat, p.equipped.Back = pet.id, hat.id, back.id
		local before = p.auraPassive
		w:advance(A.Passive.TickSeconds + 1)
		-- the starter pet is now owned and not worn: it adds the collection 0.01
		-- pets only (R-0070): the hat and back add 0 (Config.Aura.Passive.Gear)
		w:expectEqual("a full Legendary set ticks 0.2 + 0.7 + 0 + 0 + 0.01", p.auraPassive - before, 910)
		p.inventory[hat.id] = nil
		before = p.auraPassive
		w:advance(A.Passive.TickSeconds + 1)
		w:expectEqual("a hat that is not owned adds nothing", p.auraPassive - before, 910)
		p.equipped.Pet = hat.id -- a Hat offered as the pet
		p.inventory[hat.id] = true
		before = p.auraPassive
		w:advance(A.Passive.TickSeconds + 1)
		-- the two owned pets now both count for the collection (0.01 each)
		w:expectEqual("the wrong kind in a slot adds nothing", p.auraPassive - before, 200 + 0 + 0 + 20)
		p.equipped.Pet, p.equipped.Hat, p.equipped.Back = nil, nil, nil

		-- A forged attribute is not read and is overwritten by the next publish.
		ann:SetAttribute("Aura", 99999)
		w:advance(A.Passive.TickSeconds + 1)
		w:expectEqual("the attribute is the server's number again", ann:GetAttribute("Aura"), p.flex + math.floor(p.auraPassive / A.Passive.StoreScale))
		w:expectEqual("the forged value never reached the profile", p.flex, A.StartAura)

		-- The daily cap: nothing is paid past it, and a missed tick is not repaid.
		local cap = A.Passive.DailyCap * A.Passive.StoreScale
		p.auraPassiveToday = { t = os.time(), earned = cap - 300 }
		before = p.auraPassive
		w:advance(A.Passive.TickSeconds * 4 + 1)
		w:expectEqual("the cap clips the ticks to what is left", p.auraPassive - before, 300)
		w:advance(A.Passive.TickSeconds * 3)
		w:expectEqual("and nothing is paid after the cap", p.auraPassive - before, 300)
		w:expect(
			"the cap-reached event was logged once",
			(function()
				local n = 0
				for _, e in svc.Analytics.recent() do
					if e.args and e.args.name == "AuraPassiveDay" then
						n += 1
					end
				end
				return n == 1
			end)()
		)
		w:expectEqual("no ticket moved", Game.tickets(w, ann), Config.StartingTickets)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "an idle player earns: the daily cap is the only limit", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1 })
		local p = Game.profile(w, ann)
		-- No input at all for ten intervals (nothing moves, nothing is said): the ticks still come, one per interval.
		w:advance(A.Passive.TickSeconds * 10)
		local ticks = p.auraPassive / 600 -- the starter pet is worn (R-0067)
		w:expect("ten idle intervals pay nine or ten ticks, none extra", ticks >= 9 and ticks <= 10)
	end)

	scenario(t, "with the gate closed there is no stake line and no take, and the base still pays", { isStudio = false }, function(w)
		local svc, Config = boot(w, true) -- `true`: leave the gate closed
		local A = Config.Aura
		w:expectEqual("the gate is closed", A.TakeLive, false)
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 400)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		w:fire(ann, "MogChallenge", bea.UserId)
		w:expect("no stake line is sent (there is no take to consent to)", last(w, bea, "incoming").stake == nil)
		w:advance(0.6)
		w:fire(bea, "MogRespond", ann.UserId, true)
		w:advance(0.2)
		w:expect(
			"the battle ends",
			until_(w, function()
				return count(w, ann, "exit") > 0
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("nothing was taken", pb.flex, 400 + A.LossBase)
		w:expectEqual("the winner got the base", pa.flex, A.StartAura + A.WinBase)
		w:expectEqual("no take was logged", #svc.AuraService.recentTakes(), 0)
		w:expectEqual("with no take there is no rematch notice either", count(w, ann, "rematchTake") + count(w, bea, "rematchTake"), 0)
	end)

	-- Settings ------------------------------------------------------------------------------------------------------------------

	scenario(
		t,
		"Hide aura clears the attribute, keeps earning, takes the player off the board, and bad payloads change nothing",
		{ isStudio = true },
		function(w)
			local svc, Config = boot(w)
			local A = Config.Aura
			local ann = Game.join(w, "Ann", { userId = 1 })
			local p = Game.profile(w, ann)
			w:expectEqual("shown by default", ann:GetAttribute("Aura"), A.StartAura)
			w:expectEqual("off the board by default", p.auraBoardOptIn, false)
			w:fire(ann, "MogSetting", { boardOptIn = true })
			w:expectEqual("the board opt-in is its own setting", p.auraBoardOptIn, true)
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
			w:fire(ann, "MogSetting", { hideAura = true })
			w:expectEqual("the profile says hidden", p.auraHidden, true)
			w:expectEqual("no number is published", ann:GetAttribute("Aura"), nil)
			w:expectEqual("hiding takes the player off the board", p.auraBoardOptIn, false)
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
			w:fire(ann, "MogSetting", { boardOptIn = true })
			w:expectEqual("a hidden player cannot opt in", p.auraBoardOptIn, false)
			until_(w, function()
				return p.auraPassive > 0
			end, 40)
			w:expect("a hidden player still earns", p.auraPassive > 0)
			w:expectEqual("and still has no attribute", ann:GetAttribute("Aura"), nil)
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
			w:fire(ann, "MogSetting", { hideAura = false })
			w:expectEqual("showing again publishes it", ann:GetAttribute("Aura"), A.StartAura)
			-- Payloads that are not exactly the settings change nothing and raise nothing.
			for _, bad in { "yes", 5, { hideAura = "yes" }, { battlesOff = 1 }, {}, { unknown = true }, { hideAura = true, battlesOff = "no" } } do
				w:advance(Config.Mog.SettingGapSeconds + 0.1)
				w:fire(ann, "MogSetting", bad)
				w:expectEqual("a bad payload changes nothing", p.auraHidden, false)
			end
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
			w:fire(ann, "MogSetting", true)
			w:expectEqual("the old boolean payload is still Battles off", p.duelsOff, true)
			w:expectEqual("and leaves the aura shown", ann:GetAttribute("Aura"), A.StartAura)
			w:expect("no error", #w.scheduler.errors == 0)
		end
	)

	-- The casual win and the take ---------------------------------------------------------------------------------------------

	scenario(t, "a friend's win pays the base and takes 10% of the loser's battle aura; a forged attribute changes nothing", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 300)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		pb.auraPassive = 7000
		-- A client cannot make itself rich or poor: attributes it sets are never read.
		ann:SetAttribute("Aura", 99999)
		bea:SetAttribute("Aura", 0)
		local tickets = { Game.tickets(w, ann), Game.tickets(w, bea) }
		local spied = 0
		local addTickets = svc.DataService.addTickets
		svc.DataService.addTickets = function(...)
			spied += 1
			return addTickets(...)
		end

		w:fire(ann, "MogChallenge", bea.UserId)
		local stake = nil
		for _, e in w:events(bea, "MogState") do
			if e.args[1].kind == "incoming" then
				stake = e.args[1].stake
			end
		end
		w:expectEqual(
			"the challenge card carries the stake line before Accept",
			stake,
			"Friends only. The winner takes up to 10% of the loser's battle aura (max 50)."
		)
		w:expectEqual("and Send", last(w, ann, "outgoing").stake, stake)
		w:advance(0.6)
		w:fire(bea, "MogRespond", ann.UserId, true)
		w:advance(0.2)
		w:expect(
			"the battle ends",
			until_(w, function()
				return count(w, ann, "exit") > 0 and count(w, bea, "exit") > 0
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)

		-- Policy PA-2.4: Ann took from Bea, and Ann now sits at the floor, so Bea has nothing to take back: the rematch pedestal says so.
		local noteA, noteB = last(w, ann, "rematchTake"), last(w, bea, "rematchTake")
		w:expect("both are told whether a rematch could take", noteA ~= nil and noteB ~= nil)
		w:expectEqual("no take today for Ann", noteA and noteA.takes, false)
		w:expectEqual("no take today for Bea", noteB and noteB.takes, false)
		w:expect("the notice follows the result and comes before the exit", count(w, ann, "rematchTake") == 1 and count(w, bea, "rematchTake") == 1)

		w:expectEqual("Ann: the start, the win base and 10% of 300", pa.flex, A.StartAura + A.WinBase + 30)
		w:expectEqual("Bea: 300 less the take, plus the loss base", pb.flex, 300 - 30 + A.LossBase)
		w:expectEqual("Bea's passive ledger is untouched by the take", pb.auraPassive >= 7000 and pb.auraPassive < 7000 + 2000, true)
		local msgA, msgB = last(w, ann, "aura"), last(w, bea, "aura")
		w:expect("the winner is told what she gained and took", msgA ~= nil and msgA.gained == A.WinBase and msgA.took == 30)
		w:expect(
			"the loser is told what they kept, never a loss",
			msgB ~= nil and msgB.gained == A.LossBase and msgB.kept == pb.flex and msgB.took == nil and msgB.lost == nil
		)
		w:expect(
			"the attribute is the server's number, not the forged one",
			ann:GetAttribute("Aura") == pa.flex + math.floor(pa.auraPassive / 1000) and bea:GetAttribute("Aura") == pb.flex + math.floor(pb.auraPassive / 1000)
		)
		local takes = svc.AuraService.recentTakes()
		w:expect(
			"the take is logged with both ids, for the developer only",
			#takes == 1 and takes[1].winner == 1 and takes[1].loser == 2 and takes[1].amount == 30
		)
		w:expect(
			"a take event went to analytics without ids",
			(function()
				for _, e in svc.Analytics.recent() do
					if e.args and e.args.name == "AuraTake" then
						return e.args.value == 30 and e.args.fields.CustomField02 == "player"
					end
				end
				return false
			end)()
		)
		w:expectEqual("no ticket source: addTickets was never called by aura", spied, 0)
		w:expect("tickets did not move", Game.tickets(w, ann) == tickets[1] and Game.tickets(w, bea) == tickets[2])
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(
		t,
		"the rematch notice: the loser may win the rematch and take back, so it says no take today only when neither can",
		{ isStudio = false },
		function(w)
			local _, Config = boot(w)
			local A = Config.Aura
			local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
			local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
			pickers(w, ann, bea)
			setAura(w, "Ann", 300)
			setAura(w, "Bea", 300)
			local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
			start(w, ann, bea)
			w:expect(
				"the battle ends",
				until_(w, function()
					return count(w, ann, "rematchTake") > 0 and count(w, bea, "rematchTake") > 0
				end, 200)
			)
			w:expectEqual("Ann took 30 from Bea", pa.flex, 300 + A.WinBase + 30)
			w:expectEqual("and Bea can still win the rematch and take from Ann: Ann is told", last(w, ann, "rematchTake").takes, true)
			w:expectEqual("Bea is told the same", last(w, bea, "rematchTake").takes, true)
			w:advance(Config.MogCutscene.RematchSeconds + 20)
			w:expectEqual("Bea kept 270 and the loss base", pb.flex, 300 - 30 + A.LossBase)
			w:expect("no error", #w.scheduler.errors == 0)
		end
	)

	scenario(t, "a pair takes once a day, a victim loses to three takes a day, and the floor holds, across a rejoin", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1, 3, 4, 5) })
		local cal = Game.join(w, "Cal", { userId = 3, friends = friends(2) })
		local dan = Game.join(w, "Dan", { userId = 4, friends = friends(2) })
		local eve = Game.join(w, "Eve", { userId = 5, friends = friends(2) })
		Game.autoStop(w, bea, Game.stopAfterCrossing(0.1))
		for _, p in { ann, cal, dan, eve } do
			Game.autoStop(w, p, Game.crossing)
		end
		setAura(w, "Bea", 400)
		local pb = Game.profile(w, bea)

		fight(w, Config, ann, bea)
		local afterFirst = pb.flex
		w:expectEqual("the first win takes 10%", afterFirst, 400 - 40 + A.LossBase)
		-- The same pair again: a half base, no take, and the loser's repeat base halves too.
		local pa = Game.profile(w, ann)
		local annBefore, beaBefore = pa.flex, pb.flex
		w:advance(20)
		fight(w, Config, ann, bea)
		w:expectEqual("a rematch with the same pair takes nothing", beaBefore - pb.flex <= 0, true)
		w:expectEqual("Ann got half the win base only", pa.flex - annBefore, A.WinBase / 2)
		w:expectEqual("Bea's loss base halved (repeat factor 0.5)", pb.flex - beaBefore, A.LossBase * 0.5)

		-- Second and third winners take; the fourth is refused: three takes a day from one victim.
		local solo = {}
		for _, winner in { cal, dan, eve } do
			w:advance(20)
			local profile = Game.profile(w, winner)
			local before = pb.flex
			fight(w, Config, winner, bea)
			solo[winner.Name] = { taken = before - pb.flex + A.LossBase, profile = profile }
		end
		w:expect("Cal takes", solo.Cal.taken > 0)
		w:expect("Dan takes", solo.Dan.taken > 0)
		w:expectEqual("Eve is refused: Bea already lost aura 3 times today", solo.Eve.taken, 0)
		w:expectEqual("three takes are on Bea's record", pb.auraLost.n, 3)
		w:expect("the floor held: half of her best", pb.flex >= A.FloorMin and pb.flex >= math.floor(pb.auraBestBattle * A.FloorShareOfBest))

		-- Rejoin: the limits are saved, not in server memory.
		local lost, flex = pb.auraLost.n, pb.flex
		Game.leave(w, "Bea", 3)
		local bea2 = Game.join(w, "Bea", { userId = 2, friends = friends(1, 3, 4, 5), settle = 3 })
		local pb2 = Game.profile(w, bea2)
		w:expectEqual("the battle ledger came back", pb2.flex, flex)
		w:expectEqual("so did the takes she has suffered", pb2.auraLost.n, lost)
		Game.autoStop(w, bea2, Game.stopAfterCrossing(0.1))
		w:advance(20)
		local fred = Game.join(w, "Fred", { userId = 6, friends = friends(2) })
		w.players._friends[2][6] = true
		Game.autoStop(w, fred, Game.crossing)
		local pf = Game.profile(w, fred)
		local before = pb2.flex
		fight(w, Config, fred, bea2)
		w:expectEqual("a fourth winner after the rejoin still takes nothing", before - pb2.flex + 0, -A.LossBase)
		w:expectEqual("the fourth winner only got the base", pf.flex, A.StartAura + A.WinBase)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "the winner's battle cap limits the take; the loser keeps the rest", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 2000)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		pa.flexToday = { t = os.time(), earned = A.BattleDailyCap - A.WinBase - 5 }
		fight(w, Config, ann, bea)
		w:expectEqual("Ann got the base and only what the cap left", pa.flex, A.StartAura + A.WinBase + 5)
		w:expectEqual("Bea lost only that", pb.flex, 2000 - 5 + A.LossBase)
		w:expectEqual("Ann sits at the cap", pa.flexToday.earned, A.BattleDailyCap)
	end)

	-- What stops a take -----------------------------------------------------------------------------------------------------------

	scenario(t, "a block or Battles off during the battle stops the take; the base still pays", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local cases = {
			{
				"a block",
				function(bea)
					w:advance(Config.Mog.BlockedGapSeconds + 0.1)
					w:fire(bea, "MogBlocked", { 11 })
				end,
			},
			{
				"Battles off",
				function(bea)
					w:advance(Config.Mog.SettingGapSeconds + 0.1)
					w:fire(bea, "MogSetting", true)
				end,
			},
		}
		for i, case in cases do
			local id = i * 10
			local ann = Game.join(w, "Ann" .. i, { userId = id + 1, friends = friends(id + 2) })
			local bea = Game.join(w, "Bea" .. i, { userId = id + 2, friends = friends(id + 1) })
			pickers(w, ann, bea)
			setAura(w, bea.Name, 400)
			local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
			start(w, ann, bea)
			case[2](bea)
			w:expect(
				"the battle ends (" .. case[1] .. ")",
				until_(w, function()
					return count(w, ann, "exit") > 0 and count(w, bea, "exit") > 0
				end, 200)
			)
			w:advance(Config.MogCutscene.RematchSeconds + 20)
			w:expectEqual(case[1] .. ": nothing was taken", pb.flex, 400 + A.LossBase)
			w:expectEqual(case[1] .. ": the winner got the base only", pa.flex, A.StartAura + A.WinBase)
			w:expectEqual(case[1] .. ": and no take was suffered", pb.auraLost.n, 0)
			local note = last(w, ann, "rematchTake")
			w:expect(case[1] .. ": a rematch is never said to take (PA-2.4)", note == nil or note.takes == false)
			w:expect(case[1] .. ": the loser's aura is still shown", bea:GetAttribute("Aura") == pb.flex + math.floor(pb.auraPassive / 1000))
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a loser who reports mid-battle still suffers the take, and the pair is kept apart afterwards", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 300)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		start(w, ann, bea)
		w:expect(
			"round 1 is scored: Bea is behind",
			until_(w, function()
				local round = last(w, bea, "round")
				return round ~= nil and round.round >= 2
			end, 120)
		)
		w:fire(bea, "MogReport", 1, "Rude")
		w:advance(0.5)
		w:expect("the report is filed and the battle goes on", #svc.MogService.reports == 1 and svc.MogService.matchOf(bea) ~= nil)
		w:expect(
			"the battle ends",
			until_(w, function()
				return count(w, ann, "exit") > 0 and count(w, bea, "exit") > 0
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("Ann took 10% of Bea's 300 despite the report", pa.flex, A.StartAura + A.WinBase + 30)
		w:expectEqual("Bea paid it", pb.flex, 300 - 30 + A.LossBase)
		w:expect("no rematch was offered to the reported pair", last(w, ann, "rematchTake") == nil)
		w:expect("they cannot be matched again this visit", svc.MogService.isBlockedPair(ann, bea))
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a friendship that ended before the cache ran out is re-asked at the end", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		Config.Mog.FriendCacheSeconds = 5 -- a friendship is remembered briefly, so the end of the battle asks again
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 400)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		start(w, ann, bea)
		-- The Roblox friend list changed while the battle ran: the verdict at the end is "no".
		w.players._friends[1] = {}
		w.players._friends[2] = {}
		w:expect(
			"the battle ends",
			until_(w, function()
				return count(w, ann, "exit") > 0 and count(w, bea, "exit") > 0
			end, 400)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("not friends any more: nothing was taken", pb.flex, 400 + A.LossBase)
		w:expectEqual("the winner got the base only", pa.flex, A.StartAura + A.WinBase)
	end)

	scenario(t, "a temporary (unsaved) profile is neither taken from nor takes: the base still pays", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		w.datastore:failNext("UpdateAsync", 4)
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1), settle = 15 })
		w:expect("Bea has a temporary profile", svc.DataService.isTemporary(bea))
		pickers(w, ann, bea)
		setAura(w, "Bea", 400)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		fight(w, Config, ann, bea)
		w:expectEqual("nothing was taken from the unsaved profile", pb.flex, 400 + A.LossBase)
		w:expectEqual("the saved winner got the base only", pa.flex, A.StartAura + A.WinBase)
		w:expectEqual("no take was logged", #svc.AuraService.recentTakes(), 0)
	end)

	scenario(t, "the kill switch turns every take off and takes the stake line off the card", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		A.TakePercent = 0
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 2000)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		w:fire(ann, "MogChallenge", bea.UserId)
		local incoming = last(w, bea, "incoming")
		w:expect("the card carries no stake line", incoming ~= nil and incoming.stake == nil)
		w:advance(0.6)
		w:fire(bea, "MogRespond", ann.UserId, true)
		w:advance(0.2)
		w:expect(
			"the battle ends",
			until_(w, function()
				return count(w, ann, "exit") > 0
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expectEqual("nothing taken", pb.flex, 2000 + A.LossBase)
		w:expectEqual("the base still pays", pa.flex, A.StartAura + A.WinBase)
		w:expectEqual("no take was logged", #svc.AuraService.recentTakes(), 0)
		-- Regulars: the same switch.
		local before = pa.flex
		svc.AuraService.settleRegular(ann, -3, "win")
		w:expectEqual("a regular's pool pays nothing either: only the base", pa.flex - before, A.WinBase)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a draw pays both the draw base and takes nothing", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		-- Two rounds in all: one each is level, so the battle is a draw.
		Config.AuraClash.MaxRounds = 2
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		setAura(w, "Ann", 300)
		setAura(w, "Bea", 300)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		Game.autoStop(w, ann, stopsFor({ [1] = true }))
		Game.autoStop(w, bea, stopsFor({ [2] = true }))
		fight(w, Config, ann, bea)
		w:expect("it was a draw", last(w, ann, "over").drawn == true)
		w:expect("a draw pays both the draw base", pa.flex == 300 + A.DrawBase and pb.flex == 300 + A.DrawBase)
		w:expectEqual("a draw takes nothing", #svc.AuraService.recentTakes(), 0)
		w:expectEqual("so nothing was suffered", pb.auraLost.n + pa.auraLost.n, 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(
		t,
		"leaving before the first round result pays and takes nothing; leaving after it loses the battle and the take stands",
		{ isStudio = false },
		function(w)
			local svc, Config = boot(w)
			local A = Config.Aura
			local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
			local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
			pickers(w, ann, bea)
			setAura(w, "Bea", 300)
			local pa, pb = Game.profile(w, ann), Game.profile(w, bea)

			-- Before the first round result: Bea leaves the battle at once.
			start(w, ann, bea)
			w:fire(bea, "MogLeave")
			w:advance(Config.MogCutscene.RematchSeconds + 30)
			w:expectEqual("a no-contest pays the stayer nothing", pa.flex, A.StartAura)
			w:expectEqual("and takes nothing from the leaver", pb.flex, 300)
			w:expectEqual("no aura message was sent", count(w, ann, "aura"), 0)

			-- After the first round result: Bea disconnects. The win stands, the take stands, the leaver gets no base.
			w:advance(Config.Mog.DeclineCooldownSeconds)
			start(w, ann, bea)
			w:expect(
				"a round was revealed",
				until_(w, function()
					return count(w, ann, "roundResult") > 0
				end, 120)
			)
			Game.leave(w, "Bea", 3)
			w:advance(Config.MogCutscene.RematchSeconds + 30)
			w:expectEqual("Ann got the win base and the take", pa.flex, A.StartAura + A.WinBase + 30)
			local saved = w.datastore:peek(svc.DataService.activeStoreName(), "u_2")
			w:expect("Bea's save has the take (the final save waited for the payout)", saved ~= nil and saved.flex == 270)
			w:expect("no error", #w.scheduler.errors == 0)
		end
	)

	scenario(t, "a friendship the server no longer remembers takes nothing, even when the loser disconnects", { isStudio = false }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		Config.Mog.FriendCacheSeconds = 5
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 300)
		local pa = Game.profile(w, ann)
		start(w, ann, bea)
		w:expect(
			"a round was revealed",
			until_(w, function()
				return count(w, ann, "roundResult") > 0
			end, 120)
		)
		Game.leave(w, "Bea", 3)
		w:advance(Config.MogCutscene.RematchSeconds + 30)
		w:expectEqual("Ann is paid the win base only: the friendship answer was too old to take on", pa.flex, A.StartAura + A.WinBase)
		local saved = w.datastore:peek(svc.DataService.activeStoreName(), "u_2")
		w:expect("and Bea's save agrees: nothing was taken", saved ~= nil and saved.flex == 300)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a winner who leaves during the last round result is paid no base and takes nothing", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		pickers(w, ann, bea)
		setAura(w, "Bea", 300)
		local pb = Game.profile(w, bea)
		start(w, ann, bea)
		-- Ann has won both rounds once the second result is out; she leaves while it shows.
		w:expect(
			"two round results",
			until_(w, function()
				return count(w, bea, "roundResult") >= 2
			end, 120)
		)
		Game.leave(w, "Ann", 3)
		w:advance(Config.MogCutscene.RematchSeconds + 30)
		w:expectEqual("the stayer keeps everything: the leaving winner took nothing", pb.flex, 300 + A.LossBase)
	end)

	scenario(t, "a rematch asks about the friendship again: friends rematch, strangers do not", { isStudio = false }, function(w)
		local _, Config = boot(w)
		Config.Mog.FriendCacheSeconds = 5 -- the answer from the challenge is old by the time the rematch is voted
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		local cal = Game.join(w, "Cal", { userId = 3, friends = friends(4) })
		local dan = Game.join(w, "Dan", { userId = 4, friends = friends(3) })
		pickers(w, ann, bea)
		pickers(w, cal, dan)
		local function rematch(first, second)
			start(w, first, second)
			w:expect(
				"it ends with a result",
				until_(w, function()
					return count(w, first, "over") > 0
				end, 200)
			)
			w:advance(2)
			w:fire(first, "MogRematchVote", true)
			w:fire(second, "MogRematchVote", true)
			until_(w, function()
				return count(w, first, "start") >= 2
			end, 10)
		end
		rematch(ann, bea)
		w:expectEqual("friends: the rematch started", count(w, ann, "start"), 2)
		w:advance(Config.MogCutscene.RematchSeconds + 120)
		-- The second pair stops being friends before they vote.
		start(w, cal, dan)
		w:expect(
			"the second pair's battle has a result",
			until_(w, function()
				return count(w, cal, "over") > 0
			end, 200)
		)
		w.players._friends[3] = {}
		w.players._friends[4] = {}
		w:advance(6)
		w:fire(cal, "MogRematchVote", true)
		w:fire(dan, "MogRematchVote", true)
		w:advance(10)
		w:expectEqual("strangers: no rematch", count(w, cal, "start"), 1)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a draw forfeited in the last round result pays the stayer the draw base and the leaver nothing", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		Config.AuraClash.MaxRounds = 2
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		setAura(w, "Ann", 300)
		setAura(w, "Bea", 300)
		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		Game.autoStop(w, ann, stopsFor({ [1] = true }))
		Game.autoStop(w, bea, stopsFor({ [2] = true }))
		start(w, ann, bea)
		w:expect(
			"both rounds are revealed",
			until_(w, function()
				return count(w, ann, "roundResult") >= 2
			end, 120)
		)
		Game.leave(w, "Bea", 3)
		w:advance(Config.MogCutscene.RematchSeconds + 30)
		w:expectEqual("the stayer is paid the draw base", pa.flex, 300 + A.DrawBase)
		w:expectEqual("the leaver is paid nothing and nothing is taken", pb.flex, 300)
	end)

	scenario(t, "aura never changes a battle result", { isStudio = false }, function(w)
		local _, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1, friends = friends(2) })
		local bea = Game.join(w, "Bea", { userId = 2, friends = friends(1) })
		-- Who stops nearer the centre decides; the late stopper is whoever `late` names.
		local late = { ann = false, bea = true }
		Game.autoStop(w, ann, function(message)
			return Game.stopAfterCrossing(if late.ann then 0.1 else 0)(message)
		end)
		Game.autoStop(w, bea, function(message)
			return Game.stopAfterCrossing(if late.bea then 0.1 else 0)(message)
		end)
		local function result(annAura: number, beaAura: number, annLate: boolean, hidden: boolean)
			setAura(w, "Ann", annAura)
			setAura(w, "Bea", beaAura)
			Game.profile(w, ann).auraHidden = hidden
			Game.profile(w, bea).auraHidden = not hidden
			late.ann, late.bea = annLate, not annLate
			local overs = count(w, ann, "over")
			fight(w, Config, ann, bea)
			w:advance(Config.Mog.DeclineCooldownSeconds)
			w:expectEqual("one result per battle", count(w, ann, "over"), overs + 1)
			return last(w, ann, "over").winner
		end
		-- The same stops give the same winner whoever has more aura, hides it or wears more.
		w:expectEqual("high aura wins with the nearer stop", result(5000, 10, false, false), 1)
		w:expectEqual("low aura wins with the nearer stop", result(10, 5000, false, true), 1)
		w:expectEqual("high aura loses with the farther stop", result(5000, 10, true, false), 2)
		w:expectEqual("low aura loses with the farther stop", result(10, 5000, true, true), 2)
	end)

	-- Regulars ----------------------------------------------------------------------------------------------------------------------

	scenario(t, "a regular's pool pays a bounded take, keeps its floor, and a player takes three a day across rejoins", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1 })
		local pa = Game.profile(w, ann)
		local gained = {}
		for i = 1, 4 do
			pa.flexToday = { t = 0, earned = 0 } -- the battle cap is not what this checks
			local before = pa.flex
			svc.AuraService.settleRegular(ann, -(i + 1), "win")
			gained[i] = pa.flex - before - A.WinBase
		end
		w:expect("the first three wins take from a pool", gained[1] > 0 and gained[2] > 0 and gained[3] > 0)
		w:expectEqual("the fourth takes nothing: three a day per player", gained[4], 0)
		for i = 1, 3 do
			local pool = svc.AuraService.poolOf(-(i + 1))
			w:expect(
				"a pool starts between its min and max and never falls under its floor",
				pool.max >= A.Regulars.PoolMin and pool.max <= A.Regulars.PoolMax and pool.aura >= A.Regulars.Floor
			)
			w:expectEqual("a take is 10% of the pool at most", gained[i] <= math.min(math.floor(pool.max * A.TakePercent), A.TakeMax), true)
		end
		-- Rejoining does not reset the day.
		Game.leave(w, "Ann", 3)
		local ann2 = Game.join(w, "Ann", { userId = 1, settle = 3 })
		local p2 = Game.profile(w, ann2)
		p2.flexToday = { t = 0, earned = 0 }
		local before = p2.flex
		svc.AuraService.settleRegular(ann2, -9, "win")
		w:expectEqual("after a rejoin the same three-a-day limit holds", p2.flex - before, A.WinBase)
		-- A loss and a draw take nothing, and a regular's pool never grows from a player's loss.
		local pool = svc.AuraService.poolOf(-2)
		local poolBefore = pool.aura
		svc.AuraService.settleRegular(ann2, -2, "loss")
		w:expectEqual("a loss to a regular leaves its pool alone", pool.aura, poolBefore)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a battle against a regular pays aura through the same ledger", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoStop(w, ann, Game.crossing)
		local pa = Game.profile(w, ann)
		local def = w:require("src/shared/Regulars.luau").List[1]
		local model = svc.RegularService.model(def.id)
		ann.Character.HumanoidRootPart.Position = model.HumanoidRootPart.Position + roblox.Vector3.new(2, 0, 0)
		w:fire(ann, "MogChallenge", def.id)
		w:advance(0.5)
		w:expect(
			"a battle with a regular ended",
			until_(w, function()
				return count(w, ann, "aura") > 0
			end, 240)
		)
		local over = last(w, ann, "over")
		local msg = last(w, ann, "aura")
		local won, drawn = over.winner == ann.UserId, over.drawn
		local base = if drawn then A.DrawBase elseif won then A.WinBase else A.LossBase
		w:expectEqual("the base matches the result", msg.gained, base)
		w:expect("the ledger moved by the base and any take", pa.flex == A.StartAura + base + (msg.took or 0))
		w:expect("only a win takes", msg.took == nil or won)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- Source scan ------------------------------------------------------------------------------------------------------------------

	scenario(t, "no aura code touches tickets or accepts an amount from a client", { isStudio = true }, function(w)
		boot(w)
		local function code(path: string): string
			local text = fs.readFile(path)
			return (text:gsub("%-%-[^\n]*", ""))
		end
		for _, path in { "src/server/AuraService.luau", "src/server/AuraLedger.luau", "src/shared/AuraRules.luau", "src/shared/AuraTitles.luau" } do
			local source = code(path)
			w:expect(path .. " never mentions addTickets", string.find(source, "addTickets", 1, true) == nil)
			w:expect(path .. " owns no remote handler", string.find(source, "OnServerEvent", 1, true) == nil)
		end
		local service = code("src/server/AuraService.luau")
		w:expectEqual("AuraService reads the attribute only to compare it with the profile's number", select(2, service:gsub('GetAttribute%("Aura"%)', "")), 2)
		local mog = code("src/server/MogService.luau")
		w:expect(
			"MogService hands AuraService only a verdict and ids, never an amount",
			string.find(mog, "AuraService.settlePlayers(a.player, b.player, if drawn then nil else winnerId, canTake, leaverId)", 1, true) ~= nil
		)
		w:expect("the setting payload is read as three booleans", string.find(mog, "setting.battlesOff, setting.hideAura, setting.boardOptIn", 1, true) ~= nil)
	end)

	-- The set bonus (R-0043 P5, AC11) ------------------------------------------------------------------------------------------------

	scenario(t, "a worn complete set adds the set bonus to the passive ledger, and never on a forfeit or at the cap", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		Config.AuraClash.SetsLive = true -- sets ship off (pets only, R-0070); this checks the bonus path with them on
		local A = Config.Aura
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bob = Game.join(w, "Bob", { userId = 2 })
		local pa, pb = Game.profile(w, ann), Game.profile(w, bob)
		local function wear(p, hat: string?, back: string?, pet: string?)
			for slot, id in { Hat = hat, Back = back, Pet = pet } do
				p.inventory[id] = true
			end
			p.equipped.Hat, p.equipped.Back, p.equipped.Pet = hat, back, pet
		end
		local function fresh(p)
			p.auraPairs = {}
			p.flexToday = { t = 0, earned = 0 }
		end
		local function passive(p)
			return p.auraPassive
		end
		wear(pa, "SnackBarCap", "PopcornPack", "PopcornBee")
		wear(pb, "EspressoBeanie", "PopcornPack", "BobaFrog") -- two sets mixed: no set

		-- The set bonus is paid unconditionally, and the client shows the disclosure before it can pay.
		w:expectEqual("the disclosure ships with the bonus", Config.AuraClash.DisclosureShown, true)
		w:expectEqual("PerksLive stays false", Config.AuraClash.Perk.PerksLive, false)
		w:expectEqual("the perk never scores a round", Config.AuraClash.Perk.ScoresOutcome, false)

		-- A casual win with a complete set: 25 percent of the 10 base, 2.5 aura, in the passive ledger.
		fresh(pa)
		fresh(pb)
		local before = passive(pa)
		local flexBefore = pa.flex
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual("a win in a complete set adds 2.5 aura of bonus to the passive ledger", passive(pa) - before, 2500)
		w:expectEqual("the battle ledger got the base only", pa.flex - flexBefore, A.WinBase)
		w:expectEqual("the payload tells the player", last(w, ann, "aura").setBonus, 2.5)
		w:expectEqual("the battle record holds the bonus in milli", pa.flexToday.bonus, 2500)
		w:expectEqual("the opponent in a mixed outfit gets none", passive(pb), 0)
		w:expectEqual("and hears of none", last(w, bob, "aura").setBonus, nil)
		w:expectEqual("the hall of fame figure is the battle ledger", pa.auraBestBattle, pa.flex)

		-- The same pair again: the repeat factor halves the base, and the bonus with it.
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual("a second win over the same player: 1.25", passive(pa) - before, 1250)

		-- Two of three pieces give nothing.
		fresh(pa)
		pa.equipped.Back = nil
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual("two of three pieces give no bonus", passive(pa) - before, 0)
		wear(pa, "SnackBarCap", "PopcornPack", "PopcornBee")

		-- A set item that is worn but not owned gives nothing.
		fresh(pa)
		pa.inventory.PopcornBee = nil
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual("a piece that is not owned gives no bonus", passive(pa) - before, 0)
		pa.inventory.PopcornBee = true

		-- A forfeit pays no bonus to either side.
		fresh(pa)
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, bob.UserId)
		w:expectEqual("the stayer of a forfeit is paid the win base and no bonus", passive(pa) - before, 0)

		-- A draw and a finished loss.
		fresh(pa)
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, nil, false, nil)
		w:expectEqual("a draw adds 0.75", passive(pa) - before, 750)
		fresh(pa)
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, bob.UserId, false, nil)
		w:expectEqual("a finished loss adds 0.5", passive(pa) - before, 500)

		-- A battle against a regular: the same bonus, after the take.
		fresh(pa)
		before = passive(pa)
		svc.AuraService.settleRegular(ann, -3, "win")
		w:expectEqual("a win over a regular adds 2.5", passive(pa) - before, 2500)
		w:expectEqual("and the payload says so", last(w, ann, "aura").setBonus, 2.5)

		-- At the cap there is no room for base or bonus: the bonus is counted on the battle cap, not on top of it.
		pa.flexToday = { t = os.time(), earned = A.BattleDailyCap, bonus = 0 }
		pa.auraPairs = {}
		before = passive(pa)
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual("at the battle cap a win pays no bonus either", passive(pa) - before, 0)
		pa.flexToday = { t = os.time(), earned = A.BattleDailyCap - 10, bonus = 0 }
		pa.auraPairs = {}
		svc.AuraService.settlePlayers(ann, bob, ann.UserId, false, nil)
		w:expectEqual(
			"with 10 of room the base takes it all, the bonus is left with none",
			pa.flexToday.earned * 1000 + (pa.flexToday.bonus or 0),
			A.BattleDailyCap * 1000
		)
	end)
end
