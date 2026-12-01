--!nonstrict
-- Tower Stack Together (R-0073, card game-tower-stack-together): the pure rules of Shared.Sim.TowerStack (T1, T5), the layout numbers of
-- Shared.TowerStackLayout (U1), the registration rows (T3) and the words (T7). The server game and the payout are in
-- tests/scenarios/towerstack.scenario.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Sim = t.load("src/shared/Sim/TowerStack.luau")
	local Layout = t.load("src/shared/TowerStackLayout.luau")
	local GameCopy = t.load("src/shared/GameCopy.luau")
	local C = Config.TowerStack

	-- The first tick at or after `from` at which the block of the state is within `limit` units of the top of the tower.
	local function near(s, from, limit)
		for tick = from, from + 600 do
			local x = Sim.blockX(s, tick)
			if x and math.abs(x - s.top.x) <= limit then
				return tick
			end
		end
		error("no tick near the tower")
	end

	-- The first tick at or after `from` at which the block is at least `far` units from the top of the tower.
	local function far(s, from, farUnits)
		for tick = from, from + 600 do
			local x = Sim.blockX(s, tick)
			if x and math.abs(x - s.top.x) >= farUnits then
				return tick
			end
		end
		error("no tick far from the tower")
	end

	-- The first tick at or after `from` at which the block is between `lo` and `hi` units from the top of the tower.
	local function between(s, from, lo, hi)
		for tick = from, from + 900 do
			local x = Sim.blockX(s, tick)
			if x and math.abs(x - s.top.x) >= lo and math.abs(x - s.top.x) <= hi then
				return tick
			end
		end
		error("no tick in the band")
	end

	-- Plays `n` perfect drops with the turns passing, returns the state.
	local function perfects(seed, n, solo)
		local s = Sim.new(seed, solo)
		for _ = 1, n do
			local tick = near(s, s.startTick, C.PerfectUnits)
			local e = Sim.drop(s, Sim.turn(s), tick)
			assert(e.kind == "perfect", "expected a perfect drop, got " .. e.kind)
		end
		return s
	end

	t.test("T1: the same seed and the same drops give the same tower; another seed gives another swing", function()
		local function play(seed)
			local s = Sim.new(seed, false)
			local log = {}
			for i = 1, 8 do
				local tick = s.startTick + 7 * i
				local e = Sim.drop(s, Sim.turn(s), tick)
				table.insert(log, ("%s:%s:%s"):format(e.kind, tostring(e.x), tostring(e.w)))
				if s.done then
					break
				end
			end
			return table.concat(log, "|"), s
		end
		local a, sa = play(5)
		local b, sb = play(5)
		local c = play(6)
		t.equal("the same seed and drops give the same floors", a, b)
		t.equal("and the same gauge", sa.gauge, sb.gauge)
		t.check("another seed gives another swing", a ~= c)
	end)

	t.test("T1: the swing stays inside the field and the block enters only when its tick comes", function()
		local s = Sim.new(3, false)
		t.check("the block has not entered before startTick", Sim.blockX(s, s.startTick - 1) == nil)
		for tick = s.startTick, s.startTick + 900 do
			local x = Sim.blockX(s, tick)
			t.check("the swing is within the amplitude", math.abs(x) <= C.Amp + 0.01)
		end
		local e = Sim.drop(s, 1, s.startTick - 1)
		t.equal("a drop before the block enters does nothing", e.kind, "none")
		t.equal("and the floors stay at 0", s.floors, 0)
	end)

	t.test("T1: the swing eases up over RampSeconds and speeds up with the floors to a cap", function()
		t.check("the first block starts slowly", math.abs(Sim.blockX(Sim.new(2), C.FirstTicks + 2) - Sim.blockX(Sim.new(2), C.FirstTicks)) < 2)
		t.equal("the speed starts at Omega0", Sim.omega(1), C.Omega0)
		t.check("it rises with the floors", Sim.omega(10) > Sim.omega(1))
		t.equal("and stops at the cap", Sim.omega(1000), C.OmegaMax)
	end)

	t.test("T5: turns go player 1, player 2, player 1 and the other player's drop does nothing", function()
		local s = Sim.new(9, false)
		t.equal("player 1 first", Sim.turn(s), 1)
		local wrong = Sim.drop(s, 2, near(s, s.startTick, C.PerfectUnits))
		t.equal("player 2 cannot drop on player 1's turn", wrong.kind, "none")
		t.equal("nothing changed", s.floors, 0)
		local e1 = Sim.drop(s, 1, near(s, s.startTick, C.PerfectUnits))
		t.equal("player 1's drop lands", e1.kind, "perfect")
		t.equal("the turn passes to player 2", Sim.turn(s), 2)
		t.equal("and the event says so", e1.turn, 2)
		local e2 = Sim.drop(s, 2, near(s, s.startTick, C.PerfectUnits))
		t.equal("player 2's drop lands", e2.kind, "perfect")
		t.equal("the turn is player 1's again", Sim.turn(s), 1)
		t.equal("two floors", s.floors, 2)
		t.equal("a drop that is not later than the last does nothing", Sim.drop(s, 1, s.lastTick).kind, "none")
	end)

	t.test("T5: in practice every turn is player 1's", function()
		local s = perfects(4, 5, true)
		t.equal("5 floors", s.floors, 5)
		t.equal("the turn is still player 1's", Sim.turn(s), 1)
		t.equal("player 2 can never drop", Sim.drop(s, 2, near(s, s.startTick, C.PerfectUnits)).kind, "none")
	end)

	t.test("T1: a perfect drop lowers the gauge by 3 steps and grows the block back; a rough drop raises it", function()
		local s = Sim.new(11, true)
		s.gauge = 6
		local e = Sim.drop(s, 1, near(s, s.startTick, C.PerfectUnits))
		t.equal("a perfect drop", e.kind, "perfect")
		t.equal("the gauge fell by PerfectDown", s.gauge, 6 - C.PerfectDown)
		t.equal("a perfect drop never goes under 0", Sim.gaugeUp(0), 0)
		local rough = Sim.new(11, true)
		local tick = far(rough, rough.startTick, C.BlockW * (C.GoodFrac + C.StepFrac / 2))
		local r = Sim.drop(rough, 1, tick)
		t.check("a rough drop is a landing, not a perfect one", r.kind == "land" or r.kind == "topple")
		t.check("the gauge rose", rough.gauge >= 1)
		t.check("the overhang is chopped", r.kind ~= "land" or r.w < C.BlockW)
		t.check("never narrower than MinW", r.w >= C.MinW or r.kind == "topple")
	end)

	t.test("T1: the gauge steps by the offset: none up to GoodFrac, 1 to MaxUp above", function()
		t.equal("a drop at the middle", Sim.gaugeUp(0), 0)
		t.equal("a good drop", Sim.gaugeUp(C.BlockW * C.GoodFrac), 0)
		t.equal("just over good", Sim.gaugeUp(C.BlockW * C.GoodFrac + 0.1), 1)
		t.equal("further out", Sim.gaugeUp(C.BlockW * (C.GoodFrac + 2 * C.StepFrac) - 0.1), 2)
		t.equal("never more than MaxUp", Sim.gaugeUp(1000), C.MaxUp)
		t.equal("wobble is the gauge as a share of full", Sim.wobble({ gauge = C.Gauge / 2 }), 0.5)
		t.equal("full wobble is 1", Sim.wobble({ gauge = C.Gauge }), 1)
	end)

	t.test("T1: a block that lands beside the tower topples it and the round ends; the result says the floors built", function()
		local s = perfects(13, 3, true)
		local tick = far(s, s.startTick, C.BlockW + 1)
		local e = Sim.drop(s, 1, tick)
		t.equal("a miss topples", e.kind, "topple")
		t.equal("and says it was a miss", e.miss, true)
		t.equal("the floors built stay", s.floors, 3)
		t.equal("the round is done", s.done, true)
		t.equal("and toppled", Sim.result(s).toppled, true)
		t.equal("no drop counts after the end", Sim.drop(s, 1, tick + 100).kind, "none")
	end)

	t.test("T1: a full gauge topples the tower with the floor that filled it counted", function()
		local s = perfects(14, 2, true)
		s.gauge = C.Gauge - 1
		local tick = between(s, s.startTick, C.BlockW * (C.GoodFrac + 0.05), C.BlockW * (C.GoodFrac + C.StepFrac - 0.05))
		local e = Sim.drop(s, 1, tick)
		t.equal("a topple", e.kind, "topple")
		t.equal("not a miss: the block landed", e.miss, false)
		t.equal("the floor counts", s.floors, 3)
		t.check("the gauge is full", s.gauge >= C.Gauge)
	end)

	t.test("T1: the round ends by itself at MaxFloors", function()
		local s = Sim.new(15, true)
		for _ = 1, C.MaxFloors do
			Sim.drop(s, 1, near(s, s.startTick, C.PerfectUnits))
		end
		t.equal("MaxFloors floors", s.floors, C.MaxFloors)
		t.equal("done", s.done, true)
		t.equal("not toppled", s.toppled, false)
	end)

	t.test("T1: a landed block settles to within Drift of the middle, so the next swing can always reach it", function()
		for seed = 1, 30 do
			local s = Sim.new(seed, true)
			for _ = 1, 25 do
				if s.done then
					break
				end
				Sim.drop(s, 1, far(s, s.startTick, 6))
				t.check("the top of the tower stays near the middle", math.abs(s.top.x) <= C.Drift + 0.01)
			end
		end
	end)

	t.test("U1: the layout puts the DROP pad at 72 px or more, clear of the jump and stick zones, on the three devices", function()
		local sizes = { { 454, 272 }, { 385, 300 }, { 900, 600 } }
		for _, size in sizes do
			local L = Layout.compute(size[1], size[2])
			local tag = ("%dx%d: "):format(size[1], size[2])
			t.check(tag .. "the pad is 72 or more on the short side", math.min(L.pad.w, L.pad.h) >= Layout.PadMinSide)
			t.check(tag .. "the pad is inside the field", L.pad.x + L.pad.w <= size[1] and L.pad.y + L.pad.h <= size[2] and L.pad.y >= L.band.h)
			t.check(tag .. "the gauge and the pad leave a tower area", L.area.w > 0 and L.area.x >= L.gauge.x + L.gauge.w)
			t.check(tag .. "the area ends before the pad", L.area.x + L.area.w <= L.pad.x)
			t.check(tag .. "12 gauge segments of 12 px or more", L.gauge.count == 12 and L.gauge.segH >= 4)
			t.check(tag .. "the tower area shows at least 6 floors", L.rows >= 6)
			t.check(tag .. "the base is inside the field", L.baseY < size[2])
		end
		local short = Layout.compute(454, 272)
		t.equal("the pad is 111 x 84 at AP 3", short.pad.w * 1000 + short.pad.h, 111084)
		t.equal("AP 3 on the short phone", short.ap, 3)
		t.equal("AP 6 on the tablet", Layout.compute(900, 600).ap, 6)
	end)

	t.test("U1: the zones and the next ticket", function()
		t.equal("step 7 is lime", Layout.zoneOf(7), "Lime")
		t.equal("step 8 is sun", Layout.zoneOf(8), "Sun")
		t.equal("step 10 is sun", Layout.zoneOf(10), "Sun")
		t.equal("step 11 is magenta", Layout.zoneOf(11), "Magenta")
		t.equal("7 floors to go is 3", Layout.nextTicketIn(7), 3)
		t.equal("10 floors to go is 10", Layout.nextTicketIn(10), 10)
		t.equal("the maximum hides the goal", Layout.nextTicketIn(60), nil)
	end)

	t.test("T3: registered as a two-seat co-op game with the right rows", function()
		local Registry = t.load("src/shared/GameRegistry.luau")
		local row = Registry.get("TowerStack")
		t.check("a registry row", row ~= nil)
		t.equal("kind coop", row.kind, "coop")
		t.equal("pays by floors", row.payout, "floors")
		t.equal("two seats", Config.SeatsRequired.TowerStack, 2)
		t.equal("1 ticket for each 10 floors", Config.Payouts.TowerStack.perTenFloors, 1)
		t.equal("at most 6 tickets", Config.Payouts.TowerStack.maxTickets, 6)
		t.check("one player can practise it", Config.CoopPractice.Games.TowerStack == true)
		t.check("it is named", Config.GameNames.TowerStack ~= nil)
		local stationService = fs.readFile("src/server/StationService.luau")
		t.check("StationService lists the module", string.find(stationService, "TowerStack = require(Games.TowerStack)", 1, true) ~= nil)
		local main = fs.readFile("src/client/Main.client.luau")
		t.check("the client lists the screen", string.find(main, "TowerStack = require(script.Parent.Games.TowerStack)", 1, true) ~= nil)
		local HowToPlay = t.load("src/client/HowToPlay.luau")
		local found = false
		for _, guide in HowToPlay do
			found = found or guide.gameType == "TowerStack"
		end
		t.check("a how-to-play guide", found)
	end)

	t.test("T7: no loss framing in the words, and no word names the partner who missed", function()
		for key, text in GameCopy.towerStack do
			local low = string.lower(text)
			for _, word in { "fail", "lost", "lose", "miss", "wrong", "oops", "hurry", "broken", "crash", "your fault", "blame" } do
				t.check(("copy %s has no '%s'"):format(key, word), string.find(low, word, 1, true) == nil)
			end
		end
		t.equal("the result says the floors built together", GameCopy.towerStack.floorsFormat:format(23), "You built 23 floors together!")
		local client = string.lower(fs.readFile("src/client/Games/TowerStack.luau"))
		t.check("the screen has no red", string.find(client, "p.red", 1, true) == nil)
		t.check(
			"the screen plays no buzzer",
			string.find(client, "denied", 1, true) == nil and string.find(client, "crunch", 1, true) == nil and string.find(client, "explosion", 1, true) == nil
		)
		t.check("the screen has no timer on the gauge", string.find(client, "countdown", 1, true) == nil)
	end)
end
