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
--  * Every walker moves, whatever its distance from a player: its place is read from its plan and the shared clock
--    (Shared.WalkClock). Only the nearest few walk on physics (AisleWalkPlan.Tuning.MaxWalking) or animate (MaxAnimated);
--    RegularRules.tiers says which.
--  * A trip ends at a cabinet, a watch spot, a bench or the wheel (or just another corner); a walker at a cabinet
--    steps away from a player; two walkers who meet sometimes stop to wave (card arcade-life-crowd).

local Config = require(game.ReplicatedStorage.Shared.Config)
local AisleWalkPlan = require(game.ReplicatedStorage.Shared.AisleWalkPlan)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)
local NpcLooks = require(game.ReplicatedStorage.Shared.NpcLooks)
local ClashRules = require(game.ReplicatedStorage.Shared.ClashRules)
local SeedMix = require(game.ReplicatedStorage.Shared.Sim.SeedMix)

local Tuning = AisleWalkPlan.Tuning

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

-- Timing Clash (R-0043 P3, docs/cards/aura-timing-clash-spec.md section 3) ------------------------------------------------

-- The skill level a regular plays at (Config.AuraClash.Levels): its own `level`, or Regular for anyone without one (the Studio
-- practice bot, a hand-made entry).
function RegularRules.levelOf(regular: any): string
	local level = if type(regular) == "table" then regular.level else nil
	if type(level) == "string" and Config.AuraClash.Levels[level] ~= nil then
		return level
	end
	return "Regular"
end

-- The seeded rng an NPC stop is drawn from: one stream per match seed, round number and NPC id, so a stop is fixed by those three
-- alone (it cannot depend on anything a player did in the round) and neighbouring rounds or regulars are unrelated.
function RegularRules.clashRng(seed: number, round: number, npcId: number): Random
	return SeedMix.random(math.floor(seed) * 100000 + math.floor(round) * 1000 + math.abs(math.floor(npcId)) % 1000)
end

-- When an NPC stops in one round, from its level alone: it aims at the 1st or 2nd centre crossing (CrossingWeights) and lands
-- `Normal(bias, sd)` seconds off it, or misses the round with probability `miss`. Pure and seeded: it takes no player input and
-- reads no opponent stop. `halfPeriod` is the round's seconds per pass (ClashRules.halfPeriod of the round's speed, a wash replays
-- the same), `bias` replaces the level's own bias for one regular (Joystick Jo presses early). The draws are taken in a fixed
-- order, so a miss does not shift the rest of the stream. Returns { miss = true, crossing } or { miss = false, crossing,
-- at = seconds after the sweep start, error = seconds off the crossing }. The server feeds `at` to ClashRules:stop like a human's
-- stop, with no latency compensation.
function RegularRules.stopPlan(level: string, halfPeriod: number, rng: any, bias: number?): { miss: boolean, crossing: number, at: number?, error: number? }
	local cfg = Config.AuraClash
	local def = cfg.Levels[level] or cfg.Levels.Regular
	local missRoll = rng:NextNumber()
	local crossRoll = rng:NextNumber()
	local u1 = math.max(rng:NextNumber(), 1e-12)
	local u2 = rng:NextNumber()
	local weights = cfg.CrossingWeights
	local crossing = if crossRoll * (weights[1] + weights[2]) < weights[1] then 1 else 2
	if missRoll < def.miss then
		return { miss = true, crossing = crossing }
	end
	local z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
	local err = (bias or def.bias) + def.sd * z
	-- Never before the sweep (an early stop is refused): a press that early lands a moment after the start.
	local at = math.clamp(ClashRules.crossingAt(halfPeriod, crossing) + err, 0.01, cfg.StopWindowSeconds)
	return { miss = false, crossing = crossing, at = at, error = err }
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

-- The biggest group of corners that can reach each other: { sorted corner indexes, how many were left out }. A tie keeps
-- the group holding the lowest corner index. A corner a later build boxed in is dropped rather than walked to.
function RegularRules.pruneToLargest(graph: any): ({ number }, number)
	local seen: { [number]: boolean } = {}
	local best: { number } = {}
	for i = 1, #graph.nodes do
		if not seen[i] then
			local group = RegularRules.reachable(graph, i)
			local members = {}
			for j in group do
				seen[j] = true
				table.insert(members, j)
			end
			if #members > #best then
				table.sort(members)
				best = members
			end
		end
	end
	return best, #graph.nodes - #best
end

-- Wandering ------------------------------------------------------------------

-- The state of one wandering regular. `node` is the corner it last stood at.
function RegularRules.newWanderer(node: number, now: number)
	return {
		mode = "idle", -- "idle" | "walk" | "play" (stopped at a place: a cabinet, a watch spot, a bench...) | "chat"
		node = node,
		route = {} :: { number },
		step = 1,
		leg = "route", -- "route" (along the corners) | "spot" (the last leg to a place)
		spot = nil, -- the place being walked to or stayed at
		untilAt = now,
		legStartedAt = now,
		avoid = {} :: { [any]: number }, -- place id -> until when this walker leaves it out (after it stepped away)
		nextChat = 0,
		chatWith = nil,
	}
end

local function between(rng: any, lo: number, hi: number): number
	return lo + (hi - lo) * rng:NextNumber()
end

-- What a stay at `spot` is, for the service: a cabinet spot has no kind and is "play".
local function actionOf(spot: any): string
	local kind = spot.kind
	if kind == "hangout" then
		return "sit"
	elseif kind == "watch" or kind == "wheel" then
		return "watch"
	end
	return "play"
end

local function stayFor(spot: any, rng: any): number
	local range = spot.kind and Tuning.Stay[spot.kind]
	if range then
		return between(rng, range[1], range[2])
	end
	return between(rng, Config.Regulars.PlayMin, Config.Regulars.PlayMax)
end

-- Who stands where: `wanderers` = { wanderer, ... } (a stopped or walking regular holds `spot`). Returns the place ids in
-- use, the walkers per zone, and the walkers per place kind, so no zone is crowded and the wheel keeps two at most.
function RegularRules.usage(wanderers: { any }): ({ [any]: boolean }, { [string]: number }, { [string]: number })
	local taken, zoneUse, kindUse = {}, {}, {}
	for _, w in wanderers do
		local spot = w.spot
		if spot and (w.mode == "walk" or w.mode == "play") then
			taken[spot.id] = true
			if spot.zone then
				zoneUse[spot.zone] = (zoneUse[spot.zone] or 0) + 1
			end
			if spot.kind then
				kindUse[spot.kind] = (kindUse[spot.kind] or 0) + 1
			end
		end
	end
	return taken, zoneUse, kindUse
end

-- The places of one kind this walker could go to now: free, not left by this walker lately, in a zone under its cap, and
-- not past the cap for the kind (two at the wheel).
local function freePlaces(w: any, now: number, list: { any }, input: any): { any }
	local free = {}
	local zoneUse, kindUse = input.zoneUse or {}, input.kindUse or {}
	for _, p in list do
		local left = w.avoid[p.id]
		local capKind = p.kind and Tuning.MaxAtKind[p.kind]
		local zoneFull = p.zone ~= nil and (zoneUse[p.zone] or 0) >= AisleWalkPlan.capOf(p.zone)
		local kindFull = capKind ~= nil and (kindUse[p.kind] or 0) >= capKind
		if not (input.taken or {})[p.id] and not (left and left > now) and not zoneFull and not kindFull then
			table.insert(free, p)
		end
	end
	return free
end

-- Picks the next trip by weight (Tuning.TripWeights) among the kinds that have a free place: a cabinet (play), a watch
-- spot, a bench, a wheel spot, or just another aisle corner (wander). Watch trips are likelier while a tournament is live.
local function startTrip(w: any, now: number, input: any, rng: any): boolean
	local graph = input.graph
	local byKind: { [string]: { any } } = {}
	byKind.play = freePlaces(w, now, input.spots or {}, input)
	for _, p in input.places or {} do
		byKind[p.kind] = byKind[p.kind] or {}
		table.insert(byKind[p.kind], p)
	end
	for kind, list in byKind do
		if kind ~= "play" then
			byKind[kind] = freePlaces(w, now, list, input)
		end
	end

	local kinds, total = {}, 0
	for _, kind in { "play", "watch", "hangout", "wheel" } do
		local list = byKind[kind]
		if list and #list > 0 then
			local weight = Tuning.TripWeights[kind] or 0
			if kind == "watch" and input.live then
				weight *= Tuning.LiveWatchBoost
			end
			if weight > 0 then
				table.insert(kinds, { kind = kind, weight = weight })
				total += weight
			end
		end
	end
	local wanderWeight = Tuning.TripWeights.wander
	total += wanderWeight

	local spot = nil
	local roll = rng:NextNumber() * total
	for _, k in kinds do
		if roll < k.weight then
			local list = byKind[k.kind]
			spot = list[rng:NextInteger(1, #list)]
			break
		end
		roll -= k.weight
	end

	local target = 0
	if spot then
		target = spot.node
	else
		local count = #graph.nodes
		if count < 2 then
			return false
		end
		for _ = 1, 12 do
			local pick = rng:NextInteger(1, count - 1)
			if pick >= w.node then
				pick += 1
			end
			if not input.stopOk or input.stopOk(pick) then
				target = pick
				break
			end
		end
		if target == 0 then
			return false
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

-- Meetings ---------------------------------------------------------------------------

-- Two walkers who are standing at an aisle corner near each other sometimes stop and wave. `list` = { { id, x, z, w, ok } }
-- (`ok`: the corner is fine for a meeting, not a door or a keep-out shape). Returns the pairs that start a meeting now, at most
-- Tuning.MaxChats alive at once; a pair that does not meet is left alone for ten seconds, a pair that does for ChatCooldown.
function RegularRules.chatPairs(list: { any }, now: number, rng: any): { any }
	local active = 0
	for _, e in list do
		if e.w.mode == "chat" then
			active += 1
		end
	end
	active = active // 2
	local out = {}
	local used = {}
	for i = 1, #list do
		local a = list[i]
		if a.ok and a.w.mode == "idle" and now >= a.w.nextChat and not used[a.id] then
			for j = i + 1, #list do
				local b = list[j]
				if b.ok and b.w.mode == "idle" and now >= b.w.nextChat and not used[b.id] and active + #out < Tuning.MaxChats then
					local dx, dz = a.x - b.x, a.z - b.z
					if dx * dx + dz * dz <= Tuning.ChatDistance * Tuning.ChatDistance then
						if rng:NextNumber() < Tuning.ChatChance then
							used[a.id], used[b.id] = true, true
							table.insert(out, { a, b })
						else
							a.w.nextChat = now + 10
							b.w.nextChat = now + 10
						end
						break
					end
				end
			end
		end
	end
	return out
end

-- Starts a meeting for one of the pair: it stands and waves until `untilAt`, then cools down.
function RegularRules.startChat(w: any, partnerId: any, now: number, rng: any)
	w.mode = "chat"
	w.chatWith = partnerId
	w.untilAt = now + between(rng, Tuning.ChatMin, Tuning.ChatMax)
	w.nextChat = w.untilAt + Tuning.ChatCooldown
end

-- Yielding ------------------------------------------------------------------------------

-- Should the walker at a cabinet step away? A player is in a seat of that station, or has come within YieldDistance of the spot.
-- `players` = { { x, z } }; `seated` = { [stationId] = true }.
function RegularRules.shouldYield(spot: any, players: { any }, seated: { [any]: boolean }): boolean
	if spot.kind ~= nil then
		return false -- only a cabinet is a player's to use
	end
	if seated[spot.id] then
		return true
	end
	local limit = Tuning.YieldDistance * Tuning.YieldDistance
	for _, p in players do
		local dx, dz = p.x - spot.position.X, p.z - spot.position.Z
		if dx * dx + dz * dz <= limit then
			return true
		end
	end
	return false
end

-- One tick. `input` = { arrived = bool (at the current waypoint), graph, spots, taken, places?, zoneUse?, kindUse?, live?,
-- stopOk?, yield? }. Returns an action table:
--   { kind = "idle" }                       stand (and maybe show the signature)
--   { kind = "move", node = <corner> }      walk to this corner
--   { kind = "spot", spot = <spot> }        walk the last leg to the place
--   { kind = "play" | "watch" | "sit", spot = <spot> }   stopped at a cabinet, a watch spot or wheel spot, a bench
--   { kind = "snap", node = <corner>?, spot = <spot>? }  stuck: jump there
--   { kind = "chat", with = <id> }          in a meeting (the service faces the two and waves once)
function RegularRules.update(w: any, now: number, input: any, rng: any): any
	if w.mode == "idle" then
		if now < w.untilAt then
			return { kind = "idle" }
		end
		if not startTrip(w, now, input, rng) then
			w.untilAt = now + between(rng, Config.Regulars.IdleMin, Config.Regulars.IdleMax)
			return { kind = "idle" }
		end
		input = { arrived = false } -- a new trip starts from where it stands
	elseif w.mode == "chat" then
		if now < w.untilAt then
			return { kind = "chat", with = w.chatWith }
		end
		w.mode = "idle"
		w.chatWith = nil
		w.untilAt = now
		return { kind = "idle" }
	elseif w.mode == "play" then
		if input.yield or now >= w.untilAt then
			-- Back to the aisle at the corner it came from, then on to the next trip. A walker who stepped away from a
			-- cabinet leaves that cabinet out of its next trips for a while.
			if input.yield and w.spot then
				w.avoid[w.spot.id] = now + Tuning.YieldStationSeconds
			end
			w.mode = "idle"
			w.spot = nil
			w.untilAt = now + (if input.yield then 0 else between(rng, Config.Regulars.IdleMin, Config.Regulars.IdleMax))
			return { kind = "idle", leaveSpot = true }
		end
		return { kind = actionOf(w.spot), spot = w.spot }
	end

	-- A player took the cabinet this walker was heading for: give the trip up.
	if input.yield and w.spot and w.spot.kind == nil and w.mode == "walk" then
		w.avoid[w.spot.id] = now + Tuning.YieldStationSeconds
		w.mode = "idle"
		w.spot = nil
		w.untilAt = now
		return { kind = "idle" }
	end

	-- Walking: first the route along the corners, then, for a place, one last leg.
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
	w.untilAt = now + stayFor(w.spot, rng)
	return { kind = if snapped then "snap" else actionOf(w.spot), spot = w.spot }
end

-- A regular that is held (just out of a mog), or whose leg the service times itself, must not count that time against its
-- current leg, or it would "get stuck" the moment it carries on.
function RegularRules.hold(w: any, now: number)
	w.legStartedAt = now
end

-- Which tier each regular is in this tick (card walker-clock). Nobody is ever frozen: distance only chooses how a walker's place is
-- made and drawn. `list` = { { id, distance, busy, walks? } } with `distance` to the nearest player (nil: nobody is in the server)
-- and `walks` false when the walker is standing for a while (default true); `previous` = the tiers of the last tick, so a walker
-- changes tier only past the Leave distance. Returns { [id] = tier }:
--   "busy"  in a mog or held for a bracket: always active, takes no slot
--   "near"  within NearRange: physics along its plan, full animation; at most Tuning.MaxWalking walking at once
--   "mid"   within MidRange, or near with no walking slot free: placed from its plan every tick, walk cycle, the client glides it
--   "far"   beyond MidRange, or nobody in the server: placed from its plan once a second, no tracks, the client glides it
-- Near and mid together are at most Tuning.MaxAnimated; a walker that does not fit is far.
function RegularRules.tiers(list: { any }, previous: { [any]: string }?): { [any]: string }
	local before = previous or {}
	local out = {}
	local candidates = {}
	for _, r in list do
		if r.busy then
			out[r.id] = "busy"
		elseif r.distance == nil then
			out[r.id] = "far"
		else
			local was = before[r.id]
			local nearLimit = if was == "near" then Tuning.NearLeave else Tuning.NearRange
			local midLimit = if was == "near" or was == "mid" then Tuning.MidLeave else Tuning.MidRange
			if r.distance <= midLimit then
				table.insert(candidates, { id = r.id, distance = r.distance, wantsNear = r.distance <= nearLimit, walks = r.walks ~= false })
			else
				out[r.id] = "far"
			end
		end
	end
	table.sort(candidates, function(a, b)
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.id > b.id
	end)
	local animated, walking = 0, 0
	for _, r in candidates do
		if animated >= Tuning.MaxAnimated then
			out[r.id] = "far"
		elseif r.wantsNear and (not r.walks or walking < Tuning.MaxWalking) then
			out[r.id] = "near"
			animated += 1
			if r.walks then
				walking += 1
			end
		else
			out[r.id] = "mid"
			animated += 1
		end
	end
	return out
end

-- Where each walker starts, so two walkers on linked corners never clash (NpcLooks.conflict): `looks` in roster order, `ok(i)`
-- says a corner may be stood on. Deterministic for a seed. Returns { [rosterIndex] = corner }, or a corner shared when there are
-- more walkers than corners.
function RegularRules.placeStarts(graph: any, looks: { any }, seed: any, ok: ((number) -> boolean)?): { number }
	local rng = NpcLooks.newRng("starts|" .. tostring(seed))
	local order = {}
	for i = 1, #graph.nodes do
		if not ok or ok(i) then
			table.insert(order, i)
		end
	end
	order = rng:shuffled(order)
	local at: { [number]: any } = {} -- corner -> look standing there
	local out = {}
	for n, look in looks do
		local pick = nil
		for _, c in order do
			if not at[c] then
				local clash = false
				for _, linked in graph.links[c] do
					if at[linked] and NpcLooks.conflict(at[linked], look) then
						clash = true
						break
					end
				end
				if not clash then
					pick = c
					break
				end
			end
		end
		if not pick then
			for _, c in order do
				if not at[c] then
					pick = c
					break
				end
			end
		end
		pick = pick or order[(n - 1) % #order + 1]
		at[pick] = look
		out[n] = pick
	end
	return out
end

return RegularRules
