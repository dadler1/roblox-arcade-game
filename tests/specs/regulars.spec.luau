-- NPC regulars (NPC1): the data is valid, each habit is learnable and never
-- reads the current pick, the aisle graph and routes, the wander state machine
-- and the animation cap.

return function(t)
	local Regulars = t.load("src/shared/Regulars.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")

	-- The data -------------------------------------------------------------
	t.check("about six regulars", #Regulars.List == 6)
	local names, seenHabit = {}, {}
	for _, r in Regulars.List do
		t.check(r.key .. " has a unique name", not names[r.name])
		names[r.name] = true
		t.check(r.key .. " id is negative (never a user id)", r.id < 0)
		t.equal(r.key .. " is found by id", Regulars.get(r.id), r)
		t.equal(r.key .. " is found by key", Regulars.byName(r.key), r)
		t.check(r.key .. " has a tell line", type(r.tell) == "string" and r.tell ~= "")
		seenHabit[r.habit.kind] = true
		if r.hat then
			local item = Catalog.get(r.hat)
			t.check(r.key .. " hat is a catalog Hat", item ~= nil and item.kind == "Hat")
		end
		if r.back then
			local item = Catalog.get(r.back)
			t.check(r.key .. " back is a catalog Back item", item ~= nil and item.kind == "Back")
		end
		t.check(r.key .. " has a themed outfit (hat or back)", r.hat ~= nil or r.back ~= nil)
		if r.signature then
			t.check(r.key .. " signature fits the Signature slot", MogMoves.fitsSlot("Signature", Catalog.get(r.signature)))
		end
		for move, emote in r.moves do
			t.check(r.key .. " " .. move .. " emote fits its slot", MogMoves.fitsSlot(move, Catalog.get(emote)))
		end
		local h = r.habit
		t.check(r.key .. " habit starts with a real move", h.first == nil or MogMoves.isMove(h.first))
		t.check(r.key .. " favourite is a real move", h.move == nil or MogMoves.isMove(h.move))
	end
	t.check(
		"at least four different habits",
		(function()
			local n = 0
			for _ in seenHabit do
				n += 1
			end
			return n >= 4
		end)()
	)
	t.equal("Pixel Pete opens with Disrespect", Regulars.byName("PixelPete").habit.first, "Disrespect")
	t.equal("Joystick Jo favours Aura Farm", Regulars.byName("JoystickJo").habit.move, "Aura")

	-- Habits ---------------------------------------------------------------
	local function beatenBy(move)
		for _, id in MogMoves.Order do
			if MogMoves.beats(id, move) then
				return id
			end
		end
	end
	local rng = t.Random.new(7)

	local pete = Regulars.byName("PixelPete")
	for i = 1, 20 do
		t.equal("Pete's first read is Disrespect " .. i, (RegularRules.choose(pete, {}, rng)), "Disrespect")
	end
	local sawOther = false
	for _ = 1, 40 do
		if RegularRules.choose(pete, { { mine = "Disrespect", theirs = "Aura", won = false } }, rng) ~= "Disrespect" then
			sawOther = true
		end
	end
	t.check("after the opener Pete varies", sawOther)

	local jo = Regulars.byName("JoystickJo")
	local aura = 0
	for _ = 1, 400 do
		if RegularRules.choose(jo, {}, rng) == "Aura" then
			aura += 1
		end
	end
	t.check("Jo plays Aura Farm about 60% of the time", aura > 200 and aura < 280)

	local tess = Regulars.byName("TicketTess")
	local want = { "Goofy", "Aura", "Disrespect", "Goofy" }
	for n = 0, 3 do
		local history = {}
		for _ = 1, n do
			table.insert(history, { mine = "x", theirs = "Aura" })
		end
		t.equal("Tess cycles, read " .. (n + 1), (RegularRules.choose(tess, history, rng)), want[n + 1])
	end

	local carl = Regulars.byName("ComboCarl")
	t.equal("Carl opens with Aura", (RegularRules.choose(carl, {}, rng)), "Aura")
	t.equal("Carl repeats a winning move", (RegularRules.choose(carl, { { mine = "Goofy", theirs = "Aura", won = true } }, rng)), "Goofy")
	t.equal("Carl answers after a loss", (RegularRules.choose(carl, { { mine = "Aura", theirs = "Goofy", won = false } }, rng)), beatenBy("Goofy"))

	local rae = Regulars.byName("RetroRae")
	t.equal("Rae opens with Goofy", (RegularRules.choose(rae, {}, rng)), "Goofy")
	t.equal("Rae counters the last move", (RegularRules.choose(rae, { { mine = "Goofy", theirs = "Disrespect", won = false } }, rng)), beatenBy("Disrespect"))

	local benny = Regulars.byName("BonusBenny")
	t.equal("Benny mirrors the last move", (RegularRules.choose(benny, { { mine = "Goofy", theirs = "Aura", won = false } }, rng)), "Aura")

	-- Every pick is a real move, the signature is spent only when due, and
	-- only the history is ever read (the function takes no current pick).
	for _, r in Regulars.List do
		local sigReads = 0
		local history = {}
		for read = 1, 5 do
			local move, signature = RegularRules.choose(r, history, rng)
			t.check(r.key .. " picks a real move on read " .. read, MogMoves.isMove(move))
			t.equal(r.key .. " signature only on its read " .. read, signature, r.signatureOn == read)
			if signature then
				sigReads += 1
			end
			table.insert(history, { mine = move, theirs = "Aura", won = false })
		end
		t.check(r.key .. " spends the signature at most once", sigReads <= 1)
	end

	-- A regular can be beaten by reading it: knowing Pete opens with Disrespect,
	-- Aura Farm wins the first read every time.
	t.check("a player who knows Pete's opener wins the first read", MogMoves.beats("Aura", (RegularRules.choose(pete, {}, rng))))

	-- The aisle graph -----------------------------------------------------------
	-- Corners on a line, 1-2-3 close together, 4 far off, 5 beside 4 but walled
	-- off from 3:   1 --- 2 --- 3          4 --- 5
	local nodes = { { 0, 0 }, { 20, 0 }, { 40, 0 }, { 200, 0 }, { 220, 0 } }
	local function clear(i, j)
		return true
	end
	local graph = RegularRules.buildGraph(nodes, 52, clear)
	t.equal("1 links to 2", graph.links[1][1], 2)
	t.equal("1 also links to 3 (40 studs, under the link distance)", graph.links[1][2], 3)
	t.equal("3 links only to 1 and 2 (4 is 160 away)", #graph.links[3], 2)
	local reach = RegularRules.reachable(graph, 1)
	t.check("1 reaches 3 but not 4", reach[3] == true and reach[4] == nil)
	t.equal("no route to a separate island", RegularRules.path(graph, 1, 4), nil)

	local blocked = RegularRules.buildGraph(nodes, 52, function(i, j)
		return not (i == 1 and j == 3)
	end)
	local route = RegularRules.path(blocked, 1, 3)
	t.equal("a blocked leg is routed around, 3 corners", route and #route, 3)
	t.equal("...through corner 2", route and route[2], 2)
	t.equal("a route to the same corner is itself", RegularRules.path(graph, 2, 2)[1], 2)

	local near = RegularRules.nearestNode(graph, { 38, 3 }, function()
		return true
	end, 50)
	t.equal("nearest corner to a point", near, 3)
	t.equal(
		"nothing in range",
		RegularRules.nearestNode(graph, { 500, 500 }, function()
			return true
		end, 50),
		nil
	)

	-- Wandering -------------------------------------------------------------------
	local line = RegularRules.buildGraph({ { 0, 0 }, { 20, 0 }, { 40, 0 } }, 52, clear)
	local spots = { { id = "cab1", node = 3 } }
	local wrng = t.Random.new(3)
	local w = RegularRules.newWanderer(1, 0)
	local input = { graph = line, spots = spots, taken = {}, arrived = false }

	local action = RegularRules.update(w, 0, input, wrng)
	t.check("a new wanderer starts a trip at once or idles", action.kind == "idle" or action.kind == "move" or action.kind == "spot")

	-- Walk any trip to its end, calling arrived each tick, with time passing.
	local function runTrips(seconds)
		local now, played, moves, idles = 0, 0, 0, 0
		local state = RegularRules.newWanderer(1, 0)
		for step = 1, seconds * 4 do
			now = step / 4
			local a = RegularRules.update(state, now, { graph = line, spots = spots, taken = {}, arrived = true }, wrng)
			if a.kind == "play" or a.kind == "snap" and a.spot then
				played += 1
			elseif a.kind == "move" or a.kind == "spot" then
				moves += 1
			else
				idles += 1
			end
		end
		return played, moves, idles
	end
	local played, moves, idles = runTrips(600)
	t.check("over ten minutes a regular plays a cabinet", played > 0)
	t.check("...walks", moves > 0)
	t.check("...and stands around", idles > 0)

	-- A taken spot is not chosen.
	local taken = { cab1 = true }
	local only = RegularRules.newWanderer(1, 0)
	local sawSpot = false
	for step = 1, 800 do
		local a = RegularRules.update(only, step / 4, { graph = line, spots = spots, taken = taken, arrived = true }, wrng)
		if a.spot then
			sawSpot = true
		end
	end
	t.check("a spot in use is never chosen", not sawSpot)

	-- Stuck: a leg that takes too long snaps to the corner.
	local stuck = RegularRules.newWanderer(1, 0)
	stuck.untilAt = 0
	local first
	repeat
		first = RegularRules.update(stuck, 0, { graph = line, spots = {}, taken = {}, arrived = false }, wrng)
	until first.kind == "move" or stuck.mode == "idle" and stuck.untilAt > 1000
	if first.kind == "move" then
		local later = RegularRules.update(stuck, Config.Regulars.LegTimeoutSeconds + 1, { graph = line, spots = {}, taken = {}, arrived = false }, wrng)
		t.equal("a stuck regular snaps to the corner", later.kind, "snap")
		t.equal("...the one it was walking to", later.node, first.node)
	end

	-- A regular held (frozen, or just out of a mog) mid-leg doesn't snap when it thaws.
	local held = RegularRules.newWanderer(1, 0)
	held.untilAt = 0
	local began
	repeat
		began = RegularRules.update(held, 0, { graph = line, spots = {}, taken = {}, arrived = false }, wrng)
	until began.kind == "move" or held.untilAt > 1000
	if began.kind == "move" then
		RegularRules.hold(held, 100)
		local after = RegularRules.update(held, 101, { graph = line, spots = {}, taken = {}, arrived = false }, wrng)
		t.equal("a held regular carries on walking when it thaws", after.kind, "move")
	end

	-- The cap -------------------------------------------------------------------
	local list = {}
	for i = 1, 6 do
		table.insert(list, { id = -100 - i, distance = i * 10, busy = false })
	end
	local active = RegularRules.animated(list)
	local count = 0
	for _ in active do
		count += 1
	end
	t.equal("only the nearest few animate", count, Config.Regulars.MaxAnimated)
	t.check("...the nearest ones", active[-101] and active[-102] and active[-103] and active[-104] and not active[-105])

	list[6].distance = nil
	list[5].distance = Config.Regulars.ActiveRange + 1
	t.check("nobody near: nobody beyond range or without a player animates", not RegularRules.animated(list)[-106] and not RegularRules.animated(list)[-105])
	local none = RegularRules.animated({ { id = -101, distance = nil, busy = false } })
	t.check("an empty server animates nothing", next(none) == nil)

	local busyList = { { id = -101, distance = 500, busy = true } }
	for i = 2, 6 do
		table.insert(busyList, { id = -100 - i, distance = i, busy = false })
	end
	local withBusy = RegularRules.animated(busyList)
	t.check("a regular in a mog stays active and takes no slot", withBusy[-101] and withBusy[-102] and withBusy[-105] and not withBusy[-106])
end
