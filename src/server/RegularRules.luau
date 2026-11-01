--!nonstrict
-- The pure logic of the NPC regulars (see Regulars for who they are): what a
-- regular picks in a mog, which aisle route it walks, what it does next while
-- wandering, and which of them may animate at once. No players, instances or
-- clock, so Lune can test it; RegularService supplies positions and the time.
--
--  * A pick uses only what a player at the table could see: the reads already
--    played in this mog. It never sees the current pick, so a regular can be
--    read but never cheats.
--  * Wandering is waypoint to waypoint along clear straight legs between aisle
--    corners; it is not full pathfinding.
--  * Only the nearest few regulars animate (Config.Regulars.MaxAnimated) and
--    only while a player is within Config.Regulars.ActiveRange.

local Config = require(game.ReplicatedStorage.Shared.Config)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)

local RegularRules = {}

local ORDER = MogMoves.Order

local function counterOf(move: string): string
	-- The move that beats `move`.
	for _, id in ORDER do
		if MogMoves.beats(id, move) then
			return id
		end
	end
	return move
end

local function randomMove(rng: any): string
	return ORDER[rng:NextInteger(1, #ORDER)]
end

local function otherThan(move: string, rng: any): string
	local others = {}
	for _, id in ORDER do
		if id ~= move then
			table.insert(others, id)
		end
	end
	return others[rng:NextInteger(1, #others)]
end

-- A mog's history as the regular saw it: { { mine = move, theirs = move?,
-- won = true | false | nil }, ... } oldest first (won: nil is a wash).
-- Returns the move to play and whether to spend the signature this read.
function RegularRules.choose(regular: any, history: { any }, rng: any): (string, boolean)
	local habit = regular.habit
	local last = history[#history]
	local first = habit.first or randomMove(rng)
	local move: string
	if habit.kind == "opener" then
		move = if last then randomMove(rng) else first
	elseif habit.kind == "favourite" then
		move = if rng:NextNumber() < (habit.weight or 0.6) then habit.move else otherThan(habit.move, rng)
	elseif habit.kind == "cycle" then
		local start = table.find(ORDER, first) or 1
		move = ORDER[(start - 1 + #history) % #ORDER + 1]
	elseif habit.kind == "winStay" then
		if not last then
			move = first
		elseif last.won == true then
			move = last.mine
		elseif last.theirs then
			move = counterOf(last.theirs)
		else
			move = randomMove(rng)
		end
	elseif habit.kind == "counter" then
		move = if last and last.theirs then counterOf(last.theirs) else first
	elseif habit.kind == "mirror" then
		move = if last and last.theirs then last.theirs else first
	else
		move = randomMove(rng)
	end
	local signature = regular.signatureOn ~= nil and #history + 1 == regular.signatureOn
	return move, signature
end

-- Aisle graph --------------------------------------------------------------

-- `nodes` is { { x, z }, ... }; `isClear(i, j)` says whether a regular can
-- walk the straight leg between corners i and j. Corners further apart than
-- `maxLink` are never linked. Returns { nodes, links = { [i] = { j, ... } } }.
function RegularRules.buildGraph(nodes: { any }, maxLink: number, isClear: (number, number) -> boolean)
	local links = {}
	for i = 1, #nodes do
		links[i] = {}
	end
	for i = 1, #nodes do
		for j = i + 1, #nodes do
			local dx, dz = nodes[i][1] - nodes[j][1], nodes[i][2] - nodes[j][2]
			if math.sqrt(dx * dx + dz * dz) <= maxLink and isClear(i, j) then
				table.insert(links[i], j)
				table.insert(links[j], i)
			end
		end
	end
	return { nodes = nodes, links = links }
end

-- The corners reachable from corner `from` (it included).
function RegularRules.reachable(graph: any, from: number): { [number]: boolean }
	local seen = { [from] = true }
	local queue = { from }
	local head = 1
	while head <= #queue do
		local i = queue[head]
		head += 1
		for _, j in graph.links[i] do
			if not seen[j] then
				seen[j] = true
				table.insert(queue, j)
			end
		end
	end
	return seen
end

local function distance(a: any, b: any): number
	local dx, dz = a[1] - b[1], a[2] - b[2]
	return math.sqrt(dx * dx + dz * dz)
end

-- The shortest route from corner `from` to `to` as a list of corner indexes
-- (both ends included), or nil if there is none.
function RegularRules.path(graph: any, from: number, to: number): { number }?
	if from == to then
		return { from }
	end
	local dist = { [from] = 0 }
	local prev = {}
	local open = { [from] = true }
	local done = {}
	while true do
		local best, bestD = nil, math.huge
		for i in open do
			if dist[i] < bestD then
				best, bestD = i, dist[i]
			end
		end
		if not best then
			return nil
		end
		if best == to then
			break
		end
		open[best] = nil
		done[best] = true
		for _, j in graph.links[best] do
			if not done[j] then
				local d = bestD + distance(graph.nodes[best], graph.nodes[j])
				if dist[j] == nil or d < dist[j] then
					dist[j] = d
					prev[j] = best
					open[j] = true
				end
			end
		end
	end
	local route = { to }
	local at = to
	while prev[at] do
		at = prev[at]
		table.insert(route, 1, at)
	end
	return route
end

-- The corner nearest a point that `isClear(corner)` accepts (the leg from the
-- corner to the point), or nil.
function RegularRules.nearestNode(graph: any, point: any, isClear: (number) -> boolean, maxDistance: number): number?
	local best, bestD = nil, maxDistance
	for i, node in graph.nodes do
		local d = distance(node, point)
		if d <= bestD and isClear(i) then
			best, bestD = i, d
		end
	end
	return best
end

-- Wandering ------------------------------------------------------------------

-- The state of one wandering regular. `node` is the corner it last stood at.
function RegularRules.newWanderer(node: number, now: number)
	return {
		mode = "idle", -- "idle" | "walk" | "play"
		node = node,
		route = {} :: { number },
		step = 1,
		leg = "route", -- "route" (along the corners) | "spot" (the last leg to a cabinet)
		spot = nil, -- the cabinet spot being walked to or played at
		untilAt = now,
		legStartedAt = now,
	}
end

local function between(rng: any, lo: number, hi: number): number
	return lo + (hi - lo) * rng:NextNumber()
end

-- Picks the next trip: a free cabinet spot (Config.Regulars.PlayChance) or a
-- different aisle corner. `spots` is { { id, node } }, `taken` the ids in use.
local function startTrip(w: any, now: number, graph: any, spots: { any }, taken: { [any]: boolean }, rng: any): boolean
	local target = 0
	local spot = nil
	if #spots > 0 and rng:NextNumber() < Config.Regulars.PlayChance then
		local free = {}
		for _, s in spots do
			if not taken[s.id] then
				table.insert(free, s)
			end
		end
		if #free > 0 then
			spot = free[rng:NextInteger(1, #free)]
			target = spot.node
		end
	end
	if target == 0 then
		local count = #graph.nodes
		if count < 2 then
			return false
		end
		target = rng:NextInteger(1, count - 1)
		if target >= w.node then
			target += 1
		end
	end
	local route = RegularRules.path(graph, w.node, target)
	if not route then
		return false
	end
	w.mode = "walk"
	w.leg = "route"
	w.route = route
	w.step = 2 -- step 1 is where it stands
	w.spot = spot
	w.legStartedAt = now
	return true
end

-- One tick. `input` = { arrived = bool (at the current waypoint), graph,
-- spots, taken }. Returns an action table:
--   { kind = "idle" }                       stand (and maybe show the signature)
--   { kind = "move", node = <corner> }      walk to this corner
--   { kind = "spot", spot = <spot> }        walk the last leg to the spot
--   { kind = "play", spot = <spot> }        at the cabinet
--   { kind = "snap", node = <corner>?, spot = <spot>? }  stuck: jump there
function RegularRules.update(w: any, now: number, input: any, rng: any): any
	if w.mode == "idle" then
		if now < w.untilAt then
			return { kind = "idle" }
		end
		if not startTrip(w, now, input.graph, input.spots, input.taken, rng) then
			w.untilAt = now + between(rng, Config.Regulars.IdleMin, Config.Regulars.IdleMax)
			return { kind = "idle" }
		end
		input = { arrived = false } -- a new trip starts from where it stands
	elseif w.mode == "play" then
		if now < w.untilAt then
			return { kind = "play", spot = w.spot }
		end
		-- Back to the aisle at the corner it came from, then on to the next trip.
		w.mode = "idle"
		w.spot = nil
		w.untilAt = now + between(rng, Config.Regulars.IdleMin, Config.Regulars.IdleMax)
		return { kind = "idle", leaveSpot = true }
	end

	-- Walking: first the route along the corners, then, for a cabinet, one last leg.
	local stuck = now - w.legStartedAt > Config.Regulars.LegTimeoutSeconds
	local arrived = input.arrived == true or stuck
	local snapped = stuck and input.arrived ~= true
	if w.leg == "route" then
		if w.step <= #w.route then
			local node = w.route[w.step]
			if not arrived then
				return { kind = "move", node = node }
			end
			w.node = node
			w.step += 1
			w.legStartedAt = now
			if snapped then
				return { kind = "snap", node = node }
			end
			if w.step <= #w.route then
				return { kind = "move", node = w.route[w.step] }
			end
		end
		-- The route is walked.
		if w.spot then
			w.leg = "spot"
			w.legStartedAt = now
			return { kind = "spot", spot = w.spot }
		end
		w.mode = "idle"
		w.untilAt = now + between(rng, Config.Regulars.IdleMin, Config.Regulars.IdleMax)
		return { kind = "idle" }
	end
	if not arrived then
		return { kind = "spot", spot = w.spot }
	end
	w.mode = "play"
	w.untilAt = now + between(rng, Config.Regulars.PlayMin, Config.Regulars.PlayMax)
	return { kind = if snapped then "snap" else "play", spot = w.spot }
end

-- A regular that is frozen or held (far from players, or just out of a mog)
-- must not count that time against its current leg, or it would "get stuck"
-- the moment it thaws.
function RegularRules.hold(w: any, now: number)
	w.legStartedAt = now
end

-- Which regulars may animate this tick. `list` = { { id, distance, busy } }
-- with `distance` to the nearest player (nil: nobody is in the server).
-- A busy regular (in a mog) always counts as active but takes no slot; the
-- others must be within Config.Regulars.ActiveRange and are limited to the
-- nearest Config.Regulars.MaxAnimated. Returns { [id] = true }.
function RegularRules.animated(list: { any }): { [any]: boolean }
	local out = {}
	local candidates = {}
	for _, r in list do
		if r.busy then
			out[r.id] = true
		elseif r.distance ~= nil and r.distance <= Config.Regulars.ActiveRange then
			table.insert(candidates, r)
		end
	end
	table.sort(candidates, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id > b.id
	end)
	for i = 1, math.min(#candidates, Config.Regulars.MaxAnimated) do
		out[candidates[i].id] = true
	end
	return out
end

return RegularRules
