--!nonstrict
-- The pure rules of the bumper cars (card bumper-cars, R-0044): no instances, no engine types, plain numbers and tables, so
-- Lune tests every rule and the server (BumperCarService) and the client (BumperDrive, a later phase) share one answer.
-- The ride pays nothing: this module knows no ticket, aura or quest (tests/specs/bumpernoreward.spec.luau).
--
--   inRink / clampToRink      is a point inside the rink floor (less an inset), and the nearest inside point
--   avatarOnRink              is a standing avatar over the rink (it is moved to the boarding deck)
--   driveTarget / approach    input (throttle, steer in -1..1) to a target speed and yaw rate, and the acceleration step
--   bounce / clampSpeed       the springy bump of one car (reflect, kick, wobble, cap) and the speed cap
--   cooldownReady / sparkGate the 0.3 s pair cooldown and the 4-bursts-a-second spark cap
--   carPairContact / pairClosing  two cars touching, read from their positions (a spectator's client gets no Touched for cars it does not simulate), and how fast they closed
--   newPairBook / pairsDue / sweepPairs  the spectator's whole pair check: throttle, per-pair history, teleport and ghost filters, pruning
--   violation / addStrike     what the server's 5 Hz check calls a strike; three in 20 s set the driver down
--   idleStep                  a car that moves under 1 stud in IdleSeconds, or never gets IdleCreepStuds from where a window began, sets its driver down
--   returnOverdue             a bay that has been "returning" too long (the safety net that parks it)
--   intruderStep / awayFromHome  somebody in the seat of a bay that is not "taken" (put out after FreeSitterSeconds), and a free car left away from its bay
--   bayState / promptOn       free, taken or returning, and whether the Drive prompt shows
--   exitSpotFor / nearestExit where a player is put on the boarding deck
--
-- `cfg` is Config.BumperCars; a `rect` is { minX, maxX, minZ, maxZ }; a `plan` is BumperRinkPlan. Speeds are studs/s.

local BumperRules = {}

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Input is never trusted: NaN, infinity and strings read as 0; everything is clamped to -1..1.
function BumperRules.clampInput(v: any): number
	if not finite(v) then
		return 0
	end
	return math.clamp(v, -1, 1)
end

-- Rink bounds ------------------------------------------------------------------------------------------------------------------

function BumperRules.inRink(x: number, z: number, rect, inset: number?): boolean
	if not (finite(x) and finite(z)) then
		return false
	end
	local i = inset or 0
	return x >= rect.minX + i and x <= rect.maxX - i and z >= rect.minZ + i and z <= rect.maxZ - i
end

-- The nearest point inside the rink (less the inset). A non-finite coordinate falls back to the rink's centre.
function BumperRules.clampToRink(x: number, z: number, rect, inset: number?): (number, number)
	local i = inset or 0
	local cx, cz = (rect.minX + rect.maxX) / 2, (rect.minZ + rect.maxZ) / 2
	if not finite(x) then
		x = cx
	end
	if not finite(z) then
		z = cz
	end
	return math.clamp(x, rect.minX + i, rect.maxX - i), math.clamp(z, rect.minZ + i, rect.maxZ - i)
end

-- An avatar that stands over the rink (its outer rail included) and is not driving: the server puts it on the deck within a tick.
-- y is the avatar's root height; anything from just under the floor to well above the keep-out panels counts.
function BumperRules.avatarOnRink(x: number, y: number, z: number, plan): boolean
	if not (finite(x) and finite(y) and finite(z)) then
		return false
	end
	local o = plan.Outer
	if x <= o.minX or x >= o.maxX or z <= o.minZ or z >= o.maxZ then
		return false
	end
	return y >= plan.FloorY - 3 and y <= plan.FloorY + 40
end

-- Driving -------------------------------------------------------------------------------------------------------------------------

-- Throttle and steer (-1..1, as the VehicleSeat reports them for keyboard, gamepad and touch alike) to the target the driver's
-- client aims the car at. `turn` is a yaw rate in deg/s about +Y: steering right is negative (clockwise from above).
-- Full throttle is MaxSpeed, full reverse ReverseSpeed, full steer TurnRate. Steering does not invert when reversing, and the
-- car can spin on the spot.
function BumperRules.driveTarget(throttle: any, steer: any, cfg)
	local th = BumperRules.clampInput(throttle)
	local st = BumperRules.clampInput(steer)
	local speed = if th >= 0 then th * cfg.MaxSpeed else th * cfg.ReverseSpeed
	return { speed = speed, turn = -st * cfg.TurnRate }
end

-- One acceleration step of a speed towards its target (Accel studs/s per second), never overshooting.
function BumperRules.approach(current: number, target: number, accel: number, dt: number): number
	local step = accel * dt
	if current < target then
		return math.min(current + step, target)
	end
	return math.max(current - step, target)
end

-- Bumping -----------------------------------------------------------------------------------------------------------------------

function BumperRules.clampSpeed(vx: number, vz: number, max: number): (number, number)
	if not (finite(vx) and finite(vz)) then
		return 0, 0
	end
	local speed = math.sqrt(vx * vx + vz * vz)
	if speed <= max or speed == 0 then
		return vx, vz
	end
	local k = max / speed
	return vx * k, vz * k
end

-- One car's side of a contact. (vx, vz) is its horizontal velocity and (nx, nz) the contact normal pointing from the other body
-- (a car or the rail) towards this car. A car that is closing on the contact has its velocity reflected on the normal, gets
-- BumpKick more along it and a yaw wobble of BumpSpin degrees spread over BumpSpinSeconds (`spinSign` picks the side), and is
-- capped at MaxBumpSpeed; one that is already separating is left alone. Returns a table:
--   bounced  whether the contact was a bump     vx, vz  the new velocity     closing  the closing speed (for the sound's volume)
--   spin     the wobble as a yaw rate in deg/s (0 when not bounced)           spinSeconds  how long the wobble lasts
function BumperRules.bounce(vx: number, vz: number, nx: number, nz: number, cfg, spinSign: number?)
	local none = { bounced = false, vx = 0, vz = 0, closing = 0, spin = 0, spinSeconds = 0 }
	if not (finite(vx) and finite(vz) and finite(nx) and finite(nz)) then
		return none
	end
	local len = math.sqrt(nx * nx + nz * nz)
	if len < 1e-6 then
		none.vx, none.vz = BumperRules.clampSpeed(vx, vz, cfg.MaxBumpSpeed)
		return none
	end
	nx, nz = nx / len, nz / len
	local along = vx * nx + vz * nz
	if along >= 0 then
		none.vx, none.vz = BumperRules.clampSpeed(vx, vz, cfg.MaxBumpSpeed)
		return none
	end
	local rx, rz = vx - 2 * along * nx, vz - 2 * along * nz
	rx, rz = rx + cfg.BumpKick * nx, rz + cfg.BumpKick * nz
	rx, rz = BumperRules.clampSpeed(rx, rz, cfg.MaxBumpSpeed)
	local sign = if (spinSign or 1) >= 0 then 1 else -1
	return {
		bounced = true,
		vx = rx,
		vz = rz,
		closing = -along,
		spin = sign * cfg.BumpSpin / cfg.BumpSpinSeconds,
		spinSeconds = cfg.BumpSpinSeconds,
	}
end

-- The rail's contact normal for a car centred at (x, z): it points from the nearest side of the rink into the rink. `reach` is how far
-- the centre may be from that side and still count as touching it (the car's radius plus a little); returns nil, nil when no side is
-- that near. A car in a corner meets two sides: the nearer one wins (a tie goes to the x side).
function BumperRules.railNormal(x: number, z: number, rect, reach: number): (number?, number?)
	if not (finite(x) and finite(z)) then
		return nil, nil
	end
	local sides = {
		{ d = x - rect.minX, nx = 1, nz = 0 },
		{ d = rect.maxX - x, nx = -1, nz = 0 },
		{ d = z - rect.minZ, nx = 0, nz = 1 },
		{ d = rect.maxZ - z, nx = 0, nz = -1 },
	}
	local best
	for _, side in sides do
		if side.d <= reach and (best == nil or side.d < best.d) then
			best = side
		end
	end
	if best == nil then
		return nil, nil
	end
	return best.nx, best.nz
end

-- A pair (or a car and the rail) may bump again once BumpCooldown has passed. `lastAt` is nil for a pair that never touched.
function BumperRules.cooldownReady(lastAt: number?, now: number, cfg): boolean
	return lastAt == nil or now - lastAt >= cfg.BumpCooldown
end

-- Two cars in contact, read from their centres (x, z): they are when their edges are within SparkPairGap (the pucks are PuckDiameter wide, so the
-- centres are at least that far apart). Returns whether they are, the contact normal pointing from b to a, and the distance between the centres.
-- Positions are all it reads: a spectator's client gets no Touched for a car it does not simulate, but it always has where the car is.
function BumperRules.carPairContact(ax: number, az: number, bx: number, bz: number, cfg): (boolean, number, number, number)
	if not (finite(ax) and finite(az) and finite(bx) and finite(bz)) then
		return false, 0, 0, math.huge
	end
	local dx, dz = ax - bx, az - bz
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 1e-3 then
		return false, 0, 0, dist -- on top of each other: no direction to bounce along
	end
	return BumperRules.touching(dist, cfg), dx / dist, dz / dist, dist
end

-- Whether two car centres `dist` apart are in contact for the spectator's sparks: the edges are within SparkPairGap of each other.
function BumperRules.touching(dist: any, cfg): boolean
	return finite(dist) and dist <= cfg.PuckDiameter + cfg.SparkPairGap
end

-- How fast a pair was closing, from the distances between their centres sampled over the last SparkClosingWindow seconds. `history` is a list of
-- { t, d } (nil for none yet); `dist` is the distance now. Returns the fastest closing speed over the window (studs/s, never negative) and the
-- list to keep, with this sample added. The fastest of the window is used, not the last step: the pair may already have bounced apart a little by
-- the frame the contact is first seen, and a position that did not update this frame reads as no movement. The third result is the nearest the
-- pair came in the window (this sample included): a contact between two checks is still seen when the cars have bounced apart by the next.
function BumperRules.pairClosing(history: { any }?, dist: number, now: number, cfg): (number, { any }, number)
	local kept = {}
	local best = 0
	if not (finite(dist) and finite(now)) then
		return 0, kept, math.huge
	end
	local nearest = dist
	local samples: { any } = history or {}
	for _, sample in samples do
		local age = now - sample.t
		if age >= 0 and age <= cfg.SparkClosingWindow then
			table.insert(kept, sample)
			nearest = math.min(nearest, sample.d)
			if age > 1e-3 then
				best = math.max(best, (sample.d - dist) / age)
			end
		end
	end
	table.insert(kept, { t = now, d = dist })
	return best, kept, nearest
end

-- The spectator's pair book (BumperDrive.checkCarPairs, card 320) ------------------------------------------------------------------------
-- One book holds the state of every pair of cars the client watches. It is plain tables and numbers, keyed by whatever the caller uses to name a
-- car (the client uses the puck part), so Lune can test it. Nothing in a check allocates once the pairs exist: the history of a pair is two
-- parallel arrays reused in place (ts times, ds distances, n of them live), and the lists a check fills are reused too.

function BumperRules.newPairBook()
	return { states = {}, count = 0, checkNo = 0, lastAt = nil, hitA = {}, hitB = {}, hits = 0 }
end

-- The throttle: true when a check is due (SparkCheckSeconds since the last one that ran), and the book remembers this one.
function BumperRules.pairsDue(book, now: number, cfg): boolean
	if book.lastAt ~= nil and now - book.lastAt < cfg.SparkCheckSeconds then
		return false
	end
	book.lastAt = now
	return true
end

-- Forget every pair (nobody is near enough to see a spark, or the rink was rebuilt). The next check starts each pair afresh.
function BumperRules.pairsClear(book)
	if book.count > 0 then
		table.clear(book.states)
		book.count = 0
	end
end

local function pairState(book, ka, kb)
	local row = book.states[ka]
	local state = row and row[kb]
	if state then
		return state
	end
	row = book.states[kb]
	state = row and row[ka]
	if state then
		return state
	end
	row = book.states[ka]
	if not row then
		row = {}
		book.states[ka] = row
	end
	state = { near = false, n = 0, ts = {}, ds = {}, seen = 0 }
	row[kb] = state
	book.count += 1
	return state
end

-- One pair, one check: reads how fast the two closed over the last SparkClosingWindow and whether they came into contact, and returns true when
-- that is a bump worth a burst (touching now or between two checks, not touching on the check before, closing at BumpMinClosing or more).
-- Two things are not bumps and only restart the pair's history (the pair is still marked touching if it is, so resting beside each other later
-- makes nothing): a jump of SparkTeleportJump studs or more between two checks (a car re-parked or snapped, not driven) and a pair with a
-- ghosted car (the glide home passes through other cars: ghosted cars do not collide).
local function stepPair(state, dist: number, now: number, ghosted: boolean, cfg): boolean
	if not (finite(dist) and finite(now)) then
		state.n = 0
		state.near = false
		return false
	end
	local n = state.n
	local ts, ds = state.ts, state.ds
	local moved = false
	if n > 0 and now - ts[n] <= cfg.SparkClosingWindow and math.abs(dist - ds[n]) >= cfg.SparkTeleportJump then
		moved = true
	end
	if moved or ghosted then
		n = 0
	end
	local keep, best, nearest = 0, 0, dist
	for i = 1, n do
		local age = now - ts[i]
		if age >= 0 and age <= cfg.SparkClosingWindow then
			keep += 1
			ts[keep], ds[keep] = ts[i], ds[i]
			nearest = math.min(nearest, ds[keep])
			if age > 1e-3 then
				best = math.max(best, (ds[keep] - dist) / age)
			end
		end
	end
	keep += 1
	ts[keep], ds[keep] = now, dist
	for i = keep + 1, #ts do -- drop the stale tail so the arrays stay as long as the live samples
		ts[i], ds[i] = nil, nil
	end
	state.n = keep
	local near = BumperRules.touching(nearest, cfg)
	local fire = near and not state.near and not moved and not ghosted and best >= cfg.BumpMinClosing
	state.near = near
	return fire
end

-- The whole check over a list of cars. `cars[1..n]` are { key, x, z, ghosted }; every pair is stepped and the book's hit lists (hitA[1..hits],
-- hitB[1..hits], indices into `cars`) name the pairs that made a bump this check. A pair not in this list is dropped from the book, so a car
-- that left range or was destroyed leaves nothing behind. Returns the number of hits.
function BumperRules.sweepPairs(book, cars, n: number, now: number, cfg): number
	book.checkNo += 1
	local checkNo = book.checkNo
	book.hits = 0
	for i = 1, n - 1 do
		local a = cars[i]
		for j = i + 1, n do
			local b = cars[j]
			local _, _, _, dist = BumperRules.carPairContact(a.x, a.z, b.x, b.z, cfg)
			local state = pairState(book, a.key, b.key)
			state.seen = checkNo
			if stepPair(state, dist, now, a.ghosted or b.ghosted, cfg) then
				local h = book.hits + 1
				book.hits = h
				book.hitA[h], book.hitB[h] = i, j
			end
		end
	end
	if book.count > 0 then
		for ka, row in book.states do
			for kb, state in row do
				if state.seen ~= checkNo then
					row[kb] = nil
					book.count -= 1
				end
			end
			if next(row) == nil then
				book.states[ka] = nil
			end
		end
	end
	return book.hits
end

-- The volume of the bump thud: soft for a nudge, full at MaxBumpSpeed (never silent, never above 1).
function BumperRules.bumpVolume(closing: number, cfg): number
	local k = math.clamp(if finite(closing) then closing / cfg.MaxBumpSpeed else 0, 0, 1)
	return 0.15 + 0.85 * k
end

-- The spark cap: `times` are the recent bursts (os.clock values). Returns whether one more may fire now and the list to keep
-- (bursts of the last second, plus this one when allowed).
function BumperRules.sparkGate(times: { number }, now: number, cfg): (boolean, { number })
	local kept = {}
	for _, at in times do
		if now - at < 1 then
			table.insert(kept, at)
		end
	end
	if #kept >= cfg.SparkMaxPerSecond then
		return false, kept
	end
	table.insert(kept, now)
	return true, kept
end

-- The server's checks ----------------------------------------------------------------------------------------------------------

-- Reads of a car taken by the 5 Hz loop: { x, y, z, speed (horizontal), upY (UpVector.Y) }. Returns the first thing wrong, or nil:
--   "invalid" a non-finite number   "outside" past the rail less RinkInset   "height" above floor + FloorTolerance
--   "speed" faster than MaxSpeed x SpeedSlack   "tipped" UpVector.Y under UprightMin
function BumperRules.violation(s, rect, floorY: number, cfg): string?
	if not (finite(s.x) and finite(s.y) and finite(s.z) and finite(s.speed) and finite(s.upY)) then
		return "invalid"
	end
	if not BumperRules.inRink(s.x, s.z, rect, cfg.RinkInset) then
		return "outside"
	end
	if s.y > floorY + cfg.FloorTolerance then
		return "height"
	end
	if s.speed > cfg.MaxSpeed * cfg.SpeedSlack then
		return "speed"
	end
	if s.upY < cfg.UprightMin then
		return "tipped"
	end
	return nil
end

-- Records a strike: returns the history (times inside StrikeWindow, this one included) and whether it reached `Strikes`.
-- The input list is not changed.
function BumperRules.addStrike(history: { number }?, now: number, cfg): ({ number }, boolean)
	local kept = {}
	local list: { number } = history or {}
	for _, at in list do
		if now - at < cfg.StrikeWindow then
			table.insert(kept, at)
		end
	end
	table.insert(kept, now)
	return kept, #kept >= cfg.Strikes
end

function BumperRules.strikesIn(history: { number }?, now: number, cfg): number
	local n = 0
	local list: { number } = history or {}
	for _, at in list do
		if now - at < cfg.StrikeWindow then
			n += 1
		end
	end
	return n
end

-- The idle release. `state` is nil for a car that has just been taken; keep the table it returns (it is updated in place) and pass it back on
-- the next tick. Only the car's position counts: no client-controlled value (input, throttle) is read, so nothing the driver sends can hold a bay.
-- Two ways to be idle, both measured over IdleSeconds: (1) the car stayed within IdleStuds of its anchor (where it was when it last moved
-- IdleStuds); (2) over a whole IdleSeconds window the car never got IdleCreepStuds away from where the window began, so a car crept a stud a
-- minute (which keeps resetting the anchor in (1)) is set down at the end of its first such window. The widest excursion in the window is used,
-- not the net, so a driver who circles back to the start is not idle. A car that is driven covers far more than IdleCreepStuds a minute.
function BumperRules.idleStep(state, x: number, z: number, now: number, cfg)
	if state == nil or not (finite(x) and finite(z)) then
		local px, pz = if finite(x) then x else 0, if finite(z) then z else 0
		return { x = px, z = pz, since = now, wx = px, wz = pz, wsince = now, wmax = 0 }, false
	end
	if state.wx == nil then -- a state from before the window existed
		state.wx, state.wz, state.wsince, state.wmax = state.x, state.z, state.since, 0
	end
	local dx, dz = x - state.x, z - state.z
	if math.sqrt(dx * dx + dz * dz) >= cfg.IdleStuds then
		state.x, state.z, state.since = x, z, now
	end
	local wx, wz = x - state.wx, z - state.wz
	state.wmax = math.max(state.wmax, math.sqrt(wx * wx + wz * wz))
	if now - state.wsince >= cfg.IdleSeconds then
		if state.wmax < cfg.IdleCreepStuds then
			return state, true
		end
		state.wx, state.wz, state.wsince, state.wmax = x, z, now, 0
	end
	return state, now - state.since >= cfg.IdleSeconds
end

-- A bay went "returning" at `since` (os.clock). The glide home takes ParkDelay + ReturnSeconds; a bay still returning ReturnSlackSeconds after
-- that has lost its delayed steps (a race nobody has pinned down) and the 5 Hz check parks it. A nil or non-numeric `since` is never overdue.
function BumperRules.returnOverdue(since: any, now: number, cfg): boolean
	if not (finite(since) and finite(now)) then
		return false
	end
	return now - since > cfg.ParkDelay + cfg.ReturnSeconds + cfg.ReturnSlackSeconds
end

-- Somebody in the seat of a bay that is not "taken" (nothing seated them through the Drive prompt, or the first Sit = false did not take). The 5 Hz
-- check calls this for every such bay: `since` is nil, or the os.clock() the seat was first seen occupied; `occupied` is whether it is now. It returns
-- the new `since` and whether to put the sitter out now. Only the seat is read, nothing the client sends. After a put-out the clock restarts, so a
-- sitter who is still there is put out again every FreeSitterSeconds; a normal exit leaves the seat before the first one is due.
function BumperRules.intruderStep(since: any, occupied: boolean, now: number, cfg): (number?, boolean)
	if not occupied or not finite(now) then
		return nil, false
	end
	if not finite(since) then
		return now, false
	end
	if now - since >= cfg.FreeSitterSeconds then
		return now, true
	end
	return since, false
end

-- A free, empty car further than HomeTolerance from its bay (a Seat:Sit from outside drags the car to the sitter): the 5 Hz check parks it again.
-- A bad distance is not "away", so one bad read does nothing.
function BumperRules.awayFromHome(distance: any, cfg): boolean
	return finite(distance) and distance > cfg.HomeTolerance
end

-- What the client does when the local player's seat changes. `riding` is the car whose ride is running (nil for none) and `seated` the car
-- whose seat the player now sits in (nil for none or a seat that is no car's): "start", "stop", "swap" (end this ride and start the new car's:
-- a direct move from one car's seat to another's) or "none".
function BumperRules.rideAction(riding: any, seated: any): string
	if riding == nil then
		return if seated == nil then "none" else "start"
	end
	if seated == nil then
		return "stop"
	end
	return if seated == riding then "none" else "swap"
end

-- Bays -----------------------------------------------------------------------------------------------------------------------------

-- A bay is "returning" from the moment its driver is out until the car is home, "taken" while someone drives, otherwise "free".
function BumperRules.bayState(occupied: boolean, returning: boolean): string
	if returning then
		return "returning"
	end
	if occupied then
		return "taken"
	end
	return "free"
end

-- The Drive prompt is on only for a free bay, and only while the ride is switched on.
function BumperRules.promptOn(state: string, enabled: boolean): boolean
	return enabled == true and state == "free"
end

-- The deck spot a player is put on when leaving bay `index` (a copy; an unknown index falls back to the nearest valid bay).
function BumperRules.exitSpotFor(plan, index: any)
	local bays = plan.Bays
	local i = if finite(index) then math.clamp(math.floor(index), 1, #bays) else 1
	local e = bays[i].exit
	return { x = e.x, y = e.y, z = e.z }
end

-- The exit spot nearest to a point (an avatar found on the floor goes to the deck spot closest to where it stands).
function BumperRules.nearestExit(plan, x: number, z: number)
	local best, bestD
	for _, bay in plan.Bays do
		local dx, dz = bay.exit.x - (if finite(x) then x else 0), bay.exit.z - (if finite(z) then z else 0)
		local d = dx * dx + dz * dz
		if bestD == nil or d < bestD then
			best, bestD = bay, d
		end
	end
	return { x = best.exit.x, y = best.exit.y, z = best.exit.z }, best.index
end

return BumperRules
