--!nonstrict
-- Run and Escape rules, shared by client and server. The run is simulated
-- in fixed ticks from the player's held buttons, so the server can replay
-- the client's input changes and compute the score itself.
--
-- Input bits: JUMP (held), FIRE (fires on press), SLOW and FAST (held).
-- The runner always moves right; SLOW/FAST only change the speed.

local Config = require(script.Parent.Parent.Config)
local DefaultLevel = require(script.Parent.RunEscapeLevel)

local C = Config.RunEscape
local DT = 1 / C.TickRate
local HW = C.Width / 2

local CRUSHER_HALF = 1.5 -- half its width
local CRUSHER_UP = 4.5 -- bottom edge when raised
local CRUSHER_TOP = 9
local BOT_SIZE = { vac = Vector2.new(1.4, 0.9), drone = Vector2.new(1.1, 0.8) }
local TOKEN_REACH = 0.8

local Sim = {}

Sim.JUMP = 1
Sim.FIRE = 2
Sim.SLOW = 4
Sim.FAST = 8
Sim.DT = DT
Sim.CRUSHER_HALF = CRUSHER_HALF
Sim.CRUSHER_TOP = CRUSHER_TOP
Sim.BOT_SIZE = BOT_SIZE
Sim.RoundTicks = C.RoundSeconds * C.TickRate

local function has(bits: number, flag: number): boolean
	return bit32.band(bits, flag) ~= 0
end

local function pingPong(a: number, b: number, speed: number, t: number): number
	local span = b - a
	if span <= 0 then
		return a
	end
	local d = (t * speed) % (span * 2)
	return a + (if d < span then d else span * 2 - d)
end

-- Where a moving platform is at time t: x0, x1, top.
function Sim.moverAt(m: { number }, t: number): (number, number, number)
	local s = math.sin(t * math.pi * 2 / m[6])
	return m[1] + m[4] * s, m[2] + m[4] * s, m[3] + m[5] * s
end

-- A crusher's bottom edge at time t, and whether it's deadly right now.
-- Each cycle: raised, a warning shake, a fast slam, a short hold, rising.
function Sim.crusherAt(c: { number }, t: number): (number, string)
	local period = c[2]
	local p = ((t + c[3]) % period) / period
	if p < 0.47 then
		return CRUSHER_UP, "up"
	elseif p < 0.67 then
		return CRUSHER_UP, "warn"
	elseif p < 0.72 then
		return CRUSHER_UP * (1 - (p - 0.67) / 0.05), "slam"
	elseif p < 0.85 then
		return 0, "down"
	end
	return CRUSHER_UP * (p - 0.85) / 0.15, "rise"
end

-- A bot's centre-bottom position at time t.
function Sim.botAt(b: { any }, t: number): (number, number)
	local x = pingPong(b[2], b[3], b[5], t)
	local y = b[4]
	if b[1] == "drone" then
		y += 0.6 * math.sin(t * 2)
	end
	return x, y
end

local function overlaps(ax0, ax1, ay0, ay1, bx0, bx1, by0, by1): boolean
	return ax0 < bx1 and ax1 > bx0 and ay0 < by1 and ay1 > by0
end

export type State = {
	level: any,
	tick: number,
	x: number,
	y: number,
	vy: number,
	onGround: boolean,
	stand: any?, -- { kind, index } of the surface underfoot
	airTicks: number,
	jumpHeldTicks: number,
	bufferTicks: number,
	prevBits: number,
	stunUntil: number,
	safeUntil: number,
	cp: number,
	fireReadyAt: number,
	shots: { { x: number, y: number, dieAt: number } },
	botDead: { [number]: boolean },
	drops: { { x: number, y: number, tier: number, taken: boolean } },
	taken: { [number]: boolean },
	counts: { number },
	points: number,
	falls: number,
	stuns: number,
	finishedAt: number?,
	done: boolean,
}

function Sim.new(level: any?): State
	local lv = level or DefaultLevel
	return {
		level = lv,
		tick = 0,
		x = lv.checkpoints[1] + 0.5,
		y = 0,
		vy = 0,
		onGround = true,
		stand = { "ground", 1 },
		airTicks = 0,
		jumpHeldTicks = 0,
		bufferTicks = 0,
		prevBits = 0,
		stunUntil = 0,
		safeUntil = 0,
		cp = 1,
		fireReadyAt = 0,
		shots = {},
		botDead = {},
		drops = {},
		taken = {},
		counts = { 0, 0, 0, 0 },
		points = 0,
		falls = 0,
		stuns = 0,
		finishedAt = nil,
		done = false,
	}
end

-- A deep copy, for looking ahead (tests and the level checker).
function Sim.clone(s: State): State
	local c = table.clone(s)
	c.stand = if s.stand then table.clone(s.stand) else nil
	c.shots = {}
	for i, shot in s.shots do
		c.shots[i] = table.clone(shot)
	end
	c.botDead = table.clone(s.botDead)
	c.drops = {}
	for i, d in s.drops do
		c.drops[i] = table.clone(d)
	end
	c.taken = table.clone(s.taken)
	c.counts = table.clone(s.counts)
	return c
end

-- Every surface at time t: { x0, x1, top, kind, index }.
local function surfaces(level: any, t: number): { { any } }
	local out = {}
	for i, g in level.ground do
		table.insert(out, { g[1], g[2], 0, "ground", i })
	end
	for i, p in level.platforms do
		table.insert(out, { p[1], p[2], p[3], "platform", i })
	end
	for i, m in level.movers do
		local x0, x1, top = Sim.moverAt(m, t)
		table.insert(out, { x0, x1, top, "mover", i })
	end
	return out
end

local function surfaceAt(level: any, stand: { any }, t: number): (number, number, number)
	local kind, i = stand[1], stand[2]
	if kind == "ground" then
		local g = level.ground[i]
		return g[1], g[2], 0
	elseif kind == "platform" then
		local p = level.platforms[i]
		return p[1], p[2], p[3]
	end
	return Sim.moverAt(level.movers[i], t)
end

local function respawn(s: State, reason: string, events: { any })
	local x = s.level.checkpoints[s.cp] + 0.5
	s.x, s.y, s.vy = x, 0, 0
	s.onGround = true
	s.stand = nil
	for i, g in s.level.ground do
		if x >= g[1] and x <= g[2] then
			s.stand = { "ground", i }
		end
	end
	s.stunUntil = s.tick
	s.safeUntil = s.tick + math.floor(C.RespawnSafeSeconds * C.TickRate)
	s.falls += 1
	table.insert(events, { kind = "respawn", reason = reason })
end

local function collect(s: State, tier: number, events: { any }, x: number, y: number)
	s.counts[tier] += 1
	s.points += C.TokenPoints[tier]
	table.insert(events, { kind = "token", tier = tier, x = x, y = y })
end

-- Advances one tick with the given held buttons. Returns what happened,
-- for the client's effects.
function Sim.step(s: State, bits: number): { any }
	local events = {}
	if s.done then
		return events
	end
	local level = s.level
	s.tick += 1
	local t = s.tick * DT
	local pressed = bit32.band(bits, bit32.bnot(s.prevBits))
	s.prevBits = bits
	local stunned = s.tick < s.stunUntil

	-- Horizontal: always running right
	local speed = if stunned then 0 elseif has(bits, Sim.FAST) then C.FastSpeed elseif has(bits, Sim.SLOW) then C.SlowSpeed else C.RunSpeed
	s.x += speed * DT

	-- Riding the surface underfoot
	if s.onGround and s.stand then
		local before = s.stand[1] == "mover" and table.pack(surfaceAt(level, s.stand, t - DT))
		local x0, x1, top = surfaceAt(level, s.stand, t)
		if before then
			s.x += x0 - before[1]
		end
		if s.x + HW < x0 or s.x - HW > x1 then
			s.onGround = false
			s.stand = nil
			s.airTicks = 0
		else
			s.y = top
		end
	elseif s.onGround then
		s.onGround = false
	end

	-- Jumping, with a little coyote time and an input buffer
	if has(pressed, Sim.JUMP) and not stunned then
		s.bufferTicks = math.floor(C.JumpBufferSeconds * C.TickRate)
	end
	local canJump = s.onGround or s.airTicks <= C.CoyoteSeconds * C.TickRate and s.vy <= 0
	if s.bufferTicks > 0 and canJump and not stunned then
		s.vy = C.JumpSpeed
		s.onGround = false
		s.stand = nil
		s.jumpHeldTicks = 0
		s.bufferTicks = 0
		s.airTicks = 999
		table.insert(events, { kind = "jump" })
	end
	if s.bufferTicks > 0 then
		s.bufferTicks -= 1
	end

	-- Falling and landing
	if not s.onGround then
		s.airTicks += 1
		local held = has(bits, Sim.JUMP) and s.vy > 0 and s.jumpHeldTicks < C.JumpHoldSeconds * C.TickRate
		if held then
			s.jumpHeldTicks += 1
		else
			s.jumpHeldTicks = math.huge
		end
		s.vy -= (if held then C.HoldGravity else C.Gravity) * DT
		local prevY = s.y
		s.y += s.vy * DT
		if s.vy <= 0 then
			for _, surf in surfaces(level, t) do
				if s.x + HW >= surf[1] and s.x - HW <= surf[2] and prevY >= surf[3] - 0.05 and s.y <= surf[3] then
					s.y = surf[3]
					s.vy = 0
					s.onGround = true
					s.stand = { surf[4], surf[5] }
					s.airTicks = 0
					break
				end
			end
		end
	end

	-- Pits
	if s.y < C.FallY then
		respawn(s, "fall", events)
		return events
	end

	-- Crushers
	for _, c in level.crushers do
		local bottom, phase = Sim.crusherAt(c, t)
		if
			(phase == "slam" or phase == "down")
			and overlaps(s.x - HW, s.x + HW, s.y, s.y + C.Height, c[1] - CRUSHER_HALF, c[1] + CRUSHER_HALF, bottom, CRUSHER_TOP)
		then
			respawn(s, "crush", events)
			return events
		end
	end

	-- Blaster
	if has(pressed, Sim.FIRE) and not stunned and s.tick >= s.fireReadyAt then
		s.fireReadyAt = s.tick + math.floor(C.FireCooldown * C.TickRate)
		table.insert(s.shots, { x = s.x + HW, y = s.y + C.Height * 0.6, dieAt = s.tick + math.floor(C.ShotSeconds * C.TickRate) })
		table.insert(events, { kind = "fire" })
	end
	for i = #s.shots, 1, -1 do
		local shot = s.shots[i]
		shot.x += C.ShotSpeed * DT
		local hit = false
		for bi, b in level.bots do
			if not s.botDead[bi] then
				local bx, by = Sim.botAt(b, t)
				local size = BOT_SIZE[b[1]]
				if overlaps(shot.x - 0.3, shot.x + 0.3, shot.y - 0.15, shot.y + 0.15, bx - size.X / 2, bx + size.X / 2, by, by + size.Y) then
					s.botDead[bi] = true
					local tier = if b[1] == "drone" then 3 else 2
					table.insert(s.drops, { x = bx, y = by + size.Y / 2, tier = tier, taken = false })
					table.insert(events, { kind = "bot", index = bi })
					hit = true
					break
				end
			end
		end
		if hit or s.tick >= shot.dieAt then
			table.remove(s.shots, i)
		end
	end

	-- Bots stun on contact
	if not stunned and s.tick >= s.safeUntil then
		for bi, b in level.bots do
			if not s.botDead[bi] then
				local bx, by = Sim.botAt(b, t)
				local size = BOT_SIZE[b[1]]
				if overlaps(s.x - HW, s.x + HW, s.y, s.y + C.Height, bx - size.X / 2, bx + size.X / 2, by, by + size.Y) then
					s.stunUntil = s.tick + math.floor(C.StunSeconds * C.TickRate)
					s.safeUntil = s.stunUntil + math.floor(C.SafeSeconds * C.TickRate)
					s.x = math.max(s.x - C.Knockback, level.checkpoints[s.cp] + 0.5)
					s.stuns += 1
					table.insert(events, { kind = "stun" })
					break
				end
			end
		end
	end

	-- Tokens and dropped tokens
	for i, tok in level.tokens do
		if not s.taken[i] and math.abs(tok[1] - s.x) < TOKEN_REACH and tok[2] > s.y - 0.3 and tok[2] < s.y + C.Height + 0.3 then
			s.taken[i] = true
			collect(s, tok[3], events, tok[1], tok[2])
		end
	end
	for _, d in s.drops do
		if not d.taken and math.abs(d.x - s.x) < TOKEN_REACH and d.y > s.y - 0.3 and d.y < s.y + C.Height + 0.3 then
			d.taken = true
			collect(s, d.tier, events, d.x, d.y)
		end
	end

	-- Checkpoints, the exit doors and the clock
	local cps = level.checkpoints
	while s.cp < #cps and s.x >= cps[s.cp + 1] do
		s.cp += 1
		table.insert(events, { kind = "checkpoint", index = s.cp })
	end
	if s.x >= level.door then
		s.finishedAt = s.tick
		s.done = true
		table.insert(events, { kind = "door" })
	elseif s.tick >= Sim.RoundTicks then
		s.done = true
		table.insert(events, { kind = "timeout" })
	end
	return events
end

function Sim.bonus(s: State): number
	if not s.finishedAt then
		return 0
	end
	return (Sim.RoundTicks - s.finishedAt) // C.TickRate * C.BonusPerSecond
end

function Sim.result(s: State): { any }
	local bonus = Sim.bonus(s)
	return {
		score = s.points + bonus,
		points = s.points,
		bonus = bonus,
		counts = table.clone(s.counts),
		escaped = s.finishedAt ~= nil,
		falls = s.falls,
		stuns = s.stuns,
	}
end

-- Replays a run from input changes { { tick, bits }, ... } (ticks in
-- order) up to `upTo` ticks.
function Sim.replay(events: { { number } }, upTo: number, level: any?): State
	local s = Sim.new(level)
	local bits, nextEvent = 0, 1
	local last = math.min(upTo, Sim.RoundTicks)
	while s.tick < last and not s.done do
		while nextEvent <= #events and events[nextEvent][1] <= s.tick + 1 do
			bits = events[nextEvent][2]
			nextEvent += 1
		end
		Sim.step(s, bits)
	end
	return s
end

return Sim
