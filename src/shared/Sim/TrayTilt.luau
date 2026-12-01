--!nonstrict
-- Snack Tray Tilt rules, shared by client and server (R-0073). A tray is a square of Size x Size cells. Three snacks roll on it and
-- three holes wait for them. Player 1 tilts the tray along x (left or right), player 2 along y. Each tilt is -1, 0 or 1 and it
-- speeds every snack up in that direction (a heavier snack answers less). A snack that slows down over its own hole drops in; a snack
-- that rolls off an edge is lost (one of the pair's shared lives) and comes back at its start. All three in: a tray served.
--
-- Pure and deterministic: no engine physics, no Random. A tray is built from (seed, tray number) with a Park-Miller generator, so
-- the client can rebuild any tray the server names. The server steps this with a fixed Step; the client only moves the snacks
-- (`move`) between server frames and never decides a fit, a fall or a clear.

local Config = require(script.Parent.Parent.Config)

local C = Config.SnackTray

local Sim = {}

export type Snack = { x: number, y: number, vx: number, vy: number, fit: boolean, sx: number, sy: number }
export type State = {
	seed: number,
	tray: number, -- 0 for the first tray
	snacks: { Snack },
	holes: { { x: number, y: number } },
	lives: number,
	trays: number, -- trays served
	tilt: { number }, -- { x, y }, each -1, 0 or 1
	t: number, -- seconds stepped
	over: boolean,
}

-- Park-Miller: s' = s * 16807 mod (2^31 - 1). The product stays under 2^53, so the double arithmetic is exact on every machine.
local function nextSeed(s: number): number
	return (s * 16807) % 2147483647
end

local function seedFor(seed: number, tray: number): number
	local s = (seed + tray * 7919) % 2147483646 + 1
	return nextSeed(nextSeed(s)) -- two steps so near seeds part ways
end

local function dist(ax: number, ay: number, bx: number, by: number): number
	return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

-- A layout that always satisfies the spacing rules (corners and mid-edges of the usable square): the tray falls back to it, mirrored by
-- the tray's number, when 200 tries do not find a free spot for every point.
local FALLBACK = { { 0, 0 }, { 1, 0 }, { 0.5, 1 }, { 1, 1 }, { 0, 1 }, { 0.5, 0 } } -- three snacks, then their three holes

-- Builds tray `tray` of `seed` into `state` (snacks at rest, holes, nothing fitted). Points keep MinSep apart; a snack is at least
-- MinTravel from its own hole.
local function buildTray(state: State, tray: number)
	local s = seedFor(state.seed, tray)
	local lo, hi = C.Margin, C.Size - C.Margin
	local function roll(): number
		s = nextSeed(s)
		return lo + (s / 2147483647) * (hi - lo)
	end
	local points: { { number } } = {}
	for index = 1, C.Snacks * 2 do
		local found = nil
		for _ = 1, 200 do
			local x, y = roll(), roll()
			local ok = true
			for _, p in points do
				if dist(x, y, p[1], p[2]) < C.MinSep then
					ok = false
					break
				end
			end
			-- point k + Snacks is the hole of snack k (placed after the snacks): keep each pair apart
			local mate = points[index - C.Snacks]
			if ok and mate and dist(x, y, mate[1], mate[2]) < C.MinTravel then
				ok = false
			end
			if ok then
				found = { x, y }
				break
			end
		end
		if not found then
			points = {}
			for i, f in FALLBACK do
				local fx, fy = f[1], f[2]
				if tray % 2 == 1 then
					fx, fy = 1 - fx, 1 - fy
				end
				points[i] = { lo + fx * (hi - lo), lo + fy * (hi - lo) }
			end
			break
		end
		points[index] = found
	end
	state.tray = tray
	state.snacks, state.holes = {}, {}
	for k = 1, C.Snacks do
		local p, h = points[k], points[k + C.Snacks]
		state.snacks[k] = { x = p[1], y = p[2], vx = 0, vy = 0, fit = false, sx = p[1], sy = p[2] }
		state.holes[k] = { x = h[1], y = h[2] }
	end
end

function Sim.new(seed: number, tray: number?): State
	local state: State = {
		seed = seed,
		tray = 0,
		snacks = {},
		holes = {},
		lives = C.Lives,
		trays = 0,
		tilt = { 0, 0 },
		t = 0,
		over = false,
	}
	buildTray(state, tray or 0)
	return state
end

-- A tilt from a player: player 1 sets x, player 2 sets y. Anything but -1, 0 or 1 (and NaN) is refused. Returns whether it changed.
function Sim.setTilt(state: State, player: number, dir: any): boolean
	if (player ~= 1 and player ~= 2) or type(dir) ~= "number" or (dir ~= -1 and dir ~= 0 and dir ~= 1) then
		return false
	end
	if state.tilt[player] == dir then
		return false
	end
	state.tilt[player] = dir
	return true
end

-- Moves the unfitted snacks by dt under the tilt and the pull of their own holes. No fit, no fall: the client uses this alone.
function Sim.move(state: State, dt: number)
	local keep = math.max(0, 1 - C.Drag * dt)
	for k, s in state.snacks do
		if not s.fit then
			local response = C.Response[k] or 1
			local ax, ay = state.tilt[1] * C.Accel * response, state.tilt[2] * C.Accel * response
			local hole = state.holes[k]
			local d = dist(s.x, s.y, hole.x, hole.y)
			if d < C.PullRadius and d > 1e-6 then
				ax += (hole.x - s.x) / d * C.Pull
				ay += (hole.y - s.y) / d * C.Pull
			end
			s.vx = (s.vx + ax * dt) * keep
			s.vy = (s.vy + ay * dt) * keep
			s.x += s.vx * dt
			s.y += s.vy * dt
		end
	end
	state.t += dt
end

-- One fixed step: move, then decide fits, falls and a cleared tray. Returns the events, in order: { "fit", k }, { "fell", k },
-- { "cleared", trays } (a new tray is ready) and { "over" }. A round that is over steps no more.
function Sim.step(state: State, dt: number): { { any } }
	local events = {}
	if state.over then
		return events
	end
	Sim.move(state, dt)
	local edge = C.EdgeFall
	for k, s in state.snacks do
		if not s.fit then
			local hole = state.holes[k]
			if dist(s.x, s.y, hole.x, hole.y) < C.FitRadius and math.sqrt(s.vx ^ 2 + s.vy ^ 2) < C.FitSpeed then
				s.fit, s.x, s.y, s.vx, s.vy = true, hole.x, hole.y, 0, 0
				table.insert(events, { "fit", k })
			elseif s.x < -edge or s.x > C.Size + edge or s.y < -edge or s.y > C.Size + edge then
				state.lives -= 1
				s.x, s.y, s.vx, s.vy = s.sx, s.sy, 0, 0
				table.insert(events, { "fell", k })
				if state.lives <= 0 then
					state.over = true
					table.insert(events, { "over" })
					return events
				end
			end
		end
	end
	local all = true
	for _, s in state.snacks do
		all = all and s.fit
	end
	if all then
		state.trays += 1
		buildTray(state, state.tray + 1)
		table.insert(events, { "cleared", state.trays })
	end
	return events
end

-- The gentle partner of practice mode: the tilt (-1, 0 or 1) for `axis` (1 = x, 2 = y) that rolls the first snack still out
-- towards its hole and brakes it before it arrives. It looks at the state only; the server asks it a few times a second.
function Sim.helper(state: State, axis: number): number
	for k, s in state.snacks do
		if not s.fit then
			local hole = state.holes[k]
			local err = (if axis == 1 then hole.x - s.x else hole.y - s.y)
			local v = if axis == 1 then s.vx else s.vy
			local want = math.clamp(err * C.Bot.Gain, -C.Bot.Cruise, C.Bot.Cruise)
			local diff = want - v
			if math.abs(diff) < C.Bot.Dead then
				return 0
			end
			return if diff > 0 then 1 else -1
		end
	end
	return 0
end

-- The part of a state the server sends in a frame: three numbers a snack and a fit flag, flat. `unpack` is the client's half.
function Sim.pack(state: State): { number }
	local out = { state.tilt[1], state.tilt[2] }
	for _, s in state.snacks do
		table.insert(out, s.x)
		table.insert(out, s.y)
		table.insert(out, s.vx)
		table.insert(out, s.vy)
		table.insert(out, if s.fit then 1 else 0)
	end
	return out
end

-- Puts a packed frame into `state`. A malformed frame changes nothing. Returns whether it was applied.
function Sim.unpack(state: State, data: any): boolean
	if type(data) ~= "table" or #data ~= 2 + 5 * #state.snacks then
		return false
	end
	for _, v in data do
		if type(v) ~= "number" or v ~= v then
			return false
		end
	end
	state.tilt[1], state.tilt[2] = data[1], data[2]
	for k, s in state.snacks do
		local o = 2 + (k - 1) * 5
		s.x, s.y, s.vx, s.vy, s.fit = data[o + 1], data[o + 2], data[o + 3], data[o + 4], data[o + 5] == 1
	end
	return true
end

return Sim
