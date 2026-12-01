--!nonstrict
-- Bottle Splash Team (R-0073, card game-bottle-splash-team): the pure rules of Shared.Sim.BottleSplash (B1, B5), the layout numbers of
-- Shared.BottleSplashLayout (U1) and the registration rows (B3). The server game and the payout are in
-- tests/scenarios/bottlesplash.scenario.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Sim = t.load("src/shared/Sim/BottleSplash.luau")
	local Layout = t.load("src/shared/BottleSplashLayout.luau")
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local C = Config.BottleSplash

	-- A time at which bottle `id` is in the middle of its belt.
	local function mid(s, id)
		return s.schedule[id].spawn + C.BeltSeconds / 2
	end

	-- The first bottle of a given owner (1, 2 or 0 for gold).
	local function find(s, owner, after)
		for _, b in s.schedule do
			if b.owner == owner and b.id > (after or 0) then
				return b
			end
		end
		error("no bottle of owner " .. owner)
	end

	t.test("B1: the same seed gives the same bottles; another seed gives others", function()
		local a, b, c = Sim.schedule(7), Sim.schedule(7), Sim.schedule(8)
		t.equal("same length", #a, #b)
		local same = true
		for i, bottle in a do
			if bottle.spawn ~= b[i].spawn or bottle.owner ~= b[i].owner or bottle.lane ~= b[i].lane then
				same = false
			end
		end
		t.check("the same seed, the same bottles", same)
		local differs = #a ~= #c
		for i, bottle in a do
			if c[i] and (bottle.spawn ~= c[i].spawn or bottle.owner ~= c[i].owner) then
				differs = true
			end
		end
		t.check("another seed gives other bottles", differs)
		t.check("a round has enough bottles for 4 waves (at least 40)", #a >= 40)
	end)

	t.test("B1: a belt keeps its bottles apart and every bottle has an owner and a belt", function()
		for seed = 1, 40 do
			local last = { -math.huge, -math.huge }
			local colours = { [0] = 0, 0, 0 }
			local sched = Sim.schedule(seed)
			for i, b in sched do
				t.check("ids run in order", b.id == i)
				t.check("a belt is 1 or 2 and an owner 0, 1 or 2", (b.lane == 1 or b.lane == 2) and b.owner >= 0 and b.owner <= 2)
				t.check("two bottles on a belt are at least LaneGap x JitterLow apart", b.spawn - last[b.lane] >= C.LaneGap * C.JitterLow - 0.002)
				last[b.lane] = b.spawn
				colours[b.owner] += 1
				t.check("a bottle spawns inside the round", b.spawn >= C.FirstAt and b.spawn < C.RoundSeconds)
			end
			t.check(("seed %d has blue, orange and gold bottles"):format(seed), colours[1] > 0 and colours[2] > 0 and colours[0] > 0)
		end
	end)

	t.test("B1: practice has no orange bottle", function()
		for seed = 1, 20 do
			for _, b in Sim.schedule(seed, true) do
				t.check("no orange in practice", b.owner ~= 2)
			end
		end
	end)

	t.test("B5: blue is player 1's, orange is player 2's; the other colour does nothing", function()
		local s = Sim.new(3)
		local blue, orange = find(s, 1), find(s, 2)
		local e = Sim.tap(s, 2, blue.id, mid(s, blue.id))
		t.equal("player 2 on a blue bottle", e.kind, "theirs")
		t.equal("nothing counted", s.splashes, 0)
		t.check("the bottle stays", s.hit[blue.id] == nil)
		e = Sim.tap(s, 1, blue.id, mid(s, blue.id))
		t.equal("player 1 on blue", e.kind, "splash")
		t.equal("one splash", s.splashes, 1)
		e = Sim.tap(s, 1, blue.id, mid(s, blue.id))
		t.equal("the same bottle twice", e.kind, "none")
		e = Sim.tap(s, 2, orange.id, mid(s, orange.id))
		t.equal("player 2 on orange", e.kind, "splash")
		t.equal("two splashes", s.splashes, 2)
		t.equal("a tap on an unknown bottle", Sim.tap(s, 1, 9999, 3).kind, "none")
		t.equal("a tap before the bottle spawns", Sim.tap(s, 1, find(s, 1, blue.id).id, 0).kind, "none")
		local late = find(s, 1, blue.id)
		t.equal("a tap after the bottle left the belt", Sim.tap(s, 1, late.id, late.spawn + C.BeltSeconds + 1).kind, "none")
	end)

	t.test("B5: a gold bottle needs both players within the window", function()
		local s = Sim.new(3, false, 0)
		local gold = find(s, 0)
		local t0 = mid(s, gold.id)
		local e = Sim.tap(s, 1, gold.id, t0)
		t.equal("the first tap lights half", e.kind, "gold1")
		t.equal("nothing counted yet", s.splashes, 0)
		e = Sim.tap(s, 1, gold.id, t0 + 0.1)
		t.equal("the same player again does nothing", e.kind, "none")
		e = Sim.tap(s, 2, gold.id, t0 + C.GoldWindow)
		t.equal("the pal at exactly the window", e.kind, "double")
		t.equal("a double is 2 splashes", s.splashes, 2)
		t.equal("one double", s.doubles, 1)
		t.check("the bottle is gone", s.hit[gold.id] == true)
		-- too late: the window closed, so the late tap lights its own half again
		local s2 = Sim.new(3, false, 0)
		local g2 = find(s2, 0)
		Sim.tap(s2, 1, g2.id, mid(s2, g2.id))
		e = Sim.tap(s2, 2, g2.id, mid(s2, g2.id) + C.GoldWindow + 0.05)
		t.equal("a tap just past the window starts a new double", e.kind, "gold1")
		t.equal("no splash", s2.splashes, 0)
		e = Sim.tap(s2, 1, g2.id, mid(s2, g2.id) + C.GoldWindow + 0.2)
		t.equal("and the first player then completes it", e.kind, "double")
	end)

	t.test("B2: the server's slack widens the window; the screen's does not", function()
		local tight, slack = Sim.new(5, false, 0), Sim.new(5, false, C.LagSlack)
		local g = find(tight, 0)
		for _, s in { tight, slack } do
			Sim.tap(s, 1, g.id, mid(s, g.id))
		end
		local late = mid(tight, g.id) + C.GoldWindow + C.LagSlack / 2
		t.equal("without slack it is late", Sim.tap(tight, 2, g.id, late).kind, "gold1")
		t.equal("with slack it is a double", Sim.tap(slack, 2, g.id, late).kind, "double")
		local way = Sim.new(5, false, C.LagSlack)
		Sim.tap(way, 1, g.id, mid(way, g.id))
		t.equal("past the slack it is late", Sim.tap(way, 2, g.id, mid(way, g.id) + C.GoldWindow + C.LagSlack + 0.05).kind, "gold1")
	end)

	t.test("practice: the pal half of a gold bottle starts lit, so one tap is a double", function()
		local s = Sim.new(4, true, C.LagSlack)
		local g = find(s, 0)
		local e = Sim.tap(s, 1, g.id, mid(s, g.id))
		t.equal("one tap on gold", e.kind, "double")
		t.equal("worth 2", s.splashes, 2)
	end)

	t.test("PO: a wave is 8 splashes, a double counts 2, and the round ends after 4 waves", function()
		local s = Sim.new(6, true)
		local waves, last = 0, nil
		local n = 0
		for _, b in s.schedule do
			if not s.done then
				local e = Sim.tap(s, 1, b.id, mid(s, b.id))
				last = e
				if e.wave then
					waves += 1
				end
				n += if e.kind == "double" then 2 elseif e.kind == "splash" then 1 else 0
				t.equal("the fill is the remainder", s.fill, if s.done then 0 else n % C.WaveSplashes)
				t.equal("waves is the floor of splashes over 8", s.waves, math.min(C.Waves, n // C.WaveSplashes))
			end
		end
		t.check("four waves were reached", s.done and s.waves == C.Waves)
		t.equal("four wave events", waves, C.Waves)
		t.equal("a tap after the end does nothing", Sim.tap(s, 1, 1, 1).kind, "none")
		local r = Sim.result(s)
		t.equal("the result", r.waves, C.Waves)
		t.check("the last event says a wave finished", last ~= nil)
	end)

	t.test("a miss costs nothing: the sim has no clock to lose", function()
		local s = Sim.new(6)
		local b = find(s, 1)
		Sim.tap(s, 1, b.id, 0) -- too early
		t.equal("no splash, no wave, not done", s.splashes + s.waves, 0)
		t.check("not done", not s.done)
		local source = fs.readFile("src/shared/Sim/BottleSplash.luau")
		t.check("the sim names no time penalty", string.find(string.lower(source), "penalty", 1, true) == nil)
	end)

	t.test("B1: the client and the server judge the same taps to the same score", function()
		local taps = {}
		local base = Sim.new(11)
		for _, b in base.schedule do
			if b.owner ~= 0 then
				table.insert(taps, { b.owner, b.id, mid(base, b.id) })
			end
		end
		local a, b = Sim.new(11, false, C.LagSlack), Sim.new(11, false, C.LagSlack)
		for _, tap in taps do
			Sim.tap(a, tap[1], tap[2], tap[3])
		end
		for i = #taps, 1, -1 do -- a different order of arrival makes no difference to single bottles
			Sim.tap(b, taps[i][1], taps[i][2], taps[i][3])
		end
		t.equal("the same splashes", a.splashes, b.splashes)
		t.equal("the same waves", a.waves, b.waves)
	end)

	t.test("U1: every device keeps the bottle cell at 72 px or more and the belts apart", function()
		for _, size in { { 454, 272 }, { 385, 300 }, { 900, 600 } } do
			local L = Layout.compute(size[1], size[2])
			local tag = ("%dx%d"):format(size[1], size[2])
			t.check(tag .. ": the cell is at least 72 px", L.cell >= Layout.MinCell)
			t.equal(tag .. ": the cell is 27 art pixels", L.cell, 27 * L.ap)
			t.check(tag .. ": the belts are centred within 1 px", math.abs(L.lane.x + L.lane.w / 2 - size[1] / 2) <= 1)
			t.check(tag .. ": belt 1 is above belt 2 with a gap", L.lane.y[2] >= L.lane.y[1] + L.lane.h + L.gap)
			t.check(tag .. ": the deck is under the belts", L.deck.y >= L.lane.y[2] + L.lane.h)
			t.check(tag .. ": everything is inside the field", L.deck.y + L.deck.h <= size[2] and L.lane.y[1] >= L.band)
			t.check(
				tag .. ": the own squirter is left of the centre line, the pal's is right",
				L.squirter.own.x + L.squirter.w <= size[1] // 2 and L.squirter.pal.x >= size[1] // 2
			)
			t.equal(tag .. ": the squirters are 3 art pixels from the centre line", size[1] // 2 - (L.squirter.own.x + L.squirter.w), 3 * L.ap)
			-- two bottles of a belt, as close as the schedule allows, do not overlap
			local gap = (L.lane.w - L.cell) * C.LaneGap * C.JitterLow / C.BeltSeconds
			t.check(tag .. ": neighbouring cells on a belt do not overlap", gap >= L.cell)
			t.check(tag .. ": the water bar and the pips share the band without overlap", L.bar.x + L.bar.w < L.pips.x)
			local x1 = Layout.cellAt(L, 1, 0)
			local x2 = Layout.cellAt(L, 2, 0)
			t.check(tag .. ": belt 1 starts at the left, belt 2 at the right", x1 < x2)
		end
	end)

	t.test("the water bar and the pips", function()
		t.equal("a full round lights every segment", Layout.segmentsLit(90, 90, 18), 18)
		t.equal("half the round, half the segments", Layout.segmentsLit(45, 90, 18), 9)
		t.equal("no time left, none", Layout.segmentsLit(0, 90, 18), 0)
		t.equal("one pip for each wave", Layout.pipsLit(3), 3)
		t.equal("no more pips than waves", Layout.pipsLit(9), C.Waves)
	end)

	t.test("B3: registered as a two-seat co-op game with the right rows", function()
		local Registry = t.load("src/shared/GameRegistry.luau")
		local row = Registry.get("BottleSplash")
		t.check("a registry row", row ~= nil)
		t.equal("kind coop", row.kind, "coop")
		t.equal("pays by wave", row.payout, "waves")
		t.equal("two seats", Config.SeatsRequired.BottleSplash, 2)
		t.equal("1 ticket a wave", Config.Payouts.BottleSplash.perWave, 1)
		t.equal("at most 4 tickets", Config.Payouts.BottleSplash.maxTickets, 4)
		t.check("one player can practise it", Config.CoopPractice.Games.BottleSplash == true)
		t.check("it is named", Config.GameNames.BottleSplash ~= nil)
		local stationService = fs.readFile("src/server/StationService.luau")
		t.check("StationService lists the module", string.find(stationService, "BottleSplash = require(Games.BottleSplash)", 1, true) ~= nil)
		local main = fs.readFile("src/client/Main.client.luau")
		t.check("the client lists the screen", string.find(main, "BottleSplash = require(script.Parent.Games.BottleSplash)", 1, true) ~= nil)
		local HowToPlay = t.load("src/client/HowToPlay.luau")
		local found = false
		for _, guide in HowToPlay do
			found = found or guide.gameType == "BottleSplash"
		end
		t.check("a how-to-play guide", found)
	end)

	t.test("B7: no loss framing in the words", function()
		for key, text in GameCopy.bottleSplash do
			local low = string.lower(text)
			for _, word in { "fail", "lost", "lose", "miss", "wrong", "oops", "hurry", "broken", "crash" } do
				t.check(("copy %s has no '%s'"):format(key, word), string.find(low, word, 1, true) == nil)
			end
		end
		local client = string.lower(fs.readFile("src/client/Games/BottleSplash.luau"))
		t.check("the screen has no red", string.find(client, "p.red", 1, true) == nil and string.find(client, "p.pink", 1, true) == nil)
		t.check(
			"the screen plays no buzzer or glass",
			string.find(client, "denied", 1, true) == nil and string.find(client, "stun", 1, true) == nil and string.find(client, "crunch", 1, true) == nil
		)
	end)
end
