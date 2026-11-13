-- NPC regulars (NPC1): the data is valid, each habit is learnable and never
-- reads the current pick, the aisle graph and routes, the wander state machine
-- and the animation cap.

return function(t)
	local Regulars = t.load("src/shared/Regulars.luau")
	local RegularRules = t.load("src/server/RegularRules.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local Config = t.load("src/shared/Config.luau")
	local AisleWalkPlan = t.load("src/shared/AisleWalkPlan.luau")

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
	t.equal("Jo's tell uses the new name of the move", Regulars.byName("JoystickJo").tell, "Loves to Flex.")
	t.equal("Joystick Jo favours Flex (the Aura move)", Regulars.byName("JoystickJo").habit.move, "Aura")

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
	t.check("Jo plays Flex about 60% of the time", aura > 200 and aura < 280)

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

	-- The tiers (nobody is frozen: distance only chooses how a walker's place is made) ---------------------------
	local Tuning = AisleWalkPlan.Tuning
	local function tally(tiers)
		local n = { near = 0, mid = 0, far = 0, busy = 0 }
		for _, tier in tiers do
			n[tier] += 1
		end
		return n
	end
	local list = {}
	for i = 1, 24 do
		table.insert(list, { id = -100 - i, distance = i * 4, busy = false })
	end
	local tiers = RegularRules.tiers(list)
	local n = tally(tiers)
	t.equal("every walker has a tier: none is frozen", n.near + n.mid + n.far, 24)
	t.equal("at most MaxWalking walk near", n.near, Tuning.MaxWalking)
	t.equal("near and mid are MaxAnimated in all", n.near + n.mid, Tuning.MaxAnimated)
	t.check("the nearest walk near, the next are mid", tiers[-101] == "near" and tiers[-108] == "near" and tiers[-109] == "mid" and tiers[-116] == "mid")
	t.check("the rest are far, not frozen", tiers[-117] == "far" and tiers[-124] == "far")

	list[3].walks = false
	t.equal("a standing walker near a player is near and uses no walking slot", RegularRules.tiers(list)[-103], "near")
	t.equal("...so the ninth walker walks near instead", RegularRules.tiers(list)[-109], "near")
	list[3].walks = nil
	local beyond = { { id = -101, distance = Tuning.MidRange + 1, busy = false }, { id = -102, distance = nil, busy = false } }
	local farTiers = RegularRules.tiers(beyond)
	t.check("beyond mid range, or with nobody in the server, a walker is far and still has a tier", farTiers[-101] == "far" and farTiers[-102] == "far")
	local busyList = { { id = -101, distance = 500, busy = true } }
	for i = 2, 24 do
		table.insert(busyList, { id = -100 - i, distance = i, busy = false })
	end
	local withBusy = RegularRules.tiers(busyList)
	local bn = tally(withBusy)
	t.check(
		"a regular in a mog stays active and takes no slot",
		withBusy[-101] == "busy" and bn.near == Tuning.MaxWalking and bn.near + bn.mid == Tuning.MaxAnimated and bn.busy == 1
	)

	-- Hysteresis: a walker leaves a tier only past the Leave distance.
	local edge = { { id = -101, distance = Tuning.NearRange + 3, busy = false } }
	t.equal("just outside near range, a walker that was mid stays mid", RegularRules.tiers(edge, { [-101] = "mid" })[-101], "mid")
	t.equal("...a walker that was near stays near up to the Leave distance", RegularRules.tiers(edge, { [-101] = "near" })[-101], "near")
	edge[1].distance = Tuning.NearLeave + 1
	t.equal("...and goes mid past it", RegularRules.tiers(edge, { [-101] = "near" })[-101], "mid")
	edge[1].distance = Tuning.MidRange + 3
	t.equal("a far walker just inside the Leave distance of mid stays far", RegularRules.tiers(edge, { [-101] = "far" })[-101], "far")
	t.equal("...a mid walker there stays mid", RegularRules.tiers(edge, { [-101] = "mid" })[-101], "mid")
	edge[1].distance = Tuning.MidLeave + 1
	t.equal("...and goes far past it", RegularRules.tiers(edge, { [-101] = "mid" })[-101], "far")
	t.check("the ranges are ordered", Tuning.NearRange < Tuning.NearLeave and Tuning.NearLeave < Tuning.MidRange and Tuning.MidRange < Tuning.MidLeave)

	-- Pruning ---------------------------------------------------------------------
	local islands = RegularRules.buildGraph({ { 0, 0 }, { 20, 0 }, { 40, 0 }, { 300, 0 }, { 320, 0 } }, 52, clear)
	local keep, dropped = RegularRules.pruneToLargest(islands)
	t.deepEqual("the island of three is kept", keep, { 1, 2, 3 })
	t.equal("...and the two beside it are dropped", dropped, 2)
	local tie = RegularRules.buildGraph({ { 0, 0 }, { 20, 0 }, { 300, 0 }, { 320, 0 } }, 52, clear)
	local tieKeep, tieDropped = RegularRules.pruneToLargest(tie)
	t.deepEqual("a tie keeps the group with the lowest corner", tieKeep, { 1, 2 })
	t.equal("...and drops the other", tieDropped, 2)
	local _, none = RegularRules.pruneToLargest(graph)
	t.check("a graph in one piece loses nothing", none == 2) -- the two far corners 4 and 5 are their own island here
	local whole = RegularRules.buildGraph({ { 0, 0 }, { 20, 0 }, { 40, 0 } }, 52, clear)
	local wholeKeep, wholeDropped = RegularRules.pruneToLargest(whole)
	t.check("a connected graph drops nothing", wholeDropped == 0 and #wholeKeep == 3)

	-- Trips by kind --------------------------------------------------------------------
	local layout = t.load("src/shared/VenueLayout.luau").get("redesign")
	local nodes2 = t.load("src/shared/VenueLayout.luau").aisleNodes(layout, Config.Regulars.LinkDistance)
	local big = RegularRules.buildGraph(nodes2, Config.Regulars.LinkDistance, clear)
	local shapes = AisleWalkPlan.keepOut(layout)
	local cabinetSpots = {}
	for k = 1, 10 do
		table.insert(cabinetSpots, {
			id = "Snake_" .. k,
			node = (k * 3) % #nodes2 + 1,
			position = { X = nodes2[(k * 3) % #nodes2 + 1][1], Z = nodes2[(k * 3) % #nodes2 + 1][2] },
			zone = AisleWalkPlan.zoneOf(layout, nodes2[(k * 3) % #nodes2 + 1][1], nodes2[(k * 3) % #nodes2 + 1][2]),
		})
	end
	local places = {}
	local function nearest(x, z)
		local best, bestD = 1, math.huge
		for i, n in nodes2 do
			local d = (n[1] - x) ^ 2 + (n[2] - z) ^ 2
			if d < bestD then
				best, bestD = i, d
			end
		end
		return best
	end
	for _, p in AisleWalkPlan.places(layout) do
		p.node = nearest(p.x, p.z)
		table.insert(places, p)
	end
	local function stopOk(i)
		return AisleWalkPlan.inKeepOut(shapes, nodes2[i][1], nodes2[i][2]) == nil
	end

	-- 24 walkers over ten virtual minutes: the share of each kind of trip follows the weights.
	local trng = t.Random.new(11)
	local walkers = {}
	for k = 1, 24 do
		walkers[k] = RegularRules.newWanderer(k % #nodes2 + 1, 0)
		walkers[k].untilAt = k / 3
	end
	local counts = { play = 0, watch = 0, hangout = 0, wheel = 0, wander = 0 }
	local maxAtWheel, zoneOver, kindOver = 0, 0, 0
	for step = 1, 600 * 4 do
		local now = step / 4
		local taken, zoneUse, kindUse = RegularRules.usage(walkers)
		for _, w in walkers do
			local wasIdle = w.mode == "idle"
			local before = w.spot
			local action = RegularRules.update(
				w,
				now,
				{ graph = big, spots = cabinetSpots, places = places, taken = taken, zoneUse = zoneUse, kindUse = kindUse, stopOk = stopOk, arrived = true },
				trng
			)
			if wasIdle and w.mode == "walk" then
				local kind = if w.spot then (w.spot.kind or "play") else "wander"
				counts[kind] += 1
			end
			taken, zoneUse, kindUse = RegularRules.usage(walkers)
			if (kindUse.wheel or 0) > maxAtWheel then
				maxAtWheel = kindUse.wheel
			end
			for zone, n in zoneUse do
				if n > AisleWalkPlan.capOf(zone) then
					zoneOver += 1
				end
			end
			if action.kind == "idle" and before and action.leaveSpot == nil and w.spot == before then
				kindOver += 0
			end
		end
	end
	local total = 0
	for _, n in counts do
		total += n
	end
	t.check("ten minutes of 24 walkers make a good many trips", total > 200)
	local available = Tuning.TripWeights
	local sum = 0
	for _, kind in { "play", "watch", "hangout", "wheel", "wander" } do
		sum += available[kind]
	end
	for _, kind in { "play", "watch", "hangout", "wheel", "wander" } do
		local share = counts[kind] / total
		local expected = available[kind] / sum
		-- Places run out (two at the wheel, a zone's cap), so a kind may sit below its weight but never far above it.
		t.check(("trip share of %s (%.2f) is not far above its weight %.2f"):format(kind, share, expected), share <= expected + 0.05)
		t.check(("...every kind of trip happens: %s"):format(kind), counts[kind] > 0)
	end
	t.check("plenty of play trips, the biggest share", counts.play > counts.watch and counts.play > counts.hangout and counts.play > counts.wheel)
	t.check("never more than two at the wheel", maxAtWheel <= 2)
	t.equal("no zone was ever over its cap", zoneOver, 0)

	-- Watching grows while a tournament is live.
	local function watchShare(live)
		local rng2 = t.Random.new(5)
		local n, watched = 0, 0
		for _ = 1, 600 do
			local w2 = RegularRules.newWanderer(1, 0)
			w2.untilAt = 0
			RegularRules.update(w2, 0, { graph = big, spots = cabinetSpots, places = places, taken = {}, live = live, stopOk = stopOk, arrived = false }, rng2)
			if w2.mode == "walk" then
				n += 1
				if w2.spot and w2.spot.kind == "watch" then
					watched += 1
				end
			end
		end
		return watched / n
	end
	t.check("the watch share more than doubles while a tournament is live", watchShare(true) > 2 * watchShare(false))

	-- A wanderer never picks a corner that is a keep-out.
	local badStop = false
	for seed = 1, 300 do
		local w3 = RegularRules.newWanderer(1, 0)
		w3.untilAt = 0
		local r3 = t.Random.new(seed)
		RegularRules.update(w3, 0, { graph = big, spots = {}, places = {}, taken = {}, stopOk = stopOk, arrived = false }, r3)
		if w3.mode == "walk" and w3.spot == nil and not stopOk(w3.route[#w3.route]) then
			badStop = true
		end
	end
	t.check("a wander trip never ends at a keep-out corner", not badStop)

	-- Yielding ---------------------------------------------------------------------------
	local cab = { id = "Snake_1", node = 3, position = { X = 100, Z = 100 }, zone = "Arcade" }
	t.check("a walker steps away when a player sits at its cabinet", RegularRules.shouldYield(cab, {}, { Snake_1 = true }))
	t.check("...or comes within six studs", RegularRules.shouldYield(cab, { { x = 104, z = 103 } }, {}))
	t.check("...but not from further off", not RegularRules.shouldYield(cab, { { x = 110, z = 100 } }, {}))
	t.check(
		"a bench or a watch spot is nobody's to yield",
		not RegularRules.shouldYield({ id = "Bench_1", kind = "hangout", position = { X = 100, Z = 100 } }, { { x = 101, z = 100 } }, {})
	)
	local sitter = RegularRules.newWanderer(1, 0)
	sitter.mode, sitter.spot, sitter.untilAt = "play", cab, 9999
	local gone = RegularRules.update(sitter, 5, { graph = big, spots = {}, taken = {}, yield = true }, trng)
	t.check("it leaves at once, within one tick", gone.kind == "idle" and gone.leaveSpot == true and sitter.mode == "idle")
	t.check("...and leaves that station out of its next trips for a while", sitter.avoid.Snake_1 and sitter.avoid.Snake_1 > 5 + Tuning.YieldStationSeconds - 1)
	local again = false
	for step = 1, 200 do
		local w4 = sitter
		RegularRules.update(w4, 6 + step / 10, { graph = big, spots = { cab }, taken = {}, arrived = true }, trng)
		if w4.spot == cab then
			again = true
		end
	end
	t.check("it does not go back to that cabinet inside the half minute", not again)
	local heading = RegularRules.newWanderer(1, 0)
	heading.mode, heading.spot, heading.route, heading.step = "walk", cab, { 1, 2 }, 2
	local gave = RegularRules.update(heading, 1, { graph = big, spots = {}, taken = {}, yield = true }, trng)
	t.check("a walker on its way gives the cabinet up too", gave.kind == "idle" and heading.mode == "idle" and heading.spot == nil)

	-- Meetings ------------------------------------------------------------------------------
	local ws = {}
	for k = 1, 6 do
		ws[k] = RegularRules.newWanderer(1, 0)
	end
	local function entry(id, w, x, z)
		return { id = id, x = x, z = z, w = w, ok = true }
	end
	local crng = t.Random.new(9)
	local met = 0
	for tick = 1, 400 do
		local pairs2 = RegularRules.chatPairs({ entry(1, ws[1], 0, 0), entry(2, ws[2], 3, 0), entry(3, ws[3], 100, 0) }, tick, crng)
		for _, pair in pairs2 do
			t.check("a meeting is between the two close walkers", pair[1].id == 1 and pair[2].id == 2)
			RegularRules.startChat(pair[1].w, pair[2].id, tick, crng)
			RegularRules.startChat(pair[2].w, pair[1].id, tick, crng)
			t.check("the stop lasts four to seven seconds", ws[1].untilAt - tick >= Tuning.ChatMin and ws[1].untilAt - tick <= Tuning.ChatMax)
			t.check("...then a 45 second cool down", ws[1].nextChat >= ws[1].untilAt + Tuning.ChatCooldown)
			met += 1
			-- Time passes: the chat ends.
			local over = RegularRules.update(ws[1], ws[1].untilAt + 0.1, { graph = big, spots = {}, taken = {} }, crng)
			t.check("the meeting ends in idle", over.kind == "idle" and ws[1].mode == "idle")
			RegularRules.update(ws[2], ws[2].untilAt + 0.1, { graph = big, spots = {}, taken = {} }, crng)
		end
	end
	t.check("two walkers close together do meet now and then", met >= 2)
	t.check("...but not all the time (a cool down between)", met <= 12)
	local door = { entry(1, ws[4], 0, 0), entry(2, ws[5], 3, 0) }
	door[1].ok = false
	local atDoor = 0
	for tick = 500, 900 do
		atDoor += #RegularRules.chatPairs(door, tick * 100, crng)
	end
	t.equal("nobody stops to chat at a door corner", atDoor, 0)
	local many = {}
	for k = 1, 8 do
		many[k] = entry(k, RegularRules.newWanderer(1, 0), (k % 2) * 3 + math.floor(k / 2) * 50, 0)
	end
	local crowdPairs = RegularRules.chatPairs(many, 1000, t.Random.new(1))
	t.check("at most two meetings at once", #crowdPairs <= Tuning.MaxChats)
	local cmode = RegularRules.newWanderer(1, 0)
	RegularRules.startChat(cmode, 7, 0, crng)
	t.equal("a walker in a meeting waves, not walks", RegularRules.update(cmode, 1, { graph = big, spots = {}, taken = {} }, crng).kind, "chat")

	-- Starts: no two linked corners hold clashing looks ----------------------------------------------------------
	local NpcLooks = t.load("src/shared/NpcLooks.luau")
	local Regulars2 = t.load("src/shared/Regulars.luau")
	local looksByKey = NpcLooks.assign(Regulars2.roster(), Config.Regulars.LookSeed or NpcLooks.Defaults.Seed)
	local looksList = {}
	for _, entry2 in Regulars2.roster() do
		table.insert(looksList, looksByKey[entry2.key])
	end
	local starts = RegularRules.placeStarts(big, looksList, NpcLooks.Defaults.Seed, stopOk)
	local used, clash2 = {}, 0
	for n, corner in starts do
		t.check("walker " .. n .. " starts at a corner nobody else uses", not used[corner])
		used[corner] = n
		t.check("...one that is fine to stand on", stopOk(corner))
	end
	for corner, n in used do
		for _, linked in big.links[corner] do
			if used[linked] and NpcLooks.conflict(looksList[n], looksList[used[linked]]) then
				clash2 += 1
			end
		end
	end
	t.equal("no two walkers on linked corners wear a clashing look", clash2, 0)
	t.deepEqual("the starts are the same every time", RegularRules.placeStarts(big, looksList, NpcLooks.Defaults.Seed, stopOk), starts)

	-- The extras are not regulars -------------------------------------------------------------------------------------
	t.equal("six named regulars", #Regulars.List, 6)
	t.equal("eighteen extras", #Regulars.Extras, 18)
	t.equal("an extra is not a named regular", Regulars.get(-201), nil)
	t.equal("...but it is an extra", Regulars.extra(-201).key, "PinballPia")
	t.equal("a named regular is not an extra", Regulars.extra(-101), nil)
	local seenIds = {}
	for _, e in Regulars.Extras do
		t.check(e.key .. " has a unique id below -200", e.id <= -201 and not seenIds[e.id])
		seenIds[e.id] = true
		t.check(e.key .. " has a name", type(e.name) == "string" and e.name ~= "")
		t.check(e.key .. " is not a named regular's key", Regulars.byName(e.key) == nil)
		-- Every walker can be challenged, so an extra needs what a mog asks of a regular: a habit, an emote table, no signature.
		t.check(
			e.key .. " has a habit that plays real moves",
			e.habit ~= nil and (e.habit.first == nil or MogMoves.isMove(e.habit.first)) and (e.habit.move == nil or MogMoves.isMove(e.habit.move))
		)
		t.check(e.key .. " has an (empty) emote table and no signature", type(e.moves) == "table" and next(e.moves) == nil and e.signature == nil)
		local rngE = t.Random.new(7)
		local move, sig = RegularRules.choose(e, {}, rngE)
		t.check(e.key .. " opens with a real move and spends no signature", MogMoves.isMove(move) and sig == false)
	end
	local rosterKeys = {}
	for _, entry3 in Regulars.roster() do
		t.check(entry3.key .. " is in the ring once", not rosterKeys[entry3.key])
		rosterKeys[entry3.key] = true
	end
	t.equal("the ring holds all 24", #Regulars.roster(), 24)
	t.equal("a smaller crowd is the named six and some extras", #Regulars.roster(4), 10)
	-- Timing Clash levels (R-0043 P3; the stop plans themselves are in clashnpc.spec) ---------------------------------------
	local levelCount = {}
	for _, r in Regulars.List do
		t.check(r.key .. " plays at a real Timing Clash level", Config.AuraClash.Levels[r.level] ~= nil)
		t.check(r.key .. " has a Timing Clash tell", type(r.clashTell) == "string" and r.clashTell ~= "")
		t.check(r.key .. " bias is a small number of seconds or nothing", r.bias == nil or (type(r.bias) == "number" and math.abs(r.bias) <= 0.05))
		levelCount[r.level] = (levelCount[r.level] or 0) + 1
	end
	t.equal("two Rookies", levelCount.Rookie, 2)
	t.equal("two Regulars", levelCount.Regular, 2)
	t.equal("one Sharp", levelCount.Sharp, 1)
	t.equal("one Ace, the one to beat", levelCount.Ace, 1)
	t.equal("Combo Carl is the Ace", Regulars.byName("ComboCarl").level, "Ace")
	for _, e in Regulars.Extras do
		t.check(e.key .. " plays at a Rookie or Regular level", e.level == "Rookie" or e.level == "Regular")
	end
	t.equal("the old rock-paper-scissors habits and tells are untouched until P8", Regulars.byName("PixelPete").tell, "Always opens with Disrespect.")
end
